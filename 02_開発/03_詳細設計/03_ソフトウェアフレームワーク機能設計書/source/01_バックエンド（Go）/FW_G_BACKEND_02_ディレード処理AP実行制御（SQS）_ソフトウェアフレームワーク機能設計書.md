# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_02：ディレード処理AP実行制御（SQS））

## 機能概要

### 概要

起動契機がSQSの場合に、ディレードのオンラインAP（同期処理部分）から、バッチAP（非同期処理部分）へ依頼されたジョブがないか定期的にキューを監視し、メッセージを受信したらLambdaで該当のビジネスロジックを実行し応答を返却する一連の制御機能を提供する。

本機能の責務は、次のとおりである。

- SQSのメッセージを受信し、業務処理（非同期処理のController）を呼び出す。
- キューメッセージIDテーブルで、DBのコミット状態との整合性を確認する。
- 業務処理が失敗した場合は、メッセージを残して再受信させ、再実行する。
- 標準キューでは同じメッセージが複数回届くことがあるため、重複実行を防止する。

### 前提条件

前提条件を以下に示す。

- ソフトウェアフレームワークのセットアップ  
  Lambdaへのリクエストを契機に機能（メイン）の初期化処理が呼ばれ、メイン処理が実行される。  
  初期化処理ではソフトウェアフレームワーク、ビジネスロジックのセットアップ処理を呼び出すこと。  
  また、セットアップ処理はコールドスタート時のみ呼び出される。
- 「トランザクション」機能（キューメッセージIDテーブルの読み取り）が利用できること。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 2 | github.com/aws/aws-lambda-go | AWSのLambda機能を使用する。 |
| 3 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### コンポーネント

#### コンポーネント図

ディレード処理AP実行制御（SQS）を構成するコンポーネントの相関図を以下に示す。

```mermaid
flowchart TB
    subgraph BL["業務ロジック"]
        Ctl["Controller（業務）"]:::struct
        Svc["Service（業務）"]:::struct
    end

    subgraph FW["ソフトウェアフレームワーク機能（ディレード処理AP実行制御（SQS））"]
        Adp["AsyncLambdaHandler"]:::struct
        Itc("HandlerInterceptor"):::iface
    end

    subgraph OTHERS["本機能以外のソフトウェアフレームワーク機能群"]
        Msg("MessageManager（キューメッセージIDテーブル）"):::iface
        Tx("TransactionManager"):::iface
        Log("Logger"):::iface
    end

    Itc --> Adp
    Adp --> Msg
    Adp --> Itc
    Itc --> Ctl
    Ctl --> Tx
    Ctl --> Svc

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style FW fill:#cce5ff,stroke:#000000
```

#### コンポーネント一覧

ディレード処理AP実行制御（SQS）のコンポーネント一覧を以下に示す。

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | AsyncLambdaHandler | SQSトリガーのLambdaハンドラ。受信したメッセージのステータス確認（キューメッセージIDテーブル）を行い、Controllerを呼び出す。 |
| 2 | HandlerInterceptor | 非同期処理の開始と終了のログを出力するインタセプタ。詳細は「オンラインAP実行制御（API Gateway）」を参照。 |
| 3 | MessageManager | キューメッセージIDテーブルの操作を行う。詳細は[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)を参照。 |
| 4 | TransactionManager | 業務処理のトランザクション（コミット時のステータス更新を含む）を管理する。詳細は[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)を参照。 |
| 5 | Logger | ロギングのインタフェース。 |

## 機能詳細

### API仕様

本機能のAPI仕様を以下に示す。

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Handle | SQSトリガーのLambdaのハンドラを実行する。 | 引数 | AsyncControllerFunc | 非同期処理のController | - |
| 1 | Handle | SQSトリガーのLambdaのハンドラを実行する。 | 戻値 | SQSTriggeredLambdaHandlerFunc | SQSトリガーのLambdaのハンドラ | - |

#### SQSTriggeredLambdaHandlerFuncのシグニチャ

SQSトリガーのLambdaのハンドラ（Handleが返す関数）のシグニチャは、次のとおり。

```golang
func(ctx context.Context, event events.SQSEvent) (events.SQSEventResponse, error)
```

引数

- context.Context
    - Lambdaハンドラから受け取るコンテキスト情報
- events.SQSEvent
    - SQSから受信したメッセージ（Records）

戻り値

- (events.SQSEventResponse, error)
    - 第一戻り値: 処理に失敗したメッセージを `BatchItemFailures` に格納して返す。すべて成功の場合は、空の値を返す。
    - 第二戻り値: パニックが発生した場合のみ、エラーを返す。業務処理のエラーは、第一戻り値の `BatchItemFailures` で返す。

### 処理内容

SQSトリガーのLambdaは、受信したメッセージを次の順に処理する。

1. **キューメッセージIDテーブルの確認**: キュー名とメッセージIDから、メッセージのステータスを取得する。
   - ステータスを取得できない場合は、0.5秒間隔で最大5回まで再確認する。これは、プロデューサのコミット前にメッセージが届いた場合の保険である。
   - 再確認しても取得できず、受信回数が2回以上の場合は、エラーログを出力してメッセージを削除する（正常終了）。受信回数が2回未満の場合は、エラーとして返し、再受信させる。プロデューサのトランザクションが失敗してコミットされなかった場合も、レコードが残らないため、この扱いとなる。
   - テーブルの取得でエラーが発生した場合は、エラーとして返し、再受信させる。
   - `complete`（処理済み）の場合は、メッセージを削除する（正常終了）。
2. **業務処理の呼び出し**: コンテキストに、キューメッセージIDと削除時間（`DelayedHandlerInfoKey`）を設定し、非同期処理のController（`AsyncControllerFunc`）を呼び出す。コミット時に、キューメッセージIDテーブルのステータスが `complete` に更新される（「トランザクション」機能を参照）。
3. **エラー時の応答**: 失敗したメッセージIDを `BatchItemFailures` に入れる。
4. **パニック時**: 回復し、`ItemIdentifier` を空文字にした `BatchItemFailures` を返す。SQSでは、これによりバッチ全体が失敗として扱われる。

キューメッセージIDテーブルの読み取り（ステータス確認）は、ライターエンドポイントから行う。リーダーエンドポイントは、レプリカの反映遅延により、直前に書き込まれたデータを読めない可能性があるため。

#### 再実行と最大受信回数

業務処理がエラーを返した場合は、メッセージを削除せず、キューの可視性タイムアウト後に再受信される。受信回数（ApproximateReceiveCount）がキューの最大受信回数を超えると、メッセージはDead Letter Queue（DLQ）へ移動する。DLQのメッセージは、運用対処の後に手動リドライブで戻して再実行できる。リドライブでは新しいSQSメッセージIDが採番されるため、キューメッセージIDテーブルに該当するレコードはない。そのため、DLQに移動したメッセージは運用で調査・対応し、再実行する場合はキューメッセージIDテーブルのレコードを手動で作成したうえでリドライブする。対応が不要と判断したら、DLQからメッセージを手動で削除する。

#### 重複実行の防止

標準キューでは同じメッセージが複数回届くことがあるため、業務処理は冪等に作る。重複実行の制御は、業務処理（Controller）が、重複実行制御（FW_G_BACKEND_28）の機能（IdempotencyManager）を利用して行う。ハンドラ自体は重複を判定しない。

### プロパティ

本機能で使用するプロパティを以下に示す。

なし。

### インタセプタについて

非同期処理のインタセプタ（`AsyncHandle`）は、呼び出しごとに設定を再読み込み（`apconfig.Reload`）し、業務処理の開始と終了をログに出力する。
インタセプタの詳細は「オンラインAP実行制御（API Gateway）」を参照。

### 製造・テスト支援

送信側（[FW_G_BACKEND_12 ディレード処理実行依頼](./FW_G_BACKEND_12_ディレード処理実行依頼_ソフトウェアフレームワーク機能設計書.md)）でローカルのSQS互換サービスを使う場合は、プロパティ Y00_SQS_LOCAL_ENDPOINT を設定する。受信側は、LambdaのSQSトリガーで起動する。ローカルでの受信の確認には、AWS Emulatorを使う。

## 使用例

使用例を以下に示す。

初期化処理（main.go）

```golang

import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/component"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/handler"

    "github.com/aws/aws-lambda-go/lambda"
)

var lambdaHandler handler.SQSTriggeredLambdaHandlerFunc

// 業務の初期化処理
func init() {

    // (1) ApplicationContextの作成
    ac := component.NewApplicationContext()

    // (2) 業務の初期化処理実行
    asyncControllerFunc := initBiz(ac)
    
    // (3) ハンドラ関数の作成
    asyncLambdaHandler := ac.GetAsyncLambdaHandler()
    lambdaHandler = asyncLambdaHandler.Handle(asyncControllerFunc)
}

// Main関数
func main() {
    // (4) ディレード用Lambdaハンドラ関数で開始
    lambda.Start(lambdaHandler)
}
```

- （1） 各種コンポーネントを読み込む。
- （2） 読み込んだコンポーネントを元に業務の初期化処理を実行する。
- （3） ディレード処理AP実行制御（SQS）用のハンドラ関数を作成する。
- （4） （3）で作成したハンドラ関数でLambdaを開始する。

初期化処理（init_biz.go）

```golang
func initBiz(ac component.ApplicationContext) handler.AsyncControllerFunc {
    // omitted

    // (1) ビジネスロジックの作成
    sampleService := service.New(ac.GetLogger(), ac.GetApConfig(), sampleRepositoryDB)

    // (2) コントローラの作成
    sampleController := controller.New(ac.GetLogger(), ac.GetTransactionManager(), ac.GetIdempotencyManager(), sampleService)

    // (3) ハンドラインタセプタの作成
    interceptor := ac.GetInterceptor()

    // ハンドラインタセプタ経由でコントローラの関数を呼び出し
    return interceptor.AsyncHandle(sampleController.RegisterAllAsync)
}
```

- （1） ビジネスロジックの初期化。
- （2） コントローラの初期化。
- （3） ハンドラインタセプタの取得。<br>インタセプタの詳細は「オンラインAP実行制御（API Gateway）」を参照。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

- SQSの標準キューとDLQを構築する。キューの最大受信回数（maxReceiveCount）と可視性タイムアウトは、システム基盤で設定する。
- LambdaにSQSトリガー（イベントソースマッピング）を設定する。このとき、`ReportBatchItemFailures` を有効にする。無効の場合、業務処理が失敗したメッセージだけでなくバッチ全体が再受信されるため、本機能の応答（BatchItemFailures）が生かされない。

### 利用するDBテーブル

- キューメッセージIDテーブル（Aurora）: キュー名とメッセージIDから、メッセージのステータス（processing、complete）を保持する。参照は、ライターエンドポイントから行う（[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)を参照）。
- 重複実行制御のテーブル: 重複実行制御（FW_G_BACKEND_28）の設計による。

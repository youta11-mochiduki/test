# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_02：ディレード処理AP実行制御（Amazon SQS））

## 機能概要

### 概要

起動契機がAmazon SQSの場合に、Amazon SQSから受け付けた実行依頼に基づき、AWS Lambda上で該当するビジネスロジックを非同期に実行し、処理結果を記録する一連の制御機能を提供する。

本機能の責務は次のとおりである。

- SQSのメッセージを受信し、コントローラ（非同期処理のController）を呼び出す。
- キューメッセージIDテーブルで、DBのコミット状態との整合性を確認する。
- コントローラがシステムエラーを返した場合は、メッセージを残して再受信させ、再実行する。
- 処理済み（complete）のメッセージは、コントローラを呼び出さずに削除する。ビジネスロジックの重複実行の制御は、コントローラが【[FW_G_BACKEND_28 重複実行制御](./FW_G_BACKEND_28_重複実行制御_ソフトウェアフレームワーク機能設計書.md)】を利用して行う。

### 前提条件

前提条件を以下に示す。

- ソフトウェアフレームワークのセットアップ  
  Lambdaへのリクエストを契機に、機能（メイン）の初期化処理とメイン処理が実行される。  
  初期化処理では、ソフトウェアフレームワークとビジネスロジックのセットアップ処理を呼び出すこと。セットアップ処理は、コールドスタート時にだけ実行される。
- 【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】の機能（キューメッセージIDテーブルの読み取り）が利用できること。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| SQSトリガのハンドラの生成 | AsyncLambdaHandler.Handle(AsyncControllerFunc) SQSTriggeredLambdaHandlerFunc | 非同期処理のControllerを受け取り、SQSトリガのLambdaのハンドラを返す。詳細は「[AsyncLambdaHandler.Handle](#asynclambdahandlerhandle)」を参照。 |

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 2 | github.com/aws/aws-lambda-go | AWSのLambda機能を使用する。 |
| 3 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### コンポーネント構成

#### コンポーネント図

ディレード処理AP実行制御（Amazon SQS）を構成するコンポーネントの相関図を以下に示す。

```mermaid
flowchart TB
    subgraph BL["業務ロジック"]
        Ctl["Controller（業務）"]:::struct
        Svc["Service（業務）"]:::struct
    end

    subgraph FW["ソフトウェアフレームワーク機能（ディレード処理AP実行制御（Amazon SQS））"]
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

ディレード処理AP実行制御（Amazon SQS）のコンポーネント一覧を以下に示す。

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | AsyncLambdaHandler | SQSトリガのLambdaハンドラ。受信したメッセージのステータス確認（キューメッセージIDテーブル）を行い、Controllerを呼び出す。 |
| 2 | HandlerInterceptor | 非同期処理の開始と終了のログを出力するインタセプタ。詳細は【[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)】を参照。 |
| 3 | MessageManager | キューメッセージIDテーブルの操作を行う。詳細は【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】を参照。 |
| 4 | TransactionManager | ビジネスロジックのトランザクション（コミット時のステータス更新を含む）を管理する。詳細は【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】を参照。 |
| 5 | Logger | ロギングのインタフェース。 |

### 実現方式

#### SQSTriggeredLambdaHandlerFuncのシグネチャ

SQSトリガのLambdaのハンドラ（Handleが返す関数）のシグネチャを以下に示す。

```golang
func(ctx context.Context, event events.SQSEvent) (events.SQSEventResponse, error)
```

引数

- context.Context
    - Lambdaハンドラから受け取るコンテキスト情報。
- events.SQSEvent
    - SQSから受信したメッセージ（Records）。

戻り値

- (events.SQSEventResponse, error)
    - 第一戻り値: 処理に失敗したメッセージを `BatchItemFailures` に格納して返す。すべて成功した場合は、空の値を返す。
    - 第二戻り値: パニックが発生した場合のみ、エラーを返す。コントローラのエラーは、第一戻り値の `BatchItemFailures` で返す。

#### 処理内容

SQSトリガのLambdaは、受信したメッセージを次の順に処理する。

1. **キューメッセージIDテーブルの確認**: キュー名とメッセージIDから、メッセージのステータスを取得する。
   - ステータスを取得できない場合は、0.5秒間隔で最大5回まで再確認する。これは、プロデューサのコミット前にメッセージが届いた場合に備えるためである。
   - 再確認しても取得できず、受信回数が2回以上の場合は、エラーログを出力してメッセージを削除する（正常終了）。受信回数が2回未満の場合は、エラーとして返し、再受信させる。プロデューサのトランザクションが失敗してコミットされなかった場合も、レコードが残らないため、この扱いとなる。
   - テーブルの取得でエラーが発生した場合は、エラーとして返し、再受信させる。
   - `complete`（処理済み）の場合は、メッセージを削除する（正常終了）。
2. **コントローラの呼び出し**: コンテキストに、キューメッセージIDと削除時間（`DelayedHandlerInfoKey`）を設定し、非同期処理のController（`AsyncControllerFunc`）を呼び出す。コミット時に、キューメッセージIDテーブルのステータスが `complete` に更新される（【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】を参照）。
3. **エラー時の応答**: 失敗したメッセージIDを `BatchItemFailures` に入れる。
4. **パニック時**: 回復し、エラーを第二戻り値で返す。あわせて、`ItemIdentifier` を空文字にした `BatchItemFailures` を第一戻り値で返す。SQSでは、どちらによってもバッチ全体が失敗として扱われる。

キューメッセージIDテーブルの読み取り（ステータス確認）は、ライターエンドポイントから行う。リーダーエンドポイントを使わないのは、レプリカの反映遅延により、直前に書き込まれたデータを読めない可能性があるためである。

##### 再実行と最大受信回数

コントローラがシステムエラーを返した場合は、メッセージを削除せず、キューの可視性タイムアウト後に再受信される。入力エラーと業務エラーの場合は、コントローラが失敗結果を記録したうえでnilを返すため、メッセージは削除される。

受信回数（ApproximateReceiveCount）がキューの最大受信回数を超えると、メッセージはDead Letter Queue（DLQ）へ移動する。DLQのメッセージは、運用対処の後に手動リドライブで戻して再実行できる。

リドライブでは新しいSQSメッセージIDが採番されるため、キューメッセージIDテーブルに該当するレコードはない。そのため、DLQに移動したメッセージは運用で調査・対応し、再実行する場合はキューメッセージIDテーブルのレコードを手動で作成したうえでリドライブする。対応が不要と判断した場合は、DLQからメッセージを手動で削除する。

##### 重複実行の防止

標準キューでは同じメッセージが複数回届くことがあるため、ビジネスロジックは冪等に作る。重複実行の制御は、コントローラ（Controller）が【[FW_G_BACKEND_28 重複実行制御](./FW_G_BACKEND_28_重複実行制御_ソフトウェアフレームワーク機能設計書.md)】の機能（IdempotencyManager）を利用して行う。ハンドラ自体は重複を判定しない。

#### インタセプタについて

非同期処理のインタセプタ（`AsyncHandle`）は、呼び出しごとに設定を再読み込み（`apconfig.Reload`）し、コントローラの開始と終了をログに出力する。

インタセプタの詳細は【[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)】を参照。

#### 製造・テスト支援

送信側（【[FW_G_BACKEND_12 ディレード処理実行依頼](./FW_G_BACKEND_12_ディレード処理実行依頼_ソフトウェアフレームワーク機能設計書.md)】）でローカルのSQS互換サービスを使う場合は、プロパティ Y00_SQS_LOCAL_ENDPOINT を設定する。受信側は、LambdaのSQSトリガで起動する。ローカルでの受信の確認には、AWS Emulatorを使う。

## 機能詳細

### API仕様

本機能のAPI仕様を以下に示す。

#### AsyncLambdaHandler.Handle

非同期処理のControllerを受け取り、SQSトリガのLambdaのハンドラを返す。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| 非同期処理のController | AsyncControllerFunc | 要 | インタセプタ（AsyncHandle）を介したコントローラの関数。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| SQSトリガのLambdaのハンドラ | SQSTriggeredLambdaHandlerFunc | lambda.Startに渡すハンドラ（「[SQSTriggeredLambdaHandlerFuncのシグネチャ](#sqstriggeredlambdahandlerfuncのシグネチャ)」を参照）。 |

##### 処理ロジック

1. SQSTriggeredLambdaHandlerFuncを生成して返す。生成したハンドラは、受信したメッセージごとに手順2〜4を行う。
2. キューメッセージIDテーブルでメッセージのステータスを確認する。
3. 処理済み（complete）でない場合は、コンテキストにキューメッセージIDと削除時間を設定し、非同期処理のControllerを呼び出す。
4. 失敗したメッセージIDを `BatchItemFailures` に格納する。

詳細は「[処理内容](#処理内容)」を参照。

##### 例外

| No | 発生条件 | 扱い |
| --- | --- | --- |
| 1 | キューメッセージIDテーブルの取得でエラーが発生した | 該当のメッセージIDを `BatchItemFailures` に格納し、再受信させる。 |
| 2 | 再確認してもステータスを取得できず、受信回数が2回未満 | 該当のメッセージIDを `BatchItemFailures` に格納し、再受信させる。 |
| 3 | 非同期処理のControllerがエラーを返した | 該当のメッセージIDを `BatchItemFailures` に格納し、再受信させる。 |
| 4 | パニックが発生した | 回復し、エラーを第二戻り値で返す。あわせて、`ItemIdentifier` を空文字にした `BatchItemFailures` を第一戻り値で返す。 |

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。

なし。

AWS SDK共通の設定は、【[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)】の「プロパティ／環境変数」を参照。

## 利用例

本機能の利用例を以下に示す。

### 初期化処理（main.go）

```golang
package main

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
- （2） 読み込んだコンポーネントをもとに業務の初期化処理を実行する。
- （3） ディレード処理AP実行制御（Amazon SQS）用のハンドラ関数を作成する。
- （4） （3）で作成したハンドラ関数でLambdaを開始する。

### 初期化処理（init_biz.go）

```golang
package main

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

- （1） ビジネスロジックを初期化する。
- （2） コントローラを初期化する。
- （3） ハンドラインタセプタを取得する。<br>インタセプタの詳細は【[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)】を参照。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

- SQSの標準キューとDLQを構築する。キューの最大受信回数（maxReceiveCount）と可視性タイムアウトは、システム基盤で設定する。
- LambdaにSQSトリガ（イベントソースマッピング）を設定する。このとき、`ReportBatchItemFailures` を有効にする。無効の場合は、処理に失敗したメッセージだけでなくバッチ全体が再受信されるため、本機能の応答（BatchItemFailures）が生かされない。

### 利用するDBテーブル

- キューメッセージIDテーブル（Aurora）: キュー名とメッセージIDごとに、メッセージのステータス（processing、complete）を保持する。参照は、ライターエンドポイントから行う（【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】を参照）。
- 重複実行制御のテーブル: 【[FW_G_BACKEND_28 重複実行制御](./FW_G_BACKEND_28_重複実行制御_ソフトウェアフレームワーク機能設計書.md)】の設計による。

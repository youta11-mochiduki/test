# ソフトウェアフレームワーク機能設計書（FW_G_COMMON_28：重複実行制御）

## 機能概要

### 概要

イベントソースマッピングで起動するLambdaの重複実行を制御する機能を提供する。

### 前提条件

事前条件を以下に示す。

以下のAWSサービスから起動されたLambda関数から呼ばれること

- DyamoDB Streams

- Kinesis Data Streams

- Amazon SQS

- EventBridge

- Step Functions（Event Bridege + Step Functionsの処理方式のもの）

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### コンポーネント

#### コンポーネント図

コンポーネントの相関図を以下に示す。

![](images/idempotency_component.png)  
idempotency（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | ビジネスロジック。<br>ビジネスロジックの構造体。ビジネスロジックの関数、フィールドを使用するため、ビジネスロジック毎に実装する。 |
| 2 | IdempotencyManager | 重複実行制御のインターフェイス。 |
| 3 | idempotencyManagerImpl | 重複実行制御の構造体。 |
| 4 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

## 機能詳細

### API仕様

重複実行制御のAPI仕様を以下に示す。

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | ProcessIdempotency | ビジネスロジックの関数とID情報を受け取り、重複チェックを行う。 | 引数 | IdempotencyFunc | ビジネスロジック | - |
| 1 | ProcessIdempotency | ビジネスロジックの関数とID情報を受け取り、重複チェックを行う。 | 引数 | …string | ID情報 | 重複チェックを判定するために利用する。 |
| 1 | ProcessIdempotency | ビジネスロジックの関数とID情報を受け取り、重複チェックを行う。 | 戻値 | any | 任意型変数 | ビジネスロジックの関数の戻り値。 |
| 1 | ProcessIdempotency | ビジネスロジックの関数とID情報を受け取り、重複チェックを行う。 | 戻値 | error | エラー情報 | - |

### プロパティ

本機能で使用するプロパティを以下に示す。

| No | キー（論理名） | キー（物理名） | 概要 | デフォルト値 |
| --- | --- | --- | --- | --- |
| 1 | べき等性有効期限（秒） | Y00_IDEMPOTENCY_EXPIRES_AFTER_SECONDS | 重複起動をチェックする有効期限（秒）。 | 3600 |

### 重複チェックの流れについて

ビジネスロジックからは重複チェック（ProcessIdempotency）を呼び出す際にビジネスロジックの関数を引数としてもらうことで、ビジネスロジックの実行前の重複チェックを実現している。  
全体の流れを以下に示す。

![](images/idempotency_flowchart.png)

### 重複チェックについて

本機能での重複条件を以下に示す。

- 以下の条件のいずれかが満たされた場合、重複チェックテーブルに登録する。 なお、ConditionalCheckFailedExceptionが発生した場合、重複とみなし重複エラーとする。

#### 重複チェックテーブルへの登録条件

| No | 説明 |
| --- | --- |
| 1 | 重複チェックテーブルにキーとなるID情報※1のレコードが存在しない |
| 2 | レコードは存在するが、有効期限が期限切れ※2をしている（TTLを迎えている） |
| 3 | レコードのステータスが 処理中（INPROGRESS） で、かつ処理中有効期限が期限切れ※3している |

※1 :キー情報のルールを以下に示す。

| No | 起動元のAWSサービス名 | キー情報のルール | 例 |
| --- | --- | --- | --- |
| 1 | SQS | SQS_キュー名_メッセージID | SQS_MyQueue_12345678-1234-1234-1234-123456789012 |
| 2 | DynamoDB Streams | DDBS_ストリーム名_イベントID | DDBS_Stream_000000000000000000001 |
| 3 | Kinesis Data Streams | KDS_ストリーム名_イベントID | KDS_Stream_000000000000000000001 |
| 4 | EventBridge | EB_イベントID | EB_12345678-1234-1234-1234-123456789012 |
| 5 | EventBridge + Step Functions | EBSF_イベントID | EBSF_12345678-1234-1234-1234-123456789012 |

※2:「有効期限」属性 \< 現在時刻  
※3:「処理中有効期限」属性 \< 現在時刻

### 重複チェックデータの登録について

本機能での重複チェックデータの登録について以下に示す。

#### 重複チェックテーブルへの登録契機

- 重複チェックテーブルへの登録契機はビジネスロジック実行前。  
  詳細は[2.3 重複チェックの流れについて](#user-content-重複チェックの流れについて)を参照されたい。

#### 重複チェックテーブルへの登録内容

| No | 項目名 | 登録内容 |
| --- | --- | --- |
| 1 | ID | ID情報 |
| 2 | EXPIRATION | 有効期限<br>※現在時刻＋プロパティ（Y00_IDEMPOTENCY_EXPIRES_AFTER_SECONDS）からの取得を加算した値で登録される。 |
| 3 | INPROGRESS_EXPIRATION | 現在時刻にLambdaタイムアウト値を加算した値<br>※Lambdaタイムアウト値の取得に失敗した場合、警告をだして、現在時刻を加算せず返す。 |
| 4 | STATUS | 進行中 |

#### 重複チェックテーブル登録失敗時の例外処理

- 重複エラー時の挙動について以下に示す。

| No | 条件 | 扱い |
| --- | --- | --- |
| 1 | 重複している、かつステータスが完了 | 警告を出力し処理を終了する。ビジネスロジックはスキップする。 |
| 2 | 重複している、かつステータスが処理中 | 警告を出力しエラーを返す。<br>なお、Step Functions（フロー用AP実行重複制御から呼び出される）から起動される場合はワークフロー側で重複結果を判定させるため、重複が発生したことが分かるフラグを立て、正常で返す。 |

※重複チェックテーブルに登録の場合  
再処理が目的のため、業務ではないが例外的にその他エラー（重複エラー）で返し、警告ログを出力する。

- 重複エラー以外のエラー時の挙動について以下に示す。  
  呼出元にエラーを返す

### 重複チェックデータの更新について

本機能での重複チェックデータの更新について以下に示す。

#### 重複チェックテーブルへの更新契機

- 重複チェックテーブルへの更新契機はビジネスロジック実行後。  
  詳細は[2.3 重複チェックの流れについて](#user-content-重複チェックの流れについて)を参照されたい。

#### 重複チェックテーブルへの更新内容

| No | 項目名 | 更新内容 |
| --- | --- | --- |
| 1 | ID | - |
| 2 | EXPIRATION | 有効期限<br>※現在時刻＋プロパティ（Y00_IDEMPOTENCY_EXPIRES_AFTER_SECONDS）からの取得を加算した値で更新される。 |
| 3 | INPROGRESS_EXPIRATION | - |
| 4 | STATUS | 完了 |

#### 重複チェックテーブル更新失敗時の例外処理

- DeleteItemSdkが呼び出され、レコードを削除する。なお、エラーハンドリング内の削除処理に失敗した場合はハンドリングした内容をログに出力し、削除処理のエラーを呼出元に返す。

## 使用例

使用例を以下に示す。

ビジネスロジック

```golang
package service

// (1) インポート
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/idempotency"
)

type SampleService interface {
    Execute(ctx context.Context, input any) (any, error)
}

// ビジネスロジック構造体の定義
type sampleServiceImpl struct {
    log                logging.Logger
    transactionManager transaction.TransactionManager
    idempotencyManager idempotency.IdempotencyManager
    service            service.SampleService
}


// (2) 初期化処理
func New(
    repositoryDB repository.SampleRepository
) SampleService {
    return &sampleServiceImpl{repositoryDB: repositoryDB}
}

// (3) 業務処理
func (c *sampleServiceImpl) Execute(ctx context.Context, input any) (any, error) {

    // ommited

    // (4) 重複チェックを行う
    _, err := c.idempotencyManager.ProcessIdempotency(func() (any, error) {

        return c.doService(ctx, event)
    }, "EB", event.ID)

    // ommited
}

// (5) ビジネスロジックの実行
func (c *sampleServiceImpl) doService(ctx context.Context, event events.EventBridgeEvent) (any, error) {

    // DynamoDBトランザクション管理してビジネスロジックの実行
    _, err := c.transactionManager.ExecuteTransaction(func() (any, error) {
        res, err := c.service.Execute(ctx, event.Time.String())
        return res, err
    })
    return nil, err
}
```

- （1） インポートするパッケージ。
- （2） ビジネスロジック構造体の初期化処理、重複実行制御を受け取りフィールドにセットする。
- （3） ビジネスロジックの実行処理。
- （4） 重複チェックを行う。
- （5） ビジネスロジックを行う。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

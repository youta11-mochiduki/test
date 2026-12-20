# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_12：ディレード処理実行依頼）

## 機能概要

### 概要

オンラインAPから非同期処理（ディレード処理AP）の実行を依頼するため、業務APが指定したメッセージ（処理種別、処理に必要なパラメータ及び実行依頼IDを含む）をAmazon SQSへ送信する機能を提供する。送信は【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】と連携し、DBトランザクションのコミット直前に行う。実行依頼IDの払い出し、受付結果の返却、処理状態・結果の記録は業務側が行う。

### 前提条件

なし。

### API一覧

本機能が提供するAPIの一覧を以下に示す。DelayedTemplateはビジネスロジックが使用し、Delayedはトランザクション管理が使用する。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 標準キューへのディレード送信 | DelayedTemplate.SendToStandardQueue(queueName string, msg any) error | 標準キューへのディレード送信を行う（ビジネスロジックが使用する）。詳細は「[DelayedTemplate.SendToStandardQueue](#delayedtemplatesendtostandardqueue)」を参照。 |
| SQSクライアントの取得 | Delayed.GetSqsClient() \*sqs.Client | SQSクライアントを取得する（トランザクション管理が使用する）。詳細は「[Delayed.GetSqsClient](#delayedgetsqsclient)」を参照。 |
| メッセージ遅延時間の取得 | Delayed.GetDelaySeconds() int64 | メッセージ遅延時間を取得する（トランザクション管理が使用する）。詳細は「[Delayed.GetDelaySeconds](#delayedgetdelayseconds)」を参照。 |
| メッセージの送信 | Delayed.SendMessageSDK(msgInput \*sqs.SendMessageInput) (\*sqs.SendMessageOutput, error) | メッセージを送信する（トランザクション管理が使用する）。詳細は「[Delayed.SendMessageSDK](#delayedsendmessagesdk)」を参照。 |

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 2 | go.opentelemetry.io/contrib/instrumentation/github.com/aws/aws-sdk-go-v2/otelaws | AWS SDKの呼び出しをOpenTelemetryで計装する（【[FW_G_BACKEND_27 分散トレーシング](./FW_G_BACKEND_27_分散トレーシング_ソフトウェアフレームワーク機能設計書.md)】の方式）。 |
| 3 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### コンポーネント構成

#### コンポーネント図

コンポーネントの相関図を以下に示す。

```mermaid
flowchart LR
    subgraph BL["業務ロジック"]
        Biz["ビジネスロジック"]:::struct
    end

    subgraph FW["ソフトウェアフレームワーク機能"]
        subgraph DLY["delayed"]
            DelayedTemplate("DelayedTemplate"):::iface
            Delayed("Delayed"):::iface
            SqsSdk["SqsSdk"]:::struct
        end

        subgraph OTHERS["本機能以外のソフトウェアフレームワーク機能群"]
            CC["commoncontext"]:::struct
            subgraph APC["apconfig"]
                AppConfigConfig["appConfigConfig"]:::struct
            end
            subgraph LOG["logging"]
                Logger("Logger"):::iface
            end
            HC["sdkhttpclient"]:::struct
            subgraph MSG["message"]
                MessageSource("MessageSource"):::iface
            end
            subgraph UUID["uuid"]
                Uuid("Uuid"):::iface
            end
        end
    end

    subgraph SQS["Simple Queue Service"]
        Queue[("github.com/aws/aws-sdk-go-v2/service/sqs")]:::struct
    end

    subgraph OSS["OSS"]
        SDK["github.com/aws/aws-sdk-go-v2"]:::struct
        OTELAWS["go.opentelemetry.io/contrib/instrumentation/github.com/aws/aws-sdk-go-v2/otelaws"]:::struct
        ERR["github.com/cockroachdb/errors"]:::struct
    end

    subgraph LEG["凡例"]
        LegIf("インタフェース"):::iface
        LegSt["構造体"]:::struct
        LegDs[("データストア")]:::struct
    end

    Biz --- DelayedTemplate
    DelayedTemplate --- SqsSdk
    Delayed --- SqsSdk
    SqsSdk --- OTHERS
    SqsSdk --- OTELAWS
    SqsSdk --- SDK
    SqsSdk --- Queue

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style DLY fill:#cce5ff,stroke:#000000
    style FW fill:#ffffff,stroke:#000000
```

delayed（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | Delayed | ディレード処理実行依頼機能のインタフェース。 |
| 3 | SqsSdk | ディレード処理実行依頼機能の構造体。 |
| 4 | commoncontext | コンテキストの取得や設定をする。 |
| 5 | appConfigConfig | リソースや環境設定の設定をする。 |
| 6 | sdkhttpclient | AWS SDKの各クライアントが共通で使うHTTPクライアント（【[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)】を参照）。 |
| 7 | Logger | ロギングのインタフェース。 |
| 8 | Uuid | UUIDを取得する。 |
| 9 | MessageSource | メッセージ管理のインタフェース。 |
| 10 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 11 | go.opentelemetry.io/contrib/instrumentation/github.com/aws/aws-sdk-go-v2/otelaws | AWS SDKの呼び出しをOpenTelemetryで計装する（【[FW_G_BACKEND_27 分散トレーシング](./FW_G_BACKEND_27_分散トレーシング_ソフトウェアフレームワーク機能設計書.md)】の方式）。 |
| 12 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 13 | github.com/aws/aws-sdk-go-v2/service/sqs | Amazon SQSを使用する。 |
| 14 | DelayedTemplate | ディレード処理実行依頼機能のテンプレートのインタフェース。キュー名を指定してメッセージを送信する。 |

### 実現方式

本機能は、【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】と連携してメッセージを送信することを想定している。そのため、単体での呼び出しは推奨しない。

ビジネスロジックからは`DelayedTemplate`を使用し、`Delayed`は直接呼び出さない。`Delayed`は、トランザクションのコミット直前の送信やキューURLの取得に使用する。`Delayed`を直接呼び出すと、トランザクションに登録されず、コミットやロールバックの保護が効かない。

#### SQSクライアントの初期化

本機能の初期化時に、sdkhttpclientのHTTPクライアントとOpenTelemetryの計装（otelaws）を設定したSQSクライアントを作成する。Y00_SQS_LOCAL_ENDPOINTが設定されている場合は、そのエンドポイントに接続する。メッセージ遅延時間は、Y00_SQSCONFIG_DELAYSECONDSから取得する（「[プロパティ／環境変数](#プロパティ環境変数)」を参照）。

## 機能詳細

### API仕様

ディレード処理実行依頼機能のAPI仕様を以下に示す。

#### DelayedTemplate.SendToStandardQueue

標準キューへのディレード送信を行う。メッセージをJSONに変換して、トランザクションに追加する。実際の送信は、トランザクション管理がコミットの直前に行う。ビジネスロジックが使用する。

##### 事前条件

- 【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】の`ExecuteTransaction`に渡すビジネスロジック（serviceFunc）の中から呼び出すこと。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| キュー名 | string | 要 | 送信先のキュー名。 |
| メッセージ | any | 要 | 送信するメッセージ。JSONに変換できる型とする。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | キューURLの取得、またはメッセージのJSONへの変換に失敗した場合に返す。 |

##### 処理ロジック

1. キュー名から、送信先のキューのURLを取得する。取得済みのキューURLはキュー名ごとに保持して再利用し、未取得の場合は`Delayed`のSQSクライアントでGetQueueUrlを呼び出して取得する。
2. メッセージをJSONに変換する。
3. キューURL、JSONに変換したメッセージ、メッセージ遅延時間（`Delayed.GetDelaySeconds`）を設定した送信メッセージ（`sqs.SendMessageInput`）を作成する。
4. 送信メッセージをトランザクションに追加する。

##### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| error | キューURLの取得に失敗した場合。 | エラーを返す。ビジネスロジックがエラーを返すと、`ExecuteTransaction`がロールバックする。 |
| error | メッセージをJSONに変換できない場合。 | エラーを返す。ビジネスロジックがエラーを返すと、`ExecuteTransaction`がロールバックする。 |

#### Delayed.GetSqsClient

SQSクライアントを取得する。トランザクション管理が使用する。

##### 事前条件

なし。

##### 入力情報

なし。

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| SQSクライアント | \*sqs.Client | 本機能の初期化時に作成したSQSクライアント。 |

##### 処理ロジック

1. 初期化時に作成したSQSクライアントを返す。

##### 例外

なし。

#### Delayed.GetDelaySeconds

メッセージ遅延時間を取得する。トランザクション管理が使用する。

##### 事前条件

なし。

##### 入力情報

なし。

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| メッセージ遅延時間 | int64 | SQS送信時のディレイ秒数（Y00_SQSCONFIG_DELAYSECONDSの値）。 |

##### 処理ロジック

1. 初期化時にプロパティから取得したメッセージ遅延時間を返す。

##### 例外

なし。

#### Delayed.SendMessageSDK

メッセージを送信する。トランザクション管理が、コミットの直前に呼び出す。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| メッセージ | \*sqs.SendMessageInput | 要 | 送信するメッセージ。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| メッセージ送信結果 | \*sqs.SendMessageOutput | SQSへの送信結果。 |
| エラーオブジェクト | error | メッセージの送信に失敗した場合に返す。 |

##### 処理ロジック

1. 送信先のキュー名とメッセージ本文を、ログに出力する。
2. SQSクライアントで、メッセージを送信する。
3. 送信先のキュー名、SQSが払い出したメッセージIDとメッセージ本文を、ログに出力する。
4. 送信結果を返す。

##### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| error | メッセージの送信に失敗した場合。 | エラーを返す。 |

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| Y00_SQS_LOCAL_ENDPOINT（エンドポイント（ローカル）） | 不要 | ローカル実行時のSQSのエンドポイントURL。 | - | 取得元：設定ファイル（ローカル実行時のみ使用） |
| Y00_SQSCONFIG_DELAYSECONDS（メッセージ遅延時間） | 不要 | SQS送信時のディレイ秒数。 | 3 | 取得元：AppConfig |

## 利用例

本機能の利用例を以下に示す。

### 標準キューへの送信

`SendToStandardQueue`は、【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】の`ExecuteTransaction`に渡すビジネスロジック（serviceFunc）の中で呼び出す。

```golang
// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/delayed"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/logging"
)

// 送信するメッセージ
type NotifyMessage struct {
    ExampleId string `json:"exampleId"`
}

// (2) ビジネスロジックの構造体
type sampleService struct {
    log             logging.Logger
    delayedTemplate delayed.DelayedTemplate
}

// (2) 初期化処理
func New(log logging.Logger, delayedTemplate delayed.DelayedTemplate) SampleService {
    return &sampleService{log: log, delayedTemplate: delayedTemplate}
}

// (3) ビジネスロジックの実行
func (s *sampleService) Execute(exampleId string) (any, error) {
    // (4) 非同期処理の依頼メッセージを、トランザクションに追加する
    msg := NotifyMessage{ExampleId: exampleId}
    if err := s.delayedTemplate.SendToStandardQueue("example-queue", msg); err != nil {
        // エラーをそのまま返す（ExecuteTransactionがロールバックする）
        return nil, err
    }
    return nil, nil
}
```

- （1） 本機能のパッケージをインポートする。
- （2） 構造体を定義し、初期化処理で`DelayedTemplate`を受け取る。
- （3） ビジネスロジックを実行する。`ExecuteTransaction`がこの処理を呼び出す。
- （4） `SendToStandardQueue`は、メッセージをJSONに変換してトランザクションに追加する。実際の送信は、コミットの直前に行われる。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

送信先のキュー（標準キュー）は、システム基盤で構築すること。Lambdaの実行ロールには、送信先のキューに対するsqs:GetQueueUrlとsqs:SendMessageの権限を付与すること。

### 利用するDBテーブル

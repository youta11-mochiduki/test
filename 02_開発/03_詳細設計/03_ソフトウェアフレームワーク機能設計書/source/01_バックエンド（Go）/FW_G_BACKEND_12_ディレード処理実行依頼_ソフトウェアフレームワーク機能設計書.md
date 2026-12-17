# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_12：ディレード処理実行依頼）

## 機能概要

### 概要

ディレードの際、オンラインAP（同期処理部分）から、バッチAP（非同期処理部分）へジョブの実行依頼する機能を提供する。

### 前提条件

前提条件を以下に示す。

なし。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 2 | github.com/aws/aws-xray-sdk-go/v2 | AWS X-Rayを使用する。 |
| 3 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### コンポーネント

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
        XRAY["github.com/aws/aws-xray-sdk-go"]:::struct
        ERR["github.com/cockroachdb/errors"]:::struct
    end

    subgraph LEG["凡例"]
        LegIf("インターフェイス"):::iface
        LegSt["構造体"]:::struct
        LegDs[("データストア")]:::struct
    end

    Biz --- DelayedTemplate
    DelayedTemplate --- SqsSdk
    Delayed --- SqsSdk
    SqsSdk --- OTHERS
    SqsSdk --- XRAY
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
| 1 | ビジネスロジック | ビジネスロジック。<br>ビジネスロジックの構造体。ビジネスロジックの関数、フィールドを使用するため、ビジネスロジック毎に実装する。 |
| 2 | Delayed | ディレード処理実行依頼機能のインターフェイス。 |
| 3 | SqsSdk | ディレード処理実行依頼機能の構造体。 |
| 4 | commoncontext | コンテキストの取得や設定をする。 |
| 5 | appConfigConfig | リソースや環境設定の設定をする。 |
| 6 | sdkhttpclient | タイムアウトやリトライ設定を行う。 |
| 7 | Logger | ロギングのインターフェイス。 |
| 8 | Uuid | uuidを取得する。 |
| 9 | MessageSource | メッセージ管理のインターフェイス。 |
| 10 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 11 | github.com/aws/aws-xray-sdk-go | AWS X-Rayを使用する。 |
| 12 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 13 | github.com/aws/aws-sdk-go-v2/service/sqs | Amazon SQSを使用する。 |
| 14 | DelayedTemplate | ディレード処理実行依頼機能のテンプレートのインターフェイス。キュー名を指定してメッセージを送信する。 |

## 機能詳細

### API仕様

ディレード処理実行依頼機能のAPI仕様を以下に示す。

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | GetSqsClient | SQSクライアントを取得する処理。 | 引数 | - | - | - |
| 1 | GetSqsClient | SQSクライアントを取得する処理。 | 戻値 | \*sqs.Client | SQSクライアント | - |
| 2 | GetDelaySeconds | メッセージ遅延時間を取得する処理。 | 引数 | - | - | - |
| 2 | GetDelaySeconds | メッセージ遅延時間を取得する処理。 | 戻値 | int64 | メッセージ遅延時間 | - |
| 3 | SendMessageSDK | メッセージを送信する。 | 引数 | \*sqs.SendMessageInput | メッセージ | - |
| 3 | SendMessageSDK | メッセージを送信する。 | 戻値 | \*sqs.SendMessageOutput | メッセージ送信結果 | - |
| 3 | SendMessageSDK | メッセージを送信する。 | 戻値 | error | エラーオブジェクト | - |
| 4 | SendToStandardQueue | 標準キューへのディレード送信処理を行う。 | 引数 | string | キュー名 | - |
| 4 | SendToStandardQueue | 標準キューへのディレード送信処理を行う。 | 引数 | any | メッセージ | - |
| 4 | SendToStandardQueue | 標準キューへのディレード送信処理を行う。 | 戻値 | error | エラーオブジェクト | - |
| 5 | SendToFIFOQueue | FIFOキューへのディレード送信処理を行う。 | 引数 | string | キュー名 | - |
| 5 | SendToFIFOQueue | FIFOキューへのディレード送信処理を行う。 | 引数 | any | メッセージ | - |
| 5 | SendToFIFOQueue | FIFOキューへのディレード送信処理を行う。 | 引数 | string | メッセージグループID | - |
| 5 | SendToFIFOQueue | FIFOキューへのディレード送信処理を行う。 | 戻値 | error | エラーオブジェクト | - |
| 6 | SendToFIFOQueueWithDedupId | FIFOキューへのディレード送信処理を行う（メッセージ重複排除IDをランダムに追加する）。 | 引数 | string | キュー名 | - |
| 6 | SendToFIFOQueueWithDedupId | FIFOキューへのディレード送信処理を行う（メッセージ重複排除IDをランダムに追加する）。 | 引数 | any | メッセージ | - |
| 6 | SendToFIFOQueueWithDedupId | FIFOキューへのディレード送信処理を行う（メッセージ重複排除IDをランダムに追加する）。 | 引数 | string | メッセージグループID | - |
| 6 | SendToFIFOQueueWithDedupId | FIFOキューへのディレード送信処理を行う（メッセージ重複排除IDをランダムに追加する）。 | 戻値 | error | エラーオブジェクト | - |

### プロパティ

本機能で使用するプロパティを以下に示す。

| No | キー（論理名） | キー（物理名） | 概要 | デフォルト値 |
| --- | --- | --- | --- | --- |
| 1 | エンドポイント（ローカル） | Y00_SQS_LOCAL_ENDPOINT | ローカル実行時のSQSのEndpoint URL。 | - |
| 2 | メッセージ遅延時間 | Y00_SQSCONFIG_DELAYSECONDS | SQS送信時のディレイ秒数。 | 3 |

## 使用例

本機能はソフトウェアフレームワーク機能の「トランザクション」機能と連携してメッセージを送信することを想定している。  
そのため、単体での呼び出しは推奨されない。

業務ロジックからは、`DelayedTemplate` を使用し、`Delayed` は直接呼び出さない。`Delayed` は、トランザクション機能がコミット時の送信やキューURLの取得に使用する。`Delayed` を直接呼び出すと、トランザクションに登録されず、コミットやロールバックの保護が効かない。  
ソフトウェアフレームワーク機能の「トランザクション」機能と連携してメッセージを送信する。  
使用例はソフトウェアフレームワーク機能の「トランザクション」機能を参照されたい。

### 標準キューへの送信

業務処理は、「トランザクション」機能の `ExecuteTransaction` の業務処理（serviceFunc）の中から呼び出す。

```golang
// (1) インポート
import (
    "kenpoapp-fw-go.git/pkg/delayed"
    "kenpoapp-fw-go.git/pkg/logging"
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

// (3) 業務処理
func (s *sampleService) Execute(exampleId string) (any, error) {
    // (4) 非同期処理の依頼メッセージを、トランザクションに追加する
    msg := NotifyMessage{ExampleId: exampleId}
    if err := s.delayedTemplate.SendToStandardQueue("example-queue", msg); err != nil {
        // 業務処理のエラーとして返却する（ExecuteTransactionがロールバックする）
        return nil, err
    }
    return nil, nil
}
```

- （1） インポートするパッケージ。
- （2） 構造体と初期化処理。`DelayedTemplate` を受け取り、業務処理で利用する。
- （3） 業務処理。`ExecuteTransaction` から呼び出される。
- （4） `SendToStandardQueue` は、メッセージをJSONに変換してトランザクションに追加する。実際の送信は、コミット時に行われる。

### FIFOキューへの送信

FIFOキューでは、メッセージグループIDを指定する。同じグループ内のメッセージは、順序が保証される。

```golang
// (1) 同じメッセージグループ内で順序を保証する
if err := s.delayedTemplate.SendToFIFOQueue("example-queue.fifo", msg, exampleId); err != nil {
    return nil, err
}

// (2) メッセージ重複排除IDをランダムに付与して送信する
if err := s.delayedTemplate.SendToFIFOQueueWithDedupId("example-queue.fifo", msg, exampleId); err != nil {
    return nil, err
}
```

- （1） メッセージグループIDには、業務で順序を揃えたい単位（ここでは `exampleId`）を指定する。
- （2） 重複排除IDは、テンプレートがランダムに付与する。キュー名は、FIFOキューの名前（`.fifo` で終わる）を指定する。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

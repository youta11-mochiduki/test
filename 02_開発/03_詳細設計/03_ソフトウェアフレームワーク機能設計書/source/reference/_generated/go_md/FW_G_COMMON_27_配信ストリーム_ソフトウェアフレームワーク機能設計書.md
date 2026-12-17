# ソフトウェアフレームワーク機能設計書（FW_G_COMMON_27：配信ストリーム）

## 機能概要

### 概要

Data Firehoseにストリームデータを送信する機能を提供する。

### 前提条件

前提条件を以下に示す。

- commoncontextにcontextが設定されていること。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/aws/aws-lambda-go | AWSのLambda機能を使用する。 |
| 2 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 3 | github.com/aws/aws-xray-sdk-go/v2 | AWS X-Rayを使用する。 |
| 4 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### コンポーネント

#### コンポーネント図

コンポーネントの相関図を以下に示す。

![](images/firehose_component.png)  
firehose（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | ビジネスロジック。<br>ビジネスロジックの構造体。ビジネスロジックの関数、フィールドを使用するため、ビジネスロジック毎に実装する。 |
| 2 | Firehose | 配信ストリームのインターフェース。 |
| 3 | firehoseImpl | 配信ストリームの構造体。 |
| 4 | sdkhttpclient | SDKを使用する際のHTTP通信の設定をする。 |
| 5 | Config | リソースオブジェクトの設定をする。 |
| 6 | github.com/aws/aws-lambda-go | Lambdaと連携する。 |
| 7 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 8 | github.com/aws/aws-xray-sdk-go | AWS X-Rayを使用する。 |
| 9 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

## 機能詳細

### API仕様

配信ストリームのAPI使用を以下に示す。

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | PutRecordBatchSdk | KinesisFirehoseのPutRecordBatchAPIのオペレーションを実行する。 | 引数 | context.Context | コンテキストオブジェクト | リクエストの状態管理やキャンセル、タイムアウトなどの制御情報を保持するオブジェクト。 |
| 1 | PutRecordBatchSdk | KinesisFirehoseのPutRecordBatchAPIのオペレーションを実行する。 | 引数 | \*firehose.PutRecordBatchInput | レコードバッチインプット | 複数のレコードデータをまとめて処理するための入力情報。 |
| 1 | PutRecordBatchSdk | KinesisFirehoseのPutRecordBatchAPIのオペレーションを実行する。 | 戻値 | \*firehose.PutRecordBatchOutput | レコード一括登録結果情報 | 実行結果。 |
| 1 | PutRecordBatchSdk | KinesisFirehoseのPutRecordBatchAPIのオペレーションを実行する。 | 戻値 | error | エラーオブジェクト | 発生したエラー情報。 |
| 2 | GunzipCloudwatchLogsData | ログデータの解凍処理を実行する。 | 引数 | \[\]byte | Kinesisレコードデータ | KinesisRecordのデータ。 |
| 2 | GunzipCloudwatchLogsData | ログデータの解凍処理を実行する。 | 戻値 | events.CloudwatchLogsData | CloudWatchログデータ | 解凍後のログデータ。 |
| 2 | GunzipCloudwatchLogsData | ログデータの解凍処理を実行する。 | 戻値 | error | エラーオブジェクト | 発生したエラー情報。 |

### プロパティ

本機能で使用するプロパティを以下に示す。

| No | キー（論理名） | キー（物理名） | 概要 | デフォルト値 |
| --- | --- | --- | --- | --- |
| 1 | エンドポイント（ローカル） | Y00_FIREHOSE_LOCAL_ENDPOINT | ローカル環境で使用するエンドポイント。 | - |

## 使用例

使用例を以下に示す。

初期化処理

```golang
// 業務の初期化処理
func initBiz(ac component.ApplicationContext) handler.SimpleControllerFunc {
    // omitted

    // ビジネスロジックの作成（1）
    sampleService, err := appfirehose.NewFirehose(commoncontext.GetContext(), ac.GetApConfig())

    // omitted
}
```

- （1） ビジネスロジック初期化時に、componentから配信ストリーム機能を取得し、ビジネスロジックで利用できる状態にする

ビジネスロジック

```golang
package service

// インポート（1）
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/firehose"
)

type SampleService interface {
    Execute(event events.KinesisFirehoseEvent) (events.KinesisFirehoseResponse, error)
}

// ビジネスロジック構造体の定義
type sampleServiceImpl struct {
    log            logging.Logger
    apconfig       apconfig.Config
    message        appbasemsg.MessageSource
    firehoseClient appfirehose.Firehose
}

// 初期化処理（2）
func New(log logging.Logger, apconfig apconfig.Config, message appbasemsg.MessageSource, firehoseClient appfirehose.Firehose) SampleService {
    return &sampleServiceImpl{
        log:            log,
        apconfig:       apconfig,
        message:        message,
        firehoseClient: firehoseClient,
    }
}

// 業務処理（3）
func (lt *sampleService) Execute(event events.KinesisFirehoseEvent) (events.KinesisFirehoseResponse, error) {

    // ommited

    // 送信を実施する（4）
    error := s.putRecordsToFirehoseStream(ctx, streamName, rebyteArray, attemptsMade)

    // ommited
}
```

- （1） インポートするパッケージ。
- （2） ビジネスロジック構造体の初期化処理、配信ストリーム機能を受け取りフィールドにセットする。
- （3） ビジネスロジックの実行処理。
- （4） 送信の実施。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

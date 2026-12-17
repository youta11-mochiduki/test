# ソフトウェアフレームワーク機能設計書（FW_G_COMMON_05：ストリーム処理AP実行制御（Streams））

## 機能概要

### 概要

起動契機がDynamoDB StreamsまたはKinesis Data Streamsの場合に、Lambdaで該当のビジネスロジックを実行し応答を返却する一連の制御機能を提供する。

### 前提条件

前提条件を以下に示す。

オンラインAP実行制御（API Gateway）参照。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### コンポーネント

#### コンポーネント図

コンポーネントの相関図を以下に示す。

オンラインAP実行制御（API Gateway）参照。

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

オンラインAP実行制御（API Gateway）参照。

## 機能詳細

### API仕様

ストリーム処理AP実行制御（Streams）のAPI仕様を以下に示す。

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | SimpleLambdaHandlerGenericFuncAdapter | 汎用ハンドラ ※1を実行するSimpleLambdaHandlerFuncを、指定の型パラメータでイベントデータを受け取れるジェネリック関数に変換。 | 引数 | SimpleLambdaHandlerFunc | ハンドラ関数 | 汎用ハンドラ ※1を表す関数。 |
| 1 | SimpleLambdaHandlerGenericFuncAdapter | 汎用ハンドラ ※1を実行するSimpleLambdaHandlerFuncを、指定の型パラメータでイベントデータを受け取れるジェネリック関数に変換。 | 戻値 | SimpleLambdaHandlerGenericFunc\[T\] | ジェネリック関数 | - |
| 2 | Handle | 汎用ハンドラ ※1を実行。 | 引数 | SimpleControllerFunc | その他トリガーのController用実行関数 | - |
| 2 | Handle | 汎用ハンドラ ※1を実行。 | 戻値 | SimpleLambdaHandlerFunc | ハンドラ関数 | 汎用ハンドラ ※1を表す関数。 |

インタセプタのAPI仕様はオンラインAP実行制御（API Gateway）参照。  
※1：APIGatewayサービス、SQSサービス以外のAWSサービスが起動契機の場合、固有のハンドラではなく、汎用的に扱えるハンドラを利用する。

### プロパティ

本機能で使用するプロパティを以下に示す。  
なし。

### インタセプタについて

ストリーム処理AP実行制御（Streams）のインタセプタについて以下に示す。  
オンラインAP実行制御（API Gateway）参照。

## 使用例

使用例を以下に示す。

初期化処理（メイン）

```golang
package main

// インポート（1）
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/component"
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/handler"

    "github.com/aws/aws-lambda-go/events"
    "github.com/aws/aws-lambda-go/lambda"
)

var lambdaHandler handler.SimpleLambdaHandlerFunc

// 業務の初期化処理
func init() {

    // ApplicationContextの作成（2）
    ac := component.NewApplicationContext()

    // 業務の初期化処理実行（3）
    simpleControllerFunc := initBiz(ac)
    
    // ハンドラ関数の作成（4）
    simpleLambdaHandler := ac.GetSimpleLambdaHandler()
    lambdaHandler = simpleLambdaHandler.Handle(simpleControllerFunc)
}

// Main関数
func main() {
    // ストリーム処理用Lambdaハンドラ関数で開始（5）
    lambda.Start(handler.SimpleLambdaHandlerGenericFuncAdapter[events.DynamoDBEvent](lambdaHandler))
}
```

- （1） インポートするパッケージ。
- （2） 各種コンポーネントを読み込む。
- （3） 読み込んだコンポーネントを元に業務の初期化処理を実行する。
- （4） ストリーム処理AP実行制御用のハンドラ関数を作成する。
- （5） （4）で作成したハンドラ関数でLambdaを開始する。

初期化処理（ビジネスロジック）

```golang
package service

func initBiz(ac component.ApplicationContext) handler.SimpleControllerFunc {
    // omitted

    // ビジネスロジックの作成（1）
    sampleService := service.New(ac.GetLogger(), ac.GetApConfig(), sampleRepositorySQS)

    // コントローラの作成（2）
    sampleController := controller.New(ac.GetLogger(), ac.GetTransactionManager(), ac.GetIdempotencyManager(), sampleService)

    // ハンドラインタセプタの作成（3）
    interceptor := ac.GetInterceptor()

    // ハンドラインタセプタ経由でコントローラの関数を呼び出し
    return interceptor.SimpleHandle(sampleController.Execute)
}
```

- （1） ビジネスロジックの初期化。
- （2） コントローラの初期化。
- （3） ハンドラインタセプタの取得。<br>インタセプタの詳細は「オンラインAP実行制御（API Gateway）」を参照。

コントローラ

```golang
package controller

// インポート（1）
import (
    "github.com/cockroachdb/errors"
    "github.com/aws/aws-lambda-go/events"
    myerrors "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/errors"
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/handler"
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/logging"
    "gitlab.ere.cicd.local/architecture-team/dynamodbstreams-lambda-template.git/internal/pkg/message"
)

// Execute implements TodoSimpleController.
func (c *todoSimpleControllerImpl) Execute(ctx context.Context, input any) (any, error) {

    var response events.DynamoDBEventResponse

    // 型アサーション
    if e, ok := input.(events.DynamoDBEvent); ok {

        // panicが起こった場合は上位ハンドラでハンドリングする。

        // 処理レコードの総数を出力。
        c.log.Debug("Records sum: %d", len(e.Records))

        // ストリームレコードの繰り返し処理（2）
        for _, record := range e.Records {

            // EventIDをログの出力に追加。
            handler.SetLogInfo(c.log, ctx, handler.EVENT_ID, record.EventID)

            // ProcessIdempotencyの引数としてidsを渡す。
            // idsは、重複チェックのキーとして使用する。
            // idsは、トリガーとなるAWSサービス名を含むストリーム名とイベントIDで構成すること。
            // AWSサービス名（以下例：DDBS)を含めているのは、重複チェックで使用するテーブルが複数のAWSサービスで共有されるため。
            // 重複チェック（3）
            _, err := c.idempotencyManager.ProcessIdempotency(func() (any, error) {
                //サービスの呼び出し（4）
                return c.doService(ctx, record)
            }, "DDBS", getStreamID(record))
            if err != nil {
                // 処理中のレコードで異常の処理（5）
                logging.LogError(c.log, err)

                // 各レコードのエラー時は戻り値にエラーを設定するとすべて失敗扱いになるため、戻り値にエラーを返さないこと。
                // BatchItemFailuresのDynamoDBBatchItemFailureのItemIdentifierに処理中のcurRecordSequenceNumberを設定することで処理中のレコードから再試行となる。
                response.BatchItemFailures = append(response.BatchItemFailures, events.DynamoDBBatchItemFailure{ItemIdentifier: record.Change.SequenceNumber})
                return response, nil
            }
        }
    } else {
        // 型アサーションに失敗した場合、エラーを返す。
        err := myerrors.NewSystemError(errors.New("type asertion error"), message.E_EX_9004)

        // 型アサーション失敗時のエラーハンドリング（６）
        return nil, err
    }
    // 正常の場合、nilを返す。
    // BatchItemFailuresのDynamoDBBatchItemFailureに""（空）を設定することでバッチすべてが成功となる。
    return response, nil
}

// doService は、サービスの実行を行います。
func (c *todoSimpleControllerImpl) doService(ctx context.Context, record events.DynamoDBEventRecord) (any, error) {
    // omitted
}
```

- （1） インポートするパッケージ。
- （2） ストリームレコードをコントローラで繰り返す。
- （3） 重複チェックを実行する。
- （4） サービスを呼び出し実行する。
- （5） BatchItemFailuresのDynamoDBBatchItemFailureのItemIdentifierに処理中のcurRecordSequenceNumberを設定することで処理中のレコードから再試行させる。<br>詳細については以下を参照されたい。<br><https://docs.aws.amazon.com/ja_jp/lambda/latest/dg/services-ddb-batchfailurereporting.html>
- （6） エラーを返却することによりバッチ全体を失敗させる。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

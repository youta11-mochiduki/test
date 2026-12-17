# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_01：オンラインAP実行制御（API Gateway））

## 機能概要

### 概要

起動契機がAPI Gatewayの場合に、外部のサーバからのAPI処理要求に対して、Lambdaで該当のビジネスロジックを実行し応答を返却する一連の制御機能を提供する。

### 前提条件

前提条件を以下に示す。

- AP実行制御のセットアップ  
  コールドスタート時に機能（メイン）の初期化処理が呼ばれ、Ginエンジンを生成してHTTPサーバとして待ち受ける。API GatewayのリクエストはLambda Web Adapter（LWA）がHTTPリクエストに変換して転送する。  
  初期化処理ではハンドラ、AP実行制御、サービスのセットアップ処理を呼び出すこと。  
  また、セットアップ処理はコールドスタート時のみ呼び出される。

- AP実行制御のハンドラ  
  AP実行制御のハンドラを介しサービスが呼び出されるため機能（ハンドラ）からAP実行制御のハンドラを呼び出すこと。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ | 説明 |
| --- | --- | --- |
| 1 | github.com/aws/aws-lambda-go | AWSのLambda機能を使用する。 |
| 2 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを利用する。 |
| 3 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 4 | github.com/gin-contrib/cors | Ginフレームワーク用のCORS（クロスオリジンリソースシェアリング）ミドルウェアを提供する。 |
| 5 | github.com/gin-gonic/gin | HTTP Webフレームワーク（Ginフレームワーク）本体。 |
| 6 | AWS Lambda Web Adapter | Lambda拡張機能（Goモジュールではない）。API GatewayのリクエストをHTTPリクエストに変換し、Ginサーバへ転送する。Dockerイメージに配置、またはzip+Layerで配布する。 |

### コンポーネント

#### コンポーネント図

コンポーネントの相関図を以下に示す。

```mermaid
flowchart LR
    subgraph LEGEND["凡例"]
        LegendIf("インターフェイス"):::iface
        LegendSt["構造体"]:::struct
    end

    subgraph C1[" "]
        direction TB
        subgraph FUNC["機能"]
            Main["メイン"]
            subgraph HDLR["ハンドラ"]
                Handler["（Handler）"]:::struct
            end
        end

        subgraph BL["業務ロジック"]
            subgraph SVC["サービス"]
                Biz["ビジネスロジック"]:::struct
            end
        end
    end

    subgraph FW["ソフトウェアフレームワーク機能"]
        direction TB
        subgraph HANDLER["handler"]
            direction TB
            Interceptor("HandlerInterceptor"):::iface
            API["APILambdaHandler"]:::struct
            Async["AsyncLambdaHandler"]:::struct
            Simple["SimpleLambdaHandler"]:::struct
        end

        subgraph OTHERS["本機能以外のソフトウェアフレームワーク機能群"]
            direction LR
            subgraph COL1[" "]
                direction TB
                subgraph PkgEntity["entity"]
                    QueueMessageId["QueueMessageId"]:::struct
                    DuplicationCheck["DuplicationCheck"]:::struct
                end
                PkgCommonContext["commoncontext"]:::struct
                PkgEnv["env"]:::struct
                subgraph PkgLogging["logging"]
                    Logger("Logger"):::iface
                end
                subgraph PkgMessage["message"]
                    Message["Message"]:::struct
                end
            end
            subgraph COL2[" "]
                direction TB
                subgraph PkgAppConfig["apconfig"]
                    AppConfigConfig["appConfigConfig"]:::struct
                end
                subgraph PkgApi["api"]
                    ErrorResponses("ErrorResponses"):::iface
                    ApiResponseFormatter("ApiResponseFormatter"):::iface
                end
                PkgIdempotency["idempotency"]:::struct
                subgraph PkgTransaction["transaction"]
                    Transaction("Transaction"):::iface
                    MessageManager("MessageManager"):::iface
                end
            end
            COL1 ~~~ COL2
        end
    end

    subgraph OSS["OSS"]
        direction TB
        OSS1["github.com/aws/aws-lambda-go"]:::struct
        OSS2["github.com/aws/aws-sdk-go-v2"]:::struct
        OSS3["github.com/cockroachdb/errors"]:::struct
        OSS4["github.com/gin-contrib/cors"]:::struct
        OSS5["github.com/gin-gonic/gin"]:::struct
    end

    subgraph LAMBDA["AWS Lambda実行環境"]
        direction TB
        APIGW["API Gateway"]:::struct
        LWA["AWS Lambda Web Adapter（Lambda拡張）"]:::struct
    end

    Handler --- Interceptor
    Interceptor --- API
    Interceptor --- Async
    Interceptor --- Simple
    Biz --- Simple
    OTHERS --- Simple
    Simple --- OSS
    APIGW --> LWA
    LWA -->|HTTP転送| API

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style HANDLER fill:#cce5ff,stroke:#000000
    style FW fill:#ffffff,stroke:#000000
    style COL1 fill:none,stroke:none
    style COL2 fill:none,stroke:none
```

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | （Handler） | ハンドラ。<br>直接サービスを呼び出すのではなく、各種AP実行制御のハンドラを介してサービスを呼び出す。 |
| 2 | ビジネスロジック | ビジネスロジック。<br>ビジネスロジックの構造体。ビジネスロジックの関数、フィールドを使用するため、ビジネスロジック毎に実装する。 |
| 3 | HandlerInterceptor | ハンドラからサービスを呼び出す際に、集約例外ハンドリングなどの共通の前後処理を実行するインタセプタ。 |
| 4 | APILambdaHandler | API Gatewayトリガのリクエストを処理するハンドラ。<br>インタセプタから呼び出され、Lambda Web Adapter（LWA）経由で転送されたHTTPリクエストをGinフレームワークで処理する。 |
| 5 | AsyncLambdaHandler | SQSトリガのLambdaハンドラ。<br>インタセプタから呼び出され、メッセージIDの重複チェックやメッセージ処理を行うサービスを呼び出す。<br>※ディレード処理AP実行制御（SQS）で使用。 |
| 6 | SimpleLambdaHandler | その他を実行契機とするLambdaハンドラ。<br>インタセプタから呼び出され、各種業務サービスを呼び出す。<br>※バッチAP実行制御（EventBridge）、フロー処理AP実行制御（Step Functions）、ストリーム処理AP実行制御（Streams）で使用。 |
| 7 | QueueMessageId | AsyncLambdaHandlerで使用され、受信したメッセージに紐づくメッセージID、メッセージステータスのチェックに使用される。<br>処理が完了したメッセージを重複して処理しないようにするためにも使用される。 |
| 8 | DuplicationCheck | SimpleLambdaHandlerで使用され、処理が重複実行されないようにする。 |
| 9 | commoncontext | コンテキストの取得や設定をする。<br>APILambdaHandler：LWAが付与するヘッダ（x-amzn-request-context・x-amzn-lambda-context）から取得した情報を用いて関数を実行する。<br>SimpleLambdaHandler：既定のコンテキストを用いて関数を実行する。<br>AsyncLambdaHandler：メッセージIDの重複チェックとメッセージ処理に使用する。 |
| 10 | env | Ginフレームワークの実行環境に関する情報を管理する。<br>本番相当の動作環境では「gin.ReleaseMode」を設定し、それ以外の動作環境では「gin.DebugMode」を設定する。 |
| 11 | Logger | 開始ログ、終了ログ、エラーログを出力するために使用される。 |
| 12 | Message | ログ出力時のメッセージを取得するために使用される。 |
| 13 | appConfigConfig | Ginフレームワークの実行環境に関する設定情報を管理する。 |
| 14 | ErrorResponses | APILambdaHandlerで使用され、APIのエラーレスポンス定義を管理する。 |
| 15 | ApiResponseFormatter | APILambdaHandlerで使用され、レスポンスデータを成形する。 |
| 16 | idempotency | SimpleLambdaHandlerで使用され、処理の冪等性を担保する。 |
| 17 | Transaction | AsyncLambdaHandlerで使用され、メッセージ処理時のトランザクション管理を行う。 |
| 18 | MessageManager | AsyncLambdaHandlerで使用され、メッセージIDの重複チェックやメッセージ処理を行う。 |
| 19 | github.com/aws/aws-lambda-go | Lambdaと連携する。 |
| 20 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 21 | github.com/cockroachdb/error | エラーにデバッグ情報やスタック情報を追加する。 |
| 22 | github.com/gin-contrib/cors | Ginフレームワーク用のCORSミドルウェアを使用する。 |
| 23 | github.com/gin-gonic/gin | Ginフレームワークを使用する。 |
| 24 | AWS Lambda Web Adapter | API GatewayのリクエストをHTTPリクエストに変換し、Ginサーバへ転送するLambda拡張機能を使用する。 |

## 機能詳細

### API仕様

オンラインAP実行制御のAPI仕様を以下に示す。

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | GetDefaultGinEngine | Ginフレームワークのエンジンインスタンスを生成し、各種ミドルウェアを設定して返却する。 | 引数 | api.ErrorResponses | エラー応答情報 | エラーレスポンスのインターフェイス。エラー時、業務側でレスポンスを生成するため、エラー用のインターフェイスを渡す。 |
| 1 | GetDefaultGinEngine | Ginフレームワークのエンジンインスタンスを生成し、各種ミドルウェアを設定して返却する。 | 引数 | corsCofig | CORS設定 | CORS設定がある場合、CORSミドルウェアを設定する。 |
| 1 | GetDefaultGinEngine | Ginフレームワークのエンジンインスタンスを生成し、各種ミドルウェアを設定して返却する。 | 戻値 | \*gin.Engine | Ginエンジン | ミドルウェアが設定されたGinエンジンを返却する。 |
| 2 | Handle | API Gatewayのリクエスト（LWA経由）を処理するハンドラを生成し、エラーハンドリング・ロギングを行う。 | 引数 | \*gin.Engine | Ginエンジン | GetDefaultGinEngineで生成したGinエンジン。 |
| 2 | Handle | API Gatewayのリクエスト（LWA経由）を処理するハンドラを生成し、エラーハンドリング・ロギングを行う。 | 引数 | api.ErrorResponses | エラー応答情報 | エラーレスポンスのインターフェイス。APIのエラーレスポンス定義。 |
| 2 | Handle | API Gatewayのリクエスト（LWA経由）を処理するハンドラを生成し、エラーハンドリング・ロギングを行う。 | 戻値 | http.Handler | HTTPハンドラ | LWA経由で転送されたHTTPリクエストを処理するハンドラ。http.ListenAndServeに渡して待ち受けを開始する。 |
| 3 | Handle<br>（インタセプタ用関数） | ControllerFuncの前後でインタセプタ処理（ログ・設定リロード・エラーハンドリング）を実行し、gin.HandlerFuncを返す。 | 引数 | ControllerFunc | コントローラ関数 | コントローラ本体の関数。 |
| 3 | Handle<br>（インタセプタ用関数） | ControllerFuncの前後でインタセプタ処理（ログ・設定リロード・エラーハンドリング）を実行し、gin.HandlerFuncを返す。 | 戻値 | gin.HandlerFunc | Ginフレームワークハンドラ関数 | Ginフレームワーク用のハンドラ関数。 |

#### http.Handlerのシグニチャ

API Gatewayのリクエストを処理するハンドラ（APILambdaHandlerのHandleが返す値）は、標準の `http.Handler` インタフェースとする。

```golang
type Handler interface {
    ServeHTTP(w http.ResponseWriter, r *http.Request)
}
```

引数

- http.ResponseWriter
    - レスポンスを書き出すオブジェクト。
- *http.Request
    - LWAが転送したHTTPリクエスト。API Gatewayのリクエスト情報とLambdaの呼び出し情報は、LWAが付与するヘッダ（x-amzn-request-context・x-amzn-lambda-context）から取得する。

戻り値

- なし。レスポンスは、第一引数のhttp.ResponseWriterに書き出す。

### プロパティ

本機能で使用するプロパティを以下に示す。

| No | キー（論理名） | キー（物理名） | 概要 | デフォルト値 |
| --- | --- | --- | --- | --- |
| 1 | GINデバッグモード設定フラグ | Y00_GIN_DEBUG_MODE | デバッグモードの設定フラグ。trueの場合はデバッグモード、falseの場合はリリースモードになる。 | 設定なし（false） |

### インタセプタについて

コントローラ関数（APIの本体処理）の前後で共通処理を挟み、コードの重複を防ぎ、保守性・可読性を高めることを目的としてインタセプタを提供する。

- 主な処理内容

  1.  実行関数名・開始時刻のログ出力

  2.  設定情報（Config）の最新リロード

  3.  コントローラ本体の実行

  4.  エラー発生時の集約的なログ出力・エラーハンドリング

  5.  実行終了時刻のログ出力

  6.  処理結果の格納（同期APIの場合）

## 使用例

使用例を以下に示す。

初期化処理（メイン）

```golang
package main

import (
    "net/http"
    "os"

    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/component" //（1）
)

var httpHandler http.Handler

// コールドスタート時の初期化処理
func init() {
    
    ac := component.NewApplicationContext() //（2）
    apiLambdaHandler := ac.GetAPILambdaHandler() //（3）
    errorResponse := NewErrorResponsesImpl(ac.GetMessageSource())
    r := apiLambdaHandler.GetDefaultGinEngine(errorResponse, nil) //（4）

    // 業務の初期化処理実行
    initBiz(ac, r)

    // HTTPハンドラの作成
    httpHandler = apiLambdaHandler.Handle(r, errorResponse) //（5）
}

// Main関数
func main() {
    port := os.Getenv("AWS_LWA_PORT") // 未設定時は8080
    if port == "" {
        port = "8080"
    }
    // LWAはこのポートにリクエストを転送する
    if err := http.ListenAndServe(":"+port, httpHandler); err != nil {
        panic(err)
    }
}
```

- （1） アプリケーションの共通コンポーネントを提供するパッケージをインポート。HTTPサーバの起動には標準のnet/httpを使用する。
- （2） アプリケーション全体の設定や依存関係を管理するApplicationContextを生成。
- （3） ApplicationContextからAPI Gateway（LWA経由）用のハンドラ管理オブジェクトを取得。
- （4） エラーレスポンス定義を渡して、Ginエンジン（HTTPルーティングの基盤）を生成。CORS設定は省略（nil）。
- （5） 生成したGinエンジンとエラーレスポンス定義を渡して、APIハンドラのHandle関数でHTTPハンドラを生成。
- （6） AWS_LWA_PORT（未設定時は8080）で待ち受けを開始する。LWAは起動後のreadiness checkが通るまでリクエストを転送しないため、初期化処理はこの待ち受け開始前に完了している。

初期化処理（ビジネスロジック）

```golang
package main

import (
    "github.com/gin-gonic/gin"
    "gitlab.ere.cicd.local/architecture-team/apigw-lambda-template.git/internal/app/controller"
    "gitlab.ere.cicd.local/architecture-team/apigw-lambda-template.git/internal/app/service"
    "gitlab.ere.cicd.local/architecture-team/apigw-lambda-template.git/internal/pkg/message"
    "gitlab.ere.cicd.local/architecture-team/apigw-lambda-template.git/internal/pkg/repository"
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/component"  //（1）
)

// 業務の初期化処理
func initBiz(ac component.ApplicationContext, r *gin.Engine) {
    
    err := ac.GetMessageSource().LoadMessage(message.Messages_yaml, message.MsgIdMappingBinary)
    if err != nil {
        panic(err)
    }

    ac.GetLogger().SetOutputRequestData(true)

    sampleRepositoryDB := repository.NewSampleRepositoryForDynamoDB(ac.GetDynamoDBAccessor(), ac.GetDynamoDBTemplate(), ac.GetLogger(), ac.GetUuid())
    sampleService := service.New(ac.GetLogger(), ac.GetApConfig(), sampleRepositoryDB, sampleRepositorySQS)
    sampleController := controller.New(ac.GetLogger(), ac.GetTransactionManager(), sampleService)
    interceptor := ac.GetInterceptor() //（2）

    // GinによるURLマッピング
    // ハンドラインタセプタ経由でコントローラの関数を呼び出し
    v1 := r.Group("/sample-api/v1")
    {
        v1.GET("/sample/:sample_id", interceptor.Handle(sampleController.Find)) //（3）
    }
}
```

- （1） アプリケーションの共通コンポーネント（ログ、設定、DBアクセス等）を提供するパッケージをインポート。
- （2） インタセプタ（共通前後処理を行うミドルウェア）をApplicationContextから取得。
- （3） インタセプタを通してコントローラのFind関数を呼び出すよう、Ginフレームワークのルーティングを設定。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

### Lambda Web Adapterの設定

API Gatewayのリクエストを受けるため、Lambda Web Adapter（LWA）を使用する。LWAに関する設定を以下に示す。

| No | 設定項目 | 内容 |
| --- | --- | --- |
| 1 | LWAの配置 | Dockerイメージの場合は`COPY --from=public.ecr.aws/awsguru/aws-lambda-adapter:1.1.0 /lambda-adapter /opt/extensions/lambda-adapter`で配置する。zipの場合はLambda Layerとして追加する。 |
| 2 | AWS_LWA_PORT | アプリケーションの待ち受けポート。未設定時は8080。Ginサーバはこのポートで待ち受ける。 |
| 3 | readiness check | 既定は「GET /」で、100〜499の応答を正常とみなす。Ginは未定義パスで404を返すが、正常として扱われる。 |
| 4 | AWS_LWA_REMOVE_BASE_PATH | API Gatewayのステージ名などがパスに含まれる場合に設定する。要否は実機で確認する。 |

LWAは以下のHTTPヘッダを付与する。業務側はこれらのヘッダからAPI Gatewayのリクエスト情報とLambda呼び出し情報を取得できる。

- `x-amzn-request-context`: API Gatewayのリクエストコンテキスト（JSON）。
- `x-amzn-lambda-context`: Lambda呼び出し情報（JSON）。

### エラーレスポンスの設定

業務の初期化処理時に生成されたエラーレスポンスをGetDefaultGinEngine関数およびHandle関数に渡すことで、APIのエラーレスポンス定義を設定できる。 実際にエラーとなったときは渡されたエラーレスポンスが設定される。 そのような仕組みとしているため、エラーレスポンスの設定は業務毎にカスタマイズが可能となる。

### CORSの設定

業務の初期化処理時に生成されたCORS設定をGetDefaultGinEngine関数に渡すことで、CORSミドルウェアを設定できる。 CORS設定が不要な場合はnilを渡すことでCORSミドルウェアの設定を省略できる。 実際にCORSミドルウェアが設定されると、APIのレスポンスにCORSヘッダが付与される。 そのような仕組みとしているため、CORS設定は業務毎にカスタマイズが可能となる。

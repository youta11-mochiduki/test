# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_01：オンラインAP実行制御（Amazon API Gateway））

## 機能概要

### 概要

起動契機がAPI Gatewayの場合に、外部のサーバからのAPI処理要求に対して、Lambdaで該当のビジネスロジックを実行し応答を返す一連の制御機能を提供する。

### 前提条件

前提条件を以下に示す。

- AP実行制御のセットアップ  
  コールドスタート時に機能（メイン）の初期化処理を実行し、Ginエンジンを生成してHTTPサーバとして待ち受ける。API GatewayのリクエストはLambda Web Adapter（LWA）がHTTPリクエストに変換して転送する。  
  初期化処理では、ハンドラ、AP実行制御、サービスのセットアップ処理を呼び出すこと。セットアップ処理は、コールドスタート時にだけ実行される。

- AP実行制御のハンドラ  
  サービスはAP実行制御のハンドラを介して呼び出されるため、機能（ハンドラ）からAP実行制御のハンドラを呼び出すこと。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| Ginエンジンの生成 | APILambdaHandler.GetDefaultGinEngine(api.ErrorResponses, \*cors.Config) \*gin.Engine | Ginエンジンを生成し、各種ミドルウェアを設定して返す。詳細は「[APILambdaHandler.GetDefaultGinEngine](#apilambdahandlergetdefaultginengine)」を参照。 |
| HTTPハンドラの生成 | APILambdaHandler.Handle(\*gin.Engine, api.ErrorResponses) http.Handler | LWA経由で転送されたAPI Gatewayのリクエストを処理するHTTPハンドラを生成する。詳細は「[APILambdaHandler.Handle](#apilambdahandlerhandle)」を参照。 |
| インタセプタ処理 | HandlerInterceptor.Handle(ControllerFunc) gin.HandlerFunc | コントローラ関数の前後でインタセプタ処理を実行するGinのハンドラ関数を返す。詳細は「[HandlerInterceptor.Handle](#handlerinterceptorhandle)」を参照。 |

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを利用する。 |
| 2 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 3 | github.com/gin-contrib/cors | Ginフレームワーク用のCORS（クロスオリジンリソースシェアリング）ミドルウェアを提供する。 |
| 4 | github.com/gin-gonic/gin | HTTP Webフレームワーク（Ginフレームワーク）本体。 |
| 5 | AWS Lambda Web Adapter | Lambda拡張機能（Goモジュールではない）。API GatewayのリクエストをHTTPリクエストに変換し、Ginサーバへ転送する。Dockerイメージに配置するか、zipとLayerで配布する。 |
| 6 | net/http（Go標準） | HTTPサーバとして待ち受け、LWAから転送されたリクエストを受け付ける。 |

### コンポーネント構成

#### コンポーネント図

コンポーネントの相関図を以下に示す。

```mermaid
flowchart LR
    subgraph LEGEND["凡例"]
        LegendIf("インタフェース"):::iface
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
                PkgSdkHttpClient["sdkhttpclient"]:::struct
            end
            COL1 ~~~ COL2
        end
    end

    subgraph OSS["OSS"]
        direction TB
        OSS2["github.com/aws/aws-sdk-go-v2"]:::struct
        OSS3["github.com/cockroachdb/errors"]:::struct
        OSS4["github.com/gin-contrib/cors"]:::struct
        OSS5["github.com/gin-gonic/gin"]:::struct
    end

    subgraph AWS["AWSサービス"]
        direction TB
        APIGW["API Gateway"]:::struct
    end

    subgraph LAMBDA["AWS Lambda実行環境"]
        direction TB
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
| 1 | （Handler） | ハンドラ。<br>サービスを直接呼び出さず、各種AP実行制御のハンドラを介してサービスを呼び出す。 |
| 2 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 3 | HandlerInterceptor | ハンドラからサービスを呼び出す際に、集約例外ハンドリングなどの共通の前後処理を実行するインタセプタ。 |
| 4 | APILambdaHandler | API Gatewayトリガのリクエストを処理するハンドラ。<br>インタセプタから呼び出され、Lambda Web Adapter（LWA）経由で転送されたHTTPリクエストをGinフレームワークで処理する。 |
| 5 | AsyncLambdaHandler | SQSトリガのLambdaハンドラ。<br>インタセプタから呼び出され、メッセージIDの重複チェックやメッセージ処理を行うサービスを呼び出す。<br>※ディレード処理AP実行制御（Amazon SQS）で使用。 |
| 6 | SimpleLambdaHandler | その他を実行契機とするLambdaハンドラ。<br>インタセプタから呼び出され、各種業務サービスを呼び出す。<br>※バッチAP実行制御（Amazon EventBridge Scheduler）で使用。 |
| 7 | QueueMessageId | AsyncLambdaHandlerが、受信したメッセージに紐づくメッセージIDとメッセージステータスの確認に使用する。<br>処理が完了したメッセージを重複して処理しないためにも使用する。 |
| 8 | DuplicationCheck | コントローラ（Controller）からProcessIdempotencyを呼び出し、処理が重複実行されないようにする。 |
| 9 | commoncontext | コンテキストの取得や設定をする。<br>APILambdaHandler：LWAが付与するヘッダ（x-amzn-request-context・x-amzn-lambda-context）のJSONを、encoding/jsonでソフトウェアフレームワーク独自の構造体に読み込み、その情報を用いて関数を実行する。<br>SimpleLambdaHandler：既定のコンテキストを用いて関数を実行する。<br>AsyncLambdaHandler：メッセージIDの重複チェックとメッセージ処理に使用する。 |
| 10 | env | Ginフレームワークの実行環境に関する情報を管理する。<br>本番相当の動作環境では「gin.ReleaseMode」を設定し、それ以外の動作環境では「gin.DebugMode」を設定する。 |
| 11 | Logger | 開始ログ、終了ログ、エラーログを出力する。 |
| 12 | Message | ログ出力時のメッセージを取得する。 |
| 13 | appConfigConfig | プロパティ管理の構造体。インタセプタが設定のリロードに使用する。 |
| 14 | ErrorResponses | APILambdaHandlerで使用し、APIのエラーレスポンス定義を管理する。 |
| 15 | ApiResponseFormatter | APILambdaHandlerで使用し、レスポンスデータを成形する。 |
| 16 | idempotency | コントローラ（Controller）で使用し、処理の冪等性を担保する。 |
| 17 | Transaction | AsyncLambdaHandlerで使用し、メッセージ処理時のトランザクション管理を行う。 |
| 18 | MessageManager | AsyncLambdaHandlerで使用し、メッセージIDの重複チェックやメッセージ処理を行う。 |
| 19 | sdkhttpclient | AWS SDKの各クライアントが共通で使うHTTPクライアント。接続タイムアウト等のHTTP通信の設定を行う。 |
| 20 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 21 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 22 | github.com/gin-contrib/cors | Ginフレームワーク用のCORSミドルウェアを使用する。 |
| 23 | github.com/gin-gonic/gin | Ginフレームワークを使用する。 |
| 24 | AWS Lambda Web Adapter | API GatewayのリクエストをHTTPリクエストに変換し、Ginサーバへ転送するLambda拡張機能を使用する。 |

### 実現方式

#### インタセプタについて

コントローラ関数（APIの本体処理）の前後で共通処理を実行するインタセプタを提供する。コードの重複を防ぎ、保守性と可読性を高めることが目的である。

インタセプタの主な処理内容を以下に示す。

1. 実行関数名と開始時刻のログ出力
2. 設定情報（Config）の最新リロード
3. コントローラ本体の実行
4. エラー発生時の集約的なログ出力とエラーハンドリング
5. 実行終了時刻のログ出力
6. 処理結果の格納（同期APIの場合）

#### エラーレスポンスの設定

業務の初期化処理で生成したエラーレスポンス定義をGetDefaultGinEngine関数とHandle関数に渡すことで、APIのエラーレスポンスを設定できる。エラーが発生した場合は、渡されたエラーレスポンス定義でレスポンスを生成する。このため、エラーレスポンスは業務ごとにカスタマイズできる。

#### CORSの設定

業務の初期化処理で生成したCORS設定をGetDefaultGinEngine関数に渡すことで、CORSミドルウェアを設定できる。CORS設定が不要な場合は、nilを渡すとCORSミドルウェアを設定しない。CORSミドルウェアを設定すると、APIのレスポンスにCORSヘッダが付与される。このため、CORS設定は業務ごとにカスタマイズできる。

#### http.Handlerのシグネチャ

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
    - LWAが転送したHTTPリクエスト。API Gatewayのリクエスト情報とLambdaの呼び出し情報は、LWAが付与するヘッダ（x-amzn-request-context・x-amzn-lambda-context）から取得する。ヘッダのJSONは、encoding/jsonでソフトウェアフレームワーク独自の構造体に読み込む。

戻り値

- なし。レスポンスは、第一引数のhttp.ResponseWriterに書き出す。

## 機能詳細

### API仕様

オンラインAP実行制御のAPI仕様を以下に示す。

#### APILambdaHandler.GetDefaultGinEngine

Ginフレームワークのエンジンインスタンスを生成し、各種ミドルウェアを設定して返す。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| エラー応答情報 | api.ErrorResponses | 要 | エラーレスポンスのインタフェース。エラー時は業務側でレスポンスを生成するため、エラー用のインタフェースを渡す。 |
| CORS設定 | \*cors.Config | 不要 | CORS設定がある場合は、CORSミドルウェアを設定する。不要な場合はnilを渡す（「[CORSの設定](#corsの設定)」を参照）。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| Ginエンジン | \*gin.Engine | ミドルウェアを設定したGinエンジン。 |

##### 処理ロジック

1. Ginエンジンを生成する。
2. ログ出力のミドルウェアを設定する。
3. CORS設定がnil以外の場合は、CORSミドルウェアを設定する。
4. レスポンスを生成するミドルウェアを設定する。レスポンスは、ApiResponseFormatterがエラー応答情報を使って成形する（「[エラーレスポンスの設定](#エラーレスポンスの設定)」を参照）。
5. パニック時に回復してエラーログを出力するミドルウェアを設定する。
6. 未定義のパス（404）と許可されていないメソッド（405）をエラーとして扱う設定を行う。
7. Ginエンジンを返す。

##### 例外

なし。

#### APILambdaHandler.Handle

API Gatewayのリクエスト（LWA経由）を処理するHTTPハンドラを生成する。ハンドラは、エラーハンドリングとロギングを行う。

##### 事前条件

- GetDefaultGinEngineで生成したGinエンジンに、業務のルーティング（URLマッピング）を設定していること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| Ginエンジン | \*gin.Engine | 要 | GetDefaultGinEngineで生成したGinエンジン。 |
| エラー応答情報 | api.ErrorResponses | 要 | エラーレスポンスのインタフェース。APIのエラーレスポンス定義。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| HTTPハンドラ | http.Handler | LWA経由で転送されたHTTPリクエストを処理するハンドラ。http.ListenAndServeに渡して待ち受けを開始する（「[http.Handlerのシグネチャ](#httphandlerのシグネチャ)」を参照）。 |

##### 処理ロジック

1. HTTPリクエストを処理するhttp.Handlerを生成して返す。生成したハンドラは、リクエストごとに手順2〜4を行う。
2. LWAが付与するヘッダ（x-amzn-request-context・x-amzn-lambda-context）から、API Gatewayのリクエスト情報とLambdaの呼び出し情報を取得し、コンテキストに設定する。
3. Ginエンジンでリクエストを処理する。
4. エラーまたはパニックが発生した場合は、エラーログを出力し、エラー応答情報でエラーレスポンスを生成する。

##### 例外

なし。エラーとパニックは、エラー応答情報によるエラーレスポンスに変換する。

#### HandlerInterceptor.Handle

コントローラ関数（ControllerFunc）の前後でインタセプタ処理（ログ出力、設定のリロード、エラーハンドリング）を実行するGinのハンドラ関数を返す。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| コントローラ関数 | ControllerFunc | 要 | コントローラ本体の関数。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| Ginフレームワークハンドラ関数 | gin.HandlerFunc | Ginフレームワーク用のハンドラ関数。Ginのルーティングに設定する。 |

##### 処理ロジック

1. 実行関数名と開始時刻をログに出力する。
2. 設定情報（Config）を最新の状態にリロードする。
3. コントローラ関数を実行する。
4. エラーが発生した場合は、エラーをログに出力し、Ginのコンテキストに格納する。
5. 実行終了時刻をログに出力する。
6. 正常終了の場合は、処理結果をGinのコンテキストに格納する。

##### 例外

なし。設定のリロードとコントローラ関数で発生したエラーは、Ginのコンテキストに格納し、GetDefaultGinEngineで設定したミドルウェアがエラーレスポンスを生成する。

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| Y00_GIN_DEBUG_MODE（Ginデバッグモード設定フラグ） | 不要 | デバッグモードの設定フラグ。trueの場合はデバッグモード、falseの場合はリリースモードになる。 | 設定なし（false） | 取得元：AppConfig |
| Y00_HTTPCLIENTCONFIG_DIALERTIMEOUT（AWS SDK接続タイムアウト） | 不要 | AWS SDKの各クライアントが共通で使うHTTPクライアントの、接続確立のタイムアウト（ミリ秒）。初回にクライアントを作成したときの値を、Lambdaの実行環境内で共通に使う。 | 2000 | 取得元：AppConfig |

## 利用例

本機能の利用例を以下に示す。

### 初期化処理（メイン）

```golang
package main

import (
    "net/http"
    "os"

    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/component" //（1）
)

var httpHandler http.Handler

// コールドスタート時の初期化処理
func init() {
    ac := component.NewApplicationContext()      //（2）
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
    if err := http.ListenAndServe(":"+port, httpHandler); err != nil { //（6）
        panic(err)
    }
}
```

- （1） アプリケーションの共通コンポーネントを提供するパッケージをインポートする。HTTPサーバの起動には標準のnet/httpを使用する。
- （2） アプリケーション全体の設定や依存関係を管理するApplicationContextを生成する。
- （3） ApplicationContextからAPI Gateway（LWA経由）用のハンドラ管理オブジェクトを取得する。
- （4） エラーレスポンス定義を渡して、Ginエンジン（HTTPルーティングの基盤）を生成する。CORS設定は省略（nil）する。
- （5） 生成したGinエンジンとエラーレスポンス定義を渡して、APIハンドラのHandle関数でHTTPハンドラを生成する。
- （6） AWS_LWA_PORT（未設定時は8080）で待ち受けを開始する。LWAは起動後のreadiness checkが通るまでリクエストを転送しないため、初期化処理はこの待ち受けの開始前に完了している。

### 初期化処理（ビジネスロジック）

```golang
package main

import (
    "github.com/gin-gonic/gin"
    "gitlab.dev.kenpoapp.local/architecture-team/apigw-lambda-template.git/internal/app/controller"
    "gitlab.dev.kenpoapp.local/architecture-team/apigw-lambda-template.git/internal/app/service"
    "gitlab.dev.kenpoapp.local/architecture-team/apigw-lambda-template.git/internal/pkg/message"
    "gitlab.dev.kenpoapp.local/architecture-team/apigw-lambda-template.git/internal/pkg/repository"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/component" //（1）
)

// 業務の初期化処理
func initBiz(ac component.ApplicationContext, r *gin.Engine) {
    err := ac.GetMessageSource().LoadMessage(message.Messages_yaml, message.MsgIdMappingBinary)
    if err != nil {
        panic(err)
    }

    ac.GetLogger().SetOutputRequestData(true)

    // DBへの接続は、トランザクションの開始時にTransactionManagerが行う
    sampleRepositoryDB := repository.New()
    sampleService := service.New(ac.GetLogger(), ac.GetApConfig(), sampleRepositoryDB)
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

- （1） アプリケーションの共通コンポーネント（ログ、設定、DBアクセス等）を提供するパッケージをインポートする。
- （2） インタセプタ（共通の前後処理を行うミドルウェア）をApplicationContextから取得する。
- （3） インタセプタを通してコントローラのFind関数を呼び出すよう、Ginフレームワークのルーティングを設定する。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

#### Lambda Web Adapterの設定

API Gatewayのリクエストを受けるため、Lambda Web Adapter（LWA）を使用する。LWAに関する設定を以下に示す。

| No | 設定項目 | 内容 |
| --- | --- | --- |
| 1 | LWAの配置 | Dockerイメージの場合は`COPY --from=public.ecr.aws/awsguru/aws-lambda-adapter:1.1.0 /lambda-adapter /opt/extensions/lambda-adapter`で配置する。zipの場合はLambda Layerとして追加する。 |
| 2 | AWS_LWA_PORT | アプリケーションの待ち受けポート。未設定時は8080。Ginサーバはこのポートで待ち受ける。 |
| 3 | readiness check | 既定は「GET /」で、100〜499の応答を正常とみなす。Ginは未定義パスで404を返すが、正常として扱われる。 |
| 4 | AWS_LWA_REMOVE_BASE_PATH | API Gatewayのステージ名などがパスに含まれる場合に設定する。 |

LWAは以下のHTTPヘッダを付与する。業務側は、これらのヘッダからAPI Gatewayのリクエスト情報とLambdaの呼び出し情報を取得できる。

- `x-amzn-request-context`: API Gatewayのリクエストコンテキスト（JSON）。
- `x-amzn-lambda-context`: Lambdaの呼び出し情報（JSON）。

### 利用するDBテーブル

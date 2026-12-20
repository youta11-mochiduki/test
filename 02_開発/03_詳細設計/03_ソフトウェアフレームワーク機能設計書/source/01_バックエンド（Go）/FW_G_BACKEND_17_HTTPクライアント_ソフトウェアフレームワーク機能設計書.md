# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_17：HTTPクライアント）

## 機能概要

### 概要

外部サービスへHTTPリクエストを送信するための機能を提供する。外部システムごとに規定された認証・認可方式（本書ではBasic認証）に従ったリクエストの送信も含む。

### 前提条件

なし。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| HTTPクライアントの生成 | NewHttpClient(apconfig.Config, logging.Logger) HttpClient | HTTPクライアントを生成する。詳細は「[NewHttpClient](#newhttpclient)」を参照。 |
| GETリクエストの送信 | HttpClient.Get(string, http.Header, map[string]string, *RetryPolicy) (ResponseData, error) | HTTP GETリクエストを送信する。詳細は「[HttpClient.Get](#httpclientget)」を参照。 |
| POSTリクエストの送信 | HttpClient.Post(string, string, []byte, http.Header, *RetryPolicy) (ResponseData, error) | HTTP POSTリクエストを送信する。詳細は「[HttpClient.Post](#httpclientpost)」を参照。 |
| HTTPリクエストの送信 | HttpClient.Do(*http.Request, *RetryPolicy) (ResponseData, error) | net/httpを使ってHTTPリクエストを送信し、必要に応じてリトライする。詳細は「[HttpClient.Do](#httpclientdo)」を参照。 |
| HTTPレスポンスハンドラの登録 | HttpClient.RegisterResponseHandler(func(ResponseData, error) (bool, error)) | リトライ要否を判定する関数を登録する。詳細は「[HttpClient.RegisterResponseHandler](#httpclientregisterresponsehandler)」を参照。 |
| 設定項目の設定 | HttpClient.SetProperty(string, string) error | 各種パラメータを設定する。詳細は「[HttpClient.SetProperty](#httpclientsetproperty)」を参照。 |
| Basic認証の設定 | HttpClient.SetupBasicAuth(string, string) | HTTPリクエスト時に必要なBasic認証の情報を設定する。詳細は「[HttpClient.SetupBasicAuth](#httpclientsetupbasicauth)」を参照。 |
| トランスポートの設定 | HttpClient.SetTransport(*http.Transport) | HTTPトランスポートを設定する。詳細は「[HttpClient.SetTransport](#httpclientsettransport)」を参照。 |
| 読み取り系の既定のリトライ可否の取得 | DefaultRetryPolicyForRead() *RetryPolicy | 読み取り系（GET）の既定のリトライ可否を取得する。詳細は「[DefaultRetryPolicyForRead](#defaultretrypolicyforread)」を参照。 |
| 更新系の既定のリトライ可否の取得 | DefaultRetryPolicyForWrite() *RetryPolicy | 更新系（POSTなど）の既定のリトライ可否を取得する。詳細は「[DefaultRetryPolicyForWrite](#defaultretrypolicyforwrite)」を参照。 |

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | net/http | Go標準のHTTPクライアント。 |
| 2 | go.opentelemetry.io/contrib/instrumentation/net/http/otelhttp | 外部へのHTTP呼出しをOpenTelemetryで計装する（【[FW_G_BACKEND_27 分散トレーシング](./FW_G_BACKEND_27_分散トレーシング_ソフトウェアフレームワーク機能設計書.md)】の方式）。 |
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
        subgraph HC["httpclient（本機能）"]
            HttpClient("HttpClient"):::iface
            HttpClientImpl["httpClientImpl"]:::struct
            NetHttp("NetHttp"):::iface
        end

        subgraph OTHER["本機能以外のソフトウェアフレームワーク機能群"]
            subgraph COL1[" "]
                direction TB
                CC["commoncontext"]:::struct
                subgraph APC["apconfig"]
                    Config("Config"):::iface
                end
            end
            subgraph COL2[" "]
                direction TB
                subgraph LOG["logging"]
                    Logger("Logger"):::iface
                end
            end

            COL1 ~~~ COL2
        end
    end

    subgraph STD["標準ライブラリ"]
        NETHTTP["net/http"]:::struct
    end

    subgraph OSS["OSS"]
        OTELHTTP["go.opentelemetry.io/contrib/instrumentation/net/http/otelhttp"]:::struct
        ERR["github.com/cockroachdb/errors"]:::struct
    end

    subgraph LEG["凡例"]
        direction TB
        LIface("インタフェース"):::iface
        LStruct["構造体"]:::struct
    end

    Biz --- HttpClient
    HttpClient --- HttpClientImpl
    HttpClientImpl --- NetHttp
    HttpClientImpl --- OTHER
    NetHttp --- NETHTTP
    HttpClientImpl --- OTELHTTP
    HttpClientImpl --- ERR

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style HC fill:#cce5ff,stroke:#000000
    style FW fill:#ffffff,stroke:#000000
    style COL1 fill:none,stroke:none
    style COL2 fill:none,stroke:none
    style LEG fill:#ffffff,stroke:#000000
```

httpclient（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | HttpClient | HTTPクライアントのインタフェース。 |
| 3 | httpClientImpl | HTTPクライアントの構造体。 |
| 4 | NetHttp | HTTP通信を行うインタフェース。NetHttpImplがhttp.Clientを保持し、リクエストを送信する。 |
| 5 | commoncontext | コンテキストの取得と設定を行う。 |
| 6 | Config | プロパティ管理のインタフェース（apconfig.Config）。 |
| 7 | Logger | ロギングのインタフェース（logging.Logger）。 |
| 8 | net/http | Go標準のHTTPクライアント。 |
| 9 | go.opentelemetry.io/contrib/instrumentation/net/http/otelhttp | 外部へのHTTP呼出しをOpenTelemetryで計装する（【[FW_G_BACKEND_27 分散トレーシング](./FW_G_BACKEND_27_分散トレーシング_ソフトウェアフレームワーク機能設計書.md)】の方式）。 |
| 10 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### 実現方式

#### 電文送信のフロー

電文送信のフローを以下に示す。

```mermaid
flowchart TB
    Start(["開始"]):::term
    Req["リクエスト"]:::proc
    Res{"結果"}:::decision
    OK(["正常終了"]):::term
    Retry{"リトライ回数・総経過時間"}:::decision
    Err(["エラー"]):::term
    Log["警告ログ"]:::proc
    Wait["待機処理（ジッターを加える）"]:::proc
    Inc["リトライ回数を加算<br>待機時間を増やす"]:::proc

    Start --> Req
    Req --> Res
    Res -- "リトライ対象外（HTTPレスポンスを受信。ステータスコードを問わない）" --> OK
    Res -- "リトライ対象（RetryPolicy）" --> Retry
    Res -- "リトライ対象外（通信エラー）" --> Err
    Retry -- "上限に達した" --> Err
    Retry -- "上限に達していない" --> Log
    Log --> Wait
    Wait --> Inc
    Inc --> Req

    classDef term fill:#ffffff,stroke:#000000
    classDef proc fill:#ffffff,stroke:#000000
    classDef decision fill:#ffffff,stroke:#000000
```

#### リトライ可否の指定（RetryPolicy）

Get、Post、Doは、リトライ可否を表すRetryPolicyを引数で受け取る。引数がnilの場合は、既定値を用いる。Getは読み取り系、Postは更新系の既定値を用いる。Doは、リクエストのHTTPメソッドがGETの場合は読み取り系、それ以外は更新系の既定値を用いる。

```go
type RetryPolicy struct {
    StatusCodes     map[int]bool // HTTPステータスコード別のリトライ可否（例: 429: true, 503: false）
    Default         bool         // StatusCodesにないHTTPステータスコードのリトライ可否
    ConnectionError bool         // 送信前の失敗（接続確立の失敗、接続確立のタイムアウト、名前解決の失敗）
    Timeout         bool         // 応答前の接続断・タイムアウト（結果が不明な失敗）
}
```

StatusCodesの値は、trueがリトライする、falseがリトライしないことを表す。

既定値は、次の関数で取得する。

- DefaultRetryPolicyForRead()（読み取り系）：ConnectionError: true、Timeout: true、Default: false、StatusCodes: RETRY_STATUS_CODEに指定されたHTTPステータスコードをtrue、それ以外をfalseとする。
- DefaultRetryPolicyForWrite()（更新系）：ConnectionError: true、Timeout: false、Default: false、StatusCodes: {429: true, 500: false, 502: false, 503: false, 504: false}。

既定値の扱いを以下に示す。

- 取得関数は、呼び出しごとに新しい構造体を返す（mapを共有しない）。
- 業務側で変更する場合は、取得関数から構造体を得て内容を更新し、引数として渡す。
- 冪等であることを業務が判断した場合は、RetryPolicyの次の項目をtrueにして渡す。冪等かどうかの判断は業務側が行い、フレームワークは判断しない。
  - Timeout
  - StatusCodesのうち、リトライ対象とするHTTPステータスコードの値

  ```golang
  policy := httpclient.DefaultRetryPolicyForWrite()
  policy.Timeout = true
  policy.StatusCodes[503] = true
  res, err := s.httpclient.Post(url, httpclient.CONTENTTYPE_JSON, reqBody, nil, policy)
  ```

- 細かい判定が必要な場合は、RegisterResponseHandlerで判定を差し替える。

##### リトライ間隔（ジッター）

- 待機時間の基準値は、RETRY_WAIT_TIME × RETRY_EXPONENTIAL_BACK_OFF<sup>N-1</sup>（Nはリトライの回数）とする。
- 実際の待機時間は、基準値の半分に、0から基準値の半分までの乱数を加えた値とする（equal jitter方式）。リトライの集中を抑えるためである。

##### 総経過時間の上限

- 初回の送信から最後の試行までの経過時間（待機時間を含む）がRETRY_MAX_ELAPSED_TIMEを超える場合は、次の試行を行わず、その時点の結果またはエラーを返す。

#### リトライ対象リスト（既定値）

既定値によるリトライ対象を以下に示す。

| 失敗の種類 | 読み取り系（Get） | 更新系（Post） |
| --- | --- | --- |
| 接続確立の失敗（接続確立のタイムアウト、名前解決の失敗など） | 対象 | 対象 |
| 応答前の接続断・タイムアウト | 対象 | 対象外 |
| 429 Too Many Requests | 対象 | 対象 |
| 500 Internal Server Error、502 Bad Gateway、503 Service Unavailable、504 Gateway Timeout | 対象（RETRY_STATUS_CODE） | 対象外 |

※URL、PROXY_URLの文字列の形式が不正な場合は、リトライ対象とならない。

#### ログ出力仕様

ログを出力するタイミングと、出力する内容を以下に示す。

- リトライが発生するとき（警告ログ）
  - リトライ回数
  - エラーでHTTPステータスコードが取得できない場合はエラー内容、リトライ対象のHTTPステータスコードの場合はステータス（※1）
  - レスポンスボディ
- 通信開始時
  - URL
- 通信終了時
  - HTTPステータスコード
  - 処理時間
  - エラーが発生していた場合は、レスポンスボディとエラー内容

※1：HTTPステータスコード（数値）ではなく、ステータス（文字列）をログに出力する。

- HTTPステータスコード：504
- ステータス："504 Gateway Timeout"

初回が失敗し、1回目のリトライで成功した場合の出力例を以下に示す。

```json
{"level":"INFO","timestamp":"2022-03-10 20:00:00.000","archive":"false","type":"operation","messageObj":{"内部MsgID":"i.fraw.0005","外部MsgID":"","メッセージ":"リクエスト開始 URL[https://xxx.nonexistserver.com]"}}
{"level":"WARN","timestamp":"2022-03-10 20:00:00.100","archive":"false","type":"operation","messageObj":{"内部MsgID":"w.fraw.0002","外部MsgID":"","メッセージ":"初回HTTP処理失敗、リトライ実施 [Get \"https://xxx.nonexistserver.com\": context deadline exceeded (Client.Timeout exceeded while awaiting headers)],レスポンスボディ[]"}}
{"level":"INFO","timestamp":"2022-03-10 20:00:01.200","archive":"false","type":"operation","messageObj":{"内部MsgID":"i.fraw.0006","外部MsgID":"","メッセージ":"リクエスト終了 ステータスコード[200]"}}
```

接続エラーで3回リトライが発生した場合の出力例を以下に示す。

```json
{"level":"INFO","timestamp":"2022-03-10 20:00:00.000","archive":"false","type":"operation","messageObj":{"内部MsgID":"i.fraw.0005","外部MsgID":"","メッセージ":"リクエスト開始 URL[https://xxx.nonexistserver.com]"}}
{"level":"WARN","timestamp":"2022-03-10 20:00:00.100","archive":"false","type":"operation","messageObj":{"内部MsgID":"w.fraw.0002","外部MsgID":"","メッセージ":"初回HTTP処理失敗、リトライ実施 [Get \"https://xxx.nonexistserver.com\": context deadline exceeded (Client.Timeout exceeded while awaiting headers)],レスポンスボディ[]"}}
{"level":"WARN","timestamp":"2022-03-10 20:00:01.200","archive":"false","type":"operation","messageObj":{"内部MsgID":"w.fraw.0002","外部MsgID":"","メッセージ":"1回目リトライHTTP処理失敗、リトライ実施 [Get \"https://xxx.nonexistserver.com\": context deadline exceeded (Client.Timeout exceeded while awaiting headers)],レスポンスボディ[]"}}
{"level":"WARN","timestamp":"2022-03-10 20:00:03.300","archive":"false","type":"operation","messageObj":{"内部MsgID":"w.fraw.0002","外部MsgID":"","メッセージ":"2回目リトライHTTP処理失敗、リトライ実施 [Get \"https://xxx.nonexistserver.com\": context deadline exceeded (Client.Timeout exceeded while awaiting headers)],レスポンスボディ[]"}}
{"level":"INFO","timestamp":"2022-03-10 20:00:07.400","archive":"false","type":"operation","messageObj":{"内部MsgID":"i.fraw.0006","外部MsgID":"","メッセージ":"リクエスト終了 ステータスコード[] レスポンスボディ[] エラー[Get \"https://xxx.nonexistserver.com\": context deadline exceeded (Client.Timeout exceeded while awaiting headers)]"}}
```

ステータスエラーで4回リトライが発生した場合の出力例を以下に示す。

```json
{"level":"INFO","timestamp":"2022-03-10 20:00:00.100","archive":"false","type":"operation","messageObj":{"内部MsgID":"i.fraw.0005","外部MsgID":"","メッセージ":"リクエスト開始 URL[https://xxx.existsampleserver.com]"}}
{"level":"WARN","timestamp":"2022-03-10 20:00:00.200","archive":"false","type":"operation","messageObj":{"内部MsgID":"w.fraw.0002","外部MsgID":"","メッセージ":"初回HTTP処理失敗、リトライ実施 [502 Bad Gateway],レスポンスボディ[{\"message\": \"commit Error\"}]"}}
{"level":"WARN","timestamp":"2022-03-10 20:00:02.300","archive":"false","type":"operation","messageObj":{"内部MsgID":"w.fraw.0002","外部MsgID":"","メッセージ":"1回目リトライHTTP処理失敗、リトライ実施 [502 Bad Gateway],レスポンスボディ[{\"message\": \"commit Error\"}]"}}
{"level":"WARN","timestamp":"2022-03-10 20:00:04.400","archive":"false","type":"operation","messageObj":{"内部MsgID":"w.fraw.0002","外部MsgID":"","メッセージ":"2回目リトライHTTP処理失敗、リトライ実施 [502 Bad Gateway],レスポンスボディ[{\"message\": \"commit Error\"}]"}}
{"level":"WARN","timestamp":"2022-03-10 20:00:06.500","archive":"false","type":"operation","messageObj":{"内部MsgID":"w.fraw.0002","外部MsgID":"","メッセージ":"3回目リトライHTTP処理失敗、リトライ実施 [502 Bad Gateway],レスポンスボディ[{\"message\": \"commit Error\"}]"}}
{"level":"INFO","timestamp":"2022-03-10 20:00:08.600","archive":"false","type":"operation","messageObj":{"内部MsgID":"i.fraw.0006","外部MsgID":"","メッセージ":"リクエスト終了 ステータスコード[502] レスポンスボディ[{\"message\": \"commit Error\"}] エラー[]"}}
```

#### TLS通信

本機能では、TLSの設定を行わない。HTTPクライアントは、net/httpの既定のTransportを使用する（SetTransportで差し替えられる）。証明書の検証を無効化する設定（InsecureSkipVerify）は使用しない。

※TLSの最低バージョンと、接続先の証明書をLambdaのルート証明書ストアで検証できることは、業務側で接続先ごとに確認する。

#### 分散トレーシング

外部サービスへの呼び出しを、サービス間で同一のリクエストとして追跡できるよう、OpenTelemetry（otelhttp）で計装し、トレース情報を外部へのリクエストに伝播する。伝播の方式は【[FW_G_BACKEND_27 分散トレーシング](./FW_G_BACKEND_27_分散トレーシング_ソフトウェアフレームワーク機能設計書.md)】に従う。

- NewHttpClientは、http.ClientのTransportをotelhttpでラップして生成する。リクエストのコンテキストに設定されたトレース情報は、外部へのリクエストに付与される。
- リクエストのコンテキストは、commoncontext.GetContext()から取得する。
- ログ出力の方式は、【[FW_G_BACKEND_09 ロギング](./FW_G_BACKEND_09_ロギング_ソフトウェアフレームワーク機能設計書.md)】に従う。

#### 認証機能

本機能が提供する認証機能は、Basic認証である。

##### Basic認証

SetupBasicAuthを呼び出すと、リクエスト実行時にBasic認証の情報（Authorizationヘッダ）が付与される。

ユーザ名とパスワードは、平文で渡す。ユーザ名とパスワードの両方が設定されている場合のみ、Basic認証を行う。

設定方法を以下に示す。

```go
type SampleService interface {
    Execute() (any, error)
}

type sampleService struct {
    httpclient httpclient.HttpClient
}

func New(httpClient httpclient.HttpClient) SampleService {
    httpClient.SetupBasicAuth(id, pw)
    return &sampleService{
        httpclient: httpClient,
    }
}
```

Basic認証に失敗した場合は、通常「401 Unauthorized」が返るため、既定ではリトライせずに終了する。

Basic認証に失敗した場合のログの出力例を以下に示す。

```json
{"level":"INFO","timestamp":"2022-04-18 20:23:30.819","archive":"false","type":"operation","messageObj":{"内部MsgID":"i.fraw.0005","外部MsgID":"","メッセージ":"リクエスト開始 URL[http://test.com/http_basic_auth]","archive":"false","type":"operation"}}
{"level":"INFO","timestamp":"2022-04-18 20:23:30.819","archive":"false","type":"operation","messageObj":{"内部MsgID":"i.fraw.0006","外部MsgID":"","メッセージ":"リクエスト終了 ステータスコード[401]","archive":"false","type":"operation"}}
```

#### 並列実行の実装について

HTTPリクエストでは、対向システムの応答に数百ミリ秒かかるため、一度に10回以上のリクエストが必要な実装では、並列実行とする必要がある。

HTTPクライアントは、次の条件でスレッドセーフとなることを確認している。

- HTTPクライアントオブジェクトを使い回さないこと（「[実装方法](#実装方法)」を参照）。

##### 実装方法

HTTPクライアントオブジェクトは、各リクエストのリクエスト内容やレスポンス内容を保持するため、リクエストごとに生成する必要がある。

実装例を以下に示す。

```golang
resBodyByteArray := resp.Body
threadFunc := func() {
    // 各スレッドでHTTPクライアントオブジェクトを作成
    http := httpclient.NewHttpClient(apconf, logw)
    http.Get("xxxxx", nil, nil, nil)
}
for i := 0; i < 20; i++ {
    go threadFunc()
}
```

HTTPクライアントオブジェクトを使い回すNGケースを以下に示す。レスポンス内容等が上書きされるおそれがある。

```golang
resBodyByteArray := resp.Body
// 1つのHTTPクライアントオブジェクトを使い回し
httpClient := httpclient.NewHttpClient(apconf, logw)
threadFunc := func(http httpclient.HttpClient) {
    http.Get("xxxxx", nil, nil, nil)
}
for i := 0; i < 20; i++ {
    go threadFunc(httpClient)
}
```

## 機能詳細

### API仕様

HTTPクライアントのAPI仕様を以下に示す。

#### NewHttpClient

HTTPクライアントを生成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| 設定値 | apconfig.Config | 要 | プロパティ管理のインタフェース。 |
| ロガー | logging.Logger | 要 | ログの出力に使用する。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| HTTPクライアント | HttpClient | HTTPリクエストを送信するインタフェース。 |

##### 処理ロジック

1. 設定項目にデフォルト値（「[プロパティ／環境変数](#プロパティ環境変数)」を参照）を設定したhttp.Clientを生成する。
2. http.ClientのTransportを、otelhttpでラップする（「[分散トレーシング](#分散トレーシング)」を参照）。
3. 引数のConfigとLoggerを保持したhttpClientImplを生成し、HttpClientとして返す。

##### 例外

なし。

#### HttpClient.Get

HTTP GETリクエストを送信する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| リクエスト先URL | string | 要 | URLエンコードは、net/httpライブラリ内部で処理されるため、意識する必要はない（パーセントエンコードでも日本語でもよい）。 |
| リクエストヘッダ | [http.Header](https://pkg.go.dev/net/http#Header) | 不要 | リクエストに設定するヘッダ。 |
| クエリパラメータ | map\[string\]string | 不要 | リクエストに設定するクエリパラメータ。 |
| リトライ可否 | *RetryPolicy | 不要 | nilの場合は、読み取り系の既定値を用いる（「[リトライ可否の指定（RetryPolicy）](#リトライ可否の指定retrypolicy)」を参照）。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| レスポンスデータ | [ResponseData](#responsedata) | [\*http.Response](https://pkg.go.dev/net/http#Response)を読み込んだ結果。 |
| エラー | error | [http.NewRequest](https://pkg.go.dev/net/http#NewRequest)が失敗した場合、または最後の試行で通信エラー（タイムアウトを含む）が発生した場合に返す。<br>HTTPレスポンスを受信した場合は、HTTPステータスコードが2xx以外でも、この戻り値はnilとなる。<br>HTTPステータスコードを含めたエラー情報が必要な場合は、ResponseDataを参照する。 |

##### 処理ロジック

1. URL、リクエストヘッダ、クエリパラメータから、GETリクエストを生成する。リクエストのコンテキストは、commoncontext.GetContext()から取得する。
2. リトライ可否がnilの場合は、読み取り系の既定値（DefaultRetryPolicyForRead）を用いる。
3. 生成したリクエストを、Doと同じ処理で送信する（「[HttpClient.Do](#httpclientdo)」を参照）。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | リクエストの生成（http.NewRequest）に失敗した（URLの形式が不正など） | リクエストの生成時のエラー。リトライしない。 |
| 2 | 最後の試行で通信エラー（タイムアウトを含む）が発生した | 通信エラー。 |

#### HttpClient.Post

HTTP POSTリクエストを送信する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| リクエスト先URL | string | 要 | 「[HttpClient.Get](#httpclientget)」と同じ。 |
| コンテントタイプ | string | 要 | リクエストボディのコンテントタイプ。 |
| リクエストボディ | \[\]byte | 不要 | リクエストボディ。 |
| リクエストヘッダ | [http.Header](https://pkg.go.dev/net/http#Header) | 不要 | リクエストに設定するヘッダ。 |
| リトライ可否 | *RetryPolicy | 不要 | nilの場合は、更新系の既定値を用いる（「[リトライ可否の指定（RetryPolicy）](#リトライ可否の指定retrypolicy)」を参照）。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| レスポンスデータ | [ResponseData](#responsedata) | [\*http.Response](https://pkg.go.dev/net/http#Response)を読み込んだ結果。 |
| エラー | error | [http.NewRequest](https://pkg.go.dev/net/http#NewRequest)が失敗した場合、または最後の試行で通信エラー（タイムアウトを含む）が発生した場合に返す。<br>HTTPレスポンスを受信した場合は、HTTPステータスコードが2xx以外でも、この戻り値はnilとなる。<br>HTTPステータスコードを含めたエラー情報が必要な場合は、ResponseDataを参照する。 |

##### 処理ロジック

1. URL、コンテントタイプ、リクエストボディ、リクエストヘッダから、POSTリクエストを生成する。リクエストのコンテキストは、commoncontext.GetContext()から取得する。
2. リトライ可否がnilの場合は、更新系の既定値（DefaultRetryPolicyForWrite）を用いる。
3. 生成したリクエストを、Doと同じ処理で送信する（「[HttpClient.Do](#httpclientdo)」を参照）。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | リクエストの生成（http.NewRequest）に失敗した（URLの形式が不正など） | リクエストの生成時のエラー。リトライしない。 |
| 2 | 最後の試行で通信エラー（タイムアウトを含む）が発生した | 通信エラー。 |

#### HttpClient.Do

net/httpを使ってHTTPリクエストを送信し、必要に応じてリトライする。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| リクエストデータ | [\*http.Request](https://pkg.go.dev/net/http#Request) | 要 | 送信するリクエスト。 |
| リトライ可否 | *RetryPolicy | 不要 | nilの場合は、リクエストのメソッドに応じた既定値を用いる（GETは読み取り系、それ以外は更新系）。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| レスポンスデータ | [ResponseData](#responsedata) | [\*http.Response](https://pkg.go.dev/net/http#Response)を読み込んだ結果。 |
| エラー | error | 最後の試行で通信エラーが発生した場合（レスポンスボディの読み込みエラーを含む）に返す。エラーは、[github.com/cockroachdb/errors](https://pkg.go.dev/github.com/cockroachdb/errors)でラップする。<br>HTTPレスポンスを受信した場合は、HTTPステータスコードが2xx以外でもnilとなる。 |

##### 処理ロジック

「[電文送信のフロー](#電文送信のフロー)」に従い、次の処理を行う。

1. リトライ可否がnilの場合は、リクエストのHTTPメソッドに応じた既定値を用いる。
2. Basic認証の情報が設定されている場合は、リクエストに付与する（「[Basic認証](#basic認証)」を参照）。
3. 通信開始のログを出力する（「[ログ出力仕様](#ログ出力仕様)」を参照）。
4. リクエストを送信し、レスポンスをResponseDataに読み込む。
5. 結果がリトライ対象かを判定する。RegisterResponseHandlerで関数を登録した場合は、その関数で判定する。それ以外の場合は、RetryPolicyで判定する（「[リトライ対象リスト（既定値）](#リトライ対象リスト既定値)」を参照）。
6. リトライ対象で、リトライ回数（RETRY_MAX_COUNT）と総経過時間（RETRY_MAX_ELAPSED_TIME）の上限に達していない場合は、警告ログを出力し、待機してから手順4に戻る（「[リトライ間隔（ジッター）](#リトライ間隔ジッター)」を参照）。
7. 通信終了のログを出力し、最後の試行の結果を返す。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | 最後の試行で通信エラーが発生した | 通信エラー。 |
| 2 | 最後の試行でレスポンスボディの読み込みに失敗した | 読み込み時のエラー。 |

#### HttpClient.RegisterResponseHandler

HTTPレスポンスハンドラ（リトライ要否を判定する関数）を登録する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| 判定用関数 | func([ResponseData](#responsedata), error) (bool, error) | 要 | ResponseDataをハンドリングする関数（業務で実装）を指定する。<br>関数の引数には、リクエストを行った際の戻り値（ResponseData、error）が渡される。<br>関数の戻り値として、1.リトライ要否（true：リトライする）、2.任意のerrorを返す。<br>例えば、レスポンスボディの内容を基にリトライ要否を判断する要件がある場合に利用する。 |

##### 出力情報

なし。

##### 処理ロジック

1. 引数の関数を、リトライ要否を判定する関数として登録する。登録すると、既定のリトライ判定は置き換えられる。

##### 例外

なし。

#### HttpClient.SetProperty

各種パラメータを設定する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| 設定項目ID | string | 要 | 設定する項目のID（「[プロパティ／環境変数](#プロパティ環境変数)」を参照）。 |
| 設定値 | string | 要 | 設定する値。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 型エラー | error | 設定できなかった場合に返す。設定できた場合はnil。 |

##### 処理ロジック

1. 設定項目IDに応じて、設定値をHTTPクライアントに設定する。
2. 未知の設定項目IDの場合は、エラーを返す。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | 未知の設定項目IDが指定された | 型エラー。 |
| 2 | 設定値を設定項目の型に変換できない（数値でない、URLとして解析できないなど） | 型エラー。 |

#### HttpClient.SetupBasicAuth

HTTPリクエスト時に必要なBasic認証の情報を設定する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ユーザ名 | string | 要 | Basic認証のログインID。平文で渡す。 |
| パスワード | string | 要 | Basic認証のパスワード。平文で渡す。 |

##### 出力情報

なし。

##### 処理ロジック

1. ユーザ名とパスワードを保持する。以降のリクエストでは、ユーザ名とパスワードの両方が設定されている場合のみ、Basic認証の情報（Authorizationヘッダ）を付与する（「[Basic認証](#basic認証)」を参照）。

##### 例外

なし。

#### HttpClient.SetTransport

HTTPトランスポートを設定する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| トランスポート | *http.Transport | 要 | 差し替えるトランスポート。 |

##### 出力情報

なし。

##### 処理ロジック

1. http.Clientのトランスポートを、引数のトランスポートに差し替える（「[TLS通信](#tls通信)」を参照）。

##### 例外

なし。

#### DefaultRetryPolicyForRead

読み取り系（GET）の既定のリトライ可否を取得する。

##### 事前条件

なし。

##### 入力情報

なし。

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 既定値の構造体 | *RetryPolicy | 読み取り系の既定値（「[リトライ可否の指定（RetryPolicy）](#リトライ可否の指定retrypolicy)」を参照）。 |

##### 処理ロジック

1. 読み取り系の既定値を設定したRetryPolicyを生成して返す。呼び出しごとに新しい構造体を返す。

##### 例外

なし。

#### DefaultRetryPolicyForWrite

更新系（POSTなど）の既定のリトライ可否を取得する。

##### 事前条件

なし。

##### 入力情報

なし。

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 既定値の構造体 | *RetryPolicy | 更新系の既定値（「[リトライ可否の指定（RetryPolicy）](#リトライ可否の指定retrypolicy)」を参照）。 |

##### 処理ロジック

1. 更新系の既定値を設定したRetryPolicyを生成して返す。呼び出しごとに新しい構造体を返す。

##### 例外

なし。

#### 入出力の構造体

APIの入出力に使用する構造体を以下に示す。

##### ResponseData

Get、Post、Doが返す構造体の内容を以下に示す。

| 変数名 | 型 | 説明 |
| --- | --- | --- |
| StatusCode | int | HTTPステータスコードを格納する。 |
| Status | string | ステータスを格納する。 |
| ContentType | string | ContentTypeを格納する。 |
| Body | \[\]byte | 取得したBody部分を格納する。 |
| ResponseHeader | [http.Header](https://pkg.go.dev/net/http#Header) | サーバからのレスポンスヘッダ。 |

##### RetryPolicy

リトライ可否を表す構造体。「[リトライ可否の指定（RetryPolicy）](#リトライ可否の指定retrypolicy)」を参照。

### プロパティ／環境変数

本機能で使用するプロパティ（HTTPリクエストで必要な設定項目）を以下に示す。設定は、「[HttpClient.SetProperty](#httpclientsetproperty)」で行う。設定しない場合は、デフォルト値で動作する。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| TIME_OUT（タイムアウト時間） | 不要 | HTTPクライアントのタイムアウト時間（ミリ秒）。整数で指定する。<br>net/httpパッケージでは未設定の場合は制限なしとなるが、Lambdaの動作時間が限られているため、デフォルト値を設定している。 | 5000 | 取得元：SetProperty |
| PROXY_URL（プロキシURL） | 不要 | プロキシを使う場合に、プロキシのURLを文字列で指定する。<br>例：<http://userxxxxx:passyyyy@proxy.testsample.com:9999> | - | 取得元：SetProperty |
| RETRY_MAX_COUNT（リトライ回数） | 不要 | リトライ対象と判定された場合にリトライする回数。整数で指定する（初回の送信とは別に、この回数分リトライする）。0を指定した場合は、リトライしない。 | 3 | 取得元：SetProperty |
| RETRY_WAIT_TIME（初回リトライ間隔） | 不要 | 初回のリトライ間隔（ミリ秒）。整数で指定する。実際の待機時間は、ジッターにより増減する（「[リトライ可否の指定（RetryPolicy）](#リトライ可否の指定retrypolicy)」を参照）。 | 500 | 取得元：SetProperty |
| RETRY_MAX_ELAPSED_TIME（総経過時間の上限） | 不要 | 初回の送信から最後の試行までの経過時間（待機時間を含む）の上限（ミリ秒）。整数で指定する。上限を超える場合は、次の試行を行わない。Lambdaのタイムアウトより小さい値とする。 | 10000 | 取得元：SetProperty |
| RETRY_EXPONENTIAL_BACK_OFF（リトライ間隔増加係数） | 不要 | リトライ間隔の増加係数を数値で指定する。1を指定すると等間隔となる。<br>N回目までの待機時間（ミリ秒）＝<br>RETRY_WAIT_TIME × RETRY_EXPONENTIAL_BACK_OFF<sup>N-1</sup><br>例：<br>RETRY_WAIT_TIME=500<br>RETRY_EXPONENTIAL_BACK_OFF=2<br>初回→1回目：500ミリ秒<br>1回目→2回目：1,000ミリ秒<br>2回目→3回目：2,000ミリ秒<br>【注意】RETRY_EXPONENTIAL_BACK_OFFを設定すると、処理時間が指数関数的に長くなる。 | 2 | 取得元：SetProperty |
| RETRY_STATUS_CODE（リトライ対象のHTTPステータスコード） | 不要 | 読み取り系（Get）の既定でリトライ対象とするHTTPステータスコードを文字列で指定する。複数ある場合は、半角カンマ（,）で区切る。<br>正しい例："500,503"<br>誤った例："500, 503"（半角スペースが入っている） | "429,500,502,503,504" | 取得元：SetProperty |

#### 設定値の考え方

設定値の考え方を以下に示す。

- タイムアウト値
  - タイムアウト後のリトライは、読み取り系（Get）の既定では行い、更新系（Post）の既定では行わない（「[リトライ可否の指定（RetryPolicy）](#リトライ可否の指定retrypolicy)」を参照）。
- リトライ間隔・リトライ間隔増加係数
  - 初回のリトライで失敗した場合、同じリトライ間隔で成功する見込みは薄い。
  - そのため、初回のリトライ間隔は短めに設定し、リトライ間隔増加係数を設ける。
- 想定最大レスポンス時間
  - プロパティがデフォルト値で、1回の応答が500msの場合の例を以下に示す（待機時間は基準値で計算する）。

    ```text
    初回レスポンス時間(500ms)＋リトライ間隔(500ms)
    ＋1回目リトライレスポンス時間(500ms)＋リトライ間隔(1000ms)
    ＋2回目リトライレスポンス時間(500ms)＋リトライ間隔(2000ms)
    ＋3回目リトライレスポンス時間(500ms)
    ＝5500ms
    ```

  - 想定最大レスポンス時間の最大値は、RETRY_MAX_ELAPSED_TIME（10000ms）に、最後の試行のTIME_OUT（5000ms）を加えた値（15000ms）で決まる。

#### 各プロパティ値設定例

リクエストを使う各ケースに必要なプロパティの設定例を以下に示す。

- リトライしない場合

  ```text
  RETRY_MAX_COUNT="0"
  ```

- 指数バックオフで2回リトライを行う場合（1回目のリトライの前に1秒、2回目のリトライの前に2秒待機する）

  ```text
  RETRY_MAX_COUNT="2"
  RETRY_WAIT_TIME="1000"
  RETRY_EXPONENTIAL_BACK_OFF="2"
  ```

- 固定間隔（2秒）で3回リトライを行う場合

  ```text
  RETRY_MAX_COUNT="3"
  RETRY_WAIT_TIME="2000"
  RETRY_EXPONENTIAL_BACK_OFF="1"
  ```

##### プロパティ値設定時イメージ図

**例1：RETRY_MAX_COUNT=3、RETRY_WAIT_TIME=1000、RETRY_EXPONENTIAL_BACK_OFF=2**

```mermaid
sequenceDiagram
    participant C as ビジネスロジック（httpclient）
    participant S as サーバ
    C->>S: 初回
    S-->>C: 503 Service Unavailable
    Note over C: 1秒
    C->>S: 1回目
    S-->>C: 503 Service Unavailable
    Note over C: 1秒 × 2 = 2秒
    C->>S: 2回目
    S-->>C: 503 Service Unavailable
    Note over C: 1秒 × 2² = 4秒
    C->>S: 3回目
    S-->>C: 503 Service Unavailable
    Note over C: 結果：503 Service Unavailableを返す
```

**例2：RETRY_MAX_COUNT=3、RETRY_WAIT_TIME=2000、RETRY_EXPONENTIAL_BACK_OFF=1**

```mermaid
sequenceDiagram
    participant C as ビジネスロジック（httpclient）
    participant S as サーバ
    C->>S: 初回
    S-->>C: 503 Service Unavailable
    Note over C: 2秒
    C->>S: 1回目
    S-->>C: 503 Service Unavailable
    Note over C: 2秒 × 1 = 2秒
    C->>S: 2回目
    S-->>C: 200 OK
    Note over C: 結果：200 OKを返す
```

## 利用例

本機能の利用例を以下に示す。

### 初期化処理

```golang
// ビジネスロジックの初期化処理
func initBiz(ac component.ApplicationContext, r *gin.Engine) {
    // omitted

    // (1) サービスの作成
    sampleService := service.New(ac.GetHttpClient())

    // omitted
}
```

- （1） サービスの初期化時に、ApplicationContextからHTTPクライアントを取得し、サービスで利用できるようにする。

### GETリクエストを送信する場合

プロパティを設定しない場合は、リトライ対象（「[リトライ対象リスト（既定値）](#リトライ対象リスト既定値)」を参照）の場合に、最大3回リトライを行う。

```golang
package service

// (1) インポート
import (
    // omitted
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/httpclient"
)

type SampleService interface {
    Execute() (any, error)
}

type sampleService struct {
    httpclient httpclient.HttpClient
}

// (2) 初期化処理
func New(httpClient httpclient.HttpClient) SampleService {
    return &sampleService{
        httpclient: httpClient,
    }
}

// (3) ビジネスロジック
func (s *sampleService) Execute() (any, error) {

    // omitted

    // (4) GETリクエスト実行
    respdata, err := s.httpclient.Get(s.DefaultHTTPGetAddress, nil, params, nil)
    if err != nil {
        // omitted
    }
    if respdata.StatusCode != 200 {
        // omitted
    }
    // omitted
}
```

- （1） パッケージをインポートする。
- （2） サービス構造体を初期化する。HTTPクライアントを受け取り、フィールドに設定する。
- （3） ビジネスロジックを実行する。
- （4） GETリクエストを実行する。

### POSTリクエストを送信する場合

プロパティを設定しない場合は、接続確立の失敗と429の場合に、最大3回リトライを行う。

```golang
package service

// (1) インポート
import (
    // omitted
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/httpclient"
)

type SampleService interface {
    Execute() (any, error)
}

type sampleService struct {
    httpclient httpclient.HttpClient
}

// (2) 初期化処理
func New(httpClient httpclient.HttpClient) SampleService {
    return &sampleService{
        httpclient: httpClient,
    }
}

// (3) ビジネスロジック
func (s *sampleService) Execute() (any, error) {

    // omitted

    // (4) POSTリクエスト実行
    respdata, err := s.httpclient.Post(s.DefaultHTTPPostAddress, "application/json", reqBodyJson, nil, nil)
    if err != nil {
        // omitted
    }
    if respdata.StatusCode != 200 {
        // omitted
    }
    // omitted
}
```

- （1） パッケージをインポートする。
- （2） サービス構造体を初期化する。HTTPクライアントを受け取り、フィールドに設定する。
- （3） ビジネスロジックを実行する。
- （4） POSTリクエストを実行する。

### ヘッダを指定する場合

```golang
package service

// (1) インポート
import (
    "net/http"

    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/httpclient"
)

type SampleService interface {
    Execute() (any, error)
}

type sampleService struct {
    httpclient httpclient.HttpClient
}

// (2) 初期化処理
func New(httpClient httpclient.HttpClient) SampleService {
    return &sampleService{
        httpclient: httpClient,
    }
}

// (3) ビジネスロジック
func (s *sampleService) Execute() (any, error) {

    // omitted

    // (4) ヘッダ設定
    header := http.Header{
        "Authorization": []string{"key=xxxxxxx"},
    }
    // (5) GETリクエスト実行
    respdata, err := s.httpclient.Get(s.DefaultHTTPGetAddress, header, nil, nil)
    if err != nil {
        // omitted
    }
    if respdata.StatusCode != 200 {
        // omitted
    }
    // omitted
}
```

- （1） パッケージをインポートする。
- （2） サービス構造体を初期化する。HTTPクライアントを受け取り、フィールドに設定する。
- （3） ビジネスロジックを実行する。
- （4） ヘッダを設定する。
- （5） GETリクエストを実行する。

### リトライ対象をResponseDataから独自に判定する場合

```golang
package service

// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/httpclient"
)

type SampleService interface {
    Execute() (any, error)
}

type sampleService struct {
    httpclient httpclient.HttpClient
}

// (2) 初期化処理
func New(httpClient httpclient.HttpClient) SampleService {
    // (3) カスタムリトライを設定
    httpClient.RegisterResponseHandler(ShouldRetryCustom)
    return &sampleService{
        httpclient: httpClient,
    }
}

// (4) 業務側でリトライ判定をカスタマイズ
func ShouldRetryCustom(res httpclient.ResponseData, err error) (bool, error) {
    if err != nil {
        // 通信エラーはリトライ非対象とする
        return false, err
    }
    responseJson := struct {
        Status string `json:"status"`
    }{}
    _err := json.Unmarshal(res.Body, &responseJson)
    if _err != nil {
        // jsonのUnmarshalに失敗した場合はリトライ非対象
        return false, _err
    }
    // jsonの項目を見て、リトライ対象を判定する
    if responseJson.Status == "error" {
        return true, nil
    }
    return false, nil
}

// (5) ビジネスロジック
func (s *sampleService) Execute() (any, error) {

    // omitted

    // (6) GETリクエスト実行
    respdata, err := s.httpclient.Get(s.DefaultHTTPGetAddress, nil, nil, nil)
    if err != nil {
        // omitted
    }
    if respdata.StatusCode != 200 {
        // omitted
    }
    // omitted
}
```

- （1） パッケージをインポートする。
- （2） サービス構造体を初期化する。HTTPクライアントを受け取り、フィールドに設定する。
- （3） カスタムリトライ関数を登録する。登録すると、既定のリトライ判定（RETRY_STATUS_CODEによる判定）は置き換えられる。
- （4） ビジネスロジック側でリトライ判定をカスタマイズする関数を定義する。
- （5） ビジネスロジックを実行する。
- （6） GETリクエストを実行する。

### エラー原因がタイムアウトかを判定する場合

リクエストに失敗したときのエラー原因がタイムアウトかを判定する例を以下に示す。

```golang
package service

// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/httpclient"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

type sampleService struct {
    httpclient httpclient.HttpClient
}

// (2) 初期化処理
func New(httpClient httpclient.HttpClient) SampleService {
    return &sampleService{
        httpclient: httpClient,
    }
}

func (s *sampleService) Execute() (*entity.Sample, error) {

    // (3) POSTリクエスト
    res, err := s.httpclient.Post(url, httpclient.CONTENTTYPE_JSON, nil, nil, nil)
    if err != nil {
        var netErr net.Error
        // (4) タイムアウトエラーか判定
        if errors.As(err, &netErr) && netErr.Timeout() {
            // タイムアウトエラーの場合の処理を実装
            // omitted
        }
        // それ以外のエラーの場合
        // omitted
    }

    // omitted

}
```

- （1） パッケージをインポートする。
- （2） サービス構造体を初期化する。HTTPクライアントを受け取り、フィールドに設定する。
- （3） Postを呼び出してリクエストを送信する。
- （4） リクエストでエラーが発生した場合に、そのエラーがタイムアウトエラーかどうかを判定する。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

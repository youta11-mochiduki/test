# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_17：HTTPクライアント）

## 機能概要

### 概要

外部サービスへHTTPリクエストを送信するための機能を提供する。  

### 前提条件

前提条件を以下に示す。

なし。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | go.opentelemetry.io/contrib/instrumentation/net/http/otelhttp | 外部へのHTTP呼出しをOpenTelemetryで計装する（[FW_G_BACKEND_27 分散トレーシング](./FW_G_BACKEND_27_分散トレーシング_ソフトウェアフレームワーク機能設計書.md)の方式）。 |
| 2 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### コンポーネント

#### コンポーネント図

コンポーネントの相関図を以下に示す。 構造体が公開されている状態

```mermaid
flowchart LR
    subgraph BL["業務ロジック"]
        Biz["ビジネスロジック"]:::struct
    end

    subgraph FW["ソフトウェアフレームワーク機能"]
        subgraph HC["httpclient（本機能）"]
            HttpClient("HttpClient"):::iface
            HttpClientImpl["HttpClientImpl"]:::struct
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

    subgraph OSS["OSS"]
        OTELHTTP["go.opentelemetry.io/contrib/instrumentation/net/http/otelhttp"]:::struct
        ERR["github.com/cockroachdb/errors"]:::struct
    end

    Biz --- HttpClient
    HttpClient --- HttpClientImpl
    HttpClientImpl --- OTHER
    HttpClientImpl --- OTELHTTP
    HttpClientImpl --- ERR

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style HC fill:#cce5ff,stroke:#000000
    style FW fill:#ffffff,stroke:#000000
    style COL1 fill:none,stroke:none
    style COL2 fill:none,stroke:none
```

httpclient（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| NO | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | ビジネスロジックの構造体。ビジネスロジックの関数、フィールドを使用するため、ビジネスロジック毎に実装する。 |
| 2 | HttpClient | HTTPクライアントのインターフェイス。 |
| 3 | HttpClientImpl | HTTPクライアントの構造体。 |
| 4 | NetHttp | HTTP通信を行うインターフェイス。NetHttpImplがhttp.Clientを保持し、リクエストを送信する。 |
| 5 | commoncontext | コンテキストの取得や設定をする。 |
| 6 | Config | リソースや環境設定の設定をする。 |
| 7 | Logger | ロギングのインターフェイス（logging.Logger）。 |
| 8 | go.opentelemetry.io/contrib/instrumentation/net/http/otelhttp | 外部へのHTTP呼出しをOpenTelemetryで計装する（FW_G_BACKEND_27 分散トレーシングの方式）。 |
| 9 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

## 機能詳細

### API仕様

HTTPクライアントのAPI仕様を以下に示す。

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Get | HTTP GETリクエストを送信。 | 引数 | string | リクエスト先URL | - |
| 1 | Get | HTTP GETリクエストを送信。 | 引数 | http.Header | リクエストヘッダー | - |
| 1 | Get | HTTP GETリクエストを送信。 | 引数 | map\[string\]string | クエリパラメータ | - |
| 1 | Get | HTTP GETリクエストを送信。 | 引数 | *RetryPolicy | リトライ可否。nilの場合は読み取り系の既定値を用いる（[RetryPolicy](#retrypolicy)）。 | - |
| 1 | Get | HTTP GETリクエストを送信。 | 戻値 | [ResponseData](#ResponseData) | レスポンスデータ | [\*http.Response](https://pkg.go.dev/net/http/#Response)を読み込んだ結果 |
| 1 | Get | HTTP GETリクエストを送信。 | 戻値 | error | 通信エラー（net/http Doメソッド結果） | NewRequestが失敗した場合。 ※2<br>HTTPレスポンスを受信した場合は、HTTPステータスコードが2xx以外でも、この戻り値はnilとなる。<br>HTTPステータスコードを含めたエラー情報が必要な場合は、ResponseDataを参照する。 |
| 2 | Post | HTTP POSTリクエストを送信。 | 引数 | string | リクエスト先URL | - |
| 2 | Post | HTTP POSTリクエストを送信。 | 引数 | string | コンテントタイプ | - |
| 2 | Post | HTTP POSTリクエストを送信。 | 引数 | \[\]byte | リクエストボディ | - |
| 2 | Post | HTTP POSTリクエストを送信。 | 引数 | [http](https://pkg.go.dev/net/http/#Header) | リクエストヘッダー | - |
| 2 | Post | HTTP POSTリクエストを送信。 | 引数 | *RetryPolicy | リトライ可否。nilの場合は更新系の既定値を用いる（[RetryPolicy](#retrypolicy)）。 | - |
| 2 | Post | HTTP POSTリクエストを送信。 | 戻値 | [ResponseData](#ResponseData) | レスポンスデータ | [\*http.Response](https://pkg.go.dev/net/http/#Response)を読み込んだ結果。 |
| 2 | Post | HTTP POSTリクエストを送信。 | 戻値 | error | エラーオブジェクト | NewRequestが失敗した場合。 ※2<br>HTTPレスポンスを受信した場合は、HTTPステータスコードが2xx以外でも、この戻り値はnilとなる。<br>HTTPステータスコードを含めたエラー情報が必要な場合は、ResponseDataを参照する。 |
| 3 | Do | HTTP リクエストをnet/httpを使用しながらリトライ送信。 | 引数 | [\*http.Request](https://pkg.go.dev/net/http@go1.17.8#Request) | リクエストデータ | - |
| 3 | Do | HTTP リクエストをnet/httpを使用しながらリトライ送信。 | 引数 | *RetryPolicy | リトライ可否。nilの場合は、リクエストのメソッドに応じた既定値を用いる（GET は読み取り系、それ以外は更新系）。 | - |
| 3 | Do | HTTP リクエストをnet/httpを使用しながらリトライ送信。 | 戻値 | [ResponseData](#ResponseData) | レスポンスデータ | [\*http.Response](https://pkg.go.dev/net/http/#Response)を読み込んだ結果。 |
| 3 | Do | HTTP リクエストをnet/httpを使用しながらリトライ送信。 | 戻値 | error | 通信エラー（net/http Doメソッド結果） | 最後の試行で通信エラーが発生した場合（レスポンスボディの読み込みエラーを含む）。HTTPレスポンスを受信した場合は、HTTPステータスコードが2xx以外でもnil。 ※3 |
| 4 | RegisterResponseHandler | HTTPレスポンスハンドラを登録。 | 引数 | func([ResponseData](#ResponseData), error) (bool, error) | 判定用関数（引数はResponseDataとerror、戻り値はリトライ要否（bool）とerror） | [ResponseData](#ResponseData)をハンドリングする関数（業務で実装）を指定する。<br>当該関数の引数には、リクエストを行った際の戻り値（ResponseData、error）が渡される。<br>要否判定の戻り値として、１.リトライ要否（true：リトライする）、2.任意のerrorを返却する。<br>例えば、レスポンスボディの内容を元にリトライ要否を判断するような要件がある場合に利用する。 |
| 5 | SetProperty | 各種パラメータを設定する。 | 引数 | string | 設定項目ID | - |
| 5 | SetProperty | 各種パラメータを設定する。 | 引数 | string | 設定値 | - |
| 5 | SetProperty | 各種パラメータを設定する。 | 戻値 | error | 型エラー | 未知の設定項目IDの場合、エラーを返却する。 |
| 6 | SetupBasicAuth | HTTPリクエスト時に必要なBasic認証の情報を設定する。 | 引数 | string | ログインID | - |
| 6 | SetupBasicAuth | HTTPリクエスト時に必要なBasic認証の情報を設定する。 | 引数 | string | ログインPASS | - |
| 7 | SetTransport | HTTPトランスポートを設定する。 | 引数 | *http.Transport | トランスポート | - |
| 8 | DefaultRetryPolicyForRead | 読み取り系（GET）の既定のリトライ可否を取得する。 | 戻値 | *RetryPolicy | 既定値の構造体。呼び出しごとに新しい構造体を返す。 | [RetryPolicy](#retrypolicy)の項を参照。 |
| 9 | DefaultRetryPolicyForWrite | 更新系（POST など）の既定のリトライ可否を取得する。 | 戻値 | *RetryPolicy | 既定値の構造体。呼び出しごとに新しい構造体を返す。 | [RetryPolicy](#retrypolicy)の項を参照。 |

※1 URLエンコードについては、net/httpライブラリ内部で処理されるため、意識する必要ない（パーセントエンコードでも日本語でも可）。  
※2 <https://pkg.go.dev/net/http>  
※3 <https://pkg.go.dev/github.com/cockroachdb/errors>  

<a id="ResponseData"></a>

#### Post、Getリクエストの返却について

Post,Getの返却結果となる構造体の内容を示す。

| 変数名 | 型 | 説明 |
| --- | --- | --- |
| StatusCode | int | HTTPステータスコードを格納。 |
| Status | string | ステータスを格納。 |
| ContentType | string | ContentTypeを格納。 |
| Body | \[\]byte | 取得したBody部分を格納。 |
| ResponseHeader | [http](https://pkg.go.dev/net/http@go1.17.8#Header) | サーバーからのレスポンスヘッダー。 |

<a id="retrypolicy"></a>

#### リトライ可否の指定（RetryPolicy）

Get、Post、Do は、リトライ可否を表す RetryPolicy を引数で受け取る。引数が nilの場合は既定値を用いる。Get は読み取り系、Post は更新系の既定値を用いる。Do は、リクエストの HTTP メソッドが GET の場合は読み取り系、それ以外は更新系の既定値を用いる。

```go
type RetryPolicy struct {
    StatusCodes     map[int]bool // HTTPステータスコード別のリトライ可否（例: 429: true, 503: false）
    Default         bool         // StatusCodesに無いHTTPステータスコードのリトライ可否
    ConnectionError bool         // 送信前の失敗（接続確立の失敗、接続確立のタイムアウト、名前解決の失敗）
    Timeout         bool         // 応答前の接続断・タイムアウト（結果が不明な失敗）
}
```

StatusCodes の値は、true がリトライする、false がリトライしないことを表す。

既定値は、次の関数で取得する。

- DefaultRetryPolicyForRead()（読み取り系）: ConnectionError: true、Timeout: true、Default: false、StatusCodes: RETRY_STATUS_CODE に指定されたHTTPステータスコードを true、それ以外を false とする。
- DefaultRetryPolicyForWrite()（更新系）: ConnectionError: true、Timeout: false、Default: false、StatusCodes: {429: true, 500: false, 502: false, 503: false, 504: false}。

- 取得関数は、呼び出しごとに新しい構造体を返す（map を共有しない）。
- 業務側で変更する場合は、取得関数から構造体を得て内容を更新し、引数として渡す。
- 冪等であることを業務が判断した場合は、RetryPolicy の次の項目を true にして渡す。冪等かどうかの判断は業務側が行い、フレームワークは判断しない。
  - Timeout
  - StatusCodes のうち、リトライ対象とするHTTPステータスコードの値

  ```golang
  policy := httpclient.DefaultRetryPolicyForWrite()
  policy.Timeout = true
  policy.StatusCodes[503] = true
  res, err := s.httpclient.Post(url, httpclient.CONTENTTYPE_JSON, reqBody, nil, policy)
  ```

- 細かい判定が必要な場合は、RegisterResponseHandler で判定を差し替える。

**リトライ間隔（ジッター）**
- 待機時間の基準値は、RETRY_WAIT_TIME × RETRY_EXPONENTIAL_BACK_OFF<sup>N-1</sup>（N は再試行の回数）とする。
- 実際の待機時間は、基準値の半分に、0 から基準値の半分までの乱数を加えた値とする（equal jitter方式）。リトライの集中を抑える。

**総経過時間の上限**
- 初回の送信から最後の試行までの経過時間（待機時間を含む）が RETRY_MAX_ELAPSED_TIME を超える場合は、次の試行を行わず、その時点の結果またはエラーを返す。

<a id="property"></a>

### プロパティ

本機能で使用するプロパティを以下に示す。

#### 設定項目

HTTPリクエストで必要な設定項目を示す。  
設定は、2.1記載のSetPropertyで行う。  
ただし、各デフォルト値を設定してあり設定値未設定の場合はデフォルト値を用いて動作する。

- 基本的な設定値

| 設定項目 | 型 | 説明 | デフォルト |
| --- | --- | --- | --- |
| TIME_OUT | 整数 | HTTPクライアント タイムアウト時間（ミリ秒）。<br>net/httpパッケージ上では未設定＝制限なしとなっているが、Lambdaの動作時間が限られているため、<br>デフォルト値を設定している。 | 5000 |
| PROXY_URL | 文字列 | プロキシを設定したい場合にURLを設定する。<br>例）<http://userxxxxx:passyyyy@proxy.testsample.com:9999> |  |

- リトライで使用するプロパティ。

| プロパティ名 | 型 | 説明 | デフォルト |
| --- | --- | --- | --- |
| RETRY_MAX_COUNT | 整数 | リトライ対象と判定された場合にリトライする回数（初回の送信とは別に、この回数分リトライする）。ゼロに設定した場合、リトライしない。 | 3 |
| RETRY_WAIT_TIME | 整数 | 初回リトライ間隔（ミリ秒）。実際の待機時間は、ジッターにより増減する（[RetryPolicy](#retrypolicy)の項）。 | 500 |
| RETRY_MAX_ELAPSED_TIME | 整数 | 初回の送信から最後の試行までの経過時間（待機時間を含む）の上限（ミリ秒）。上限を超える場合は次の試行を行わない。Lambdaのタイムアウトより小さい値とする。 | 10000 |
| RETRY_EXPONENTIAL_BACK_OFF | 数値 | リトライ間隔増加係数を指定。 1を指定すると等間隔となる。<br>N回目までの待機時間(ms) ＝<br>RETRY_WAIT_TIME × RETRY_EXPONENTIAL_BACK_OFF<sup>N-1</sup><br>例）<br>RETRY_WAIT_TIME=500<br>RETRY_EXPONENTIAL_BACK_OFF=2<br>初回→1回目：500ミリ秒<br>1回目→2回目：1,000ミリ秒<br>2回目→3回目：2,000ミリ秒<br>【注意】RETRY_EXPONENTIAL_BACK_OFFを設定すると指数関数的に処理時間が長くなる。 | 2 |
| RETRY_STATUS_CODE | 文字列 | 読み取り系（Get）の既定でリトライ対象とするHTTPステータスコード。複数存在する場合は半角カンマ","で区切る。<br>正しい例："500,503"<br>誤った例："500, 503"（半角スペースが入っている。） | "429,500,502,503,504" |

**タイムアウト値**  
・タイムアウト後のリトライは、読み取り系（Get）の既定では行い、更新系（Post）の既定では行わない（[RetryPolicy](#retrypolicy)の項）。  
**リトライ間隔・リトライ間隔増加係数**  
・初回リトライで失敗した場合、同じリトライ間隔で成功する見込みが薄い。  
・初回のリトライ間隔は短めに設定し、リトライ間隔増加係数を設ける。  
**想定最大レスポンス時間**  
＝初回レスポンス時間(500ms)＋リトライ間隔(500ms)  
＋1回目リトライレスポンス時間(500ms)＋リトライ間隔(1000ms)  
＋2回目リトライレスポンス時間(500ms)＋リトライ間隔(2000ms)  
＋3回目リトライレスポンス時間(500ms)  
＝5500ms

#### 各プロパティ値設定例

リクエストを使う各ケースに必要なプロパティ設定例を示す。

- リトライしない場合  
  RETRY_MAX_COUNT="0"

- エクスポネンシャルバックオフで2回リトライを行う場合  
  （〜1回目リトライ：1秒待機 〜2回目リトライ：2秒待機）  
  RETRY_MAX_COUNT="2"  
  RETRY_WAIT_TIME="1000"  
  RETRY_EXPONENTIAL_BACK_OFF="2"

- 固定間隔（2秒）で3回リトライを行う場合  
  RETRY_MAX_COUNT="3"  
  RETRY_WAIT_TIME="2000"  
  RETRY_EXPONENTIAL_BACK_OFF="1"

##### プロパティ値設定時イメージ図

**例1：RETRY_MAX_COUNT=3、RETRY_WAIT_TIME=1000、RETRY_EXPONENTIAL_BACK_OFF=2**

```mermaid
sequenceDiagram
    participant C as 業務ロジック（httpclient）
    participant S as サーバー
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
    Note over C: 結果：503 Service Unavailable を返却
```

**例2：RETRY_MAX_COUNT=3、RETRY_WAIT_TIME=2000、RETRY_EXPONENTIAL_BACK_OFF=1**

```mermaid
sequenceDiagram
    participant C as 業務ロジック（httpclient）
    participant S as サーバー
    C->>S: 初回
    S-->>C: 503 Service Unavailable
    Note over C: 2秒 = 2秒
    C->>S: 1回目
    S-->>C: 503 Service Unavailable
    Note over C: 2秒 × 1 = 2秒
    C->>S: 2回目
    S-->>C: 200 OK
    Note over C: 結果：200 OK を返却
```

### 電文送信のフロー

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
    Inc["リトライ回数 インクリメント<br>待機時間増幅"]:::proc

    Start --> Req
    Req --> Res
    Res -- "StatusCode 200,..." --> OK
    Res -- "リトライ対象（RetryPolicy）" --> Retry
    Res -- "リトライ対象でない" --> Err
    Retry -- "上限に達した" --> Err
    Retry -- "上限に達していない" --> Log
    Log --> Wait
    Wait --> Inc
    Inc --> Req

    classDef term fill:#ffffff,stroke:#000000
    classDef proc fill:#ffffff,stroke:#000000
    classDef decision fill:#ffffff,stroke:#000000
```

### リトライ対象リスト（既定値）

既定値によるリトライ対象を以下に示す。

| 失敗の種類 | 読み取り系（Get） | 更新系（Post） |
| --- | --- | --- |
| 接続確立の失敗（接続確立のタイムアウト、名前解決の失敗など） | 対象 | 対象 |
| 応答前の接続断・タイムアウト | 対象 | 対象外 |
| 429 Too Many Requests | 対象 | 対象 |
| 500 Internal Server Error、502 Bad Gateway、503 Service Unavailable、504 Gateway Timeout | 対象（RETRY_STATUS_CODE） | 対象外 |

（URL、ID_PROXY_URLの文字列の形式が不正な場合は、リトライ対象とはならない。）

### ログ出力仕様

ログは以下のタイミングで出力する。

■リトライが発生する時、警告として出力。

出力する内容を以下に示す。  
・「リトライ回数」  
・エラーでHTTPステータスコードが取得できない場合は「エラー内容」、リトライ対象のHTTPステータスコードの場合は「ステータス」※1  
・「レスポンスボディ」

※1 HTTPステータスコード（数値）ではなく、ステータス（文字列）をログに出力する。  
HTTPステータスコード：504  
ステータス："504 Gateway Timeout"

■通信開始時

出力する内容を以下に示す。  
・URL

■通信終了時  
出力する内容を以下に示す。  
・HTTPステータスコード  
・処理時間  
エラーが発生していた場合は、  
・レスポンスボディ  
・エラー内容

＜出力例＞

初回失敗、リトライ1回目で成功。

```
{"Level":"INFO","Timestamp":"2022-03-10 20:00:00.000","archive":"false","type":"operation","MessageObj":{"内部MsgID":"i.fraw.0005","外部MsgID":"","メッセージ":"リクエスト開始 URL[https://xxx.nonexistserver.com]"}}
{"Level":"WARN","Timestamp":"2022-03-10 20:00:00.100","archive":"false","type":"operation","MessageObj":{"内部MsgID":"w.fraw.0002","外部MsgID":"","メッセージ":"初回HTTP処理失敗、リトライ実施 [Get \"https://xxx.nonexistserver.com\": context deadline exceeded (Client.Timeout exceeded while awaiting headers)],レスポンスボディ[]"}}
{"Level":"INFO","Timestamp":"2022-03-10 20:00:01.200","archive":"false","type":"operation","MessageObj":{"内部MsgID":"i.fraw.0006","外部MsgID":"","メッセージ":"リクエスト終了 ステータスコード[200]"}}
```

接続エラーで3回リトライが発生した場合。

```
{"Level":"INFO","Timestamp":"2022-03-10 20:00:00.000","archive":"false","type":"operation","MessageObj":{"内部MsgID":"i.fraw.0005","外部MsgID":"","メッセージ":"リクエスト開始 URL[https://xxx.nonexistserver.com]"}}
{"Level":"WARN","Timestamp":"2022-03-10 20:00:00.100","archive":"false","type":"operation","MessageObj":{"内部MsgID":"w.fraw.0002","外部MsgID":"","メッセージ":"初回HTTP処理失敗、リトライ実施 [Get \"https://xxx.nonexistserver.com\": context deadline exceeded (Client.Timeout exceeded while awaiting headers)],レスポンスボディ[]"}}
{"Level":"WARN","Timestamp":"2022-03-10 20:00:01.200","archive":"false","type":"operation","MessageObj":{"内部MsgID":"w.fraw.0002","外部MsgID":"","メッセージ":"1回目リトライHTTP処理失敗、リトライ実施 [Get \"https://xxx.nonexistserver.com\": context deadline exceeded (Client.Timeout exceeded while awaiting headers)],レスポンスボディ[]"}}
{"Level":"WARN","Timestamp":"2022-03-10 20:00:03.300","archive":"false","type":"operation","MessageObj":{"内部MsgID":"w.fraw.0002","外部MsgID":"","メッセージ":"2回目リトライHTTP処理失敗、リトライ実施 [Get \"https://xxx.nonexistserver.com\": context deadline exceeded (Client.Timeout exceeded while awaiting headers)],レスポンスボディ[]"}}
{"Level":"INFO","Timestamp":"2022-03-10 20:00:07.400","archive":"false","type":"operation","MessageObj":{"内部MsgID":"i.fraw.0006","外部MsgID":"","メッセージ":"リクエスト終了 ステータスコード[] レスポンスボディ[] エラー[Get \"https://xxx.nonexistserver.com\": context deadline exceeded (Client.Timeout exceeded while awaiting headers)]"}}
```

ステータスエラーで4回リトライが発生した場合。

```
{"Level":"INFO","Timestamp":"2022-03-10 20:00:00.100","archive":"false","type":"operation","MessageObj":{"内部MsgID":"i.fraw.0005","外部MsgID":"","メッセージ":"リクエスト開始 URL[https://xxx.existsampleserver.com]"}}
{"Level":"WARN","Timestamp":"2022-03-10 20:00:00.200","archive":"false","type":"operation","MessageObj":{"内部MsgID":"w.fraw.0002","外部MsgID":"","メッセージ":"初回HTTP処理失敗、リトライ実施 [502 Bad Gateway],レスポンスボディ[{\"message\": \"commit Error\"}]"}}
{"Level":"WARN","Timestamp":"2022-03-10 20:00:02.300","archive":"false","type":"operation","MessageObj":{"内部MsgID":"w.fraw.0002","外部MsgID":"","メッセージ":"1回目リトライHTTP処理失敗、リトライ実施 [502 Bad Gateway],レスポンスボディ[{\"message\": \"commit Error\"}]"}}
{"Level":"WARN","Timestamp":"2022-03-10 20:00:04.400","archive":"false","type":"operation","MessageObj":{"内部MsgID":"w.fraw.0002","外部MsgID":"","メッセージ":"2回目リトライHTTP処理失敗、リトライ実施 [502 Bad Gateway],レスポンスボディ[{\"message\": \"commit Error\"}]"}}
{"Level":"WARN","Timestamp":"2022-03-10 20:00:06.500","archive":"false","type":"operation","MessageObj":{"内部MsgID":"w.fraw.0002","外部MsgID":"","メッセージ":"3回目リトライHTTP処理失敗、リトライ実施 [502 Bad Gateway],レスポンスボディ[{\"message\": \"commit Error\"}]"}}
{"Level":"INFO","Timestamp":"2022-03-10 20:00:08.600","archive":"false","type":"operation","MessageObj":{"内部MsgID":"i.fraw.0006","外部MsgID":"","メッセージ":"リクエスト終了 ステータスコード[502] レスポンスボディ[{\"message\": \"commit Error\"}] エラー[]"}}
```

### TLS通信

本機能では、TLSの設定を行っていない。HTTPクライアントは net/http の既定の Transport を使用する（SetTransport で差し替え可能）。証明書の検証を無効化する設定（InsecureSkipVerify）は使用しない。

※TLSの最低バージョンと、接続先の証明書をLambdaのルート証明書ストアで検証できることは、接続先ごとに業務側で確認する。

### 分散トレーシング

外部サービスへの呼び出しを、サービス間で同一のリクエストとして追跡できるよう、OpenTelemetry（otelhttp）で計装し、トレース情報を外部へのリクエストに伝搬する。伝搬の方式は FW_G_BACKEND_27 分散トレーシングに従う。

- NewHttpClient は、http.Client の Transport を otelhttp でラップして生成する。リクエストのコンテキストに設定されたトレース情報は、外部へのリクエストに付与される。
- ログ出力の方式は、[FW_G_BACKEND_09 ロギング](./FW_G_BACKEND_09_ロギング_ソフトウェアフレームワーク機能設計書.md)に従う。

- リクエストのコンテキストは、commoncontext.GetContext() から取得する。

### 認証機能

この項目では、Basic認証について記述する。  

#### Basic認証

"SetupBasicAuth"を呼び出すことにより、クエスト実行時にBasic認証を得ることができる。  

利用者はユーザ名とパスワードを平文で渡せばよく、ユーザ名とパスワードの両方が設定されている場合のみ、Basic認証を行う。

設定方法

```
type SampleService interface {
    Execute() (any, error)
}

type sampleService struct {
    httpclient    httpclient.HttpClient
}

func New(httpClient httpclient.HttpClient) SampleService {
    httpClient.SetupBasicAuth(id, pw)
    return &sampleService{
        httpclient: httpClient,
    }
}
```

Basic認証に失敗した場合、通常"401 Unauthorized"で返却されるため、デフォルトではリトライせず終了となる。  
Basic認証に失敗した場合のログ出力例。

```
{"Level":"INFO","Timestamp":"2022-04-18 20:23:30.819","archive":"false","type":"operation","MessageObj":{"内部MsgID":"i.fraw.0005","外部MsgID":"","メッセージ":"リクエスト開始 URL[http://test.com/http_basic_auth]","archive":"false","type":"operation"}}
{"Level":"INFO","Timestamp":"2022-04-18 20:23:30.819","archive":"false","type":"operation","MessageObj":{"内部MsgID":"i.fraw.0006","外部MsgID":"","メッセージ":"リクエスト終了 ステータスコード[401]","archive":"false","type":"operation"}}
```

## 使用例

使用例を以下に示す。

初期化処理（メイン）

```golang
// ビジネスロジックの初期化処理
func initBiz(ac component.ApplicationContext, r *gin.Engine) {
    // omitted

    // (1) サービスの作成
    sampleService := service.New(ac.GetHttpClient())

    // omitted
}
```

- \(1\) サービス初期化時に、componentからHTTPクライアント機能を取得し、サービス側で利用できる状態にする。

- GETリクエストを送信するケース  
  (プロパティ未設定：リクエスト失敗した場合は、3回リトライを行う。)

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
    httpclient    httpclient.HttpClient
}

// (2) 初期化処理
func New(httpClient httpclient.HttpClient) SampleService {
    return &sampleService{
        httpclient: httpClient,
    }
}

// (3) 業務処理
func (s *sampleService) Execute() (any, error) {
    
    // omitted

    // (4) GETリクエスト実行。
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

- \(1\) インポートするパッケージ。
- \(2\) サービス構造体の初期化処理、HTTPクライアント機能を受け取りフィールドにセットする。
- \(3\) サービスの実行処理。
- \(4\) Getリクエストを実行。

- POSTリクエストを送信するケース（ビジネスロジック）。  
  (プロパティ未設定：リクエスト失敗した場合は、3回リトライを行う。)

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

// (3) 業務処理
func (s *sampleService) Execute() (any, error) {
    
    // omitted

    // (4) POSTリクエスト実行
    respdata , err := s.httpclient.Post(s.DefaultHTTPPostAddress, "application/json", reqBodyJson, nil, nil)
    if err != nil {
        // omitted
    }
    if respdata.StatusCode != 200 {
        // omitted
    }
    // omitted
}
```

- \(1\) インポートするパッケージ。
- \(2\) サービス構造体の初期化処理、HTTPクライアント機能を受け取りフィールドにセットする。
- \(3\) サービスの実行処理。
- \(4\) Postリクエストを実行。

- ヘッダーを指定するケース。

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

// (3) 業務処理
func (s *sampleService) Execute() (any, error) {
    
    // omitted
    
    // (4) ヘッダー設定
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

- \(1\) インポートするパッケージ。
- \(2\) サービス構造体の初期化処理、HTTPクライアント機能を受け取りフィールドにセットする。
- \(3\) サービスの実行処理。
- \(4\) ヘッダーを設定。
- \(5\) Getリクエストを実行。

- リトライ対象を[ResponseData](#ResponseData)から独自に判定したい場合。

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
        Status         string `json:"status"`
    }
    _err := json.Unmarshal(res.Body, &responseJson)
    if _err != nil {
        // jsonのUnmarshalに失敗のケースはリトライ非対象
        return false, _err
    }
    // jsonの項目を見て、リトライ対象を判定する
    if responseJson.Status == "error" {
        return true, nil
    }
    return false, nil
}

// (5) 業務処理
func (s *sampleService) Execute() (any, error) {
    
    // omitted
    
    // (6) Getリクエスト実行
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

- \(1\) インポートするパッケージ。
- \(2\) サービス構造体の初期化処理、HTTPクライアント機能を受け取りフィールドにセットする。
- \(3\) カスタムリトライ関数を登録。登録すると、既定のリトライ判定（RETRY_STATUS_CODEによる判定）は置き換えられる。
- \(4\) ビジネスロジック側でリトライ判定をカスタマイズする関数。
- \(5\) サービスの実行処理。
- \(6\) Getリクエストを実行。

- リクエストに失敗したときのエラー原因がタイムアウトの場合

```golang

package service

// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/httpclient"
)

type SampelService interface {
    Execute() (*entity.Sample, error)
}

type sampleService struct {
    httpclient httpclient.HttpClient
}

// (2) 初期化処理
func New(httpClient httpclient.HttpClient) SampelService {
    return &sampleService{
        httpclient: httpClient,
    }
}


func (s *SampleService) Execute(request events.APIGatewayProxyRequest) (events.APIGatewayProxyResponse, error) {
    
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

- \(1\) インポートするパッケージ。
- \(2\) サービス構造体の初期化処理、HTTPクライアント機能を受け取りフィールドにセットする。
- \(3\) Postメソッドを呼び出してリクエストを送信する。
- \(4\) リクエストでエラーが発生した場合に、そのエラーがタイムアウトエラーかどうかを判定する。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

### 並列実行の実装について

HTTPリクエストを行う際、対向システムの応答に数百ミリ秒の時間がかかるため、一度に10回以上のリクエストが必要な実装については並列実行とすることが必要となる。  
HTTPクライアントについては以下の条件でスレッドセーフとなることを確認している。

- HTTPクライアントオブジェクトを使い回さないこと。（以下、実装方法を参照）

#### 実装方法

各リクエストのリクエスト内容やレスポンス内容を保持するために、HTTPクライアントオブジェクトはそれぞれ発行する必要がある。

- 実装例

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

- NGケース(HTTPクライアントオブジェクトを使い回しているため、レスポンス内容等が上書きされるリスクがある)。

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

# ソフトウェアフレームワーク機能設計書（FW_G_COMMON_17：HTTPクライアント）

## 機能概要

### 概要

外部サービスへHTTPリクエストを送信するための機能を提供する。  
オンライン資格確認システムで規定されるAPI認証認可方式に則ったリクエストの送信も含む。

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

コンポーネントの相関図を以下に示す。 構造体が公開されている状態

![](images/httpclient_component.png)

httpclient（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| NO | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | ビジネスロジック。<br>ビジネスロジックの構造体。ビジネスロジックの関数、フィールドを使用するため、ビジネスロジック毎に実装する。 |
| 2 | HttpClient | HTTPクライアントのインターフェイス。 |
| 3 | HttpClientImpl | HTTPクライアントの構造体。 |
| 4 | appcontroller | オンライン処理制御のパッケージ。 |
| 5 | commoncontext | コンテキストの取得や設定をする。 |
| 6 | Config | リソースや環境設定の設定をする。 |
| 7 | Accessor | DBアクセス制御のインターフェイス。 |
| 8 | LoggerImpl | ロギングのインターフェイス。 |
| 9 | DateImpl | システム時刻取得機能の構造体。 |
| 10 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 11 | github.com/aws/aws-xray-sdk-go/v2 | AWS X-Rayを使用する。 |
| 12 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

## 機能詳細

### API仕様

HTTPクライアントのAPI仕様を以下に示す。

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Get | HTTP GETリクエストを送信。 | 引数 | string | リクエスト先URL | - |
| 1 | Get | HTTP GETリクエストを送信。 | 引数 | http.Header | リクエストヘッダー | - |
| 1 | Get | HTTP GETリクエストを送信。 | 引数 | map\[string\]string | クエリパラメータ | - |
| 1 | Get | HTTP GETリクエストを送信。 | 戻値 | [ResponseData](#ResponseData) | レスポンスデータ | [\*http.Response](https://pkg.go.dev/net/http/#Response)を読み込んだ結果 |
| 1 | Get | HTTP GETリクエストを送信。 | 戻値 | error | 通信エラー（net/http Doメソッド結果） | NewRequestが失敗した場合。 ※2<br>ステータスコードNGの場合は、この戻り値はnilとなる。<br>ステータスコードNGを含めたエラー情報が必要な場合は、ResponseData参照。 |
| 2 | Post | HTTP POSTリクエストを送信。 | 引数 | string | リクエスト先URL | - |
| 2 | Post | HTTP POSTリクエストを送信。 | 引数 | string | コンテントタイプ | - |
| 2 | Post | HTTP POSTリクエストを送信。 | 引数 | \[\]byte | リクエストボディ | - |
| 2 | Post | HTTP POSTリクエストを送信。 | 引数 | [http](https://pkg.go.dev/net/http/#Header) | リクエストヘッダー | - |
| 2 | Post | HTTP POSTリクエストを送信。 | 戻値 | [ResponseData](#ResponseData) | レスポンスデータ | [\*http.Response](https://pkg.go.dev/net/http/#Response)を読み込んだ結果。 |
| 2 | Post | HTTP POSTリクエストを送信。 | 戻値 | error | コンテントタイプ | NewRequestが失敗した場合。 ※2<br>ステータスコードNGの場合は、この戻り値はnilとなる。<br>ステータスコードNGを含めたエラー情報が必要な場合は、ResponseData参照。 |
| 3 | Do | HTTP リクエストをnet/httpを使用しながらリトライ送信。 | 引数 | [\*http.Request](https://pkg.go.dev/net/http@go1.17.8#Request) | リクエストデータ | - |
| 3 | Do | HTTP リクエストをnet/httpを使用しながらリトライ送信。 | 戻値 | [ResponseData](#ResponseData) | レスポンスデータ | [\*http.Response](https://pkg.go.dev/net/http/#Response)を読み込んだ結果。 |
| 3 | Do | HTTP リクエストをnet/httpを使用しながらリトライ送信。 | 戻値 | error | 通信エラー（net/http Doメソッド結果） | レスポンスボディの読み込みに失敗した場合。 ※3 |
| 4 | RegisterResponseHandler | HTTPレスポンスハンドラを登録。 | 引数 | func([\*http.Request](https://pkg.go.dev/net/http@go1.17.8#Request), [ResponseData](#ResponseData),error) (bool,error) | 判定用関数（引数/戻り値はshouldRetryを参照） | [ResponseData](#ResponseData)をハンドリングする関数（業務で実装）を指定する。<br>当該関数の引数には、リクエストデータとリクエストを行った際の戻り値が渡される。<br>要否判定の戻り値として、１.リトライ要否（true：リトライする）、2.任意のerrorを返却する。<br>例えば、レスポンスボディの内容を元にリトライ要否を判断するような要件がある場合に利用する。 |
| 5 | SetProperty | 各種パラメータを設定する。 | 引数 | string | 設定項目ID | - |
| 5 | SetProperty | 各種パラメータを設定する。 | 引数 | string | 設定値 | - |
| 6 | SetupBasicAuth | HTTPリクエスト時に必要なBasic認証の情報を設定する。 | 引数 | string | ログインID | - |
| 6 | SetupBasicAuth | HTTPリクエスト時に必要なBasic認証の情報を設定する。 | 引数 | string | ログインPASS | - |
| 7 | SetupTokenAPIAuth | HTTPリクエスト時に必要なTokenAPI認証の情報を設定する。<br>渡されたアカウントで取得したTokenは有効期限がくるまでグローバル変数に保持する。 | 引数 | string | ログインID | - |
| 7 | SetupTokenAPIAuth | HTTPリクエスト時に必要なTokenAPI認証の情報を設定する。<br>渡されたアカウントで取得したTokenは有効期限がくるまでグローバル変数に保持する。 | 引数 | string | ログインPASS | - |
| 7 | SetupTokenAPIAuth | HTTPリクエスト時に必要なTokenAPI認証の情報を設定する。<br>渡されたアカウントで取得したTokenは有効期限がくるまでグローバル変数に保持する。 | 引数 | \*db.Accessor | DBアクセサ | トークン認証情報のLambda外キャッシュ用に使用する。 |
| 7 | SetupTokenAPIAuth | HTTPリクエスト時に必要なTokenAPI認証の情報を設定する。<br>渡されたアカウントで取得したTokenは有効期限がくるまでグローバル変数に保持する。 | 戻値 | error | 型エラー | リソース・環境設定マップに指定のプロパティキーがない場合 ※4 ※5<br>プロパティキーの値が文字列ではない場合に返却される。 |
| 8 | SetupTokenAPIAuthCommon | 共通アカウントを取得しログインAPIリクエストに必要な設定を行う。 | 引数 | \*db.Accessor | DynamoDBアクセサ | - |
| 8 | SetupTokenAPIAuthCommon | 共通アカウントを取得しログインAPIリクエストに必要な設定を行う。 | 戻値 | error | エラーオブジェクト | 環境変数 LAMBDA_ENV_SECRET に値が設定されていない場合。（詳細は[env](#env)を参照） |
| 9 | GetTokenAPI | 認証情報をログインAPIから取得しDynamoDBへの登録を行う（EventBridge向けに公開メソッドとする）。 | 戻り値 | error | エラーオブジェクト | - |
| 10 | UpdateAccountDB | トークン情報を外部キャッシュ(DynamoDB)に登録する。 | 戻り値 | error | エラーオブジェクト | - |
| 11 | PutCacheExclusiveControl | 業務用LambdaでDynamoDB認証情報が異常時にログインAPIへリクエストして新しい認証情報を登録する。<br>同時に実行された場合は、最初にテーブルロックかけた処理のみ走り、他は何もせずロック更新まで待機する。 | 引数 | bool | \[false:ログインAPIをリクエスト/true:リフレッシュをリクエスト\]して外部キャッシュに登録する。 | - |
| 11 | PutCacheExclusiveControl | 業務用LambdaでDynamoDB認証情報が異常時にログインAPIへリクエストして新しい認証情報を登録する。<br>同時に実行された場合は、最初にテーブルロックかけた処理のみ走り、他は何もせずロック更新まで待機する。 | 戻り値 | string | 処理種別 ※6 | - |
| 11 | PutCacheExclusiveControl | 業務用LambdaでDynamoDB認証情報が異常時にログインAPIへリクエストして新しい認証情報を登録する。<br>同時に実行された場合は、最初にテーブルロックかけた処理のみ走り、他は何もせずロック更新まで待機する。 | 戻り値 | error | エラーオブジェクト（処理種別=UPDATE_DB_SELF、UPDATE_DB_OTHER以外） | - |

※1 URLエンコードについては、net/httpライブラリ内部で処理される為、意識する必要ない（パーセントエンコードでも日本語でも可）。  
※2 <https://pkg.go.dev/net/http>  
※3 <https://pkg.go.dev/github.com/cockroachdb/errors>  
※4 リソース・環境設定マップはDynamoDBやログなどの設定を保持する。  
※5 指定のプロパティキーは下記の通り。（詳細は[property](#property)を参照）

- Y00_HTTPCLIENT_OQS_LOGIN_ENDPOINT

- Y00_HTTPCLIENT_OQS_REFRESH_ENDPOINT

- Y00_HTTPCLIENT_OQS_ROLENAME

※6 PutCacheExclusiveControl関数の処理種別については下記のとおり。

- UPDATE_DB_SELF ：自分自身で更新

- UPDATE_DB_OTHER：他人が更新

- UPDATE_DB_NOT ：更新なし（エラー扱い）

- UPDATE_DB_LOCK ：DBロック状態のまま（エラー扱い）※ループ抜けるころには解除されているので有り得ない

- UPDATE_DB_ERROR：エラー（ログインAPIリクエストに失敗した等）（エラー扱い）

<a id="ResponseData"></a>

#### Post、Getリクエストの返却について

Post,Getの返却結果となる構造体の内容を示す。

| 変数名 | 型 | 説明 |
| --- | --- | --- |
| StatusCode | int | ステータスコードを格納。 |
| Status | string | ステータスを格納。 |
| ContentType | string | ContentTypeを格納。 |
| Body | \[\]byte | 取得したBody部分を格納。 |
| ResponseHeader | [http](https://pkg.go.dev/net/http@go1.17.8#Header) | サーバーからのレスポンスヘッダー。 |

<a id="property"></a>

### プロパティ

本機能で使用するプロパティを以下に示す。

#### 認証に必要なプロパティ

トークンAPIで認証に必要な情報（ログインAPIリクエスト先URL、アカウント種別）はAppConfigから参照する。

| No | キー（論理名） | キー（物理名） | 概要 | デフォルト値 |
| --- | --- | --- | --- | --- |
| 1 | ログインAPIエンドポイント | Y00_HTTPCLIENT_OQS_LOGIN_ENDPOINT | トークン情報取得先、ログインAPI URL、<br>オンライン資格確認システム連携（後述のスタブOFFの時のみ）必須。 | - |
| 2 | リフレッシュURL | Y00_HTTPCLIENT_OQS_REFRESH_ENDPOINT | トークン情報取得先、リフレッシュトークンAPI URL、<br>オンライン資格確認システム連携（後述のスタブOFFの時のみ）必須。 | - |
| 3 | オンライン資格確認システム接続用ロール | Y00_HTTPCLIENT_OQS_ROLENAME | "ROLDSK00001"固定値、<br>オンライン資格確認システム連携（後述のスタブOFFの時のみ）必須。 | - |
| 4 | オンライン資格確認システム接続用スタブ | Y00_HTTPCLIENT_OQS_STUB | 値が入っていればスタブ動作用となり認証動作無効となる。<br>Y00_HTTPCLIENT_OQS_LOGIN_ENDPOINT"、Y00_HTTPCLIENT_OQS_ROLENAME設定なしで、SetupTokenAPI関数を呼び出してもエラーとならない。 | - |

トークン情報を外部キャッシュにRead/Writeする際に必要なパラメータを以下に示す。  
・いずれもデフォルト値設定している為、調整が必要なパラメータのみ設定可能。  
・イベントブリッジにより定期的にトークンを取得している為、業務Lambdaは通常トークンAPI認証は行わず指定されたテーブル名から取得するのみとなる。

#### 排他制御で使用するプロパティ

外部キャッシュから取得したものが認証不可となった場合、業務LambdaがトークンAPI認証を行い外部キャッシュに書き込みを行う。その際、同時実行中の業務LambdaがそれぞれトークンAPI認証を行わないように、排他制御を入れる。

| No | キー（論理名） | キー（物理名） | 概要 | デフォルト値 |
| --- | --- | --- | --- | --- |
| 1 | DBテーブル名 | Y00_HTTPCLIENT_DB_TABLENAME | トークン情報を保存するテーブル名。 | authentication_info |
| 2 | ロック自動解除時間 | Y00_HTTPCLIENT_DB_LOCK_EXPIRES | 排他制御の為、ロックしてから自動解除させる時間（ミリ秒）。 | 4000 |
| 3 | ロック状態監視間隔 | Y00_HTTPCLIENT_DB_MONITOR_RETRY_TIME | ロック状態を監視する間隔（ミリ秒）<br>200msより少ない値（200は含まない）は指定不可（エラーとなる）。 | 500 |
| 4 | ロック実施リトライ最大回数 | Y00_HTTPCLIENT_DB_LOCK_RETRY_MAX_COUNT | ロック解除後であっても、トークン未更新（ログインAPI実施していたLambdaが途中で終了した等）だった場合に、ロック実施リトライする制限回数。(例えばLambdaのタイムアウトを8000ミリ秒ロック自動解除2000ミリ秒に必要と仮定した場合、4回以上は設定不可。) | 2 |

#### 設定項目

HTTPリクエストで必要な設定項目を示す。  
設定は、2.1記載のSetPropertyで行う。  
ただし、各デフォルト値を設定してあり設定値未設定の場合はデフォルト値を用いて動作する。

- 基本的な設定値

| 設定項目 | 型 | 説明 | デフォルト |
| --- | --- | --- | --- |
| TIME_OUT | 整数 | HTTPクライアント タイムアウト時間（ミリ秒）。<br>net/httpパッケージ上では未設定＝制限なしとなっているが、Lambdaの動作時間が限られている為、<br>デフォルト値を設定している。 | 5000 |
| PROXY_URL | 文字列 | プロキシを設定したい場合にURLを設定する。<br>例）<http://userxxxxx:passyyyy@proxy.testsample.com:9999> |  |

- リトライで使用するプロパティ。

| プロパティ名 | 型 | 説明 | デフォルト |
| --- | --- | --- | --- |
| Y00_HTTPCLIENT_DB_LOCK_RETRY_MAX_COUNT | 整数 | レスポンスNGだった場合にリトライする回数。ゼロに設定した場合、リトライしない。 | 3 |
| RETRY_WAIT_TIME | 整数 | 初回リトライ間隔（ミリ秒）。 | 500 |
| RETRY_EXPONENTIAL_BACK_OFF | 数値 | リトライ間隔増加係数を指定。 1を指定すると等間隔となる。<br>N回目までの待機時間(ms) ＝<br>RETRY_WAIT_TIME × RETRY_EXPONENTIAL_BACK_OFF<sup>N-1</sup><br>例）<br>RETRY_WAIT_TIME=500<br>RETRY_EXPONENTIAL_BACK_OFF=2<br>初回→1回目：500ミリ秒<br>1回目→2回目：1,000ミリ秒<br>2回目→3回目：2,000ミリ秒<br>【注意】RETRY_EXPONENTIAL_BACK_OFFを設定すると指数関数的に処理時間が長くなる。 | 2 |
| RETRY_STATUS_CODE | 文字列 | リトライ対象ステータスコード。複数存在する場合は半角カンマ","で区切る。<br>OK例："500,503"<br>NG例："500, 503"（半角スペースが入っている。） | "500,502,503,504"<br>項番2.3に詳細記載 |

**タイムアウト値**  
・時刻認証呼出でタイムアウトが発生しないようMDISライブラリのTSATimeOut（3000ms）より大きい値とする。  
・タイムアウト後のリトライについては、リトライしても成功する見込みが薄くLambdaのタイムアウト（下記、想定最大レスポンス時間）に考慮に入れない。  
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

- リトライしたくない場合  
  RETRY_MAX_COUNT="0"

- エクスポネンシャルバックオフで2回リトライを行いたい場合  
  （〜1回目リトライ：1秒待機 〜2回目リトライ：2秒待機）  
  RETRY_MAX_COUNT="2"  
  RETRY_WAIT_TIME="1000"  
  RETRY_EXPONENTIAL_BACK_OFF="2"

- 固定間隔（2秒）で3回リトライを行いたい場合  
  RETRY_MAX_COUNT="3"  
  RETRY_WAIT_TIME="2000"  
  RETRY_EXPONENTIAL_BACK_OFF="1"

##### プロパティ値設定時イメージ図

<img src="images/httpclient_sequence.png" width="600" />

### 電文送信のフロー

電文送信のフローを以下に示す。

<img src="images/httpclient_flow.png" width="480" />

### リトライ対象リスト（デフォルト）

デフォルトでリトライ対象とするケースを以下に示す。

- 接続エラーとなった場合。  
  接続タイムアウトやHostが見つからないなど、ステータスコードが取得されずエラーが返ってきたケース。  
  （URL,ID_PROXY_URLの文字列フォーマットNGの場合はリトライ対象とはならない。）

- 特定のステータスコードで返ってきた場合。  
  デフォルトでの対象コードを以下に示す。

| ステータスコード | ステータス            |
| --- | --- |
| 500              | Internal Server Error |
| 502              | Bad Gateway           |
| 503              | Service Unavailable   |
| 504              | Gateway Timeout       |

### トークン認証

前述の関数"SetTokenAPIAuth"を呼び出すことにより、リクエスト実行時にログインAPIからTokenAPI認証を得ることができる。  
（SetupBasicAuthを呼び出した場合はトークンAPI認証の設定は初期化される。）  
**本機能については、予めEventBridgeにより取得されたトークン情報を参照するため、DynamoDBを使用する。**

**スタブを使った評価を行う場合**  
オンライン資格確認システムAmazon API Gatewayスタブを使った評価をする場合、認証を行わないため認証プロバイダが存在しない環境での動作となるため、Post・Getでエラーとなる。  
以下の設定により"SetTokenAPIAuth"を呼び出す実装を行っていても、認証が無効化となりエラーとならない。

・プロパティ（後述）Y00_HTTPCLIENT_OQS_STUBに値（任意）を設定→SetTokenAPIAuth内部で無効化。  
（詳細は[property](#property)を参照）

#### 用語説明

- ログインAPI  
  トークンを取得する為のHTTPサーバー。

- オンライン資格確認システムAmazon API Gateway  
  業務が接続するHTTPサーバー。

- トークン情報  
  ログインAPIから取得した以下に記す一連の情報。 この情報はDynamoDBに、**loginIdをキーとして**登録を行う（DB項目名は「項目」と同一）。

| 項目 | データ型 | 説明 | DynamoDB情報 |
| --- | --- | --- | --- |
| AuthenticateResult | 文字列 | 認証結果（固定値："0"）。 | Type:S |
| AccessToken | 文字列 | アクセストークン。<br>データ形式例："xxxxx.yyyyyyyyyyyyyyyyyyyy.zzzzzzzzzzzzzzz" | Type:S |
| IdToken | 文字列 | IDトークン。<br>リクエスト時にヘッダーに設定するトークン。<br>データ形式例："xxxxx.yyyyyyyyyyyyyyyyyyyyyyyyy.zzzzzzzzzzzzzzz" | Type:S |
| RefreshToken | 文字列 | リフレッシュトークン。<br>トークンが有効期限切れになった際のログインAPIで使用する。<br>データ形式例："xxxxx.yyyyyyyyyyyyyyyyyyyyyyyyy.zzzzzzzzzzzzzzz" | Type:S |
| IdTokenExpiration | 数値 | トークンの有効期間（秒）。<br>Unix エポック秒 (1970/01/01 00:00:00 UTC からの経過秒数 )<br>例：2022/04/01 00:00:00 JST の場合、1648738800<br>通常、トークンの有効期限はログイン時＋12時間が設定されるため、返却される値は、<br>現在時刻エポック秒＋43,200<br>となる。 | Type:N |

- 内部キャッシュ・外部キャッシュ  
  各Lambda同士で認証情報を共有するためDynamoDBから値を取得する。これを本機能では外部キャッシュと呼ぶ。DynamoDBへの登録はイベントブリッジの機能により、期限切れとなる前に更新を行う。  
  ウォームスタート中については、前回取得した認証情報をLambdaのインメモリ内から取得する。これを本機能では内部キャッシュと呼ぶ。

<a id="env"></a>

#### 設定方法

個別にアカウント情報を取得する場合。

```golang
type sampleServiceImpl struct {
    log           logging.Logger
    apconfig      apconfig.Config
    http          httpclient.HttpClient
}

func New(log logging.Logger, apconfig apconfig.Config, http httpclient.HttpClient, dbAccessor db.Accessor) SampleService {
    http.SetupTokenAPIAuth(id, pw, dbAccessor)
    return &sampleServiceImpl{log: log, apconfig: apconfig, http: http}
}
```

共通のアカウント情報を取得する場合。

```golang
type sampleServiceImpl struct {
    log           logging.Logger
    apconfig      apconfig.Config
    http          httpclient.HttpClient
}

func New(log logging.Logger, apconfig apconfig.Config, http httpclient.HttpClient, dbAccessor db.Accessor) SampleService {
    http.SetupTokenAPIAuthCommon(dbAccessor)
    return &sampleServiceImpl{log: log, apconfig: apconfig, http: http}
}
```

#### トークンAPI認証設定時の動作

- コールドスタート時（コールドスタートから初めてオンライン資格確認システムリクエストした場合）  
  設定されたアカウント情報よりオンライン資格確認システムAmazon API Gatewayリクエスト直前に予め外部キャッシュ(DynamoDB)に登録しておいたトークン情報を取得する。  
  外部キャッシュ(DynamoDB)の値が有効期限切れもしくは認証不可だった場合は(異常ケース：イベントブリッジが動作せずDynamoDBの更新に失敗した場合など。)、テーブルをロック状態にし自らログインAPIを実施、トークン情報を取得する。  
  ログインAPI／リフレッシュで取得しなおした後、 **エラーの有無に関わらずロック解除／トークンの更新**を行う。  
  ログインAPIに失敗した場合はエラー出力しオンライン資格確認システムAmazon API Gatewayリクエストは行わず、Post,Getの戻り値としてはエラーが返ってくる。

NOTE: ログインAPIに失敗した場合の挙動について。エラー返却としLambdaの動作は続ける。エラーログの出力はhttpclient部品では出力しない。

- ウォームスタート時（一度オンライン資格確認システムリクエストを行いウォームスタートをしつづけた場合）  
  コールドスタート時に取得した内部キャッシュ(インメモリ)の情報を使い続ける。 その結果、有効期限切れになった場合は、外部キャッシュ(DynamoDB)を取得する。  
  前述の通り、外部キャッシュの値すら有効期限切れになっている場合は自らリフレッシュを実施する。

・トークン情報の取得（初回取得およびリフレッシュトークン）に失敗した場合は、オンライン資格確認システムAmazon API Gatewayへのアクセスを行わずエラーログを出力する。  
・トークン情報の取得に成功した場合は、IDトークンをオンライン資格確認システムAmazon API Gatewayへのリクエストヘッダー"Authorization"に付与する。

- オンライン資格確認システムAmazon API Gatewayリクエスト結果  
  トークンAPIの設定がされている場合（ログインIDが空文字("")でない場合）、リトライ判定を行う前に以下のチェックを行う。

| ステータスコード | レスポンスボディ | 処理 |
| --- | --- | --- |
| 401（Unauthorized） | code="EGW001"（IDトークンの未指定エラー） | エラーログ(レスポンスボディ)を出力する。デフォルトの設定ではリトライ実施対象外。 |
| 403（Forbidden） | "EGW002"（ IDトークンの検証エラー）<br>"EGW003"（トークンの有効期限切れ） | リフレッシュトークンを実施。 |
| 500（Internal Server Error） |  | 警告ログ(レスポンスボディ)を出力する(デフォルトの設定ではリトライ実施対象)。 |
| 400（Bad Request） |  | オンライン資格確認システム コンテナ起動後リクエスト受け付け不可の際に稀に発生するレスポンス。通常の4xx系のエラーとは異なりサーバー側のエラーとなるため、オンライン資格確認システムに限りリトライとする。 |

リクエスト実行時の動作は以下となる。  
![](images/httpclient_token_api.png)

・①コールドスタート後の最初のリクエスト時、および、ウォームスタート中の有効期限切れ時に実施される。  
・認証関連のエラーを検知した場合は、外部キャッシュ更新処理<sup>※1</sup>を呼出し、②から再実行する。  
+

※1 業務の機能でトークン情報を更新する場合は、同時多発する可能性があるため、排他制御をいれる。  
・最初の更新処理によりテーブル上のlockExpiresを現在時刻＋2000ms<sup>※2</sup>に設定しロックをかける。  
ロックがかかっている条件：lockExpires＞現在時刻  
・後続の処理は、ロックがかかっているため更新されず"ConditionalCheckFailedException"を返却する。  
・その後2秒間<sup>※2</sup>はロック状態となるため後続の処理（"ConditionalCheckFailedException"となった処理）はテーブルの内容を監視し、ロック状態なのかトークンが更新されている状態なのかを判断して待機／終了となる。  
・最初に更新処理したものは、処理が終わったらロックを外す(後続の処理はこのタイミングでトークン更新を検知し終了する)。  
・万が一、最初の更新処理がロックを外す前に異常終了しても2秒後<sup>※2</sup>には自動的にロックが外れた状態となる。  
自動的にロックが外れた後は、トークンが更新されていない為、直後にトークン取得した処理が認証不可となり、再度テーブルロックを実施し、トークンの取得を実行する。  
※2 プロパティY00_HTTPCLIENT_DB_LOCK_EXPIRESで調整可能。  
![](images/httpclient_dynamoDB_exclusion.png)

コールドスタート時のログ

```
{"Level":"INFO","Timestamp":"2022-08-17 15:06:47.223","archive":"false","type":"operation","MessageObj":{"内部MsgID":"i.fraw.0008","外部MsgID":"","メッセージ":"トークン情報取得(DynamoDB)"}}
{-- DynamoDB取得DEBUGログ--}
{"Level":"INFO","Timestamp":"2022-08-17 15:06:47.224","archive":"false","type":"operation","MessageObj":{"内部MsgID":"i.fraw.0005","外部MsgID":"","メッセージ":"リクエスト開始 URL[http://test.com/http_token_gateway]"}}
{"Level":"INFO","Timestamp":"2022-08-17 15:06:47.224","archive":"false","type":"operation","MessageObj":{"内部MsgID":"i.fraw.0006","外部MsgID":"","メッセージ":"リクエスト終了 ステータスコード[200]"}}
```

ウォームスタート時のログ

```
{"Level":"INFO","Timestamp":"2022-08-17 20:23:31.532","archive":"false","type":"operation","MessageObj":{"内部MsgID":"i.fraw.0005","外部MsgID":"","メッセージ":"リクエスト開始 URL[http://test.com/http_token_gateway]","archive":"false","type":"operation"}}
{"Level":"INFO","Timestamp":"2022-08-17 20:23:31.532","archive":"false","type":"operation","MessageObj":{"内部MsgID":"i.fraw.0006","外部MsgID":"","メッセージ":"リクエスト終了 ステータスコード[200]","archive":"false","type":"operation"}}
```

ウォームスタート時(有効期限切れ)のログ

```
{"Level":"INFO","Timestamp":"2022-08-17 15:06:47.241","archive":"false","type":"operation","MessageObj":{"内部MsgID":"i.fraw.0009","外部MsgID":"","メッセージ":"トークンAPI期限切れ"}}
{"Level":"INFO","Timestamp":"2022-08-17 15:06:47.241","archive":"false","type":"operation","MessageObj":{"内部MsgID":"i.fraw.0008","外部MsgID":"","メッセージ":"トークン情報取得(DynamoDB)"}}
{-- DynamoDB取得DEBUGログ--}
{"Level":"INFO","Timestamp":"2022-08-17 15:06:47.242","archive":"false","type":"operation","MessageObj":{"内部MsgID":"i.fraw.0005","外部MsgID":"","メッセージ":"リクエスト開始 URL[http://test.com/http_token_gateway]"}}
{"Level":"INFO","Timestamp":"2022-08-17 15:06:47.242","archive":"false","type":"operation","MessageObj":{"内部MsgID":"i.fraw.0006","外部MsgID":"","メッセージ":"リクエスト終了 ステータスコード[200]"}}
```

##### 全体の流れ

全体のながれを以下に示す。運用上は、DynamoDBに登録しておいたトークン情報から認証情報を取得する動作となる為、予めDynamoDBのテーブルにloginIdをキーとするレコードを登録する必要がある（イベントブリッジより登録される）。

![](images/httpclient_tokencache_flow.png)

| 時間 | 想定動作 |
| --- | --- |
| 1日08:00 | EventBridgeによりログインAPIへリクエスト。取得したトークン情報をDynamoDBに登録。 |
| 1日09:00 | 開局想定。ログインAPIへはアクセスせず、7時に取得したトークン情報を取得。 |
| 1日16:00 | EventBridgeによりログインAPIへリクエスト。取得したトークン情報をDynamoDBに登録。 |
| 1日20:00 | 開局よりウォームスタートを続けたLambdaの内部キャッシュが有効期限切れを迎える。外部キャッシュから取得する。 |
| 1日22:00 | DynamoDB登録済みの情報が失効想定。その場合、Lambdaは自らログインAPIへリクエストし、DynamoDBへの更新を行う。 |
| 2日00:00,09:00 | EventBridgeによりログインAPIへリクエスト。失敗したケースを想定。 |
| 2日11:00 | ビジネスロジックがオンライン資格確認システムにリクエストしようとした時にEventBridgeが起動していなかった為、有効期限切れ。その場合、Lambdaは自らログインAPIへリクエストし、DynamoDBへの更新を行う。 |

### ログ出力仕様

ログは以下のタイミングで出力する。

■リトライが発生する時、警告として出力。

出力する内容を以下に示す。  
・「リトライ回数」  
・エラーでステータス取得不可の場合「エラー内容」、リトライ対象のステータスコードの場合「ステータス」※1  
・「レスポンスボディ」

※1 ステータスコードではなく文字列となるステータスをログに出力する。  
ステータスコード：504  
ステータス："504 Gateway Timeout"

■通信開始時

出力する内容を以下に示す。  
・URL

■通信終了時  
出力する内容を以下に示す。  
・ステータスコード  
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

### 認証機能

この項目では、「Basic認証」「トークン認証（オンライン資格確認システム向け）」について記述する。  
設定時に初期化を行う為、2回設定を行った場合は後で設定した方が有効となる。

#### Basic認証

"SetupBasicAuth"を呼び出すことにより、クエスト実行時にBasic認証を得ることができる。  
（SetupTokenAPIAuthを呼び出した場合はBasic認証の設定は初期化される。）

設定方法

```
type SampleService interface {
    Execute() (any, error)
}

type sampleService struct {
    httpclient    httpclient.HttpClient
}

func New(httpClient httpclient.HttpClient) SampleService {
    http.SetupBasicAuth(id, pw)
    return &sampleService{
        httpclient: httpClient,
    }
}
```

Basic認証に失敗した場合、通常"401 Unauthorized"で返却される為、デフォルトではリトライせず終了となる。  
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

    // サービスの作成 (1)
    sampleService := service.New(ac.GetHttpClient())

    // omitted
}
```

- \(1\) サービス初期化時に、componentからHTTPクライアント機能を取得し、サービス側で利用できる状態にする。

- GETリクエストを送信するケース  
  (プロパティ未設定：リクエスト失敗した場合は、3回リトライを行う。)

```golang
package service

// インポート (1)
import (
    // omitted
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/httpclient"
)

type SampleService interface {
    Execute() (any, error)
}

type sampleService struct {
    httpclient    httpclient.HttpClient
}

// 初期化処理 (2)
func New(httpClient httpclient.HttpClient) SampleService {
    return &sampleService{
        httpclient: httpClient,
    }
}

// 業務処理（3）
func (s *sampleService) Execute() (any, error) {
    
    // omitted

    // GETリクエスト実行。(4)
    respdata, err := s.httpclient.Get(s.DefaultHTTPGetAddress, nil, params)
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

// インポート (1)
import (
    // omitted
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/httpclient"
)

type SampleService interface {
    Execute() (any, error)
}

type sampleService sruct {
    httpclient httpclient.HttpClient
}

// 初期化処理 (2)
ffunc New(httpClient httpclient.HttpClient) SampleService {
    return &sampleService{
        httpclient: httpClient,
    }
}

// 業務処理（3）
func (s *sampleService) Execute() (any, error) {
    
    // omitted

    // POSTリクエスト実行(4)
    respdata , err := s.httpclient.Post(s.DefaultHTTPPostAddress, "application/json", reqBodyJson,nil)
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

// インポート (1)
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/httpclient"
)

type SampleService interface {
    Execute() (any, error)
}

type sampleService struct {
    httpclient httpclient.HttpClient
}

// 初期化処理 (2)
func New(httpClient httpclient.HttpClient) SampleService {
    return &sampleService{
        httpclient: httpClient,
    }
}

// 業務処理（3）
func (s *sampleService) Execute() (any, error) {
    
    // omitted
    
    // ヘッダー設定(4)
    header = map[string]string{
        "Authorization": "key=xxxxxxx",
    }
    // GETリクエスト実行(5)
    respdata, err := s.httpclient.Get(s.DefaultHTTPGetAddress, header, nil)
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
- \(5\) Postリクエストを実行。

- リトライ対象を[ResponseData](#ResponseData)から独自に判定したい場合。

```golang
package service

// インポート(1)
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/httpclient"
)

type SampleService interface {
    Execute() (any, error)
}

type sampleService struct {
    httpclient httpclient.HttpClient
}

// 初期化処理(2)
func New(httpClient httpclient.HttpClient) SampleService {
// カスタムリトライを設定（3）
    httpclient.RegisterResponseHandler(ShouldRetryCustom)
    return &sampleService{
        httpclient: httpClient,
    }
}

// 業務側でリトライ判定をカスタマイズ（4）
func ShouldRetryCustom(req *http.Request, res httpclient.ResponseData, err error) (bool,error) {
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

// 業務処理（5）
func (s *sampleService) Execute() (any, error) {
    
    // omitted
    
    // Getリクエスト実行(6)
    respdata, err := s.httpclient.Get(s.DefaultHTTPGetAddress, nil, nil)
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
- \(3\) カスタムリトライ関数を登録。
- \(4\) ビジネスロジック側でリトライ判定をカスタマイズする関数。
- \(5\) サービスの実行処理。
- \(6\) Getリクエストを実行。

- リクエストに失敗したときのエラー原因がタイムアウトの場合

```golang

package service

// インポート(1)
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/httpclient"
)

type SampelService interface {
    Execute() (*entity.Sample, error)
}

type sampleService struct {
    httpclient httpclient.HttpClient
}

// 初期化処理(2)
func New(httpClient httpclient.HttpClient) SampelService {
    return &sampleService{
        httpclient: httpClient,
    }
}


func (s *SampleService) Execute(request events.APIGatewayProxyRequest) (events.APIGatewayProxyResponse, error) {
    
    // POSTリクエスト(3)
    res, err := s.http.Post(url, httpclient.CONTENTTYPE_JSON, nil, nil)
    if err != nil {
        var netErr net.Error
        // タイムアウトエラーか判定(4)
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

HTTPリクエストを行う際、対向システムの応答に数百ミリ秒の時間がかかる為、一度に10回以上のリクエストが必要な実装については並列実行とすることが必要となる。  
HTTPクライアントについては以下の条件でスレッドセーフとなることを確認している。

- トークン認証を行わないこと。（トークン認証で使用するdbアクセサについてはスレッドセーフを保証できていない。）

- HTTPクライアントオブジェクトを使い回さないこと。（以下、実装方法を参照）

#### 実装方法

各リクエストのリクエスト内容やレスポンス内容を保持する為に、HTTPクライアントオブジェクトはそれぞれ発行する必要がある。

- 実装例

```golang
resBodyByteArray := resp.Body
threadFunc := func() {
    // 各スレッドでHTTPクライアントオブジェクトを作成
    http := httpclient.NewHttpClient(impl.Logw)
    http.Get("xxxxx", nil, nil)
}
for i := 0; i < 20; i++ {
    go threadFunc()
}
```

- NGケース(HTTPクライアントオブジェクトを使い回している為、レスポンス内容等が上書きされるリスクがある)。

```golang
resBodyByteArray := resp.Body
// 1つのHTTPクライアントオブジェクトを使い回し
httpClient := httpclient.NewHttpClient(impl.Logw)
threadFunc := func(http httpclient.HttpClient) {
    http.Get("xxxxx", nil, nil)
}
for i := 0; i < 20; i++ {
    go threadFunc(httpClient)
}
```

- NGケース(SetupTokenAPIAuthを呼び出した場合、リクエスト前にDynamoDBの読み込みを行う為スレッドアンセーフとなる)。

```golang
resBodyByteArray := resp.Body
threadFunc := func() {
    http := httpclient.NewHttpClient(impl.Logw)
    http.SetupTokenAPIAuth(db)
    http.Get("xxxxx", nil, nil)
}
for i := 0; i < 20; i++ {
    go threadFunc()
}
```

### SDKのタイムアウトについて

ビジネスロジックごとにタイムアウト値が異なるため、SDKを使用する機能ではSDKのタイムアウトがLambdaのタイムアウトを上回る可能性がある。  
そのため、SDKにタイムアウトを設定する必要があり、本機能でSDKのタイムアウトも取り扱うこととする。

# ソフトウェアフレームワーク機能設計書（FW_S_WEBFRONT_08：AJAXクライアント）

## 機能概要

### 概要

TypeScript＋Reactで実装するWebフロントエンドのSingle Page Application（SPA）において、Ajax通信のための以下の汎用的な機能を提供する。

- GET、POST、PUT、DELETEメソッドでの通信 （一般的なAPI通信で利用頻度が高いHTTPメソッドを本機能の対象とするが、その他のHTTPメソッドについては、利用要件が生じた際に対応要否を検討する）
- ファイルアップロード、ダウンロードの通信
- 通信エラー時の、エラーレスポンスに応じたエラー（例外）への変換
- 一時的なエラー発生時（ネットワークエラー等）のリトライ

本機能はReactに依存しないTypeScriptのクラスとして提供する。Reactコンポーネントからは、業務APのサービス（API呼び出し関数）やカスタムフックを経由して利用する。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| AJAXクライアントのコンストラクタ | HttpClient(config: ApiRequestConfig, options?: HttpClientOptions) | 引数のconfigを使用してHTTPクライアントのインスタンスを作成する。<br>configには以下を設定する。<br>・ベースURL<br>・タイムアウト値<br>・HTTPヘッダ（項目追加など）<br>optionsでエラーハンドラ、リトライ回数、リトライ対象ステータスコードを指定できる。<br>エラーハンドラが未指定の場合は、デフォルト実装のDefaultHttpClientErrorHandlerに基づく通信エラー処理を実施する。 |
| GETリクエスト送信 | HttpClient.get\<T\>(url: string, params?: object, config?: ApiRequestConfig): Promise\<ApiResponse\<T\>\> | GETリクエストを実行し、データを取得する。 |
| POSTリクエスト送信 | HttpClient.post\<D, T\>(url: string, data?: D, config?: ApiRequestConfig\<D\>): Promise\<ApiResponse\<T\>\> | POSTリクエストを実行し、指定リソースにデータを送信してサーバ側の処理を依頼する。 |
| PUTリクエスト送信 | HttpClient.put\<D, T\>(url: string, data?: D, config?: ApiRequestConfig\<D\>): Promise\<ApiResponse\<T\>\> | PUTリクエストを実行し、指定リソースを更新する。 |
| DELETEリクエスト送信 | HttpClient.delete\<D, T\>(url: string, data?: D, config?: ApiRequestConfig\<D\>): Promise\<ApiResponse\<T\>\> | DELETEリクエストを実行し、指定リソースを削除する。 |
| ファイルアップロード（単一） | HttpClient.uploadFile\<T\>(url: string, file: Record\<string, File\>, additionalData?: Record\<string, unknown\>, onProgress?: (progress: UploadProgress) =\> void, config?: ApiRequestConfig\<FormData\>): Promise\<ApiResponse\<T\>\> | 単一ファイルをアップロードする。 |
| ファイルアップロード（複数） | HttpClient.uploadFiles\<T\>(url: string, files: Record\<string, File[]\>, additionalData?: Record\<string, unknown\>, onProgress?: (progress: UploadProgress) =\> void, config?: ApiRequestConfig\<FormData\>): Promise\<ApiResponse\<T\>\> | 複数ファイルを一度にアップロードする。 |
| ファイルダウンロード | HttpClient.downloadFile\<D\>(url: string, method?: 'GET' \| 'POST', data?: D, onProgress?: (progress: DownloadProgress) =\> void, config?: ApiRequestConfig\<D\>): Promise\<Blob\> | 指定されたURLからファイルをダウンロードする。 |
| 通信エラー処理 | HttpClientErrorHandler.handleError(error: unknown): Error | 通信エラーの内容を判定し、業務APの要件に応じた種別のエラーを返すインタフェース。<br>通常はデフォルト実装のDefaultHttpClientErrorHandlerを利用する。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| axios | Promise<sup>注1</sup>ベースのAPIで実装するHTTPの非同期通信クライアント |
| axios-retry | HTTPリクエスト時の一時的なエラーや通信障害に対して、自動的に再試行を行うaxiosの拡張ライブラリ |

注1：非同期処理の結果を表す組み込みのオブジェクト（<https://developer.mozilla.org/ja/docs/Web/JavaScript/Reference/Global_Objects/Promise>）

### コンポーネント構成

本機能を構成するコンポーネントの構成図と一覧を以下に示す。

- コンポーネント図

  ```mermaid
  flowchart LR
      subgraph app["業務AP"]
          component["Reactコンポーネント／カスタムフック"]
          service["サービス（API呼び出し関数）"]
      end
      subgraph fw["ソフトウェアフレームワーク機能"]
          httpClient["HttpClient"]
          errorHandler["DefaultHttpClientErrorHandler"]
      end
      subgraph oss["OSS"]
          axios["axios"]
          axiosRetry["axios-retry"]
      end
      component --> service
      service --> httpClient
      httpClient --> errorHandler
      httpClient --> axios
      httpClient --> axiosRetry
  ```

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| webfront-fw/http | HttpClient | HTTP通信を実施するクラス。axiosのインスタンスをラップし、axios-retryによるリトライ設定と、DefaultHttpClientErrorHandlerによる通信エラー処理を組み込む。 |
| webfront-fw/http | DefaultHttpClientErrorHandler | HttpClientErrorHandlerのデフォルト実装。 |

業務APのReactコンポーネントから本機能を直接呼び出さず、サービス（API呼び出し関数）を経由して利用する。これにより、画面（コンポーネント）と通信処理の責務を分離する。

### 実現方式

axiosを利用して実装する。axiosではHTTP通信の結果をPromise型で返却するため、業務APでは`async`／`await`で通信結果を扱う。

通常の通信では、HTTPヘッダのContent-Typeを「application/json」に設定し、指定されたデータをJSON形式で送信する。

サーバからの応答がエラー応答の場合に、ステータスコードやレスポンス情報等から判断してシステム共通のエラーハンドリング処理を実施する箇所は、axiosのInterceptors機能は使用せず、HttpClientの各メソッドでaxiosの呼び出しを`try`句内に実装する。catchしたエラーをエラーハンドラのhandleErrorメソッドに渡し、その戻り値のエラーをスローする。

>補足：axiosのInterceptors機能を使用しない理由は以下のとおりである。
>
>- axios-retryは、リトライ時にaxiosインスタンスを再度呼び出してリクエストを送信するため、リトライしたリクエストもすべてのインターセプタを通過する。
>- そのため、レスポンスインターセプタでエラーを変換すると、リトライしたリクエスト内で変換済みのエラー（業務エラー等）が、元のリクエストのインターセプタで再度handleErrorメソッドに渡される。変換済みのエラーはAxiosErrorでないため、本来のエラーがシステムエラー（想定外のエラー）に置き換わってしまう。

各メソッドで例外ハンドリングを行う方式では、axios-retryによるリトライがすべて終了した後の最終的なエラー（AxiosError）に対して、handleErrorメソッドが1回だけ呼び出される。

ファイルアップロード時は、Content-Typeに「multipart/form-data」を設定し、指定されたFileオブジェクトのデータをFormDataで送信する。

ファイルダウンロード時は、以下の流れで実装する。

1. axiosを利用して、指定されたURLからバイナリデータを取得する。
2. 1.で取得したバイナリデータをBlobオブジェクトに変換し、ブラウザがダウンロードするためのリンクを生成する。
3. 2.で生成したリンクをクリックするイベントをトリガーし、ブラウザのダウンロード処理を実行させる。

#### Reactでの利用方針

本機能はReactに依存しないクラスとして提供し、Reactからの利用にあたっては以下の方針とする。

- HttpClientのインスタンスは、業務APのモジュール（例：`src/lib/httpClient.ts`）で生成し、アプリケーション全体で共有する。コンポーネントの描画処理内でインスタンスを生成しない。描画のたびにaxiosインスタンスとリトライ設定が生成されることを防ぐためである。
- コンポーネントのマウント時に実行する通信（`useEffect`内の通信）では、`AbortController`の`signal`を`config`に指定し、アンマウント時に通信をキャンセルする。キャンセルされた通信（axiosのエラーコードが`ERR_CANCELED`）はリトライ対象外とする。React 18以降のStrictModeでは開発時に`useEffect`が2回実行されるが、1回目の通信はキャンセルされる。
- 通信エラーは、業務APのサービスでは原則キャッチせず、呼び出し元へスローする。画面固有の処理が必要なエラー（業務エラー等）のみ画面でキャッチし、それ以外は「FW_S_WEBFRONT_11_集約例外ハンドリング（Webフロント）」機能でハンドリングする。

#### Cookieの扱い

ソフトウェアフレームワーク機能「FW_J_BACKEND_15_ユーザ管理/認証/認可」では、SPAの方式ではあるが、二重ログイン防止の要件からサーバでセッション情報を管理する。クライアントのセッションIDの管理にはCookieを利用する。

本機能はサーバ処理要求時に、ログイン済である場合にセッションIDをサーバへ送信する必要がある。

axiosの場合、Cookieをサーバに送信するための`withCredentials`オプションを`true`に設定することで実現可能である。

#### リクエストタイムアウト

axiosによる通信のリクエストタイムアウト（ms）のデフォルト値は以下とする。

- デフォルトのタイムアウト値：10000ms

個別にタイムアウトを設定したい場合は、インスタンス生成時、または各メソッドの引数（config）で設定可能にする。

#### 通信エラーの処理

通信エラー時の処理は、HttpClientErrorHandlerインタフェースを実装する。本機能ではデフォルト実装であるDefaultHttpClientErrorHandlerを使用することで、HTTP通信でのエラーを、サーバからのエラーレスポンスの種類に応じて業務エラーまたはシステムエラー等に変換する。エラーレスポンスに応じた挙動については「[DefaultHttpClientErrorHandlerクラス](#defaulthttpclienterrorhandlerクラス)」を参照のこと。

そのため、通常、業務開発者は独自でハンドリングをする必要はない。基本的にはデフォルトのエラーハンドラを使用して上位の呼び出し元へ例外をスローし、「FW_S_WEBFRONT_11_集約例外ハンドリング（フロントエンド）」機能を用いてハンドリングする。

なお、業務独自でエラーハンドリングをしたい場合は、DefaultHttpClientErrorHandlerを継承するか、HttpClientErrorHandlerインタフェースを直接実装してカスタムエラーハンドラを定義し、HttpClientのコンストラクタのoptionsで渡すことで適用できる。

#### リトライ

本機能では、ネットワークエラーの場合、または冪等なHTTPメソッドで特定のHTTPステータスが返却された場合にリトライを行う。

axios-retryを利用して実装し、リトライ対象の条件、リトライ回数、およびリトライ間隔を指定しておく。

本機能は、画面APを前提としたクライアント-サーバ間の通信を想定しているため、リトライ設定は以下のとおりとする。

axios-retryの設定方法については[axios-retryのドキュメント](https://github.com/softonic/axios-retry?tab=readme-ov-file#options)を参照のこと。

- リトライ対象のエラー原因

  axios-retryのデフォルト判定条件（`isNetworkOrIdempotentRequestError`関数による判定）に基づき、以下のいずれかのエラーに該当する場合とする。

  - ネットワークエラー（`isNetworkError`関数による判定）
    - ただし、リクエストタイムアウト（AxiosErrorのコードが`ECONNABORTED`）、ユーザキャンセル（`ERR_CANCELED`）はリトライ対象外とする。
  - 冪等なリクエストのサーバエラー（`isIdempotentRequestError`関数による判定）
    - HTTPメソッドがGET、HEAD、OPTIONS、PUT、DELETEのリクエストで、HTTPステータスコードが429、5xxの場合
  - HttpClientのoptionsでリトライ対象ステータスコード（`retryHttpStatusCodes`）を指定した場合は、上記に加え、冪等なリクエストで指定したHTTPステータスコードが返却された場合もリトライ対象とする。

- リトライ回数

  axios-retryのデフォルト値と同様の値とする。

  - 3回

- リトライ間隔

  axios-retryのエクスポネンシャルバックオフ（`exponentialDelay`関数）を、デフォルトの引数のまま使用する。axios-retryの`retryDelay`オプションのデフォルト値は`noDelay`関数（間隔を空けずに即時リトライ）であるため、`retryDelay`オプションに`exponentialDelay`関数を明示的に指定する。

  - リトライ間隔：2<sup>n</sup> × 100ms（n：何回目のリトライか。1回目200ms、2回目400ms、3回目800ms）。100msは`exponentialDelay`関数の`delayFactor`のデフォルト値（`delayFactor=100`）である。
  - ジッター：リトライ間隔の0～20%までのランダムな時間を加算
  - Retry-Afterヘッダ：サーバからのエラーレスポンスにRetry-Afterヘッダが含まれる場合（429、503等）は、上記で計算したリトライ間隔とRetry-Afterヘッダの値のうち、長い方をリトライ間隔とする（ジッターはその値に加算する）。

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### HttpClientクラス

本機能が提供するHTTP通信を実施するクラスである。

各メソッドは、エラー発生時にHttpClientErrorHandlerのhandleErrorメソッドが返却したエラーをスローする（Promiseをrejectする）。エラーの変換はaxiosのインターセプタではなく各メソッド内で行い、handleErrorメソッドはaxios-retryによるリトライの終了後に1回だけ呼び出される（理由は「[実現方式](#実現方式)」を参照のこと）。デフォルト実装のDefaultHttpClientErrorHandlerによりスローされるエラーについては、「[DefaultHttpClientErrorHandlerクラス](#defaulthttpclienterrorhandlerクラス)」を参照のこと。

##### コンストラクタ

HttpClientのインスタンスを生成する。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| コンフィグ | config | ApiRequestConfig | 各HTTP通信で使用する既定のHTTPクライアントのオプションを設定する。 |
| オプション | options | HttpClientOptions | 省略可能。以下のプロパティを持つオブジェクト。 |
| エラーハンドラ | options.errorHandler | HttpClientErrorHandler | 省略可能。HttpClientErrorHandlerインタフェースを実装したクラスのインスタンスを設定することで、個別にエラー処理を設定できる。<br>省略した場合、デフォルト実装であるDefaultHttpClientErrorHandlerが使用される。 |
| リトライ回数 | options.retries | number | 省略可能。通信時のリトライ回数を設定する。省略した場合、デフォルト値（3回）が設定される。デフォルト値は「[リトライ](#リトライ)」を参照のこと。 |
| リトライ対象ステータスコード | options.retryHttpStatusCodes | number[] | 省略可能。デフォルト判定条件に加えてリトライ対象とするHTTPステータスコードを設定する。省略した場合、デフォルト値はなし（デフォルト判定条件のみ）。 |

###### 出力情報

なし。

###### 処理ロジック

1. createAxiosConfig関数で引数のconfigからaxiosの通信設定を作成し、axiosのインスタンスを生成する。
2. 引数で受け取ったエラーハンドラをインスタンス変数に設定する。省略された場合は、DefaultHttpClientErrorHandlerのインスタンスを設定する。
3. axios-retryを使用して、生成したaxiosインスタンスにリトライ設定を行う。設定内容は「[リトライ](#リトライ)」のとおりとする。
   - `retries`：optionsのretriesを設定する。省略された場合は3を設定する。
   - `retryCondition`：`isNetworkOrIdempotentRequestError`関数の判定に加え、optionsのretryHttpStatusCodesが指定された場合は、冪等なリクエストで指定したHTTPステータスコードが返却された場合もリトライ対象とする関数を設定する。ただし、`ECONNABORTED`、`ERR_CANCELED`のエラーはリトライ対象外とする。
   - `retryDelay`：`exponentialDelay`関数を設定する。
   - 通信エラーを変換するレスポンスインターセプタは設定しない。エラーの変換は各メソッドで行う。

###### 例外

なし。

##### getメソッド

GETリクエストを実行し、データを取得する。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 取得先のURL | url | string |  |
| クエリパラメータ | params | object | 省略可能。 |
| コンフィグ | config | ApiRequestConfig | 省略可能。リクエスト設定 |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| APIレスポンスのデータ | - | Promise\<ApiResponse\<T\>\> | APIレスポンスのデータとステータスコード |

###### 処理ロジック

1. axiosのgetメソッドを使用して、指定されたURLからデータを取得する。クエリパラメータがある場合は、それも一緒に送信する。
2. APIレスポンスのデータとステータスコードをApiResponseに設定して返却する。
3. 1.の通信でエラーが発生した場合（axios-retryによるリトライ後も失敗した場合）は、エラーをcatch句で捕捉してエラーハンドラのhandleErrorメソッドに渡し、その戻り値のエラーをスローする。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| HttpClientErrorHandler.handleErrorの戻り値 | GETリクエスト送信時にエラーが発生した場合 | handleErrorメソッドの実装に基づくカスタムエラーをスローする。 |

##### postメソッド

POSTリクエストを実行し、指定リソースにデータを送信してサーバ側の処理を依頼する。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 送信先のURL | url | string |  |
| リクエストボディのデータ | data | any | 省略可能。リクエストボディに設定するデータ |
| コンフィグ | config | ApiRequestConfig\<D\> | 省略可能。リクエスト設定 |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| APIレスポンスのデータ | - | Promise\<ApiResponse\<T\>\> | APIレスポンスのデータとステータスコード |

###### 処理ロジック

1. axiosのpostメソッドを使用して、指定されたURLにデータを送信し、リソースを登録する。登録するデータはリクエストボディに含めて送信する。
2. APIレスポンスのデータとステータスコードをApiResponseに設定して返却する。
3. 1.の通信でエラーが発生した場合（axios-retryによるリトライ後も失敗した場合）は、エラーをcatch句で捕捉してエラーハンドラのhandleErrorメソッドに渡し、その戻り値のエラーをスローする。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| HttpClientErrorHandler.handleErrorの戻り値 | POSTリクエスト送信時にエラーが発生した場合 | handleErrorメソッドの実装に基づくカスタムエラーをスローする。 |

##### putメソッド

PUTリクエストを実行し、指定リソースを更新する。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 更新対象のURL | url | string |  |
| リクエストボディのデータ | data | any | 省略可能。リクエストボディに設定するデータ |
| コンフィグ | config | ApiRequestConfig\<D\> | 省略可能。リクエスト設定 |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| APIレスポンスのデータ | - | Promise\<ApiResponse\<T\>\> | APIレスポンスのデータとステータスコード |

###### 処理ロジック

1. axiosのputメソッドを使用して、指定されたURLにデータを送信し、リソースを更新する。更新するデータはリクエストボディに含めて送信する。
2. APIレスポンスのデータとステータスコードをApiResponseに設定して返却する。
3. 1.の通信でエラーが発生した場合（axios-retryによるリトライ後も失敗した場合）は、エラーをcatch句で捕捉してエラーハンドラのhandleErrorメソッドに渡し、その戻り値のエラーをスローする。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| HttpClientErrorHandler.handleErrorの戻り値 | PUTリクエスト送信時にエラーが発生した場合 | handleErrorメソッドの実装に基づくカスタムエラーをスローする。 |

##### deleteメソッド

DELETEリクエストを実行し、指定リソースを削除する。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 削除対象のURL | url | string |  |
| リクエストボディのデータ | data | any | 省略可能。リクエストボディに設定するデータ |
| コンフィグ | config | ApiRequestConfig\<D\> | 省略可能。リクエスト設定 |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| APIレスポンスのデータ | - | Promise\<ApiResponse\<T\>\> | APIレスポンスのデータとステータスコード |

###### 処理ロジック

1. axiosのdeleteメソッドを使用して、指定されたURLへ送信し、リソースを削除する。データが指定された場合は、configのdataに設定してリクエストボディに含める。
2. APIレスポンスのデータとステータスコードをApiResponseに設定して返却する。
3. 1.の通信でエラーが発生した場合（axios-retryによるリトライ後も失敗した場合）は、エラーをcatch句で捕捉してエラーハンドラのhandleErrorメソッドに渡し、その戻り値のエラーをスローする。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| HttpClientErrorHandler.handleErrorの戻り値 | DELETEリクエスト送信時にエラーが発生した場合 | handleErrorメソッドの実装に基づくカスタムエラーをスローする。 |

##### uploadFileメソッド

単一ファイルをアップロードする。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| アップロード先のURL | url | string |  |
| アップロードするファイル | file | Record\<string, File\> | キーをFormDataのフィールド名とする。 |
| FormDataに追加するオプションデータ | additionalData | Record\<string, any\> | 省略可能。 |
| アップロード進捗を通知するコールバック | onProgress | (progress: UploadProgress) =\> void | 省略可能。 |
| コンフィグ | config | ApiRequestConfig\<FormData\> | 省略可能。リクエスト設定 |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| APIレスポンスのデータ | - | Promise\<ApiResponse\<T\>\> | APIレスポンスのデータとステータスコード |

###### 処理ロジック

1. 送信するファイルをFormDataに追加する。必要に応じて、追加のデータもFormDataに追加する。値がnull、またはundefinedの場合は、文字列化されて送信されることを防止するため、追加の対象としない。
2. Content-Typeに「multipart/form-data」を設定し、axiosのpostメソッドを使用して、指定されたURLにFormDataをアップロードする。axiosの`onUploadProgress`に、進捗をUploadProgressに変換して`onProgress`を呼び出す関数を設定する。
3. APIレスポンスのデータとステータスコードをApiResponseに設定して返却する。
4. 2.の通信でエラーが発生した場合（axios-retryによるリトライ後も失敗した場合）は、エラーをcatch句で捕捉してエラーハンドラのhandleErrorメソッドに渡し、その戻り値のエラーをスローする。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| HttpClientErrorHandler.handleErrorの戻り値 | ファイルアップロード時にエラーが発生した場合 | handleErrorメソッドの実装に基づくカスタムエラーをスローする。 |

##### uploadFilesメソッド

複数ファイルを一度にアップロードする。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| アップロード先のURL | url | string |  |
| アップロードするファイルの配列 | files | Record\<string, File[]\> | キーをFormDataのフィールド名とする。 |
| FormDataに追加するオプションデータ | additionalData | Record\<string, any\> | 省略可能。 |
| アップロード進捗を通知するコールバック | onProgress | (progress: UploadProgress) =\> void | 省略可能。 |
| コンフィグ | config | ApiRequestConfig\<FormData\> | 省略可能。リクエスト設定 |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| APIレスポンスのデータ | - | Promise\<ApiResponse\<T\>\> | APIレスポンスのデータとステータスコード |

###### 処理ロジック

1. 送信するファイルの配列をFormDataに追加する。同一キーのファイルは、同じフィールド名で複数追加する。必要に応じて、追加のデータもFormDataに追加する。値がnull、またはundefinedの場合は、文字列化されて送信されることを防止するため、追加の対象としない。
2. Content-Typeに「multipart/form-data」を設定し、axiosのpostメソッドを使用して、指定されたURLにFormDataをアップロードする。axiosの`onUploadProgress`に、進捗をUploadProgressに変換して`onProgress`を呼び出す関数を設定する。
3. APIレスポンスのデータとステータスコードをApiResponseに設定して返却する。
4. 2.の通信でエラーが発生した場合（axios-retryによるリトライ後も失敗した場合）は、エラーをcatch句で捕捉してエラーハンドラのhandleErrorメソッドに渡し、その戻り値のエラーをスローする。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| HttpClientErrorHandler.handleErrorの戻り値 | ファイルアップロード時にエラーが発生した場合 | handleErrorメソッドの実装に基づくカスタムエラーをスローする。 |

##### downloadFileメソッド

指定されたURLからファイルをダウンロードする。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ダウンロード先のURL | url | string |  |
| HTTPメソッド | method | 'GET' \| 'POST' | 省略可能。デフォルトは'GET'。 |
| 送信データ | data | any | 省略可能。POSTメソッドでデータを送信する際に使用する。 |
| ダウンロード進捗を通知するコールバック | onProgress | (progress: DownloadProgress) =\> void | 省略可能。 |
| コンフィグ | config | ApiRequestConfig\<D\> | 省略可能。リクエスト設定 |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ダウンロードしたファイルのBlob | - | Promise\<Blob\> |  |

###### 処理ロジック

1. レスポンスタイプを`'blob'`に設定する。また、axiosの`onDownloadProgress`に、Content-Lengthヘッダを利用してダウンロード進捗を計算し、DownloadProgressに変換して`onProgress`を呼び出す関数を設定する。
2. 引数のHTTPメソッドに応じて、axiosのgetメソッド、またはpostメソッドを使用し、指定されたURLからデータをダウンロードする。
3. レスポンスヘッダのContent-Dispositionのfilename（filename\*が存在する場合はfilename\*）からファイル名を抽出し、UTF-8でエンコードされたファイル名をデコードする。ファイル名が取得できない場合は、デフォルトのファイル名を設定する。
4. ダウンロードしたBlobデータからオブジェクトURL（URL.createObjectURL）を作成し、a要素のhref属性とdownload属性（ファイル名）に設定してクリックイベントを発生させる。ダウンロード後、a要素を削除し、オブジェクトURLを解放（URL.revokeObjectURL）する。
5. ダウンロードしたBlobを返却する。
6. 2.の通信でエラーが発生した場合（axios-retryによるリトライ後も失敗した場合）は、エラーをcatchし、以下の処理を行う。
   - エラーがAxiosErrorで、レスポンスデータがBlobの場合は、BlobのJSON文字列を解析してオブジェクトに変換し、AxiosErrorのレスポンスデータを再構築する。
   - エラーをエラーハンドラのhandleErrorメソッドに渡し、その戻り値のエラーをスローする。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| HttpClientErrorHandler.handleErrorの戻り値 | サーバでエラーが発生した場合 | サーバでエラーが発生した場合はJSON文字列が返却されるが、レスポンスタイプを`'blob'`としているためBlobとして受信される。BlobのJSON文字列を解析してオブジェクトに変換し、AxiosErrorのレスポンスデータを再構築した後、handleErrorメソッドの実装に基づくカスタムエラーをスローする。 |
| HttpClientErrorHandler.handleErrorの戻り値 | ネットワークエラーやタイムアウトなど、サーバエラー以外のエラーが発生した場合 | レスポンスデータの再構築は行わず、handleErrorメソッドの実装に基づくカスタムエラーをスローする。 |

#### ApiRequestConfig型

HttpClientのAPIが共通して利用するリクエスト設定を定義する。

ApiRequestConfigは、axiosのAxiosRequestConfigインタフェースの別名（`type ApiRequestConfig<D = unknown> = AxiosRequestConfig<D>`）であり、同じものであるため、設定可能な項目は、[axiosのドキュメント](https://github.com/axios/axios?tab=readme-ov-file#request-config)を参照のこと。

| 論理項目名 | 物理項目名 | データ型 | Null可否 | 備考 |
| --- | --- | --- | --- | --- |
| APIリクエスト設定型 | ApiRequestConfig\<D\> | ― | ― | AxiosRequestConfigの別名。axiosのリクエスト設定を表す型 |

#### ApiResponseインタフェース

HttpClientのAPIが共通して利用するレスポンスデータのインタフェースを定義する。

ApiResponseインタフェースのプロパティを以下に示す。

| 論理項目名 | 物理項目名 | データ型 | Null可否 | 備考 |
| --- | --- | --- | --- | --- |
| データ | data | T | × | AxiosResponseのデータ |
| ステータスコード | status | number | × | AxiosResponseのステータスコード |
| メッセージ | message | string | ○ | メッセージ。省略可能 |

#### ApiResponseResultインタフェース

サーバからのエラーレスポンスデータのインタフェースを定義する。

ApiResponseResultインタフェースのプロパティを以下に示す。

| 論理項目名 | 物理項目名 | データ型 | Null可否 | 備考 |
| --- | --- | --- | --- | --- |
| エラーコード | code | string | × | |
| エラーメッセージ | message | string | × | |
| エラーメッセージ詳細 | details | string[] | ○ | 省略可能 |

#### UploadProgress／DownloadProgressインタフェース

アップロード、ダウンロードの進捗を通知するコールバックに渡すデータのインタフェースを定義する。UploadProgressとDownloadProgressは同じプロパティを持つ。

| 論理項目名 | 物理項目名 | データ型 | Null可否 | 備考 |
| --- | --- | --- | --- | --- |
| 送受信済みバイト数 | loaded | number | × | |
| 総バイト数 | total | number | ○ | サーバがContent-Lengthを返却しない場合は未設定 |
| 進捗率 | percent | number | ○ | 0～100の整数。totalが未設定の場合は未設定 |

#### HttpClientErrorHandlerインタフェース

通信エラー時のエラー処理を実装するためのインタフェースである。

HttpClientErrorHandlerインタフェースのメソッドを以下に示す。

| 論理項目名 | 物理項目名 | データ型 | Null可否 | 備考 |
| --- | --- | --- | --- | --- |
| ハンドルエラー関数 | handleError(error: unknown) | Error | × | HttpClientのエラーを、業務APの要件に応じた種別のエラーに変換して返却する関数 |

#### DefaultHttpClientErrorHandlerクラス

HttpClientErrorHandlerのデフォルト実装である。通常は、この実装を利用すればよい。

##### handleErrorメソッド

通信エラーの内容を判定し、「FW_S_WEBFRONT_11_集約例外ハンドリング（Webフロント）」機能が定義する各種カスタムエラーを返却する。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| エラー | error | unknown | 通信時に発生したエラー |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| カスタムエラー | - | Error |  |

###### 処理ロジック

1. 以下の図のとおり、サーバ通信エラーの種別に応じて、「FW_S_WEBFRONT_11_集約例外ハンドリング（Webフロント）」機能が定義する各種カスタムエラーを返却する。HttpClientは返却されたエラーをスローする。

   ```mermaid
   flowchart RL
       server["サーバAP"]
       subgraph fw["AJAXクライアント機能"]
           httpClient["HttpClient<br/>（axios／axios-retry）"]
           handler["DefaultHttpClientErrorHandler"]
       end
       service["サービス（API呼び出し関数）"]
       view["対象画面のコンポーネント"]
       aggregate["集約例外ハンドリング機能<br/>（FW_S_WEBFRONT_11）"]
       errorView["専用エラー画面のコンポーネント"]
       banner["画面のバナーにエラーメッセージ表示"]
       errorMessage["エラーメッセージを表示"]

       server -- "HTTPステータスコード<br/>エラーレスポンス" --> httpClient
       httpClient -- "リトライ後の最終エラー<br/>（handleError呼び出し）" --> handler
       handler -- "ステータスコードに応じたエラーを返却" --> httpClient
       httpClient -- "例外スロー" --> service
       service --> view
       view -- "例外キャッチ<br/>・業務エラー<br/>・特定業務での警告エラー<br/>（例：ログイン画面での認証エラー）" --> banner
       view -- "画面でキャッチされなかった例外" --> aggregate
       aggregate -- "例外キャッチ<br/>・認証エラー、認可エラー、その他の警告エラー<br/>・システムエラー" --> errorView
       errorView --> errorMessage
   ```

   - HttpClientは、axios-retryによるリトライ後も通信に失敗した場合、最終的なエラーをhandleErrorメソッドに渡す。
   - handleErrorメソッドは、サーバからのエラーレスポンスのステータスコードに応じたエラーを決定して返却し、HttpClientがそのエラーを例外（Error）としてスローする。
   - 対象画面で例外をキャッチし、画面にエラーメッセージを表示する（業務エラー、特定業務での警告エラー）。
   - 対象画面でキャッチされなかったすべての例外は、「FW_S_WEBFRONT_11_集約例外ハンドリング（Webフロント）」機能でキャッチし、専用エラー画面へ遷移する（認証エラー、認可エラー、その他の警告エラー、システムエラー）。詳細は「FW_S_WEBFRONT_11_集約例外ハンドリング（Webフロント）」の機能設計書を参照のこと。

2. エラーの種別とスローされるエラーの対応表を以下に示す。

   | エラーの種別 | HTTPステータスコード | スローされるエラー | code |
   | --- | --- | --- | --- |
   | ネットワークエラー（エラーレスポンスなし） | ― | その他の警告エラー（OtherError） | w.fwsc08.8001 |
   | 認証エラー | 401 | 認証エラー（AuthenticationError） | w.fwsc08.8006 |
   | 認可エラー | 403 | 認可エラー（AuthorizationError） | w.fwsc08.8002 |
   | パス誤り | 404 | その他の警告エラー（OtherError） | w.fwsc08.8003 |
   | 許可されていないメソッド | 405 | その他の警告エラー（OtherError） | w.fwsc08.8004 |
   | 同時ログイン制御エラー | 409 | 同時ログイン制御エラー（ConflictError） | w.fwsc08.8005 |
   | レスポンスデータの解析失敗 | 上記以外の4xx、5xx | システムエラー（SystemError） | e.fwsc08.9001 |
   | 入力エラー、業務エラー | 上記以外の4xx | 業務エラー（BusinessError） | （レスポンスデータのコード） |
   | サーバのシステムエラー | 5xx | システムエラー（SystemError） | （レスポンスデータのコード） |
   | 想定外のエラー（AxiosErrorでない） | ― | システムエラー（SystemError） | e.fwsc00.9001 |

エラーレスポンスと、スローされる例外（Error）の詳細は以下のとおりである。

- エラーが、axiosによるサーバ通信エラー（AxiosError）の場合

  - エラーレスポンスがない場合（ネットワークエラー）は、その他の警告エラー（OtherError）をスローする。

    | プロパティ名 | 設定内容 |
    | --- | --- |
    | code | w.fwsc08.8001 |
    | message | サービス呼び出し時にエラーが発生しました。しばらく経ってから実行してください。 |
    | details | undefined |
    | cause | （エラー情報） |

  - エラーレスポンスが存在する場合、HTTPステータスコードに基づくエラーをスローする。

    - 401の場合、認証エラー（AuthenticationError）をスローする。
      - サーバ側で、認証処理に失敗した場合に該当する。
      - その他の警告エラー（OtherError）を継承する特殊なエラーである。

      | プロパティ名 | 設定内容 |
      | --- | --- |
      | code | w.fwsc08.8006 |
      | message | 認証に失敗しました。再度ログインしてください。 |
      | details | なし |
      | cause | なし |

    - 403の場合、認可エラー（AuthorizationError）をスローする。
      - サーバ側で、APIの認可に失敗した場合（権限のないユーザがURIを直接指定して処理実行した場合など）に該当する。
      - その他の警告エラー（OtherError）を継承する特殊なエラーである。

      | プロパティ名 | 設定内容 |
      | --- | --- |
      | code | w.fwsc08.8002 |
      | message | 認可に失敗しました。権限がない可能性があります。 |
      | details | なし |
      | cause | なし |

    - 404の場合、その他の警告エラー（OtherError）をスローする。
      - サーバ側で、パス誤りなどの、指定したパスが存在しない場合（ユーザがURIを直接指定して処理実行した場合など）に該当する。

      | プロパティ名 | 設定内容 |
      | --- | --- |
      | code | w.fwsc08.8003 |
      | message | パスが誤っています。 |
      | details | なし |
      | cause | なし |

    - 405の場合、その他の警告エラー（OtherError）をスローする。
      - 指定されたHTTPメソッドが許可されていない場合に該当する。

      | プロパティ名 | 設定内容 |
      | --- | --- |
      | code | w.fwsc08.8004 |
      | message | 許可されていないメソッドです。 |
      | details | なし |
      | cause | なし |

    - 409の場合、同時ログイン制御エラー（ConflictError）をスローする。
      - サーバ側で、同一ユーザによる同時ログインに失敗した場合（ログイン済みユーザのセッションが有効な場合に再度ログインした場合など）に該当する。
      - その他の警告エラー（OtherError）を継承する特殊なエラーである。

      | プロパティ名 | 設定内容 |
      | --- | --- |
      | code | w.fwsc08.8005 |
      | message | 現在、他の端末でログイン中のため、ログインできません。 |
      | details | なし |
      | cause | なし |

    - 上記以外の4xx、5xxで、レスポンスデータの解析に失敗した場合（isApiResponseResult関数の判定結果がfalseの場合）、システムエラー（SystemError）をスローする。
      - 警告ログを出力する。

      | プロパティ名 | 設定内容 |
      | --- | --- |
      | code | e.fwsc08.9001 |
      | message | サーバからエラーが返却されましたがレスポンスの解析に失敗しました。 |
      | details | undefined |
      | cause | （エラー情報） |

    - その他の4xxの場合、業務エラー（BusinessError）をスローする。
      - サーバ側で、入力エラー、業務エラーが発生した場合に該当する。
      - サーバからのエラーレスポンスに含まれるエラーメッセージが格納される。

      | プロパティ名 | 設定内容 |
      | --- | --- |
      | code | （レスポンスデータのコード） |
      | message | （レスポンスデータのメッセージ） |
      | details | （レスポンスデータの詳細）※入力エラーのみ |
      | cause | なし |

    - 5xxの場合、システムエラー（SystemError）をスローする。
      - サーバ側でシステムエラーが発生した場合に該当する。
      - サーバからのエラーレスポンスに含まれるエラーメッセージが格納される。

      | プロパティ名 | 設定内容 |
      | --- | --- |
      | code | （レスポンスデータのコード） |
      | message | （レスポンスデータのメッセージ） |
      | details | なし |
      | cause | なし |

- エラーが、axiosによるサーバ通信エラー（AxiosError）でない場合

  - 想定外のエラーのため、システムエラー（SystemError）をスローする。

    | プロパティ名 | 設定内容 |
    | --- | --- |
    | code | e.fwsc00.9001 |
    | message | 想定外のエラーが発生しました。[（エラー詳細）] |
    | details | AxiosErrorでないエラーが設定されています。 |
    | cause | （エラー情報） |

###### 例外

なし。

#### ユーティリティ関数

共通で利用するクラス外のユーティリティ関数のAPI仕様を以下に示す。

##### isApiResponseResult関数

レスポンスデータがApiResponseResultインタフェースの型と一致するかを判定する型ガード関数である。型ガードについては[TypeScriptのドキュメント](https://www.typescriptlang.org/docs/handbook/2/narrowing.html#using-type-predicates)を参照のこと。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスデータ | value | unknown | サーバからのレスポンスデータ |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 判定結果 | - | value is ApiResponseResult | レスポンスデータがApiResponseResultのインタフェースと一致する場合はtrue、不一致の場合はfalseを返却する。 |

###### 処理ロジック

1. 以下のいずれかに該当する場合、ApiResponseResultのインタフェースと不一致とみなし、falseを返却する。いずれにも該当しない場合、trueを返却する。
   - valueがオブジェクトでない、またはnull
   - value内のcodeプロパティが文字列でない
   - value内のmessageプロパティが文字列でない
   - value内のdetailsプロパティが存在し、配列でない
   - value内のdetailsプロパティが存在し、文字列でない要素を含む

###### 例外

なし。

##### createAxiosConfig関数

HttpClientのインスタンス生成時に、axiosの通信設定を作成する。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| コンフィグ | config | ApiRequestConfig | HttpClientのコンストラクタに指定されたコンフィグ |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| axiosの通信設定 | - | AxiosRequestConfig |  |

###### 処理ロジック

1. 入力情報のコンフィグをもとに、axiosの以下のプロパティを設定する。
   - `baseURL`：入力情報のコンフィグの`baseURL`を設定する。
   - `withCredentials`：`true`を設定する。設定理由については「[Cookieの扱い](#cookieの扱い)」を参照のこと。
   - `timeout`：入力情報のコンフィグの`timeout`の値を設定する。`timeout`が未設定の場合は、「[リクエストタイムアウト](#リクエストタイムアウト)」に記載のデフォルトのタイムアウト値（10000ms）を設定する。
   - `headers`：HTTPリクエストヘッダのContent-Typeにapplication/jsonを設定する。また、入力情報のコンフィグにHTTPヘッダの設定がある場合は、`headers`に追加する。

###### 例外

なし。

### プロパティ／環境変数

なし。

## 利用例

本機能の利用例を以下に示す。

### HttpClientのインスタンス生成

アプリケーション全体で共有するHttpClientのインスタンスを、業務APのモジュールで生成する。

```typescript
// (1) ライブラリのインポート
import { HttpClient } from 'webfront-fw/http'

// (2) HttpClientのインスタンス生成
export const httpClient = new HttpClient({
  baseURL: 'https://api.example.com',
  timeout: 30000, // 省略時はデフォルト値の10000ms
})
```

1. ライブラリのインポート
   AJAXクライアント機能を使用するために必要なクラスをインポートする。
2. HttpClientのインスタンス生成
   baseURLを指定してHttpClientを初期化し、エクスポートする。コンポーネント内では生成しない。baseURLは、業務APのビルドツールの環境変数から設定してもよい。また、timeoutを指定すると、このインスタンスを使用するすべての通信のタイムアウト値（ms）を変更できる。

### GETリクエスト

サービスでGETリクエストを送信し、Reactコンポーネントのマウント時にデータを取得する。

```typescript
import type { ApiRequestConfig } from 'webfront-fw/http'
import { httpClient } from '@/lib/httpClient'

// APIレスポンスの型定義
export interface User {
  id: number
  name: string
  email: string
}

export async function fetchUsers(config?: ApiRequestConfig): Promise<User[]> {
  const response = await httpClient.get<User[]>('/users', { active: true }, config) // (1)
  return response.data // (2)
}
```

```tsx
import { useEffect, useState } from 'react'
import { fetchUsers, type User } from '@/services/userService'

export function UserListPage() {
  const [users, setUsers] = useState<User[]>([])

  useEffect(() => {
    const controller = new AbortController() // (3)
    fetchUsers({ signal: controller.signal })
      .then(setUsers)
      .catch(() => {
        // (4)
      })
    return () => controller.abort() // (5)
  }, [])

  return (
    <ul>
      {users.map((user) => (
        <li key={user.id}>{user.name}</li>
      ))}
    </ul>
  )
}
```

1. getメソッドの呼び出し
   `/users`エンドポイントに対してGETリクエストを送信する。クエリパラメータとして`{ active: true }`を指定する。
2. レスポンスの処理
   `response.data`に取得したデータが格納される。`response.status`にはHTTPステータスコードが格納される。
3. `AbortController`の生成
   アンマウント時に通信をキャンセルするため、`AbortController`の`signal`を`config`に指定する。
4. エラーの扱い
   キャンセルされた通信を含め、エラーはここでキャッチされる。画面固有の処理が不要なエラーは、「FW_S_WEBFRONT_11_集約例外ハンドリング（Webフロント）」機能の方式に従って扱う。
5. 通信のキャンセル
   アンマウント時（StrictModeでの開発時の再実行を含む）に通信をキャンセルする。

### POSTリクエスト

画面のイベントハンドラから、サービスを経由してPOSTリクエストを送信する。

```typescript
import { httpClient } from '@/lib/httpClient'

export interface Post {
  id: number
  title: string
  content: string
}

export type NewPost = Omit<Post, 'id'>

export async function createPost(newPost: NewPost): Promise<Post> {
  const response = await httpClient.post<NewPost, Post>('/posts', newPost) // (1)
  return response.data // (2)
}
```

```tsx
import { createPost } from '@/services/postService'

export function PostCreatePage() {
  const handleSubmit = async () => {
    const created = await createPost({ title: 'New Post', content: 'This is a new post.' }) // (3)
    console.log('Created Post:', created)
  }

  return <button onClick={handleSubmit}>登録</button>
}
```

1. postメソッドの呼び出し
   `/posts`エンドポイントに対してPOSTリクエストを送信する。リクエストボディとして新しい投稿データを送信する。
2. レスポンスの処理
   `response.data`に作成された投稿データが格納される。
3. イベントハンドラからの呼び出し
   通信エラーはキャッチせず呼び出し元へスローし、「FW_S_WEBFRONT_11_集約例外ハンドリング（Webフロント）」機能でハンドリングする。

### PUTリクエスト

POSTリクエストと同様のため、省略する。

### DELETEリクエスト

POSTリクエストと同様のため、省略する。

### ファイルアップロード

ファイル選択欄で選択したファイルをアップロードし、進捗を画面に表示する。

```tsx
import { useState, type ChangeEvent } from 'react'
import { httpClient } from '@/lib/httpClient'

interface UploadResult {
  fileId: string
}

export function FileUploadPage() {
  const [percent, setPercent] = useState(0)

  const handleChange = async (e: ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0]
    if (!file) return

    const response = await httpClient.uploadFile<UploadResult>( // (1)
      '/files/upload',
      { fileKey: file },
      { description: 'example' }, // (2)
      (progress) => setPercent(progress.percent ?? 0), // (3)
    )
    console.log('Uploaded File Response:', response.data) // (4)
  }

  return (
    <>
      <input type="file" onChange={handleChange} />
      <progress value={percent} max={100} />
    </>
  )
}
```

1. uploadFileメソッドの呼び出し
   `/files/upload`エンドポイントに対してPOSTリクエストを送信し、単一ファイルをアップロードする。ファイルはフィールド名`fileKey`でFormDataに追加される。
2. 追加データの指定
   ファイルと一緒に送信するデータを指定する。
3. 進捗の通知
   `onProgress`コールバックでアップロードの進捗状況が通知される。ここでは進捗率をstateに設定し、画面に表示する。
4. レスポンスの処理
   `response.data`にアップロード結果が格納される。

### ファイルダウンロード

ボタン押下時にファイルをダウンロードする。

```tsx
import { httpClient } from '@/lib/httpClient'

export function FileDownloadPage() {
  const handleClick = async () => {
    const blob = await httpClient.downloadFile('/files/example', 'GET', undefined, (progress) => { // (1)
      console.log('Download Progress:', progress) // (2)
    })
    console.log('Downloaded Blob:', blob) // (3)
  }

  return <button onClick={handleClick}>ダウンロード</button>
}
```

1. downloadFileメソッドの呼び出し
   `/files/example`エンドポイントに対してGETリクエストを送信し、ファイルをダウンロードする。ブラウザのダウンロード処理は本機能が実行する。
2. 進捗の通知
   `onProgress`コールバックでダウンロードの進捗状況が通知される。
3. レスポンスの処理
   ダウンロードしたファイルが`Blob`として返却される。

### エラーハンドリング

基本的にはデフォルトのエラーハンドラを使用して上位の呼び出し元へ例外をスローし、「FW_S_WEBFRONT_11_集約例外ハンドリング（Webフロント）」機能を用いてハンドリングする。

業務独自でエラーハンドリングをしたい場合は、DefaultHttpClientErrorHandlerを継承するか、HttpClientErrorHandlerインタフェースを直接実装してカスタムエラーハンドラを定義し、HttpClientのコンストラクタのoptionsで渡すことで適用する。エラーは、業務エラー（BusinessError）を継承したカスタムエラークラスを作成するとよい。

本項の方法は、業務個別でしか処理できない場合を除いて使用しない方針とする。

```typescript
import axios from 'axios'
import { DefaultHttpClientErrorHandler, HttpClient, isApiResponseResult } from 'webfront-fw/http'
import { BusinessError } from 'webfront-fw/error'

// 在庫不足エラー（BusinessErrorを継承したカスタムエラー）
export class InventoryError extends BusinessError {}

// (1)
class CustomErrorHandler extends DefaultHttpClientErrorHandler {
  handleError(error: unknown): Error {
    const data = axios.isAxiosError(error) ? error.response?.data : undefined
    // 特定のエラーコードに対して特別な処理
    if (isApiResponseResult(data) && data.code === 'E001') {
      return new InventoryError(data.code, '在庫が不足しています。', data.details) // (2)
    }
    // それ以外は親クラスのデフォルト処理を使用
    return super.handleError(error)
  }
}

// (3)
export const orderHttpClient = new HttpClient(
  { baseURL: 'https://api.example.com' },
  { errorHandler: new CustomErrorHandler() },
)
```

```typescript
import { InventoryError, orderHttpClient } from '@/lib/orderHttpClient'

interface OrderData {
  itemId: string
  quantity: number
}

export async function order(orderData: OrderData): Promise<void> {
  try {
    await orderHttpClient.post('/order', orderData)
  } catch (error) {
    // (4)
    if (error instanceof InventoryError) {
      // 在庫不足固有の業務エラー時の処理を記載
    }
    throw error
  }
}
```

1. カスタムエラーハンドラの定義
   DefaultHttpClientErrorHandlerを継承するか、HttpClientErrorHandlerインタフェースを直接実装して、カスタムエラーハンドラクラスを定義する。
2. エラーメッセージ
   エラーメッセージを定義する。実際には、メッセージはメッセージ管理機能を利用して取得するとよい。
3. HttpClientの初期化
   カスタムエラーハンドラをoptionsのerrorHandlerに指定して、HttpClientを初期化する。
4. エラーハンドリング
   HTTP通信でのエラーをキャッチして処理する。固有の処理が不要なエラーは再スローする。

## その他

### システム基盤とのインタフェース

#### サーバのURLドメインの配慮

本システムでは、SPAによる実現のため、静的コンテンツを配信するWebサーバと、サーバAPIを処理するAPサーバに分かれる。

ソフトウェアフレームワーク機能「FW_J_BACKEND_15_ユーザ管理/認証/認可」では、クライアントのセッションIDをCookieで管理する。ログイン時にサーバAPIからSet-Cookieのレスポンスヘッダで送信されたCookieをブラウザに保存し、以降の処理でCookieを送信できるようにするため、WebサーバとAPサーバの間でCookieをやりとりできなければならない。

Cookieはオリジン（スキーム(http/https)、ホスト名、ポート番号の組み合わせ）に基づいて送信先が制御される。WebサーバとAPサーバのホスト名が異なる場合、APサーバ側で発行するCookieのDomain属性に親ドメインを指定することで、その親ドメインおよび配下のサブドメインに対してCookieを送信可能とする。

また、WebサーバとAPサーバのオリジンが異なる場合、`withCredentials`を`true`とした通信を許可するため、APサーバ側でCORSの設定（Access-Control-Allow-Credentials: true、Access-Control-Allow-Originへのワイルドカード以外のオリジン指定）が必要である。

### 利用するDBテーブル

なし。
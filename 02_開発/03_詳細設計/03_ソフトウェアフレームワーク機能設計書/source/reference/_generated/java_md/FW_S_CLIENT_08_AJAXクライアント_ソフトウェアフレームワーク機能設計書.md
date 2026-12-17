# ソフトウェアフレームワーク機能設計書（FW_S_CLIENT_08：AJAXクライアント）

## 機能概要

### 概要

Ajax通信のための以下の汎用的な機能を提供する。

・GET、POSTメソッド等での通信

・ファイルアップロード、ダウンロードの通信

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| AJAXクライントのコンストラクタ | HttpClient(config: ApiRequestConfig&lt;null&gt;, errorHandler: HttpClientErrorHandler) | 引数のconfig を使用して HTTP クライアントのインスタンスを作成する。<br>configには以下を設定する<br>・ベースURL,<br>・タイムアウト値<br>・ヘッダ<br>errorHandlerが未指定の場合は、デフォルトのHttpClientErrorHandlerに基づく通信エラー処理を実施 |
| GETリクエスト送信 | HttpClient.get&lt;T&gt; (url: string, params?:object, config?: ApiRequestConfig&lt;null&gt;): Promise&lt;ApiResponse&lt;T&gt;&gt;メソッド | GETリクエストを実行し、データを取得する。 |
| POSTリクエスト送信 | HttpClient.post&lt;D, T&gt; (url: string, data?: D, config?: ApiRequestConfig &lt;D&gt;): Promise&lt;ApiResponse&lt;T&gt;&gt;メソッド | POSTリクエストを実行し、データを送信する。 |
| PUTリクエスト送信 | HttpClient.put&lt;D, T&gt; (url: string, data?: D, config?: ApiRequestConfig&lt;D&gt;): Promise&lt;ApiResponse&lt;T&gt;&gt;メソッド | PUTリクエストを実行し、指定リソースを更新する。 |
| DELETEリクエスト送信 | HttpClient.delete&lt;D,T&gt; (url: string, data?: D, config?: ApiRequestConfig&lt;D&gt;): Promise&lt;ApiResponse&lt;T&gt;&gt;メソッド | DELETEリクエストを実行し、指定リソースを削除する。 |
| ファイルアップロード（単一） | HttpClient.uploadFile&lt;T&gt; (url: string, file: Record&lt;string, File&gt;, additionalData?: Record&lt;string, any&gt;, onProgress?: (progress: UploadProgress) =&gt; void, config?: ApiRequestConfig&lt;T&gt;): Promise&lt;ApiResponse&lt;T&gt;&gt;メソッド | 単一ファイルをアップロードする。 |
| ファイルアップロード（複数） | HttpClient.uploadFiles&lt;T&gt; (url: string, files: Record&lt;string, File []&gt;, additionalData?: Record&lt;string, any&gt;, onProgress?: (progress: UploadProgress) =&gt; void, config?: ApiRequestConfig&lt;T&gt;): Promise&lt;ApiResponse&lt;T&gt;&gt;メソッド | 複数ファイルを一度にアップロードする。 |
| ファイルダウンロード | <a href="#httpclient.uploadfileメソッド">HttpClient.downloadFile&lt;D&gt; (url: string, method: 'GET' \| 'POST' = 'GET', data?: D, onProgress?: (progress: DownloadProgress) =&gt; void,</a><br><a href="#httpclient.uploadfileメソッド">Config?: ApiRequestConfig&lt;D&gt; ): Promise&lt;Blob&gt;メソッド</a> | 指定されたURLからファイルをダウンロードする。 |
| 通信エラー処理 | HttpClientErrorHandler.handleError(error: unknown) | 各通信のエラーの内容を判定し業務APの要件に応じた種別のエラーを返すインタフェース。<br>通常はデフォルト実装のDefaultClientErrorHanlderを利用する。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| Axios | Promise<sup>注1</sup>ベースのAPIで実装するHttpの非同期通信クライアント |
| AxiosRetry | HTTPリクエスト時に一時的なエラーや通信障害に対して、自動的に再試行を行うAxios拡張ライブラリ |

注1：　非同期処理の結果をコールバックで実装する組み込みのオブジェクト<https://developer.mozilla.org/ja/docs/Web/JavaScript/Reference/Global_Objects/Promise>

### コンポーネント構成

コンポーネントの相関図を以下に示す。

![](images/FW_S_CLIENT_08/image1.png)

### 実現方式

Axiosを利用して実装する。AxiosではHTTP通信の結果をPromise型で返却する。

通常の通信では、HTTPのContent-Typeヘッダを「application/json」に設定し、指定されたデータをJSON形式で送信する。

サーバからの応答がエラー応答の場合、ステータスコードやレスポンス情報等から判断しシステム共通のエラーハンドリング処理を実施する場合には、AxiosのInterceptors機能を使って実装する。

ファイルアップロード時は、Content-Typeに「multipart/form-data」を設定し、指定されたFileオブジェクトデータを送信する。

ファイルダウンロード時は、以下の流れで実装する。

1.  Axiosを利用して、指定されたURLからバイナリデータを取得する。

2.  ①で取得したバイナリデータをBlobオブジェクトに変換し、ブラウザがダウンロードするためのリンクを生成する。

3.  ②で生成したリンクをクリックするイベントをトリガーし、ブラウザのダウンロードダイアログを表示させる。

#### Cookieの扱い

ソフトウェアフレームワーク機能「FW_J_ONLINE_07_IDPW認証」では、SPAの方式ではあるが、二重ログイン防止の要件からサーバでセッション情報を管理する。クライアントのセッションIDの管理にはCookieを利用する。

このため、本機能は、サーバ処理要求時に、ログイン済である場合にセッションIDをサーバへ送信する必要があり、Cookieを送信する機能が必要である。

Axiosの場合、Cookieをサーバに送信するためのオプションとして、withCredentialsオプションをtrueに設定する。

本システムでは通常Cookieの送信が必要なので、デフォルト値は、trueとする。

#### リクエストタイムアウト

Axiosによる通信のリクエストタイムアウト（ms）のデフォルト値は以下とする。

デフォルトのタイムアウト値：10000ms

個別でタイムアウト設定をしたい場合はインスタンス生成、または各メソッドの引数で設定可能にする。

#### 通信エラーの処理

通信エラー時の処理は、HttpClientErrorHandlerインタフェースを実装する。本機能ではデフォルト実装であるDefaultHttpClientErrorHandlerを使用することで、HTTP通信でのエラーは、サーバからエラーレスポンスの種類に応じて、業務エラーまたはシステムエラーに。エラーレスポンスに応じた挙動については「[3.1.6.](#defaulthttpclienterrorhandlerクラス) [DefaultHttpClientErrorHandlerクラス](#defaulthttpclienterrorhandlerクラス)」を参照のこと。

そのため、通常、業務開発者は、独自でハンドリングをする必要はない。基本的にはデフォルトのエラーハンドラと集約例外ハンドリングの機能を使用して、上位の呼び出し元へ例外をスローして、「FW_S_CLIENT_09_集約例外ハンドリング（クライアント）」の機能を用いて、ハンドリングする。

なお、業務独自でエラーハンドリングをしたい場合は、DefaultHttpClientErrorHandler を継承するか、HttpClientErrorHandlerインタフェースを直接実装して、カスタムエラーハンドラを定義し、HttpClientのコンストラクタで渡すことで適用することができる。

#### リトライ

本機能では、ネットワークエラーの場合、または特定のHTTPメソッドのHTTPステータスが返却された場合にリトライを行う。

Axios Retryを利用して実装し、リトライ対象のHTTPステータスコード、リトライ回数、およびリトライ間隔を指定しておく。

本機能は、画面APを前提としたクライアント-サーバ間の通信を想定してるため、リトライ設定は以下の通りとする。

Axios Retryの設定方法については[Axios Retryのドキュメント](https://github.com/softonic/axios-retry?tab=readme-ov-file#options)を参照のこと。

- リトライ対象のエラー原因

Axios Retryのデフォルト判定条件（isNetworkOrIdempotentRequestError関数による判定）に基づき、以下のいずれかのエラーに該当する場合とする。

- ネットワークエラー（isNetworkError関数による判定）

  - ただし、リクエストタイムアウト（AxiosErrorのコードが、ECONNABORTED）、ユーザキャンセル（ERR_CANCELED）はリトライ対象外

- 冪等なリクエストのサーバエラー（isIdempotentRequestError関数による判定）

  - HTTPメソッドがGET、HEAD、OPTIONS、PUT、DELETEのリクエストで、HTTPステータスコードが429、5xxの場合

<!-- -->

- リトライ回数

Axios Retryのデフォルト値と同様の値とする。

- 3回

<!-- -->

- リトライ間隔

Axios Retryのエクスポネンシャルバック（exponentialDelay関数）によるリトライのデフォルト値とする。

- ジッター：リトライ間隔の0～20%までのランダム秒を加算（delayFactor=100）

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### HttpClientクラス

本機能が提供するHTTP通信を実施するAPI仕様について以下に示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| コンストラクタ | HttpClient | I | コンフィグ | config | ApiRequestConfig &lt;null&gt; |
| コンストラクタ | HttpClient | I | エラーハンドラ | 注1 | DefaultHttpClientErrorHandler |
| コンストラクタ | HttpClient | I | リトライ回数 | 注1 | number |
| コンストラクタ | HttpClient | I | リトライ対象ステータスコード | 注1 | number[] |
| コンストラクタ | HttpClient | O | ― | ― | ― |
| GETリクエスト | HttpClient. get | I | 取得先のURL | url | string |
| GETリクエスト | HttpClient. get | I | クエリパラメータ | 注1 | Object |
| GETリクエスト | HttpClient. get | I | APIリクエストコンフィグ | 注1 | ApiRequestConfig&lt;null&gt; |
| GETリクエスト | HttpClient. get | O | APIレスポンス | response | Promise&lt;ApiResponse&lt;T&gt;&gt; |
| POSTリクエスト | HttpClient. post | I | 送信先のURL | url | String |
| POSTリクエスト | HttpClient. post | I | データ | 注1 | D |
| POSTリクエスト | HttpClient. post | I | コンフィグ | 注1 | ApiRequestConfig&lt;D&gt; |
| POSTリクエスト | HttpClient. post | O | APIレスポンス | response | Promise&lt;ApiResponse&lt;T&gt;&gt; |
| PUTリクエスト | HttpClient. put | I | 更新対象のURL | url | String |
| PUTリクエスト | HttpClient. put | I | データ | 注1 | D |
| PUTリクエスト | HttpClient. put | I | コンフィグ | 注1 | ApiRequestConfig&lt;D&gt; |
| PUTリクエスト | HttpClient. put | O | APIレスポンス | response | Promise&lt;ApiResponse&lt;T&gt;&gt; |
| DELETEリクエスト | HttpClient. delete | I | 削除対象のURL | url | String |
| DELETEリクエスト | HttpClient. delete | I | データ | 注1 | D |
| DELETEリクエスト | HttpClient. delete | I | コンフィグ | 注1 | ApiRequestConfig&lt;D&gt; |
| DELETEリクエスト | HttpClient. delete | O | APIレスポンス | response | Promise&lt;ApiResponse&lt;T&gt;&gt; |
| ファイルアップロード（単一） | HttpClient. uploadFile | I | アップロード先のURL | url | string |
| ファイルアップロード（単一） | HttpClient. uploadFile | I | アップロードするファイル | fileRecord | Record&lt;string,File&gt; |
| ファイルアップロード（単一） | HttpClient. uploadFile | I | フォームデータに追加するオプションデータ | 注1 | Record&lt;string, any&gt; |
| ファイルアップロード（単一） | HttpClient. uploadFile | I | アップロード進捗を通知するコールバック | 注1 | (progress: UploadProgress) =&gt; void |
| ファイルアップロード（単一） | HttpClient. uploadFile | I | コンフィグ | 注1 | ApiRequestConfig&lt;FormData&gt; |
| ファイルアップロード（単一） | HttpClient. uploadFile | O | APIレスポンス | response | Promise&lt;ApiResponse&lt;T&gt;&gt; |
| ファイルアップロード（複数） | HttpClient. uploadFiles | I | アップロード先のURL | url | string |
| ファイルアップロード（複数） | HttpClient. uploadFiles | I | アップロードするファイルの配列 | fileRecord | Record&lt;string,File[]&gt; |
| ファイルアップロード（複数） | HttpClient. uploadFiles | I | フォームデータに追加するオプションデータ | 注1 | Record&lt;string, any&gt; |
| ファイルアップロード（複数） | HttpClient. uploadFiles | I | アップロード進捗を通知するコールバック | 注1 | (progress: UploadProgress) =&gt; void |
| ファイルアップロード（複数） | HttpClient. uploadFiles | I | コンフィグ | 注1 | ApiRequestConfig&lt;FormData&gt; |
| ファイルアップロード（複数） | HttpClient. uploadFiles | O | APIレスポンス | response | Promise&lt;ApiResponse&lt;T&gt;&gt; |
| ファイルダウンロード | HttpClient. downloadFile | I | ダウンロード先のURL | url | string |
| ファイルダウンロード | HttpClient. downloadFile | I | HTTPメソッド | method | String |
| ファイルダウンロード | HttpClient. downloadFile | I | データ | 注1 | D |
| ファイルダウンロード | HttpClient. downloadFile | I | ダウンロード進捗を通知するコールバック | 注1 | (progress: DownloadProgress) =&gt; void |
| ファイルダウンロード | HttpClient. downloadFile | I | コンフィグ | 注1 | ApiRequestConfig&lt;D&gt; |
| ファイルダウンロード | HttpClient. downloadFile | O | ダウンロードしたファイルのBlob | blob | Promise&lt;Blob&gt; |

注1：省略可能

###### \
HttpClientコンストラクタ

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| コンフィグ | config | ApiRequestConfig | 各HTTP通信で使用する既定のHttpクライアントのオプションを設定する。 |
| エラーハンドル | errorHandler | HttpClientErrorHandler | 省略可能。設定はHttpClientErrorHandlerインタフェースを実装したクラスを設定することで個別にエラー処理の設定が行える。<br>設定省略した場合、デフォルト実装であるDefaultHttpClientErrorHandlerクラスが使用される。 |
| リトライ回数 | retries | number | 省略可能。<br>通信時のリトライ回数を設定する。設定省略した場合、デフォルト値が設定される。デフォルト値は<a href="#リクエストタイムアウト">リクエストタイムアウト</a>を参照すること。 |
| リトライ対象ステータスコード | retryHttpStatusCodes | number[] | 省略可能。<br>リトライ対象のステータスコードを設定する。設定省略した場合、デフォルト値が設定される。デフォルト値はなし。 |

####### 出力情報

なし。

####### 処理ロジック

######## HttpClientのインスタンス生成

######## 引数で受け取ったオブジェクトをインスタンス変数に設定する。

######## リトライ設定

通信時のリトライ設定を行う。

######## その他設定

通信の前後で行うインターセプタ処理として通信エラー処理の設定を行う。

####### 例外

なし。

###### HttpClient.getメソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名       | 物理項目名 | データ型         | 備考     |
| --- | --- | --- | --- |
|  取得先のURL     | url        | string           |          |
| クエリパラメータ | params     | object           | 省略可能 |
| コンフィグ       | config     | ApiRequestConfig | 省略可能 |

####### 出力情報

| 論理項目名            | 物理項目名 | データ型                    | 備考 |
| --- | --- | --- | --- |
| APIレスポンスのデータ | \-         | Promise\<ApiResponse\<T\>\> |      |

####### 処理ロジック

######## getリクエスト送信

Axiosのgetメソッドを使用して、指定されたURLからデータを取得する。クエリパラメータがある場合は、それも一緒に送信する。

######## 結果返却

APIレスポンスのデータとステータスコードをオブジェクトにして返す。

####### 例外

getリクエスト送信時にエラーが発生した場合、HttpClientErrorHandlerインタフェースhandleErrorメソッドの実装に基づくカスタムエラーをスローする。<span id="_HttpClient.postメソッド" class="anchor"></span>

デフォルト実装のDefaultHttpClientErrorHandlerによりスローされるエラーについては、「[3.1.6.](#defaulthttpclienterrorhandlerクラス) [DefaultHttpClientErrorHandlerクラス](#defaulthttpclienterrorhandlerクラス)」を参照のこと。

###### HttpClient.postメソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名   | 物理項目名 | データ型         | 備考     |
| --- | --- | --- | --- |
|  送信先のURL | url        | string           |          |
|  データ      | data       | any              | 省略可能 |
| コンフィグ   | config     | ApiRequestConfig | 省略可能 |

####### 出力情報

| 論理項目名            | 物理項目名 | データ型                    | 備考 |
| --- | --- | --- | --- |
| APIレスポンスのデータ | \-         | Promise\<ApiResponse\<T\>\> |      |

####### 処理ロジック

######## postリクエスト送信

Axiosのpostメソッドを使用して、指定されたURLにデータを送信し、リソースを登録する。登録するデータをリクエストボディに含めて送信する。

######## 結果返却

APIレスポンスのデータとステータスコードをオブジェクトにして返す。

####### 例外

postリクエスト送信時にエラーが発生した場合、HttpClientErrorHandlerインタフェースhandleErrorメソッドの実装に基づくカスタムエラーをスローする。

デフォルト実装のDefaultHttpClientErrorHandlerによりスローされるエラーについては、「[3.1.6.](#defaulthttpclienterrorhandlerクラス) [DefaultHttpClientErrorHandlerクラス](#defaulthttpclienterrorhandlerクラス)」を参照のこと。

###### HttpClient.putメソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名    | 物理項目名 | データ型         | 備考     |
| --- | --- | --- | --- |
| 更新対象のURL | url        | string           |          |
| データ        | data       | any              | 省略可能 |
| コンフィグ    | config     | ApiRequestConfig | 省略可能 |

####### 出力情報

| 論理項目名            | 物理項目名 | データ型                    | 備考 |
| --- | --- | --- | --- |
| APIレスポンスのデータ | \-         | Promise\<ApiResponse\<T\>\> |      |

####### 処理ロジック

######## putリクエスト送信

Axiosのput()メソッドを使用して、指定されたURLにデータを送信し、リソースを更新する。更新するデータをリクエストボディに含めて送信する。

######## 結果返却

APIレスポンスのデータとステータスコードをオブジェクトにして返す。

####### 例外

Putリクエスト送信時にエラーが発生した場合、HttpClientErrorHandlerインタフェースhandleErrorメソッドの実装に基づくカスタムエラーをスローする。

デフォルト実装のDefaultHttpClientErrorHandlerによりスローされるエラーについては、「[3.1.6.](#defaulthttpclienterrorhandlerクラス) [DefaultHttpClientErrorHandlerクラス](#defaulthttpclienterrorhandlerクラス)」を参照のこと。

###### HttpClient.deleteメソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名    | 物理項目名 | データ型         | 備考     |
| --- | --- | --- | --- |
| 削除対象のURL | url        | string           |          |
| データ        | data       | any              | 省略可能 |
| コンフィグ    | config     | ApiRequestConfig | 省略可能 |

####### 出力情報

| 論理項目名            | 物理項目名 | データ型                    | 備考 |
| --- | --- | --- | --- |
| APIレスポンスのデータ | \-         | Promise\<ApiResponse\<T\>\> |      |

####### 処理ロジック

######## deleteリクエスト送信

Axiosのdeleteメソッドを使用して、指定されたURLへ送信し、リソースを削除する。必要に応じて、追加のデータをリクエストボディに含める。

######## 結果返却

APIレスポンスのデータとステータスコードをオブジェクトにして返す。

####### 例外

deleteメソッド送信時にエラーが発生した場合、HttpClientErrorHandlerインタフェースhandleErrorメソッドの実装に基づくカスタムエラーをスローする。

デフォルト実装のDefaultHttpClientErrorHandlerによりスローされるエラーについては、「[3.1.6.](#defaulthttpclienterrorhandlerクラス) [DefaultHttpClientErrorHandlerクラス](#defaulthttpclienterrorhandlerクラス)」を参照のこと。

###### HttpClient.uploadFileメソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| アップロード先のURL | url | string |  |
| アップロードするファイル | file | Record\<string, File\> |  |
| フォームデータに追加するオプションデータ | additionalData | Record\<string, any\> | 省略可能 |
| アップロード進捗を通知するコールバック | onProgress | (progress: UploadProgress) =\> void | 省略可能 |
| コンフィグ | config | ApiRequestConfig | 省略可能 |

####### 出力情報

| 論理項目名            | 物理項目名 | データ型                    | 備考 |
| --- | --- | --- | --- |
| APIレスポンスのデータ | \-         | Promise\<ApiResponse\<T\>\> |      |

####### 処理ロジック

######## FormData追加

送信するファイルをFormDataに追加する。必要に応じて、追加のデータもFormDataに追加する。ファイルがNull、またはundefinedの場合、文字列化された送信されることを防止するため、追加の対象としない。

######## ファイルアップロード

Axiosのpost()メソッドを使用して、指定されたURLにFormDataをアップロードする。アップロード進捗を通知するコールバック関数を指定する。

######## 結果返却

 APIレスポンスのデータとステータスコードをオブジェクトにして返す。

####### 例外

ファイルアップロード時にエラーが発生した場合、HttpClientErrorHandlerインタフェースhandleErrorメソッドの実装に基づくカスタムエラーをスローする。

デフォルト実装のDefaultHttpClientErrorHandlerによりスローされるエラーについては、「[3.1.6.](#defaulthttpclienterrorhandlerクラス) [DefaultHttpClientErrorHandlerクラス](#defaulthttpclienterrorhandlerクラス)」を参照のこと。

###### HttpClient.uploadFilesメソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| アップロード先のURL | url | string |  |
| アップロードするファイルの配列 | files | Record\<string, File\[\]\> |  |
| フォームデータに追加するオプションデータ | additionalData | Record\<string, any\> | 省略可能 |
| アップロード進捗を通知するコールバック | onProgress | (progress: UploadProgress) =\> void | 省略可能 |
| コンフィグ | config | ApiRequestConfig | 省略可能 |

####### 出力情報

| 論理項目名            | 物理項目名 | データ型                    | 備考 |
| --- | --- | --- | --- |
| APIレスポンスのデータ | \-         | Promise\<ApiResponse\<T\>\> |      |

####### 処理ロジック

######## FormData追加

送信するファイルの配列をFormDataに追加する。必要に応じて、追加のデータもFormDataに追加する。ファイルがNull、またはundefinedの場合、文字列化された送信されることを防止するため、追加の対象としない。

######## ファイルアップロード

Axiosのpost()メソッドを使用して、指定されたURLにFormDataをアップロードする。アップロード進捗を通知するコールバック関数を指定する。

######## 結果返却

 APIレスポンスのデータとステータスコードをオブジェクトにして返す。

####### 例外

ファイルアップロード時にエラーが発生した場合、HttpClientErrorHandlerインタフェースhandleErrorメソッドの実装に基づくカスタムエラーをスローする。

デフォルト実装のDefaultHttpClientErrorHandlerによりスローされるエラーについては、「[3.1.6.](#defaulthttpclienterrorhandlerクラス) [DefaultHttpClientErrorHandlerクラス](#defaulthttpclienterrorhandlerクラス)」を参照のこと。

###### HttpClient.downloadFileメソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ダウンロード先のURL | url | string |  |
| HTTPメソッド | method | string | デフォルトはGET。 |
| データ | data | any | 省略可能。<br>POSTメソッド等でデータ送信する際に使用する。 |
| ダウンロード進捗を通知するコールバック | onProgress | (progress: DownloadProgress) =&gt; void | 省略可能 |
| コンフィグ | config | ApiRequestConfig | 省略可能 |

####### 出力情報

| 論理項目名                     | 物理項目名 | データ型        | 備考 |
| --- | --- | --- | --- |
| ダウンロードしたファイルのBlob | blob       | Promise\<Blob\> |      |

####### 処理ロジック

######## getまたはpostリクエストによるダウンロード処理要求

引数のHTTPメソッドに応じて、Axiosのget関数、またはpost関数を使用し、指定されたURLからデータをダウンロードする。

######## ダウンロード進捗の計算とコールバックの設定

Content-Lengthヘッダを利用してダウンロード進捗を計算し、ダウンロード進捗を通知するコールバック関数を指定する。また、レスポンスタイプを'blob'に設定する。

######## Httpレスポンスヘッダー取得

Content-Dispositionヘッダのfilenameからファイル名を抽出し、UTF-8でエンコードされたファイル名をデコードする。ファイル名が取得できない場合、デフォルトのファイル名を設定する。

######## 結果返却

ダウンロードしたBlobデータからダウンロードリンクを作成し、クリックイベントを発生させる。ファイル名が指定されている場合は、ダウンロードリンクにファイル名を設定する。

####### 例外

　サーバでエラーが発生した場合、JSON文字列が返却される。ファイルダウンロード時の異常時には、Blobは内部データとして想定しているため、BlobのJSON文字列を解析し、オブジェクトに変換した後、エラー情報を再構築する。再構築したエラー情報に基づき、HttpClientErrorHandlerインタフェースのhandleErrorメソッドの実装に従ってカスタムエラーをスローする。

一方、ネットワークエラーやタイムアウトなど、サーバエラー以外の場合は、エラー情報の再構築は行わず、HttpClientErrorHandlerインタフェースのhandleErrorメソッドの実装に従ってカスタムエラーをスローする。

デフォルト実装のDefaultHttpClientErrorHandlerによりスローされるエラーについては、「[3.1.6.](#defaulthttpclienterrorhandlerクラス) [DefaultHttpClientErrorHandlerクラス](#defaulthttpclienterrorhandlerクラス)」を参照のこと。

#### ApiRequestConfigインタフェース

HttpClientのAPIが共通して利用するリクエスト設定を定義する。

ApiRequestConfigは、AxiosのAxiosRequestConfigインタフェースの別名であり、同じものであるため、設定可能な項目は、[Axiosのドキュメント](https://github.com/axios/axios?tab=readme-ov-file#request-config)を参照のこと。

| 論理項目名 | 物理項目名 | データ型 | Null可否 | 備考 |
| --- | --- | --- | --- | --- |
| APIリクエスト設定型 | ApiRequestConfig\<T\> | ― | ― | AxiosRequestConfigを設定し、Axiosのリクエスト設定を表すタイプ |

#### ApiResponseインタフェース

HttpClientのAPIが共通して利用するレスポンスデータのインタフェースを定義する。

ApiResponseインタフェースのプロパティを以下に示す。

<span id="_HttpClientErrorHandlerインタフェース" class="anchor"></span>

| 論理項目名 | 物理項目名 | データ型 | Null可否 | 備考 |
| --- | --- | --- | --- | --- |
| データ | data | T | ― | AxiosResponseのデータ |
| ステータスコード | status | number | ― | AxiosResponseのステータスコード |
| メッセージ | message | string | ― | メッセージ。省略可能 |

#### ApiResponseResultインタフェース

サーバからのエラーレスポンスデータのインタフェースを定義する。

ApiResponseResultインタフェースのプロパティを以下に示す。

| 論理項目名           | 物理項目名 | データ型   | Null可否 | 備考     |
| --- | --- | --- | --- | --- |
| エラーコード         | code       | string     | ―        |          |
| エラーメッセージ     | message    | string     | ―        |          |
| エラーメッセージ詳細 | details    | string\[\] | ―        | 省略可能 |

#### HttpClientErrorHandlerインタフェース

通信エラー時のエラー処理を実装するためのインタフェースである。

HttpClientErrorHandler インタフェースのメソッドを以下に示す。

| 論理項目名 | 物理項目名 | データ型 | Null可否 | 備考 |
| --- | --- | --- | --- | --- |
| ハンドルエラー関数 | handleError (error: unknown) | Error | ― | HttpClientのエラーを制御する関数 |

#### DefaultHttpClientErrorHandlerクラス

HttpClientErrorHandlerのデフォルト実装である。通常は、この実装を利用すればよい。

本機能が提供する通信エラー処理を実施するAPI仕様について以下に示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| 通信エラー処理 | DefaultHttpClientErrorHandler .handleError | I | エラー | error | unknown |
| 通信エラー処理 | DefaultHttpClientErrorHandler .handleError | O | カスタムエラー | ― | Error |

###### DefaultHttpClientErrorHandler.handleErrorメソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| エラー     | error      | unknown  |      |

####### 出力情報

| 論理項目名     | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| カスタムエラー | **―**      | Error    |      |

####### 処理ロジック

1.  以下の図の通りサーバ通信エラーの種別によって、「FW_S_CLIENT_09 集約例外ハンドリング（クライアント）」機能が定義する各種カスタムエラーをスローする。

![](images/FW_S_CLIENT_08/image2.png)

2.  サーバからカスタムエラーがスローされたときの対応表を以下に示す。

![](images/FW_S_CLIENT_08/image3.emf)

エラーレスポンスと、スローされる例外（Error）の詳細は以下のとおりである。

- エラーが、Axiosによるサーバ通信エラー（AxiosError）の場合

  - エラーレスポンスがない場合（ネットワークエラー）は、その他の警告エラー（OtherError）をスロー。

    - スローするエラーの詳細は以下のとおりである。

| プロパティ名 | 設定内容 |
| --- | --- |
| code | w.fwsc08.8001 |
| message | サービス呼び出し時にエラーが発生しました。しばらく経ってから実行してください。 |
| details | undefined |
| cause | （エラー情報） |

- エラーレスポンスが存在する場合、HTTPステータスコードに基づくエラーをスロー。

  - 401の場合、認証エラー（AuthenticationError）をスロー。

    - サーバ側で、認証処理に失敗した場合に該当する。

    - その他の警告エラー（OtherError）を継承する特殊なエラーである。

    - スローするエラーの詳細は以下のとおりである。

| プロパティ名 | 設定内容                                       |
| --- | --- |
| code         | w.fwsc08.8006                                  |
| message      | 認証に失敗しました。再度ログインしてください。 |
| details      | なし                                           |
| cause        | なし                                           |

- 403の場合、認可エラー（AuthorizationError）をスロー。

  - サーバ側で、APIの認可に失敗した場合（権限のないユーザがURIを直接指定して処理実行した場合など）に該当する。

  - その他の警告エラー（OtherError）を継承する特殊なエラーである。

  - スローするエラーの詳細は以下のとおりである。

| プロパティ名 | 設定内容                                         |
| --- | --- |
| code         | w.fwsc08.8002                                    |
| message      | 認可に失敗しました。権限がない可能性があります。 |
| details      | なし                                             |
| cause        | なし                                             |

- 404の場合、その他の警告エラー（OtherError）をスロー。

  - サーバ側で、パス誤りなどの、指定したパスが存在しない場合（ユーザがURIを直接指定して処理実行した場合など）に該当する。

  - スローするエラーの詳細は以下のとおりである。

| プロパティ名 | 設定内容             |
| --- | --- |
| code         | w.fwsc08.8003        |
| message      | パスが誤っています。 |
| details      | なし                 |
| cause        | なし                 |

- 405の場合、その他の警告エラー（OtherError）をスロー。

  - 指定されたHTTPメソッドが許可されていない場合に該当する。

  - スローするエラーの詳細は以下のとおりである。

| プロパティ名 | 設定内容                       |
| --- | --- |
| code         | w.fwsc08.8004                  |
| message      | 許可されていないメソッドです。 |
| details      | なし                           |
| cause        | なし                           |

- 409の場合、同時ログイン制御エラー（ConflictError）をスロー。

  - サーバ側で、同一ユーザによる同時ログインに失敗した場合（ログイン済みユーザのセッションが有効な場合に再度ログインした場合など）に該当する。

  - その他の警告エラー（OtherError）を継承する特殊なエラーである。

  - スローするエラーの詳細は以下のとおりである。

| プロパティ名 | 設定内容                                               |
| --- | --- |
| code         | w.fwsc08.8005                                          |
| message      | 現在、他の端末でログイン中のため、ログインできません。 |
| details      | なし                                                   |
| cause        | なし                                                   |

- レスポンスデータの解析に失敗した場合、システムエラー（SystemError）をスロー。

  - 警告ログを出力する。

  - スローするエラーの詳細は以下のとおりである。

| プロパティ名 | 設定内容 |
| --- | --- |
| code | e.fwsc08.9001 |
| message | サーバからエラーが返却されましたがレスポンスの解析に失敗しました。 |
| details | undefined |
| cause | （エラー情報） |

- その他の400番台の場合、業務エラー（BusinessError）をスロー。

  - サーバ側で、入力エラー、業務エラーが発生した場合に該当する。

  - サーバからのエラーレスポンスに含まれるエラーメッセージが格納される。

  - スローするエラーの詳細は以下のとおりである。

| プロパティ名 | 設定内容                                  |
| --- | --- |
| code         | （レスポンスデータのコード）              |
| message      | （レスポンスデータのメッセージ）          |
| details      | （レスポンスデータの詳細）※入力エラーのみ |
| cause        | なし                                      |

- 500番台の場合、システムエラー（SystemError）をスロー。

  - サーバ側でシステムエラーが発生した場合に該当する。

  - サーバからのエラーレスポンスに含まれるエラーメッセージが格納される。

  - スローするエラーの詳細は以下のとおりである。

| プロパティ名 | 設定内容                         |
| --- | --- |
| code         | （レスポンスデータのコード）     |
| message      | （レスポンスデータのメッセージ） |
| details      | なし                             |
| cause        | なし                             |

- エラーが、Axiosによるサーバ通信エラー（AxiosError）でない場合

  - 想定外のエラーのため、システムエラー（SystemError）をスローする。

    - スローするエラーの詳細は以下のとおりである。

| プロパティ名 | 設定内容                                         |
| --- | --- |
| code         | e.fwsc00.9001                                    |
| message      | 想定外のエラーが発生しました。\[（エラー詳細）\] |
| details      | AxiosErrorでないエラーが設定されています。       |
| cause        | （エラー情報）                                   |

####### 例外

なし

#### ユーティリティ関数

共通で利用するクラス外のユーティリティ関数のAPI仕様を以下に示す。

| 関数名 | 概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| isApiResponseResult | 型ガード関数。ApiResponseResultインタフェース型と一致するかチェックする | I | レスポンスデータ | value | unknown |
| isApiResponseResult | 型ガード関数。ApiResponseResultインタフェース型と一致するかチェックする | O | 判定結果 | - | value is ApiResponseResult |
| createAxiosConfig | Axiosの通信設定を作成する | I | コンフィグ | Config | ApiRequestConfig&lt;null&gt; |
| createAxiosConfig | Axiosの通信設定を作成する | O | コンフィグ | Config | AxiosRequestConfig |

###### isApiResponseResult関数

####### 事前条件

なし。

####### 入力情報

| 論理項目名       | 物理項目名 | データ型 | 備考                         |
| --- | --- | --- | --- |
| レスポンスデータ | value      | unknown  | サーバからのレスポンスデータ |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 判定結果 | \- | value is ApiResponseResult | レスポンスデータがApiResponseResultのインタフェースと一致する場合、trueを返却し、不一致の場合falseを返却する。 |

####### 処理ロジック

######## 引数のレスポンスデータの判定

以下いずれかの場合、ApiResponseResultのインタフェースと不一致とみなし、

falseを返す。以下いずれに該当しない場合、trueを返す。

######## valueがオブジェクトでない、またはnull

- value内のcodeプロパティが文字列でない

- value内のmessageプロパティが文字列でない

- value内のdetailsプロパティが配列でない

- value内のdetailsプロパティのすべての要素が文字列でない

入力情報のレスポンスデータがApiResponseResultのインタフェースであることを保証することを目的とした型ガードの関数となる。型ガードに関しては[type scriptのドキュメント](https://www.typescriptlang.org/docs/handbook/2/narrowing.html#using-type-predicates)を参照のこと。

####### 例外

なし。

###### createAxiosConfig関数

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型         | 備考 |
| --- | --- | --- | --- |
| コンフィグ | config     | ApiRequestConfig |      |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型           | 備考 |
| --- | --- | --- | --- |
| コンフィグ | config     | AxiosReqeustConfig |      |

####### 処理ロジック

######## Axiosのプロパティ設定

HttpClientのインスタンス時、Axios利用で設定する情報を設定する。

- baseURL

入力情報となるコンフィグのbaseURLを設定する。

- withCredentials

trueを設定する。設定理由については「[2.3.1.](#cookieの扱い) [Cookieの扱い](#cookieの扱い)」を参照のこと。

- timeout

入力情報となるコンフィグのtimeoutプロパティの値を設定する。

timeoutが未設定の場合、2.3.2に記載の「デフォルトのタイムアウト値（10000ms）」を設定する。

- headers

HTTPリクエストヘッダのContent-Typeにapplication/jsonを設定する。

また、入力情報となるコンフィグにHTTPヘッダの設定がある場合、headersに

追加する。

####### 例外

なし。

### プロパティ／環境変数

なし。

## 利用例

本機能の利用例を以下に示す。

\<script setup lang="ts"\>

import { HttpClient } from 'yysk-client-fw' // (1)

// APIレスポンスの型定義

interface User {

  id: number

  name: string

  email: string

}

// GETメソッドの利用例

async function fetchUsers() {

  const httpClient = new HttpClient({

    baseURL: 'https://api.example.com',

  }) //(2)

    const response = await httpClient.get\<User\[\]\>('/users', { active: true }) //(3)

    console.log('Users:', response.data) //(4)

    console.log('Status:', response.status)

}

\</script\>

Getリクエスト

1)  ライブラリのインポート

AJAXクライアント機能を使用するために必要なライブラリをインポート。

2)  HttpClient のインスタンス作成:

baseURL を指定して HttpClient を初期化する。

3)  get メソッドの呼び出し:

\`/users\` エンドポイントに対して GET リクエストを送信する。クエリパラメータとして \`{ active: true }\` を指定する。

4)  レスポンスの処理:

\`response.data\` に取得したデータが格納される。\`response.status\` には HTTP ステータスコードが格納される。

\<script setup lang="ts"\>

import { HttpClient } from 'yysk-client-fw' // (1)

interface Post {

  id: number

  title: string

  content: string

}

// POSTメソッドの利用例

async function createPost() {

  const httpClient = new HttpClient({   //(2)

    baseURL: 'https://api.example.com',

  })

  const newPost = {

    title: 'New Post',

    content: 'This is a new post.',

  }

  const response = await httpClient.post\<Post, Post\>('/posts', newPost) //(3)

  console.log('Created Post:', response.data)

}

\</script\>

Postリクエスト

1)  ライブラリのインポート

AJAXクライアント機能を使用するために必要なライブラリをインポート。

2)  HttpClient のインスタンス作成:

baseURL を指定して HttpClient を初期化する。

3)  post メソッドの呼び出し:

\`/posts\` エンドポイントに対して POST リクエストを送信する。リクエストボディとして新しい投稿データを送信する。

4)  レスポンスの処理:

\`response.data\` に作成された投稿データが格納される。\`response.status\` には HTTP ステータスコードが格納される。

### Putリクエスト

Postリクエストと同様のため、省略する。

### Deleteリクエスト

Postリクエストと同様のため、省略する。

\<script setup lang="ts"\>

import { HttpClient } from 'yysk-client-fw' // (1)

// ファイルアップロードの利用例

async function uploadFileExample() {

  const httpClient = new HttpClient({

    baseURL: 'https://api.example.com',

  }) //(2)

  const file = new File(\['file content'\], 'example.txt', { type: 'text/plain' })

  const fileRecord = { fileKey: file }

  const response = await httpClient.uploadFile( //(3)

    '/files/upload',

    fileRecord,

    'POST',

    (progress) =\> {

      console.log('Upload Progress:', progress)( //(4)

    },

  )

 

console.log('Uploaded File Response:', response.data) //(5)

}

\</script\>

ファイルアップロード

1)  ライブラリのインポート

AJAXクライアント機能を使用するために必要なライブラリをインポート。

2)  HttpClient のインスタンス作成:

baseURL を指定して HttpClient を初期化する。

3)  uploadFile メソッドの呼び出し:

\`/files/upload\` エンドポイントに対して GETもしくはPOST リクエストを送信し、単一ファイルをアップロードする。

4)  進捗の通知:

\`onProgress\` コールバックを使用して、アップロードの進捗状況を通知される。

5)  レスポンスの処理:

\`response.data\` にアップロード結果が格納される。

\<script setup lang="ts"\>

import { HttpClient } from 'yysk-client-fw' // (1)

// ファイルダウンロードの利用例

async function downloadFileExample() {

  const httpClient = new HttpClient({ //(2)

    baseURL: 'https://api.example.com',

  })

  const blob = await httpClient.downloadFile('/files/example', 'GET', undefined, (progress) =\> {

    console.log('Download Progress:', progress)

  }) //(3)

 

console.log('Downloaded Blob:', blob) //(4)(5)

}

\</script\>

ファイルダウンロード

1)  ライブラリのインポート

AJAXクライアント機能を使用するために必要なライブラリをインポート。

2)  HttpClient のインスタンス作成:

baseURL を指定して HttpClient を初期化する。

3)  downloadFile メソッドの呼び出し:

\`/files/example\` エンドポイントに対して GET リクエストを送信し、ファイルをダウンロードする。

4)  進捗の通知:

\`onProgress\` コールバックを使用して、ダウンロードの進捗状況を通知する。

5)  レスポンスの処理:

ダウンロードしたファイルは \`Blob\` として返す。

### エラーハンドリング

基本的にはデフォルトのエラーハンドラと集約例外ハンドリングの機能を使用して、上位の呼び出し元へ例外をスローして、「FW_S_CLIENT_09_集約例外ハンドリング（クライアント）」の機能を用いて、ハンドリングする。

なお、業務独自でエラーハンドリングをしたい場合は、DefaultHttpClientErrorHandler を継承するか、HttpClientErrorHandlerインタフェースを直接実装して、カスタムエラーハンドラを定義し、HttpClientのコンストラクタで渡すことで適用することができる。

Errorについては、BusinessError（業務エラー）を継承したカスタムエラークラスを作成するとよい。

// (1)

class CustomErrorHandler extends DefaultHttpClientErrorHandler {

    handleError(response: ApiResponse): Error {

      const errorData = response.data as ErrorResponse;

     

      // 特定のエラーコードに対して特別な処理

      switch (errorData.code) {

        case 'E001': // 在庫不足エラー

          // 在庫不足の場合、特別なエラーを返す（BusinessErrorを継承したカスタムエラーを定義）

          return new InventoryError(

            errorData.code,

            '在庫が不足しています。', // (2)

            errorData.details

          );

       

        default:

          // それ以外は親クラスのデフォルト処理を使用

          return super.handleError(response);

      }

    }

}

本項の方法は業務個別でしか処理できない場合を除いて使用しない方針とする。

\<エラーハンドラ定義\>

1)  カスタムエラーハンドラの定義

DefaultHttpClientErrorHandler を継承するか、HttpClientErrorHandlerインタフェースを直接実装して、カスタムエラーハンドラクラスを定義する。

2)  エラーメッセージ

エラーメッセージを定義する。

※実際には、メッセージはメッセージ管理機能を利用して取得するとよい。取得方法は割愛する。

// (1)

const httpClient = new HttpClient(new CustomErrorHandler());

try {

  await httpClient.post('/order', orderData);

} catch (error) {

// (2)

  if (error instanceof InventoryError) {

    // 在庫不足固有の業務エラー時の処理を記載

  }

}

\<HTTPリクエスト\>

1)  HttpClient初期化

カスタムエラーハンドラクラスをコンストラクタ引数として渡し、HttpClientを初期化する。

2)  エラーハンドリング

HTTP通信でのエラーをキャッチして、処理する。

## その他

### システム基盤とのインタフェース

#### サーバのURLドメインの配慮

本システムでは、SPAによる実現のため、静的コンテンツを配信するWebサーバと、サーバAPIを処理するAPサーバに分かれる。

ソフトウェアフレームワーク機能「FW_J_ONLINE_07_IDPW認証」については、セッションをCookieで管理するため、ログイン時、サーバAPIからSet-Cookieのレスポンスヘッダーで送信されたCookieをブラウザに保存し、以降の処理ではCookieを送信できる通信できるようにするために、WebサーバとAPサーバの間で、Cookieをやりとりできなければならない。

デフォルトのCookieは設定されたオリジンと同一でないと送信されないがサーバAP側で、発行するCookieのDomain属性に親ドメインを指定することで、その親ドメイン配下であれば常にCookieを送信できるようになる。

このため、各サーバのドメインが親子関係になるように、システム基盤にURL設計してもらう必要がある。

### 利用するDBテーブル

なし。

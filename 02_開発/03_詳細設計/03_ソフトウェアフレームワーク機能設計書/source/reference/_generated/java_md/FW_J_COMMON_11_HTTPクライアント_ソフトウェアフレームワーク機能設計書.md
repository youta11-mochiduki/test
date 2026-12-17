# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_11：HTTPクライアント）

## 機能概要

### 概要

本システムにおいては、HTTP(S)プロトコルで連携する外部システムがあり、各外部システムと連携するためのHTTPクライアントの機能を提供する。

本機能では、以下の要件に対応したHTTPクライアントの機能を提供する。

- 特定のステータスコードが返却された場合のリトライ処理（リトライ回数の指定可）

- リクエスト開始・終了時のログ、リトライ時の警告ログの出力

- トレーサビリティ対応

- サーキットブレーカー

- Basic認証への対応

分散トレーシングについて、本システムのサービス間で実行される一連の処理の流れをログから追跡できるよう、ソフトウェアフレームワーク機能の「FW_J_COMMON_06　ロギング」、「FW_J_COMMON_27　分散トレーシング（ログ）」と連携し、分散トレーシングに対応したログを出力する。

本機能では分散トレーシングに対応したtraceIdおよびspanIdを設定するHTTPクライアントの機能を提供する。

### API一覧

現状、本システムのサーバAPからの連携先システムのREST APIによる外部インタフェースはHTTPメソッドがGETとPOSTのみを想定しているため、本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| GET | WebClientTemplate.get(WebClientDto wDto, Class&lt;T&gt; clazz)メソッド | GETリクエストを送信し、型パラメータで指定したクラスオブジェクトを受け取る |
| GET（サーキットブレーカーあり） | WebClientTemplate.get(WebClientDto wDto, CircuitBreakerDto&lt;T&gt; cDto, Class&lt;T&gt; clazz)メソッド | GETリクエストを送信し、型パラメータで指定したクラスオブジェクトを受け取る<br>（サーキットブレーカー対応） |
| POST | WebClientTemplate.post(WebClientDto wDto, Class&lt;T&gt; clazz)メソッド | POSTリクエストを送信し、型パラメータで指定したクラスオブジェクトを受け取る |
| POST（サーキットブレーカーあり） | WebClientTemplate.post (WebClientDto wDto, CircuitBreakerDto&lt;T&gt; cDto, Class&lt;T&gt; clazz)メソッド | POSTリクエストを送信し、型パラメータで指定したクラスオブジェクトを受け取る<br>（サーキットブレーカー対応） |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot:spring-boot-starter-webclient | SpringのリアクティブHTTPクライアントを使用してノンブロッキングな処理を実行できるライブラリ |
| org.springframework.cloud:spring-cloud-starter-circuitbreaker-reactor-resilience4j | resilience4j等のサーキットブレーカーの実装をサポートしたサーキットブレーカーライブラリ |
| org.springframework.boot:spring-boot-starter-actuator | 監査、ヘルスチェック、メトリクスの収集を行う |
| org.springframework.boot:spring-boot-starter-zipkin | OpenZipkin Braveを使用してトレースを自動的に伝播するライブラリ |
| io.micrometer:micrometer-tracing-bridge-brave | Brave Tracerに対応した、分散トレーシング用のライブラリ |

### コンポーネント構成

- コンポーネント図

![](images/FW_J_COMMON_11/image1.emf)

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| jp.or.kkh.yysk.fw.common.httpclient | WebClientTemplate | Spring WebFluxのWebClientをラップし、GET・POSTリクエストを送信するためのクラス。 |
| jp.or.kkh.yysk.fw.common.httpclient | WebClientDto | WebClientTemplateにリクエストデータを渡すためのDTOクラス |
| jp.or.kkh.yysk.fw.common.httpclient.config | WebClientConfig | 各クライアントの生成やWebClientTemplateのセットアップを行うコンフィグクラス |
| jp.or.kkh.yysk.fw.common.httpclient.config | WebClientRetryProperties | リトライに関する設定を保持するクラス。 |
| jp.or.kkh.yysk.fw.common.httpclient.circuitbreaker | CircuitBreakerDto | WebClientTemplateにサーキットブレーカーの設定を渡すためのDTOクラス |
| jp.or.kkh.yysk.fw.common.httpclient.circuitbreaker.config | CircuitBreakerProperties | サーキットブレーカーに関する設定を保持するクラス |
| org.springframework.web.reactive.function.client | WebClient | 非同期・ノンブロッキングのHTTPクライアント。内部的にはReactor Nettyなどのクライアントライブラリを利用する |
| reactor.netty.http.client | HttpClient | Reactor Nettyが提供する低レベルのHTTPクライアントで、非同期・ノンブロッキングなネットワーク通信を実現する |

### 実現方式

本機能はSpring WebClientと呼ばれるWeb Frameworkを使用する。Spring WebClientはNetty等のサーバー上でノンブロッキングな処理を実行することが可能である。ノンブロッキングに処理を行うことでスレッドの節約につながり、スケーラブルであることから本Frameworkを採用する。

Spring WebClientでは、Reactor（JVM上で動くノンブロッキングなアプリを作るためのリアクティブライブラリ）が採用されており、値を扱う時にMono型もしくはFlux型を利用する。Mono型では0もしくは1個の値を扱うことができ、Flux型ではN個の値を扱うことができる。本機能においては、1リクエスト1オブジェクトを取り扱うことを想定しているため、Mono型を採用している。

#### リトライ処理

リトライ処理は、生成したMonoのインスタンスに対し、retryWhen()メソッドを使用することで、HTTPステータスコードやリトライ回数等の条件を設定する。

しかし、単純に定期的にリトライ処理を行うと、頻繁なリクエストにより対向サーバーに過度な負荷がかかる恐れがある。

この問題を防ぐために、Exponential Backoffアルゴリズムが用いられる。

Exponential Backoffアルゴリズムは、リトライ回数が増えるごとにリトライ間隔を指数関数的に延ばす手法であり、これにより対向サーバーへの負荷を軽減し、システム全体の安定性を向上させることができる。

ReactorではExponential Backoffアルゴリズムの機能をサポートしており、通常のリトライ設定と同様、retryWhen()メソッドを使用することが可能である。

具体的な設定方法については[reactor公式ガイド](https://projectreactor.io/docs/core/release/api/reactor/core/publisher/Mono.html#retryWhen-reactor.util.retry.Retry-)を参照されたい。

#### サーキットブレーカー

一部のサービスで障害が発生した際には、アクセス先サービスから異常なレスポンスが返ってきた場合、自身のサービスもエラーとなり、さらに自身のサービスの呼び元となるサービスにエラーを返すといった「障害の伝播」が発生する可能性がある。「サーキットブレーカーパターン」に基づく実装により、一時的にサービスの呼び出しを遮断し、障害のあったサービスにさらに負荷をかけることがないようにしつつ、フォールバック処理（代替処理）を呼び出し縮退状態で業務を継続し、システム全体の可用性を高める。

サーキットブレーカーは、Spring Cloud Circuit Breakerを使用して実現する。

詳細については[Spring Cloud Circuit Breakerのドキュメント](https://docs.spring.io/spring-cloud-circuitbreaker/reference/)を参照されたい。

#### 分散トレーシング（ログ）

REST APIで呼び出す際に、サービス間で同一リクエストに対するログをトレースできるようにするため、トレースIDを伝搬させるといった分散トレーシングを、Micrometer TracingおよびSpringBoot Actuatorを使用して実現する。これにより、traceIdやspanIdの伝達処理を実装せずとも、自動的に伝達することが可能となる。

自動構成されたビルダーを使用せずにRestTemplate、RestClient、WebClientを作成すると、自動トレース伝播は機能しない点に留意すること。

詳細については、「FW_J_COMMON_28 分散トレーシング（ログ）」機能の設計書および、SpringBoot公式ドキュメントの[トレース](https://spring.pleiades.io/spring-boot/reference/actuator/tracing.html)を参照されたい。

本機能を分散トレーシングに対応させるため、org.springframework.web.reactive.function.client.WebClientのbuilderを使用して生成するようにBean定義する。

また、WebClientに関してはノンブロッキングでの非同期のIO処理となるため、リトライ処理等は別スレッドでの動作となる。「FW_J_COMMON_28 分散トレーシング」機能の実現にあたり、Reactorのコンテキストや、ログのMDCに含まれるtraceIdやspanIdをスレッド間で自動伝播し引き継ぐための拡張実装をする。

#### Basic認証

本システムにおいては、外部のAPIにリクエストを送信するにあたり、Basic認証での認証が必要なケースが想定される。

本機能では、Basic認証に必要な資格情報（ユーザ名、パスワード）を、利用者が自由に設定できるよう、DTOクラスを提供する。

リクエストヘッダーに設定するBasic認証の情報は、Spring FrameworkのWebClientのheadersメソッド（WebClient.RequestHeadersSpec#headers）にて、HttpHeaders#setBasicAuthメソッドを用いて設定する。

なお、このメソッドの実装がHTTPリクエストの、Authorizationヘッダーに、ユーザ名とパスワードを「username:password」形式の文字列としてUTF-8でエンコードし、Base64エンコード後に「Basic」プレフィックスを付与する。

このため、利用者が、設定する値に対して明示的にエンコード処理を行う必要はない。

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### 外部APIへのリクエスト送信

外部のAPIにリクエストを送信する機能を提供する。また、リクエストのbaseUriやリクエストパラメータ等を格納するDTOクラスを提供することで、リクエストごとの情報の管理を容易とする。

##### WebClientDtoクラス

リクエストのデータを格納するDTOクラスを提供する。

本クラスはWebClientTemplateクラスのGET及びPOSTを利用する際の引数に使用する。

WebClientDtoクラスのメンバ変数を以下に示す。

| 論理項目名 | 物理項目名 | データ型 | Null可否 | 備考 |
| --- | --- | --- | --- | --- |
| ベースURI | baseUri | String | 不可 | エンドポイントのベースURI<br>例：「http://localhost:8080/api/v1」 |
| URI | uri | String | 不可 | エンドポイント<br>例：「/med/{xxxNo}/{xxxKigo}」<br>※パス変数で指定する場合は{}でフィールド名を囲むこと<br>※エンコード不要 |
| クエリパラメータ | queryParams | MultiValueMap&lt;String, String&gt; | 可 | クエリパラメータ<br>URIの?以降にパラメータ値を設定する<br>※エンコード不要 |
| パス変数 | pathVariables | List&lt;String&gt; | 可 | パス変数<br>uriに{}でパスを指定する場合に設定する<br>※エンコード不要 |
| POSTデータ | postVal | Object | 可 | POSTする情報<br>補足：post時には必須、get時は不要 |
| ユーザ名 | userName | String | 可 | Basic認証に必要な資格情報 |
| パスワード | password | String | 可 | Basic認証に必要な資格情報 |
| Content-Type | contentType | MediaType | 可 | リクエストbodyのデータ形式（MIMEタイプ） |
| Accept | accept | List&lt;MediaType&gt; | 可 | クライアントが受け取り可能なデータ形式 |
| Bearerトークン | bearerToken | String | 可 | Bearer認証のアクセストークン |

##### CircuitBreakerDto\<T\>クラス

サーキットブレーカーの設定値を格納するDTOクラスを提供する。

本クラスはWebClientTemplateクラスのGET及びPOSTを利用する際の引数に使用する。なお、サーキットブレーカー非対応のメソッドを使用する場合は不要となる。

タイプパラメータのジェネリクスであるTには、外部APIのレスポンスボディをマッピングするJavaBeanの型を指定すること。

CircuitBreakerDto\<T\>クラスのメンバ変数を以下に示す。

| 論理項目名 | 物理項目名 | データ型 | Null可否 | 備考 |
| --- | --- | --- | --- | --- |
| サーキットブレーカーID | circuitBreakerId | String | 可 | 任意のIDを設定。<br>本IDの値に基づく設定を記載することで、当該外部API呼び出し<br>処理ごとに個別でサーキットブレーカーの設定を変更することが可能となる。<br>設定方法の詳細は、「<a href="#_Ref191045788">3.7</a><a href="#_Ref191045788">プロパティ／環境変数</a>」を参照のこと。 |
| フォールバック関数 | fallback | Function&lt;Throwable, T&gt; | 可 | 通信エラー時やサーキットブレーカーがOPEN時に呼ばれるフォールバック処理を設定する。 |

##### WebClientTemplateクラス

Spring WebClientのWebClientをラップし、APIにリクエストを送信する機能を提供する。

WebClientTemplateクラスで提供するメソッドの一覧を以下に示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| get | GETリクエストを送信する。 | I | WebクライアントDTO | wDto | WebClientDto |
| get | GETリクエストを送信する。 | I | レスポンスクラス型 | clazz | Class&lt;T&gt; |
| get | GETリクエストを送信する。 | O | レスポンス | response | T |
| get | GETリクエストを送信する（サーキットブレーカー） | I | WebクライアントDTO | wDto | WebClientDto |
| get | GETリクエストを送信する（サーキットブレーカー） | I | サーキットブレーカーDTO | cDto | CircuitBreakerDto&lt;T&gt; |
| get | GETリクエストを送信する（サーキットブレーカー） | I | レスポンスクラス型 | clazz | Class&lt;T&gt; |
| get | GETリクエストを送信する（サーキットブレーカー） | O | レスポンス | response | T |
| post | POSTリクエストを送信する | I | WebクライアントDTO | wDto | WebClientDto |
| post | POSTリクエストを送信する | I | レスポンスクラス型 | clazz | Class&lt;T&gt; |
| post | POSTリクエストを送信する | O | レスポンス | response | T |
| post | POSTリクエストを送信する（サーキットブレーカー） | I | WebクライアントDTO | wDto | WebClientDto |
| post | POSTリクエストを送信する（サーキットブレーカー） | I | サーキットブレーカーDTO | cDto | CircuitBreakerDto&lt;T&gt; |
| post | POSTリクエストを送信する（サーキットブレーカー） | I | レスポンスクラス型 | clazz | Class&lt;T&gt; |
| post | POSTリクエストを送信する（サーキットブレーカー） | O | レスポンス | response | T |

<span id="_Ref189407805" class="anchor"></span>

###### WebClientTemplate.get(WebClientDto wDto, Class\<T\> clazz)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| WebクライアントDTO | wDto | WebClientDto | リクエストの情報(baseUri、Uri、クエリパラメータ、パス変数、POSTデータ)を格納する |
| レスポンスクラス型 | clazz | Class\<T\> | レスポンスボディを格納するJavaBeanの型を指定する |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンス | \- | T | 外部APIから取得したレスポンスボディを、入力で受け取ったレスポンスクラス型のJavaBeanに変換し、返却する |

####### 処理ロジック

######## 例外ハンドラの設定

Monoのインスタンスを生成し、例外ハンドラを設定する。

例外ハンドラでは、WebClientResponseExceptionがスローされた際に、レスポンスボディとリクエストが失敗した旨を警告ログとして出力する。

WebClientResponseExceptionは、外部APIがエラーステータスを返却する場合にスローされる。

######## リクエストヘッダーの設定

WebクライアントDTO に以下が設定されている場合、それぞれリクエストヘッダーに設定する。未設定の項目については、リクエストヘッダーへの設定は行わない。

- 資格情報（ユーザ名、パスワード）

  - Basic認証に必要な資格情報を設定する。

- Bearerトークン

  - Bearer認証に必要なトークンを設定する。

- Content-Type

  - リクエストボディのデータ形式を設定する。

- Accept

  - 受け取るデータ形式を設定する。

######## WebClientの複製

コンフィグレーションクラスにて予め作成したWebClientのインスタンスを複製する。

複製する際、引数で受け取ったWebClientDtoからbaseUriを取得し、設定する。

######## URIの構築

引数で受け取ったWebClientDtoから、URI・クエリパラメータ・パス変数（uri・queryParams・pathVariables）を取得し、URIを構築する。

なお、pathVariablesがnullの場合、パス変数の設定を行わない。

######## GETリクエストの送信

WebClientのretrieve()メソッドを使用し、GETリクエストを送信する。

######## レスポンスボディの変換

WebClientのbodyToMono()メソッドを使用し、レスポンスボディを、引数で受け取ったレスポンスクラス型のJavaBeanに変換する。

######## リトライヤーの設定

Monoのインスタンスにリトライヤーを設定する。

予め設定されたプロパティに基づき、リトライ回数・リトライ間隔・リトライ対象のステータスコードを設定する。

リトライ時は、レスポンスボディ・レスポンスステータス・リトライを実施する旨を警告ログで出力する。

######## 戻り値の返却

レスポンスボディの値を格納したレスポンスクラス型のインスタンスを返却する。

####### 例外

- WebClientResponseException

  - 外部APIがエラーレスポンスステータス（4xxまたは5xx）を返却する場合にスローされる

  - 返却されたレスポンスステータスによって業務処理を変更する場合、業務処理側で適切にハンドリングを行うこと

  - 例外の詳細は[WebClientResponseExceptionのAPIドキュメント](https://spring.pleiades.io/spring-framework/docs/current/javadoc-api/org/springframework/web/reactive/function/client/WebClientResponseException.html)を参照されたい

<span id="_Ref189407847" class="anchor"></span>

###### WebClientTemplate.get(WebClientDto wDto, CircuitBreakerDto\<T\> cDto, Class\<T\> clazz)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| WebクライアントDTO | wDto | WebClientDto | リクエストの情報(baseUri、URI、クエリパラメータ、パス変数、POSTデータ)を格納する |
| サーキットブレーカーDTO | cDto | CircuitBreakerDto\<T\> | サーキットブレーカーの情報(サーキットブレーカーID、フォールバック関数)を格納する |
| レスポンスクラス型 | clazz | Class\<T\> | レスポンスボディを格納するJavaBeanの型を指定する |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンス | \- | T | 外部APIから取得したレスポンスボディを、入力で受け取ったレスポンスクラス型のJavaBeanに変換し、返却する |

####### 処理ロジック

######## 例外ハンドラの設定

Monoのインスタンスを生成し、例外ハンドラを設定する。

例外ハンドラでは、WebClientResponseExceptionがスローされた際に、レスポンスボディとリクエストが失敗した旨を警告ログとして出力する。

WebClientResponseExceptionは、外部APIがエラーステータスを返却する場合にスローされる。

######## フォールバック関数の設定

Spring CloudのReactiveCircuitBreakerFactoryを利用し、Monoのインスタンスにサーキットブレーカーを設定する。

サーキットブレーカーには、引数で受け取ったCircuitBreakerDtoから、サーキットブレーカーID・フォールバック関数（circuitBreakerId・fallback）を取得し、設定する。

通信エラー時やサーキットブレーカーがオープンとなった際に、ここで設定したフォールバック関数が実行される。また、フォールバック関数が実行された旨を警告ログで出力する。オープンとなった旨は警告ログの例外メッセージで確認できる。

######## リクエストヘッダーの設定

WebクライアントDTO に以下が設定されている場合、それぞれリクエストヘッダーに設定する。未設定の項目については、リクエストヘッダーへの設定は行わない。

- 資格情報（ユーザ名、パスワード）

  - Basic認証に必要な資格情報を設定する。

- Bearerトークン

  - Bearer認証に必要なトークンを設定する。

- Content-Type

  - リクエストボディのデータ形式を設定する。

- Accept

  - 受け取るデータ形式を設定する。

######## WebClientの複製

コンフィグレーションクラスにて予め作成したWebClientのインスタンスを複製する。

複製する際、引数で受け取ったWebClientDtoからbaseUriを取得し、設定する。

######## URIの構築

引数で受け取ったWebClientDtoから、URI・クエリパラメータ・パス変数（uri・queryParams・pathVariables）を取得し、URIを構築する。

なお、pathVariablesがnullの場合、パス変数の設定を行わない。

######## GETリクエストの送信

WebClientのretrieve()メソッドを使用し、GETリクエストを送信する。

######## レスポンスボディの変換

WebClientのbodyToMono()メソッドを使用し、レスポンスボディを、引数で受け取ったレスポンスクラス型のJavaBeanに変換する。

######## リトライヤーの設定

Monoのインスタンスにリトライヤーを設定する。

予め設定されたプロパティに基づき、リトライ回数・リトライ間隔・リトライ対象のステータスコードを設定する。

リトライ時は、レスポンスボディ・レスポンスステータス・リトライを実施する旨を警告ログで出力する。

######## 戻り値の返却

レスポンスボディの値を格納したレスポンスクラス型のインスタンスを返却する。

####### 例外

- WebClientResponseException

  - 外部APIがエラーレスポンスステータス（4xxまたは5xx）を返却する場合にスローされる

  - 返却されたレスポンスステータスによって業務処理を変更する場合、業務処理側で適切にハンドリングを行うこと

  - 例外の詳細は[WebClientResponseExceptionのAPIドキュメント](https://spring.pleiades.io/spring-framework/docs/current/javadoc-api/org/springframework/web/reactive/function/client/WebClientResponseException.html)を参照されたい

<span id="_Ref189407853" class="anchor"></span>

###### WebClientTemplate.post(WebClientDto wDto, Class\<T\> clazz)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| WebクライアントDTO | wDto | WebClientDto | リクエストの情報(baseUri、Uri、クエリパラメータ、パス変数、POSTデータ)を格納する |
| レスポンスクラス型 | clazz | Class\<T\> | レスポンスボディを格納するJavaBeanの型を指定する |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンス | \- | T | 外部APIから取得したレスポンスボディを、入力で受け取ったレスポンスクラス型のJavaBeanに変換し、返却する |

####### 処理ロジック

######## 例外ハンドラの設定

Monoのインスタンスを生成し、例外ハンドラを設定する。

例外ハンドラでは、WebClientResponseExceptionがスローされた際に、レスポンスボディとリクエストが失敗した旨を警告ログとして出力する。

WebClientResponseExceptionは、外部APIがエラーステータスを返却する場合にスローされる。

######## リクエストヘッダーの設定

WebクライアントDTO に以下が設定されている場合、それぞれリクエストヘッダーに設定する。未設定の項目については、リクエストヘッダーへの設定は行わない。

- 資格情報（ユーザ名、パスワード）

  - Basic認証に必要な資格情報を設定する。

- Bearerトークン

  - Bearer認証に必要なトークンを設定する。

- Content-Type

  - リクエストボディのデータ形式を設定する。

- Accept

  - 受け取るデータ形式を設定する。

######## WebClientの複製

コンフィグレーションクラスにて予め作成したWebClientのインスタンスを複製する。

複製する際、引数で受け取ったWebClientDtoからbaseUriを取得し、設定する。

######## URIの構築

引数で受け取ったWebClientDtoから、URI・クエリパラメータ・パス変数（uri・queryParams・pathVariables）を取得し、URIを構築する。

なお、pathVariablesがnullの場合、パス変数の設定を行わない。

######## POSTリクエストの送信

WebClientのretrieve()メソッドを使用し、POSTリクエストを送信する。

######## レスポンスボディの変換

WebClientのbodyToMono()メソッドを使用し、レスポンスボディを、引数で受け取ったレスポンスクラス型のJavaBeanに変換する。

######## リトライヤーの設定

Monoのインスタンスにリトライヤーを設定する。

予め設定されたプロパティに基づき、リトライ回数・リトライ間隔・リトライ対象のステータスコードを設定する。

リトライ時は、レスポンスボディ・レスポンスステータス・リトライを実施する旨を警告ログで出力する。

######## 戻り値の返却

レスポンスボディの値を格納したレスポンスクラス型のインスタンスを返却する。

####### 例外

- WebClientResponseException

  - 外部APIがエラーレスポンスステータス（4xxまたは5xx）を返却する場合にスローされる

  - 返却されたレスポンスステータスによって業務処理を変更する場合、業務処理側で適切にハンドリングを行うこと

  - 例外の詳細は[WebClientResponseExceptionのAPIドキュメント](https://spring.pleiades.io/spring-framework/docs/current/javadoc-api/org/springframework/web/reactive/function/client/WebClientResponseException.html)を参照されたい

<span id="_Ref189407860" class="anchor"></span>

###### WebClientTemplate.post (WebClientDto wDto, CircuitBreakerDto\<T\> cDto, Class\<T\> clazz)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| WebクライアントDTO | wDto | WebClientDto | リクエストの情報(baseUri、URI、クエリパラメータ、パス変数、POSTデータ)を格納する |
| サーキットブレーカーDTO | cDto | CircuitBreakerDto\<T\> | サーキットブレーカーの情報(サーキットブレーカーID、フォールバック関数)を格納する |
| レスポンスクラス型 | clazz | Class\<T\> | レスポンスボディを格納するJavaBeanの型を指定する |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンス | \- | T | 外部APIから取得したレスポンスボディを、入力で受け取ったレスポンスクラス型のJavaBeanに変換し、返却する |

####### 処理ロジック

######## 例外ハンドラの設定

Monoのインスタンスを生成し、例外ハンドラを設定する。

例外ハンドラでは、WebClientResponseExceptionがスローされた際に、レスポンスボディとリクエストが失敗した旨を警告ログとして出力する。

WebClientResponseExceptionは、外部APIがエラーステータスを返却する場合にスローされる。

######## フォールバック関数の設定

Spring CloudのReactiveCircuitBreakerFactoryを利用し、Monoのインスタンスにサーキットブレーカーを設定する。

サーキットブレーカーには、引数で受け取ったCircuitBreakerDtoから、サーキットブレーカーID・フォールバック関数（circuitBreakerId・fallback）を取得し、設定する。

通信エラー時、またはサーキットブレーカーがオープン時（この場合通信処理自体実施しない）に、ここで設定したフォールバック関数が実行される。また、フォールバック関数が実行された旨を警告ログで出力する。

なお、フォールバック関数の実行の理由が、通信エラーによるものか、サーキットブレーカーがオープンによるエラーによるものかは、警告ログの例外情報メッセージとして確認できる。

######## リクエストヘッダーの設定

WebクライアントDTO に以下が設定されている場合、それぞれリクエストヘッダーに設定する。未設定の項目については、リクエストヘッダーへの設定は行わない。

- 資格情報（ユーザ名、パスワード）

  - Basic認証に必要な資格情報を設定する。

- Bearerトークン

  - Bearer認証に必要なトークンを設定する。

- Content-Type

  - リクエストボディのデータ形式を設定する。

- Accept

  - 受け取るデータ形式を設定する。

######## WebClientの複製

コンフィグレーションクラスにて予め作成したWebClientのインスタンスを複製する。

複製する際、引数で受け取ったWebClientDtoからbaseUriを取得し、設定する。

######## URIの構築

引数で受け取ったWebClientDtoから、URI・クエリパラメータ・パス変数（uri・queryParams・pathVariables）を取得し、URIを構築する。

なお、pathVariablesがnullの場合、パス変数の設定を行わない。

######## POSTリクエストの送信

WebClientのretrieve()メソッドを使用し、POSTリクエストを送信する。

######## レスポンスボディの変換

WebClientのbodyToMono()メソッドを使用し、レスポンスボディを、引数で受け取ったレスポンスクラス型のJavaBeanに変換する。

######## リトライヤーの設定

Monoのインスタンスにリトライヤーを設定する。

予め設定されたプロパティに基づき、リトライ回数・リトライ間隔・リトライ対象のステータスコードを設定する。

リトライ時は、レスポンスボディ・レスポンスステータス・リトライを実施する旨を警告ログで出力する。

######## 戻り値の返却

レスポンスボディの値を格納したレスポンスクラス型のインスタンスを返却する。

####### 例外

- WebClientResponseException

  - 外部APIがエラーレスポンスステータス（4xxまたは5xx）を返却する場合にスローされる

  - 返却されたレスポンスステータスによって業務処理を変更する場合、業務処理側で適切にハンドリングを行うこと

  - 例外の詳細は[WebClientResponseExceptionのAPIドキュメント](https://spring.pleiades.io/spring-framework/docs/current/javadoc-api/org/springframework/web/reactive/function/client/WebClientResponseException.html)を参照されたい

### リトライの設定

本機能では、対向サーバーから特定のHTTPステータスが返却された場合にリトライを行う。リトライ対象のHTTPステータスコード、リトライ回数、およびリトライ間隔を設定ファイル（application.yml）で設定可能としている。プロパティの詳細は本資料の「[3.7](#_Ref191045788)[プロパティ／環境変数](#_Ref191045788)」を参照されたい。

また、外部システムのAPI仕様に基づきリトライ動作のカスタマイズを可能とし、具体的なステータスコードの一覧はSpring Bootのプロパティで設定可能とし、通常、設定ファイル（application.yml）にて定義する。接続先の外部システムによってリトライの仕様を切り替えられるよう、APIのBaseURI単位でリトライ対象とするHTTPステータスコードを個別に設定する。

なお、デフォルトでは以下のHTTPステータス、リトライ回数およびリトライ間隔でリトライが行われる。

- リトライ対象のHTTPステータス

  - 500 Internal Server Error

  - 502 Bad Gateway

  - 503 Service Unavailable

  - 504 Gateway Timeout

- リトライ回数

  - 5回

- エクスポネンシャルバックオフでの初回のリトライ間隔

  - 500ms

### サーキットブレーカーの設定

本機能では、通信エラーが発生した場合に備えてアクセスを遮断して切り離すことを目的としてサーキットブレーカーの機能を提供している。

サーキットブレーカーの設定には、Circuit Breakerの状態遷移モデル（「CLOSED」、「OPEN」、「HALF_OPEN」）、API呼び出し遮断（CLOSED→OPEN状態）判定に利用される「失敗率」（failure rate）、「呼び出し遅延率」（slow call rate）、各値の計測範囲となる「スライディングウィンドウ」（sliding window）といった[resilience4jのCircuit Breakerの仕組み](https://resilience4j.readme.io/docs/circuitbreaker)を、まず理解しておく必要があるので確認すること。

サーキットブレーカーのタイムアウト、オープンになるまでのエラー発生回数の閾値等をSpring Bootのプロパティで設定可能としている。

プロパティの詳細は本資料の「[3.7](#_Ref191045788)[プロパティ／環境変数](#_Ref191045788)」を参照されたい。を参照されたい。

### ログの出力内容

本機能では、外部システムとの通信における処理時間測定、エラー解析支援のため、外部通信ログ、開発時のデバッグ用に電文ログ、リクエストに失敗した際やリトライの試行時の警告ログを出力する。

本機能が出力するログを以下に示す。

| ログの種類 | ログレベル | 出力タイミング | 出力内容 |
| --- | --- | --- | --- |
| 電文ログ | DEBUG | リクエスト開始 | リクエストボディ |
| 電文ログ | DEBUG | レスポンス正常終了 | レスポンスボディ |
| 外部通信ログ | INFO | リクエスト開始 | HTTPメソッド、URL |
| 外部通信ログ | INFO | レスポンス正常終了 | HTTPメソッド、URL、処理時間 |
| 業務エラーログ | WARN | リクエスト異常終了時 | 例外、ステータスコード、レスポンスボディ |
| 警告エラーログ | WARN | リトライ試行時 | 例外、ステータスコード、レスポンスボディ |

### TLS通信

本クライアント機能では、通信の暗号化、データ完全性確保を目的として対向サーバーとの接続はSSL/TLS(1.2以上)プロトコルを使用する。対向サーバーとの通信はIF仕様書上の明記はないが「\*.amazon.com」が利用されることを想定しAWSが公開しているRootCA証明書を利用することとする。

※2024/11/20現在、Amazon Corretto が保有するcacertsに上記証明書が含まれているため追加で証明書関連のインストールおよび配置は不要。

### Basic認証

本システムでは、連携先外部システムによっては、Basic認証を必要とする。

本機能では、WebClientDtoクラスで、Basic認証に必要な資格情報（ユーザ名、パスワード）を、WebClientDtoクラスに資格情報を設定すれば、ヘッダーにBasic認証に必要な資格情報が設定される。

WebClientDtoクラスに資格情報がない場合は、Basic認証を行わずに通信する。

<span id="_Ref191045788" class="anchor"></span>

### プロパティ／環境変数

本機能で利用するプロパティ値は、application.ymlに設定を記載することで、カスタマイズ可能とする。

以下に本機能が使用するプロパティの一覧およびデフォルトの設定値を記載する。

#### HTTP通信関連

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| yysk.web.client.max-in-memory-size | \- | int | 16\*1024\*1024 | レスポンスのバッファサイズ(byte) |

#### リトライ関連

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| yysk.web.client.retry.maxretry-attempts | - | int | 5 | リクエスト失敗時の最大リトライ回数 |
| yysk.web.client.retry.min-backoff-millis | - | Long | 500L | リトライ時の最小の待機時間（ms）<br>待機時間はBackoffにより変動する |
| yysk.web.client.retry.retryable-status-code-map | - | Map&lt;String, Set&lt;HttpStatus&gt;&gt; | - | BaseURIをKey、それに対応するリトライ対象のHTTPステータスステータスコードをValueとするMapとして定義する。 |

#### サーキットブレーカー関連

サーキットブレーカー関連の設定はSpring Cloud for AWSおよびresilience4jが提供する設定に基づく。ここでは、代表的な設定を以下に示す。

サーキットブレーカーID毎（API呼び出し個別）の設定、AP共通のデフォルト設定の両方が可能である。設定方法の詳細は、[resilience4jのSpringBoot用ガイド](https://resilience4j.readme.io/docs/getting-started-3#configuration)を参照のこと。

- resilience4j-circuitbreakerのプロパティ例

サーキットブレーカー（resilience4j-circuitbreaker）のモジュールに関する設定値の詳細は、[resilience4jの公式ドキュメント](https://resilience4j.readme.io/docs/circuitbreaker#create-and-configure-a-circuitbreaker)を参照のこと。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| resilience4j.circuitbreaker.minimumNumberOfCalls | - | Integer | 100 | エラー率を計算する呼び出し回数の下限（この回数を超えるまではOPENにならない） |
| resilience4j.circuitbreaker.slidingWindowType | - | COUNT_BASED<br>TIME_BASES | COUNT_BASED | ウィンドウの種類を時間か回数かで指定する |
| resilience4j.circuitbreaker.slidingWindowSize | - | Integer | 100 | 記録するWindow size<br>直近のリクエストをどの件数または時間まで統計対象とするかを決定する |
| resilience4j.circuitbreaker.waitDurationInOpenState | - | Long | 60_000L | OPEN状態からHALF_OPEN状態への移行までに待機する時間（ms） |
| resilience4j.circuitbreaker.permittedNumberOfCallsInHalfOpenState | - | Integer | 10 | HALF_OPEN状態からOPEN状態に遷移する際の失敗のリクエスト回数 |
| resilience4j.circuitbreaker.failureRateThreshold | - | Integer | 50 | 失敗率の閾値。この数値を超えて失敗しているとOPENに移行する |

- resilience4j-timelimiterのプロパティ例

タイムアウト管理（resilience4j-timelimiter）のモジュールの設定値については、[resilience4jの公式ドキュメント](https://resilience4j.readme.io/docs/timeout)を参照のこと。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| resilience4j.timelimiter. timeoutDuration | \- | Long | 1L | サーキットブレーカー利用時のタイムアウト時間（s） |

## 利用例

\<?xml version="1.0" encoding="UTF-8"?\>

\<project xmlns=(省略)\>

    \<modelVersion\>4.0.0\</modelVersion\>

    (省略)

    \<dependencies\>

        (省略)

        \<dependency\>

            \<groupId\>jp.or.kkh.yysk\</groupId\>

            \<artifactId\>yysk-fw-common\</artifactId\>

        \</dependency\>

        (省略)

    \</dependencies\>

    (省略)

\</project\>

**①**

pom.xml

1.  POMにyysk-fw-commonの依存関係を追加する

### application.yml

以下にサーキットブレーカーの設定例を示す。

要件や外部APIの仕様（レスポンスタイムなど）によって適宜に設定すること。

resilience4j.circuitbreaker:

  instances:

    SampleAPI: \# サーキットブレーカーIDを指定

      \# slidingWindowTypeをカウントベースにする

      slidingWindowType: COUNT_BASED

      \# 指定した数のコール数を保持し、エラーレートの計算に利用する

      slidingWindowSize: 10

      \# エラーレートを計算する際に必要な最小のコール数

      minimumNumberOfCalls: 5

      \# HALF_OPENの時に許可される呼び出しの数

      permittedNumberOfCallsInHalfOpenState: 1

      \# OPENからHALF_OPENに移行する前に待機する時間

      waitDurationInOpenState: 5_000L

      \# 失敗率の閾値。この数値を超えて失敗しているとOPENに移行する

      failureRateThreshold: 50

resilience4j.timelimiter:

  instances:

    SampleAPI: \# サーキットブレーカーIDを指定

      \# サーキットブレーカー利用時のタイムアウト時間

      timeoutDuration: 5s

全てのサーキットブレーカーIDで共通的な設定を記載したい場合は、以下のように記述する。

その他デフォルト設定のオーバーライドの記載方法は[公式ドキュメント](https://resilience4j.readme.io/docs/getting-started-3#configuration)を参照のこと。

resilience4j.circuitbreaker:

** configs:**

**    default:**

      \# slidingWindowTypeをカウントベースにする

      slidingWindowType: COUNT_BASED

以下省略

web:

client:

retry:

max-retry-attempts: 5 \#最大リトライ回数

min-backoff-millis: 500L \#待機時間

retryable-status-code-map: \#BaseURIごとのリトライ対象HTTPステータスコードのMap

'\[http://localhost:18081/api/v1/retry\]':　#BaseURI

\- INTERNAL_SERVER_ERROR \#リトライ対象のステータスコード

\- BAD_REQUEST

\- FORBIDDEN

・・・・

以下にAPIのBaseURI単位にリトライ対象を設定する例を示す。\
要件や外部APIの仕様（レスポンスタイムなど）によって適宜に設定すること。

**⑤**

**⑥**

(省略)

@Repository

@Slf4j

@RequiredArgsConstructor

public class SampleApiRepository {

    // ロガー

   private static final ApplicationLogger applicationLogger = LoggerFactory.getApplicationLogger(log);

    // Webクライアントテンプレート

    private final WebClientTemplate webClientTemplate;

    // GETリクエスト パス変数あり

    public SampleResponse getSampleResponse (SampleRequest request) {

        // パス変数

        List\<String\> pathVariables = List.of("test2");

        // クエリパラメータ

        MultiValueMap\<String, String\> queryParams = new LinkedMultiValueMap\<\>();

        queryParams.add("name", "豊洲太郎");

        queryParams.add("age", "20");

        // WebClientDtoの生成

        WebClientDto webClientDto = WebClientDto.builder()

                .baseUri("https://sampleserver")

                .uri("/test/{param}")

                .pathVariables(pathVariables)

                .queryParams(queryParams)

                .userName(“ユーザ名”) .passowd(“パスワード”)

                .contentType(new MediaType(MediaType.APPLICATION_JSON, StandardCharsets.UTF_8))

                .accept(“application/json”)

.build();

        try {

            // GETリクエストの送信

            SampleResponse sampleResponse = webClientTemplate.get(webClientDto, SampleResponse.class);

            return sampleResponse;

        } catch (WebClientResponseException.BadGateway e) {

            throw new BusinessException("w.a01.5001", e);

        } catch (WebClientResponseException e) {

            throw new BusinessException("w.a01.5002", e);

        }

    }

}

**⑦**

**①**

**②**

**④**

**③**

GETリクエストの送信

1.  @RequiredArgsConstructorを使用し、引数有のコンストラクタを作成

2.  コンストラクタインジェクションにより、WebClientTemplateのインスタンスを取得

3.  パス変数を作成

4.  クエリパラメータを作成

5.  本機能のgetメソッドの引数に必要なWebClientDtoを作成

6.  本機能のgetメソッドを使用し、GETリクエストを送信

7.  指定した型(SampleResponse)でレスポンスを受け取る

8.  外部APIがエラーステータスを返却する場合、WebClientResponseExceptionを継承する例外がスローされる\
    ステータス等、レスポンスのエラー内容によって処理を変更したい場合、適切にハンドリングすること

**③**

**②**

**①**

(省略)

@Repository

@Slf4j

@RequiredArgsConstructor

public class SampleApiRepository {

    // ロガー

    private static final ApplicationLogger applicationLogger = LoggerFactory.getApplicationLogger(log);

    // Webクライアントテンプレート

    private final WebClientTemplate webClientTemplate;

    // GETリクエスト サーキットブレーカーあり

    public SampleResponse getSampleResponse(SampleRequest request) {

        // WebClientDtoの生成

        WebClientDto webClientDto = WebClientDto.builder()

                .baseUri("https://sampleserver")

                .uri("/test").build();

        // CircuitBreakerDtoの生成

        CircuitBreakerDto\<SampleResponse\> circuitBreakerDto = new CircuitBreakerDto\<\>();

        // サーキットブレーカーID

        circuitBreakerDto.setCircuitBreakerId("circuitBreakerId");

        // サーキットブレーカーに設定するフォールバック関数

        Function\<Throwable, SampleResponse\> fallback = throwable -\> {

            // フォールバック処理として固定レスポンスを返却する例

            return SampleResponse.builder().name("豊洲太郎").age(20).build();

        };

        circuitBreakerDto.setFallback(fallback);

        // GETリクエストの送信

        SampleResponse sampleResponse = webClientTemplate.get(webClientDto, circuitBreakerDto, SampleResponse.class);

        return sampleResponse;

    }

}

GETリクエスト（サーキットブレーカーありの場合）

1.  本機能のgetメソッドの引数に必要なCircuitBreakerDtoを作成

2.  CircuitBreakerDtoに任意のサーキットブレーカーIDを設定

3.  通信エラー時やサーキットブレーカーOPEN時に実行されるフォールバック関数を作成\
    例ではSampleResponse型の固定値を返却するように設定している

### POSTリクエスト

GETメソッドと同様の利用方法の為、割愛

### POSTリクエスト（サーキットブレーカーありの場合）

GETメソッドと同様の利用方法の為、割愛

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

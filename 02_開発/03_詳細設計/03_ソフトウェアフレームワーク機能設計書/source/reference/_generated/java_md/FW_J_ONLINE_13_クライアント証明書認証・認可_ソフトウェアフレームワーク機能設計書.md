# ソフトウェアフレームワーク機能設計書（FW_J_ONLINE_13：クライアント証明書認証・認可）

## 機能概要

### 概要

医療機関の電子カルテ等から、オン請求共通認証局が発行するクライアント証明書を利用して、本システムにアクセスする際の認証・認可機能を提供する。

なお、クライアント証明書は基盤レイヤのALBにてチェックし、APではALBのチェック結果をもとに認証状態を設定する。

![](images/FW_J_ONLINE_13/image1.emf)

クライアント証明書認証構成図

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 認証済み判定 | YyskAuthenticationHolder.isAuthenticated() | 現在処理中のリクエストにおいて、ユーザが認証済みかどうか返却する。 |
| 認証済みユーザ情報取得 | YyskAuthenticationHolder.getUserDetails() | 認証済みのユーザオブジェクト（医療機関情報）を取得する。<br>ユーザオブジェクト（医療機関情報）のクラスは業務側で定義可能とする（<a href="#実装が必要な業務コンポーネント">1.3</a><a href="#実装が必要な業務コンポーネント">実装が必要な業務コンポーネント</a>を参照）。被認証者の区別については、返却されるオブジェクトの型により判定すること。<br>また、保持権限については、本メソッドで返却するユーザ情報オブジェクトより取得する。 |

### 実装が必要な業務コンポーネント

本機能を利用するにあたり、以下の業務コンポーネントについて別途実装が必要となる。ソフトウェアフレームワークからはそれらのインタフェースを提供するため、業務コンポーネントとして実装すること。

| コンポーネント名（論理） | コンポーネント名（物理）<br>（提供するインタフェースの物理名） | 説明 |
| --- | --- | --- |
| クライアント証明書認証リクエスト | YyskCertificateRequest | クライアント証明書認証で利用するHTTPリクエスト。インタフェースで定義する情報（医療機関コード等）はソフトウェアフレームワーク機能上必要なため、業務コンポーネントにて返却するよう実装する。その他、業務処理上必要なHTTPリクエストは必要に応じて実装すること。 |
| 医療機関情報 | UserDetails | クライアント証明書認証で利用する医療機関情報。インタフェースで定義する情報（医療機関コード等）はソフトウェアフレームワーク機能上必要なため、業務コンポーネントにて返却するよう実装する。その他、業務処理上必要なユーザ情報は必要に応じて実装すること。 |
| 医療機関情報取得 | YyskCertificateUserDetailsService | 医療機関コードをキーに、クライアント証明書認証で利用する医療機関情報をDB等から取得し、返却するコンポーネント。前述した医療機関情報を返却する。 |
| セキュリティ設定 | SecurityFilterChain | Spring Securityに対するセキュリティ設定を行う。クライアント証明書認証・認可の有効化設定や、URLごとの認可設定を定義する。詳細は、後述の実装例を参照のこと。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| spring-boot-starter-security | Spring Framework、Spring Bootを利用したアプリケーションで認証・認可・セキュリティ対策機能を実現するためのフレームワークおよびライブラリ。 |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

![](images/FW_J_ONLINE_13/image2.emf)

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| jp.or.kkh.yysk.fw.web.auth.common | HttpStatusAccessDeniedHandler | 予予・請求システムで利用するアクセス拒否時の応答を返却するハンドラ。<br>※他の認証方式と共通 |
| jp.or.kkh.yysk.fw.web.auth.common | YyskAuthenticationHolder | 予予・請求システムにおける各種認証状態を取得する。<br>※他の認証方式と共通 |
| jp.or.kkh.yysk.fw.web.auth.common | CachedBodyHttpServletRequestWrapper | リクエストボディは1回しか読み込めないため、リクエストボディをキャッシュし、複数回の読み取りに対応させるラッパー。 |
| jp.or.kkh.yysk.fw.web.auth.common | CachedBodyRequestFilter | リクエストボディのキャッシュを行うフィルタ。 |
| jp.or.kkh.yysk.fw.web.auth.common | CachedBodyHttpConfigurer | リクエストボディのキャッシュを設定するHttpConfigurer。 |
| jp.or.kkh.yysk.fw.web.auth.certificate | YyskCertificateAuthenticationConverter | HTTPリクエストからクライアント証明書認証に必要な情報を抽出するコンバータ。 |
| jp.or.kkh.yysk.fw.web.auth.certificate | YyskCertificateAuthenticationFilter | クライアント証明書認証を行う認証フィルタ。 |
| jp.or.kkh.yysk.fw.web.auth.certificate | YyskCertificateAuthenticationProvider | クライアント証明書認証を行う認証プロバイダ。 |
| jp.or.kkh.yysk.fw.web.auth.certificate | YyskCertificateAuthenticationHttpConfigurer | クライアント証明書認証を設定するHttpConfigurer。 |
| jp.or.kkh.yysk.fw.web.auth.certificate.resource | YyskCertificateRequest | クライアント証明書認証に必要なHTTPリクエスト（医療機関コード）のインタフェース。 |
| jp.or.kkh.yysk.fw.web.auth.certificate.resource | DefaultYyskCertificateRequest | クライアント証明書認証に必要なHTTPリクエスト（医療機関コード）の実装。 |
| jp.or.kkh.yysk.fw.web.auth.certificate.resource | YyskCertificateErrorResponse | クライアント証明書認証エラー時に返却するHTTPレスポンス（エラーコード・項目名）。 |
| jp.or.kkh.yysk.fw.web.auth.certificate.service | YyskCertificateUserDetailsService | クライアント証明書認証・認可で医療機関情報を取得する機能のインタフェース。 |

### 実現方式

#### 全体概要

認証・認可フレームワークとしてSpring Securityをベースとし、実現に必要なコンポーネントをカスタマイズ実装することで実現する。

![](images/FW_J_ONLINE_13/image3.emf)

クライアント証明書認証機能概要図

#### 認証

Spring Securityで認証処理をハンドリングするため、クライアント証明書認証用の認証フィルタを実装し、Spring Securityに設定・組み込みを行う。

具体的な認証処理（医療機関コードのチェック等）は、Spring Securityから提供される[AuthenticationProvider](https://spring.pleiades.io/spring-security/site/docs/6.4.2/api/org/springframework/security/authentication/AuthenticationProvider.html)を実装することで実現する。AuthenticationProviderでは、ALBが設定したHTTPヘッダを取得し、認証処理を行う。

#### 認可

認可処理は、Spring Securityから提供される[AuthorityAuthorizationManager](https://spring.pleiades.io/spring-security/site/docs/6.4.2/api/org/springframework/security/authorization/AuthorityAuthorizationManager.html)を利用する。ユーザは、エンドポイントで要求される権限（ロール）のいずれかを保持しているかを確認し、保持していることが確認できれば認可を行う。

#### ユーザ情報

本機能で取り扱うユーザ情報は、業務に強く依存するため業務コンポーネントとして実装する分担とする。具体的には、ユーザ情報を定義する[UserDetails](https://spring.pleiades.io/spring-security/site/docs/6.4.2/api/org/springframework/security/core/userdetails/UserDetails.html)、および、ユーザ情報をRDB等から取得するためのYyskCertificateUserDetailsServiceを、業務コンポーネントとして実装する必要がある。

その後のControllerで認証済みのユーザ情報を取得するために、[1.2](#api一覧) [API一覧](#api一覧)の「認証済みユーザ情報取得」（YyskAuthenticationHolder）を提供し、[SecurityContextHolder](https://spring.pleiades.io/spring-security/site/docs/6.4.2/api/org/springframework/security/core/context/SecurityContextHolder.html)から[Authentication](https://spring.pleiades.io/spring-security/site/docs/6.4.2/api/org/springframework/security/core/Authentication.html)内の[UserDetails](https://spring.pleiades.io/spring-security/site/docs/6.4.2/api/org/springframework/security/core/userdetails/UserDetails.html)を取得可能とする。

#### 医療機関コード

1)  概要

医療機関の電子カルテ等からアクセス可能な医療機関であることの確認に使用する。

医療機関マスタテーブルに登録されていない場合、認証エラーを返却する。

2)  医療機関コードの取得

クライアント証明書の検証は、基盤レイヤのALBによる相互TLS認証にて、相互TLS検証モードを使用して実施する。具体的な設定方法や設定例は、AWSの公式ドキュメントを参照されたい。

- [Application Load BalancerでのTLSによる相互認証](https://docs.aws.amazon.com/ja_jp/elasticloadbalancing/latest/application/mutual-authentication.html)

APでは、ALBが設定したHTTPヘッダ（X-Amzn-Mtls-Clientcert-Subject）のCNから、医療機関コードを取得する。

3)  医療機関コードのチェック

CRL（証明書失効リスト）チェックは基盤レイヤのALBにて実施する。

APでは、クライアント証明書のCNから取得した医療機関コードと、INPUTパラメータの医療機関コードが一致することを検証する。

一致しない場合、エラーコードを返却し、処理を終了する。

- エラーコード：E4000055

- パラメータ（@項目名）：”医療機関コード”

#### エラー応答

未認証リクエストおよび認可エラーリクエストのハンドリング、エラー応答についてはソフトウェアフレームワーク機能で行う。それぞれの場合におけるエラー応答および実装について、以下に示す。

| エラー種別 | エラー応答 | エラー応答 | 説明 | 実装 |
| --- | --- | --- | --- | --- |
| エラー種別 | HTTPステータスコード |  | 説明 | 実装 |
| 認証エラー | 401 | エラーコード<br>パラメータ<br /> （@項目名） | 以下いずれかの場合。<br>不正なリクエスト<br>医療機関コードが不一致<br>医療機関情報の取得に失敗 | YyskCertificateAuthenticationFilter |
| 認可エラー | 403 | － | 認証情報は正しい、または既に認証済みであるが、認証済みユーザに必要な権限（ロール）がない場合。 | AccessDeniedHandlerImpl |

※その他のHTTPステータスコードは[RFC 9110 - HTTP Semantics](https://datatracker.ietf.org/doc/html/rfc9110#name-status-codes)に準拠する。

#### 認証フィルタの有効化

クライアント証明書認証フィルタの有効／無効は、プロパティで設定する。クライアント証明書認証フィルタ有効化プロパティが設定された場合、本認証処理を実施する。

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### リクエストボディキャッシュ設定

CachedBodyHttpConfigurerを利用することで、業務アプリケーションに対してリクエストボディのキャッシュ設定を実施することが可能である。通常、リクエストボディは1回のリクエストで1度しか読み込めないため、リクエストボディをメモリに格納し、複数回の読み込みに対応する。

CachedBodyHttpConfigurerクラスが提供するメソッドの一覧を以下に示す。

また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| get | 認証フレームワーク（Spring Security）に対してリクエストボディのキャッシュ設定を行う。 | I | － | － | － |
| get | 認証フレームワーク（Spring Security）に対してリクエストボディのキャッシュ設定を行う。 | O | リクエストボディキャッシュ設定 | httpConfigurer | CachedBodyHttpConfigurer |

##### CachedBodyHttpConfigurer.get()メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| リクエストボディキャッシュ設定 | httpConfigurer | CachedBodyHttpConfigurer | Spring SecurityのSecurityFilterChainのBean定義において、HttpSecurity#withメソッドに本メソッドの戻り値を渡す。詳細は利用例を参照。 |

###### 処理ロジック

####### 認証設定オブジェクトにリクエストボディのキャッシュ設定

リクエストボディのキャッシュ設定を行う。具体的には、リクエストボディキャッシュフィルタの設定を行う。

###### 例外

- Exception

  - 設定途中で何らかのエラーが発生した場合\
    （親クラスである[AbstractHttpConfigurer](https://spring.pleiades.io/spring-security/site/docs/6.4.2/api/org/springframework/security/config/annotation/SecurityConfigurer.html)を継承している）

#### クライアント証明書認証・認可設定

YyskCertificateAuthenticationHttpConfigurerを利用することで、業務アプリケーションに対してクライアント証明書認証・認可の有効化設定を実施することが可能である。

YyskCertificateAuthenticationHttpConfigurerクラスが提供するメソッドの一覧を以下に示す。

また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| get | 認証フレームワーク（Spring Security）に対してクライアント証明書認証・認可機能の設定を行う。 | I | － | － | － |
| get | 認証フレームワーク（Spring Security）に対してクライアント証明書認証・認可機能の設定を行う。 | O | クライアント証明書認証・認可機能設定 | httpConfigurer | YyskCertificateAuthenticationHttpConfigurer |

##### YyskCertificateAuthenticationHttpConfigurer.get()メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| クライアント証明書認証・認可機能設定 | httpConfigurer | YyskCertificateAuthenticationHttpConfigurer | Spring SecurityのSecurityFilterChainのBean定義において、HttpSecurity#withメソッドに本メソッドの戻り値を渡す。詳細は利用例を参照。 |

###### 処理ロジック

####### 認証設定オブジェクトにクライアント証明書認証・認可の設定

クライアント証明書認証・認可の設定を行う。具体的には、クライアント証明書認証フィルタ、クライアント証明書認証プロバイダの設定を行う。

###### 例外

- Exception

  - 設定途中で何らかのエラーが発生した場合\
    （親クラスである[AbstractHttpConfigurer](https://spring.pleiades.io/spring-security/site/docs/6.4.2/api/org/springframework/security/config/annotation/SecurityConfigurer.html)を継承している）

#### クライアント証明書認証リクエスト（YyskCertificateRequest）

ソフトウェアフレームワーク機能のクライアント証明書認証・認可は、クライアント証明書のCNから取得した医療機関コードと、INPUTパラメータの医療機関コードを利用して認証可否を判定する。業務コンポーネントが提供するAPIのINPUTパラメータに医療機関コードが必要となるため、ソフトウェアフレームワークとしてインタフェースを提供する。

業務コンポーネントとしてはソフトウェアフレームワークから提供するインタフェースを用いて、各APIのHTTPリクエストコンポーネントを実装すること。

YyskCertificateRequestインタフェースで実装が必要なメソッドの一覧を以下に示す。

また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| getMedicalInstitutionCode | 認証で利用する医療機関コードを返却する。nullは許容しない。 | I | － | － | － |
| getMedicalInstitutionCode | 認証で利用する医療機関コードを返却する。nullは許容しない。 | O | 医療機関コード | medicalInstitutionCode | String |

上記は実装が必須なメソッドである。これら以外に業務処理上必要な情報を保持・取得するメソッドがあれば自由に実装すること。

##### YyskCertificateRequest.getMedicalInstitutionCodeメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名     | 物理項目名             | データ型 | 備考               |
| --- | --- | --- | --- |
| 医療機関コード | medicalInstitutionCode | String   | nullを許容しない。 |

###### 処理ロジック

フィールドで保持する医療機関コードを返却するように実装する。

###### 例外

なし。

#### 医療機関情報（UserDetails）

ソフトウェアフレームワーク機能のクライアント証明書認証・認可は、医療機関情報コンポーネント、および医療機関情報取得コンポーネントを利用して医療機関情報をDB等から取得し、フレームワークに認証状態を設定する。しかし、医療機関情報コンポーネント、および医療機関情報取得コンポーネントは業務色が強いため、ソフトウェアフレームワークとして実装はせず、インタフェースのみを提供することとする。

業務コンポーネントとしてはソフトウェアフレームワークから提供するインタフェースを用いて、医療機関情報コンポーネント、および医療機関情報取得コンポーネントを実装すること。

ここでは、医療機関情報コンポーネントの実装のためのUserDetailsインタフェースについて示す。また、UserDetailsの実装時にはCredentialsContainerインタフェースの実装も合わせて行うことが推奨されているため、実施すること。

なお、UserDetailsインタフェース等の実装方法については、以下も参考にするとよい。

- [UserDetails :: Spring Security](https://docs.spring.io/spring-security/reference/servlet/authentication/passwords/user-details.html)

- [9.2. 認証 — TERASOLUNA Server Framework for Java (5.x) Development Guideline 5.9.0.RELEASE documentation](https://terasolunaorg.github.io/guideline/current/ja/Security/Authentication.html#userdetails)

UserDetailsインタフェースおよびCredentialsContainerインタフェースで実装が必要なメソッドの一覧を以下に示す。

また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| getAuthorities | 医療機関が持つ権限のコレクションを返却する。nullは許容しない。 | I | － | － | － |
| getAuthorities | 医療機関が持つ権限のコレクションを返却する。nullは許容しない。 | O | 権限コレクション | authorities | Collection&lt;? extends GrantedAuthority&gt; |
| getPassword | 認証で利用するパスワード（ハッシュ）を返却する。※クライアント証明書認証では不要だが、ID/PW認証で利用する場合は必要。 | I | － | － | － |
| getPassword | 認証で利用するパスワード（ハッシュ）を返却する。※クライアント証明書認証では不要だが、ID/PW認証で利用する場合は必要。 | O | パスワード | password | String |
| getUsername | 認証で利用する医療機関コードを返却する。nullは許容しない。 | I | － | － | － |
| getUsername | 認証で利用する医療機関コードを返却する。nullは許容しない。 | O | ユーザ名（医療機関コード） | username | String |
| eraseCredentials | クレデンシャル情報（パスワード等）を削除する | I | － | － | － |
| eraseCredentials | クレデンシャル情報（パスワード等）を削除する | O | － | － | － |

上記は実装が必須なメソッドである。これら以外に業務処理上必要な情報を保持・取得するメソッドがあれば自由に実装すること。

##### UserDetails.getAuthoritiesメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 権限コレクション | authorities | Collection\<? extends GrantedAuthority\> | nullは許容しない。 |

###### 処理ロジック

フィールドで保持する権限コレクションを返却するように実装する。

###### 例外

なし。

##### UserDetails.getPasswordメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| パスワード | password   | String   | －   |

###### 処理ロジック

フィールドで保持するパスワードを返却するように実装する。

###### 例外

なし。

##### UserDetails.getUsernameメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名                 | 物理項目名 | データ型 | 備考               |
| --- | --- | --- | --- |
| ユーザ名（医療機関コード） | username   | String   | nullを許容しない。 |

###### 処理ロジック

フィールドで保持するユーザ名（医療機関コード）を返却するように実装する。

###### 例外

なし。

##### CredentialsContainer.eraseCredentialsメソッド

###### 事前条件

なし。（認証フレームワークにより、認証処理が完了しパスワードは不要となったタイミングで呼び出される。）

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 処理ロジック

フィールドで保持するパスワードをnullに設定するように実装する。

###### 例外

なし。

#### 医療機関情報取得（YyskCertificateUserDetailsService）

ソフトウェアフレームワーク機能のクライアント証明書認証・認可は、認証状態を設定する際に医療機関情報が必要となる。医療機関情報を取得するコンポーネント実装のためのYyskCertificateUserDetailsServiceインタフェースで実装が必要となるメソッドの一覧を以下に示す。

また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| loadUserDetailsById | 医療機関コードに紐づく医療機関情報を取得する。 | I | 医療機関コード | medInstCode | String |
| loadUserDetailsById | 医療機関コードに紐づく医療機関情報を取得する。 | O | 医療機関情報 | userDetails | UserDetails |

##### YyskCertificateUserDetailsService.loadUserDetailsByIdメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名     | 物理項目名  | データ型 | 備考               |
| --- | --- | --- | --- |
| 医療機関コード | medInstCode | String   | nullを許容しない。 |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 医療機関情報 | userDetails | UserDetails | nullを許容しない。（該当する医療機関情報が見つからない場合はUsernameNotFoundExceptionをスローする。） |

###### 処理ロジック

####### 医療機関情報の取得

DB等から、該当する医療機関情報を取得する。

####### 医療機関情報の生成・返却

取得した医療機関情報をもとに、UserDetailsの実装クラスのオブジェクトを生成する。

なお、権限のGrantedAuthorityの生成時には、[AuthorityUtils.createAuthorityList](https://spring.pleiades.io/spring-security/site/docs/6.4.2/api/org/springframework/security/core/authority/AuthorityUtils.html#createAuthorityList(java.lang.String...))を利用するとよい。

###### 例外

- [UsernameNotFoundException](https://spring.pleiades.io/spring-security/site/docs/6.4.2/api/org/springframework/security/core/userdetails/UsernameNotFoundException.html)

  - 該当する医療機関情報が見つからない場合にスローする。

  - Spring Securityが提供する例外クラスである。（org.springframework.security.core.userdetails.UsernameNotFoundException）

#### その他API（YyskCertificateAuthenticationFilter）

クライアント証明書認証はソフトウェアフレームワークで透過的に実施するため、クライアント証明書を設定した状態で、クライアントAPから、業務コンポーネントが提供するAPIを呼び出せばよい。

その他APIの仕様を以下に示す。

| リクエスト情報 | リクエスト情報 | 値 |
| --- | --- | --- |
| パス | パス | ※業務APにて設定すること。 |
| HTTPメソッド | HTTPメソッド | ※業務APにて設定すること。 |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Content-Type | ※業務APにて設定すること。 |
| クライアント証明書 | クライアント証明書 | 医療機関のクライアント証明書 |
| リクエストボディ | リクエストボディ |  |
|  | medicalInstitutionCode | 医療機関コード |
|  | ※その他必要な項目 | ※業務APにて設定すること。 |

| レスポンス情報 | レスポンス情報 | 値 |
| --- | --- | --- |
| HTTPステータスコード | HTTPステータスコード | 200 OK<br>※業務エラー時は、業務APにて設定すること。 |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Content-Type | ※業務APにて設定すること。 |
| レスポンスボディ | レスポンスボディ | ※業務APにて設定すること。 |

エラー応答については、「[2.3.6](#エラー応答)[エラー応答](#エラー応答)」を参照のこと。

#### 認証情報取得（YyskAuthenticationHolder）

YyskAuthenticationHolderを利用することで、認証済みかどうかの判定や、認証済みの組織オブジェクトを取得することが可能である。

YyskAuthenticationHolderクラスで提供するメソッドの一覧を以下に示す。\
また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| isAuthenticated | 現在処理中のリクエストにおいて、ユーザが認証済みかどうか返却する。 | I | － | － | － |
| isAuthenticated | 現在処理中のリクエストにおいて、ユーザが認証済みかどうか返却する。 | O | 認証済み判定結果 | authenticated | boolean |
| getUserDetails | 認証済みのユーザ情報を取得する。 | I | － | － | － |
| getUserDetails | 認証済みのユーザ情報を取得する。 | O | 認証済みのユーザ情報オブジェクト | userDetails | UserDetails |

※UserDetailsのUserという言葉は、クライアント証明書認証・認可においては医療機関（Medical Institution）を指す。本機能は他の認証方式で共通であるのと、利用する認証フレームワークの影響を受ける関係で、Userという表現となっている。

##### YyskAuthenticationHolder.isAuthenticated()メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 認証済み判定結果 | authenticated | boolean | 認証済みの場合true、そうでない場合falseを返却する。 |

###### 処理ロジック

####### 認証フレームワークの認証コンテキストの取得

認証フレームワークであるSpring Securityが提供する機能を用いて、認証コンテキストを取得する。

####### 認証済み判定結果の返却

正常な認証コンテキストが取得できた場合は、trueを返却する。認証コンテキストが取得できない、または匿名状態である場合は、未認証状態としてfalseを返却する。

###### 例外

なし

##### YyskAuthenticationHolder.getUserDetails()メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 認証済みのユーザ情報オブジェクト | userDetails | UserDetails | 未認証の場合はnullを返却する。実際の具体的なデータ型に適宜キャストして利用すること。業務コンポーネントの医療機関情報取得で実装・定義する実際の具体的なデータ型がここで取得できる。 |

###### 処理ロジック

####### 認証コンテキストの取得

認証フレームワークであるSpring Securityが提供する機能を用いて、認証コンテキストを取得する。

####### 認証済みのユーザ情報オブジェクトの返却

取得した認証コンテキストからユーザ情報オブジェクトを返却する。なお、未認証の場合はnullを返却する。

###### 例外

なし。

### プロパティ／環境変数

本機能で使用するプロパティについては設定ファイル（application.yml）に設定する。環境ごとに設定値を変更する場合は、環境変数を指定してオーバーライドする。

設定項目を以下に示す。

| プロパティ名称 | プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- | --- |
| yysk.auth.certificate | yysk.auth.certificate | - | - |  |  |
|  | enabled | - | クライアント証明書認証・認可機能有効化フラグ<br>・true：有効化する<br>・false：無効化する | false | 同一AP資材で、環境変数によってクライアント証明書認証を有効に切り替えたい場合に使用する。 |

## 利用例

本機能の利用例を以下に示す。

### クライアント証明書認証・認可の設定

#### 必要なBeanの定義

```
import jp.or.kkh.yysk.fw.web.auth.certificate.YyskCertificateAuthenticationHttpConfigurer;
import jp.or.kkh.yysk.fw.web.auth.common.CachedBodyHttpConfigurer;
import jp.or.kkh.yysk.fw.web.auth.common.HttpStatusAccessDeniedHandler;
import org.springframework.boot.actuate.autoconfigure.security.servlet.EndpointRequest;
import org.springframework.boot.actuate.health.HealthEndpoint;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpStatus;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.annotation.web.configurers.HeadersConfigurer.FrameOptionsConfig;
import org.springframework.security.config.annotation.web.configurers.RequestCacheConfigurer;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.HttpStatusEntryPoint;

@Configuration
public class DemoCertificateAuthConfig {

    @Bean
    SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {   // (1)
        http
            // (2)
            // Spring SecurityのCSRF対策（CSRFトークンチェック）は予予・請求システムにおいては無効化する。
            .csrf(AbstractHttpConfigurer::disable)
            // 意図せずにセッションが作成されるのを防ぐため、リクエストキャッシュは無効化する。
            .requestCache(RequestCacheConfigurer::disable)
            .exceptionHandling(ex -> ex
                .authenticationEntryPoint(new HttpStatusEntryPoint(HttpStatus.UNAUTHORIZED))
                .accessDeniedHandler(new HttpStatusAccessDeniedHandler(HttpStatus.FORBIDDEN))
            )
            .with(CachedBodyHttpConfigurer.get(),
                Customizer.withDefaults())                  // (3)
            .with(YyskCertificateAuthenticationHttpConfigurer.get(),
                Customizer.withDefaults())                  // (4)
            .authorizeHttpRequests(authorize -> authorize   // (5)
                // エラーコントローラエンドポイントは認証不要
                .requestMatchers("/error").permitAll()
                // H2用のエンドポイントは認証不要
                .requestMatchers("/h2-console/**").permitAll()
                .requestMatchers("/h2-console").permitAll()
                // Spring Actuatorのエンドポイントは認証不要
                .requestMatchers(EndpointRequest.to(HealthEndpoint.class)).permitAll()
                // ロールに応じたリクエストの許可
                .requestMatchers("/med1").hasRole("MED1")   // (6)
                .requestMatchers("/med2").hasRole("MED2")
                .requestMatchers("/med3").hasRole("MED3")
                // その他のリクエストは認証が必要
                .anyRequest().authenticated()
            )
            .headers(headers -> headers
                // デバッグ用：H2用のフレームを表示するために必要
                .frameOptions(FrameOptionsConfig::disable)
            );
        return http.build();    // (7)
    }
}
```

1)  アプリケーションのConfigクラスで、SecurityFilterChainのBean定義を行うメソッドを定義する。

2)  CSRF対策の無効化やエラー応答の設定など、クライアント証明書認証・認可に必要な設定を行う。

3)  HttpSecurityのwithメソッドを用いて、リクエストボディのキャッシュ設定を行う。\
    この設定により、クライアント証明書認証フィルタでリクエストボディを読み込んだ後でも、呼び出し先の機能でリクエストボディを読み込むことが可能となる。

4)  HttpSecurityのwithメソッドを用いて、クライアント証明書認証の有効化設定を行う。

5)  各エンドポイントに対する認可設定を行う。\
    認可が必要なエンドポイントの設定は、Spring Securityに対して直接設定を行う。具体的な設定方法や設定例は、Spring Securityの公式ドキュメントを参照のこと。[Spring Security -Authorize HttpServletRequests](https://docs.spring.io/spring-security/reference/servlet/authorization/authorize-http-requests.html)

また、TERASOLUNA Server Frameworkからもドキュメントが提供されているため、必要に応じて*、*以下の開発ガイドラインを参照すると良い。

[9.3. 認可 — TERASOLUNA Server Framework for Java (5.x) Development Guideline 5.9.0.RELEASE documentation](https://terasolunaorg.github.io/guideline/current/ja/Security/Authorization.html#web)

6)  ロールの指定には、hasRole(ロール名)のメソッドを利用すること。hasRoleメソッドでは**UserDetailsのgetAuthoritiesで返却する全てのGrantedAuthorityに"ROLE_"のプレフィックスを付与しないと動作しない。**（hasRole("権限名")＝hasAuthority(ROLE_権限名)となる。）

7)  http.build()メソッドを呼び出して、SecurityFilterChainを返却する。

#### クライアント証明書認証リクエストコンポーネントの実装

```
import jp.or.kkh.yysk.fw.web.auth.certificate.resource.YyskCertificateRequest;
import lombok.Data;

@Data
public class SampleRequest implements YyskCertificateRequest {  // (1)

    /**
     * 医療機関コード
     */
    private String medicalInstitutionCode;      // (2)

    /**
     * 医療機関名
     */
    private String medicalInstitutionName;      // (3)
}
```

2)  YyskCertificateRequestを実装したクラスを作成する。

3)  医療機関コードを返却するYyskCertificateRequest#getMedicalInstitutionCodeメソッドを実装する。例ではmedicalInstitutionCodeフィールドを定義し、lombok.Dataでgetterメソッドを生成している。

4)  業務処理に応じて、必要なフィールドを定義する。

#### 医療機関情報コンポーネントの実装

```
import java.io.Serial;
import java.util.Collection;
import lombok.Builder;
import org.springframework.security.core.CredentialsContainer;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.userdetails.UserDetails;

@Builder
public class MedicalInstitutionUserDetails
        implements UserDetails, CredentialsContainer {  // (1)

    @Serial
    private static final long serialVersionUID = 5540518798329215191L;

    /**
     * 医療機関コード
     */
    private final String medicalInstitutionCode;        // (2)

    /**
     * パスワード
     */
    private String password;

    /**
     * 保持権限
     */
    private final Collection<? extends GrantedAuthority> authorities;

    @Override
    public Collection<? extends GrantedAuthority> getAuthorities() {    // (3)
        return authorities;
    }

    @Override
    public String getPassword() {       // (4)
        // クライアント証明書認証・認可では使用しないが、ID/PW認証などで利用する場合は設定する。
        return password;
    }

    @Override
    public String getUsername() {       // (5)
        // 医療機関コードを返却する。
        return medicalInstitutionCode;
    }

    @Override
    public void eraseCredentials() {    // (6)
        // パスワードをクリアする。
        password = null;
    }
}
```

5)  UserDetails, CredentialsContainerを実装したクラスを作成する。

6)  業務処理に応じて、必要なフィールドを定義する。

7)  権限のコレクションを返却するUserDetails#getAuthoritiesメソッドを実装する。

8)  パスワードを返却するUserDetails#getPasswordメソッドを実装する。本機能ではパスワードは利用しないが、他の認証方式と本クラスを共用する場合には定義が必要となる可能性があるため、確認すること。本機能として、パスワードは返却されても問題はない。

9)  医療機関を識別し認証に用いるユーザ名（医療機関コード）を返却するUserDetails#getUsernameメソッドを実装する。

10) パスワードをクリアするCredentialsContainer#eraseCredentialsメソッドを実装する。

#### 医療機関情報取得コンポーネントの実装

```
import java.util.Collection;
import jp.or.kkh.yysk.domain.model.MedInst;
import jp.or.kkh.yysk.domain.repository.MedInstRepository;
import jp.or.kkh.yysk.fw.web.auth.certificate.service.YyskCertificateUserDetailsService;
import lombok.RequiredArgsConstructor;
import org.springframework.lang.NonNull;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.AuthorityUtils;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UsernameNotFoundException;

@RequiredArgsConstructor
public class YyskCertificateUserDetailsServiceImpl
        implements YyskCertificateUserDetailsService {  // (1)

    /**
     * 医療機関エンティティのリポジトリ
     */
    private final MedInstRepository medInstRepository;

    @NonNull
    @Override
    public UserDetails loadUserDetailsById(@NonNull String medInstCode)     // (2)
        throws UsernameNotFoundException {

        // 対応する医療機関を取得する
        MedInst medInst = medInstRepository.findById(medInstCode);

        // 対応する医療機関が見つからなかった場合、UsernameNotFoundExceptionをスローする。
        if (medInst == null) {
            throw new UsernameNotFoundException("message");                 // (3)
        }

        // DB等から取得した権限リストを、Spring SecurityのGrantedAuthorityに変換する。
        Collection<GrantedAuthority> authorities = AuthorityUtils
            .createAuthorityList(medInst.getAuthorities());                 // (4)

        // UserDetailsを実装した医療機関情報を返却する。
        return MedicalInstitutionUserDetails.builder()                      // (5)
            .medicalInstitutionCode(medInst.getMedInstCode())
            .password(medInst.getPassword())
            .authorities(authorities)
            .build();
    }
}
```

1)  YyskCertificateUserDetailsServiceを実装したクラスを作成する。

2)  医療機関コードから医療機関情報を取得するYyskCertificateUserDetailsService#loadUserDetailsByIdメソッドを実装する。

3)  対応する医療機関が見つからなかった場合、UsernameNotFoundExceptionをスローする。

4)  DBなどから取得した権限リストを、AuthorityUtils#createAuthorityListメソッドを利用して、Spring SecurityのGrantedAuthorityに変換する。Authority（権限）であるため、この際には**"ROLE_"プレフィックスが必要**となる。

5)  UserDetailsを実装した医療機関情報クラスを生成して、返却する。

#### クライアント証明書認証・認可機能有効化フラグの設定

以下の値をAP実行環境の環境変数として設定し、クライアント証明書認証・認可機能を有効化する。

```
YYSK_AUTH_CERTIFICATE_ENABLED=true
```

### 認証情報取得

```
import jp.or.kkh.yysk.domain.service.shared.MedicalInstitutionUserDetails;
import jp.or.kkh.yysk.fw.common.exception.SystemException;
import jp.or.kkh.yysk.fw.web.auth.common.YyskAuthenticationHolder;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class SampleRestController {

    @PostMapping("/")
    public SampleResponse hello(@RequestBody SampleRequest request) {
        UserDetails userDetails = YyskAuthenticationHolder.getUserDetails();    // (1)
        if (!(userDetails instanceof MedicalInstitutionUserDetails user)) {     // (2)
            throw new SystemException("");
        }

        SampleResponse response = new SampleResponse();
        response.setMessage("Hello " + user.getUsername());                     // (3)

        return response;
    }
}
```

1)  YyskAuthenticationHolder#getUserDetailsメソッドを利用して、UserDetailsオブジェクトを取得する。

2)  UserDetailsを期待する具体的な型に変換する。この例では、MedicalInstitutionUserDetailsのみを期待しており、そうでない場合はシステム例外をスローする処理としている。

3)  変換したMedicalInstitutionUserDetailsから、必要な情報を取得する。

## その他

### システム基盤とのインタフェース

#### 認証機能有効化設定

予予オンラインAPは、複数のアクターに対して個別にコンテナを起動してサービス提供を行うが、アクターごとに認証方式が異なるため、予予オンラインAPであってもコンテナごとに認証機能の有効/無効を切り替えられるようにする必要がある。

そのため、クライアント証明書認証・認可機能は、環境変数（アプリケーションプロパティ）で、認証機能の有効/無効の切り替えができるよう機能を提供する。これにより、同一AP資材（JAR、コンテナイメージ）を利用していても、環境変数によってクライアント証明書認証・認可機能の有効/無効の切り替えが可能になる。

環境変数によってクライアント証明書認証・認可機能の有効/無効を切り替えるには、以下の通り設定する。この環境変数を設定した状態でアプリケーションを起動すれば、クライアント証明書認証・認可機能は有効となる。

| キー                          | 値   |
| --- | --- |
| YYSK_AUTH_CERTIFICATE_ENABLED | true |

### 利用するDBテーブル

なし。

業務APで実装する医療機関情報取得機能では、医療機関マスタ等の各テーブルにアクセスする。

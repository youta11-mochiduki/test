# ソフトウェアフレームワーク機能設計書（FW_J_ONLINE_15：API認可（PMH認証基盤））

## 機能概要

### 概要

医療機関アプリを利用する医療機関または集団接種会場等（以降、医療機関等と称する）が本システムにアクセスする際の認可機能を提供する。

認証・認可機能はOpenID Connect（以降、OIDC）に準拠し、PMH認証基盤をOpenID Provider（以降、OPと称する）とした、Resource Server（以降、RSと称する）をソフトウェアフレームワークとして提供する。Relying Party（以降、RPと称する）は医療機関アプリ（バックエンド）にて提供されるため、本機能の対象外とする。

オン資NW接続端末またはインターネット接続端末を利用する医療機関職員が本システムにアクセスする際は、「FW_J_ONLINE_14 ユーザ認証・認可（PMH認証基盤）」を利用する。

自治体業務端末を利用する自治体職員、中央会・連合会業務端末を利用する中央会・連合会職員が本システムにアクセスする際は、「FW_J_ONLINE_07 IDPW認証・認可」を利用する。

![](images/FW_J_ONLINE_15/image1.png)

API認可構成図（医療機関アプリ）

#### 接種対象者の本人確認

「医療機関アプリ」と本システムの認証を行う前に、医療機関または集団接種会場等では、マイナンバーカードを用いた接種対象者の本人確認が行われる。

本人確認方法は、機関が持つ端末設備によって異なり、医療機関受付窓口にある「顔認証端末」を用いて認証する場合と、集団接種会場等「顔認証端末」がない場合に、タブレット上の「マイナ資格確認アプリ」を用いて認証する場合の２つがあり、本人確認結果は「PMH共通」システムに事前に登録される。

その後、医療機関アプリがバックエンドのアプリケーションを経由して、本システムにアクセスする際の認証・認可処理を実現するために、本機能を提供する。

![](images/FW_J_ONLINE_15/image2.emf)

ケース1：顔認証端末による接種対象者本人確認の場合

![](images/FW_J_ONLINE_15/image3.emf)

ケース2：マイナ資格確認アプリによる接種対象者本人確認の場合

なお、本人確認方法によって、医療機関アプリ側から送信される本システムへの認証時のリクエストデータに含まれる医療機関コードの値が異なる点、マイナ資格アプリの場合はオンライン資格確認等システムログインID、オンライン資格確認等システム端末固有IDが設定される点を考慮する必要がある。

以降に、本機能に関係する主要なデータ項目の用語について説明する。

#### 医療機関等コード

医療機関アプリからアクセス可能な医療機関等であることの確認に使用する。

顔認証端末を使用した受付時は、PMH認証基盤から取得した医療機関等コードを用いて本人確認情報を取得する。

マイナ資格確認アプリを使用した受付時は、「8888888888」固定のPMH用システムコードおよび医療機関等コードに紐づくオン資ログインID・オン資端末固有IDを用いて本人確認情報を取得する。

#### オンライン資格確認等システムログインID

オンライン資格確認等システムのログインID。マイナ資格確認アプリを使用した受付時のみ設定する。

予予・請求システムはオンライン資格確認等システムへのログインを行わないが、医療機関等コードとの紐づけテーブルに保管し、本人確認済み接種対象者一覧取得時に使用する。

#### オンライン資格確認等システム端末固有ID

オンライン資格確認等システムの端末固有ID。マイナ資格確認アプリを使用した受付時のみ設定する。

医療機関等コードとの紐づけテーブルに保管し、本人確認済み接種対象者一覧取得時に使用する。

#### ユーザの認証・認可

本システムでは、医療機関アプリ（バックエンド）からの要求に対して、アクセストークンによるAPI認可を実施する。

OIDCの仕様に基づく認証は、医療機関アプリ（バックエンド）とPMH認証基盤の間で実施されるため、本機能の対象外とする。

認証から認可までの流れは「FW_J_ONLINE_14 ユーザ認証・認可（PMH認証基盤）」の「1.1.1. ユーザの認証・認可」を参照すること。

### API一覧

API認可はソフトウェアフレームワークで透過的に実施するため、共通のオンライン処理エンドポイントは提供しない。医療機関アプリ（バックエンド）は、業務APIを呼び出す際にアクセストークンを設定することで、本機能を利用できる。

本機能が提供するWeb APIの一覧を以下に示す。

- Web API

| WebAPI名 | HTTPメソッド | リクエスト | レスポンス | 説明 |
| --- | --- | --- | --- | --- |
| 通常リクエスト | ※業務APで定義 | 認可ヘッダ<br>・アクセストークン<br>ボディ<br>※業務APで定義 | ステータスコード<br>・認証成否<br>ボディ<br>※業務APで定義 | アクセストークンを受け取り、有効期限内であれば、認証済みのユーザオブジェクト（医療機関等情報）を生成する。 |

なお、上記Web APIの処理呼び出し時に、ソフトウェアフレームワークはユーザ情報に直接アクセスせず、業務APから必要な情報を受け取る仕組みとする。そのため、ソフトウェアフレームワークはWeb APIからコールバックされるAPIを提供し、業務AP側で情報を取得する処理を実装する形態となる。

本機能が提供するプログラミングAPI（Javaコードから直接呼び出すAPI）の一覧を以下に示す。

- プログラミングAPI

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 認証済み判定 | YyskAuthenticationHolder.isAuthenticated() | 現在処理中のリクエストにおいて、ユーザが認証済みかどうか返却する。 |
| 認証済みユーザ情報取得 | YyskAuthenticationHolder.getUserDetails() | 認証済みのユーザオブジェクトを取得する。医療機関等のユーザ情報クラスは業務側で定義する。医療機関等の区別については、返却されるオブジェクトの型により判定すること。また、保持権限については、本メソッドで返却するユーザ情報オブジェクトより取得する。 |
| 認証済みOIDCユーザ情報取得 | YyskAuthenticationHolder.getOidcUser() | 認証済みのOIDCユーザオブジェクトを取得する。医療機関等のユーザ情報クラスは業務側で定義する。医療機関等の区別については、返却されるオブジェクトの型により判定すること。また、保持権限については、本メソッドで返却するユーザ情報オブジェクトより取得する。 |

### 実装が必要な業務コンポーネント

本機能を利用するにあたり、以下の業務コンポーネントについて別途実装が必要となる。ソフトウェアフレームワークからはそれらのインタフェースを提供するため、業務コンポーネントとして実装すること。

| コンポーネント名（論理） | コンポーネント名（物理）<br>（提供するインタフェースの物理名） | 説明 |
| --- | --- | --- |
| OIDCユーザ情報 | YyskOidcUser | API認可で利用するユーザ情報。インタフェースで定義する情報（例：OIDCユーザ、ユーザID、医療機関コード、権限リスト等）はソフトウェアフレームワーク機能上必要なため、業務コンポーネントにて返却するよう実装する。ソフトウェアフレームワークが提供するデフォルト実装クラスを継承することを推奨する。その他、業務処理上必要なユーザ情報は必要に応じて実装すること。 |
| OIDCユーザ情報管理 | YyskOidcUserService | ユーザID（username）・医療機関コード（medicalInstitutionCode）をキーに、ユーザ情報をDB等から取得し、生成して返却するコンポーネント。前述したユーザ情報を返却する。 |
| セキュリティ設定 | SecurityFilterChain | Spring Securityに対するセキュリティ設定を行う。API認可の有効化設定や、URLごとの認可設定を定義する。詳細は、後述の実装例を参照のこと。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| spring-boot-starter-security | Spring Framework、Spring Bootを利用したアプリケーションで認証・認可・セキュリティ対策機能を実現するためのフレームワークおよびライブラリ。 |
| spring-boot-starter-security-oauth2-resource-server | Spring Framework、Spring Bootを利用したアプリケーションでOAuth2リソースサーバ機能を使用するためのフレームワークおよびライブラリ。 |
| nimbus-jose-jwt | JWTの署名検証・クレーム解析に利用する。 |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

![](images/FW_J_ONLINE_15/image4.emf)

コンポーネント構成図

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| 初期設定 | 初期設定 | 初期設定 |
| jp.or.kkh.yysk.fw.web.auth.oidc | YyskOidcAuthResourceServerHttpConfigurer | API認可のRSを設定するHttpConfigurer。 |
| jp.or.kkh.yysk.fw.web.auth.oidc | YyskOidcAuthProperties | API認可の設定プロパティを保持するクラス。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.config | YyskOidcAuthConfig | API認可に必要な各種Beanを定義するConfiguration。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.config | YyskOidcAuthResourceServerConfig | API認可のRSに必要な各種Beanを定義するConfiguration。 |
| 通常リクエスト | 通常リクエスト | 通常リクエスト |
| org.springframework.security.oauth2.server.resource.web.authentication | BearerTokenAuthenticationFilter | Authorizationヘッダからアクセストークンを取得・検証し、JwtAuthenticationTokenを生成して、SecurityContextへ設定するフィルタ。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.filter | YyskOidcJwtAuthenticationConverter | アクセストークンとDBから取得したユーザ情報をYyskOidcUserにマージし、YyskOidcJwtAuthenticationTokenに変換にするコンバータ。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.filter | YyskOidcJwtAuthenticationToken | アクセストークンを変換した認証情報にYyskOidcUserを追加して保持する認証情報。認証済みユーザ情報取得は、この認証情報からYyskOidcUserを取得する。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.service | OidcClaimsResolver | OidcUserやJwtからOP由来の権限を解決する機能のインタフェース。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.service | KeycloakClaimsResolver | OidcClaimsResolverのKeycloak向け実装。レルムロール・クライアントロール・グループ・医療機関コードの変換に対応する。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.service | YyskOidcUser | API認可でのユーザ情報を定義するためのインタフェース。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.service | DefaultYyskOidcUser | YyskOidcUserのデフォルト実装。<br>OidcUserの保持、権限マージに対応。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.service | YyskOidcUserService | API認可でユーザ情報を管理する機能のインタフェース。 |
| org.springframework.security.web.access | ExceptionTranslationFilter | 認証エラーや認可エラーを捕捉し、エラーレスポンスを返却するフィルタ。 |
| org.springframework.security.web.access.intercept | AuthorizationFilter | SecurityContextのAuthenticationからアクセス権限を取得・判定し、リソースへのアクセスを制御するフィルタ。 |
| 共通機能 | 共通機能 | 共通機能 |
| jp.or.kkh.yysk.fw.web.auth.common | HttpStatusAccessDeniedHandler | 予予・請求システムで利用するアクセス拒否時の応答を返却するハンドラ。<br>※他の認証方式と共通 |
| jp.or.kkh.yysk.fw.web.auth.common | YyskAuthenticationHolder | 予予・請求システムにおける各種認証状態を取得する。<br>※他の認証方式と共通 |

### 実現方式

#### 全体概要

認証・認可フレームワークであるSpring SecurityのOAuth2 Resource Serverをベースとし、実現に必要なコンポーネントをカスタマイズ実装することで実現する。

医療機関アプリログイン後のAPI呼び出しにおける、各コンポーネントの関係とソフトウェアフレームワーク／業務コンポーネントの分担を以下に示す。

![](images/FW_J_ONLINE_15/image5.emf)

コンポーネントの役割分担

#### 認証（ログイン）

認証処理は医療機関アプリ（バックエンド）とPMH認証基盤の間で実施されるため、ソフトウェアフレームワーク機能は提供しない。

医療機関アプリ（バックエンド）がOIDCの仕様に基づく認証処理でPMH認証基盤より取得したアクセストークンを保持し、Web API呼び出しで利用する。

#### 認可

認可処理は、Spring Securityから提供される[AuthorityAuthorizationManager](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/authorization/AuthorityAuthorizationManager.html)を利用する。ユーザは、エンドポイントで要求される権限（ロール）のいずれかを保持しているかを確認し、保持していることが確認できれば認可を行う。

認証（ログイン）以降のWeb API呼び出しでは、医療機関アプリ（バックエンド）は認証ヘッダのBearerにアクセストークンを付与して送信する。

認証ヘッダのBearerトークンでのAPI呼び出し時は、YyskOidcJwtAuthenticationConverterでJwtAuthenticationTokenをYyskOidcJwtAuthenticationTokenに変換する。

そのため、認可の際はJWTクレームではなく、YyskOidcJwtAuthenticationTokenに保持されたOP権限とDB権限のマージ結果が使用されることになる。

本機能でのロールと権限の取り扱いは以下の通りとする。

- 原則として、権限ではなくロールを用いた認可を推奨する。\
  [9.3. 認可 — Macchinetta Server Framework (1.x) Development Guideline 1.11.0.RELEASE documentation](https://macchinetta.github.io/server-guideline/current/ja/Security/Authorization.html#built-incommon-expressions)

- ただし、利用する認可フレームワーク（Spring Security）の仕様上、ロール（Role）は、"ROLE_"プレフィックスを持つ権限（Authority）として扱われるため、権限（Authority）とロール（Role）の区別を行い、適宜読み替えを行うこと。\
  例：ロール「ADMIN」は、権限「**ROLE_**ADMIN」となる。

- 「[3.1.2ユーザ情報コンポーネントの実装](#_Ref237088696)」UserDetails#getAuthoritiesでは、Authority（権限）なので権限、つまりロールは"ROLE_"プレフィックスが付与されたAuthorityが返却される。一方で、「[4.1.1](#_Ref241853852)[必要なBeanの定義](#_Ref241853826)」で示すパスごとの認可設定時にhasRole()メソッドを用いる場合は、Role（ロール）なので、"ROLE_"プレフィックスは不要となる。\
  例：ロール「ADMIN」の場合、\
  UserDetails#getAuthoritiesでは、"ROLE_ADMIN"が返却され\
  認可設定時にhasRole()では、hasRole("ADMIN")となる。

#### 権限

本ソフトウェアフレームワークでは、OP権限をSpring SecurityのGrantedAuthorityに変換するためにOidcClaimsResolverインタフェースを提供し、製品ごとの変換処理を実装可能とする。デフォルト実装としてKeycloak向けのKeycloakClaimsResolverを提供するため、本機能を利用してレルムロール・クライアントロールをGrantedAuthorityに変換することができる。

KeycloakClaimsResolverの変換規則は「FW_J_ONLINE_14 ユーザ認証・認可（PMH認証基盤）」の「2.3.4. 権限」を参照すること。

#### ユーザ情報

本機能で取り扱うユーザ情報は、業務に強く依存するため業務コンポーネントとして実装する分担とする。具体的には、ユーザ情報を定義するYyskOidcUser（[UserDetails](https://spring.pleiades.io/spring-security/reference/7.0/api/java/org/springframework/security/core/userdetails/UserDetails.html)および[OidcUser](https://spring.pleiades.io/spring-security/reference/7.0/api/java/org/springframework/security/oauth2/core/oidc/user/OidcUser.html)インタフェースを親インタフェースとする）、そのユーザ情報をRDB等から取得する処理を実装するYyskOidcUserServiceを業務コンポーネントとして実装する必要がある。

YyskOidcUser、YyskOidcUserServiceの詳細は「FW_J_ONLINE_14 ユーザ認証・認可（PMH認証基盤）」の「2.3.6. ユーザ情報」を参照すること。

<span id="_Toc209108488" class="anchor"></span>

#### エラー応答

未認証リクエストおよび認可エラーリクエストのハンドリング、エラー応答についてはソフトウェアフレームワーク機能で行う。それぞれの場合におけるエラー応答および実装について、以下に示す。

| エラー種別 | エラー応答 | エラー応答 | 説明 | 実装 |
| --- | --- | --- | --- | --- |
| エラー種別 | HTTPステータスコード | レスポンスボディ | 説明 | 実装 |
| 認証エラー | 401 | － | 認証されていない状態でリソースにアクセスした場合。 | HttpStatusEntryPoint |
| 認可エラー | 403 | － | 認証情報は正しい、または既に認証済みであるが、認証済みユーザに必要な権限（ロール）がない場合。 | HttpStatusAccessDeniedHandler |

## 機能詳細

### API認可（PMH認証基盤）

API認可処理については、ソフトウェアフレームワークで透過的に実施する。そのため、業務コンポーネントとしては、ユーザ情報コンポーネント、ユーザ情報管理コンポーネントを実装し、API認可機能の有効化設定を実施すればよい。

#### API認可RS設定

YyskOidcAuthResourceServerHttpConfigurerを利用することで、業務アプリケーションに対してAPI認可のResource Server機能を設定することが可能である。

YyskOidcAuthResourceServerHttpConfigurerクラスが提供するメソッドの一覧、メソッドの詳細については「FW_J_ONLINE_14 ユーザ認証・認可（PMH認証基盤）」の「3.1.2. ユーザ認証・認可RS設定」を参照すること。

<span id="_Ref237088696" class="anchor"></span>

#### ユーザ情報コンポーネントの実装

ソフトウェアフレームワーク機能のAPI認可は、ユーザ情報コンポーネント、およびユーザ情報管理コンポーネントを利用してユーザ情報をDB等から取得し、OPから取得したユーザ情報とマージして、フレームワークに認証状態を設定する。しかし、ユーザ情報コンポーネント、およびユーザ情報管理コンポーネントは業務色が強いため、ソフトウェアフレームワークとして実装はせず、インタフェースおよびデフォルト実装のみを提供することとする。

業務コンポーネントとしてはソフトウェアフレームワークから提供するインタフェースおよびデフォルト実装を用いて、ユーザ情報コンポーネント、およびユーザ情報管理コンポーネントを実装すること。

ユーザ情報コンポーネントの実装のためのYyskOidcUserインタフェースについては「FW_J_ONLINE_14 ユーザ認証・認可（PMH認証基盤）」の「3.1.3. ユーザ情報コンポーネントの実装」を参照すること。

なお、API認可ではスイッチユーザ機能を使用しないため、スイッチユーザIDの取得（getSwitchableUsernames）は実装不要となる。

#### ユーザ情報管理コンポーネントの実装

API認可ではフレームワークに認証状態を設定する際にユーザ情報が必要となる。

ユーザ情報管理コンポーネントの実装のためのYyskOidcUserServiceインタフェースについては「FW_J_ONLINE_14 ユーザ認証・認可（PMH認証基盤）」の「3.1.4. ユーザ情報管理コンポーネントの実装」を参照すること。

なお、API認可ではユーザ情報の取得（loadUserByUsername）のみ利用するため、初回認証時のユーザ情報の更新（updateUser）は実装不要となる。

予予のクライアントAPからの呼び出しと医療機関アプリ（バックエンド）からの呼び出しとは、処理を分岐させられるように実装クラスを分けるなど検討すること。ユーザ情報の更新が不要であれば、updateUserは空（no-op）実装としてよい。

#### 通常リクエスト

アクセストークン認証はソフトウェアフレームワークで透過的に実施するため、認可ヘッダにアクセストークンを設定した状態で、医療機関アプリ（バックエンド）から、業務コンポーネントが提供するAPIを呼び出せばよい。認可ヘッダ以外のインタフェース仕様は、業務コンポーネントで定義すること。

通常リクエストの仕様を以下に示す。

| リクエスト情報 | リクエスト情報 | リクエスト情報 | 値 |
| --- | --- | --- | --- |
| パス | パス | パス | ※業務APにて定義すること。 |
| HTTPメソッド | HTTPメソッド | HTTPメソッド | ※業務APにて定義すること。 |
| HTTPヘッダ | HTTPヘッダ | HTTPヘッダ |  |
|  | Content-Type | Content-Type | ※業務APにて定義すること。 |
|  | Authorization | Authorization |  |
|  |  | Scheme | Bearer |
|  |  | Token | アクセストークン |
| リクエストボディ | リクエストボディ | リクエストボディ | ※業務APにて定義すること。 |

| レスポンス情報 | レスポンス情報 | 値 |
| --- | --- | --- |
| HTTPステータスコード | HTTPステータスコード | 200 OK<br>※業務エラー時は、業務APにて定義すること。 |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Content-Type | ※業務APにて定義すること。 |
| レスポンスボディ | レスポンスボディ | ※業務APにて定義すること。 |

エラー応答については、「[2.3.6](#_Toc209108488) [エラー応答](#_Toc209108488)」を参照のこと。

### 認証情報取得

認証情報取得機能では、認証済みかどうかの判定や、認証済みの組織オブジェクトを取得することが可能である。本機能が提供するAPIの仕様を以下に示す。

#### YyskAuthenticationHolderクラス

YyskAuthenticationHolderを利用することで、認証済みかどうかの判定や、認証済みの組織オブジェクトを取得することが可能である。

YyskAuthenticationHolderクラスが提供するメソッドの一覧、メソッドの詳細については「FW_J_ONLINE_14 ユーザ認証・認可（PMH認証基盤）」の「3.4.1. YyskAuthenticationHolderクラス」を参照すること。

### プロパティ／環境変数

本機能で利用可能なプロパティの一覧を以下に示す。

#### API認可（PMH認証基盤）関連

| プロパティ名称 | プロパティ名称 | プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| yysk.auth.oidc | yysk.auth.oidc | yysk.auth.oidc | - | - |  |  |
|  | enabled | enabled | - | API認可機能有効化フラグ | false | 同一AP資材で、環境変数によってAPI認可を有効に切り替えたい場合に使用する。 |
|  | resourceserver | resourceserver |  | RS機能有効化フラグ | false | 同一AP資材で、環境変数によってRS機能を有効に切り替えたい場合に使用する。 |
|  | claim | claim |  | クレーム設定 |  |  |
|  |  | business-user-id | - | 業務ユーザID | username | 業務ユーザIDのクレーム名を設定する。 |
|  |  | medical-institution-code | - | 医療機関コード | medicalInstitutionCode | 医療機関コードのクレーム名を設定する。 |
|  |  | realm-roles | - | レルムロール | realm_access.roles | レルムロールのクレーム名を設定する。 |
|  |  | client-roles | - | クライアントロール | resource_access.vaccination.roles<br>※vaccinationはクライアントID | クライアントロールのクレーム名を設定する。 |
|  |  | groups | - | グループ | group<br>※リストだが単数形なので注意 | グループのクレーム名を設定する。 |

<span id="_Ref238540654" class="anchor"></span>

#### Spring Security OAuth2関連

Spring Security OAuth2関連の設定はSpring Securityが提供する設定に基づく。ここでは、代表的な設定を以下に示す。

設定方法の詳細は、[OAuth2 :: Spring Security - リファレンス](https://spring.pleiades.io/spring-security/reference/servlet/oauth2/)を参照のこと。

| プロパティ名称 | プロパティ名称 | プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| spring.security.oauth2 | spring.security.oauth2 | spring.security.oauth2 | - | - |  |  |
|  | resourceserver.jwt | resourceserver.jwt | - |  |  |  |
|  |  | issuer-uri | ○ | リソースサーバの JWT検証用issuer URI |  | OPのissuer URIを設定する。クライアントと同じ値を設定すること。 |

## 利用例

本機能の利用例を以下に示す。

### API認可の設定

#### 必要なBeanの定義

```
import jp.or.kkh.yysk.fw.web.auth.common.HttpStatusAccessDeniedHandler;
import jp.or.kkh.yysk.fw.web.auth.oidc.YyskOidcAuthResourceServerHttpConfigurer;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpStatus;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.CsrfConfigurer;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.HttpStatusEntryPoint;
import org.springframework.security.web.authentication.session.NullAuthenticatedSessionStrategy;
import org.springframework.security.web.csrf.CookieCsrfTokenRepository;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

@Configuration
public class SecurityConfig {

    @Value("${yysk.demo.frontend-origin:http://localhost:5173}")
    private String frontendOrigin;

    @Bean
    SecurityFilterChain oidcResourceServerChain(HttpSecurity http) {  // (1)
        http
            .securityMatcher("/vac-tab/vaccination/api/v2/**")
            // Spring SecurityのCSRF対策（CSRFトークンチェック）は無効化
            .csrf(CsrfConfigurer::disable)                  // (2)
            // 意図せずにセッションが作成されるのを防ぐため、リクエストキャッシュは無効化
            .requestCache(RequestCacheConfigurer::disable)
            // API認可（Resource Server）の設定
            .with(YyskOidcAuthResourceServerHttpConfigurer.get(), Customizer.withDefaults())    // (3)
            // 認可ルールの設定
            .authorizeHttpRequests(auth -> auth     // (4)
                // (5) VACCINATIONのみ可
                .requestMatchers("/vac-tab/vaccination/api/v2/a0101/**").hasRole("VACCINATION")
                // その他のエンドポイントは認証が必要
                .anyRequest().authenticated());

        return http.build();    // (6)
    }
}
```

1)  アプリケーションのConfigクラスで、SecurityFilterChainのBean定義を行うメソッドを定義する。

2)  CSRF対策やリクエストキャッシュの設定など、API認可に必要な設定を行う。

3)  Resource Server機能を利用するため、HttpSecurityのwithメソッドを用いて、API認可（Resource Server）の有効化設定を行う。

4)  各エンドポイントに対する認可設定を行う。\
    認可が必要なエンドポイントの設定は、Spring Securityに対して直接設定を行う。具体的な設定方法や設定例は、Spring Securityの公式ドキュメントを参照のこと。[Spring Security -Authorize HttpServletRequests](https://docs.spring.io/spring-security/reference/servlet/authorization/authorize-http-requests.html)

また、TERASOLUNA Server Frameworkからもドキュメントが提供されているため、必要に応じて*、*以下の開発ガイドラインを参照すると良い。

[9.3. 認可 — TERASOLUNA Server Framework for Java (5.x) Development Guideline 5.9.0.RELEASE documentation](https://terasolunaorg.github.io/guideline/current/ja/Security/Authorization.html#web)

5)  ロールの指定には、hasRole(ロール名)のメソッドを利用すること。hasRoleメソッドでは**UserDetailsのgetAuthoritiesで返却する全てのGrantedAuthorityに"ROLE_"のプレフィックスを付与しないと動作しない。**（hasRole("権限名")＝hasAuthority(ROLE_権限名)となる。）

6)  http.build()メソッドを呼び出して、SecurityFilterChainを返却する。

#### ユーザ情報コンポーネントの実装

```
import jp.or.kkh.yysk.fw.web.auth.oidc.service.DefaultYyskOidcUser;
import lombok.EqualsAndHashCode;
import lombok.Getter;
import lombok.experimental.SuperBuilder;

@Getter         // (1)
@SuperBuilder   // (2)
@EqualsAndHashCode(callSuper = true)
public class MedicalInstituteOidcUser extends DefaultYyskOidcUser {     // (3)

    // 保持権限などはDefaultYyskOidcUserで定義済みのため、ここでは追加・変更項目のみ定義する。

    private String userId;

    private Collection<String> switchableUserIds;

    @JsonIgnore
    @Override
    public @NonNull String getUsername() {      // (4)
        return userId;
    }

    // 本機能はスイッチユーザ機能を使用しないが、ユーザ認証・認可と共用するため実装する。
    @JsonIgnore
    @Override
    public @NonNull Collection<String> getSwitchableUsernames() {
        return switchableUserIds;
    }
}
```

1)  lombokの@Getterアノテーションをクラスに付与することで、(get/is)フィールド名のメソッド名のゲッターを生成する。

2)  lombokの@SuperBuilderアノテーションをクラスに付与することで、親クラスであるDefaultYyskOidcUserを含めたビルダパターンを実装する。

3)  YyskOidcUserを実装するため、DefaultYyskOidcUserを継承する。\
    DefaultYyskOidcUserを継承することで、OPから取得したユーザ情報を保持し、OPとDBのユーザ権限をマージすることができる。

4)  ユーザ情報クラスのフィールド名と、YyskOidcUserで定義されたインタフェースメソッド名が異なる場合、個別にオーバライドすることで対応する値を返却する処理を実装する。その際、APIレスポンスのプロパティが重複しないように、@JsonIgnoreアノテーションを付与して除外できる。

#### ユーザ情報管理コンポーネントの実装

```
import java.util.Collection;
import jp.or.kkh.yysk.fw.web.auth.oidc.service.YyskOidcUser;
import jp.or.kkh.yysk.fw.web.auth.oidc.service.YyskOidcUserService;
import lombok.RequiredArgsConstructor;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.security.core.authority.AuthorityUtils;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.oauth2.core.oidc.user.OidcUser;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@ConditionalOnProperty(prefix = "yysk.auth.oidc", name = "enabled", havingValue = "true")   // (1)
@Service        // (2)
@RequiredArgsConstructor
public class JdbcYyskOidcUserService implements YyskOidcUserService {   // (3)

    /**
     * 医療機関等エンティティのリポジトリ
     */
    private final MedInstRepository medInstRepository;

    @Override   // (4)
    @Transactional(readOnly = true)
    public YyskOidcUser loadUserByUsername(String username, String medicalInstitutionCode)
        throws UsernameNotFoundException {

        // 対応する医療機関等を取得する
        MedInst medInst = medInstRepository.findById(username, medicalInstitutionCode);

        // 対応する医療機関等が見つからなかった場合、UsernameNotFoundExceptionをスローする。
        if (medInst == null) {
            throw new UsernameNotFoundException("User not found");  // (5)
        }

        // DB等から取得した権限リストを、Spring SecurityのGrantedAuthorityに変換する。
        Collection<GrantedAuthority> authorities = AuthorityUtils
            .createAuthorityList(medInst.getAuthorities());         // (6)

        // YyskOidcUserを実装したユーザ情報を返却する。
        return MedicalInstituteOidcUser.builder()                   // (7)
            .userId(username)
            .authorities(authorities)
            .build();
    }

    @Override   // (8)
    public void updateUser(String username, String medicalInstitutionCode,
        Collection<GrantedAuthority> oidcAuthorities, OidcUser oidcUser) {
        // no-op
    }
}
```

1)  API認可が有効な場合にのみBean定義されるように、@ConditionalOnPropertyアノテーションを設定する。

2)  @Serviceアノテーションを付与し、Bean定義されるように設定する。

3)  YyskOidcUserServiceをimplementsする。

4)  YyskOidcUserService#loadUserByUsernameメソッドをオーバライドして、実装する。

5)  引数のユーザ名（ID）に合致するユーザが見つからなかった場合は、nullを返却するのではなく、UsernamePasswordNotFoundExceptionをスローする。

6)  Authority（権限）を設定する。Authority（権限）であるため、この際には**"ROLE_"プレフィックスが必要**となる。

7)  引数のユーザ名（ID）に合致するユーザが見つかった場合は、YyskOidcUserを実装したユーザオブジェクトを生成して返却する。

8)  YyskOidcUserService#updateUserメソッドをオーバライドして、実装する。\
    API認可ではユーザ情報の更新を行わないため、空（no-op）実装でよい。

#### API認可機能有効化フラグの設定

以下の値をAP実行環境の環境変数として設定し、API認可機能を有効化する。

```
YYSK_AUTH_OIDC_ENABLED=true
YYSK_AUTH_OIDC_RESOURCESERVER=true
```

### 認可

本機能はWebAPI呼び出しのため、利用例としてはHTTP電文を示す。ここに示すような電文をクライアントで生成し、WebAPIを呼び出すこと。

■リクエスト電文

```
GET /vac/vaccination/api/v2/oidc/message HTTP/1.1
Host: localhost:8080
User-Agent: Mozilla/5.0
Accept: */*
Authorization: Bearer <access-token>
```

■レスポンス電文

```
HTTP/1.1 200 OK
X-Content-Type-Options: nosniff
X-XSS-Protection: 0
Cache-Control: no-cache, no-store, max-age=0, must-revalidate
Pragma: no-cache
Expires: 0
Content-Type: application/json
Transfer-Encoding: chunked

{"message":"Hello mediuser0000001 (mediuser0000001) of 1310100001 [/1310100001]"}
```

### 認証情報取得

```
import jp.or.kkh.yysk.fw.common.exception.SystemException;
import jp.or.kkh.yysk.fw.web.auth.common.YyskAuthenticationHolder;
import jp.or.kkh.yysk.fw.web.auth.oidc.service.YyskOidcUser;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/vac/vaccination/api/v2/oidc")
public class SampleRestController {

    @GetMapping("/message")
    public SampleResponse message() {
        YyskOidcUser oidcUser = YyskAuthenticationHolder.getOidcUser();             // (1)
        if (!(oidcUser instanceof MedicalInstituteOidcUser medInstOidcUser)) {      // (2)
            throw new SystemException("認証エラー");
        }

        String username = medInstOidcUser.getUsername();                            // (3)
        String oidcName = medInstOidcUser.getName();
        String medicalInstitutionCode = medInstOidcUser.getMedicalInstitutionCode();
        List<String> groups = List.copyOf(medInstOidcUser.getGroups());

        OidcResponse response = new OidcResponse();
        response.setMessage(
            "Hello " + username + " (" + oidcName + ")"
                + " of " + medicalInstitutionCode
                + " [" + groups.getLast() + "]");                                   // (4)
        return response;
    }
}
```

2)  YyskAuthenticationHolder#getOidcUserメソッドを利用して、YyskOidcUserオブジェクトを取得する。

3)  YyskOidcUserを期待する具体的な型に変換する。\
    この例では、MedicalInstituteOidcUserのみを期待しており、そうでない場合はシステム例外をスローする処理としている。

4)  変換したYyskOidcUserから、ユーザ名（ID）などの必要な情報を取得する。

5)  この例では、単に取得したユーザ名（ID）・医療機関コード・グループをレスポンスとして返却しているが、ビジネスロジック中で認証済みのユーザやユーザが所属する医療機関・グループのDBテーブルのレコードのみアクセスするといった検索条件にも利用できる。

## その他

### システム基盤とのインタフェース

#### 認証機能有効化設定

予予オンラインAPは、複数のアクターに対して個別にコンテナを起動してサービス提供を行うが、アクターごとに認証方式が異なるため、予予オンラインAPであってもコンテナごとに認証機能の有効/無効を切り替えられるようにする必要がある。

そのため、API認可機能は、環境変数（アプリケーションプロパティ）で、認証機能の有効/無効の切り替えができるよう機能を提供する。これにより、同一AP資材（JAR、コンテナイメージ）を利用していても、環境変数によってAPI認可機能の有効/無効の切り替えが可能になる。

環境変数によってAPI機能の有効/無効を切り替えるには、以下の通り設定する。この環境変数を設定した状態でアプリケーションを起動すれば、API機能は有効となる。

| キー                          | 値   |
| --- | --- |
| YYSK_AUTH_OIDC_ENABLED        | true |
| YYSK_AUTH_OIDC_RESOURCESERVER | true |

#### OPの接続情報

本システムでは、OIDCに準拠したOPとしてPMH認証基盤を利用する。

「[3.5.2](#_Ref238540654)[Spring Security OAuth2関連](#_Ref238540654)」のOPの接続情報のプロパティについて、Systems Managers Parameter Store(SSMパラメータストア)の通常のStringを使って、プロパティを外部管理し、APへ受け渡す必要がある。

SSMパラメータストアからAPへの読み込みは「FW_J_COMMON_08_プロパティ管理」機能の「[Spring Cloud for AWSのParameter Store統合機能](https://docs.awspring.io/spring-cloud-aws/docs/3.3.0/reference/html/index.html#spring-cloud-aws-parameter-store)」により実施する。

| 論理名 | SSMパラメータストアのパラメータ名 | データ型 |
| --- | --- | --- |
| リソースサーバのJWT検証用URI | /(ベースパス)/spring.security.oauth2.resrouceserver.jwt.issuer-uri | String |

### 利用するDBテーブル

なし。

業務APで実装するユーザ情報取得・更新機能では、アカウントマスタ等の各テーブルにアクセスする。

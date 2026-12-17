# ソフトウェアフレームワーク機能設計書（FW_J_ONLINE_14：ユーザ認証・認可（PMH認証基盤））

## 機能概要

### 概要

オン資NW接続端末またはインターネット接続端末を利用する医療機関職員が本システムにアクセスする際の認証・認可機能を提供する。

認証・認可機能はOpenID Connect（以降、OIDC）に準拠し、PMH認証基盤をOpenID Provider（以降、OPと称する）とした、Relying Party（以降、RPと称する）およびResource Server（以降、RSと称する）をソフトウェアフレームワークとして提供する。

また、PMH認証基盤が提供するSSO（Single Sign-On）およびSLO（Single Logout）にも対応する。利用者は、一度の認証でPMH認証基盤と連携する複数のシステムを利用でき、本システムまたはPMH認証基盤からのログアウト時には、関連するセッションを適切に終了させることができる。

医療機関アプリを利用する医療機関または集団接種会場等（以降、医療機関等と称する）が本システムにアクセスする際は、「FW_J_ONLINE_15 API認可（PMH認証基盤）」を利用する。

自治体業務端末を利用する自治体職員、中央会・連合会業務端末を利用する中央会・連合会職員が本システムにアクセスする際は、「FW_J_ONLINE_07 IDPW認証・認可」を利用する。

![](images/FW_J_ONLINE_14/image1.png)

ユーザ認証・認可構成図（オン資NW接続端末・インターネット接続端末）

#### ユーザの認証・認可

本システムでは、ユーザ認証にコンフィデンシャルクライアントによるOIDCの認可コードフローを採用する。

クライアントが扱うクライアントシークレットの値をクライアントAP（SPAで実装）の資材に含めたり、各種トークンをクライアントAPに直接渡してWebストレージ等に保持したりすると、ブラウザから機密情報が漏洩するリスクがあるため、サーバAPにRPの役割を持たせる方針とする。クライアントAPは、ブラウザ上に各種トークンを保持せず、サーバAPが発行するセッションIDのCookieによって、ログイン状態を維持する。

SPAの場合、フロントエンド用APサーバ（BFF: Backend For Frontend）をRP、バックエンド用APサーバをRSとするシステム構成が一般的である。しかし本システムでは、業務特性上RSがRPに対して複数のバックエンドAPIの認可制御を区別する必要がないこと、および既存のAPやシステム基盤への影響を最小化することから、バックエンドAPにRPとRSの両方を持たせる構成とする。

認証から認可までの流れを以下に示す。

![](images/FW_J_ONLINE_14/image2.emf)

予予・請求および医療機関アプリの認証・認可フロー

#### OpenID Provider（OP）

本システムはPMH認証基盤をOpenID Provider（以降、OPと称する）とする。

PMH認証基盤では、グループ・ユーザ・ロールを管理し、医療機関・非保険医療機関のユーザに本システムへのアクセス権限をロールとして付与する。

PMH認証基盤で管理するグループ・ユーザ・ロールを以下に示す。

| 管理対象 | 説明 |
| --- | --- |
| グループ | 医療機関コード／非保険医療機関コード／代理登録コードごとにグループを作成する。ユーザは必ずグループに所属する。ユーザが所属できるグループは１つのみである。ユーザが操作できる情報は、同じグループ内の情報のみである。<br>グループに割り当てたロールは、所属するメンバー全員に適用される。<br>IDトークン・アクセストークンのgroupクレームに含まれる。 |
| ユーザ | 認証を行うユーザごとに作成する。ロールを個別に割り当て可能。<br>PMHユーザは、必ず一つだけのグループに所属する。<br>IDトークン・アクセストークンのusernameクレームに含まれる。<br>IDトークンには識別子（subクレーム）とユーザ名（usernameクレーム）が含まれるが、本システムではログインIDとして使用されるusernameをユーザIDとして紐づける。<br>なお、subは変更不可だがusernameは変更可能であるため、変更時は紐づけ対象のユーザIDも連動して変更する必要がある。 |
| 医療機関コード | ユーザが所属する医療機関コード。<br>IDトークン・アクセストークンのmedicalInstitutionCodeに含まれる。 |
| ロール | ユーザやグループに付与する権限を定義する。<br>レルム全体で使用できるロールと、特定クライアントでのみ使用できるロールの二種類が存在する。 |
| レルムロール | レルム全体で使用できるロール。<br>本システムの利用権限、医師の権限を定義する。<br>アクセストークンのrealm_access.rolesクレームに含まれる。 |
| クライアントロール | 特定クライアントでのみ使用できるロール。<br>PMHポータルの管理権限などが定義されるが、本システム独自の権限は現時点では定義されない。（※将来必要となった場合には定義できる。）<br>アクセストークンのresource_access.&lt;クライアントID&gt;.rolesクレームに含まれる。 |

代理登録機関の代理権限など、本システムでのみ利用する権限については、PMH認証基盤では管理されないためDB管理とする。そのため、本システムの認可に使用する権限については、OPでグループ・ユーザに付与された権限（以降、OP権限と称する）とDBから取得した権限（以降、DB権限と称する）の両方を参照する必要がある。

OP権限については、IDトークン・アクセストークンのクレームに含まれるため、本システムでDB権限とマージできるよう変換して利用する。変換処理の詳細は、「[2.3.4](#権限)[権限](#権限)」を参照すること。

#### Relying Party（RP）

本システムのバックエンドRPは以下機能を提供し、ユーザ認証セッションのライフサイクル全体（ログイン〜ログアウト）を担う。

| 機能 | 説明 |
| --- | --- |
| ①認証（ログイン）開始 | クライアントAPからの認証開始リクエストを受け付け、認可リクエストを保存してOPの認可エンドポイントへリダイレクトする。 |
| ②認証（ログイン） | OPから認可コードを受け取り、IDトークン・アクセストークン・リフレッシュトークンを取得する。取得したIDトークンのJWT検証を行い、UserInfoエンドポイントを呼び出してユーザ情報を取得する。取得した情報よりDBセッションを作成し、セッションCookieを発行する。IDトークン・アクセストークン・リフレッシュトークンはDBセッションに紐づけて保存し、クライアントAPにはセッションCookieのみ渡す。 |
| ③セッション復元 | セッションCookieからセッションを復元し、ユーザ情報や各種トークンを取得して、ユーザの認証情報を保持する。 |
| ⑦ログアウト | ③で復元したセッションを基にDBセッションを無効化し、IDトークン・アクセストークン・リフレッシュトークンを削除する。セッションCookieを破棄し、OPのエンドセッションエンドポイントへリダイレクトする。 |
| ⑧バックチャネル<br>ログアウト | OPからログアウトトークンを受け取り、ログアウトトークンのJWT検証を行い、DBセッションを無効化し、IDトークン・アクセストークン・リフレッシュトークンを削除する。 |

#### Resource Server（RS）

本システムのバックエンドRSは以下機能を提供し、業務APIリクエストのアクセストークン検討と認可を担う。

| 機能 | 説明 |
| --- | --- |
| ④API呼び出し<br>（セッション） | ③で復元したセッションからアクセストークンを取得し、有効期限切れの場合はリフレッシュトークンを用いてOPのトークンエンドポイントを呼び出し、アクセストークンを再取得する。取得したアクセストークンのJWT検証を行い、OP権限とDB権限をマージして、ユーザの認証情報を保持する。 |
| ⑤API呼び出し<br>（Bearerトークン） | 認証ヘッダのBearerからアクセストークンを取得し、アクセストークンのJWT検証を行い、OP権限とDB権限をマージして、ユーザの認証情報を保持する。 |
| ⑥認可 | ④または⑤で設定された認証情報を用いてアクセス権限を確認し、許可されたリクエストを業務APIに委譲する。 |

#### トークン

本システムのOIDC認可コードフローで使用するトークンの種類・用途を以下に示す。

| トークン | 説明 |
| --- | --- |
| IDトークン | ユーザ認証の結果を証明するJWTトークン。ユーザの識別子（sub）・発行者（iss）・有効期限等のクレームを含む。バックエンドでユーザ認証の検証に使用し、DBに保存する。クライアントAPには渡さない。 |
| アクセストークン | 保護されたリソース（業務API等）へのアクセス権限を表すJWTトークン。有効期限は短く設定（1時間など）する。<br>クライアントAPからのログイン時にバックエンドがDBに保存し、以降のリクエスト処理時に有効期限を検証し、必要に応じてリフレッシュして認証情報に設定する。<br>外部クライアントからのリクエストでは、AuthorizationヘッダのBearerトークンとして直接送信され、バックエンドがJWT署名検証・クレーム検証を行い、認証情報に設定する。 |
| リフレッシュトークン | アクセストークンの有効期限切れ時に、ユーザ再認証なしで新しいアクセストークンを取得するためのJWTトークン。有効期限はアクセストークンより長く設定（1日＝24時間など）する。<br>クライアントAPからのログイン時にバックエンドがDBに保存し、必要に応じてOPのトークンエンドポイントへのリフレッシュリクエストに使用する。 |

#### セッション

本システムでは、HTTPセッションを使用せず、セッションIDとセッション状態をDBで管理する設計を採用している。ログイン成功後はセッションIDを生成してDBに保存し、セッションCookieを発行する。以降のリクエストではCookieからセッションIDを取得し、DBからセッションの認証情報を復元する。

本システムのセッション管理では、ユーザ操作に応じてセッションの有効期限を自動延長するスライディングセッション方式を採用している。アクセスのたびに有効期限が延長されるため、再ログインの頻度を低減できる。一定時間アクセスがない場合はタイムアウトするため、再ログインが必要となる。

### API一覧

ログイン等の認証に関する共通のオンライン処理のエンドポイントとしてWebAPIの提供を行う。業務APは、これをクライアントAPから呼び出すことで各処理を実施することができる。また、OPから呼び出されるコールバック用のWebAPIも提供する。

Web APIの一覧を以下に示す。

- クライアントAP向けWeb API

| WebAPI名 | HTTPメソッド | リクエスト | レスポンス | 説明 |
| --- | --- | --- | --- | --- |
| ログイン開始 | GET | - | ステータスコード<br>・302 Found<br>ヘッダ<br>・Location（OPの認可エンドポイントURL） | 認可リクエストを生成し、認可コードフローを開始する。 |
| ユーザ情報取得 | GET | ヘッダ<br>・セッション（Cookie） | ステータスコード<br>・処理結果<br>ボディ<br>・ユーザ情報 | セッションに保持された認証済みユーザ情報を取得する。 |
| ログアウト | GET | ヘッダ<br>・セッション（Cookie）<br>ボディ<br>・なし | ステータスコード<br>・302 Found<br>ヘッダ<br>・Location（ログアウト後のリダイレクトURL） | セッションIDを無効化しログアウト処理を行う。 |
| スイッチユーザ開始 | POST | ボディ<br>・スイッチ先ユーザID | ステータスコード<br>・処理結果<br>ボディ<br>・スイッチ後のユーザ情報 | 既にログイン済みユーザに紐づけられたスイッチ可能ユーザが存在する場合、ログイン中にそのユーザにスイッチする。スイッチユーザ状態からさらにスイッチユーザを行う等、多重にスイッチユーザを行うことはできない。 |
| スイッチユーザ終了 | POST | ボディ<br>・なし | ステータスコード<br>・処理結果 | 既にスイッチ済みのユーザを解除し、元のログインユーザに戻す。 |

- OP向けWeb API

| WebAPI名 | HTTPメソッド | リクエスト | レスポンス | 説明 |
| --- | --- | --- | --- | --- |
| ログイン（コールバック） | GET | パラメータ<br>・state<br>・session_state(セッション状態)・iss(IDトークン発行者)・code(認可コード) | ステータスコード<br>・302 Found<br>ヘッダ<br>・Location（認証成功または失敗時の業務画面の遷移先URL）<br>・セッション（Set-Cookie） | OPでの認証成功後、本システムにリダイレクトされる際、呼び出される。<br>受け取った認可コードをもとにOPからトークンを取得し、ユーザ情報を取得してセッションを作成する。 |
| バックチャネルログアウト | POST | ボディ<br>・ログアウトトークン | ステータスコード<br>・処理結果<br>ボディ<br>・なし | OPからのログアウトリクエストを受け取り、セッションIDを無効化しログアウト処理を行う。 |

本機能が提供するプログラミングAPI（Javaコードから直接呼び出すAPI）の一覧を以下に示す。

- プログラミングAPI

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 認証済み判定 | YyskAuthenticationHolder.isAuthenticated() | 現在処理中のリクエストにおいて、ユーザが認証済みかどうか返却する。 |
| 認証済みユーザ情報取得 | YyskAuthenticationHolder.getUserDetails() | 認証済みのユーザオブジェクトを取得する。医療機関等のユーザ情報クラスは業務側で定義する。医療機関等の区別については、返却されるオブジェクトの型により判定すること。また、保持権限については、本メソッドで返却するユーザ情報オブジェクトより取得する。 |
| 認証済みOIDCユーザ情報取得 | YyskAuthenticationHolder.getOidcUser() | 認証済みのOIDCユーザオブジェクトを取得する。医療機関等のユーザ情報クラスは業務側で定義する。医療機関等の区別については、返却されるオブジェクトの型により判定すること。また、保持権限については、本メソッドで返却するユーザ情報オブジェクトより取得する。 |

### 実装が必要な業務コンポーネント

本機能を利用するにあたり、以下の業務コンポーネントについて別途実装が必要となる。ソフトウェアフレームワークからはそれらのインタフェースを提供するため、業務コンポーネントとして実装すること。詳細は、「[2.3](#実現方式)[実現方式](#実現方式)」「[4](#_Toc186114570)[利用例](#_Toc186114570)」を参照のこと。

| コンポーネント名（論理） | コンポーネント名（物理）<br>（提供するインタフェースの物理名） | 説明 |
| --- | --- | --- |
| OIDCユーザ情報 | YyskOidcUser | ユーザ認証で利用するユーザ情報。インタフェースで定義する情報（例：OIDCユーザ、ユーザID、医療機関コード、権限リスト等）はソフトウェアフレームワーク機能上必要なため、業務コンポーネントにて返却するよう実装する。ソフトウェアフレームワークが提供するデフォルト実装クラスを継承することを推奨する。その他、業務処理上必要なユーザ情報は必要に応じて実装すること。 |
| OIDCユーザ情報管理 | YyskOidcUserService | ユーザID（username）・医療機関コード（medicalInstitutionCode）をキーに、ユーザ情報をDB等から取得し、生成して返却するコンポーネント。前述したユーザ情報を返却する。<br>また、初回ログイン時のユーザ情報登録、ユーザ情報変更時のユーザ情報更新のために、ユーザID（username）・医療機関コード（medicalInstitutionCode）、OPユーザ情報を基に、DB等のユーザ情報を更新する。 |
| 認証成功時処理 | ApplicationListener&lt;InteractiveAuthenticationSuccessEvent&gt; | ユーザ認証に成功した際の処理を定義する。認証成功履歴の登録などを想定している。実装は任意であり、実装しなくてもユーザ認証は動作する。 |
| 認証失敗時処理 | ApplicationListener&lt;AbstractAuthenticationFailureEvent&gt; | ユーザ認証に失敗した際の処理を定義する。認証失敗履歴の登録などを想定している。実装は任意であり、実装しなくてもユーザ認証は動作する。 |
| セキュリティ設定 | SecurityFilterChain | Spring Securityに対するセキュリティ設定を行う。ユーザ認証・認可の有効化設定や、URLごとの認可設定を定義する。詳細は、後述の実装例を参照のこと。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| spring-boot-starter-security | Spring Framework、Spring Bootを利用したアプリケーションで認証・認可・セキュリティ対策機能を実現するためのフレームワークおよびライブラリ。 |
| spring-boot-starter-security-oauth2-client | Spring Framework、Spring Bootを利用したアプリケーションでOAuth2/OpenID Connectクライアント機能を使用するためのフレームワークおよびライブラリ。 |
| spring-boot-starter-security-oauth2-resource-server | Spring Framework、Spring Bootを利用したアプリケーションでOAuth2リソースサーバ機能を使用するためのフレームワークおよびライブラリ。 |
| java.security.SecureRandom | セキュアな乱数（ランダム値）を生成する。セッションIDの生成に用いる。 |
| commons-codec | 生成した乱数を文字列にエンコードする際に利用する。 |
| nimbus-jose-jwt | JWTの署名検証・クレーム解析に利用する。 |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

![](images/FW_J_ONLINE_14/image3.emf)

コンポーネント構成図

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| 初期設定 | 初期設定 | 初期設定 |
| jp.or.kkh.yysk.fw.web.auth.oidc | YyskOidcAuthRelyingPartyHttpConfigurer | ユーザ認証・認可のRPを設定するHttpConfigurer。 |
| jp.or.kkh.yysk.fw.web.auth.oidc | YyskOidcAuthResourceServerHttpConfigurer | ユーザ認証・認可のRSを設定するHttpConfigurer。 |
| jp.or.kkh.yysk.fw.web.auth.oidc | YyskOidcAuthProperties | ユーザ認証・認可の設定プロパティを保持するクラス。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.config | YyskOidcAuthConfig | ユーザ認証・認可に必要な各種Beanを定義するConfiguration。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.config | YyskOidcAuthRelyingPartyConfig | ユーザ認証・認可のRPに必要な各種Beanを定義するConfiguration。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.config | YyskOidcAuthResourceServerConfig | ユーザ認証・認可のRSに必要な各種Beanを定義するConfiguration。 |
| ログイン開始 | ログイン開始 | ログイン開始 |
| org.springframework.security.oauth2.client.web | OAuth2AuthorizationRequestRedirectFilter | 認可コードフローを開始するフィルタ。認可リクエストを生成し、OPへリダイレクトする。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.repository | JdbcOAuth2AuthorizationRequestRepository | 認可リクエストをDBに永続化するためのAuthorizationRequestRepository実装。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.repository | OAuth2AuthorizationRequestRepository | 認可リクエストをDBに永続化するためのリポジトリ。 |
| ログイン（コールバック） | ログイン（コールバック） | ログイン（コールバック） |
| org.springframework.security.oauth2.client.web | OAuth2LoginAuthenticationFilter | OPからのコールバックを受け、認可レスポンス（認可コード）を受領して認証を開始するフィルタ。<br>認可コードをアクセストークンへ交換し、OAuth2AuthenticationTokenを生成してSecurityContextへ設定する。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.handler | YyskOidcAuthenticationSuccessHandler | 認証成功時にユーザセッションを作成し、セッションCookieを返却する。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.handler | YyskOidcAuthenticationFailureHandler | 認証失敗時に認可リクエストを削除し、セッションCookieを無効化する。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.service | YyskOidcUserResolverService | OPとDBからユーザ情報を取得し、マージしたOidcUserを返却するOAuth2UserServiceの実装。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.service | OidcClaimsResolver | OidcUserやJwtからOP由来の権限を解決する機能のインタフェース。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.service | KeycloakClaimsResolver | OidcClaimsResolverのKeycloak向け実装。レルムロール・クライアントロール・グループ・医療機関コードの変換に対応する。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.service | YyskOidcUser | ユーザ認証・認可でのユーザ情報を定義するためのインタフェース。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.service | DefaultYyskOidcUser | YyskOidcUserのデフォルト実装。<br>OidcUserの保持、権限マージに対応。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.service | YyskOidcUserService | ユーザ認証・認可でユーザ情報を管理する機能のインタフェース。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.service | YyskOidcUserSessionService | ユーザ認証・認可でのユーザセッションの一連の操作を行うサービス。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.service | DefaultYyskOidcUserSessionService | YyskOidcUserSessionServiceのデフォルト実装。 |
| org.springframework.security.oauth2.client | JdbcOAuth2AuthorizedClientService | 認証済みクライアントをDBに永続化するためのサービス。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.repository | NoOpOAuth2AuthorizedClientRepository | OAuth2AuthorizedClientRepositoryの匿名ユーザ向けno-op実装。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.repository | OAuth2AuthenticationContextRepository | 認証コンテキストをDBに永続化するためのリポジトリ。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.repository | OidcUserSessionRepository | セッション情報をDBに永続化するためのリポジトリ。 |
| ログアウト | ログアウト | ログアウト |
| org.springframework.security.web.authentication.logout | LogoutFilter | ログアウト要求を受け、一連のログアウトハンドラを呼び出すフィルタ。<br>ログアウト成功後、ログアウト成功ハンドラを呼び出す。 |
| org.springframework.security.web.authentication.logout | SecurityContextLogoutHandler | SecurityContextをクリアするログアウトハンドラ。 |
| org.springframework.security.web.authentication.logout | CookieClearingLogoutHandler | CookieをMax-Age=0で削除するログアウトハンドラ。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.handler | YyskOidcAuthSessionClearingLogoutHandler | ユーザ認証・認可で利用するセッションを削除するログアウトハンドラ。 |
| org.springframework.security.oauth2.client.oidc.web.logout | OidcClientInitiatedLogoutSuccessHandler | OPのログアウトエンドポイントへリダイレクトするログアウト成功ハンドラ。 |
| バックチャネルログアウト | バックチャネルログアウト | バックチャネルログアウト |
| org.springframework.security.oauth2.client.oidc.web.logout | OidcBackChannelLogoutFilter | OPからOpenID Connect Back-Channel LogoutのLogout Tokenを受信・検証し、特定したセッションを無効化するフィルタ。 |
| ユーザ情報取得 | ユーザ情報取得 | ユーザ情報取得 |
| YyskOidcUserInfoFilter | OAuth2AuthenticationTokenからYyskOidcUserを取得し、ユーザ情報レスポンスを返却するフィルタ。 |  |
| 通常リクエスト | 通常リクエスト | 通常リクエスト |
| org.springframework.security.web.context | SecurityContextHolderFilter | リクエスト処理開始時にSecurityContextRepositoryからSecurityContextを取得し、後続のフィルタやアプリケーションが認証情報を参照できるようにするフィルタ。リクエスト終了時にSecurityContextをクリアする。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.repository | YyskOidcSecurityContextRepository | ユーザ認証・認可で必要なセッション情報の取得を行うSecurityContextRepository実装。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.filter | YyskOidcTokenRefreshFilter | OAuth2AuthenticationTokenからアクセストークンを取得・リフレッシュし、YyskOidcJwtAuthenticationTokenに変換して、SecurityContextへ設定するフィルタ。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.filter | YyskOidcJwtAuthenticationToken | アクセストークンを変換した認証情報にYyskOidcUserを追加して保持する認証情報。認証済みユーザ情報取得は、この認証情報からYyskOidcUserを取得する。 |
| org.springframework.security.oauth2.server.resource.web.authentication | BearerTokenAuthenticationFilter | Authorizationヘッダからアクセストークンを取得・検証し、JwtAuthenticationTokenを生成して、SecurityContextへ設定するフィルタ。 |
| jp.or.kkh.yysk.fw.web.auth.oidc.filter | YyskOidcJwtAuthenticationConverter | アクセストークンとDBから取得したユーザ情報をYyskOidcUserにマージし、YyskOidcJwtAuthenticationTokenに変換にするコンバータ。 |
| org.springframework.security.web.access | ExceptionTranslationFilter | 認証エラーや認可エラーを捕捉し、エラーレスポンスを返却するフィルタ。 |
| org.springframework.security.web.access.intercept | AuthorizationFilter | SecurityContextのAuthenticationからアクセス権限を取得・判定し、リソースへのアクセスを制御するフィルタ。 |
| スイッチユーザ開始・終了 | スイッチユーザ開始・終了 | スイッチユーザ開始・終了 |
| jp.or.kkh.yysk.fw.web.auth.oidc.filter | YyskOidcSwitchUserFilter | ユーザ認証・認可でのスイッチユーザ機能を実現するフィルタ。 |
| 共通機能 | 共通機能 | 共通機能 |
| jp.or.kkh.yysk.fw.web.auth.common | HttpStatusAccessDeniedHandler | 予予・請求システムで利用するアクセス拒否時の応答を返却するハンドラ。<br>※他の認証方式と共通 |
| jp.or.kkh.yysk.fw.web.auth.common | YyskAuthenticationHolder | 予予・請求システムにおける各種認証状態を取得する。<br>※他の認証方式と共通 |

### 実現方式

#### 全体概要

認証・認可フレームワークであるSpring SecurityのOAuth2 Client/Resource Serverをベースとし、実現に必要なコンポーネントをカスタマイズ実装することで実現する。

ログインおよびログイン後のAPI呼び出しにおける、各コンポーネントの関係とソフトウェアフレームワーク／業務コンポーネントの分担を以下に示す。

![](images/FW_J_ONLINE_14/image4.emf)

コンポーネントの役割分担

#### 認証（ログイン）

Spring Securityが提供するOAuth2 Loginの認証フィルタを利用して、OIDCの認可コードフローを実現する。

本機能では、OPへのリダイレクト時に、ブラウザがOPのセッション（Cookie）を自動送信するため、ログイン済であれば認証画面をスキップし、SSOを実現できる。

ユーザ情報は、OPから標準機能を利用して取得した後、業務コンポーネントとして実装するYyskOidcUserServiceを呼び出し、DBのユーザ情報を更新・取得してマージする。

OP由来の権限は実装によって差異があるため、製品ごとにOidcClaimsResolverインタフェースの実装クラスを用意し、Spring SecurityのGrantedAuthorityに変換する必要がある。本ソフトウェアフレームワークでは、Keycloakのレルムロール・クライアントロール・グループ・医療機関コードを変換するKeycloakClaimsResolverを提供する。

認証成功・失敗時のセッション管理、認証情報の管理、Cookieの管理は、ソフトウェアフレームワークが提供するYyskOidcAuthenticationSuccessHandlerおよびYyskOidcAuthenticationFailureHandlerで実現する。

![](images/FW_J_ONLINE_14/image5.emf)

認証（ログイン）シーケンス図

#### 認可

認可処理は、Spring Securityから提供される[AuthorityAuthorizationManager](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/authorization/AuthorityAuthorizationManager.html)を利用する。ユーザは、エンドポイントで要求される権限（ロール）のいずれかを保持しているかを確認し、保持していることが確認できれば認可を行う。

セッションCookieでのAPI呼び出し時は、YyskOidcTokenRefreshFilterでOAuth2AuthenticationTokenを、認証ヘッダのBearerトークンでのAPI呼び出し時は、YyskOidcJwtAuthenticationConverterでJwtAuthenticationTokenを、それぞれYyskOidcJwtAuthenticationTokenに変換する。

そのため、認可の際はJWTクレームではなく、YyskOidcJwtAuthenticationTokenに保持されたOP権限とDB権限のマージ結果が使用されることになる。

本機能でのロールと権限の取り扱いは以下の通りとする。

- 原則として、権限ではなくロールを用いた認可を推奨する。\
  [9.3. 認可 — Macchinetta Server Framework (1.x) Development Guideline 1.11.0.RELEASE documentation](https://macchinetta.github.io/server-guideline/current/ja/Security/Authorization.html#built-incommon-expressions)

- ただし、利用する認可フレームワーク（Spring Security）の仕様上、ロール（Role）は、"ROLE_"プレフィックスを持つ権限（Authority）として扱われるため、権限（Authority）とロール（Role）の区別を行い、適宜読み替えを行うこと。\
  例：ロール「ADMIN」は、権限「**ROLE_**ADMIN」となる。

- 「[3.1.3](#ユーザ情報コンポーネントの実装)[ユーザ情報コンポーネントの実装](#ユーザ情報コンポーネントの実装)」UserDetails#getAuthoritiesでは、Authority（権限）なので権限、つまりロールは"ROLE_"プレフィックスが付与されたAuthorityが返却される。一方で、「[4.1.1](#必要なbeanの定義)[必要なBeanの定義](#必要なbeanの定義)」で示すパスごとの認可設定時にhasRole()メソッドを用いる場合は、Role（ロール）なので、"ROLE_"プレフィックスは不要となる。\
  例：ロール「ADMIN」の場合、\
  UserDetails#getAuthoritiesでは、"ROLE_ADMIN"が返却され\
  認可設定時にhasRole()では、hasRole("ADMIN")となる。

#### 権限

本ソフトウェアフレームワークでは、OP権限をSpring SecurityのGrantedAuthorityに変換するためにOidcClaimsResolverインタフェースを提供し、製品ごとの変換処理を実装可能とする。デフォルト実装としてKeycloak向けのKeycloakClaimsResolverを提供するため、本機能を利用してレルムロール・クライアントロールをGrantedAuthorityに変換することができる。

KeycloakClaimsResolverの変換規則を以下に示す。

| Keycloakクレーム | 変換規則 |
| --- | --- |
| レルムロール | ロール名を大文字化し、"ROLE_"プレフィックスを付与する。<br>”-“は”_”に置換する。<br>例：vaccination → ROLE_VACCINATION、doctor → ROLE_DOCTOR |
| クライアントロール | ロール名を大文字化し、"ROLE_"プレフィックスを付与する。<br>”-“は”_”に置換する。<br>例：admin → ROLE_ADMIN |

#### セッション

クライアントは、ログイン成功後に返却するセッションIDをリクエストヘッダに付与することで、認証状態（セッション）を維持する。REST APIでは認証状態の維持はAuthorizationヘッダにステートレスなトークンを付与することで実現することが多いが、本機能ではステートフルなCookieを利用する。これは、クライアント側では各種トークンを保持させない点、サーバ側での同時ログイン制御やセッションIDのライフサイクル管理（ブラウザ終了時に削除）、ブラウザ上での複数タブ間での共有が容易である点が理由である。

##### セッションID

セッションIDは、java.security.SecureRandomにて安全な乱数を生成し、base64urlエンコードを行った文字列とする。

セッションIDのエントロピーは、[OWASP Cheet Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html#session-id-entropy)を参考に、十分な長さの桁数とするため128bitとする。

セッションIDのキー名は「SESSION」とする。セッションIDをCookieに設定する際には、以下の属性を設定する。これら以外の属性は設定しない。

| Cookie属性 | 説明 |
| --- | --- |
| Path=/ | Cookieヘッダを送信するパス。全てのパスでCookieを送信するため、ルートを設定する。 |
| Secure | HTTPSプロトコル上でのみCookieを送信する。 |
| HttpOnly | JavaScriptからCookieのアクセスを拒否する。 |
| SameSite=Strict | 外部サイトからの遷移時にCookieを送信しない。 |

Set-Cookieヘッダの例を以下に示す。

```
Set-Cookie: SESSION=NJCLey6KgeTjmyBm4yAqEq; Path=/; Secure; HttpOnly; SameSite=Strict
```

##### セッション情報

セッション情報は、ユーザセッションテーブルに保存する。

OIDCセッションの復元に必要なOAuth2情報については、ユーザセッションテーブルに紐づけて、以下テーブルに保存する。

なお、セッションの復元は、DelegatingSecurityContextRepositoryによって、RequestAttributeSecurityContextRepositoryとYyskOidcSecurityContextRepositoryを組み合わせて使用されるため、同一リクエスト内で2回目以降のロードでは、DBアクセスなしでリクエスト属性のキャッシュから取得できる。

| テーブル | 説明 |
| --- | --- |
| ユーザセッション | ユーザ ID・セッション ID・有効期限・スイッチ状態等を管理する。 |
| 認可リクエスト | 認可フロー中のOAuth2AuthorizationRequestを一時保存する。 |
| 認証コンテキスト | セッション復元時のOAuth2AuthenticationToken再構築に必要なIDトークンを管理する。 |
| 認可済クライアント | アクセストークン・リフレッシュトークンを管理する。<br>（Spring Security標準テーブル） |

##### セッションタイムアウト

サーバ側へのリクエストが一定時間行われなかった場合、そのセッションを無効化するセッションタイムアウト機能を実装する。セッションタイムアウト時間はプロパティにより変更可能とする。

<span id="_Ref237434649" class="anchor"></span>

#### ユーザ情報

本機能で取り扱うユーザ情報は、業務に強く依存するため業務コンポーネントとして実装する分担とする。具体的には、ユーザ情報を定義するYyskOidcUser（[UserDetails](https://spring.pleiades.io/spring-security/reference/7.0/api/java/org/springframework/security/core/userdetails/UserDetails.html)および[OidcUser](https://spring.pleiades.io/spring-security/reference/7.0/api/java/org/springframework/security/oauth2/core/oidc/user/OidcUser.html)インタフェースを親インタフェースとする）、そのユーザ情報をRDB等から取得・更新する処理を実装するYyskOidcUserServiceを業務コンポーネントとして実装する必要がある。なお、YyskOidcUserには、クラス内部に保持したOidcUserの各メソッドにアクセス可能なデフォルトメソッドを定義している。YyskOidcUserのデフォルト実装であるDefaultYyskOidcUserでは、OPから取得したOidcUserを保持し、グループの取得およびOP権限とDB権限のマージに対応しているため、業務コンポーネントはDefaultYyskOidcUserを継承して作成することを推奨する。

その後のControllerで認証済みのユーザ情報を取得するために、[1.2](#api一覧) [API一覧](#api一覧)の「認証済みユーザ情報取得」（YyskAuthenticationHolder）として[SecurityContextHolder](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/context/SecurityContextHolder.html)から[Authentication](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/Authentication.html)内の[UserDetails](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/userdetails/UserDetails.html)およびYyskOidcUserを取得する処理を実装し、提供する。

##### 除外プロパティ

YyskOidcUserはUserDetailsおよびOidcUserインタフェースを継承するため、継承元に由来する多数のプロパティが存在する。これをAPIレスポンスにそのまま出力した場合、意図せず不要な項目が出力されることになり、セキュリティ上の懸念がある。

そのため、ソフトウェアフレームワークではYyskOidcUserに@JsonIgnorePropertiesアノテーションを付与し、不要なプロパティを除外している。

業務コンポーネントで追加したプロパティを除外する場合は、@JsonIgnoreアノテーションを付与すること。

ソフトウェアフレームワークで除外したプロパティを以下に示す。

| インタフェース | プロパティ | 除外理由 |
| --- | --- | --- |
| YyskOidcUser | oidcUser | OPから取得した生のOidcUserオブジェクト。FW内部処理用であり、IDトークン・UserInfo等の機密情報を内包するため出力不可。 |
| YyskOidcUser | idTOkenAuthorities | IDトークンから取得した権限のリスト。FW内部処理用であり、mergedAuthoritiesに含まれるため、出力不要。 |
| YyskOidcUser | accessTokenAuthorities | アクセストークンから取得した権限のリスト。FW内部処理用であり、mergedAuthoritiesに含まれるため、出力不要。 |
| OAuth2User | name | OAuth2AuthenticatedPrincipal#getName()の戻り値。実装依存でsubject等の内部識別子が返る。usernameと重複する場合があり混乱を招くため除外。 |
| OAuth2User | attributes | OPから取得したすべての属性を格納した生のMap。claimsと内容が重複し、かつ制御なしに全データが出力されるため除外。 |
| OidcUser | claims | IDトークンとUserInfoのすべてのクレームを集約したMap。個別クレームのgetterに分解して制御するため、出力不要。 |
| OidcUser | userInfo | OPのUserInfoエンドポイントから取得したユーザ情報オブジェクト。FW内部処理用。 |
| OidcUser | idToken | OPから発行されたIDトークンオブジェクト。トークン文字列・各種クレームを含む機密情報。 |
| IdTokenClaimAccessor | issuer | IDトークンの発行者（OP）のURL。OP内部情報。 |
| IdTokenClaimAccessor | audience | IDトークンの宛先クライアントID（RPのclient_id）。RP内部情報。 |
| IdTokenClaimAccessor | expiresAt | IDトークンの有効期限。トークン管理の内部情報。 |
| IdTokenClaimAccessor | issuedAt | IDトークンの発行時刻。トークン管理の内部情報。 |
| IdTokenClaimAccessor | authenticatedAt | エンドユーザが認証された時刻。認証処理の内部情報。 |
| IdTokenClaimAccessor | nonce | リプレイ攻撃防止用のワンタイムトークン。クライアントとOPの間でのみ使用する値であり、外部に漏洩すると攻撃に悪用される可能性がある。 |
| IdTokenClaimAccessor | authenticationContextClass | 認証コンテキストクラス参照（使用した認証方式の強度等）。認証処理の内部情報。 |
| IdTokenClaimAccessor | authenticationMethods | 使用された認証方式のリスト（例:pwd, mfa）。認証処理の内部情報。 |
| IdTokenClaimAccessor | authorizedParty | IDトークンが発行された認可済みクライアントのID。RP内部情報。 |
| IdTokenClaimAccessor | accessTokenHash | アクセストークンのハッシュ値。トークン検証用の内部値であり、公開するとトークン推測攻撃のヒントになりうる。 |
| IdTokenClaimAccessor | authorizationCodeHash | 認可コードのハッシュ値。トークン検証用の内部値。 |
| UserDetails | password | パスワード。OIDC認証では未使用（null）だが、レスポンスにpasswordフィールドが存在すること自体がセキュリティリスクとなるため除外。 |
| UserDetails | accountNonExpired | アカウント有効期限フラグ。OIDC認証では未使用（true）。Spring Security内部の認証判定に使用する値であり、APIレスポンスとして不要。 |
| UserDetails | accountNonLocked | アカウントロックフラグ。OIDC認証では未使用（true）。Spring Security内部の認証判定に使用する値であり、APIレスポンスとして不要。 |
| UserDetails | credentialsNonExpired | 資格情報有効期限フラグ。OIDC認証では未使用（true）。Spring Security内部の認証判定に使用する値であり、APIレスポンスとして不要。 |
| UserDetails | enabled | アカウント有効フラグ。OIDC認証では未使用（true）。Spring Security内部の認証判定に使用する値であり、APIレスポンスとして不要。 |

<span id="_Ref194996060" class="anchor"></span>

#### エラー応答

未認証リクエストおよび認可エラーリクエストのハンドリング、エラー応答についてはソフトウェアフレームワーク機能で行う。それぞれの場合におけるエラー応答および実装について、以下に示す。

| エラー種別 | エラー応答 | エラー応答 | 説明 | 実装 |
| --- | --- | --- | --- | --- |
| エラー種別 | HTTPステータスコード | レスポンスボディ | 説明 | 実装 |
| 認証エラー | 401 | － | 認証されていない状態でリソースにアクセスした場合。 | HttpStatusEntryPoint |
| 認可エラー | 403 | － | 認証情報は正しい、または既に認証済みであるが、認証済みユーザに必要な権限（ロール）がない場合。 | HttpStatusAccessDeniedHandler |
| OIDC認証失敗 | 302 | 401 Unauthorized | IDトークン検証失敗、ユーザが存在しないなど、認証に失敗した場合。 | YyskOidcAuthenticationFailureHandler |
| 同時ログイン制御エラー | 302 | 409 Conflict | ログインまたはスイッチユーザ時において、そのユーザで有効なセッションが既に存在する場合。 | YyskOidcAuthenticationFailureHandler |
| ユーザ情報更新エラー | 302 | 500 Internal Server Error | ログイン時にユーザ情報の更新に失敗した場合。 | YyskOidcAuthenticationFailureHandler |

#### ログアウト

ログアウトは、Spring Securityが提供する[LogoutHandler](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/web/authentication/logout/LogoutHandler.html)である[CompositeLogoutHandler](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/web/authentication/logout/CompositeLogoutHandler.html)を利用し、その中に以下の表のログアウトハンドラを設定することで、ログアウト処理を行う。

設定したURLにGETリクエストを送信することで、ログアウト機能を呼び出すことができる。その際のリクエストボディは空でよい。

| ログアウトハンドラ | 説明 |
| --- | --- |
| [SecurityContextLogoutHandler](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/web/authentication/logout/SecurityContextLogoutHandler.html) | Spring Security上での認証状態を削除する。 |
| [CookieClearingLogoutHandler](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/web/authentication/logout/CookieClearingLogoutHandler.html) | 指定したCookie（セッションID）を削除（有効期限を過去に設定）するレスポンスをクライアントに返却する。 |
| YyskOidcSessionClearingLogoutHandler | ユーザ認証で利用するユーザセッションテーブルに対し、セッション状態を無効化し、ユーザセッションテーブルに紐づくOAuth2情報を削除する。 |

ログアウト時に発行するSet-Cookieの例を以下に示す。

```
Set-Cookie: SESSION=; Max-Age=0; Expires=Thu, 01 Jan 1970 00:00:10 GMT; Path=/
```

![](images/FW_J_ONLINE_14/image6.emf)

ログアウトシーケンス図

#### バックチャネルログアウト

バックチャネルログアウトは、SLO（Single Logout：シングルログアウト）を実現するための、OIDCの仕様に基づくログアウト方式である。OPからRPへ、ブラウザを介さないサーバ間通信でログアウトを通知する仕組みであり、Spring Securityが提供するOidcBackChannelLogoutFilterによって実現する。

[OidcLogoutConfigurer.BackChannelLogoutConfigurer#logoutHandler](https://spring.pleiades.io/spring-security/site/docs/current/api/org/springframework/security/config/annotation/web/configurers/oauth2/client/OidcLogoutConfigurer.BackChannelLogoutConfigurer.html#logoutHandler(org.springframework.security.web.authentication.logout.LogoutHandler))にログアウト処理で使用するYyskOidcSessionClearingLogoutHandlerを登録することで、ユーザセッションテーブルのログアウト処理を共通化する。

![](images/FW_J_ONLINE_14/image7.emf)

バックチャネルログアウトシーケンス図

#### スイッチユーザ

スイッチユーザは、Spring Securityの[SwitchUserFilter](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/web/authentication/switchuser/SwitchUserFilter.html)を参考にしたYyskOidcSwitchUserFilterを実装することで実現する。

ユーザ情報にはスイッチ可能ユーザリストを保持するようYyskOidcUserを定義しており、そのリストに入っているユーザに対してはスイッチユーザが可能となる。

スイッチユーザ機能によりスイッチ中の状態で、さらに別のユーザにスイッチすることは、そのスイッチ中ユーザがスイッチ可能な権限を保持していたとしても、スイッチできない仕様とする。

スイッチユーザ開始/終了は、認証済みの状態で設定したエンドポイントに対してPOSTリクエストを送信することで行う。スイッチユーザ開始時にはリクエストボディにユーザIDを設定すること。スイッチユーザ終了時にはリクエストボディは不要である。

#### 同時ログイン制御

ログイン時、およびスイッチユーザ時には、そのユーザについて有効なセッションは同時に1つだけとする同時ログイン制御を行う。同時ログイン制御は先勝ちとし、既にログイン中のセッションが存在する場合は、新規セッションによるログインおよびスイッチユーザは不可とする。

なお、既にログイン中もしくはスイッチユーザ中のユーザが再度ログインした場合であっても、同時ログイン制御エラーとなるが、セッション有効期限は更新されるため注意されたい。

また、スイッチユーザ中はスイッチ元ユーザおよびスイッチ先ユーザの両方が、有効なセッションを持つものとみなす。例えば、ユーザAがログインしており、ユーザBにスイッチして業務を継続中の場合、同時ログイン制御はユーザAおよびユーザBの両方に実施するため、ユーザAユーザB共に新規セッションによるログインおよびスイッチユーザは不可となる。

#### 認証成功時処理

業務コンポーネントとして認証成功時の処理を実装するには、ApplicationListener\<InteractiveAuthenticationSuccessEvent\>インタフェースを実装したコンポーネントをBean定義すること。そうすれば、ソフトウェアフレームワークがそのBeanを検知し、認証成功時に呼び出すよう自動的に構成する。

本機能では認証成功履歴を保存する等を想定しているが、不要であれば実装しなくてもよい。

詳細は、後述の利用例を参照すること。

#### 認証失敗時処理

業務コンポーネントとして認証失敗時の処理を実装するには、ApplicationListener\<AbstractAuthenticationFailureEvent\>インタフェースを実装したコンポーネントをBean定義すること。そうすれば、ソフトウェアフレームワークがそのBeanを検知し、認証失敗時に呼び出すよう自動的に構成する。

本処理で取得可能な認証に失敗したユーザIDは、クライアントからのリクエストに基づく値であるため、存在しない不正なユーザIDである可能性があるため注意すること。

本機能では認証失敗履歴を保存する等を想定しているが、不要であれば実装しなくてもよい。

詳細は、後述の利用例を参照すること。

## 機能詳細

### ユーザ認証・認可（PMH認証基盤）

ユーザ認証・認可処理については、ソフトウェアフレームワークで透過的に実施する。そのため、業務コンポーネントとしては、ユーザ情報コンポーネント、ユーザ情報管理コンポーネントを実装し、ユーザ認証・認可機能の有効化設定を実施すればよい。

#### ユーザ認証・認可RP設定

YyskOidcAuthRelyingPartyHttpConfigurerを利用することで、業務アプリケーションに対してユーザ認証・認可のRelying Party機能を設定することが可能である。

YyskOidcAuthRelyingPartyHttpConfigurerクラスが提供するメソッドの一覧を以下に示す。

また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| get | 認証フレームワーク（Spring Security）に対してユーザ認証・認可のRelying Party機能の設定を行う。 | I | － | － | － |
| get | 認証フレームワーク（Spring Security）に対してユーザ認証・認可のRelying Party機能の設定を行う。 | O | ユーザ認証・認可RP機能設定 | httpConfigurer | YyskOidcAuthRelyingPartyHttpConfigurer |

##### YyskOidcAuthRelyingPartyHttpConfigurer.get()メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ユーザ認証・認可RP機能設定 | httpConfigurer | YyskOidcAuthRelyingPartyHttpConfigurer | Spring SecurityのSecurityFilterChainのBean定義において、HttpSecurity#withメソッドに本メソッドの戻り値を渡す。詳細は利用例を参照。 |

###### 処理ロジック

####### 認証設定オブジェクトにユーザ認証・認可RPの設定

ユーザ認証・認可の設定を行う。具体的には、OAuth2ログイン・クライアント設定、ユーザセッションサービス、SecurityContextRepositoryの生成と設定、ログアウト設定、バックチャネルログアウト設定を行う。

###### 例外

- Exception

  - 設定途中で何らかのエラーが発生した場合\
    （親クラスである[AbstractHttpConfigurer](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/config/annotation/SecurityConfigurer.html)を継承している）

#### ユーザ認証・認可RS設定

YyskOidcAuthResourceServerHttpConfigurerを利用することで、業務アプリケーションに対してユーザ認証・認可のResource Server機能を設定することが可能である。

YyskOidcAuthResourceServerHttpConfigurerクラスが提供するメソッドの一覧を以下に示す。

また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| get | 認証フレームワーク（Spring Security）に対してユーザ認証・認可のResource Server機能の設定を行う。 | I | － | － | － |
| get | 認証フレームワーク（Spring Security）に対してユーザ認証・認可のResource Server機能の設定を行う。 | O | ユーザ認証・認可RS機能設定 | httpConfigurer | YyskOidcAuthResourceServerHttpConfigurer |

##### YyskOidcAuthResourceServerHttpConfigurer.get()メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ユーザ認証・認可RS機能設定 | httpConfigurer | YyskOidcAuthResourceServerHttpConfigurer | Spring SecurityのSecurityFilterChainのBean定義において、HttpSecurity#withメソッドに本メソッドの戻り値を渡す。詳細は利用例を参照。 |

###### 処理ロジック

####### 認証設定オブジェクトにユーザ認証・認可RSの設定

ユーザ認証・認可の設定を行う。具体的には、OAuth2リソースサーバ設定を行う。

###### 例外

- Exception

  - 設定途中で何らかのエラーが発生した場合\
    （親クラスである[AbstractHttpConfigurer](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/config/annotation/SecurityConfigurer.html)を継承している）

#### ユーザ情報コンポーネントの実装

ソフトウェアフレームワーク機能のユーザ認証・認可は、ユーザ情報コンポーネント、およびユーザ情報管理コンポーネントを利用してユーザ情報をDB等から取得し、OPから取得したユーザ情報とマージして、フレームワークに認証状態を設定する。しかし、ユーザ情報コンポーネント、およびユーザ情報管理コンポーネントは業務色が強いため、ソフトウェアフレームワークとして実装はせず、インタフェースおよびデフォルト実装のみを提供することとする。

業務コンポーネントとしてはソフトウェアフレームワークから提供するインタフェースおよびデフォルト実装を用いて、ユーザ情報コンポーネント、およびユーザ情報管理コンポーネントを実装すること。

ここでは、ユーザ情報コンポーネントの実装のためのYyskOidcUserインタフェースについて示す。YyskOidcUserはUserDetailsおよびOidcUserインタフェースの実装が必要となるが、DefaultYyskOidcUserを継承することで、OPから取得したOidcUserをそのまま保持することができるため、ユーザ情報コンポーネントに追加した業務項目の実装に注力すればよい。

UserDetailsインタフェースの実装方法については、以下も参考にすること。

- [UserDetails :: Spring Security](https://docs.spring.io/spring-security/reference/servlet/authentication/passwords/user-details.html)

- [9.2. 認証 — TERASOLUNA Server Framework for Java (5.x) Development Guideline 5.9.0.RELEASE documentation](https://terasolunaorg.github.io/guideline/current/ja/Security/Authentication.html#userdetails)

YyskOidcUserインタフェースで実装が必要なメソッドの一覧を以下に示す。

また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| getAuthorities | 権限<br>全てのGrantedAuthorityには"ROLE_"プレフィックスの設定が必要。ロールは、"ROLE_"プレフィックスが付与された権限として取り扱う。 | I | － | － | － |
| getAuthorities | 権限<br>全てのGrantedAuthorityには"ROLE_"プレフィックスの設定が必要。ロールは、"ROLE_"プレフィックスが付与された権限として取り扱う。 | O | 権限コレクション | authorities | Collection&lt;? extends GrantedAuthority&gt; |
| getPassword | 未使用のため実装不要。デフォルトではnullを返却する。 | I | － | － | － |
| getPassword | 未使用のため実装不要。デフォルトではnullを返却する。 | O | パスワード | password | String |
| getUsername | 認証で利用するIDを返却する。nullは許容しない。 | I | － | － | － |
| getUsername | 認証で利用するIDを返却する。nullは許容しない。 | O | ユーザ名（ID） | username | String |
| isAccountNonExpired | 未使用のため実装不要。デフォルトではtrueとなる。 | I | － | － | － |
| isAccountNonExpired | 未使用のため実装不要。デフォルトではtrueとなる。 | O | アカウント非有効期限切れフラグ | accountNonExpired | boolean |
| isAccountNonLocked | 未使用のため実装不要。デフォルトではtrueとなる。 | I | － | － | － |
| isAccountNonLocked | 未使用のため実装不要。デフォルトではtrueとなる。 | O | アカウント非ロックフラグ | accountNonLocked | boolean |
| isCredentialsNonExpired | 未使用のため実装不要。デフォルトではtrueとなる。 | I | － | － | － |
| isCredentialsNonExpired | 未使用のため実装不要。デフォルトではtrueとなる。 | O | パスワード非期限切れフラグ | credentialsNonExpired | boolean |
| isEnabled | 未使用のため実装不要。デフォルトではtrueとなる。 | I | － | － | － |
| isEnabled | 未使用のため実装不要。デフォルトではtrueとなる。 | O | アカウント有効フラグ | enabled | boolean |
| getName | OPのユーザ識別子（sub）を取得する。デフォルトではOidcUser#getName()に委譲する。 | I | － | － | － |
| getName | OPのユーザ識別子（sub）を取得する。デフォルトではOidcUser#getName()に委譲する。 | O | OPユーザ識別子 | name | String |
| getAttributes | OPのUserInfoクレームを取得する。デフォルトではOidcUser#getAttributes()に委譲する。 | I | － | － | － |
| getAttributes | OPのUserInfoクレームを取得する。デフォルトではOidcUser#getAttributes()に委譲する。 | O | OPトークン属性 | attributes | Map&lt;String, Object&gt; |
| getClaims | OPのIDトークンとUserInfoをマージしたクレームを取得する。デフォルトではOidcUser#getClaims()に委譲する。 | I | － | － | － |
| getClaims | OPのIDトークンとUserInfoをマージしたクレームを取得する。デフォルトではOidcUser#getClaims()に委譲する。 | O | OPクレーム | claims | Map&lt;String, Object&gt; |
| getUserInfo | OPのUserInfoレスポンスを取得する。デフォルトではOidcUser#getUserInfo()に委譲する。 | I | － | － | － |
| getUserInfo | OPのUserInfoレスポンスを取得する。デフォルトではOidcUser#getUserInfo()に委譲する。 | O | OP UserInfoレスポンス | userInfo | OidcUserInfo |
| getIdToken | OPのIDトークンを取得する。デフォルトではOidcUser#getIdToken()に委譲する。 | I | － | － | － |
| getIdToken | OPのIDトークンを取得する。デフォルトではOidcUser#getIdToken()に委譲する。 | O | OP IDトークン | idToken | OidcIdToken |
| getOidcUser | OPから取得したユーザ情報を取得する。<br>※setOidcUserで設定したユーザ情報を返却するよう実装する。 | I | － | － | － |
| getOidcUser | OPから取得したユーザ情報を取得する。<br>※setOidcUserで設定したユーザ情報を返却するよう実装する。 | O | OPユーザ情報 | oidcUser | OidcUser |
| setOidcUser | OPから取得したユーザ情報を設定する。<br>※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。 | I | OPユーザ情報 | oidcUser | OidcUser |
| setOidcUser | OPから取得したユーザ情報を設定する。<br>※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。 | O | － | － | － |
| getMedicalInstitutionCode | OPから取得した医療機関コードを取得する。<br>※setMedicalInstitutionCodeで設定した医療機関コードを返却するよう実装する。 | I | － | － | － |
| getMedicalInstitutionCode | OPから取得した医療機関コードを取得する。<br>※setMedicalInstitutionCodeで設定した医療機関コードを返却するよう実装する。 | O | 医療機関コード | medicalInstitutionCode | String |
| setMedicalInstitutionCode | OPから取得した医療機関コードを設定する。<br>※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。 | I | 医療機関コード | medicalInstitutionCode | String |
| setMedicalInstitutionCode | OPから取得した医療機関コードを設定する。<br>※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。 | O | － | － | － |
| getIdTokenAuthorities | IDトークンから取得したユーザ権限を取得する。<br>※setIdTokenAuthoritiesで設定したユーザ権限を返却するよう実装する。 | I | － | － | － |
| getIdTokenAuthorities | IDトークンから取得したユーザ権限を取得する。<br>※setIdTokenAuthoritiesで設定したユーザ権限を返却するよう実装する。 | O | 権限コレクション | idTokenAuthorities | Collection&lt;GrantedAuthority&gt; |
| setIdTokenAuthorities | IDトークンから取得したユーザ権限を設定する。<br>※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。 | I | 権限コレクション | idTokenAuthorities | Collection&lt;GrantedAuthority&gt; |
| setIdTokenAuthorities | IDトークンから取得したユーザ権限を設定する。<br>※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。 | O | － | － | － |
| getAccessTokenAuthorities | アクセストークンから取得したユーザ権限を取得する。<br>※setAccessTokenAuthoritiesで設定したユーザ権限を返却するよう実装する。 | I | － | － | － |
| getAccessTokenAuthorities | アクセストークンから取得したユーザ権限を取得する。<br>※setAccessTokenAuthoritiesで設定したユーザ権限を返却するよう実装する。 | O | 権限コレクション | accessTokenAuthorities | Collection&lt;GrantedAuthority&gt; |
| setAccessTokenAuthorities | アクセストークンから取得したユーザ権限を設定する。<br>※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。 | I | 権限コレクション | accessTokenAuthorities | Collection&lt;GrantedAuthority&gt; |
| setAccessTokenAuthorities | アクセストークンから取得したユーザ権限を設定する。<br>※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。 | O | － | － | － |
| getMergedAuthorities | OPから取得したユーザ権限とDBから取得したユーザ権限をマージして取得する。<br>※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。 | I | － | － | － |
| getMergedAuthorities | OPから取得したユーザ権限とDBから取得したユーザ権限をマージして取得する。<br>※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。 | O | 権限コレクション | mergedAuthorities | Collection&lt;GrantedAuthority&gt; |
| getGroups | OPから取得したグループを取得する。<br>※setGroupsで設定したグループを返却するよう実装する。 | I | － | － | － |
| getGroups | OPから取得したグループを取得する。<br>※setGroupsで設定したグループを返却するよう実装する。 | O | OPグループ | groups | Collection&lt;String&gt; |
| setGroups | OPから取得したグループを設定する。<br>※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。 | I | OPグループ | groups | Collection&lt;String&gt; |
| setGroups | OPから取得したグループを設定する。<br>※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。 | O | － | － | － |
| getSwitchableUsernames | そのユーザがスイッチ可能なユーザのユーザIDのコレクションを返却する。 | I | － | － | － |
| getSwitchableUsernames | そのユーザがスイッチ可能なユーザのユーザIDのコレクションを返却する。 | O | スイッチ可能なユーザのユーザIDのコレクション | switchableUsernames | Collection&lt;String&gt; |

これら以外に業務処理上必要な情報を保持・取得するメソッドを実装すること。

##### UserDetails.getAuthoritiesメソッド

※DefaultYyskOidcUserクラスを継承することで実装される。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 権限コレクション | authorities | Collection&lt;? extends GrantedAuthority&gt; | nullは許容しない。<strong>全ての GrantedAuthority には"ROLE_"プレフィックスの設定が必要。</strong><br><strong>ロールは、"ROLE_"プレフィックスが付与された権限として取り扱う。</strong> |

###### 処理ロジック

フィールドで保持する権限コレクションを返却するように実装する。

YyskOidcUser.addOidcAuthoritiesメソッドで追加したOPユーザ権限がマージされて返却するようにする。（DefaultYyskOidcUserクラスを継承することで実装される。）

###### 例外

なし。

##### UserDetails.getPasswordメソッド

※実装は不要で、実装しない場合デフォルトでnullとなる。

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

※DefaultYyskOidcUserクラスを継承することで実装される。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名     | 物理項目名 | データ型 | 備考               |
| --- | --- | --- | --- |
| ユーザ名（ID） | username   | String   | nullを許容しない。 |

###### 処理ロジック

フィールドで保持するユーザ名（ID）を返却するように実装する。

###### 例外

なし。

##### UserDetails.isAccountNonExpiredメソッド

※実装は不要で、実装しない場合デフォルトでtrueとなる。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名                     | 物理項目名        | データ型 | 備考 |
| --- | --- | --- | --- |
| アカウント非有効期限切れフラグ | accountNonExpired | boolean  | －   |

###### 処理ロジック

アカウントが有効期限切れではないことを示すフラグを返却するように実装する。

###### 例外

なし。

##### UserDetails.isAccountNonLockedメソッド

※実装は不要で、実装しない場合デフォルトでtrueとなる。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名               | 物理項目名       | データ型 | 備考 |
| --- | --- | --- | --- |
| アカウント非ロックフラグ | accountNonLocked | boolean  | －   |

###### 処理ロジック

アカウントがロックされていないことを示すフラグを返却するように実装する。

###### 例外

なし。

##### UserDetails.isCredentialsNonExpiredメソッド

※実装は不要で、実装しない場合デフォルトでtrueとなる。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名                 | 物理項目名            | データ型 | 備考 |
| --- | --- | --- | --- |
| パスワード非期限切れフラグ | credentialsNonExpired | boolean  | －   |

###### 処理ロジック

パスワードが期限切れではないことを示すフラグを返却するように実装する。

###### 例外

なし。

##### UserDetails.isEnabledメソッド

※実装は不要で、実装しない場合デフォルトでtrueとなる。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名           | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| アカウント有効フラグ | enabled    | boolean  | －   |

###### 処理ロジック

アカウントが有効状態であることを示すフラグを返却するように実装する。

###### 例外

なし。

##### OidcUser.getNameメソッド

※実装は任意で、実装しない場合デフォルトでOidcUser#getName()に委譲する。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名     | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| OPユーザ識別子 | name       | String   | －   |

###### 処理ロジック

OPから取得されるIDトークンやユーザ情報に含まれるユーザ識別子（sub）を返却するように実装する。

###### 例外

なし。

##### OidcUser.getAttributesメソッド

※実装は任意で、実装しない場合デフォルトでOidcUser#getAttributes()に委譲する。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 |     | データ型 | 備考 |
| --- | --- | --- | --- | --- |
| －         | －         |     | －       | －   |

###### 出力情報

| 論理項目名     | 物理項目名 | データ型              | 備考 |
| --- | --- | --- | --- |
| OPトークン属性 | attributes | Map\<String, Object\> | －   |

###### 処理ロジック

OPから取得されるIDトークンやユーザ情報に含まれるトークン属性を返却するように実装する。

###### 例外

なし。

##### OidcUser.getClaimsメソッド

※実装は任意で、実装しない場合デフォルトでOidcUser#getClaims()に委譲する。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型              | 備考 |
| --- | --- | --- | --- |
| OPクレーム | claims     | Map\<String, Object\> | －   |

###### 処理ロジック

OPから取得されるIDトークンやユーザ情報をマージしたクレームを返却するように実装する。

###### 例外

なし。

##### OidcUser.getUserInfoメソッド

※実装は任意で、実装しない場合デフォルトでOidcUser#getUserInfo()に委譲する。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名            | 物理項目名 | データ型     | 備考 |
| --- | --- | --- | --- |
| OP UserInfoレスポンス | userInfo   | OidcUserInfo | －   |

###### 処理ロジック

OPのUserInfoエンドポイントから取得したレスポンスを返却するように実装する。

###### 例外

なし。

##### OidcUser.getIdTokenメソッド

※実装は任意で、実装しない場合デフォルトでOidcUser#getIdToken()に委譲する。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名    | 物理項目名 | データ型    | 備考 |
| --- | --- | --- | --- |
| OP IDトークン | idToken    | OidcIdToken | －   |

###### 処理ロジック

OPから取得されるIDトークンを返却するように実装する。

###### 例外

なし。

##### YyskOidcUser.getOidcUserメソッド

※DefaultYyskOidcUserクラスを継承することで実装される。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名   | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| OPユーザ情報 | oidcUser   | OidcUser |      |

###### 処理ロジック

フィールドで保持するOPユーザ情報を返却するように実装する。

###### 例外

なし。

##### YyskOidcUser.setOidcUserメソッド

※DefaultYyskOidcUserクラスを継承することで実装される。

###### 事前条件

なし。

###### 入力情報

| 論理項目名   | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| OPユーザ情報 | oidcUser   | OidcUser |      |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 処理ロジック

フィールドで保持するOPユーザ情報を設定するように実装する。

###### 例外

なし。

##### YyskOidcUser.getMedicalInstitutionCodeメソッド

※DefaultYyskOidcUserクラスを継承することで実装される。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名     | 物理項目名             | データ型 | 備考 |
| --- | --- | --- | --- |
| 医療機関コード | medicalInstitutionCode | String   |      |

###### 処理ロジック

フィールドで保持する医療機関コードを返却するように実装する。

###### 例外

なし。

##### YyskOidcUser.setMedicalInstitutionCodeメソッド

※DefaultYyskOidcUserクラスを継承することで実装される。

###### 事前条件

なし。

###### 入力情報

| 論理項目名     | 物理項目名             | データ型 | 備考 |
| --- | --- | --- | --- |
| 医療機関コード | medicalInstitutionCode | String   |      |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 処理ロジック

フィールドで保持する医療機関コードを設定するように実装する。

###### 例外

なし。

##### YyskOidcUser.getIdTokenAuthoritiesメソッド

※DefaultYyskOidcUserクラスを継承することで実装される。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名       | 物理項目名         | データ型                       | 備考 |
| --- | --- | --- | --- |
| 権限コレクション | idTokenAuthorities | Collection\<GrantedAuthority\> |      |

###### 処理ロジック

フィールドで保持するIDトークンの権限コレクションを返却するように実装する。

###### 例外

なし。

##### YyskOidcUser.setIdTokenAuthoritiesメソッド

※DefaultYyskOidcUserクラスを継承することで実装される。

###### 事前条件

なし。

###### 入力情報

| 論理項目名       | 物理項目名         | データ型 | 備考 |
| --- | --- | --- | --- |
| 権限コレクション | idTokenAuthorities | String   |      |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 処理ロジック

フィールドで保持するIDトークンの権限コレクションを設定するように実装する。

###### 例外

なし。

##### YyskOidcUser.getAccessTokenAuthoritiesメソッド

※DefaultYyskOidcUserクラスを継承することで実装される。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名       | 物理項目名             | データ型                       | 備考 |
| --- | --- | --- | --- |
| 権限コレクション | accessTokenAuthorities | Collection\<GrantedAuthority\> |      |

###### 処理ロジック

フィールドで保持するアクセストークンの権限コレクションを返却するように実装する。

###### 例外

なし。

##### YyskOidcUser.setAccessTokenAuthoritiesメソッド

※DefaultYyskOidcUserクラスを継承することで実装される。

###### 事前条件

なし。

###### 入力情報

| 論理項目名       | 物理項目名             | データ型 | 備考 |
| --- | --- | --- | --- |
| 権限コレクション | accessTokenAuthorities | String   |      |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 処理ロジック

フィールドで保持するアクセストークンの権限コレクションを設定するように実装する。

###### 例外

なし。

##### YyskOidcUser.getMergedAuthoritiesメソッド

※DefaultYyskOidcUserクラスを継承することで実装される。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名       | 物理項目名        | データ型                       | 備考 |
| --- | --- | --- | --- |
| 権限コレクション | mergedAuthorities | Collection\<GrantedAuthority\> |      |

###### 処理ロジック

フィールドで保持するOPから取得した権限権限コレクションとDBから取得した権限コレクションをマージして取得するように実装する。

###### 例外

なし。

##### YyskOidcUser.getGroupsメソッド

※DefaultYyskOidcUserクラスを継承することで実装される。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| OPグループ | groups | Collection\<String\> | nullを許容しない。存在しない場合は空のコレクション（Collections#emptyList()）等を返却する。 |

###### 処理ロジック

フィールドで保持するOPグループを返却するように実装する。

###### 例外

なし。

##### YyskOidcUser.setGroupsメソッド

※DefaultYyskOidcUserクラスを継承することで実装される。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| OPグループ | groups | Collection\<String\> | nullを許容しない。存在しない場合は空のコレクション（Collections#emptyList()）等を設定する。 |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 処理ロジック

フィールドで保持するOPグループを設定するように実装する。

###### 例外

なし。

##### YyskOidcUser.getSwitchableUsernamesメソッド

※DefaultYyskOidcUserクラスを継承することで実装される。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| スイッチ可能なユーザのユーザIDのコレクション | switchableUsernames | Collection\<String\> | nullを許容しない。存在しない場合は空のコレクション（Collections#emptyList()）等を返却する。 |

###### 処理ロジック

スイッチ可能なユーザのユーザIDのコレクションを返却するように実装する。

###### 例外

なし。

#### ユーザ情報管理コンポーネントの実装

ユーザ認証ではフレームワークに認証状態を設定する際にユーザ情報が必要となる。そのユーザ情報管理コンポーネントの実装のためのYyskOidcUserServiceインタフェースで実装が必要なメソッドの一覧を以下に示す。

また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| loadUserByUsername | ユーザ名（ID）に紐づくユーザ情報を取得する。 | I | ユーザ名（ID） | username | String |
| loadUserByUsername | ユーザ名（ID）に紐づくユーザ情報を取得する。 | I | 医療機関コード | medicalInstitutionCode | String |
| loadUserByUsername | ユーザ名（ID）に紐づくユーザ情報を取得する。 | O | ユーザ情報 | oidcUser | YyskOidcUser |
| updateUser | ユーザ情報を更新する。 | I | ユーザ名（ID） | username | String |
| updateUser | ユーザ情報を更新する。 | I | 医療機関コード | medicalInstitutionCode | String |
| updateUser | ユーザ情報を更新する。 | I | OP権限 | oidcAuthorities | Collection&lt;GrantedAuthority&gt; |
| updateUser | ユーザ情報を更新する。 | I | OPユーザ情報 | oidcUser | OidcUser |
| updateUser | ユーザ情報を更新する。 | O | － | － | － |

##### YyskOidcUserService.loadUserByUsernameメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名     | 物理項目名             | データ型 | 備考             |
| --- | --- | --- | --- |
| ユーザ名（ID） | username               | String   |                  |
| 医療機関コード | medicalInstitutionCode | String   | nullを許容する。 |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ユーザ情報 | oidcUser | YyskOidcUser | nullを許容しない。（該当するユーザ情報が見つからない場合はUsernameNotFoundExceptionをスローする。） |

###### 処理ロジック

####### ユーザ情報の取得

DB等から、該当するユーザ情報を取得する。

####### ユーザ情報の生成・返却

取得したユーザ情報をもとに、YyskOidcUserの実装クラスのオブジェクトを生成する。

なお、権限のGrantedAuthorityの生成時には、[AuthorityUtils.createAuthorityList](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/authority/AuthorityUtils.html#createAuthorityList(java.lang.String...))を利用するとよいが、**"ROLE_"プレフィックスを付与することを忘れないこと。**具体例は、「[4.1.3](#ユーザ情報管理コンポーネントの実装-1)[ユーザ情報管理コンポーネントの実装](#ユーザ情報管理コンポーネントの実装-1)」を参照。

###### 例外

- [UsernameNotFoundException](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/userdetails/UsernameNotFoundException.html)

  - 該当するユーザ情報が見つからない場合にスローする。

Spring Securityが提供する例外クラスである。（org.springframework.security.core.userdetails.UsernameNotFoundException）

##### YyskOidcUserService.updateUserメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ユーザ名（ID） | username | String |  |
| 医療機関コード | medicalInstitutionCode | String | nullを許容する。 |
| OP権限 | oidcAuthorities | Collection\<GrantedAuthority\> |  |
| OPユーザ情報 | oidcUser | OidcUser |  |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 処理ロジック

DB等で保持するユーザ情報を登録・更新するように実装する。

###### 例外

なし。

#### ログイン開始API

ログインを開始するには、クライアントからソフトウェアフレームワークが提供するログイン開始エンドポイントを呼び出し、OPの認可エンドポイントにリダイレクトすることで、認可コードフローを開始する。

ログイン開始API仕様を以下に示す。

| リクエスト情報 | 値 |
| --- | --- |
| パス | ※業務APのプロパティにて、設定すること。<br>デフォルトでは"/vac/vaccination/api/v2/oauth2/authorization/pmh"となる。 |
| HTTPメソッド | GET |
| HTTPヘッダ | なし |
| リクエストボディ | なし |

| レスポンス情報 | レスポンス情報 | 値 |
| --- | --- | --- |
| HTTPステータスコード | HTTPステータスコード | 302 Found |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Location | OPの認可エンドポイントURL |

なお、認可コードフローの実現にあたっては、PMH認証基盤では、state（CSRF対策）、nonce（IDトークンリプレイ）、PKCE（認可コード横取り）による多層防御を実現している。詳細は、PMH認証基盤のログインAPIの仕様書を参照のこと。

エラー応答については、「[2.3.7](#_Ref194996060)[エラー応答](#_Ref194996060)」を参照のこと。

#### ログイン（コールバック）API

OPでの認証成功後、本システムにリダイレクトされる際、呼び出される。

ログイン（コールバック）API仕様を以下に示す。

| リクエスト情報 | 値 |
| --- | --- |
| パス | ※業務APのプロパティにて、設定すること。<br>デフォルトでは"/vac/vaccination/api/v2/login/oauth2/code/pmh"となる。 |
| HTTPメソッド | GET |
| HTTPヘッダ | なし |
| リクエストボディ | なし |

| レスポンス情報 | レスポンス情報 | 値 |
| --- | --- | --- |
| HTTPステータスコード | HTTPステータスコード | 302 Found |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Location | ※業務APのプロパティにて、設定すること。<br>成功時：OIDC認証成功URL<br>失敗時：OIDC認証失敗URL |
|  | Set-Cookie | 成功時：セッションID、セキュリティ属性など<br>失敗時：セッションID削除、Max-Age=0など |

#### ユーザ情報取得API

ログイン成功後に、認証済みユーザ情報を取得するためには、クライアントでソフトウェアフレームワーク機能のAJAXクライアントを利用し、ユーザ情報取得APIを呼び出す。

ユーザ情報取得APIの仕様を以下に示す。

| リクエスト情報 | リクエスト情報 | 値 |
| --- | --- | --- |
| パス | パス | ※業務APのプロパティにて、設定すること。<br>デフォルトでは"/vac/vaccination/api/v2/userinfo"となる。 |
| HTTPメソッド | HTTPメソッド | GET |
| リクエストボディ | リクエストボディ | －（設定不要） |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Cookie | 【セッションID】<br>※ブラウザにより自動付与されるため意識不要。 |

| レスポンス情報 | レスポンス情報 | 値 |
| --- | --- | --- |
| HTTPステータスコード | HTTPステータスコード | 200 OK |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Content-Type | application/json |
| レスポンスボディ | レスポンスボディ |  |
|  | userDetails | ユーザ情報<br>※業務コンポーネントで実装するユーザ情報取得で返却するユーザ情報。ソフトウェアフレームワークで設定したOPのユーザ情報（OidcUser）も含むため、不要プロパティを除外する。詳細は「<a href="#_Ref237434649">2.3.6</a><a href="#_Ref237434649">ユーザ情報</a>」を参照。 |

エラー応答については、「[2.3.7](#_Ref194996060)[エラー応答](#_Ref194996060)」を参照のこと。

### スイッチユーザ

#### スイッチユーザ開始API

スイッチユーザを開始するには、クライアントでソフトウェアフレームワーク機能のAJAXクライアントを利用し、サーバ側でソフトウェアフレームワークが提供するスイッチユーザ開始APIを呼び出す。

スイッチユーザ開始APIの仕様を以下に示す。

| リクエスト情報 | リクエスト情報 | 値 |
| --- | --- | --- |
| パス | パス | ※業務APのプロパティにて、設定すること。<br>デフォルトでは"/vac/vaccination/api/v2/switch-user"となる。 |
| HTTPメソッド | HTTPメソッド | POST |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Content-Type | application/json |
|  | Cookie | 【セッションID】<br>※ブラウザにより自動付与されるため意識不要。 |
| リクエストボディ | リクエストボディ |  |
|  | switchUserId | スイッチ先のユーザID |

| レスポンス情報 | レスポンス情報 | 値 |
| --- | --- | --- |
| HTTPステータスコード | HTTPステータスコード | 200 OK |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Content-Type | application/json |
|  | Set-Cookie | 【新しいセッションID】<br>※ブラウザにより自動管理されるため、意識不要。 |
| レスポンスボディ | レスポンスボディ |  |
|  | userDetails | スイッチ後のユーザ情報<br>※業務コンポーネントで実装するユーザ情報取得で返却するユーザ情報。ソフトウェアフレームワークで設定したOPのユーザ情報（OidcUser）を含むため、不要プロパティを除外する。詳細は「<a href="#_Ref237434649">2.3.6</a><a href="#_Ref237434649">ユーザ情報</a>」を参照。 |

エラー応答については、「[2.3.6](#_Ref194996060)[エラー応答](#_Ref194996060)」を参照のこと。

#### スイッチユーザ終了API

スイッチユーザを終了するには、クライアントでソフトウェアフレームワーク機能のAJAXクライアントを利用し、サーバ側でソフトウェアフレームワークが提供するスイッチユーザ終了APIを呼び出す。

スイッチユーザ終了APIの仕様を以下に示す。

| リクエスト情報 | リクエスト情報 | 値 |
| --- | --- | --- |
| パス | パス | ※業務APのプロパティにて、設定すること。<br>デフォルトでは"/vac/vaccination/api/v2/exit-switch-user"となる。 |
| HTTPメソッド | HTTPメソッド | POST |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Cookie | 【セッションID】<br>※ブラウザにより自動付与されるため意識不要。 |
| リクエストボディ | リクエストボディ | －（設定不要） |

| レスポンス情報 | レスポンス情報 | 値 |
| --- | --- | --- |
| HTTPステータスコード | HTTPステータスコード | 200 OK |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Set-Cookie | 【新しいセッションID】<br>※ブラウザにより自動管理されるため、意識不要。 |
| レスポンスボディ | レスポンスボディ | －（なし） |

エラー応答については、「[2.3.6](#_Ref194996060)[エラー応答](#_Ref194996060)」を参照のこと。

### ログアウト

#### ログアウトAPI

ログアウトするには、クライアントでソフトウェアフレームワーク機能のAJAXクライアントを利用し、サーバ側でソフトウェアフレームワークが提供するログアウトAPIを呼び出す。

ログアウトAPIの仕様を以下に示す。

| リクエスト情報 | リクエスト情報 | 値 |
| --- | --- | --- |
| パス | パス | ※業務APのプロパティにて、設定すること。<br>デフォルトでは"/vac/vaccination/api/v2/logout"となる。 |
| HTTPメソッド | HTTPメソッド | GET |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Cookie | 【セッションID】<br>※ブラウザにより自動付与されるため意識不要。 |
| リクエストボディ | リクエストボディ | －（設定不要） |

| レスポンス情報 | レスポンス情報 | 値 |
| --- | --- | --- |
| HTTPステータスコード | HTTPステータスコード | 302 Found |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Set-Cookie | 【セッションID削除】 |
|  | Location | ログアウト後のリダイレクトURL |
| レスポンスボディ | レスポンスボディ | －（なし） |

#### バックチャネルログアウトAPI

OPからの通知を受けてバックチャネルログアウトするには、OPでソフトウェアフレームワークが提供するバックチャネルログアウトAPIを呼び出すよう設定する必要がある。

バックチャネルログアウトAPIの仕様を以下に示す。

| リクエスト情報 | リクエスト情報 | 値 |
| --- | --- | --- |
| パス | パス | /logout/connect/back-channel/{registrationId}<br>※registrationIdは業務APのプロパティにて、設定すること。 |
| HTTPメソッド | HTTPメソッド | POST |
| HTTPヘッダ | HTTPヘッダ | －（なし） |
| リクエストボディ | リクエストボディ |  |
|  | logoutToken | ログアウトトークン（JWT）<br>※subまたはsidクレームを含む。 |

| レスポンス情報       | 値         |
| --- | --- |
| HTTPステータスコード | 200 OK     |
| HTTPヘッダ           | －（なし） |
| レスポンスボディ     | －（なし） |

### 認証情報取得

認証情報取得機能では、認証済みかどうかの判定や、認証済みの組織オブジェクトを取得することが可能である。本機能が提供するAPIの仕様を以下に示す。

#### YyskAuthenticationHolderクラス

YyskAuthenticationHolderを利用することで、認証済みかどうかの判定や、認証済みの組織オブジェクトを取得することが可能である。

YyskAuthenticationHolderクラスで提供するメソッドの一覧を以下に示す。\
また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| isAuthenticated | 現在処理中のリクエストにおいて、ユーザが認証済みかどうか返却する。 | I | － | － | － |
| isAuthenticated | 現在処理中のリクエストにおいて、ユーザが認証済みかどうか返却する。 | O | 認証済み判定結果 | isAuthenticated | boolean |
| getUserDetails | 認証済みのユーザ情報を取得する。 | I | － | － | － |
| getUserDetails | 認証済みのユーザ情報を取得する。 | O | 認証済みのユーザオブジェクト | userDetails | UserDetails |
| getOidcUser | 認証済みのOIDCユーザ情報を取得する。 | I | － | － | － |
| getOidcUser | 認証済みのOIDCユーザ情報を取得する。 | O | 認証済みのOIDCユーザオブジェクト | oidcUser | YyskOidcUser |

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
| 認証済み判定結果 | isAuthenticated | boolean | 認証済みの場合true、そうでない場合falseを返却する。 |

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
| 認証済みのユーザオブジェクト | userDetails | UserDetails | 未認証の場合はnullを返却する。実際の具体的なデータ型に適宜キャストして利用すること。業務コンポーネントのユーザ情報取得で実装・定義する実際の具体的なデータ型がここで取得できる。 |

###### 処理ロジック

####### 認証コンテキストの取得

認証フレームワークであるSpring Securityが提供する機能を用いて、認証コンテキストを取得する。

####### 認証済みの組織オブジェクトの返却

取得した認証コンテキストからユーザ情報オブジェクトを返却する。なお、未認証の場合はnullを返却する。

###### 例外

なし。

##### YyskAuthenticationHolder.getOidcUser()メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 認証済みのOIDCユーザオブジェクト | oidcUser | YyskOidcUser | 未認証の場合、またはOIDCユーザでない場合はnullを返却する。実際の具体的なデータ型に適宜キャストして利用すること。業務コンポーネントのユーザ情報取得で実装・定義する実際の具体的なデータ型がここで取得できる。 |

###### 処理ロジック

####### 認証コンテキストの取得

認証フレームワークであるSpring Securityが提供する機能を用いて、認証コンテキストを取得する。

####### 認証済みの組織オブジェクトの返却

取得した認証コンテキストからOIDCユーザ情報オブジェクトを返却する。なお、未認証の場合、またはOIDCユーザでない場合はnullを返却する。

###### 例外

なし。

### プロパティ／環境変数

本機能で利用可能なプロパティの一覧を以下に示す。

#### ユーザ認証・認可（PMH認証基盤）関連

| プロパティ名称 | プロパティ名称 | プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| yysk.auth.oidc | yysk.auth.oidc | yysk.auth.oidc | - | - |  |  |
|  | enabled | enabled | - | ユーザ認証・認可機能有効化フラグ | false | 同一AP資材で、環境変数によってユーザ認証を有効に切り替えたい場合に使用する。 |
|  | relyingparty | relyingparty |  | RP機能有効化フラグ | false | 同一AP資材で、環境変数によってRP機能を有効に切り替えたい場合に使用する。 |
|  | resourceserver | resourceserver |  | RS機能有効化フラグ | false | 同一AP資材で、環境変数によってRS機能を有効に切り替えたい場合に使用する。 |
|  | session-timeout | session-timeout | - | セッションタイムアウト時間 | 5m | 時間単位として、末尾に<br>m：分<br>h：時間<br>等を付与すること。<br>詳細は<a href="https://spring.pleiades.io/spring-boot/reference/features/external-config.html#features.external-config.typesafe-configuration-properties.conversion.durations">Spring Boot公式ドキュメント</a>参照。 |
|  | endpoint | endpoint | - | エンドポイント設定 |  |  |
|  |  | login-start-base-uri | - | ログイン開始APIのベースURL | /vac/vaccination/api/v2/oauth2/authorization | ベースURL + "/{registrationId}"がエンドポイントのURLとなる。 |
|  |  | login-collback-base-uri | - | ログイン（コールバック）APIのベースURI | /vac/vaccination/api/v2/login/oauth2/code/* | ベースURL + "/{registrationId}"がエンドポイントのURLとなる。 |
|  |  | user-info-url | - | ユーザ情報取得APIのURL | /vac/vaccination/api/v2/userinfo |  |
|  |  | logout-url | - | ログアウトAPIのURL | /vac/vaccination/api/v2/logout |  |
|  |  | switch-user-url | - | スイッチユーザ開始URL | /vac/vaccination/api/v2/switch-user |  |
|  |  | exit-switch-user-url | - | スイッチユーザ終了URL | /vac/vaccination/api/v2/exit-switch-user |  |
|  | redirect | redirect | - | リダイレクト設定 |  |  |
|  |  | login-success-url | ○ | 認証成功後のリダイレクトURL |  | クライアントAPのメニュー画面URL等を設定する。 |
|  |  | login-failure-url | ○ | 認証失敗後のリダイレクトURL |  | クライアントAPのエラー画面URL等を設定する。 |
|  |  | logout-success-url | ○ | OPログアウト成功後のリダイレクトURL |  | クライアントAPのログイン画面URL等を設定する。OP側のログアウト後リダイレクトURI（post-logout-redirect-uri）許可リストにも登録すること。 |
|  |  | logout-default-url | ○ | ログアウト後のリダイレクトURL |  | 未ログイン状態など、OPログアウトを実行しない場合のリダイレクトURLを設定する。 |
|  | claim | claim |  | クレーム設定 |  |  |
|  |  | business-user-id | - | 業務ユーザID | username | 業務ユーザIDのクレーム名を設定する。 |
|  |  | medical-institution-code | - | 医療機関コード | medicalInstitutionCode | 医療機関コードのクレーム名を設定する。 |
|  |  | realm-roles | - | レルムロール | realm_access.roles | レルムロールのクレーム名を設定する。 |
|  |  | client-roles | - | クライアントロール | resource_access.vaccination.roles<br>※vaccinationはクライアントID | クライアントロールのクレーム名を設定する。 |
|  |  | groups | - | グループ | group<br>※リストだが単数形なので注意 | グループのクレーム名を設定する。 |
|  | error | error | - | エラー設定 |  |  |
|  |  | return-mode | - | 返却方式 | QUERY_PARAM | エラー情報の返却方式を設定する。<br>QUREY_PARAM：クエリパラメータ<br>COOKIE：Cookie |
|  |  | cookie-name | - | Cookie名 | AUTH_ERROR | エラー情報のCookie名を設定する。 |

<span id="_Ref238540654" class="anchor"></span>

#### Spring Security OAuth2関連

Spring Security OAuth2関連の設定はSpring Securityが提供する設定に基づく。ここでは、代表的な設定を以下に示す。

設定方法の詳細は、[OAuth2 :: Spring Security - リファレンス](https://spring.pleiades.io/spring-security/reference/servlet/oauth2/)を参照のこと。

| プロパティ名称 | プロパティ名称 | プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| spring.security.oauth2 | spring.security.oauth2 | spring.security.oauth2 | - | - |  |  |
|  | client.registration.&lt;id&gt; | client.registration.&lt;id&gt; | - |  |  |  |
|  |  | client-id | ○ | OAuth2クライアントID |  | OAuth2クライアントに払い出された値を設定する。 |
|  |  | client-secret | ○ | OAuth2 クライアントシークレット |  | OAuth2クライアントに払い出された値を設定する。 |
|  |  | authorization-grant-type | ○ | 認可グラントタイプ |  | authorization_codeを設定すること。 |
|  |  | redirect-uri | ○ | リダイレクトURI |  | login-collback-base-uriに合わせてコールバックURLを設定すること。<br>{baseUrl}、{regisrationId}などの変数を利用できる。 |
|  |  | scope | ○ | OAuth2スコープ |  | openidを含めること。 |
|  | client.provider.&lt;id&gt; | client.provider.&lt;id&gt; | - |  |  |  |
|  |  | issuer-uri | ○ | OPのissuer URI |  | OPのissuer URIを設定する。 |
|  |  | user-name-attribute | ○ | OPのユーザ名 | sub | OPのユーザ名として扱う項目を設定する。PMH認証基盤のユーザ名（username）を設定すること。 |
|  | resourceserver.jwt | resourceserver.jwt | - |  |  |  |
|  |  | issuer-uri | ○ | リソースサーバの JWT検証用issuer URI |  | OPのissuer URIを設定する。クライアントと同じ値を設定すること。 |

<span id="_Toc186114570" class="anchor"></span>

## 利用例

本機能の利用例を以下に示す。

### ユーザ認証・認可の設定

#### 必要なBeanの定義

```
import jp.or.kkh.yysk.fw.web.auth.common.HttpStatusAccessDeniedHandler;
import jp.or.kkh.yysk.fw.web.auth.oidc.YyskOidcAuthRelyingPartyHttpConfigurer;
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
    SecurityFilterChain oidcChain(HttpSecurity http) {  // (1)
        http
            .securityMatcher(
                "/vac/vaccination/api/v2/**",
                "/logout/connect/back-channel/**")
            // SPA向けのSpring SecurityのCSRF対策（CSRFトークンチェック）を有効化する。
            .csrf(CsrfConfigurer::spa)                  // (2)
            // フロントエンドからのクロスオリジンリクエストを許可するCORSの設定
            .cors(cors -> cors.configurationSource(corsConfigurationSource()))
            // 意図せずにセッションが作成されるのを防ぐため、リクエストキャッシュは無効化
            .requestCache(RequestCacheConfigurer::disable)
            // エラーハンドリングの設定
            .exceptionHandling(ex -> ex
                .authenticationEntryPoint(new HttpStatusEntryPoint(HttpStatus.UNAUTHORIZED))
                .accessDeniedHandler(new HttpStatusAccessDeniedHandler(HttpStatus.FORBIDDEN))
            )
            // ユーザ認証・認可（Relying Party）の設定
            .with(YyskOidcAuthRelyingPartyHttpConfigurer.get(), Customizer.withDefaults())      // (3)
            // ユーザ認証・認可（Resource Server）の設定
            .with(YyskOidcAuthResourceServerHttpConfigurer.get(), Customizer.withDefaults())    // (4)
            // 認可ルールの設定
            .authorizeHttpRequests(auth -> auth     // (5)
                // OIDC スイッチユーザ: 開始は ADMIN のみ、終了は認証済みユーザなら可
                .requestMatchers("/vac/vaccination/api/v2/switch-user").hasRole("ADMIN")
                // (6) VACCINATIONのみ可
                .requestMatchers("/vac/vaccination/api/v2/a0101/**").hasRole("VACCINATION")
                // その他のエンドポイントは認証が必要
                .anyRequest().authenticated());
        return http.build();    // (7)
    }

    @Bean
    CorsConfigurationSource corsConfigurationSource() {
        CorsConfiguration config = new CorsConfiguration();
        config.setAllowedOrigins(List.of(frontendOrigin));
        config.setAllowCredentials(true);
        config.setAllowedMethods(List.of("GET", "POST", "PUT", "DELETE", "OPTIONS"));
        config.setAllowedHeaders(List.of(
            "Authorization",
            "Content-Type",
            "X-CSRF-TOKEN",
            "X-XSRF-TOKEN"));
        config.setExposedHeaders(List.of("Set-Cookie"));

        UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/**", config);
        return source;
    }
}
```

1)  アプリケーションのConfigクラスで、SecurityFilterChainのBean定義を行うメソッドを定義する。

2)  CSRF対策やエラー応答の設定など、ユーザ認証・認可に必要な設定を行う。

3)  Relying Party機能を利用する場合、HttpSecurityのwithメソッドを用いて、ユーザ認証・認可（Relying Party）の有効化設定を行う。

4)  Resource Server機能を利用する場合、HttpSecurityのwithメソッドを用いて、ユーザ認証・認可（Resource Server）の有効化設定を行う。

5)  各エンドポイントに対する認可設定を行う。\
    認可が必要なエンドポイントの設定は、Spring Securityに対して直接設定を行う。具体的な設定方法や設定例は、Spring Securityの公式ドキュメントを参照のこと。[Spring Security -Authorize HttpServletRequests](https://docs.spring.io/spring-security/reference/servlet/authorization/authorize-http-requests.html)

また、TERASOLUNA Server Frameworkからもドキュメントが提供されているため、必要に応じて*、*以下の開発ガイドラインを参照すると良い。

[9.3. 認可 — TERASOLUNA Server Framework for Java (5.x) Development Guideline 5.9.0.RELEASE documentation](https://terasolunaorg.github.io/guideline/current/ja/Security/Authorization.html#web)

6)  ロールの指定には、hasRole(ロール名)のメソッドを利用すること。hasRoleメソッドでは**UserDetailsのgetAuthoritiesで返却する全てのGrantedAuthorityに"ROLE_"のプレフィックスを付与しないと動作しない。**（hasRole("権限名")＝hasAuthority(ROLE_権限名)となる。）

7)  http.build()メソッドを呼び出して、SecurityFilterChainを返却する。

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
    @Transactional
    public void updateUser(String username, String medicalInstitutionCode,
        Collection<GrantedAuthority> oidcAuthorities, OidcUser oidcUser) {

        // OPからユーザ情報を取得する
        String email = oidcUser.getEmail();             // (9)
        String familyName = oidcUser.getFamilyName();
        String givenName = oidcUser.getGivenName();

        // 医療機関等を登録・更新する
        MedInst medInst = medInstRepository.findById(username);
        if (medInst == null) {
            medInst = new MedInst();
            medInst.setUserId(username);
            medInst.setMedicalInstitutionCode(medicalInstitutionCode);
            medInst.setAuthorities(Collection.emptyList());
        }
        medInst.setEmail(email);
        medInst.setFamilyName(familyName);
        medInst.setGivenName(givenName);
        medInstRepository.upsert(medInst);              // (10)
    }
}
```

1)  ユーザ認証が有効な場合にのみBean定義されるように、@ConditionalOnPropertyアノテーションを設定する。

2)  @Serviceアノテーションを付与し、Bean定義されるように設定する。

3)  YyskOidcUserServiceをimplementsする。

4)  YyskOidcUserService#loadUserByUsernameメソッドをオーバライドして、実装する。

5)  引数のユーザ名（ID）に合致するユーザが見つからなかった場合は、nullを返却するのではなく、UsernamePasswordNotFoundExceptionをスローする。

6)  Authority（権限）を設定する。Authority（権限）であるため、この際には**"ROLE_"プレフィックスが必要**となる。

7)  引数のユーザ名（ID）に合致するユーザが見つかった場合は、YyskOidcUserを実装したユーザオブジェクトを生成して返却する。

8)  YyskOidcUserService#updateUserメソッドをオーバライドして、実装する。

9)  OPから取得したユーザ情報（[OidcUser](https://spring.pleiades.io/spring-security/reference/api/java/org/springframework/security/oauth2/core/oidc/user/OidcUser.html)）がimplementsしている[IdTokenClaimAccessor](https://spring.pleiades.io/spring-security/reference/api/java/org/springframework/security/oauth2/core/oidc/IdTokenClaimAccessor.html)および[StandardClaimAccessor](https://spring.pleiades.io/spring-security/reference/api/java/org/springframework/security/oauth2/core/oidc/StandardClaimAccessor.html)を利用して、更新に必要なユーザ情報を取得する。

10) 必要に応じてDBのユーザ情報を登録・更新する。

#### 認証成功時処理／認証失敗時処理の実装

##### 認証成功時処理

```
import jp.or.kkh.yysk.fw.common.logging.ApplicationLogger;
import jp.or.kkh.yysk.fw.common.logging.LoggerFactory;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.ApplicationListener;
import org.springframework.security.authentication.event.InteractiveAuthenticationSuccessEvent;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.oauth2.core.oidc.user.OidcUser;
import org.springframework.stereotype.Component;

@Slf4j
@Component  // (1)
public class AuthenticationSuccessListener implements
    ApplicationListener<InteractiveAuthenticationSuccessEvent> {    // (2)

    private final ApplicationLogger appLogger = LoggerFactory.getApplicationLogger(log);

    @Override
    public void onApplicationEvent(InteractiveAuthenticationSuccessEvent event) {
        // 認証に成功したユーザ情報を取得
        Authentication authentication = event.getAuthentication();
        Object principal = authentication.getPrincipal();

        // デフォルトは認証情報のname
        String user = authentication.getName();

        if (principal instanceof OidcUser oidcUser) {                       // (3)
            // OidcUserを取得できた場合、OidcUserのname (user-name-attributeで指定したクレームの値)
            user = oidcUser.getName();
        } else if (principal instanceof UserDetails userDetails) {
            // UserDetailsを取得できた場合、UserDetailsのusername
            user = userDetails.getUsername();
        }

        // 必要に応じて、認証成功時の処理を実行
        // 例：認証失敗履歴の無効化、ログイン履歴の記録など。
        appLogger.debug("Authentication successful for user: {}", user);    // (4)
    }
}
```

1)  @Componentアノテーションを付与し、Bean定義されるように設定する。

2)  ApplicationListener\<InteractiveAuthenticationSuccessEvent\>を実装する。

3)  認証に成功したユーザ情報（OidcUser/UserDetails）を取得する。\
    認証成功時は、OidcUser/UserDetailsが取得できるため、キャストして取得する

4)  認証成功時に実施したい処理を定義する。

##### 認証失敗時処理

```
package jp.or.kkh.yysk.domain.service.shared;

import jp.or.kkh.yysk.fw.common.logging.ApplicationLogger;
import jp.or.kkh.yysk.fw.common.logging.LoggerFactory;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.ApplicationListener;
import org.springframework.security.authentication.event.AbstractAuthenticationFailureEvent;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.oauth2.core.oidc.user.OidcUser;
import org.springframework.stereotype.Component;

@Slf4j
@Component      // (1)
public class AuthenticationFailureListener implements
    ApplicationListener<AbstractAuthenticationFailureEvent> {   // (2)

    private final ApplicationLogger appLogger = LoggerFactory.getApplicationLogger(log);

    @Override
    public void onApplicationEvent(AbstractAuthenticationFailureEvent event) {
        // 認証に失敗したユーザ情報を取得
        Authentication authentication = event.getAuthentication();
        Object principal = authentication.getPrincipal();

        // デフォルトは認証情報のname
        String user = authentication.getName();

        if (principal instanceof OidcUser oidcUser) {                       // (3)
            // OidcUserを取得できた場合、OidcUserのname (user-name-attributeで指定したクレームの値)
            user = oidcUser.getName();
        } else if (principal instanceof UserDetails userDetails) {
            // UserDetailsを取得できた場合、UserDetailsのusername
            user = userDetails.getUsername();
        } else if (principal instanceof String username) {
            // principalがStringの場合、そのまま使用
            user = username;
        }

        // 必要に応じて、認証失敗時の処理を実行
        // 例：認証失敗履歴の記録など。
        appLogger.debug("Authentication failed for user: {}", user);        // (4)
    }
}
```

1)  @Componentアノテーションを付与し、Bean定義されるように設定する。

2)  ApplicationListener\<AbstractAuthenticationFailureEvent\>を実装する。

3)  認証に失敗したユーザ情報を取得する。\
    認証失敗時は、OidcUser/UserDetailsを取得できない場合もあるため、必要に応じてStringもしくはAuthentication.getName()を取得する。

4)  認証失敗時に実施したい処理を定義する。

#### ユーザ認証・認可機能有効化フラグの設定

以下の値をAP実行環境の環境変数として設定し、ユーザ認証・認可機能を有効化する。

```
YYSK_AUTH_OIDC_ENABLED=true
YYSK_AUTH_OIDC_RELYINGPARTY=true
YYSK_AUTH_OIDC_RESOURCESERVER=true
```

### 認証（ログイン）・認可

本機能はWebAPI呼び出しのため、利用例として以下にHTTP電文を示す。ここに示すような電文をクライアントで生成し、WebAPIを呼び出すこと。

#### ログイン開始

ログインフローを開始する場合、以下のURLにリダイレクトする。

■リクエスト電文

```
GET /vac/vaccination/api/v2/oauth2/authorization/pmh HTTP/1.1
Host: localhost:8080
User-Agent: Mozilla/5.0
Accept: */*
```

■レスポンス電文

```
HTTP/1.1 302 Found
Location: http://localhost:8180/realms/pmh/protocol/openid-connect/auth?response_type=code&client_id=<client-id>&redirect_uri=<redirect-uri>&scope=openid&state=<state>&code_challenge=<code-challenge>&code_challenge_method=S256
```

LocationのURLにリダイレクトし、OPでユーザ認証を完了する。

認証完了後、OPは以下のコールバックURLへリダイレクトする。

OPのログイン画面でのユーザ操作はブラウザとOP間で完結するため、電文例に含めない。

#### ログイン（コールバック）

OPでユーザ認証が完了すると、以下のURLへリダイレクトされる。

ログイン（コールバック）APIは、保存済みの認可リクエストとstateを照合し、OPのトークンエンドポイントからトークンを取得した後、ユーザ情報を解決してDBにセッションを作成する。

■リクエスト電文

```
GET /vac/vaccination/api/v2/login/oauth2/code/pmh?code=<authorization-code>&state=<state>&session_state=<session-state>&iss=<issuer-url> HTTP/1.1
Host: localhost:8080
User-Agent: Mozilla/5.0
Accept: */*
```

■レスポンス電文

```
HTTP/1.1 302 Found
Location: http://localhost:5173/oidc/callback
Set-Cookie: SESSION=<session-id>; Path=/; Secure; HttpOnly; SameSite=Strict
```

#### ユーザ情報取得

コールバックのレスポンスで発行されたセッションID（Cookie）を付与し、ユーザ情報取得APIを呼び出す。

■リクエスト電文

```
GET /vac/vaccination/api/v2/userinfo HTTP/1.1
Host: localhost:8080
User-Agent: Mozilla/5.0
Accept: */*
Cookie: SESSION=<session-id>
```

■レスポンス電文

```
HTTP/1.1 200 OK
X-Content-Type-Options: nosniff
Cache-Control: no-cache, no-store, max-age=0, must-revalidate
Pragma: no-cache
Expires: 0
Content-Type: application/json
Transfer-Encoding: chunked

{"userDetails":{"userId":"mediuser0000001","authorities":[{"authority":"ROLE_USER"},{"authority":"ROLE_MEDICAL_INSTITUTE"}],"switchableUserIds":[]}}
```

### スイッチユーザ

#### スイッチユーザ開始

本機能はWebAPI呼び出しのため、利用例として以下にHTTP電文を示す。ここに示すような電文をクライアントで生成し、WebAPIを呼び出すこと。

■リクエスト電文

```
POST /vac/vaccination/api/v2/switch-user HTTP/1.1
Host: localhost:8080
User-Agent: Mozilla/5.0
Accept: */*
Cookie: SESSION=<session-id>
Content-Type: application/json
Content-Length: 34

{"switchUserId":"mediuser0000001"}
```

■レスポンス電文

```
HTTP/1.1 200 OK
X-Content-Type-Options: nosniff
Cache-Control: no-cache, no-store, max-age=0, must-revalidate
Pragma: no-cache
Expires: 0
Content-Type: application/json
Transfer-Encoding: chunked

{"userDetails":{"userId":"mediuser0000001","authorities":[{"authority":"ROLE_USER"},{"authority":"ROLE_MEDICAL_INSTITUTE"}],"switchableUserIds":[]}}
```

#### スイッチユーザ終了

本機能はWebAPI呼び出しのため、利用例として以下にHTTP電文を示す。ここに示すような電文をクライアントで生成し、WebAPIを呼び出すこと。

■リクエスト電文

```
POST /vac/vaccination/api/v2/exit-switch-user HTTP/1.1
Host: localhost:8080
User-Agent: Mozilla/5.0
Accept: */*
Cookie: SESSION=<session-id>
```

■レスポンス電文

```
HTTP/1.1 200 OK
X-Content-Type-Options: nosniff
Cache-Control: no-cache, no-store, max-age=0, must-revalidate
Pragma: no-cache
Expires: 0
Content-Type: application/json
Transfer-Encoding: chunked

{"userDetails":{"userId":"mediuser0000001","authorities":[{"authority":"ROLE_USER"},{"authority":"ROLE_MEDICAL_INSTITUTE"}],"switchableUserIds":[]}}
```

### ログアウト

本機能はWebAPI呼び出しのため、利用例として以下にHTTP電文を示す。ここに示すような電文をクライアントで生成し、WebAPIを呼び出すこと。

■リクエスト電文

```
GET /vac/vaccination/api/v2/logout HTTP/1.1
Host: localhost:8080
User-Agent: Mozilla/5.0
Accept: */*
Cookie: SESSION=<session-id>
```

■レスポンス電文

```
HTTP/1.1 302
Location: http://localhost:8180/realms/pmh/protocol/openid-connect/logout?post_logout_redirect_uri=<redirect-uri>&id_token_hint=<id-token>
Set-Cookie: SESSION=; Max-Age=0; Expires=<unix-epoc>; Path=/; Secure; HttpOnly; SameSite=Strict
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

1)  YyskAuthenticationHolder#getOidcUserメソッドを利用して、YyskOidcUserオブジェクトを取得する。

2)  YyskOidcUserを期待する具体的な型に変換する。\
    この例では、MedicalInstituteOidcUserのみを期待しており、そうでない場合はシステム例外をスローする処理としている。

3)  変換したYyskOidcUserから、ユーザ名（ID）などの必要な情報を取得する。

4)  この例では、単に取得したユーザ名（ID）・医療機関コード・グループをレスポンスとして返却しているが、ビジネスロジック中で認証済みのユーザやユーザが所属する医療機関・グループのDBテーブルのレコードのみアクセスするといった検索条件にも利用できる。

## その他

### システム基盤とのインタフェース

#### 認証機能有効化設定

予予オンラインAPは、複数のアクターに対して個別にコンテナを起動してサービス提供を行うが、アクターごとに認証方式が異なるため、予予オンラインAPであってもコンテナごとに認証機能の有効/無効を切り替えられるようにする必要がある。

そのため、ユーザ認証・認可機能は、環境変数（アプリケーションプロパティ）で、認証機能の有効/無効の切り替えができるよう機能を提供する。これにより、同一AP資材（JAR、コンテナイメージ）を利用していても、環境変数によってユーザ認証・認可機能の有効/無効の切り替えが可能になる。

環境変数によってユーザ認証・認可機能の有効/無効を切り替えるには、以下の通り設定する。この環境変数を設定した状態でアプリケーションを起動すれば、ユーザ認証・認可機能は有効となる。

| キー                          | 値   |
| --- | --- |
| YYSK_AUTH_OIDC_ENABLED        | true |
| YYSK_AUTH_OIDC_RELYINGPARTY   | true |
| YYSK_AUTH_OIDC_RESOURCESERVER | true |

#### OPの接続情報

本システムでは、OIDCに準拠したOPとしてPMH認証基盤を利用する。

「[3.5.2](#_Ref238540654)[Spring Security OAuth2関連](#_Ref238540654)」のOPの接続情報のプロパティについて、OPから払い出されるOAuth2クライアントシークレットは、OPが本システムをクライアント認証する際の機密情報であるため、SSMパラメータストアのSecureStringで外部管理する。

それ以外のOAuth2関連の設定は、Systems Managers Parameter Store(SSMパラメータストア)の通常のStringを使って、プロパティを外部管理し、APへ受け渡す必要がある。

SSMパラメータストアからAPへの読み込みは「FW_J_COMMON_08_プロパティ管理」機能の「[Spring Cloud for AWSのParameter Store統合機能](https://docs.awspring.io/spring-cloud-aws/docs/3.3.0/reference/html/index.html#spring-cloud-aws-parameter-store)」により実施する。

| 論理名 | SSMパラメータストアのパラメータ名 | データ型 |
| --- | --- | --- |
| OAuth2クライアントID | /(ベースパス)/spring.security.oauth2.client.registration.\<id\>.client-id | String |
| OAuth2クライアントシークレット | /(ベースパス)/spring.security.oauth2.client.registration.\<id\>.client-secret | SecureString |
| OPのissuerURI | /(ベースパス)/spring.security.oauth2.client.provider.\<id\>.issuer-uri | String |
| リソースサーバのJWT検証用URI | /(ベースパス)/spring.security.oauth2.resrouceserver.jwt.issuer-uri | String |

また、OPからリダイレクトされる本システムのURLについて、事前にOPに登録するため、PMH認証基盤に連携する必要がある。

「[3.5.1](#ユーザ認証認可pmh認証基盤関連)[ユーザ認証・認可（PMH認証基盤）関連](#ユーザ認証認可pmh認証基盤関連)」にてURLを設定した後、以下URLをPMH認証基盤に連携すること。

| 連携対象 | URL |
| --- | --- |
| ログイン（コールバック） | ログイン（コールバック）APIのベースURI＋"/{registrationId}" |
| ログアウト（リダイレクト） | OPログアウト後のリダイレクトURI |
| バックチャネルログアウト | /logout/connect/back-channel/{registrationId} |

### 利用するDBテーブル

ソフトウェアフレームワーク機能から直接利用するテーブルは以下の通り。

業務APで実装するユーザ情報取得・更新機能では、アカウントマスタ等の各テーブルにアクセスする。

利用するテーブルの一覧を以下に示す。

| テーブル名（論理） | テーブル名（物理） | 説明 |
| --- | --- | --- |
| ユーザセッション | t_user_session | ユーザ認証で利用するユーザセッション情報を管理するテーブル。 |
| 認可リクエスト | oauth2_authorization_request | 認可フロー中のOAuth2AuthorizationRequestを一時保存するテーブル。 |
| 認証コンテキスト | oauth2_authentication_context | セッション復元時のOAuth2AuthenticationToken再構築に必要なIDトークンを管理するテーブル。 |
| 認可済クライアント | oauth2_authorized_client | アクセストークン・リフレッシュトークンを管理するテーブル。（Spring Security標準テーブル） |

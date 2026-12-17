# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_15：ユーザ管理／認証／認可）

## 機能概要

### 概要

管理者Web（React／TypeScript）を利用する協会職員が、Javaバックエンド（Spring Boot／ECS）の業務APIを呼び出す際の、アカウントの管理・認証・認可を実現する共通機能を提供する。

本機能は、次の方針で構成する。

- 認証は、Amazon Cognito（管理者Web用User Pool）に委譲する。ID・パスワードの確認は、Cognitoの認証画面で行う。セルフサインアップは無効とする。
- APIサーバ（ECS）は、OIDCの認可コードフローにおけるRelying Party（以降、RP）として動作する。Spring SecurityのOAuth2 Login機能でCognitoと連携し、認証結果（IDトークン）を検証した後に、サーバ側セッションを確立する。
- セッション情報は、ECSタスク間で共有するデータストア（Aurora PostgreSQL）に保存する。ブラウザには、HttpOnlyのセッションCookieのみを設定する。トークンは、ブラウザ（JavaScript）に渡さない。
- 業務API要求では、CookieのセッションIDに対応するセッションを取得し、有効性を確認して、利用者を特定する。CSRF対策として、更新系の要求にCSRFトークンを必須とする。
- API Gatewayは使用しない。API受付はALBとし、ALBのCognito認証連携機能は利用しない。ALBは要求・応答の転送のみを担当する。
- 本機能は、利用者の特定（認証）までを行う。API・対象データに対する権限の判定（業務認可）は、業務APが、データストア（Aurora PostgreSQL）の権限・対象データの属性に基づいて行う。ロールは、Cognitoのグループでは管理しない。
- アカウント管理（作成・取得・一覧取得・利用停止／有効化・削除・強制サインアウト）のため、Cognito Admin APIの呼び出しを共通化して提供する。利用停止・削除・強制サインアウトでは、対象アカウントのサーバ側セッションも無効化する。
- 認証情報（パスワード等）の暗号化保管は、Cognitoに委譲する。APおよびAuroraでは、認証情報を保持しない。

本機能の全体構成を以下に示す。

```mermaid
flowchart LR
    Admin["管理者Web<br>（React／TypeScript）"]

    subgraph AWS["AWS"]
        ALB["API受付（ALB）"]
        Cognito["Amazon Cognito<br>管理者Web用User Pool"]
        subgraph ECS["ECS（Java／Spring Boot）"]
            Fw["ユーザ管理／認証／認可SWFW"]
            Biz["業務AP"]
        end
        Aurora[("Aurora PostgreSQL<br>セッション・業務データ")]
    end

    Admin -->|"ログイン開始・業務API<br>（セッションCookie）"| ALB
    ALB -->|"転送"| Fw
    Admin -->|"利用者認証（認証画面）"| Cognito
    Fw -->|"トークン取得（認可コード）"| Cognito
    Fw -->|"セッションの保存・取得"| Aurora
    Fw -->|"利用者の情報"| Biz
    Biz -->|"権限・対象データの属性"| Aurora
    Biz -->|"アカウント管理"| Fw
    Fw -->|"Cognito Admin API"| Cognito
```

構成要素ごとの責務と、情報の正本を以下に示す。

| 構成要素 | 責務 | 正本として保持する情報 |
| --- | --- | --- |
| 管理者Web | ログイン操作の開始（画面遷移）、CSRFトークンの付与、認証状態の確認 | なし（トークンを保持しない） |
| API受付（ALB） | 要求・応答の転送。認証・認可は行わない。 | なし |
| ユーザ管理／認証／認可SWFW（本機能） | OIDCログイン、IDトークンの検証、セッションの確立・確認・破棄、CSRF検証、HTTPステータスコード（共通）401／403応答、Cognito Admin APIの呼び出し | セッション（Aurora） |
| 業務AP | 対象データに対する権限の判定、承認フローの実現、業務ユーザIDの管理 | 権限・対象データの属性、アカウントの業務属性（Aurora） |
| Amazon Cognito | 認証（ID・パスワード）、IDトークンの発行、アカウントの状態（有効／利用停止）の管理 | 認証情報、利用停止状態 |

### API一覧

認証・認可の処理は、ソフトウェアフレームワークで透過的に実施する。ログイン・ログアウト等のための、本機能が提供するWeb APIの一覧を以下に示す。

- Web API

| WebAPI名 | HTTPメソッド | リクエスト | レスポンス | 説明 |
| --- | --- | --- | --- | --- |
| ログイン開始 | GET | なし | HTTPステータスコード<br>・302 Found<br>ヘッダ<br>・Location（Cognitoの認可エンドポイント）<br>・Set-Cookie（認可リクエスト保持用のセッション） | 認可リクエスト（`state`・`nonce`・PKCE）を生成し、Cognitoの認証画面へ誘導する。パス：`/admin/api/v1/auth/login/cognito` |
| ログイン（コールバック） | GET | パラメータ<br>・code<br>・state | HTTPステータスコード<br>・302 Found<br>ヘッダ<br>・Location（ログイン後の遷移先）<br>・Set-Cookie（セッションCookie） | Cognitoでの認証成功後に、ブラウザがリダイレクトされて呼び出す。認可コードをトークンに交換し、IDトークンを検証してセッションを確立する。パス：`/admin/api/v1/auth/callback/cognito` |
| 認証済みユーザ情報取得 | GET | ヘッダ<br>・Cookie（セッション） | HTTPステータスコード<br>・200 または 401<br>ボディ<br>・ユーザ情報 | セッションが有効かどうかの確認と、認証済みユーザの情報の取得を行う。パス：`/admin/api/v1/auth/me` |
| CSRFトークン取得 | GET | ヘッダ<br>・Cookie（セッション） | HTTPステータスコード<br>・200 または 401<br>ボディ<br>・CSRFトークン | 更新系の要求に付与するCSRFトークンを取得する。パス：`/admin/api/v1/auth/csrf` |
| ログアウト | POST | ヘッダ<br>・Cookie（セッション）<br>・X-CSRF-TOKEN | HTTPステータスコード<br>・200<br>ボディ<br>・Cognitoのログアウト先のURL | セッションを破棄する。管理者Webは、応答のURLへ画面遷移し、Cognito側のセッションも終了させる。パス：`/admin/api/v1/auth/logout` |

本機能が提供するプログラミングAPI（Javaコードから直接呼び出すAPI）の一覧を以下に示す。

- プログラミングAPI

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 認証済み判定 | KenpoAppAuthenticationHolder.isAuthenticated() | 現在処理中のリクエストが認証済みかどうかを返却する。 |
| 認証・認可コンテキスト取得 | KenpoAppAuthenticationHolder.getAuthContext() | セッションに保持された、認証済みユーザの情報（IDトークンのクレームから生成）を取得する。 |
| ユーザのセッション無効化 | KenpoAppUserSessionService.invalidateSessions(String username) | 指定したユーザのサーバ側セッションを、すべて無効化する。 |
| アカウントの作成 | KenpoAppCognitoUserAdminService.createUser(String username, String email) | アカウントを作成する。 |
| アカウントの取得 | KenpoAppCognitoUserAdminService.getUser(String username) | アカウントの最新の状態（有効／利用停止）を取得する。 |
| アカウントの一覧取得 | KenpoAppCognitoUserAdminService.listUsers() | アカウントの一覧を取得する。 |
| アカウントの有効化・利用停止 | KenpoAppCognitoUserAdminService.setEnabled(String username, boolean enabled) | アカウントを有効化、または利用停止にする。利用停止の場合は、セッションも無効化する。 |
| アカウントの削除 | KenpoAppCognitoUserAdminService.deleteUser(String username) | アカウントを削除し、セッションも無効化する。 |
| 強制サインアウト | KenpoAppCognitoUserAdminService.signOutUser(String username) | Cognito側のセッションとリフレッシュトークンを無効化し、サーバ側セッションも無効化する。 |
| 認証・認可の設定 | KenpoAppCognitoAuthHttpConfigurer.get() | Spring Securityに、OIDCログイン・セッション・CSRF・ログアウト・エラー応答を設定する。 |

URLごとの認可の設定は、Spring Securityに対して直接設定する。設定方法は、Spring Securityの公式ドキュメントを参照のこと。

- [Spring Security - Authorize HttpServletRequests](https://docs.spring.io/spring-security/reference/servlet/authorization/authorize-http-requests.html)

### 実装が必要な業務コンポーネント

本機能を利用するにあたり、以下の業務コンポーネントについて別途実装が必要となる。

| コンポーネント名（論理） | コンポーネント名（物理）<br>（提供するインタフェースの物理名） | 説明 |
| --- | --- | --- |
| セキュリティ設定 | SecurityFilterChain | Spring Securityに対するセキュリティ設定を行う。認証・認可の有効化設定と、URLごとの認可設定（認証が必要なURL、認証不要なURL）を定義する。詳細は、後述の利用例を参照のこと。 |
| 業務認可（権限・対象データの確認） | ― | DBから、利用者の権限と対象データの属性を取得し、API・対象データに対する権限を判定する。権限不足の場合は、業務処理を実行せず、認可エラー（HTTPステータスコード403）とする。本機能は提供しない。 |
| 業務ユーザIDの管理 | ― | Cognitoの`iss`と`sub`の組合せと、業務ユーザIDの紐付けを管理する処理。メールアドレスは紐付けのキーに使用しない。 |
| ログイン完了時処理 | ApplicationListener&lt;KenpoAppLoginCompletedEvent&gt; | ログイン完了時（認証成功時）の処理。最終ログイン日時の更新などを想定している。実装は任意であり、実装しなくても認証・認可は動作する。 |
| アカウント管理業務 | ― | アカウントの作成・利用停止・削除を行う業務API。`KenpoAppCognitoUserAdminService`を呼び出して実装する。呼び出し元の権限の確認と、最後のアカウント管理権限を持つユーザを削除・利用停止にさせない等の業務ルールは、業務側で実装する。 |
| 承認フロー | ― | 権限変更などの特権操作に対する承認ワークフロー。業務APで実現するものとし、本機能では提供しない。 |
| 権限レビュー・自動失効 | ― | 定期的な権限レビューと、不要権限の自動失効（利用停止、削除、DBの権限の剥奪など）を行う処理。業務APで実装し、本機能では提供しない。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| spring-boot-starter-security | Spring Framework、Spring Bootを利用したアプリケーションで認証・認可・セキュリティ対策機能を実現するためのフレームワークおよびライブラリ。CSRF対策を含む。 |
| spring-boot-starter-security-oauth2-client | Spring Framework、Spring Bootを利用したアプリケーションで、OAuth 2.0／OIDCのクライアント（RP）機能を使用するためのフレームワークおよびライブラリ。OAuth2 Login（認可コードフロー）と、IDトークンの検証に利用する。 |
| spring-session-jdbc | Spring Sessionのうち、セッションをJDBC（RDB）に保存する実装。ECSタスク間でセッションを共有するために利用する。 |
| software.amazon.awssdk: cognitoidentityprovider | AWS SDK for Java v2のCognito User Pools用クライアント。アカウント管理のCognito Admin APIの呼び出しに利用する。 |

### コンポーネント構成

本機能を構成するコンポーネントの構成図と一覧を以下に示す。

- コンポーネント図

  ```mermaid
  flowchart TB
      subgraph INIT["初期設定"]
          Configurer["KenpoAppCognitoAuthHttpConfigurer"]:::impl
          Props["KenpoAppCognitoAuthProperties"]:::impl
          AuthConfig["KenpoAppCognitoAuthConfig"]:::impl
          TokenUseVal["KenpoAppCognitoTokenUseValidator"]:::impl
      end

      subgraph LOGIN["ログイン"]
          AuthzRedirect["OAuth2AuthorizationRequestRedirectFilter"]:::lib
          LoginFilter["OAuth2LoginAuthenticationFilter"]:::lib
          OidcUserSvc["KenpoAppCognitoOidcUserService"]:::impl
          OidcUser["KenpoAppCognitoOidcUser"]:::impl
          SuccessHandler["KenpoAppAuthenticationSuccessHandler"]:::impl
          FailureHandler["KenpoAppAuthenticationFailureHandler"]:::impl
          LoginEvent["KenpoAppLoginCompletedEvent"]:::impl
          LoginListener("（ログイン完了時処理）"):::biz
      end

      subgraph SESSION["セッション"]
          SessionFilter["SessionRepositoryFilter"]:::lib
          SessionRepo["JdbcIndexedSessionRepository"]:::lib
          TimeoutFilter["KenpoAppSessionTimeoutFilter"]:::impl
          UserSessionSvc["KenpoAppUserSessionService"]:::impl
      end

      subgraph REQ["通常リクエスト"]
          CtxFilter["SecurityContextHolderFilter"]:::lib
          CsrfFilter["CsrfFilter"]:::lib
          ExFilter["ExceptionTranslationFilter"]:::lib
          AuthzFilter["AuthorizationFilter"]:::lib
          Controller("（業務RestController）"):::biz
          Holder["KenpoAppAuthenticationHolder"]:::impl
          AuthCtx["KenpoAppAuthContext"]:::impl
          EntryPoint["HttpStatusEntryPoint"]:::lib
          DeniedHandler["HttpStatusAccessDeniedHandler"]:::impl
          AuthApi["KenpoAppAuthController"]:::impl
      end

      subgraph LOGOUT["ログアウト"]
          LogoutFilter["LogoutFilter"]:::lib
          LogoutHandler["SecurityContextLogoutHandler"]:::lib
          LogoutSuccess["KenpoAppCognitoLogoutSuccessHandler"]:::impl
      end

      subgraph ADMIN["アカウント管理"]
          AdminSvcIf["KenpoAppCognitoUserAdminService"]:::impl
          AdminSvc["DefaultKenpoAppCognitoUserAdminService"]:::impl
          UserInfo["KenpoAppCognitoUserInfo"]:::impl
          AdminEx["KenpoAppCognitoUserAdminException"]:::impl
          CogClient["CognitoIdentityProviderClient"]:::lib
          BizAdmin("（アカウント管理業務）"):::biz
      end

      Cognito[("Amazon Cognito")]:::lib
      DB[("Aurora PostgreSQL")]:::lib

      Configurer --> Props
      Configurer --> AuthConfig
      AuthConfig --> TokenUseVal

      AuthzRedirect --> Cognito
      LoginFilter --> Cognito
      LoginFilter --> OidcUserSvc
      OidcUserSvc --> OidcUser
      LoginFilter --> SuccessHandler
      LoginFilter --> FailureHandler
      SuccessHandler --> LoginEvent
      LoginEvent --> LoginListener

      SessionFilter --> SessionRepo
      SessionRepo --> DB
      TimeoutFilter --> SessionFilter
      UserSessionSvc --> SessionRepo

      CtxFilter --> SessionFilter
      CtxFilter --> CsrfFilter
      CsrfFilter --> ExFilter
      ExFilter --> AuthzFilter
      ExFilter --> EntryPoint
      ExFilter --> DeniedHandler
      AuthzFilter --> Controller
      AuthzFilter --> AuthApi
      Controller --> Holder
      AuthApi --> Holder
      Holder --> AuthCtx
      OidcUser -.->|"実装"| AuthCtx

      LogoutFilter --> LogoutHandler
      LogoutFilter --> LogoutSuccess

      BizAdmin --> AdminSvcIf
      AdminSvcIf -.-> AdminSvc
      AdminSvc --> CogClient
      AdminSvc --> UserSessionSvc
      AdminSvc --> UserInfo
      AdminSvc --> AdminEx
      CogClient --> Cognito

      classDef lib fill:#d9d9d9,stroke:#000000
      classDef impl fill:#ffc000,stroke:#000000
      classDef biz fill:#a9d18e,stroke:#000000
  ```

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito | KenpoAppCognitoAuthHttpConfigurer | OIDCログイン、セッション、CSRF、ログアウト、エラー応答を、Spring Securityに設定するHttpConfigurer。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito | KenpoAppCognitoAuthProperties | 認証・認可の設定プロパティを保持するクラス。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.config | KenpoAppCognitoAuthConfig | 認証・認可に必要な各種Bean（IDトークンの検証、セッションCookie、アカウント管理のクライアント）を定義するConfiguration。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.validator | KenpoAppCognitoTokenUseValidator | IDトークンのクレーム`token_use`が`id`であることを検証する。アクセストークンを拒否する。 |
| org.springframework.security.oauth2.client.web | OAuth2AuthorizationRequestRedirectFilter | ログイン開始の要求を受け、認可リクエストを生成し、Cognitoの認可エンドポイントへリダイレクトするフィルタ。 |
| org.springframework.security.oauth2.client.web | OAuth2LoginAuthenticationFilter | Cognitoからのコールバックを受け、認可コードをトークンへ交換し、IDトークンを検証して認証情報（OAuth2AuthenticationToken）を生成するフィルタ。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.service | KenpoAppCognitoOidcUserService | OIDCのユーザ情報を生成するOAuth2UserServiceの実装。検証済みのIDトークンから、`KenpoAppCognitoOidcUser`を生成する。UserInfoエンドポイントは呼び出さない。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.service | KenpoAppCognitoOidcUser | `OidcUser`を継承し、`KenpoAppAuthContext`を実装する、認証済みユーザの情報。セッションに保持される。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.service | KenpoAppAuthContext | 認証・認可コンテキストを定義するインタフェース。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.handler | KenpoAppAuthenticationSuccessHandler | 認証成功時に、ログイン時刻をセッションに記録し、`KenpoAppLoginCompletedEvent`を発行して、ログイン後の画面へリダイレクトするハンドラ。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.handler | KenpoAppAuthenticationFailureHandler | 認証失敗時に、認可リクエストを保持するセッションを破棄し、ログイン失敗の画面へリダイレクトするハンドラ。失敗の詳細（例外メッセージ）は、リダイレクト先に含めない。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.login | KenpoAppLoginCompletedEvent | ログイン完了（認証成功）を表すイベント。認証・認可コンテキストと発生時刻を保持する。 |
| org.springframework.session.jdbc | JdbcIndexedSessionRepository | セッションをRDBに保存・取得・削除するSpring Sessionの実装。ユーザ名（プリンシパル名）でのセッション検索に対応する。 |
| org.springframework.session.web.http | SessionRepositoryFilter | HTTPセッションを、`JdbcIndexedSessionRepository`の保存先に置き換えるフィルタ。セッションCookieの読み書きを行う。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.filter | KenpoAppSessionTimeoutFilter | ログイン時刻からの経過時間が、設定したタイムアウト時間を超えたセッションを無効化するフィルタ。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.service | KenpoAppUserSessionService | ユーザ名を指定して、サーバ側セッションを無効化するサービス。 |
| org.springframework.security.web.context | SecurityContextHolderFilter | セッションからSecurityContextを復元し、後続のフィルタやアプリケーションが認証情報を参照できるようにするフィルタ。 |
| org.springframework.security.web.csrf | CsrfFilter | 更新系の要求（POST・PUT・PATCH・DELETE）のCSRFトークンを検証するフィルタ。 |
| org.springframework.security.web.access | ExceptionTranslationFilter | 認証エラー・認可エラーを捕捉し、エラー応答を返却するフィルタ。 |
| org.springframework.security.web.access.intercept | AuthorizationFilter | 認証情報から、URLパターンごとの認可設定を判定し、リソースへのアクセスを制御するフィルタ。 |
| org.springframework.security.web.authentication | HttpStatusEntryPoint | 未認証の場合に、ログイン画面へのリダイレクトではなく、HTTPステータスコード401を返却する認証エントリポイント。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.common | HttpStatusAccessDeniedHandler | 認可エラー・CSRF検証エラー時に、HTTPステータスコード403を返却するハンドラ。※他の認証方式と共通 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.common | KenpoAppAuthenticationHolder | 認証状態、および認証・認可コンテキストを取得する。※他の認証方式と共通 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.controller | KenpoAppAuthController | 認証済みユーザ情報取得、およびCSRFトークン取得のWeb APIを提供するコントローラ。 |
| org.springframework.security.web.authentication.logout | LogoutFilter | ログアウト要求を受け、一連のログアウトハンドラと、ログアウト成功ハンドラを呼び出すフィルタ。 |
| org.springframework.security.web.authentication.logout | SecurityContextLogoutHandler | セッションを無効化し、SecurityContextをクリアするログアウトハンドラ。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.handler | KenpoAppCognitoLogoutSuccessHandler | Cognitoのログアウトエンドポイントを組み立て、HTTPステータスコード200とログアウト先のURLを返却するログアウト成功ハンドラ。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.admin | KenpoAppCognitoUserAdminService | アカウントを管理するインタフェース。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.admin | DefaultKenpoAppCognitoUserAdminService | `KenpoAppCognitoUserAdminService`のデフォルト実装。Cognito Admin APIを呼び出し、必要に応じて、`KenpoAppUserSessionService`でセッションを無効化する。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.admin | KenpoAppCognitoUserInfo | アカウントの情報（有効／利用停止など）を保持する。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.admin | KenpoAppCognitoUserAdminException | Cognito Admin APIの呼び出し失敗を表す実行時例外。 |
| software.amazon.awssdk.services.cognitoidentityprovider | CognitoIdentityProviderClient | AWS SDKの、Cognito User Pools用クライアント。 |

### 実現方式

#### 全体概要

認証・認可フレームワークであるSpring SecurityのOAuth2 Login（OIDCの認可コードフロー）と、Spring Session（JDBC）をベースとし、実現に必要なコンポーネントをカスタマイズして実装することで実現する。

ログインおよびログイン後のAPI呼び出しにおける、各コンポーネントの役割分担は、以下のとおりとする。

| 区分 | 役割 |
| --- | --- |
| ソフトウェアフレームワーク（本機能） | OIDCログイン、IDトークンの検証、セッションの確立・確認・破棄、CSRF検証、共通のHTTPステータスコード401／403応答、認証・認可コンテキストの提供、アカウント管理 |
| 業務コンポーネント | SecurityFilterChainによるURLごとの認可設定、権限・対象データの確認（業務認可）、業務ユーザIDの管理、ログイン完了時処理 |

認証・認可の各層での責務を以下に示す。

| 層 | 構成要素 | 責務 |
| --- | --- | --- |
| 第1層 | API受付（ALB） | 要求・応答の転送。認証・認可は行わない。 |
| 第2層 | ユーザ管理／認証／認可SWFW（本機能） | セッションの確認による利用者の特定と、未認証の要求の拒否（HTTPステータスコード401）、CSRFトークンの検証。URLごとの認証要否の判定。 |
| 第3層 | 業務AP | 利用者・対象データに応じた権限の判定（DBの権限・対象データの属性）。権限不足の場合は、業務処理を実行せず、認可エラー（HTTPステータスコード403）。 |

#### 認証（ログイン）

認証は、Cognito（管理者Web用User Pool）に委譲する。APIサーバは、OIDCの認可コードフローにおける、コンフィデンシャルクライアント（クライアントシークレットを保持するクライアント）として動作する。クライアントシークレットとトークンを、ブラウザには渡さない。

- 認証要素は、ID・パスワードとする。
- 認証画面は、Cognitoが提供する画面を使用する。ID・パスワードの入力は、APIサーバを経由せず、ブラウザとCognitoの間で行われる。
- パスワード等の認証情報の暗号化保管は、Cognitoに委譲する。APおよびAuroraでは、認証情報を保持しない。
- セルフサインアップは無効とする。アカウントは、アカウント管理（Cognito Admin API）で作成する。
- 認可コードフローでは、`state`、`nonce`、PKCEを使用する。

ログインのシーケンスを以下に示す。

```mermaid
sequenceDiagram
    participant Web as 管理者Web（ブラウザ）
    participant ALB as API受付（ALB）
    participant API as APIサーバ（ECS）
    participant Cog as Cognito
    participant DB as セッション（Aurora）

    Note over Web: 協会職員がログイン操作
    Web->>ALB: ログイン開始（GET /auth/login/cognito）
    ALB->>API: 転送
    API->>API: 認可リクエスト（state・nonce・PKCE）を生成
    API->>DB: 認可リクエスト保持用のセッションを保存
    API-->>Web: 302（Cognitoの認可エンドポイント）・Set-Cookie（SESSION）
    Web->>Cog: 利用者認証（ID・パスワード）
    Cog-->>Web: 302（コールバックURL、code、state）
    Web->>ALB: コールバック（GET /auth/callback/cognito）
    ALB->>API: 転送（Cookie：SESSION）
    API->>DB: セッションを取得（認可リクエスト）
    API->>API: stateを検証
    API->>Cog: トークン取得（code、クライアントシークレット、PKCE）
    Cog-->>API: IDトークン（他のトークンは使用しない）
    API->>API: IDトークンを検証（署名・iss・aud・exp・nonce・token_use）
    API->>API: 認証済みユーザの情報を生成<br>セッションIDを再生成（セッション固定化攻撃の対策）
    API->>DB: セッションを保存（認証情報・ログイン時刻）
    API->>API: ログイン完了イベントを発行
    API-->>Web: 302（ログイン後の遷移先）・Set-Cookie（SESSION）
```

ログイン後の遷移先は、プロパティで固定する。リクエストパラメータで指定された任意のURLへはリダイレクトしない（オープンリダイレクトの防止）。

ログインに失敗した場合（Cognitoでの認証失敗・取消、`state`の不一致、IDトークンの検証エラーなど）は、認可リクエスト保持用のセッションを破棄し、ログイン失敗の画面へリダイレクトする。失敗の理由は、リダイレクト先に含めない（ログにのみ出力する）。

#### IDトークンの検証

IDトークンは、次の内容を検証する。署名の検証は、CognitoのJWKS（`<issuer-uri>/.well-known/jwks.json`）で行う。

| 検証項目 | 内容 | 実現 |
| --- | --- | --- |
| 署名 | CognitoのJWKSで署名を検証する。 | Spring Securityの`JwtDecoder` |
| iss | 設定した`issuer-uri`と一致すること。 | Spring Securityの`OidcIdTokenValidator` |
| aud | 設定したApp Client IDを含むこと。 | Spring Securityの`OidcIdTokenValidator` |
| exp／iat | 有効期限内であること。許容する時計のずれは、Spring Securityの既定（60秒）とする。 | Spring Securityの`OidcIdTokenValidator` |
| nonce | 認可リクエストで送信した`nonce`と一致すること。 | Spring Securityの`OidcIdTokenValidator` |
| token_use | `id`であること。 | KenpoAppCognitoTokenUseValidator |

#### 認証・認可コンテキスト

`KenpoAppCognitoOidcUserService`は、検証済みのIDトークンから、認証・認可コンテキスト（`KenpoAppAuthContext`）を実装する`KenpoAppCognitoOidcUser`を生成する。UserInfoエンドポイントは呼び出さない。

1. IDトークンの必須クレーム（`iss`、`sub`、`cognito:username`、`token_use`、`auth_time`、`exp`、`iat`）の存在と型を確認する。
2. ユーザ名として、`cognito:username`を使用する。これは、Cognito Admin APIの`username`、およびセッションのプリンシパル名と一致する。
3. `email`クレームを、メールアドレスとして取得する（存在する場合のみ）。
4. `KenpoAppCognitoOidcUser`を生成し、認証情報（`OAuth2AuthenticationToken`）として、SecurityContextに設定する。

必須クレームが存在しない、または型が不正な場合は、認証エラーとする（ログインに失敗し、セッションは確立しない）。

- 本機能は、Authority（権限）を付与しない。URLごとの認可設定は、認証済みか否か（`authenticated()`）のみを使用する。ロール・権限は、業務APがDBから取得して判定する。
- 業務APは、`KenpoAppAuthenticationHolder.getAuthContext()`で、コンテキストを取得する。
- 認証・認可コンテキストには、トークン本体（JWT文字列）を保持しない。コンテキストの内容は、署名検証を通過したクレームのみとし、リクエストヘッダや、クライアントが申告した属性を使用しない。
- 認証・認可コンテキストの内容は、ログイン時点のIDトークンの内容である。アカウントの状態が変更されても、セッションが有効な間は変わらない。アカウントを利用停止・削除する場合は、`KenpoAppCognitoUserAdminService`を使用する（セッションも無効化される）。

IDトークンのクレーム全体（業務固有のクレームを含む）は、`KenpoAppCognitoOidcUser#getIdToken()`から取得できる。クレームの取得は、「FW_J_BACKEND_23 JWTユーティリティ」を使用する。

#### セッション

認証状態は、サーバ側のセッションで維持する。REST APIでは、ステートレスなトークンで認証状態を維持することが多いが、本機能では、トークンをブラウザに保持させないために、サーバ側のセッションを使用する。

##### セッションの保存先

セッションは、Spring Session（JDBC）により、Aurora PostgreSQLに保存する。ECSタスクは複数起動するため、どのタスクが要求を受けても、同じセッションを取得できる。ALBのスティッキーセッションは使用しない。

- セッションを保存するテーブルは、Spring Session JDBCの標準のスキーマ（セッション本体、セッション属性）とする。
- セッションの属性として保持するのは、認証情報（`KenpoAppCognitoOidcUser`のIDトークンとクレーム）、CSRFトークン、ログイン時刻である。アクセストークン・リフレッシュトークンは保持しない。
- 有効期限が切れたセッションは、Spring Session JDBCの定期削除（プロパティ`spring.session.jdbc.cleanup-cron`）で削除する。複数のタスクが同時に実行しても、削除は冪等なため、問題はない。

##### セッションIDとCookie

セッションIDは、Spring Sessionが、`SecureRandom`で生成した十分な長さの乱数から生成する。Cookie名は、`SESSION`とする。Cookieには、以下の属性を設定する。

| Cookie属性 | 説明 |
| --- | --- |
| Path=/ | Cookieヘッダを送信するパス。全てのパスで送信する。 |
| Secure | HTTPSプロトコル上でのみ送信する。 |
| HttpOnly | JavaScriptからのアクセスを拒否する。 |
| SameSite=Lax | 別サイトからの、安全でないメソッド（POST等）の要求には、Cookieを送信しない。Cognitoの認証画面からのリダイレクト（GETによる画面遷移）では、送信する。 |

Set-Cookieヘッダの例を以下に示す。

```
Set-Cookie: SESSION=NJCLey6KgeTjmyBm4yAqEq; Path=/; Secure; HttpOnly; SameSite=Lax
```

- ログイン成功時は、セッションIDを再生成する（セッション固定化攻撃の対策）。
- 未認証の要求では、セッションを作成しない。セッションは、ログイン開始時に、認可リクエストを保持するために作成する。
- セッションIDは、ログ・エラー応答に出力しない。

##### セッションタイムアウト

セッションは、次の2つの条件のいずれかを満たした場合に、失効する。無操作時間とログインからの経過時間は、プロパティで設定する。

| 種別 | 内容 | 実現 |
| --- | --- | --- |
| 無操作時間 | 最後の要求から、設定した時間が経過した場合に失効する。要求のたびに延長される。 | Spring Sessionの最大無操作時間（`spring.session.timeout`） |
| ログインからの経過時間 | ログイン完了時刻から、設定した時間が経過した場合に失効する。操作しても延長されない。 | KenpoAppSessionTimeoutFilter（ログイン時刻は、セッション属性として保持する） |

ログインからの経過時間は、IDトークンの`auth_time`ではなく、本機能が記録したログイン時刻を使用する。Cognito側のセッションが有効な場合は、再ログイン時に認証画面が省略され、`auth_time`が古いままとなるためである。

タイムアウトを経過したセッションでの要求は、未認証として扱い、HTTPステータスコード401を返却する。再ログインが必要となる。

##### 同時ログイン

同一ユーザの複数のセッションを、許可する。同一ユーザのセッションを、まとめて無効化する場合は、`KenpoAppUserSessionService.invalidateSessions()`を使用する。

#### 認可

本機能は、リクエストごとに、次の順序で判定する。

1. セッションCookieから、セッションを取得し、認証情報を復元する（`SecurityContextHolderFilter`）。セッションがない、または失効している場合は、未認証とする。
2. 更新系の要求（POST・PUT・PATCH・DELETE）では、CSRFトークンを検証する（`CsrfFilter`）。不正な場合は、HTTPステータスコード403とする。
3. URLごとの認可設定（認証が必要なURLか）を判定する（`AuthorizationFilter`）。未認証の場合は、HTTPステータスコード401とする。
4. 業務APに処理を引き渡す。

業務AP（業務Service）は、DBから、利用者の権限と対象データの属性を取得し、API・対象データに対する権限を判定する。権限が不足している場合は、業務処理を実行せず、認可エラー（HTTPステータスコード403）とする。本機能は、DBの権限情報を参照しない。

業務APは、リクエストごとにDBから権限を取得するため、権限の変更は、ログイン中のセッションにも、次の要求から反映される。

#### CSRF対策

セッションCookieは、ブラウザが自動で送信するため、更新系の要求には、CSRFトークンの検証を必須とする。トークンの発行・検証は、Spring SecurityのCSRF機能を利用し、APIサーバ側で行う。

- CSRFトークンは、セッションに保持する（認証用のセッションCookieとは、別の値とする）。
- 管理者Webは、「CSRFトークン取得」のAPIでトークンを取得し、更新系の要求のHTTPヘッダ（`X-CSRF-TOKEN`）に付与する。
- 検証の対象は、POST・PUT・PATCH・DELETEとする。GET・HEAD・OPTIONS・TRACEは、検証しない（これらでは、状態を変更しない）。
- CSRFトークンは、HTMLに埋め込まず、JSONで返却する。そのため、リクエストごとのマスク（BREACH対策）を行う`XorCsrfTokenRequestAttributeHandler`ではなく、`CsrfTokenRequestAttributeHandler`を使用する。
- CSRFトークンが不正な場合は、HTTPステータスコード403を返却する。

#### ログアウト

管理者Webが、ログアウト（POST）を呼び出すと、本機能は、次の順序で処理する。

```mermaid
sequenceDiagram
    participant Web as 管理者Web（ブラウザ）
    participant API as APIサーバ（ECS）
    participant DB as セッション（Aurora）
    participant Cog as Cognito

    Note over Web: 協会職員がログアウト操作
    Web->>API: ログアウト（POST、X-CSRF-TOKEN、Cookie）
    API->>API: CSRFトークンを検証
    API->>DB: セッションを無効化（削除）
    API-->>Web: 200（Cognitoのログアウト先のURL）・Set-Cookie（SESSIONを破棄）
    Web->>Cog: 画面遷移（ログアウト先のURL）
    Cog->>Cog: Cognito側のセッションを終了
    Cog-->>Web: 302（ログアウト後の遷移先）
```

- ログアウト後の遷移先は、プロパティで固定する。リクエストパラメータでは指定できない。
- Cognito側のログアウトを行わない場合（アプリのセッションのみ破棄）は、再ログイン時に認証画面が省略される。
- Cognito側のログアウトは、ブラウザの画面遷移で行う。Cognitoは、OIDCのバックチャネルログアウトを提供しないため、Cognito側のログアウトが、APのセッションへ通知されることはない。

強制サインアウト（アカウント管理権限を持つユーザによる操作）は、`KenpoAppCognitoUserAdminService.signOutUser()`で行う。Cognito側のセッションを無効化し、サーバ側セッションも削除する。

#### アカウント管理

アカウントの作成・利用停止・削除は、アカウント管理権限を持つユーザが、管理者Webのアカウント管理機能から行う。業務APは、`KenpoAppCognitoUserAdminService`を呼び出し、本機能はCognito Admin APIを実行する。

| 操作 | Cognito Admin API | サーバ側セッション | 備考 |
| --- | --- | --- | --- |
| 作成 | AdminCreateUser | ― | 仮パスワードの招待メールは、Cognitoの標準機能で送信する。ロールは、DBで管理するため、グループへの所属は行わない。 |
| 取得 | AdminGetUser | ― | 有効／利用停止などを取得する。 |
| 一覧取得 | ListUsers | ― | ユーザは全件取得する（ページングは提供しない）。 |
| 有効化 | AdminEnableUser | ― | ― |
| 利用停止 | AdminDisableUser、AdminUserGlobalSignOut | 無効化する | Cognito側のセッション・リフレッシュトークンも無効化する。 |
| 削除 | AdminDeleteUser | 無効化する | 削除後に同じユーザ名で作成しても、`sub`は異なる。 |
| 強制サインアウト | AdminUserGlobalSignOut | 無効化する | Cognito側のセッション・リフレッシュトークンを無効化する。 |

- アカウントを管理する呼び出し元は、アカウント管理権限を持つユーザに限定する。URLパターンの認証と、業務APでのDBの権限の確認で制御する。
- 本機能は、一時パスワードを取得・保存・ログ出力しない。
- Cognito Admin APIの呼び出し失敗は、`KenpoAppCognitoUserAdminException`（またはそのサブクラス）に変換して送出する。AWS SDKのリトライは、「FW_J_BACKEND_07 リトライ制御」の方針に従う。
- 最後のアカウント管理権限を持つユーザを削除・利用停止にさせない等の業務ルールは、業務側で実装する。
- 権限変更などに対する承認フローは、業務APで実現する。本機能は提供しない。
- 定期的な権限レビューと、不要権限の自動失効は、業務APで実装する。本機能は提供しない。業務APは、`listUsers()`・`getUser()`で取得したアカウントの状態と、`setEnabled()`・`signOutUser()`・`deleteUser()`による失効、および業務APが保持する最終ログイン日時（ログイン完了イベントで更新）を利用して実装する。
- アカウント管理の各メソッドは、成功・失敗のいずれの場合も、本機能が監査ログを出力する。業務APで出力する必要はない。出力項目は、「[ログ](#ログ)」を参照。

#### ログイン完了時処理

認証が成功した際に、本機能は、`KenpoAppLoginCompletedEvent`を発行する。業務APは、`ApplicationListener<KenpoAppLoginCompletedEvent>`を実装して、最終ログイン日時の更新などを行う。ログイン完了を通知するWeb APIは、設けない。

- イベントは、セッションを確立し、ログイン後の画面へリダイレクトする前に、同期的に発行する。
- イベントは、ログイン（認可コードフローの完了）のたびに1回発行する。業務APへの要求や、セッションの延長では発行しない。
- リスナーで例外が発生した場合は、ログに出力する。ログイン自体は、失敗させない（認証は成功しているため）。

#### エラー応答

認証エラーおよび認可エラーのハンドリング、エラー応答を行う。それぞれの場合のエラー応答と実装を以下に示す。

| エラー種別 | HTTPステータスコード | レスポンスボディ | 説明 | 実装 |
| --- | --- | --- | --- | --- |
| 認証エラー | 401 | なし | セッションCookieがない、セッションが存在しない、セッションが失効している（無操作時間・ログインからの経過時間）場合。ログイン画面へのリダイレクトは行わない。 | HttpStatusEntryPoint |
| 認可エラー | 403 | なし | 認証済みだが、権限がない場合。業務APが送出する`AccessDeniedException`を含む。 | HttpStatusAccessDeniedHandler |
| CSRF検証エラー | 403 | なし | 更新系の要求で、CSRFトークンがない、または不正な場合。 | HttpStatusAccessDeniedHandler |
| ログイン失敗 | 302 | なし | コールバックで、認証・検証に失敗した場合。ログイン失敗の画面へリダイレクトする。理由は含めない。 | KenpoAppAuthenticationFailureHandler |
| 業務エラー | 業務APで定義 | 業務APで定義 | 業務ルール違反、権限不足（業務認可）の場合など。 | 「FW_J_BACKEND_06 集約例外ハンドリング」に従う。 |

管理者Webは、認証エラーを受信した場合は、ログイン（ログイン開始の画面遷移）を行う。認可エラーを受信した場合は、権限がないことを表示する。CSRFトークンの検証エラーの場合は、CSRFトークンを取得し直して、1回だけ再試行してもよい（FW_S_WEBFRONT_09 CSRF制御に従う）。

#### ログ

ログ出力は、「FW_J_BACKEND_09 ロギング」に従う。メッセージIDは、「FW_J_BACKEND_10 メッセージ管理」で別途定義する。

| 出力契機 | 出力項目 |
| --- | --- |
| ログイン成功 | `iss`、`sub`、`cognito:username`、リクエストID |
| ログイン失敗 | 失敗理由の区分（`state`不一致、トークン取得エラー、IDトークン検証エラー、必須クレーム不足、Cognitoからのエラー）、リクエストID |
| ログアウト | `sub`、`cognito:username`、リクエストID |
| 認証エラー（HTTPステータスコード401） | 失敗理由の区分（セッションなし、無操作タイムアウト、ログインからの経過時間によるタイムアウト）、リクエストパス、リクエストID |
| 認可エラー・CSRF検証エラー（HTTPステータスコード403） | `sub`、`cognito:username`、リクエストパス、失敗理由の区分（権限不足、CSRFトークン不正）、リクエストID |
| アカウント管理（監査ログ） | 監査ログ用のメッセージID、操作日時、操作者の`sub`・`cognito:username`、対象の`username`、操作種別、結果（成功／失敗、失敗時は理由の区分）、変更前後の値、リクエストID |

アカウント管理の監査ログの項目の詳細を以下に示す。

| 項目 | 内容 |
| --- | --- |
| 変更前後の値（利用停止・有効化） | 変更前後の有効フラグ。`setEnabled()`が、変更前に取得した有効フラグと、変更後の有効フラグ。 |
| 変更前後の値（作成） | 変更前の値はなし。作成したアカウントの`username`のみを出力する。 |
| 変更前後の値（削除・強制サインアウト） | 出力しない。操作種別と対象の`username`のみを出力する。 |
| 無効化したセッション数 | 利用停止・削除・強制サインアウトで無効化したサーバ側セッションの数。 |
| 操作日時 | 「FW_J_BACKEND_09 ロギング」の標準のタイムスタンプとする。 |
| メッセージID | 監査ログ用のメッセージIDを、「FW_J_BACKEND_10 メッセージ管理」で定義する。他のログと区別できるようにする。 |
| 保管期間・改ざん防止 | ログ基盤（基盤領域）の責務とし、本機能では提供しない。 |

- IDトークン、認可コード、クライアントシークレット、セッションID、CSRFトークン、パスワード、仮パスワードは、ログに出力しない。
- トークンの識別には、`jti`を使用してよい。

## 機能詳細

### API仕様

#### ログイン開始API

Cognitoの認証画面へ誘導し、OIDCの認可コードフローを開始する。

##### 事前条件

- Cognitoの管理者Web用User Poolに、App Client（クライアントシークレットあり）が定義され、コールバックURLが登録されていること。
- 認証・認可機能が、有効化されていること（`kenpoapp.auth.cognito.enabled=true`）。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| リクエストパラメータ | ― | 不要 | なし。ログイン後の遷移先は、指定できない（プロパティで固定）。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| HTTPステータスコード | 数値 | 302。 |
| Locationヘッダ | String | Cognitoの認可エンドポイントのURL（`response_type=code`、`client_id`、`redirect_uri`、`scope`、`state`、`nonce`、`code_challenge`を含む）。 |
| Set-Cookieヘッダ | String | 認可リクエストを保持するセッションのCookie（`SESSION`）。 |

##### 処理ロジック

1. `state`、`nonce`、PKCEの`code_verifier`を生成し、認可リクエストとして、セッションに保存する。
2. Cognitoの認可エンドポイントのURLを組み立てる。
3. HTTPステータスコード302とLocationヘッダを返却する。

##### 例外

なし。

#### ログイン（コールバック）API

Cognitoでの認証成功後に、ブラウザがリダイレクトされて呼び出す。認可コードをトークンに交換し、IDトークンを検証して、セッションを確立する。

##### 事前条件

- ログイン開始APIにより、認可リクエストを保持するセッションが作成されていること（同じブラウザであること）。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| code | String | 要 | 認可コード。 |
| state | String | 要 | ログイン開始時に生成した値と一致すること。 |
| SESSIONクッキー | String | 要 | 認可リクエストを保持するセッション。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| HTTPステータスコード | 数値 | 302。 |
| Locationヘッダ | String | 成功時は、ログイン後の遷移先（プロパティ`post-login-url`）。失敗時は、ログイン失敗の遷移先（プロパティ`post-login-failure-url`）。 |
| Set-Cookieヘッダ | String | 成功時は、再生成したセッションIDのCookie（`SESSION`）。 |

##### 処理ロジック

1. セッションから認可リクエストを取得し、`state`を検証する。
2. 認可コードをCognitoのトークンエンドポイントへ送信し、IDトークンを取得する（クライアントシークレット、PKCEを使用）。
3. IDトークンを検証する（「IDトークンの検証」を参照）。
4. 認証・認可コンテキストを生成する（「認証・認可コンテキスト」を参照）。
5. セッションIDを再生成し、認証情報とログイン時刻をセッションに保存する。
6. `KenpoAppLoginCompletedEvent`を発行する。
7. HTTPステータスコード302（ログイン後の遷移先）を返却する。

##### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| OAuth2AuthenticationException | `state`の不一致、トークン取得エラー、IDトークンの検証エラー、必須クレームの不足の場合。 | `KenpoAppAuthenticationFailureHandler`が、ログに出力し、ログイン失敗の遷移先へリダイレクトする。 |

#### 認証済みユーザ情報取得API

セッションが有効かどうかの確認と、認証済みユーザの情報の取得を行う。管理者Webの起動時に呼び出し、未認証（HTTPステータスコード401）の場合は、ログインを開始する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| SESSIONクッキー | String | 要 | セッションCookie。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| HTTPステータスコード | 数値 | 認証済みの場合は200。未認証の場合は401。 |
| username | String | ユーザ名（`cognito:username`）。 |
| email | String | メールアドレス。IDトークンに含まれない場合は`null`。 |

`sub`、`iss`、トークン、セッションIDは、返却しない。

##### 処理ロジック

1. セッションから、認証・認可コンテキストを取得する。取得できない場合は、HTTPステータスコード401とする。
2. `username`、`email`を、JSONで返却する。

##### 例外

なし。

#### CSRFトークン取得API

更新系の要求に付与するCSRFトークンを取得する。

##### 事前条件

認証済みであること（未認証の場合はHTTPステータスコード401）。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| SESSIONクッキー | String | 要 | セッションCookie。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| HTTPステータスコード | 数値 | 成功時は200。 |
| headerName | String | CSRFトークンを付与するHTTPヘッダ名（`X-CSRF-TOKEN`）。 |
| token | String | CSRFトークン。 |

##### 処理ロジック

1. セッションに保持しているCSRFトークンを取得する。ない場合は、生成してセッションに保存する。
2. `headerName`と`token`を、JSONで返却する。

##### 例外

なし。

#### ログアウトAPI

サーバ側のセッションを破棄し、Cognito側のログアウト先のURLを返却する。

##### 事前条件

- 認証済みであること。
- CSRFトークンが、HTTPヘッダ（`X-CSRF-TOKEN`）に設定されていること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| SESSIONクッキー | String | 要 | セッションCookie。 |
| X-CSRF-TOKENヘッダ | String | 要 | CSRFトークン。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| HTTPステータスコード | 数値 | 成功時は200。CSRFトークンが不正な場合はHTTPステータスコード403。 |
| logoutUrl | String | Cognitoのログアウトエンドポイント（`client_id`、`logout_uri`を含む）のURL。 |
| Set-Cookieヘッダ | String | セッションCookieを破棄する（`Max-Age=0`）。 |

##### 処理ロジック

1. CSRFトークンを検証する。
2. セッションを無効化し、SecurityContextをクリアする。
3. ログアウト先のURLを組み立て、HTTPステータスコード200とJSONを返却する。

セッションが既に失効している場合は、未認証としてHTTPステータスコード401を返却する。管理者Webは、HTTPステータスコード401を受信した場合は、ログインを開始する。

##### 例外

なし。

#### KenpoAppCognitoAuthHttpConfigurer

Spring Securityに、本機能の認証・認可の設定を行うHttpConfigurer。

##### KenpoAppCognitoAuthHttpConfigurer.get()メソッド

###### 事前条件

なし。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ― | ― | ― | なし。 |

###### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| HttpConfigurer | KenpoAppCognitoAuthHttpConfigurer | `HttpSecurity`の`with`メソッドに渡す。 |

###### 処理ロジック

`HttpSecurity`の`with`メソッドに渡された際に、以下の設定を行う。

1. OAuth2 Login（認可エンドポイントのパス、コールバックのパス、`KenpoAppCognitoOidcUserService`、成功・失敗ハンドラ、PKCE）を設定する。
2. セッション管理（セッションの作成は、必要な場合のみ。ログイン時のセッションID再生成）と、`KenpoAppSessionTimeoutFilter`を設定する。
3. CSRF（トークンのリポジトリ：セッション、`CsrfTokenRequestAttributeHandler`）を設定する。
4. ログアウト（パス、`SecurityContextLogoutHandler`、`KenpoAppCognitoLogoutSuccessHandler`）を設定する。
5. 例外ハンドリング（未認証：`HttpStatusEntryPoint`（HTTPステータスコード401）、認可エラー：`HttpStatusAccessDeniedHandler`（HTTPステータスコード403））を設定する。
6. 本機能のWeb API（ユーザ情報取得、CSRFトークン取得）のパスは、認証が必要となるよう設定する。ログイン開始・コールバックのパスは、認証不要とする。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| Exception | 設定途中で何らかのエラーが発生した場合 | 親クラスである`AbstractHttpConfigurer`に従う。 |

#### KenpoAppAuthContext

認証・認可コンテキストを定義するインタフェース。署名検証を通過したIDトークンのクレームから生成され、トークン本体は保持しない。

| 論理項目名 | 物理項目名（ゲッターメソッド名） | 型 | 説明 |
| --- | --- | --- | --- |
| 発行者 | getIssuer() | String | クレーム`iss`。 |
| ユーザ識別子 | getSubject() | String | クレーム`sub`。`iss`と組み合わせて、業務ユーザIDとの紐付けに使用する。 |
| ユーザ名 | getUsername() | String | クレーム`cognito:username`。Cognito Admin APIの`username`と一致する。 |
| メールアドレス | getEmail() | String | クレーム`email`。含まれない場合は`null`。 |
| 認証時刻 | getAuthTime() | Instant | クレーム`auth_time`。Cognito側での認証完了時刻。 |
| ログイン時刻 | getLoginAt() | Instant | 本機能がセッションを確立した時刻。ログインからの経過時間によるタイムアウトの判定に使用する。 |

#### KenpoAppAuthenticationHolder

認証状態と、認証・認可コンテキストを取得する。

##### KenpoAppAuthenticationHolder.isAuthenticated()メソッド

###### 事前条件

なし。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ― | ― | ― | なし。 |

###### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 認証済み判定結果 | boolean | 認証済みの場合は`true`、未認証または匿名の場合は`false`。 |

###### 処理ロジック

1. Spring Securityの認証コンテキストを取得する。
2. 認証済みの認証情報（`OAuth2AuthenticationToken`）で、`KenpoAppCognitoOidcUser`を保持している場合は`true`を、それ以外は`false`を返却する。

###### 例外

なし。

##### KenpoAppAuthenticationHolder.getAuthContext()メソッド

###### 事前条件

なし。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ― | ― | ― | なし。 |

###### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 認証・認可コンテキスト | KenpoAppAuthContext | 未認証の場合は`null`を返却する。 |

###### 処理ロジック

1. Spring Securityの認証コンテキストを取得する。
2. 認証情報が`OAuth2AuthenticationToken`で、プリンシパルが`KenpoAppCognitoOidcUser`の場合は、そのプリンシパルを`KenpoAppAuthContext`として返却する。それ以外は`null`を返却する。

###### 例外

なし。

#### KenpoAppUserSessionService

ユーザ名を指定して、サーバ側セッションを管理するサービス。

##### KenpoAppUserSessionService.invalidateSessions(String username)メソッド

###### 事前条件

呼び出し元の業務APが、呼び出し元のユーザの権限（アカウント管理権限を持つこと）を確認済みであること。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| username | String | 要 | Cognitoのユーザ名（`cognito:username`）。`null`または空文字の場合は`IllegalArgumentException`を送出する。 |

###### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 無効化したセッション数 | int | 該当するセッションがない場合は0。 |

###### 処理ロジック

1. `JdbcIndexedSessionRepository`で、プリンシパル名が`username`のセッションをすべて検索する。
2. 検索した各セッションを削除する。
3. 無効化したセッション数を返却する。

無効化されたセッションを持つブラウザは、次の要求でHTTPステータスコード401となり、再ログインが必要となる。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| IllegalArgumentException | `username`が`null`または空文字の場合。 | 呼び出し側の誤りとして扱う。 |

#### KenpoAppCognitoUserAdminService

アカウントを管理するインタフェース。ユーザ名（`username`）をキーに、Cognito Admin APIを実行する。対象のユーザプールは、プロパティで指定した管理者Web用User Poolに固定される。

共通の例外を以下に示す。各メソッドの「例外」には、メソッド固有の条件のみを記載する。

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| KenpoAppCognitoUserAdminException | Cognito Admin APIの呼び出しが失敗した場合（スロットリング、権限不足、不正なパラメータなど）。 | 実行時例外。AWS SDKの例外を原因として保持する。 |

##### KenpoAppCognitoUserAdminService.createUser(String username, String email)メソッド

###### 事前条件

呼び出し元の業務APが、呼び出し元のユーザの権限（アカウント管理権限を持つこと）を確認済みであること。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| username | String | 要 | 作成するCognitoのユーザ名。 |
| email | String | 要 | 招待メールの送信先。 |

###### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| アカウント情報 | KenpoAppCognitoUserInfo | 作成したアカウントの情報。 |

###### 処理ロジック

1. `AdminCreateUser`で、ユーザを作成する。`email`を設定し、`email_verified`を`true`とする。招待メールはCognitoの標準機能で送信する。
2. 監査ログを出力する。
3. 作成したアカウントの情報を返却する。

ロールは、DBで管理するため、本メソッドは、Cognitoのグループへの所属を行わない。業務APが、DBに権限を登録する。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| KenpoAppCognitoUserAlreadyExistsException | 同じユーザ名が既に存在する場合。 | `KenpoAppCognitoUserAdminException`のサブクラス。 |

##### KenpoAppCognitoUserAdminService.getUser(String username)メソッド

###### 事前条件

なし。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| username | String | 要 | Cognitoのユーザ名。 |

###### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| アカウント情報 | KenpoAppCognitoUserInfo | 最新の状態。 |

`KenpoAppCognitoUserInfo`の項目を以下に示す。

| 論理項目名 | 物理項目名（ゲッター） | 型 | 説明 |
| --- | --- | --- | --- |
| ユーザ識別子 | getSubject() | String | `sub`。 |
| ユーザ名 | getUsername() | String | Cognitoのユーザ名。 |
| メールアドレス | getEmail() | String | 属性`email`。 |
| 有効フラグ | isEnabled() | boolean | `false`の場合は利用停止。 |
| ユーザステータス | getUserStatus() | String | Cognitoのユーザステータス（例：`CONFIRMED`、`FORCE_CHANGE_PASSWORD`）。 |
| 作成日時 | getCreatedAt() | Instant | アカウントの作成日時。 |
| 更新日時 | getLastModifiedAt() | Instant | アカウントの最終更新日時。 |

###### 処理ロジック

1. `AdminGetUser`で、ユーザの属性と有効フラグを取得する。
2. 結果を`KenpoAppCognitoUserInfo`に変換して返却する。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| KenpoAppCognitoUserNotFoundException | ユーザが存在しない場合。 | `KenpoAppCognitoUserAdminException`のサブクラス。 |

##### KenpoAppCognitoUserAdminService.listUsers()メソッド

###### 事前条件

なし。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ― | ― | ― | なし。 |

###### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| アカウント情報の一覧 | List&lt;KenpoAppCognitoUserInfo&gt; | 全件。ページングは提供しない。 |

###### 処理ロジック

1. `ListUsers`で、ユーザを全件取得する（ページネーションがある場合は、全ページを取得する）。
2. `KenpoAppCognitoUserInfo`に変換して、一覧を返却する。

###### 例外

なし（共通の例外のみ）。

##### KenpoAppCognitoUserAdminService.setEnabled(String username, boolean enabled)メソッド

###### 事前条件

呼び出し元の業務APが、呼び出し元のユーザの権限（アカウント管理権限を持つこと）を確認済みであること。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| username | String | 要 | Cognitoのユーザ名。 |
| enabled | boolean | 要 | `true`で有効化、`false`で利用停止。 |

###### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| ― | ― | なし。 |

###### 処理ロジック

1. `AdminGetUser`で、変更前の有効フラグを取得する（監査ログの変更前の値）。
2. `enabled`が`true`の場合は`AdminEnableUser`を呼び出す。
3. `enabled`が`false`の場合は、`AdminDisableUser`を呼び出した後、`AdminUserGlobalSignOut`でCognito側のセッション・リフレッシュトークンを無効化し、`KenpoAppUserSessionService.invalidateSessions()`でサーバ側セッションを無効化する。
4. 監査ログを出力する（変更前後の有効フラグ、無効化したセッション数）。

利用停止にすると、対象のユーザは、次の要求から、サーバ側で拒否される（セッションが存在しないため）。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| KenpoAppCognitoUserNotFoundException | ユーザが存在しない場合。 | `KenpoAppCognitoUserAdminException`のサブクラス。 |

##### KenpoAppCognitoUserAdminService.deleteUser(String username)メソッド

###### 事前条件

呼び出し元の業務APが、呼び出し元のユーザの権限（アカウント管理権限を持つこと）を確認済みであること。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| username | String | 要 | Cognitoのユーザ名。 |

###### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| ― | ― | なし。 |

###### 処理ロジック

1. `AdminDeleteUser`で、ユーザを削除する。
2. `KenpoAppUserSessionService.invalidateSessions()`で、サーバ側セッションを無効化する。
3. 監査ログを出力する（無効化したセッション数）。

削除は元に戻せない。同じユーザ名で再作成しても`sub`は異なるため、業務ユーザIDの紐付けは引き継がれない。業務APは、削除に伴う業務データの扱いを定義する。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| KenpoAppCognitoUserNotFoundException | ユーザが存在しない場合。 | `KenpoAppCognitoUserAdminException`のサブクラス。 |

##### KenpoAppCognitoUserAdminService.signOutUser(String username)メソッド

###### 事前条件

呼び出し元の業務APが、呼び出し元のユーザの権限（アカウント管理権限を持つこと）を確認済みであること。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| username | String | 要 | Cognitoのユーザ名。 |

###### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| ― | ― | なし。 |

###### 処理ロジック

1. `AdminUserGlobalSignOut`で、Cognito側のセッション・リフレッシュトークンを無効化する。
2. `KenpoAppUserSessionService.invalidateSessions()`で、サーバ側セッションを無効化する。
3. 監査ログを出力する（無効化したセッション数）。

アカウント自体は、有効なままである。対象のユーザは、再ログインにより、再び利用できる。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| KenpoAppCognitoUserNotFoundException | ユーザが存在しない場合。 | `KenpoAppCognitoUserAdminException`のサブクラス。 |

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| kenpoapp.auth.cognito.enabled | - | 認証・認可の有効化フラグ | false | 同一AP資材で、環境変数によって認証・認可を有効に切り替えたい場合に使用する。環境変数は`KENPOAPP_AUTH_COGNITO_ENABLED=true`。 |
| kenpoapp.auth.cognito.post-login-url | ○ | ログイン成功後の遷移先のURL | なし | 管理者Webの画面のURL。リクエストパラメータでの指定は不可。 |
| kenpoapp.auth.cognito.post-login-failure-url | ○ | ログイン失敗後の遷移先のURL | なし | ログイン失敗の画面のURL。 |
| kenpoapp.auth.cognito.post-logout-url | ○ | ログアウト後の遷移先のURL | なし | Cognitoのログアウトエンドポイントの`logout_uri`となる。Cognito側のApp Clientに登録されたURLと一致すること。 |
| kenpoapp.auth.cognito.logout-endpoint | ○ | Cognitoのログアウトエンドポイント | なし | 例：`https://<ドメイン>/logout`。 |
| kenpoapp.auth.cognito.session.login-timeout | - | ログインからの経過時間（例：`8h`） | 8h | 超過した場合は、セッションを無効化する。 |
| kenpoapp.auth.cognito.session.same-site | - | Cookieの`SameSite`属性 | Lax | |
| kenpoapp.auth.cognito.user-admin.enabled | - | アカウント管理の有効化フラグ | false | `true`の場合、Cognito Admin APIのクライアントをBean定義する。 |
| kenpoapp.auth.cognito.user-admin.user-pool-id | ○（user-admin有効時） | User Pool ID | なし | 管理者Web用User PoolのID。 |
| kenpoapp.auth.cognito.user-admin.region | - | リージョン | 実行環境のリージョン | Cognitoのリージョン。 |
| spring.security.oauth2.client.registration.cognito.client-id | ○ | App Client ID | なし | Spring Securityの標準プロパティ。 |
| spring.security.oauth2.client.registration.cognito.client-secret | ○ | クライアントシークレット | なし | Spring Securityの標準プロパティ。秘密情報のため、Secrets Managerで管理する。 |
| spring.security.oauth2.client.registration.cognito.scope | - | スコープ | openid,email | |
| spring.security.oauth2.client.registration.cognito.redirect-uri | ○ | コールバックURL | なし | `https://<ホスト>/admin/api/v1/auth/callback/cognito`。ALBのリクエスト情報に依存しないよう、明示的に指定する。 |
| spring.security.oauth2.client.provider.cognito.issuer-uri | ○ | issuerのURI | なし | `https://cognito-idp.<リージョン>.amazonaws.com/<User Pool ID>`。 |
| spring.security.oauth2.client.provider.cognito.user-name-attribute | - | ユーザ名のクレーム名 | cognito:username | セッションのプリンシパル名となる。本機能が設定する。 |
| spring.session.timeout | - | 無操作時間（例：`30m`） | 30m | 操作のたびに延長される。 |
| spring.session.jdbc.cleanup-cron | - | cron式 | 0 * * * * * | 期限切れのセッションの削除間隔。 |
| spring.session.jdbc.initialize-schema | - | `never`など | never | セッションのテーブルは、DB設計で作成する。 |
| server.forward-headers-strategy | ○ | native または framework | なし | ALB経由の`X-Forwarded-*`ヘッダを使用するために設定する。 |

設定方法の詳細は、以下を参照のこと。

- [OAuth2 Login :: Spring Security - リファレンス](https://docs.spring.io/spring-security/reference/servlet/oauth2/login/index.html)
- [Spring Session - JDBC](https://docs.spring.io/spring-session/reference/configuration/jdbc.html)

## 利用例

本機能の利用例を以下に示す。

### 認証・認可の設定

アプリケーションの設定クラスで、SecurityFilterChainを定義し、認証・認可を有効化する。

```java
import jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.KenpoAppCognitoAuthHttpConfigurer;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.web.SecurityFilterChain;

@Configuration
public class AdminSecurityConfig {

    @Bean
    SecurityFilterChain adminApiChain(HttpSecurity http) throws Exception {  // (1)
        http
            .securityMatcher("/admin/api/**")
            .with(KenpoAppCognitoAuthHttpConfigurer.get(), Customizer.withDefaults())  // (2)
            .authorizeHttpRequests(auth -> auth                            // (3)
                // ログイン開始・コールバックは、認証不要（SWFWが設定済み）
                .requestMatchers("/admin/api/v1/auth/login/**",
                                 "/admin/api/v1/auth/callback/**").permitAll()
                // その他のリクエストは、認証が必要。権限の判定は、業務Serviceで行う。
                .anyRequest().authenticated());                            // (4)

        return http.build();                                               // (5)
    }
}
```

1. SecurityFilterChainのBean定義を行うメソッドを定義する。
2. HttpSecurityの`with`メソッドで、OIDCログイン・セッション・CSRF・ログアウト・エラー応答の設定を行う。
3. 各エンドポイントに対する認可設定を行う。
4. 本機能は、Authority（権限）を付与しないため、`hasRole()`や`hasAuthority()`は使用しない。権限の判定は、業務Serviceで行う。
5. `http.build()`を呼び出して、SecurityFilterChainを返却する。

### 認証・認可コンテキストの取得と業務認可

業務APで、コンテキストを取得し、DBの権限・対象データの属性に基づいて、権限を判定する。

```java
import jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.admin.KenpoAppCognitoUserAdminService;
import jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.service.KenpoAppAuthContext;
import jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.common.KenpoAppAuthenticationHolder;

import lombok.RequiredArgsConstructor;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/admin/api/v1/users")
@RequiredArgsConstructor
public class AdminUserController {

    private final AdminPermissionRepository permissionRepository;
    private final KenpoAppCognitoUserAdminService userAdminService;

    @PostMapping
    public CreateAdminUserResponse create(@RequestBody CreateAdminUserRequest request) {

        KenpoAppAuthContext ctx = KenpoAppAuthenticationHolder.getAuthContext();  // (1)

        // DBから、操作者の権限を取得して判定する。
        boolean permitted = permissionRepository
            .hasPermission(ctx.getIssuer(), ctx.getSubject(), "USER_MANAGEMENT");  // (2)
        if (!permitted) {
            throw new AccessDeniedException("Operator does not have the permission");  // (3)
        }

        return CreateAdminUserResponse.of(
            userAdminService.createUser(request.getUsername(), request.getEmail()));  // (4)
    }
}
```

1. `KenpoAppAuthenticationHolder.getAuthContext()`で、認証・認可コンテキストを取得する。
2. `iss`と`sub`の組合せで、業務ユーザIDに対応するアカウントの権限を、DBから取得して判定する。メールアドレスは使用しない。
3. 権限がない場合は、`AccessDeniedException`を送出し、共通のHTTPステータスコード403応答とする。
4. アカウントを作成する。ロールは、DBに登録する（業務APの責務）。

### ログイン完了時処理の実装

ログイン完了イベントを受け取り、最終ログイン日時を更新する。

```java
import jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.login.KenpoAppLoginCompletedEvent;
import jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.service.KenpoAppAuthContext;

import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationListener;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

@Component
@RequiredArgsConstructor
public class AdminLoginCompletedListener
    implements ApplicationListener<KenpoAppLoginCompletedEvent> {  // (1)

    private final AdminAccountRepository adminAccountRepository;

    @Override
    @Transactional
    public void onApplicationEvent(KenpoAppLoginCompletedEvent event) {

        KenpoAppAuthContext ctx = event.getAuthContext();

        // issとsubの組合せで、アカウントを特定する。メールアドレスは使用しない。
        AdminAccount account = adminAccountRepository
            .findByIssuerAndSubject(ctx.getIssuer(), ctx.getSubject());  // (2)

        account.setLastLoginAt(event.getOccurredAt());                    // (3)
        adminAccountRepository.save(account);
    }
}
```

1. `ApplicationListener<KenpoAppLoginCompletedEvent>`を実装したコンポーネントを、Bean定義する。SWFWは、ログインが完了した際に、このBeanを呼び出す。
2. `iss`と`sub`の組合せで、業務ユーザIDに対応するアカウントを取得する。
3. イベントの発生時刻を、最終ログイン日時として保存する。

### 認証・認可機能有効化フラグの設定

以下の値を、AP実行環境の環境変数として設定し、認証・認可機能を有効化する。

```properties
KENPOAPP_AUTH_COGNITO_ENABLED=true
KENPOAPP_AUTH_COGNITO_USERADMIN_ENABLED=true
```

### API呼び出し

本機能はWeb APIの呼び出しのため、利用例としてHTTP電文を示す。ここに示すような電文を管理者Webで生成し、Web APIを呼び出すこと。

■ログイン開始（画面遷移）

```http
GET /admin/api/v1/auth/login/cognito HTTP/1.1
Host: admin.example.com
```

```http
HTTP/1.1 302 Found
Location: https://<ドメイン>/oauth2/authorize?response_type=code&client_id=<client-id>&scope=openid%20email&state=<state>&redirect_uri=https%3A%2F%2Fadmin.example.com%2Fadmin%2Fapi%2Fv1%2Fauth%2Fcallback%2Fcognito&nonce=<nonce>&code_challenge=<code-challenge>&code_challenge_method=S256
Set-Cookie: SESSION=<session-id>; Path=/; Secure; HttpOnly; SameSite=Lax
```

■認証済みユーザ情報取得（成功）

```http
GET /admin/api/v1/auth/me HTTP/1.1
Host: admin.example.com
Cookie: SESSION=<session-id>
```

```http
HTTP/1.1 200 OK
Content-Type: application/json

{"username":"<cognito-username>","email":"user@example.com"}
```

■更新系の要求（CSRFトークンを付与）

```http
POST /admin/api/v1/users HTTP/1.1
Host: admin.example.com
Cookie: SESSION=<session-id>
X-CSRF-TOKEN: <csrf-token>
Content-Type: application/json
```

■レスポンス電文（認証エラー：セッションなし・失効）

```http
HTTP/1.1 401 Unauthorized
```

■レスポンス電文（認可エラー・CSRF検証エラー）

```http
HTTP/1.1 403 Forbidden
```

■ログアウト

```http
POST /admin/api/v1/auth/logout HTTP/1.1
Host: admin.example.com
Cookie: SESSION=<session-id>
X-CSRF-TOKEN: <csrf-token>
```

```http
HTTP/1.1 200 OK
Content-Type: application/json
Set-Cookie: SESSION=; Max-Age=0; Path=/; Secure; HttpOnly; SameSite=Lax

{"logoutUrl":"https://<ドメイン>/logout?client_id=<client-id>&logout_uri=https%3A%2F%2Fadmin.example.com%2F"}
```

## その他

### システム基盤とのインタフェース

#### 認証機能有効化設定

管理者Web向けのコンテナと、他の利用者向けのコンテナで、認証方式が異なる場合がある。そのため、認証・認可機能は、環境変数（アプリケーションプロパティ）で有効／無効を切り替えられるようにする。これにより、同一AP資材（JAR、コンテナイメージ）を利用していても、環境変数で切り替えられる。

| キー | 値 |
| --- | --- |
| KENPOAPP_AUTH_COGNITO_ENABLED | true |
| KENPOAPP_AUTH_COGNITO_USERADMIN_ENABLED | true（アカウント管理を使用する場合） |

#### Cognito（管理者Web用User Pool）

| 項目 | 設定 |
| --- | --- |
| サインアップ | セルフサインアップを無効化する（アカウント管理による作成のみ）。 |
| App Client | 管理者Web用のApp Clientを定義する。クライアントシークレットを使用する（コンフィデンシャルクライアント）。認可コードフローを許可し、暗黙的フロー（Implicit）は許可しない。 |
| コールバックURL | `https://<ホスト>/admin/api/v1/auth/callback/cognito`のみを登録する。 |
| ログアウトURL | ログアウト後の遷移先のURLのみを登録する。 |
| スコープ | `openid`、`email`を許可する。 |
| ドメイン | 認証画面のドメインを定義する。 |
| トークンの有効期間 | IDトークンの有効期間は、ログイン処理の間に有効であれば足りる（既定を使用）。アクセストークン・リフレッシュトークンは、APでは使用しない。 |
| グループ | 使用しない。ロールは、DBで管理する。 |
| Lambdaトリガー | Pre Token Generationは、使用しない。 |

#### ALB

| 項目 | 設定 |
| --- | --- |
| 認証機能 | ALBのCognito認証連携機能は、使用しない。 |
| 転送 | API用のパス（`/admin/api/*`）を、ECSのターゲットグループへ転送する。 |
| ヘッダ | `X-Forwarded-Proto`、`X-Forwarded-Host`を、ECSへ渡す。 |
| スティッキーセッション | 使用しない（セッションは共有データストアで保持する）。 |
| リスナー | HTTPSのみとする（セッションCookieの`Secure`属性のため）。 |

#### ECSタスクの権限・ネットワーク

- ECSタスクロールに、管理者Web用User Poolに対するCognito Admin APIの実行権限（`cognito-idp:AdminCreateUser`、`AdminGetUser`、`AdminDisableUser`、`AdminEnableUser`、`AdminDeleteUser`、`AdminUserGlobalSignOut`、`ListUsers`）を、管理者Web用User PoolのARNに限定して付与する。
- ECSタスクから、Cognitoのトークンエンドポイント（認証画面のドメイン）、JWKSの取得先、Cognito APIのエンドポイントへ到達できる経路（NATゲートウェイまたはVPCエンドポイント）を確保する。
- ECSタスクから、Aurora PostgreSQL（セッションの保存先）へ接続できること。セッションの読み書きは、要求ごとに発生するため、HikariCPのプールの上限は、業務データへのアクセスと合わせて設計する。

#### セッションの保存先（Aurora PostgreSQL）

セッションのテーブルを、DB設計で作成する。テーブルの定義は、「利用するDBテーブル」に示す。DBのバックアップ・保持期間の方針（データライフサイクル管理）は、セッションのテーブルを対象外とする（有効期限切れのセッションは、本機能が削除する）。

#### IPアドレス制限

IPアドレス指定のアクセス制御は本機能では提供しない。本機能は、IPアドレスによる判定を行わない。

#### プロパティの外部管理

接続情報などの設定値は、Systems Manager Parameter Store（SSMパラメータストア）で外部管理し、APへ受け渡す。秘密情報（クライアントシークレット）は、Secrets Managerで管理する。

読み込みは、「FW_J_BACKEND_11 プロパティ管理」機能の「[Spring Cloud for AWSのParameter Store統合機能](https://docs.awspring.io/spring-cloud-aws/docs/3.3.0/reference/html/index.html#spring-cloud-aws-parameter-store)」および「Secrets Manager統合機能」により実施する。

| 論理名 | 保管先 | パラメータ名 | データ型 |
| --- | --- | --- | --- |
| issuer-uri | SSMパラメータストア | /(ベースパス)/spring.security.oauth2.client.provider.cognito.issuer-uri | String |
| App Client ID | SSMパラメータストア | /(ベースパス)/spring.security.oauth2.client.registration.cognito.client-id | String |
| クライアントシークレット | Secrets Manager | /(ベースパス)/spring.security.oauth2.client.registration.cognito.client-secret | SecureString相当（Secrets Manager） |
| コールバックURL | SSMパラメータストア | /(ベースパス)/spring.security.oauth2.client.registration.cognito.redirect-uri | String |
| 管理者Web用User Pool ID | SSMパラメータストア | /(ベースパス)/kenpoapp.auth.cognito.user-admin.user-pool-id | String |
| ログイン後・ログアウト後の遷移先のURL | SSMパラメータストア | /(ベースパス)/kenpoapp.auth.cognito.post-login-url など | String |

### 確認観点（異常系）

本機能の確認で、特に拒否されることを確認する観点を以下に示す。

| No | 観点 | 期待結果 | 確認する層 |
| --- | --- | --- | --- |
| 1 | セッションCookieなしで、業務APIを呼び出し | HTTPステータスコード401 | AP |
| 2 | 存在しない、または改ざんしたセッションIDで、業務APIを呼び出し | HTTPステータスコード401 | AP |
| 3 | 無操作時間を超過したセッションで、業務APIを呼び出し | HTTPステータスコード401 | AP |
| 4 | ログインからの経過時間を超過したセッションで、業務APIを呼び出し（操作を継続していた場合を含む） | HTTPステータスコード401 | AP（`KenpoAppSessionTimeoutFilter`） |
| 5 | コールバックで、`state`が一致しない | ログイン失敗（セッション確立なし） | AP |
| 6 | コールバックで、認可リクエストを保持するセッションがない（別のブラウザ、Cookieなし） | ログイン失敗（セッション確立なし） | AP |
| 7 | IDトークンの署名不正・`iss`不一致・`aud`不一致・期限切れ・`nonce`不一致 | ログイン失敗（セッション確立なし） | AP |
| 8 | アクセストークンを、IDトークンの代わりに受け渡し（`token_use`が`id`以外） | ログイン失敗（セッション確立なし） | AP（`KenpoAppCognitoTokenUseValidator`） |
| 9 | 必須クレームが不足しているIDトークン | ログイン失敗（セッション確立なし） | AP |
| 10 | ログイン成功時の、セッションIDの再生成（ログイン前のセッションIDでアクセスできない） | 再生成される | AP |
| 11 | CSRFトークンなし、または不正な値で、更新系のAPIを呼び出し | HTTPステータスコード403 | AP |
| 12 | 別サイトからの、POST（セッションCookieが送信されない）による更新系のAPI呼び出し | 拒否（Cookieなし：HTTPステータスコード401） | ブラウザ（`SameSite`）、AP |
| 13 | 利用停止・削除・強制サインアウトした後の、対象ユーザの既存セッションでの業務API呼び出し | HTTPステータスコード401 | AP |
| 14 | 利用停止したアカウントでの、再ログイン | 失敗（Cognitoが拒否） | Cognito |
| 15 | ログアウト後の、同じセッションIDでの業務API呼び出し | HTTPステータスコード401 | AP |
| 16 | `post-login-url`以外へのリダイレクト指定（リクエストパラメータ） | 無視される | AP |
| 17 | 複数のECSタスクに、要求が振り分けられた場合の、認証状態 | どのタスクでも、同じセッションで認証される | AP、DB |
| 18 | ログ・エラー応答への、IDトークン・セッションID・CSRFトークン・クライアントシークレットの出力 | 出力されない | AP |
| 19 | ロール変更・利用停止・作成・削除・強制サインアウトの実行 | 監査ログが出力される（成功・失敗とも） | AP |
| 20 | セッションのタイムアウト時間の設定値の変更（再ビルドなし） | 変更後の値で判定される | AP（プロパティ） |

### 利用するDBテーブル

本機能は、Spring Session JDBCの標準スキーマに基づく、以下のセッションのテーブルを使用する。テーブル名・カラム名は、DB設計の名称付与基準に従って定義する。

| テーブル（論理） | 標準スキーマでの名称 | 内容 | アクセス |
| --- | --- | --- | --- |
| セッション | SPRING_SESSION | セッションID、作成日時、最終アクセス日時、最大無操作時間、有効期限、プリンシパル名（ユーザ名）。 | 登録・参照・更新・削除 |
| セッション属性 | SPRING_SESSION_ATTRIBUTES | セッションの属性（認証情報、CSRFトークン、ログイン時刻）のシリアライズした値。 | 登録・参照・更新・削除 |

業務APで実装する、業務ユーザIDの紐付け、最終ログイン日時の更新、権限・対象データの属性の取得などの処理では、アカウント・権限等の各テーブルにアクセスする（本機能は、これらのテーブルにアクセスしない）。

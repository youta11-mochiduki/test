# ソフトウェアフレームワーク機能設計書（FW_J_ONLINE_09：アクセストークン認証・認可）

## 機能概要

### 概要

<figure>
![](images/FW_J_ONLINE_09/image1.png)
<figcaption><p><strong>図削除</strong></p></figcaption>
</figure>

自治体の健康管理システムおよびPMH母子保健から予予・請求システムにアクセスする際には、~~予予・請求システムの画面から~~事前に発行した組織単位のアクセストークンをリクエストに付与する必要がある。なお、健康管理システム用のアクセストークンは予予・請求システムのWeb画面から、PMH母子保健用のアクセストークンは予予・請求システムの運用作業により発行する。その際のアクセストークンをチェックし、組織を識別の上、認可処理や、アクセストークンの発行などを実現する機能を提供する。

![](images/FW_J_ONLINE_09/image2.png)アクセストークン認証構成図

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 認証済み判定 | YyskAuthenticationHolder.isAuthenticated() | 現在処理中のリクエストにおいて、ユーザが認証済みかどうか返却する。 |
| 認証済み組織情報取得 | YyskAuthenticationHolder.getUserDetails() | 認証済みの自治体オブジェクト等、組織情報を取得する。組織情報クラス（自治体クラス等）は業務側で定義する。組織情報クラス（自治体等）の区別については、返却されるオブジェクトの型により判定すること。<br>また、保持権限については、本メソッドで返却する組織情報オブジェクトより取得する。 |
| アクセストークン情報の取得<br>（アクセストークンをキー） | YyskAccessTokenService.findById(String accessToken) | アクセストークン文字列をキーに指定されたアクセストークンの情報を取得する。 |
| アクセストークン情報の取得<br>（組織種別と組織IDをキー） | YyskAccessTokenService.findAllByOrganizationTypeAndId(YyskAccessTokenOrganizationType organizationType, String organizationId) | 指定された組織種別、組織IDに紐づくアクセストークンの情報を取得する。ステータスによるフィルタリングは行わないため、呼び出し元ロジックで必要に応じてフィルタすること。 |
| アクセストークンの発行 | YyskAccessTokenService.register(YyskAccessTokenOrganizationType organizationType, String organizationId) | アクセストークンを生成し、DBに登録し、発行したアクセストークンを戻り値で返却する。ユーザへの通知（画面表示、メール送信など）は本機能では行わないため、必要に応じて呼び出し元で行うこと。 |
| 発行済みアクセストークンの無効化 | YyskAccessTokenService.revoke(String accessToken) | 指定されたアクセストークンを無効状態にする。 |
| アクセストークンのステータスチェック（ソフトウェアフレームワークの認証機能向け） | YyskAccessTokenService.checkStatusForAuthentication(YyskAccessToken accessToken) | ソフトウェアフレームワーク機能のアクセストークン認証処理として、アクセストークンのステータスをチェックし、必要に応じてステータス変更を行う。<br>本機能は業務コンポーネントからの利用を想定していない。 |
| アクセストークン認証の設定 | YyskAccessTokenAuthenticationHttpConfigurer.accessToken() | 認証フレームワークにアクセストークン認証設定を行うための設定を提供する。業務アプリケーションではこのメソッドを用いて、認証設定をアプリケーションに対して行う。 |

認可が必要なエンドポイントの設定は、Spring Securityに対して直接設定を行う。具体的な設定方法や設定例は、Spring Securityの公式ドキュメントを参照のこと。

- [Spring Security -Authorize HttpServletRequests](https://docs.spring.io/spring-security/reference/servlet/authorization/authorize-http-requests.html)

また、TERASOLUNA Server Frameworkからもドキュメントが提供されているため、必要に応じて*、*以下の開発ガイドラインを参照すると良い。

- [9.3. 認可 — TERASOLUNA Server Framework for Java (5.x) Development Guideline 5.9.0.RELEASE documentation](https://terasolunaorg.github.io/guideline/current/ja/Security/Authorization.html#web)

### 実装が必要な業務コンポーネント

本機能を利用するにあたり、以下の業務コンポーネントについて別途実装が必要となる。ソフトウェアフレームワークからはそれらのインタフェースを提供するため、業務コンポーネントとして実装すること。

| コンポーネント名（論理） | コンポーネント名（物理）<br>（提供するインタフェースの物理名） | 説明 |
| --- | --- | --- |
| 組織情報 | UserDetails | アクセス認証で利用する組織情報。インタフェースで定義する情報を業務コンポーネントにて返却するよう実装する。その他、業務処理上必要なユーザ情報は必要に応じて実装すること。 |
| 組織情報取得 | YyskAccessTokenAuthentication<br>OrganizationDetailsService | ユーザIDをキーに、アクセストークン認証で利用するユーザ情報（組織情報）をDB等から取得し、生成して返却するコンポーネント。前述したユーザ情報を返却する。 |
| セキュリティ設定 | SecurityFilterChain | Spring Securityに対するセキュリティ設定を行う。アクセストークン認証・認可の有効化設定や、URLごとの認可設定を定義する。詳細は、後述の実装例を参照のこと。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| spring-boot-starter-security | Spring Framework、Spring Bootを利用したアプリケーションで認証・認可・セキュリティ対策機能を実現するためのフレームワークおよびライブラリ。 |
| java.security.SecureRandom | セキュアな乱数（ランダム値）を生成する。アクセストークンの生成に用いる。 |
| commons-codec | 生成した乱数を文字列にエンコードする際に利用する。 |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

![](images/FW_J_ONLINE_09/image3.png)

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| jp.or.kkh.yysk.fw.web.auth<br>.common | HttpStatus<br>AccessDeniedHandler | 予予・請求システムで利用するアクセス拒否時の応答を返却するハンドラ。<br>※他の認証方式と共通 |
| jp.or.kkh.yysk.fw.web.auth<br>.common | YyskAuthenticationHolder | 予予・請求システムにおける各種認証状態を取得する。<br>※他の認証方式と共通 |
|  |  | アクセストークン認証を行うフィルタ。 |
|  |  | HTTPリクエストからアクセストークン認証に必要な情報（アクセストークン）を抽出する機能。 |
|  |  | アクセストークン認証を設定するHttpConfigurer。 |
|  |  | アクセストークン認証で利用する組織情報サービス。本IFを業務コンポーネントとして実装し、Bean定義する必要がある。 |
|  |  | アクセストークン認証において、認証処理を行う認証プロバイダ。 |
|  |  | アクセストークン認証で利用する認証オブジェクトクラス。 |
|  | YyskAccessTokenRepository | アクセストークンテーブルを操作するためのリポジトリインタフェース。 |
|  | YyskAccessTokenService | アクセストークン発行・無効化等、主な操作を提供するインタフェース。 |
|  | DefaultYyskAccessTokenService | YyskAccessTokenServiceの実装。 |

### 実現方式

#### 全体概要

認証・認可フレームワークとしてSpring Securityをベースとし、実現に必要なコンポーネントをカスタマイズ実装することで実現する。

アクセストークンを用いたAPI呼び出しにおける、各コンポーネントの関係とソフトウェアフレームワーク／業務コンポーネントの分担を以下に示す。

![](images/FW_J_ONLINE_09/image4.png)

#### アクセストークン

##### アクセストークンの概要

本機能でのアクセストークンは、認可としてだけでなく認証情報としても機能する。つまり、アクセストークンは各組織（自治体等）に紐づいており、アクセストークンから組織の特定ができるよう、アクセストークンにプレフィックスを付与して管理を行う。

認証が必要と設定したAPI呼び出しの際には、アクセストークンをリクエストヘッダに設定する。

クライアントからのアクセストークンは、HTTPリクエストの[Authorization](https://developer.mozilla.org/ja/docs/Web/HTTP/Headers/Authorization)ヘッダに設定されたものを本機能のアクセストークンとして取り扱う。Authorizationヘッダに設定する認証方式名はPMH予防接種を踏襲して"Bearer"とし、トークン文字列に組織を表すプレフィックスを付与することでトークン種別を識別可能とする。

Authorizationヘッダの設定例を以下に示す。

```
Authorization: Bearer muni2fK7xaL3KYrT6mfffaRyyfXfDV6b1sTdAQ7x82s9rQk
```

※「muniYWJjZGVmZ2hpamtsbW5vcHFyc3R1dnd4eXoxMjM0NTY」がアクセストークンだが、あくまでイメージである。

また、アクセストークンと合わせて、以下の属性をDBに保持して管理する。

- 組織種別

- 組織ID

- ステータス（利用前/有効/無効）

- 発行日時

- 更新日時

- 登録者

- 更新者

##### アクセストークンの生成

アクセストークンは各組織（自治体等）が予予・請求システムにアクセスする際の認証情報となり、かつアクセストークンには有効期限を設けない。そのため、アクセストークンは以下の通り生成し、一般的なトークンよりもより推測が困難な値とする。

- 暗号用に強化された乱数ジェネレータ（java.security.SecureRandom）を用いる。

- アクセストークンのエントロピーは256bitとし、base64urlを用いてエンコードする。

また、アクセストークンのフォーマットは以下の通りとする。

- 文字セットは、Bearerトークンで一般的に利用されるtoken68とする。（Base64urlはtoken68に包含される）

- アクセストークンの先頭に、組織を識別可能な4文字のprefixを付与する。\
  例：市区町村（**Muni**cipalities）の場合、"muni"

以下に、アクセストークンのイメージを示す。

```
muni2fK7xaL3KYrT6mfffaRyyfXfDV6b1sTdAQ7x82s9rQk
```

今後、自治体等以外にもアクセストークン認証を利用する組織が増えても対応可能とするために、アクセストークンの先頭に、組織を識別可能な4文字のプレフィックスを付与する。そのプレフィックスについては以下の通り定義する。

| 項番 | 組織名（Organization Name）              | プレフィックス |
| --- | --- | --- |
|    1 | 市区町村（**Muni**cipalities）           | muni           |
|    2 | 医療機関（**Medi**cal Institute）        | medi           |
|    3 | PMH母子保健（**Mate**rnal Child Health） | mate           |

##### アクセストークンがとり得るステータス

アクセストークンがとり得るステータスは以下の仕様とする。

| ステータス | 説明                                         |
| --- | --- |
| 利用前     | 発行されたが、まだ未使用な状態。             |
| 有効       | アクセストークンが使用され、有効である状態。 |
| 無効       | アクセストークンは無効で、使用できない状態。 |

"利用前"のアクセストークンを用いて本システムにリクエストされた場合、既に"有効"であったアクセストークンは"無効"とし、本システムは"利用前"のアクセストークンを"有効"に変更した上で、アクセスを許可する。これにより、有効なアクセストークンは1組織につき、1つに制限する。詳細は後述の「[(4)](#つの組織が保持可能なアクセストークン数) [1つの組織が保持可能なアクセストークン数](#つの組織が保持可能なアクセストークン数)」を参照のこと。

なお、既に利用中の"有効"なアクセストークンを無効にするには、新たにアクセストークンを発行し、かつ新たに発行したトークンで本システムにリクエストを行う必要がある。

##### 1つの組織が保持可能なアクセストークン数

1つの組織が保持可能なアクセストークン数は、ステータスごとに以下の仕様とする。

- 原則として1つの組織が利用可能なアクセストークンは1つとする。

- ただし、アクセストークンの入れ替え時に既存のアクセストークンが利用できない等のダウンタイムを無くすため、利用前のステータスのアクセストークンも1つ保持できる。

| ステータス | 1つの組織が保持可能な個数 |
| --- | --- |
| 利用前     | 1                         |
| 有効       | 1                         |
| 無効       | -（制限なし）             |

##### 新規発行時のアクセストークンの取り扱い

アクセストークンの発行は、既に発行済みのアクセストークンのステータス（無効を除く）に応じて、以下の通り発行する仕様とする。

- 発行前のアクセストークンの有無、ステータスにかかわらず、新たに発行するアクセストークンは"利用前"のステータスで発行する。

- 既に"利用前"のアクセストークンが存在する場合、既に存在する"利用前"のアクセストークンは無効として、新たに"利用前"のアクセストークンを発行する。

- アクセストークンの発行により、既に発行済みの"有効"ステータスのアクセストークンのステータスが変化する等、影響はないものとする。

| 発行前のアクセストークン | 発行前のアクセストークン | 発行後のアクセストークン | 発行後のアクセストークン |
| --- | --- | --- | --- |
| 利用前 | 有効 | 利用前 | 有効 |
| － | － | ★ | － |
| － | A | ★ | A |
| A | B | ★<br>（Aは無効） | B |
| A | － | ★<br>（Aは無効） | － |

A,B：既存のアクセストークン、★：新規に発行したアクセストークン

#### 認証処理

Spring Securityでアクセストークン認証処理をハンドリングするため、アクセストークン認証用の認証フィルタ（YyskAccessTokenAuthenticationFilter）を実装し、Spring Securityに設定・組み込みを行う。

具体的な認証処理（アクセストークンテーブルとの照合、対応する~~自治体・医療機関~~組織情報の取得等）は、Spring Securityから提供される[AuthenticationProvider](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/authentication/AuthenticationProvider.html)を実装（YyskAccessTokenAuthenticationProvider）することで実現する。

#### 組織情報の取得

本機能で取り扱う組織情報は、業務に強く依存するため業務コンポーネントとして実装する分担とする。具体的には、組織情報を定義する[UserDetails](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/userdetails/UserDetails.html)インタフェースと、その組織情報をRDB等から取得する処理を実装するYyskAccessTokenAuthentication\
OrganizationDetailsServiceインタフェースの具体実装は業務コンポーネントとする。

認可が成功した後は、業務コンポーネントのRestControllerを呼び出す。その後のControllerで認証済みの組織情報を取得するために、[SecurityContextHolder](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/context/SecurityContextHolder.html)から[Authentication](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/Authentication.html)内の[UserDetails](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/userdetails/UserDetails.html)を取得する処理を実装し、[1.2](#api一覧) [API一覧](#api一覧)の「認証済み組織情報取得」（YyskAuthenticationHolder）をとして提供する。

#### エラー応答

未認証リクエストおよび認可エラーリクエストのハンドリング、エラー応答についてはソフトウェアフレームワーク機能で行う。それぞれの場合におけるエラー応答および実装について、以下に示す。

| エラー種別 | エラー応答 | エラー応答 | 実装 |
| --- | --- | --- | --- |
| エラー種別 | HTTPステータスコード | レスポンスボディ | 実装 |
| 認証エラー | 401 | － | HttpStatusEntryPoint |
| 認可エラー | 403 | － | HttpStatusAccessDeniedHandler<br>※本機能で実装 |

#### その他

本機能にはログアウト機能は存在しない。アクセストークンが認証情報として機能する関係で、セッションは存在せず完全にステートレスであるためである。

## 機能詳細

### アクセストークン認証・認可処理

アクセストークン認証処理についてはAPIとしての提供は行わず、ソフトウェアフレームワークで透過的に実施する。そのため、業務コンポーネントとしては、アクセストークン認証・認可機能の有効化設定のみを実施すればよい。

まず、アクセストークン認証・認可処理のコンポーネント構成、業務コンポーネントとソフトウェアフレームワークの関係を以下に示す。

![](images/FW_J_ONLINE_09/image4.png)

| コンポーネント種別 | コンポーネント名 | 説明 |
| --- | --- | --- |
| 業務コンポーネント | － | 必要な業務処理を実装した業務コンポーネント |
| 業務コンポーネント | 組織情報取得機能実装 | アクセストークン認証・認可で利用する組織情報をDB等から取得し、返却する機能。業務コンポーネントとして実装が必要である。 |
| 業務コンポーネント | 組織実装 | 組織情報を保持するオブジェクトクラスの実装。業務コンポーネントとして実装が必要である。 |
|  | 認証・認可フィルタ | 透過的にアクセストークン認証・認可処理を行う機能。 |
|  | 組織情報取得機能I/F | アクセストークン認証・認可が組織情報取得機能を呼び出すためのインタフェース。 |
|  | 組織I/F | アクセストークン認証・認可が組織を取り扱うためのインタフェース。 |
|  | 認証状態取得機能 | 認証状態の取得を行うAPIを提供する。 |

#### アクセストークン認証・認可設定（YyskAccessTokenAuthenticationHttpConfigurer）

YyskAccessTokenAuthenticationHttpConfigurerを利用することで、業務アプリケーションに対してアクセストークン認証・認可の有効化設定を実施することが可能である。

YyskAccessTokenAuthenticationHttpConfigurerクラスが提供するメソッドの一覧を以下に示す。

また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| get | 認証フレームワーク（Spring Security）に対してアクセストークン認証・認可機能の設定を行う。 | I | － | － | － |
| get | 認証フレームワーク（Spring Security）に対してアクセストークン認証・認可機能の設定を行う。 | O | アクセストークン認証・認可機能設定 | httpConfigurer | YyskAccessTokenAuthenticationHttpConfigurer |

##### YyskAccessTokenAuthenticationHttpConfigurer.get ()メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| アクセストークン認証・認可機能設定 | httpConfigurer |  | Spring SecurityのSecurityFilterChainのBean定義において、HttpSecurity#withメソッドに本メソッドの戻り値を渡す。詳細は利用例を参照。 |

###### 処理ロジック

####### 認証設定オブジェクトにアクセストークン認証・認可の設定

アクセストークン認証・認可の設定を行う。具体的には、アクセストークン認証・認可フィルタ、アクセストークン認証プロバイダの設定を行う。

###### 例外

- Exception

  - 設定途中で何らかのエラーが発生した場合\
    （親クラスである[AbstractHttpConfigurer](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/config/annotation/SecurityConfigurer.html)を継承している）

#### 組織コンポーネント（UserDetails, CredentialsContainer）

ソフトウェアフレームワーク機能のアクセストークン認証・認可は、組織コンポーネント、および組織情報取得コンポーネントを利用して組織情報をDB等から取得し、フレームワークに認証状態を設定する。しかし、組織コンポーネント、および組織情報取得コンポーネントは業務色が強いため、ソフトウェアフレームワークとして実装はせず、インタフェースのみを提供することとする。

業務コンポーネントとしてはソフトウェアフレームワークから提供するインタフェースを用いて、組織コンポーネント、および組織情報取得コンポーネントを実装すること。

ここでは、組織コンポーネントの実装のためのUserDetailsインタフェースについて示す。また、UserDetailsの実装時にはCredentialsContainerインタフェースの実装も合わせて行うことが推奨されているため、実施すること。

なお、UserDetailsインタフェース等の実装方法については、以下も参考にするとよい。

- [UserDetails :: Spring Security](https://docs.spring.io/spring-security/reference/servlet/authentication/passwords/user-details.html)

- [9.2. 認証 — TERASOLUNA Server Framework for Java (5.x) Development Guideline 5.9.0.RELEASE documentation](https://terasolunaorg.github.io/guideline/current/ja/Security/Authentication.html#userdetails)

UserDetailsインタフェースおよびCredentialsContainerインタフェースで実装が必要なメソッドの一覧を以下に示す。

また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| getAuthorities | 組織が持つ権限の<br>コレクションを返却する。nullは許容しない。 | I | － | － | － |
| getAuthorities | 組織が持つ権限の<br>コレクションを返却する。nullは許容しない。 | O | 権限コレクション | authorities | Collection&lt;? extends GrantedAuthority&gt; |
| getPassword | 認証で利用するパスワード（ハッシュ）を返却する。※アクセストークン認証では不要だが、ID/PW認証で利用する場合は必要。 | I | － | － | － |
| getPassword | 認証で利用するパスワード（ハッシュ）を返却する。※アクセストークン認証では不要だが、ID/PW認証で利用する場合は必要。 | O | パスワード | password | String |
| getUsername | 認証で利用するIDを返却する。nullは許容しない。 | I | － | － | － |
| getUsername | 認証で利用するIDを返却する。nullは許容しない。 | O | ユーザ（組織）名（ID） | username | String |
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

| 論理項目名             | 物理項目名 | データ型 | 備考               |
| --- | --- | --- | --- |
| ユーザ（組織）名（ID） | username   | String   | nullを許容しない。 |

###### 処理ロジック

フィールドで保持するユーザ（組織）名（ID）を返却するように実装する。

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

#### 組織情報取得コンポーネント（YyskAccessTokenAuthenticationOrganizationDetailsService）

アクセストークン認証ではフレームワークに認証状態を設定する際に組織情報が必要となる。その組織情報を取得コンポーネントの実装のためのYyskAccessTokenAuthenticationOrganizationDetailsServiceインタフェースで実装が必要なメソッドの一覧を以下に示す。

また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| loadOrganizationByOrganizationId | 組織種別および組織IDに紐づく組織情報を取得する。 | I | 組織種別 | organizationType | YyskAccessTokenOrganizationType |
| loadOrganizationByOrganizationId | 組織種別および組織IDに紐づく組織情報を取得する。 | I | 組織ID | organizationId | String |
| loadOrganizationByOrganizationId | 組織種別および組織IDに紐づく組織情報を取得する。 | O | 組織情報 | userDetails | UserDetails |

##### YyskAccessTokenAuthenticationOrganizationDetailsService . loadOrganizationByOrganizationIdメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 組織種別 | organizationType | YyskAccessTokenOrganizationType | nullを許容しない。 |
| 組織ID | organizationId | String | nullを許容しない。 |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 組織情報 | userDetails | UserDetails | nullを許容しない。（該当する組織情報が見つからない場合はUsernameNotFoundExceptionをスローする。） |

###### 処理ロジック

####### 組織情報の取得

DB等から、該当する組織情報を取得する。

####### 組織情報の生成・返却

取得した組織情報をもとに、UserDetailsの実装クラスのオブジェクトを生成する。

なお、権限のGrantedAuthorityの生成時には、[AuthorityUtils.createAuthorityList](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/authority/AuthorityUtils.html#createAuthorityList(java.lang.String...))を利用するとよい。

###### 例外

- [UsernameNotFoundException](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/userdetails/UsernameNotFoundException.html)

  - 該当する組織情報が見つからない場合にスローする。

  - Spring Securityが提供する例外クラスである。（org.springframework.security.core.userdetails.UsernameNotFoundException）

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
| getUserDetails | 認証済みの自治体オブジェクト等、組織情報を取得する。 | I | － | － | － |
| getUserDetails | 認証済みの自治体オブジェクト等、組織情報を取得する。 | O | 認証済みの組織オブジェクト | organizationDetails | UserDetails |

※UserDetailsのUserという言葉は、アクセストークン認証・認可においては組織（Organization）を指す。本機能は他の認証方式で共通であるのと、利用する認証フレームワークの影響を受ける関係で、Userという表現となっている。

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
| 認証済みの組織オブジェクト | organizationDetails | UserDetails | 未認証の場合はnullを返却する。実際の具体的なデータ型に適宜キャストして利用すること。後述のYyskAccessTokenAuthentication<br>OrganizationDetailsServiceで実装・定義する実際の具体的なデータ型がここで取得できる。 |

###### 処理ロジック

####### 認証コンテキストの取得

認証フレームワークであるSpring Securityが提供する機能を用いて、認証コンテキストを取得する。

####### 認証済みの組織オブジェクトの返却

取得した認証コンテキストから組織オブジェクトを返却する。なお、未認証の場合はnullを返却する。

###### 例外

なし。

### アクセストークン管理

アクセストークン管理機能では、アクセストークンの発行や無効化の機能を提供する。

まずは、アクセストークン管理のコンポーネント構成と、業務コンポーネントとソフトウェアフレームワークの関係を以下に示す。

なお、図ではアクセストークン発行を例として示しているが、アクセストークン無効化等、他のアクセストークン管理操作でも同様である。

アクセストークン管理業務自体は、ID/PW認証でログインしたユーザにより実施されるため、本機能と併用される。

![](images/FW_J_ONLINE_09/image5.png)

| コンポーネント種別 | コンポーネント名 | 説明 |
| --- | --- | --- |
| 業務コンポーネント | － | 必要な業務処理を実装した業務コンポーネント |
|  | AJAXクライアント | クライアントAPからサーバAPに通信する際に利用する。 |
|  | ID/PW認証・認可 | 予予・請求システムが提供する画面を通じてアクセスする際の認証。例えば、ID/PW認証でログインしたユーザがアクセストークン発行業務を実施する際に、トークン発行してよいかを認可するといった際に必要となる。<br>詳細はID/PW認証・認可の設計書を参照。 |
|  | アクセストークン認証・認可 | アクセストークンの発行や無効化処理を行うAPIを提供する。 |

本機能が提供するAPIの仕様を以下に示す。

#### YyskAccessTokenServiceクラス

アクセストークン発行・無効化等の機能を提供する。

YyskAccessTokenServiceクラスで提供するメソッドの一覧を以下に示す。\
また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| findById | 指定されたアクセストークンの情報を取得する。 | I | アクセストークン | accessToken | String |
| findById | 指定されたアクセストークンの情報を取得する。 | O | アクセストークンオブジェクト | － | YyskAccessToken |
| findAllByOrganizationTypeAndId | 指定された組織種別、組織IDに紐づくアクセストークンの情報を取得する | I | 組織種別 | organizationType | YyskAccessTokenOrganizationType |
| findAllByOrganizationTypeAndId | 指定された組織種別、組織IDに紐づくアクセストークンの情報を取得する | I | 組織ID | organizationId | String |
| findAllByOrganizationTypeAndId | 指定された組織種別、組織IDに紐づくアクセストークンの情報を取得する | O | アクセストークンオブジェクト | － | YyskAccessToken |
| register | アクセストークンを生成し、DBに登録して返却する。 | I | 組織種別 | organizationType | YyskAccessTokenOrganizationType |
| register | アクセストークンを生成し、DBに登録して返却する。 | I | 組織ID | organizationId | String |
| register | アクセストークンを生成し、DBに登録して返却する。 | O | アクセストークンオブジェクト | － | YyskAccessToken |
| revoke | 指定されたアクセストークンを無効状態にする。 | I | アクセストークン | accessToken | String |
| revoke | 指定されたアクセストークンを無効状態にする。 | O | － | － | － |
| checkStatusForAuthentication | ソフトウェアフレームワーク機能のアクセストークン認証処理として、アクセストークンのステータスをチェックする。必要に応じてステータスを更新する。 | I | アクセストークンオブジェクト | accessToken | YyskAccessToken |
| checkStatusForAuthentication | ソフトウェアフレームワーク機能のアクセストークン認証処理として、アクセストークンのステータスをチェックする。必要に応じてステータスを更新する。 | O | － | － | － |

##### YyskAccessTokenService. findByIdメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名       | 物理項目名  | データ型 | 備考 |
| --- | --- | --- | --- |
| アクセストークン | accessToken | String   |      |

###### 出力情報 

| 論理項目名                   | 物理項目名  | データ型        | 備考 |
| --- | --- | --- | --- |
| アクセストークンオブジェクト | accessToken | YyskAccessToken |      |

出力項目であるYyskAccessTokenの項目は以下の通り。

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| アクセストークン | accessToken | String |  |
| 組織種別 | organizationType | YyskAccessTokenOrganizationType | 組織種別を示すEnum。 |
| 組織ID | organizationId | String |  |
| ステータス | status | YyskAccessTokenStatus | ステータスを示すEnum。 |
| 発行日時 | createdAt | ZonedDateTime |  |
| 更新日時 | updateAt | ZonedDateTime |  |
| 発行者 | createdBy | String |  |
| 更新者 | updatedBy | String |  |

###### 処理ロジック

####### アクセストークンの取得

DBよりアクセストークンを取得する。

###### 例外

なし

##### YyskAccessTokenService. findAllByOrganizationTypeAndIdメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 組織種別 | organizationType | YyskAccessTokenOrganizationType | Enum。 |
| 組織ID | organizationId | String | 自治体ID等、組織を識別するID。 |

###### 出力情報 

| 論理項目名                   | 物理項目名  | データ型        | 備考 |
| --- | --- | --- | --- |
| アクセストークンオブジェクト | accessToken | YyskAccessToken |      |

###### 処理ロジック

####### アクセストークンの取得

DBからアクセストークンを取得する。

###### 例外

なし

##### YyskAccessTokenService.registerメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 組織種別 | organizationType | YyskAccessTokenOrganizationType | Enum。 |
| 組織ID | organizationId | String | 自治体ID等、組織を識別するID。 |

###### 出力情報 

| 論理項目名                   | 物理項目名  | データ型        | 備考 |
| --- | --- | --- | --- |
| アクセストークンオブジェクト | accessToken | YyskAccessToken |      |

出力項目であるYyskAccessTokenの項目は以下の通り。

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| アクセストークン | accessToken | String |  |
| 組織種別 | organizationType | YyskAccessTokenOrganizationType | 組織種別を示すEnum。 |
| 組織ID | organizationId | String |  |
| ステータス | status | YyskAccessTokenStatus | ステータスを示すEnum。 |
| 発行日時 | createdAt | ZonedDateTime |  |
| 更新日時 | updateAt | ZonedDateTime |  |
| 発行者 | createdBy | String |  |
| 更新者 | updatedBy | String |  |

###### 処理ロジック

####### アクセストークンの生成

疑似乱数生成器を用いて乱数を生成する。生成した乱数をBase64Urlでエンコードし、文字列にする。

####### 既存の利用前ステータスのアクセストークンの無効化

既存の利用前ステータスのアクセストークンを無効ステータスに更新する。

####### 生成したアクセストークンを登録

生成したアクセストークンを利用前ステータスとして、DBに登録する。

###### 例外

なし

##### YyskAccessTokenService.revokeメソッド

###### 事前条件

無効化したいアクセストークン文字列が分かっている。

###### 入力情報

| 論理項目名       | 物理項目名  | データ型 | 備考 |
| --- | --- | --- | --- |
| アクセストークン | accessToken | String   | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 処理ロジック

####### アクセストークンの無効化

引数で渡されたアクセストークンについて、ステータスを無効とするリポジトリメソッドを呼び出す。

###### 例外

なし。

##### YyskAccessTokenService.checkStatusForAuthenticationメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名       | 物理項目名  | データ型 | 備考 |
| --- | --- | --- | --- |
| アクセストークン | accessToken | String   | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 処理ロジック

####### ステータス判定

ステータスごとに、判定を行う。

ACTIVEの場合、有効なので何もせずリターンする。

PENDINGの場合、チェックはOK。ただし、このトークンのステータスをACTIVEに変更し、既存のACTIVEなトークンはREVOKEDとして無効化する。

REVOKEDの場合、無効なのでBadCredentialsExceptionをスローする。

###### 例外

REVOKEDの場合、無効なのでBadCredentialsExceptionをスローする。

### プロパティ／環境変数

本機能で利用可能なプロパティの一覧を以下に示す。

| プロパティ名称 | プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- | --- |
| yysk.auth.access-token | yysk.auth.access-token | - | - |  |  |
|  | enabled | - | アクセストークン認証有効化フラグ | false | 同一AP資材で、環境変数によってアクセストークン認証を有効に切り替えたい場合に使用する。<br>実際には環境変数としてAP起動時に設定することを想定しており、その際の値は「YYSK_AUTH_ACCESSTOKEN_ENABLED=true」となる。 |

## 利用例

本機能の利用例を以下に示す。

### アクセストークン認証・認可の設定

#### 必要なBeanの定義

```
import jp.or.kkh.yysk.fw.web.auth.accesstoken.YyskAccessTokenAuthenticationHttpConfigurer;
import jp.or.kkh.yysk.fw.web.auth.common.HttpStatusAccessDeniedHandler;
import org.springframework.boot.actuate.autoconfigure.security.servlet.EndpointRequest;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpStatus;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.annotation.web.configurers.RequestCacheConfigurer;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.HttpStatusEntryPoint;

@Configuration
public class YyskSampleWebConfig {

    @Bean
    SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {  // (1)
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
            .with(YyskAccessTokenAuthenticationHttpConfigurer.get(), Customizer.withDefaults())  // (3)
            .authorizeHttpRequests(authorize -> authorize  // (4)
                // 認証不要なエンドポイント
                .requestMatchers("/api/permit-all").permitAll()
                // USER権限が必要なエンドポイント
                .requestMatchers("/api/user/**").hasRole("USER")  // (5)
                // ADMIN権限が必要なエンドポイント
                .requestMatchers("/api/admin/**").hasRole("ADMIN")
                // その他のリクエストは全て認証が必要
                .anyRequest().authenticated()
            );
        return http.build();  // (6)
    }
}
```

1)  アプリケーションのConfigクラスで、SecurityFilterChainのBean定義を行うメソッドを定義する。

2)  CSRF対策の無効化やエラー応答の設定など、アクセストークン認証・認可に必要な設定を行う。

3)  HttpSecurityのwithメソッドを用いて、アクセストークン認証の有効化設定を行う。

4)  各エンドポイントに対する認可設定を行う。\
    認可が必要なエンドポイントの設定は、Spring Securityに対して直接設定を行う。具体的な設定方法や設定例は、Spring Securityの公式ドキュメントを参照のこと。[Spring Security -Authorize HttpServletRequests](https://docs.spring.io/spring-security/reference/servlet/authorization/authorize-http-requests.html)

また、TERASOLUNA Server Frameworkからもドキュメントが提供されているため、必要に応じて*、*以下の開発ガイドラインを参照すると良い。

[9.3. 認可 — TERASOLUNA Server Framework for Java (5.x) Development Guideline 5.9.0.RELEASE documentation](https://terasolunaorg.github.io/guideline/current/ja/Security/Authorization.html#web)

5)  ロールの指定には、hasRole(ロール名)のメソッドを利用すること。hasRoleメソッドでは**UserDetailsのgetAuthoritiesで返却する全てのGrantedAuthorityに"ROLE_"のプレフィックスを付与しないと動作しない。**（hasRole("権限名")＝hasAuthority(ROLE_権限名)となる。）

6)  http.build()メソッドを呼び出して、SecurityFilterChainを返却する。

#### 組織コンポーネントの実装

```
import java.io.Serial;
import java.util.Collection;
import lombok.AllArgsConstructor;
import org.springframework.security.core.CredentialsContainer;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.userdetails.UserDetails;

@AllArgsConstructor
public class MunicipalityOrganizationDetails implements UserDetails, CredentialsContainer { // (1)

    @Serial
    private static final long serialVersionUID = 6422814202474816246L;

    /**
     * 自治体ID
     */
    private final String municipalityId; // (2)

    /**
     * パスワード
     */
    private String password;

    /**
     * 保持権限
     */
    private final Collection<? extends GrantedAuthority> authorities;

    @Override
    public Collection<? extends GrantedAuthority> getAuthorities() { // (3)
        return authorities;
    }

    @Override
    public String getPassword() { // (4)
        // アクセストークン認証・認可では使用しないが、ID/PW認証などで利用する場合は設定する。
        return password;
    }

    @Override
    public String getUsername() { // (5)
        // 組織ID（ここだと、自治体ID）を設定して返却する。
        return municipalityId;
    }

    @Override
    public void eraseCredentials() { // (6)
        // パスワードをクリアする。
        password = null;
    }
}
```

2)  UserDetails, CredentialsContainerを実装したクラスを作成する。

3)  業務処理に応じて、必要なフィールドを定義する。

4)  権限のコレクションを返却するUserDetails#getAuthoritiesメソッドを実装する。

5)  パスワードを返却するUserDetails#getPasswordメソッドを返却する。本機能ではパスワードは利用しないが、他の認証方式と本組織クラスを共用する場合には定義が必要な可能性があるため、確認すること。本機能として、パスワードは返却されても問題はない。

6)  組織を識別し認証に用いるIDを返却するUserDetails#getUsernameメソッドを実装する。

7)  パスワードをクリアするCredentialsContainer#eraseCredentialsメソッドを実装する。

#### 組織情報取得コンポーネントの実装

```
import java.util.Collection;

import jp.or.kkh.yysk.domain.model.MaternalChildHealth;
import jp.or.kkh.yysk.domain.model.MedicalInstitution;
import jp.or.kkh.yysk.domain.model.Municipality;
import jp.or.kkh.yysk.domain.repository.MaternalChildHealthRepository;
import jp.or.kkh.yysk.domain.repository.MedicalInstitutionRepository;
import jp.or.kkh.yysk.domain.repository.MunicipalityRepository;
import jp.or.kkh.yysk.fw.web.auth.accesstoken.YyskAccessTokenAuthenticationOrganizationDetailsService;
import jp.or.kkh.yysk.fw.web.auth.accesstoken.YyskAccessTokenOrganizationType;
import lombok.RequiredArgsConstructor;
import org.jspecify.annotations.NonNull;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.AuthorityUtils;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UsernameNotFoundException;

@RequiredArgsConstructor
public class YyskAccessTokenAuthenticationOrganizationDetailsServiceImpl implements
    YyskAccessTokenAuthenticationOrganizationDetailsService { // (1)

    /**
     * 自治体エンティティのリポジトリ
     */
    private final MunicipalityRepository municipalityRepository;

    /**
     * 医療機関エンティティのリポジトリ
     */
    private final MedicalInstitutionRepository medicalInstitutionRepository;

    /**
     * PMH母子保健組織エンティティのリポジトリ
     */
    private final MaternalChildHealthRepository maternalChildHealthRepository;

    @NonNull
    @Override
    public UserDetails loadOrganizationByOrganizationId(
        @NonNull YyskAccessTokenOrganizationType organizationType,
        @NonNull String organizationId)
        throws UsernameNotFoundException { // (2)

        // 組織種別に応じて、対応する組織コンポーネントを生成するメソッドを呼び出す。
        return switch (organizationType) {
            // 組織種別が自治体の場合
            case MUNICIPALITY -> createMunicipality(organizationId);
            // 組織種別が医療機関の場合
            case MEDICAL_INSTITUTION -> createMedicalInstitution(organizationId);
            // 組織種別がPMH母子保健の場合
            case MATERNALCHILD_HEALTH -> createMaternalChildHealth(organizationId);
        };
    }

    private UserDetails createMunicipality(String organizationId) {

        // 対応する自治体を取得する。
        Municipality municipality = municipalityRepository.findById(organizationId);

        // 対応する自治体が見つからなかった場合、UsernameNotFoundExceptionをスローする。
        if (municipality == null) {
            throw new UsernameNotFoundException("message"); // (3)
        }

        // DB等から取得した権限リストを、Spring SecurityのGrantedAuthorityに変換する。
        Collection<GrantedAuthority> authorities = AuthorityUtils.createAuthorityList(
            municipality.getAuthorities()); // (4)

        // UserDetailsを実装した組織クラスを生成して返却する。
        return new MunicipalityOrganizationDetails(
            municipality.getMunicipalityId(), municipality.getPassword(), authorities); // (5)
    }

    private UserDetails createMedicalInstitution(String organizationId) {
        // (省略) createMunicipalityと同様にMedicalInstitutionOrganizationDetailsを生成する。
    }

    private UserDetails createMaternalChildHealth(String organizationId) {
        // (省略) createMunicipalityと同様にMaternalChildHealthOrganizationDetailsを生成する。
    }
}
```

1)  YyskAccessTokenAuthenticationOrganizationDetailsServiceを実装したクラスを作成する。

2)  組織種別と組織IDから組織情報を取得するYyskAccessTokenAuthenticationOrganizationDetailsService#loadOrganizationByOrganizationIdメソッドを実装する。

3)  対応する~~自治体~~組織が見つからなかった場合、UsernameNotFoundExceptionをスローする。

4)  DBなどから取得した権限リストを、AuthorityUtils#createAuthorityListメソッドを利用して、Spring SecurityのGrantedAuthorityに変換する。Authority（権限）であるため、この際には**"ROLE_"プレフィックスが必要**となる。

5)  UserDetailsを実装した組織クラスを生成して、返却する。

#### アクセストークン認証・認可機能有効化フラグの設定

以下の値をAP実行環境の環境変数として設定し、アクセストークン認証・認可機能を有効化する。

```
YYSK_AUTH_ACCESSTOKEN_ENABLED=true
```

### 認証情報取得

```
import jp.or.kkh.yysk.domain.service.shared.MaternalChildHealthOrganizationDetails;
import jp.or.kkh.yysk.domain.service.shared.MedicalInstitutionOrganizationDetails;
import jp.or.kkh.yysk.domain.service.shared.MunicipalityOrganizationDetails;
import jp.or.kkh.yysk.fw.common.exception.SystemException;
import jp.or.kkh.yysk.fw.web.auth.common.YyskAuthenticationHolder;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class SampleRestController {

    @GetMapping("/")
    public SampleResponse hello() {
        UserDetails userDetails = YyskAuthenticationHolder.getUserDetails(); // (1)
        if (!(userDetails instanceof MunicipalityOrganizationDetails
            || userDetails instanceof MedicalInstitutionOrganizationDetails
            || userDetails instanceof MaternalChildHealthOrganizationDetails)) { // (2)
            throw new SystemException("");
        }

        SampleResponse response = new SampleResponse();
        response.setMessage("Hello " + userDetails.getUsername()); // (3)

        return response;
    }
}
```

1)  YyskAuthenticationHolder#getUserDetailsメソッドを利用して、UserDetailsオブジェクトを取得する。

2)  UserDetails~~を期待する具体的な型に変換する。~~が想定する組織情報の型であることを確認する。この例では、~~MunicipalityOrganizationDetailsのみを期待しており、そうでない~~市区町村（MunicipalityOrganizationDetails）、医療機関（MedicalInstitutionOrganizationDetails）、PMH母子保健（MaternalChildHealthOrganizationDetails）の組織情報を対象とし、いずれにも該当しない場合はシステム例外をスローする処理としている。

3)  変換した~~MunicipalityOrganizationDetails~~UserDetailsから、必要な情報を取得する。

### アクセストークン管理

```
import jp.or.kkh.yysk.fw.web.auth.accesstoken.YyskAccessToken;
import jp.or.kkh.yysk.fw.web.auth.accesstoken.YyskAccessTokenService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class GenerateAccessTokenServiceImpl implements GenerateAccessTokenService {

    /**
     * アクセストークンサービス
     */
    private final YyskAccessTokenService accessTokenService;  // (1)

    @Override
    public GenerateAccessTokenOutputDto generate(GenerateAccessTokenInputDto input) {
        // アクセストークンを生成する
        YyskAccessToken accessToken = accessTokenService.register(input.getOrganizationType(),
            input.getOrganizationId());  // (2)

        GenerateAccessTokenOutputDto output = new GenerateAccessTokenOutputDto();
        output.setAccessToken(accessToken.getAccessToken());
        return output;
    }

}
```

1)  YyskAccessTokenServiceをDIで受け取る。

2)  YyskAccessTokenService#registerメソッドを呼び出し、アクセストークンを生成する。

## その他

### システム基盤とのインタフェース

予予オンラインAPは、複数のアクターに対して個別にコンテナを起動してサービス提供を行うが、アクターごとに認証方式が異なるため、予予オンラインAPであってもコンテナごとに認証機能の有効/無効を切り替えられるようにする必要がある。

そのため、アクセストークン認証・認可機能は、環境変数（アプリケーションプロパティ）で、認証機能の有効/無効の切り替えができるよう機能を提供する。これにより、同一AP資材（JAR、コンテナイメージ）を利用していても、環境変数によってアクセストークン認証・認可機能の有効/無効の切り替えが可能になる。

環境変数によってアクセストークン認証・認可機能の有効/無効を切り替えるには、以下の通り設定する。この環境変数を設定した状態でアプリケーションを起動すれば、アクセストークン認証・認可機能は有効となる。

| キー                          | 値   |
| --- | --- |
| YYSK_AUTH_ACCESSTOKEN_ENABLED | true |

### 利用するDBテーブル

利用するテーブルの一覧を以下に示す。

| テーブル名（論理） | テーブル名（物理） | 説明 |
| --- | --- | --- |
| アクセストークンテーブル | t_access_token | アクセストークンを管理するテーブル。拡張性を持たせるため組織ごとにテーブル分割は行わず、本テーブルで一括して管理する。 |

# ソフトウェアフレームワーク機能設計書（FW_J_ONLINE_07：IDPW認証・認可）

## 機能概要

### 概要

オン資NW接続端末を利用する医療機関職員、自治体業務端末を利用する自治体職員、中央会・連合会業務端末を利用する中央会・連合会職員が本システムにアクセスする際のユーザID、パスワードを用いた認証機能や、ロールに応じた認可処理などを実現する機能を提供する。

![](images/FW_J_ONLINE_07/image1.png)

ID/PW認証・認可構成図

### API一覧

ログイン等の認証に関する共通のオンライン処理のエンドポイントとしてWebAPIの提供を行う。業務APは、これをクライアントAPから呼び出すことで各処理を実施することができる。Web APIの一覧を以下に示す。

- Web API

| WebAPI名 | HTTPメソッド | リクエスト | レスポンス | 説明 |
| --- | --- | --- | --- | --- |
| ログイン | POST | ボディ<br>・ID<br>・パスワード | ステータスコード<br>・認証結果<br>ヘッダ<br>・セッション（Set-Cookie）<br>ボディ<br>・ユーザ情報 | ID/PWを受け取り、認証を行う。認証結果はレスポンスのHTTPステータスコードで返却する。 |
| ログアウト | POST | ボディ<br>・なし | ステータスコード<br>・処理結果<br>ボディ<br>・なし | 認証済みの場合、セッションIDを無効化しログアウト処理を行う。 |
| スイッチユーザ開始 | POST | ボディ<br>・スイッチ先ユーザID | ステータスコード<br>・処理結果<br>ボディ<br>・スイッチ後のユーザ情報 | 既にログイン済みユーザに紐づけられたスイッチ可能ユーザが存在する場合、ログイン中にそのユーザにスイッチする。スイッチユーザ状態からさらにスイッチユーザを行う等、多重にスイッチユーザを行うことはできない。 |
| スイッチユーザ終了 | POST | ボディ<br>・なし | ステータスコード<br>・処理結果 | 既にスイッチ済みのユーザを解除し、元のログインユーザに戻す。 |

本機能が提供するプログラミングAPI（Javaコードから直接呼び出すAPI）の一覧を以下に示す。

- プログラミングAPI

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 認証済み判定 | YyskAuthenticationHolder.isAuthenticated() | 現在処理中のリクエストにおいて、ユーザが認証済みかどうか返却する。 |
| 認証済みユーザ情報取得 | YyskAuthenticationHolder.getUserDetails() | 認証済みのユーザオブジェクトを取得する。医療機関、自治体、中央会・連合会等ユーザ情報クラスは業務側で定義する。医療機関、自治体等の区別については、返却されるオブジェクトの型により判定すること。また、保持権限については、本メソッドで返却する組織情報オブジェクトより取得する。 |
| パスワードハッシュ化 | PasswordEncoder.encode(CharSequence rawPassword) | 渡された生のパスワードをハッシュ化して返却する。 |

### 実装が必要な業務コンポーネント

　本機能を利用するにあたり、以下の業務コンポーネントについて別途実装が必要となる。ソフトウェアフレームワークからはそれらのインタフェースを提供するため、業務コンポーネントとして実装すること。詳細は、「[2.3](#_Ref194988794)[実現方式](#_Ref194988794)」「[4](#_Toc192663398)[利用例](#_Toc192663398)」を参照のこと。

| コンポーネント名（論理） | コンポーネント名（物理）<br>（提供するインタフェースの物理名） | 説明 |
| --- | --- | --- |
| ユーザ情報 | YyskIdPwAuthUserDetails | ID/PW認証で利用するユーザ情報。インタフェースで定義する情報（例：ユーザID、パスワード、権限リスト等）はソフトウェアフレームワーク機能上必要なため、業務コンポーネントにて返却するよう実装する。その他、業務処理上必要なユーザ情報は必要に応じて実装すること。 |
| ユーザ情報取得 | YyskIdPwAuthUserDetailsService | ユーザIDをキーに、ID/PW認証で利用するユーザ情報をDB等から取得し、生成して返却するコンポーネント。前述したユーザ情報を返却する。 |
| 認証成功時処理 | ApplicationListener&lt;InteractiveAuthenticationSuccessEvent&gt; | ID/PW認証に成功した際の処理を定義する。認証成功履歴の登録などを想定している。実装は任意であり、実装しなくてもID/PW認証は動作する。 |
| 認証失敗時処理 | ApplicationListener&lt;AbstractAuthenticationFailureEvent&gt; | ID/PW認証に失敗した際の処理を定義する。アカウントロック用の認証失敗履歴の登録などを想定している。実装は任意であり、実装しなくてもID/PW認証は動作する。 |
| セキュリティ設定 | SecurityFilterChain | Spring Securityに対するセキュリティ設定を行う。ID/PW認証・認可の有効化設定や、URLごとの認可設定を定義する。詳細は、後述の実装例を参照のこと。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| spring-boot-starter-security | Spring Framework、Spring Bootを利用したアプリケーションで認証・認可・セキュリティ対策機能を実現するためのフレームワークおよびライブラリ。 |
| java.security.SecureRandom | セキュアな乱数（ランダム値）を生成する。セッションIDの生成に用いる。 |
| commons-codec | 生成した乱数を文字列にエンコードする際に利用する。 |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

![](images/FW_J_ONLINE_07/image2.png)

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| jp.or.kkh.yysk.fw.web.auth<br>.common | HttpStatus<br>AccessDeniedHandler | 予予・請求システムで利用するアクセス拒否時の応答を返却するハンドラ。<br>※他の認証方式と共通 |
| jp.or.kkh.yysk.fw.web.auth<br>.common | YyskAuthenticationHolder | 予予・請求システムにおける各種認証状態を取得する。<br>※他の認証方式と共通 |
|  |  | HTTPリクエストからID/PW認証に必要な情報を抽出する。 |
|  |  | ID/PW認証を行うフィルタ。 |
|  | YyskIdPwAuthHttpConfigurer | ID/PW認証を設定するHttpConfigurer。 |
|  |  | ID/PW認証で必要なセッション情報の取得を行うSecurityContextRepository実装。 |
|  | YyskIdPwAuthSwitchUserFilter | ID/PW認証・認可でのスイッチユーザ機能を実現するフィルタ。 |
|  | YyskIdPwAuthUserDetails | ID/PW認証・認可でのユーザ情報を定義するためのインタフェース。 |
|  | YyskIdPwAuthUserDetailsService | ID/PW認証・認可でユーザ情報を取得する機能のインタフェース。 |
|  | YyskIdPwAuthUserSessionService | ID/PW認証・認可でのユーザセッションの一連の操作を行うサービス。 |
|  |  | ID/PW認証・認可で利用するセッションを削除するログアウト処理を行う。 |
|  |  | YyskIdPwAuthUserSessionServiceの実装。 |

<span id="_Ref194988794" class="anchor"></span>

### 実現方式

#### 全体概要

認証・認可フレームワークであるSpring Securityをベースとし、実現に必要なコンポーネントをカスタマイズ実装することで実現する。

ログインおよびログイン後のAPI呼び出しにおける、各コンポーネントの関係とソフトウェアフレームワーク／業務コンポーネントの分担を以下に示す。

![](images/FW_J_ONLINE_07/image3.png)

#### 認証（ログイン）

ID/PW認証用の認証フィルタ（YyskIdPwAuthAuthenticationFilter）を実装し、Spring Securityに設定・組み込みを行うことで実現する。

認証要素はユーザIDとパスワード、またはユーザIDと仮パスワードの組み合わせとする。仮パスワードでの認証の場合は認証結果のパスワード変更フラグをtrueに設定してクライアントに応答を返却するので、クライアントはそのフラグをハンドリングし、パスワード変更処理をユーザに実施させること。

具体的な認証処理（パスワードの照合等）は、Spring Securityから提供される[DaoAuthenticationProvider](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/authentication/dao/DaoAuthenticationProvider.html)を参考に、YyskIdPwAuthAuthenticationProviderを実装することで実現する。YyskIdPwAuthAuthenticationProvider からは業務コンポーネントで実装するYyskIdPwAuthUserDetailsServiceを呼び出し、ユーザ情報をDBから取得して認証処理を行う。ユーザ情報については「[2.3.5](#セッションタイムアウト)[ユーザ情報](#セッションタイムアウト)」を参照すること。

#### 認可

認可処理は、Spring Securityから提供される[AuthorityAuthorizationManager](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/authorization/AuthorityAuthorizationManager.html)を利用する。ユーザは、エンドポイントで要求される権限（ロール）のいずれかを保持しているかを確認し、保持していることが確認できれば認可を行う。

なお、本機能でのロールと権限の取り扱いは以下の通りとする。

- 原則として、権限ではなくロールを用いた認可を推奨する。\
  [9.3. 認可 — Macchinetta Server Framework (1.x) Development Guideline 1.11.0.RELEASE documentation](https://macchinetta.github.io/server-guideline/current/ja/Security/Authorization.html#built-incommon-expressions)

- ただし、利用する認可フレームワーク（Spring Security）の仕様上、ロール（Role）は、"ROLE_"プレフィックスを持つ権限（Authority）として扱われるため、権限（Authority）とロール（Role）の区別を行い、適宜読み替えを行うこと。\
  例：ロール「ADMIN」は、権限「**ROLE_**ADMIN」となる。

- 「[3.1.2](#_Ref195690672)[ユーザ情報コンポーネントの実装](#_Ref195690672)」UserDetails#getAuthoritiesでは、Authority（権限）なので権限、つまりロールは"ROLE_"プレフィックスが付与されたAuthorityが返却される。一方で。「[4.1.1](#必要なbeanの定義)[必要なBeanの定義](#必要なbeanの定義)」で示すパスごとの認可設定時にhasRole()メソッドを用いる場合は、Role（ロール）なので、"ROLE_"プレフィックスは不要となる。\
  例：ロール「ADMIN」の場合、\
  UserDetails#getAuthoritiesでは、"ROLE_ADMIN"が返却され\
  認可設定時にhasRole()では、hasRole("ADMIN")となる。

#### セッション

クライアントは、ログイン成功後に返却するセッションIDをリクエストヘッダに付与することで、認証状態（セッション）を維持する。REST APIでは認証状態の維持はAuthorizationヘッダにステートレスなトークンを付与することで実現することが多いが、本機能ではステートフルなCookieを利用する。これは、サーバ側での同時ログイン制御やセッションIDのライフサイクル管理（ブラウザ終了時に削除）、ブラウザ上での複数タブ間での共有が容易である点が理由である。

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

##### セッションタイムアウト

サーバ側へのリクエストが一定時間行われなかった場合、そのセッションを無効化するセッションタイムアウト機能を実装する。セッションタイムアウト時間はプロパティにより変更可能とする。

#### ユーザ情報

本機能で取り扱うユーザ情報は、業務に強く依存するため業務コンポーネントとして実装する分担とする。具体的には、ユーザ情報を定義するYyskIdPwAuthUserDetails （[UserDetails](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/userdetails/UserDetails.html)インタフェースを親インタフェースとする）、そのユーザ情報をRDB等から取得する処理を実装するYyskIdPwAuthUserDetailsServiceを業務コンポーネントとして実装する必要がある。なお、YyskIdPwAuthUserDetailsは、初回ログイン時などパスワード変更が必要な場合の判定フラグや、仮パスワードおよびその有効期限等、予予・請求システムに必要なメソッドを追加定義したものである。

その後のControllerで認証済みのユーザ情報を取得するために、[1.2](#api一覧) [API一覧](#api一覧)の「認証済みユーザ情報取得」（YyskAuthenticationSecurityContextHolder）として[SecurityContextHolder](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/context/SecurityContextHolder.html)から[Authentication](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/Authentication.html)内の[UserDetails](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/userdetails/UserDetails.html)を取得する処理を実装し、提供する。

YyskIdPwAuthUserDetailsで定義するゲッターメソッド（フィールド）を以下に示す。

| 論理項目名 | 物理項目名<br>（ゲッターメソッド名） | 説明 | ログインAPIの認証結果で返却するか |
| --- | --- | --- | --- |
| ユーザID | getUsername() | ユーザID | ○ |
| パスワード<br>（ハッシュ化済） | getPassword() | ソフトウェアフレームワークで提供するPasswordEncoderでハッシュ化済みのパスワード | － |
| 仮パスワード<br>（ハッシュ化済） | getTemporaryPassword() | ソフトウェアフレームワークで提供するPasswordEncoderでハッシュ化済みの仮パスワード | － |
| 仮パスワード有効期限 |  | 仮パスワードの有効期限。仮パスワードの照合に成功しても有効期限が切れていれば照合NGとなる。 | － |
| 権限リスト | getAuthorities() | そのユーザが保持する権限のリスト。<strong>ロールは、"ROLE_"プレフィックスが付与された権限として取り扱う。</strong><br>例：管理者ロールはROLE_ADMIN | ○ |
| アカウント非有効期限切れフラグ | isAccountNonExpired() | アカウントが有効期限切れではないことを示すフラグ。デフォルトはtrueとなる。 | － |
| アカウント非ロックフラグ | isAccountNonLocked() | アカウントがロックされていないことを示すフラグ。デフォルトはtrueとなる。 | － |
| パスワード非期限切れフラグ | isCredentialsNonExpired() | パスワードが期限切れではないことを示すフラグ。デフォルトではtrueとなる。 | － |
| アカウント有効フラグ | isEnabled() | アカウントが有効状態であることを示すフラグ。デフォルトではtrueとなる。 | － |
| スイッチ可能ユーザIDコレクション | getSwitchableUsernames() | そのユーザがスイッチ可能なユーザのユーザIDのコレクション。 | ○ |
| パスワード要変更フラグ | isPasswordChangeRequired() | 仮パスワードで認証成功した場合等、パスワード変更が必要であることを示すフラグ。<br>※ソフトウェアフレームワーク機能内で判定して設定するため、業務コンポーネント設定は不要。 | ○ |
| その他、任意の業務情報 | ※シリアライズ可能な任意のオブジェクトのゲッターを定義する。 |  | ○ |

#### エラー応答

未認証リクエストおよび認可エラーリクエストのハンドリング、エラー応答についてはソフトウェアフレームワーク機能で行う。それぞれの場合におけるエラー応答および実装について、以下に示す。

| エラー種別 | エラー応答 | エラー応答 | 説明 | 実装 |
| --- | --- | --- | --- | --- |
| エラー種別 | HTTPステータスコード | レスポンスボディ | 説明 | 実装 |
| 認証エラー | 401 | － | IDまたはパスワードが間違っている、ユーザの状態が不正（無効、アカウントロック等）の場合。 |  |
| 認可エラー | 403 | － | 認証情報は正しい、または既に認証済みであるが、認証済みユーザに必要な権限（ロール）がない場合。 | AccessDeniedHandlerImpl |
| 同時ログイン制御エラー | 409 | － | ログインまたはスイッチユーザ時において、そのユーザで有効なセッションが既に存在する場合。 | YyskIdPwAuth<br /> AuthenticationFilter<br>YyskIdPwAuth<br /> SwitchUserFilter |

#### ログアウト

ログアウトは、Spring Securityが提供する[LogoutHandler](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/web/authentication/logout/LogoutHandler.html)である[CompositeLogoutHandler](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/web/authentication/logout/CompositeLogoutHandler.html)を利用し、その中に以下の表のログアウトハンドラを設定することで、ログアウト処理を行う。

設定したURLにPOSTリクエストを送信することで、ログアウト機能を呼び出すことができる。その際のリクエストボディは空でよい。

| ログアウトハンドラ | 説明 |
| --- | --- |
| ログアウトハンドラ | 説明 |
| SecurityContextLogoutHandler | Spring Security上での認証状態を削除する。 |
| CookieClearingLogoutHandler | 指定したCookie（セッションID）を削除（有効期限を過去に設定）するレスポンスをクライアントに返却する。 |
|  | ID/PW認証で利用するセッションテーブルに対し、セッション状態を無効化する。 |

ログアウト時に発行するSet-Cookieの例を以下に示す。

```
Set-Cookie: SESSION=; Max-Age=0; Expires=Thu, 01 Jan 1970 00:00:10 GMT; Path=/
```

#### スイッチユーザ

スイッチユーザは、Spring Securityの[SwitchUserFilter](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/web/authentication/switchuser/SwitchUserFilter.html)を参考にしたYyskIdPwAuth

SwitchUserFilterを実装することで実現する。ユーザ情報にはスイッチ可能ユーザリストを保持するようYyskIdPwAuthUserDetailsを定義しており、そのリストに入っているユーザに対してはスイッチユーザが可能となる。

スイッチユーザ機能によりスイッチ中の状態で、さらに別のユーザにスイッチすることは、そのスイッチ中ユーザがスイッチ可能な権限を保持していたとしても、スイッチできない仕様とする。つまり、スイッチユーザを行うためには、

スイッチユーザ開始/終了は、認証済みの状態で設定したエンドポイントに対してPOSTリクエストを送信することで行う。スイッチユーザ開始時にはリクエストボディにユーザIDを設定すること。スイッチユーザ終了時にはリクエストボディは不要である。

#### 同時ログイン制御

ログイン時、およびスイッチユーザ時には、そのユーザについて有効なセッションは同時に1つだけとする同時ログイン制御を行う。同時ログイン制御は先勝ちとし、既にログイン中のセッションが存在する場合は、新規セッションによるログインおよびスイッチユーザは不可とする。

なお、既にログイン中もしくはスイッチユーザ中のユーザが再度ログインした場合であっても、同時ログイン制御エラーとなるが、セッション有効期限は更新されるため注意されたい。

また、スイッチユーザ中はスイッチ元ユーザおよびスイッチ先ユーザの両方が、有効なセッションを持つものとみなす。例えば、ユーザAがログインしており、ユーザBにスイッチして業務を継続中の場合、同時ログイン制御はユーザAおよびユーザBの両方に実施するため、ユーザAユーザB共に新規セッションによるログインおよびスイッチユーザは不可となる。

#### パスワードハッシュ化

パスワードハッシュ化は、Spring SecurityのPasswordEncoderを用いて実現する。業務コンポーネントで利用する際には、PasswordEncoderをDIにて取得する。具体的な実装として、今後のハッシュアルゴリズムの変更に備えて複数のアルゴリズムを利用可能な[DelegatingPasswordEncoder](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/crypto/password/DelegatingPasswordEncoder.html)に、OWASP Cheet Sheetで推奨されるハッシュアルゴリズムであるArgon2idを利用する[Argon2PasswordEncoder](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/crypto/argon2/Argon2PasswordEncoder.html)を設定する。

Argon2idのパラメータは[OWASP Cheet Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html)で推奨される通り、以下とする。

| パラメータ | 値 |
| --- | --- |
| パラメータ | 値 |
| メモリ | 19MiB |
| 反復回数 | 2 |
| 並列度 | 1 |

#### 認証成功時処理

業務コンポーネントとして認証成功時の処理を実装するには、ApplicationListener\<InteractiveAuthenticationSuccessEvent\>インタフェースを実装したコンポーネントをBean定義すること。そうすれば、ソフトウェアフレームワークがそのBeanを検知し、認証成功時に呼び出すよう自動的に構成する。本機能では認証成功履歴を保存する等を想定しているが、不要であれば実装しなくてもよい。

詳細は、後述の利用例を参照すること。

#### 認証失敗時処理

業務コンポーネントとして認証失敗時の処理を実装するには、ApplicationListener\<AbstractAuthenticationFailureEvent\>インタフェースを実装したコンポーネントをBean定義すること。そうすれば、ソフトウェアフレームワークがそのBeanを検知し、認証失敗時に呼び出すよう自動的に構成する。

本処理で取得可能な認証に失敗したユーザIDは、クライアントからのリクエストに基づく値であるため、存在しない不正なユーザIDである可能性があるため注意すること。

本機能ではアカウントロック判定のための認証失敗履歴を保存する処理を想定しているが、不要であれば実装しなくてもよい。

詳細は、後述の利用例を参照すること。

## 機能詳細

### ID/PW認証・認可

ID/PW認証・認可処理については、APIとしての提供は行わず、ソフトウェアフレームワークで透過的に実施する。そのため、業務コンポーネントとしては、ID/PW認証認可機能の有効化設定のみを実施すればよい。

まず、ID/PW認証・認可処理のコンポーネント構成、業務コンポーネントとソフトウェアフレームワークの関係を以下に示す。

![](images/FW_J_ONLINE_07/image3.png)

| コンポーネント種別 | コンポーネント名 | 説明 |
| --- | --- | --- |
| 業務コンポーネント | － | 必要な業務処理を実装した業務コンポーネント |
| 業務コンポーネント | ユーザ情報取得 | ID/PW認証・認可で利用するユーザ情報をDB等から取得し、返却する機能。業務コンポーネントとして実装が必要である。 |
| 業務コンポーネント | ユーザ情報 | ユーザ情報を保持するオブジェクトクラスの実装。業務コンポーネントとして実装が必要である。 |
| 業務コンポーネント | 認証成功時処理／認証失敗時処理 | 認証成功時、または認証失敗時に任意の処理を実装するためのコンポーネント。業務コンポーネントとして実装が必要である。 |
|  | 認証・認可フィルタ | 透過的にID/PW認証・認可処理を行う機能。 |
|  | ユーザ情報取得I/F | ID/PW認証・認可がユーザ情報取得機能を呼び出すためのインタフェース。 |
|  | ユーザ情報I/F | ID/PW認証・認可がユーザ情報を取り扱うためのインタフェース。 |
|  | 認証状態取得機能 | 認証状態の取得を行うAPIを提供する。 |

#### ID/PW認証・認可設定（YyskIdPwAuthHttpConfigurer）

YyskIdPwAuthHttpConfigurerを利用することで、業務アプリケーションに対してID/PW認証・認可の有効化設定を実施することが可能である。

YyskIdPwAuthHttpConfigurerクラスが提供するメソッドの一覧を以下に示す。

また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| get | 認証フレームワーク（Spring Security）に対してID/PW認証・認可機能の設定を行う。 | I | － | － | － |
| get | 認証フレームワーク（Spring Security）に対してID/PW認証・認可機能の設定を行う。 | O | ID/PW認証・認可機能設定 | httpConfigurer | YyskIdPwAuthHttpConfigurer |

##### YyskIdPwAuthHttpConfigurer.get ()メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ID/PW認証・認可機能設定 | httpConfigurer | YyskIdPwAuthHttpConfigurer | Spring SecurityのSecurityFilterChainのBean定義において、HttpSecurity#withメソッドに本メソッドの戻り値を渡す。詳細は利用例を参照。 |

###### 処理ロジック

####### 認証設定オブジェクトにID/PW認証・認可の設定

ID/PW認証・認可の設定を行う。具体的には、ID/PW認証・認可フィルタ、ユーザセッションサービス、SecurityContextRepositoryの生成と設定、ログアウト設定を行う。

###### 例外

- Exception

  - 設定途中で何らかのエラーが発生した場合\
    （親クラスである[AbstractHttpConfigurer](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/config/annotation/SecurityConfigurer.html)を継承している）

<span id="_Ref195690672" class="anchor"></span>

#### ユーザ情報コンポーネントの実装

ソフトウェアフレームワーク機能のID/PW認証・認可は、ユーザ情報コンポーネント、およびユーザ情報取得コンポーネントを利用してユーザ情報をDB等から取得し、フレームワークに認証状態を設定する。しかし、ユーザ情報コンポーネント、およびユーザ情報取得コンポーネントは業務色が強いため、ソフトウェアフレームワークとして実装はせず、インタフェースのみを提供することとする。

業務コンポーネントとしてはソフトウェアフレームワークから提供するインタフェースを用いて、ユーザ情報コンポーネント、およびユーザ情報取得コンポーネントを実装すること。

ここでは、ユーザ情報コンポーネントの実装のためのYyskIdPwAuthUserDetailsインタフェースについて示す。YyskIdPwAuthUserDetailsはUserDetailsおよびCredentialsContainerインタフェースの実装も合わせて行う必要があるため、実施すること。

なお、UserDetailsインタフェース等の実装方法については、以下も参考にするとよい。

- [UserDetails :: Spring Security](https://docs.spring.io/spring-security/reference/servlet/authentication/passwords/user-details.html)

- [9.2. 認証 — TERASOLUNA Server Framework for Java (5.x) Development Guideline 5.9.0.RELEASE documentation](https://terasolunaorg.github.io/guideline/current/ja/Security/Authentication.html#userdetails)

YyskIdPwAuthUserDetails インタフェースで実装が必要なメソッドの一覧を以下に示す。

また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| getAuthorities | 権限<br>全ての GrantedAuthority には"ROLE_"プレフィックスの設定が必要。ロールは、"ROLE_"プレフィックスが付与された権限として取り扱う。 | I | － | － | － |
| getAuthorities | 権限<br>全ての GrantedAuthority には"ROLE_"プレフィックスの設定が必要。ロールは、"ROLE_"プレフィックスが付与された権限として取り扱う。 | O | 権限コレクション | authorities | Collection&lt;? extends GrantedAuthority&gt; |
| getPassword | 認証で利用するパスワード（ハッシュ）を返却する。 | I | － | － | － |
| getPassword | 認証で利用するパスワード（ハッシュ）を返却する。 | O | パスワード | password | String |
| getUsername | 認証で利用するIDを返却する。nullは許容しない。 | I | － | － | － |
| getUsername | 認証で利用するIDを返却する。nullは許容しない。 | O | ユーザ名（ID） | username | String |
| eraseCredentials | クレデンシャル情報（パスワード等）を削除する | I | － | － | － |
| eraseCredentials | クレデンシャル情報（パスワード等）を削除する | O | － | － | － |
| getTemporaryPassword | 認証で利用する仮パスワード（ハッシュ）を返却する。 | I | － | － | － |
| getTemporaryPassword | 認証で利用する仮パスワード（ハッシュ）を返却する。 | O | 仮パスワード | temporaryPassword | String |
| getTemporaryPasswordExpirationDateTime | 認証で利用する仮パスワードの有効期限を返却する。仮パスワードが設定されている場合は、本項目は必須である。 | I | － | － | － |
| getTemporaryPasswordExpirationDateTime | 認証で利用する仮パスワードの有効期限を返却する。仮パスワードが設定されている場合は、本項目は必須である。 | O | 仮パスワード有効期限 | temporaryPassword<br>ExpirationDateTime | LocalDateTime |
| isAccountNonExpired | アカウントが有効期限切れではないことを示すフラグを返却する。実装は任意で、デフォルトではtrueとなる。 | I | － | － | － |
| isAccountNonExpired | アカウントが有効期限切れではないことを示すフラグを返却する。実装は任意で、デフォルトではtrueとなる。 | O | アカウント非有効期限切れフラグ | accountNonExpired | boolean |
| isAccountNonLocked | アカウントがロックされていないことを示すフラグを返却する。実装は任意で、デフォルトではtrueとなる。 | I | － | － | － |
| isAccountNonLocked | アカウントがロックされていないことを示すフラグを返却する。実装は任意で、デフォルトではtrueとなる。 | O | アカウント非ロックフラグ | accountNonLocked | boolean |
| isCredentialsNonExpired | パスワードが期限切れではないことを示すフラグを返却する。実装は任意で、デフォルトではtrueとなる。 | I | － | － | － |
| isCredentialsNonExpired | パスワードが期限切れではないことを示すフラグを返却する。実装は任意で、デフォルトではtrueとなる。 | O | パスワード非期限切れフラグ | credentialsNonExpired | boolean |
| isEnabled | アカウントが有効状態であることを示すフラグを返却する。実装は任意で、デフォルトではtrueとなる。 | I | － | － | － |
| isEnabled | アカウントが有効状態であることを示すフラグを返却する。実装は任意で、デフォルトではtrueとなる。 | O | アカウント有効フラグ | enabled | boolean |
| getSwitchableUsernames | そのユーザがスイッチ可能なユーザのユーザIDのコレクションを返却する。 | I | － | － | － |
| getSwitchableUsernames | そのユーザがスイッチ可能なユーザのユーザIDのコレクションを返却する。 | O | スイッチ可能なユーザのユーザIDのコレクション | switchableUsernames | Collection&lt;String&gt; |
| isPasswordChangeRequired | 仮パスワードで認証成功した場合等、パスワード変更が必要であることを示すフラグ。<br>※ソフトウェアフレームワーク機能内で判定して設定するため、業務コンポーネント設定は不要。 | I | － | － | － |
| isPasswordChangeRequired | 仮パスワードで認証成功した場合等、パスワード変更が必要であることを示すフラグ。<br>※ソフトウェアフレームワーク機能内で判定して設定するため、業務コンポーネント設定は不要。 | O | パスワード変更が必要であることを示すフラグ | passwordChangeRequired | boolean |

これら以外に業務処理上必要な情報を保持・取得するメソッドを実装すること。ログインAPIの成功時のレスポンスに含めるので、返却するオブジェクトはシリアライズ可能なオブジェクトとすること。

ログインAPIで返却する／しない項目については、「[2.3.5](#セッションタイムアウト)[ユーザ情報](#セッションタイムアウト)」を参照すること。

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
| 権限コレクション | authorities | Collection&lt;? extends GrantedAuthority&gt; | nullは許容しない。<strong>全ての GrantedAuthority には"ROLE_"プレフィックスの設定が必要。</strong><br><strong>ロールは、"ROLE_"プレフィックスが付与された権限として取り扱う。</strong> |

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

##### YyskIdPwAuthUserDetails.getTemporaryPasswordメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名   | 物理項目名        | データ型 | 備考 |
| --- | --- | --- | --- |
| 仮パスワード | temporaryPassword | String   | －   |

###### 処理ロジック

認証で使用する仮パスワードを返却するように実装する。

###### 例外

なし。

##### YyskIdPwAuthUserDetails.getTemporaryPasswordExpirationDateTimeメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名           | 物理項目名                          | データ型      | 備考 |
| --- | --- | --- | --- |
| 仮パスワード有効期限 | temporaryPasswordExpirationDateTime | LocalDateTime | －   |

###### 処理ロジック

認証で使用する仮パスワードの有効期限を返却するように実装する。

###### 例外

なし。

##### UserDetails.isAccountNonExpiredメソッド

※実装は任意で、実装しない場合デフォルトでtrueとなる。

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

※実装は任意で、実装しない場合デフォルトでtrueとなる。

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

※実装は任意で、実装しない場合デフォルトでtrueとなる。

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

##### UserDetails.isCredentialsNonExpiredメソッド

※実装は任意で、実装しない場合デフォルトでtrueとなる。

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

##### YyskIdPwAuthUserDetails.getSwitchableUsernamesメソッド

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

##### YyskIdPwAuthUserDetails.isPasswordChangeRequiredソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 仮パスワードで認証成功した場合等、パスワード変更が必要であることを示すフラグ | passwordChangeRequired | boolean | ※ソフトウェアフレームワーク機能内で判定して設定するため、業務コンポーネント設定は不要。 |

###### 処理ロジック

―

※ソフトウェアフレームワーク機能内で判定して設定するため、業務コンポーネント設定は不要。

###### 例外

なし。

#### ユーザ情報取得コンポーネントの実装

ID/PW認証ではフレームワークに認証状態を設定する際にユーザ情報が必要となる。そのユーザ情報取得コンポーネントの実装のためのYyskIdPwAuthUserDetailsService インタフェースで実装が必要なメソッドの一覧を以下に示す。

また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| loadUserByUsername | ユーザIDに紐づくユーザ情報を取得する。 | I | ユーザID | username | String |
| loadUserByUsername | ユーザIDに紐づくユーザ情報を取得する。 | O | ユーザ情報 | userDetails | YyskIdPwAuthUserDetails |

##### YyskIdPwAuthUserDetailsService.loadUserByUsernameメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考               |
| --- | --- | --- | --- |
| ユーザID   | username   | String   | nullを許容しない。 |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ユーザ情報 | userDetails | YyskIdPwAuthUserDetails | nullを許容しない。（該当するユーザ情報が見つからない場合はUsernameNotFoundExceptionをスローする。） |

###### 処理ロジック

####### ユーザ情報の取得

DB等から、該当するユーザ情報を取得する。

####### ユーザ情報の生成・返却

取得したユーザ情報をもとに、YyskIdPwAuthUserDetailsの実装クラスのオブジェクトを生成する。このタイミングで、アカウントロック判定等YyskIdPwAuthUserDetailsで定義されている情報の導出・判定を行うと良い。

なお、権限のGrantedAuthorityの生成時には、[AuthorityUtils.createAuthorityList](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/authority/AuthorityUtils.html#createAuthorityList(java.lang.String...))を利用するとよいが、**"ROLE_"プレフィックスを付与することを忘れないこと。**具体例は、「[4.1.3](#_Ref195689612)[ユーザ情報取得コンポーネントの実装](#_Ref195689612)」を参照。

###### 例外

- [UsernameNotFoundException](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/userdetails/UsernameNotFoundException.html)

  - 該当するユーザ情報が見つからない場合にスローする。

Spring Securityが提供する例外クラスである。（org.springframework.security.core.userdetails.UsernameNotFoundException）

#### ログインAPI

ログインを行うには、クライアントでソフトウェアフレームワーク機能のAJAXクライアントを利用し、サーバ側でソフトウェアフレームワークが提供するログインAPIを呼び出す。

ログインAPIの仕様を以下に示す。

| リクエスト情報 | リクエスト情報 | 値 |
| --- | --- | --- |
| パス | パス | ※業務APのプロパティにて、設定すること。<br>デフォルトでは"/vaccination/api/v1/login, /yysk/vaccination/api/v1/login"となる。 |
| HTTPメソッド | HTTPメソッド | POST |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Content-Type | application/json |
| リクエストボディ | リクエストボディ |  |
|  | userId | ユーザID |
|  | password | 生パスワード<br>※ハッシュ化は不要 |

| レスポンス情報 | レスポンス情報 | 値 |
| --- | --- | --- |
| HTTPステータスコード | HTTPステータスコード | 200 OK |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Content-Type | application/json |
|  | Set-Cookie | 【セッションIDやセキュリティ属性等】<br>※ブラウザにより自動管理されるため、意識不要。 |
| レスポンスボディ | レスポンスボディ |  |
|  | userDetails | ユーザ情報<br>※業務コンポーネントで実装するユーザ情報取得で返却するユーザ情報。ただし、パスワード等ソフトウェアフレームワークで出力除外した項目は除く。詳細は「<a href="#セッションタイムアウト">2.3.5</a><a href="#セッションタイムアウト">ユーザ情報</a>」を参照。 |

エラー応答については、「[2.3.6](#エラー応答)[エラー応答](#エラー応答)」を参照のこと。

### スイッチユーザ

#### スイッチユーザ開始API

スイッチユーザを開始するには、クライアントでソフトウェアフレームワーク機能のAJAXクライアントを利用し、サーバ側でソフトウェアフレームワークが提供するスイッチユーザ開始APIを呼び出す。

スイッチユーザ開始APIの仕様を以下に示す。

| リクエスト情報 | リクエスト情報 | 値 |
| --- | --- | --- |
| パス | パス | ※業務APのプロパティにて、設定すること。<br>デフォルトでは"/vaccination/api/v1/switch-user, /yysk/vaccination/api/v1/switch-user"となる。 |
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
|  | userDetails | スイッチ後のユーザ情報<br>※業務コンポーネントで実装するユーザ情報取得で返却するユーザ情報。ただし、パスワード等ソフトウェアフレームワークで出力除外した項目は除く。詳細は「<a href="#セッションタイムアウト">2.3.5</a><a href="#セッションタイムアウト">ユーザ情報</a>」を参照。 |

エラー応答については、「[2.3.6](#エラー応答)[エラー応答](#エラー応答)」を参照のこと。

#### スイッチユーザ終了API

スイッチユーザを終了するには、クライアントでソフトウェアフレームワーク機能のAJAXクライアントを利用し、サーバ側でソフトウェアフレームワークが提供するスイッチユーザ終了APIを呼び出す。

スイッチユーザ終了APIの仕様を以下に示す。

| リクエスト情報 | リクエスト情報 | 値 |
| --- | --- | --- |
| パス | パス | ※業務APのプロパティにて、設定すること。<br>デフォルトでは"/vaccination/api/v1/exit-switch-user, /yysk/vaccination/api/v1/exit-switch-user"となる。 |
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

エラー応答については、「[2.3.6](#エラー応答)[エラー応答](#エラー応答)」を参照のこと。

### ログアウト

ログアウトするには、クライアントでソフトウェアフレームワーク機能のAJAXクライアントを利用し、サーバ側でソフトウェアフレームワークが提供するログアウトAPIを呼び出す。

ログアウトAPIの仕様を以下に示す。

| リクエスト情報 | リクエスト情報 | 値 |
| --- | --- | --- |
| パス | パス | ※業務APのプロパティにて、設定すること。<br>デフォルトでは"/vaccination/api/v1/logout, /yysk/vaccination/api/v1/logout"となる。 |
| HTTPメソッド | HTTPメソッド | POST |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Cookie | 【セッションID】<br>※ブラウザにより自動付与されるため意識不要。 |
| リクエストボディ | リクエストボディ | －（設定不要） |

| レスポンス情報 | レスポンス情報 | 値 |
| --- | --- | --- |
| HTTPステータスコード | HTTPステータスコード | 200 OK |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Set-Cookie | 【セッションID削除】 |
| レスポンスボディ | レスポンスボディ | －（なし） |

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
| getUserDetails | 認証済みのユーザ情報を取得する。 | O | 認証済みのユーザオブジェクト | userDetails | YyskIdPwAuthUserDetails |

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

取得した認証コンテキストから組織オブジェクトを返却する。なお、未認証の場合はnullを返却する。

###### 例外

なし。

### パスワードハッシュ化

ユーザのパスワードをRDB等に永続化する場合は、生のパスワードではなくハッシュ化したパスワードを保存する。その際のパスワードハッシュ化機能を提供する。

本コンポーネントのインタフェースおよび実装はSpring Securityから提供されるものであるため、Spring Securityの[PasswordEncoderのJavadoc](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/crypto/password/PasswordEncoder.html)、および[Argon2PasswordEncoder](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/crypto/argon2/Argon2PasswordEncoder.html)も参考にするとよい

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| encode | 生のパスワードをエンコードして返却する。 | I | 生のパスワード | rawPassword | CharSequence |
| encode | 生のパスワードをエンコードして返却する。 | O | ハッシュ化したパスワード | hashPassword | String |

##### PasswordEncoder.encodeメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名     | 物理項目名  | データ型     | 備考               |
| --- | --- | --- | --- |
| 生のパスワード | rawPassword | CharSequence | nullを許容しない。 |

###### 出力情報

| 論理項目名               | 物理項目名   | データ型 | 備考 |
| --- | --- | --- | --- |
| ハッシュ化したパスワード | hashPassword | String   |      |

###### 処理ロジック

####### パスワードのハッシュ化

引数で渡された生のパスワードをハッシュ化する。

####### 返却

ハッシュ化したパスワードを返却する。

###### 例外

なし

### プロパティ／環境変数

本機能で利用可能なプロパティの一覧を以下に示す。

| プロパティ名称 | プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- | --- |
| yysk.auth.idpw | yysk.auth.idpw | - | - |  |  |
|  | login-url | - | ログインAPIのURL | /vaccination/api/v1/login, /yysk/vaccination/api/v1/login |  |
|  | logout-url | - | ログアウトAPIのURL | /vaccination/api/v1/logout, /yysk/vaccination/api/v1/logout |  |
|  | session-timeout | - | セッションタイムアウト時間 | 5m | 時間単位として、末尾に<br>m：分<br>h：時間<br>等を付与すること。<br>詳細は<a href="https://spring.pleiades.io/spring-boot/reference/features/external-config.html#features.external-config.typesafe-configuration-properties.conversion.durations">Spring Boot公式ドキュメント</a>参照。 |
|  | switch-user-url | - | スイッチユーザ開始URL | /vaccination/api/v1/switch-user, /yysk/vaccination/api/v1/switch-user |  |
|  | exit-switch-user-url | - | スイッチユーザ終了URL | /vaccination/api/v1/exit-switch-user, /yysk/vaccination/api/v1/exit-switch-user |  |
|  | enabled | - | ID/PW認証・認可機能有効化フラグ | false | 同一AP資材で、環境変数によってID/PW認証を有効に切り替えたい場合に使用する。 |

<span id="_Toc192663398" class="anchor"></span>

## 利用例

本機能の利用例を以下に示す。

### ID/PW認証・認可の設定

#### 必要なBeanの定義

```
import jp.or.kkh.yysk.fw.web.auth.common.HttpStatusAccessDeniedHandler;
import jp.or.kkh.yysk.fw.web.auth.idpw.YyskIdPwAuthHttpConfigurer;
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
public class DemoIdpwAuthConfig {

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
            .with(YyskIdPwAuthHttpConfigurer.get(),
                Customizer.withDefaults()) // (3)
            .authorizeHttpRequests(authorize -> authorize  // (4)
                // エラーコントローラエンドポイントは認証不要
                .requestMatchers("/error").permitAll()
                // H2用のエンドポイントは認証不要
                .requestMatchers("/h2-console/**").permitAll()
                .requestMatchers("/h2-console").permitAll()
                // Spring Actuatorのエンドポイントは認証不要
                .requestMatchers(EndpointRequest.to(HealthEndpoint.class)).permitAll()
                .requestMatchers("/muni").hasRole("MUNICIPALITY")  // (5)
                .requestMatchers("/medi").hasRole("MEDICAL_INSTITUTE")
                .requestMatchers("/vaccination/api/v1/switch-user",
                   "/yysk/vaccination/api/v1/switch-user").hasRole("ADMIN")
                .requestMatchers("/vaccination/api/v1/exit-switch-user",
                   "/yysk/vaccination/api/v1/exit-switch-user").hasRole("ADMIN")
                // その他のリクエストは認証が必要
                .anyRequest().authenticated()
            )
            .headers(headers -> headers
                // デバッグ用：H2用のフレームを表示するために必要
                .frameOptions(FrameOptionsConfig::disable)
            );
        return http.build(); // (6)
    }
}
```

1)  アプリケーションのConfigクラスで、SecurityFilterChainのBean定義を行うメソッドを定義する。

2)  CSRF対策の無効化やエラー応答の設定など、ID/PW認証・認可に必要な設定を記載の通り行う。

3)  HttpSecurityのwithメソッドを用いて、ID/PW認証・認可の有効化設定を行う。

4)  各エンドポイントに対する認可設定を行う。\
    認可が必要なエンドポイントの設定は、Spring Securityに対して直接設定を行う。具体的な設定方法や設定例は、Spring Securityの公式ドキュメントを参照のこと。[Spring Security -Authorize HttpServletRequests](https://docs.spring.io/spring-security/reference/servlet/authorization/authorize-http-requests.html)

また、TERASOLUNA Server Frameworkからもドキュメントが提供されているため、必要に応じて*、*以下の開発ガイドラインを参照すると良い。

[9.3. 認可 — TERASOLUNA Server Framework for Java (5.x) Development Guideline 5.9.0.RELEASE documentation](https://terasolunaorg.github.io/guideline/current/ja/Security/Authorization.html#web)

5)  ロールの指定には、hasRole(ロール名)のメソッドを利用すること。hasRoleメソッドでは**UserDetailsのgetAuthoritiesで返却する全てのGrantedAuthorityに"ROLE_"のプレフィックスを付与しないと動作しない。**（hasRole("権限名")＝hasAuthority(ROLE_権限名)となる。）

6)  http.build()メソッドを呼び出して、SecurityFilterChainを返却する。

#### ユーザ情報コンポーネントの実装

```
import java.io.Serial;
import java.time.LocalDateTime;
import java.util.Collection;
import jp.or.kkh.yysk.fw.web.auth.idpw.YyskIdPwAuthUserDetails;
import lombok.Builder;
import lombok.Getter;
import lombok.Setter;
import org.org.springframework.NonNull;
import org.springframework.security.core.GrantedAuthority;

@Getter  // (1)
@Builder
public class MunicipalityUser implements YyskIdPwAuthUserDetails {  // (2)

    @Serial
    private static final long serialVersionUID = -4573711788999376653L;

    /**
     * ユーザID
     */
    private String userId;

    /**
     * パスワード
     */
    private String password;

    /**
     * 保持権限
     */
    private Collection<? extends GrantedAuthority> authorities;

    /**
     * パスワード変更が必要かどうかのフラグ
     */
    @Setter
    private boolean passwordChangeRequired;

    /**
     * スイッチ可能なユーザIDのコレクション
     */
    private Collection<String> switchableUserIds;

    /**
     * 仮パスワード
     */
    private String temporaryPassword;

    /**
     * 仮パスワードの有効期限
     */
    private LocalDateTime temporaryPasswordExpirationDateTime;

    @NonNull
    @Override
    public Collection<String> getSwitchableUsernames() {  // (3)
        return switchableUserIds;
    }

    @Override
    public String getUsername() {
        return userId;
    }

    @Override
    public void eraseCredentials() {  // (4)
        // フレームワークから呼び出されるので、パスワードをnullにする
        password = null;
        temporaryPassword = null;
    }
}
```

1)  lombokの@Getterアノテーションをクラスに付与することで、(get/is)フィールド名のメソッド名のゲッターを生成する。これにより、YyskIdPwAuthUserDetailsのインタフェースで定義されたメソッド名と一致する場合は、これだけでインタフェースを実装したことになる。

2)  YyskIdPwAuthUserDetailsを実装するため、implements YyskIdPwAuthUserDetailsとする。

3)  ユーザ情報クラスのフィールド名と、YyskIdPwAuthUserDetailsで定義されたインタフェースメソッド名が異なる場合、個別にオーバライドすることで対応する値を返却する処理を実装する。

4)  メモリ上にパスワード等秘匿情報を保持し続けないようにするため、認証フレームワーク（Spring Security）が必要に応じて秘匿情報削除処理であるeraseCredentialsメソッドの呼び出しを行うため、パスワードをnullとする処理を実装する。

<span id="_Ref195689612" class="anchor"></span>

#### ユーザ情報取得コンポーネントの実装

```
import java.time.Duration;
import java.time.LocalDateTime;
import java.util.List;
import jp.or.kkh.yysk.fw.web.auth.idpw.YyskIdPwAuthUserDetails;
import jp.or.kkh.yysk.fw.web.auth.idpw.YyskIdPwAuthUserDetailsService;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.security.core.authority.AuthorityUtils;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.stereotype.Component;

@ConditionalOnProperty(prefix = "yysk.auth.idpw", name = "enabled", havingValue = "true")  // (1)
@Component  // (2)
public class YyskIdPwUserDetailsService implements YyskIdPwAuthUserDetailsService {  // (3)

    @Override  // (4)
    public YyskIdPwAuthUserDetails loadUserByUsername(String username)
        throws UsernameNotFoundException {

        // 自治体ユーザである場合は、自治体ユーザを作成して返却。
        if ("muniuser".equals(username)) {
            return MunicipalityUser.builder().userId("muniuser")  // (5)
                // password = "password"
                .password(
                    "{argon2}$argon2id$v=19$m=16,t=2,p=1$bml6Q09YMUwyZUFkQVMxaA$nsoc0hlaXpCVUz4Zkv8bWw")
                .authorities(AuthorityUtils.createAuthorityList("ROLE_USER", " ROLE_MUNICIPALITY"))  // (6)
                // temporaryPassword = "temppass"
                .temporaryPassword(
                    "{argon2}$argon2id$v=19$m=16,t=2,p=1$RHNtTnh2dW9MNzBkTzhuNA$eB/fHeWJz/lxZyA5rRfwKg")
                .temporaryPasswordExpirationDateTime(LocalDateTime.MAX)
                .build();
        }

        if ("mediuser".equals(username)) {
            return MedicalInstituteUser.builder().userId("mediuser")
                // password = "password"
                .password(
                    "{argon2}$argon2id$v=19$m=16,t=2,p=1$bml6Q09YMUwyZUFkQVMxaA$nsoc0hlaXpCVUz4Zkv8bWw")
                .authorities(AuthorityUtils.createAuthorityList("ROLE_USER", " ROLE_MEDICAL_INSTITUTE"))
                // temporaryPassword = "temppass"
                .temporaryPassword(
                    "{argon2}$argon2id$v=19$m=16,t=2,p=1$RHNtTnh2dW9MNzBkTzhuNA$eB/fHeWJz/lxZyA5rRfwKg")
                .temporaryPasswordExpirationDateTime(
                    LocalDateTime.now().plus(Duration.ofMinutes(1)))
                .build();
        }

        if ("admin".equals(username)) {
            return MunicipalityUser.builder().userId("admin")
                // password = "password"
                .password(
                    "{argon2}$argon2id$v=19$m=16,t=2,p=1$bml6Q09YMUwyZUFkQVMxaA$nsoc0hlaXpCVUz4Zkv8bWw")
                .authorities(AuthorityUtils.createAuthorityList("ROLE_USER", " ROLE_MUNICIPALITY", "ADMIN"))
                // temporaryPassword = "temppass"
                .temporaryPassword(
                    "{argon2}$argon2id$v=19$m=16,t=2,p=1$RHNtTnh2dW9MNzBkTzhuNA$eB/fHeWJz/lxZyA5rRfwKg")
                .temporaryPasswordExpirationDateTime(LocalDateTime.MIN)
                .switchableUserIds(List.of("muniuser", "mediuser"))
                .build();
        }

        // ユーザが見つからなかった場合、UsernameNotFoundExceptionをスロー
        throw new UsernameNotFoundException("User not found");  // (7)
    }
}
```

1)  ID/PW認証が有効な場合にのみBean定義されるように、@ConditionalOnPropertyアノテーションを設定する。

2)  @Componentアノテーションを付与し、Bean定義されるように設定する。

3)  UserDetailsServiceをimplementsする。

4)  UserDetailsService#loadUserByUsernameメソッドをオーバライドして、実装する。本例ではインメモリ上で管理するダミーユーザを返却する例としているが、実際にはRDBからユーザ情報を取得する実装とすること。アカウントロック属性等の設定もここで行う。

5)  引数のユーザ名に合致するユーザが見つかった場合は、YyskIdPwAuthUserDetailsを実装したユーザオブジェクトを生成して返却する。

6)  Authority（権限）を設定する。Authority（権限）であるため、この際には**"ROLE_"プレフィックスが必要**となる。

7)  引数のユーザ名に合致するユーザが見つからなかった場合は、nullを返却するのではなく、UsernamePasswordNotFoundExceptionをスローする。

#### 認証成功時処理／認証失敗時処理の実装

```
import jp.or.kkh.yysk.fw.common.logging.ApplicationLogger;
import jp.or.kkh.yysk.fw.common.logging.LoggerFactory;
import jp.or.kkh.yysk.fw.web.auth.idpw.YyskIdPwAuthUserDetails;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.ApplicationListener;
import org.springframework.security.authentication.event.InteractiveAuthenticationSuccessEvent;
import org.springframework.stereotype.Component;

/**
 * 認証成功イベントリスナー
 *
 * <p>
 * 認証成功時に呼び出される。
 * </p>
 */
@Slf4j
@Component  // (1)
public class AuthenticationSuccessListener implements
    ApplicationListener<InteractiveAuthenticationSuccessEvent> {  // (2)

    /**
     * ロガー
     */
    private final ApplicationLogger appLogger = LoggerFactory.getApplicationLogger(log);

    @Override
    public void onApplicationEvent(InteractiveAuthenticationSuccessEvent event) {
        // 認証に成功したユーザ情報（YyskIdPwAuthUserDetails）を取得
        // ※認証成功時は、YyskIdPwAuthUserDetailsが取得できるため、キャストして取得する。
        YyskIdPwAuthUserDetails userDetails = (YyskIdPwAuthUserDetails) event.getAuthentication()
            .getPrincipal(); // (3)

        // 必要に応じて、認証成功時の処理を実行
        // 例：アカウントロック判定用の認証失敗履歴の無効化、ログイン履歴の記録など。
        appLogger.debug("Authentication successful for user: {}", userDetails.getUsername()); // (4)
    }
}
```

1)  @Componentアノテーションを付与し、Bean定義されるように設定する。

2)  ApplicationListener\<InteractiveAuthenticationSuccessEvent\>を実装する。

3)  認証に成功したユーザ情報（YyskIdPwAuthUserDetails）を取得する。\
    認証成功時は、YyskIdPwAuthUserDetailsが取得できるため、キャストして取得する

4)  認証成功時に実施したい処理を定義する。

```
import jp.or.kkh.yysk.fw.common.logging.ApplicationLogger;
import jp.or.kkh.yysk.fw.common.logging.LoggerFactory;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.ApplicationListener;
import org.springframework.security.authentication.event.AbstractAuthenticationFailureEvent;
import org.springframework.stereotype.Component;

/**
 * 認証失敗イベントリスナー
 *
 * <p>
 * 認証失敗時に呼び出される。
 * </p>
 */
@Slf4j
@Component  // (1)
public class AuthenticationFailureListener implements
    ApplicationListener<AbstractAuthenticationFailureEvent> {  // (2)

    /**
     * ロガー
     */
    private final ApplicationLogger appLogger = LoggerFactory.getApplicationLogger(log);

    @Override
    public void onApplicationEvent(AbstractAuthenticationFailureEvent event) {
        // 認証に失敗したユーザ情報を取得
        // ※認証失敗時は、YyskIdPwAuthUserDetailsは取得できず、String型のユーザIDの取得となるため注意。
        String userId = (String) event.getAuthentication().getPrincipal(); // (3)

        // 必要に応じて、認証失敗時の処理を実行
        // 例：アカウントロック判定用の認証失敗履歴の記録など。
        appLogger.debug("Authentication failed for user: {}", userId);  // (4)
    }
}
```

1)  @Componentアノテーションを付与し、Bean定義されるように設定する。

2)  ApplicationListener\<AbstractAuthenticationFailureEvent\>を実装する。

3)  認証に失敗したユーザ情報を取得する。\
    認証失敗時は、YyskIdPwAuthUserDetailsは取得できず、String型のユーザIDの取得となるため注意。

4)  認証失敗時に実施したい処理を定義する。

#### ID/PW認証・認可機能有効化フラグの設定

以下の値をAP実行環境の環境変数として設定し、ID/PW認証・認可機能を有効化する。

```
YYSK_AUTH_IDPW_ENABLED=true
```

### 認証（ログイン）・認可

本機能はWebAPI呼び出しのため、利用例としてはHTTP電文を示す。ここに示すような電文をクライアントで生成し、WebAPIを呼び出すこと。

■リクエスト電文

```
POST /vaccination/api/v1/login HTTP/1.1
Host: localhost:8080
User-Agent: curl/8.9.1
Accept: */*
Content-Type: application/json
Content-Length: 41

{"id": "muniuser","password": "password"}
```

■レスポンス電文

```
HTTP/1.1 200
Set-Cookie: SESSION=_mKoJXiykNF47cIHjcke6Q; Path=/; Secure; HttpOnly; SameSite=Strict
X-Content-Type-Options: nosniff
X-XSS-Protection: 0
Cache-Control: no-cache, no-store, max-age=0, must-revalidate
Pragma: no-cache
Expires: 0
Content-Type: application/json
Transfer-Encoding: chunked
Date: Wed, 09 Apr 2025 01:01:41 GMT

{"userDetails":{"userId":"muniuser","authorities":[{"authority":"ROLE_USER"},{"authority":" ROLE_MUNICIPALITY"}],"passwordChangeRequired":false,"switchableUserIds":null,"username":"muniuser","switchableUsernames":null}}
```

### スイッチユーザ

#### スイッチユーザ開始

本機能はWebAPI呼び出しのため、利用例としてはHTTP電文を示す。ここに示すような電文をクライアントで生成し、WebAPIを呼び出すこと。

■リクエスト電文

```
POST /vaccination/api/v1/switch-user HTTP/1.1
Host: localhost:8080
User-Agent: curl/8.9.1
Accept: */*
Cookie: SESSION=iXRFr7X3cnXAGpmqQqn_tg
Content-Type: application/json
Content-Length: 28

{"switchUserId": "muniuser"}
```

■レスポンス電文

```
HTTP/1.1 200
Set-Cookie: SESSION=ZR1Y93Nj8_4bQztVl5zlLQ; Path=/; Secure; HttpOnly; SameSite=Strict
X-Content-Type-Options: nosniff
X-XSS-Protection: 0
Cache-Control: no-cache, no-store, max-age=0, must-revalidate
Pragma: no-cache
Expires: 0
Content-Type: application/json
Transfer-Encoding: chunked
Date: Wed, 09 Apr 2025 01:33:20 GMT

{"userDetails":{"userId":"muniuser","authorities":[{"authority":" ROLE_USER"},{"authority":" ROLE_MUNICIPALITY"}],"passwordChangeRequired":false,"switchableUserIds":null,"username":"muniuser","switchableUsernames":null}}
```

#### スイッチユーザ終了

本機能はWebAPI呼び出しのため、利用例としてはHTTP電文を示す。ここに示すような電文をクライアントで生成し、WebAPIを呼び出すこと。

■リクエスト電文

```
POST /vaccination/api/v1/exit-switch-user HTTP/1.1
Host: localhost:8080
User-Agent: curl/8.9.1
Accept: */*
Cookie: SESSION=ZR1Y93Nj8_4bQztVl5zlLQ
```

■レスポンス電文

```
HTTP/1.1 200
Set-Cookie: SESSION=r4EnDT7mVyGjQVcEHc2J8w; Path=/; Secure; HttpOnly; SameSite=Strict
X-Content-Type-Options: nosniff
X-XSS-Protection: 0
Cache-Control: no-cache, no-store, max-age=0, must-revalidate
Pragma: no-cache
Expires: 0
Content-Type: application/json
Transfer-Encoding: chunked
Date: Wed, 09 Apr 2025 01:33:57 GMT

{"userDetails":{"userId":"admin","authorities":[{"authority":" ROLE_USER"},{"authority":" ROLE_MUNICIPALITY"},{"authority":" ROLE_ADMIN"}],"passwordChangeRequired":false,"switchableUserIds":["muniuser","mediuser"],"username":"admin","switchableUsernames":["muniuser","mediuser"]}}
```

### ログアウト

本機能はWebAPI呼び出しのため、利用例としてはHTTP電文を示す。ここに示すような電文をクライアントで生成し、WebAPIを呼び出すこと。

■リクエスト電文

```
POST /vaccination/api/v1/logout HTTP/1.1
Host: localhost:8080
User-Agent: curl/8.9.1
Accept: */*
Cookie: SESSION=r4EnDT7mVyGjQVcEHc2J8w
```

■レスポンス電文

```
HTTP/1.1 200
Set-Cookie: SESSION=; Max-Age=0; Expires=Thu, 01 Jan 1970 00:00:10 GMT; Path=/
X-Content-Type-Options: nosniff
X-XSS-Protection: 0
Cache-Control: no-cache, no-store, max-age=0, must-revalidate
Pragma: no-cache
Expires: 0
Transfer-Encoding: chunked
Date: Wed, 09 Apr 2025 01:34:32 GMT
```

### 認証情報取得

```
package jp.or.kkh.yysk.app.a0101;

import jp.or.kkh.yysk.domain.service.shared.MunicipalityUser;
import jp.or.kkh.yysk.fw.common.exception.SystemException;
import jp.or.kkh.yysk.fw.web.auth.YyskAuthenticationHolder;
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
        UserDetails userDetails = YyskAuthenticationHolder.getUserDetails();  // (1)
        if (!(userDetails instanceof MunicipalityUser details)) { // (2)
            throw new SystemException("");
        }

        SampleResponse response = new SampleResponse();
        response.setMessage("Hello " + details.getUsername());// (3)

        return response;
    }
}
```

1)  YyskAuthenticationHolder#getUserDetailsメソッドを利用して、UserDetailsオブジェクトを取得する。

2)  UserDetailsを期待する具体的な型に変換する。この例では、MunicipalityUserのみを期待しており、そうでない場合はシステム例外をスローする処理としている。

3)  変換したMunicipalityUserから、必要な情報を取得する。

### パスワードハッシュ化

```
package jp.or.kkh.yysk.domain.service.foj07;

import lombok.RequiredArgsConstructor;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor  // (1)
public class UserServiceImpl implements UserService {

    /**
     * ソフトウェアフレームワーク機能から提供するパスワードエンコーダ
     */
    private final PasswordEncoder passwordEncoder;  // (2)

    @Override
    public void setPassword(String userId, String rawPassword) {
        // パスワードをハッシュ化
        String hashedPassword = passwordEncoder.encode(rawPassword);  // (3)

        // ハッシュ化されたパスワードをデータベースに保存する処理等
        // 省略...
    }
}
```

2)  @RequireArgsConstructorアノテーションを付与し、ソフトウェアフレームワーク機能をDI可能な状態にする。

3)  ソフトウェアフレームワーク機能のPasswordEncoderをDIで取得する。

4)  PasswordEncoderのencodeメソッドに生のパスワードを渡し、ハッシュ化されたパスワードを受け取る。

## その他

### システム基盤とのインタフェース

#### 認証機能有効化設定

予予オンラインAPは、複数のアクターに対して個別にコンテナを起動してサービス提供を行うが、アクターごとに認証方式が異なるため、予予オンラインAPであってもコンテナごとに認証機能の有効/無効を切り替えられるようにする必要がある。

そのため、ID/PW認証・認可機能は、環境変数（アプリケーションプロパティ）で、認証機能の有効/無効の切り替えができるよう機能を提供する。これにより、同一AP資材（JAR、コンテナイメージ）を利用していても、環境変数によってID/PW認証・認可機能の有効/無効の切り替えが可能になる。

環境変数によってID/PW認証・認可機能の有効/無効を切り替えるには、以下の通り設定する。この環境変数を設定した状態でアプリケーションを起動すれば、ID/PW認証・認可機能は有効となる。

| キー                   | 値   |
| --- | --- |
| YYSK_AUTH_IDPW_ENABLED | true |

### 利用するDBテーブル

ソフトウェアフレームワーク機能から直接利用するテーブルは以下の通り。

業務APで実装するユーザ情報取得機能では、アカウントマスタ等の各テーブルにアクセスする。

利用するテーブルの一覧を以下に示す。

| テーブル名（論理） | テーブル名（物理） | 説明 |
| --- | --- | --- |
| ユーザセッションテーブル | t_user_session | ID/PW認証で利用するユーザセッション情報を管理するテーブル。 |

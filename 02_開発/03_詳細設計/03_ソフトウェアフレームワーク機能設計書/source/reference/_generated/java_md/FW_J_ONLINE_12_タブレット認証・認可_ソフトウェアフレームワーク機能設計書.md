# ソフトウェアフレームワーク機能設計書（FW_J_ONLINE_12：タブレット認証・認可）

## 機能概要

### 概要

医療機関または集団接種会場等（以降、医療機関等と称する）がタブレット端末上の「医療機関アプリ」を利用して、インターネット経由で本システムにアクセスする際の認証機能を提供する。

#### 接種対象者の本人確認

「医療機関アプリ」と本システムの認証を行う前に、医療機関または集団接種会場等では、マイナンバーカードを用いた接種対象者の本人確認が行われる。

本人確認方法は、機関が持つ端末設備によって異なり、医療機関受付窓口にある「顔認証端末」を用いて認証する場合と、集団接種会場等「顔認証端末」がない場合に、タブレット上の「マイナ資格確認アプリ」を用いて認証する場合の２つがあり、本人確認結果は「PMH共通」システムに事前に登録される。

その後、医療機関アプリがバックエンドのアプリケーションを経由して、本システムにアクセスする際の認証・認可処理を実現するために、本機能を提供する。

![](images/FW_J_ONLINE_12/image1.png)

ケース1：顔認証端末による接種対象者本人確認の場合

![](images/FW_J_ONLINE_12/image2.png)

ケース2：マイナ資格確認アプリによる接種対象者本人確認の場合

なお、本人確認方法によって、医療機関アプリ側から送信される本システムへの認証時のリクエストデータに含まれる医療機関コードの値が異なる点、マイナ資格アプリの場合はオンライン資格確認等システムログインID、オンライン資格確認等システム端末固有IDが設定される点に配慮する必要がある。

以降に、本機能に関係する主要なデータ項目の用語について説明する。

#### 医療機関等コード

医療機関アプリからアクセス可能な医療機関等であることの確認に使用する。

業務コンポーネント側でのチェックで医療機関マスタテーブルに登録されていない場合、認証エラーを返却する。

本機能で取り扱う医療機関等コードの値は、本機能が管理するマスタテーブル（タブレット認証APIキーマスタテーブル）上のデータ項目と、Web APIのリクエストに含まれるデータ項目が持つ、2種類の値が混在するため、以下の点に注意して使い分けること。

- タブレット認証APIキーマスタテーブル上のデータ項目の医療機関等コード

  - 本ドキュメントでは、以降、「ユーザ名（医療機関等コード）」と称する。

  - タブレット認証APIキーマスタテーブル上、APIキーに紐づく本来の医療機関等コード。ユーザ情報（医療機関等情報）を取得する際に使用する。

  - マイナ資格確認アプリを使用した受付時はWeb API側では「8888888888」固定となるが、マスタテーブル上は、対象機関の本来のコード値が保存されている。

- Web APIのリクエストに含まれる医療機関コード

  - 本ドキュメントでは、以降、「医療機関等コード」と称する。

  - ログインAPIのリクエスト項目に含まれる医療機関等コード。ログイン時に認証情報と合わせて保管し、業務コンポーネント側でPMH共通システムの呼び出し時に使用する。

  - マイナ資格確認アプリを使用した受付時は「8888888888」固定となるため、後述する、リクエスト中に含まれる「オンライン資格確認等システムログインID」と一致することを検証する。

  - 顔認証端末を使用した受付時は、マスタから取得した医療機関等コードと一致することを検証する。一致しない場合、認証エラーを返却する。

#### オンライン資格確認等システムログインID

オンライン資格確認等システムのログインID。マイナ資格確認アプリを使用した受付時のみ設定する。

予予・請求システムはオンライン資格確認等システムへのログインを行わないが、APIキーの発行時に同時に予予・請求システムに登録しておくことで、ログイン時に併せて検証を行う。

#### オンライン資格確認等システム端末固有ID

オンライン資格確認等システムの端末固有ID。マイナ資格確認アプリを使用した受付時のみ設定する。

ログイン時に認証情報と合わせて保管し、本人確認済み接種対象者一覧取得時に使用する。

#### タブレット用APIキー

本機能でのAPIキーは、認証情報として機能する。APIキーはユーザ名（医療機関等コード）に紐づいており、認証用のDN属性種別・DN属性値を保持する。

認証が必要と設定したAPI呼び出しの際には、APIキーをリクエストヘッダに設定する。

#### タブレット用アクセストークン

認証に成功すると、医療機関アプリがサーバにアクセスするために使用するタブレット用のアクセストークンが払い出される。

認証後のAPI呼び出しでは、アクセストークンをリクエストヘッダに設定することで、認可処理に基づくAPIへのアクセスが可能になる。

#### 医療機関アプリの認証・認可

認証から認可までの流れを以下に示す。

![](images/FW_J_ONLINE_12/image3.png)

タブレット認証・認可機能イメージ図

##### 認証

セキュリティ対策として多要素での認証に配慮し、タブレット上の医療機関アプリが本システムにアクセスする際、以下の認証を行う。なお、本ソフトウェアフレームワーク機能では、2, 3の部分を実現する。

1.  医療機関等ごとに発行するクライアント証明書を利用したTLS相互認証（mTLS）

    - システム基盤機能のロードバランサ（ALB）にて実現する。

2.  医療機関等ごとに事前に発行しリクエストデータに付与されたAPIキーおよび、医療機関コードまたはオンライン資格確認等システムログインIDの検証

    - 本機能にて、DB上のAPIキーのマスタデータと突合し実現する。

3.  クライアント証明書に含まれるDN形式で記載された属性値の検証

    - 本機能にて、DB上のAPIキーのマスタデータと突合し実現する。

4.  対象医療機関等が存在するか等の業務チェック

    - 業務コンポーネントで業務DBのデータと突合する等して実現する。

##### 認可

本人確認済の検証は、認証成功後以降の業務のWeb APIにて「PHM共通」システムと連携し、本人確認済情報を取得して実現する。

認証成功後は「アクセストークン」および「リフレッシュトークン」が払い出され、医療機関アプリは、本システムのWeb APIアクセス時にアクセストークンを付与する。本機能は、アクセストークンをもとに、本システムに認証済かどうか、対象のWeb APIへのアクセス権限があるかどうかを確認する等の認可処理を実施する。

#### アクセストークン再発行

アクセストークンには比較的短時間での有効期限があり、有効期限経過後は無効となる。そのため、比較的長い有効期限を持つ「リフレッシュトークン」を同時に発行する。「リフレッシュトークン」の有効期限内であれば、「リフレッシュトークン」をもとに「アクセストークン」を再発行できるため、再度認証処理からやりなおすことなく、新しい「アクセストークン」を払い出すことができる。

### API一覧

タブレット認証に関する共通のオンライン処理エンドポイントとしてWeb APIを提供する。タブレット上の医療機関アプリは、このWeb APIを呼び出すことで、タブレット認証の各処理を実施できる。

本機能が提供するWeb APIの一覧を以下に示す。

- Web API

| WebAPI名 | HTTPメソッド | リクエスト | レスポンス | 説明 |
| --- | --- | --- | --- | --- |
| ログイン | POST | 認可ヘッダ<br>・APIキー<br>ボディ<br>・オンライン資格確認等システムログインID<br>・オンライン資格確認等システム端末固有ID<br /> ・医療機関コードまたは会場コード（以降、医療機関等コードと称する） | ステータスコード<br>・認証成否<br>ボディ<br>・タブレット用アクセストークン<br>・タブレット用リフレッシュトークン<br>・タブレット用トークン発行日時 | APIキーを受け取り、クライアント証明書を検証して認証を行う。<br>HTTPステータスコードは、成功時に200 OK、認証エラー時に401 Unauthorizedを返却する。 |
| トークン再発行 | POST | 認可ヘッダ<br>・タブレット用リフレッシュトークン | ステータスコード<br>・認証成否<br>ボディ<br>・タブレット用アクセストークン<br>・タブレット用リフレッシュトークン<br>・タブレット用トークン発行日時 | タブレット用リフレッシュトークンを受け取り、クライアント証明書を検証して認証を行う。<br>有効期限内であれば、タブレット用アクセストークンを再発行する。 |
| その他 | ※業務APで定義 | 認可ヘッダ<br>・タブレット用アクセストークン<br>ボディ<br>※業務APで定義 | ステータスコード<br>・認証成否<br>ボディ<br>※業務APで定義 | タブレット用アクセストークンを受け取り、クライアント証明書を検証して認証を行う。<br>有効期限内であれば、認証済みのユーザオブジェクト（医療機関等情報）を生成する。 |

なお、上記Web APIの処理呼び出し時に、ソフトウェアフレームワークはユーザ情報に直接アクセスせず、業務APから必要な情報を受け取る仕組みとする。そのため、ソフトウェアフレームワークはWeb APIからコールバックされるAPIを提供し、業務AP側で情報を取得する処理を実装する形態となる。

本機能が提供するAPIの一覧を以下に示す。

- プログラミングAPI

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 認証済み判定 | YyskAuthenticationHolder.isAuthenticated() | 現在処理中のリクエストにおいて、ユーザが認証済みかどうか返却する。 |
| 認証済みユーザ情報取得 | YyskAuthenticationHolder.getUserDetails() | 認証済みのユーザオブジェクト（医療機関等情報）を取得する。<br>ユーザオブジェクト（医療機関等情報）のクラスは業務側で定義可能とする（<a href="#実装が必要な業務コンポーネント">1.3実装が必要な業務コンポーネント</a>を参照）。被認証者の区別については、返却されるオブジェクトの型により判定すること。<br>※本機能では自治体、中央会・連合会等のユーザを被認証者として扱わないが、他の認証系機能と同様にインタフェースを提供し、複数のユーザオブジェクトに対応可能とする。<br>また、保持権限については、本メソッドで返却するユーザオブジェクトより取得する。 |

### 実装が必要な業務コンポーネント

本機能を利用するにあたり、以下の業務コンポーネントについて別途実装が必要となる。ソフトウェアフレームワークからはそれらのインタフェースを提供するため、業務コンポーネントとして実装すること。

| コンポーネント名（論理） | コンポーネント名（物理）<br>（提供するインタフェースの物理名） | 説明 |
| --- | --- | --- |
| 医療機関等情報 | YyskTabletUserDetails | タブレット認証で利用する医療機関等の情報。インタフェースで定義する情報（ユーザ名（医療機関等コード）等）はソフトウェアフレームワーク機能上必要なため、業務コンポーネントにて返却するよう実装する。その他、業務処理上必要なユーザ情報は必要に応じて実装すること。 |
| 医療機関等情報取得 | YyskTabletUserDetailsService | ユーザ名（医療機関等コード）をキーに、タブレット認証で利用する医療機関等情報をDB等から取得し、返却するコンポーネント。前述した医療機関等情報を返却する。 |
| セキュリティ設定 | SecurityFilterChain | Spring Securityに対するセキュリティ設定を行う。タブレット認証・認可の有効化設定や、URLごとの認可設定を定義する。詳細は、後述の実装例を参照のこと。 |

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

![](images/FW_J_ONLINE_12/image4.emf)

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| jp.or.kkh.yysk.fw.web.auth.common | HttpStatusAccessDeniedHandler | 予予・請求システムで利用するアクセス拒否時の応答を返却するハンドラ。<br>※他の認証方式と共通 |
| jp.or.kkh.yysk.fw.web.auth.common | YyskAuthenticationHolder | 予予・請求システムにおける各種認証状態を取得する。<br>※他の認証方式と共通 |
| jp.or.kkh.yysk.fw.web.auth.tablet | YyskTabletApiKeyAuthenticationConverter | HTTPリクエストからタブレット用APIキー認証に必要な情報を抽出するコンバータ。 |
| jp.or.kkh.yysk.fw.web.auth.tablet | YyskTabletApiKeyAuthenticationFilter | タブレット用APIキー認証を行う認証フィルタ。 |
| jp.or.kkh.yysk.fw.web.auth.tablet | YyskTabletApiKeyAuthenticationProvider | タブレット用APIキー認証を行う認証プロバイダ。 |
| jp.or.kkh.yysk.fw.web.auth.tablet | YyskTabletAccessTokenAuthenticationConverter | HTTPリクエストからタブレット用アクセストークン認証に必要な情報を抽出するコンバータ。 |
| jp.or.kkh.yysk.fw.web.auth.tablet | YyskTabletAccessTokenAuthenticationFilter | タブレット用アクセストークン認証を行う認証フィルタ。 |
| jp.or.kkh.yysk.fw.web.auth.tablet | YyskTabletAccessTokenAuthenticationProvider | タブレット用アクセストークン認証を行う認証プロバイダ。 |
| jp.or.kkh.yysk.fw.web.auth.tablet | YyskTabletRefreshTokenFilter | トークン再発行を行うフィルタ。 |
| jp.or.kkh.yysk.fw.web.auth.tablet | YyskTabletAuthenticationHttpConfigurer | タブレット認証を設定するHttpConfigurer。 |
| jp.or.kkh.yysk.fw.web.auth.tablet.service | YyskTabletApiKeyService | タブレット認証・認可でAPIキー情報を取得する機能のインタフェース。 |
| jp.or.kkh.yysk.fw.web.auth.tablet.service | DefaultYyskTabletApiKeyService | タブレット認証・認可でAPIキー情報を取得する機能の実装。 |
| jp.or.kkh.yysk.fw.web.auth.tablet.service | YyskTabletTokenService | タブレット認証・認可でトークン情報を取得する機能のインタフェース。 |
| jp.or.kkh.yysk.fw.web.auth.tablet.service | DefaultYyskTabletTokenService | タブレット認証・認可でトークン情報を取得する機能の実装。 |
| jp.or.kkh.yysk.fw.web.auth.tablet.service | YyskTabletUserDetails | タブレット認証・認可で医療機関等情報を定義するためのインタフェース。 |
| jp.or.kkh.yysk.fw.web.auth.tablet.service | YyskTabletUserDetailsService | タブレット認証・認可で医療機関等情報を取得する機能のインタフェース。 |
| jp.or.kkh.yysk.fw.web.auth.tablet.repository | YyskTabletTokenRepository | タブレット認証トークン情報を操作するリポジトリ。 |

### 実現方式

#### 全体概要

認証・認可フレームワークとしてSpring Securityをベースとし、実現に必要なコンポーネントをカスタマイズ実装することで実現する。

以降で、認証、認可の各処理の実現方法について説明する。

![](images/FW_J_ONLINE_12/image5.png)

タブレット認証機能概要図

#### 認証（ログイン）

Spring Securityで認証処理をハンドリングするため、タブレット認証用の認証フィルタを実装し、Spring Securityに設定・組み込みを行う。

具体的な認証処理（タブレット用アクセストークンの発行等）は、Spring Securityから提供される[AuthenticationProvider](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/authentication/AuthenticationProvider.html)を実装することで実現する。以下のチェックを行い問題なければ、アクセストークンおよびリフレッシュトークンを発行する。

- APIキーチェック

  - タブレット認証APIキーマスタテーブルのデータを取得し、APIキーが存在するか、APIキーが有効期限内かをチェックする。

  - 顔認証端末による接種対象者本人確認の場合は、リクエストに含まれる医療機関等コードに実際の医療機関コードが含まれるため、当該マスタテーブルの同項目の値と一致するかをチェックする。

  - マイナ資格アプリによる接種対象者本人確認の場合は、リクエストに含まれる医療機関等コードが「8888888888」固定となるため、代わりにオンライン資格確認等システムログインIDが、当該マスタテーブルの同項目の値と一致するかを確認する。

- クライアント証明書チェック

ALBが設定したHTTPヘッダ（X-Amzn-Mtls-Clientcert-Subject）の識別名(DN)RFC2253文字列表現を取得し、APIキーに紐づくDN属性種別・DN属性値を用いて認証処理を行う。

![](images/FW_J_ONLINE_12/image6.png)

タブレット認証シーケンス図

#### 認可

認証（ログイン）以降のWeb API呼び出しでは、クライアントはアクセストークンを送信する。本機能では、認証処理と同様に[AuthenticationProvider](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/authentication/AuthenticationProvider.html)を実装し、アクセストークンの値の正当性を確認するとともに、アクセストークンに紐づくAPIキーや医療機関等コード、DN属性値の正当性も確認することで、認証済みのためWeb APIにアクセス可能かをチェックする。

Web APIのエンドポイントのURIのパスに対して要求される権限（ロール）を保持しているかの認可処理は、Spring Securityから提供される[AuthorityAuthorizationManager](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/authorization/AuthorityAuthorizationManager.html)を利用する。業務コンポーネント（Bean定義）での権限設定を確認し、保持していることが確認できれば認可を行う。

![](images/FW_J_ONLINE_12/image7.png)

認可シーケンス図

#### ユーザ情報

本機能で取り扱うユーザ情報は、業務に強く依存するため業務コンポーネントとして実装する分担とする。具体的には、ユーザ情報を定義するYyskTabletUserDetails（[UserDetails](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/userdetails/UserDetails.html)インタフェースを親インタフェースとする）、および、ユーザ情報をRDB等から取得するためのYyskTabletUserDetailsServiceを、業務コンポーネントとして実装する必要がある。

その後のControllerで認証済みのユーザ情報を取得するために、[1.2](#アクセストークン再発行) [API一覧](#アクセストークン再発行)の「認証済みユーザ情報取得」（YyskAuthenticationHolder）を提供し、[SecurityContextHolder](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/context/SecurityContextHolder.html)から[Authentication](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/Authentication.html)内の[UserDetails](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/userdetails/UserDetails.html)を取得可能とする。

#### タブレット用APIキー

##### APIキーの概要

本機能でのAPIキーは、認証情報として機能する。APIキーはユーザ名（医療機関等コード）に紐づいており、認証用のDN属性種別・DN属性値を保持する。

認証が必要と設定したAPI呼び出しの際には、APIキーをリクエストヘッダに設定する。

クライアントからの呼び出しでは、HTTPリクエストの[Authorization](https://developer.mozilla.org/ja/docs/Web/HTTP/Headers/Authorization)ヘッダに設定された値を本機能のAPIキーとして取り扱う。Authorizationヘッダに設定する認証方式名はPMH予防接種を踏襲して"Bearer"とする。

Authorizationヘッダの設定例を以下に示す。

```
Authorization: Bearer YWJjZGVmZ2hpamtsbW5vcHFyc3R1dnd4eXoxMjM0NTY
```

また、APIキーと合わせて、以下の属性をDBに保持して管理する。

- ユーザ名（医療機関等コード）

- DB属性種別（CN/Eなど）

- DN属性値（コモンネーム/メールアドレスなど）

- 有効開始日（yyyy-MM-dd）

- 有効終了日（yyyy-MM-dd）

- ステータス（有効/無効）

##### APIキーの生成

APIキーは運用にて手動で生成するが、医療機関等が予予・請求システムにアクセスする際の認証情報となるため、以下の通り一般的なトークンよりも推測が困難な値とする。

- 暗号用に強化された乱数ジェネレータ（java.security.SecureRandom）を用いる。

- APIキーのエントロピーは256bitとし、base64urlを用いてエンコードする。

##### APIキーがとり得るステータス

APIキーがとり得るステータスは以下の仕様とする。

| ステータス | 説明                                |
| --- | --- |
| 有効       | APIキーが有効で、使用できる状態。   |
| 無効       | APIキーは無効で、使用できない状態。 |

#### タブレット用アクセストークン

医療機関アプリがサーバにアクセスするために使用するタブレット用アクセストークンは、AuthenticationProviderにてAPIキー/医療機関等コード/オンライン資格確認等システムログインID/オンライン資格確認等システム端末固有IDをキーに払い出し、タブレット認証トークンテーブルに保持する。同一キーで再ログインした場合、既存レコードを更新し、過去に払い出したタブレット用アクセストークンは使用不可とする。

タブレット用アクセストークンは以下の方式で生成する。

- 暗号用に強化された乱数ジェネレータ（java.security.SecureRandom）を用いる。

- タブレット用アクセストークンのエントロピーは256bitとし、base64urlを用いてエンコードする。

タブレット用アクセストークンの有効期限は、プロパティより設定する。タブレット用アクセストークンが有効期限切れとなった場合、タブレット用リフレッシュトークンによるタブレット用アクセストークンの再発行を行う。

![](images/FW_J_ONLINE_12/image8.png)

タブレット用アクセストークン有効期限切れシーケンス図

#### タブレット用リフレッシュトークン

タブレット用アクセストークンを再発行するために使用するタブレット用リフレッシュトークンは、AuthenticationProviderにてタブレット用アクセストークンと同時に払い出し、タブレット認証トークンテーブルに保持する。

タブレット用リフレッシュトークンは、タブレット用アクセストークンと同様の方式で生成する。

タブレット用リフレッシュトークンの有効期限は、プロパティより設定する。タブレット用リフレッシュトークンが有効期限切れとなった場合、再度ログインAPIを呼び出す必要がある。

![](images/FW_J_ONLINE_12/image9.png)

タブレット用リフレッシュトークン有効期限切れシーケンス図

#### エラー応答

未認証リクエストおよび認可エラーリクエストのハンドリング、エラー応答についてはソフトウェアフレームワーク機能で行う。それぞれの場合におけるエラー応答および実装について、以下に示す。

##### ログインAPI

| エラー種別 | エラー応答 | エラー応答 | 説明 | 実装 |
| --- | --- | --- | --- | --- |
| エラー種別 | HTTPステータスコード |  |  |  |
| 認証エラー | 401 | － | 以下いずれかの場合。<br>不正なリクエスト<br>不正なクライアント証明書<br>APIキーの取得に失敗<br>医療機関等情報の取得に失敗<br>医療機関等コードが不一致 | YyskTabletApiKeyAuthenticationFilter |

##### トークン再発行API

| エラー種別 | エラー応答 | エラー応答 | 説明 | 実装 |
| --- | --- | --- | --- | --- |
| エラー種別 | HTTPステータスコード |  |  |  |
| 認証エラー | 401 | － | 以下いずれかの場合。<br>不正なリクエスト<br>不正なクライアント証明書<br>タブレット認証トークンの取得に失敗<br>タブレット用リフレッシュトークンの有効期限切れ | YyskTabletRefreshTokenFilter |

##### その他API

| エラー種別 | エラー応答 | エラー応答 | 説明 | 実装 |
| --- | --- | --- | --- | --- |
| エラー種別 | HTTPステータスコード |  |  |  |
| 認証エラー | 401 | － | 以下いずれかの場合。<br>不正なリクエスト<br>不正なクライアント証明書<br>タブレット認証トークンの取得に失敗<br>タブレット用アクセストークンの有効期限切れ<br>医療機関等情報の取得に失敗 | YyskTabletAccessTokenAuthenticationFilter |
| 認可エラー | 403 | － | 認証情報は正しい、または既に認証済みであるが、認証済みユーザに必要な権限（ロール）がない場合。 | AccessDeniedHandlerImpl |

#### 認証フィルタの有効化

タブレット認証フィルタの有効／無効は、プロパティで設定する。タブレット認証フィルタ有効化プロパティが設定された場合、本認証処理を実施する。

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### タブレット認証・認可設定（YyskTabletAuthenticationHttpConfigurer）

YyskTabletAuthenticationHttpConfigurerを利用することで、業務アプリケーションに対してタブレット認証・認可の有効化設定を実施することが可能である。

YyskTabletAuthenticationHttpConfigurerクラスが提供するメソッドの一覧を以下に示す。

また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| get | 認証フレームワーク（Spring Security）に対してタブレット認証・認可機能の設定を行う。 | I | － | － | － |
| get | 認証フレームワーク（Spring Security）に対してタブレット認証・認可機能の設定を行う。 | O | タブレット認証・認可機能設定 | httpConfigurer | YyskTabletAuthenticationHttpConfigurer |

##### YyskTabletAuthenticationHttpConfigurer.get ()メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| タブレット認証・認可機能設定 | httpConfigurer | YyskTabletAuthenticationHttpConfigurer | Spring SecurityのSecurityFilterChainのBean定義において、HttpSecurity#withメソッドに本メソッドの戻り値を渡す。詳細は利用例を参照。 |

###### 処理ロジック

####### 認証設定オブジェクトにタブレット認証・認可の設定

タブレット認証・認可の設定を行う。具体的には、タブレット用APIキー認証フィルタ、タブレット用アクセストークン認証フィルタ、トークン再発行フィルタの設定を行う。

###### 例外

- Exception

  - 設定途中で何らかのエラーが発生した場合\
    （親クラスである[AbstractHttpConfigurer](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/config/annotation/web/configurers/AbstractHttpConfigurer.html)を継承している）

#### 医療機関等情報（YyskTabletUserDetails）

ソフトウェアフレームワーク機能のタブレット認証・認可は、医療機関等情報コンポーネント、および医療機関等情報取得コンポーネントを利用して医療機関等情報をDB等から取得し、フレームワークに認証状態を設定する。しかし、医療機関等情報コンポーネント、および医療機関等情報取得コンポーネントは業務色が強いため、ソフトウェアフレームワークとして実装はせず、インタフェースのみを提供することとする。

業務コンポーネントとしてはソフトウェアフレームワークから提供するインタフェースを用いて、医療機関等情報コンポーネント、および医療機関等情報取得コンポーネントを実装すること。

ここでは、医療機関等情報コンポーネントの実装のためのYyskTabletUserDetailsインタフェースについて示す。また、YyskTabletUserDetailsの実装時にはUserDetailsおよびCredentialsContainerインタフェースの実装も合わせて行う必要があるため、実施すること。

なお、UserDetailsインタフェース等の実装方法については、以下も参考にするとよい。

- [UserDetails :: Spring Security](https://docs.spring.io/spring-security/reference/servlet/authentication/passwords/user-details.html)

- [9.2. 認証 — TERASOLUNA Server Framework for Java (5.x) Development Guideline 5.9.0.RELEASE documentation](https://terasolunaorg.github.io/guideline/current/ja/Security/Authentication.html#userdetails)

YyskTabletUserDetailsインタフェースで実装が必要なメソッドの一覧を以下に示す。

また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| getAuthorities | 医療機関等が持つ権限のコレクションを返却する。nullは許容しない。 | I | － | － | － |
| getAuthorities | 医療機関等が持つ権限のコレクションを返却する。nullは許容しない。 | O | 権限コレクション | authorities | Collection&lt;? extends GrantedAuthority&gt; |
| getPassword | 認証で利用するパスワード（ハッシュ）を返却する。※タブレット認証では不要だが、ID/PW認証で利用する場合は必要。 | I | － | － | － |
| getPassword | 認証で利用するパスワード（ハッシュ）を返却する。※タブレット認証では不要だが、ID/PW認証で利用する場合は必要。 | O | パスワード | password | String |
| getUsername | 認証で利用するユーザ名（医療機関等コード）を返却する。nullは許容しない。 | I | － | － | － |
| getUsername | 認証で利用するユーザ名（医療機関等コード）を返却する。nullは許容しない。 | O | ユーザ名（医療機関等コード） | username | String |
| eraseCredentials | クレデンシャル情報（パスワード等）を削除する | I | － | － | － |
| eraseCredentials | クレデンシャル情報（パスワード等）を削除する | O | － | － | － |
| getOqsLoginId | リクエスト項目のオンライン資格確認等システムのログインIDを返却する。<br>※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。 | I | － | － | － |
| getOqsLoginId | リクエスト項目のオンライン資格確認等システムのログインIDを返却する。<br>※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。 | O | オンライン資格確認等システムログインID | oqsLoginId | String |
| getOqsUniqueDeviceId | リクエスト項目のオンライン資格確認等システムの端末固有IDを返却する。<br>※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。 | I | － | － | － |
| getOqsUniqueDeviceId | リクエスト項目のオンライン資格確認等システムの端末固有IDを返却する。<br>※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。 | O | オンライン資格確認等システム端末固有ID | oqsUniqueDeviceId | String |
| getMedicalInstitutionCode | リクエスト項目の医療機関等コードを返却する。<br>※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。 | I | － | － | － |
| getMedicalInstitutionCode | リクエスト項目の医療機関等コードを返却する。<br>※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。 | O | 医療機関等コード | medicalInstitutionCode | String |
| setOqsLoginId | リクエスト項目のオンライン資格確認等システムのログインIDを設定する。マイナ資格確認アプリを使用した受付時のみ設定する。 | I | オンライン資格確認等システムログインID | oqsLoginId | String |
| setOqsLoginId | リクエスト項目のオンライン資格確認等システムのログインIDを設定する。マイナ資格確認アプリを使用した受付時のみ設定する。 | O | － | － | － |
| setOqsUniqueDeviceId | リクエスト項目のオンライン資格確認等システムの端末固有IDを設定する。マイナ資格確認アプリを使用した受付時のみ設定する。 | I | オンライン資格確認等システム端末固有ID | oqsUniqueDeviceId | String |
| setOqsUniqueDeviceId | リクエスト項目のオンライン資格確認等システムの端末固有IDを設定する。マイナ資格確認アプリを使用した受付時のみ設定する。 | O | － | － | － |
| setMedicalInstitutionCode | リクエスト項目の医療機関等コードを設定する。マイナ資格確認アプリを使用した受付時は「8888888888」固定となる。 | I | 医療機関等コード | medicalInstitutionCode | String |
| setMedicalInstitutionCode | リクエスト項目の医療機関等コードを設定する。マイナ資格確認アプリを使用した受付時は「8888888888」固定となる。 | O | － | － | － |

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

| 論理項目名                   | 物理項目名 | データ型 | 備考               |
| --- | --- | --- | --- |
| ユーザ名（医療機関等コード） | username   | String   | nullを許容しない。 |

###### 処理ロジック

フィールドで保持するユーザ名（医療機関等コード）を返却するように実装する。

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

##### YyskTabletUserDetails.getOqsLoginIdメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名                             | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| オンライン資格確認等システムログインID | oqsLoginId | String   | －   |

###### 処理ロジック

リクエスト項目のオンライン資格確認等システムのログインIDを返却するように実装する。

※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。

###### 例外

なし。

##### YyskTabletUserDetails.getOqsUniqueDeviceIdメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名                             | 物理項目名        | データ型 | 備考 |
| --- | --- | --- | --- |
| オンライン資格確認等システム端末固有ID | oqsUniqueDeviceId | String   | －   |

###### 処理ロジック

リクエスト項目のオンライン資格確認等システムの端末固有IDを返却するように実装する。

※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。

###### 例外

なし。

##### YyskTabletUserDetails.getMedicalInstitutionCodeメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 出力情報

| 論理項目名       | 物理項目名             | データ型 | 備考               |
| --- | --- | --- | --- |
| 医療機関等コード | medicalInstitutionCode | String   | nullは許容しない。 |

###### 処理ロジック

リクエスト項目の医療機関等コードを返却するように実装する。

※ソフトウェアフレームワーク機能内で設定するため、業務コンポーネントでは設定不要。

###### 例外

なし。

##### YyskTabletUserDetails.setOqsLoginIdメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名                             | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| オンライン資格確認等システムログインID | oqsLoginId | String   | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 処理ロジック

リクエスト項目のオンライン資格確認等システムのログインIDを設定するように実装する。

※ソフトウェアフレームワーク機能内で、マイナ資格確認アプリを使用した受付時のみ設定する。

###### 例外

なし。

##### YyskTabletUserDetails.setOqsUniqueDeviceIdメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名                             | 物理項目名        | データ型 | 備考 |
| --- | --- | --- | --- |
| オンライン資格確認等システム端末固有ID | oqsUniqueDeviceId | String   | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 処理ロジック

リクエスト項目のオンライン資格確認等システムの端末固有IDを設定するように実装する。

※ソフトウェアフレームワーク機能内で、マイナ資格確認アプリを使用した受付時のみ設定する。

###### 例外

なし。

##### YyskTabletUserDetails.setMedicalInstitutionCodeメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名       | 物理項目名             | データ型 | 備考 |
| --- | --- | --- | --- |
| 医療機関等コード | medicalInstitutionCode | String   | －   |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| －         | －         | －       | －   |

###### 処理ロジック

リクエスト項目の医療機関等コードを設定するように実装する。

※ソフトウェアフレームワーク機能内で設定する。マイナ資格確認アプリを使用した受付時は「8888888888」固定となる。

###### 例外

なし。

#### 医療機関等情報取得（YyskTabletUserDetailsService）

ソフトウェアフレームワーク機能のタブレット認証・認可は、認証状態を設定する際に医療機関等情報が必要となる。医療機関等情報を取得するコンポーネント実装のためのYyskTabletUserDetailsServiceインタフェースで実装が必要となるメソッドの一覧を以下に示す。

また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| loadUserDetailsById | ユーザ名（医療機関等コード）に紐づく医療機関等情報を取得する。 | I | ユーザ名（医療機関等コード） | username | String |
| loadUserDetailsById | ユーザ名（医療機関等コード）に紐づく医療機関等情報を取得する。 | O | 医療機関等情報 | userDetails | YyskTabletUserDetails |

##### YyskTabletUserDetailsService.loadUserDetailsByIdメソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名                   | 物理項目名 | データ型 | 備考               |
| --- | --- | --- | --- |
| ユーザ名（医療機関等コード） | username   | String   | nullを許容しない。 |

なお、「[2.3.7医療機関等コード](#_Ref208215843)」で記載した通り、「ユーザ名（医療機関等コード）」として、タブレット認証APIキーマスタテーブル上で管理された、APIキーに紐づく本来の医療機関等コードの値が引き渡される。（マイナ資格確認アプリを使用した受付時のWeb API上の医療機関コード「8888888888」の固定値ではないことに注意する。）

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 医療機関等情報 | userDetails | YyskTabletUserDetails | nullを許容しない。（該当する医療機関等情報が見つからない場合はUsernameNotFoundExceptionをスローする。） |

###### 処理ロジック

####### 医療機関等情報の取得

DB等から、該当する医療機関等情報を取得する。

####### 医療機関等情報の生成・返却

取得した医療機関等情報をもとに、YyskTabletUserDetailsの実装クラスのオブジェクトを生成する。

なお、権限のGrantedAuthorityの生成時には、[AuthorityUtils.createAuthorityList](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/authority/AuthorityUtils.html#createAuthorityList(java.lang.String...))を利用するとよい。

###### 例外

- [UsernameNotFoundException](https://spring.pleiades.io/spring-security/reference/7.0.2/api/java/org/springframework/security/core/userdetails/UsernameNotFoundException.html)

  - 該当する医療機関等情報が見つからない場合にスローする。

  - Spring Securityが提供する例外クラスである。（org.springframework.security.core.userdetails.UsernameNotFoundException）

#### ログインAPI（YyskTabletApiKeyAuthenticationFilter）

タブレット用APIキー認証を行うには、医療機関アプリ（タブレット）から、ソフトウェアフレームワークが提供するログインAPIを呼び出す必要がある。

ログインAPIの仕様を以下に示す。

| リクエスト情報 | リクエスト情報 | リクエスト情報 | 値 |
| --- | --- | --- | --- |
| パス | パス | パス | ※業務APのプロパティにて、設定すること。<br>デフォルトでは"/vaccination/api/v1/login-tab"となる。 |
| HTTPメソッド | HTTPメソッド | HTTPメソッド | POST |
| HTTPヘッダ | HTTPヘッダ | HTTPヘッダ |  |
|  | Content-Type | Content-Type | application/json |
|  | Authorization | Authorization |  |
|  |  | Scheme | Bearer |
|  |  | Token | APIキー |
| クライアント証明書 | クライアント証明書 | クライアント証明書 | 医療機関等のクライアント証明書 |
| リクエストボディ | リクエストボディ | リクエストボディ |  |
|  | oqsLoginId | oqsLoginId | オンライン資格確認等システムログインID |
|  | oqsUniqueDeviceId | oqsUniqueDeviceId | オンライン資格確認等システム端末固有ID |
|  | medicalInstitutionCode | medicalInstitutionCode | 医療機関等コード |

| レスポンス情報 | レスポンス情報 | 値 |
| --- | --- | --- |
| HTTPステータスコード | HTTPステータスコード | 200 OK |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Content-Type | application/json |
| レスポンスボディ | レスポンスボディ |  |
|  | accessToken | タブレット用アクセストークン |
|  | refreshToken | タブレット用リフレッシュトークン |
|  | dateTimeOfIssuance | タブレット用トークン発行日時 |

エラー応答については、「[2.3.11](#エラー応答)[エラー応答](#エラー応答)」を参照のこと。

#### トークン再発行API（YyskTabletRefreshTokenFilter）

タブレット用アクセストークンが有効期限切れとなった場合、タブレット用リフレッシュトークンによるタブレット用アクセストークンの再発行を行うため、医療機関アプリ（タブレット）から、ソフトウェアフレームワークが提供するトークン再発行APIを呼び出す必要がある。

トークン再発行APIの仕様を以下に示す。

| リクエスト情報 | リクエスト情報 | リクエスト情報 | 値 |
| --- | --- | --- | --- |
| パス | パス | パス | ※業務APのプロパティにて、設定すること。<br>デフォルトでは"/vaccination/api/v1/refresh-tab"となる。 |
| HTTPメソッド | HTTPメソッド | HTTPメソッド | POST |
| HTTPヘッダ | HTTPヘッダ | HTTPヘッダ |  |
|  | Content-Type | Content-Type | application/json |
|  | Authorization | Authorization |  |
|  |  | Scheme | Bearer |
|  |  | Token | タブレット用リフレッシュトークン |
| クライアント証明書 | クライアント証明書 | クライアント証明書 | 医療機関等のクライアント証明書 |

| レスポンス情報 | レスポンス情報 | 値 |
| --- | --- | --- |
| HTTPステータスコード | HTTPステータスコード | 200 OK |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Content-Type | application/json |
| レスポンスボディ | レスポンスボディ |  |
|  | accessToken | タブレット用アクセストークン |
|  | refreshToken | タブレット用リフレッシュトークン |
|  | dateTimeOfIssuance | タブレット用トークン発行日時 |

エラー応答については、「[2.3.11](#エラー応答)[エラー応答](#エラー応答)」を参照のこと。

#### その他API（YyskTabletAccessTokenAuthenticationFilter）

アクセストークン認証はソフトウェアフレームワークで透過的に実施するため、認可ヘッダにアクセストークンを設定した状態で、医療機関アプリ（タブレット）から、業務コンポーネントが提供するAPIを呼び出せばよい。

その他APIの仕様を以下に示す。

| リクエスト情報 | リクエスト情報 | リクエスト情報 | 値 |
| --- | --- | --- | --- |
| パス | パス | パス | ※業務APにて設定すること。 |
| HTTPメソッド | HTTPメソッド | HTTPメソッド | ※業務APにて設定すること。 |
| HTTPヘッダ | HTTPヘッダ | HTTPヘッダ |  |
|  | Content-Type | Content-Type | ※業務APにて設定すること。 |
|  | Authorization | Authorization |  |
|  |  | Scheme | Bearer |
|  |  | Token | タブレット用アクセストークン |
| クライアント証明書 | クライアント証明書 | クライアント証明書 | 医療機関等のクライアント証明書 |
| リクエストボディ | リクエストボディ | リクエストボディ | ※業務APにて設定すること。 |

| レスポンス情報 | レスポンス情報 | 値 |
| --- | --- | --- |
| HTTPステータスコード | HTTPステータスコード | 200 OK<br>※業務エラー時は、業務APにて設定すること。 |
| HTTPヘッダ | HTTPヘッダ |  |
|  | Content-Type | ※業務APにて設定すること。 |
| レスポンスボディ | レスポンスボディ | ※業務APにて設定すること。 |

エラー応答については、「[2.3.11](#エラー応答)[エラー応答](#エラー応答)」を参照のこと。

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

※UserDetailsのUserという言葉は、タブレット認証・認可においては医療機関等（Medical Institution）を指す。本機能は他の認証方式で共通であるのと、利用する認証フレームワークの影響を受ける関係で、Userという表現となっている。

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
| 認証済みのユーザ情報オブジェクト | userDetails | UserDetails | 未認証の場合はnullを返却する。実際の具体的なデータ型に適宜キャストして利用すること。業務コンポーネントの医療機関等情報取得で実装・定義する実際の具体的なデータ型がここで取得できる。 |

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

| プロパティ名称 | プロパティ名称 | プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| yysk.auth.tablet | yysk.auth.tablet | yysk.auth.tablet | - | - |  |  |
|  | login-url | login-url | - | ログインAPIのURL | /vaccination/api/v1/login-tab |  |
|  | refresh-url | refresh-url | - | トークン再発行APIのURL | /vaccination/api/v1/refresh-tab |  |
|  | enabled | enabled | - | タブレット認証・認可機能有効化フラグ<br>・true：有効化する<br>・false：無効化する | false | 同一AP資材で、環境変数によってタブレット認証を有効に切り替えたい場合に使用する。 |
|  | expiry | expiry | - | - |  | 時間単位として、末尾に<br>h：時間<br>d：日<br>等を付与すること。<br>詳細は<a href="https://spring.pleiades.io/spring-boot/reference/features/external-config.html#features.external-config.typesafe-configuration-properties.conversion.durations">Spring Boot公式ドキュメント</a>参照。 |
|  |  | access-token | - | アクセストークンの有効期限 | 24h | 時間単位として、末尾に<br>h：時間<br>d：日<br>等を付与すること。<br>詳細は<a href="https://spring.pleiades.io/spring-boot/reference/features/external-config.html#features.external-config.typesafe-configuration-properties.conversion.durations">Spring Boot公式ドキュメント</a>参照。 |
|  |  | refresh-token | - | リフレッシュトークンの有効期限 | 30d | 時間単位として、末尾に<br>h：時間<br>d：日<br>等を付与すること。<br>詳細は<a href="https://spring.pleiades.io/spring-boot/reference/features/external-config.html#features.external-config.typesafe-configuration-properties.conversion.durations">Spring Boot公式ドキュメント</a>参照。 |

## 利用例

本機能の利用例を以下に示す。

### タブレット認証・認可の設定

#### 必要なBeanの定義

```
import jp.or.kkh.yysk.fw.web.auth.common.HttpStatusAccessDeniedHandler;
import jp.or.kkh.yysk.fw.web.auth.tablet.YyskTabletAuthenticationHttpConfigurer;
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
public class DemoTabletAuthConfig {

    @Bean
    SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {   // (1)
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
            .with(YyskTabletAuthenticationHttpConfigurer.get(),
                Customizer.withDefaults())  // (3)
            .authorizeHttpRequests(authorize -> authorize   // (4)
                // エラーコントローラエンドポイントは認証不要
                .requestMatchers("/error").permitAll()
                // H2用のエンドポイントは認証不要
                .requestMatchers("/h2-console/**").permitAll()
                .requestMatchers("/h2-console").permitAll()
                // Spring Actuatorのエンドポイントは認証不要
                .requestMatchers(EndpointRequest.to(HealthEndpoint.class)).permitAll()
                // ロールに応じたリクエストの許可
                .requestMatchers("/med1").hasRole("MED1")   // (5)
                .requestMatchers("/med2").hasRole("MED2")
                .requestMatchers("/med3").hasRole("MED3")
                // その他のリクエストは認証が必要
                .anyRequest().authenticated()
            )
            .headers(headers -> headers
                // デバッグ用：H2用のフレームを表示するために必要
                .frameOptions(FrameOptionsConfig::disable)
            );
        return http.build();    // (6)
    }
}
```

1)  アプリケーションのConfigクラスで、SecurityFilterChainのBean定義を行うメソッドを定義する。

2)  CSRF対策の無効化やエラー応答の設定など、タブレット認証・認可に必要な設定を行う。

3)  HttpSecurityのwithメソッドを用いて、タブレット認証の有効化設定を行う。

4)  各エンドポイントに対する認可設定を行う。\
    認可が必要なエンドポイントの設定は、Spring Securityに対して直接設定を行う。具体的な設定方法や設定例は、Spring Securityの公式ドキュメントを参照のこと。[Spring Security -Authorize HttpServletRequests](https://docs.spring.io/spring-security/reference/servlet/authorization/authorize-http-requests.html)

また、TERASOLUNA Server Frameworkからもドキュメントが提供されているため、必要に応じて*、*以下の開発ガイドラインを参照すると良い。

[9.3. 認可 — TERASOLUNA Server Framework for Java (5.x) Development Guideline 5.9.0.RELEASE documentation](https://terasolunaorg.github.io/guideline/current/ja/Security/Authorization.html#web)

5)  ロールの指定には、hasRole(ロール名)のメソッドを利用すること。hasRoleメソッドでは**UserDetailsのgetAuthoritiesで返却する全てのGrantedAuthorityに"ROLE_"のプレフィックスを付与しないと動作しない。**（hasRole("権限名")＝hasAuthority(ROLE_権限名)となる。）

6)  http.build()メソッドを呼び出して、SecurityFilterChainを返却する。

#### 医療機関等情報コンポーネントの実装

```
import java.io.Serial;
import java.util.Collection;
import jp.or.kkh.yysk.fw.web.auth.tablet.service.YyskTabletUserDetails;
import lombok.Builder;
import lombok.Getter;
import lombok.Setter;
import org.springframework.security.core.GrantedAuthority;

@Builder
public class MedicalInstitutionUserDetails implements YyskTabletUserDetails {   // (1)

    @Serial
    private static final long serialVersionUID = 5540518798329215191L;

    /**
     * ユーザ名（医療機関等コード）
     */
    private final String username;      // (2)

    /**
     * パスワード
     */
    private String password;            // (2)

    /**
     * 保持権限
     */
    private final Collection<? extends GrantedAuthority> authorities;   // (2)

    /**
     * オンライン資格確認等システムログインID
     */
    @Getter
    @Setter
    private String oqsLoginId;              // (3)

    /**
     * オンライン資格確認等システム端末固有ID
     */
    @Getter
    @Setter
    private String oqsUniqueDeviceId;       // (3)

    /**
     * 医療機関等コード
     */
    @Getter
    @Setter
    private String medicalInstitutionCode;  // (3)

    @Override
    public Collection<? extends GrantedAuthority> getAuthorities() {    // (4)
        return authorities;
    }

    @Override
    public String getPassword() {       // (5)
        // タブレット認証・認可では使用しないが、ID/PW認証などで利用する場合は設定する。
        return password;
    }

    @Override
    public String getUsername() {       // (6)
        // ユーザ名（医療機関等コード）を返却する。
        return username;
    }

    @Override
    public void eraseCredentials() {    // (7)
        // パスワードをクリアする。
        password = null;
    }
}
```

2)  UserDetails, CredentialsContainerを実装したクラスを作成する。

3)  業務処理に応じて、必要なフィールドを定義する。

4)  リクエスト項目のオンライン資格確認等システムログインID/オンライン資格確認等システム端末固有ID/医療機関コード等を保持するためのフィールドを定義する。\
    Lombokの@Getter/@Setterアノテーションを付与してgetter/setterメソッドを生成することで、ソフトウェアフレームワーク機能内で設定された値を取得できるようになる。

5)  権限のコレクションを返却するUserDetails#getAuthoritiesメソッドを実装する。

6)  パスワードを返却するUserDetails#getPasswordメソッドを実装する。本機能ではパスワードは利用しないが、他の認証方式と本クラスを共用する場合には定義が必要となる可能性があるため、確認すること。本機能として、パスワードは返却されても問題はない。

7)  医療機関等を識別し認証に用いるユーザ名（医療機関等コード）を返却するUserDetails#getUsernameメソッドを実装する。

8)  パスワードをクリアするCredentialsContainer#eraseCredentialsメソッドを実装する。

#### 医療機関等情報取得コンポーネントの実装

```
import java.util.Collection;
import jp.or.kkh.yysk.domain.model.MedInst;
import jp.or.kkh.yysk.domain.repository.MedInstRepository;
import jp.or.kkh.yysk.fw.web.auth.tablet.service.YyskTabletUserDetails;
import jp.or.kkh.yysk.fw.web.auth.tablet.service.YyskTabletUserDetailsService;
import lombok.RequiredArgsConstructor;
import org.jspecify.annotations.NonNull;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.AuthorityUtils;
import org.springframework.security.core.userdetails.UsernameNotFoundException;

@RequiredArgsConstructor
public class YyskTabletUserDetailsServiceImpl
        implements YyskTabletUserDetailsService {   // (1)

    /**
     * 医療機関等エンティティのリポジトリ
     */
    private final MedInstRepository medInstRepository;

    @NonNull
    @Override
    public YyskTabletUserDetails loadUserDetailsById(@NonNull String username)  // (2)
        throws UsernameNotFoundException {

        // 対応する医療機関等を取得する
        MedInst medInst = medInstRepository.findById(username);

        // 対応する医療機関等が見つからなかった場合、UsernameNotFoundExceptionをスローする。
        if (medInst == null) {
            throw new UsernameNotFoundException("message");     // (3)
        }

        // DB等から取得した権限リストを、Spring SecurityのGrantedAuthorityに変換する。
        Collection<GrantedAuthority> authorities = AuthorityUtils
            .createAuthorityList(medInst.getAuthorities());     // (4)

        // UserDetailsを実装した医療機関等情報を返却する。
        return MedicalInstitutionUserDetails.builder()          // (5)
            .medicalInstitutionCode(medInst.getMedInstCode())
            .password(medInst.getPassword())
            .authorities(authorities)
            .build();
    }
}
```

1)  YyskTabletUserDetailsServiceを実装したクラスを作成する。

2)  ユーザ名（医療機関等コード）から医療機関等情報を取得するYyskTabletUserDetailsService#loadUserDetailsByIdメソッドを実装する。

3)  対応する医療機関等が見つからなかった場合、UsernameNotFoundExceptionをスローする。

4)  DBなどから取得した権限リストを、AuthorityUtils#createAuthorityListメソッドを利用して、Spring SecurityのGrantedAuthorityに変換する。Authority（権限）であるため、この際には**"ROLE_"プレフィックスが必要**となる。

5)  YyskTabletUserDetailsを実装した医療機関等情報クラスを生成して、返却する。

#### タブレット認証・認可機能有効化フラグの設定

以下の値をAP実行環境の環境変数として設定し、タブレット認証・認可機能を有効化する。

```
YYSK_AUTH_TABLET_ENABLED=true
```

### 認証（ログイン）

本機能はWebAPI呼び出しのため、利用例としてはHTTP電文を示す。ここに示すような電文をクライアントで生成し、WebAPIを呼び出すこと。

なお、X-Amzn-Mtls-Clientcert-SubjectはALBで設定される項目のため、クライアントはクライアント証明書を設定すること。

■リクエスト電文

```
POST /vaccination/api/v1/login-tab HTTP/1.1
Host: localhost:8080
User-Agent: curl/8.10.1
Accept: */*
Content-Type: application/json
Authorization: Bearer YWJjZGVmZ2hpamtsbW5vcHFyc3R1dnd4eXoxMjM0NTY
X-Amzn-Mtls-Clientcert-Subject: emailAddress=med1@example.com
Content-Length: 102

{"oqsLoginId":"user0001","oqsUniqueDeviceId":"device0000001","medicalInstitutionCode":"8888888888"}
```

■レスポンス電文

```
HTTP/1.1 200
X-Content-Type-Options: nosniff
X-XSS-Protection: 0
Cache-Control: no-cache, no-store, max-age=0, must-revalidate
Pragma: no-cache
Expires: 0
Content-Type: application/json
Transfer-Encoding: chunked
Date: Fri, 05 Sep 2025 07:14:10 GMT

{"accessToken":"80ALmGkA0mdYA59FG60MkMCw6vjkapheB52AV9wrb_E","refreshToken":"ufPM-kUQ3lG6dP3abe0clhZZmSHE374TzFDvTSuDWoM","dateTimeOfIssuance":"2025-09-05 16:14:10"}
```

### 認可

本機能はWebAPI呼び出しのため、利用例としてはHTTP電文を示す。ここに示すような電文をクライアントで生成し、WebAPIを呼び出すこと。

なお、X-Amzn-Mtls-Clientcert-SubjectはALBで設定される項目のため、クライアントはクライアント証明書を設定すること。

■リクエスト電文

```
GET /med1 HTTP/1.1
Host: localhost:8080
User-Agent: curl/8.10.1
Accept: */*
Authorization: Bearer 80ALmGkA0mdYA59FG60MkMCw6vjkapheB52AV9wrb_E
X-Amzn-Mtls-Clientcert-Subject: emailAddress=med1@example.com
```

■レスポンス電文

```
HTTP/1.1 200
X-Content-Type-Options: nosniff
X-XSS-Protection: 0
Cache-Control: no-cache, no-store, max-age=0, must-revalidate
Pragma: no-cache
Expires: 0
Content-Type: application/json
Transfer-Encoding: chunked
Date: Fri, 05 Sep 2025 07:14:57 GMT
```

### トークン再発行

本機能はWebAPI呼び出しのため、利用例としてはHTTP電文を示す。ここに示すような電文をクライアントで生成し、WebAPIを呼び出すこと。

■リクエスト電文

```
POST /vaccination/api/v1/refresh-tab HTTP/1.1
Host: localhost:8080
User-Agent: curl/8.10.1
Accept: */*
Authorization: Bearer ufPM-kUQ3lG6dP3abe0clhZZmSHE374TzFDvTSuDWoM
X-Amzn-Mtls-Clientcert-Subject: emailAddress=med1@example.com
```

■レスポンス電文

```
HTTP/1.1 200
X-Content-Type-Options: nosniff
X-XSS-Protection: 0
Cache-Control: no-cache, no-store, max-age=0, must-revalidate
Pragma: no-cache
Expires: 0
Content-Type: application/json
Transfer-Encoding: chunked
Date: Fri, 05 Sep 2025 07:15:40 GMT

{"accessToken":"J2OELs1bL71HLkfPPFGWxEFtvNwtL-OoS3UKfdFeLAY","refreshToken":"MbH1P-_hklA1jrfN_GU_1cMxl0xJovsdlOs_uplZU2s","dateTimeOfIssuance":"2025-09-05 16:15:40"}
```

### 認証情報取得

```
import jp.or.kkh.yysk.fw.common.exception.SystemException;
import jp.or.kkh.yysk.fw.web.auth.common.YyskAuthenticationHolder;
import jp.or.kkh.yysk.fw.web.auth.tablet.service.YyskTabletUserDetails;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequiredArgsConstructor
public class SampleRestController {

    @GetMapping("/")
    public SampleResponse hello() {
        UserDetails userDetails = YyskAuthenticationHolder.getUserDetails();    // (1)
        if (!(userDetails instanceof YyskTabletUserDetails user)) {             // (2)
            throw new SystemException("");
        }

        SampleResponse response = new SampleResponse();
        response.setMessage("Hello " + user.getUsername());                     // (3)
        response.setUserDetails(user);

        return response;
    }
}
```

1)  YyskAuthenticationHolder#getUserDetailsメソッドを利用して、UserDetailsオブジェクトを取得する。

2)  UserDetailsを期待する具体的な型に変換する。この例では、YyskTabletUserDetailsのみを期待しており、そうでない場合はシステム例外をスローする処理としている。

3)  変換したYyskTabletUserDetailsから、必要な情報を取得する。

## その他

### システム基盤とのインタフェース

#### 認証機能有効化設定

予予オンラインAPは、複数のアクターに対して個別にコンテナを起動してサービス提供を行うが、アクターごとに認証方式が異なるため、予予オンラインAPであってもコンテナごとに認証機能の有効/無効を切り替えられるようにする必要がある。

そのため、タブレット認証・認可機能は、環境変数（アプリケーションプロパティ）で、認証機能の有効/無効の切り替えができるよう機能を提供する。これにより、同一AP資材（JAR、コンテナイメージ）を利用していても、環境変数によってタブレット認証・認可機能の有効/無効の切り替えが可能になる。

環境変数によってタブレット認証・認可機能の有効/無効を切り替えるには、以下の通り設定する。この環境変数を設定した状態でアプリケーションを起動すれば、タブレット認証・認可機能は有効となる。

| キー                     | 値   |
| --- | --- |
| YYSK_AUTH_TABLET_ENABLED | true |

#### TLS相互認証設定

本機能では、ロードバランサ（Application Load Balancer）が設定したHTTPヘッダ（X-Amzn-Mtls-Clientcert-Subject）から、クライアント証明書のメールアドレス（emailAddress）を取得し、認証処理を行うため、ALBでのTLSによる相互認証の設定が必要となる。

ALBで相互TLS検証モードを使用することで、HTTPヘッダ（X-Amzn-Mtls-Clientcert-Subject）にサブジェクトの識別名(DN)が設定されるため、事前に設定すること。

また、クライアント証明書の検証についてもALBにて実施されるため、APではALBのチェック結果をもとに認証処理を行うものとする。

ALBでのTLSによる相互認証の設定方法については、以下を参考にされたい。

- [Application Load BalancerでのTLSによる相互認証](https://docs.aws.amazon.com/ja_jp/elasticloadbalancing/latest/application/mutual-authentication.html)

### 利用するDBテーブル

ソフトウェアフレームワーク機能から直接利用するテーブルは以下の通り。

業務APで実装する医療機関等情報取得機能では、医療機関マスタテーブルにアクセスする。

利用するテーブルの一覧を以下に示す。

| テーブル名（論理） | テーブル名（物理） | 説明 |
| --- | --- | --- |
| タブレット認証APIキーマスタテーブル | m_tablet_api_key | タブレット認証で利用するAPIキーを管理するマスタテーブル。 |
| タブレット認証トークンテーブル | t_tablet_token | タブレット認証で利用するトークン情報を管理するテーブル。 |

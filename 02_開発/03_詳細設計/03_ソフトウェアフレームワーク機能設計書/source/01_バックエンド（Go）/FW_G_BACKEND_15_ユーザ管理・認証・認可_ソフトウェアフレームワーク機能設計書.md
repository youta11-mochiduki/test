# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_15：ユーザ管理/認証/認可）

## 機能概要

### 概要

Amazon Cognitoによるユーザ認証およびアカウント管理を行う機能を提供する。本機能は、フロントエンドからの認証・アカウント管理の要求を、Amazon Cognito（ユーザプール）へ中継（プロキシ）する。

本機能は、Cognitoの操作をAWS SDK for Go v2の`cognitoidentityprovider`で行う。フロントエンドには、Cognitoの操作を同じ形で中継する。

ユーザ管理の対象は、システム内のユーザテーブルではなく、Cognitoのユーザプールとする。ユーザテーブルには全職員の情報が入っており、システムを利用するユーザと一致しないためである。

ユーザテーブルとCognitoのユーザの対応づけ（作成の条件、ユーザ名の決め方、無効化の反映など）は、業務実装で行う。本機能は関与しない。

本機能の責任範囲は次のとおりである。

- 認証：クライアントからの認証要求を本機能経由でCognitoへ中継して認証を行う。
- アカウント管理：ユーザ自身による操作（ユーザ登録、パスワードの変更、ユーザ属性の更新など）の要求を、本機能経由でCognitoへ中継する。
- 認証の検証：API GatewayのCognitoユーザプールオーソライザー（Cognito User Pool Authorizer）で、トークンを検証する。
- 認可：本機能は認可を行わない。APIへのアクセス認可と業務データに対するアクセス権限制御は、業務側（ビジネスロジック）で行う。

### 前提条件

前提条件を以下に示す。

- Cognitoのユーザプール、アプリクライアントは、基盤グループにより構築されていること。
- API Gatewayに、Cognitoユーザプールオーソライザーが設定されていること（設定は基盤グループと連携して行う。「[システム基盤とのインタフェース](#システム基盤とのインタフェース)」を参照）。
- Lambdaの実行ロールに、Cognitoへの権限を付与する必要はない。利用者向けの操作は、アクセストークンまたはアプリクライアントIDで認可されるため、IAMの権限を必要としない。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

#### CognitoProxyの生成

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| CognitoProxyの生成 | NewCognitoProxy(apconfig.Config, logging.Logger) (CognitoProxy, error) | CognitoProxyを生成する。詳細は「[NewCognitoProxy](#newcognitoproxy)」を参照。 |

#### Cognitoの操作の中継

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| ユーザ登録 | CognitoProxy.SignUp、ConfirmSignUp、ResendConfirmationCode | ユーザ自身によるユーザ登録と、登録の確認をCognitoへ中継する。詳細は「[Cognitoの操作の中継（CognitoProxy）](#cognitoの操作の中継cognitoproxy)」を参照。 |
| 認証 | CognitoProxy.InitiateAuth、RespondToAuthChallenge | 認証と、認証チャレンジへの応答をCognitoへ中継する。詳細は「[Cognitoの操作の中継（CognitoProxy）](#cognitoの操作の中継cognitoproxy)」を参照。 |
| パスワード | CognitoProxy.ChangePassword、ForgotPassword、ConfirmForgotPassword | パスワードの変更と再設定をCognitoへ中継する。詳細は「[Cognitoの操作の中継（CognitoProxy）](#cognitoの操作の中継cognitoproxy)」を参照。 |
| ユーザ属性 | CognitoProxy.GetUser、UpdateUserAttributes、DeleteUserAttributes、GetUserAttributeVerificationCode、VerifyUserAttribute、DeleteUser | ユーザ属性の取得・更新・削除・検証と、ユーザの削除をCognitoへ中継する。詳細は「[Cognitoの操作の中継（CognitoProxy）](#cognitoの操作の中継cognitoproxy)」を参照。 |
| MFA・ソフトウェアトークン | CognitoProxy.SetUserMFAPreference、SetUserSettings、AssociateSoftwareToken、VerifySoftwareToken | MFAとソフトウェアトークンの設定をCognitoへ中継する。詳細は「[Cognitoの操作の中継（CognitoProxy）](#cognitoの操作の中継cognitoproxy)」を参照。 |
| デバイス | CognitoProxy.ConfirmDevice、GetDevice、ListDevices、UpdateDeviceStatus、ForgetDevice | デバイスの操作をCognitoへ中継する。詳細は「[Cognitoの操作の中継（CognitoProxy）](#cognitoの操作の中継cognitoproxy)」を参照。 |
| サインアウト・トークン | CognitoProxy.GlobalSignOut、RevokeToken | サインアウトとトークンの取り消しをCognitoへ中継する。詳細は「[Cognitoの操作の中継（CognitoProxy）](#cognitoの操作の中継cognitoproxy)」を参照。 |

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/aws/aws-sdk-go-v2/service/cognitoidentityprovider | Cognitoのユーザプールに対する操作を行う。 |
| 2 | github.com/aws/aws-sdk-go-v2/config | AWS SDKの設定（リージョン、認証情報）を読み込む。 |
| 3 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### コンポーネント構成

#### コンポーネント図

コンポーネントの相関図を以下に示す。

```mermaid
flowchart TB
    FE["フロントエンド"]:::struct

    subgraph AWS["AWS"]
        APIGW["API Gateway<br>（Cognitoユーザプールオーソライザー）"]:::struct
        LWA["AWS Lambda Web Adapter"]:::struct
        COG[("Amazon Cognito<br>ユーザプール")]:::struct
    end

    subgraph BL["ビジネスロジック"]
        Ctrl["Controller"]:::struct
        Svc["Service（認可、ユーザテーブルとの対応づけ）"]:::struct
    end

    subgraph FW["ソフトウェアフレームワーク機能"]
        Proxy("CognitoProxy"):::iface
        Impl["cognitoProxyImpl"]:::struct
        Log("Logger"):::iface
    end

    subgraph OSS["OSS"]
        direction TB
        SDK["aws-sdk-go-v2<br>cognitoidentityprovider"]:::struct
        CFG["aws-sdk-go-v2<br>config"]:::struct
        ERR["github.com/cockroachdb/errors"]:::struct

        %% 見えない線で縦に並べる
        SDK ~~~ CFG ~~~ ERR
    end

    subgraph LEG["凡例"]
        direction TB
        LegIf("インタフェース"):::iface
        LegSt["構造体"]:::struct

        %% 見えない線で縦に並べる
        LegIf ~~~ LegSt
    end

    FE --> APIGW --> LWA --> Ctrl --> Svc --> Proxy
    Proxy --- Impl --> SDK --> COG
    Impl --- Log
    Impl --- CFG
    Impl --- ERR

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style FW fill:#cce5ff,stroke:#000000
```

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | CognitoProxy | Cognitoの操作を中継するインタフェース。 |
| 3 | cognitoProxyImpl | CognitoProxyを実装する構造体。AWS SDKのクライアントを保持する。 |
| 4 | Logger | ロギングのインタフェース。パスワードやトークンは出力しない。 |
| 5 | github.com/aws/aws-sdk-go-v2/service/cognitoidentityprovider | Cognitoの操作を行う。 |
| 6 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 7 | github.com/aws/aws-sdk-go-v2/config | AWS SDKの設定（リージョン、認証情報）を読み込む。 |

### 実現方式

本機能の実現方式を以下に示す。

#### 認証の流れ

1. フロントエンドは、認証の要求（ユーザ名、パスワード）をAPIに送る。認証用のAPIは、オーソライザーの対象外とする。
2. Lambdaは、CognitoProxyの認証（InitiateAuth）を呼び出し、結果（トークン、またはチャレンジ情報）をそのままフロントエンドに返す。
3. フロントエンドは、以降のAPIリクエストに、アクセストークン（またはIDトークン）を付与する。

認証チャレンジ（初回パスワード変更、MFAなど）が返された場合、フロントエンドは、チャレンジへの応答を本機能のAPIに送る。本機能はプロキシとして、フロントエンドから受け取った応答（Sessionを含む）を使ってRespondToAuthChallengeを呼び出し、結果をそのままフロントエンドに返す。チャレンジの種類に応じた入力（新しいパスワード、MFAコードなど）は、フロントエンドから受け取り、そのままCognitoへ渡す。

トークンは本機能では保存しない。フロントエンドが保持する。

#### 認証の検証

- トークンの検証は、API GatewayのCognitoユーザープールオーサライザーで行う。
- 検証に成功したリクエストは、検証したトークンの**すべてのクレーム**が、オーサライザーのコンテキスト（`requestContext.authorizer.claims`）に含まれる。このコンテキストは、`x-amzn-request-context` ヘッダとしてLambdaに渡される（[FW_G_BACKEND_01 オンラインAP実行制御（API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（API Gateway）_ソフトウェアフレームワーク機能設計書.md)を参照）。
- 本機能は、クレームを保持・受け渡ししない。ビジネスロジックは、Authorizationヘッダのトークンから、[FW_G_BACKEND_23 JWTユーティリティ](./FW_G_BACKEND_23_JWTユーティリティ_ソフトウェアフレームワーク機能設計書.md)の`GetClaimsFromHeaderUnverified`でクレームを取得し、必要なクレーム（subなど）を選んで使用する。
- クレームの内容は、オーサライザーで検証するトークンの種類によって異なる。
  - IDトークン：ユーザ属性（メールアドレス、カスタム属性など）、`cognito:groups` などを含む。
  - アクセストークン：スコープ、クライアントIDなどを含む。ユーザ属性は含まない。
- ビジネスロジックは、クレームのsub（Cognitoのユーザを一意に示すID）を、ユーザテーブルとの対応づけに使用する。

#### 認可

- 認可の判定（どのユーザがどの処理を行えるか）は、ビジネスロジックで行う。
- 本機能は認可の判定を提供しない。

#### エラーの扱い

- Cognitoから返されたエラー（AWS SDKのエラー）は、そのままビジネスロジックに返す。本機能では変換しない。
- ビジネスロジックは、必要に応じてエラーの種類を判定し、業務エラーに変換する（【[FW_G_BACKEND_06 集約例外ハンドリング](./FW_G_BACKEND_06_集約例外ハンドリング_ソフトウェアフレームワーク機能設計書.md)】を参照）。

#### ログ

- パスワード、アクセストークン、IDトークン、リフレッシュトークン、シークレットハッシュ（SECRET_HASH）は、ログに出力しない。
- ログ出力の方式は、【[FW_G_BACKEND_09 ロギング](./FW_G_BACKEND_09_ロギング_ソフトウェアフレームワーク機能設計書.md)】に従う。

## 機能詳細

### API仕様

ユーザ管理/認証/認可のAPI仕様を以下に示す。

#### NewCognitoProxy

CognitoProxyを生成する。生成したCognitoProxyは、ApplicationContextから取得する（例：`ac.GetCognitoProxy()`）。

##### 事前条件

- ユーザプールの情報が、プロパティ（「[プロパティ／環境変数](#プロパティ環境変数)」を参照）に設定されていること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| 設定値 | apconfig.Config | 要 | リージョン等の設定値の取得に使用する。 |
| ロガー | logging.Logger | 要 | ログの出力に使用する。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| Cognitoの操作を中継するインタフェース | CognitoProxy | Cognitoの操作を中継するインタフェース。 |
| エラーオブジェクト | error | 生成に失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. apconfigから、ユーザプールが存在するリージョン（Y00_COGNITO_REGION）を取得する。
2. github.com/aws/aws-sdk-go-v2/configで、AWS SDKの設定（リージョン、認証情報）を読み込む。
3. 読み込んだ設定で`cognitoidentityprovider.Client`を生成し、保持したcognitoProxyImplをCognitoProxyとして返す。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | AWS SDKの設定の読み込みに失敗した | エラーオブジェクト |

#### Cognitoの操作の中継（CognitoProxy）

CognitoProxyは、AWS SDK for Go v2の`cognitoidentityprovider.Client`の操作を、同名のメソッドで中継する。引数と戻り値は、SDKの型をそのまま用いる。

中継する操作は、次のとおりである（AWS SDKの操作名。実装時に、SDKのバージョンと突き合わせる）。

| 分類 | 操作（AWS SDKの名称） |
| --- | --- |
| ユーザ登録 | SignUp、ConfirmSignUp、ResendConfirmationCode |
| 認証 | InitiateAuth、RespondToAuthChallenge |
| パスワード | ChangePassword、ForgotPassword、ConfirmForgotPassword |
| ユーザ属性 | GetUser、UpdateUserAttributes、DeleteUserAttributes、GetUserAttributeVerificationCode、VerifyUserAttribute、DeleteUser |
| MFA・ソフトウェアトークン | SetUserMFAPreference、SetUserSettings、AssociateSoftwareToken、VerifySoftwareToken |
| デバイス | ConfirmDevice、GetDevice、ListDevices、UpdateDeviceStatus、ForgetDevice |
| サインアウト・トークン | GlobalSignOut、RevokeToken |

※ユーザプールそのものの設定（CreateUserPool、UpdateUserPool、CreateUserPoolClientなど）は、基盤グループの管理対象とし、本機能の中継の対象外とする。

※認証チャレンジへの応答（RespondToAuthChallenge）は、本機能で中継する。

##### 事前条件

- NewCognitoProxyでCognitoProxyを生成していること。

##### 入力情報

各メソッド共通。＜操作名＞には、上表の操作名が入る。

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| コンテキスト | context.Context | 要 | リクエストのコンテキスト。 |
| 操作の入力 | \*cognitoidentityprovider.＜操作名＞Input | 要 | AWS SDKの入力型をそのまま渡す。 |

##### 出力情報

各メソッド共通。

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 操作の結果 | \*cognitoidentityprovider.＜操作名＞Output | AWS SDKの出力型をそのまま返す。 |
| エラーオブジェクト | error | Cognitoから返されたエラー。成功した場合はnil。 |

##### 処理ロジック

1. 引数の入力を、AWS SDKのクライアントの同名の操作にそのまま渡して呼び出す。
2. 操作の結果とエラーを、そのまま返す。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | Cognitoがエラーを返した | Cognitoから返されたエラー（AWS SDKのエラー）をそのまま返す。本機能では変換しない。 |

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。プロパティの取得方法は、【[FW_G_BACKEND_11 プロパティ管理](./FW_G_BACKEND_11_プロパティ管理_ソフトウェアフレームワーク機能設計書.md)】を参照すること。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| Y00_COGNITO_USER_POOL_ID（ユーザプールID） | 要 | Cognitoのユーザプールの識別子。 | - | 取得元：AppConfig |
| Y00_COGNITO_CLIENT_ID（アプリクライアントID） | 要 | Cognitoのアプリクライアントの識別子。 | - | 取得元：AppConfig |
| Y00_COGNITO_REGION（リージョン） | 要 | ユーザプールが存在するリージョン。 | - | 取得元：AppConfig |

※アプリクライアントは、シークレットを持たない（パブリッククライアント）。モバイルアプリではシークレットが漏えいするおそれがあるため、SECRET_HASHは使用しない。

## 利用例

本機能の利用例を以下に示す。

### 初期化処理

```golang
// 業務の初期化処理
func initBiz(ac component.ApplicationContext, r *gin.Engine) {
    // omitted

    // (1) ビジネスロジックを作成する
    authService := service.New(ac.GetLogger(), ac.GetApConfig(), ac.GetCognitoProxy())

    // omitted
}
```

- （1） ビジネスロジックの初期化時に、ApplicationContextから取得したCognitoProxyを渡す。ビジネスロジックは、受け取ったCognitoProxyをフィールド（`s.cognito`）に保持する。

### 認証（ログイン）

```golang
// ビジネスロジックのService（認証の要求を中継する）
func (s *authService) Login(ctx context.Context, username string, password string) (*cognitoidentityprovider.InitiateAuthOutput, error) {
    // (1) Cognitoへ認証を中継する
    out, err := s.cognito.InitiateAuth(ctx, &cognitoidentityprovider.InitiateAuthInput{
        AuthFlow: types.AuthFlowTypeUserPasswordAuth,
        ClientId: aws.String(s.clientID),
        AuthParameters: map[string]string{
            "USERNAME": username,
            "PASSWORD": password,
        },
    })
    if err != nil {
        // (2) エラーはそのままビジネスロジックで扱う
        return nil, err
    }
    return out, nil
}
```

- （1） CognitoProxyのInitiateAuthを呼び出す。AWS SDKの入力型をそのまま渡す。
- （2） エラーは、本機能では変換しない。ビジネスロジックで判定する。

### 認可（ビジネスロジック）

```golang
// コントローラ（クレームのsubを取得し、ビジネスロジックで認可する）
func (c *userController) Find(ctx *gin.Context) (any, error) {
    // (1) Authorizationヘッダのクレームを取得し、subを取り出す
    claims, err := jwt.GetClaimsFromHeaderUnverified(ctx.Request.Header)
    if err != nil {
        return nil, err
    }
    sub := claims["sub"]

    // (2) ユーザテーブルとの対応づけと認可はビジネスロジックで行う
    return c.service.Find(ctx, sub)
}
```

- （1） オーソライザーが検証したクレームから、subを取得する。
- （2） subとユーザテーブルとの対応づけ、および認可の判定は、ビジネスロジックで行う。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

- Cognitoのユーザプール、アプリクライアントの構築は、基盤グループが行う。
- API Gatewayのオーソライザーの設定（対象のルート、認証の要否）は、基盤グループと連携して行う。
- 環境ごとのユーザプールとアプリクライアントの識別子は、基盤グループが提供し、プロパティとして設定する。

### 利用するDBテーブル

### 関連する設計書

- 【[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)】
- 【[FW_G_BACKEND_06 集約例外ハンドリング](./FW_G_BACKEND_06_集約例外ハンドリング_ソフトウェアフレームワーク機能設計書.md)】
- 【[FW_G_BACKEND_09 ロギング](./FW_G_BACKEND_09_ロギング_ソフトウェアフレームワーク機能設計書.md)】
- 【[FW_G_BACKEND_11 プロパティ管理](./FW_G_BACKEND_11_プロパティ管理_ソフトウェアフレームワーク機能設計書.md)】

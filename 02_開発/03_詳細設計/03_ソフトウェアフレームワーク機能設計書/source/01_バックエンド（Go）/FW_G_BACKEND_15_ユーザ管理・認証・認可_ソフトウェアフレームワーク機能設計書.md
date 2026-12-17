# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_15：ユーザ管理/認証/認可）

## 機能概要

### 概要

フロントエンドからの認証・ユーザ管理の要求を、Amazon Cognito（ユーザプール）へ中継（プロキシ）する機能を提供する。

本機能は、Cognitoの操作をAWS SDK for Go v2の `cognitoidentityprovider` で行う。フロントエンドには、Cognitoの操作を同じ形で中継する。

ユーザ管理の対象は、システム内のユーザテーブルではなく、Cognitoのユーザプールとする。理由は、ユーザテーブルには全職員の情報が入っており、システムを利用するユーザと一致しないためである。

- Cognitoのユーザの作成などの管理者向けの操作は、本機能の対象外とし、Java版で行う。作成されたユーザが、システムのアカウントとなる。
- ユーザテーブルとCognitoのユーザの対応づけ（作成の条件、ユーザ名の決め方、無効化の反映など）は、業務実装で行う。本機能は関与しない。

本機能の責任範囲は次のとおりである。

- 認証：本機能経由でCognitoの認証を行う。
- 認証の検証：API GatewayのCognitoユーザープールオーサライザー（Cognito User Pool Authorizer）で、トークンを検証する。
- 認可：ビジネスロジックで行う。本機能は、認可の判定を行わない。

### 前提条件

前提条件を以下に示す。

- Cognitoのユーザプール、アプリクライアントは、基盤グループにより構築されていること。
- API Gatewayで、Cognitoユーザープールオーサライザーを設定できること（[FW_G_BACKEND_01 オンラインAP実行制御（API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（API Gateway）_ソフトウェアフレームワーク機能設計書.md)を参照）。
- Lambda の実行ロールに、Cognitoへの権限を付与する必要はない。利用者向けの操作は、アクセストークンまたはアプリクライアントIDで認可されるため、IAMの権限を必要としない。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ | 説明 |
| --- | --- | --- |
| 1 | github.com/aws/aws-sdk-go-v2/service/cognitoidentityprovider | Cognitoのユーザプールに対する操作を行う。 |
| 2 | github.com/aws/aws-sdk-go-v2/config | AWS SDKの設定（リージョン、認証情報）を読み込む。 |
| 3 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### コンポーネント

#### コンポーネント図

```mermaid
flowchart TB
    FE["フロントエンド"]:::struct

    subgraph AWS["AWS"]
        APIGW["API Gateway<br>（Cognitoユーザープールオーサライザー）"]:::struct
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
        Log["Logger"]:::struct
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
        LegIf("インターフェイス"):::iface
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

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | ユーザテーブルとCognitoの対応づけ、認可の判定を行う。 |
| 2 | CognitoProxy | Cognitoの操作を中継するインタフェース。 |
| 3 | cognitoProxyImpl | CognitoProxyを実装する構造体。AWS SDKのクライアントを保持する。 |
| 4 | Logger | ロギングのインタフェース。パスワードやトークンは出力しない。 |
| 5 | aws-sdk-go-v2 | Cognitoの操作を行う。 |
| 6 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 7 | github.com/aws/aws-sdk-go-v2/config | AWS SDKの設定（リージョン、認証情報）を読み込む。 |

## 機能実現方式

### 認証の流れ

1. フロントエンドは、認証の要求（ユーザ名、パスワード）をAPIに送る。認証用のAPIは、オーサライザーの対象外とする。
2. Lambdaは、CognitoProxyの認証（InitiateAuth）を呼び出し、結果（トークン、またはチャレンジ情報）をそのままフロントエンドに返す。
3. フロントエンドは、以降のAPIリクエストに、アクセストークン（またはIDトークン）を付与する。

- 認証チャレンジ（初回パスワード変更、MFAなど）が返された場合、フロントエンドは、チャレンジへの応答を本機能のAPIに送る。本機能はプロキシとして、フロントエンドから受け取った応答（Sessionを含む）を使い、RespondToAuthChallengeを呼び出し、結果をそのままフロントエンドに返す。チャレンジの種類に応じた入力（新しいパスワード、MFAコードなど）は、フロントエンドから受け取り、そのままCognitoへ渡す。
- トークンは、本機能では保存しない。フロントエンドが保持する。

### 認証の検証

- トークンの検証は、API GatewayのCognitoユーザープールオーサライザーで行う。
- 検証に成功したリクエストは、検証したトークンの**すべてのクレーム**が、オーサライザーのコンテキスト（`requestContext.authorizer.claims`）に含まれる。このコンテキストは、`x-amzn-request-context` ヘッダとしてLambdaに渡される（[FW_G_BACKEND_01 オンラインAP実行制御（API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（API Gateway）_ソフトウェアフレームワーク機能設計書.md)を参照）。
- 本機能は、クレームを保持・受け渡ししない。ビジネスロジックは、Authorizationヘッダのトークンから、[FW_G_BACKEND_23 JWTユーティリティ](./FW_G_BACKEND_23_JWTユーティリティ_ソフトウェアフレームワーク機能設計書.md)の`GetClaimsFromJwtUnverified`でクレームを取得し、必要なクレーム（subなど）を選んで使用する。
- クレームの内容は、オーサライザーで検証するトークンの種類によって異なる。
  - IDトークン：ユーザ属性（メールアドレス、カスタム属性など）、`cognito:groups` などを含む。
  - アクセストークン：スコープ、クライアントIDなどを含む。ユーザ属性は含まない。
  - 検証するトークンの種類は、オーサライザーの設定で決める（確認事項）。
- ビジネスロジックは、クレームのsub（Cognitoのユーザを一意に示すID）を、ユーザテーブルとの対応づけに使用する。

### 認可

- 認可の判定（どのユーザがどの処理を行えるか）は、ビジネスロジックで行う。
- 本機能は、認可の判定を提供しない。

### エラーの扱い

- Cognitoから返されたエラー（AWS SDKのエラー）は、そのままビジネスロジックに返す。本機能では変換しない。
- ビジネスロジックは、必要に応じてエラーの種類を判定し、業務エラーに変換する（[FW_G_BACKEND_06 集約例外ハンドリング](./FW_G_BACKEND_06_集約例外ハンドリング_ソフトウェアフレームワーク機能設計書.md)を参照）。

### ログ

- パスワード、アクセストークン、IDトークン、リフレッシュトークン、シークレットハッシュ（SECRET_HASH）は、ログに出力しない。
- ログ出力の方式は、[FW_G_BACKEND_09 ロギング](./FW_G_BACKEND_09_ロギング_ソフトウェアフレームワーク機能設計書.md)に従う。

## 機能詳細

### API仕様

CognitoProxyは、AWS SDK for Go v2 の `cognitoidentityprovider.Client` の操作を、同名のメソッドで中継する。引数と戻り値は、SDKの型をそのまま用いる。

中継する操作は、次のとおりである（AWS SDKの操作名。実装時に、SDKのバージョンと突き合わせる）。

| 分類 | 操作（AWS SDKの名称） |
| --- | --- |
| 認証 | InitiateAuth、RespondToAuthChallenge |
| パスワード | ChangePassword、ForgotPassword、ConfirmForgotPassword |
| ユーザ属性 | GetUser、UpdateUserAttributes、DeleteUserAttributes、GetUserAttributeVerificationCode、VerifyUserAttribute、DeleteUser |
| MFA・ソフトウェアトークン | SetUserMFAPreference、SetUserSettings、AssociateSoftwareToken、VerifySoftwareToken |
| デバイス | ConfirmDevice、GetDevice、ListDevices、UpdateDeviceStatus、ForgetDevice |
| サインアウト・トークン | GlobalSignOut、RevokeToken |

※ユーザプールそのものの設定（CreateUserPool、UpdateUserPool、CreateUserPoolClient など）は、基盤グループの管理対象とし、本機能の中継の対象外とする。対象に含めるかは、実装前に確認する。

※認証チャレンジへの応答（RespondToAuthChallenge）は、本機能で中継する。

### プロパティ

本機能で使用するプロパティを以下に示す。プロパティの取得方法は、[FW_G_BACKEND_11 プロパティ管理](./FW_G_BACKEND_11_プロパティ管理_ソフトウェアフレームワーク機能設計書.md)を参照すること。

| No | キー（論理名） | キー（物理名） | 必須 | 概要 | デフォルト値 |
| --- | --- | --- | --- | --- | --- |
| 1 | ユーザプールID | Y00_COGNITO_USER_POOL_ID | 必須 | Cognitoのユーザプールの識別子。 | - |
| 2 | アプリクライアントID | Y00_COGNITO_CLIENT_ID | 必須 | Cognitoのアプリクライアントの識別子。 | - |
| 3 | リージョン | Y00_COGNITO_REGION | 必須 | ユーザプールが存在するリージョン。 | - |

※アプリクライアントは、シークレットを持たない（パブリッククライアント）。モバイルアプリでは、シークレットが漏えいするおそれがあるため、SECRET_HASHは使用しない。

### 使用例

#### 認証（ログイン）

```golang
// ビジネスロジックのService（認証の要求を中継する）
func (s *authService) Login(ctx context.Context, username string, password string) (*cognitoidentityprovider.InitiateAuthOutput, error) {
    // (1) Cognitoへ認証を中継する
    out, err := s.cognito.InitiateAuth(ctx, &cognitoidentityprovider.InitiateAuthInput{
        AuthFlow:   types.AuthFlowTypeUserPasswordAuth,
        ClientId:   aws.String(s.clientID),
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
- （2） エラーは、本機能で変換しない。ビジネスロジックで判定する。

#### 認可（ビジネスロジック）

```golang
// ビジネスロジックのController（クレームのsubを取得し、ビジネスロジックで認可する）
func (c *userController) Find(ctx *gin.Context) (any, error) {
    // (1) Authorizationヘッダのクレームを取得し、subを取り出す
    claims, err := jwt.GetClaimsFromJwtUnverified(ctx.Request.Header)
    if err != nil {
        return nil, err
    }
    sub := claims["sub"]

    // (2) ユーザテーブルの対応づけと認可はビジネスロジックで行う
    return c.service.Find(ctx, sub)
}
```

- （1） オーサライザーが検証したクレームから、subを取得する。
- （2） sub と ユーザテーブルの対応づけ、認可の判定はビジネスロジックで行う。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

- Cognitoのユーザプール、アプリクライアントの構築は、基盤グループが行う。
- API Gatewayのオーサライザーの設定（対象のルート、認証の要否）は、基盤グループと連携して行う。
- 環境ごとのユーザプールとアプリクライアントの識別子は、基盤グループが提供し、プロパティとして設定する。

### 利用するDBテーブル

なし。（ユーザテーブルの扱いは、業務実装で行う。）

### 関連する設計書

- [FW_G_BACKEND_01 オンラインAP実行制御（API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（API Gateway）_ソフトウェアフレームワーク機能設計書.md)
- [FW_G_BACKEND_06 集約例外ハンドリング](./FW_G_BACKEND_06_集約例外ハンドリング_ソフトウェアフレームワーク機能設計書.md)
- [FW_G_BACKEND_09 ロギング](./FW_G_BACKEND_09_ロギング_ソフトウェアフレームワーク機能設計書.md)
- [FW_G_BACKEND_11 プロパティ管理](./FW_G_BACKEND_11_プロパティ管理_ソフトウェアフレームワーク機能設計書.md)

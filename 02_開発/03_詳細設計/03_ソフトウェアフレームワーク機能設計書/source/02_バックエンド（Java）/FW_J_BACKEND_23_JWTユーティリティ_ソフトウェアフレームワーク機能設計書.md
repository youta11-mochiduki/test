# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_23：JWTユーティリティ）

## 機能概要

### 概要

セッションに保持された認証情報から、検証済みのIDトークン（JWT）に含まれる、指定されたクレーム情報を取得し、業務処理から参照できる共通機能を提供する。

JWTの署名・有効期限・issuer等の検証は本機能では行わない。「FW_J_BACKEND_15 ユーザ管理／認証／認可」で、ログイン時に検証され、セッションに保持されたIDトークンのみを対象とする。

### 前提条件

- 対象とするJWTは、FW_J_BACKEND_15 でログイン時に検証し、セッションに保持したIDトークンとする。アクセストークン・リフレッシュトークンは、セッションに保持しないため、対象外とする。
- 本機能は、現在処理中のリクエストの、セッションから復元された認証情報を参照する。セッションがない、または失効している場合（未認証）は、クレームを返却しない。
- 本機能はクレームの取得のみを行う。クレームの変更・追加・再署名は行わない。
- 本機能は認可判定（ロール・権限の判定）を行わない。権限の判定は、業務APが、DBの権限・対象データの属性に基づいて行う（FW_J_BACKEND_15 に従う）。
- ユーザ識別子（`sub`）、ユーザ名（`cognito:username`）、メールアドレスなどの標準的な項目は、FW_J_BACKEND_15 の `KenpoAppAuthenticationHolder.getAuthContext()` を優先して使用する。本機能は、認証・認可コンテキストに含まれない業務固有のクレーム（例：`custom:`属性）を取得する場合に使用する。
- IDトークンのクレームは、ログイン時点の内容である。セッションが有効な間は、Cognito側でユーザの属性が変更されても、更新されない。更新されたユーザ属性を利用する場合は再ログインが必要となる。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 文字列クレームの取得 | JwtClaimUtils.getClaimAsString(String claimName)メソッド | 指定したクレームの値を文字列として返却する。 |
| 文字列配列クレームの取得 | JwtClaimUtils.getClaimAsStringList(String claimName)メソッド | 指定したクレームの値を文字列のリストとして返却する（例：`aud`）。 |
| 日時クレームの取得 | JwtClaimUtils.getClaimAsInstant(String claimName)メソッド | 日時のクレームをInstantとして返却する（例：`auth_time`、`exp`）。 |
| 全クレームの取得 | JwtClaimUtils.getAllClaims()メソッド | 検証済みクレームの全件を、変更不可のMapとして返却する。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| spring-boot-starter-security-oauth2-client | Spring Framework、Spring Bootを利用したアプリケーションで、OAuth 2.0／OIDCのクライアント（RP）機能を使用するためのフレームワークおよびライブラリ。認証情報`OAuth2AuthenticationToken`、OIDCのユーザ情報`OidcUser`、および検証済みのIDトークンを表す`OidcIdToken`を提供する。FW_J_BACKEND_15 で利用する。 |
| spring-boot-starter-security | Spring Framework、Spring Bootを利用したアプリケーションで認証・認可機能を実現するためのフレームワークおよびライブラリ。現在の認証情報を保持する`SecurityContextHolder`を提供する。 |

### コンポーネント構成

本機能を構成するコンポーネントの構成図と一覧を以下に示す。

- コンポーネント図

    ```mermaid
    flowchart LR
        classDef lib fill:#d9d9d9,stroke:#000000
        classDef impl fill:#ffc000,stroke:#000000
        classDef biz fill:#a9d18e,stroke:#000000

        subgraph MAIN[" "]
            direction LR
            Svc("（業務コンポーネント）"):::biz

            subgraph FW["FW_J_BACKEND_23"]
                Utils["JwtClaimUtils"]:::impl
            end

            subgraph FW15["FW_J_BACKEND_15"]
                OidcUser["KenpoAppCognitoOidcUser"]:::impl
                Session["セッション（共有データストア）"]:::impl
            end

                Ctx["SecurityContextHolder"]:::lib
                AuthToken["OAuth2AuthenticationToken"]:::lib
                OidcUserIf["OidcUser"]:::lib
                IdToken["OidcIdToken"]:::lib

            Svc --> Utils
            Utils --> Ctx
            Ctx -->|"現在の認証情報"| AuthToken
            Session -.->|"復元"| Ctx
            AuthToken --> OidcUserIf
            OidcUser -.->|"実装"| OidcUserIf
            OidcUserIf --> IdToken
            Utils -->|"クレームを取得"| IdToken
        end

        subgraph LEGEND["凡例"]
            direction LR
            L1["ソフトウェアフレームワーク（ライブラリ利用）"]:::lib
            L2["ソフトウェアフレームワーク（実装）"]:::impl
            L3["業務コンポーネント（実装）"]:::biz
        end

        MAIN ~~~ LEGEND
        classDef invisible fill:transparent,stroke:transparent,color:transparent;
        class MAIN invisible
    ```

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.common | JwtClaimUtils | セッションに保持された、検証済みIDトークンのクレームを取得する静的ユーティリティクラス。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.cognito.service | KenpoAppCognitoOidcUser | FW_J_BACKEND_15 のOIDCのユーザ情報。`OidcUser`を継承し、検証済みのIDトークンを保持する。 |
| org.springframework.security.core.context | SecurityContextHolder | 現在の認証情報を保持するSpring Securityの標準クラス。リクエストの開始時に、セッションから復元される。 |
| org.springframework.security.oauth2.client.authentication | OAuth2AuthenticationToken | OIDCのログインによる認証情報を表すSpring Securityの標準クラス。`OidcUser`をプリンシパルとして保持する。 |
| org.springframework.security.oauth2.core.oidc.user | OidcUser | OIDCのユーザ情報を表すSpring Securityの標準インタフェース。IDトークンを保持する。 |
| org.springframework.security.oauth2.core.oidc | OidcIdToken | 検証済みのIDトークンを表すSpring Securityの標準クラス。クレームを保持する。 |

### 実現方式

#### クレームの取得

`JwtClaimUtils`は、`SecurityContextHolder`から現在の認証情報を取得し、`OAuth2AuthenticationToken`のプリンシパルが`OidcUser`の場合に、保持している`OidcIdToken`のクレームを参照する。認証情報が取得できない場合、または`OAuth2AuthenticationToken`でない場合は未認証として扱い、各メソッドは`null`または空の値を返却する。

認証情報は、FW_J_BACKEND_15 により、リクエストの開始時に、セッションから復元される。本機能は、セッションへ直接アクセスしない。

#### 値の変換

クレームの値は、次の規則で変換して返却する。

| 取得メソッド | 変換規則 |
| --- | --- |
| getClaimAsString | 値が`String`の場合はそのまま返却する。`String`以外の場合は`IllegalStateException`を送出する。 |
| getClaimAsStringList | 値が`List`（または`Collection`）で、要素がすべて`String`の場合は、変更不可のリストとして返却する。それ以外の場合は`IllegalStateException`を送出する。値がない場合は空のリストを返却する。 |
| getClaimAsInstant | 値が`Instant`の場合はそのまま返却する。数値（エポック秒）の場合は、`Instant.ofEpochSecond`で変換して返却する。それ以外の場合は`IllegalStateException`を送出する。 |
| getAllClaims | 値は変換せず、クレームの内容をそのまま変更不可のMapとして返却する。 |

#### 取扱い上の注意

- トークン本体（JWT文字列）は返却しない。`OidcIdToken#getTokenValue()`は使用しない。
- 返却する値は、署名検証を通過したクレームのみとする。リクエストパラメータやヘッダの値は使用しない。
- 返却する値は、ログイン時点の情報である。アカウントの最新の状態（有効／利用停止）が必要な判定は、FW_J_BACKEND_15 の `KenpoAppCognitoUserAdminService.getUser()` を使用する。権限は、DBから取得する。
- クレームには個人情報を含むおそれがあるため、`getAllClaims()`の結果をログに全件出力しない（FW_J_BACKEND_09 ロギングの方針に従う）。

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### JwtClaimUtils（JWTクレーム取得ユーティリティ）

セッションに保持された、検証済みIDトークンのクレームを取得する静的ユーティリティクラスである。インスタンス化は不要であり、コンストラクタはprivateとする。

##### JwtClaimUtils.getClaimAsString(String claimName)メソッド

指定したクレームの値を文字列として返却する。

###### 事前条件

なし。未認証の場合は`null`を返却する。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| クレーム名 | claimName | String | 要。`null`または空文字の場合は`IllegalArgumentException`を送出する。 |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| クレームの値 | - | String | 未認証、またはクレームが存在しない場合は`null`。 |

###### 処理ロジック

1. `claimName`が`null`または空文字の場合は、`IllegalArgumentException`を送出する。
2. `SecurityContextHolder`から現在の認証情報を取得する。`OAuth2AuthenticationToken`でない、またはプリンシパルが`OidcUser`でない場合は、`null`を返却する。
3. プリンシパルが保持する`OidcIdToken`のクレームから`claimName`の値を取得する。値が`null`の場合は、`null`を返却する。
4. 値が`String`の場合は、その値を返却する。`String`以外の場合は、`IllegalStateException`を送出する。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| IllegalArgumentException | `claimName`が`null`または空文字の場合。 | 呼び出し側の誤りとして扱う。 |
| IllegalStateException | 値が`String`以外の場合。 | クレームの型はトークン仕様と不整合のため、「FW_J_BACKEND_06 集約例外ハンドリング」に従う。 |

##### JwtClaimUtils.getClaimAsStringList(String claimName)メソッド

指定したクレームの値を文字列のリストとして返却する。JSON配列のクレーム（例：`aud`）の取得に使用する。

###### 事前条件

なし。未認証の場合は空のリストを返却する。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| クレーム名 | claimName | String | 要。`null`または空文字の場合は`IllegalArgumentException`を送出する。 |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| クレームの値のリスト | - | List&lt;String&gt; | 未認証、またはクレームが存在しない場合は空のリスト。変更不可。 |

###### 処理ロジック

1. `claimName`が`null`または空文字の場合は、`IllegalArgumentException`を送出する。
2. `SecurityContextHolder`から現在の認証情報を取得する。`OAuth2AuthenticationToken`でない、またはプリンシパルが`OidcUser`でない場合は、空のリストを返却する。
3. プリンシパルが保持する`OidcIdToken`のクレームから`claimName`の値を取得する。値が`null`の場合は、空のリストを返却する。
4. 値が、要素がすべて`String`である`Collection`の場合は、変更不可のリストとして返却する。それ以外の場合は、`IllegalStateException`を送出する。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| IllegalArgumentException | `claimName`が`null`または空文字の場合。 | 呼び出し側の誤りとして扱う。 |
| IllegalStateException | 値が文字列のリストでない場合。 | 「FW_J_BACKEND_06 集約例外ハンドリング」に従って扱う。 |

##### JwtClaimUtils.getClaimAsInstant(String claimName)メソッド

指定した日時のクレームを`Instant`で返却する。`auth_time`、`exp`、`iat`などの日時クレームの取得に使用する。

###### 事前条件

なし。未認証の場合は`null`を返却する。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| クレーム名 | claimName | String | 要。`null`または空文字の場合は`IllegalArgumentException`を送出する。 |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| クレームの値 | - | Instant | 未認証、またはクレームが存在しない場合は`null`。 |

###### 処理ロジック

1. `claimName`が`null`または空文字の場合は、`IllegalArgumentException`を送出する。
2. `SecurityContextHolder`から現在の認証情報を取得する。`OAuth2AuthenticationToken`でない、またはプリンシパルが`OidcUser`でない場合は、`null`を返却する。
3. プリンシパルが保持する`OidcIdToken`のクレームから`claimName`の値を取得する。値が`null`の場合は、`null`を返却する。
4. 値が`Instant`の場合は、その値を返却する。数値の場合は、`Instant.ofEpochSecond`で変換して返却する。それ以外の場合は、`IllegalStateException`を送出する。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| IllegalArgumentException | `claimName`が`null`または空文字の場合。 | 呼び出し側の誤りとして扱う。 |
| IllegalStateException | 値が`Instant`でも数値でもない場合。 | 「FW_J_BACKEND_06 集約例外ハンドリング」に従って扱う。 |

##### JwtClaimUtils.getAllClaims()メソッド

検証済みクレームの全件を、変更不可のMapとして返却する。

###### 事前条件

なし。未認証の場合は空のMapを返却する。

###### 入力情報

なし。

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| クレームの一覧 | - | Map&lt;String, Object&gt; | クレーム名をキーとする変更不可のMap。未認証の場合は空のMap。 |

###### 処理ロジック

1. `SecurityContextHolder`から現在の認証情報を取得する。`OAuth2AuthenticationToken`でない、またはプリンシパルが`OidcUser`でない場合は、空のMapを返却する。
2. プリンシパルが保持する`OidcIdToken`のクレームを、変更不可のMapとして返却する。値は変換しない。

###### 例外

なし。

### プロパティ／環境変数

なし。本機能固有のプロパティはない。認証に関する設定は、FW_J_BACKEND_15 のプロパティに従う。

## 利用例

### 業務固有のクレームの取得

業務処理で、認証・認可コンテキストに含まれない業務固有のクレームを取得する。前提として、CognitoのIDトークンに当該クレームが含まれている必要がある。以下のクレーム名は例示である。

```java
import java.time.Instant;
import java.util.List;
import jp.or.kyoukaikenpo.kenpoapp.fw.web.auth.common.JwtClaimUtils;

public class SampleService {

    public void execute() {
        // (1)
        String officeCode = JwtClaimUtils.getClaimAsString("custom:office_code");

        // (2)
        List<String> audience = JwtClaimUtils.getClaimAsStringList("aud");

        // (3)
        Instant authTime = JwtClaimUtils.getClaimAsInstant("auth_time");
    }
}
```

1. 業務固有のクレーム`custom:office_code`を文字列として取得する。クレームがない場合は`null`となる。
2. 配列のクレーム（この例では`aud`）を、文字列のリストとして取得する。クレームがない場合は空のリストとなる。
3. 認証時刻を`Instant`として取得する。

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

本機能は、DBテーブルを使用しない。認証情報は、FW_J_BACKEND_15 が、セッション（Aurora PostgreSQL）から復元する。

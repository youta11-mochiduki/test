# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_23：JWTユーティリティ）

## 機能概要

### 概要

[JWT](#jwt概要)（JSON Web Token）から特定の情報（クレーム）を取り出す機能を提供する。

### 前提条件

- 本機能でパースするJWTは事前に署名検証を実施済みであること（API GatewayのCognitoユーザプールオーソライザーで検証する。【[FW_G_BACKEND_15 ユーザ管理・認証・認可](./FW_G_BACKEND_15_ユーザ管理・認証・認可_ソフトウェアフレームワーク機能設計書.md)】を参照）。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| HTTPリクエストヘッダからのクレームの取得 | GetClaimsFromHeaderUnverified(headers http.Header) (jwt.MapClaims, error) | HTTPリクエストヘッダのAuthorizationヘッダからJWTを取得し、署名検証を行わずに全クレームを返す。詳細は「[GetClaimsFromHeaderUnverified](#getclaimsfromheaderunverified)」を参照。 |
| JWT文字列からのクレームの取得 | GetClaimsFromTokenUnverified(idToken string) (jwt.MapClaims, error) | JWT文字列（IDトークン・アクセストークンのどちらも可）から、署名検証を行わずに全クレームを返す。先頭のBearerは取り除く。詳細は「[GetClaimsFromTokenUnverified](#getclaimsfromtokenunverified)」を参照。 |
| 日時クレームの取得 | GetDateClaim(claims jwt.MapClaims, name string) (time.Time, error) | クレームの値を日時（time.Time）として返す。詳細は「[GetDateClaim](#getdateclaim)」を参照。 |

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 2 | github.com/golang-jwt/jwt/v5 | JWTを扱うライブラリ。JWTのパースに使用する。 |

### コンポーネント構成

#### コンポーネント図

コンポーネントの相関図を以下に示す。

```mermaid
flowchart TB
    subgraph BL["業務ロジック"]
        direction TB
        Biz["ビジネスロジック"]:::struct
    end

    subgraph FW["ソフトウェアフレームワーク機能"]
        direction TB
        subgraph JWT["jwt"]
            direction TB
            JwtPkg["jwt（パッケージ）"]:::struct
        end
    end

    subgraph OSS["OSS"]
        direction TB
        JwtLib["github.com/golang-jwt/jwt/v5"]:::struct
        CRErr["github.com/cockroachdb/errors"]:::struct
    end

    subgraph LEG["凡例"]
        direction TB
        LStruct["構造体"]:::struct
    end

    Biz --- JwtPkg
    JwtPkg --- JwtLib
    JwtPkg --- CRErr

    classDef struct fill:#ffffff,stroke:#000000
    style JWT fill:#cce5ff,stroke:#000000
    style FW fill:#ffffff,stroke:#000000
    style BL fill:#ffffff,stroke:#000000
    style OSS fill:#ffffff,stroke:#000000
    style LEG fill:#ffffff,stroke:#000000
```

jwt（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | jwt | JWTユーティリティのパッケージ。 |
| 3 | github.com/golang-jwt/jwt/v5 | JWTを扱うライブラリ。JWTのパースに使用する。 |
| 4 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### 実現方式

golang-jwt/jwt/v5を使用し、署名検証を行わずにJWTをパースしてクレームを取り出す。JWTの取得とパースの流れは「[GetClaimsFromTokenUnverified](#getclaimsfromtokenunverified)」の処理ロジックを参照。

#### 署名検証について

本機能は署名検証を行わない（ParseUnverifiedを使用する）。署名検証は「[前提条件](#前提条件)」のとおり事前に実施しておくこと。golang-jwt/jwt/v5のドキュメントにも、ParseUnverifiedは署名を検証しないため、署名検証を別途行う必要があると記載されている。

## 機能詳細

### API仕様

JWTユーティリティのAPI仕様を以下に示す。

#### GetClaimsFromHeaderUnverified

HTTPリクエストヘッダのAuthorizationヘッダからJWTを取得し、署名検証を行わずに全クレームを返す。

##### 事前条件

- AuthorizationヘッダのJWTは署名検証を実施済みであること（「[前提条件](#前提条件)」を参照）。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| headers | http.Header | 要 | HTTPリクエストヘッダ。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 全クレームのmap | jwt.MapClaims（map\[string\]any） | デコードされたペイロード。エラーの場合はnil。 |
| エラーオブジェクト | error | 「例外」を参照。正常の場合はnil。 |

##### 処理ロジック

1. 引数がnilの場合は「parameter is nil」エラーを返す。
2. Authorizationヘッダの値を取り出して「[GetClaimsFromTokenUnverified](#getclaimsfromtokenunverified)」を呼び出し、その結果を返す。

##### 例外

| No | エラー内容 | エラー時の処理 |
| --- | --- | --- |
| 1 | 引数がnilである。 | 「parameter is nil」エラーを返す。 |
| 2 | リクエストヘッダにAuthorizationヘッダがない、または値が空である。 | 「authorization header does not exist in header」エラーを返す。 |
| 3 | JWTの形式が不正でパースに失敗する。 | 「jwt parsing failed」エラーを返す。 |
| 4 | クレームをmapに変換できない。 | 「failed to cast claims」エラーを返す。 |

#### GetClaimsFromTokenUnverified

JWT文字列（IDトークン・アクセストークンのどちらも可）から、署名検証を行わずに全クレームを返す。

##### 事前条件

- 引数のJWTは署名検証を実施済みであること（「[前提条件](#前提条件)」を参照）。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| idToken | string | 要 | JWT文字列。Authorizationヘッダの値をそのまま渡してもよい（先頭の「Bearer」は取り除かれる）。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 全クレームのmap | jwt.MapClaims（map\[string\]any） | デコードされたペイロード。エラーの場合はnil。 |
| エラーオブジェクト | error | 「例外」を参照。正常の場合はnil。 |

##### 処理ロジック

1. 引数が空文字列の場合は「authorization header does not exist in header」エラーを返す。
2. 引数の先頭にある「Bearer」と前後の空白を取り除く。
3. 署名検証を行わずにパースする（ParseUnverified ※1）。パースに失敗した場合は原因のエラーを返さず、「jwt parsing failed」エラーだけを返す。
4. クレームをjwt.MapClaimsに変換して返す。変換できない場合は「failed to cast claims」エラーを返す。

※1： <https://pkg.go.dev/github.com/golang-jwt/jwt/v5>

##### 例外

| No | エラー内容 | エラー時の処理 |
| --- | --- | --- |
| 1 | 引数のJWT文字列が空である。 | 「authorization header does not exist in header」エラーを返す。 |
| 2 | JWTの形式が不正でパースに失敗する。 | 「jwt parsing failed」エラーを返す。 |
| 3 | クレームをmapに変換できない。 | 「failed to cast claims」エラーを返す。 |

#### GetDateClaim

クレームの値を日時（time.Time）として返す。日時クレーム（exp、iat、nbf 等）は、JWTの仕様（RFC 7519）により、1970-01-01 00:00:00 UTC からの秒数（NumericDate）で表される。

##### 事前条件

- claimsは、GetClaimsFromHeaderUnverified または GetClaimsFromTokenUnverified の戻り値であること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| claims | jwt.MapClaims | 要 | 全クレームのmap。 |
| name | string | 要 | 日時として取得するクレームの名前（例: exp）。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 日時 | time.Time | クレームの値を、UTCの日時として表したもの。エラーの場合はゼロ値。 |
| エラーオブジェクト | error | 「例外」を参照。正常の場合はnil。 |

##### 処理ロジック

1. claimsがnilの場合は「parameter is nil」エラーを返す。
2. claimsにnameのクレームが存在しない場合は「claim does not exist」エラーを返す。
3. クレームの値が数値（float64）でない場合は「claim is not a date」エラーを返す。
4. 値を秒として time.Unix で time.Time に変換し、UTCの日時として返す。

##### 例外

| No | エラー内容 | エラー時の処理 |
| --- | --- | --- |
| 1 | claimsがnilである。 | 「parameter is nil」エラーを返す。 |
| 2 | nameのクレームが存在しない。 | 「claim does not exist」エラーを返す。 |
| 3 | クレームの値が数値でない。 | 「claim is not a date」エラーを返す。 |

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。

なし。

## 利用例

本機能の利用例を以下に示す。

### クレームの取得

```golang
package service

// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/jwt"
)

// (2) ビジネスロジックの実行
func (s *sampleService) Execute() (string, error) {
    // クレームの取得
    claims, err := jwt.GetClaimsFromHeaderUnverified(header)
    if err != nil {
        // クレームの取得に失敗した場合の処理を記述する
    }
    // issクレームの取得
    iss, _ := claims["iss"].(string)
    // issクレームを返す
    return iss, nil
}
```

- （1） インポートするパッケージ。
- （2） ビジネスロジックの実行処理。

### 日時クレームの取得

```golang
// (1) 有効期限（exp）を日時として取得する
exp, err := jwt.GetDateClaim(claims, "exp")
if err != nil {
    // 日時の取得に失敗した場合の処理を記述する
}
```

- （1） claims の exp クレームを time.Time として取得する。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

### JWT概要

JWTは、JSON形式で表した認証情報等を、改ざんやなりすましを防ぎながら、サーバ・クライアント間で安全に送受信するための仕組みである。本機能が扱うJWTはアクセストークンやIDトークン等の認証情報として利用される。

JWTはヘッダ部、ペイロード部、署名部に分かれており、それぞれBase64URL方式で符号化された文字列が「.」区切りで連結されている。Base64URLのエンコード／デコード方式にはさまざまな方式があるが、本機能が使用するgolang-jwt/jwt/v5では、JWTの仕様（RFC 7515）が定めるパディングなしのBase64URL方式（RFC 4648 5章）を利用する。

JWTの各部に記載されている情報は以下のとおりである。

| 役割 | 内容 |
| --- | --- |
| ヘッダ | 署名アルゴリズムやトークンタイプ等のメタ情報が記載されている。 |
| ペイロード | 伝達する情報の本体である。個々の項目はクレームと呼ばれ、JWTの発行者である「iss」、有効期限である「exp」等の登録済みクレームのほか、業務で独自に定義する任意のクレームを含めることができる。 |
| 署名 | トークン作成者の本人証明に利用する。ヘッダとペイロードを符号化した文字列を組み合わせ、署名アルゴリズムと秘密鍵で計算した値が記載される。受信側では対になる公開鍵を使って検証を行うことで、改ざんやなりすましを防止する。 |

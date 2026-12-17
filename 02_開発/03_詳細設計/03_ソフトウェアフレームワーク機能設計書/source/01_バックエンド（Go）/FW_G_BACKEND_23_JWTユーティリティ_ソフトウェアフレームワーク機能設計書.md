# ソフトウェアフレームワーク機能設計書（FW_G_COMMON_18：JWT情報取得）

## 機能概要

### 概要

JWTから特定の情報（例えば医療機関コード）を取り出す機能を提供する。

### 前提条件

- 本機能でパースを行うJWTは、事前処理として署名検証を実施済みであること。（一例として、Lambda Authorizer内で実施する等。）

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 2 | github.com/golang-jwt/jwt/v4 | JSON Web Tokenの実装。 |

### コンポーネント

#### コンポーネント図

コンポーネントの相関図を以下に示す。

![](images/jwt_component.png)

jwt（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | ビジネスロジック。<br>ビジネスロジックの構造体。ビジネスロジックの関数、フィールドを使用するため、ビジネスロジック毎に実装する。 |
| 2 | jwt | JWT情報取得のパッケージ。 |
| 3 | github.com/golang-jwt/jwt/v4 | JSON Web Tokenの実装。 |
| 4 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

## 機能詳細

### API仕様

JWT情報取得のAPI仕様を以下に示す。

**関数仕様**

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | GetClaimsFromJwtUnverified | HTTPリクエストヘッダからAuthorizationヘッダのJWTを取得しClaimを返却する。 | 引数 | http.Header | リクエストヘッダー | HTTPリクエストヘッダ。 |
| 1 | GetClaimsFromJwtUnverified | HTTPリクエストヘッダからAuthorizationヘッダのJWTを取得しClaimを返却する。 | 戻値 | jwt.MapClaims（Map\[string\]any） | 全クレームのmap | デコードされたペイロード。 |
| 1 | GetClaimsFromJwtUnverified | HTTPリクエストヘッダからAuthorizationヘッダのJWTを取得しClaimを返却する。 | 戻値 | error | エラーオブジェクト | Authorizationヘッダが空の場合。<br>ParseUnverifiedの実行が失敗した場合。 ※1 |
| 2 | GetClaimsFromJwtUnverifiedIdtoken | IDトークンからClaimを返却する。 | 引数 | string | IDトークン | HTTPリクエストヘッダのJWT。 |
| 2 | GetClaimsFromJwtUnverifiedIdtoken | IDトークンからClaimを返却する。 | 戻値 | jwt.MapClaims（Map\[string\]any） | 全クレームのmap | デコードされたペイロード。 |
| 2 | GetClaimsFromJwtUnverifiedIdtoken | IDトークンからClaimを返却する。 | 戻値 | error | エラーオブジェクト | Authorizationヘッダが空の場合。<br>ParseUnverifiedの実行が失敗した場合。 ※1 |

※1： <https://pkg.go.dev/github.com/dgrijalva/jwt-go/v4>

また、エラー時の挙動を以下に示す。

**エラー時の挙動（GetClaimsFromJwtUnverified関数）**

| No | エラー内容 | エラー時の処理 |
| --- | --- | --- |
| 1 | 引数の中身がnullである。 | 「parameter is nil」エラーを返却する。 |
| 2 | リクエストヘッダー内に「Authorization」フィールドが見つからない。 | 「authorization header does not exist in header」エラーを返却する。 |
| 3 | JWTの記述が不適切であるため、パースに失敗する。 | 「jwt parsing failed」エラーを返却する。 |
| 4 | クレームをmapに変換できない。 | 「failed to cast claims」エラーを返却する。 |

### プロパティ

本機能で使用するプロパティを以下に示す。

なし

### 内部医療機関番号について

内部医療機関番号とは医療機関コード内の「都道府県番号（先頭から2桁）」と「点数表番号（先頭から3桁目）」の合計3桁を先頭に付加した都道府県単位に一意の番号。  
医療機関毎に割り当てられ、以下の用途等で利用される。

例として薬剤の処方内容のチェックの際に、医療機関毎に割り当てられた10桁の数字（医療機関コード）を利用する。しかし、医療機関の移転等により医療機関コードに変更があった場合、新旧の医療機関コードを紐づける必要がある。そのため、内部医療機関番号が利用され、新旧の医療機関コードが紐づけられている。

内部医療機関番号は、JWTの「name」クレームに設定される。

## 使用例

使用例を以下に示す。

ビジネスロジック

```golang
package service

// (1) インポート
import(
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/jwt"
)

// (2) 業務処理
func (s *sampleService)Execute() (*entity.Sample, error) {
    // クレームの取得
    claims, err := jwt.GetClaimsFromJwtUnverified(header)
    if err != nil {
        // クレーム読み込みエラー時の処理を記述
    }
    // issクレームの取得
    iss := jwt.GetClaimItem(claims, "iss")
    // issクレームの返却
    return iss
}
```

- （1） インポートするパッケージ。
- （2） ビジネスロジックの実行処理。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

### JWT概要

JSON形式で表現された認証情報等を、改竄やなりすましを防止しつつ、安全にサーバとクライアント間で送受信するための仕組みがJWTである。

本システムでは、LambdaオーソライザーでのAPIリクエストの認可や、リクエスト元医療機関の内部医療機関番号の保持等に利用される。

JWTはヘッダー部、ペイロード部、署名部に分かれており、それぞれBase64URL方式で符号化された文字列が「.」区切りで連結されている。Base64URLのエンコード／デコード方式には様々なバリエーションが存在するが、本ライブラリではJson用の方式（RFC 7159）を利用する。

JWTの各部に記載されている情報は以下の通りである。

| 役割 | 内容 |
| --- | --- |
| ヘッダー | 署名アルゴリズムやトークンタイプ等のメタ情報が記載されている。 |
| ペイロード | 伝達する情報の本体である。個々の項目はクレームと呼ばれ、JWTの発行者である「iss」、有効期限である「exp」等の登録済クレームの他、内部医療機関番号等の任意のクレームを含めることが出来る。 |
| 署名 | トークン作成者の本人証明に利用する。ヘッダーとペイロードを符号化した文字列を組み合わせ、秘密鍵を用いて署名アルゴリズムにより計算されたものが記載される。受信側では対になる公開鍵を使って検証を行うことで、改竄やなりすましを防止する。 |

### クレームの設定内容について

JWTのペイロード部に記載されるクレームの設定内容については、以下の通りである。

| クレーム | 内容 |
| --- | --- |
| sub | JWTを識別するユニークな値。 |
| aud | JWTの想定利用者。環境変数で保持しているユーザーテーブルリストに含まれていた場合、リクエストを許可する。 |
| event_id | サインインのイベントID。 |
| token_use | トークンの用途で、JWT利用の場合は常に"id"。 |
| auth_time | 認証が行われた時刻。 |
| iss | CognitoのユーザープールのURL。環境変数で保持しているユーザープールのリストに含まれていた場合、リクエストを許可する。 |
| cognito_username | JWTの発行時に入力したユーザ名。 |
| exp | JWTの有効期限。現在日時が有効期限を過ぎていないか確認。 |
| iat | JWTが発行された日時。 |
| name | 内部医療機関番号。 |
| custom:localusername | ローカルのユーザ名。（カスタムクレーム） |

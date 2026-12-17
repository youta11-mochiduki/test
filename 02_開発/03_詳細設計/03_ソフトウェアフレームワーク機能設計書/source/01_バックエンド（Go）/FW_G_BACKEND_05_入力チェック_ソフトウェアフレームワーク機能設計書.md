# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_05：入力チェック）

## 機能概要

### 概要

ユーザーが入力した値や外部システムから受信した、電文、ファイルの値等、妥当かどうかを検証する機能を提供する。

#### 入力チェックの分類

入力チェックは、単項目チェック、相関項目チェックに分類される。

本機能では、それぞれのチェックに対応した手段を提供する。

| 分類 | 説明 | 例 |
| --- | --- | --- |
| 単項目チェック | 単一のフィールドで完結するチェック | ・必須チェック<br>・文字列長チェック<br>・数値の範囲チェック |
| 相関項目チェック | 複数の値を比較するチェック | ・フィールド間の大小関係チェック<br>・条件付き必須チェック<br>・リクエストデータ以外の情報との照合（ビジネスロジックで実施） |

#### 入力エラーメッセージ表示

オンライン処理の場合、「FW_G_BACKEND_06 集約例外ハンドリング」機能と連携し、入力エラー内容をAPIのエラーレスポンスとして返却する。

バッチ処理の場合は、「FW_G_BACKEND_06 集約例外ハンドリング」機能と連携し、入力エラー内容をエラーログとして出力する。

詳細は、各機能の設計書を参照のこと。

### 前提条件

事前条件を以下に示す。

なし。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/gin-gonic/gin | Webアプリケーション構築のためのウェブフレームワーク。 |
| 2 | github.com/go-playground/locales | ロケーションの設定を行う。 |
| 3 | github.com/go-playground/universal-translator | 多言語対応するためのトランスレータ。 |
| 4 | github.com/go-playground/validator/v10 | 入力値の検証を行う。 |

### コンポーネント

#### コンポーネント図

コンポーネントの相関図を以下に示す。

```mermaid
flowchart LR
    subgraph BL["業務ロジック"]
        direction TB
        Biz["ビジネスロジック"]:::struct
    end

    subgraph FW["ソフトウェアフレームワーク機能"]
        direction TB
        subgraph VAL["validator"]
            Validator["validator"]:::struct
        end
        subgraph MSG["message"]
            Msg["Message"]:::struct
        end
    end

    subgraph OSS["OSS"]
        direction TB
        Gin["github.com/gin-gonic/gin"]:::struct
        Locales["github.com/go-playground/locales"]:::struct
        Univ["github.com/go-playground/universal-translator"]:::struct
        V10["github.com/go-playground/validator/v10"]:::struct
    end

    subgraph LEG["凡例"]
        direction TB
        LegIf("インターフェイス"):::iface
        LegSt["構造体"]:::struct
    end

    Biz --- Validator
    Msg --- Validator
    Validator --- Gin
    Validator --- Locales
    Validator --- Univ
    Validator --- V10

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style VAL fill:#cce5ff,stroke:#000000
    style FW fill:#ffffff,stroke:#000000
```  

validator（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | ビジネスロジック。<br>ビジネスロジックの構造体。ビジネスロジックの関数、フィールドを使用するため、ビジネスロジック毎に実装する。 |
| 2 | validator | 入力チェックのパッケージ。 |
| 3 | message | ソフトウェアフレームワーク機能の「メッセージ管理」機能の構造体。 |
| 4 | github.com/gin-gonic/gin | GoのWEBフレームワーク。 |
| 5 | github.com/go-playground/locale | **ロケーションの設定を行う。** |
| 6 | github.com/go-playground/universal-translator | 多言語対応するためのトランスレータ。 |
| 7 | github.com/go-playground/validator/v10 | 入力値の検証を行う。 |

### 実現方式

入力チェックは、Goのvalidator（github.com/go-playground/validator/v10）を利用し、Resource構造体のフィールドにbindingタグでルールを指定することで実現する。

#### 標準機能で提供される単項目チェック

Ginのバインド機能（ShouldBindJSON等）でリクエストデータを構造体にバインドすると、同時にbindingタグで指定したルールが検証される。利用可能な標準タグの詳細は、validator/v10の公式ドキュメントを参照のこと。

#### カスタム単項目チェック

標準タグで実現できないチェックは、AddCustomValidatorで独自のタグと検証関数を登録し、bindingタグに指定して利用する。

#### 相関項目チェック

相関項目チェックは、以下の2種類に分けて実現する。

- 項目間チェック：同一リクエスト内の複数フィールドを比較するチェック。validator/v10のフィールド比較タグ（gtfield、ltfield等）や、構造体レベルのバリデーションで実装する。バインド時に実行される。
- リクエスト外の情報との照合を伴うチェック：リクエストデータ以外の情報を参照して判定するチェック。validatorでは実装せず、ビジネスロジック（Service）で実施する。入力エラーとなった場合は、業務エラーとして「FW_G_BACKEND_06 集約例外ハンドリング」に渡す。

### 単項目チェックのルール対応

単項目チェックはvalidator/v10の標準タグとカスタムタグで実現する。

| ルール | Goのbindingタグ | 実現方法 |
| --- | --- | --- |
| 必須（入力） | `notblank` | カスタム。標準の`required`は空白のみの文字列を許容するため、`strings.TrimSpace`の結果が空でないことを判定する。 |
| 必須（入力、文字列以外） | `required` | 標準。ポインタ型の項目に使う。数値のゼロ値を必須とみなさないため、数値型には使わない。 |
| 必須（選択） | `required,min=1` | 標準。スライスの要素数が1以上であることを判定する。 |
| 必須（ファイル） | `filerequired` | カスタム。`*multipart.FileHeader`がnilでないことを判定する。 |
| 固定文字列長 | `len=n` | 標準。文字列長は、ルーン数（コードポイント数）で数える。サロゲートペアを1文字とする。 |
| 最大文字列長 | `max=n` | 標準。ルーン数で判定する。 |
| 最小文字列長 | `min=n` | 標準。ルーン数で判定する。 |
| 空ファイル | `filenotempty` | カスタム。ファイルサイズが0バイトより大きいことを判定する。 |
| ファイルサイズ | `maxfilesize=n` | カスタム。nはMiB単位とし、ファイルサイズがn MiB以下であることを判定する。 |
| 拡張子 | `fileextension=pdf xlsx` | カスタム。許可する拡張子を空白区切りで指定する。タグ区切りの`,`と`|`は使えないため、空白で区切る。 |
| メールアドレス | `kenpoappemail` | カスタム。メールアドレスの正規表現で判定し、全角文字を含まないことを判定する。標準の`email`は使わない（後述）。 |
| 郵便番号 | `zipcode` | カスタム。`^\d{3}-\d{4}$`で判定する。 |
| 日付（実日付） | `datetime=2006-01-02` | 標準。`time.Parse`で判定するため、存在しない日付（2月30日など）は不正となる。 |
| 最大値 | `max=n` | 標準。数値型に使い、n以下であることを判定する。 |
| 最小値 | `min=n` | 標準。数値型に使い、n以上であることを判定する。 |
| 範囲内 | `min=a,max=b` | 標準。両端を含む。 |
| 半角英字 | `alpha` | 標準。ASCIIの英字のみを判定する。 |
| 半角数字 | `numericdigits` | カスタム。`^[0-9]+$`で判定する。標準の`numeric`は符号や小数点を許容するため使わない。 |
| 半角英数字 | `alphanum` | 標準。 |
| 半角英数記号 | `halfwidthsymbols` | カスタム。`^[!-~]+$`（0x21〜0x7E）で判定する。 |
| 半角カナ | `halfwidthkana` | カスタム。U+FF61〜U+FF9Fの文字のみを許可する。 |
| 全角カナ | `fullwidthkana` | カスタム。全角カタカナの文字集合（後述）で判定する。 |
| 正規表現 | `pattern=名前` | カスタム。正規表現は、登録済みの名前で指定する。正規表現にコンマや`|`を含めると、タグの区切りと衝突するため。 |
| 全角文字列（記号を除く） | `fullwidthnosymbol` | カスタム。全角文字列（記号を除く）の文字集合で判定する。 |
| 全角 | `fullwidth` | カスタム。全角（文字列または記号）の文字集合で判定する。 |
| 印字可能ASCII | `printascii` | 標準。0x20〜0x7Eを許可する。 |
| 使用可能文字 | `kenpoapp_charset` | カスタム。使用可能文字の文字集合（後述）で判定する。 |
| 使用可能文字（縮退対象文字を含む） | `kenpoapp_charset_variants` | カスタム。使用可能文字の文字集合に、縮退対象文字（後述）を加えて判定する。 |

日付の書式は、バインド時の設定で扱うため、このルールでは実装しない。数値の型変換は、Go標準の`encoding/json`で行う。

### 利用を避ける標準機能

次の標準タグは使用しない。

| 標準タグ | 使用しない理由 | 代わりに使うもの |
| --- | --- | --- |
| `email` | RFC準拠の厳密なチェックではないため。クライアント側のルールとそろえるため、独自のルールを使う。 | `kenpoappemail` |
| `url` | 対応していないプロトコルを検証できないため。 | 業務で必要な場合は、個別に定義する。 |
| 日付の過去・未来（業務上の基準日に依存するもの） | 基準日は業務ロジックに依存するため。 | 業務ロジックで判定する。 |

### 文字集合のチェック

文字集合（コードポイント集合）を、`charset`パッケージで持つ。Goの標準ライブラリには、文字種ごとの文字集合を提供する機能がないため、次の方法で実現する。

- 文字集合は、コードポイントの範囲（`[]rune`の範囲）と、個別の文字の一覧で定義する。
- JIS X 0208、JIS X 0213の区点（面・区・点）に対応する文字は、公式の対応表（JIS X 0213のUnicode対応表など）から区点ごとにコードポイントを生成し、Goのソースに埋め込む。生成処理は`go:generate`で実行する。
- 文字列の判定は、ルーン単位で行う。ただし、合成文字（基底文字と結合用の濁点・半濁点（U+3099、U+309A））は、基底文字と結合記号の組として許可する。

文字集合は、次のとおり定義する。

| 文字集合 | 対象 |
| --- | --- |
| CRLF | 0x0A、0x0D |
| ASCII制御文字 | 0x00〜0x1F、0x7F |
| ASCII印字可能文字 | 0x20〜0x7E |
| 半角カナ | U+FF61〜U+FF9F |
| 全角英数字 | JIS X 0208 3区 |
| 全角ひらがな | JIS X 0208 4区 |
| 全角カタカナ | JIS X 0208 5区 |
| 全角ギリシャ文字 | JIS X 0208 6区 |
| 全角キリル文字 | JIS X 0208 7区 |
| 罫線素片 | JIS X 0208 8区 |
| 全角特殊文字 | JIS X 0208 1〜2区 |
| 漢字 | JIS第1〜第4水準（JIS X 0208 16〜84区、JIS X 0213 1面14〜15、47、84〜94区、2面） |
| JIS X 0213追加非漢字 | 1面4区（特殊ひらがな）、5区（特殊カタカナ）、6〜7区 |
| JIS X 0213追加非漢字の記号 | 1面2〜3区、8区、12〜13区 |
| JIS X 0213追加非漢字のその他 | 1面9〜11区 |

`kenpoapp_charset`は、上記のうち次の文字集合の和集合とする。ASCII制御文字、ASCII印字可能文字、CRLF、半角カナ、全角特殊文字、全角英数字、全角ひらがな、全角カタカナ、全角ギリシャ文字、全角キリル文字、罫線素片、漢字、JIS X 0213追加非漢字（全角、記号、その他）。

`fullwidthnosymbol`は、CRLF、全角英数字、全角ひらがな、全角カタカナ、全角ギリシャ文字、全角キリル文字、漢字、JIS X 0213追加非漢字の全角文字に加え、次の文字を許可する。

- 長音「ー」（U+30FC）、繰り返し「々」（U+3005）、締め「〆」（U+3006）
- 特殊なカタカナ（U+31F0〜U+31FF、U+30F7〜U+30FA。「ヷ」「ヸ」「ヹ」「ヺ」を含む）

`fullwidth`は、上記に加えて全角特殊文字、記号（JIS X 0213追加非漢字の記号、その他）、罫線素片を含む。

`kenpoapp_charset_variants`は、`kenpoapp_charset`に加えて、縮退対象文字の8文字（「―」「＼」「～」「∥」「－」「￠」「￡」「￢」）を許可する。縮退対象文字は、判定だけで変換しない。変換は[FW_G_BACKEND_18 文字列ユーティリティ](./FW_G_BACKEND_18_文字列ユーティリティ_ソフトウェアフレームワーク機能設計書.md)の`ToJisX0213NoVariants`で行う。

### 縮退対象文字

縮退対象文字は、8文字で、`charset`パッケージに定数として定義する。入力チェック（`kenpoapp_charset_variants`）で許容し、外部システムへ連携する前に`ToJisX0213NoVariants`でJIS X 0213内文字へ変換する。

### 相関項目チェック（実装方法）

相関項目チェックは、次の方法で実現する。

- 同一リクエスト内の項目間の比較は、validator/v10の`eqfield`、`gtfield`、`ltfield`などのタグを使う。
- 複数項目の組み合わせによる複雑な判定は、`validator.RegisterStructValidation`で構造体レベルのバリデーションを登録して実装する。
- 条件付き必須は、`required_if`、`required_with`などの標準タグを使う。

## 機能詳細

### API仕様

入力チェックのAPI仕様を以下に示す。

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | AddCustomValidator | カスタムバリデータを追加する。 | 引数 | string | タグ | バリデータのタグ名。 |
| 1 | AddCustomValidator | カスタムバリデータを追加する。 | 引数 | validator.Func | カスタムバリデータ関数 | バリデータを追加する関数。 |
| 1 | AddCustomValidator | カスタムバリデータを追加する。 | 戻値 | - | - | - |

### プロパティ

本機能で使用するプロパティを以下に示す。

なし。

## 使用例

本サービスの使用例を以下に示す。

- 既存バリデータを利用するケース  
  コントローラ

```golang
package controller

// (1) インポート
import (
    "github.com/gin-gonic/gin/binding"
    "github.com/go-playground/validator/v10"
    cvalidator"gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/validator"
)

type SampleController interface {
    // ommited
}

// 構造体の定義
type sampleControllerImpl struct {
    log                logging.Logger
    service            service.TodoService
}

// (2) Requestは、REST APIで受け取るリクエストデータの構造体
type Request struct {
    // SampleTitle は、Sampleのタイトルです。
    SampleTitle             string `json:"sample_title" binding:"required"`
    ArbitraryFileIdentifier string `json:"ArbitraryFileIdentifier"`
}

// (3) 関数呼び出し
func (s *sampleControllerImpl) Register(ctx *gin.Context) (any, error) {
    // (4) リクエストボディをリクエスト構造体にバインドし、バリデーションチェックを行う
    var request Request
    if err := ctx.ShouldBindJSON(&request); err != nil {
        // 入力チェックエラーのハンドリング（原因となるエラーあり）
        return nil, customerrors.NewValidationErrorWithCause(err, message.W_EX_5001)
    }
    // ommited
}
```

- （1） インポートするパッケージ。
- （2） チェックしたいフィールドにタグをつける。
- （3） 関数呼び出し。
- （4） バインドされたタグのチェックを行う。

- カスタムバリデータを追加しチェックするケース  
  コントローラ

```golang
package controller

// (1) インポート
import (
    "github.com/gin-gonic/gin/binding"
    "github.com/go-playground/validator/v10"
    cvalidator"gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/validator"
)

type Request struct {
    //（2）フィールドにカスタムタグを追加。
    TestMessage string `json:"testMessage" binding:"testTag2"`
}

// 構造体の定義
type sampleControllerImpl struct {
    log                logging.Logger
    service            service.TodoService
}

// (3) 関数呼び出し
func (s *sampleControllerImpl) Register(ctx *gin.Context) (any, error) {
    myvalidator.AddCustomValidator("testTag2", IsValid)

    // (4) リクエストボディをリクエスト構造体にバインドし、バリデーションチェックを行う
    var request Request

    if err := ctx.ShouldBindJSON(&request); err != nil {
        // 入力チェックエラーのハンドリング（原因となるエラーあり）
        return nil, customerrors.NewValidationErrorWithCause(err, message.W_EX_5001)
    }
    // ommited
}

// (5) サンプル用カスタムバリデーション関数
func IsValid(fl validator.FieldLevel) bool {
    testMessage := fl.Field().String()
    if testMessage == "Validation successfull" {
        fmt.Println("Validation successfull")
        return true
    }
    return false
}
```

- （1） インポートするパッケージ。
- （2） チェックしたいフィールドにカスタムタグを追加
- （3） 関数呼び出し
- （4） バインドされたタグのチェックを行う。
- （5） カスタムタグのチェックを行う。

### 利用例の補足

- 相関項目チェックの例  
  フィールド間の大小関係を、gtfieldタグで指定する。

```golang
type RangeRequest struct {
    Min int `json:"min" binding:"required"`
    Max int `json:"max" binding:"required,gtfield=Min"` // Maxは Min より大きいこと
}
```

- パスパラメータの入力チェックの例  
  パスパラメータは、uriタグを付与した構造体にShouldBindUriでバインドし、bindingタグのルールでチェックする。

```golang
type TodoUri struct {
    TodoID string `uri:"todo_id" binding:"required,alphanum"`
}
```

### メッセージ定義

入力エラーのメッセージは、「FW_G_BACKEND_10 メッセージ管理」機能で定義する。入力エラー時は、メッセージIDを指定して返却する（使用例の`message.W_EX_5001`等）。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

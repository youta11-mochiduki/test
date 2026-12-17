# ソフトウェアフレームワーク機能設計書（FW_G_COMMON_16：入力チェック）

## 機能概要

### 概要

ユーザーが入力した値や外部システムから受信した、電文、ファイルの値等、妥当かどうかを検証する機能を提供する。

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

![](images/validator_component.png)  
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

// インポート（1）
import (
    "github.com/gin-gonic/gin/binding"
    "github.com/go-playground/validator/v10"
    cvalidator"gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/validator"
)

type SampleController interface {
    // ommited
}

// 構造体の定義
type sampleControllerImpl struct {
    log                logging.Logger
    service            service.TodoService
}

// Requestは、REST APIで受け取るリクエストデータの構造体（2）
type Request struct {
    // SampleTitle は、Sampleのタイトルです。
    SampleTitle             string `json:"sample_title" binding:"required"`
    ArbitraryFileIdentifier string `json:"ArbitraryFileIdentifier"`
}

// 関数呼び出し（3）
func (s *sampleControllerImpl) Register(ctx *gin.Context) (any, error) {
    // リクエストボディをリクエスト構造体にバインドし、バリデーションチェックを行う（4）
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

// インポート（1）
import (
    "github.com/gin-gonic/gin/binding"
    "github.com/go-playground/validator/v10"
    cvalidator"gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/validator"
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

// 関数呼び出し（3）
func (s *sampleControllerImpl) Register(ctx *gin.Context) (any, error) {
    myvalidator.AddCustomValidator("testTag2", IsValid)

    // リクエストボディをリクエスト構造体にバインドし、バリデーションチェックを行う（4）
    var request Request

    if err := ctx.ShouldBindJSON(&request); err != nil {
        // 入力チェックエラーのハンドリング（原因となるエラーあり）
        return nil, customerrors.NewValidationErrorWithCause(err, message.W_EX_5001)
    }
    // ommited
}

// サンプル用カスタムバリデーション関数（5）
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

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

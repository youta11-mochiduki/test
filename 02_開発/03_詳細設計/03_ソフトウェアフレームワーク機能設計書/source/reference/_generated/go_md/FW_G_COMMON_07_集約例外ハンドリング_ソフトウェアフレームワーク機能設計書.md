# ソフトウェアフレームワーク機能設計書（FW_G_COMMON_07：集約例外ハンドリング）

## 機能概要

### 概要

APで発生した例外をハンドリングし、DBロールバックやエラーログ出力等、APが意識することなく、集約的にエラー処理する機構を提供する。

### 前提条件

前提条件を以下に示す。

なし。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 2 | github.com/go-playground/validator/v10 | 構造体のフィールドに対するバリデーションを行う。 |

### コンポーネント

#### コンポーネント図

コンポーネントの相関図を以下に示す。

![](images/errors_component.png)

errors（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | ビジネスロジック。<br>ビジネスロジックの構造体。ビジネスロジックの関数、フィールドを使用するため、ビジネスロジック毎に実装する。 |
| 2 | CodableError | エラーコード定義付きのエラーインターフェイス。 |
| 3 | MultiCodableError | 複数のCodableErrorを保持するインターフェイス。 |
| 4 | BusinessError | 業務エラーの構造体。 |
| 5 | BusinessErrors | 業務エラー（複数）の構造体。 |
| 6 | OtherError | その他エラーの構造体。 |
| 7 | SystemError | システムエラーの構造体。 |
| 8 | ValidationError | 入力エラーの構造体。 |
| 9 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 10 | github.com/go-playground/validator/v10 | 構造体のフィールドに対するバリデーションを行う。 |

## 機能詳細

### API仕様

集約例外ハンドリングのAPI仕様を以下に示す。

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | ErrorToString | エラー情報を受け取り、文字列に変換する。 | 引数 | any | エラー情報 | - |
| 1 | ErrorToString | エラー情報を受け取り、文字列に変換する。 | 戻値 | string | 文字列に変換したエラー情報。 | - |

### プロパティ

本機能で使用するプロパティを以下に示す。

なし。

## 使用例

使用例を以下に示す。

入力エラー（コントローラ）

```golang
// インポート（1）
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/errors"
)

type SampleController interface {
    Execute() (*entity.Sample, error)
}

// 構造体の定義
type sampleControllerImpl struct {
    // SampleTitle は、Sampleのタイトルです。
    SampleTitle             string `json:"sample_title" binding:"required"`
    ArbitraryFileIdentifier string `json:"ArbitraryFileIdentifier"`
}

// ビジネスロジック呼び出し（2）
func (c *sampleControllerImpl) Execute(ctx *gin.Context) (any, error) {
    // POSTデータをバインド
    var request Request
    // 入力チェックエラーのハンドリング（3）
    if err := ctx.ShouldBindJSON(&request); err != nil {
        return nil, customerrors.NewValidationErrorWithCause(err, message.W_EX_5001)
    }

     // ommited

}
```

- （1） インポートするパッケージ。
- （2） ビジネスロジックの呼び出し。
- （3） 入力チェックを行う。

単独の業務エラー（コントローラ）

```golang
// インポート（1）
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/errors"
)

type SampleController interface {
    Execute(ctx *gin.Context) (any, error)
}

// 構造体の定義
type sampleControllerImpl struct {
    log                logging.Logger
    transactionManager transaction.TransactionManager
    service            service.SampleService
}

// ビジネスロジック呼び出し（2）
func (s *sampleControllerImpl)Execute(ctx *gin.Context) (any, error) {
    var request Request

    // 実行
    ret, err := c.service.Execute()

    // サービスのエラーをそのまま返す（3）
    if err != nil {
        return nil,err
    }

    return ret, nil
}
```

- （1） インポートするパッケージ。
- （2） ビジネスロジックの呼び出し。
- （3） Errorの返却。

単独の業務エラー（ビジネスロジック）

```golang
// インポート（1）
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/errors"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// ビジネスロジック構造体の定義
type sampleServiceImpl struct {

}

// 業務処理（2）
func (s *sampleServiceImpl)Execute() (*entity.Sample, error) {
    result err := sampleMethod()
    if err != nil{
        //業務エラー情報の作成（3）
        err := customerrors.NewBusinessErrorWithCauseAndAdditionalInfo(info, cause, message.W_EX_8001, "hoge")
        return nil,err
    }
    return result ,nil
}
```

- （1） インポートするパッケージ。
- （2） ビジネスロジックの実行処理。
- （3） Errorの返却。

複数の業務エラー（コントローラ）

```golang
// インポート（1）
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/errors"
)

type SampleController interface {
    Execute(ctx *gin.Context) (any, error)
}

// 構造体の定義
type sampleControllerImpl struct {
    log                logging.Logger
    transactionManager transaction.TransactionManager
    service            service.SampleService
}

// ビジネスロジック呼び出し（2）
func (s *sampleControllerImpl)Execute(ctx *gin.Context) (any, error) {
    var request Request
    
    // 実行
    ret, err := c.service.Execute()

    // 業務エラーの場合
    var businesserrors *customerrors.BusinessErrors
    if errors.As(err, &businesserrors) {
        // リクエストを設定（3）
        businesserrors.WithInfo(request.ArbitraryFileIdentifier)
        return nil, businesserrors
    }

    return ret, nil
}
```

- （1） インポートするパッケージ。
- （2） ビジネスロジックの呼び出し。
- （3） Errorの返却。

複数の業務エラー（ビジネスロジック）

```golang
// インポート（1）
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/errors"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// ビジネスロジック構造体の定義
type sampleServiceImpl struct {

}

// 業務処理（2）
func (s *sampleServiceImpl) Execute() (*entity.Sample, error) {
    var errs []error

    result, err := doSomething1()
    if err != nil {
        info := make(map[string]any)
        info["XXX_RET_A"] = "処理Aの結果"
        err := customerrors.NewBusinessErrorWithAdditionalInfo(info, message.W_EX_8001, "hoge")
        errs = append(errs, err)
    }

    result2, err := doSomething2()
    if err != nil {
        info := make(map[string]any)
        info["XXX_RET_B"] = "処理Bの結果"
        cause := fmt.Errorf("原因のエラー：複数２")
        err := customerrors.NewBusinessErrorWithCauseAndAdditionalInfo(info, cause, message.W_EX_8001, "hoge")
        errs = append(errs, err)
    }

    if len(errs) > 0 {
                //複数業務エラー情報の作成（3）
        return nil, customerrors.NewBusinessErrors(errs...)
    }

    return result, nil
}
```

- （1） インポートするパッケージ。
- （2） ビジネスロジックの実行処理。
- （3） Errorの返却。

システムエラー

- システムエラーは原則ビジネスロジックで発生させるエラーでない。

その他エラー（コントローラ）

```golang
// インポート（1）
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/errors"
)

type SampleController interface {
    Execute(ctx *gin.Context) (any, error)
}

// 構造体の定義
type sampleControllerImpl struct {
    log                logging.Logger
    transactionManager transaction.TransactionManager
    service            service.SampleService
}

// ビジネスロジック呼び出し（2）
func (s *sampleControllerImpl)Execute(ctx *gin.Context) (any, error) {
    // 実行
    ret, err := c.service.Execute()

    //ommited
}
```

- （1） インポートするパッケージ。
- （2） ビジネスロジックの呼び出し。

その他エラー（ビジネスロジック）

```golang
// インポート（1）
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/errors"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// ビジネスロジック構造体の定義
type sampleServiceImpl struct {

}

// 業務処理（2）
func (s *sampleServiceImpl)Execute() (*entity.Sample, error) {
    result err := sampleMethod()
    if err != nil{
        //その他エラー情報の作成（3）
        err := customerrors.NewBusinessErrorWithCauseAndAdditionalInfo(info, cause, message.W_EX_8001, "hoge")
        return nil,err
    }
    return result ,nil
}
```

- （1） インポートするパッケージ。
- （2） ビジネスロジックの実行処理。
- （3） Errorの返却。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

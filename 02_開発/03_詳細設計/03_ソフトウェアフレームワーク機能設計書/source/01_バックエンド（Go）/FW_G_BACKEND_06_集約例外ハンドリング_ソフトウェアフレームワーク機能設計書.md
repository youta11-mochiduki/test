# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_06：集約例外ハンドリング）

## 機能概要

### 概要

APで発生した例外をハンドリングし、DBロールバックやエラーログ出力等、APが意識することなく、集約的にエラー処理する機構を提供する。

業務のエラーは、エラーの型（ValidationError、BusinessError、BusinessErrors、OtherError、SystemError）で表す。エラーの型に応じて、ログのレベルとエラー応答を決める。

#### エラーの種類

本機能が扱うエラーの種類を以下に示す。

| # | エラーの種類 | 概要 |
| --- | --- | --- |
| 1 | 入力エラー | 入力チェックのエラー。ユーザの再入力または外部システムからの再処理要求により業務再実行可能。 |
| 2 | 業務エラー | 業務ロジックチェック（入力チェックではチェックできない、リクエストデータ以外の情報と照合する必要があるチェック）のエラー。発生後はユーザの画面操作または外部システムからの再処理要求によりシステムの正常ルートへの復帰が可能。<br>（例）<br>・在庫切れエラー<br>・排他制御エラー<br>・一意制約違反エラー |
| 3 | 警告エラー | 個別の業務の設計範囲外のエラーではあるが、ユーザの画面操作または外部システムからの再処理要求によりシステムの正常ルートへの復帰が可能。<br>（例）<br>・ファイルサイズの上限値の超過<br>・不正なURLの指定<br>・API認可エラー |
| 4 | システムエラー | 業務設計の想定範囲外の異常事態が発生し、以後の処理には復帰できない致命的なエラー。<br>（例）<br>・DB接続エラーや外部システムとの連携エラー<br>・業務上発生しえない不整合状態の検知 |

#### エラーの型と処理

エラーの種類ごとの型、ログのレベル、エラー応答を以下に示す。型とログのレベルは、実装（pkg/errors、pkg/logging）に従う。エラー応答は、業務側が実装する `api.ErrorResponses` の各メソッドに対応する。

| エラーの種類 | エラーの型 | 作成関数 | ログのレベル | エラー応答（ErrorResponses） |
| --- | --- | --- | --- | --- |
| 入力エラー | ValidationError | NewValidationError、NewValidationErrorWithCause | 警告 | ValidationErrorResponse |
| 業務エラー（単独） | BusinessError | NewBusinessError、NewBusinessErrorWithCause、NewBusinessErrorWithAdditionalInfo、NewBusinessErrorWithCauseAndAdditionalInfo | 警告 | BusinessErrorResponse（単独の業務エラーは、BusinessError.As により BusinessErrors として扱われる） |
| 業務エラー（複数） | BusinessErrors | NewBusinessErrors | 警告 | BusinessErrorResponse |
| 警告エラー（業務の設計範囲外） | OtherError | NewOtherError | 警告 | UnexpectedErrorResponse（専用の応答メソッドはない） |
| 警告エラー（不正なURL・未対応のHTTPメソッド） | NoRouteError（NOT_FOUND）、NoMethodError（METHOD_NOT_ALLOWED） | - | 本機能では出力しない | WarnErrorResponse |
| システムエラー | SystemError | NewSystemError | エラー | SystemErrorResponse |
| 想定外のエラー（上記以外のerror、panic） | コードを持たないerror | - | エラー（ErrorWithUnexpectedError） | UnexpectedErrorResponse |
| 致命的なエラー | - | - | 本機能の対象外 | - |

#### 各エラーのハンドリング方法

オンライン処理でエラーが発生した場合、エラーの種類ごとに以下のハンドリングを行う。本機能では、これを集約して実施する仕組みを提供する。

| # | エラーの種類 | エラーハンドリング方法 |
| --- | --- | --- |
| 1 | 入力エラー | 処理を中断する。<br>警告レベルのログを出力する。<br>クライアントへの応答にエラー情報を出力する。 |
| 2 | 業務エラー | 処理を中断する。<br>ExecuteTransactionがロールバックする（DBへは書き込まれず、S3の補償トランザクションが実行される）。<br>警告レベルのログを出力する。<br>クライアントへの応答にエラー情報を出力する。 |
| 3 | 警告エラー | 処理を中断する。<br>ExecuteTransactionがロールバックする（DBへは書き込まれず、S3の補償トランザクションが実行される）。<br>警告レベルのログを出力する。<br>クライアントへの応答にエラー情報を出力する。 |
| 4 | システムエラー | 処理を中断する。<br>ExecuteTransactionがロールバックする（DBへは書き込まれず、S3の補償トランザクションが実行される）。<br>エラーレベルで監視ログを出力する（システム基盤の機能で運用管理者へ通知される）。<br>クライアントへの応答にエラー情報を出力する。 |

DBトランザクションのロールバックは「FW_G_BACKEND_08 トランザクション管理」で実施する。

エラー時の応答内容は「FW_G_BACKEND_01 オンラインAP実行制御（API Gateway）」のエラーレスポンスの設定に従い、ログ出力は「FW_G_BACKEND_09 ロギング」と連携する。

### 前提条件

前提条件を以下に示す。

なし。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 入力エラーの作成 | NewValidationError(errorCode, args...)、NewValidationErrorWithCause(cause, errorCode, args...) | ValidationErrorを作成する。原因となるエラーは、causeに指定する。 |
| 入力エラーの詳細取得 | (*ValidationError).ErrorDetails() map[string]string | 項目ごとの入力エラーの詳細を返す。 |
| 業務エラーの作成 | NewBusinessError(errorCode, args...)、NewBusinessErrorWithCause(cause, errorCode, args...)、NewBusinessErrorWithAdditionalInfo(info, errorCode, args...)、NewBusinessErrorWithCauseAndAdditionalInfo(info, cause, errorCode, args...) | BusinessErrorを作成する。infoは追加情報（map）。 |
| 業務エラー（複数）の作成 | NewBusinessErrors(errs ...*BusinessError) | BusinessErrorsを作成する。 |
| 業務エラーの追加情報 | (*BusinessErrors).WithInfo(info)、(*BusinessErrors).Info() | 追加情報を設定、取得する。 |
| 警告エラーの作成 | NewOtherError(cause, errorCode, args...) | OtherErrorを作成する。原因となるエラーは、causeに指定する。 |
| システムエラーの作成 | NewSystemError(cause, errorCode, args...) | SystemErrorを作成する。原因となるエラーは、causeに指定する。 |
| エラーの文字列変換 | ErrorToString(err any) string | エラー情報を文字列に変換する（「機能詳細 > API仕様」を参照）。 |
| エラー応答の定義 | api.ErrorResponses | 業務側が実装するインタフェース。エラーの型ごとに、応答を作成する。 |
| エラー応答の振り分け | api.NewApiResponseFormatter(log)、ReturnResponseBody(ctx, errResponses) | エラーの型に応じて、ErrorResponsesの対応するメソッドを呼び出し、応答を返す。 |
| エラーログの出力 | logging.LogError(log, err) | エラーの型に応じたレベルで、ログを出力する。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 2 | github.com/go-playground/validator/v10 | 入力チェックのエラーから、項目ごとの詳細（ValidationErrorのErrorDetails）を作成する。 |

### コンポーネント構成

コンポーネントの相関図を以下に示す。

```mermaid
flowchart LR
    subgraph BL["業務ロジック"]
        Biz["ビジネスロジック"]:::struct
    end

    subgraph FW["ソフトウェアフレームワーク機能"]
        subgraph ERRORS["errors"]
            Codable("CodableError<br>MultiCodableError"):::iface
            Errs["BusinessError<br>BusinessErrors<br>OtherError<br>SystemError<br>ValidationError"]:::struct
        end
    end

    subgraph OSS["OSS"]
        OSS1["github.com/cockroachdb/errors"]:::struct
        OSS2["github.com/go-playground/validator/v10"]:::struct

        %% 見えない線で縦書きにする
        OSS1 ~~~ OSS2
    end

    subgraph LEGEND["凡例"]
        LegendIf("インターフェイス"):::iface
        LegendSt["構造体"]:::struct

        %% 見えない線で縦書きにする
        LegendIf ~~~ LegendSt
    end

    Biz --- Codable
    Errs --- Codable
    Errs --- OSS

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style ERRORS fill:#cce5ff,stroke:#000000
```

errors（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | ビジネスロジック。<br>ビジネスロジックの構造体。ビジネスロジックの関数、フィールドを使用するため、ビジネスロジック毎に実装する。 |
| 2 | CodableError | エラーコード（ErrorCode）と引数（Args）を持つエラーインターフェイス。 |
| 3 | MultiCodableError | 複数のCodableErrorを保持するインターフェイス。 |
| 4 | BusinessError | 業務エラーの構造体。 |
| 5 | BusinessErrors | 業務エラー（複数）の構造体。 |
| 6 | OtherError | 警告エラーの構造体。 |
| 7 | SystemError | システムエラーの構造体。 |
| 8 | ValidationError | 入力エラーの構造体。 |
| 9 | ErrorResponses | エラー応答を作成するインターフェイス。業務側で実装する。 |
| 10 | ApiResponseFormatter | エラーの型に応じて、ErrorResponsesのメソッドを振り分ける。 |
| 11 | APILambdaHandler | APIのエラー応答を行う。panicを回復し、想定外のエラーとして応答する。 |
| 12 | logging.LogError | エラーの型に応じたレベルで、ログを出力する。 |
| 13 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 14 | github.com/go-playground/validator/v10 | 入力チェックのエラーから、項目ごとの詳細を作成する。 |

### 実現方式

#### 集約例外ハンドリングの流れ（API）

- 例外のスロー
  1. 入力エラー：入力チェックでエラーになった場合、ValidationErrorを返却する。
  2. 業務エラー：ビジネスロジックでビジネスルールの違反を検知した場合、BusinessErrorを返却する。複数の場合は、BusinessErrorsを返却する。
  3. 警告エラー：個別の業務の設計範囲外のエラーは、OtherErrorを返却する。
  4. システムエラー：業務の実装上発生してはいけない状態を検知した場合、SystemErrorを返却する。
  5. 想定外のエラー：フレームワーク機能やシステム基盤で問題が発生すると、コードを持たないerrorが返却される。
  6. 条件不成立：DB操作の条件不成立（一意制約違反（SQLSTATE 23505）、更新対象0件など）は、「FW_G_BACKEND_08 トランザクション管理」のIsTransactionConditionNotMetで判定し、業務エラーとして返却する。
  7. トランザクションアイテムの追加：「FW_G_BACKEND_08 トランザクション管理」のトランザクションアイテムの追加（CreateOneWithTransactionなど）がエラーを返した場合は、システムエラー（SystemError）として扱う。
- ログの出力
  1. コントローラの戻り値のエラーは、インタセプタ（defaultHandlerInterceptor）で、logging.LogErrorによりエラーの型に応じたレベルで出力する。
- エラー応答の作成
  1. インタセプタは、エラーをコンテキストに格納する。
  2. ApiResponseFormatter.ReturnResponseBodyは、格納されたエラーの型に応じて、ErrorResponsesの対応するメソッドを呼び出し、応答を返却する。複数のエラーが格納されている場合は、1つのエラーに結合して判定する。
  3. 不正なURL（NoRouteError）と未対応のHTTPメソッド（NoMethodError）は、WarnErrorResponseで応答する。
- panicの回復
  1. APILambdaHandlerは、panicを回復し、想定外のエラーとしてエラーレベルのログを出力する。応答はUnexpectedErrorResponseで返却する。
  2. ExecuteTransaction内でpanicが発生した場合は、ExecuteTransactionがロールバックしたうえで、panicを上位に伝搬する（「FW_G_BACKEND_08 トランザクション管理」を参照）。
- DBトランザクションのロールバック
  1. ExecuteTransactionが、業務処理のエラーでロールバックする。DBトランザクションは開始していないため、DBの処理は行わず、S3の補償トランザクションのみを実行する（「FW_G_BACKEND_08 トランザクション管理」を参照）。

#### 非APIのLambdaハンドラの流れ

- SimpleLambdaHandler
  1. 重複実行チェックのエラー（idempotency.DuplicationCheckError）は、エラーとせず、`{"duplication_check": true}` を返して正常終了する。
  2. 上記以外のエラーは、そのまま返却する。ログは、インタセプタでまとめて出力する。
  3. panicは回復し、エラーとして返却する。想定外のエラーとしてエラーレベルのログを出力する。
- 非同期（SQS）のLambdaハンドラ
  1. メッセージを1件ずつ処理する。エラーになったメッセージのIDを、BatchItemFailuresに登録する。
  2. panicは回復し、ItemIdentifierを空文字としてBatchItemFailuresに登録する。これにより、すべてのメッセージを失敗として扱う。

#### 二重ラップの検査

causeに、既存のValidationError、BusinessError、SystemError、OtherErrorを渡すと、二重ラップとして検知する。開発環境（本番、ステージング、ステージング2A以外）ではpanicし、本番、ステージング、ステージング2Aではログを出力する。

## 機能詳細

### API仕様

集約例外ハンドリングのAPI仕様を以下に示す。

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | ErrorToString | エラー情報を受け取り、文字列に変換する。出力には、エラー情報（%+v）に加えて、呼び出し元の関数名、ファイル、行を付加する。 | 引数 | any | エラー情報。構造体を渡した場合は、フィールド名も出力される。 | - |
| 1 | ErrorToString | エラー情報を受け取り、文字列に変換する。出力には、エラー情報（%+v）に加えて、呼び出し元の関数名、ファイル、行を付加する。 | 戻値 | string | 文字列に変換したエラー情報。 | - |

### プロパティ

本機能で使用するプロパティを以下に示す。

なし。

## 使用例

使用例を以下に示す。

入力エラー（コントローラ）

```golang
// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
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

// (2) ビジネスロジック呼び出し
func (c *sampleControllerImpl) Execute(ctx *gin.Context) (any, error) {
    // POSTデータをバインド
    var request Request
    // (3) 入力チェックエラーのハンドリング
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
// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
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

// (2) ビジネスロジック呼び出し
func (s *sampleControllerImpl)Execute(ctx *gin.Context) (any, error) {
    var request Request

    // 実行
    ret, err := c.service.Execute()

    // (3) サービスのエラーをそのまま返す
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
// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// ビジネスロジック構造体の定義
type sampleServiceImpl struct {

}

// (2) 業務処理
func (s *sampleServiceImpl)Execute() (*entity.Sample, error) {
    result err := sampleMethod()
    if err != nil{
        //(3) 業務エラー情報の作成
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
// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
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

// (2) ビジネスロジック呼び出し
func (s *sampleControllerImpl)Execute(ctx *gin.Context) (any, error) {
    var request Request
    
    // 実行
    ret, err := c.service.Execute()

    // 業務エラーの場合
    var businesserrors *customerrors.BusinessErrors
    if errors.As(err, &businesserrors) {
        // (3) リクエストを設定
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
// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// ビジネスロジック構造体の定義
type sampleServiceImpl struct {

}

// (2) 業務処理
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
                //(3) 複数業務エラー情報の作成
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
// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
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

// (2) ビジネスロジック呼び出し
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
// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// ビジネスロジック構造体の定義
type sampleServiceImpl struct {

}

// (2) 業務処理
func (s *sampleServiceImpl)Execute() (*entity.Sample, error) {
    result err := sampleMethod()
    if err != nil{
        //(3) その他エラー情報の作成
        err := customerrors.NewOtherError(cause, message.W_EX_8001, "hoge")
        return nil,err
    }
    return result ,nil
}
```

- （1） インポートするパッケージ。
- （2） ビジネスロジックの実行処理。
- （3） Errorの返却。

バッチ処理でのシステムエラー

```golang
// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
)

// (2) 業務処理
func (s *sampleBatchService) Execute() error {
    if err := sampleMethod(); err != nil {
        // (3) システムエラーとして返却する
        return customerrors.NewSystemError(err, message.E_EX_9001)
    }
    return nil
}
```

- （1） インポートするパッケージ。
- （2） バッチ処理の実行処理。
- （3） SystemErrorの返却。

二重ラップの誤り（NG例）

既存のBusinessErrorを原因として、SystemErrorを作成する例。開発環境ではpanicする。

```golang
// NG: 既存の業務エラーを原因に、システムエラーを作成している
err := customerrors.NewBusinessError(message.W_EX_8001)
return nil, customerrors.NewSystemError(err, message.E_EX_9001)
```

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_04：フロー処理AP実行制御（Step Functions））

## 機能概要

### 概要

起動契機がStep Functionsの場合に、Lambdaで該当のビジネスロジックを実行し応答を返却する一連の制御機能を提供する。

### 前提条件

Lambdaの初期化処理（init）でApplicationContextと業務の初期化を行い、mainでlambda.Startを呼ぶこと。セットアップ処理はコールドスタート時のみ呼び出される。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### コンポーネント

#### コンポーネント図

コンポーネントの相関図を以下に示す。

[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)参照。

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)参照。

## 機能詳細

### API仕様

本機能のAPI仕様を以下に示す。

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | SimpleLambdaHandlerGenericFuncAdapter | 汎用ハンドラ ※1を実行するSimpleLambdaHandlerFuncを、指定の型パラメータでイベントデータを受け取れるジェネリック関数に変換。 | 引数 | SimpleLambdaHandlerFunc | ハンドラ関数 | 汎用ハンドラ ※1を表す関数。 |
| 1 | SimpleLambdaHandlerGenericFuncAdapter | 汎用ハンドラ ※1を実行するSimpleLambdaHandlerFuncを、指定の型パラメータでイベントデータを受け取れるジェネリック関数に変換。 | 戻値 | SimpleLambdaHandlerGenericFunc\[T\] | ジェネリック関数 | - |
| 2 | Handle | 汎用ハンドラ ※1を実行。 | 引数 | SimpleControllerFunc | Controller用実行関数 | - |
| 2 | Handle | 汎用ハンドラ ※1を実行。 | 戻値 | SimpleLambdaHandlerFunc | ハンドラ関数 | 汎用ハンドラ ※1を表す関数。 |

インタセプタのAPI仕様は[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)参照。  
※1：Amazon API Gateway、Amazon SQS以外のAWSサービスが起動契機の場合、固有のハンドラではなく、汎用的に扱えるハンドラを利用する。

### プロパティ

本機能で使用するプロパティを以下に示す。  
AWS SDK 共通の設定は、【[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)】の「プロパティ」を参照。

### インタセプタについて

フロー処理AP実行制御（Step Functions）のインタセプタについては
[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)参照。

### 重複実行の制御

重複実行の制御の単位は、Step Functionsから起動される各Lambda（ステップ）とする。判定は、フレームワークの機能（重複実行制御）を、各Lambdaの業務実装が呼び出して行う。判定のキーは、"EBSF" （EventBridge + Step Functionsの略）と実行IDで構成する。

フロー全体（Step Functionsの1回の実行）の重複は、フレームワークの重複実行制御の対象外とする。フロー全体の重複は、Standardワークフローの実行名（name）による重複排除で防ぐ。実行を開始する側が一意な実行名を付ける。実行名の設計は業務・基盤側で扱う。

- 同じ実行IDで、処理が成功済みの場合は、後続処理を実行しない。Lambdaは正常終了し、応答に `{"duplication_check": true}` を返す。Step Functionsは、この値で分岐して後続を実行しない。
- 同じ実行IDで、処理中の場合も、同じ応答を返す。
- 処理が失敗した場合は、重複判定のキーが削除されているため、同じ実行IDで再実行できる。

### 再実行と補償

再実行の単位は、ステップ（1つのLambda）単位とする。

- ステップの再実行は、リランのみとする。ステップ内で処理を最初からやり直し、途中からの再開（リスタート）は対応しない。
- 失敗したステップの再試行は、Step FunctionsのタスクのRetry設定により、同じ入力（同じ実行ID）でLambdaを再呼び出しして行う。再試行の回数と間隔は、ステートマシンの定義で設定する。
- 成功したステップは再実行されない。フロー全体を最初からやり直す場合は、新しい実行IDで新しいフローとして開始し、重複とはみなさない。
- （直列・並列問わず）複数のLambdaに分けた場合、確定済みの更新は後続のLambdaが失敗してもロールバックできない。後続の失敗時に取り消す必要がある更新は、補償処理として業務ごとに定義し、Step FunctionsのCatchから呼び出す。

## 使用例

使用例を以下に示す。

初期化処理（メイン）

```golang
package main

// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/component"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/handler"

    "github.com/aws/aws-lambda-go/lambda"
)

var lambdaHandler handler.SimpleLambdaHandlerFunc

// 業務の初期化処理
func init() {

    // (2) ApplicationContextの作成
    ac := component.NewApplicationContext()

    // (3) 業務の初期化処理実行
    simpleControllerFunc := initBiz(ac)
    
    // (4) ハンドラ関数の作成
    simpleLambdaHandler := ac.GetSimpleLambdaHandler()
    lambdaHandler = simpleLambdaHandler.Handle(simpleControllerFunc)
}

// Main関数
func main() {
    // (5) フロー用Lambdaハンドラ関数で開始
    lambda.Start(handler.SimpleLambdaHandlerGenericFuncAdapter[controller.SampleEvent](lambdaHandler))
}
```

- （1） インポートするパッケージ。
- （2） 各種コンポーネントを読み込む。
- （3） 読み込んだコンポーネントを元に業務の初期化処理を実行する。
- （4） フロー処理AP実行制御用のハンドラ関数を作成する。
- （5） （4）で作成したハンドラ関数でLambdaを開始する。

初期化処理（ビジネスロジック）

```golang
package main

func initBiz(ac component.ApplicationContext) handler.SimpleControllerFunc {
    // omitted

    // (1) ビジネスロジックの作成
    sampleService := service.New(ac.GetLogger(), ac.GetApConfig(), sampleRepositoryDB)

    // (2) コントローラの作成
    sampleController := controller.New(ac.GetLogger(), ac.GetTransactionManager(), ac.GetIdempotencyManager(), sampleService)

    // (3) ハンドラインタセプタの作成
    interceptor := ac.GetInterceptor()

    // ハンドラインタセプタ経由でコントローラの関数を呼び出し
    return interceptor.SimpleHandle(sampleController.Execute)
}
```

- （1） ビジネスロジックの初期化。
- （2） コントローラの初期化。
- （3） ハンドラインタセプタの取得。<br>インタセプタの詳細は「[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)」を参照。

コントローラ

```golang
package controller

// (1) インポート
import (
    "context"
    "errors"

    customerrors "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
)

// TodoSimpleController は、Todo業務のControllerインターフェイスです。
type TodoSimpleController interface {
    // Execute は、Step Functionsから受け取ったTodoのリストを登録します。
    Execute(ctx context.Context, input any) (any, error)
}

type SampleEvent struct {
    TempId string `json:"TempId"`
    ExecutionID string `json:"executionId"` // 重複実行の判定に使う実行ID（Step Functionsの実行IDなど）
}

type todoSimpleControllerImpl struct {
    log                logging.Logger
    transactionManager transaction.TransactionManager
    idempotencyManager idempotency.IdempotencyManager
    service            service.TodoSimpleService
}

// Execute implements TodoSimpleController.
func (c *todoSimpleControllerImpl) Execute(ctx context.Context, input any) (any, error) {
    if input == nil {
        return nil, customerrors.NewSystemError(errors.New("input is nil"), message.E_EX_9003)
    }

    event, ok := input.(SampleEvent)
    if !ok {
        return nil, customerrors.NewSystemError(errors.New("input is invalid"), message.E_EX_9003)
    }

    // (2) 重複チェック
    // ステップ（Lambda）ごとに、同じ実行の重複実行を判定する。
    // idsは、"EBSF" と、Step Functionsの実行IDで構成する。
    _, err := c.idempotencyManager.ProcessIdempotency(func() (any, error) {
        // (3) サービスの呼び出し
        return c.doService(ctx, event)
    }, "EBSF", event.ExecutionID)

    return nil, err
}

// doService は、サービスの実行を行います。
func (c *todoSimpleControllerImpl) doService(ctx context.Context, event SampleEvent) (any, error) {
    // ommited
}

```

- （1） インポートするパッケージ。
- （2） 重複チェックを実行する。
- （3） サービスを呼び出し実行する。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

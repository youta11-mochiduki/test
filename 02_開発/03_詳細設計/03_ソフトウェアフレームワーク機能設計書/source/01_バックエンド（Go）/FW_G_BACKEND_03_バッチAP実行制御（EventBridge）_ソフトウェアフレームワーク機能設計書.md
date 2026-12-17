# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_03：バッチAP実行制御（EventBridge））

## 機能概要

### 概要

起動契機がEventBridgeの場合に、Lambdaで該当のビジネスロジックを実行する一連の制御機能を提供する。
起動契機（スケジュール、イベントパターンなど）の定義は、本機能では取り扱わない。

### 前提条件

前提条件を以下に示す。

- オンラインAP実行制御（API Gateway）参照。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### コンポーネント

#### コンポーネント図

バッチAP実行制御（EventBridge）を構成するコンポーネントの相関図を以下に示す。

```mermaid
flowchart TB
    subgraph BL["業務ロジック"]
        Ctl["Controller（業務）"]:::struct
        Svc["Service（業務）"]:::struct
    end

    subgraph FW["ソフトウェアフレームワーク機能（バッチAP実行制御（EventBridge））"]
        Adp["SimpleLambdaHandlerGenericFuncAdapter"]:::struct
        Hdl["SimpleLambdaHandler"]:::struct
        Itc("HandlerInterceptor"):::iface
        Inp["input.SchedulerEvent"]:::struct
    end

    subgraph OTHERS["本機能以外のソフトウェアフレームワーク機能群"]
        Idp("IdempotencyManager（FW_G_BACKEND_28）"):::iface
        Log("Logger"):::iface
    end

    Adp --> Hdl
    Hdl --> Itc
    Itc --> Ctl
    Ctl -.-> Inp
    Ctl --> Idp
    Ctl --> Svc

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style FW fill:#cce5ff,stroke:#000000
```

#### コンポーネント一覧

バッチAP実行制御（EventBridge）のコンポーネント一覧を以下に示す。

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | SimpleLambdaHandlerGenericFuncAdapter | 汎用ハンドラ（SimpleLambdaHandlerFunc）を、指定の型パラメータでイベントデータを受け取れるジェネリック関数に変換する。 |
| 2 | SimpleLambdaHandler | 汎用ハンドラを生成する。Controller用実行関数を受け取り、ハンドラ関数を返す。 |
| 3 | HandlerInterceptor | 業務処理の開始と終了のログを出力するインタセプタ。詳細は「オンラインAP実行制御（API Gateway）」を参照。 |
| 4 | input.SchedulerEvent | EventBridge SchedulerのInputの標準の構造体（実行IDなど）。 |
| 5 | IdempotencyManager | 重複実行制御のインタフェース。詳細は[FW_G_BACKEND_28 重複実行制御](./FW_G_BACKEND_28_重複実行制御_ソフトウェアフレームワーク機能設計書.md)を参照。 |
| 6 | Logger | ロギングのインタフェース。 |

## 機能詳細

### API仕様

本機能のAPI仕様を以下に示す。

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | SimpleLambdaHandlerGenericFuncAdapter | 汎用ハンドラ ※1を実行するSimpleLambdaHandlerFuncを、指定の型パラメータでイベントデータを受け取れるジェネリック関数に変換。 | 引数 | SimpleLambdaHandlerFunc | ハンドラ関数 | 汎用ハンドラ ※1を表す関数。 |
| 1 | SimpleLambdaHandlerGenericFuncAdapter | 汎用ハンドラ ※1を実行するSimpleLambdaHandlerFuncを、指定の型パラメータでイベントデータを受け取れるジェネリック関数に変換。 | 戻値 | SimpleLambdaHandlerGenericFunc\[T\] | ジェネリック関数 | - |
| 2 | Handle | 汎用ハンドラ ※1を実行。 | 引数 | SimpleControllerFunc | Controller用実行関数 | - |
| 2 | Handle | 汎用ハンドラ ※1を実行。 | 戻値 | SimpleLambdaHandlerFunc | ハンドラ関数 | 汎用ハンドラ ※1を表す関数。 |

インタセプタのAPI仕様はオンラインAP実行制御（API Gateway）参照。  
※1：APIGatewayサービス、SQSサービス以外のAWSサービスが起動契機の場合、固有のハンドラではなく、汎用的に扱えるハンドラを利用する。

#### SimpleLambdaHandlerFuncのシグニチャ

SimpleLambdaHandlerFuncの関数シグニチャは、次のとおり。

```golang
func(ctx context.Context, event any) (any, error)
```

引数

- context.Context
    - Lambdaハンドラから受け取るコンテキスト情報
- any
    - EventBridgeから受信した入力情報。any型で受け取るが、EventBridge SchedulerのInputのデータ型（後述のSchedulerEvent）にキャストして利用する。

戻り値

- (any, error)
    - 正常終了の場合
        - 第一戻り値は、処理結果として任意の構造体を返せるが、EventBridgeトリガのバッチでは利用されないため、nilを返す。第二戻り値はnilを返す。
    - エラーの場合
        - 第一戻り値にnil、第二戻り値に発生したエラーを返す。

#### 入力データ（EventBridge SchedulerのInput）

EventBridge Schedulerから受け取る入力データは、EventBridge SchedulerのIaC（CloudFormationまたはCDK）で、Target/Inputに指定した項目と対応する構造体で受け取る。
EventBridge Rulesの場合のように、Lambda SDK標準の `events.EventBridgeEvent` は使用しない。

実行IDなど、基盤側で定型化する項目は、SWFWの標準の構造体（`input.SchedulerEvent`）として定義する。

Inputの例（実行IDとスケジュール時刻は、EventBridge Schedulerのコンテキスト属性を指定する）。

```json
{
  "executionId": "<aws.scheduler.execution-id>",
  "scheduledTime": "<aws.scheduler.scheduled-time>"
}
```

```golang
package input

// SchedulerEvent は、EventBridge SchedulerのInputの標準の構造体です。
type SchedulerEvent struct {
    ExecutionID   string `json:"executionId"`
    ScheduledTime string `json:"scheduledTime"`
}
```

業務側で、特定のジョブに個別の入力値が必要な場合は、標準の構造体を埋め込んで業務用の構造体を定義する。

```golang
// 業務側で定義
type JBA010101Input struct {
    input.SchedulerEvent // SWFW標準機能の構造体
    Param1 string `json:"param1"` // ジョブJB_A0101_01のみ個別に入力で渡す項目
}
```

### プロパティ

本機能で使用するプロパティを以下に示す。  
なし。

### インタセプタについて

バッチAP実行制御（EventBridge）のインタセプタについて以下に示す。

オンラインAP実行制御（API Gateway）参照。

### 重複実行の制御

EventBridge Schedulerは、ターゲットの呼び出しが失敗またはタイムアウトした場合に再試行する。このため、同じ実行のイベントが重複して届くことがある。業務APが冪等に作られていない場合、重複して届いたイベントによって同じジョブが二重に実行され、データの二重登録などの誤動作につながるおそれがある。このため、重複実行は、EventBridge Schedulerの実行ID単位で制御する。

重複実行の制御は、[FW_G_BACKEND_28 重複実行制御](./FW_G_BACKEND_28_重複実行制御_ソフトウェアフレームワーク機能設計書.md)のIdempotencyManagerを利用する。この実行IDを重複実行防止の冪等キーとする（キー情報は `EB_実行ID`）。

- 同一の実行IDが処理中、または完了済みに届いた場合は、ビジネスロジックを実行しない。重複制御（[FW_G_BACKEND_28 重複実行制御](./FW_G_BACKEND_28_重複実行制御_ソフトウェアフレームワーク機能設計書.md)）はエラーを返す。バッチAPのハンドラは、そのエラーを正常終了に変換し、重複を示す情報ログを出力する。Lambdaは異常終了しないため、EventBridgeによる再試行は起きない。
- 処理中の同一実行IDが届いた場合、先の処理が失敗したときは、その処理の再試行によって実行される。ビジネスロジックがエラーを返した場合は、重複チェック用データが削除されるため、再試行で実行できる。
- 成功後に手動で再実行する場合は、新しいイベントとして扱う。このため、重複とはみなさず、ビジネスロジックを実行する。

### 再実行

- 再実行は、ビジネスロジックを最初から実行するリランのみとする。本機能は1つのLambdaで実行するため、途中からの再開（リスタート）は対応しない。
- 処理を複数のLambdaに分ける場合は、フロー処理AP実行制御（Step Functions）を利用する。その場合の再開と補償は、フロー処理の設計に従う。

## 使用例

使用例を以下に示す。

初期化処理（メイン）

```golang
package main

// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/component"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/handler"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/handler/input"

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
    // (5) バッチ用Lambdaハンドラ関数で開始
    lambda.Start(handler.SimpleLambdaHandlerGenericFuncAdapter[input.SchedulerEvent](lambdaHandler))
}
```

- （1） インポートするパッケージ。
- （2） 各種コンポーネントを読み込む。
- （3） 読み込んだコンポーネントを元に業務の初期化処理を実行する。
- （4） バッチAP実行制御用のハンドラ関数を作成する。
- （5） （4）で作成したハンドラ関数でLambdaを開始する。

初期化処理（ビジネスロジック）

```golang
package service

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
- （3） ハンドラインタセプタの取得。<br>インタセプタの詳細は「オンラインAP実行制御」を参照。

コントローラ

```golang
package controller

// (1) インポート
import (
    "context"
    "errors"

    myerrors "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/handler/input"
)

// TodoSimpleController は、Todo業務のControllerインターフェイスです。
type TodoSimpleController interface {
    // Execute は、SQSメッセージとして受け取ったTodoのリストを全て登録します。
    Execute(ctx context.Context, in any) (any, error)
}

type todoSimpleControllerImpl struct {
    log                logging.Logger
    transactionManager transaction.TransactionManager
    idempotencyManager idempotency.IdempotencyManager
    service            service.TodoSimpleService
}

// Execute implements TodoSimpleController.
func (c *todoSimpleControllerImpl) Execute(ctx context.Context, in any) (any, error) {
    if in == nil {
        return nil, myerrors.NewSystemError(errors.New("input is nil"), message.E_EX_9003)
    }

    event, ok := in.(input.SchedulerEvent)
    if !ok {
        return nil, myerrors.NewSystemError(errors.New("input is invalid"), message.E_EX_9003)
    }

    // 実行IDをログに出力
    handler.SetLogInfo(c.log, ctx, handler.EVENT_ID, event.ExecutionID)

    // ProcessIdempotencyの引数としてidsを渡す
    // idsは、重複チェックのキーとして使用する
    // idsは、トリガーとなるAWSサービス名を含むリソース名と実行IDで構成すること
    // AWSサービス名（以下例：EB)を含めているのは、重複チェックで使用するテーブルが複数のAWSサービスで共有されるため
    // (2) 重複チェック
    // EventBridge Schedulerがトリガーでも重複実行はされてしまうので、重複実行制御を入れる必要がある。
    // 重複エラーは、バッチAPのハンドラが正常終了に変換するため、ここでは変換しない（FW_G_BACKEND_28）。
    _, err := c.idempotencyManager.ProcessIdempotency(func() (any, error) {

        //(3) サービスの呼び出し
        return c.doService(ctx, event)
    }, "EB", event.ExecutionID)

    return nil, err
}

// doService は、サービスの実行を行います。
func (c *todoSimpleControllerImpl) doService(ctx context.Context, event input.SchedulerEvent) (any, error) {
    // ommited
}
```

- （1） インポートするパッケージ。
- （2） 重複チェックを実行する。重複エラーは、ハンドラが正常終了に変換する。
- （3） サービスを呼び出し実行する。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

- EventBridge SchedulerのIaC（CloudFormationまたはCDK）で、Target/Inputに実行ID（`<aws.scheduler.execution-id>`）を渡すこと。実行IDは、重複実行制御のキーとして利用するため、必ず指定すること。
- スケジュール時刻（`<aws.scheduler.scheduled-time>`）も、Target/Inputに指定すること。障害発生時に、どのスケジュールの呼び出しかを特定するために用いる。
- 参考: [AWS CloudFormation の AWS::Scheduler::Schedule（Target.Input）](https://docs.aws.amazon.com/ja_jp/AWSCloudFormation/latest/TemplateReference/aws-properties-scheduler-schedule-target.html#cfn-scheduler-schedule-target-input)、[EventBridge Schedulerのスケジュールのコンテキスト属性](https://docs.aws.amazon.com/ja_jp/scheduler/latest/UserGuide/managing-schedule-context-attributes.html)

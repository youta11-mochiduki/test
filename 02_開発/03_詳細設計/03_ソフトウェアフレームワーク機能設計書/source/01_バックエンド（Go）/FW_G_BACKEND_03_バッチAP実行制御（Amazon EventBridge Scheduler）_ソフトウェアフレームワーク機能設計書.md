# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_03：バッチAP実行制御（Amazon EventBridge Scheduler））

## 機能概要

### 概要

起動契機がEventBridge Scheduler、またはS3の配置イベントの場合に、Lambdaで該当のビジネスロジックを実行する一連の制御機能を提供する。

起動契機（スケジュール、イベントパターンなど）の定義は、本機能では取り扱わない。

### 前提条件

前提条件を以下に示す。

- Lambdaの初期化処理（init）でApplicationContextと業務の初期化を行い、mainでlambda.Startを呼び出すこと。セットアップ処理は、コールドスタート時にだけ実行される。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| ジェネリック関数への変換 | SimpleLambdaHandlerGenericFuncAdapter\[T any\](SimpleLambdaHandlerFunc) SimpleLambdaHandlerGenericFunc\[T\] | 汎用ハンドラ※1を実行するSimpleLambdaHandlerFuncを、指定の型パラメータでイベントデータを受け取れるジェネリック関数に変換する。詳細は「[SimpleLambdaHandlerGenericFuncAdapter](#simplelambdahandlergenericfuncadapter)」を参照。 |
| 汎用ハンドラの生成 | SimpleLambdaHandler.Handle(SimpleControllerFunc) SimpleLambdaHandlerFunc | Controller用実行関数を受け取り、汎用ハンドラ※1を返す。詳細は「[SimpleLambdaHandler.Handle](#simplelambdahandlerhandle)」を参照。 |

※1：Amazon API Gateway、Amazon SQS以外のAWSサービスが起動契機の場合は、固有のハンドラではなく、汎用的に扱えるハンドラ（汎用ハンドラ）を利用する。

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 2 | github.com/aws/aws-lambda-go | AWSのLambda機能を使用する。 |

### コンポーネント構成

#### コンポーネント図

バッチAP実行制御（Amazon EventBridge Scheduler）を構成するコンポーネントの相関図を以下に示す。

```mermaid
flowchart TB
    subgraph BL["業務ロジック"]
        Ctl["Controller（業務）"]:::struct
        Svc["Service（業務）"]:::struct
    end

    subgraph FW["ソフトウェアフレームワーク機能（バッチAP実行制御（Amazon EventBridge Scheduler））"]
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

バッチAP実行制御（Amazon EventBridge Scheduler）のコンポーネント一覧を以下に示す。

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | SimpleLambdaHandlerGenericFuncAdapter | 汎用ハンドラ（SimpleLambdaHandlerFunc）を、指定の型パラメータでイベントデータを受け取れるジェネリック関数に変換する。 |
| 2 | SimpleLambdaHandler | 汎用ハンドラを生成する。Controller用実行関数を受け取り、ハンドラ関数を返す。 |
| 3 | HandlerInterceptor | コントローラの開始と終了のログを出力するインタセプタ。詳細は【[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)】を参照。 |
| 4 | input.SchedulerEvent | EventBridge SchedulerのInputの標準の構造体（実行IDなど）。 |
| 5 | IdempotencyManager | 重複実行制御のインタフェース。詳細は【[FW_G_BACKEND_28 重複実行制御](./FW_G_BACKEND_28_重複実行制御_ソフトウェアフレームワーク機能設計書.md)】を参照。 |
| 6 | Logger | ロギングのインタフェース。 |

### 実現方式

#### SimpleLambdaHandlerFuncのシグネチャ

SimpleLambdaHandlerFuncの関数シグネチャを以下に示す。

```golang
func(ctx context.Context, event any) (any, error)
```

引数

- context.Context
    - Lambdaハンドラから受け取るコンテキスト情報。
- any
    - EventBridgeから受信した入力情報。any型で受け取り、EventBridge SchedulerのInputのデータ型（後述のSchedulerEvent）にキャストして利用する。

戻り値

- (any, error)
    - 正常終了の場合
        - 第一戻り値は、処理結果として任意の構造体を返せるが、EventBridgeトリガのバッチでは利用しないため、nilを返す。第二戻り値はnilを返す。
    - エラーの場合
        - 第一戻り値にnil、第二戻り値に発生したエラーを返す。

#### 入力データ

EventBridge Schedulerから受け取る入力データは、EventBridge SchedulerのIaC（CloudFormationまたはCDK）でTarget/Inputに指定した項目と対応する構造体で受け取る。

S3の配置イベントで直接起動する場合は、Lambda SDK標準の `events.S3Event` で受け取る。

実行IDなど、基盤側で定型化する項目は、ソフトウェアフレームワークの標準の構造体（`input.SchedulerEvent`）として定義する。

Inputの例を以下に示す。実行IDとスケジュール時刻には、EventBridge Schedulerのコンテキスト属性を指定する。

```json
{
  "executionId": "<aws.scheduler.execution-id>",
  "scheduledTime": "<aws.scheduler.scheduled-time>"
}
```

```golang
package input

// SchedulerEvent は、EventBridge SchedulerのInputの標準の構造体。
type SchedulerEvent struct {
    ExecutionID   string `json:"executionId"`
    ScheduledTime string `json:"scheduledTime"`
}
```

業務側で、特定のジョブに個別の入力値が必要な場合は、標準の構造体を埋め込んで業務用の構造体を定義する。

```golang
// 業務側で定義
type JBMA010101Input struct {
    // ソフトウェアフレームワークの標準の構造体
    input.SchedulerEvent
    // ジョブJB_M_A0101_01のみ個別に入力で渡す項目
    Param1 string `json:"param1"`
}
```

#### インタセプタについて

インタセプタの詳細は【[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)】を参照。

#### 重複実行の制御

EventBridge Schedulerは、ターゲットの呼び出しが失敗またはタイムアウトした場合にリトライする。このため、同じ実行のイベントが重複して届くことがある。業務APが冪等に作られていない場合、重複して届いたイベントによって同じジョブが二重に実行され、データの二重登録などの誤動作につながるおそれがある。このため、重複実行は、EventBridge Schedulerの実行ID単位で制御する。

重複実行の制御は、【[FW_G_BACKEND_28 重複実行制御](./FW_G_BACKEND_28_重複実行制御_ソフトウェアフレームワーク機能設計書.md)】のIdempotencyManagerを利用する。この実行IDを重複実行防止の冪等キーとする（キー情報は `EB_実行ID`）。

- 同一の実行IDが完了済みで届いた場合は、ビジネスロジックを実行せずnilを返す。処理中に届いた場合は、重複制御がエラー（DuplicationCheckError）を返し、バッチAPのハンドラがそのエラーを正常終了に変換する。どちらの場合もLambdaは異常終了しないため、EventBridgeによるリトライは起きない。
- 処理中の同一実行IDが届いた場合、先の処理が失敗したときは、その処理のリトライによって実行される。ビジネスロジックがエラーを返した場合は、重複チェック用データが削除されるため、リトライで実行できる。
- 成功後に手動で再実行する場合は、新しいイベントとして扱う。このため、重複とはみなさず、ビジネスロジックを実行する。

#### 再実行

- 再実行は、ビジネスロジックを最初から実行するリランのみとする。本機能は1つのLambdaで実行するため、途中からの再開（リスタート）には対応しない。

## 機能詳細

### API仕様

本機能のAPI仕様を以下に示す。インタセプタのAPI仕様は【[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)】を参照。

#### SimpleLambdaHandlerGenericFuncAdapter

汎用ハンドラ※1を実行するSimpleLambdaHandlerFuncを、指定の型パラメータでイベントデータを受け取れるジェネリック関数に変換する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| 型パラメータ | T | 要 | イベントデータの型（例：input.SchedulerEvent）。 |
| ハンドラ関数 | SimpleLambdaHandlerFunc | 要 | 汎用ハンドラ※1を表す関数。SimpleLambdaHandler.Handleで生成する。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| ジェネリック関数 | SimpleLambdaHandlerGenericFunc\[T\] | 型パラメータの型でイベントデータを受け取る関数。lambda.Startに渡す。 |

##### 処理ロジック

1. 型パラメータの型で受け取ったイベントデータを、ハンドラ関数に渡して実行するジェネリック関数を返す。

##### 例外

なし。

#### SimpleLambdaHandler.Handle

Controller用実行関数を受け取り、汎用ハンドラ※1を返す。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| Controller用実行関数 | SimpleControllerFunc | 要 | インタセプタ（SimpleHandle）を介したコントローラの関数。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| ハンドラ関数 | SimpleLambdaHandlerFunc | 汎用ハンドラ※1を表す関数（「[SimpleLambdaHandlerFuncのシグネチャ](#simplelambdahandlerfuncのシグネチャ)」を参照）。 |

##### 処理ロジック

1. SimpleLambdaHandlerFuncを生成して返す。生成したハンドラは、呼び出しごとに手順2〜3を行う。
2. Controller用実行関数を呼び出す。
3. Controller用実行関数が重複エラー（DuplicationCheckError）を返した場合は、正常終了に変換する（「[重複実行の制御](#重複実行の制御)」を参照）。

##### 例外

| No | 発生条件 | 扱い |
| --- | --- | --- |
| 1 | Controller用実行関数が重複エラー（DuplicationCheckError）を返した | エラーとせず、正常終了に変換する。第一戻り値には `duplication_check` フラグを返す。 |
| 2 | Controller用実行関数が重複エラー以外のエラーを返した | エラーを第二戻り値で返す。 |
| 3 | パニックが発生した | 回復してエラーログを出力し、エラーを第二戻り値で返す。 |

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。

なし。

AWS SDK共通の設定は、【[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)】の「プロパティ／環境変数」を参照。

## 利用例

本機能の利用例を以下に示す。

### 初期化処理（メイン）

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

- （1） 必要なパッケージをインポートする。
- （2） 各種コンポーネントを読み込む。
- （3） 読み込んだコンポーネントをもとに業務の初期化処理を実行する。
- （4） バッチAP実行制御用のハンドラ関数を作成する。
- （5） （4）で作成したハンドラ関数でLambdaを開始する。

### 初期化処理（ビジネスロジック）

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

- （1） ビジネスロジックを初期化する。
- （2） コントローラを初期化する。
- （3） ハンドラインタセプタを取得する。<br>インタセプタの詳細は【[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)】を参照。

### コントローラ

```golang
package controller

// (1) インポート
import (
    "context"
    "errors"

    customerrors "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/handler/input"
)

// TodoSimpleController は、Todo業務のControllerのインタフェース。
type TodoSimpleController interface {
    // Execute は、EventBridge Schedulerから受け取った入力でバッチ処理を実行する。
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
        return nil, customerrors.NewSystemError(errors.New("input is nil"), message.E_EX_9003)
    }

    event, ok := in.(input.SchedulerEvent)
    if !ok {
        return nil, customerrors.NewSystemError(errors.New("input is invalid"), message.E_EX_9003)
    }

    // 実行IDをログに出力
    handler.SetLogInfo(c.log, ctx, handler.EVENT_ID, event.ExecutionID)

    // ProcessIdempotencyの引数としてidsを渡す
    // idsは、重複チェックのキーとして使用する
    // idsは、トリガとなるAWSサービス名を含むリソース名と実行IDで構成すること
    // AWSサービス名（例：EB）を含めているのは、重複チェックで使用するテーブルが複数のAWSサービスで共有されるため
    // (2) 重複チェック
    // EventBridge Schedulerがトリガでも重複実行は起こり得るため、重複実行制御を入れる必要がある。
    // 重複エラーは、バッチAPのハンドラが正常終了に変換するため、ここでは変換しない（FW_G_BACKEND_28）。
    _, err := c.idempotencyManager.ProcessIdempotency(func() (any, error) {
        // (3) サービスの呼び出し
        return c.doService(ctx, event)
    }, "EB", event.ExecutionID)

    return nil, err
}

// doService は、サービスを実行する。
func (c *todoSimpleControllerImpl) doService(ctx context.Context, event input.SchedulerEvent) (any, error) {
    // omitted
}
```

- （1） 必要なパッケージをインポートする。
- （2） 重複チェックを実行する。重複エラーは、ハンドラが正常終了に変換する。
- （3） サービスを呼び出して実行する。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

- EventBridge SchedulerのIaC（CloudFormationまたはCDK）で、Target/Inputに実行ID（`<aws.scheduler.execution-id>`）を渡すこと。実行IDは、重複実行制御のキーとして利用するため、必ず指定すること。
- スケジュール時刻（`<aws.scheduler.scheduled-time>`）も、Target/Inputに指定すること。障害発生時に、どのスケジュールの呼び出しかを特定するために用いる。
- 参考: [AWS CloudFormation の AWS::Scheduler::Schedule（Target.Input）](https://docs.aws.amazon.com/ja_jp/AWSCloudFormation/latest/TemplateReference/aws-properties-scheduler-schedule-target.html#cfn-scheduler-schedule-target-input)、[EventBridge Schedulerのスケジュールのコンテキスト属性](https://docs.aws.amazon.com/ja_jp/scheduler/latest/UserGuide/managing-schedule-context-attributes.html)

### 利用するDBテーブル

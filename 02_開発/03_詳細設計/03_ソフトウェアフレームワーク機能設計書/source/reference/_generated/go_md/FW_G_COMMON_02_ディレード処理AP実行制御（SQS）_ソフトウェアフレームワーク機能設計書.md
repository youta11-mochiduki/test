# ソフトウェアフレームワーク機能設計書（FW_G_COMMON_02：ディレード処理AP実行制御（SQS））

## 機能概要

### 概要

起動契機がSQSの場合に、ディレードのオンラインAP（同期処理部分）から、バッチAP（非同期処理部分）へ依頼されたジョブがないか定期的にキューを監視し、メッセージを受信したらLambdaで該当のビジネスロジックを実行し応答を返却する一連の制御機能を提供する。

### 前提条件

前提条件を以下に示す。

- ソフトウェアフレームワークのセットアップ  
  Lambdaへのリクエストを契機に機能（メイン）の初期化処理が呼ばれ、メイン処理が実行される。  
  初期化処理ではソフトウェアフレームワーク、ビジネスロジックのセットアップ処理を呼び出すこと。  
  また、セットアップ処理はコールドスタート時のみ呼び出される。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 2 | github.com/aws/aws-lambda-go | AWSのLambda機能を使用する。 |
| 3 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### コンポーネント

#### コンポーネント図

コンポーネント図を以下に示す。

オンラインAP実行制御（API Gateway）参照。

#### コンポーネント一覧

オンラインAP実行制御（API Gateway）参照。

## 機能詳細

### API仕様

ディレード処理AP実行制御（SQS）機能のAPI仕様を以下に示す。

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Handle | SQSトリガのLambdaのハンドラを実行する。 | 引数 | AsyncControllerFunc | 非同期処理のController | - |
| 1 | Handle | SQSトリガのLambdaのハンドラを実行する。 | 戻値 | SQSTriggeredLambdaHandlerFunc | SQSトリガのLambdaのハンドラ | - |

### プロパティ

本機能で使用するプロパティを以下に示す。

なし。

### インタセプタについて

オンラインAP実行制御（API Gateway）参照。

## 使用例

使用例を以下に示す。

初期化処理（main.go）

```golang

import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/component"
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/handler"

    "github.com/aws/aws-lambda-go/lambda"
)

var lambdaHandler handler.SQSTriggeredLambdaHandlerFunc

// 業務の初期化処理
func init() {

    // ApplicationContextの作成（1）
    ac := component.NewApplicationContext()

    // 業務の初期化処理実行（2）
    asyncControllerFunc := initBiz(ac)
    
    // ハンドラ関数の作成（3）
    asyncLambdaHandler := ac.GetAsyncLambdaHandler()
    lambdaHandler = asyncLambdaHandler.Handle(asyncControllerFunc)
}

// Main関数
func main() {
    // ディレード用Lambdaハンドラ関数で開始（4）
    lambda.Start(lambdaHandler)
}
```

- （1） 各種コンポーネントを読み込む。
- （2） 読み込んだコンポーネントを元に業務の初期化処理を実行する。
- （3） ディレード処理AP実行制御（SQS）用のハンドラ関数を作成する。
- （4） （3）で作成したハンドラ関数でLambdaを開始する。

初期化処理（init_biz.go）

```golang
func initBiz(ac component.ApplicationContext) handler.AsyncControllerFunc {
    // omitted

    // ビジネスロジックの作成（1）
    sampleService := service.New(ac.GetLogger(), ac.GetApConfig(), sampleRepositoryDB)

    // コントローラの作成（2）
    sampleController := controller.New(ac.GetLogger(), ac.GetTransactionManager(), ac.GetIdempotencyManager(), sampleService)

    // ハンドラインタセプタの作成（3）
    interceptor := ac.GetInterceptor()

    // ハンドラインタセプタ経由でコントローラの関数を呼び出し
    return interceptor.AsyncHandle(sampleController.RegisterAllAsync)
}
```

- （1） ビジネスロジックの初期化。
- （2） コントローラの初期化。
- （3） ハンドラインタセプタの取得。<br>インタセプタの詳細は「オンラインAP実行制御（API Gateway）」を参照。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

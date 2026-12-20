# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_07：リトライ制御）

## 機能概要

### 概要

システム内の別のノード（DB、ファイル、他サービス）へのアクセスや、他システムのサービスを呼び出す際、一時的な障害発生により応答がなかった場合にも、一定回数のリトライを実施し、極力業務継続を試み、可用性を向上するための機能を提供する。

本機能は以下の2種類のリトライを対象とする。

- HTTP通信のリトライ（【[FW_G_BACKEND_17 HTTPクライアント](./FW_G_BACKEND_17_HTTPクライアント_ソフトウェアフレームワーク機能設計書.md)】で実施）
- AWS SDKによるAWSサービス呼び出しのリトライ（AWS SDK for Go v2の標準のリトライ機能を使用）

AWS SDKのリトライはSDKに標準で組み込まれているため、業務開発者が独自に実装する必要はない。

RDB（PostgreSQL）へのアクセスのリトライは本機能の対象外とする。トランザクションの競合の判定はビジネスロジックで【[FW_G_BACKEND_13 DBアクセス制御（RDB）](./FW_G_BACKEND_13_DBアクセス制御（RDB）_ソフトウェアフレームワーク機能設計書.md)】の判定関数（IsTransactionConflict）を使って行う。

### 前提条件

なし。

### API一覧

本機能は独自のAPIを提供しない。HTTP通信のリトライは【[FW_G_BACKEND_17 HTTPクライアント](./FW_G_BACKEND_17_HTTPクライアント_ソフトウェアフレームワーク機能設計書.md)】のAPIで行い、AWS SDKのリトライはAWS SDK for Go v2の設定で行う（「[API仕様](#api仕様)」を参照）。

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/aws/aws-sdk-go-v2 | AWSの公式のSDK。各種AWSサービスを操作する機能や、標準のリトライ機能を提供する。 |

### コンポーネント構成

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
        subgraph SDKHTTP["sdkhttpclient"]
            SdkHttpClient["sdkhttpclient"]:::struct
        end
    end

    subgraph OSS["OSS"]
        direction TB
        SDK["github.com/aws/aws-sdk-go-v2"]:::struct
    end

    subgraph LEG["凡例"]
        direction TB
        LegIf("インタフェース"):::iface
        LegSt["構造体"]:::struct
    end

    Biz --- SDK
    SDK --- SdkHttpClient

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style FW fill:#ffffff,stroke:#000000
```

※本機能は独自のコンポーネントを持たない。sdkhttpclientは、AWS SDKのクライアントを作成する際に利用する、ソフトウェアフレームワーク機能の共通のコンポーネントである。

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | sdkhttpclient | AWS SDKの各クライアントが共通で使うHTTPクライアント。接続タイムアウトを設定する。 |
| 3 | github.com/aws/aws-sdk-go-v2 | AWSの公式のSDK。標準のリトライ機能を提供する。 |

### 実現方式

AWS SDK for Go v2のリトライ機能を使用する。AWS SDKのクライアントには標準のリトライ設定が施されているため、追加の実装は行わない。

#### リトライ戦略

AWS SDK for Go v2のリトライ戦略には「standard」と「adaptive」がある（adaptiveは実験的な機能）。AWSでは「standard」の利用を推奨しているため、本機能では「standard」を使用する。利用する際は、環境変数AWS_RETRY_MODEで明示的に指定する（「[プロパティ／環境変数](#プロパティ環境変数)」を参照）。

#### リトライ対象となるエラー

AWS SDKはすべてのエラーを無条件にリトライせず、以下の条件に基づいて判定する。

- HTTPステータスコードが500、502、503、504であること（サーバ側の一時的な障害）
- スロットリング（リクエスト過多）を示すエラーであること
- 接続失敗、タイムアウト等の一時的な通信障害であること

判定の詳細はAWS SDK for Go v2のソースコードおよび公式ドキュメントを参照すること。

#### 試行回数とバックオフ

- 最大試行回数（初回試行を含む）は環境変数AWS_MAX_ATTEMPTSで明示的に指定する（「[プロパティ／環境変数](#プロパティ環境変数)」を参照）。
- リトライの間隔は指数関数的に増加し、ランダム性（ジッタ）を加える。これにより、対向サーバへの負荷を軽減し、スロットリングを抑止する。

#### タイムアウト設定

AWSサービスへの初回接続時は、接続の初期化処理（DNS解決、TCP接続の確立、TLSハンドシェイク、認証情報の取得）でタイムアウトが発生しやすい。そのため、AWS SDKが利用するHTTPクライアント（sdkhttpclient）のコネクションタイムアウトを設定する。コネクションタイムアウトはプロパティY00_HTTPCLIENTCONFIG_DIALERTIMEOUTで指定し、既定値は2000ミリ秒とする（「[プロパティ／環境変数](#プロパティ環境変数)」を参照）。

#### 標準機能で対応できないリトライ

AWS SDK、HTTPクライアント、実行基盤（SQSの再受信）の標準のリトライで対応できないリトライは、業務で個別に実装する。

- RDB（PostgreSQL）のトランザクションの競合はビジネスロジックがIsTransactionConflictで判定し、扱いを決める（「[概要](#概要)」を参照）。
- HTTP通信で、レスポンスボディの内容をもとにリトライの要否を判断する場合は、【[FW_G_BACKEND_17 HTTPクライアント](./FW_G_BACKEND_17_HTTPクライアント_ソフトウェアフレームワーク機能設計書.md)】のRegisterResponseHandlerで判定用の関数を登録する。

#### 二重更新・多重リトライの防止

リトライによる二重更新と多重リトライを、次のとおり防止する（【処理方式設計書】7.6 リトライ方式）。

- 二重更新の防止
  - 更新系の処理は冪等であることを確認できる場合に限りリトライする。HTTP通信の更新系（POSTなど）は既定ではタイムアウト後のリトライを行わない。冪等であると業務が判断した場合に限り、RetryPolicyでリトライを指定する（【[FW_G_BACKEND_17 HTTPクライアント](./FW_G_BACKEND_17_HTTPクライアント_ソフトウェアフレームワーク機能設計書.md)】を参照）。
  - SQS、EventBridgeから起動するLambdaの再実行による二重更新は、【[FW_G_BACKEND_28 重複実行制御](./FW_G_BACKEND_28_重複実行制御_ソフトウェアフレームワーク機能設計書.md)】で防止する。
- 多重リトライの防止
  - AWS SDK、HTTPクライアント、実行基盤（SQSの再受信）のリトライが重なると、試行回数が掛け合わされて増える。そのため、SDKとフレームワークの標準のリトライを優先して利用する。
  - 業務で個別にリトライを実装する場合は、AWS SDKとHTTPクライアントのリトライと重ねないよう、リトライを行う層を1つに限る。
  - SQSから起動するLambdaでは、Lambdaの中で長時間待機してリトライを繰り返さない。メッセージ単位の再受信とDLQを基本とする。

## 機能詳細

### API仕様

リトライ制御のAPI仕様を以下に示す。

- HTTP通信のリトライの仕様については【[FW_G_BACKEND_17 HTTPクライアント](./FW_G_BACKEND_17_HTTPクライアント_ソフトウェアフレームワーク機能設計書.md)】を参照すること。
- AWS SDKのリトライの仕様については以下を参照すること。  
  <https://docs.aws.amazon.com/ja_jp/sdkref/latest/guide/feature-retry-behavior.html>
- リトライ戦略（standard）と最大試行回数は、環境変数（AWS_RETRY_MODE、AWS_MAX_ATTEMPTS）で指定する（「[プロパティ／環境変数](#プロパティ環境変数)」を参照）。指定方法の詳細はAWS SDK for Go v2の公式ドキュメントを参照すること。

### プロパティ／環境変数

本機能で使用するプロパティと環境変数を以下に示す。環境変数はLambda関数の環境変数として設定する。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| AWS_RETRY_MODE（リトライ戦略） | 要 | AWS SDKのリトライ戦略。standardを指定する。 | standard（AWS SDK for Go v2の既定値） | 取得元：環境変数 |
| AWS_MAX_ATTEMPTS（最大試行回数） | 要 | AWS SDKの最大試行回数（初回試行を含む）。3を指定する。 | 3（AWS SDK for Go v2の既定値） | 取得元：環境変数 |
| Y00_HTTPCLIENTCONFIG_DIALERTIMEOUT（AWS SDK接続タイムアウト（ミリ秒）） | 不要 | AWS SDKの各クライアントが共通で使うHTTPクライアントの、接続確立のタイムアウト（ミリ秒）。 | 2000 | 取得元：AppConfig |

## 利用例

AWS SDKのリトライは、AWS SDKのAPIを呼び出す際に適用される。HTTP通信のリトライは【[FW_G_BACKEND_17 HTTPクライアント](./FW_G_BACKEND_17_HTTPクライアント_ソフトウェアフレームワーク機能設計書.md)】で実施する。

そのため、業務開発者がリトライ制御を実装する必要はない。リトライの仕様については【[FW_G_BACKEND_17 HTTPクライアント](./FW_G_BACKEND_17_HTTPクライアント_ソフトウェアフレームワーク機能設計書.md)】とAWS SDKのドキュメントを参照すること。

### コードでリトライ設定を指定する場合

業務でAWS SDKのクライアントを作成し、リトライ設定をコードで指定する場合の例を以下に示す。コードで指定した値は環境変数の値より優先される。

```golang
package main

import (
    "context"

    "github.com/aws/aws-sdk-go-v2/aws"
    "github.com/aws/aws-sdk-go-v2/config"
)

func loadAWSConfig(ctx context.Context) (aws.Config, error) {
    return config.LoadDefaultConfig(ctx,
        config.WithRetryMode(aws.RetryModeStandard), // (1) リトライ戦略（standard）
        config.WithRetryMaxAttempts(3),              // (2) 最大試行回数（初回試行を含む）
    )
}
```

- （1） リトライ戦略にstandardを指定する。
- （2） 最大試行回数（初回試行を含む）を指定する。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

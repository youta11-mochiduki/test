# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_12：SDKリトライ）

## 機能概要

### 概要

各クラウドサービスとアプリケーションの連携においては、一時的なネットワークの遅延やサービスの障害により、リクエストが失敗する場合がある。

リトライ処理を設けることにより、一時的なエラーに対しての対処を可能とする。

Javaアプリケーションからクラウドサービスを操作する場合、各クラウドサービスベンダから提供されている公式のSDK（Software Development Kit）を使用する。

基本的に、クラウドサービスに対するリトライ処理実装は、公式のSDKに含まれている為、利用者が独自に実装せずともリトライ処理を利用することが可能である。

そのため、利用者は特に意識する必要はない。

SDK標準のリトライ処理では、予め設定されたリトライ対象のステータスコードや例外に基づいて、リトライ処理が実施される。

新たにリトライ対象の追加や変更を行う場合は、SDKに搭載されているリトライ設定をカスタマイズして利用する。

### API一覧

SDK標準のリトライ機能を使用するため、独自のAPIは提供しない。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| software.amazon.awssdk | AWSの公式のSDK<br>各種AWSサービスを操作する機能やリトライ機能などが利用可能 |

### コンポーネント構成

AWS SDK for Java 2.xのコンポーネント構成に準ずる。

### 実現方式

AWS SDK for Java 2.xのリトライ処理を使用する。各AWSサービスのクライアントごとに標準のリトライ設定が施されている為、追加の設定は行わない。

また、標準でExponential Backoffに対応しており、頻繁なリクエストによる対向サーバーへの負荷の軽減や、スロットリングの抑止が可能となる。

AWS SDKのリトライ仕様については[AWS SDK公式デベロッパーズガイド](https://docs.aws.amazon.com/ja_jp/sdk-for-java/latest/developer-guide/retry-strategy.html)を参照のこと。

#### リトライ設定

AWS SDKの再試行戦略は、「標準再試行戦略」と「レガシー再試行戦略」がある。

AWSでは、「標準再試行戦略」の利用を推奨していることから、本ソフトウェアフレームワークの機能では、「標準再試行戦略」を使用する。

##### リトライ戦略

###### レガシー再試行戦略

AWS SDK for Java .2xのデフォルトの再試行戦略は「レガシー再試行戦略」である。

「レガシー再試行戦略」の方針を下表に示す。詳細は、[AWS SDKのドキュメント](https://docs.aws.amazon.com/sdk-for-java/latest/developer-guide/retry-strategy.html)の「Summary: Comparison of retry strategy default values」の「Legacy」を参照のこと。

| AWS<br>サービス | 最大試行回数<br>(※) | バックオフ戦略 | バックオフ戦略 | スロットリング<br>バックオフ戦略 | スロットリング<br>バックオフ戦略 |
| --- | --- | --- | --- | --- | --- |
| AWS<br>サービス | 最大試行回数<br>(※) | 初期遅延時間(秒) | 最大遅延時間(秒) | 初期遅延時間(秒) | 最大遅延時間(秒) |
| DynamoDB | 9 | 0.025 | 20 | 0.5 | 20 |
| その他のサービス | 4 | 0.1 | 20 | 0.5 | 20 |

（※）最大試行回数＝初回試行1回＋最大リトライ回数

###### 標準再試行戦略

現在は、「標準再試行戦略」（StandardRetryStrategy）の利用が推奨されている。利用には、AWS SDKを利用する際、APIで明示的に再試行戦略を指定する。「標準再試行戦略」について下表に示す。詳細は、[AWS SDKのドキュメント](https://docs.aws.amazon.com/sdk-for-java/latest/developer-guide/retry-strategy.html)の「Summary: Comparison of retry strategy default values」の「Standard」を参照のこと。

| AWS<br>サービス | 最大試行回数<br>(※) | バックオフ戦略 | バックオフ戦略 | スロットリング<br>バックオフ戦略 | スロットリング<br>バックオフ戦略 |
| --- | --- | --- | --- | --- | --- |
| AWS<br>サービス | 最大試行回数<br>(※) | 初期遅延時間(秒) | 最大遅延時間(秒) | 初期遅延時間(秒) | 最大遅延時間(秒) |
| DynamoDB | 9 | 0.025 | 20 | 1 | 20 |
| その他のサービス | 3 | 0.1 | 20 | 1 | 20 |

（※）最大試行回数＝初回試行1回＋最大リトライ回数

本システムでは現状利用していないが、DynamoDBに関しては、レガシー再試行戦略と同様、上の表のとおり他のサービスと異なる設定値となる。これは、[AWSのデベロッパーガイド](https://docs.aws.amazon.com/ja_jp/sdk-for-java/latest/developer-guide/examples-dynamodb.html?utm_source=chatgpt.com#ddb-configuration-setup)によると、DynamoDBの分散特性および一時的なキャパシティ制限に対処するためである。ただし、「[3.1](#api仕様)[API仕様](#api仕様)」に記載の通り、コードで標準再試行戦略を指定した場合には、その他サービスと同じ設定値となる。

##### リトライ対象となる例外

AWS SDKでは、全ての例外を無条件でリトライするわけではなく、下記条件に基づいてリトライする。AWSのサービスから返答されたエラー（software.amazon.awssdk.core.exception.SdkServiceExceptionの継承クラス）、接続失敗・ソケット切断などの一時的な通信障害（IOExceptionなど）といったリトライ可能な例外かを判定し、選択したリトライ戦略にもとづく遅延時間、最大試行回数などの設定値に従ってリトライ処理される。

- 例外がSdkServiceException継承クラスの場合

以下のいずれかの条件に一致すること

※詳細は、[software.amazon.awssdk.core.internal.retry.SdkDefaultRetryStrategyクラス](https://github.com/aws/aws-sdk-java-v2/blob/master/core/sdk-core/src/main/java/software/amazon/awssdk/core/internal/retry/SdkDefaultRetryStrategy.java)のconfigureメソッド内で指定している条件判定メソッド（retryOnRetryableExceptionメソッドなど）や、SdkServiceExceptionを継承した基底クラスである[software.amazon.awssdk.awscore.exception. AwsServiceException](https://github.com/aws/aws-sdk-java-v2/blob/master/core/aws-core/src/main/java/software/amazon/awssdk/awscore/exception/AwsServiceException.java)クラスのソースコードを参照すること。

- HTTPステータスコードが以下のいずれかであること（SdkDefaultRetryStrategy \#retryOnStatusCodesメソッド）

  - 500(INTERNAL_SERVER_ERROR)

  - 502(BAD_GATEWAY)

  - 503(SERVICE_UNAVAILABLE)

  - 504(GATEWAY_TIMEOUT)

- リトライ可能な例外（SdkDefaultRetryStrategy \#retryOnRetryableExceptionメソッド）

  - SdkServiceException#isRetryableExceptionメソッドがtrueを返却することを指す

  - SdkServiceException#isRetryableExceptionメソッドのデフォルトはfalse

  - リトライ可能とする例外は、SdkServiceExceptionの具象クラスにてオーバーライドし、個別にtrueを返却している

- システム間の時刻のズレの可能性がある例外（SdkDefaultRetryStrategy \#retryOnClockSkewExceptionメソッド）

  - SdkServiceException#isClockSkewExceptionメソッドがtrueを返却することを指す

  - 通常、AwsServiceExceptionクラスを継承しているため、いずれかに一致することで判定される

    - AWSのエラーコードが指定のもの

      - AWS指定のエラーコードについては、[AWS CLIのドキュメント](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-retries.html#cli-usage-retries-modes-standard.title)、および[software.amazon.awssdk.awscore.internal.AwsErrorCodeクラス](https://github.com/aws/aws-sdk-java-v2/blob/master/core/aws-core/src/main/java/software/amazon/awssdk/awscore/internal/AwsErrorCode.java)のソースコードを参照のこと

    - HTTPステータスコードが401(UNAUTHORIZED)か403(FORDIDDEN)

- スロットリング例外（SdkDefaultRetryStrategy \#retryOnThrottlingConditionメソッド）

  - SdkServiceException#isThrottlingExceptionメソッドがtrueを返却することを指す

  - 通常、AwsServiceExceptionクラスを継承しているため、いずれかに一致することを判定される

    - HTTPステータスコード409(CONFLICT)

    - AWSのエラーコードが指定のものであること

      - AWS指定のエラーコードについては、[AWS CLIのドキュメント](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-retries.html#cli-usage-retries-modes-standard.title)、および[software.amazon.awssdk.awscore.internal.AwsErrorCodeクラス](https://github.com/aws/aws-sdk-java-v2/blob/master/core/aws-core/src/main/java/software/amazon/awssdk/awscore/internal/AwsErrorCode.java)のソースコードを参照のこと

<!-- -->

- 例外がSdkServiceException継承クラス以外の場合

  - スローされた例外または原因例外が以下のいずれかであること

※対象例外の詳細は、[SdkDefaultRetryStrategy.java](https://github.com/aws/aws-sdk-java-v2/blob/master/core/sdk-core/src/main/java/software/amazon/awssdk/core/internal/retry/SdkDefaultRetryStrategy.java)と[SdkDefaultRetrySetting.java](https://github.com/aws/aws-sdk-java-v2/blob/master/core/sdk-core/src/main/java/software/amazon/awssdk/core/internal/retry/SdkDefaultRetrySetting.java)のRETRYABLE_EXCEPTIONSを参照すること。

- software.amazon.awssdk.core.exception.ApiCallAttemptTimeoutException

- software.amazon.awssdk.core.exception.RetryableException

- java.io.UncheckedIOException

- java.io.IOException

#### タイムアウト設定

##### HTTPクライアント設定

SDKクライアントには、SQSClientやS3AsyncClient などのサービスクライアントによるAPIタイムアウトと、SDKクライアントが内部的に利用するHTTPクライアントによるタイムアウトの２種類がある。

AWSサービスへの初回接続時は、HTTPクライアントによる接続の初期化処理（DNS解決、TCP接続の確立、TLSハンドシェイク、クレデンシャルの取得）によってタイムアウトが発生しやすくなることから、本ソフトウェアフレームワークではHTTPクライアントのコネクションタイムアウトを設定する。

各SDKクライアントのリトライ設定を個別に指定できるようにするため、ベストプラクティスに従い、SQSClientのような同期クライアントAPIの場合はデフォルトの[ApacheベースのHTTPクライアント](https://docs.aws.amazon.com/ja_jp/sdk-for-java/latest/developer-guide/http-configuration-apache.html#http-apache-config)のインスタンス、S3AsyncClientのような非同期クライアントAPIの場合は[NettyベースのHTTPクライアント](https://docs.aws.amazon.com/ja_jp/sdk-for-java/latest/developer-guide/http-configuration-netty.html#http-netty-config)のインスタンスを、各サービスクライアント専用に作成し、コネクションタイムアウト値を設定するようにする。

タイムアウトについての詳細は[AWS SDKのタイムアウトのガイド](https://docs.aws.amazon.com/ja_jp/sdk-for-java/latest/developer-guide/timeouts.html)を参照すること。

## 機能詳細

### API仕様

なし。

再試行戦略の指定については、[AWS SDK公式デベロッパーズガイド](https://docs.aws.amazon.com/ja_jp/sdk-for-java/latest/developer-guide/retry-strategy.html#retry-strategies-specify)を参照のこと。

なお、本システムでは現状使用していないがDynamoDBの再試行戦略の指定については注意が必要である。

システムプロパティ（Javaコマンドの-Dオプション）やOS環境変数（AWS_RETRY_MODE）を用いて、standardに変更しても、StandardRetryStrategyが使われるようになるが、DynamoDBの最大試行回数（maxAttempt）は3回ではなく、レガシーと同様DynamoDbRetryPolicyに基づき9回（初回試行1回+リトライ回数8回）、バックオフ戦略での初期遅延時間が100ミリ秒ではなく25ミリ秒の設定値で優先される。

DynamoDbClient client = DynamoDbClient.builder()

.overrideConfiguration(o -\> o.retryStrategy(RetryMode.STANDARD))

.build();

一方、以下のようにコードで指定すると、DynamoDbRetryPolicyではなくStandardRetryStrategy（最大試行回数3回、初期遅延時間100ミリ秒）が優先されるので挙動が違うことに注意すること。

### プロパティ／環境変数

なし。

## 利用例

なし。

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

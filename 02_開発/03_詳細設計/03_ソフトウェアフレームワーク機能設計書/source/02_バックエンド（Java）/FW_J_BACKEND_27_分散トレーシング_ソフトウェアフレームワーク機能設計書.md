# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_27：分散トレーシング）

## 機能概要

### 概要

本機能では、どのサービスで障害が起きたのか、また、ボトルネックになっている箇所の特定作業を容易にするため、サービス間のやり取りやクラウドのリソースとのやり取りをトレースする機能を提供する。

本機能は、以下の2つの仕組みで構成する。

- ログへのTraceIDおよびSpanIDの付与
  - サービス間のやり取りをトレースし、ログにTraceIDおよびSpanIDを付与することで障害解析を容易にする。
- AWS X-Rayによるトレースの可視化
  - サービス間のやり取りやクラウドのリソースとのやり取りを、AWS X-Ray（以下、X-Rayと呼ぶ）により可視化する。

本システムでは、サービス間のログの紐づけのために、TraceIDとSpanIDを使用する。

それぞれの役割を以下に示す。

- TraceID

  - システム全体にわたるリクエストを一意に識別するID

  - システム全体のサービス間のログを紐づけるために使用する。

- SpanID

  - トレース内の1つの処理単位（機能や操作）を一意に識別するID。

  - 各処理単位のログを識別・紐づけるために使用する。

具体的に、どのようにTraceIDやSpanIDが割り振られるかについて、[Micrometer Tracing公式ガイド](https://docs.micrometer.io/tracing/reference/glossary.html)を参照されたい。

また、TraceIDを含むログ出力について、「FW_J_COMMON_06 ロギング」を使用することで、自動的にTraceID、SpanIDが出力される。

X-Rayへのトレースデータの送信は、AWS Distro for OpenTelemetry（以下、ADOTと呼ぶ）が提供するJavaエージェントを用いて行う。詳細は[トレースデータの送信](#トレースデータの送信)を参照されたい。

### API一覧

本機能では独自のAPIを提供しない。

- ログへのTraceID・SpanIDの付与は、Spring Boot ActuatorとMicrometer Tracingにより自動的に行われる。詳細は[Spring Bootの公式ドキュメント](https://docs.spring.io/spring-boot/reference/actuator/tracing.html)を参照のこと。
- X-Rayへのトレースデータの送信は、ADOTが提供するJavaエージェントを用いることで、アプリケーションの修正なく自動計測される。詳細は[ADOTのドキュメント](https://aws-otel.github.io/docs/introduction)を参照のこと。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| io.micrometer:micrometer-tracing-bridge-brave | Brave Tracerに対応した、分散トレーシング用のライブラリ |
| org.springframework.boot:spring-boot-starter-actuator | アプリケーションのヘルスチェック、メトリクスの収集、環境情報の取得が可能なライブラリ |
| org.springframework.boot:spring-boot-starter-zipkin | OpenZipkin Braveを使用したトレースを自動的に伝播するライブラリ |
| aws-opentelemetry-agent.jar | AWS Distro for OpenTelemetry Auto-Instrumentation Java Agentのjarファイル<br>AWS SDKやフレームワークからテレメトリをキャプチャするエージェントを起動する |

### コンポーネント構成

なし。

### 実現方式

分散トレーシング用のTraceIDおよびSpanIDを含むログを出力するため、Micrometer TracingおよびSpring Boot Actuatorを使用し、これを実現する。

トレースを収集して視覚化するには、トレースバックエンドとしてZipkinやOpenTelemetryが利用されるが、本システムではAWSのX-Rayを使用するため、これらのトレースバックエンドは利用しない。Micrometer Tracingによるトレース情報は、あくまでログのトレース用途として使用する。

X-Rayへのトレースの送信については、[トレースデータの送信](#トレースデータの送信)を参照のこと。

#### トレースの伝搬

サービス間のトレースの伝搬について、B3プロトコルまたはW3C Trace Contextの規約に則り、HTTPヘッダーにTraceIDやSpanIDを含めることにより、これらが伝搬される。

Micrometer Tracingのデフォルト設定では、W3C Trace Contextが使用される。

W3C Trace Contextでは、HTTPヘッダー内のtraceparentにTraceIDおよびSpanIDが含まれる。

これらはMicrometer Tracingを使用することにより自動的に伝搬することが可能となるが、本機能が利用できない場合、別途、W3C Trace Contextに対応したトレーシングライブラリを使用することにより、本機能を利用したアプリケーションとの連携が行える。

また、Micrometer Tracingでは、HTTPヘッダーに含まれるTraceIDおよびSpanIDをMDCに格納することで、これらが自動的にログに出力されるため、利用者がトレースの伝搬について意識する必要はない。

#### HTTPクライアント

本システム内のアプリケーションにリクエストを送信する際、分散トレーシングを実現するために、HTTPヘッダーにTraceIDおよびSpanIDを含める必要がある。

しかし、ソフトウェアフレームワークが提供する「FW_J_COMMON_11 HTTPクライアント」を利用することで、利用者がこれらの設定を意識することなくトレーシングが自動的に行われる。

#### トレースデータの送信

Amazon ECSでADOTを使用する場合、アプリケーション用のコンテナとは別に、アプリケーション（下図左側のコンテナ）からJava Agentを通じて送信されたトレースデータを収集し、X-Rayに連携するADOT Collectorのサイドカーコンテナ（下図右側のコンテナ）が必要となる。

また、サイドカーコンテナを作成するために、ECSのタスク定義に設定の追加が必要となる。

設定内容については、[システム基盤とのインタフェース](#システム基盤とのインタフェース)を参照されたい。

![](images/FW_J_COMMON_29/image1.png)

*Mermaid版（元画像を手作業で再現した参考図。）:*

```mermaid
flowchart LR
    subgraph AWS["AWS Cloud"]
        subgraph ECS["ECS"]
            subgraph Service["ECS Service"]
                subgraph Task["ECS Task"]
                    agent("ADOT Auto-Instrumentation Java Agent")
                    app["app-container"]
                    adot["aws-adot-container"]
                end
            end
        end
        xray["X-Ray"]
    end
    agent -.->|java agentとして利用| app
    app -->|トレースデータ| adot
    adot -->|トレースデータ| xray
```

デフォルトでは、X-Rayのトレースデータだけでなく、CloudWatchへメトリクスデータが転送される。

本機能では現時点での必要性がないことから、X-Rayのみとしてメトリクスの転送は使用しないように無効化する。

## 機能詳細

### API仕様

本機能では独自のAPIを提供しない。

### プロパティ／環境変数

本機能で使用するプロパティについて、「FW_J_COMMON_08 プロパティ管理」の機能を利用し、Spring Bootのプロパティにより設定する。

設定項目を以下に示す。

なお、このほかにも、Spring Bootのトレースに関するプロパティを利用可能である。

下表に記載している以外のプロパティについては[Spring Bootの公式ドキュメント](https://docs.spring.io/spring-boot/appendix/application-properties/index.html)を参照されたい。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| management.tracing.export.zipkin.enabled | - | false<br>※AWSのX-Rayを使用するため、Zipkinへのレポート出力は無効化する。 | true | OpenZipkin BraveのトレースをZipkinに出力する。 |

application.ymlの設定例を以下に示す。

```yaml
management:
  tracing:
    export:
      zipkin:
        enabled: false
```

本機能で利用する環境変数は、Dockerfileまたはタスク定義にて設定する。

変更の容易性の為、環境変数をタスク定義で設定する方針とする。

環境変数の詳細は[アプリケーションコンテナの設定](#アプリケーションコンテナの設定)を参照されたい。

## 利用例

### ログ出力

「FW_J_COMMON_06 ロギング」を利用することにより、分散トレーシングに対応したログを出力することが可能となる。

ロギング機能の利用方法は「FW_J_COMMON_06 ロギング」の設計書を確認のこと。

### Java Agentの有効化

Dockerfileにて設定を記載することで本機能が有効となる。

通常は、サンプルAPの各プロジェクトに含まれるDockerfileを利用すればよいが、参考として以下に設定方法を示す。

詳細は[公式ドキュメントのDockerでのエージェントの実行方法](https://aws-otel.github.io/docs/getting-started/java-sdk/auto-instr#running-the-agent-in-docker)を参照されたい。

aws-opentelemetry-agent.jarを取得する記載例（最新版を取得する場合）を以下に示す。

```dockerfile
ADD https://github.com/aws-observability/aws-otel-java-instrumentation/releases/latest/download/aws-opentelemetry-agent.jar /opt/aws-opentelemetry-agent.jar
```

なお、aws-opentelemetry-agent.jarのバージョンを固定化した運用にする場合は、特定のバージョンのURLを指定して取得する。

バージョンを固定化した場合の記載例を以下に示す。

```dockerfile
ADD https://github.com/aws-observability/aws-otel-java-instrumentation/releases/download/v1.33.0/aws-opentelemetry-agent.jar /opt/aws-opentelemetry-agent.jar
```

- javaagentオプションの指定

ADOTのエージェントを有効化し自動計測するには、Javaコマンド実行時に-javaagentオプションを指定する。

なお、本システムでは、JAVA_TOOL_OPTIONS環境変数の値は、SSMパラメータストアを用いて外部から設定できるようにする利用方法を想定しているが、ECSタスク定義やAWS Batchジョブ定義でのJAVA_TOOL_OPTIONS環境変数に含めることで、ADOTのエージェントの有効化をAPの外側から設定できる。

```text
JAVA_TOOL_OPTIONS=-javaagent:/opt/aws-opentelemetry-agent.jar
```

## その他

### システム基盤とのインタフェース

#### ADOT Collectorコンテナの設定

ECSとX-Rayを連携するため、ADOT Collectorをサイドカーコンテナとして起動する。

ADOT Collectorを使用するためのタスク定義やIAMポリシーの設定が必要となる。

ADOT CollectorのDockerイメージの取得、タスク定義でのADOTのサイドカーコンテナの設定、IAMの設定は、[ADOT Collectorの設定方法](https://aws-otel.github.io/docs/setup/ecs)を参照し、システム基盤Gの主導で行う。

また、タスク定義の内容については、[ECS CloudFormationテンプレート](https://aws-otel.github.io/docs/setup/ecs/cfn-for-ecs-fargate)を参考にできる。

なお、タスク定義中のコンテナ定義の「Command」プロパティで、--configを指定しADOT Collectorの既定の動作設定ファイルを選択できる。

通常、デフォルト向けに使用する「/etc/ecs/ecs-default-config.yaml」を指定すると、Agentから送信されたX-RayのトレースとCloudWatchメトリックスを収集し転送する。

本システムでは、X-Rayのみを対象とするため、「/etc/ecs/ecs-xray.yaml」を設定する。

CloudFormationの設定例（抜粋）を以下に示す。

```yaml
XXXServiceECSTaskDefinition:
  Type: AWS::ECS::TaskDefinition
  Properties:
    ContainerDefinitions:
      - Name: aws-collector
        Image: <ADOT CollectorのDockerイメージ>
        Command:
          - "--config=/etc/ecs/ecs-xray.yaml"
```

#### アプリケーションコンテナのDockerfileの設定

アプリケーションコンテナ側で動作するJava Agentの設定をOS環境変数で設定する。

ECSタスク定義やAWS Batchのジョブ定義のOS環境変数でも設定することが可能であるが、通常、変更不要の為、Dockerfile内のOS環境変数で設定する。

以下に設定する必要のあるOS環境変数を示す。

- OTEL_PROPAGATORS

プロパゲーター（伝搬方法）を指定する。

「xray」のみを指定する設定とする。

```text
OTEL_PROPAGATORS=xray
```

#### アプリケーションコンテナの設定

アプリケーションコンテナ側で動作するJava Agentの設定をOS環境変数で設定する。

アプリケーションのDockerfile内でも設定することが可能であるが、変更の容易性の為、ECSタスク定義やAWS Batchのジョブ定義のOS環境変数で設定する。

以下に設定する必要のあるOS環境変数を示す。

- OTEL_RESOURCE_ATTRIBUTES

サービス名および名前空間名を指定する。「service.name=サービス名（AP名等指定）,service.namespace=名前空間名」で指定する。

- OTEL_LOGS_EXPORTER

ログのエクスポート先を指定する。本機能ではログの転送を使用しないため、「none」を指定する。

- OTEL_METRICS_EXPORTER

メトリクスのエクスポート先を指定する。本機能ではメトリクスの転送を使用しないため、「none」を指定する。

設定例：

```text
OTEL_RESOURCE_ATTRIBUTES=service.name=sample-app,service.namespace=sample-service
OTEL_LOGS_EXPORTER=none
OTEL_METRICS_EXPORTER=none
```

なお、例えば、Agent側ではログやメトリックスの転送が有効化されているのに、ADOT Collector側がX-Rayのトレースの転送のみ受信可能な状態になっている等、アプリケーションコンテナ側のExporterの設定（OTEL_LOGS_EXPORTER、OTEL_METRICS_EXPORTER）と、ADOT Collectorコンテナ側の--config設定によるレシーバの設定の整合性が取れていないと、エラーや警告ログが発生するので、注意すること。

上記以外の設定については、デフォルト値を採用する。

他の設定値は[OpenTelemetryの公式ドキュメント](https://opentelemetry.io/docs/specs/otel/configuration/sdk-environment-variables/)を参照のこと。

### 利用するDBテーブル

なし。

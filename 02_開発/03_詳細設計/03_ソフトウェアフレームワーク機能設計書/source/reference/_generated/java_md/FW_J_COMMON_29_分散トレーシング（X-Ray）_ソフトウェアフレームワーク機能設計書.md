# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_29：分散トレーシング（X-Ray））

## 機能概要

### 概要

本機能では、どのサービスで障害が起きたのか、また、ボトルネックになっている箇所の特定作業を容易にするため、サービス間のやり取りやクラウドのリソースとのやり取りをトレースし、AWS X-Ray（以下、X-Rayと呼ぶ）による可視化を行う機能を提供する。

### API一覧

本機能は、AWS Distro for Open Telemetry（以下、ADOTと呼ぶ）が提供するJavaエージェントを用いることで、アプリケーションでの修正なく自動計測される。このため、独自のAPIを提供しない。

詳細は、[ADOTのドキュメントを参照](https://aws-otel.github.io/docs/introduction)のこと。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| aws-opentelemetry-agent.jar | AWS Distro for OpenTelemetry Auto-Instrumentation Java Agentのjarファイル<br>AWS SDKやフレームワークからテレメトリをキャプチャするエージェントを起動する |

### コンポーネント構成

なし。

### 実現方式

ADOTを使用して、トレースデータを X-Ray に送信することで可視化を行う。

Java Agentを使用し自動計測する仕組みにより、アプリケーションのコードを変更することなく、トレースデータをX-Rayに送信することが可能となる。

#### トレースデータの送信

Amazon ECSでADOTを使用する場合、アプリケーション用のコンテナとは別に、アプリケーション（下図左側のコンテナ）からJava Agentを通じて送信されたトレースデータを収集し、X-Rayに連携するADOT Collectorのサイドカーコンテナ（下図右側のコンテナ）が必要となる。

また、サイドカーコンテナを作成するために、ECSのタスク定義に設定の追加が必要となる。

設定内容については、[システム基盤とのインタフェース](#システム基盤とのインタフェース)を参照されたい。

![](images/FW_J_COMMON_29/image1.png)

デフォルトでは、X-Rayのトレースデータだけでなく、CloudWatchへメトリクスデータが転送される。

本機能では現時点での必要性がないことから、X-Rayのみとしてメトリクスの転送は使用しないように無効化する。

## 機能詳細

### API仕様

本機能では独自のAPIを提供しない。

### プロパティ／環境変数

本機能で利用するプロパティ／環境変数は、Dockerfileまたはタスク定義にて設定する。

変更の容易性の為、環境変数をタスク定義で設定する方針とする。

環境変数の詳細は[アプリケーションコンテナの設定](#アプリケーションコンテナのdockerfileの設定)を参照されたい。

## 利用例

Dockerfileにて設定を記載することで本機能が有効となる。

通常は、サンプルAPの各プロジェクトに含まれるDockerfileを利用すればよいが、参考として以下に設定方法を示す。

詳細は[公式ドキュメントのDockerでのエージェントの実行方法](https://aws-otel.github.io/docs/getting-started/java-sdk/auto-instr#running-the-agent-in-docker)を参照されたい。

\# aws-opentelemetry-agent.jarをダウンロードし取得

ADD https://github.com/aws-observability/aws-otel-java-instrumentation/releases/latest/download/aws-opentelemetry-agent.jar /opt/aws-opentelemetry-agent.jar

Dockerfileの記載例

\# aws-opentelemetry-agent.jarの取得

ADD https://github.com/aws-observability/aws-otel-java-instrumentation/releases/download/**<u>v1.33.0</u>**/aws-opentelemetry-agent.jar /opt/aws-opentelemetry-agent.jar

なお、aws-opentelemetry-agent.jarのバージョンを固定化した運用にする場合は、特定のバージョンにしたURLにして取得する。

- javaagentオプションの指定

ADOTのエージェントを有効化し自動計測するには、Javaコマンド実行時に-javaagentオプションを指定する。

なお、本システムでは、JAVA_TOOL_OPTIONS環境変数の値は、SSMパラメータストアを用いて外部から設定できるようにする利用方法を想定しているが、ECSタスク定義やAWS Batchジョブ定義でのJAVA_TOOL_OPTIONS環境変数に含めることで、ADOTのエージェントの有効化をAPの外側から設定できる。

\# javaagentオプションの指定

JAVA_TOOL_OPTIONS=-javaagent:/opt/aws-opentelemetry-agent.jar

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

・・・

XXXServiceECSTaskDefinition:

Type: AWS::ECS::TaskDefinition

Properties:

ContainerDefinitions:

\- Name: aws-collector

Image: ・・・　※ADOT　CollectorのDokcerイメージを指定

Command:

\- "--config=/etc/ecs/ecs-xray.yaml"

CloudFormationの設定例

#### アプリケーションコンテナのDockerfileの設定

アプリケーションコンテナ側で動作するJava Agentの設定をOS環境変数で設定する。

ECSタスク定義やAWS Batchのジョブ定義のOS環境変数でも設定することが可能であるが、通常、変更不要の為、Dockerfile内のOS環境変数で設定する。

以下に設定する必要のあるOS環境変数を示す。

- OTEL_PROPAGATORS

プロパゲーター（伝搬方法）を指定する。

\#「xray」のサンプリングのみとする設定

OTEL_PROPAGATORS=xray

設定例：

#### アプリケーションコンテナの設定

アプリケーションコンテナ側で動作するJava Agentの設定をOS環境変数で設定する。

アプリケーションのDockerfile内でも設定することが可能であるが、変更の容易性の為、ECSタスク定義やAWS Batchのジョブ定義のOS環境変数で設定する。

以下に設定する必要のあるOS環境変数を示す。

- OTEL_RESOURCE_ATTRIBUTES

サービス名および名前空間名を指定する。

\#「service.name=サービス名（AP名等指定）,service.namespace=名前空間名」で指定

OTEL_RESOURCE_ATTRIBUTES=service.name=sample-app,service.namespace=sample-service

設定例：

- OTEL_LOGS_EXPORTER

ログのエクスポート先を指定する。

本機能ではログの転送を使用しない為、「none」を指定する。

設定例：

OTEL_LOGS_EXPORTER=none

- OTEL_METRICS_EXPORTER

メトリクスのエクスポート先を指定する。

本機能ではメトリクスの転送を使用しない為、「none」を指定する。

設定例：

OTEL_METRICS_EXPORTER=none

なお、例えば、Agent側ではログやメトリックスの転送が有効化されているのに、ADOT Collector側がX-Rayのトレースの転送のみ受信可能な状態になっている等、アプリケーションコンテナ側のExporterの設定（OTEL_LOGS_EXPORTER、OTEL_METRICS_EXPORTER）と、ADOT Collectorコンテナ側の--config設定によるレシーバの設定の整合性が取れていないと、エラーや警告ログが発生するので、注意すること。

上記以外の設定については、デフォルト値を採用する。

他の設定値は[OpenTelemetryの公式ドキュメント](https://opentelemetry.io/docs/specs/otel/configuration/sdk-environment-variables/)を参照のこと。

### 利用するDBテーブル

なし。

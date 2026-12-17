# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_33：ヘルスチェック）

## 機能概要

### 概要

本機能では、ロードバランサ、またはコンテナオーケストレータからアプリケーションの死活監視を行うためのヘルスチェック処理のエンドポイントを提供する。

ヘルスチェックとは、アプリケーションの状態を定期的に確認し、正常に動作しているかをチェックする仕組みのことである。

ヘルスチェックを行い、適切にクラウドサービスと連携することで、ヘルスチェックが失敗した場合のコンテナの再起動やサービスのデタッチを迅速かつ自動的に行うことが可能となる。

### API一覧

Spring Boot Actuatorの機能を使用するため、独自のAPIの提供は行わない。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot: spring-boot-starter-actuator | Spring Boot アプリケーションに運用支援機能を簡単に追加するためのスターターパッケージ、アプリケーションの監視やメトリクス収集、ヘルスチェックなどの機能を提供する |

### コンポーネント構成

なし。

### 実現方式

Spring BootのSpring Boot Actuatorを利用してヘルスチェック機能を実現する。

Spring Boot Actuatorは、アプリケーションの監視やメトリクス収集、さらにはアプリケーションの制御を可能にする機能を提供するモジュールである。

Spring Boot Actuatorには複数のエンドポイントが用意されており、Healthエンドポイント（/actuator/health）を使用することでアプリケーションのヘルスチェックが可能である。

#### Spring Boot Actuatorの設定

#####  Spring Boot Actuatorの導入（Mavenの場合）

Spring Boot Actuatorを

\<dependency\>

\<groupId\>org.springframework.boot\</groupId\>

\<artifactId\>spring-boot-starter-actuator\</artifactId\>

\</dependency\>

利用するため、pom.xmlに以下の依存関係を追加する。

#####  Spring Boot Actuatorのエンドポイント公開設定

Spring Boot Actuatorの依存関係を追加することにより、ヘルスチェックのエンドポイント（/actuator/health）が自動的に公開されるため、利用者側で追加の設定は必要ない。

ただし、アプリケーション機能とSpring Boot Actuator管理機能のパスを明示的に区別するためにapplication.yamlにパスを設定することが可能である。設定方法は[ベースパスの設定](#ベースパスの設定)を参照されたい。

#### リソースのヘルスチェック

Spring Boot Actuatorでは、アプリケーションが利用するリソースに対してヘルスチェックを行うHealthIndicatorが自動的に構成される。

自動でヘルスチェックの対象となるリソースは以下の通りである。

なお、以下のインジケータを使用したヘルスチェックは、Spring Frameworkから提供されているライブラリや所定のライブラリを利用し、依存関係として追加した場合に有効となる。

| インジケータ | 説明 |
| --- | --- |
| CassandraDriverHealthIndicator | Cassandraデータベースが稼働しているか確認する |
| CouchbaseHealthIndicator | Couchbaseクラスタが稼働しているか確認する |
| DataSourceHealthIndicator | DataSourceの接続が確立しているか確認する |
| DiskSpaceHealthIndicator | ディスク容量が不足していないか確認する |
| ElasticsearchRestClientHealthIndicator | Elasticsearchクラスタが稼働しているか確認する |
| HazelcastHealthIndicator | Hazelcast サーバが稼働しているか確認する |
| JmsHealthIndicator | JMSブローカが稼働しているか確認する |
| LdapHealthIndicator | LDAP サーバが稼働しているか確認する |
| MailHealthIndicator | メールサーバが稼働しているか確認する |
| MongoHealthIndicator | MongoDBが稼働しているか確認する |
| Neo4jHealthIndicator | Neo4jサーバが稼働しているか確認する |
| PingHealthIndicator | 常にUPで応答する |
| RabbitHealthIndicator | Rabbitサーバが稼働しているか確認する |
| DataRedisHealthIndicator | Redisサーバが稼働しているか確認する |
| SslHealthIndicator | SSL 証明書が正常であるか確認する |

また、カスタムインジケータを作成することで、独自にチェック処理を追加することが可能であるが、本設計書では割愛する。

詳細な内容については、[Auto-configured HealthIndicators](https://docs.spring.io/spring-boot/reference/actuator/endpoints.html#actuator.endpoints.health.auto-configured-health-indicators)を参照されたい。

## 機能詳細

### API仕様

なし。

### プロパティ／環境変数

本機能で使用するプロパティは、設定ファイル（application.yml）に記載する。

SpringBoot Actuatorで使用されるプロパティの詳細は [Actuator Properties](https://docs.spring.io/spring-boot/appendix/application-properties/index.html#appendix.application-properties.actuator)を参照のこと。

基本的には、Auto Configurationで必要な設定が行われるため、独自に設定を行う必要はないが、代表的な設定項目について以下に示す。

#### ベースパスの設定

アプリケーションの機能とSpring Boot Actuatorの管理機能のパスを明示的に区別する場合、「management.endpoints.web.base-path」プロパティを設定する。

Spring Boot Actuatorのヘルスチェックのエンドポイントは、デフォルトでは「http://localhost:8080/actuator/health」として公開される。

application.ymlの「management.endpoints.web.base-path」に独自のパスを指定することで、「http://localhost:8080/{指定したパス}/health」として公開することが可能である。

management:

endpoints:

web:

base-path: /management

discovery:

enabled: false

endpoint:

health:

show-details: ALWAYS

また、「management.endpoint.health.show-details」にALWAYSを設定することにより、ヘルスチェックの詳細情報を出力することが可能となる。

#### エンドポイントの公開

デフォルトでは、Healthエンドポイントのみが HTTP および JMX 経由で公開される。

エンドポイントには、セキュリティ上、攻撃のヒントとなるシステムの内部情報が含まれているため、使用するエンドポイントのみを公開することが推奨される。

本機能ではHealthエンドポイントのみを使用するため、デフォルトの設定を利用する。

また、不要な情報公開をさけるため、エンドポイントのディスカバリページ（/actuator）も無効にすることを推奨する。無効にする場合は「management.endpoints.web.discovery.enabled」プロパティを「false」にする。

## 利用例

なし。

## その他

### システム基盤とのインタフェース

ロードバランサやECSとSpring Bootアプリケーションが連携してヘルスチェックを実現するためには、複数のレイヤーで適切な設定が必要となる。

#### ヘルスチェック用のエンドポイント

HealthエンドポイントのURLのパスは、「/actuator/health」である。

また、本機能にて返却されるステータスコード及びレスポンスボディは以下の通りである。

- レスポンスステータス

| ヘルスチェック処理結果 | ステータスコード |
| --- | --- |
| 正常                   | 200              |
| 異常                   | 503              |

{“status”: “UP”}

レスポンスボディ（正常）

{“status”: “DOWN”}

レスポンスボディ（異常）

また、application.ymlの「management.endpoint.health.show-details」プロパティまたは「management.endpoint.health.show-components」プロパティを有効にした場合、以下のように詳細な情報を出力することが可能となる。

```
{
“status”: “UP”,
“details”: {
“redis”: {
“status”: “UP”,
“details”: {
“version”: “3.2.100”
}
},
“db”: {
“status”: “UP”,
“details”: {
“dataSource”: {
“status”: “UP”,
“database”: “PostgreSQL”
}
}
…
```
レスポンスボディ（詳細の出力を有効にした場合）

| レスポンス項目 | レスポンス内容 |
| --- | --- |
| status | ヘルスチェック結果。全体の結果を表す。 |
| db | ヘルスチェック対象の個別名称を表す。 |
| db:status | ヘルスチェック対象の個別ステータスを表す。 |
| db:details | 同一階層のこれ以降の項目は個別の情報を表す。出力される項目は使用するインジケータによって異なる。 |

#### ECSタスクの設定

ECSタスク定義を作成する際、コンテナヘルスチェックを設定可能である。

詳細は、[ECSのドキュメント](https://docs.aws.amazon.com/ja_jp/AmazonECS/latest/developerguide/task_definition_parameters.html#container_definition_healthcheck)を参照のこと。

タスク定義での

```
{
"healthCheck": {
"command": \["CMD-SHELL", "curl -f http://localhost:8080/actuator/health \|\| exit 1"\],
"interval": 30,
"timeout": 5,
"retries": 3,
"startPeriod": 60
}
}
```

設定例

#### ECSサービスの設定

ロードバランサの設定をするとともに、サービス側でもECSのヘルスチェック関連の設定（猶予期間）等のパラメータを調整する。

詳細は[ECSのドキュメント](https://docs.aws.amazon.com/ja_jp/AmazonECS/latest/developerguide/service_definition_parameters.html)を参照のこと。

#### Application Load Balancer (ALB) の設定

ALBがターゲットグループへのヘルスチェックを送信するよう、ヘルスチェックパスへのHealthエンドポイントの設定、ヘルスチェックに関する時間間隔の設定を行う。

詳細は[AWS Application Load Balancer](https://docs.aws.amazon.com/ja_jp/elasticloadbalancing/latest/application/target-group-health-checks.html) についてのドキュメントを参照。

### 利用するDBテーブル

なし。

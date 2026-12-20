# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_32：メトリクス転送）

## 機能概要

### 概要

本機能は、Javaアプリケーションの稼働状況を継続的に監視するため、JVM及びアプリケーションのメトリクスを収集し、Amazon CloudWatchへ転送する機能を提供する。

本機能は、以下の方針で構成する。

- AWSの標準メトリクスを優先する
  - ECSのCPU使用率及びメモリ使用率は、Amazon ECSの標準メトリクスで監視する。本機能では重複して送信しない。
- アプリケーションで計測が必要な項目を送信する
  - JVMのヒープ使用量、GC停止時間、スレッド数、HTTPリクエスト数、DB接続プールの状態、MyBatisのSQL実行時間、業務固有の指標等をMicrometerで計測し、CloudWatchのカスタムメトリクスとして送信する。
  - 計測値は、必要に応じてアプリケーションログにも出力する（ローカル確認用）。
- 計測と送信は、Spring Boot ActuatorおよびMicrometerを利用する。

### API一覧

本機能は独自のAPIを提供しない。

- 計測値の確認
  - Actuatorのエンドポイント（`/actuator/metrics`）で計測値を確認できる。本番環境では公開しない（「プロパティ／環境変数」を参照）。
- 業務固有の計測
  - `MeterRegistry`（Micrometer）を注入し、`Counter`、`Timer`等を登録する（「利用例」を参照）。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot:spring-boot-starter-actuator | 計測値の収集、JVM・Tomcat・DB接続プール等の標準メトリクスの登録、Actuatorエンドポイントを提供する。 |
| io.micrometer:micrometer-core | 計測API（MeterRegistry、Counter、Timer、Gauge）を提供する。 |
| io.micrometer:micrometer-registry-cloudwatch2 | Micrometerの計測値をCloudWatchのメトリクス形式に変換し、送信する（CloudWatchMeterRegistry）。 |
| io.awspring.cloud:spring-cloud-aws-starter-metrics | Spring Cloud for AWSによるCloudWatchクライアント（CloudWatchAsyncClient）の構成を提供する。 |
| org.mybatis.spring.boot:mybatis-spring-boot-starter | MyBatisの実行処理（Executor）にInterceptorを登録する。MyBatisの計測（MybatisObservation）の前提となる。 |

#### 依存関係の追加（pom.xml）

yysk-fw-common の pom.xml に対する依存関係の追加は、以下のとおり。

| groupId | artifactId | 区分 | 備考 |
| --- | --- | --- | --- |
| org.springframework.boot | spring-boot-starter-actuator | 既存 | 参照元の pom.xml に定義済み。 |
| org.mybatis.spring.boot | mybatis-spring-boot-starter | 既存 | 参照元の pom.xml に定義済み。 |
| io.micrometer | micrometer-registry-cloudwatch2 | 新規追加 | CloudWatchMeterRegistry を提供する。 |
| io.awspring.cloud | spring-cloud-aws-starter-metrics | 新規追加 | CloudWatchAsyncClient を提供する。 |

新規追加の2件は、以下の項目を検証したうえで、バージョンを決定する。

- Spring Cloud AWS のバージョンは、本プロジェクトの Spring Boot（4.1.x）との互換性を確認する。
- Spring Boot の自動構成（`management.cloudwatch.metrics.export.*`）により、CloudWatchMeterRegistry が作成されること。
- 自動構成が利用する CloudWatchAsyncClient を、spring-cloud-aws-starter-metrics が提供すること。
- micrometer-registry-cloudwatch2 のバージョンが、Spring Boot の管理するバージョンと整合すること。

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

```mermaid
flowchart LR

    classDef lib fill:#D9D9D9,stroke:#000000,color:#000000
    classDef impl fill:#FFC000,stroke:#000000,color:#000000
    classDef biz fill:#A9D18E,stroke:#000000,color:#000000


    subgraph MAIN[" "]
        direction LR
        subgraph gyomu["業務プロジェクト"]
            ServiceImpl["(ServiceImpl)"]:::biz
        end
        subgraph micrometer["Micrometer"]
            MR["MeterRegistry"]:::lib
            OR["ObservationRegistry"]:::lib
            CWR["CloudWatchMeterRegistry"]:::lib
            LMR["LoggingMeterRegistry"]:::lib
        end
        subgraph actuator["Spring Boot Actuator"]
            BINDERS["MeterBinder（JVM・プロセス・Tomcat・DB接続プール等）"]:::lib
        end
        subgraph fw["ソフトウェアフレームワーク"]
            CT["MetricsConfig（MeterFilter：共通タグ）"]:::impl
            MYB["MybatisObservation"]:::impl
        end
        subgraph mybatis["MyBatis"]
            EXE["Executor"]:::lib
        end
        subgraph awssdk["AWS SDK for Java 2.x"]
            CWC["CloudWatchAsyncClient"]:::lib
        end
        CW[("Amazon CloudWatch")]:::lib

        ServiceImpl --> MR
        ServiceImpl --> EXE
        BINDERS --> MR
        CT --> MR
        EXE --> MYB
        MYB --> OR
        OR --> MR
        MR --> CWR
        MR --> LMR
        CWR --> CWC
        CWC --> CW
    end

    subgraph LEGEND["凡例"]
        direction LR
        L1["ソフトウェアフレームワーク（ライブラリ利用）"]:::lib
        L2["ソフトウェアフレームワーク（実装）"]:::impl
        L3["業務コンポーネント（実装）"]:::biz
    end

    MAIN ~~~ LEGEND
    classDef invisible fill:transparent,stroke:transparent,color:transparent;
    class MAIN invisible

```

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| 業務PJ | ServiceImpl | 業務固有のメトリクス（Counter、Timer等）を登録する業務コンポーネント。 |
| io.micrometer.core.instrument | MeterRegistry | 計測値を保持し、登録された各レジストリへ出力する。 |
| io.micrometer.observation | ObservationRegistry | MyBatisの計測（Observation）を受け付け、Micrometerのハンドラを介してMeterRegistryへ記録する。 |
| io.micrometer.core.instrument.logging | LoggingMeterRegistry | 計測値をアプリケーションログに出力する。`kenpoapp.metrics.logging.enabled` が `true` の場合のみ作成する。 |
| io.micrometer.cloudwatch2 | CloudWatchMeterRegistry | 計測値をCloudWatchのメトリクス形式に変換し、CloudWatchへ送信する。Spring Bootの自動構成により作成する（独自のBeanは作成しない）。 |
| io.micrometer.core.instrument.config | MeterFilter | 全てのレジストリに共通タグ等を適用する。Spring BootがMeterFilterのBeanを自動的に適用する。 |
| org.springframework.boot.actuate.autoconfigure.metrics | MeterBinder | JVM、プロセス、Tomcat、DB接続プール等の標準の計測を登録する。 |
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.metrics | MetricsConfig | 共通タグ（`kenpoapp.metrics.common-tags`）のMeterFilter、LoggingMeterRegistry、MybatisObservationのBeanを定義する。各Beanは、対応する設定が`true`の場合のみ作成する。 |
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.metrics | MybatisObservation | MyBatisのExecutorの実行（update、query、queryCursor）を傍受し、SQLの実行時間を計測する（MyBatisのInterceptor）。 |
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.metrics | MetricsProperties | `kenpoapp.metrics` 配下の設定値を保持する。 |
| software.amazon.awssdk.services.cloudwatch | CloudWatchAsyncClient | CloudWatchへのメトリクスの送信（PutMetricData）を行う。 |

### 実現方式

#### 送信対象のメトリクス

Actuatorの標準メトリクスのうち、以下のプレフィックスのみを送信対象とする。送信対象を絞ることで、CloudWatchの料金（カスタムメトリクス数およびAPIリクエスト数）を抑える。

| 区分 | 主なメトリクス名（プレフィックス） | 内容 |
| --- | --- | --- |
| JVM | `jvm.*` | ヒープ使用量、GC回数・停止時間、スレッド数、クラスロード数等 |
| プロセス | `process.*` | プロセスのCPU使用率、稼働時間等 |
| Webサーバ（Tomcat） | `tomcat.*` | Tomcatのスレッド数、セッション数等 |
| HTTPリクエスト | `http.*` | `http.server.requests`（リクエスト数、処理時間、ステータス別件数） |
| DB接続プール | `hikaricp.*` | HikariCPの接続数、待機数、取得時間（DB接続プールを利用する場合） |
| MyBatis | `mybatis.*` | SQLの実行件数、実行時間（MybatisObservation）。既定の計測名は`mybatis.query`。 |
| 業務固有 | `kenpoapp.*` | 業務コードがMeterRegistryで登録した計測値 |

- 全メトリクスを無効化したうえで、上記のプレフィックスのみを有効化する（`management.metrics.enable.all=false`）。
- この絞り込みは、LoggingMeterRegistryへの出力にも適用される。
- ECSのCPU使用率、メモリ使用率は、ECSの標準メトリクスで監視するため、本機能では送信しない。
- Tomcatのメトリクスは、`server.tomcat.mbeanregistry.enabled=true`を設定した場合に取得できる。

#### ディメンション（共通タグ）

全てのメトリクスに、以下の共通タグ（ディメンション）を付与する。既定値は以下の2件とする。

| タグ名 | 設定元（環境変数） | 内容の例 |
| --- | --- | --- |
| application | KENPOAPP_APP_NAME | AP名（例：sample-ap） |
| environment | KENPOAPP_ENV_NAME | 環境名（例：dev、stg、prod） |

- ECSタスクIDは共通タグに含めない。タスクの起動ごとに値が変わるため、メトリクスの数が際限なく増えるためである。
- 業務固有のタグには、取り得る値が限られるもの（区分値、列挙値等）のみを用いる。IDやURLの実値など、値の種類が多いものはタグに使用しない。
- MyBatisの計測には、`id`（マッパーのステートメントID）と`type`（SQLの種別）のタグを付与する（「MyBatisの計測」を参照）。

#### 送信方式

- 送信間隔は`management.cloudwatch.metrics.export.step`（既定PT1M）で定める。
- 送信には、Spring Cloud for AWSのCloudWatchAsyncClientを利用する。
- CloudWatchMeterRegistryは、Spring Bootの自動構成（`management.cloudwatch.metrics.export.*`）により作成する。本機能では、CloudWatchMeterRegistryの独自のBeanは作成しない。
- Spring Cloud AWSのバージョンは、Spring Bootとの互換性を検証して決定する（「依存関係の追加（pom.xml）」を参照）。
- 送信に失敗した場合は、Micrometerが監視ログにエラーを出力する。業務処理は中断しない。
- ECSタスクロールに、CloudWatchへの送信権限（`cloudwatch:PutMetricData`）を付与する。

#### ログへの出力（LoggingMeterRegistry）

- `kenpoapp.metrics.logging.enabled`が`true`の場合、計測値を`kenpoapp.metrics.logging.step`間隔（既定値 1m）でアプリケーションログに出力する。
- 既定値は`false`とする。ローカル環境で計測値を確認する場合に有効化する。
- CloudWatchへの送信と同時に動作する。ローカル環境では、`management.cloudwatch.metrics.export.enabled`を`false`にして、ログのみで確認する。

#### MyBatisの計測

- MyBatisのExecutorにおける`update`、`query`、`queryCursor`の実行を、Interceptor（MybatisObservation）で傍受し、実行時間を計測する。
- MybatisObservationはBeanとして登録し、mybatis-spring-boot-starterによりMyBatisに組み込む。
- 計測名は`kenpoapp.metrics.mybatis.name`（既定値 mybatis.query）とする。送信対象とするため、`management.metrics.enable.mybatis`を有効にする。計測名を変更した場合は、`management.metrics.enable`のプレフィックスも合わせて変更する。
- タグは、`id`（マッパーのステートメントID）と`type`（SQLの種別。SELECT、INSERT、UPDATE、DELETE等）の2つとする。いずれも取り得る値の数が限られるため、タグの種類は際限なく増えない。

#### Actuatorエンドポイントの公開範囲

- 本番環境では、`management.endpoints.web.exposure.include`に`health`のみを指定する。計測値を返すエンドポイント（`metrics`等）は、本番環境では公開しない。
- 計測値の確認が必要な場合は、ローカル環境又は開発環境で確認する。

#### 処理の全体像

計測値の送信の流れを以下に示す。

```mermaid
sequenceDiagram
    participant Biz as 業務処理（ServiceImpl）
    participant MB as MyBatis（MybatisObservation）
    participant MR as MeterRegistry
    participant CWR as CloudWatchMeterRegistry
    participant LMR as LoggingMeterRegistry
    participant CWC as CloudWatchAsyncClient
    participant CW as Amazon CloudWatch

    rect rgb(230, 240, 255)
    Note over Biz,MR: 計測（処理の実行時）
    Biz->>MR: Counter.increment（業務件数の加算）
    Biz->>MR: Timer.record（処理時間の記録）
    Biz->>MB: SQLの実行（MyBatis）
    MB->>MR: Timer.record（SQLの実行時間）
    end

    rect rgb(230, 255, 230)
    Note over CWR,CW: 送信（step間隔ごと）
    CWR->>MR: 計測値の取得
    MR-->>CWR: 計測値の一覧
    CWR->>CWC: PutMetricData（名前空間、ディメンション、値）
    CWC->>CW: メトリクスの送信
    MR->>LMR: 計測値の出力（有効時のみ）
    end
```

## 機能詳細

### API仕様

本機能は独自の公開APIを提供しない。業務処理からの計測は、Micrometerの`MeterRegistry`を利用する。

#### 業務固有の計測

##### MeterRegistryへの計測値の登録

###### 事前条件

- `MeterRegistry`がDIコンテナに登録されていること（Spring Boot Actuatorの自動構成による）。
- 計測名は、`kenpoapp.`で始めること（`management.metrics.enable.kenpoapp`の対象とするため）。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 計測名 | name | String | `kenpoapp.`で始める。例：`kenpoapp.order.created` |
| 説明 | description | String | 任意。計測の説明。 |
| タグ | tag | String | 任意。取り得る値が限られる区分値のみを指定する。 |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 計測器 | counter | Counter | 登録された計測器。`increment`で件数を加算する。 |

###### 処理ロジック

1. 計測器の登録\
    Counter.builderで計測名、説明、タグを指定し、`MeterRegistry`に登録する。登録は、計測を行うサービスのコンストラクタで1回行う。

2. 計測値の加算\
    業務処理の中で`Counter.increment()`を呼び出し、件数を加算する。

###### 例外

なし。計測に関する例外は業務処理に伝播させない。

## プロパティ／環境変数

本機能で使用するプロパティについて、「FW_J_BACKEND_11 プロパティ管理」の機能を利用し、Spring Bootのプロパティにより設定する。

設定項目を以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| management.metrics.enable.all | - | true/false | true | 全メトリクスの有効化。本機能では`false`とし、必要なプレフィックスのみを有効化する。 |
| management.metrics.enable.jvm | - | true/false | - | JVMのメトリクス（`jvm.*`）を送信する。 |
| management.metrics.enable.process | - | true/false | - | プロセスのメトリクス（`process.*`）を送信する。 |
| management.metrics.enable.tomcat | - | true/false | - | Tomcatのメトリクス（`tomcat.*`）を送信する。 |
| management.metrics.enable.http | - | true/false | - | HTTPリクエストのメトリクス（`http.*`）を送信する。 |
| management.metrics.enable.hikaricp | - | true/false | - | DB接続プールのメトリクス（`hikaricp.*`）を送信する。 |
| management.metrics.enable.mybatis | - | true/false | - | MyBatisのメトリクス（`mybatis.*`）を送信する。 |
| management.metrics.enable.kenpoapp | - | true/false | - | 業務固有のメトリクス（`kenpoapp.*`）を送信する。 |
| management.cloudwatch.metrics.export.enabled | - | true/false | true | CloudWatchへの送信の有効化。ローカル環境では`false`とする。 |
| management.cloudwatch.metrics.export.namespace | ○（有効時） | 名前空間（例：KenpoApp/SampleAp） | なし | CloudWatchの名前空間。 |
| management.cloudwatch.metrics.export.step | - | Duration（例：PT1M） | PT1M | 送信間隔。 |
| management.endpoints.web.exposure.include | - | health（本番環境）、health,metrics（ローカル環境） | health | Actuatorのエンドポイントの公開範囲。本番環境では、計測値を返すエンドポイントを公開しない。 |
| server.tomcat.mbeanregistry.enabled | - | true/false | false | Tomcatのメトリクスを取得するために`true`とする。 |
| kenpoapp.metrics.common-tags.enabled | - | true/false | false | 共通タグの有効化。`true`の場合、`tags`の設定を全メトリクスに付与する。 |
| kenpoapp.metrics.common-tags.tags[n].key | ○（有効時） | 文字列（例：application） | application、environment | 共通タグ名。 |
| kenpoapp.metrics.common-tags.tags[n].environment-variable | ○（有効時） | 文字列（環境変数名） | KENPOAPP_APP_NAME、KENPOAPP_ENV_NAME | 共通タグの値を取得する環境変数名。環境変数の値が空の場合、そのタグは付与しない。 |
| kenpoapp.metrics.logging.enabled | - | true/false | false | LoggingMeterRegistryの有効化。計測値をアプリケーションログに出力する。 |
| kenpoapp.metrics.logging.step | - | Duration（例：1m） | 1m | ログへの出力間隔。 |
| kenpoapp.metrics.mybatis.enabled | - | true/false | false | MyBatisの計測の有効化。 |
| kenpoapp.metrics.mybatis.name | - | 文字列 | mybatis.query | MyBatisの計測名。変更する場合は、`management.metrics.enable`のプレフィックスも合わせて変更する。 |

application.ymlの設定例を以下に示す。

```yaml
management:
  metrics:
    enable:
      all: false
      jvm: true
      process: true
      tomcat: true
      http: true
      hikaricp: true
      mybatis: true
      kenpoapp: true
  cloudwatch:
    metrics:
      export:
        enabled: true
        namespace: KenpoApp/SampleAp
        step: PT1M
  endpoints:
    web:
      exposure:
        include: health

server:
  tomcat:
    mbeanregistry:
      enabled: true

kenpoapp:
  metrics:
    common-tags:
      enabled: true
      tags:
        - key: application
          environment-variable: KENPOAPP_APP_NAME
        - key: environment
          environment-variable: KENPOAPP_ENV_NAME
    logging:
      enabled: false
      step: 1m
    mybatis:
      enabled: true
      name: mybatis.query
```

ローカル環境の設定例を以下に示す。CloudWatchへの送信を無効化し、計測値をログで確認する。

```yaml
management:
  cloudwatch:
    metrics:
      export:
        enabled: false
  endpoints:
    web:
      exposure:
        include: health,metrics

kenpoapp:
  metrics:
    logging:
      enabled: true
```

## 利用例

業務サービスで、件数を計測する例を以下に示す。

```java
@Service
public class SampleService {

    private final Counter createdCounter;

    public SampleService(MeterRegistry meterRegistry) {
        this.createdCounter = Counter.builder("kenpoapp.sample.created")
                .description("登録された件数")
                .tag("channel", "online")
                .register(meterRegistry);
    }

    public void create() {
        // 業務処理
        createdCounter.increment();
    }
}
```

## その他

### システム基盤とのインタフェース

#### ECSタスクロール

- CloudWatchへの送信権限（`cloudwatch:PutMetricData`）を付与する。

#### 監視とアラーム

- CloudWatchのアラームの設定（閾値、通知先）は、運用設計で定める。
- ECSのCPU使用率及びメモリ使用率のアラームは、ECSの標準メトリクスで設定する。

### 実装時の確認事項

- Spring Cloud AWSとSpring Bootのバージョン互換性を検証する（「依存関係の追加（pom.xml）」を参照）。
- ECSタスク定義に、環境変数（`KENPOAPP_APP_NAME`、`KENPOAPP_ENV_NAME`）を設定する。
- MyBatisの計測名（`kenpoapp.metrics.mybatis.name`）を変更した場合は、`management.metrics.enable`のプレフィックスを合わせる。

### 利用するDBテーブル

なし。

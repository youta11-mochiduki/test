# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_28：分散トレーシング（ログ））

## 機能概要

### 概要

本機能では、どのサービスで障害が起きたのか、また、ボトルネックになっている箇所の特定作業を容易にするため、サービス間のやり取りをトレースし、ログにTraceIDおよびSpanIDを付与することで障害解析を容易にする機能を提供する。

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

### API一覧

Spring Boot ActuatorとMicormater Tracingにより、TraceIDとSpanIDが自動的に付与されるため、独自のAPIは提供しない。

詳細は、[Spring Bootの公式ドキュメント](https://docs.spring.io/spring-boot/reference/actuator/tracing.html)を参照のこと

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| io.micrometer:micrometer-tracing-bridge-brave | Brave Tracerに対応した、分散トレーシング用のライブラリ |
| org.springframework.boot:spring-boot-starter-actuator | アプリケーションのヘルスチェック、メトリクスの収集、環境情報の取得が可能なライブラリ |
| org.springframework.boot:spring-boot-starter-zipkin | OpenZipkin Braveを使用したトレースを自動的に伝播するライブラリ |

### コンポーネント構成

なし。

### 実現方式

分散トレーシング用のTraceIDおよびSpanIDを含むログを出力するため、Micrometer TracingおよびSpring Boot Actuatorを使用し、これを実現する。

トレースを収集して視覚化するには、トレースバックエンドとしてZipkinやOpenTelemetryが利用されるが、本システムではAWSのX-Rayを使用するため、これらは利用せず、あくまでログのトレース用途として使用する。トレースの視覚化については

「FW_J_COMMON_29 分散トレーシング（X-Ray）」機能の設計書を参照のこと。

#### トレースの伝搬

サービス間のトレースの伝搬について、B3プロトコルまたはW3C Trace Contextの規約に則り、HTTPヘッダーにTraceIDやSpanIDを含めることにより、これらが伝搬される。

Micrometer Tracingのデフォルト設定では、W3C Trace Contextが使用される。

W3C Trace Contextでは、HTTPヘッダー内のtraceparentにTraceIDおよびSpanIDが含まれる。

これらはMicrometer Tracingを使用することにより自動的に伝搬することが可能となるが、本機能が利用できない場合、別途、W3C Trace Contextに対応したトレーシングライブラリを使用することにより、本機能を利用したアプリケーションとの連携が行える。

また、Micrometer Tracingでは、HTTPヘッダーに含まれるTraceIDおよびSpanIDをMDCに格納することで、これらが自動的にログに出力されるため、利用者がトレースの伝搬について意識する必要はない。

#### HTTPクライアント

本システム内のアプリケーションにリクエストを送信する際、分散トレーシングを実現するために、HTTPヘッダーにTraceIDおよびSpanIDを含める必要がある。

しかし、ソフトウェアフレームワークが提供する「FW_J_COMMON_11 HTTPクライアント」を利用することで、利用者がこれらの設定を意識することなくトレーシングが自動的に行われる。

## 機能詳細

### API仕様

本機能では独自のAPIを提供しない。

### プロパティ／環境変数

本機能で使用するプロパティについて、「FW_J_COMMON_08_プロパティ管理」の機能を利用し、Spring Bootのプロパティにより設定する。

設定項目を以下に示す。

なお、このほかにも、Spring Bootのトレースに関するプロパティを利用可能である。

下表に記載している以外のプロパティについては[Spring Bootの公式ドキュメント](https://docs.spring.io/spring-boot/appendix/application-properties/index.html)を参照されたい。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
|  | - | false<br>※AWSのX-Rayを使用するため、Zipkinへのレポート出力は無効化する。 | true | OpenZipkin BraveのトレースをZipkinに出力する。 |

application.ymlの設定例を以下に示す。

```
management:
  tracing:
    export:
      zipkin:
        enabled: false
```

## 利用例

「FW_J_COMMON_06　ロギング」を利用することにより、分散トレーシングに対応したログを出力することが可能となる。

ロギング機能の利用方法は「FW_J_COMMON_06　ロギング」の設計書を確認のこと。

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

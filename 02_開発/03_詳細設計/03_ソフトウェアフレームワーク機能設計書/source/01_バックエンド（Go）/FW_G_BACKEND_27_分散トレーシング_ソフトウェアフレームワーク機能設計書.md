# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_27：分散トレーシング）

## 機能概要

### 概要

障害が起きたサービスやボトルネックとなっている箇所を特定しやすくするため、サービス間のやり取りやAWSサービスの呼出しをトレースし、トレース情報を可視化する機能を提供する。

本システムでは、トレースの識別子として以下の2つを使用する。

- TraceID
  - システム全体にわたるリクエストを一意に識別するID。
  - サービス間のログを紐づけるために使用する。
- SpanID
  - トレース内の1つの処理単位（HTTP呼出し、AWSサービス呼出し等）を一意に識別するID。
  - 処理時間の計測単位として使用する。

サービス間の呼出関係および処理時間をOpenTelemetry Go SDKで計測する。トレース情報は、Lambda Extensionとして動作するADOT（AWS Distro for OpenTelemetry）Collectorを介してAWS X-Rayへ送信し、Amazon CloudWatchで可視化・分析する。

### 前提条件

前提条件を以下に示す。

- ADOT CollectorはLambda Extensionとして動作させる。構成は基盤グループが行う。
- Lambda関数のActiveトレースを有効化していること。

### API一覧

本機能は独自のAPIを提供せず、HTTP呼出し、AWS SDKによるAWSサービス呼出し、database/sqlによるDBアクセスの計装を提供する。HTTPクライアントやAWSサービスを利用する各ソフトウェアフレームワーク機能は、本機能の計装を組み込む。

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | go.opentelemetry.io/otel | OpenTelemetry Go SDK。トレーサーの生成、TraceID・SpanIDの管理を行う。 |
| 2 | go.opentelemetry.io/otel/sdk | OpenTelemetry Go SDKのトレース処理。スパンの収集、バッチ処理、エクスポートを行う。 |
| 3 | go.opentelemetry.io/otel/exporters/otlp/otlptrace/otlptracegrpc | OTLP（OpenTelemetry Protocol）のgRPCでADOT Collectorへトレース情報を送信する。 |
| 4 | go.opentelemetry.io/contrib/instrumentation/net/http/otelhttp | HTTPクライアントを計装し、TraceID・SpanIDをHTTPヘッダに付与する。 |
| 5 | go.opentelemetry.io/contrib/instrumentation/github.com/aws/aws-sdk-go-v2/otelaws | AWS SDK for Go v2によるAWSサービス呼出しを計装する。 |
| 6 | go.opentelemetry.io/contrib/propagators/aws/xray | X-Ray形式のトレースヘッダを伝播する。 |
| 7 | github.com/XSAM/otelsql | database/sqlによるDBアクセス（クエリ実行、トランザクション）を計装する。 |
| 8 | github.com/jackc/pgx/v5/stdlib | database/sql用のPostgreSQLドライバ（ドライバ名：pgx）。otelsqlでラップして使用する。 |

### コンポーネント構成

なし。

### 実現方式

#### トレースの伝播

サービス間のトレースの伝播は、W3C Trace Context（traceparent）およびX-Ray形式のトレースヘッダ（X-Amzn-Trace-Id）に対応する。

HTTP呼出しはotelhttpで計装するため、TraceIDおよびSpanIDがHTTPヘッダに自動的に付与される。

#### AWSサービス呼出しの計装

AWS SDK for Go v2のクライアント生成時に、otelawsのミドルウェアを追加する。対象は、SQS、S3、Cognito、SES等、AWS SDKを利用するAWSサービスの呼出しとする。

#### DBアクセスの計装

database/sqlのDB接続をotelsqlで計装する。ドライバには、github.com/jackc/pgx/v5/stdlibを使用する。対象は、Aurora（PostgreSQL）へのクエリ実行およびトランザクション操作とする。

```golang
// (1) pgxドライバをotelsqlでラップしてDBを開く
db, err := otelsql.Open("pgx", dsn)
```

- （1） 通常のsql.Openの代わりにotelsql.Openを使用する。以降は、通常の*sql.DBと同じ方法で利用できる。

#### トレースデータの送信

OpenTelemetry Go SDKは、スパンをバッチ処理し、OTLP（gRPC）でLambda Extensionとして動作するADOT Collectorへ送信する。ADOT Collectorは、受信したトレースをAWS X-Rayへ送信する。Amazon CloudWatchでトレース情報を可視化・分析する。

TracerProvider（BatchSpanProcessor、otlptracegrpcエクスポーター、go.opentelemetry.io/contrib/propagators/aws/xrayのプロパゲーター）は、component.ApplicationContextが初期化時に生成し、グローバルに設定する。このプロパゲーターはX-Amzn-Trace-Id形式のトレースヘッダを扱うもので、X-Ray SDKは使用しない。Lambdaの各呼出しの終了時にForceFlushを呼び出し、Lambdaの実行環境が停止する前にスパンを送信する。

LambdaのActiveトレースが有効な場合、本機能のスパンは、Lambda関数の呼出しで開始されるセグメントに紐づけられる。

本機能が送信するのはトレースデータだけである。メトリクスおよびログのエクスポートは対象外とする。

#### ログとの紐づけ

ログ出力には、TraceIDを含める。ロギング（【[FW_G_BACKEND_09 ロギング](./FW_G_BACKEND_09_ロギング_ソフトウェアフレームワーク機能設計書.md)】）は、contextのスパン情報（trace.SpanContextFromContext(ctx).TraceID()）からTraceIDを取得し、運用ログの項目「traceId」に出力する。これにより、TraceIDでアプリケーションログとトレースを関連付けて追跡できる。

## 機能詳細

### API仕様

本機能では独自のAPIを提供しない。

### プロパティ／環境変数

本機能で使用する環境変数を以下に示す。これらは、基盤グループがLambda関数の環境変数として設定する。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| OTEL_SERVICE_NAME（サービス名） | 不要 | トレースに記録するサービス名（AP名等）。 | 未設定（OpenTelemetryのデフォルト値） | 取得元：環境変数 |
| OTEL_EXPORTER_OTLP_ENDPOINT（送信先エンドポイント） | 不要 | ADOT CollectorのOTLP（gRPC）エンドポイント。 | http://localhost:4317 | 取得元：環境変数 |
| OTEL_RESOURCE_ATTRIBUTES（リソース属性） | 不要 | 名前空間等のリソース属性。例：service.namespace=名前空間名 | 空 | 取得元：環境変数 |

## 利用例

分散トレーシングは、LambdaのActiveトレースを有効化している場合、Lambda関数の呼出し時にセグメントが自動で開始される。HTTP呼出し、AWSサービス呼出し、DBアクセスは、各ソフトウェアフレームワーク機能に組み込んだ計装により自動で計装されるため、業務開発者による実装は不要である。

ビジネスロジック単位で任意のスパンを追加する場合は、OpenTelemetryのAPIを使用する。

### 任意のスパンの追加

```golang
// (1) ビジネスロジック単位のスパンを開始する（任意）
ctx, span := otel.Tracer("sample").Start(ctx, "sampleProcess")
defer span.End()
```

- （1） ビジネスロジックの開始時にスパンを開始し、終了時にスパンを終了する。引数のcontextを引き継ぐことで、スパンは同じTraceIDに紐づけられる。

分散トレーシングの仕様については、OpenTelemetryおよびAWS X-Rayのドキュメントを参照すること。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

ADOT Collector（Lambda Extension）の構成（Lambdaレイヤーの追加、X-Rayへの送信設定、IAM権限）は、基盤グループが行う。

### 利用するDBテーブル

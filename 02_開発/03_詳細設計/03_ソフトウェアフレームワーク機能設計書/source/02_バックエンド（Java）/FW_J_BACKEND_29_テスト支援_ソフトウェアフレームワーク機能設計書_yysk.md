# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_29：テスト支援）

> 本書は仮作成版である。流用元ソースコード（yysk-fw-upgrade-r903-spring-boot-4.1.3）から、テスト支援の目的で作られている機能を洗い出して起こしたものであり、レビューを経て確定する。

## 機能概要

### 概要

業務APおよびフレームワーク自体の機能テスト、処理結合テスト、単体テストを効率よく実施するための支援機能を提供する。主に次の機能で構成する。

- テスト種別を表すアノテーション（@Ft、@It、@Ut）と、Mavenプロファイルによるテスト種別ごとの実行制御
- DBUnitを用いたテストデータの投入（CSV形式、XLS形式）
- テスト中のログ出力の検証（LogExtension）
- AWSサービス（SQS、S3）のローカル代替（ElasticMQ、MinIO）によるテスト環境の構築
- テスト用の設定クラスおよび@MockitoBeanによる、テスト時のBeanの差し替え

### API一覧

本機能のうち、テストコードから直接利用するAPIを以下に示す。ElasticMQおよびMinIOに関するクラスは、設定プロパティに応じて自動的に起動・設定されるため、テストコードから直接呼び出すことはない。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 機能テストアノテーション | Ft | テストクラスまたはテストメソッドに付与し、タグ「ft」とプロファイル「ft」「log_default」を設定する。 |
| 処理結合テストアノテーション | It | テストクラスまたはテストメソッドに付与し、タグ「it」とプロファイル「it」「log_default」を設定する。 |
| 単体テストアノテーション | Ut | テストクラスまたはテストメソッドに付与し、タグ「ut」とプロファイル「ut」「log_default」を設定する。 |
| CSVデータセットローダ | CsvDataSetLoader | DBUnitのCSV形式データセットを読み込む。@DatabaseSetupなどから利用する。 |
| XLSデータセットローダ | XlsDataSetLoader | DBUnitのXLS形式データセットを読み込む。@DatabaseSetupなどから利用する。 |
| ログ検証拡張 | LogExtension | テスト中に出力されたログを取得し、検証できるようにするJUnit拡張。 |

本機能が利用する外部APIは以下のとおりである。

- JUnit 5 拡張モデル（BeforeEachCallback、AfterEachCallback）: LogExtensionがテストの前後でログ出力の捕捉を行う。参照先: [JUnit 5 ユーザガイド（拡張モデル）](https://junit.org/junit5/docs/current/user-guide/#extensions)
- ElasticMQ REST SQSサーバ: テスト時にSQS互換のサーバとして起動する。参照先: [ElasticMQ](https://github.com/softwaremill/elasticmq)
- MinIO: S3互換のオブジェクトストレージ。開発者が個別に準備したものを利用する。参照先: [MinIO](https://min.io/)

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot: spring-boot-starter-test | テストの基盤（JUnit 5、Spring TestContext、AssertJなど）として利用する。 |
| org.springframework.boot: spring-boot-starter-test（@MockitoBean） | Mockitoと連携し、Springコンテキスト内のBeanをモックに差し替える。 |
| com.github.springtestdbunit: spring-test-dbunit 1.3.0 | Springテストと連携し、@DatabaseSetupによるテストデータ投入を行う。 |
| org.dbunit: dbunit 3.0.0 | DBUnitのデータセット（IDataSet）およびCSV形式データセット（CsvURLDataSet）を提供する。 |
| org.apache.poi: poi、poi-ooxml | XLS形式のデータセット（XlsDataSet）の読み込みに利用する。 |
| org.mockito（Mockito） | LogExtensionでログ出力先に設置するモックAppenderの作成に利用する。 |
| ch.qos.logback / SLF4J | テスト対象のログ出力とログ検証の対象に利用する。 |
| org.elasticmq: elasticmq-rest-sqs_3 1.7.1 | SQS互換のローカルサーバ（ElasticMQ）を起動するために利用する。 |
| AWS SDK（SQS、S3） | ローカル代替のエンドポイントに接続するクライアントとして利用する。 |
| MinIO（外部プロセス） | S3互換のローカルサーバとして利用する。開発者が個別に導入する。 |
| org.projectlombok: lombok | 設定プロパティクラスなどのボイラープレート記述の削減に利用する。 |

### コンポーネント構成

本機能を構成するコンポーネントの構成図と一覧を以下に示す。

- コンポーネント図

```mermaid
flowchart LR
    classDef lib fill:#d9d9d9,stroke:#000000
    classDef impl fill:#ffc000,stroke:#000000

    subgraph TESTCODE["テストコード（yysk-fw-common-test／各モジュールのsrc/test）"]
        Tests["テストクラス<br>（@Ft／@It／@Ut）"]:::impl
        LogExt["LogExtension"]:::impl
        DbLoader["CsvDataSetLoader<br>／XlsDataSetLoader"]:::impl
        MockBean["@MockitoBean"]:::lib
        TestCfg["テスト用設定クラス<br>（MinIO異常系など）"]:::impl
    end

    subgraph LOCALSUP["ローカル支援（main）"]
        SqsCfg["SqsClientLocalConfig"]:::impl
        SqsExec["ElasticMQLocalExecutor<br>（SQSServerLocalConfig）"]:::impl
        S3Cfg["S3LocalMinioConfig"]:::impl
        MinioMgr["MinioServerManager"]:::impl
    end

    subgraph EXT["ローカルの外部プロセス"]
        ElasticMQ["ElasticMQ<br>（SQS互換・localhost）"]:::lib
        MinIO["MinIO<br>（S3互換・localhost）"]:::lib
    end

    Tests --> LogExt
    Tests --> DbLoader
    Tests --> MockBean
    Tests --> TestCfg
    SqsCfg --> ElasticMQ
    SqsExec --> ElasticMQ
    S3Cfg --> MinIO
    S3Cfg --> MinioMgr
    MinioMgr --> MinIO
```

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| jp.or.kkh.yysk.fw.common.test.tag | Ft、It、Ut | テスト種別を表すメタアノテーション。JUnitのタグとSpringのアクティブプロファイルを設定する。 |
| jp.or.kkh.yysk.fw.common.test.dbunit | CsvDataSetLoader | DBUnitのCSV形式データセットを読み込むローダ。 |
| jp.or.kkh.yysk.fw.common.test.dbunit | XlsDataSetLoader | DBUnitのXLS形式データセットを読み込むローダ。 |
| jp.or.kkh.yysk.fw.common.test.extension | LogExtension | テスト中のログ出力を捕捉し、検証用のアクセス手段を提供するJUnit拡張。 |
| jp.or.kkh.yysk.fw.common.async.messaging.config | SqsClientLocalConfig | ローカル用SQSクライアント（ElasticMQ向け）のBeanを定義する設定クラス。 |
| jp.or.kkh.yysk.fw.common.async.messaging.config | SqsClientLocalConfigurationProperties | ローカル用SQSクライアントの設定プロパティ（ポート、リージョン）。 |
| jp.or.kkh.yysk.fw.batch.async.config | SQSServerLocalConfig | ElasticMQLocalExecutorのBeanを定義する設定クラス（SQSRestServerがクラスパス上にある場合のみ有効）。 |
| jp.or.kkh.yysk.fw.batch.async.sqslocal | ElasticMQLocalExecutor | ElasticMQのSQSRestServerを起動し、テスト用キューを作成・削除する。 |
| jp.or.kkh.yysk.fw.common.objectstorage.config | S3LocalMinioConfig | MinIOに接続するS3クライアント、ObjectStorageAccessorなどのBeanを定義する設定クラス。 |
| jp.or.kkh.yysk.fw.common.objectstorage.config | S3LocalMinioConfigurationProperties | MinIO接続の設定プロパティ（FQDN、ポート、リージョン、バケット名、資格情報）。 |
| jp.or.kkh.yysk.fw.common.objectstorage.local | MinioServerManager | MinIOの起動状態を確認し、必要に応じてMinIOを起動・停止する。 |
| jp.or.kkh.yysk.fw.common.objectstorage.local | BucketCreateInitializer | 設定されたバケットを作成する。 |
| ft.fw.j.common17.config | InvalidCredentialsMinioTestConfig | 誤った資格情報で既存のバケットに接続するテスト用設定クラス。 |
| ft.fw.j.common17.config | UnreachableMinioTestConfig | 到達不能なエンドポイントに接続し、MinIO停止時の挙動を模擬するテスト用設定クラス。 |

### 実現方式

#### テスト種別の識別とプロファイル制御

テストクラスには、テスト種別に応じて@Ft、@It、@Utのいずれかを付与する。各アノテーションは、JUnit 5のタグと、Spring Bootのアクティブプロファイルを一括で設定するメタアノテーションである。

| アノテーション | JUnitタグ | アクティブプロファイル | 対応するMavenプロファイル |
| --- | --- | --- | --- |
| @Ft | ft | ft、log_default | Ft（groups: ft で実行） |
| @It | it | it、log_default | It（groups: it で実行） |
| @Ut | ut | ut、log_default | Ut（excludedGroups: ft、it で除外して実行） |

親POMに定義したMavenプロファイル（Ut、Ft、It）により、タグ単位でテストの対象を切り替える。Jacocoレポートはtestフェーズで出力し、パッケージ単位のLINEカバレッジ検査ルールを設定する。

#### テストデータ投入（DBUnit）

テストクラスに@DatabaseSetupを付与し、DBUnitのデータセットをテスト開始前にデータベースへ投入する。データセットの形式に応じて次のローダを利用する。

- CSV形式: CsvDataSetLoaderがCsvURLDataSetを生成する。データセットのリソースURLを直接読み込む。
- XLS形式: XlsDataSetLoaderがXlsDataSetを生成する。リソースの入力ストリームから読み込む。

テストケースごとに異なる初期データを用いる場合は、データセットのディレクトリを分けて指定する（例: setup/、setup/apiKey/、setup/pending/）。

```mermaid
sequenceDiagram
    participant TC as テストクラス
    participant TL as Springテストリスナー<br>（spring-test-dbunit）
    participant DL as DataSetLoader<br>（CSV／XLS）
    participant DB as テスト用データベース

    TC->>TL: テストメソッドの実行前
    TL->>DL: @DatabaseSetupのパスからデータセットを生成
    DL-->>TL: IDataSet
    TL->>DB: データセットの投入
    TL->>TC: テストメソッドを実行
    TL->>DB: テストメソッドの実行後に後処理
```

#### テストログの検証（LogExtension）

LogExtensionは、JUnit 5のBeforeEachCallbackとAfterEachCallbackを実装する。

- テスト開始前（beforeEach）: モックのAppenderをログ出力先に追加し、ログレベルを設定する。
- テスト終了後（afterEach）: モックのAppenderを取り外す。

テストコードからは、捕捉したログを次の方法で取得して検証する。

- getErrorLogs: エラーレベルのログを取得する。
- getLogs(loggerName, Level...): 指定したロガー名とレベルに一致するログを取得する。ロガー名の一致判定は、前方一致（startsWith）または後方一致（endsWith）で行う。
- getThrowables: ログに付随する例外（Throwable）を取得する。
- getLogEvents: ログイベントそのものを取得する。

コンストラクタは次の3種類を提供する。

- LogExtension()：既定の設定でログを捕捉する。
- LogExtension(Level)：指定したレベル以上のログを捕捉する。
- LogExtension(loggerName, Level)：指定したロガーのログを、指定したレベルで捕捉する。

#### 外部サービスのローカル代替（ElasticMQ）

非同期処理（SQS）のテストでは、実際のAWS SQSの代わりにElasticMQを利用する。ElasticMQの利用は次の2つの仕組みで行う。

- クライアント側（yysk-fw-common）: 設定プロパティ yysk.async.sqslocal.enabled が true の場合、SqsClientLocalConfigがSQSクライアントのBeanを作成する。エンドポイントはhttp://localhostの指定ポートとし、ダミーの資格情報を用いる。リトライモードはSTANDARDとし、可視性タイムアウトのインタセプタを設定する。
- サーバ側（yysk-fw-batch）: 同じプロパティが有効な場合、SQSServerLocalConfigがElasticMQLocalExecutorを生成する。ElasticMQLocalExecutorは起動時（@PostConstruct）にlocalhostの指定ポートでSQSRestServerを起動し、遅延配信秒数（DelaySeconds）と可視性タイムアウト（VisibilityTimeout）を指定してキューを作成する。終了時（@PreDestroy）にはキューを削除し、サーバを停止する。

#### 外部サービスのローカル代替（MinIO）

オブジェクトストレージのテストでは、実際のS3の代わりにMinIOを利用する。S3LocalMinioConfigは、設定プロパティ yysk.object-storage.s3local.enabled が true の場合に次のBeanを作成する。

- S3AsyncClient: エンドポイントをhttp://{FQDN}:{ポート}とし、パススタイルアクセスとマルチパート転送を有効にする。ダミーの資格情報を用いる。
- ObjectStorageAccessor、S3TransferManager、MinioServerManager、BucketCreateInitializer

MinIO本体は開発者が個別に準備する。MinioServerManagerの起動時の挙動は次のとおりである。

```mermaid
sequenceDiagram
    participant SC as Springコンテキスト
    participant MSM as MinioServerManager
    participant MINIO as MinIO（localhost:9000）
    participant BCI as BucketCreateInitializer

    SC->>MSM: startup（@PostConstruct）
    alt Windowsの場合
        MSM->>MINIO: ヘルスチェック（http://localhost:9000/minio/health/ready）
        alt 既に稼働中
            MINIO-->>MSM: 応答あり
            MSM->>MSM: 自身では起動しない
        else 未稼働
            MSM->>MINIO: minio serverを一時ディレクトリに対して起動（cmd.exe経由・非同期）
            loop 最大20秒
                MSM->>MINIO: ヘルスチェック
            end
        end
    else Windows以外の場合
        MSM->>MSM: 起動処理は行わない（稼働済みを前提とする）
    end
    MSM->>BCI: createBuckets
    SC->>MSM: shutdown（@PreDestroy）
    MSM->>MINIO: 自身が起動した場合のみ taskkill で停止
```

- 既に稼働中のMinIOは停止しない。自身が起動したMinIOのみ停止する。
- 20秒以内に起動しない場合は例外（MinioServerException）を発生させる。
- MinIOが起動したあとで、設定されたバケットを作成する。

#### テスト用Beanの差し替え

テストでは次の方法でBeanを差し替える。

- @MockitoBean: Springコンテキスト内のBeanをモックに置き換える。yysk-fw-commonのテストでは、SesMailClientOperatorTest、GoogleDriveAccessFromAuthJsonTest、GoogleDriveAccessFromWIFTestで利用する。
- テスト用設定クラス: MinIOの異常系を模擬するために、誤った資格情報（InvalidCredentialsMinioTestConfig）または到達不能なエンドポイント（UnreachableMinioTestConfig）を設定したクラスを用いる。MinIO停止時の試験（ObjectStorageAccessFunctionMinioDownTest）は、別のSpringコンテキストで実行する。

#### 機能詳細の対象範囲

各コンポーネントの役割は、前述の「コンポーネント構成」の一覧を参照すること。

## 機能詳細

### API仕様

#### Ft、It、Utアノテーション

テストクラスまたはテストメソッドに付与し、テスト種別のタグとアクティブプロファイルを設定する。

##### 事前条件

- なし。

##### 入力情報

- なし（引数を持たないマーカーとして付与する）。

##### 出力情報

- なし。

##### 処理ロジック

1. JUnit 5のタグ（ft、it、ut）を設定する。
2. Springのアクティブプロファイルを設定する（Ft: ft、log_default、It: it、log_default、Ut: ut、log_default）。

##### 例外

- なし。

#### CsvDataSetLoaderクラス

DBUnitのCSV形式データセットを読み込む。Spring Testの DataSetLoader を実装する。

##### createDataSetメソッド

###### 事前条件

- なし。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| resource | Resource | 要 | CSV形式データセットのリソース。 |

###### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | IDataSet | CsvURLDataSetのインスタンス。 |

###### 処理ロジック

1. resourceのURLを取得する。
2. 取得したURLからCsvURLDataSetを生成し、返却する。

###### 例外

- なし。独自の例外は定義しない。

#### XlsDataSetLoaderクラス

DBUnitのXLS形式データセットを読み込む。Spring Testの DataSetLoader を実装する。

##### createDataSetメソッド

###### 事前条件

- なし。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| resource | Resource | 要 | XLS形式データセットのリソース。 |

###### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | IDataSet | XlsDataSetのインスタンス。 |

###### 処理ロジック

1. resourceの入力ストリームを取得する。
2. 取得した入力ストリームからXlsDataSetを生成し、返却する。

###### 例外

- なし。独自の例外は定義しない。

#### LogExtensionクラス

テスト中のログ出力を捕捉し、検証用のアクセス手段を提供するJUnit拡張。BeforeEachCallbackおよびAfterEachCallbackを実装する。

##### コンストラクタ

###### 入力情報

| コンストラクタ | 引数 | 説明 |
| --- | --- | --- |
| LogExtension() | なし | 既定の設定でログを捕捉する。 |
| LogExtension(Level) | level（Level） | 指定したレベル以上のログを捕捉する。 |
| LogExtension(String, Level) | loggerName（String）、level（Level） | 指定したロガーのログを、指定したレベルで捕捉する。 |

##### beforeEachメソッド

###### 事前条件

- テストが開始される前であること。

###### 処理ロジック

1. モックのAppenderを生成し、ログ出力先に追加する。
2. 設定されたログレベルを適用する。

###### 例外

- なし。

##### afterEachメソッド

###### 事前条件

- テストが終了していること。

###### 処理ロジック

1. モックのAppenderをログ出力先から取り外す。
2. ログレベルを元に戻す。

###### 例外

- なし。

##### getLogs(String loggerName, Level... levels)メソッド

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| loggerName | String | 要 | 検索対象のロガー名。前方一致（startsWith）または後方一致（endsWith）で判定する。 |
| levels | Level... | 否 | 検索対象のログレベル。指定しない場合はすべてのレベルを対象とする。 |

###### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | 捕捉したログのリスト | 条件に一致したログイベント。 |

###### 処理ロジック

1. 捕捉済みのログイベントを、ロガー名（前方一致または後方一致）で絞り込む。
2. 指定されたレベルでさらに絞り込む。

###### 例外

- なし。

##### getErrorLogs、getThrowables、getLogEventsメソッド

| メソッド名 | 説明 |
| --- | --- |
| getErrorLogs | エラーレベルのログを取得する。 |
| getThrowables | ログに付随する例外（Throwable）を取得する。 |
| getLogEvents | 捕捉したログイベントを取得する。 |

#### ElasticMQLocalExecutorクラス

ElasticMQのSQSRestServerを起動し、テスト用キューを管理する。

##### startupメソッド（@PostConstruct）

###### 事前条件

- yysk.async.sqslocal.enabled が true であること。

###### 処理ロジック

1. localhostの指定ポートでSQSRestServerを起動する。
2. 指定された遅延配信秒数（DelaySeconds）と可視性タイムアウト（VisibilityTimeout）を属性に設定して、キューを作成する。

###### 例外

- なし。

##### shutdownメソッド（@PreDestroy）

###### 処理ロジック

1. キューを削除する。
2. SQSRestServerを停止し、停止完了を待機する。

###### 例外

- なし。

#### SqsClientLocalConfigクラス

ローカル用SQSクライアント（ElasticMQ向け）のBeanを定義する。

##### sqsClientメソッド（@Bean）

###### 事前条件

- yysk.async.sqslocal.enabled が true であること。

###### 処理ロジック

1. エンドポイントを http://localhost:{port} に設定する。
2. ダミーの資格情報を設定する。
3. リージョンを設定する。
4. リトライモードをSTANDARDに設定し、可視性タイムアウトのインタセプタを登録する。

###### 例外

- なし。

#### S3LocalMinioConfigクラス

MinIOに接続するS3クライアントとオブジェクトストレージ関連のBeanを定義する。

##### 主なBean

| Bean | 説明 |
| --- | --- |
| S3AsyncClient | エンドポイントをhttp://{FQDN}:{ポート}とし、パススタイルアクセスとマルチパート転送を有効にする。ダミーの資格情報を用いる。 |
| ObjectStorageAccessor | オブジェクトストレージへのアクセスを提供する。 |
| S3TransferManager | ファイル転送を行う。 |
| MinioServerManager | MinIOの起動・停止を管理する。 |
| BucketCreateInitializer | 設定されたバケットを作成する。 |

##### 例外

- なし。

#### MinioServerManagerクラス

MinIOの起動状態を確認し、必要に応じてMinIOを起動・停止する。

##### startupメソッド（@PostConstruct）

###### 事前条件

- S3LocalMinioConfigによりBeanが生成されていること。

###### 処理ロジック

1. Windowsの場合、http://localhost:9000/minio/health/ready にヘルスチェックを行う（タイムアウトは200ミリ秒）。
2. 既に稼働している場合は起動せず、停止対象にもしない。
3. 稼働していない場合は、一時ディレクトリを作成し、cmd.exe経由で minio server を非同期に起動する。
4. 最大20秒間ヘルスチェックを繰り返し、起動を待機する。
5. BucketCreateInitializerを呼び出し、バケットを作成する。
6. Windows以外の場合は、起動処理を行わず、稼働済みのMinIOを前提とする。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| MinioServerException | 20秒以内にMinIOが起動しなかった場合。 | Springコンテキストの起動を失敗させる。 |

##### shutdownメソッド（@PreDestroy）

###### 処理ロジック

1. 自身がMinIOを起動していた場合のみ、taskkill /F /IM minio.exe を実行して停止する（Windowsのみ）。
2. 起動していない場合、またはWindows以外の場合は何もしない。

###### 例外

- なし。

## 利用例

### テストクラスへのテスト種別の付与

テストクラスに@Ft、@It、@Utのいずれかを付与する。テストデータは@DatabaseSetupで指定する。以下は利用イメージである（擬似コード）。

```java
// (1)
@Ft
class SampleFunctionTest {

    // (2)
    private static final String BASE_NAME = "ft/sample/";

    // (3)
    @Test
    @DatabaseSetup(BASE_NAME + "setup/")
    void sampleTest() {
        // (4)
    }
}
```

1. テスト種別Ftを付与し、タグ「ft」とプロファイル「ft」「log_default」を設定する。
2. テストデータを格納するディレクトリのベースパスを定義する。
3. テストメソッドにデータセットを指定し、実行前にデータベースへ投入する。
4. テストの本体を記述する。

### ログ検証（LogExtension）

テストで出力されたログを検証する場合に、LogExtensionをフィールドとして登録する。以下は利用イメージである（擬似コード）。

```java
// (1)
@Ut
class SampleLogTest {

    // (2)
    @RegisterExtension
    LogExtension logExtension = new LogExtension(Level.WARN);

    @Test
    void sampleTest() {
        // (3)
        // テスト対象の処理を実行する。
        // (4)
        // logExtension.getLogs("jp.or.kkh.yysk", Level.WARN) で捕捉したログを検証する。
    }
}
```

1. 単体テスト（Ut）として実行する。
2. 警告レベル以上のログを捕捉するLogExtensionを登録する。
3. テスト対象の処理を実行する。
4. 捕捉したログを取得し、出力の有無や内容を検証する。

### ElasticMQを有効にしたテスト設定

非同期処理のテストでは、application-ft-batch03.yml のように sqslocal の設定を有効にする。以下は同ファイルの設定内容である。

```yaml
yysk:
  batch:
    type: async
  async:
    sqslocal:
      enabled: true
      region: test-region
      port: 9000
      listener:
        delay-seconds: 1
    visibility-timeout: 1
    listener:
      queue-name: test-queue
      concurrency: 1
      receive-timeout: 800
```

1. ElasticMQを有効にする。
2. リージョンとポートを指定する。
3. 遅延配信秒数を1秒に設定する（既定値は0秒）。
4. 可視性タイムアウトを1秒に設定する（既定値は30秒）。
5. キュー名、並列実行数（1）、リスナーの待機時間（800ミリ秒）を設定する。

### MinIOを利用するテスト設定

オブジェクトストレージのテストでは、次のように S3LocalMinio の設定を有効にする。MinIOは開発者が個別に準備し、既定値（FQDN: localhost、ポート: 9000、バケット名: sample-bucket）を用いる。

```yaml
yysk:
  object-storage:
    s3local:
      enabled: true
      minio:
        fqdn: localhost
        port: 9000
        region: ap-northeast-1
        bucket-names: sample-bucket
        access-key-id: minioadmin
        secret-access-key: minioadmin
```

1. MinIO接続によるS3ローカル設定を有効にする。
2. MinIOのFQDNとポートを指定する。
3. リージョンを指定する。
4. 作成するバケット名を指定する。
5. MinIOの資格情報を指定する。

## その他

### システム基盤とのインタフェース

なし。ElasticMQおよびMinIOは、テスト環境のローカルプロセスとして動作し、本番のAWSサービスとは接続しない。資格情報はダミー値を用いる。

### 利用するDBテーブル

本機能固有のテーブルは利用しない。DBUnitで投入するテーブルは、各テストのデータセットに含まれるものを対象とする。

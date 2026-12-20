# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_29：テスト支援）

> 本書は仮作成版である。流用元ソースコード（yysk-fw-upgrade-r903-spring-boot-4.1.3）から、テスト支援の目的で作られている機能を洗い出して起こしたものであり、レビューを経て確定する。
>
> 本書は、ローカルAWSエミュレータを Floci に置き換えた版である。**Floci の起動方式は仮に「外部起動」としており、確定ではない。** 起動方式は「その他」の未確定事項で判定する。
>
> 旧版（ElasticMQ および MinIO を前提とした版）は、同じフォルダの「FW_J_BACKEND_29_テスト支援_ソフトウェアフレームワーク機能設計書_yysk.md」に残す。変更の根拠は「FW_J_BACKEND_29_テスト支援_変更案.md」を参照すること。

## 機能概要

### 概要

業務APおよびフレームワーク自体の機能テスト、処理結合テスト、単体テストを効率よく実施するための支援機能を提供する。主に次の機能で構成する。

- テスト種別を表すアノテーション（@Ft、@It、@Ut）と、Mavenプロファイルによるテスト種別ごとの実行制御
- DBUnitを用いたテストデータの投入（CSV形式、XLS形式）
- テスト中のログ出力の検証（LogExtension）
- AWSサービス（SQS、S3）のローカル代替（Floci）によるテスト環境の構築
- 認証エラーおよび接続不可を模擬するテスト用の設定クラス
- テスト用の設定クラスおよび@MockitoBeanによる、テスト時のBeanの差し替え

### API一覧

本機能のうち、テストコードから直接利用するAPIを以下に示す。Floci に関するクラスは、設定プロパティに応じて自動的に構成されるため、テストコードから直接呼び出すことはない。認証エラー系のテスト用設定クラスは、テストクラスの`@SpringBootTest(classes = ...)`で指定する。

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
- Floci: AWS互換のローカルエミュレータ。S3およびSQSのAPIを、単一のエンドポイント（`http://localhost:4566`）で提供する。参照先: [Floci](https://floci.io/floci/)、[S3 - Floci](https://floci.io/floci/services/s3/)、[SQS - Floci](https://floci.io/floci/services/sqs/)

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
| AWS SDK（SQS、S3） | Floci のエンドポイントに接続するクライアントとして利用する。AWS標準APIとして接続するため、Floci 専用のクライアントは持たない。 |
| Floci（外部プロセス・Dockerイメージ） | S3・SQS互換のローカルサーバとして利用する。起動方式は仮（外部起動）。 |
| org.projectlombok: lombok | 設定プロパティクラスなどのボイラープレート記述の削減に利用する。 |

### コンポーネント構成

本機能を構成するコンポーネントの構成図と一覧を以下に示す。

- コンポーネント図

```mermaid
flowchart LR
    classDef lib fill:#d9d9d9,stroke:#000000
    classDef impl fill:#ffc000,stroke:#000000

    subgraph TESTCODE["テストコード（kenpoapp-fw-common-test／各モジュールのsrc/test）"]
        Tests["テストクラス<br>（@Ft／@It／@Ut）"]:::impl
        LogExt["LogExtension"]:::impl
        DbLoader["CsvDataSetLoader<br>／XlsDataSetLoader"]:::impl
        MockBean["@MockitoBean"]:::lib
        TestCfg["テスト用設定クラス<br>（認証エラー・接続不可）"]:::impl
    end

    subgraph LOCALSUP["ローカル支援（main）"]
        SqsCfg["SqsClientLocalConfig"]:::impl
        SqsInit["LocalSqsQueueInitializer<br>（LocalSqsQueueConfig）"]:::impl
        S3Cfg["LocalObjectStorageConfig"]:::impl
        BucketInit["BucketCreateInitializer"]:::impl
    end

    subgraph EXT["ローカルの外部プロセス（起動方式は仮：外部起動）"]
        Floci["Floci<br>（AWS互換・localhost:4566）"]:::lib
    end

    Tests --> LogExt
    Tests --> DbLoader
    Tests --> MockBean
    Tests --> TestCfg
    SqsCfg --> Floci
    SqsInit --> Floci
    S3Cfg --> Floci
    S3Cfg --> BucketInit
    BucketInit --> Floci
```

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.test.tag | Ft、It、Ut | テスト種別を表すメタアノテーション。JUnitのタグとSpringのアクティブプロファイルを設定する。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.test.dbunit | CsvDataSetLoader | DBUnitのCSV形式データセットを読み込むローダ。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.test.dbunit | XlsDataSetLoader | DBUnitのXLS形式データセットを読み込むローダ。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.test.extension | LogExtension | テスト中のログ出力を捕捉し、検証用のアクセス手段を提供するJUnit拡張。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.async.messaging.config | SqsClientLocalConfig | ローカル用SQSクライアント（Floci向け）のBeanを定義する設定クラス。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.async.messaging.config | SqsClientLocalConfigurationProperties | ローカル用SQSクライアントの設定プロパティ（ポート、リージョン）。既定のポートは4566。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.async.config | LocalSqsQueueConfig | LocalSqsQueueInitializerのBeanを定義する設定クラス。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.async.sqslocal | LocalSqsQueueInitializer | テスト用キューを作成する（遅延配信秒数と可視性タイムアウトを指定）。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.async.config | LocalSqsQueueConfigurationProperties | テスト用キューの設定プロパティ（listener prefixは据え置き）。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.objectstorage.config | LocalObjectStorageConfig | Floci に接続するS3クライアント、ObjectStorageAccessor、S3TransferManager、BucketCreateInitializerのBeanを定義する設定クラス。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.objectstorage.config | LocalObjectStorageConfigurationProperties | Floci接続の設定プロパティ（FQDN、ポート、リージョン、バケット名、資格情報）。既定のポートは4566、資格情報は`test`。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.objectstorage.local | BucketCreateInitializer | 設定されたバケットを作成する。 |
| ft.fw.j.common17.config | InvalidCredentialsObjectStorageTestConfig | 誤った資格情報で既存のバケットに接続するテスト用設定クラス（認証エラー系テスト用）。 |
| ft.fw.j.common17.config | UnreachableObjectStorageTestConfig | 接続できないポートに接続し、接続不可の挙動を模擬するテスト用設定クラス。 |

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

#### ローカルAWSエミュレータ（Floci）の起動方式（仮）

> **注記（仮）: Floci の起動方式は仮に「外部起動」とする。確定ではない。** 採用する方式は未確定事項（「その他」の節）で判定する。

本機能は Floci を起動も停止もしない。開発者またはCIが、テスト実行前に Floci を起動しておく前提とする。

- 接続先は単一のエンドポイント `http://localhost:4566` とする。公式の例は全サービスで同一ポートを用いる。
- 起動には Docker を用いる想定である（公式に Docker イメージと Docker Compose の案内がある）。ネイティブ実行の可否と導入手順は未確認である。
- Docker イメージは `floci/floci` を用いる。タグの固定（バージョン固定）は未決である。
- 公式ドキュメントでは、Docker イメージは `127.0.0.1:4566:4566` のようにループバックのみに公開することが推奨されている。

起動方式の候補は次のとおり。

| 方式 | 内容 | 状態 |
| --- | --- | --- |
| A：外部起動 | Docker Compose などでテスト実行前に起動する。JVM側は起動処理を持たない。 | 仮の採用。利用例の Docker Compose を参照。 |
| B：Testcontainers（Java）による自動起動 | テストクラスに`FlociContainer`を宣言し、JUnit実行時に自動起動する。Spring Bootでは`@ServiceConnection`で接続情報を登録できる。Dockerが必須。 | 未採用の候補。Testcontainers のバージョンとの対応（1.x系は1.14.0、2.x系は2.15.0）は未確認。 |

#### 外部サービスのローカル代替（Floci：SQS）

非同期処理（SQS）のテストでは、実際のAWS SQSの代わりに Floci を利用する。次の2つの仕組みで行う。

- クライアント側（kenpoapp-fw-common）: 設定プロパティ kenpoapp.async.sqslocal.enabled が true の場合、SqsClientLocalConfigがSQSクライアントのBeanを作成する。エンドポイントは http://localhost の指定ポート（既定は4566）とし、ダミーの資格情報（`test`）を用いる。リトライモードはSTANDARDとし、可視性タイムアウトのインタセプタを設定する。
- サーバ側（kenpoapp-fw-batch）: 同じプロパティが有効な場合、LocalSqsQueueConfigがLocalSqsQueueInitializerを生成する。LocalSqsQueueInitializerは起動時（@PostConstruct）に、指定された遅延配信秒数（DelaySeconds）と可視性タイムアウト（VisibilityTimeout）を属性に設定してキューを作成する。

Floci はサーバの起動・停止を本機能では行わない。終了時（@PreDestroy）の処理（キューの削除など）は持たない。終了時にキューを削除するかどうかは未決である。

Floci の SQS で利用する操作は次のとおりである（公式ドキュメントの記載による確認。実機での検証は未実施）。

- CreateQueue（属性 DelaySeconds、VisibilityTimeout を含む。DelaySeconds は 0〜900）
- GetQueueUrl、SendMessage、ReceiveMessage（WaitTimeSeconds 0〜20、MaxNumberOfMessages 1〜10）、DeleteMessageBatch
- Queue URL は既定で `<base>/<account>/<queue-name>` 形式で返却される。SDK は返却された URL に送信するため、テスト実行環境から到達できる URL になるかを確認する必要がある（未確定事項）。

#### 外部サービスのローカル代替（Floci：S3）

オブジェクトストレージのテストでは、実際のS3の代わりに Floci を利用する。LocalObjectStorageConfigは、設定プロパティ kenpoapp.object-storage.s3local.enabled が true の場合に次のBeanを作成する。

- S3AsyncClient: エンドポイントを http://{FQDN}:{ポート}（既定は http://localhost:4566）とし、パススタイルアクセスとマルチパート転送を有効にする。資格情報はダミー値（`test`）を用いる。リージョンは `ap-northeast-1` とする。
- ObjectStorageAccessor、S3TransferManager、BucketCreateInitializer

Floci が利用する S3 の操作は次のとおりである（公式ドキュメントの記載による確認。実機での検証は未実施）。

- CreateBucket、ListBuckets、HeadObject、ListObjectsV2、GetObject（Range含む）、PutObject、DeleteObject、DeleteObjects、CopyObject
- マルチパート（Create、UploadPart、Complete、Abort、ListMultipartUploads）
- 非 us-east-1 のリージョンでは CreateBucket に LocationConstraint が必要である。AWS SDK は送信する。

起動時の挙動は次のとおりである。

```mermaid
sequenceDiagram
    participant SC as Springコンテキスト
    participant LOC as LocalObjectStorageConfig
    participant BCI as BucketCreateInitializer
    participant FL as Floci（localhost:4566）

    Note over FL: テスト実行前に外部で起動しておく（仮）
    SC->>LOC: Bean生成（s3local.enabled=true）
    LOC->>BCI: バケット作成を依頼（呼び出し契機は未確定）
    BCI->>FL: ListBuckets
    FL-->>BCI: バケット一覧
    BCI->>FL: CreateBucket（設定されたバケットごと）
    FL-->>BCI: 応答
```

- BucketCreateInitializer の呼び出し契機は未確定である。旧版では MinioServerManager から呼び出していたが、同クラスを削除するため、代わりの契機を決める必要がある。
- Floci が起動していない場合の挙動（Springコンテキストの起動失敗となるか）は未確認である。

#### 認証エラー系・接続不可のテスト

> **注記（仮）: 本節は構成案である。** Floci の署名検証の挙動は公式ドキュメントの記載による確認であり、実機での検証は未実施である。構成の選択は未確定事項で判定する。

##### 認証エラー系テストの目的と仕組み

- 目的: 誤った資格情報で S3 にアクセスしたときに 403 が返り、本フレームワークがそれを正しくエラーとして扱うことを確認する。対象は ObjectStorageAccessFunctionAuthErrorTest（テストケース34、55、60）である。
- 仕組み: InvalidCredentialsObjectStorageTestConfig が、LocalObjectStorageConfigurationProperties の資格情報に `_invalid` を付けた値（例: `test_invalid`）を用いて S3AsyncClient を作成する。このクライアントで既存のバケットにアクセスし、403 を発生させる。
- 期待結果: SystemException にラップされ、S3Exception のステータスは 403 となる。メッセージのコードは e.fwjc17.9018、e.fwjc17.9004、e.fwjc17.9017 である。

##### Floci 側の前提（仮）

- 既定（`FLOCI_AUTH_VALIDATE_SIGNATURES=false`）では署名を検証しないため、誤ったキーでも受理され、403 は返らない。
- 署名検証を有効にすると（`FLOCI_AUTH_VALIDATE_SIGNATURES=true`）、登録されていないキー（例: `test_invalid`）は 403 InvalidAccessKeyId となる想定である。
- キー `test` は常に許可される（公式の記載）。そのため、署名検証を有効にしても、通常テストがダミーキー `test` で動作する想定である。
- S3 については、別の設定（`FLOCI_SERVICES_S3_ENFORCE_AUTH`）の要否も確認が必要である。既定値は false と記載されている。

##### 構成の選択肢（未決）

| 案 | 内容 | 利点 | 懸念 |
| --- | --- | --- | --- |
| 案1（仮の第一案） | 署名検証を有効にした Floci を、全テストで共用する。通常テストは `test`、認証エラー系テストは `test_invalid` を用いる。 | Floci の起動が1つで済む。 | 署名検証有効時に通常テストが通ることは実機未確認。 |
| 案2 | 認証エラー系テストだけ、署名検証を有効にした別の Floci（別ポート）を用いる。 | 通常テストの条件を変えずに済む。 | 起動するインスタンスが増える。テスト用の接続先を分ける設定が必要。 |
| 案3 | 認証エラー系テストを省略する。 | 構成が単純になる。 | 認証エラー時のエラー処理が検証されない。 |

##### 接続不可の模擬

- UnreachableObjectStorageTestConfig は、正しい資格情報で、設定ポートに1を加えたポート（既定は4567）へ接続する。
- Floci を停止させずに、接続できない状態を模擬する。このポートでは何も待ち受けない。
- 対象は ObjectStorageAccessFunctionMinioDownTest とする（テストクラス名の変更は未決）。このテストは別のSpringコンテキストで実行する。

#### テスト用Beanの差し替え

テストでは次の方法でBeanを差し替える。

- @MockitoBean: Springコンテキスト内のBeanをモックに置き換える。kenpoapp-fw-commonのテストでは、SesMailClientOperatorTest、GoogleDriveAccessFromAuthJsonTest、GoogleDriveAccessFromWIFTestで利用する。
- テスト用設定クラス: S3の異常系を模擬するために、誤った資格情報（InvalidCredentialsObjectStorageTestConfig）または接続できないエンドポイント（UnreachableObjectStorageTestConfig）を設定したクラスを用いる。接続不可のテスト（ObjectStorageAccessFunctionMinioDownTest）は、別のSpringコンテキストで実行する。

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

#### LocalSqsQueueInitializerクラス

テスト用キューを作成する。サーバの起動・停止は行わない（Floci は外部で起動する前提）。

##### startupメソッド（@PostConstruct）

###### 事前条件

- kenpoapp.async.sqslocal.enabled が true であること。
- Floci が起動しており、エンドポイントに接続できること（仮）。

###### 処理ロジック

1. 設定されたキュー名のキューを作成する。
2. 指定された遅延配信秒数（DelaySeconds）と可視性タイムアウト（VisibilityTimeout）を属性に設定する。

###### 例外

- なし。独自の例外は定義しない。

##### 終了処理

- 持たない。キューの削除は行わない。終了時にキューを削除するかどうかは未確定事項とする。

#### SqsClientLocalConfigクラス

ローカル用SQSクライアント（Floci向け）のBeanを定義する。

##### sqsClientメソッド（@Bean）

###### 事前条件

- kenpoapp.async.sqslocal.enabled が true であること。

###### 処理ロジック

1. エンドポイントを http://localhost:{port} に設定する（既定のportは4566）。
2. ダミーの資格情報（`test`）を設定する。
3. リージョンを設定する。
4. リトライモードをSTANDARDに設定し、可視性タイムアウトのインタセプタを登録する。

###### 例外

- なし。

#### LocalObjectStorageConfigクラス

Floci に接続するS3クライアントとオブジェクトストレージ関連のBeanを定義する。

##### 主なBean

| Bean | 説明 |
| --- | --- |
| S3AsyncClient | エンドポイントを http://{FQDN}:{ポート}（既定は http://localhost:4566）とし、パススタイルアクセスとマルチパート転送を有効にする。資格情報はダミー値（`test`）を用いる。 |
| ObjectStorageAccessor | オブジェクトストレージへのアクセスを提供する。 |
| S3TransferManager | ファイル転送を行う。 |
| BucketCreateInitializer | 設定されたバケットを作成する。 |

##### 例外

- なし。

#### LocalObjectStorageConfigurationPropertiesクラス

Floci 接続の設定プロパティ。prefix は `kenpoapp.object-storage.s3local` とする。

| プロパティ | 既定値 | 説明 |
| --- | --- | --- |
| fqdn | localhost | 接続先のホスト名。 |
| port | 4566 | 接続先のポート。 |
| region | ap-northeast-1 | S3のリージョン。 |
| bucket-names | sample-bucket | 作成するバケット名。 |
| access-key-id | test | ダミーのアクセスキー。 |
| secret-access-key | test | ダミーのシークレットキー。 |

#### BucketCreateInitializerクラス

設定されたバケットを作成する。機能は旧版から変更しない。

##### 処理ロジック

1. バケットの一覧を取得する（ListBuckets）。
2. 設定されたバケットを作成する（CreateBucket）。

###### 例外

- なし。

##### 呼び出し契機（未確定）

- 旧版では MinioServerManager から呼び出していた。代わりの契機は未決である。

#### InvalidCredentialsObjectStorageTestConfigクラス（テスト用）

誤った資格情報で既存のバケットに接続するS3クライアントを構成するテスト用設定クラス。認証エラー系テスト（ObjectStorageAccessFunctionAuthErrorTest）で利用する。

##### 処理ロジック

1. LocalObjectStorageConfigurationProperties の資格情報に `_invalid` を付けた値を用いて、S3AsyncClient を作成する。
2. 作成した S3AsyncClient を用いて、S3TransferManager と DefaultObjectStorageAccessor を作成する。

###### 例外

- なし。

#### UnreachableObjectStorageTestConfigクラス（テスト用）

接続できないポートに接続するS3クライアントを構成するテスト用設定クラス。接続不可の試験（ObjectStorageAccessFunctionMinioDownTest）で利用する。

##### 処理ロジック

1. 正しい資格情報を用いる。
2. エンドポイントのポートに1を加えた値（既定は4567）を用いて、S3AsyncClient を作成する。
3. 作成した S3AsyncClient を用いて、S3TransferManager と DefaultObjectStorageAccessor を作成する。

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
        // logExtension.getLogs("jp.or.kyoukaikenpo.kenpoapp", Level.WARN) で捕捉したログを検証する。
    }
}
```

1. 単体テスト（Ut）として実行する。
2. 警告レベル以上のログを捕捉するLogExtensionを登録する。
3. テスト対象の処理を実行する。
4. 捕捉したログを取得し、出力の有無や内容を検証する。

### Floci の起動（仮：外部起動）

> **注記（仮）: 以下は起動方式の仮案である。** 署名検証を有効にする設定（FLOCI_AUTH_VALIDATE_SIGNATURES）は、認証エラー系テストの案1を前提としている。

```yaml
services:
  floci:
    image: floci/floci:latest
    ports:
      - "127.0.0.1:4566:4566"
    environment:
      FLOCI_AUTH_VALIDATE_SIGNATURES: "true"
```

1. Floci をループバックのポート4566に公開する。
2. 署名検証を有効にする（既定は false）。認証エラー系テストで必要となる。
3. イメージのタグは未固定である（`latest` は仮。バージョン固定は未決）。

起動は次のコマンドで行う（仮）。

```
docker compose up -d
```

### SQSを有効にしたテスト設定

非同期処理のテストでは、application-ft-batch03.yml のように sqslocal の設定を有効にする。以下は同ファイルの設定内容（変更後）である。

```yaml
kenpoapp:
  batch:
    type: async
  async:
    sqslocal:
      enabled: true
      region: test-region
      port: 4566
      listener:
        delay-seconds: 1
    visibility-timeout: 1
    listener:
      queue-name: test-queue
      concurrency: 1
      receive-timeout: 800
```

1. ローカルSQSを有効にする。
2. リージョンとポートを指定する（ポートは Floci の 4566）。リージョン `test-region` は据え置く（Floci での受理は未確認）。
3. 遅延配信秒数を1秒に設定する（既定値は0秒）。
4. 可視性タイムアウトを1秒に設定する（既定値は30秒）。
5. キュー名、並列実行数（1）、リスナーの待機時間（800ミリ秒）を設定する。

### Floci を利用するオブジェクトストレージのテスト設定

オブジェクトストレージのテストでは、次のように s3local の設定を有効にする。Floci は前述の起動例で起動しておく。既定値（FQDN: localhost、ポート: 4566、リージョン: ap-northeast-1、バケット名: sample-bucket）を用いる。

```yaml
kenpoapp:
  object-storage:
    s3local:
      enabled: true
      fqdn: localhost
      port: 4566
      region: ap-northeast-1
      bucket-names: sample-bucket
      access-key-id: test
      secret-access-key: test
```

1. ローカルS3接続の設定を有効にする。
2. Floci のホスト名とポートを指定する。
3. リージョンを `ap-northeast-1` に指定する。
4. 作成するバケット名を指定する。
5. ダミーの資格情報（`test`）を指定する。

## その他

### 未確定事項（仮）

本書で仮としている事項を次に示す。判定後に本文へ反映する。

| No. | 事項 | 現状 | 状態 |
| --- | --- | --- | --- |
| 1 | Floci の採用可否 | 採用を前提に記載。ライセンスは公式トップページに MIT License と記載されているが、社内利用規約の確認は未了。 | 未決 |
| 2 | Floci の起動方式 | 外部起動（Docker Compose）を仮に採用。Testcontainers（Java）による自動起動は未採用の候補。 | 仮 |
| 3 | Floci のバージョン固定 | `floci/floci:latest` を仮に記載。変更案の確認時点のリポジトリ表示は 2.6.0。 | 未決 |
| 4 | 認証エラー系テストの構成 | 案1（署名検証を有効にした Floci を全テストで共用）を仮の第一案とする。案2（別インスタンス）、案3（省略）も候補。 | 未決 |
| 5 | 署名検証有効時の通常テスト | キー `test` は常に許可と記載されているが、通常テストが通るかは実機未確認。 | 未確認 |
| 6 | S3 の署名検証の設定 | `FLOCI_SERVICES_S3_ENFORCE_AUTH` の要否と既定値（false と記載）を実機で確認する必要がある。 | 未確認 |
| 7 | 認証エラー時の応答 | 未登録キーで 403 InvalidAccessKeyId となる想定。HeadObject の 403 はボディを持たないため、SDK 側で e.fwjc17.9018 などのコード判定に影響するかは未確認。 | 未確認 |
| 8 | BucketCreateInitializer の呼び出し契機 | MinioServerManager の代わりの契機は未決。 | 未決 |
| 9 | Floci 未起動時の挙動 | Springコンテキストの起動が失敗するかは未確認。 | 未確認 |
| 10 | S3 のリージョン | `ap-northeast-1` に決定。 | 決定 |
| 11 | SQS のリージョン | `test-region` を据え置き。Floci での受理は未確認。 | 未確認 |
| 12 | SQS の Queue URL | 既定の返却形式は `<base>/<account>/<queue-name>`。テスト実行環境から到達できる URL になるかを確認する。 | 未確認 |
| 13 | 終了時のキュー削除 | 行わない（変更案の時点）。 | 未決 |
| 14 | 接続不可テストのクラス名 | ObjectStorageAccessFunctionMinioDownTest を据え置き。改名は未決。 | 未決 |
| 15 | 検査用エンドポイントの利用 | Floci の `GET` / `DELETE /_aws/sqs/messages` を検証補助として使うかは任意。 | 未決 |

### 旧版からの変更点

| 区分 | 旧版 | 本版 |
| --- | --- | --- |
| 改名・縮小 | ElasticMQLocalExecutor（SQSRestServer の起動・停止を含む） | LocalSqsQueueInitializer（キュー作成のみ） |
| 改名 | SQSServerLocalConfig | LocalSqsQueueConfig |
| 改名 | SQSServerLocalConfigurationProperties | LocalSqsQueueConfigurationProperties |
| 改名 | S3LocalMinioConfig | LocalObjectStorageConfig |
| 改名 | S3LocalMinioConfigurationProperties | LocalObjectStorageConfigurationProperties |
| 改名 | InvalidCredentialsMinioTestConfig | InvalidCredentialsObjectStorageTestConfig |
| 改名 | UnreachableMinioTestConfig | UnreachableObjectStorageTestConfig |
| 削除 | MinioServerManager、MinioServerException | なし（Floci は外部起動） |
| 削除（依存） | 親POMの org.elasticmq:elasticmq-rest-sqs_3 | なし |
| 設定変更 | prefix `kenpoapp.object-storage.s3local.minio` | `kenpoapp.object-storage.s3local` |
| 設定変更 | 既定のポート 9000（MinIO）、9324（ElasticMQ） | 既定のポート 4566（Floci） |
| 設定変更 | 資格情報 `minioadmin` | 資格情報 `test` |

### システム基盤とのインタフェース

なし。Floci は、テスト環境のローカルプロセス（または Docker コンテナ）として動作し、本番のAWSサービスとは接続しない。資格情報はダミー値（`test`）を用いる。

### 利用するDBテーブル

本機能固有のテーブルは利用しない。DBUnitで投入するテーブルは、各テストのデータセットに含まれるものを対象とする。

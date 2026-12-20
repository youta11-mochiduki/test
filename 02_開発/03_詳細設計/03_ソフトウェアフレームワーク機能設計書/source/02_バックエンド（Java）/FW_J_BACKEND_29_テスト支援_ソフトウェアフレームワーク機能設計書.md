# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_29：テスト支援）

> 本書は仮作成版である。流用元ソースコード（yysk-fw-upgrade-r903-spring-boot-4.1.3）から、テスト支援の目的で作られている機能を洗い出して起こしたものであり、レビューを経て確定する。
>
> 本書は、SQS・S3 のテストで AWS 代替ツール（Floci、ElasticMQ、MinIO など）に依存しない版である。SQS・S3 のクライアントは、テストコード内で Mockito のモックに置き換える。
>
> 旧版（ElasticMQ および MinIO を前提とした版）は「FW_J_BACKEND_29_テスト支援_ソフトウェアフレームワーク機能設計書_yysk.md」に、Floci を前提とした版は「FW_J_BACKEND_29_テスト支援_ソフトウェアフレームワーク機能設計書_floci.md」に残す。

## 機能概要

### 概要

業務APおよびフレームワーク自体の機能テスト、処理結合テスト、単体テストを効率よく実施するための支援機能を提供する。主に次の機能で構成する。

- テスト種別を表すアノテーション（@Ft、@It、@Ut）と、Mavenプロファイルによるテスト種別ごとの実行制御
- DBUnitを用いたテストデータの投入（CSV形式、XLS形式）
- テスト中のログ出力の検証（LogExtension）
- SQS・S3 のクライアントをモック（Mockito）に置き換えるテスト環境の構築（AWS 代替ツールは使用しない）
- 認証エラーおよび接続不可を模擬するテスト用の設定クラス
- テスト用の設定クラスおよび@MockitoBeanによる、テスト時のBeanの差し替え

### API一覧

本機能のうち、テストコードから直接利用するAPIを以下に示す。認証エラー系・接続不可のテスト用設定クラスは、テストクラスの`@SpringBootTest(classes = ...)`で指定する。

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
- AWS SDK（S3、SQS）: テストで置き換える対象のクライアント型としてのみ参照する。AWS への接続は行わない。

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
| AWS SDK（SQS、S3） | テストでモックに置き換える対象の型（SQSクライアント、S3AsyncClient）として参照する。AWSへの接続は行わない。 |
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
        Doubles["SQS・S3クライアントのモック<br>（Mockito）"]:::lib
    end

    Tests --> LogExt
    Tests --> DbLoader
    Tests --> MockBean
    Tests --> TestCfg
    MockBean --> Doubles
    TestCfg --> Doubles
```

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.test.tag | Ft、It、Ut | テスト種別を表すメタアノテーション。JUnitのタグとSpringのアクティブプロファイルを設定する。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.test.dbunit | CsvDataSetLoader | DBUnitのCSV形式データセットを読み込むローダ。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.test.dbunit | XlsDataSetLoader | DBUnitのXLS形式データセットを読み込むローダ。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.test.extension | LogExtension | テスト中のログ出力を捕捉し、検証用のアクセス手段を提供するJUnit拡張。 |
| ft.fw.j.common17.config | InvalidCredentialsObjectStorageTestConfig | 認証エラーを模擬するS3AsyncClientのモックを作成するテスト用設定クラス（認証エラー系テスト用）。 |
| ft.fw.j.common17.config | UnreachableObjectStorageTestConfig | 接続できない状態を模擬するS3AsyncClientのモックを作成するテスト用設定クラス（接続不可の試験用）。 |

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

#### SQS・S3のテストダブル

SQSとS3を利用する処理のテストでは、AWS SDKのクライアントをMockitoのモックに置き換える。AWS代替ツール（Floci、ElasticMQ、MinIOなど）は起動も接続も行わない。テストの実行に Docker やローカルサーバを必要としない。

- SQS: SQSクライアントのモックを作成し、キューURLの取得（GetQueueUrl）、送信（SendMessage）、受信（ReceiveMessage）、削除（DeleteMessageBatch）の応答を各テストで定義する。
- S3: S3AsyncClient のモックを作成し、各操作（HeadObject、GetObject、PutObject など）の応答を各テストで定義する。必要に応じて ObjectStorageAccessor 自体をモックに置き換える。
- 検証: モックへの呼び出し内容（キューURL、バケット名、リクエストの属性など）を検証し、本フレームワークが AWS SDK へ渡す内容を確認する。

##### 制約

- モックは AWS SDK の HTTP 通信、署名、リクエストの組み立てを経由しない。そのため、接続先への到達性、署名検証、SDK のリトライ動作は検証しない。
- 応答とエラーは、各テストでモックに与えた値に従う。AWS の実際の応答（エラーコードやリージョン制約など）との一致は保証しない。
- キューの作成（DelaySeconds、VisibilityTimeout の指定）や終了時の後片付けは行わない。遅延配信と可視性タイムアウトの動作は再現しない（未決事項）。

#### 認証エラー系・接続不可のテスト

> **注記（仮）: 本節は構成案である。** モックによる模擬であり、実際の AWS の応答との一致は検証していない。

##### 認証エラー系テストの目的と仕組み

- 目的: S3 が認証エラー（403）を返したときに、本フレームワークがそれをエラーとして扱うことを確認する。対象は ObjectStorageAccessFunctionAuthErrorTest（テストケース34、55、60）である。
- 仕組み: InvalidCredentialsObjectStorageTestConfig が S3AsyncClient のモックを作成する。モックは、既存のバケットへの操作に対して、ステータス 403・エラーコード InvalidAccessKeyId の S3Exception を送出するよう設定する。
- 期待結果: SystemException にラップされ、S3Exception のステータスは 403 となる。メッセージのコードは e.fwjc17.9018、e.fwjc17.9004、e.fwjc17.9017 である。

##### 接続不可の模擬

- UnreachableObjectStorageTestConfig が S3AsyncClient のモックを作成する。モックは、すべての操作で SdkClientException（接続できない旨）を送出するよう設定する。
- 実際のポートには接続しない。接続不可は、SDK の例外として模擬する。
- 対象は ObjectStorageAccessFunctionMinioDownTest とする（テストクラス名の変更は未決）。このテストは別のSpringコンテキストで実行する。

#### テスト用Beanの差し替え

テストでは次の方法でBeanを差し替える。

- @MockitoBean: Springコンテキスト内のBeanをモックに置き換える。kenpoapp-fw-commonのテストでは、SesMailClientOperatorTest、GoogleDriveAccessFromAuthJsonTest、GoogleDriveAccessFromWIFTestで利用する。
- テスト用設定クラス: S3の異常系を模擬するために、S3AsyncClient のモックを設定したクラスを用いる。誤った資格情報（InvalidCredentialsObjectStorageTestConfig）または接続不可（UnreachableObjectStorageTestConfig）の応答を設定する。接続不可のテスト（ObjectStorageAccessFunctionMinioDownTest）は、別のSpringコンテキストで実行する。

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

#### InvalidCredentialsObjectStorageTestConfigクラス（テスト用）

認証エラーを模擬する S3AsyncClient のモックを作成するテスト用設定クラス。認証エラー系テスト（ObjectStorageAccessFunctionAuthErrorTest）で利用する。

##### 処理ロジック

1. S3AsyncClient のモックを作成する。
2. 既存のバケットへの操作に対して、ステータス 403・エラーコード InvalidAccessKeyId の S3Exception を送出するよう設定する。
3. モックを用いて、S3TransferManager と DefaultObjectStorageAccessor を作成する。

###### 例外

- なし。

#### UnreachableObjectStorageTestConfigクラス（テスト用）

接続できない状態を模擬する S3AsyncClient のモックを作成するテスト用設定クラス。接続不可の試験（ObjectStorageAccessFunctionMinioDownTest）で利用する。

##### 処理ロジック

1. S3AsyncClient のモックを作成する。
2. すべての操作に対して SdkClientException（接続できない旨）を送出するよう設定する。
3. モックを用いて、S3TransferManager と DefaultObjectStorageAccessor を作成する。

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

### SQS・S3を利用するテストでのモック設定

SQS・S3を利用する処理のテストでは、クライアントをモックに置き換える。外部の AWS 代替ツールの起動は不要である。以下は利用イメージである（擬似コード）。

```java
// (1)
@Ft
class SampleAsyncFunctionTest {

    // (2)
    @MockitoBean
    SqsClient sqsClient;

    // (3)
    @Test
    void sampleTest() {
        // (4)
        // テストごとに sqsClient の応答を定義し、処理を実行する。
    }
}
```

1. テスト種別Ftを付与する。
2. SQSクライアントをモックに置き換える。
3. テストメソッドを定義する。
4. モックの応答を定義し、処理を実行して結果を検証する。

S3AsyncClient も同様に `@MockitoBean` で差し替える。認証エラー系・接続不可のテストは、テスト用設定クラス（InvalidCredentialsObjectStorageTestConfig、UnreachableObjectStorageTestConfig）を用いる。

## その他

### 未確定事項（仮）

本書で仮としている事項を次に示す。判定後に本文へ反映する。

| No. | 事項 | 現状 | 状態 |
| --- | --- | --- | --- |
| 1 | モックによる模擬の範囲 | SQS・S3 のクライアントをモックに置き換える。AWS SDK の HTTP 通信・署名は経由しない。 | 仮 |
| 2 | 実 AWS との結合確認 | 本書の対象外。開発用 AWS アカウントでの確認を行うかは未決。 | 未決 |
| 3 | 遅延配信・可視性タイムアウトの扱い | モックでは再現しない。これらに依存するテストの扱いを決める必要がある。 | 未決 |
| 4 | 認証エラー時の応答 | モックに与えた 403・エラーコードに従う。実 AWS の応答（HeadObject の 403 はボディを持たない等）との一致は未確認。 | 未確認 |
| 5 | 認証エラー系テストの扱い | モックで模擬して存続させる（仮）。実 AWS の挙動を検証しないことを許容するかは未決。省略も候補。 | 未決 |
| 6 | BucketCreateInitializer の扱い | 廃止を前提とする（バケットはモックで扱う）。既存テストがバケットの存在を前提とする場合の扱いは未決。 | 未決 |
| 7 | 接続不可テストのクラス名 | ObjectStorageAccessFunctionMinioDownTest を据え置き。改名は未決。 | 未決 |
| 8 | 本番コードのローカル支援クラス | SqsClientLocalConfig など sqslocal・s3local 関連の main クラスを削除する前提。削除の影響範囲は未確認。 | 未決 |

### Floci版からの変更点

| 区分 | Floci版 | 本版 |
| --- | --- | --- |
| 削除 | Floci（外部起動、Docker Compose の利用例、起動方式の候補） | なし（AWS 代替ツールを使用しない） |
| 削除 | SqsClientLocalConfig、SqsClientLocalConfigurationProperties | なし（SQSクライアントはモックに置き換える） |
| 削除 | LocalSqsQueueConfig、LocalSqsQueueInitializer、LocalSqsQueueConfigurationProperties | なし |
| 削除 | LocalObjectStorageConfig、LocalObjectStorageConfigurationProperties、BucketCreateInitializer | なし（S3AsyncClient はモックに置き換える） |
| 変更 | 認証エラー系テストは署名検証を有効にした Floci に対して実行 | モックが 403 の S3Exception を送出 |
| 変更 | 接続不可テストは Floci が待ち受けないポートに接続 | モックが SdkClientException を送出 |
| 設定変更 | `kenpoapp.async.sqslocal.*`、`kenpoapp.object-storage.s3local.*` | 設定なし |

### システム基盤とのインタフェース

なし。テストダブル（モック）はテストプロセス内でのみ動作し、AWS を含む外部サービスには接続しない。

### 利用するDBテーブル

本機能固有のテーブルは利用しない。DBUnitで投入するテーブルは、各テストのデータセットに含まれるものを対象とする。

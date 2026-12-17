# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_04：DBアクセス制御(RDB)）

## 機能概要

### 概要

APからRDBの操作を実行できる機能を提供し、AP開発者が業務ロジックに注力できるよう支援を行う。

本機能が提供する機能は以下のとおりである。

- RDBの接続情報や物理的な位置情報をAPから隠蔽

- ORマッピング

- データベースとのコネクションのプール

- トランザクションの種類に応じて接続先DBをリードレプリカに動的に切り替え

- テーブルの共通カラムの自動設定処理

- SQL発行のデバッグログ出力

### API一覧

本機能は、Spring Boot、MyBatis等のライブラリの標準機能で実現する機能は以下のとおりである。

| 機能 | 実現方式 |
| --- | --- |
| RDBの接続情報や物理的な位置情報をAPから隠蔽 | Spring Frameworkの標準機能を利用 |
| ORマッピング | MyBatis3 を利用 |
| SQL発行のデバッグログ出力 | MyBatis3 を利用 |
| データベースとのコネクションのプール | HikariCPを利用 |

本機能のAPIの詳細については、[Spring FrameworkのDB接続に関するガイドライン](https://docs.spring.io/spring-boot/reference/data/sql.html#data.sql.datasource.connection-pool)、[TERASOLUNAのデータベース（MyBatis3編）](https://terasolunaorg.github.io/guideline/current/ja/ArchitectureInDetail/DataAccessDetail/DataAccessMyBatis3.html)を参照すること。

一方、以下の機能は、標準機能を拡張した独自のAPIを提供する。

| 機能 | 実現方式 |
| --- | --- |
| リードレプリカへの動的な接続切替 | オンライン処理に関して@Transactionalアノテーションの属性値に基づき動的に切替する機能を実装 |
| テーブルの共通カラムの自動設定処理 | MyBatisの@Mapperに対するAOPを用いてDB更新直前にログインユーザ情報を取得して登録者と更新者および、登録日時と更新日時を自動設定する機能を実装 |

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 書き込みトランザクション接続 | @Transactional もしくは @Transactional(readOnly=false) | @TransactionalはSpringの標準機能が提供するアノテーションであるが、本機能により、書き込み可能なトランザクションではプライマリDBに自動で接続を行う。 |
| 読み取り専用トランザクション接続 | @Transactional(readOnly=true) | 読み取り専用のトランザクションではリードレプリカDBに自動で接続を行う。 |
| 登録・更新者情報の設定処理 | @Mapper | MyBatisの標準機能が提供するアノテーション。<br>DBアクセス処理（@Mapper付与クラスのメソッドの呼び出し）時、登録・更新者情報取得用インタフェースから取得したユーザ情報を永続化対象データオブジェクトであるEntityに反映することで、作成・更新者情報を対応するテーブルのレコードへ反映する。 |
| Entityの基底クラス | BaseEntityクラス | 共通カラムの情報を持つEntityの基底クラス。Entityを定義する際は、基本このクラスを継承して実装する。 |
| 作成・更新者情報取得用インタフェース<br>作業者ID取得 | UserProvider.getCurrentUserId()メソッド | テーブルの登録・更新者のユーザ情報を取得するため業務APが実装するインタフェースで、登録・更新者情報に設定するユーザIDを設定する。 |
| DBアクセス例外のタイムアウト判定 | DatabaseAccessUtils.isQueryTimeout (DataAccessException)メソッド | DBで発生した例外がクエリタイムアウトによるエラーかどうかを判定する。<br>PostgreSQLのエラーコードで判定するため、PostgreSQL以外のDBでは利用できないため注意。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot:spring-boot-starter-jdbc | JDBCを使用するための処理を簡素化する抽象化レイヤー。動的な接続切替にて必要な機能を利用する。 |
| org.mybatis:mybatis | オブジェクトとデータのマッピングを行うO/R Mapperのフレームワーク。 |
| com.zaxxer:HikariCP | HikariCPを含むライブラリで、JDBCコネクションプールを提供する。 |
| org.postgresql:postgresql | 本システムで利用するRDBであるPostgreSQLのJDBCドライバーを提供する。 |
| org.terasoluna.gfw:terasoluna-gfw-common | MyBatis利用時のLIKE検索時のエスケープ処理を提供するライブラリ。 |

### コンポーネント構成

#### 主要コンポーネント

本機能を構成する主要コンポーネントとその関連を以下に示す。

- コンポーネント図

![](images/FW_J_COMMON_04/image1.png)

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| ― | application.yaml | Spring 標準の設定ファイル。<br>プライマリDBとリードレプリカDBの接続情報を記述する。 |
| ― | プライマリDB | 書き込み用DB。 |
| ― | リードレプリカDB | 読み込み専用DB。 |
| javax.sql.DataSource | DataSource | プロパティファイルよりメッセージを取得する。 |
| org.springframework.dao | DataAccessException | Spring Frameworkが提供する例外で、DBアクセス時に発生したエラーをラップする。 |
| org.springframework.jdbc.<br>datasource.lookup | AbstractRoutingDataSource | 接続先DBのルーティングインタフェース。 |
| jp.or.kkh.yysk.fw.common.context | UserProvider | 更新者情報の設定用インタフェース。業務APは、更新者情報へ登録するために本インタフェースを実装する。 |
| jp.or.kkh.yysk.fw.common.datasource | CustomRoutingDataSource | 接続先DBルーティングクラス。 |
| jp.or.kkh.yysk.fw.common.datasource | MapperAspect | 共通カラムの設定処理のため、認証情報を参照し、Entityに更新情報を設定するクラス。 |
| jp.or.kkh.yysk.fw.common.datasource.util | DatabaceAccessUtils | 本機能が提供するUtilクラス。 |
| jp.or.kkh.yysk.common.entity | BaseEntity | 共通カラムのフィールドを持つクラス。 |
| 業務ロジックのパッケージ構成に依存 | (ServiceImpl) | 業務ロジックの実装クラス。<br>DB接続先切替のための@Transactionalを利用する。 |
| 業務ロジックのパッケージ構成に依存 | (Repository) | 共通カラムの設定処理のきっかけとなる@Mapperを付与したクラス。 |
| 業務ロジックのパッケージ構成に依存 | (Entity) | BaseEntityを継承したクラス。 |
| 業務ロジックのパッケージ構成に依存 | UserProviderImpl | 更新者情報の設定用インタフェースの実装クラス。<br>業務APが作成する。 |

#### DataSourceConfigのBean定義

リードレプリカへの動的な接続切替を実現するにあたり、DataSourceのBean定義の構成を以下に示す。

- コンポーネント図

![](images/FW_J_COMMON_04/image2.png)

- コンポーネント一覧

| 親コンポーネント | コンポーネント | 説明 |
| --- | --- | --- |
| Spring Framework | PlatformTransactrionManager　(DataSourceManager) | DataSourceのDIを行い、DB接続を行う。 |
| DataSourceConfig.java | LazyConnectionDataSourceProxy | Transactionアノテーションのコネクション振り分けを行うため、遅延フェッチできるようにする。 |
| DataSourceConfig.java | CustomRoutingDataSource | 書き込み、読み込みのDataSourceの振り分けを行う。 |
| DataSourceConfig.java | WriteDataSource | 書き込み用DataSource |
| DataSourceConfig.java | ReadDataSource | 読み込み用DataSource |

### 実現方式

#### ライブラリ概要

##### MyBatis3

MyBatis3はO/R Mapperの一つだが、データベースで管理されているレコードとオブジェクトをマッピングするという考え方ではなく、SQLとオブジェクトをマッピングするという考え方で開発されたO/R Mapperである。そのため、正規化されていないデータベースへアクセスする場合や、発行するSQLをO/R Mapperに任せずに、アプリケーション側で完全に制御したい場合に有効なO/R Mapperである。

MyBatis3：<https://mybatis.org/mybatis-3/ja/index.html>

##### HikariCP

HikariCP（ヒカリシーピー）は、高速かつ軽量なJDBCコネクションプールのライブラリ。コネクションプールとは、WEBサーバがDBサーバに対して作ったコネクションを使いまわせるように、コネクションを貯めておくことを示す。コネクションを作成するのはオーバーヘッドが大きく、大量のアクセスがあった際に都度コネクションを生成していると遅延が発生し、DBサーバのポートが枯渇してしまう。一度作ったコネクションを使いまわすことでコネクション作成にかかるオーバーヘッドを減らし、遅延なくアクセスを行えることがメリットである。

#### 標準的な機能

下記機能については、Spring FrameworkおよびMyBatis3、HikariCPの標準機能を用いて実現する。

- DBアクセスおよびORマッピング

- SQLのデバッグログ出力

- DB接続情報の隠蔽

- DBコネクションプーリング

#### リードレプリカへの動的な接続切替

オンライン処理については、「FW_J_COMMON_05 トランザクション管理」の機能である @Transactionalをフックし、readOnlyの設定値（true/false）によって、接続先のエンドポイントを切り替える。

事前準備として、SpringBootのプロパティ（application.ymlの設定ファイルまたはSSMパラメータストア等）にプライマリDBとリードレプリカDB二つの接続先情報を記載する。

接続先のエンドポイントを切り替える必要のないAPでも動作するように、プロパティの設定値により機能の有効無効を切り替えられるようにする。

実装では、AbstractRoutingDatasoucesを拡張したクラスで、@TransactionalのreadOnlyの設定値を判定し接続タイプを振り分ける。拡張クラスを用いてDataSourceのBean定義を行い、接続タイプに応じてトランザクションの切り替えを行えるようにする。

なお、アプリケーション起動時のコネクション生成時には、実際にトラザクションが発生しておらず、@Transactionalによるトランザクションの切り替え判定をおこなえないため、LazyConnectionDataSourceProxyを利用しDBコネクションの遅延フェッチを行うようにする。

#### テーブルの共通カラムの自動更新

本システムのDBアクセスで利用するMyBatisは、SQLの発行を行う際に@Mapperが付与されたクラスの呼び出しを行う。

本機能では、DBアクセスメソッド（@Mapperが付与されたインタフェースのメソッド）の引数であるEntityオブジェクトが継承するBaseEntityが持つ登録・更新情報を設定するAspectの処理と、登録・更新者情報となるユーザ情報を取得するためのUserProviderインタフェースを提供する。

業務APは、登録・更新者情報に設定するためのユーザIDを取得する処理をUserProviderインタフェースに実装する。

ログイン後の認証情報からのユーザIDの取得方法としては「FW_J_ONLINE_07 IDPW認証」が提供するAPIを利用する。

#### DB接続方式

本システムでは、クラウドのRDBサービスとして、RDS Aurora for PostgresSQLを利用する。

MSAによる複数APのコンテナからの接続要求やAWS Batchのようなサーバレスコンテナからの接続要求に対してのコネクションプーリングの効率的な利用、DBフェイルオーバ時の復旧時間短縮等の目的から、RDS Proxyを用いてDB接続を行う。

RDS Auroraはリードレプリカに対応しており、書き込み可能なDBトランザクション用の接続は同サービスの「クラスターエンドポイント」、読み取り専用DBトランザクション用の接続は「リーダーエンドポイント」を利用する。

なお、DBの認証情報は、Secrets Managerにより管理され、AP起動時に「FW_J_COMMON_08_プロパティ管理」機能のSpring Cloud for AWSのシークレットマネージャ統合機能を使って安全に取得する。

DB接続の構成を以下に示す。

- コンポーネント図

![](images/FW_J_COMMON_04/image3.png)

- コンポーネント一覧

| コンポーネント | 説明 |
| --- | --- |
| ECS<br>（またはAWS Batch） | アプリケーションが搭載されるECS（またはAWS Batch）。<br>本機能が、書き込み／読み取りの接続先の振り分けを行う。 |
| Secrets Manager | RDS Proxyのプロキシ毎に、IDとパスワードの認証情報を管理する。 |
| RDS Proxy | 接続先のエンドポイントの振り分けを行う。 |
| Amazon Aurora | 本システムで利用するRDB。<br>書き込み／読み取り用にそれぞれのエンドポイントを提供する。 |

#### DBアクセス例外のクエリタイムアウトの判定

本システムでは、ユーザの要件上、あいまい検索（中間一致や部分一致などインデックスが無効になるような検索）が必要になるケースがある。

クエリの実行時間が長時間になってしまうオンライン処理の場合、ServiceImplのメソッドにて、対象のSQL内で”SET LOCAL statement_timeout”文等を設定するか、@Transactionalのtimeout属性の指定を行うことで、タイムアウト設定がして、発生させてDBのリソースを開放することができる。

クエリタイムアウトが発生した場合、DBアクセス例外は、Spring FrameworkによってDataAccessExceptionとしてスローされる。DataAccessExceptionは、クエリタイムアウト以外の原因もふくまれるため、例外の発生原因がクエリタイムアウトかどうかを判定するユーティリティメソッドisQueryTimeoutメソッドを提供する。

PostgreSQLでクエリタイムアウトが発生したときは、SQLStateにQUERY_CANCELED（クエリキャンセル　エラーコード：57014）が設定される。

本メソッドでは、DataAccessExceptionの原因例外（cause）に設定される、本システムが利用するDBエンジンであるPostgresSQLの例外（PSQLException）の情報から、当該エラーコード値かどうかの判定を行う。

なお、PostgreSQLのエラーコード57014に対してマッピングされる例外はSpring Framework ver6.1まではDataAccessResourceFailureExceptionだったが、ver6.2より、QueryTimeoutExceptionでスローされるようになった。Spring Bootのバージョンアップに伴いSpring Frameworkのバージョンアップも上がることから、両例外を広くキャッチできるようにメソッドの引数をDataAccessExceptionで受け取るようにしている。

PostgreSQLのエラーコードの詳細は、[PostgreSQLの公式ドキュメント](https://www.postgresql.jp/document/17/html/errcodes-appendix.html) および [PostgreSQLのリファレンス](https://jdbc.postgresql.org/documentation/publicapi/org/postgresql/util/PSQLState.html#QUERY_CANCELED)を参照すること。

また、本システムのように、AWS環境の構成によっては、RDS Proxyを利用している場合、現在、RDS ProxyがPostgreSQLのクエリキャンセルをサポートしていないため、@Transactionalのtimeout属性の方法を使用した場合にSpring Frameworkがタイムアウトでクエリキャンセルしたとしてもうまく動作しない。

- Aurora PostgreSQL の追加の制限事項<https://docs.aws.amazon.com/ja_jp/AmazonRDS/latest/AuroraUserGuide/rds-proxy.html#rds-proxy.limitations-pg>

このため、DBエンジン側でタイムアウト指定を明示する必要があるため、SQL内でSET LOCAL statement_timeout文を設定する方法を使用する必要があることに注意すること。

## 機能詳細

### API仕様

#### DBアクセス処理の実装

DBアクセスおよびORマッピングの機能として、MyBatisを使用する。

MyBatisのAPIの詳細については[MyBatis3の公式ドキュメント](https://mybatis.org/mybatis-3/ja/index.html) もしくは[TERASOLUNAのデータベース（MyBatis3編）](https://terasolunaorg.github.io/guideline/current/ja/ArchitectureInDetail/DataAccessDetail/DataAccessMyBatis3.html)を参照すること。

#### リードレプリカへの動的な接続切替

#### @Transactional もしくは @Transactional(readOnly=false)

Spring Frameworkが提供するアノテーションである。

本機能では、readOnly属性の値から、書き込みを伴う処理に対応するプライマリDBへ接続しトランザクション処理を実行する。

本システムでは、AWSのRDS Auroraを利用することから、Auroraのクラスターエンドポイントに接続される。

#### @Transactional(readOnly=true)

Spring Frameworkが提供するアノテーションである。

本機能では、readOnly属性の値から、読み取り専用の処理に対応できるリードレプリカDBへ接続し、トランザクション処理を実行する。

本システムでは、AWSのRDS Auroraを利用することから、Auroraのリーダーエンドポイントに接続される。

#### テーブルの共通カラムの自動更新

#### @Mapper

MyBatisの標準機能が提供するアノテーション。

本機能では、@Mapperが付与されているクラスのメソッド呼び出しを検知し、メソッドの引数である永続化対象データのEntityクラスがBaseEntityクラスを継承している場合に、BaseEntityに更新者の情報を設定する。以下のようにデータを設定することで、対応するテーブルのレコードの当該列へも値が登録・更新される。

- INSERT時

  - 指定された更新者情報のユーザIDを、登録者、更新者に設定する。

  - APサーバで取得したシステム日時を、登録日時、更新日時に設定する。

- UPDATE時

  - 指定された更新者情報のユーザIDを、更新者に設定する。

  - APサーバで取得したシステム日時を、更新日時に設定する。

#### BaseEntityクラス

テーブル更新時に設定する共通カラムのフィールドを定義する。

業務APが、更新対象のテーブルと対応する永続化対象データのEntityクラスを作成する際は、本クラスを継承する必要がある。

本クラスで保持するフィールドを以下に示す。

当該フィールドだけを持つクラスで、getter/setter以外のメソッドの提供は行わない。

なお、Spring Boot、MyBatisの「mybatis.configuration.map-underscore-to-camel-case」プロパティを「true」することで、例えば、テーブルアクセス時、「created_by」カラムと、「created_by」フィールドが自動マッピングされる。

| フィールド名 | データ型 |  | 説明 |
| --- | --- | --- | --- |
| createdBy | String | 可 | 共通カラムの登録者への設定値 |
| createdAt | LocalDateTime | 可 | 共通カラムの登録日時への設定値 |
| updatedBy | String | 可 | 共通カラムの更新者への設定値 |
| updatedAt | LocalDateTime | 可 | 共通カラムの更新日時への設定値 |

#### UserProviderインタフェース

BaseEntityクラスのフィールドに設定する登録、更新者のユーザ情報を取得するためのインタフェースである。業務APは本インタフェースを実装し、共通カラムに設定する更新者情報を返却する処理を作成する。

本インタフェースで実装すべきメソッドの一覧を以下に示す。また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| getCurrentUserId | 作業ユーザID取得 | I | - | - | - |
| getCurrentUserId | 作業ユーザID取得 | O | 作業ユーザID | userId | Stirng |

###### UserProvider.getCurrentUserId()メソッド

作成・更新者情報に設定するユーザIDを取得する。現在のテーブルの登録・更新者のユーザ情報を取得するため、業務APは当該メソッドを実装する必要がある。

###### 事前条件

なし。

###### 入力情報

なし。

###### 出力情報

| 論理項目名   | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 作業ユーザID | \-         | Stirng   | \-   |

###### 処理ロジック

業務APが実装する。

###### 例外

なし。

#### DBアクセス制御のユーティリティ機能

#### DatabaseAccessUtilsクラス

本クラスで実装するメソッドの一覧を以下に示す。また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| isQueryTimeout | PostgreSQLによるDBアクセス例外のタイムアウト判定 | I | DBアクセス例外 | e | DataAccessException- |
| isQueryTimeout | PostgreSQLによるDBアクセス例外のタイムアウト判定 | O | 例外の判定結果 | - | boolean |

###### DatabaseAccessUtils.isQueryTimeout (DataAccessException)メソッド

DBアクセス例外が、クエリタイムアウトが原因による例外かどうかを判定する。

対象のSQL内で”SET LOCAL statement_timeout”文等を設定するか、@Transactionalのtimeout属性の指定を行うことで、クエリタイムアウトが発生した場合、

QueryTimeoutException、DataAccessResourceFailureExceptionの2つの例外が発生しうる（詳細は「[2.3.6](#dbアクセス例外のクエリタイムアウトの判定)[DBアクセス例外のクエリタイムアウトの判定](#dbアクセス例外のクエリタイムアウトの判定)」を参照）。これらはいずれもDataAccessExceptionを継承するため、DataAccessExceptionを引数に受け取って、その原因例外とエラーコードを検証する。

###### 事前条件

RDSにPostgreSQLを利用していること。

PostgreSQLでなくてもエラーは発生しないが、適切な判定は行えなくなる。

###### 入力情報

| 論理項目名     | 物理項目名 | データ型            | 備考 |
| --- | --- | --- | --- |
| DBアクセス例外 | e          | DataAccessException | \-   |

###### 出力情報

| 論理項目名                     | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| クエリタイムアウトかの判定結果 | \-         | boolean  | \-   |

###### 処理ロジック

1.  DBアクセス例外の原因がPSQLException、かつ、SQLSateがクエリキャンセル（エラーコード：57014）の場合はtrueを返却する。

###### 例外

なし。

### プロパティ／環境変数

本機能で使用するプロパティについては、「FW_J_COMMON_08 プロパティ管理」の機能を利用し、Spring Bootのプロパティに設定する。

設定ファイル（application.yml）では、環境依存の設定は、プロファイルに応じた設定ファイルapplication-(プロファイル名).ymlを作成し、適切な管理を行う必要がある。

また、クラウド環境上の動作においては、接続情報等はSystems Managerパラメータストアに、認証情報は、SecretsManagerに管理されているものを取得する。

詳細については「FW_J_COMMON_08 プロパティ管理」を参照すること。

Spring Bootの標準のDBアクセス機能の設定については、[Spring Bootのプロパティの公式ドキュメント](https://docs.spring.io/spring-boot/appendix/application-properties/index.html#appendix.application-properties.data)のspring.datasource.\*のプロパティを参照のこと。

リードレプリカへの動的な接続切替機能でのプロパティは、yysk.datasource.replication.\*のプロパティに、標準のDBアクセス機能と同様プロパティを定義している。

詳細は以降の表を参照のこと。

HikariCPのコネクションプールに関する設定も、spring.datasource.hikari.\*のプロパティも必要に応じてapplication.ymlへの設定を行うこと。

本システムで利用するAurora for Postgre SQLのJDBCは、デフォルトの設定であるautoCommit=trueだとDBのカーソルが利用されず、大量データを処理するバッチAPの処理ではOutOfMemoryエラーが発生する可能性がある。そのため、バッチAPの設定ではautoCommit=falseが必須である。

HikariCPの設定内容については、[HikariCPのドキュメント](https://github.com/brettwooldridge/HikariCP)、[HikariCPの環境設定方法](https://github.com/brettwooldridge/HikariCP?tab=readme-ov-file#gear-configuration-knobs-baby)を参照すること。

リードレプリカへの動的な接続切替機能でのプロパティは、yysk.datasource.replication.read.hikari.\*、yysk.datasource.replication.read.hikari.\*のプロパティに、標準のHikariCPと同様プロパティを定義している。

詳細は以降の表を参照のこと。

SQLのデバッグログ設定は、開発用のプロファイルの設定ファイル（appplication-dev.yml）にlogging.level.\*プロパティを記載する等して、本番稼働の際には出力しないような設定とする。

MyBatisの設定については、[MyBatisのドキュメント](https://mybatis.org/spring-boot-starter/mybatis-spring-boot-autoconfigure/#configuration)を参照すること。

代表的なプロパティの利用方法は、「[4.3.3](#mybatisの設定)[MyBatisの設定](#mybatisの設定)」を参照のこと。

| プロパティ名称 | プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- | --- |
| spring.datasource | spring.datasource | - | - |  | DB接続先の振り分けを行わない場合のデータソース設定<br>Spring Boot標準の設定 |
|  | url | - | JDBC接続文字列 | - | 同上 |
|  | username | - | DBユーザ名 | - | 同上 |
|  | password | - | DBユーザのパスワード | - | 同上 |
|  | driverClassName | - | JDBCドライバクラス名 | - | 同上 |
|  | hikari.* | - | HikariCPのプロパティ | - | 同上 |
|  | hikari.autoCommit | △ | オートコミットの設定<br>true :有効<br>false:無効 | - | 同上<br>バッチAPはfalse必須 |

次ページへ

| プロパティ名称 | プロパティ名称 | プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| yysk.datasource.replication | yysk.datasource.replication | yysk.datasource.replication | - | - | - | DB接続先の振り分けを行う場合のデータソース設定 |
|  | enabled | enabled | - | true:設定を有効化<br>false:設定を無効化 | true | DB接続先の振り分けを行う設定の有効化 |
|  | read | read | - |  | - | Read用DB接続情報<br>Spring Boot標準の設定と同様に設定可能 |
|  |  | url | - | JDBC接続文字列 | - | 同上 |
|  |  | username | - | DBユーザ名 | - | 同上 |
|  |  | password | - | DBユーザのパスワード | - | 同上 |
|  |  | driverClassName | - | JDBCドライバクラス名 | - | 同上 |
|  |  | hikari.* | - | HikariCPのプロパティ |  | 同上 |
|  |  | hikari.autoCommit | - | オートコミットの設定 |  | 同上<br>バッチAPはfalse必須 |
|  | write | write | - | - | - | Write用接続情報<br>Spring Boot標準の設定と同様に設定可能 |
|  |  | url | - | JDBC接続文字列 | - | 同上 |
|  |  | username | - | DBユーザ名 | - | 同上 |
|  |  | password | - | DBユーザのパスワード | - | 同上 |
|  |  | driverClassName | - | JDBCドライバクラス名 |  | 同上 |
|  |  | hikari.* |  | HikariCPのプロパティ | - | 同上 |
|  |  | hikari.autoCommit |  | オートコミットの設定 | - | 同上<br>バッチAPはfalse必須 |
| logging.level.*（対象パッケージ） | logging.level.*（対象パッケージ） | logging.level.*（対象パッケージ） | - | DEBUG<br>TRACE | - | SQLのデバッグログ出力する場合に使用 |

環境ごとのapplication.ymlの設定例を以下に示す。

- 製造／単体テスト

DBの接続先をh2とし、resource配下にクエリファイルを保存することでテーブルの生成及びデータ投入を行い、MyBatisのデバッグログを出力する。

h2のデータの初期化方法の詳細については、[SpringBootのデータベースの初期化](https://docs.spring.io/spring-boot/how-to/data-initialization.html#howto.data-initialization.using-basic-sql-scripts)を参照すること。

ファイル名は、application-(プロファイル名).yml、schema-(DBプラットフォーム).sql、data-(DBプラットフォーム).sqlとなるため、ここでは、製造時のローカル動作確認用の設定ファイルをapplication-local.yml、DB初期化用のDDL、データ投入のSQLは、schema-h2.sql、data-h2.sqlとしている。

application-local.ymlの例

```
# application-local.yml
spring:
  sql:
    init:
      platform: h2　# h2を利用
  datasource:
    url: jdbc:h2:mem:testdb;DB_CLOSE_DELAY=-1;DB_CLOSE_ON_EXIT=FALSE;MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE;DEFAULT_NULL_ORDERING=HIGH
    driverClassName: org.h2.Driver
    username: sa
    password:
    hikari:
      auto-commit: false # バッチAPの場合は設定が必須
logging:
  level:
    com:
      example:
        mapper: DEBUG # MyBatisのDEBUGログを出力
```

```
# resource/schema-h2.sql
CREATE TABLE t_sample (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  description VARCHAR(255)
);
```

```
# resource/data-h2.sql
INSERT INTO t_sample (name, description) VALUES ('sapmle name1','Description1');
INSERT INTO t_sample (name, description) VALUES ('sapmle name2','Description2');
```

- クラウド環境（各種テスト環境、本番環境）

オンライン処理でのDBの動的な接続先の振り分けを行う場合の設定例を以下に示す。

製造時と違い、データソースの接続情報やコネクションプールの設定は、Systems Managerパラメータストア、認証情報はSecrets Managerのシークレットに設定し、「FW_J_COMMON_08_プロパティ管理」機能を使って読み込むよう定義する。

Systems Managerパラメータストアは、spring.config.importに読みこむパラメータ名のプレフィックスのパス（例：/config/application/）を指定する。（複数ある場合は「;」が区切り文字とするか、YAMLのリストで列挙することもできる）

Secrets Managerのシークレットから読み込む設定は、デフォルトだと、シークレットのJSON文字列内のシークレットキー（例：username、password）がそのままSpring Bootのプロパティにマッピングされてしまうため、「?prefix=」を付けることで、頭にそのままプレフィックスを文字列連結することで対応する。例えば、prefix=「spring.datasource.」（prefixの最後に「.」をつける）で定義すると、「spring.datasource.username」、「spring.datasource.password」プロパティにマッピングされる。

application-xxx.ymlの例

```
yysk:
  datasource:
    replication:
      enabled: true # DB接続先の振り分け機能を有効化
      read: # 読み取りDBの設定
        driverClassName: org.postgresql.Driver
        hikari:
          auto-commit: false # バッチAPの場合は設定が必須
      write: # 書き込みDBの設定
        driverClassName: org.postgresql.Driver
        hikari:
          auto-commit: false # バッチAPの場合は設定が必須

spring:
  config:
    import:
      - optional:aws-parameterstore:/config/application/;/config/yysk-vaccination-web/
      - optional:aws-secretsmanager:yysk/db_secrets?prefix=spring.datasource.
      - optional:aws-secretsmanager:yysk/db_secrets?prefix=yysk.datasource.replication.read.
      - optional:aws-secretsmanager:yysk/db_secrets?prefix=yysk.datasource.replication.write.
```

### 時刻精度の差異

本システムではAWSのRDS Auroraを利用するが、Auroraは内部的にPostgreSQLをベースとしているため、timestamp型を利用した場合に保持できる時刻の精度はPostgreSQL同様マイクロ秒までである。

timestamp型とマッピングする、JavaのLocalDateTimeクラスはナノ秒まで保持することから、DBとAPで保持できる時刻に差異が発生する。

なお、ナノ秒をDBに登録した場合は、四捨五入されてマイクロ秒への丸めが発生する。

日付をまたぐタイミングでシステム日時を用いてtimestamp型のデータを登録した場合、翌日の日付で登録されうるため、業務APでの設計／製造では注意すること。

## 利用例

### pom.xmlの設定

業務APにて下記機能の利用のために必要な記載例を以下に示す。

- 本機能が提供する機能

- Mybatis3利用時のLIKE検索のエスケープ処理（TERASOLUNA標準機能）

```
// yysk-fw-common
<dependency>
    <groupId>jp.or.kkh.yysk</groupId>
    <artifactId> yysk-common</artifactId>
</dependency>

// TERASOLUNA
<dependency>
    <groupId>org.terasoluna.gfw</groupId>
    <artifactId>terasoluna-gfw-common</artifactId>
    <exclusions>
        <exclusion>
            <groupId>*</groupId>
            <artifactId>*</artifactId>
        </exclusion>
    </exclusions>
</dependency>
```

TERASOLUNAのライブラリについては、Spring Frameworkなどの他のライブラリと依存関係が競合する可能性があるため、依存するライブラリを除外する。

このほか、「FW_J_COMMON_08_プロパティ管理」機能に関するpom.xmlの設定も必要となる。

### UserProviderインタフェースの実装

#### オンラインAP

UserProviderインタフェースの実装例を以下に示す。

ログイン後の認証情報からのユーザIDの取得方法の詳細は「FW_J_ONLINE_07 IDPW認証」を参照すること。

```
@Component
public class UserProviderImpl implements UserProvider{ //(1)

  @Override
  public String getCurrentUserId(){
    Optional<Authentication> authentication =
        Optional.ofNullable(SecurityContextHolder.getContext().getAuthentication()); // (2)
    String userId = authentication.map(i -> i.getPrincipal())
        .filter(YyskPrincipal.class::isInstance).map(YyskPrincipal.class::cast)
        .map(i -> i.getUserId()).orElse(“system”); // (3)

    return userId;
  }

}
```

1)  UserProviderを実装し、共通カラムの更新者情報を設定できるようにする。

2)  セッションより認証情報を取得する。

3)  認証情報からログインユーザのユーザIDを、ログインされていない場合はシステムのデフォルト値を設定する。

#### バッチAP

バッチAPはユーザによるログインが行われないため、システムのデフォルト値を固定で設定する。

実装例では、共通カラムの更新者情報の値を「system」としているが、SWFWでは固定値を定義しないため、業務APにて定義し実装すること。

UserProviderインタフェースの実装例を以下に示す。

```
@Component
public class UserProviderImpl implements UserProvider{ //(1)

  @Override
  public String getCurrentUserId(){
    return “system”; //(2)
  }
}
```

1)  UserProviderを実装し、共通カラムの更新者情報を設定できるようにする。

2)  システムのデフォルト値を設定する。

#### テーブル更新が発生しない特殊なAP

テーブル更新が行われない特殊なＡＰの場合、UserProviderインタフェースの実装は不要である。

### DBアクセス処理の実装

#### Entityクラスの作成

- SampleEntity.java

```
@Data
public class SampleEntity extends BaseEntity{ //(1)

  private int id;
  private String name;

}
```

1)  BaseEntityを継承することにより、共通カラム更新用の下記フィールドを持つようになり、INSERT、UPDATE時に自動設定されるようになる。

- Stirng createdBy

- LocalDateTime createdAt

- String updatedBy

- LocalDateTime updatedAt

#### Mapperインタフェース（Repositoryインタフェース）の作成

MyBatisのMapperインタフェースをRepositoryのインタフェースとして作成する。

- jp.or.kkh.yysk.common.sample.repository.SampleRepositoryインタフェースの例

SampleRepository.java

```
@Mapper // (1)
public interface SampleRepository{

  List<SampleEntity> getEntities(); // (2)

  int insert(SampleEntity entity); // (2)

}
```

1)  @Mapperを付与しMyBatisのMapperクラスとして登録する。

2)  マッピングファイルのXML中のSQL IDと関連づくメソッドを定義する。

#### MyBatisの設定

application.ymlに、mybatis.type-alieas-packageを設定しておくと、Entityのクラス名を完全修飾名で記載する必要がなくなるので、利用するとよい。

また、mybatis.configuration.map-underscore-to-camel-caseを設定しておくと、テーブル名やカラム名が「_」(アンダースコア)によるスネークケースでの名称を、エンティティ名やプロパティ名でのキャメルケースの名称に自動でマッピングしてくれる。

```
mybatis:
  type-aliases-package: jp.or.kkh.yysk.common.sample.entity, …
  configuration:
    map-underscore-to-camel-case: true
```

#### マッピングファイルの作成

src/main/resourcesフォルダに、マッパーインタフェースのjavaのパッケージと同じフォルダ階層にファイルを作成する。

- jp/or/kkh/yysk/common/sample/repository/SampleRepository.xml

```
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE mapper PUBLIC "-//mybatis.org//DTD Mapper 3.0//EN" "http://mybatis.org/dtd/mybatis-3-mapper.dtd">
<mapper namespace="jp.or.kkh.yysk.common.sample.repository.SampleRepository"> <!-- (1) -->

  <!-- (2) -->
  <select id="getEntities" resultType="SampleEntity">
    SELECT id
           name
           created_by
           created_at
           updated_by,
           updated_at
    FROM T_SAMPLE
    ORDER BY id
  </select>
  <!-- (2) -->
  <insert id="insert" parameterType="SampleEntity">
    INSERT INTO T_USER ( name, created_by, created_at, updated_by, updated_at  )
    VALUES(
        #{name},
        #{createdBy},
        #{createdAt},
        #{updatedBy},
        #{updatedAt}
    )
  </insert>

</mapper>
```

1)  対応するMapperクラスのパッケージを指定する。

2)  Mapperクラスのメソッドに対応したSQLの定義を行う。

- SampleService.java

```
@Service
@RequiredArgsConstructor
public class SampleService {

  private final SampleRepository sampleRepository;

  @Transactional // (1)
  public void insertUser(){
    SampleEntity entity = new SampleEntity();
    entity.setName("サンプル 太郎");
    sampleRepository.insert(entity); //(2)
  }

  @Transactional(readOnly=true) // (3)
  public List<SampleEntity> getAllSampleEntity(){
    return sampleRepository.getEntities();
  }

}
```

1)  書き込み用のトランザクションでDBに接続する。この場合、接続先はプライマリDB（Auroraのクラスタエンドポイント）となる。

2)  BaseEntitiyを継承したクラスを引数としてデータの更新処理を行う。共通カラムの自動更新機能により、テーブル更新用のオブジェクトに更新者情報が自動設定される。

3)  readOnly属性の指定により読み込み用のトランザクションでDB接続する。この場合、接続先はリードレプリカDB（Auroraのリーダーエンドポイント）となる。

### LIKE検索時のエスケープ

LIKE検索を行う際は、パラメータ文字列内の「%」や「\_」をエスケープする必要がある。

詳細は[TERASOLUNA Server Frameworkのガイドライン](https://terasolunaorg.github.io/guideline/current/ja/ArchitectureInDetail/DataAccessDetail/DataAccessMyBatis3.html#like)を参照のこと。

Javaパッケージ名に「or」が含まれる場合、Mybatis3が利用しているOGNLパーサを利用して\<bind\>タグを利用して実装するとエラーとなるため、Repository呼び出し元で予めパラメータをエスケープ処理したうえで渡すこと。

エスケープ処理のため、org.terasoluna.gfw.common.query.QueryEscapeUtilsをライブラリとして準備してある。

## その他

### システム基盤とのインタフェース

#### DBの接続情報

本システムでは、クラウドのRDBサービスとして、RDS Aurora for PostgresSQLを利用する。

DBの認証情報は、Secrets Managerで外部管理される。Secrets ManagerからのAPのプロパティへの受け渡しは「FW_J_COMMON_08_プロパティ管理」機能の「[Spring Cloud for AWSのSecrets Manager統合機能](https://docs.awspring.io/spring-cloud-aws/docs/3.3.0/reference/html/index.html#spring-cloud-aws-secrets-manager)」により実施する。

また、それ以外のDB接続情報は、Systems Managers Parameter Store(SSMパラメータストア)を使って、プロパティを外部管理し、APへ受け渡す必要がある。

SSMパラメータストアからAPへの読み込みは「FW_J_COMMON_08_プロパティ管理」機能の「[Spring Cloud for AWSのパラメータストア統合機能](https://docs.awspring.io/spring-cloud-aws/docs/3.3.0/reference/html/index.html#spring-cloud-aws-parameter-store)」により実施する。

- DBの接続先を振り分ける処理が必要ない場合のデータソース設定

| 論理名 | SSMパラメータストア | Secrets Manager |
| --- | --- | --- |
| DB接続先URL | /(ベースパス)/spring.datasource.url | \- |
| DBユーザ | \- | （シークレット名）.username |
| DBユーザパスワード | \- | （シークレット名）.password |

※「(ベースパス)」、「（シークレット名）」は、環境変数設計書の定義に基づく

- DBの接続先を動的に振り分ける処理が必要な場合のデータソース設定

| 論理名 | SSMパラメータストア | Secrets Manager |
| --- | --- | --- |
| 読込用DB接続先URL | /(ベースパス)/yysk.datasource.replication.read.url |  |
| 読込用DBユーザ | \- | （シークレット名）.username |
| 読込用DBユーザパスワード | \- | （シークレット名）.password |
| 書込用DB接続先URL | /(ベースパス)/yysk.datasource.replication.write.url |  |
| 書込用DBユーザ | \- | （シークレット名）.username |
| 書込用DBユーザパスワード | \- | （シークレット名）.password |

※「(ベースパス)」、「（シークレット名）」は、環境変数設計書の定義に基づく

#### コネクションプールの設定などの性能パラメータ

性能パラメータとしてHikariCPのspring.datasource.hikari.\*プロパティ（DBの動的に振り分ける場合は、yysk.datasource.replication.read.hikari.\*、およびyysk.datasource.replication.write.hikari.\*）のコネクションプール設定なども同様にSystems Manageパラメータストアを使って管理するため考慮すること。

#### RDS Proxyへのピン留め（pinning）の回避設定

RDS Proxyでは、「ピン留め」（pinning）という、不用意にコネクションを占有してしまい、他のコンテナ上で動作するAPからコネクションを利用できない、コネクションが枯渇する、といった現象に注意する必要がある。

なお、ピン留めが発生したかは、CloudWatch Logsでロググループ「/aws/rds/proxy/\[プロキシ名\]」で、ピン留めが発生している旨のログを確認することができる。

ピン留め(Pinning)が発生する条件の例としては、以下がある。詳しい条件は、AWSの開発ガイド「[RDS Proxyの固定の回避](https://docs.aws.amazon.com/ja_jp/AmazonRDS/latest/AuroraUserGuide/rds-proxy-pinning.html)」を参照のこと。

- SETコマンドの実行

- カーソルの利用

- プリペアドステートメントの利用

一方で、DBトランザクション利用時は、同じコネクションを占有し、トランザクションが終了（commit/rollback）するまで接続の再利用は行われない。このことから、本システムのように、クエリタイムアウトでのSET文、MyBatisによるプリペアドステートメントでの定義やカーソルを使用していたとしても、ピン留めを過度に気にする必要はなく、本現象を理解した上で、DBトランザクションとコネクションの管理を統制することが大事である。本システムであれば、「FW_J_COMMON_05 トランザクション管理」機能により、APの処理ごとにDBトランザクションの使用が統制されるので問題ない。

しかしながら、AP起動直後、不用意に「ピン留め」されコネクション枯渇してしまう現象が確認されており、これを回避する設定が必要である。AWSの開発者ガイド「[RDS Proxy を介したデータベースへの接続-PostgreSQLへの接続に関する考慮事項](https://docs.aws.amazon.com/ja_jp/AmazonRDS/latest/AuroraUserGuide/rds-proxy-connecting.html#rds-proxy-connecting-postgresql)」のとおり、PostgreSQLのJDBCドライバーの仕様上、JDBC接続文字列にパラメータ「assumeMinServerVersion」を明示的にバージョン「9」以上になるように指定する必要がある。未指定の場合、アプリケーション名（ApplicationName）を通知するSETコマンドを発行してしまいRDS Proxyでピン留めが発生してしまうので、必ず指定する。

注意点として、バージョン9以下の場合は「assumeMinServerVersion=9」のように設定してしまうとJDBCドライバーがバージョン文字列の解析に失敗してバージョン「0」になってしまう。「0」になってしまうと、バージョンが9以下と判定され、SETコマンドが発行されてしまうので、ピン留めされてしまう。「9.0.0」のような形式にするか、「090000」（XXYYZZ形式。XX:メジャーバージョン、YY:マイナーバージョン、ZZ:パッチバージョン）にする。なお、バージョン10以上（2桁）では、「10」、「11」、「12」、…の形式でも問題なく動作する。

```
# assumeMinServerVersionの設定例
jdbc:postgresql://{RDS Proxyのエンドポイント}:5432/{DB名}?assumeMinServerVersion=9.0.0
jdbc:postgresql://{RDS Proxyのエンドポイント}:5432/{DB名}?assumeMinServerVersion=090000
jdbc:postgresql://{RDS Proxyのエンドポイント}:5432/{DB名}?assumeMinServerVersion=12
```

### 利用するDBテーブル

本機能は、横断的に各テーブルの共通カラムを更新する。

業務開発者は、各テーブルには、下記カラム名で設計を行うこと。

| 論理名 | 物理名 | 設定内容 |
| --- | --- | --- |
| 登録者 | created_by | データ作成時、データを作成したユーザのIDを保持する。 |
| 登録日時 | created_at | データ作成時、システム日時を保持する。 |
| 更新者 | updated_by | データ作成および更新時、データを更新したユーザのIDを保持する。 |
| 更新日時 | updated_at | データ作成および更新時、システム日時を保持する。 |

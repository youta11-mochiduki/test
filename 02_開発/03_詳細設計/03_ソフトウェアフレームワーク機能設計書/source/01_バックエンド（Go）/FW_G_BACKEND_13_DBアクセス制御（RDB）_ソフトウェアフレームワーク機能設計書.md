# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_13：DBアクセス制御（RDB））

## 機能概要

### 概要

APからRDB（Amazon Aurora PostgreSQL、RDS Proxy経由）の接続情報等、物理的な位置情報を隠蔽し、APがDBへアクセスできる機構を提供する。

本機能が提供する機能は以下のとおりである。

- RDBの接続情報や物理的な位置情報をAPから隠蔽する。
- データベースとのコネクションプールを提供する（`*sql.DB`）。
- 書き込みと読み取り（リードレプリカ）で接続先を切り替える。
- SQL実行のトレースを計測する（OpenTelemetry Go SDKを使用する）。

次の事項は、Go版では本機能の対象外とする。

- ORマッピング：業務側でsqlcが生成した型安全なコードを用いる。
- テーブルの共通カラム（登録者・更新者・登録日時・更新日時）の自動設定：Go版には、同等の仕組みを設けない。業務側で値を設定する。

### 前提条件

前提条件を以下に示す。

- Aurora PostgreSQLおよびRDS Proxyが、システム基盤により構築されていること。
- DBの接続情報（パスワード等）は、AppConfig経由（Secrets Manager）で取得できること（【[FW_G_BACKEND_11 プロパティ管理](./FW_G_BACKEND_11_プロパティ管理_ソフトウェアフレームワーク機能設計書.md)】を参照）。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| RDBアクセサの生成 | NewRDBAccessor(apconfig.Config, logging.Logger) (RDBAccessor, error) | RDB接続情報を初期化し、RDBAccessorを生成する。詳細は「[NewRDBAccessor](#newrdbaccessor)」を参照。 |
| 書き込み用のDBの取得 | RDBAccessor.GetDB() \*sql.DB | 書き込み用のコネクションプールを表す`*sql.DB`を返す。詳細は「[RDBAccessor.GetDB](#rdbaccessorgetdb)」を参照。 |
| 読み取り用のDBの取得 | RDBAccessor.GetReadDB() \*sql.DB | 読み取り専用のコネクションプールを表す`*sql.DB`を返す。詳細は「[RDBAccessor.GetReadDB](#rdbaccessorgetreaddb)」を参照。 |
| コネクションプールのクローズ | RDBAccessor.Close() error | コネクションプールを閉じる。詳細は「[RDBAccessor.Close](#rdbaccessorclose)」を参照。 |
| 一意制約違反の判定 | IsUniqueViolation(error) bool | 一意制約違反（SQLSTATE 23505）かどうかを判定する。詳細は「[IsUniqueViolation](#isuniqueviolation)」を参照。 |
| トランザクションの競合の判定 | IsTransactionConflict(error) bool | トランザクションの競合（SQLSTATE 40001、40P01）かどうかを判定する。詳細は「[IsTransactionConflict](#istransactionconflict)」を参照。 |

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/jackc/pgx/v5 | PostgreSQLのドライバ。stdlibパッケージをdatabase/sqlのドライバとして登録して利用する。判定関数では、pgconnパッケージのPgErrorからSQLSTATEを参照する。 |
| 2 | github.com/XSAM/otelsql | database/sqlのドライバをラップし、SQL実行をトレースとして自動で計測する。 |
| 3 | go.opentelemetry.io/otel（SDK、OTLPエクスポータ） | トレースを生成し、OTLPでADOT Collectorへ送信する。 |

※sqlcは、コード生成ツールである。実行時のライブラリではないため、本表には含めない。

### コンポーネント構成

#### コンポーネント図

コンポーネントの相関図を以下に示す。

```mermaid
flowchart TB
    subgraph BL["業務ロジック"]
        Svc["ビジネスロジック（Service）"]:::struct
        Repo["Repository（業務）"]:::struct
        Gen["sqlc生成コード（Queries）"]:::struct
    end

    subgraph FW["ソフトウェアフレームワーク機能"]
        subgraph DB["db"]
            Acc("RDBAccessor"):::iface
            Impl["rdbAccessorImpl"]:::struct
        end
        TM("TransactionManager（FW_G_BACKEND_08）"):::iface
        Apc["apconfig"]:::struct
        Log("Logger"):::iface
    end

    subgraph STD["標準ライブラリ"]
        SQL["database/sql（*sql.DB）"]:::struct
    end

    subgraph OSS["OSS"]
        Otelsql["otelsql（ドライバのラッパー）"]:::struct
        Pgx["pgx/v5/stdlib（PostgreSQLドライバ）"]:::struct
        OtelSDK["OpenTelemetry Go SDK（OTLPエクスポータ）"]:::struct
    end

    subgraph EXT["外部"]
        Proxy["RDS Proxy"]:::struct
        PG[("Aurora PostgreSQL")]
        ADOT["ADOT Collector → CloudWatch"]
    end

    subgraph LEG["凡例"]
        direction TB
        LIface("インタフェース"):::iface
        LStruct["構造体"]:::struct
    end

    Svc --> Repo
    Repo --> Gen
    Gen --> SQL
    TM --> Acc
    Acc --- Impl
    Impl --> SQL
    Impl --- Apc
    Impl --- Log
    SQL --> Otelsql
    Otelsql --> Pgx
    Pgx -->|SQL通信| Proxy
    Proxy --> PG
    Otelsql -->|スパン| OtelSDK
    OtelSDK -->|OTLPトレース送信| ADOT

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style DB fill:#cce5ff,stroke:#000000
    style FW fill:#ffffff,stroke:#000000
    style LEG fill:#ffffff,stroke:#000000
```

db（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | Repository（業務） | 業務側のデータアクセスの層。トランザクションの`*sql.Tx`を受け取り、sqlc生成コードを呼び出す。 |
| 3 | sqlc生成コード（Queries） | 業務側でsqlcが生成する、型安全なクエリ実行のコード。DBTXインタフェース（`*sql.DB`、`*sql.Tx`）を受け取る。Repositoryから呼び出す。 |
| 4 | RDBAccessor | RDB接続を管理するインタフェース（dbパッケージ）。`*sql.DB`を提供する。 |
| 5 | rdbAccessorImpl | RDBAccessorを実装する構造体。コネクションプールの設定を行う。 |
| 6 | TransactionManager | トランザクション管理のインタフェース。RDBAccessorから取得した`*sql.DB`でトランザクションを開始する（【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】を参照）。 |
| 7 | apconfig | 接続情報やコネクションプールの設定値を取得する（【[FW_G_BACKEND_11 プロパティ管理](./FW_G_BACKEND_11_プロパティ管理_ソフトウェアフレームワーク機能設計書.md)】を参照）。 |
| 8 | Logger | ロギングのインタフェース。 |
| 9 | database/sql | Goの標準のDBインタフェース（`*sql.DB`）。 |
| 10 | otelsql | database/sqlのドライバをラップし、SQL実行ごとにトレースのスパンを作成する。 |
| 11 | pgx/v5/stdlib | PostgreSQLへの接続と通信を行うドライバ。 |
| 12 | OpenTelemetry Go SDK（go.opentelemetry.io/otel） | トレースのスパンを生成し、OTLPエクスポータでADOT Collectorへ送信する。 |

### 実現方式

本機能の実現方式を以下に示す。

#### コネクションプール

- コネクションプールは、`*sql.DB`が管理する。書き込み用（GetDB）と読み取り用（GetReadDB）は、それぞれ別の`*sql.DB`（コネクションプール）を持つ。
- コネクションプールにはdatabase/sqlの`*sql.DB`を用いる。pgxpoolは採用しない。pgxはstdlibドライバ（`github.com/jackc/pgx/v5/stdlib`）として使う。業務側のトランザクションを`*sql.Tx`（database/sql）で扱うため、同じインタフェースに揃える。
- コネクションプールの設定は、プロパティの値（最大接続数、アイドル最大接続数、接続の最大生存時間）を、`*sql.DB`の設定メソッド（`SetMaxOpenConns`、`SetMaxIdleConns`、`SetConnMaxLifetime`）で適用する。
- 最大接続数は、Aurora PostgreSQLの接続数の上限と、RDS Proxyの設定との関係で決める（「[その他](#その他)」を参照）。
- 接続が最大接続数に達している場合、`*sql.DB`は空きの接続ができるまで待つ。待ち時間は、業務側の`context`の期限で制限する。
- プロパティの既定値（最大接続数10、アイドル最大接続数5、接続の最大生存時間300秒）は、設計上の案である。見直す場合は、性能試験の結果に基づいて決める。
- 接続を再利用する範囲は、「[接続](#接続)」のとおりLambdaの実行環境ごととする。RDS Proxyのピン留めによる接続の占有は、「[RDS Proxy利用時の注意（ピン留め）](#rds-proxy利用時の注意ピン留め)」を参照すること。

#### 接続とトレース

##### 接続

- DBへの接続はすべてRDS Proxy経由で行う。
- 書き込み用と読み取り用の接続先は、アプリケーションが選択する（GetDBとGetReadDBのどちらを使うか）。RDS Proxyは、選択されたエンドポイントに届いた接続を、書き込みの場合はライターインスタンス、読み取りの場合はリーダーインスタンスへ転送する。
- `otelsql`のOpen関数で、`pgx`のドライバを指定して`*sql.DB`を生成する。
- 生成した`*sql.DB`に、コネクションプールの設定（最大接続数、アイドル最大接続数、接続の最大生存時間）を設定する。
- Lambdaでは、コネクションプールをLambdaの実行環境ごとに保持する。同じ実行環境で続けて実行する処理の間では、接続を再利用する。

##### 読み取り用と書き込み用の接続先の切替

- 書き込みを伴うトランザクションは、クラスターエンドポイント（GetDBで使用する）に接続する。
- 読み取り専用のトランザクションは、リーダーエンドポイント（GetReadDBで使用する）に接続する。【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】のExecuteReadOnlyTransactionを使い、書き込みを伴わない参照処理に限る。書き込みと結びつく読み取りは、書き込みと同じ`*sql.Tx`で行う（別トランザクションで読むと不整合が起きるため）。
- リーダーエンドポイントにはレプリカの反映遅延がある。同じ処理の中で書き込み直後の値を読み取る場合は、クラスターエンドポイントを使用すること。
- 接続先の切替は、トランザクションの種類（読み取り専用かどうか）に従い、業務側が選択する。

##### トレース

- トレースは、OpenTelemetry Go SDK（go.opentelemetry.io/otel）を使用する。
- otelsqlは、SQLの実行ごとにトレースのスパンを作成する。
- トレースは、OTLPの形式でADOT Collectorへ送信し、CloudWatchで閲覧する。送信先などの設定は、OpenTelemetryの標準の環境変数（例：`OTEL_EXPORTER_OTLP_ENDPOINT`）で行う。
- 分散トレースの全体方針（OpenTelemetry Go SDKとADOT Collectorの利用など）は、【[FW_G_BACKEND_27 分散トレーシング](./FW_G_BACKEND_27_分散トレーシング_ソフトウェアフレームワーク機能設計書.md)】を参照すること。

#### トランザクション

- トランザクションは、【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】のTransactionManagerが、GetDBで取得した`*sql.DB`から開始する。
- ビジネスロジックは、ExecuteTransactionに渡す`func(ctx context.Context, tx *sql.Tx) (any, error)`の中で実行する（【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】のAPI仕様を参照）。
- Repositoryは、受け取った`*sql.Tx`をsqlc生成の`query.New(tx)`に渡して、同じトランザクション内でSQLを実行する。
- コミットとロールバックは、TransactionManagerが行う。

#### エラーハンドリング

- SQLの結果に応じた業務エラーへの変換（例：対象レコードなし、一意制約違反）は、sqlcを呼び出す業務側で行う。

#### 共通カラムの設定

- 本機能はテーブルの共通カラム（登録者、登録日時、更新者、更新日時）を自動で設定しない。
- 共通カラムの値は、業務側で設定すること。INSERTおよびUPDATEを行うSQLには共通カラムを明示的に含め、値をsqlcの引数に渡すこと。
- 登録者と更新者には、作業者のIDを設定する。登録日時と更新日時には、アプリケーションで取得した日時を設定する。

#### クエリタイムアウト

- 長時間になるクエリ（あいまい検索など）は、タイムアウトを設定して、DBのリソースを解放する。
- 業務側の`context`にタイムアウトを設定する方法は、クエリのキャンセル要求がDBへ届くことを前提とする。しかし、RDS Proxyは、PostgreSQLのクエリキャンセルをサポートしていない。このため、タイムアウトを確実に機能させるには、トランザクション内で`SET LOCAL statement_timeout`を設定する方法を用いる。
- タイムアウトが発生した場合、PostgreSQLのSQLSTATEは`57014`（query_canceled）となる。業務側は、この値で判定する。

#### RDS Proxy利用時の注意（ピン留め）

- RDS Proxyでは、「ピン留め（pinning）」が発生すると接続が占有され、他のLambda実行環境のAPから接続を利用できなくなる場合がある。
- トランザクションの実行中は、1つの接続を占有する。トランザクションの終了（コミットまたはロールバック）後に、接続は再利用される。
- SETコマンドの実行、カーソル、プリペアドステートメントは、ピン留めの原因となる。SETを使う場合は、トランザクション内の`SET LOCAL`を用いる。
- プリペアドステートメントの扱い（pgxのクエリ実行モードの設定）がピン留めに影響するかどうかは、実装時に確認すること。

#### 時刻の扱い

- PostgreSQLのtimestamp型は、マイクロ秒の精度である。Goの`time.Time`は、ナノ秒の精度を持つ。
- ナノ秒の値をDBに登録すると、マイクロ秒に丸められる。丸めの方法は、実装時に確認すること。
- 日付をまたぐタイミングで、システム日時を使ってtimestamp型のデータを登録すると、翌日の日付で登録されるおそれがある。業務側の設計と実装で注意すること。

#### LIKE検索のエスケープ

- 本機能は、エスケープの処理を提供しない。
- LIKE検索を行う場合、パラメータ文字列内の`%`と`_`をエスケープしてから渡す。
- エスケープは、業務側のSQL（例：`ESCAPE`句の指定）と、渡す値の両方で行うこと。

## 機能詳細

### API仕様

DBアクセス制御（RDB）のAPI仕様を以下に示す。

#### NewRDBAccessor

RDB接続情報を初期化し、RDBAccessorを生成する。接続情報は、apconfigから取得する。

##### 事前条件

- DBの接続情報が、プロパティ（「[プロパティ／環境変数](#プロパティ環境変数)」を参照）に設定されていること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| 設定値 | apconfig.Config | 要 | 接続情報とコネクションプールの設定値の取得に使用する。 |
| ロガー | logging.Logger | 要 | ログの出力に使用する。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| RDBアクセサ | RDBAccessor | RDB接続を管理するインタフェース。 |
| エラーオブジェクト | error | 生成に失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. apconfigから、接続情報（Y00_RDB_WRITE_ENDPOINT、Y00_RDB_READ_ENDPOINT、Y00_RDB_DATABASE、Y00_RDB_USER、Y00_RDB_PASSWORD、Y00_RDB_SSLMODE）とコネクションプールの設定値を取得する。
2. `otelsql`のOpen関数で`pgx`のドライバを指定し、クラスターエンドポイントに接続する書き込み用の`*sql.DB`を生成する。
3. リーダーエンドポイントが設定されている場合は、同様にリーダーエンドポイントに接続する読み取り用の`*sql.DB`を生成する。未設定の場合は、書き込み用の`*sql.DB`を読み取り用にも使用する。
4. 生成した`*sql.DB`に、コネクションプールの設定（`SetMaxOpenConns`、`SetMaxIdleConns`、`SetConnMaxLifetime`）を適用する。
5. `*sql.DB`を保持したrdbAccessorImplを生成し、RDBAccessorとして返す。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | 接続情報が不足している | エラーオブジェクト |
| 2 | ドライバの初期化に失敗した | エラーオブジェクト |

#### RDBAccessor.GetDB

書き込み用のコネクションプールを表す`*sql.DB`を返す。sqlc生成コードのQueriesに渡す場合と、トランザクションを開始する場合に使用する。

##### 事前条件

- NewRDBAccessorでRDBAccessorを生成していること。

##### 入力情報

なし。

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| DBコネクション（書き込み用） | \*sql.DB | クラスターエンドポイントに接続するコネクションプール。 |

##### 処理ロジック

1. 書き込み用の`*sql.DB`を返す。

##### 例外

なし。

#### RDBAccessor.GetReadDB

読み取り専用のコネクションプールを表す`*sql.DB`を返す。読み取り専用のトランザクションで使用する。

##### 事前条件

- NewRDBAccessorでRDBAccessorを生成していること。

##### 入力情報

なし。

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| DBコネクション（読み取り用） | \*sql.DB | リーダーエンドポイントに接続するコネクションプール。 |

##### 処理ロジック

1. 読み取り用の`*sql.DB`を返す。
2. リーダーエンドポイントが未設定の場合は、GetDBと同じ`*sql.DB`を返す。

##### 例外

なし。

#### RDBAccessor.Close

コネクションプールを閉じる。

##### 事前条件

- NewRDBAccessorでRDBAccessorを生成していること。

##### 入力情報

なし。

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | クローズに失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. 書き込み用と読み取り用の`*sql.DB`（コネクションプール）を閉じる。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | コネクションプールのクローズに失敗した | エラーオブジェクト |

#### IsUniqueViolation

dbパッケージの判定関数。エラーが一意制約違反（SQLSTATE 23505）かどうかを判定する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| エラーオブジェクト | error | 要 | SQLの実行で返されたエラー。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 判定結果 | bool | 一意制約違反の場合はtrue、それ以外の場合はfalse。 |

##### 処理ロジック

1. `pgconn.PgError`を`errors.As`で取り出す。
2. SQLSTATE（Code）が23505の場合はtrueを返す。それ以外の場合はfalseを返す。

##### 例外

なし。

#### IsTransactionConflict

dbパッケージの判定関数。エラーがトランザクションの競合（SQLSTATE 40001、40P01）かどうかを判定する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| エラーオブジェクト | error | 要 | SQLの実行で返されたエラー。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 判定結果 | bool | トランザクションの競合の場合はtrue、それ以外の場合はfalse。 |

##### 処理ロジック

1. `pgconn.PgError`を`errors.As`で取り出す。
2. SQLSTATE（Code）が40001または40P01の場合はtrueを返す。それ以外の場合はfalseを返す。

##### 例外

なし。

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。プロパティの取得方法（AppConfig、設定ファイル、環境変数の扱い）は、【[FW_G_BACKEND_11 プロパティ管理](./FW_G_BACKEND_11_プロパティ管理_ソフトウェアフレームワーク機能設計書.md)】を参照すること。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| Y00_RDB_WRITE_ENDPOINT（クラスターエンドポイント） | 要 | 書き込み用の接続先（RDS Proxyのデフォルトエンドポイント。Auroraのクラスターエンドポイントとして、ライターインスタンスへ接続する）。ホスト:ポート。 | - | 取得元：AppConfig |
| Y00_RDB_READ_ENDPOINT（リーダーエンドポイント） | 不要 | 読み取り専用の接続先（RDS Proxyの読み取り専用エンドポイント。Auroraのリーダーエンドポイントとして、リーダーインスタンスへ接続する）。未設定の場合は、クラスターエンドポイントを使用する。 | クラスターエンドポイントと同じ | 取得元：AppConfig |
| Y00_RDB_DATABASE（データベース名） | 要 | 接続先のデータベース名。 | - | 取得元：AppConfig |
| Y00_RDB_USER（ユーザ名） | 要 | RDS Proxyへの接続に使用するユーザ名（ID/PW認証）。 | - | 取得元：AppConfig |
| Y00_RDB_PASSWORD（パスワード） | 要 | RDS Proxyへの接続に使用するパスワード。 | - | 取得元：AppConfig（Secrets Manager） |
| Y00_RDB_SSLMODE（SSLモード） | 不要 | 接続時のSSLモード。 | require | 取得元：AppConfig |
| Y00_RDB_MAX_OPEN_CONNS（最大接続数） | 不要 | コネクションプールの最大接続数（性能のチューニング用）。 | 10 | 取得元：AppConfig |
| Y00_RDB_MAX_IDLE_CONNS（アイドル最大接続数） | 不要 | コネクションプールに保持するアイドル接続の最大数（性能のチューニング用）。 | 5 | 取得元：AppConfig |
| Y00_RDB_CONN_MAX_LIFETIME_SEC（接続の最大生存時間（秒）） | 不要 | 1つの接続を使い続ける最大時間（性能のチューニング用）。 | 300 | 取得元：AppConfig |

## 利用例

本機能の利用例を以下に示す。

### 初期化処理

```golang
// 業務の初期化処理
func initBiz(ac component.ApplicationContext) {
    // omitted

    // (1) Repositoryを作成する
    sampleRepository := repository.New()

    // (2) ビジネスロジックを作成する
    sampleService := service.New(ac.GetLogger(), sampleRepository)

    // (3) コントローラを作成する
    sampleController := controller.New(ac.GetLogger(), ac.GetTransactionManager(), sampleService)

    // omitted
}
```

- （1） Repositoryを作成する。DBへの接続は、トランザクションの開始時にTransactionManagerが行う。
- （2） ビジネスロジックの初期化時に、Repositoryを渡す。
- （3） コントローラの初期化時に、ApplicationContextから取得したTransactionManagerを渡す。TransactionManagerは、RDBAccessorのGetDB（書き込み用）またはGetReadDB（読み取り用）で取得した`*sql.DB`からトランザクションを開始する。

### RDBAccessorの生成とTransactionManagerへの受け渡し

RDBAccessorは、ApplicationContextが初期化時に生成し、TransactionManagerに渡す。業務側は、RDBAccessorを生成しない。ApplicationContextの初期化処理での利用例を以下に示す。

```golang
// ApplicationContextの初期化処理
func NewApplicationContext() ApplicationContext {
    // omitted

    // (1) RDBAccessorを生成する
    rdbAccessor, err := db.NewRDBAccessor(apConfig, logger)
    if err != nil {
        panic(err)
    }

    // (2) RDBAccessorをTransactionManagerに渡す
    transactionManager := transaction.NewTransactionManager(logger, rdbAccessor, transactionalDelayedAccessor, transactionalS3Accessor)

    // omitted
}
```

- （1） RDBAccessorを生成する。接続情報はapconfigから取得する。生成に失敗した場合は、Lambdaを起動できないため処理を中止する。
- （2） 生成したRDBAccessorをTransactionManagerに渡す。業務側は、ApplicationContextのGetTransactionManagerでTransactionManagerを取得する。

業務側がRDBAccessorを直接使う必要がある場合は、ApplicationContextのGetRDBAccessorで取得する。

```golang
// (1) ApplicationContextからRDBAccessorを取得する
rdbAccessor := ac.GetRDBAccessor()

// (2) 読み取り用のDBを取得する
readDB := rdbAccessor.GetReadDB()
```

- （1） ApplicationContextが生成したRDBAccessorを取得する。
- （2） 読み取り用のコネクションプールを表す`*sql.DB`を取得する。書き込みを伴う処理は、ExecuteTransactionの中でtxを使って行うこと。

### ビジネスロジック（トランザクション内での実行）

```golang
package service

import (
    "context"
    "database/sql"
)

// ビジネスロジック（トランザクション内）
func (s *sampleService) Register(ctx context.Context, tx *sql.Tx, userID string) error {
    // (1) トランザクションの *sql.Tx をRepositoryに渡して、データを登録する
    return s.repository.CreateUser(ctx, tx, userID)
}
```

```golang
package repository

import (
    "context"
    "database/sql"

    "sample-api-go/xxx/internal/query"
)

// Repository（トランザクションを受け取り、sqlc生成コードでSQLを実行する）
func (r *sampleRepository) CreateUser(ctx context.Context, tx *sql.Tx, userID string) error {
    // (2) トランザクションに紐づくQueriesを作成する
    qtx := query.New(tx)

    // (3) sqlc生成のメソッドでSQLを実行する
    return qtx.CreateUser(ctx, query.CreateUserParams{UserID: userID})
}
```

- （1） Serviceは、トランザクションの`*sql.Tx`をRepositoryに渡す。
- （2） Repositoryは、`*sql.Tx`からQueriesを作成する。
- （3） sqlc生成のメソッドを呼び出す。SQLは業務側のquery.sqlに定義する。

### 読み取り専用のトランザクション

```golang
func (c *sampleControllerImpl) Find(input any) (any, error) {
    userID, ok := input.(string)
    if !ok {
        // omitted
    }

    // (1) 読み取り専用のトランザクションで参照処理を実行する
    return c.transactionManager.ExecuteReadOnlyTransaction(func(ctx context.Context, tx *sql.Tx) (any, error) {
        return c.service.Find(ctx, tx, userID)
    })
}
```

- （1） ExecuteReadOnlyTransactionで、読み取り専用のトランザクションを開始する。TransactionManagerは、GetReadDBで取得した`*sql.DB`（リーダーエンドポイント）からトランザクションを開始し、ビジネスロジックの終了後にロールバックする。書き込みを伴わない参照処理に限って使用する。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

- Aurora PostgreSQLおよびRDS Proxyへの接続に必要なネットワーク設定（セキュリティグループ、サブネットなど）は、システム基盤開発者と連携して行うこと。
- RDS Proxyの設定（最大接続数、接続のタイムアウトなど）は、Auroraの接続数の上限との関係を含めて、システム基盤開発者と連携して決定すること。
- クラスターエンドポイント（RDS Proxyのデフォルトエンドポイント）と、リーダーエンドポイント（RDS Proxyの読み取り専用エンドポイント）を、システム基盤開発者と連携して提供すること。
- DBの認証情報を格納するSecrets Managerのシークレット名は、システム基盤開発者と連携して決定すること。
- トレースの送信先（ADOT Collector）の構成は、システム基盤開発者と連携して行うこと。

### 利用するDBテーブル

# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_13：DBアクセス制御（RDB））

## 機能概要

### 概要

APからRDB（Amazon Aurora PostgreSQL、RDS Proxy経由）の接続情報等、物理的な位置情報を隠蔽し、APがDBへアクセスできる機構を提供する。

本機能が提供する機能は以下のとおりである。

- RDBの接続情報や物理的な位置情報をAPから隠蔽する。
- データベースとのコネクションのプールを提供する（`*sql.DB`）。
- 書き込みと読み取り（リードレプリカ）で接続先を切り替える。
- SQL実行のトレースを計測する（OpenTelemetry Go SDKを使用する）。

以下は、Go版では本機能の対象外とする。

- ORマッピング：業務側でsqlcが生成した型安全なコードを用いる。
- テーブルの共通カラム（登録者・更新者・登録日時・更新日時）の自動設定：Go版には、同等の仕組みを設けない。業務側で値を設定する。

### 前提条件

前提条件を以下に示す。

- Aurora PostgreSQLおよびRDS Proxyが、システム基盤により構築されていること。
- DBの接続情報（パスワード等）は、AppConfig経由（Secrets Manager）で取得できること（[FW_G_BACKEND_11 プロパティ管理](./FW_G_BACKEND_11_プロパティ管理_ソフトウェアフレームワーク機能設計書.md)を参照）。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ | 説明 |
| --- | --- | --- |
| 1 | github.com/jackc/pgx/v5/stdlib | PostgreSQLのドライバ。database/sqlのドライバとして登録して利用する。 |
| 2 | github.com/XSAM/otelsql | database/sqlのドライバをラップし、SQL実行をトレースとして自動で計測する。 |
| 3 | go.opentelemetry.io/otel（SDK、OTLPエクスポータ） | トレースを生成し、OTLPでADOT Collectorへ送信する。 |

※sqlcは、コード生成ツールである。実行時のライブラリではないため、本表には含めない。

### コンポーネント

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
        Acc("RDBAccessor"):::iface
        Impl["rdbAccessorImpl"]:::struct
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

    Svc --> Repo
    Repo --> Gen
    Gen --> SQL
    Svc -.-> Acc
    Acc --- Impl
    Impl --> SQL
    SQL --> Otelsql
    Otelsql --> Pgx
    Pgx -->|SQL通信| Proxy
    Proxy --> PG
    Otelsql -->|スパン| OtelSDK
    OtelSDK -->|OTLPトレース送信| ADOT

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style FW fill:#cce5ff,stroke:#000000
```

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | ビジネスロジック。<br>ビジネスロジックの構造体。Repositoryを通じてDBにアクセスする。 |
| 2 | sqlc生成コード（Queries） | 業務側でsqlcが生成する、型安全なクエリ実行のコード。DBTXインタフェース（`*sql.DB`、`*sql.Tx`）を受け取る。Repositoryから呼び出す。 |
| 2-2 | Repository（業務） | 業務側のデータアクセスの層。トランザクションの `*sql.Tx` を受け取り、sqlc生成コードを呼び出す。 |
| 3 | RDBAccessor | RDB接続を管理するインタフェース。`*sql.DB` を提供する。 |
| 4 | rdbAccessorImpl | RDBAccessorを実装する構造体。接続プールの設定を行う。 |
| 5 | database/sql | Goの標準のDBインタフェース（`*sql.DB`）。 |
| 6 | otelsql | database/sqlのドライバをラップし、SQL実行ごとにトレースのスパンを作成する。 |
| 7 | pgx/v5/stdlib | PostgreSQLへの接続と通信を行うドライバ。 |
| 7-2 | OpenTelemetry Go SDK（go.opentelemetry.io/otel） | トレースのスパンを生成し、OTLPエクスポータでADOT Collectorへ送信する。 |
| 8 | apconfig | 接続情報や接続プールの設定値を取得する（[FW_G_BACKEND_11](./FW_G_BACKEND_11_プロパティ管理_ソフトウェアフレームワーク機能設計書.md)を参照）。 |
| 9 | Logger | ロギングのインタフェース。 |

## 機能詳細

### API仕様

RDBAccessorのAPI仕様を以下に示す。

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | NewRDBAccessor | RDB接続情報を初期化し、RDBAccessorを生成する。接続情報は、apconfigから取得する。 | 引数 | apconfig.Config | 設定値 | - |
| 1 | NewRDBAccessor | RDB接続情報を初期化し、RDBAccessorを生成する。接続情報は、apconfigから取得する。 | 引数 | logging.Logger | ロガー | - |
| 1 | NewRDBAccessor | RDB接続情報を初期化し、RDBAccessorを生成する。接続情報は、apconfigから取得する。 | 戻値 | RDBAccessor | RDBアクセサ | - |
| 1 | NewRDBAccessor | RDB接続情報を初期化し、RDBAccessorを生成する。接続情報は、apconfigから取得する。 | 戻値 | error | エラーオブジェクト | 接続情報が不足している場合、またはドライバの初期化に失敗した場合。 |
| 2 | GetDB | 書き込み用の接続プールを表す `*sql.DB` を返却する。sqlc生成コードのQueriesに渡す、またはトランザクションの開始に使用する。 | 戻値 | *sql.DB | DBコネクション（書き込み用） | - |
| 2-2 | GetReadDB | 読み取り専用の接続プールを表す `*sql.DB` を返却する。読み取り専用のトランザクションで使用する。 | 戻値 | *sql.DB | DBコネクション（読み取り用） | リーダーエンドポイントが未設定の場合は、GetDBと同じ `*sql.DB` を返却する。 |
| 3 | Close | 接続プールを閉じる。 | 戻値 | error | エラーオブジェクト | - |

#### dbパッケージの判定関数

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | IsUniqueViolation | 一意制約違反（SQLSTATE 23505）かどうかを判定する。 | 引数 | error | エラーオブジェクト | - |
| 1 | IsUniqueViolation | 一意制約違反（SQLSTATE 23505）かどうかを判定する。 | 戻値 | bool | 判定結果 | - |
| 2 | IsTransactionConflict | トランザクションの競合（SQLSTATE 40001、40P01）かどうかを判定する。 | 引数 | error | エラーオブジェクト | - |
| 2 | IsTransactionConflict | トランザクションの競合（SQLSTATE 40001、40P01）かどうかを判定する。 | 戻値 | bool | 判定結果 | - |

判定関数は、pgconn.PgError を errors.As で取り出し、SQLSTATE（Code）で判定する。

### プロパティ

本機能で使用するプロパティの取得方法（AppConfig、設定ファイル、環境変数の扱い）は、[FW_G_BACKEND_11 プロパティ管理](./FW_G_BACKEND_11_プロパティ管理_ソフトウェアフレームワーク機能設計書.md)を参照すること。以下は、本機能で使用するプロパティである。

※以下の物理名と既定値は、案である。

| No | キー（論理名） | キー（物理名） | 必須 | 概要 | デフォルト値 |
| --- | --- | --- | --- | --- | --- |
| 1 | クラスターエンドポイント | Y00_RDB_WRITE_ENDPOINT | 必須 | 書き込み用の接続先（RDS Proxyのデフォルトエンドポイント。Auroraのクラスターエンドポイントとして、ライターインスタンスへ接続する）。ホスト:ポート。 | - |
| 2 | リーダーエンドポイント | Y00_RDB_READ_ENDPOINT | 任意 | 読み取り専用の接続先（RDS Proxyの読み取り専用エンドポイント。Auroraのリーダーエンドポイントとして、リーダーインスタンスへ接続する）。未設定の場合は、クラスターエンドポイントを使用する。 | クラスターエンドポイントと同じ |
| 3 | データベース名 | Y00_RDB_DATABASE | 必須 | 接続先のデータベース名。 | - |
| 4 | ユーザ名 | Y00_RDB_USER | 必須 | RDS Proxyへの接続に使用するユーザ名（ID/PW認証）。 | - |
| 5 | パスワード | Y00_RDB_PASSWORD | 必須 | RDS Proxyへの接続に使用するパスワード。AppConfig（Secrets Manager）経由で取得する。 | - |
| 6 | SSLモード | Y00_RDB_SSLMODE | 任意 | 接続時のSSLモード。 | require |
| 7 | 最大接続数 | Y00_RDB_MAX_OPEN_CONNS | 任意 | 接続プールの最大接続数（性能のチューニング用）。 | 10 |
| 8 | アイドル最大接続数 | Y00_RDB_MAX_IDLE_CONNS | 任意 | 接続プールに保持するアイドル接続の最大数（性能のチューニング用）。 | 5 |
| 9 | 接続の最大生存時間（秒） | Y00_RDB_CONN_MAX_LIFETIME_SEC | 任意 | 1つの接続を使い続ける最大時間（性能のチューニング用）。 | 300 |

### コネクションプール

- 接続プールは、`*sql.DB`が管理する。書き込み用（GetDB）と読み取り用（GetReadDB）は、それぞれ別の`*sql.DB`（接続プール）を持つ。
- 接続プールには database/sql の `*sql.DB` を用いる。pgxpool は採用しない。pgx は stdlib ドライバ（`github.com/jackc/pgx/v5/stdlib`）として使う。業務側のトランザクションを `*sql.Tx`（database/sql）で扱うため、同じインタフェースに揃える。
- 接続プールの設定は、プロパティの値（最大接続数、アイドル接続数、接続の最大生存時間）を、`*sql.DB`の設定メソッド（`SetMaxOpenConns`、`SetMaxIdleConns`、`SetConnMaxLifetime`）で適用する。
- 最大接続数は、Aurora PostgreSQLの接続数の上限と、RDS Proxyの設定との関係で決める（[その他](#その他)を参照）。
- 接続が最大接続数に達している場合、`*sql.DB`は空きの接続ができるまで待つ。待ち時間は、業務側の`context`の期限で制限する。
- 前述のプロパティの既定値（最大接続数10、アイドル接続数5、接続の最大生存時間300秒）は、設計上の案である。見直す場合は、性能試験の結果に基づいて決める。
- 接続の再利用の範囲は、[接続](#接続)の節のとおり、Lambdaの実行環境ごととする。RDS Proxyのピン留めによる接続の占有は、[RDS Proxy利用時の注意（ピン留め）](#rds-proxy利用時の注意ピン留め)の節のとおり。

### 接続とトレース

#### 接続

- DBへの接続は、すべてRDS Proxy経由で行う。
- 書き込み用と読み取り用の接続先の選択は、アプリケーションが行う（GetDBとGetReadDBのどちらを使うか）。RDS Proxyは、選択されたエンドポイントに届いた接続を、書き込みの場合はライターインスタンス、読み取りの場合はリーダーインスタンスへ転送する。
- `otelsql` の Open 関数で、`pgx` のドライバを指定して `*sql.DB` を生成する。
- 生成した `*sql.DB` に、接続プールの設定（最大接続数、アイドル接続数、最大生存時間）を設定する。
- Lambdaでは、接続プールは Lambda の実行環境ごとに保持される。同じ実行環境で続けて呼び出された処理の間で、接続は再利用される。

#### 読み取り用と書き込み用の接続先の切替

- 書き込みを伴うトランザクションは、クラスターエンドポイント（GetDBで使用する）に接続する。
- 読み取り専用のトランザクションは、リーダーエンドポイント（GetReadDBで使用する）に接続する。[FW_G_BACKEND_08](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)の ExecuteReadOnlyTransaction を使い、書き込みを伴わない参照処理に限る。書き込みと結びつく読み取りは、書き込みと同じ `*sql.Tx` で行う（別トランザクションで読むと不整合が起きるため）。
- リーダーエンドポイントは、レプリカの反映遅延があるため、同じ処理の中で書き込み直後の値を読み取る場合は、クラスターエンドポイントを使用すること。
- 接続先の切替は、トランザクションの種類（読み取り専用かどうか）に従い、業務側が選択する。

#### トレース

- トレースは、OpenTelemetry Go SDK（go.opentelemetry.io/otel）を使用する。
- otelsqlにより、SQLの実行ごとにトレースのスパンが作成される。
- トレースは、OTLPの形式でADOT Collectorへ送信し、CloudWatchで閲覧する。送信先などの設定は、OpenTelemetryの標準の環境変数（例：`OTEL_EXPORTER_OTLP_ENDPOINT`）で行う。
- 分散トレースの全体方針（X-Ray SDKの利用など）は、[FW_G_BACKEND_27 分散トレーシング](./_FW_G_BACKEND_27_分散トレーシング_ソフトウェアフレームワーク機能設計書.md)を参照すること。

### トランザクション

- トランザクションは、[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)のTransactionManagerが、GetDBで取得した `*sql.DB` から開始する。
- 業務処理は、ExecuteTransactionに渡す `func(ctx context.Context, tx *sql.Tx) (any, error)` の中で実行する（[トランザクション管理のAPI仕様](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md#トランザクション管理のapi仕様)を参照）。
- Repositoryは、受け取った `*sql.Tx` を sqlc生成の `query.New(tx)` に渡して、同じトランザクション内でSQLを実行する。
- コミットとロールバックは、TransactionManagerが行う。

### エラーハンドリング

- SQLの結果に応じた業務エラーへの変換（例：対象レコードなし、一意制約違反）は、sqlcを呼び出す業務側で行う。

### 共通カラムの設定

- 本機能は、テーブルの共通カラム（登録者、登録日時、更新者、更新日時）を自動で設定しない。
- 共通カラムの値は、業務側で設定すること。INSERTおよびUPDATEを行うSQLには、共通カラムを明示的に含め、値をsqlcの引数に渡すこと。
- 登録者と更新者には、作業者のIDを設定する。登録日時と更新日時には、アプリケーションで取得した日時を設定する。

### クエリタイムアウト

- 長時間になるクエリ（あいまい検索など）は、タイムアウトを設定して、DBのリソースを解放する。
- 業務側の `context` にタイムアウトを設定する方法は、クエリのキャンセル要求がDBへ届くことを前提とする。しかし、RDS Proxyは、PostgreSQLのクエリキャンセルをサポートしていない。このため、タイムアウトを確実に機能させるには、トランザクション内で `SET LOCAL statement_timeout` を設定する方法を用いる。
- タイムアウトが発生した場合、PostgreSQLのSQLSTATEは `57014`（query_canceled）となる。業務側は、この値で判定する。

### RDS Proxy利用時の注意（ピン留め）

- RDS Proxyでは、「ピン留め（pinning）」が発生すると、接続を占有し、他のコンテナのAPから接続を利用できなくなる場合がある。
- トランザクションを利用している間、接続は同じ接続を占有する。トランザクションの終了（コミットまたはロールバック）後に、接続は再利用される。
- SETコマンドの実行、カーソル、プリペアドステートメントは、ピン留めの原因となる。SETを使う場合は、トランザクション内の `SET LOCAL` を用いる。
- プリペアドステートメントの扱い（pgxのクエリ実行モードの設定）が、ピン留めに影響するかは、実装時に確認すること。

### 時刻の扱い

- PostgreSQLのtimestamp型は、マイクロ秒の精度である。Goの `time.Time` は、ナノ秒の精度を持つ。
- ナノ秒の値をDBに登録すると、マイクロ秒に丸められる。丸めの方法は、実装時に確認すること。
- 日付をまたぐタイミングで、システム日時を使ってtimestamp型のデータを登録すると、翌日の日付で登録されるおそれがある。業務側の設計と実装で注意すること。

### LIKE検索のエスケープ

- 本機能は、エスケープの処理を提供しない。
- LIKE検索を行う場合、パラメータ文字列内の `%` と `_` をエスケープしてから渡す。
- エスケープは、業務側のSQL（例：`ESCAPE` 句の指定）と、渡す値の両方で行うこと。

## 使用例

### 初期化処理

```golang
// 業務の初期化処理
func initBiz(ac component.ApplicationContext) {
    // omitted

    // (1) Repositoryを作成する（DBへの接続は、トランザクションの開始時にTransactionManagerが行う）
    sampleRepository := repository.New()

    // (2) ビジネスロジックの作成
    sampleService := service.New(ac.GetLogger(), sampleRepository)

    // omitted
}
```

- （1） Repositoryを作成する。
- （2） ビジネスロジックの初期化時に、Repositoryを渡す。

### ビジネスロジック（トランザクション内での実行）

```golang
package service

import (
    "context"
    "database/sql"
)

// 業務処理（トランザクション内）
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

- （1） Serviceは、トランザクションの `*sql.Tx` をRepositoryに渡す。
- （2） Repositoryは、`*sql.Tx` からQueriesを作成する。
- （3） sqlc生成のメソッドを呼び出す。SQLは業務側のquery.sqlに定義する。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

- Aurora PostgreSQLおよびRDS Proxyへの接続に必要なネットワーク設定（セキュリティグループ、サブネットなど）は、システム基盤開発者と連携して行うこと。
- RDS Proxyの設定（最大接続数、接続のタイムアウトなど）は、Auroraの接続数の上限との関係を含めて、システム基盤開発者と連携して決定すること。
- クラスターエンドポイント（RDS Proxyのデフォルトエンドポイント）と、リーダーエンドポイント（RDS Proxyの読み取り専用エンドポイント）を、システム基盤開発者と連携して提供すること。
- DBの認証情報を格納するSecrets Managerのシークレット名は、システム基盤開発者と連携して決定すること。
- トレースの送信先（ADOT Collector）の構成は、システム基盤開発者と連携して行うこと。

### 利用するDBテーブル

なし。

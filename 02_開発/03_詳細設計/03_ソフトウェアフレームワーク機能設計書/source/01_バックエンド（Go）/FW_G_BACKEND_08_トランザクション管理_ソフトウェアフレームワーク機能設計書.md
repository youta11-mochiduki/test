# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_08：トランザクション管理）

## 機能概要

### 概要

RDBMS（PostgreSQL）における複数のDB操作を一つのトランザクションとして管理し、データの整合性を確保する機能を提供する。あわせて、DBトランザクションに参加できないSQSへのメッセージ送信とS3へのアップロードについて、整合性を担保する仕組みを提供する。業務APはビジネスロジック（ServiceFunc）を実装し、コミットとロールバックは本機能が行う。

### 前提条件

前提条件を以下に示す。

- 補償トランザクションの対象のS3バケットで、バージョニングが有効であること。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| ディレード送信（標準キュー） | DelayedTemplate.SendToStandardQueue(string, any) error | 標準キューへのディレード送信を依頼する。詳細は「[DelayedTemplate.SendToStandardQueue](#delayedtemplatesendtostandardqueue)」を参照。 |
| 補償トランザクション付きアップロード（\[\]byte） | TransactionalS3Accessor.UploadCompensatingTransaction(string, string, \[\]byte) error | 指定されたS3バケットのパスに\[\]byte形式でデータをアップロードし、補償情報を登録する。詳細は「[補償トランザクション付きアップロード](#補償トランザクション付きアップロード)」を参照。 |
| 補償トランザクション付きアップロード（ファイル） | TransactionalS3Accessor.UploadFileCompensatingTransaction(string, string, string) error | 指定されたS3バケットのパスにファイルをアップロードし、補償情報を登録する。詳細は「[補償トランザクション付きアップロード](#補償トランザクション付きアップロード)」を参照。 |
| 補償トランザクション付きアップロード（Reader） | TransactionalS3Accessor.UploadFromReaderCompensatingTransaction(string, string, io.Reader) error | 指定されたS3バケットのパスにReaderからデータをアップロードし、補償情報を登録する。詳細は「[補償トランザクション付きアップロード](#補償トランザクション付きアップロード)」を参照。 |
| 補償トランザクション付きアップロード（文字列） | TransactionalS3Accessor.UploadStringCompensatingTransaction(string, string, string) error | 指定されたS3バケットのパスに文字列データをアップロードし、補償情報を登録する。詳細は「[補償トランザクション付きアップロード](#補償トランザクション付きアップロード)」を参照。 |
| 補償トランザクション付きアップロード（文字列、FULL_CONTROL） | TransactionalS3Accessor.UploadStringWithOwnerFullControlCompensatingTransaction(string, string, string) error | 「FULL_CONTROL」のACLオプション付きで、指定されたS3バケットに文字列データをアップロードし、補償情報を登録する。詳細は「[補償トランザクション付きアップロード](#補償トランザクション付きアップロード)」を参照。 |
| 補償トランザクション付きアップロード（\[\]byte、FULL_CONTROL） | TransactionalS3Accessor.UploadWithOwnerFullControlCompensatingTransaction(string, string, \[\]byte) error | 「FULL_CONTROL」のACLオプション付きで、指定されたS3バケットに\[\]byte形式でデータをアップロードし、補償情報を登録する。詳細は「[補償トランザクション付きアップロード](#補償トランザクション付きアップロード)」を参照。 |
| トランザクションの実行 | TransactionManager.ExecuteTransaction(domain.ServiceFunc) (any, error) | トランザクションを開始し、ビジネスロジックを呼び出す。正常終了した場合はコミットし、異常終了した場合はロールバックする。詳細は「[TransactionManager.ExecuteTransaction](#transactionmanagerexecutetransaction)」を参照。 |
| 読み取り専用トランザクションの実行 | TransactionManager.ExecuteReadOnlyTransaction(domain.ServiceFunc) (any, error) | 読み取り専用のトランザクションを開始し、ビジネスロジックを呼び出す。終了後はコミットせずにロールバックする。詳細は「[TransactionManager.ExecuteReadOnlyTransaction](#transactionmanagerexecutereadonlytransaction)」を参照。 |

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/aws/aws-sdk-go-v2 | AWSのサービス（SQS、S3）を使用する。 |
| 2 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 3 | github.com/jackc/pgx/v5 | PostgreSQLのドライバ。stdlibパッケージをdatabase/sqlのドライバとして使用し、Aurora（PostgreSQL）に接続する。 |
| 4 | database/sql | DBトランザクション（sql.Tx）を管理し、ビジネスロジックにトランザクションを渡す。 |

### コンポーネント構成

#### コンポーネント図

コンポーネントの相関図を以下に示す。

```mermaid
flowchart TB
    subgraph BL["業務ロジック"]
        Biz["ビジネスロジック"]:::struct
    end

    subgraph FW["ソフトウェアフレームワーク機能"]
        subgraph TX["transaction"]
            direction LR
            TDLA("TransactionalDelayedAccessor"):::iface
            MM("MessageManager"):::iface
            TS3("TransactionalS3Accessor"):::iface
            TXI("Transaction"):::iface
            TM("TransactionManager"):::iface

            %% 見えない線で並べる（TMは単独で置く）
            TDLA ~~~ TS3
            MM ~~~ TXI
        end
    end

    subgraph OTHERS["本機能以外のソフトウェアフレームワーク機能群"]
        direction LR
        subgraph PkgEntity["entity"]
            QueueMessageId("QueueMessageId"):::iface
        end
        subgraph PkgDB["db"]
            RDBAccessor("RDBAccessor"):::iface
        end
        subgraph PkgS3["s3"]
            S3Accessor("S3Accessor"):::iface
        end
        subgraph PkgLogging["logging"]
            Logger("Logger"):::iface
        end
        subgraph PkgMessage["message"]
            MessageSource("MessageSource"):::iface
        end
        subgraph PkgAppConfig["apconfig"]
            AppConfigConfig["appConfigConfig"]:::struct
        end
        subgraph PkgDelayed["delayed"]
            Delayed("Delayed"):::iface
            DT("DelayedTemplate"):::iface
        end
        subgraph PkgDomain["domain"]
            DomainBlank[" "]:::blank
        end
        subgraph PkgUuid["uuid"]
            Uuid("Uuid"):::iface
        end
        subgraph PkgCommonContext["commoncontext"]
            CommonContextBlank[" "]:::blank
        end

        %% 見えない線で左列と右列を対応させる
        QueueMessageId ~~~ AppConfigConfig
        RDBAccessor ~~~ Delayed
        S3Accessor ~~~ DomainBlank
        Logger ~~~ Uuid
        MessageSource ~~~ CommonContextBlank
    end

    subgraph OSS["OSS"]
        OSS1["github.com/aws/aws-sdk-go-v2"]:::struct
        OSS2["github.com/cockroachdb/errors"]:::struct
        OSS3["github.com/jackc/pgx/v5"]:::struct

        %% 見えない線で縦書きにする
        OSS1 ~~~ OSS2 ~~~ OSS3
    end

    subgraph STD["標準ライブラリ"]
        STD1["database/sql"]:::struct
    end

    subgraph LEGEND["凡例"]
        LegendIf("インタフェース"):::iface
        LegendSt["構造体"]:::struct

        %% 見えない線で縦書きにする
        LegendIf ~~~ LegendSt
    end

    Biz --- TX
    TX --- OTHERS
    TX --- OSS
    TX --- STD

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    classDef blank fill:#ffffff,stroke:#ffffff
    style TX fill:#cce5ff,stroke:#000000
```

transaction（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | DelayedTemplate | トランザクション管理用のディレード送信機能のテンプレートのインタフェース（delayedパッケージ）。実装は本機能（transactionパッケージのNewDelayedTemplate）が提供し、TransactionalDelayedAccessorにメッセージを蓄積する。 |
| 3 | TransactionalDelayedAccessor | トランザクション管理用のディレード送信機能のインタフェース。 |
| 4 | MessageManager | トランザクション管理用のキューメッセージIDテーブルのCRUDのインタフェース。 |
| 5 | TransactionalS3Accessor | トランザクション管理用のオブジェクトストレージ制御のインタフェース。 |
| 6 | Transaction | トランザクション管理のインタフェース。 |
| 7 | TransactionManager | トランザクション管理のサービス実行のインタフェース。 |
| 8 | QueueMessageId | キューメッセージIDテーブルのリポジトリのインタフェース。 |
| 9 | RDBAccessor | 【[FW_G_BACKEND_13 DBアクセス制御（RDB）](./FW_G_BACKEND_13_DBアクセス制御（RDB）_ソフトウェアフレームワーク機能設計書.md)】機能のインタフェース。 |
| 10 | S3Accessor | 【[FW_G_BACKEND_14 オブジェクトストレージアクセス](./FW_G_BACKEND_14_オブジェクトストレージアクセス_ソフトウェアフレームワーク機能設計書.md)】機能のインタフェース。 |
| 11 | Logger | ロギングのインタフェース。 |
| 12 | MessageSource | メッセージ管理のインタフェース。 |
| 13 | appConfigConfig | リソースや環境設定の設定をする。 |
| 14 | Delayed | 【[FW_G_BACKEND_12 ディレード処理実行依頼](./FW_G_BACKEND_12_ディレード処理実行依頼_ソフトウェアフレームワーク機能設計書.md)】機能のインタフェース。 |
| 15 | domain | 実行するビジネスロジックの関数の型（ServiceFunc）を定義する。 |
| 16 | Uuid | 【[FW_G_BACKEND_25 UUID発行](./FW_G_BACKEND_25_UUID発行_ソフトウェアフレームワーク機能設計書.md)】機能で、UUIDを取得する。 |
| 17 | commoncontext | コンテキストの取得や設定をする。 |
| 18 | github.com/aws/aws-sdk-go-v2 | AWSのサービス（SQS、S3）を使用する。 |
| 19 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 20 | github.com/jackc/pgx/v5 | PostgreSQLのドライバ。stdlibパッケージをdatabase/sqlのドライバとして使用し、Aurora（PostgreSQL）に接続する。 |
| 21 | database/sql | DBトランザクション（sql.Tx）を管理し、ビジネスロジックにトランザクションを渡す。 |

### 実現方式

#### DBMSトランザクションに参加できないデータの整合性担保

本機能は、RDBのレコード更新とSQSメッセージ送信の整合性を、プロデューサとコンシューマが協調して担保する。S3への登録はDBMSトランザクションに参加できないため、補償トランザクションで扱う。

DBとSQSは同時にコミットできない。SQSにメッセージを送信した後にDBのコミットに失敗すると、メッセージは存在するがDBのデータは存在しない状態となる。このメッセージをそのまま処理するとデータ不整合となるため、コンシューマ側でメッセージを処理しないようにする必要がある。

具体的なロジックを以下に示す。

- プロデューサ側は、ビジネスロジックの実行中はSQSへメッセージを送信せず、メモリに蓄積する。ビジネスロジックが正常終了したら、コミットの直前にSQSへメッセージを送信し、同一のDBトランザクション内でキューメッセージIDテーブルにSQLで登録してから、コミットする。
- 業務データはビジネスロジックの実行中に、メタ情報（キューメッセージIDテーブル）はメッセージの送信後に、同一のDBトランザクションで登録する。
- コンシューマ側は、受信したメッセージのメタ情報をもとに、プロデューサ側でDBに登録したデータを検索し、比較・検証する。検証により、メッセージの送信とDBへのデータ登録が正常に行われたことを確認する。これによりトランザクションの正当性を担保する。

また、S3に対しては、ビジネスロジック内でアップロードしたデータを削除する補償トランザクションの機能を提供する。補償トランザクションは、ビジネスロジックが異常終了した場合、SQSへのメッセージ送信に失敗した場合、トランザクションのコミット処理でエラーが発生した場合、またはパニックが発生した場合に実行する。削除対象のデータは業務ごとに異なるため、補償トランザクション用の関数でアップロード情報を登録する。

補償トランザクションでは、アップロード時に返されるバージョンIDを記録し、ロールバック時はそのバージョンを指定して削除する。そのため、対象のバケットでバージョニングが有効であることを前提とする（「[前提条件](#前提条件)」を参照）。

##### コミットとロールバック

次の順に実行する。

1. ビジネスロジックの実行中にメモリに蓄積したメッセージを、SQSへ送信する。送信するメッセージには、削除時間（delete_time）の属性を付与する。
2. 送信したメッセージごとに、同一のDBトランザクション内で、SQLによりキューメッセージIDテーブルへレコードを登録する。
3. ビジネスロジックが正常終了した場合、DBトランザクションをコミットする。

1の送信に失敗した場合は、エラーを返し、DBトランザクションをロールバックする。そのうえで、S3の補償トランザクションを実行する。

3のコミットに失敗した場合は、DBトランザクションをロールバックする。そのうえで、S3の補償トランザクションを実行する。送信済みのメッセージは、DBにレコードが残らないため、コンシューマ側で不整合として扱う（コンシューマ側の扱いは「[コンシューマのシーケンス](#コンシューマのシーケンス)」および【[FW_G_BACKEND_02 ディレード処理AP実行制御（Amazon SQS）](./FW_G_BACKEND_02_ディレード処理AP実行制御（Amazon%20SQS）_ソフトウェアフレームワーク機能設計書.md)】に従う）。

ビジネスロジックのエラーでロールバックする場合は、DBトランザクションをロールバックし、S3の補償トランザクションを実行する。

##### プロデューサのシーケンス

プロデューサのシーケンス図を以下に示す。

```mermaid
sequenceDiagram
    participant TM as TransactionManager（本機能）
    participant BL as ビジネスロジック
    participant REPO as Repository（業務）
    participant DT as DelayedTemplate
    participant DLY as TransactionalDelayedAccessor
    participant MM as MessageManager
    participant QMR as QueueMessageId
    participant S3A as TransactionalS3Accessor
    participant DB as DB（Aurora）
    participant SQS as SQS
    participant S3 as S3

    Note over TM: リクエスト受信
    TM->>DB: トランザクション開始（BeginTx）
    TM->>BL: ビジネスロジック呼出（tx）
    loop [0,N]
        BL->>REPO: データ登録（SQL）（1）
        REPO->>DB: SQL発行（同一トランザクション）
        DB-->>REPO: 結果返却
        REPO-->>BL: 結果返却
        BL->>DT: ディレード送信依頼（メモリに蓄積）（2）
        DT-->>BL: 結果返却
        BL->>S3A: データ登録（S3）（3）
        S3A->>S3: アップロード（AWS SDK）
        S3-->>S3A: 結果返却
        S3A-->>BL: 結果返却
    end
    BL-->>TM: 結果返却
    alt [ビジネスロジック正常終了]
        TM->>DLY: 蓄積したメッセージを送信（4）
        DLY->>SQS: メッセージ送信（コミット直前）
        SQS-->>DLY: 結果返却
        DLY->>MM: キューメッセージIDの登録（5）
        MM->>QMR: 登録
        QMR->>DB: INSERT（同一トランザクション）
        DB-->>QMR: 結果返却
        QMR-->>MM: 結果返却
        MM-->>DLY: 結果返却
        DLY-->>TM: 結果返却
        TM->>DB: コミット（6）
        DB-->>TM: 結果返却
    else [ビジネスロジックのエラー、SQS送信失敗またはコミット失敗]
        TM->>DB: ロールバック（7）
        DB-->>TM: 結果返却
        TM->>S3A: データ削除呼出（7）
        S3A->>S3: データ削除（AWS SDK）
        S3-->>S3A: 結果返却
        S3A-->>TM: 結果返却
    end
    Note over TM: レスポンス送信
```

| 項番 | 操作 | 説明 |
| --- | --- | --- |
| （1） | データ登録（SQL） | ビジネスロジック内で、RepositoryがSQLを発行する。TransactionManagerが開始したDBトランザクション内で実行する。 |
| （2） | ディレード送信依頼（メモリに蓄積） | 送信するメッセージをメモリに蓄積する。この時点では送信しない。 |
| （3） | データ登録（S3） | S3にデータを登録し、ロールバック時の削除に備えて補償情報を登録する。 |
| （4） | 蓄積したメッセージを送信 | ビジネスロジックが正常終了した場合、コミットの直前に、蓄積したメッセージをキューに送信する。送信するメッセージには、削除時間（delete_time）の属性を付与する。<br>メッセージの送信時に遅延時間を設定するため、コンシューマへの配信はその時間だけ遅れる。これにより、DBのコミットが完了する前にコンシューマがメッセージを受信しないようにする。※1 |
| （5） | キューメッセージIDの登録（DB） | TransactionalDelayedAccessorが、（4）で送信したメッセージごとに、メッセージID、削除時間をMessageManagerを通して同一のDBトランザクション内で登録する。 |
| （6） | コミット | ビジネスロジックが正常終了した場合、DBトランザクションをコミットする。 |
| （7） | ロールバック | ビジネスロジックがエラーの場合、SQSへの送信に失敗した場合、またはコミットに失敗した場合、DBトランザクションをロールバックし、（3）で登録したS3データを削除する。 |

※1：遅延時間は、プロパティ「Y00_SQSCONFIG_DELAYSECONDS」で設定する（「[プロパティ／環境変数](#プロパティ環境変数)」を参照）。

##### コンシューマのシーケンス

コンシューマのシーケンス図を以下に示す。

```mermaid
sequenceDiagram
    participant FW02 as FW_G_BACKEND_02 ディレード処理AP実行制御（Amazon SQS）
    participant CTL as Controller（業務）
    participant TM as TransactionManager（本機能）
    participant SVC as Service（業務）
    participant REPO as Repository（業務）
    participant DB as DB（Aurora）

    Note over FW02: メッセージ受信（1）
    loop [1,メッセージID件数]
        FW02->>DB: メッセージID取得
        DB-->>FW02: 結果返却（2）
        alt [完了済]
            Note over FW02: 結果返却（正常）（3）
        else [再確認（0.5秒間隔で最大5回）してもメッセージIDなし、かつ受信回数2回以上]
            Note over FW02: 結果返却（正常）（3）
        end
        opt [未処理のメッセージの場合]
            FW02->>CTL: コントローラ呼出（4）
            CTL->>TM: ExecuteTransaction呼出
            TM->>DB: トランザクション開始（BeginTx）
            TM->>SVC: ビジネスロジック呼出（tx）
            SVC->>REPO: データ登録（SQL）
            REPO->>DB: SQL発行（同一トランザクション）
            DB-->>REPO: 結果返却
            REPO-->>SVC: 結果返却
            SVC-->>TM: 結果返却
            opt [ビジネスロジック正常終了]
                TM->>DB: メッセージステータスをcompleteに更新（5）
                DB-->>TM: 結果返却
                TM->>DB: コミット（5）
                DB-->>TM: 結果返却
            end
            TM-->>CTL: 結果返却
            CTL-->>FW02: 結果返却
        end
    end
    Note over FW02: レスポンス送信
```

| 項番 | 操作 | 説明 |
| --- | --- | --- |
| （1） | メッセージ受信 | SQSを監視するLambdaから実行される。 |
| （2） | メッセージID取得 | プロデューサ側でキューメッセージIDテーブルに登録されたメッセージIDを取得する。 |
| （3） | 結果返却（正常） | 以下の場合に発生する。※<br>・（2）で再確認（0.5秒間隔で最大5回）してもメッセージIDを取得できず、受信回数が2回以上の場合。<br>・（2）で取得したメッセージIDと紐づくメッセージのメッセージステータスが完了の場合。 |
| （4） | コントローラ呼出 | コントローラを呼び出す。TransactionManagerがService以降を実行する。 |
| （5） | コミット | ビジネスロジックが正常終了した場合、キューメッセージIDテーブルのステータスをcompleteに更新し、業務トランザクションと同一のDBトランザクションでコミットする。 |

※：詳細な条件や終了方法については、【[FW_G_BACKEND_02 ディレード処理AP実行制御（Amazon SQS）](./FW_G_BACKEND_02_ディレード処理AP実行制御（Amazon%20SQS）_ソフトウェアフレームワーク機能設計書.md#処理内容)】を参照すること。

##### キューメッセージIDテーブルのCRUD

メッセージステータスは、次の2種類とする。

- processing：プロデューサがメッセージを送信してから、コンシューマがDBをコミットするまでの状態
- complete：コンシューマがビジネスロジックを完了した状態

キューメッセージIDテーブルの状態遷移を以下に示す。

| 操作 | 説明 |
| --- | --- |
| Create | キューへのメッセージ送信と同一のDBトランザクション内で、「キュー名_メッセージID」、「削除時間」および「メッセージステータス」を登録する（INSERT）。 |
| Read | コンシューマが、受信したメッセージのキュー名、メッセージIDに紐づくデータが登録されているかを確認する（SELECT）。 |
| Update | コンシューマのビジネスロジックの終了後に「メッセージステータス」をcompleteに更新する（UPDATE）。更新したデータは、コントローラを呼び出す前に、メッセージが処理済みかどうかを確認するために用いる。 |
| Delete | 削除時間を過ぎたデータは、定期削除ジョブにより削除する。削除時間は、登録時の現在時刻にAppConfigで設定した時間を加えた時刻とする。<br>デフォルトは登録から4日（96時間）後とする。 |

削除時間の設定は「[プロパティ／環境変数](#プロパティ環境変数)」を参照すること。

#### エラーハンドリング

トランザクションに伴うエラーは、Repositoryの戻り値をもとにビジネスロジックで判定する。TransactionManager（本機能）は、エラーの判定を行わない。判定には、dbパッケージの判定関数を使用する（【[FW_G_BACKEND_13 DBアクセス制御（RDB）](./FW_G_BACKEND_13_DBアクセス制御（RDB）_ソフトウェアフレームワーク機能設計書.md)】の判定関数を参照すること）。

## 機能詳細

### API仕様

トランザクション管理のAPI仕様を以下に示す。

#### DelayedTemplate.SendToStandardQueue

標準キューへのディレード送信を依頼する。メッセージはメモリに蓄積し、コミットの直前に送信する（「[コミットとロールバック](#コミットとロールバック)」を参照）。

##### 事前条件

- ExecuteTransactionから呼び出されたビジネスロジックの中で呼び出すこと。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| キュー名 | string | 要 | 送信先の標準キューの名前。 |
| メッセージ | any | 要 | 送信するメッセージ。json.Marshalで変換できる型であること。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | 送信メッセージの作成に失敗した場合のエラー。エラーの場合はシステムエラーとしてハンドリングすること。 |

##### 処理ロジック

1. キュー名からキューのURLを取得し、メッセージをJSONに変換して送信メッセージを作成する。送信メッセージには遅延時間（Y00_SQSCONFIG_DELAYSECONDS）を設定する。
2. 送信メッセージをTransactionalDelayedAccessorに蓄積する。この時点ではSQSへ送信しない。
3. 蓄積したメッセージは、ExecuteTransactionがコミットの直前に送信する。

##### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| error | キューのURLの取得、またはメッセージのJSONへの変換に失敗した場合 | エラーを返す。メッセージは蓄積しない。呼び出し元でシステムエラーとしてハンドリングすること。 |

#### 補償トランザクション付きアップロード

TransactionalS3Accessorの次の関数は、指定されたS3バケットのパスにデータをアップロードし、ロールバック時に削除するための補償情報を登録する。処理データサイズが5MB以上の場合は、自動的にマルチパートアップロードを行う。

| 関数 | 説明 |
| --- | --- |
| UploadCompensatingTransaction | \[\]byte形式のデータをアップロードする。 |
| UploadFileCompensatingTransaction | ファイルをアップロードする。 |
| UploadFromReaderCompensatingTransaction | Readerからデータをアップロードする。 |
| UploadStringCompensatingTransaction | 文字列データをアップロードする。 |
| UploadStringWithOwnerFullControlCompensatingTransaction | 「FULL_CONTROL」のACLオプション付きで、文字列データをアップロードする。 |
| UploadWithOwnerFullControlCompensatingTransaction | 「FULL_CONTROL」のACLオプション付きで、\[\]byte形式のデータをアップロードする。 |

##### 事前条件

- 対象のS3バケットで、バージョニングが有効であること（「[前提条件](#前提条件)」を参照）。
- ExecuteTransactionから呼び出されたビジネスロジックの中で呼び出すこと。

##### 入力情報

第1引数と第2引数は各関数共通。

| 関数 | 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- | --- |
| 共通 | S3バケット名 | string | 要 | アップロード先のS3バケット名。 |
| 共通 | アップロード先のパス | string | 要 | ファイル名を含むアップロード先のパス。 |
| UploadCompensatingTransaction | コンテント | \[\]byte | 要 | アップロードするデータ。 |
| UploadFileCompensatingTransaction | アップロードするファイルのパス | string | 要 | アップロードするファイルのパス。 |
| UploadFromReaderCompensatingTransaction | Reader | io.Reader | 要 | アップロードするデータを含むReader。 |
| UploadStringCompensatingTransaction | コンテント | string | 要 | アップロードする文字列。 |
| UploadStringWithOwnerFullControlCompensatingTransaction | コンテント | string | 要 | アップロードする文字列。 |
| UploadWithOwnerFullControlCompensatingTransaction | コンテント | \[\]byte | 要 | アップロードするデータ。 |

##### 出力情報

各関数共通。

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | アップロードに失敗した場合のエラー。エラーの場合はシステムエラーとしてハンドリングすること。 |

##### 処理ロジック

1. 指定されたS3バケットのパスにデータをアップロードする。FULL_CONTROLの付く関数は、「FULL_CONTROL」のACLオプションを付けてアップロードする。
2. アップロード時に返されるバージョンIDを、バケット名、パスとともに補償情報として登録する。
3. ExecuteTransactionがロールバックした場合、登録した補償情報のバージョンを指定して、アップロードしたデータを削除する。

##### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| error | アップロードに失敗した場合 | エラーを返す。補償情報は登録しない。呼び出し元でシステムエラーとしてハンドリングすること。 |

#### TransactionManager.ExecuteTransaction

トランザクションを開始し、ビジネスロジックを呼び出す。ビジネスロジックが正常終了した場合はコミットし、異常終了した場合はロールバックする。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ビジネスロジック | domain.ServiceFunc（`func(ctx context.Context, tx *sql.Tx) (any, error)`） | 要 | トランザクション内で実行する関数。ビジネスロジックはtxを使ってSQLを発行する。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| ビジネスロジックの結果 | any | ビジネスロジックが返した値。 |
| エラーオブジェクト | error | ビジネスロジック、SQSへの送信、コミットまたはロールバックで発生したエラー。 |

##### 処理ロジック

1. RDBAccessorのGetDBで取得した`*sql.DB`から、BeginTxでDBトランザクションを開始する。
2. ビジネスロジックにtxを渡して呼び出す。
3. ビジネスロジックが正常終了した場合は、「[コミットとロールバック](#コミットとロールバック)」の手順で、蓄積したメッセージをSQSへ送信し、キューメッセージIDテーブルに登録してから、コミットする。
4. ビジネスロジックがエラーを返した場合、SQSへの送信に失敗した場合、またはコミットに失敗した場合は、DBトランザクションをロールバックし、S3の補償トランザクションを実行する。
5. ビジネスロジックでパニックが発生した場合は、ロールバックし、S3の補償トランザクションを実行したうえで、パニックを上位に伝播する。

##### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| error | ビジネスロジックがエラーを返した場合 | ロールバックしたうえで、ビジネスロジックのエラーを返す。 |
| error | SQSへの送信、またはコミットに失敗した場合 | ロールバックしたうえで、失敗したときのエラーを返す。 |
| error | ロールバックに失敗した場合 | ロールバックのエラーを返す。元のエラー（ビジネスロジックのエラーなど）はログに出力する。 |
| パニック | ビジネスロジックでパニックが発生した場合 | ロールバックしたうえで、パニックを上位に伝播する。 |

#### TransactionManager.ExecuteReadOnlyTransaction

読み取り専用のトランザクションを開始し、ビジネスロジックを呼び出す。ビジネスロジックの終了後は、コミットせずにロールバックする。

##### 事前条件

- 書き込みを伴わず、レプリカ遅延を許容できる参照処理に限って使用すること。
- 同一のビジネスロジック内で読んだ値をもとに書き込む場合は、本APIを使わず、ExecuteTransactionの中でtxを使って読み取りも行うこと（別のトランザクションで読むと不整合が起きるため）。
- 強い整合性が必要な参照を書き込みと分けたい場合は、GetDB（書き込み側）で読むこと。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ビジネスロジック | domain.ServiceFunc（`func(ctx context.Context, tx *sql.Tx) (any, error)`） | 要 | トランザクション内で実行する関数。ビジネスロジックはtxを使って参照のみを行う。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| ビジネスロジックの結果 | any | ビジネスロジックが返した値。 |
| エラーオブジェクト | error | ビジネスロジックが返したエラー。 |

##### 処理ロジック

1. RDBAccessorのGetReadDBで取得した`*sql.DB`から、`sql.TxOptions{ReadOnly: true}`を指定してBeginTxでトランザクションを開始する。
2. ビジネスロジックにtxを渡して呼び出す。
3. ビジネスロジックの終了後は、正常終了・異常終了にかかわらず、コミットせずにロールバックする。

##### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| error | ビジネスロジックがエラーを返した場合 | ロールバックしたうえで、ビジネスロジックのエラーを返す。 |

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| Y00_SQSCONFIG_TTLDURATION（削除時間（保持期間）） | 不要 | キューメッセージIDテーブルのレコードを削除するまでの保持時間（時間）。 | 96 | 取得元：AppConfig |
| Y00_SQSCONFIG_DELAYSECONDS（メッセージ遅延時間） | 不要 | メッセージの配信遅延時間。 | 3 | 取得元：AppConfig |

## 利用例

本機能の利用例を以下に示す。

### コントローラ

```golang
// (1) インポート
import (
    "context"
    "database/sql"

    "gitlab.dev.kenpoapp.local/architecture-team/example.git/internal/app/service"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/logging"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/transaction"
)

type ExampleServiceInput struct {
    exampleId string
}

func New(log logging.Logger,
    transactionManager transaction.TransactionManager,
    service service.SampleService) SampleController {
    return &sampleControllerImpl{log: log, transactionManager: transactionManager, service: service}
}

type sampleControllerImpl struct {
    log                logging.Logger
    transactionManager transaction.TransactionManager
    service            service.SampleService
}

// (2) コントローラの処理
func (c *sampleControllerImpl) Example(input any) (any, error) {
    // omitted
    serviceInput, ok := input.(ExampleServiceInput)
    if !ok {
        // omitted
    }

    // (3) トランザクションの実行
    return c.transactionManager.ExecuteTransaction(func(ctx context.Context, tx *sql.Tx) (any, error) {
        return c.service.Example(ctx, tx, serviceInput.exampleId)
    })
}
```

- （1） 必要なパッケージをインポートする。
- （2） コントローラの処理を定義する。
- （3） ExecuteTransactionを呼び出し、ビジネスロジックを実行する。ビジネスロジックが正常終了した場合はトランザクションをコミットし、異常終了した場合はロールバックする。

### ビジネスロジック

ビジネスロジックは、ExecuteTransactionに渡す関数（serviceFunc）の中から呼び出す。ビジネスロジックは、txを使ったSQLの発行、ディレード送信の依頼、補償トランザクションの登録だけを行う。コミットとロールバックはExecuteTransactionが行う。

```golang
// (1) インポート
import (
    "context"
    "database/sql"

    "gitlab.dev.kenpoapp.local/architecture-team/example.git/internal/app/repository"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/delayed"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/logging"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/transaction"
)

// (2) ビジネスロジックの構造体
type sampleService struct {
    log             logging.Logger
    repository      repository.SampleRepository
    delayedTemplate delayed.DelayedTemplate
    s3Accessor      transaction.TransactionalS3Accessor
}

// (3) 初期化処理
func New(log logging.Logger,
    repository repository.SampleRepository,
    delayedTemplate delayed.DelayedTemplate,
    s3Accessor transaction.TransactionalS3Accessor) SampleService {
    return &sampleService{log: log, repository: repository, delayedTemplate: delayedTemplate, s3Accessor: s3Accessor}
}

// (4) ビジネスロジック（ExecuteTransactionからtxを受け取る）
func (s *sampleService) Example(ctx context.Context, tx *sql.Tx, exampleId string) (any, error) {
    // omitted

    // (5) データ登録（DB）
    if err := s.repository.CreateOne(ctx, tx, data); err != nil {
        // ビジネスロジックのエラーとして返す（ExecuteTransactionがロールバックする）
        return nil, err
    }

    // (6) ディレード送信依頼（SQS）
    if err := s.delayedTemplate.SendToStandardQueue(queueName, message); err != nil {
        return nil, err
    }

    // (7) データ登録（S3・補償トランザクション）
    if err := s.s3Accessor.UploadCompensatingTransaction(bucketName, keyPath, content); err != nil {
        return nil, err
    }

    // omitted

    return result, nil
}
```

- （1） 必要なパッケージをインポートする。
- （2） ビジネスロジックの構造体を定義する。リポジトリ、ディレード送信機能、補償トランザクション機能をフィールドに持つ。
- （3） 構造体を初期化する。リポジトリ、ディレード送信機能、補償トランザクション機能を受け取り、フィールドに設定する。
- （4） ビジネスロジックを定義する。ExecuteTransactionからtxを受け取って呼び出される。
- （5） DBへの登録を、txを使ったSQLの発行で行う。コミットは行わない。
- （6） ディレード送信を依頼する。送信は、コミットの直前にTransactionManagerが行う。
- （7） S3へのアップロードを、補償トランザクションとして登録する。ロールバック時は、バージョンを指定して削除する。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### インタフェースの変更に伴う影響について

本機能は、プロデューサとコンシューマが協調して処理を実現している。そのため、インタフェースを変更した際にプロデューサ側とコンシューマ側でバージョンが異なると、異常終了する可能性がある。

### トランザクションの制約について

SQSに送信したメッセージとDBに登録したデータの整合性を保つため、SQSに送信したメッセージのメッセージIDをDBのトランザクション内で登録する。

制約を以下に示す。

- データとメタ情報（キューメッセージIDテーブル）は、同一のDBトランザクション内でコミットすること。
- コンシューマが参照するDBの接続先は、書き込みと同じライターエンドポイントとすること。リーダーエンドポイントはレプリカの反映遅延により、直前に登録したデータを参照できない可能性がある。

### システム基盤とのインタフェース

- 補償トランザクションの対象のS3バケットで、バージョニングを有効にすること。
- キューメッセージIDテーブルの削除時間を過ぎたレコードを削除する定期削除ジョブを用意すること。

### 利用するDBテーブル

本機能が利用するテーブルを以下に示す。

| テーブル名（論理） | テーブル名（物理） | 説明 |
| --- | --- | --- |
| キューメッセージIDテーブル | queue_message_id | キュー名_メッセージID、削除時間、メッセージステータスを保持する。 |

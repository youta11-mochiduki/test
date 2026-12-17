# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_08：トランザクション管理）

## 機能概要

### 概要

DBトランザクションの整合性を確保する機能を提供する。

### 前提条件

前提条件を以下に示す。

なし。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する（SQS、S3）。 |
| 2 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 3 | github.com/jackc/pgx/v5 | Aurora（PostgreSQL）に接続し、SQLを実行する。 |
| 4 | database/sql | DBトランザクション（sql.Tx）を管理し、業務処理にトランザクションを渡す。 |
| 5 | github.com/jackc/pgx/v5/stdlib | pgxをdatabase/sqlのドライバとして使用する。 |

### コンポーネント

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
            DT("DelayedTemplate"):::iface
            TDLA("TransactionalDelayedAccessor"):::iface
            MM("MessageManager"):::iface
            TS3("TransactionalS3Accessor"):::iface
            TXI("Transaction"):::iface
            TM("TransactionManager"):::iface

            %% 見えない線で3列×3行に並べる
            DT ~~~ TS3
            TDLA ~~~ TXI
            MM ~~~ TM
        end
    end

    subgraph OTHERS["本機能以外のソフトウェアフレームワーク機能群"]
        direction LR
        subgraph PkgEntity["entity"]
            QueueMessageId("QueueMessageId"):::iface
        end
        subgraph PkgDB["db"]
            Accessor("Accessor"):::iface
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
        Accessor ~~~ Delayed
        S3Accessor ~~~ DomainBlank
        Logger ~~~ Uuid
        MessageSource ~~~ CommonContextBlank
    end

    subgraph OSS["OSS"]
        OSS1["github.com/aws/aws-sdk-go-v2"]:::struct
        OSS2["github.com/cockroachdb/errors"]:::struct

        %% 見えない線で縦書きにする
        OSS1 ~~~ OSS2
    end

    subgraph LEGEND["凡例"]
        LegendIf("インターフェイス"):::iface
        LegendSt["構造体"]:::struct

        %% 見えない線で縦書きにする
        LegendIf ~~~ LegendSt
    end

    Biz --- TX
    TX --- OTHERS
    TX --- OSS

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
| 1 | ビジネスロジック | ビジネスロジック。 |
| 2 | DelayedTemplate | トランザクション管理用のディレード送信機能のテンプレートのインターフェイス。 |
| 3 | TransactionalDelayedAccessor | トランザクション管理用のディレード送信機能のインターフェイス。 |
| 4 | MessageManager | トランザクション管理用のSQSメッセージIDテーブルのCRUDのインターフェイス。 |
| 5 | TransactionalS3Accessor | トランザクション管理用のオブジェクトストレージ制御のインターフェイス。 |
| 6 | Transaction | トランザクション管理のインターフェイス。 |
| 7 | TransactionManager | トランザクション管理のサービス実行のインターフェイス。 |
| 8 | QueueMessageId | SQSメッセージIDテーブルのリポジトリのインターフェイス。 |
| 9 | Accessor | 「FW_G_BACKEND_13 DBアクセス制御（RDB）」機能のインターフェイス。 |
| 10 | S3Accessor | 「FW_G_BACKEND_14 オブジェクトストレージアクセス」機能のインターフェイス。 |
| 11 | Logger | ロギングのインターフェイス。 |
| 12 | MessageSource | メッセージ管理のインターフェイス。 |
| 13 | appConfigConfig | リソースや環境設定の設定をする。 |
| 14 | Delayed | 「FW_G_BACKEND_12 ディレード処理実行依頼」機能のインターフェイス。 |
| 15 | domain | 実行する業務処理を定義する。 |
| 16 | Uuid | 「FW_G_BACKEND_25 UUID発行」機能で、uuidを取得する。 |
| 17 | commoncontext | コンテキストの取得や設定をする。 |
| 18 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する（SQS、S3）。 |
| 19 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 20 | github.com/jackc/pgx/v5 | Aurora（PostgreSQL）に接続し、SQLを実行する。 |
| 21 | database/sql | DBトランザクション（sql.Tx）を管理し、業務処理にトランザクションを渡す。 |
| 22 | github.com/jackc/pgx/v5/stdlib | pgxをdatabase/sqlのドライバとして使用する。 |

## 機能詳細

### API仕様

#### SQSトランザクションのAPI仕様

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | SendToStandardQueue | 標準キューへのディレード送信処理を行う。 | 引数 | string | キュー名 | - |
| 1 | SendToStandardQueue | 標準キューへのディレード送信処理を行う。 | 引数 | any | メッセージ | - |
| 1 | SendToStandardQueue | 標準キューへのディレード送信処理を行う。 | 戻値 | error | エラーオブジェクト | エラーの場合システムエラーとしてハンドリングすること。 |

#### S3トランザクションのAPI仕様

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | UploadCompensatingTransaction | 指定されたS3バケットのパスに\[\]byte形式でデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | S3バケット名 | - |
| 1 | UploadCompensatingTransaction | 指定されたS3バケットのパスに\[\]byte形式でデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | ファイル名を含むアップロード先のパス | - |
| 1 | UploadCompensatingTransaction | 指定されたS3バケットのパスに\[\]byte形式でデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | \[\]byte | コンテント | - |
| 1 | UploadCompensatingTransaction | 指定されたS3バケットのパスに\[\]byte形式でデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 戻値 | error | エラーオブジェクト | エラーの場合システムエラーとしてハンドリングすること。 |
| 2 | UploadFileCompensatingTransaction | 指定されたS3バケットのパスにファイルをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | S3バケット名 | - |
| 2 | UploadFileCompensatingTransaction | 指定されたS3バケットのパスにファイルをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | ファイル名を含むアップロード先のパス | - |
| 2 | UploadFileCompensatingTransaction | 指定されたS3バケットのパスにファイルをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | アップロードするファイルのパス | - |
| 2 | UploadFileCompensatingTransaction | 指定されたS3バケットのパスにファイルをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 戻値 | error | エラーオブジェクト | エラーの場合システムエラーとしてハンドリングすること。 |
| 3 | UploadFromReaderCompensatingTransaction | 指定されたS3バケットのパスにリーダーからデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | S3バケット名 | - |
| 3 | UploadFromReaderCompensatingTransaction | 指定されたS3バケットのパスにリーダーからデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | ファイル名を含むアップロード先のパス | - |
| 3 | UploadFromReaderCompensatingTransaction | 指定されたS3バケットのパスにリーダーからデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | io.Reader | アップロードしたいデータが含まれるReader | - |
| 3 | UploadFromReaderCompensatingTransaction | 指定されたS3バケットのパスにリーダーからデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 戻値 | error | エラーオブジェクト | エラーの場合システムエラーとしてハンドリングすること。 |
| 4 | UploadStringCompensatingTransaction | 指定されたS3バケットのパスに文字列データをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | S3バケット名 | - |
| 4 | UploadStringCompensatingTransaction | 指定されたS3バケットのパスに文字列データをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | ファイル名を含むアップロード先のパス | - |
| 4 | UploadStringCompensatingTransaction | 指定されたS3バケットのパスに文字列データをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | コンテント | - |
| 4 | UploadStringCompensatingTransaction | 指定されたS3バケットのパスに文字列データをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 戻値 | error | エラーオブジェクト | エラーの場合システムエラーとしてハンドリングすること。 |
| 5 | UploadStringWithOwnerFullControlCompensatingTransaction | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットにstring形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | S3バケット名 | - |
| 5 | UploadStringWithOwnerFullControlCompensatingTransaction | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットにstring形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | ファイル名を含むアップロード先のパス | - |
| 5 | UploadStringWithOwnerFullControlCompensatingTransaction | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットにstring形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | コンテント | - |
| 5 | UploadStringWithOwnerFullControlCompensatingTransaction | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットにstring形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 戻値 | error | エラーオブジェクト | エラーの場合システムエラーとしてハンドリングすること。 |
| 6 | UploadWithOwnerFullControlCompensatingTransaction | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットに\[\]byte形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | S3バケット名 | - |
| 6 | UploadWithOwnerFullControlCompensatingTransaction | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットに\[\]byte形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | ファイル名を含むアップロード先のパス | - |
| 6 | UploadWithOwnerFullControlCompensatingTransaction | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットに\[\]byte形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | \[\]byte | コンテント | - |
| 6 | UploadWithOwnerFullControlCompensatingTransaction | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットに\[\]byte形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 戻値 | error | エラーオブジェクト | エラーの場合システムエラーとしてハンドリングすること。 |

補償トランザクションでは、アップロード時に返却されるバージョンIDを記録し、ロールバック時はそのバージョンを指定して削除する。そのため、対象バケットでバージョニングが有効であることを前提とする。

#### トランザクション管理のAPI仕様

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | ExecuteTransaction | トランザクションを開始し、業務処理を呼び出す。業務処理が正常終了した場合はコミットし、異常終了した場合はロールバックする。 | 引数 | domain.ServiceFunc（`func(ctx context.Context, tx *sql.Tx) (any, error)`） | 業務処理 | 業務処理は tx を使ってSQLを発行する。 |
| 1 | ExecuteTransaction | トランザクションを開始し、業務処理を呼び出す。業務処理が正常終了した場合はコミットし、異常終了した場合はロールバックする。 | 戻値 | any | 業務処理結果 | - |
| 1 | ExecuteTransaction | トランザクションを開始し、業務処理を呼び出す。業務処理が正常終了した場合はコミットし、異常終了した場合はロールバックする。 | 戻値 | error | エラーオブジェクト | - |
| 2 | ExecuteReadOnlyTransaction | 読み取り専用のトランザクションを開始し、業務処理を呼び出す。業務処理の終了後は、コミットせずにロールバックする。書き込みを伴わない参照処理に限って使用する。 | 引数 | domain.ServiceFunc（`func(ctx context.Context, tx *sql.Tx) (any, error)`） | 業務処理 | 業務処理は tx を使って参照のみを行う。 |
| 2 | ExecuteReadOnlyTransaction | 読み取り専用のトランザクションを開始し、業務処理を呼び出す。業務処理の終了後は、コミットせずにロールバックする。書き込みを伴わない参照処理に限って使用する。 | 戻値 | any | 業務処理結果 | - |
| 2 | ExecuteReadOnlyTransaction | 読み取り専用のトランザクションを開始し、業務処理を呼び出す。業務処理の終了後は、コミットせずにロールバックする。書き込みを伴わない参照処理に限って使用する。 | 戻値 | error | エラーオブジェクト | - |

ExecuteTransaction の動作は、次のとおり。

- 業務処理の開始前に、RDBアクセサの GetDB で取得した `*sql.DB` から BeginTx でDBトランザクションを開始し、tx を業務処理に渡す。
- 業務処理が正常終了した場合は、コミットする（「[コミットとロールバック](#コミットとロールバック)」を参照）。
- 業務処理がエラーを返した場合、またはコミットに失敗した場合は、ロールバックする。ロールバックに失敗した場合は、ロールバックのエラーを返却する（業務処理のエラーはログに残す）。
- 業務処理でパニックが発生した場合は、ロールバックしたうえで、パニックを上位に伝播する。

ExecuteReadOnlyTransaction の動作は、次のとおり。

- 業務処理の開始前に、RDBアクセサの GetReadDB で取得した `*sql.DB` から、`sql.TxOptions{ReadOnly: true}` を指定して BeginTx でトランザクションを開始し、tx を業務処理に渡す。
- 業務処理の終了後は、正常終了・異常終了にかかわらず、コミットせずにロールバックする。
- 使用は、書き込みを伴わず、レプリカ遅延を許容できる参照処理に限る。同一の業務処理内で読んだ値をもとに書き込む場合は、ExecuteTransaction の中で tx を使って読み取りも行うこと（別トランザクションで読むと不整合が起きるため）。
- 強い整合性が必要な参照を書き込みと分けたい場合は、GetDB（書き込み側）で読むこと。

#### エラーハンドリング

トランザクションに伴うエラーは、Repository の返却値を元に業務処理にて判定する。TransactionManager（本機能）は、エラーの判定を行わない。判定には、dbパッケージの判定関数を使用する（[DBアクセス制御（RDB）](./FW_G_BACKEND_13_DBアクセス制御（RDB）_ソフトウェアフレームワーク機能設計書.md)の判定関数を参照）。

### プロパティ

本機能で使用するプロパティを以下に示す。

| No | キー（論理名） | キー（物理名） | 概要 | デフォルト値 |
| --- | --- | --- | --- | --- |
| 1 | 削除時間（保持期間） | Y00_SQSCONFIG_TTLDURATION | SQSメッセージIDテーブルのレコードを削除するまでの保持時間（時間）。 | 96 |

### DBMSトランザクションに参加できないデータの整合性担保

本機能は、RDBのレコード更新とSQSメッセージ送信の整合性をプロデューサとコンシューマが協調して担保する。S3への登録はDBMSトランザクションに参加できないため、補償トランザクションで扱う。  
DBとSQSは同時にコミットできないため、SQSにメッセージが送信され、DBのコミットに失敗した場合、メッセージが存在するがDBのデータが存在しない状態となる。そのまま処理した場合、データ不整合となるためコンシューマ側でメッセージを処理しないようにする必要がある。  
具体的なロジックは以下となる。  
プロデューサ側は、業務処理中はSQSへメッセージを送信せず、メモリに蓄積する。業務処理が正常終了したら、コミットの直前にSQSへメッセージを送信し、同一のDBトランザクション内でSQSメッセージIDテーブルにSQLで登録してから、コミットする。  
メッセージの送信後、DBにデータとメタ情報（SQSメッセージIDテーブル）を同一のトランザクションで登録する。  
コンシューマ側は、受信したメッセージのメタ情報を元にプロデューサ側でDBに登録したデータを検索し、比較、検証する。  
検証によりメッセージの送信とDBのデータ登録の正常性を確認する。  
これによりトランザクションの正当性を担保する。  
また、S3に対しては業務処理内でアップロードしたデータを削除する補償トランザクションの機能を提供する。  
補償トランザクションは業務処理が異常終了した場合、もしくはトランザクションのコミット処理でエラーが発生した場合に実行される。  
削除対象データは業務ごとに異なるため、補償トランザクション用の関数でアップロード情報を登録する。

#### コミットとロールバック

次の順に実行する。

1. 業務処理中にメモリに蓄積したメッセージを、SQSへ送信する。送信するメッセージには、削除時間（delete_time）の属性を付与する。
2. 送信したメッセージごとに、同一のDBトランザクション内で、SQLによりSQSメッセージIDテーブルへレコードを登録する。
3. 業務処理が正常終了した場合、DBトランザクションをコミットする。

1の送信に失敗した場合は、エラーを返し、DBトランザクションをロールバックする。

3のコミットに失敗した場合は、DBトランザクションをロールバックする。そのうえで、S3の補償トランザクションを実行する。送信済みのメッセージは、DBにレコードが残らないため、コンシューマ側で不整合として扱う（コンシューマ側の扱いは「[コンシューマのシーケンス](#コンシューマのシーケンス)」および FW_G_BACKEND_02 の設計書に従う）。

業務処理のエラーでロールバックする場合は、DBトランザクションをロールバックする。S3の補償トランザクションを実行する。

#### プロデューサのシーケンス

プロデューサのシーケンス図を以下に示す。

```mermaid
sequenceDiagram
    participant TM as TransactionManager（本機能）
    participant BL as ビジネスロジック
    participant REPO as Repository（業務）
    participant DLY as Delayed
    participant S3A as S3Accessor
    participant DB as DB（Aurora）
    participant SQS as SQS
    participant S3 as S3

    Note over TM: リクエスト受信
    TM->>DB: トランザクション開始（BeginTx）
    TM->>BL: 業務処理呼出（tx）
    loop [0,N]
        BL->>REPO: データ登録（SQL）（1）
        REPO->>DB: SQL発行（同一トランザクション）
        DB-->>REPO: 結果返却
        REPO-->>BL: 結果返却
        BL->>DLY: ディレード送信依頼（メモリに蓄積）（2）
        DLY-->>BL: 結果返却
        BL->>S3A: データ登録（S3）（3）
        S3A->>S3: アップロード（AWS SDK）
        S3-->>S3A: 結果返却
        S3A-->>BL: 結果返却
    end
    BL-->>TM: 結果返却
    alt [業務処理正常終了]
        TM->>DLY: 蓄積したメッセージを送信（4）
        DLY->>SQS: メッセージ送信（コミット直前）
        SQS-->>DLY: 結果返却
        DLY-->>TM: 結果返却
        TM->>REPO: SQSメッセージIDの登録（5）
        REPO->>DB: INSERT（同一トランザクション）
        DB-->>REPO: 結果返却
        TM->>DB: コミット（6）
        DB-->>TM: 結果返却
    else [業務処理エラーまたはコミット失敗]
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
| （1） | データ登録（SQL） | 業務処理内で、Repository がSQLを発行する。TransactionManager が開始したDBトランザクション内で実行される。 |
| （2） | ディレード送信依頼（メモリに蓄積） | 送信するメッセージをメモリに蓄積する。この時点では送信しない。 |
| （3） | データ登録（S3） | S3にデータを登録し、ロールバック時の削除に備えて補償情報を登録する。 |
| （4） | 蓄積したメッセージを送信 | 業務処理が正常終了した場合、コミットの直前に、蓄積したメッセージをキューに送信する。送信するメッセージには、削除時間（delete_time）の属性を付与する。<br>メッセージ送信時に設定した遅延時間分、コンシューマへの配信に遅延がある。これにより、DBのコミット完了前にコンシューマがメッセージを受信しないようにする。※1 |
| （5） | SQSメッセージIDの登録（DB） | （4）で送信したメッセージに紐づくメッセージID、削除時間を、同一のDBトランザクション内で登録する。 |
| （6） | コミット | 業務処理が正常終了した場合、DBトランザクションをコミットする。 |
| （7） | ロールバック | 業務処理がエラーの場合、またはコミットに失敗した場合、DBトランザクションをロールバックし、（3）で登録したS3データを削除する。 |

※1：遅延時間のAppConfig設定イメージを以下に示す。

| No | キー（論理名） | キー（物理名） | 概要 | デフォルト値 |
| --- | --- | --- | --- | --- |
| 1 | メッセージ遅延時間 | Y00_SQSCONFIG_DELAYSECONDS | メッセージの配信遅延時間。 | 3 |

#### コンシューマのシーケンス

コンシューマのシーケンス図を以下に示す。

```mermaid
sequenceDiagram
    participant FW02 as FW_G_BACKEND_02 ディレード処理AP実行制御（SQS）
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
        else [メッセージIDなし]
            Note over FW02: 結果返却（正常）（3）
        end
        opt [未処理のメッセージの場合]
            FW02->>CTL: 業務処理呼出（4）
            CTL->>TM: 業務処理実行
            TM->>DB: トランザクション開始（BeginTx）
            TM->>SVC: 業務処理呼出（tx）
            SVC->>REPO: データ登録（SQL）
            REPO->>DB: SQL発行（同一トランザクション）
            DB-->>REPO: 結果返却
            REPO-->>SVC: 結果返却
            SVC-->>TM: 結果返却
            opt [業務処理正常終了]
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
| （2） | メッセージID取得 | プロデューサ側でSQSメッセージIDテーブルに登録されたメッセージIDを取得する。 |
| （3） | 結果返却（正常） | 以下の場合に発生する。※<br>・ （2）でメッセージIDを取得できなかった場合。<br>・ （2）で取得したメッセージIDと紐づくメッセージのメッセージステータスが完了の場合。 |
| （4） | 業務処理呼出 | 業務処理を呼び出す。TransactionManager が Service 以降を実行する。 |
| （5） | コミット | 業務処理が正常終了した場合、メッセージIDテーブルのステータスを complete に更新し、業務トランザクションと同一のDBトランザクションでコミットする。 |

※：詳細な条件や終了方法については[ディレード処理AP実行制御（SQS）](./FW_G_BACKEND_02_ディレード処理AP実行制御（SQS）_ソフトウェアフレームワーク機能設計書.md#処理内容)を参照。

#### SQSメッセージIDテーブルのCRUD

メッセージステータスは、次の2種類とする。

- processing：プロデューサがメッセージを送信済み～コンシューマでDBのコミットされていない状態
- complete：コンシューマが業務処理を完了した状態

SQSメッセージIDテーブルの状態遷移を以下に示す。

| 操作 | 説明 |
| --- | --- |
| Create | キューへのメッセージ送信と同一のDBトランザクション内で、「キュー名_メッセージID」、「削除時間」及び「メッセージステータス」を登録する（INSERT）。 |
| Read | コンシューマにて受信したメッセージのキュー名、メッセージIDに紐づくデータが登録されているかを確認する（SELECT）。 |
| Update | コンシューマの業務処理終了後に「メッセージステータス」を登録する（UPDATE）。登録したデータは業務処理呼出の前にテーブルにデータが登録されていないかを確認するために用いられる。 |
| Delete | 削除時間を過ぎたデータは、定期削除ジョブにより削除する。削除時間は現在時刻からAppConfigに設定された時間後で設定される。<br>デフォルト値は4日（96時間）後。 |

AppConfig設定イメージは[プロパティ](#プロパティ)欄を参照

## 使用例

使用例を以下に示す。

- コントローラ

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

// (2) 関数呼び出し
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

- （1） インポートするパッケージ。
- （2） 関数呼び出し。
- （3） トランザクションの実行。<br>ExecuteTransaction関数を呼び出し、業務処理を実行する。<br>業務処理が正常終了した場合、トランザクションをコミットする。<br>業務処理が異常終了した場合、トランザクションをロールバックする。

- ビジネスロジック

ビジネスロジックは、ExecuteTransaction の業務処理（serviceFunc）の中から呼び出される。tx を使ってSQLを発行し、補償トランザクションを登録するだけを行う。コミットとロールバックはExecuteTransactionが行う。

```golang
// (1) インポート
import (
    "context"
    "database/sql"

    "kenpoapp-fw-go.git/pkg/delayed"
    "kenpoapp-fw-go.git/pkg/logging"
    "kenpoapp-fw-go.git/pkg/transaction"
)

// (2) ビジネスロジックの構造体
type sampleService struct {
    log             logging.Logger
    repository      repository.SampleRepository
    delayedTemplate delayed.DelayedTemplate
    s3Accessor      transaction.TransactionalS3Accessor
}

// (2) 初期化処理
func New(log logging.Logger,
    repository repository.SampleRepository,
    delayedTemplate delayed.DelayedTemplate,
    s3Accessor transaction.TransactionalS3Accessor) SampleService {
    return &sampleService{log: log, repository: repository, delayedTemplate: delayedTemplate, s3Accessor: s3Accessor}
}

// (3) 業務処理（ExecuteTransaction から tx を受け取る）
func (s *sampleService) Example(ctx context.Context, tx *sql.Tx, exampleId string) (any, error) {
    // omitted

    // (4) データ登録（DB）
    if err := s.repository.CreateOne(ctx, tx, data); err != nil {
        // 業務処理のエラーとして返却する（ExecuteTransactionがロールバックする）
        return nil, err
    }

    // (5) ディレード送信依頼（SQS）
    if err := s.delayedTemplate.SendToStandardQueue(queueName, message); err != nil {
        return nil, err
    }

    // (6) データ登録（S3・補償トランザクション）
    if err := s.s3Accessor.UploadCompensatingTransaction(bucketName, keyPath, content); err != nil {
        return nil, err
    }

    // omitted

    return result, nil
}
```

- （1） インポートするパッケージ。
- （2） 構造体と初期化処理。リポジトリ、ディレード送信機能、補償トランザクション機能を受け取り、業務処理で利用する。
- （3） 業務処理。ExecuteTransaction から tx を受け取って呼び出される。
- （4） DBへの登録を、tx を使ったSQL発行で行う。コミットは行わない。
- （5） ディレード送信依頼を行う。送信は、コミット直前にTransactionManagerが行う。
- （6） S3へのアップロードを、補償トランザクションとして登録する。ロールバック時に、バージョン指定で削除される。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

### インターフェイスの変更に伴う影響について

本サービスはプロデューサとコンシューマで協調し処理を実現している。  
そのため、インターフェイスに変更があった際にプロデューサ側とコンシューマ側でバージョンが異なる場合、異常終了する可能性がある。

### トランザクションの制約について

SQSに送信したメッセージとDBに登録したデータの整合性の観点から、SQSに送信したメッセージのメッセージIDをDBのトランザクション内で登録する。  
制約を以下に示す。

- データとメタ情報（SQSメッセージIDテーブル）は、同一のDBトランザクション内でコミットすること。
- コンシューマが参照するDBの接続先は、書き込みと同じライターエンドポイントとすること。リーダーエンドポイントはレプリカの反映遅延により、直前に登録したデータが参照できない可能性がある。

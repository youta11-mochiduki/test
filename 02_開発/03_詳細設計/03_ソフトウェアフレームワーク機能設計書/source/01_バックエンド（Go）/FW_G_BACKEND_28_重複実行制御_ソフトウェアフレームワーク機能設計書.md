# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_28：重複実行制御）

## 機能概要

### 概要

SQS、EventBridgeで起動するLambdaの重複実行を制御する機能を提供する。

重複チェックテーブル（Aurora PostgreSQL）にキー情報のレコードを登録できたLambdaだけが、ビジネスロジックを実行する。登録できなかった場合は、レコードの状態（完了、処理中）に応じて、ビジネスロジックをスキップするか、重複エラーを返す。

ProcessIdempotencyは、コントローラ（Controller）から呼び出す。ハンドラ自体は重複を判定しない（SQSの場合は【[FW_G_BACKEND_02 ディレード処理AP実行制御（Amazon SQS）](./FW_G_BACKEND_02_ディレード処理AP実行制御（Amazon%20SQS）_ソフトウェアフレームワーク機能設計書.md)】、EventBridgeの場合は【[FW_G_BACKEND_03 バッチAP実行制御（Amazon EventBridge Scheduler）](./FW_G_BACKEND_03_バッチAP実行制御（Amazon%20EventBridge%20Scheduler）_ソフトウェアフレームワーク機能設計書.md)】を参照）。

API（API Gateway）からの要求の冪等性は、本機能では自動で制御しない。業務側が、業務上の冪等性キーを指定して `ProcessIdempotency` を呼び出すことで実現する。重複時の応答（完了済みの場合は結果を返さない `nil, nil`、処理中の場合は `DuplicationCheckError`）の扱いは、業務側で決める。

### 前提条件

- 以下のAWSサービスから起動されたLambda関数から呼び出されること。
  - Amazon SQS
  - EventBridge
- 重複チェックテーブル（duplication_check）が、システム基盤によりAurora PostgreSQLに作成されていること（テーブル定義は「[利用するDBテーブル](#利用するdbテーブル)」を参照）。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 重複実行制御の生成 | NewIdempotencyManager(DuplicationCheckRepository, date.Date, logging.Logger, apconfig.Config) IdempotencyManager | 重複実行制御を生成する。詳細は「[NewIdempotencyManager](#newidempotencymanager)」を参照。 |
| 重複チェック | IdempotencyManager.ProcessIdempotency(IdempotencyFunc, ...string) (any, error) | ビジネスロジックの関数とID情報を受け取り、重複チェックを行う。詳細は「[IdempotencyManager.ProcessIdempotency](#idempotencymanagerprocessidempotency)」を参照。 |
| 重複エラー | DuplicationCheckError | 重複を表すエラー。詳細は「[DuplicationCheckError](#duplicationcheckerror)」を参照。 |

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

※重複チェックテーブルへのアクセスは、DBアクセス制御（RDB）機能（【[FW_G_BACKEND_13 DBアクセス制御（RDB）](./FW_G_BACKEND_13_DBアクセス制御（RDB）_ソフトウェアフレームワーク機能設計書.md)】）を利用し、書き込み用エンドポイント（GetDB）に接続する。

### コンポーネント構成

#### コンポーネント図

コンポーネントの相関図を以下に示す。

```mermaid
flowchart TB
    subgraph BL["業務ロジック"]
        direction TB
        Biz["ビジネスロジック"]:::struct
    end
    subgraph FW["ソフトウェアフレームワーク機能"]
        direction TB
        subgraph IDEM["idempotency"]
            direction TB
            IdemMgr["IdempotencyManager"]:::iface
            Impl["idempotencyManagerImpl"]:::struct
            Repo["DuplicationCheckRepository"]:::struct
        end
    end
    subgraph OTHERS["本機能以外のソフトウェアフレームワーク機能群"]
        direction TB
        AppCfg["apconfig"]:::struct
        CC["commoncontext"]:::struct
        DateSt["date"]:::struct
        LogIf["Logger"]:::iface
        AppCfg ~~~ CC
        CC ~~~ DateSt
        DateSt ~~~ LogIf
    end
    subgraph OSS["OSS"]
        direction TB
        CRErr["github.com/cockroachdb/errors"]:::struct
    end
    subgraph LEG["凡例"]
        direction TB
        LIface["インタフェース"]:::iface
        LStruct["構造体"]:::struct
    end
    OTHERS ~~~ FW
    Biz --- IdemMgr
    IdemMgr --- Impl
    Impl --- Repo
    Impl --- OTHERS
    Impl --- CRErr
    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style IDEM fill:#cce5ff,stroke:#000000
    style FW fill:#ffffff,stroke:#000000
    style OTHERS fill:#ffffff,stroke:#000000
    style BL fill:#ffffff,stroke:#000000
    style OSS fill:#ffffff,stroke:#000000
    style LEG fill:#ffffff,stroke:#000000
```

idempotency（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | IdempotencyManager | 重複実行制御のインタフェース。 |
| 3 | idempotencyManagerImpl | 重複実行制御の構造体。重複チェックテーブルの登録、更新、削除を行う。 |
| 4 | DuplicationCheckRepository | 重複チェックテーブル（duplication_check）へのアクセスを行う。 |
| 5 | apconfig | 有効期限（Y00_IDEMPOTENCY_EXPIRES_AFTER_SECONDS）を取得する。 |
| 6 | commoncontext | Lambda関数の残り処理時間（コンテキストのデッドライン）を取得する。 |
| 7 | date | 現在時刻を取得する。 |
| 8 | Logger | ロギングのインタフェース。 |
| 9 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### 実現方式

#### 重複実行が発生する要因

本機能は、以下の要因により同一のイベントでLambdaが複数回起動された場合に、重複実行を制御する。

- SQSの標準キューは配信がat-least-once（少なくとも1回）であるため、メッセージが重複配信される可能性がある。
- EventBridge Schedulerは、ターゲットの呼び出しが失敗またはタイムアウトした場合にリトライするため、同一の実行IDのイベントが再配信される可能性がある（【[FW_G_BACKEND_03 バッチAP実行制御（Amazon EventBridge Scheduler）](./FW_G_BACKEND_03_バッチAP実行制御（Amazon%20EventBridge%20Scheduler）_ソフトウェアフレームワーク機能設計書.md)】を参照）。
- 処理時間が可視性タイムアウトを超えた場合、メッセージが再配信される可能性がある。

本機能が制御するのは、有効期限内に完了または処理中となったキーの重複のみである。有効期限を過ぎた後の再実行は、業務側で冪等に設計すること。

##### 残留リスク（業務コミット後の異常終了）

- ビジネスロジックがコミットした後、`COMPLETE`への更新の前に異常終了した場合、重複チェック用データは `INPROGRESS` のまま残る。
- 再配信（同じキー）が有効期限内に届いた場合は、重複として扱われ、ビジネスロジックは再実行されない。有効期限を過ぎてから届いた場合は、ビジネスロジックが再実行される。  
この再実行は本機能の有無にかかわらず起こり得るため、二重実行を完全には防げない。  
そのため、ビジネスロジックは冪等に作ること（再実行されても結果が変わらないこと）。

#### 重複チェックの流れについて

ProcessIdempotencyは、ビジネスロジックの関数を引数として受け取り、その実行前に重複チェックを行う。  
全体の流れを以下に示す。

```mermaid
flowchart TB
    subgraph LEG["凡例"]
        direction TB
        LegProc["処理"]:::proc
        LegCond{"条件分岐"}:::cond
        LegProc -->|処理の流れ| LegCond
    end
    subgraph MAIN[" "]
        direction TB
        Reg["重複チェック用データを登録"]:::proc
        Check{"登録が重複したか"}:::cond
        Status{"ステータス"}:::cond
        Done["ビジネスロジックをスキップ（完了）"]:::proc
        Busy["重複エラーを返す（処理中）"]:::proc
        Biz["ビジネスロジックを実行"]:::proc
        Del["重複チェック用データを削除し、エラーを返す"]:::proc
        Update["重複チェック用データの状態更新（完了）"]:::proc
        Reg --> Check
        Check -->|No| Biz
        Check -->|Yes| Status
        Status -->|完了| Done
        Status -->|処理中| Busy
        Biz -->|エラー| Del
        Biz -->|正常| Update
    end
    classDef proc fill:#ffffff,stroke:#000000
    classDef cond fill:#ffffff,stroke:#000000
    style MAIN fill:#ffffff,stroke:#000000
    style LEG fill:#ffffff,stroke:#000000
```

#### 重複チェックについて

重複チェックテーブルへの登録方式を以下に示す。

- 「[重複チェックテーブルへの登録条件](#重複チェックテーブルへの登録条件)」のいずれかを満たす場合に、重複チェックテーブルに登録する。  
  登録は、INSERT文（INSERT ... ON CONFLICT (id) DO UPDATE ... WHERE 登録条件）で行う。既存レコードが登録条件を満たさず更新されなかった（RETURNINGで行が返らなかった）場合は、重複とみなし、重複エラーとする。

期限が過ぎたレコードが存在しても登録できるように、INSERTとUPDATEを1文にまとめる（UPSERT）。登録SQLのイメージを以下に示す。

```sql
INSERT INTO duplication_check (id, expiration, inprogress_expiration, status)
VALUES (:id, :expiration, :inprogress_expiration, 'INPROGRESS')
ON CONFLICT (id) DO UPDATE
SET expiration = EXCLUDED.expiration,
    inprogress_expiration = EXCLUDED.inprogress_expiration,
    status = EXCLUDED.status
WHERE duplication_check.expiration < :now
   OR (duplication_check.status = 'INPROGRESS' AND duplication_check.inprogress_expiration < :now_ms)
RETURNING id;
```

行が返らなかった場合は、重複とみなし、SELECTで既存レコードのステータス（COMPLETE、INPROGRESS）を取得して「[重複時の扱い](#重複時の扱い)」に従う。

SELECTに失敗した場合（接続が切れた、タイムアウトしたなど）は、システムエラー（SystemError、E_FRAW_0009）を呼出元に返し、ビジネスロジックは実行しない。

##### 重複チェックテーブルへの登録条件

| No | 説明 | 条件式（概要） |
| --- | --- | --- |
| 1 | 重複チェックテーブルにキーとなるID情報※1のレコードが存在しない | id のレコードが存在しない（INSERTされる） |
| 2 | レコードは存在するが、有効期限が切れている※2 | expiration < 現在時刻（エポック秒） |
| 3 | レコードのステータスが処理中（INPROGRESS）で、かつ処理中有効期限が切れている※3 | status = INPROGRESS かつ inprogress_expiration < 現在時刻（エポックミリ秒） |

※1：キー情報のルールを以下に示す。  
キーは、ProcessIdempotencyに渡したID情報を「_」で連結した文字列である。先頭の要素は起動元の種別であり、起動元の種別により、完了時の扱いが異なる（「[重複時の扱い](#重複時の扱い)」を参照）。

| No | 起動元のAWSサービス名 | キー情報のルール | 例 |
| --- | --- | --- | --- |
| 1 | SQS | SQS_キュー名_メッセージID | SQS_MyQueue_12345678-1234-1234-1234-123456789012 |
| 2 | EventBridge（Scheduler） | EB_実行ID（EventBridge Schedulerの実行ID） | EB_12345678-1234-1234-1234-123456789012 |

キーの先頭には、AWSサービス名（SQS、EBなど）を含める。重複チェックテーブルは複数のAWSサービスで共有されるため、サービス名で区別する。

※2：「expiration」属性（エポック秒） < 現在時刻  
※3：「inprogress_expiration」属性（エポックミリ秒） < 現在時刻

#### 重複チェックデータの登録について

本機能での重複チェックデータの登録について以下に示す。

##### 重複チェックテーブルへの登録契機

- 重複チェックテーブルへの登録は、ビジネスロジックの実行前に行う。  
  詳細は「[重複チェックの流れについて](#重複チェックの流れについて)」を参照すること。

##### 重複チェックテーブルへの登録内容

| No | 項目名（物理名） | 登録内容 |
| --- | --- | --- |
| 1 | id | キー情報（ID情報を「_」で連結した文字列） |
| 2 | expiration | 有効期限（エポック秒）。<br>※現在時刻にプロパティ（Y00_IDEMPOTENCY_EXPIRES_AFTER_SECONDS）の値を加算した値を登録する。 |
| 3 | inprogress_expiration | 処理中有効期限（エポックミリ秒）。<br>※現在時刻にLambda関数の残り処理時間を加算した値を登録する。残り処理時間が取得できない（デッドラインがない）、または0未満の場合は、WARNレベルのログ（W_FRAW_0022）を出力し、残り処理時間を加算せず、現在時刻を処理中有効期限として登録する。 |
| 4 | status | INPROGRESS |

##### 重複時の扱い

重複時の扱いを以下に示す。

| No | 条件 | 扱い |
| --- | --- | --- |
| 1 | 重複している、かつステータスが COMPLETE（完了） | INFOレベルのログ（I_FRAW_0017）を出力し、ビジネスロジックは実行しない。エラーは返さない（nilを返す）。 |
| 2 | 重複している、かつステータスが INPROGRESS（処理中） | INFOレベルのログ（I_FRAW_0018）を出力し、重複エラー（OtherError、DuplicationCheckError、W_FRAW_0021）を返す。起動元によらず、フレームワークはエラーを返す。<br>EventBridgeのハンドラ（SimpleLambdaHandler）は、このエラーを正常終了（`duplication_check` フラグ）に変換する（【[FW_G_BACKEND_03 バッチAP実行制御（Amazon EventBridge Scheduler）](./FW_G_BACKEND_03_バッチAP実行制御（Amazon%20EventBridge%20Scheduler）_ソフトウェアフレームワーク機能設計書.md)】を参照）。それ以外のハンドラでは、エラーのまま返す。 |

※重複エラーは再処理を目的とするため、業務エラーではなく警告エラーとして扱う（型はOtherError（その他エラー））。
※実行IDが異なるイベント（成功後の手動再実行など）は、別のキーとなるため、重複とはみなさず、ビジネスロジックを実行する。

登録処理に失敗した場合は、システムエラー（SystemError、E_FRAW_0006）を呼出元に返す。

##### 重複チェックテーブルへのアクセスのトランザクション

- 重複チェックテーブルの登録、更新、削除は、業務のトランザクション（【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】）の外で、即時にコミットする。ProcessIdempotencyは、トランザクション（ExecuteTransaction）の外側で呼び出す（「[利用例](#利用例)」を参照）。
- 処理中の状態を他の起動から見えるようにするため、登録はビジネスロジックの開始前にコミットする。
- 同時に同じキーが登録された場合は、主キーの一意制約により、1件だけが登録に成功する。

#### 重複チェックデータの更新について

本機能での重複チェックデータの更新について以下に示す。

##### 重複チェックテーブルへの更新契機

- 重複チェックテーブルへの更新は、ビジネスロジックの実行後に行う。  
  詳細は「[重複チェックの流れについて](#重複チェックの流れについて)」を参照すること。

##### 重複チェックテーブルへの更新内容

| No | 項目名（物理名） | 更新内容 |
| --- | --- | --- |
| 1 | id | - |
| 2 | expiration | 有効期限（エポック秒）。<br>※現在時刻にプロパティ（Y00_IDEMPOTENCY_EXPIRES_AFTER_SECONDS）の値を加算した値に更新する。 |
| 3 | inprogress_expiration | - |
| 4 | status | COMPLETE |

##### 重複チェックテーブル更新失敗時の例外処理

- 更新（UPDATE文）に失敗した場合は、重複チェックテーブルのレコードを削除（DELETE文）し、システムエラー（SystemError、E_FRAW_0007）を呼出元に返す。
- 削除に失敗した場合は、削除時のエラーをログに出力し、削除時のシステムエラー（SystemError、E_FRAW_0008）を呼出元に返す。

##### ビジネスロジックのエラー時の扱い

- ビジネスロジックがエラーを返した場合は、重複チェックテーブルのレコードを削除（DELETE文）し、ビジネスロジックのエラーを呼出元に返す。レコードを削除することで、同じメッセージの再送を可能にする。
- 削除に失敗した場合は、ビジネスロジックのエラーをログに出力し、削除時のシステムエラー（SystemError、E_FRAW_0008）を呼出元に返す。

#### エラーとログ

本機能が出力するログとエラーを以下に示す。エラーの扱いは【[FW_G_BACKEND_06 集約例外ハンドリング](./FW_G_BACKEND_06_集約例外ハンドリング_ソフトウェアフレームワーク機能設計書.md)】に従う。

| ID | レベル | 内容 | 発生箇所 |
| --- | --- | --- | --- |
| I_FRAW_0017 | INFO | 重複チェックテーブルのステータスが完了のため、後続処理をスキップする。 | 重複（完了） |
| I_FRAW_0018 | INFO | 重複チェックテーブルのステータスが処理中のため、再送できるようにエラーを返す。 | 重複（処理中） |
| W_FRAW_0021 | WARN | 重複したイベントである（OtherError）。 | 重複時に返却するエラー |
| W_FRAW_0022 | WARN | Lambda関数の残り処理時間が取得できない、または0未満である。 | 処理中有効期限の登録 |
| E_FRAW_0006 | ERROR | 重複チェックテーブルへの登録処理に失敗した（SystemError）。 | 登録 |
| E_FRAW_0007 | ERROR | 重複チェックテーブルへの更新処理に失敗した（SystemError）。 | 更新 |
| E_FRAW_0008 | ERROR | 重複チェックテーブルへの削除処理に失敗した（SystemError）。 | 削除 |
| E_FRAW_0009 | ERROR | 重複チェックテーブルへの取得処理に失敗した（SystemError）。 | 取得 |

## 機能詳細

### API仕様

重複実行制御のAPI仕様を以下に示す。

#### NewIdempotencyManager

重複実行制御を生成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| 重複チェックテーブルのリポジトリ | DuplicationCheckRepository | 要 | 重複チェックテーブルへのアクセスに使用する。 |
| 現在時刻を取得するオブジェクト | date.Date | 要 | 有効期限の計算に使用する。 |
| ロガー | logging.Logger | 要 | ログの出力に使用する。 |
| 設定値 | apconfig.Config | 要 | 有効期限（Y00_IDEMPOTENCY_EXPIRES_AFTER_SECONDS）の取得に使用する。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 重複実行制御のインタフェース | IdempotencyManager | 重複チェックを行うインタフェース。 |

##### 処理ロジック

1. 引数を保持したidempotencyManagerImplを生成し、IdempotencyManagerとして返す。

##### 例外

なし。

#### IdempotencyManager.ProcessIdempotency

ビジネスロジックの関数とID情報を受け取り、重複チェックを行う。

##### 事前条件

- トランザクション（ExecuteTransaction）の外側で呼び出すこと（「[重複チェックテーブルへのアクセスのトランザクション](#重複チェックテーブルへのアクセスのトランザクション)」を参照）。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ビジネスロジック | IdempotencyFunc | 要 | 重複でない場合に実行する関数。 |
| ID情報 | ...string | 要 | 重複チェックを判定するために利用する。先頭の要素は起動元の種別（「[重複チェックテーブルへの登録条件](#重複チェックテーブルへの登録条件)」の※1を参照）。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 任意型変数 | any | ビジネスロジックの関数の戻り値。ビジネスロジックを実行しなかった場合は、nil。 |
| エラー情報 | error | 重複時、登録失敗時、ビジネスロジックのエラー時に返す（「[重複時の扱い](#重複時の扱い)」を参照）。 |

##### 処理ロジック

1. ID情報を「_」で連結してキーを作り、重複チェックテーブルに登録する（「[重複チェックについて](#重複チェックについて)」を参照）。
2. 登録できなかった場合は、既存レコードのステータスを取得し、「[重複時の扱い](#重複時の扱い)」に従う。
3. 登録できた場合は、ビジネスロジックを実行する。
4. ビジネスロジックが正常終了した場合は、レコードのステータスをCOMPLETEに更新し、ビジネスロジックの戻り値を返す。
5. ビジネスロジックがエラーを返した場合は、レコードを削除し、ビジネスロジックのエラーを返す（「[ビジネスロジックのエラー時の扱い](#ビジネスロジックのエラー時の扱い)」を参照）。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | 重複していて、ステータスがINPROGRESS（処理中） | 重複エラー（OtherError、DuplicationCheckError、W_FRAW_0021） |
| 2 | 重複チェックテーブルへの登録に失敗した | システムエラー（SystemError、E_FRAW_0006） |
| 3 | 既存レコードの取得に失敗した | システムエラー（SystemError、E_FRAW_0009） |
| 4 | ステータスの更新に失敗した | システムエラー（SystemError、E_FRAW_0007） |
| 5 | レコードの削除に失敗した | システムエラー（SystemError、E_FRAW_0008） |
| 6 | ビジネスロジックがエラーを返した | ビジネスロジックのエラー |

#### DuplicationCheckError

重複を表すエラー。

##### 事前条件

なし。

##### 入力情報

なし。

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 重複エラー | error | 重複時のエラーの原因となる。判定は、errors.Isで行う。 |

##### 処理ロジック

なし。

##### 例外

なし。

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| Y00_IDEMPOTENCY_EXPIRES_AFTER_SECONDS（冪等性有効期限（秒）） | 不要 | 重複起動をチェックする有効期限（秒）。 | 3600 | 取得元：AppConfig |

※Y00_IDEMPOTENCY_EXPIRES_AFTER_SECONDSは、キューの可視性タイムアウトより長くすること。既定値3600秒は、可視性タイムアウトがこれより短い場合に限り十分である。

## 利用例

本機能の利用例を以下に示す。

### EventBridgeの場合

コントローラ（Controller）

```golang
package controller

// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/idempotency"
)

// コントローラ構造体の定義
type sampleControllerImpl struct {
    log                logging.Logger
    transactionManager transaction.TransactionManager
    idempotencyManager idempotency.IdempotencyManager
    service            service.SampleService
}

// (2) コントローラの処理
func (c *sampleControllerImpl) Execute(ctx context.Context, event input.SchedulerEvent) (any, error) {
    // (3) 重複チェックを行う（トランザクションの外で行う）。ID情報は、AWSサービス名（EB）と実行IDで構成する
    _, err := c.idempotencyManager.ProcessIdempotency(func() (any, error) {
        // (4) トランザクションを開始し、ビジネスロジックを実行する
        return c.transactionManager.ExecuteTransaction(func(ctx context.Context, tx *sql.Tx) (any, error) {
            return c.service.Execute(ctx, tx, event.Time.String())
        })
    }, "EB", event.ExecutionID)

    // 重複エラーは、EventBridgeのハンドラ（SimpleLambdaHandler）が正常終了に変換する（FW_G_BACKEND_03）
    return nil, err
}
```

- （1） インポートするパッケージ。
- （2） コントローラの処理。
- （3） 重複チェックを行う。ID情報の先頭には、AWSサービス名（EB）を指定する。重複チェックは、トランザクションの外で行う。
- （4） トランザクションを開始し、ビジネスロジックを実行する。コミットとロールバックは、TransactionManagerが行う。

ビジネスロジック（トランザクション内で実行される）

```golang
// (5) ビジネスロジック
func (s *sampleServiceImpl) Execute(ctx context.Context, tx *sql.Tx, time string) (any, error) {
    // DBへの登録は、トランザクションの *sql.Tx をRepositoryに渡して行う
    if err := s.repository.CreateUser(ctx, tx, time); err != nil {
        // ビジネスロジックのエラーとして返す（ExecuteTransactionがロールバックする）
        return nil, err
    }
    return nil, nil
}
```

- （5） ビジネスロジック。ExecuteTransactionから呼び出される。

### SQSの場合

コントローラ（Controller）

```golang
// (1) 重複チェックを行う（トランザクションの外で行う）。ID情報は、AWSサービス名（SQS）、キュー名、メッセージIDで構成する
_, err := c.idempotencyManager.ProcessIdempotency(func() (any, error) {
    // (2) トランザクションを開始し、ビジネスロジックを実行する
    return c.transactionManager.ExecuteTransaction(func(ctx context.Context, tx *sql.Tx) (any, error) {
        return c.service.Execute(ctx, tx, message)
    })
}, "SQS", queueName, message.MessageId)
```

- （1） 重複チェックを行う。キーは「SQS_キュー名_メッセージID」となる。
- （2） トランザクションを開始し、ビジネスロジックを実行する。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

- 重複チェックテーブル（duplication_check）は、システム基盤で作成すること。
- EventBridge SchedulerのIaC（CloudFormationまたはCDK）で、Target/Inputに実行ID（`<aws.scheduler.execution-id>`）を渡すこと。実行IDは、重複実行制御のキーとして利用するため、必ず指定すること。

### 利用するDBテーブル

| No | テーブル名（論理） | テーブル名（物理） | 概要 | 主な項目 |
| --- | --- | --- | --- | --- |
| 1 | 重複チェックテーブル | duplication_check | 重複実行を判定するためのテーブル。 | id（主キー）、expiration、inprogress_expiration、status |

テーブル定義は以下のとおり。

```sql
CREATE TABLE duplication_check (
    id                    VARCHAR(256) PRIMARY KEY,
    expiration            BIGINT       NOT NULL,
    inprogress_expiration BIGINT,
    status                VARCHAR(16)  NOT NULL
);
```

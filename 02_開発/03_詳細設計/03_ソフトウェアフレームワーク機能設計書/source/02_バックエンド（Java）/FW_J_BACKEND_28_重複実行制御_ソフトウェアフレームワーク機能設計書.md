# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_28：重複実行制御）

## 機能概要

### 概要

同一のジョブの実行依頼が同時に複数発生した場合に、ジョブが二重に起動されることを防止する機能を提供する。

ジョブの実行はSpring Batchを利用して実現する（「FW_J_BACKEND_03 バッチAP実行制御（EventBridge）」を参照）。ただし、Spring Batchの標準機能のみでは、同時に発生した同一ジョブの実行依頼を完全には排他できない。そのため、本機能ではSpring Batchの仕組みに依存しない独自の重複実行制御用ロックテーブルを用いた排他制御を提供する。

対象は、ディレード処理方式（「FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）」）およびバッチ処理方式（「FW_J_BACKEND_03 バッチAP実行制御（EventBridge）」）によるジョブの起動である。

### API一覧

本機能のAPIは、フレームワーク内部（AsyncMessageListener、StandardApplicationRunner、DefaultJobExecutionListener）から利用する。業務APが直接呼び出すことはない。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 重複実行チェック | DuplicateExecutionChecker | ジョブの重複実行を防止するためのロックキーの登録（acquireExecutionLock）と削除（releaseExecutionLock）を行う。 |
| 重複実行チェックサービス | DuplicateExecutionCheckService | ロックキーの登録と削除を行うサービスのインタフェース。 |
| 重複実行チェックサービス（デフォルト実装） | DefaultDuplicateExecutionCheckService | DuplicateExecutionCheckServiceの実装クラス。JobDuplicateControlRepositoryを利用してロックテーブルを操作する。 |
| 重複実行制御用ロックテーブル操作 | JobDuplicateControlRepository | 重複実行制御用ロックテーブルの操作を提供するインタフェース。 |
| 重複実行例外 | DuplicateExecutionPreventedException | ジョブの重複実行を検知したことを示す例外クラス。 |

本機能が利用する外部APIは以下とおりである。

- Spring Frameworkのトランザクション管理（伝播属性REQUIRES_NEW）: ロックキーの登録を、呼び出し元のトランザクションとは独立したトランザクションで実行する。参照先: [Spring Frameworkのドキュメント（トランザクションの伝播属性）](https://docs.spring.io/spring-framework/reference/data-access/transaction/declarative/tx-propagation.html)
- Spring Batch JobRepository: ジョブ実行管理テーブルの操作に使用する。参照先: [JobRepository](https://docs.spring.io/spring-batch/docs/current/api/org/springframework/batch/core/repository/JobRepository.html)

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot: spring-boot-starter-batch-jdbc | Spring Batchのジョブ実行情報（ジョブ管理テーブル群）を利用する。 |
| FW_J_BACKEND_03 バッチAP実行制御（EventBridge） | JobOperatorによるジョブ起動、およびDefaultJobExecutionListenerによるジョブ開始前のロックキー削除に利用する。 |
| FW_J_BACKEND_13 DBアクセス制御（RDB） | 重複実行制御用ロックテーブルへのアクセスに利用する。 |
| Spring Framework（トランザクション管理） | ロックキーの登録を、呼び出し元のトランザクションとは独立したトランザクション（REQUIRES_NEW）で実行するために利用する。 |

### コンポーネント構成

本機能を構成するコンポーネントの構成図と一覧を以下に示す。

- コンポーネント図

```mermaid
flowchart LR
    classDef lib fill:#d9d9d9,stroke:#000000
    classDef impl fill:#ffc000,stroke:#000000
    classDef biz fill:#a9d18e,stroke:#000000

    subgraph MAIN[" "]
        Runner["AsyncMessageListener<br>/StandardApplicationRunner"]:::impl
        TaskExecJobOp["TaskExecutorJobOperator"]:::lib
        BeanJobOp["jobOperator"]:::impl
        Checker["DuplicateExecutionChecker"]:::impl
        CheckService["DuplicateExecutionCheckService<br>（インタフェース）"]:::impl
        DefaultCheckService["DefaultDuplicateExecutionCheckService"]:::impl
        Repo["JobDuplicateControlRepository"]:::impl
        LockTable[("重複実行制御用ロックテーブル<br>（t_job_duplicate_control）")]:::impl
        JobExecListener["JobExecutionListener"]:::lib
        DefaultListener["DefaultJobExecutionListener"]:::impl
        Exc["DuplicateExecutionPreventedException"]:::impl

        Runner --> TaskExecJobOp
        Runner --> Checker
        Runner -->|捕捉| Exc
        TaskExecJobOp --> BeanJobOp
        Checker --> CheckService
        Checker -.->|変換してスロー| Exc
        DefaultCheckService -.->|実装| CheckService
        DefaultCheckService --> Repo
        Repo --> LockTable
        DefaultListener --> Checker
        DefaultListener --> JobExecListener
    end

    subgraph LEGEND["凡例"]
        direction TB
        L1["ソフトウェアフレームワーク（ライブラリ利用）"]:::lib
        L2["ソフトウェアフレームワーク（実装）"]:::impl
        L1 ~~~ L2
    end

    MAIN ~~~ LEGEND
    classDef invisible fill:transparent,stroke:transparent,color:transparent;
    class MAIN invisible
```

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| - | 重複実行制御用ロックテーブル | TaskExecutorJobOperatorによるジョブの重複実行防止用テーブル<br>ロックキー（ジョブ名とジョブパラメータのハッシュ値を結合した文字列）をもつことで、同時に実行依頼されたジョブの排他を実現する。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.async.listener | AsyncMessageListener | ディレード処理方式の実行クラス<br>（FW_J_BACKEND_02 ディレード処理AP実行制御（SQS））。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.standardbatch | StandardApplicationRunner | バッチ処理方式・フロー処理方式の共通のジョブ実行クラス<br>（FW_J_BACKEND_03 バッチAP実行制御（EventBridge）。フロー処理方式では、FW_J_BACKEND_04のFlowApplicationRunnerがこれを継承する。）。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.core.service | DuplicateExecutionCheckService | ロックキーの登録と削除を行うサービスのインタフェース。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.core.service | DefaultDuplicateExecutionCheckService | DuplicateExecutionCheckServiceインターフェイスの実装クラス。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.core.service.support | DuplicateExecutionChecker | ジョブの重複実行を防止するためのロックキーの登録と削除を行うクラス。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.core.repository | JobDuplicateControlRepository | 重複実行制御用ロックテーブルの操作を提供するインタフェース。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.exception | DuplicateExecutionPreventedException | ジョブの重複実行を検知したことを示す例外クラス。 |

### 実現方式

#### 重複実行が発生しうる要因

Spring Batchの標準実装は、ジョブIDとジョブパラメータが同じ場合は同一のJobInstanceとみなしており、ジョブの重複実行を回避するため、[JobInstanceテーブル](https://docs.spring.io/spring-batch/reference/Spring)を使用している。JobInstanceテーブルにはジョブIDとジョブパラメータの組み合わせに対する一意性制約があり、同一ジョブインスタンスのレコードが複数登録されないため、ジョブの重複実行を防止できる。

ジョブの実行ではJobOperatorのstartメソッドを使用し、また再実行ではJobOperatorのrestartメソッドを使用するが、再実行時でも前回のジョブ実行結果（JobExecutionレコード）がない場合は初回実行として扱われる。
いずれの場合も、ジョブ実行管理テーブルは[JobRepository](https://docs.spring.io/spring-batch/docs/current/api/org/springframework/batch/core/repository/JobRepository.html)の各メソッドで操作され、トランザクション境界はメソッド単位となる。このため、ステータス確認とレコードの登録・更新が別トランザクションになり、同時実行時にチェックをすり抜けるおそれがある。例えば、FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）で可視性タイムアウト後にメッセージが重複配信された場合が該当する。

Spring Boot 4.x（Spring Batch 6.1系）では、JobOperatorFactoryBeanで生成されるJobOperatorの公開メソッドはトランザクションプロキシで実行される。ジョブ起動時のJobInstanceとJobExecutionの作成は、JobRepositoryの[createJobExecutionメソッド](https://docs.spring.io/spring-batch/reference/api/org/springframework/batch/core/repository/JobRepository.html)（6.1で追加された`createJobExecution(String, JobParameters)`）で行われ、JobRepositoryのcreate系メソッドの分離レベルは既定でSERIALIZABLEである。本システムはREAD_COMMITTEDを採用しているため、既に実行済のジョブかどうかの確認（JobInstanceの存在確認）と作成の間に同一ジョブが同時に起動されると、双方が存在しないと判断して同一のJobInstanceを作成しようとする。ジョブの重複実行は防止されるが、一方が一意性制約エラー等の予期せぬ例外によりシステムエラーとなるおそれがあり、この挙動はDB製品のロック方式にも依存する。また、Spring Batch 6.x系はアーキテクチャ変更に伴い内部実装（トランザクション境界を含む）の改善が続いており、今後も挙動が変わるリスクがある。

これらの問題への対策のため、本機能ではSpring Batchの仕組みに依存しない、独自の重複実行制御処理を実装する。

#### ジョブ実行時の重複実行防止の実現方式

Spring Batchの実装上、元の機能を拡張しての実現が困難であるため、DBのロックテーブルを利用した重複実行制御を行う。

重複実行が発生しうるタイミングは、ディレード処理方式（AsyncMessageListener。「FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）」）からJobOperator#start／restartが呼ばれた後、ジョブ実行テーブルをSELECTして同テーブルのステータスをUPDATEするまでの間に、同一のジョブの実行依頼が発生した場合である。

そのため、JobOperator#start／restartを呼び出す前に、重複実行制御用ロックテーブルにロックキー（ジョブ名にジョブパラメータのハッシュ値を連結した文字列）をユニーク値として登録する。登録操作呼出は、トランザクション伝播をREQUIRES_NEWとして新しいトランザクションとする。

これにより、呼び出し元でトランザクションが開始されていたとしても、呼び出し元のコミットとは関係なく、異なるトランザクションとして即時コミットされるので、当該テーブルの主キー制約違反を確認することができるようになる。同時に発生した2件目以降の同一ジョブの実行依頼は、主キー制約違反によりDuplicateKeyExceptionが発生してジョブ実行されない。DuplicateExecutionCheckerはDuplicateKeyExceptionをDuplicateExecutionPreventedExceptionに変換してスローし、呼び出し元（AsyncMessageListener、StandardApplicationRunner）でキャッチして処理する。StandardApplicationRunnerでは警告ログを出力して正常終了とし、AsyncMessageListenerでは警告ログを出力してSQSから重複メッセージを削除（ACK）することで、安全に処理することができる。

なお、ロックテーブルのレコードは、Spring Batchによりジョブ管理テーブルが作成されジョブ呼出しが成功されれば削除して問題ないため、DefaultJobExecutionListener#beforeJobメソッドの実行時、ジョブ開始前に都度レコードを削除する。もし、beforeJobに到達せずエラーが発生した場合、ロックキーが残ってしまうことも考慮し、呼び出し元では、finally句でも削除するようにしておく。それでもレコードが残る場合も考慮し、バッチでの定期削除も行う。

```mermaid
sequenceDiagram
    participant AML as AsyncMessageListener<br>/StandardApplicationRunner
    participant DEC as DuplicateExecution<br>Checker
    participant CS as DuplicateExecution<br>CheckService
    participant LT@{ "type" : "database" } as 重複実行制御用<br>ロックテーブル
    participant JO as JobOperator
    participant JOB as Job
    participant DL as DefaultJob<br>ExecutionListener
    participant ST@{ "type" : "database" } as SpringBatch<br>ジョブ管理テーブル群

    AML->>DEC: acquireExecutionLock<br>（ジョブ名, ジョブパラメータ）
    DEC->>CS: insertLock<br>（ロックキー, ジョブ名）
    rect rgb(218, 227, 243)
    Note over AML,ST: トランザクション1（REQUIRES_NEW）
    CS->>LT: ロックキーをinsert
    end

    alt 登録成功
        CS-->>DEC: 完了
        DEC-->>AML: ロックキーを返却
        AML->>JO: start / restart
        rect rgb(242, 242, 242)
        Note over AML,ST: トランザクション2
        JO->>ST: ジョブ実行情報の作成・更新
        end
        JO->>JOB: 実行
        JOB->>DL: beforeJob
        DL->>DEC: releaseExecutionLock<br>（ロックキー）
        DEC->>CS: deleteLock<br>（ロックキー）
        rect rgb(218, 227, 243)
        Note over AML,ST: トランザクション3（REQUIRES_NEW）
        CS->>LT: ロックキーをdelete
        end
    else 主キー制約違反（DuplicateKeyException）
        CS-->>DEC: DuplicateKeyException
        DEC-->>AML: DuplicateExecution<br>PreventedException
    end
```

#### ジョブの重複実行防止のコンポーネント構成

それぞれのコンポーネントの役割は、前述の「コンポーネント構成」の一覧を参照すること。

## 機能詳細

### API仕様

#### DuplicateExecutionCheckerクラス

ジョブの重複実行を防止するためのクラス。ロックキーの登録（acquireExecutionLock）と削除（releaseExecutionLock）を行う。

AsyncMessageListener、StandardApplicationRunnerは、JobOperatorのstart／restartを呼び出す前にacquireExecutionLockを呼び出し、呼び出し後のfinally句でreleaseExecutionLockを呼び出す。DefaultJobExecutionListenerは、beforeJobでreleaseExecutionLockを呼び出す。

##### acquireExecutionLock(String jobName, JobParameters jobParameters)メソッド

###### 事前条件

- ジョブ名およびジョブパラメータが確定していること。
- JobOperatorのstart／restartを呼び出す前であること。
- DuplicateExecutionCheckServiceのインスタンスがDIされていること。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ジョブ名 | String | 要 | 実行対象のジョブ名（ジョブID）。 |
| ジョブパラメータ | JobParameters | 要 | ロックキーの生成に用いる。パラメータ名の昇順に各パラメータの文字列表現を「___」（半角アンダースコア3つ）で連結した文字列のハッシュ値を、ジョブ名に連結する。 |

###### 出力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ロックキー | String | - | 登録したロックキー（ジョブ名、「:」、ジョブパラメータのハッシュ値の順に連結した文字列）。releaseExecutionLockの引数に用いる。 |

###### 処理ロジック

1. LockKeyGeneratorのgenerateLockKeyメソッドを呼び出し、ロックキーを生成する。
2. 生成したロックキーをログ出力する。
3. DuplicateExecutionCheckServiceのinsertLockメソッドを呼び出し、重複実行制御用ロックテーブルへロックキーを登録する。トランザクション伝播はREQUIRES_NEWである（DefaultDuplicateExecutionCheckServiceのクラスに付与）。
4. insertLockでDuplicateKeyException（主キー制約違反）が発生した場合は、ロックキーをメッセージとしてDuplicateExecutionPreventedExceptionをスローする。
5. 登録に成功した場合は、ロックキーを戻り値として返す。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| DuplicateExecutionPreventedException | ロックキーの登録が主キー制約違反により失敗した場合（同一ロックキーのレコードが既に存在する場合。同一ジョブの実行依頼が既に存在することを示す）。 | 呼び出し元（AsyncMessageListener、StandardApplicationRunner）でキャッチし、警告ログ（W_FWJB01_8001）を出力する。StandardApplicationRunnerでは正常終了とする。AsyncMessageListenerではSQSメッセージを削除（ACK）して処理を終える。 |

##### releaseExecutionLock(String lockKey)メソッド

###### 事前条件

- なし。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| lockKey | String | 否 | 削除対象のロックキー。nullまたは空文字の場合は何もしない。 |

###### 出力情報

- なし。

###### 処理ロジック

1. DuplicateExecutionCheckServiceのdeleteLockメソッドを呼び出す（トランザクション伝播はREQUIRES_NEW）。
2. deleteLockでは、ロックキーがnullまたは空文字の場合は何もしない。ロックキーが重複実行制御用ロックテーブルに存在する場合のみ削除し、削除ログを出力する（I_FWJB01_0004）。

###### 例外

- 独自の例外は定義しない。データアクセス例外は呼び出し元へ伝播する。DefaultJobExecutionListener#beforeJobでは例外をキャッチし、警告ログ（W_FWJB01_8002）を出力する。

#### DuplicateExecutionCheckServiceインタフェース

ロックキーの登録と削除を行うサービスのインタフェース。DefaultDuplicateExecutionCheckServiceクラスがこれを実装する。

##### insertLock(String lockKey, String jobName)メソッド

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| lockKey | String | 要 | ロックキー。 |
| jobName | String | 要 | ジョブ名。 |

###### 出力情報

- なし。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| DuplicateKeyException | 同一のロックキーが既に登録されている場合（主キー制約違反）。 | Spring Frameworkのデータアクセス例外。本インタフェースでは捕捉せず、呼び出し元（DuplicateExecutionChecker）で捕捉しDuplicateExecutionPreventedExceptionに変換する。 |

##### deleteLock(String lockKey)メソッド

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| lockKey | String | 否 | 削除対象のロックキー。nullまたは空文字の場合は何もしない。 |

###### 出力情報

- なし。

###### 例外

- なし。（データアクセス例外は呼び出し元へ伝播する。）

#### DefaultDuplicateExecutionCheckServiceクラス

DuplicateExecutionCheckServiceインタフェースの実装クラス。JobDuplicateControlRepositoryを利用して重複実行制御用ロックテーブルを操作する。

##### insertLock(String lockKey, String jobName)メソッド

###### 事前条件

- JobDuplicateControlRepositoryのインスタンスがDIされていること。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| lockKey | String | 要 | ロックキー。 |
| jobName | String | 要 | ジョブ名。 |

###### 出力情報

- なし。

###### 処理ロジック

1. JobDuplicateControl.builderメソッドを呼び出し、ロックキーとジョブ名を設定した重複実行制御用ロックテーブルのエンティティを生成する。
2. JobDuplicateControlRepositoryのinsertLockメソッドを呼び出し、ロックキーを登録する。

トランザクション伝播はクラスに付与されたREQUIRES_NEWであり、呼び出し元のトランザクションとは独立して即時コミットされる。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| DuplicateKeyException | 同一のロックキーが既に登録されている場合（主キー制約違反）。 | 本メソッドでは捕捉せず、呼び出し元（DuplicateExecutionChecker）へ伝播する。 |

##### deleteLock(String lockKey)メソッド

###### 事前条件

- なし。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| lockKey | String | 否 | 削除対象のロックキー。nullまたは空文字の場合は何もしない。 |

###### 出力情報

- なし。

###### 処理ロジック

1. ロックキーがnullまたは空文字の場合は、何もせず終了する。
2. JobDuplicateControlRepositoryのfindByLockKeyメソッドを呼び出し、ロックキーの存在を確認する。
3. ロックキーが存在する場合のみ、JobDuplicateControlRepositoryのdeleteLockメソッドを呼び出してロックキーを削除し、削除ログを出力する（I_FWJB01_0004）。

トランザクション伝播はクラスに付与されたREQUIRES_NEWである。

###### 例外

- なし。（データアクセス例外は呼び出し元へ伝播する。）

#### JobDuplicateControlRepositoryインタフェース

重複実行制御用ロックテーブル（t_job_duplicate_control）の操作を提供する。

##### insertLock(JobDuplicateControl entity)メソッド

###### 事前条件

- 重複実行制御用ロックテーブルが作成されていること。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| entity | JobDuplicateControl | 要 | 登録するロックエンティティ。 |

###### 出力情報

- なし。

###### 処理ロジック

1. ロックキーを主キーとしてレコードを登録する。

###### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| DuplicateKeyException | 同一のロックキーが既に登録されている場合（主キー制約違反）。 | 捕捉せず、呼び出し元へ伝播する。 |

##### deleteLock(String lockKey)メソッド

###### 事前条件

- 重複実行制御用ロックテーブルが作成されていること。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| lockKey | String | 要 | 削除対象のロックキー。 |

###### 出力情報

- なし。

###### 処理ロジック

1. 削除対象のロックキーを持つレコードを削除する。

###### 例外

- なし。

##### findByLockKey(String lockKey)メソッド

###### 事前条件

- 重複実行制御用ロックテーブルが作成されていること。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| lockKey | String | 要 | 検索対象のロックキー。 |

###### 出力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| エンティティ | JobDuplicateControl | - | 検索結果のロックエンティティ。存在しない場合はnull。 |

###### 処理ロジック

1. 重複実行制御用ロックテーブルを検索対象のロックキーで検索し結果を返す。

###### 例外

- なし。

#### DuplicateExecutionPreventedExceptionクラス

ジョブの重複実行を検知したことを示す例外。RuntimeExceptionを継承する。メソッドは持たない（コンストラクタのみ）。

- DuplicateExecutionPreventedException()：引数なし。
- DuplicateExecutionPreventedException(String message)：メッセージを設定する。DuplicateExecutionCheckerは、メッセージとしてロックキーを設定する。

呼び出し元（AsyncMessageListener、StandardApplicationRunner）でキャッチし、警告ログ（W_FWJB01_8001）を出力する。StandardApplicationRunnerでは正常終了とする。ディレード処理方式（AsyncMessageListener）では、SQSからの重複メッセージを削除（ACK）して処理を終える。

### プロパティ／環境変数

なし。

## 利用例

### 利用例

業務APが本機能のAPIを直接呼び出すことはない。ジョブの起動時に、AsyncMessageListener、StandardApplicationRunnerが重複実行制御を自動で適用する。

業務APでは、ジョブのJobConfigでDefaultJobExecutionListenerを登録する（「FW_J_BACKEND_03 バッチAP実行制御（EventBridge）」の「JobConfigの作成」を参照）ことで、ジョブ開始前のロックキー削除が行われる。

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

本機能が利用するテーブルを以下に示す。ジョブ実行管理テーブル（Spring Batchのメタデータテーブル）は「FW_J_BACKEND_03 バッチAP実行制御（EventBridge）」の利用するDBテーブルを参照すること。

| テーブル名（論理） | テーブル名（物理） | 説明 |
| --- | --- | --- |
| 重複実行制御用ロックテーブル | t_job_duplicate_control | 重複実行かどうかを判別するためのテーブル。ロックキーの主キー制約により、同一ジョブの同時実行依頼を排他する。 |

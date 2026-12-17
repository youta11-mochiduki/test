# ソフトウェアフレームワーク機能設計書（FW_J_BATCH_01：バッチAP実行制御）

## 機能概要

### 概要

ディレードの非同期処理や純バッチにおけるジョブの起動、ジョブの実行状態の管理、後続ジョブの呼び出し機能を提供する。

本システムのバッチ処理方式を実現し、信頼性の高いバッチ処理を効率よく開発するため、以下の機能を提供する。

- ジョブの処理の流れを定型化して定義する機能の提供

  - ジョブ、ステップといった従来型のバッチの概念を定義しバッチの処理の一連の流れを定型化し実装可能とする。

- 様々なジョブ起動方法の提供

  - ディレード処理方式において、クラウドのキューサービス（SQS）を介した非同期処理実行依頼に対して、実行依頼メッセージを受信した際、「FW_J_BATCH_03非同期処理実行制御」との連携によるジョブ起動を可能とする。

  - 純バッチ処理方式における、スケジュールイベントや手動実行をトリガとしたジョブフロー（Step Functions）からのバッチ用のコンテナ（AWS Batch）起動での、Javaコマンド実行によるジョブ起動を可能とする。

- ジョブ実行状況の管理と再実行の仕組みの提供

  - ジョブの実行状況を永続化し、エラー時に以下の再実行を可能とする。

    - 「リラン」

      - 前回正常に処理できていたものも含めて、データ全体を再処理する方式。ジョブを異常終了するときに処理した内容をすべて取り消すか、あるいは異常終了した後に別のジョブを実行して処理を取り消す必要がある。

      - 本システムでは、原則、APの実装がシンプルとなる「リラン」を選択することとする。

    - 「リスタート」

      - 前回正常に処理できていたものをスキップし、未処理データの先頭から処理を再開する方式。ジョブを異常終了するときに処理の再開ポイントがわかるようになっている必要がある。

      - APの実装難易度が高くなるため、バッチ処理全体の許容処理時間内を超えてしまうと判断されるジョブにおいて、どうしても必要な場合のみ選択することとする。

- 複数ジョブで作られたジョブフローでの後続ジョブへの値の受け渡し機能の提供

  - ジョブの結果を後続ジョブの起動キーに含められるように値の受け渡しを可能とする。

### API一覧

ジョブの実行はバッチアプリケーションのフレームワークであるSpring Batchを利用して実現する。Spring Batchでは、Springが持つDIコンテナやAOP、トランザクション機能をベースとし、上記の機能を標準で提供している。Spring Batchについての概要については、[Spring Batchのドキュメント](https://docs.spring.io/spring-batch/reference/index.html)、Spring Bootのバージョンが古いデメリットはあるがアーキテクチャ理解に役立つ[TERASOLUNA Batchの開発者ガイド](https://terasoluna-batch.github.io/guideline/current/ja/)を参照すること。

- 本書では、TERASOLUNAの開発者ガイドを参考情報として紹介するが、TERASOLUNAの開発者ガイドはSpring Boot 3系をベースに執筆されており、本システムが参照するSpring Boot 4系とのバージョン差異がある。そのため、サンプル実装を参考にする際はバージョンの違いに注意すること。

APIの利用にあたっては、[Spring Batchのドキュメント](https://docs.spring.io/spring-batch/reference/domain.html)、[TERASOLUNAのSpring Batchのアーキテクチャの章](https://terasoluna-batch.github.io/guideline/current/ja/Ch02_SpringBatchArchitecture.html#Ch02_SpringBatchArch)を参照し、ジョブ（Job）、ステップ（Step）、タスクレット（Tasklet）、アイテムプロセッサ（ItemProcessor）、アイテムリーダ・ライタ（ItemReader/Writer）といったバッチの概念、および、Spring Batchの以下のトランザクション管理における処理モデルも理解する必要がある。

- タスクレットモデル

  - ジョブのビジネスロジックの処理内容を、タスクレットと呼ばれるコンポーネントに手続き的に自由に処理を記述し1トランザクションで処理する処理モデル。

    - Spring Batchが提供する、Job、Step、Taskletなどを定義し実装する。

  - Stepの開始に合わせて業務トランザクションが開始され、Step終了時に業務のトランザクションが終了する。

ジョブに対して作成したステップの個数によって、ロールバックの範囲や再実行方式が変わるため、組み合わせを以下の表に記載する。

| ジョブに対する<br>ステップの数 | ロールバックされる範囲 | 再実行方式 |
| --- | --- | --- |
| １つ | 業務トランザクション全体 | リラン |
| 複数 | 失敗したステップ<br>※処理が成功したステップはコミットされる | リスタート |

- チャンクモデル

  - ファイルやDBを１件ずつ入力/加工/出力する定型的な処理として記述し、一定件数（「チャンク」とよぶ）のデータごとにまとめて中間コミットする処理モデル。

    - Spring Batchが提供する、Job、Step、ItemProcessorなどを定義し実装する。

  - チャンクごとに業務のトランザクションを中間コミットし、ロールバックはチャンクの範囲内に限られるため、再実行時に「リスタート」できるが、実装が複雑なモデル。

本システムは「リラン」での再実行となる設計を推奨しており、原則、タスクレットモデルかつ１ジョブ１ステップでの設計・実装を想定している。そのため、**<u>タスクレットモデルでの複数ステップの作成や、チャンクモデルでの設計・実装を行う場合はAP基盤Gへ相談すること。</u>**

バッチ処理で実装すべき一連の処理は以下の流れで共通しているため、処理の流れはソフトウェアフレームワーク側で提供し、業務開発者は、Job、Stepによるジョブの定義と、Tasklet等で業務個別のロジックの実装のみに注力可能とする。

2.  キューからのメッセージ受信、ジョブフローでのジョブ実行指示といった、ジョブ実行のトリガに応じて、受け取った入力情報のジョブIDに該当するジョブ（Job）のコンポーネントを取得する。

3.  受け取った入力情報のジョブパラメータ（JobParameter）を元にジョブを実行する。

4.  入力チェック結果に問題がなければ、各業務APのビジネスロジックを実行する。（後述の処理モデルが、タスクレットモデルであればTasklet（チャンクモデルであればItemProcessor）、この時、バッチ特有の処理として、ファイルやDBといったデータの読み書き（ItemReader/Writer）をレコード単位で逐次実施しながら処理する。

5.  業務APのビジネスロジックとは別に、ソフトウェアフレームワーク側で、ジョブ実行状況を管理する目的でジョブのメタデータや実行結果をデータベースに保存する。

6.  何らかのエラーが発生した場合には共通のエラー処理を実施し、JobRepositoryの仕組みにて実行結果をデータベースに保存する。

なお、本機能の独自APIとして、Jobの実行前、実行後のイベントをハンドリングし業務ログを出力するリスナークラスを提供する。Spring Batchのジョブ定義の際にリスナを登録し利用する。また、純バッチにおけるStep Functionsのワークフローを介した後続ジョブへのデータ受け渡しのためのAPIを提供する。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| ジョブ実行前後のログ出力 | [DefaultJobExecutinListener](#defaultjobexecutionlistenerクラス) | ジョブ実行の前後に、ジョブの実行情報情報に関する業務ログを出力するために、Job定義の際、リスナとして登録する |
| 純バッチの後続ジョブへデータの受け渡し | StepFunctionsTaskSuccessSender.<span class="mark"></span>[send(String taskToken, String output)メソッド](#sendstring-tasktoken-string-outputメソッド) | 後続ジョブにデータを受け渡し、ジョブ終了をStepFunctionsに送信する。 |
| 純バッチの後続ジョブへの再送処理 | StepFunctionsTaskSuccessSender.[resend(String taskToken, String output)メソッド](#resendstring-tasktoken-string-outputメソッド) | 前回後続ジョブに送信したデータを、StepFunctionsに再送する。 |
| 純バッチの後続ジョブのスタブ機能 | [StubStepFunctionsTaskSuccessSenderクラス](#stubstepfunctionstasksuccesssenderクラス) | StepFunctionsTaskSuccessSenderのスタブ機能 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot: spring-boot-starter-batch-jdbc | Spring BootアプリケーションでSpring Batchを利用するためのスターターパッケージ。ジョブの実行状態を管理するメタテーブルを利用する。 |
| DBアクセス制御（RDB） | SWFWが提供するRDBへのアクセスを提供する機能。ジョブ実行状態のメタデータをRDBにて管理するために利用する。 |
| software.amazon.awssdk:sfn | Amazon Step Functionsと連携するためのライブラリ。<br>純バッチ実行制御にて、後続ジョブとの連携を実現するためにStep FunctionsのAPIを利用する。 |

### コンポーネント構成

本機能を構成するコンポーネントの構成図と一覧を以下に示す。

- コンポーネント図

![](images/FW_J_BATCH_01/image1.png)

*Mermaid版（元画像を手作業で再現した参考図。）:*

```mermaid
flowchart TB
    subgraph RED["純バッチ 特有機能"]
        StepFunctions["Step Functions"]:::lib
        SpringApp("（SpringApplication）"):::biz
        StdBatchConfig["StandardBatchConfig"]:::impl
        StdRunner["StandardApplicationRunner"]:::impl
        AppRunner["ApplicationRunner"]:::lib
        AppEventAware["ApplicationEventPublisherAware"]:::lib
        ExitCodeGen["JobExecutionExitCodeGenerator"]:::lib
        SfnSendResultService["SfnSendResultService"]:::impl
        SfnResult[("StepFunction送信結果")]:::impl
        SfnClient["SfnClient"]:::lib
        DefaultSender["DefaultStepFunctionsTaskSuccessSender"]:::impl
        StubSender["StubStepFunctionsTaskSuccessSender"]:::impl
        SenderIf["StepFunctionsTaskSuccessSender"]:::impl
    end

    subgraph BLUE["ジョブ実行 共有機能"]
        BatchJobConfig["BatchJobConfig"]:::impl
        ConverterConfig["ConverterConfig"]:::impl
        JobParamsConverter["JobParametersConverter"]:::lib
        YyskConverter["YyskJobParametersConverter"]:::impl
        JobOperator["JobOperator"]:::lib
        JobListener["DefaultJobExecutionListener"]:::impl
        JobConfig("（JobConfig）"):::biz
        Job("（Job）"):::lib
        Step("（Step）"):::lib
        Tasklet("（Tasklet）"):::biz
        JobRepository["JobRepository"]:::lib
        JobExecInfo[("ジョブ実行情報")]:::lib
        JobRegistry["JobRegistry"]:::lib
        BatchLogAspect["BatchLogAspect"]:::impl
        BatchMapperAspect["BatchMapperAspect"]:::impl
        MapperAspect["MapperAspect"]:::impl
    end

    AsyncCtrl["非同期処理実行制御"]:::impl

    subgraph LEGEND["凡例"]
        L1["ソフトウェアフレームワーク（ライブラリ利用）"]:::lib
        L2["ソフトウェアフレームワーク（実装）"]:::impl
        L3["業務コンポーネント（実装）"]:::biz
        L4["純バッチ 特有機能"]:::redLegend
        L5["ジョブ実行 共有機能"]:::blueLegend
    end

    StepFunctions --> SpringApp
    SpringApp --> StdBatchConfig
    SpringApp --> BatchJobConfig
    SpringApp --> ConverterConfig
    SpringApp --- AsyncCtrl
    SfnClient --> StepFunctions
    StdRunner -.-> AppRunner
    StdRunner -.-> AppEventAware
    ExitCodeGen --> AppEventAware
    StdRunner --> SfnSendResultService
    DefaultSender --> SfnSendResultService
    SfnSendResultService --> SfnResult
    StdRunner --> DefaultSender
    DefaultSender --> SfnClient
    DefaultSender -.-> SenderIf
    StubSender -.-> SenderIf
    StdRunner --> JobOperator
    StdRunner --> YyskConverter
    AsyncCtrl --> JobOperator
    AsyncCtrl --> YyskConverter
    YyskConverter -.-> JobParamsConverter
    JobOperator --> Job
    Job --> JobListener
    Job --> Step
    Step --> Tasklet
    Tasklet --> DefaultSender
    JobOperator --> JobRepository
    JobRepository --> JobExecInfo
    JobOperator --> JobRegistry
    BatchMapperAspect --> MapperAspect

    classDef lib fill:#d9d9d9,stroke:#000000
    classDef impl fill:#ffc000,stroke:#000000
    classDef biz fill:#a9d18e,stroke:#000000
    classDef redLegend fill:#ffffff,stroke:#c00000,stroke-width:3px,stroke-dasharray:6 4
    classDef blueLegend fill:#ffffff,stroke:#002060,stroke-width:3px,stroke-dasharray:6 4
    style RED fill:none,stroke:#c00000,stroke-width:3px,stroke-dasharray:6 4
    style BLUE fill:none,stroke:#002060,stroke-width:3px,stroke-dasharray:6 4
```

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| ― | Step Functinos | AWSが提供するフロー制御を行うサービス。純バッチのフロー制御を行う。 |
| ― | ジョブ実行情報 | SpringBatchが提供するメタデータテーブル |
| ― | 非同期実行制御 | SWFWが提供する非同期実行制御機能 |
| ― | StepFunction送信結果 | StepFunctionsへの送信結果を保持するテーブル |
| Spring Batch | JobOperator | ジョブ実行するクラス |
| Spring Batch | JobRepository | ジョブ実行情報を更新・管理するクラス |
| Spring Batch | JobRegistry | ジョブとジョブ名の組合せを管理できるクラス |
| 業務APに依存 | SpringApplication | 純バッチのバッチ実行クラス。 |
| 業務APに依存 | JobConfig | 業務APのジョブ設定クラス |
| 業務APに依存 | Tasklet | ジョブの実処理を記述するクラス |
| jp.or.kkh.yysk.fw.batch.config | BatchJobConfig | ジョブの共通設定クラス |
| jp.or.kkh.yysk.fw.batch.config | ConverterConfig | YyskJobParametersConverterを生成する設定クラス |
| jp.or.kkh.yysk.fw.batch.listener | DefaultJobExecutionListener | 共通リスナークラス。業務APはJob設定のListenerに登録する必要がある。 |
| jp.or.kkh.yysk.fw.batch.aspect | BatchLogAspect | ジョブの共通ログ出力クラス |
| jp.or.kkh.yysk.fw.batch.aspect | BatchMapperAspect | SWFW機能のMapperAspectを継承したクラス。MyBatisBatchItemWriterによるテーブル更新が発生したときに、共通カラムの設定を行う。 |
| jp.or.kkh.yysk.fw.batch.standardbatch | StandardApplicationRunner | 純バッチジョブ実行クラス |
| jp.or.kkh.yysk.fw.batch.standardbatch.config | StandardBatchConfig | 純バッチジョブ実行用のジョブ設定クラス |
| jp.or.kkh.yysk.fw.batch.sfn | StepFunctionsTaskSuccessSender | 純バッチジョブ実行時にStep Functionsと連携するインタフェース |
| jp.or.kkh.yysk.fw.batch.sfn | DefaultStepFunctionsTaskSuccessSender | StepFunctionsTaskSuccessSenderの実装クラス |
| jp.or.kkh.yysk.fw.batch.sfn | StubStepFunctionsTaskSuccessSender | StepFunctionsTaskSuccessSenderのスタブ機能を提供するクラス。<br>StepFunctionsへの送信をスキップする。 |
| jp.or.kkh.yysk.fw.batch.core.converter | YyskJobParametersConveter | カンマ区切りのジョブパラメータに対応するコンバータクラス |
| jp.or.kkh.yysk.fw.common.datasource | MapperAspect | 更新者情報の設定処理のため、認証情報を参照し、Entityに更新者情報を設定するクラス。 |

Spring Batch のコンポーネント構成の詳細は、[Spring Batchのドキュメント](https://docs.spring.io/spring-batch/reference/domain.html)、TERASOLUNA Batchの[Spring Batchの基本構造](https://terasoluna-batch.github.io/guideline/current/ja/Ch02_SpringBatchArchitecture.html#Ch02_SpringBatchArch_Overview_BasicStructure)や[処理全体の流れ](https://terasoluna-batch.github.io/guideline/current/ja/Ch02_SpringBatchArchitecture.html#Ch02_SpringBatchArch_Arch_ProcessFlow)を参照のこと。

非同期実行制御の詳細については、「FW_J_BATCH_03 非同期処理実行制御」を参照のこと。

### 実現方式

#### ジョブ実行のフレームワークの提供

本機能はSpring Batchの標準機能を用いて実現する。

#### ジョブの実行状況の永続化

Spring Batch の JobRepositoryの機能を用いて、RDBへの実行状況の永続化を行う。

これにより、ジョブの再実行が可能になる。

JobRepositoryの永続化対象となるテーブルは、事前に作成する必要がある。

ジョブ起動時等のSpringBatchのジョブ実行情報テーブル群への新規レコード作成処理に関するRDBのトランザクション分離レベルは、デフォルトSERIALIZABLEとなっているため、複数のジョブを同時に起動できるよう、READ COMMITTEDに変更する。

#### ジョブ実行時の重複実行制御

Spring Batchの標準実装では、ジョブID、ジョブパラメータが同じ場合は、同一JobInstanceと認識し、1度しか実行できないように二重実行を防止することができる。これは、Spring Batchの[ジョブ実行管理テーブル](https://docs.spring.io/spring-batch/reference/schema-appendix.html#metaDataBatchJobInstance)の１つであるJobInstanceテーブルが、ジョブID、ジョブパラメータの値の組み合わせに対するDBの一意性制約を設定することで同一のジョブインスタンスのDBレコードが複数insertされない仕組みを利用し実現している。

以下の図は、ディレード処理方式におけるSQSの標準キューの場合に、配信される非同期処理実行依頼メッセージが重複取得する場合の例である。

![](images/FW_J_BATCH_01/image2.png)

*Mermaid版（元画像を手作業で再現した参考図。イラスト等の装飾は省略し、構成要素と接続関係のみを再現。）:*

```mermaid
flowchart LR
    SQS[("キューサービス（SQS）")]

    subgraph APG["② 該当のジョブをSpring Batchで起動"]
        APBOX["AP"]
        FW["ソフトウェアフレームワーク<br>（Spring Batch）"]
    end

    subgraph DBG["Spring Batchのジョブ管理テーブル群"]
        INST[("BATCH_JOB_INSTANCEテーブル")]
    end

    NOTE["【SpringBatchがもつ二重実行防止の仕組み】<br>BATCH_JOB_INSTANCEテーブルは「JOB_NAME」（ジョブ名）と「JOB_KEY」（ジョブパラメータのシリアライズ値）を持ち、JOB_NAMEとJOB_KEY値の組み合わせがユニークになるようDB制約されている。<br>ジョブ実行時にジョブIDとジョブパラメータが同一の組み合わせがすでに存在する場合は一意性制約エラーとなるため、同一ジョブの二重実行を防止できる。"]

    SQS -->|"① ジョブ実行依頼メッセージ取得<br>※メッセージ重複の恐れ"| APG
    FW -->|"③ ジョブ管理テーブル群にレコード追加<br>INSERT into BATCH_JOB_INSTANCE(…, JOBNAME, JOB_KEY, …)<br>values (…, JB_A0101_01, 「シリアライズ値」, …)"| INST
    NOTE -.-> DBG
```

なお、純バッチ処理方式におけるEventBridge SchedulerをトリガとしたStep Functionsでのジョブフロー実行については、EventBridge Schedulerによるイベントの重複配信の可能性があるが、EventBridge Schedulerのイベントの実行ID（ExecutionID）の値をname属性としたStep Functionsのステートマシンが起動することから、重複配信があった場合も、name属性が同じ値のステートマシンが起動できないことで、ジョブフロー自体が二重実行しないようになっているため、ジョブの二重実行が発生しない。

![](images/FW_J_BATCH_01/image3.png)

*Mermaid版（元画像を手作業で再現した参考図。イラスト等の装飾は省略し、構成要素と接続関係のみを再現。）:*

```mermaid
flowchart LR
    EB["EventBridge Scheduler"]

    subgraph SFN["AWS Step Functions（ステートマシンのname属性＝「xxxx」）"]
        subgraph FLOW["ジョブフロー"]
            direction LR
            J1["ジョブ1<br>AWS Batch"] --> J2["ジョブ2<br>AWS Batch"] --> J3["ジョブ3<br>AWS Batch"]
        end
    end

    NOTE["イベントの重複配信があっても同じExecutionIDになり、起動しようとするステートマシン（ジョブフロー）のname属性の値が同じになるため、二重起動できない"]

    EB -->|"ジョブフロー起動　※イベント重複の恐れ<br>ExecutionID=「xxxx」"| SFN
    EB -->|"ExecutionID=「xxxx」（重複配信）"| SFN
    NOTE -.-> SFN
```

一方、ジョブ再実行時は、実行中のジョブの二重起動防止チェックは実装されているが、ディレード処理におけるSQSのメッセージの重複配信等により複数同時に実行依頼がされた場合に二重起動する恐れがある。

本機能では、ジョブの初回実行時はJobOperatorのstartメソッドを呼び、再実行時にはJobOperatorのrestartメソッドを呼び出す。前回ジョブ実行結果（JobExecutionレコード）がない場合は初回実行として扱う。

初回実行時でも、非同期処理実行制御によるSQSメッセージを重複して受信した場合は、前回ジョブ実行結果（JobExecutionレコード）の作成タイミングによってはrestartメソッドが呼ばれることがある。いずれの場合でも、最終的に、Spring Batchのジョブ実行管理テーブルを操作する[JobRepository](https://docs.spring.io/spring-batch/docs/current/api/org/springframework/batch/core/repository/JobRepository.html)インタフェースの各メソッドが呼ばれる。Spring Batchのジョブ実行管理テーブルに対するDB操作のトランザクション境界は、AbstractJobRepositoryFactoryBeanクラスにより管理され、JobRepositoryでの操作単位となっている。

このため、再実行時、JobRepositoryを使用したジョブ実行管理テーブル群の参照によるジョブのステータス確認とレコードの登録・更新処理が、異なるトランザクションになるため、AWSサービスからの重複配信（例えば、FW_J_BATCH_03 非同期処理実行制御を使ったディレード処理方式で、SQSでの可視性タイムアウトを迎えて、再実行するメッセージが重複配信される）等によりジョブが同時実行された場合、タイミングによってはチェックをすり抜けてしまい二重起動してしまう問題がある。

![](images/FW_J_BATCH_01/image4.png)

*Mermaid版（元画像を手作業で再現した参考図。トランザクション境界は、境界の手前・先を表す2つの枠で表現。）:*

```mermaid
flowchart LR
    subgraph CALLER["トランザクション境界の手前"]
        AML["AsyncMessageListener"]
        JobOperator["JobOperator"]
    end

    subgraph TXB["トランザクション境界の先（メソッド呼び出し）"]
        JobRepository["JobRepository"]
    end

    SBTables[("SpringBatchのジョブ管理テーブル群")]

    AML -->|"ジョブの有無確認"| JobRepository
    AML -->|"ジョブ実行<br>start / restart"| JobOperator
    JobOperator -->|"メソッド呼び出し（複数）"| JobRepository
    JobRepository --> SBTables

    style CALLER fill:none,stroke:#4472c4,stroke-dasharray:4 3
    style TXB fill:#dae3f3,stroke:#4472c4,stroke-width:3px
```

また、ジョブ初回実行として扱う場合も、JobExecutionのレコードを作成するための処理を実施する前にジョブID、ジョブパラメータに合致するJobInstanceのレコードがすでに存在するかをチェックし、レコードがなければJobInstanceのレコードを作成するが、実装上、ごく稀なタイミングで、実際にはジョブの初回実行処理が同時に発生し、どちらもJobIntanceのレコードが存在しないと判断し同一のJobInstanceのレコード作成をしようとした場合、二重実行は防止できるものの、一意性制約エラー等による予期せぬ例外が発生しシステムエラーとなりうる問題もある。

- Spring Boot3.x（Spring Batch 5.x系）では、当該処理はJobRepositoryの[createJobExecutionメソッド](https://docs.spring.io/spring-batch/docs/current/api/org/springframework/batch/core/repository/JobRepository.html#createJobExecution(java.lang.String,org.springframework.batch.core.JobParameters))で実装されているがREPEATABLE_READ以上の分離レベルを持つトランザクションで実行されることを想定しており、既に実行済のジョブかどうかの確認の際JobIntanceのレコードを取得するクエリで他のトランザクションが終了するまでブロックする前提だが、本システムではREAD_COMMITであることや、仮にREPEATABLE_READであってもDB製品のロック方式によってはそうならず同様に一意性制約エラー等の予期せぬ例外になる。また、Spring Boot4.x（Spring Batch6.x系）では、JobOperatorクラス内で実装されてトランザクションを意識しない実装となっており同様のエラーとなるが、Spring Batch6.x系は、アーキテクチャ変更に伴う、内部実装を随時改善している状況であり、今後も内部実装が変更されるリスクもある。

この問題への対策のため、本機能ではSpring Batchの仕組みに依存しない独自の、重複実行制御用ロックテーブルを用いた排他制御処理を実装する。

Spring Batchは再実行時の二重起動防止についても実装されているが、複数同時の再実行依頼を受け付けた場合には完全に対応できていないため、本機能にて拡張している。

実現方式の詳細を以下に示す。

##### ジョブ実行時の重複起動防止の実現方式

Spring Batchの実装上、元の機能を拡張しての実現が困難であるため、DBのロックテーブルを利用した重複実行制御を行う。

重複実行が発生しうるタイミングは、純バッチ（StandardApplicationRunner）もしくは非同期処理（AsyncMessageListener）からJobOperator#start／restartが呼ばれた後、ジョブ実行テーブルをSELECTして同テーブルのステータスをUPDATEするまでの間に、同一のジョブの実行依頼が発生した場合である。

そのため、JobOperator#start／restartを呼び出す前に、重複実行制御用ロックテーブルにロックキー（ジョブ名にジョブパラメータのハッシュ値を連結した文字列）をユニーク値として登録する。登録操作呼出は、トランザクション伝播をREQUIRES_NEWとして新しいトランザクションとする。

これにより、呼び出し元でトランザクションが開始されていたとしても、呼び出し元のコミットとは関係なく、異なるトランザクションとして即時コミットされるので、当該テーブルの主キー制約違反を確認することができるようになる。同時に発生した2件目以降の同一ジョブの実行依頼は主キー制約違反発生によりジョブ実行されず例外（DuplicateKeyException）がスローされるが、この例外をキャッチし正常終了させて、SQSから重複メッセージを削除するなど、安全に処理することができる。

なお、ロックテーブルのレコードは、Spring Batchによりジョブ管理テーブルが作成されジョブ呼出しが成功されれば削除して問題ないため、DefaultJobExecutionListener#beforeJobメソッドの実行時、ジョブ開始前に都度レコードを削除する。もし、beforeJobに到達せずエラーが発生した場合、ロックキーが残ってしまうことも考慮し、呼び出し元では、finally句でも削除するようにしておく。それでもレコードが残る場合も考慮し、バッチでの定期削除も行う。

![](images/FW_J_BATCH_01/image5.png)

*Mermaid版（元画像を手作業で再現した参考図。トランザクション境界は、境界の手前・先を表す2つの枠で表現。）:*

```mermaid
flowchart LR
    AML["AsyncMessageListener"]

    subgraph CALLER["トランザクション境界の手前"]
        Checker["DuplicateExecutionChecker"]
        subgraph SB["Spring Batch"]
            JobOperator["JobOperator"]
        end
        Checker2["DuplicateExecutionChecker"]
    end

    subgraph TXB["トランザクション境界の先（別トランザクション）"]
        CheckService["DuplicateExecutionCheckService"]
        JobRepository["JobRepository"]
        CheckService2["DuplicateExecutionCheckService"]
    end

    LockTable[("重複実行制御用ロックテーブル")]
    SBTables[("SpringBatchのジョブ管理テーブル群")]
    LockTable2[("重複実行制御用ロックテーブル（再掲）")]

    Note1["【二重実行防止の仕組み】<br>同時に同一ジョブの再実行依頼は、ロックキーの主キー制約違反発生で二重実行をチェック"]
    Note2["【二重実行防止の仕組み】<br>再実行中のジョブに関しては、既存のSpringBatchの仕組みで二重実行防止可能"]

    AML -->|"ロック取得"| Checker
    Checker --> CheckService
    CheckService -->|"ロックキーでinsert"| LockTable
    AML -->|"ジョブ実行<br>start / restart"| JobOperator
    JobOperator --> JobRepository
    JobRepository --> SBTables
    JobOperator -.->|"ジョブ起動後、ロック解放<br>（DefaultJobExecutionListener）"| Checker2
    Checker2 --> CheckService2
    CheckService2 -->|"対象レコードdelete"| LockTable2
    LockTable -.- Note1
    SBTables -.- Note2

    style CALLER fill:none,stroke:#4472c4,stroke-dasharray:4 3
    style TXB fill:#dae3f3,stroke:#4472c4,stroke-width:3px
    style SB fill:#f2f2f2,stroke:#bfbfbf
```

##### ジョブの重複起動防止のコンポーネント構成

それぞれのコンポーネントの役割をコンポーネント図に示す。

- コンポーネント図

![](images/FW_J_BATCH_01/image6.png)

*Mermaid版（元画像を手作業で再現した参考図。例外発生を示す装飾的な矢印・図形は、矢印のラベルで代替。）:*

```mermaid
flowchart TB
    Exc["DuplicateExecutionPreventedException"]:::impl
    StdRunner["StandardApplicationRunner"]:::impl
    AML["AsyncMessageListener<br>（非同期処理実行制御）"]:::impl
    TaskExecJobOp["TaskExecutorJobOperator"]:::lib
    BeanJobOp["≪Bean定義≫<br>jobOperator"]:::impl
    Checker["DuplicateExecutionChecker"]:::impl
    CheckService["DuplicateExecutionCheckService"]:::impl
    DefaultCheckService["DefaultDuplicateExecutionCheckService"]:::impl
    Repo["JobDuplicateControlRepository"]:::impl
    LockTable[("ロックテーブル<br>（batch_job_execution_lock）")]:::impl
    JobExecListener["JobExecutionListener"]:::lib
    DefaultListener["DefaultJobExecutionListener"]:::impl

    subgraph LEGEND["凡例"]
        L1["ソフトウェアフレームワーク（ライブラリ利用）"]:::lib
        L2["ソフトウェアフレームワーク（実装）"]:::impl
        L3["業務コンポーネント（実装）"]:::biz
    end

    StdRunner -->|"例外発生<br>（ジョブ実行済の場合、jobOperatorの処理前に例外をスローしてキャッチし、正常終了する）"| Exc
    AML -->|"例外発生"| Exc
    StdRunner --> TaskExecJobOp
    AML --> TaskExecJobOp
    StdRunner --> Checker
    AML --> Checker
    TaskExecJobOp -.-> BeanJobOp
    Checker --> CheckService
    DefaultCheckService -.-> CheckService
    DefaultCheckService -->|"ロックキー登録"| Repo
    Repo --> LockTable
    DefaultListener -->|"ロックキー削除"| Repo
    DefaultListener -.-> JobExecListener

    classDef lib fill:#d9d9d9,stroke:#000000
    classDef impl fill:#ffc000,stroke:#000000
    classDef biz fill:#a9d18e,stroke:#000000
```

- コンポーネント一覧

| コンポーネント | 説明 |
| --- | --- |
| AsyncMessageListener | 非同期処理方式の実行クラス<br>ロックテーブル登録処理を呼び出して失敗した場合は重複実行例外とし、正常終了とするためアクナレッジを返す。 |
| StandardApplicationRunner | 純バッチ処理方式の実行クラス<br>ロックテーブル登録処理を呼び出して失敗した場合は重複実行例外をキャッチし、正常終了とする。 |
| DuplicateExecution<br>PreventedException | 重複実行例外 |
| DuplicateExecutionChecker | ジョブの重複起動のチェックを行う |
| JobDuplicateControlRepository | 重複実行制御用ロックテーブルのデータを操作する処理 |
| 重複実行制御用ロックテーブル | TaskExecutorJobOperatorによるジョブの重複実行防止用テーブル<br>ロックキー（ジョブ名とジョブパラメータのハッシュ値を結合した文字列）をもつことで、同時に実行依頼されたジョブの排他を実現する。 |

#### ジョブ名、ジョブパラメータの引き渡し方法

純バッチおよび非同期実行で、ジョブ名とジョブパラメータの引き渡し方法が異なる。

##### ディレード処理方式の場合

ディレードの場合は、SQSのメッセージで、ジョブ名およびパラメータが受け渡される。詳細は、「FW_J_BATCH_03 非同期処理実行制御」を参照のこと。

##### 純バッチ処理方式の場合

純バッチの場合は、Step FunctionsからAWS Batchにて実行され、AWS Batchの開始により業務APのバッチ処理が呼び出される。

ジョブ名、および、ジョブパラメータはJava実行時のコマンドライン引数に指定することで値の引き渡しを実現する。コマンドライン引数は、「--」から始まるオプション引数（または-Dオプションによる指定でもよい）をジョブ名、「--」で始まらない非オプション引数をジョブパラメータとして利用する。

コマンドの指定方法については、[4.5.3](#アプリケーションの起動)[アプリケーションの起動](#アプリケーションの起動) を参照。

ジョブパラメータの値の受け渡し方法を以下に記載する。

| 呼び出し元 | 呼び出し先 | 受け渡し方法 |
| --- | --- | --- |
| Step Functions | AWS Batch | Step Functionsのタスクステートでのパラメータ指定 |
| AWS Batch | Spring Batch | AWS Batchの環境変数にパラメータを指定 |

なお、[2.3.3ジョブ実行時の重複実行制御](#ジョブ実行時の重複実行制御)に記載の通り、同一のジョブ名とジョブパラメータが呼ばれた場合、2回目以降のジョブは失敗扱いとなるため、ジョブ実行の度に異なるジョブパラメータを指定する必要がある。

ジョブフローでは、基本的に同じジョブパラメータを指定してジョブが呼び出されることになるため、Event Bridgeにて生成される実行IDをStep Functionsを経由してジョブパラメータに指定することで、毎回異なるジョブパラメータでの呼び出しを実現する。

#### ジョブパラメータでのカンマを含む文字列の受け渡し

受け取ったジョブパラメータの文字列をSpring Batchで扱うジョブパラメータの値に変換するためのデフォルトの変換クラスである、[DefaultJobParametersConverterクラス](https://docs.spring.io/spring-batch/docs/current/api/org/springframework/batch/core/converter/DefaultJobParametersConverter.html)は、ジョブパラメータを「key=value,type,identifying」という、カンマ区切りの形式を命名規則として変換する。なお、「value」（値）は、実際のパラメータ値を表す文字列、「type」（型）は実際のJavaのデータ型を指定できるオプション、「identifying」は、当該パラメータをジョブインスタンスの一意性判定（同一ジョブインスタンスの重複実行防止の判定）の対象に含めるかの論理値（デフォルトtrue）である。

本システムでは、後述する「[2.3.8後続のジョブへのデータの受け渡し](#後続のジョブへのデータの受け渡し)」で説明するように、先行するジョブの実行結果を後続のジョブのジョブパラメータとして渡す際、JSON文字列や、処理対象のキー情報をカンマ区切りのリストとして渡すことがある。

このため、デフォルト実装のDefaultJobParametersConverterクラスでは対応できないことから、JobParametersConverterインタフェースの具象クラスとしてYyskJobParametersConverterクラスを提供し、ジョブパラメータを「key=値」のシンプルな形で管理する。これにより、カンマ区切りの文字列を含むジョブパラメータを許容することができる。

一方、ジョブパラメータを「key=値」のシンプルな形で管理することになるため、「type」（型）指定はできないため、ジョブパラメータは全て文字列型として扱われる。

数値や日付形式でジョブパラメータを指定しても、ジョブ実行パラメータテーブルに登録される型や、Spring Batchの標準ログに出力されるジョブパラメータの型が文字列になるため注意すること。

また、「identifying」はデフォルト値と同様に一律「true」で扱うこととするため、ジョブパラメータに指定したものは、ジョブインスタンスの一意性判定の対象に含まれる。

#### ジョブパラメータの妥当性検証

Spring BatchのJobParametersValidatorインタフェースの仕組みを利用し、ジョブパラメータ値の妥当性を検証する。実装の詳細は「FW_J_COMMON_09_入力チェック（サーバ）」および[TERASOLUNA Batch Framework開発ガイドライン – ジョブパラメータの妥当性検証](https://terasoluna-batch.github.io/guideline/current/ja/Ch04_JobParameter.html#Ch04_JobParameter_HowToUse_ParamsValidation)を参照すること。

ジョブ起動時に妥当性検証に失敗するとInvalidJobParametersExceptionがスローされ、純バッチ処理方式の場合は「FW_J_BATCH_01 バッチAP実行制御」機能、ディレード処理方式の場合は「FW_J_BATCH_03 非同期処理実行制御」により、エラーログを出力しジョブが起動せずに終了する。

#### 純バッチ処理方式での終了コード返却

純バッチ処理方式の場合は、JavaコマンドでOSプロセス起動されるため、コマンドにより実行されたジョブの処理結果に関して、終了コードの値で返却される。

実行失敗は主に２種類あり、ジョブの呼び出し自体に失敗した場合は失敗ステータスである255を返却し、ジョブ処理中の失敗時、Spring Boot/Spring Batchの標準機能に基づき、ジョブの実行ステータス（[BatchStatus](https://github.com/spring-projects/spring-batch/blob/main/spring-batch-core/src/main/java/org/springframework/batch/core/BatchStatus.java)）のEnumの序数に基づく終了コードが返却される。

SpringBoot/Spring BatchのAutoConfiguration機能で実現されている既存のコマンド実行の仕組みを拡張し、以下の処理を実現する。

1)  mainメソッドにて、SpringApplication.exitメソッドを使用しジョブの実行結果に基づく終了コードの値を返却するようにする。さらにSystem.exitから呼び出すようにすることで、返却された終了コードをもとにプロセス終了するようにする。

2)  本機能が実装する純バッチ実行するクラスであるStandardApplicationRunnerクラスは、ApplicationRunnerインタフェースを実装し、コマンド実行時に呼び出され、JobOperator.startまたはJobOperator#restartメソッドを実行してジョブ実行する。

3)  また、StandardApplicationRunner は、ApplicationEventPublisherAwareインタフェースも実装しApplicationEventを通知するApplicationEventPublisherを取得できる。ジョブ実行時JobOperator.startまたはJobOperator#restartメソッドから返却されるJobExecutionをApplicationEventとして、ApplicationEventPublisher.publishEventメソッドを使って、イベントを購読するApplicationListenerインタフェースを実装するクラスへ通知する。

4)  Spring Boot/Spring Batch標準機能が提供するAutoConfigurationによりJobExecutionExitCodeGeneratorがBean定義されるが、ApplicationListenerインタフェースを実装しており、ApplicationEventPublisherに設定されたJobExecutionを受け取る。

5)  JobExecutionExitCodeGeneratorはExitCodeGeneratorインタフェースを実装しており、JobExecutionのBatchStatusの値に基づき、SpringApplication.exitに終了コードを伝播することができる。

#### 後続のジョブへのデータの受け渡し

##### ディレード処理方式の場合

さらにキューを介在して後続のジョブを呼び出すことが可能。

詳細は「FW_J_BATCH_03 非同期処理実行制御」および「FW_J_COMMON_15 非同期処理実行依頼」を参照すること

##### 純バッチ処理方式の場合

後続ジョブへのデータを受け渡す際は、AWS SDKの機能のSendTaskSuccessを用いてStep Functionsへ処理結果を返却するAPIを呼び出す。

詳細は[AWS StepFuntionsのドキュメント](https://docs.aws.amazon.com/ja_jp/step-functions/latest/dg/welcome.html)、[AWS SDKのドキュメント](https://docs.aws.amazon.com/ja_jp/sdk-for-java/latest/developer-guide/java_sfn_code_examples.html)を参照すること。

本機能では、AWS SDKのAPIをラップしたStepFunctionsTaskSuccessSenderクラスを提供する。

SendTaskSuccessを用いて、StepFunctionsに処理結果を返却するためには、StepFunctionsがタスク実行時に発行するタスクトークンが必要となるため、Step Functionsのステートマシンの中で、AWS BatchのコンテナのOS環境変数を経由して受け渡すように、業務開発者が実装する。

ジョブの完了状態は、ジョブフロー（StepFunctionsのワークフロー）の状態と、AWS Batchで実行されるAPが管理するDB上のジョブの実行状態（Spring Batchのジョブ管理テーブル）の2か所で管理されるため、StepFunctionsがタスクを呼び出した後に、Step Functions側で異常が発生すると、APの実行状況に関係なく、タスクが中断されることから、「ジョブは成功したがStepFunctionsは失敗した」という不整合な状態になることがある。

特に、多重実行を実現するMapを使用した場合に、Map内の子ワークフローの1つでのタスク実行に失敗すると、他の子ワークフローが正常に実行されていても途中でタスクが中断されるため、不整合な状態が起きることがある。

ジョブフローが失敗したとき、StepFunctionsのリドライブ機能によりワークフローの再実行を行うが、例えば、Mapのフローを再実行する場合では、途中まで正常に実行されていた子ワークフロー上のジョブではフロー上は失敗していても、DB上は成功し正常に終了していることがあるため、もし何も対処を行わない場合には「[2.3.3ジョブ再実行時の重複実行制御](#ジョブ実行時の重複実行制御)」によりジョブの実行済例外が発生しシステムエラーとなり、StepFunctionsのタスクが正常終了せず、Spring Batchのジョブ管理テーブル群や業務のテーブルにDBパッチしないと復旧できない。このため、障害発生時のリカバリ運用が煩雑化する。

リカバリ運用を単純化するため、本機能は、当該ジョブインスタンスが正常終了していた場合には、処理はスキップし、前回ジョブ成功時にStepFunctionsへ送信した情報を永続化しておいたものを再送信することで、タスクを正常終了させ、リドライブ運用による自動リカバリを可能とする。

###### 実現方式

###### 初回ジョブ実行時

StepFunctionsへ処理結果を送信するとき、送信結果をStepFunctions送信結果テーブルに保存する。

そのとき、キー情報にはジョブのコンテキスト情報から取得したジョブインスタンスID（ジョブ名とジョブパラメータで一意となるID）を指定する。

###### ジョブ再実行時

ジョブ呼び出し時に、ジョブの実行済例外（JobInstanceAlreadyException）が発生した場合、ジョブ名とジョブパラメータからジョブインスタンスIDを取得する。

StepFunctions送信結果テーブルに、ジョブインスタンスIDに該当する前回送信結果のレコードがあれば、StepFunctionsへ送信する。

StepFunctions送信にはタスクトークンも必要になるが、毎回異なる値が設定されるため初回ジョブ実行時の送信で使用した値ではない。

ソフトウェアフレームワークがタスクトークンを取得するためには、業務開発者が設定したタスクトークンの環境変数名を知る必要がある。

そのため、タスクトークンの環境変数名はプロパティ（「yysk.standard.sfn.task-token-env-name」プロパティ）から取得できるようにしておき、業務APとSWFWで同じ環境変数名（通常は、デフォルトの「TASK_TOKEN」）を利用し取得できるようにする。

#### 例外ハンドリング

バッチAPの例外は、ジョブ実行時に発生する例外と、ジョブ実行中に発生する例外の2種類がある。

ジョブ実行時に発生する例外とは、ジョブIDやジョブパラメータの不備、ジョブの前回実行結果によってジョブ実行が制御されたときに発生する例外である。

##### ジョブ実行時の例外

Spring Batchの機能を用いてのジョブの実行制御と、「[2.3.3ジョブ再実行時の重複実行制御](#ジョブ実行時の重複実行制御)」を組み合わせることで例外を発生させる。

例外のハンドリングについては、処理方式によって対応方法が異なる。

##### ディレード処理方式の場合

SQSの特性に合わせて例外ハンドリングを行う。

詳細は「FW_J_BATCH_03 非同期処理実行制御」を参照すること。

##### 純バッチ処理方式の場合

ジョブ実行時の例外をキャッチした場合には、エラーログを出力し、処理を失敗させる。

「[2.3.3ジョブ再実行時の重複実行制御](#ジョブ実行時の重複実行制御)」によって発生した例外をキャッチした場合は、警告ログを出力して処理を正常終了させる。このとき、「[2.3.8後続のジョブへのデータの受け渡し](#後続のジョブへのデータの受け渡し)」に記載のとおり、前回ジョブ成功時の送信結果をStepFunctionsへ再送信し、ジョブフローの後続処理を継続する。

##### ジョブ実行中の例外

例外発生時にSpring Batchの機能を用いてのトランザクションのロールバックや、エラーログ出力を行う。

詳細は「FW_J_BATCH_02 集約例外ハンドリング（バッチ）」も併せて参照すること。

#### ログ出力

DefaultJobExecutionListenerクラスにより、「FW_J_COMMON_06　ロギング」と連携し、以下のログを出力する。

- 操作ログ、業務トレースログ

  - ジョブ実行前

    - ジョブ実行情報からジョブ名、ジョブID、ジョブ実行IDを取得し、ジョブ開始を示すメッセージIDを指定して、業務ログの情報ログを出力する。

  - ジョブ実行後

    - ジョブ実行情報からジョブ名、ジョブID、ジョブ実行ID、処理時間、ジョブのステータスを取得し、ジョブ終了を示すメッセージIDを指定して、業務ログの情報ログを出力するシステムエラーログ

      - 詳細は「FW_J_BATCH_02 集約例外ハンドリング（バッチ）」を参照すること。

<!-- -->

- 性能ログ

  - DefaultJobExecutionListenerでは実装されない、AOP機能を使った性能ログの出力についてはBatchLogAspectにて実施する。性能ログは主にDBアクセスに伴うログを、メソッドの開始終了、処理時間をTRACEレベルで出力する。

  - AOP機能により、Repositoryクラス（MyBatisの@Mapper、@Repositoryアノテーションが付与されたクラス）のメソッドと、MyBatisBatchItemWriterクラスのwriteメソッドが呼び出されたときに処理を行うことで実現する。「FW_J_COMMON_02 AOP」および「FW_J_COMMON_06 ロギング」も併せて参照すること。

バッチAPでは、分散トレーシング（ログ）の機能を利用し、トレースIDで処理を追跡することを可能にしている。詳細は「FW_J_COMMON_28_分散トレーシング（ログ）」を参照すること。

しかし、チャンクモデルで処理する場合、1つのジョブリクエストに対して複数スレッドが実行され、スレッド単位でトレースIDが採番されるため、同一処理でのログ追跡が困難になる。

そのため、SWFWではContextPropagatingTaskDecoratorをBean定義することで、Contextを伝播してスレッド間でトレースIDを引き継ぐTaskExecutorを提供する。

なお、通常TaskExecutorは標準でDIされるものを利用するため、業務AP実装にて注意することはない。一方、TaskExecutorを独自Bean定義している場合、TaskExecutor#setTaskDecoratorでContextPropagatingTaskDecoratorを設定しなければトレースIDが引き継がれないため、注意すること。

#### 製造・テスト支援機能

純バッチで利用するStepFunctionsは、開発端末やCI環境でローカル実行できるFakeが提供されていない。そのため、製造時や単体／処理結合テスト時にStepFunctionsへの送信を行わないスタブクラス（StubStepFunctionsTaskSuccessSender）を提供する。

本来、StepFunctionsへの送信にはDefaultStepFunctionsTaskSuccessSenderクラスが利用されるが、プロパティで「yysk.standard.sfn.stub-enabled=true」を設定することで、スタブクラスが生成され、StepFunctionsへの送信処理をスキップした処理を行う。

スタブクラスではStepFunctoinsへの送信処理は行わないが、DBへの登録処理やログ出力はDefaultStepFunctionsTaskSuccessSenderクラスと同じ処理を行う。

## 機能詳細

### API仕様

#### Spring Batchの標準機能のAPI

基本的には、Spring BatchのAPIを利用するため、[Spring Batchのドキュメント](https://docs.spring.io/spring-batch/reference/index.html)、[TERASOLUNA Batchの開発者ガイド](https://terasoluna-batch.github.io/guideline/current/ja/)を参照すること。

#### DefaultJobExecutionListenerクラス

本機能および「FW_J_BATCH_02_集約例外ハンドリング（バッチ）」のためのAPIとして、Jobの実行前、実行後のイベントをハンドリングし業務ログを出力するリスナークラスを提供している。

JobConfigで、Spring BatchのJobBuilderクラスを用いてJobのBean定義をする際、[JobBuilder.listenerメソッド](https://spring.pleiades.io/spring-batch/docs/current/api/org/springframework/batch/core/job/builder/JobBuilder.html)で、DefaultJobExecutionListenerを設定する。

#### StepFunctionsTaskSuccessSenderインタフェース

Step Functionsへ後続ジョブへの値受け渡しを行うするインタフェース。

デフォルト実装として、DefaultStepFunctionsTaskSuccessSenderクラスを提供する。

本クラスで提供するメソッドの一覧を以下に示す。また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| send | データ送信を伴うタスクの成功通知 | I | タスクトークン | taskToken | String |
| send | データ送信を伴うタスクの成功通知 | I | タスクの出力データ | output | String |
| send | データ送信を伴うタスクの成功通知 | O | - | - | - |
| resend | 前回送信した成功通知の再送 | I | タスクトークン | taskToken | String |
| resend | 前回送信した成功通知の再送 | I | タスクの出力データ | output | String |
| resend | 前回送信した成功通知の再送 | O | - | - | - |

###### send(String taskToken, String output)メソッド

###### 事前条件

ジョブから実行されていること。

###### 入力情報

| 論理項目名         | 物理項目名 | データ型 | 備考       |
| --- | --- | --- | --- |
| タスクトークン     | taskToken  | String   | \-         |
| タスクの出力データ | output     | String   | JSON文字列 |

###### 出力情報

なし。

###### 処理ロジック

######## タスクの出力データをテーブルに登録

タスクの出力データを、送信結果としてStepFunctions送信結果テーブルへ登録する。

主キーであるジョブインスタンスIDは、JobSyncronizationManagerクラスを用いて、現在のスレッドに紐づくジョブコンテキスト情報から取得する。

######## 成功通知リクエストの作成

入力情報を用いて、成功通知リクエストを作成する。

######## 成功通知の送信

成功通知リクエストを利用して、SfnClientのsendTaskSuccessを実行する。

###### 例外

- IllegalStateException

- JobSyncronizationManagerにてジョブのコンテキスト情報が取得できない場合、例外をスローする。

###### resend(String taskToken, String output)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名         | 物理項目名 | データ型 | 備考       |
| --- | --- | --- | --- |
| タスクトークン     | taskToken  | String   | \-         |
| タスクの出力データ | output     | String   | JSON文字列 |

###### 出力情報

なし。

###### 処理ロジック

######## 成功通知リクエストの作成

入力情報を用いて、成功通知リクエストを作成する。

######## 成功通知の送信

成功通知リクエストを利用して、SfnClientのsendTaskSuccessを実行する。

###### 例外

- なし。

#### StubStepFunctionsTaskSuccessSenderクラス

[3.1.3](#stepfunctionstasksuccesssenderインタフェース) [StepFunctionsTaskSuccessSenderインタフェース](#stepfunctionstasksuccesssenderインタフェース)のスタブ実装。

StepFunctionsへ処理結果を送信しない以外は、DefaultStepFunctionsTaskSuccessSenderクラスと同じ挙動をする。

### プロパティ／環境変数

本機能で使用する設定は、Spring Bootのプロパティで設定する。

詳細は [Spring Framework のアプリケーションプロパティ設定一覧についてのドキュメント](https://docs.spring.io/spring-boot/appendix/application-properties/index.html)を参照のこと。

注意事項として、以下がある。

1.  Spring Batch標準のコマンド実行機能が有効になり、アプリケーション起動時にJobConfigで定義した全ジョブが実行されないよう、「spring.batch.job.enabled」プロパティをfalseにする。

2.  ディレード処理処理方式の非同期処理のバッチAPか、純バッチ処理方式のバッチAPかによって、「yysk.batch.type」設定により動作モードの切替が必要である。

3.  純バッチの場合は、「spring.batch.job.name」プロパティで、実行するジョブID（Spring Batchではジョブ名として扱われる）を指定する。通常はコマンドラインの引数で指定する。

また、Spring Boot3.2、Java21から、[仮想スレッドの対応](https://github.com/spring-projects/spring-boot/wiki/Spring-Boot-3.2-Release-Notes#support-for-virtual-threads)がされている。本システムのアプリケーションではSpring Bootのプロパティ「spring.threads.virtual.enabled」を「true」に設定することで、仮想スレッドによる動作を有効化することができる。これにより、スループットを大幅な改善が期待できる。詳細は、[Spring Bootのドキュメント](https://docs.spring.io/spring-boot/docs/current/reference/html/features.html#features.spring-application.virtual-threads)を参照のこと。

その他、ジョブ実行制御のメタデータテーブルの管理を行うため、本機能ではRDBとの接続情報の設定も必須である。ここでは省略するが、詳細は「FW_J_COMMON_04 DBアクセス制御（RDB）」を参照すること。

以下の表に、プロパティを示す。

| プロパティ名称 | 必須 | 設定値<br>（ディレード） | 設定値<br>（純バッチ） | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- | --- |
| spring.batch.job.enabled | ○ | false | false | true | SpringBatch標準のコマンド実行機能が有効にならないようfalseにする |
| yysk.batch.type | ○ | async | standard | - | バッチの起動タイプの指定 |
| spring.batch.job.name | 純バッチの時のみ「○」 | 指定なし | 実行するジョブID<br>（Spring Batchのジョブ名） | - | -Dオプション等でJava実行時のコマンドラインで指定する。 |
| yysk.standard.sfn.task-token-env-name | - | - | TASK_TOKEN | TASK_TOKEN | StepFunctionsへの成功通知のタスクトークン取得に利用する環境変数名。 |
| yysk.standard.sfn.stub-enabled | - | - | true / false | false | StepFunctionsへの送信処理をスキップする、スタブ機能の切替設定。trueにすることで、スタブを有効化する。 |
| yysk.standard.sfn.connection-timeout | - |  | StepFunctions Clientの接続タイムアウト値（ミリ秒） | 5000 | StepFunctionsに接続するまでの待機上限時間（ミリ秒） |
| spring.threads.virtual.enabled | - | true | true | false | - |

なお、主にDBアクセスの性能ログ向けに、Repositoryクラス（MyBatisの@Mapper、@Repositoryアノテーションが付与されたクラス）のメソッドと、MyBatisBatchItemWriterクラスのwriteメソッドが呼び出されたときに処理で、メソッド開始、終了の旨と処理時間をTRACEレベルで出力するには、以下のプロパティを設定する。ログ出力がパフォーマンスに影響するため、開発、テスト時、必要な時のみ出力する。環境変数やSSMパラメータストア等を使用すると一時的に出力する設定がしやすい。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| logging.level.jp.or.kkh.yysk.fw.batch.aspect.BatchLogAspect | \- | ログレベル | \- | TRACEに設定することで、 DBアクセス等の性能ログが出力 |

- application.ymlの記載例

純バッチの場合のapplication.ymlの記載例を以下に示す。

application.yml

```
spring:
  batch:
    job:
      enabled: false #SpringBatchのデフォルト設定を無効化

  thread:
    virtual:
      enabled: true #仮想スレッドの有効化
yysk:
  batch:
    type: standard #純バッチを有効化
#   type: async #ディレードの場合はasync
```

クラウド環境（各種テスト環境、本番環境）の場合、接続情報や性能評価に関わる設定はSystems Management パラメータストアに情報を設定し、「FW_J_COMMON_08 プロパティ管理」機能を使って読み込むよう定義する。

詳細は「FW_J_COMMON_08 プロパティ管理」を参照すること。

### 純バッチ処理方式でのジョブ実行時の終了コード

純バッチ処理方式の場合は、JavaコマンドでOSプロセス起動されるため、コマンドにより実行されたジョブの処理結果に関して、終了コードの値で返却される。

Spring Boot/Spring Batchの標準機能に基づき、[BatchStatus](https://github.com/spring-projects/spring-batch/blob/main/spring-batch-core/src/main/java/org/springframework/batch/core/BatchStatus.java)のEnumの序数に基づく終了コードが返却される。

BatchStatusと終了コードの対応

- COMPLETED（正常終了）： 0

- STARTING: 1

- STARTED: 2

- STOPPING: 3

- STOPPED: 4

- FAILED: 5

- ABANDONED: 6

- UNKNOWN: 7

正常終了時は、終了コードが0で返却され、エラー発生時は0以外で返却される。

ジョブの実行条件に応じて以下のように終了コードを変えている。

- ジョブが実行された場合：Batch Statusに応じた終了コードを返却する。

- ジョブID自体に不備がある場合：本機能の独自の実装により「255」で返却する。

- ジョブ実行時にエラーとなった場合：エラーとして「1」を返却する。

### 純バッチ処理方式での後続ジョブへのデータ受け渡し時の制約

後続ジョブへの処理結果の送信は、ジョブの最終STEPで一度だけ実行すること。

本機能が提供するStepFunctionsへの再送処理は、前回ジョブが成功（ステータスがCOMPLETED）している場合に処理を行うことから、StepFunctionsTaskSuccessSenderのsendメソッド利用には以下の制約があるため注意が必要である。

- ジョブ実行中以外はsendメソッドの呼び出しは行えない。

  - StepFunction送信結果テーブルの主キーとなる情報（ジョブインスタンスID）は、現在のジョブ実行情報から取得しているためである。

- sendメソッドの呼び出しは、タスクレットモデルで実装されたStep（Tasklet）で行う必要がある。チャンクモデルのItemProcessoerからの呼び出しは行えない。

  - １ジョブの正常終了に対して、StepFunciton送信結果テーブルのDBコミットと、StepFunctionsへの送信がされることが前提のトランザクションモデルのため、チャンクモデルのように中間コミットが発生する中でsendメソッドを呼び出してしまうとデータの整合性が取れない。

  - チャンクモデルの場合は、チャンクモデルでの本処理のStepの後に、後処理のStepとしてTaskletを定義して、sendメソッドを呼び出すように実装すること。

- タスクレットモデル、チャンクモデルのいずれの場合でも、複数Stepで構成されたジョブでは、最後のStepのTaskletでsendメソッドを呼び出すこと。

  - StepFunctionsへの送信処理を途中のStepで実装した場合、ジョブの実行エラー時にStepFunctionsへの送信のStepまで正常終了していると、ジョブ再実行の際、ジョブのリスタート扱いになるため、当該StepはスキップされてStepFunctionsへの送信処理が呼ばれない可能性がある。

## 利用例

### pom.xml

本機能を利用するためには、以下の依存関係の設定が必要である。

\<dependencies\>

\<dependency\>

\<groupId\>jp.or.kkh.yysk\</groupId\>

\<artifactId\>yysk-fw-common\</artifactId\>

\</dependency\>

\<dependency\>

\<groupId\>jp.or.kkh.yysk\</groupId\>

\<artifactId\>yysk-fw-batch\</artifactId\>

\</dependency\>

\</dependencies\>

### JobConfigの作成

Job、Step、TaskletまたはItemProcessorといった、ジョブのBean定義を行う。

[Spring Batchのドキュメント](https://docs.spring.io/spring-batch/reference/job/configuring.html)を参照のこと。

Spring Bootベースではないため注意が必要だが、[TERASOLUNA Batchの開発者ガイド](https://terasoluna-batch.github.io/guideline/current/ja/)も参考にするとよい。

@Configuration

@RequiredArgsConstructor

public class JBA010101002JobConfig{

// コンストラクタインジェクションによるDI

private final JobRepository createJobRepository; //(1)

private final PlatformTransactionManager transactionManager;

private final JBA010101002Tasklet jba010101002;

// JobのBean定義

@Bean

public Job jba010101002(JobExecutionListener listener) {

// ジョブID（Spring BatchではJobName（ジョブ名）で扱われる）の指定

return new JobBuilder("JB_A0101_01_002", createJobRepository)

.listener(listener) // (2)

.start(jba010101002Step01())

.build();

}

// StepのBean定義

@Bean

public jba010101002Step01(){

return new StepBuilder("JB_A0101_01_002Step01"), createJobRepository)

.tasklet(jba010101002, transactionManager)

.build();

}

}

1)  本機能にてBean定義したJobRepositoryを利用するため、Bean名と同名のフィールド名で定義する。

2)  JobExecutionListner（DefaultJobExecutionListener）をDIし、JobBuilder.listenerメソッドで登録することで、ジョブ開始終了時の業務ログ出力が出力されるようにすること。

### TaskletまたはItemProcessorの作成

TaskletやItemProcessorに対象ジョブの業務ロジックを記述する。利用方法の詳細は、[Spring Batchのドキュメント](https://docs.spring.io/spring-batch/reference/step/tasklet.html#exampleTaskletImplementation)を参照のこと。Spring Bootベースではないため注意が必要だが、[TERASOLUNA Batchの開発者ガイド](https://terasoluna-batch.github.io/guideline/current/ja/)も参考にするとよい。

なお、バッチの場合、大きなサイズのファイルや、大量のDBレコードからデータの読込・書込を行うケースがあるが、性能面に配慮したFileItemReader/WriterやMyBatisCursorItemReader、MyBatisBatchItemWriterによるデータ処理を行うことができる。それらの実装手順については、[Spring BatchのItemReader/ItemWriterのドキュメント](https://spring.pleiades.io/spring-batch/reference/readersAndWriters.html)や[TERASOLUNAのデータベースアクセス](https://terasoluna-batch.github.io/guideline/current/ja/Ch05_DBAccess.html)の実装例を参考にすること。

ここでは、Taskletの実装例を示す。

@Component

@Slf4j

@RequiredArgsConstructor

public class JBA010101002Tasklet implements Tasklet {

private static final ApplicationLogger appLogger = LoggerFactory.getApplicationLogger(log);

private final FlatFileItemReader\<TodoRecord\> todoListFileReader;

private final TodoRepository todoRepository;

@Override

public RepeatStatus execute(StepContribution contribution, ChunkContext chunkContext) throws Exception {

appLogger.debug("Tasklet実行");

// ジョブパラメータの取得

StepExecution stepExecution = chunkContext.getStepContext().getStepExecution();

String param01 = stepExecution.getJobParameters().getString("param01");

String param02 = stepExecution.getJobParameters().getString("param02");

appLogger.debug("param01:{},param02:{}", param01, param02);

// FileItemReaderを使ったファイルの読み込みの例

ExecutionContext jobExecutionContext = stepExecution.getJobExecution().getExecutionContext();

jobExecutionContext.put("input.file.name", "files/input/todolist.csv");

ExecutionContext executionContext = stepExecution.getExecutionContext();

TodoRecord item;

try {

todoListFileReader.open(executionContext);

// ファイル件数分の繰り返し

while ((item = todoListFileReader.read()) != null) {

log.debug(item.toString());

Todo todo = Todo.builder().todoTitle(item.getTodoTitle()).build();

…// 業務処理

}

// この例では省略するが、FileItemWriterやMyBatisBatchItemWriterを利用し書き込み

} finally {

todoListFileReader.close();

}

return RepeatStatus.FINISHED;

}

}

### ディレード処理方式でのジョブ起動

「FW_J_COMMON_15_非同期処理実行依頼」機能のAPIを利用して、SQSのキューへ非同期実行依頼のメッセージを送信する。

後方のディレード処理用のAPでは、「FW_J_BATCH_03_非同期処理実行制御」機能を利用して、キューからメッセージを受信すると、本機能に受け渡され、ジョブが実行される。

利用方法の詳細は、「FW_J_COMMON_15_非同期処理実行依頼」および「FW_J_BATCH_03_非同期処理実行制御」のソフトウェアフレームワーク機能設計書を参照のこと。

### 純バッチ処理方式でのジョブ起動

#### application.yml

純バッチ方式で起動するための最低限の設定を以下に示す。

spring:

batch:

job:

enabled: false \#SpringBatchのデフォルト設定を無効化

thread:

virtual:

enabled: true \#仮想スレッドの有効化

yysk:

batch:

type: standard \#(1)

1)  純バッチ処理方式の場合は、yysk.batch.typeプロパティに「standard」の設定が必要なことに注意すること。

開発や単体／処理結合テスト時のStepFunctionsへの送信処理をスキップした設定を以下に示す。

spring:

batch:

job:

enabled: false \#SpringBatchのデフォルト設定を無効化

thread:

virtual:

enabled: true \#仮想スレッドの有効化

yysk:

batch:

type: standard \#純バッチ処理方式を指定

standard:

sfn:

sfn-enabled: true \#StepFunctionsへの送信をスキップするスタブ機能を有効化

#### メインクラス

Spring Bootのメインクラスの実装例を示す。終了コードの返却のために、通常のWebアプリケーションでのmain関数と異なるため注意すること。

- SampleApplication.java

@SpringBootApplication

public class SampleApplication {

public static void main(String\[\] args) {

System.exit( // (1)

SpringApplication.exit(

SpringApplication.run(SampleApplication.class, args)));

}

}

1)  純バッチの場合は、コマンド実行のため、終了コードを返却する必要がある。System.exitと SpringApplication.exit を指定することで、終了コードを呼び出し元へ返却する処理が有効化する。

#### アプリケーションの起動

- ローカル起動時のJavaコマンドの実行例

開発端末等、ローカルでのジョブの起動方法を以下に示す。

java -jar app.jar --spring.batch.job.name=JB_A0101_01_001 param01=someValue param02=anotherValue

- Step Functionsのワークフロー定義からAWS Batchのジョブを呼び出すための記載例

通常、純バッチ処理方式によるAPは、Step Functionsを経由してAWS Batch上のコンテナで動作するバッチAPが起動し、ジョブ実行させる。

ここでは、JB_A0101_01_001の実行結果をJB_A0101_01_002に受け渡す例を記載する。

1.  Dockerfileの作成

以下に、前方ジョブ（JB_A0101_01_001）のDockerfileでの、Javaコマンドの記載例を示す。

なお、実行時のコマンド引数をどこまで、DockerfileのENTRYPOINT、CMDに含めるかは、実際のAPの再利用性に合わせて定義すること。例えばコンテナイメージを使ってジョブ定義をする場合、AWS BatchまたはStep Functionsのステートマシンから上書きできるように、ジョブ名やバッチの引数は記載しない、もしくは、CMDに記載するなどの配慮が必要である。

ENTRYPOINT \[ "java", "-jar", "app.jar"\]

CMD \[ "--xxxx=aaaa", “--yyyy=bbbb"\]

2.  AWS Batchのジョブ定義の作成

上記のDockerfileをもとにコンテナイメージを作成しECRにデプロイするとともに、コンテナイメージを利用したAWS Batchのジョブ定義を行っておく。

ジョブ定義の実装方法は省略するが、詳細は[AWS Batchの開発者ガイド](https://docs.aws.amazon.com/ja_jp/batch/latest/userguide/job_definitions.html)を参照すること。

なお、「spring.profiles.active」プロパティ（SPRING_PROFILES_ACTIVE環境変数）は、環境に応じてSSMパラメータストアからジョブ定義等に設定されるよう指定しておくとよい。

3.  Step Functionsのステートマシン定義の作成

Step Functionのステートマシンのタイプ「タスク」（Task）にてAWS Batchの呼び出しを行うように定義する。AWS Batchを呼び出す場合、Step Functionがリクエストの完了を待ってから次の状態に進む「ジョブの実行（.sync）」パターンを用いる必要がある。ResourceフィールドのリソースURIの後に「.sync」のサフィックスを追加すること。

また、後続ジョブの呼び出しにあたっては、タスクトークン（{% \$states.context.Task.Token %}）が必要となるため、EcsPropertiesOverride:TaskPropertiesのEnvironment フィールドを用いた環境変数、（またはCommandフィールドによるオプション引数）を経由して、AWS Batchへ引き渡すこと。

※タスクトークンを引き渡す際、Commandフィールドの非オプション引数（「--」がないコマンドライン引数）で値を受け渡してしまうと、毎回異なる値が設定されることになり、ジョブパラメータが毎回異なる値で設定されてしまうことになる。この設定ではSpring Batchや本機能で提供するジョブの重複実行制御が有効にならないため、注意すること。

詳細は[AWS BatchとStep Functionsの連携に関するAWSの開発者ガイド](https://docs.aws.amazon.com/ja_jp/step-functions/latest/dg/connect-to-resource.html#connect-sync)を参照すること。

- Step Functionsのワークフロー定義の記載例

Step Functionsの記述方式については、[AWS StepFunctionsの開発ガイド](https://docs.aws.amazon.com/ja_jp/step-functions/latest/dg/welcome.html)を参照すること。

※実行時のコマンド引数は、Dockerfilie側の定義と整合を取り、APの特性に合わせて定義すること。

StartAt: BatchJob1

QueryLanguage: JSONata

States:

BatchjJob1:

Type: Task

Resource: arn:aws:states:::batch:submitJob.sync

Arguments:

EcsPropertiesOverride:

JobDefinition: "java-batch-job:1"

JobName: "JB_A0101_01_001"

JobQueue: "yysk-java-batch-queue"

TaskProperties:

\- Containers:

\- Command:

\# ジョブのコマンド引数の上書きの例

\- "--spring.profile.active","prod"

\# ジョブ名を指定する

\- --spring.batch.job.name=JB_A0101_01_001

\# StepFunctionからジョブパラメータを指定する例

\- "param01=someValue"

\- "param02=anotherValue"

\# 後続ジョブへデータを受け渡すジョブは、環境変数を経由してタスクトークンを受け渡す

\- Environment:

\- Name: TASK_TOKEN

Value: "{% \$states.context.Task.Token %}"

\# 後続ジョブへのデータを受け渡す場合は、必要に応じてパラメータを整形する（省略可能）

Output:

jobResult: "{% \$states.result.list %}"

Next: BatchJob2

BatchjJob2:

Type: Task

Resource: arn:aws:states:::batch:submitJob.sync

Arguments:

EcsPropertiesOverride:

JobDefinition: "java-batch-job:1"

JobName: "JB_A0101_01_002"

JobQueue: "yysk-java-batch-queue"

\# 前方ジョブの結果をコマンド引数としてジョブパラメータ(この例ではinput)に引き渡す例

TaskProperties:

\- Containers:

\- Command:

\- "--spring.profile.active","prod"

\- --spring.batch.job.name=JB_A0101_01_002

\# JSONataによる記法で前方ジョブのOutputのデータ（この例ではjobResult）を取得

\- "{% ‘input=' & \$states.input.jobResult %}"

\- "param02=anotherValue"

End: true

- 前方ジョブの処理結果をStep Functionsへ受け渡す場合のTaskletの実装例

後続ジョブへの値の受け渡し例（ジョブ：JB_A0101_01_001）

@Slf4j

@RequiredArgsConstructor

public class JB_A0101_01_001Tasklet implements Tasklet {

private final ObjectMapper objectMapper;

// Step Functionsの成功終了通知用クラスをDI

private final StepFunctionsTaskSuccessSender stepFunctionsTaskSuccessSender;

// Step Functionsへの返却のためのタスクトークンを環境変数TASK_TOKENより取得

@Value(“#{systemEnvironment\[‘TASK_TOKEN’\]}”)

private String taskToken;

@Override

public RepeatStatus execute(StepContribution contribution, ChunkContext chunkContext) throws Exception {

// 例外処理を省略しているが、実装時は適切にエラーハンドリングすること。

// omitted

// 後続ジョブへ引き継ぐ処理結果（json形式の文字列）を生成

Map\<String, String\> resultMap = new HashMap\<\>();

// 処理結果を渡す例（この例ではリストの値）

resultMap.put(“list”, List.of(…));

String resultJson = objectMapper.writeValueAsString(resultMap);

// Step Functionsへタスク成功の通知を送信

stepFunctionsTaskSuccessSender.send(taskToken, resultJson);

return RepeatStatus.FINISHED;

}

}

- 前方ジョブからの処理結果を後続のジョブで受け取る例（ジョブ：JB_A0101_01_002）

@Component

@Slf4j

@RequiredArgsConstructor

public class JB_A0101_01_002Tasklet implements Tasklet {

private final ObjectMapper objectMapper;

@Override

public RepeatStatus execute(StepContribution contribution, ChunkContext chunkContext) throws Exception {

// 先行ジョブの処理結果をジョブパラメータより取得

StepExecution step Execution = chunkContext.getStepContext().getStepExecution();

// 先行ジョブの処理結果が格納されたinputパラメータ（json文字列）を展開

String inputJson = stepExecution.getJobParameters().getString("input");

Map\<String, String\> inputMap = objectMapper.readValue(inputJson

, new TypeReference\<List\<String\>\>() {});

// Omitted

return RepeatStatus.FINISHED;

}

}

なお、Taskletが@StepScopeの場合は、@Valueでもパラメータを受け取ることができる。

@Component

@StepScope // StepScopeの場合

@Slf4j

@RequiredArgsConstructor

public class JB_A0101_01_002Tasklet implements Tasklet {

private final ObjectMapper objectMapper;

// @Valueで先行ジョブの処理結果をジョブパラメータより取得

@Value(#{jobParameters\[‘input’\]})

private String inputJson

@Override

public RepeatStatus execute(StepContribution contribution, ChunkContext chunkContext) throws Exception {

String inputJson = stepExecution.getJobParameters().getString("input");

Map\<String, String\> inputMap = objectMapper.readValue(inputJson

, new TypeReference\<List\<String\>\>() {});

// Omitted

return RepeatStatus.FINISHED;

}

}

## その他

### システム基盤とのインタフェース

純バッチ実行に関しては、EventBridge、Step FunctionsやAWS Batchとの連携が必要になるため、システム基盤開発者と協力して、環境構築する必要がある。

### 利用するDBテーブル

本機能が利用するテーブルを以下の表に示す。

Spring Batchのメタデータテーブルは、共通カラムを持たない。メタデータテーブルの詳細情報は、[SpringBatchメタテーブルについてのAppendix](https://spring.pleiades.io/spring-batch/reference/schema-appendix.html)を参照すること。

本機能で利用するテーブルは、あらかじめRDB上に作成しておくこと。

| テーブル名（論理） | テーブル名（物理） | 説明 |
| --- | --- | --- |
| ジョブインスタンステーブル | batch_job_instance | Spring Batchのメタデータテーブル（batch_job_instance）の永続化用。 |
| ジョブ実行テーブル | batch_job_execution | Spring Batchのメタデータテーブル（batch_job_execution）の永続化用。 |
| ジョブ実行パラメータテーブル | batch_job_execution_params | Spring Batchのメタデータテーブル（batch_job_execution_params）の永続化用。 |
| ジョブ実行コンテキストテーブル | batch_job_execution_context | Spring Batchのメタデータテーブル（batch_job_execution_context）の永続化用。 |
| ステップ実行テーブル | batch_step_execution | Spring Batchのメタデータテーブル（batch_step_execution）の永続化用。 |
| ステップ実行コンテキストテーブル | batch_step_execution_context | Spring Batchのメタデータテーブル（batch_step_execution_context）の永続化用。 |
| 重複実行制御用ロックテーブル | t_job_duplicate_control | 重複実行かどうかを判別するためのテーブル。 |
| StepFunction送信結果テーブル | t_sfn_send_result | StepFunctionsへの送信結果を保持するテーブル |

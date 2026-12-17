# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_04：フロー処理AP実行制御（Step Functions））

## 機能概要

### 概要

起動契機がStep Functionsの場合に、Step FunctionsからAWS Batchを経由して業務APを起動し、フロー処理を構成するビジネスロジックを実行する一連の制御機能を提供する。
フロー処理におけるジョブの起動、ジョブの実行状態の管理、後続ジョブの呼び出し機能を提供する。

本システムのフロー処理方式を実現し、信頼性の高いバッチ処理を効率よく開発するため、以下の機能を提供する。

- 複数ジョブで作られたジョブフローでの後続ジョブへの値の受け渡し機能の提供

  - ジョブの結果を後続ジョブの起動キーに含められるように値の受け渡しを可能とする。

- 共通のジョブ実行制御機能の利用

  - ジョブの定義、ジョブ実行状況の管理と再実行などの共通機能は、「FW_J_BACKEND_03 バッチAP実行制御（EventBridge）」の機能を利用する。
  - ジョブの起動は、「FW_J_BACKEND_03 バッチAP実行制御（EventBridge）」のStandardApplicationRunnerを継承したFlowApplicationRunnerにより行う。
  - 重複実行制御は、「FW_J_BACKEND_28 重複実行制御」の機能を利用する。

### API一覧

本機能の独自APIとして、フロー処理におけるStep Functionsのワークフローを介した後続ジョブへのデータ受け渡しのためのAPIと、フロー処理のジョブ実行クラスを提供する。

ジョブの実行前、実行後のイベントをハンドリングするDefaultJobExecutionListenerは、「FW_J_BACKEND_03 バッチAP実行制御（EventBridge）」のAPIであり、JobConfigのJobBuilder.listenerに登録して利用する。詳細は「FW_J_BACKEND_03 バッチAP実行制御（EventBridge）」のソフトウェアフレームワーク機能設計書を参照すること。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| フロー処理の後続ジョブへデータの受け渡し | StepFunctionsTaskSuccessSender.[send(String taskToken, String output)メソッド](#sendstring-tasktoken-string-outputメソッド) | 後続ジョブにデータを受け渡し、ジョブ終了をStepFunctionsに送信する。 |
| フロー処理の後続ジョブへの再送処理 | StepFunctionsTaskSuccessSender.[resend(String taskToken, String output)メソッド](#resendstring-tasktoken-string-outputメソッド) | 前回後続ジョブに送信したデータを、StepFunctionsに再送する。 |
| フロー処理の後続ジョブのデフォルト実装 | [DefaultStepFunctionsTaskSuccessSenderクラス](#defaultstepfunctionstasksuccesssenderクラス) | StepFunctionsTaskSuccessSenderのデフォルト実装。後続ジョブにデータを受け渡し、ジョブ終了をStepFunctionsに送信する。 |
| フロー処理のジョブ実行 | [FlowApplicationRunnerクラス](#flowapplicationrunnerクラス) | StandardApplicationRunnerクラス（FW_J_BACKEND_03）を継承し、フロー処理のジョブを実行する。ジョブインスタンスが既に完了している場合は、前回送信結果のStep Functionsへの再送を行う。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot: spring-boot-starter-batch-jdbc | Spring BootアプリケーションでSpring Batchを利用するためのスターターパッケージ。ジョブの実行状態を管理するメタテーブルを利用する。 |
| software.amazon.awssdk:sfn | Amazon Step Functionsと連携するためのライブラリ。<br>フロー処理AP実行制御にて、後続ジョブとの連携を実現するためにStep FunctionsのAPIを利用する。 |
| FW_J_BACKEND_13 DBアクセス制御（RDB） | SWFWが提供するRDBへのアクセスを提供する機能。ジョブ実行状態のメタデータをRDBにて管理するために利用する。 |
| FW_J_BACKEND_03 バッチAP実行制御（EventBridge） | ジョブの定義、ジョブ実行状況の管理と再実行などの共通機能に利用する。 |
| FW_J_BACKEND_05 入力チェック | ジョブパラメータの妥当性検証に利用する。 |
| FW_J_BACKEND_06 集約例外ハンドリング | ジョブ実行中に発生した例外のハンドリングに利用する。 |
| FW_J_BACKEND_11 プロパティ管理 | クラウド環境の接続情報や性能評価に関わる設定値の読み込みに利用する。 |
| FW_J_BACKEND_28 重複実行制御 | 重複実行の検知と防止に利用する。 |

### コンポーネント構成

本機能を構成するコンポーネントの構成図と一覧を以下に示す。

```mermaid
flowchart LR
    classDef lib fill:#d9d9d9,stroke:#000000
    classDef impl fill:#ffc000,stroke:#000000
    classDef biz fill:#a9d18e,stroke:#000000

    subgraph MAIN[" "]
        StepFunctions["Step Functions"]:::lib
        AwsBatch["AWS Batch"]:::lib
        SpringApp["SpringApplication"]:::biz
        StdRunner["StandardApplicationRunner（FW_J_BACKEND_03）"]:::impl
        FlowRunner["FlowApplicationRunner"]:::impl
        FlowBatchConfig["FlowBatchConfig"]:::impl
        SenderIf["StepFunctionsTaskSuccessSender"]:::impl
        DefaultSender["DefaultStepFunctionsTaskSuccessSender"]:::impl
        SfnClient["SfnClient"]:::lib
        SfnResult[("StepFunction送信結果")]:::impl
        JobListener["DefaultJobExecutionListener"]:::impl

        JobConfig["JobConfig"]:::biz
        Job["Job"]:::biz
        Step["Step"]:::biz
        Tasklet["Tasklet"]:::biz
        JobOperator["JobOperator"]:::lib
        JobRepository["JobRepository"]:::lib
        JobExecInfo[("ジョブ実行情報")]:::lib
        JobSyncMgr["JobSynchronizationManager"]:::lib
        BatchLogAspect["BatchLogAspect"]:::impl
        KenpoappConverter["KenpoappJobParametersConverter"]:::impl

        AppEventPub["ApplicationEventPublisher"]:::lib
        ExitCodeGen["JobExecutionExitCodeGenerator"]:::lib

        StepFunctions --> AwsBatch --> SpringApp
        SpringApp --> FlowBatchConfig
        FlowBatchConfig --> FlowRunner
        FlowRunner -->|extends| StdRunner
        FlowRunner --> SenderIf
        SpringApp --> JobConfig
        StdRunner --> AppEventPub --> ExitCodeGen
        StdRunner --> JobOperator
        StdRunner --> KenpoappConverter
        JobConfig --> Job --> Step --> Tasklet
        Job --> JobListener
        JobOperator --> Job
        JobOperator --> JobRepository --> JobExecInfo
        BatchLogAspect --> JobRepository
        Tasklet --> DefaultSender
        DefaultSender --> SenderIf
        DefaultSender --> SfnResult
        DefaultSender --> JobSyncMgr
        DefaultSender --> SfnClient --> StepFunctions
    end

    subgraph LEGEND["凡例"]
        direction TB
        L1["ソフトウェアフレームワーク（ライブラリ利用）"]:::lib
        L2["ソフトウェアフレームワーク（実装）"]:::impl
        L3["業務コンポーネント（実装・定義）"]:::biz
        L1 ~~~ L2 ~~~ L3
    end

    MAIN ~~~ LEGEND
    classDef invisible fill:transparent,stroke:transparent,color:transparent;
    class MAIN invisible
```

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| ― | Step Functions | AWSが提供するフロー制御を行うサービス。フロー処理のジョブフロー制御を行う。ステートマシンは業務APで作成する。 |
| ― | AWS Batch | AWSが提供するバッチ実行サービス。Step Functionsのタスクステートから呼び出され、業務APのバッチ処理（SpringApplication）を起動する。ジョブ定義は業務APで作成する。 |
| ― | StepFunction送信結果 | StepFunctionsへの送信結果を保持するテーブル。 |
| 業務APに依存 | SpringApplication | フロー処理のバッチAPのSpring Bootアプリケーションクラス。 |
| 業務APに依存 | JobConfig | 業務APのジョブ設定クラス。 |
| 業務APに依存 | Job | ジョブを表すSpring Batchのインタフェースを実装したもの。業務APのJobConfigでJobBuilderにより定義する。 |
| 業務APに依存 | Step | ジョブを構成する処理単位を表すSpring Batchのインタフェースを実装したもの。業務APのJobConfigでStepBuilderにより定義する。 |
| 業務APに依存 | Tasklet | Spring BatchのTaskletインタフェースを実装し、ジョブの実処理を記述するクラス。 |
| org.springframework.batch.core.launch | JobOperator | ジョブ実行するクラス。 |
| org.springframework.batch.core.repository | JobRepository | ジョブ実行情報を更新・管理するクラス。 |
| org.springframework.batch.core.scope.context | JobSynchronizationManager | Spring Batchのクラス。現在のスレッドに紐づくジョブのコンテキスト情報を取得する。 |
| org.springframework.context | ApplicationEventPublisher | Spring Frameworkのインタフェース。ApplicationEventを発行し、購読するApplicationListenerへ通知する。 |
| org.springframework.boot.batch.autoconfigure | JobExecutionExitCodeGenerator | Spring Bootの自動構成で定義されるBean。ApplicationListenerとExitCodeGeneratorを実装し、JobExecutionのBatchStatusに基づく終了コードを返却する。 |
| software.amazon.awssdk.services.sfn | SfnClient | AWS SDK for Java v2のStep FunctionsのAPIクライアント。後続ジョブへの成功通知（sendTaskSuccess）を送信する。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.listener | DefaultJobExecutionListener | 共通リスナークラス。業務APはJob設定のListenerに登録する必要がある。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.aspect | BatchLogAspect | ジョブの共通ログ出力クラス。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.standardbatch | StandardApplicationRunner | 共通のジョブ実行クラス（FW_J_BACKEND_03 バッチAP実行制御（EventBridge）で定義）。フロー処理方式では、本クラスを継承したFlowApplicationRunnerを利用する。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.flow | FlowApplicationRunner | StandardApplicationRunnerを継承し、フロー処理のジョブを実行するクラス。ジョブインスタンスが既に完了している場合に、前回送信結果をStep Functionsへ再送する。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.flow.config | FlowBatchConfig | kenpoapp.batch.typeが「flow」の場合に、FlowApplicationRunnerをBeanとして登録する設定クラス。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.sfn | StepFunctionsTaskSuccessSender | フロー処理のジョブ実行時にStep Functionsと連携するインタフェース。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.sfn | DefaultStepFunctionsTaskSuccessSender | StepFunctionsTaskSuccessSenderの実装クラス。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.core.converter | KenpoappJobParametersConverter | カンマ区切りのジョブパラメータに対応するコンバータクラス。 |

Spring Batch のコンポーネント構成の詳細は、[Spring Batchのドキュメント](https://docs.spring.io/spring-batch/reference/domain.html)、TERASOLUNA Batchの[Spring Batchの基本構造](https://terasoluna-batch.github.io/guideline/current/ja/Ch02_SpringBatchArchitecture.html#Ch02_SpringBatchArch_Overview_BasicStructure)や[処理全体の流れ](https://terasoluna-batch.github.io/guideline/current/ja/Ch02_SpringBatchArchitecture.html#Ch02_SpringBatchArch_Arch_ProcessFlow)を参照のこと。

ジョブ実行の共通機能の詳細については、「FW_J_BACKEND_03 バッチAP実行制御（EventBridge）」を参照のこと。

### 実現方式

#### ジョブ実行のフレームワークの提供

ジョブ実行のフレームワークは、Spring Batchの標準機能を用いて実現する。詳細は、「FW_J_BACKEND_03 バッチAP実行制御（EventBridge）」の「[ジョブ実行のフレームワークの提供](FW_J_BACKEND_03_バッチAP実行制御（EventBridge）_ソフトウェアフレームワーク機能設計書.md#ジョブ実行のフレームワークの提供)」を参照のこと。

#### ジョブの実行状況の永続化

ジョブの実行状況は、Spring BatchのJobRepositoryの機能を用いてRDBへ永続化する。詳細は、「FW_J_BACKEND_03 バッチAP実行制御（EventBridge）」の「[ジョブの実行状況の永続化](FW_J_BACKEND_03_バッチAP実行制御（EventBridge）_ソフトウェアフレームワーク機能設計書.md#ジョブの実行状況の永続化)」を参照のこと。

#### ジョブ実行時の重複実行制御

Spring Batchの標準の重複実行防止の仕組み、および重複実行制御用ロックテーブルを用いた重複起動防止の実現方式については、「FW_J_BACKEND_28 重複実行制御」を参照のこと。

フロー処理方式におけるEventBridge SchedulerをトリガとしたStep Functionsでのジョブフロー実行については、EventBridge Schedulerによるイベントの重複配信の可能性があるが、EventBridge Schedulerのイベントの実行ID（ExecutionID）の値をname属性としたStep Functionsのステートマシンが起動することから、重複配信があった場合も、name属性が同じ値のステートマシンが起動できないことで、ジョブフロー自体が重複実行しないようになっている。

```mermaid
flowchart LR
    EB["EventBridge Scheduler"]

    subgraph SFN["AWS Step Functions（ステートマシンのname属性＝「execid_xxx」）"]
        subgraph FLOW["ジョブフロー"]
            direction LR
            J1["ジョブ1<br>AWS Batch"] --> J2["ジョブ2<br>AWS Batch"] --> J3["ジョブ3<br>AWS Batch"]
        end
    end

    NOTE["イベントの重複配信があっても同じExecutionIDになり、起動しようとするステートマシン（ジョブフロー）のname属性の値が同じになるため、二重起動できない"]

    EB -->|"ジョブフロー起動<br>ExecutionID=「execid_xxx」"| SFN
    EB -->|"ジョブフロー起動（重複）<br>ExecutionID=「execid_xxx」"| SFN
    NOTE -.- SFN
```

#### ジョブ名、ジョブパラメータの引き渡し方法

フロー処理方式では、Step FunctionsからAWS Batchが実行され、AWS Batchの開始により業務APのバッチ処理が呼び出される。\
ジョブ名、および、ジョブパラメータはJava実行時のコマンドライン引数に指定することで値の引き渡しを実現する。コマンドライン引数は、「--」から始まるオプション引数（または-Dオプションによる指定でもよい）をジョブ名、「--」で始まらない非オプション引数をジョブパラメータとして利用する。

コマンドの指定方法については、[アプリケーションの起動](#アプリケーションの起動)を参照。

ジョブパラメータの値の受け渡し方法を以下に記載する。

| 呼び出し元 | 呼び出し先 | 受け渡し方法 |
| --- | --- | --- |
| Step Functions | AWS Batch | Step Functionsのタスクステートでのパラメータ指定 |
| AWS Batch | Spring Batch | AWS Batchの環境変数にパラメータを指定 |

なお、[ジョブ実行時の重複実行制御](#ジョブ実行時の重複実行制御)に記載の通り、同一のジョブ名とジョブパラメータが呼ばれた場合、2回目以降のジョブは失敗扱いとなるため、ジョブ実行の度に異なるジョブパラメータを指定する必要がある。

ジョブフローでは、基本的に同じジョブパラメータを指定してジョブが呼び出されることになるため、Event Bridgeにて生成される実行IDをStep Functionsを経由してジョブパラメータに指定することで、毎回異なるジョブパラメータでの呼び出しを実現する。

#### ジョブパラメータでのカンマを含む文字列の受け渡し

受け取ったジョブパラメータの文字列をSpring Batchで扱うジョブパラメータの値に変換するためのデフォルトの変換クラスである、[DefaultJobParametersConverterクラス](https://docs.spring.io/spring-batch/docs/current/api/org/springframework/batch/core/converter/DefaultJobParametersConverter.html)は、ジョブパラメータを「key=value,type,identifying」という、カンマ区切りの形式を命名規則として変換する。なお、「value」（値）は、実際のパラメータ値を表す文字列、「type」（型）は実際のJavaのデータ型を指定できるオプション、「identifying」は、当該パラメータをジョブインスタンスの一意性判定（同一ジョブインスタンスの重複実行防止の判定）の対象に含めるかの論理値（デフォルトtrue）である。

本システムでは、後述する「[後続のジョブへのデータの受け渡し](#後続のジョブへのデータの受け渡し)」で説明するように、先行するジョブの実行結果を後続のジョブのジョブパラメータとして渡す際、JSON文字列や、処理対象のキー情報をカンマ区切りのリストとして渡すことがある。

カンマを含むジョブパラメータを扱うためのKenpoappJobParametersConverterクラスについては、「FW_J_BACKEND_03 バッチAP実行制御（EventBridge）」の「[ジョブパラメータでのカンマを含む文字列の受け渡し](FW_J_BACKEND_03_バッチAP実行制御（EventBridge）_ソフトウェアフレームワーク機能設計書.md#ジョブパラメータでのカンマを含む文字列の受け渡し)」を参照のこと。

#### ジョブパラメータの妥当性検証

ジョブパラメータの妥当性検証の仕組みについては、「FW_J_BACKEND_03 バッチAP実行制御（EventBridge）」と「FW_J_BACKEND_05 入力チェック」を参照のこと。

ジョブ起動時に妥当性検証に失敗するとInvalidJobParametersExceptionがスローされ、フロー処理方式の場合は本機能により、エラーログを出力しジョブが起動せずに終了する。ディレード処理方式の場合は、「FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）」による。

#### フロー処理方式での終了コード返却

フロー処理方式の場合は、JavaコマンドでOSプロセス起動されるため、コマンドにより実行されたジョブの処理結果に関して、終了コードの値で返却される。

実行失敗は主に2種類あり、ジョブの呼び出し自体に失敗した場合は失敗ステータスである255を返却し、ジョブ処理中の失敗時、Spring Boot/Spring Batchの標準機能に基づき、ジョブの実行ステータス（[BatchStatus](https://github.com/spring-projects/spring-batch/blob/main/spring-batch-core/src/main/java/org/springframework/batch/core/BatchStatus.java)）のEnumの序数に基づく終了コードが返却される。

SpringBoot/Spring BatchのAutoConfiguration機能で実現されている既存のコマンド実行の仕組みを拡張し、以下の処理を実現する。

1. mainメソッドにて、SpringApplication.exitメソッドを使用しジョブの実行結果に基づく終了コードの値を返却するようにする。さらにSystem.exitから呼び出すようにすることで、返却された終了コードをもとにプロセス終了するようにする。

2. 本機能が実装するフロー処理のジョブを実行するクラスであるFlowApplicationRunnerクラスは、「FW_J_BACKEND_03 バッチAP実行制御（EventBridge）」のStandardApplicationRunnerクラスを継承する。コマンド実行時に呼び出され、基底クラスのrunメソッドによりJobOperator.startまたはJobOperator#restartメソッドを実行してジョブ実行する。

3. また、基底クラスのStandardApplicationRunnerは、ApplicationEventPublisherAwareインタフェースも実装しApplicationEventを通知するApplicationEventPublisherを取得できる。ジョブ実行時JobOperator.startまたはJobOperator#restartメソッドから返却されるJobExecutionをApplicationEventとして、ApplicationEventPublisher.publishEventメソッドを使って、イベントを購読するApplicationListenerインタフェースを実装するクラスへ通知する。

4. Spring Boot/Spring Batch標準機能が提供するAutoConfigurationによりJobExecutionExitCodeGeneratorがBean定義されるが、ApplicationListenerインタフェースを実装しており、ApplicationEventPublisherに設定されたJobExecutionを受け取る。

5. JobExecutionExitCodeGeneratorはExitCodeGeneratorインタフェースを実装しており、JobExecutionのBatchStatusの値に基づき、SpringApplication.exitに終了コードを伝播することができる。

#### 後続のジョブへのデータの受け渡し

後続ジョブへのデータを受け渡す際は、AWS SDKの機能のSendTaskSuccessを用いてStep Functionsへ処理結果を返却するAPIを呼び出す。

詳細は[AWS Step Functionsのドキュメント](https://docs.aws.amazon.com/ja_jp/step-functions/latest/dg/welcome.html)、[AWS SDKのドキュメント](https://docs.aws.amazon.com/ja_jp/sdk-for-java/latest/developer-guide/java_sfn_code_examples.html)を参照すること。

本機能では、AWS SDKのAPIをラップしたStepFunctionsTaskSuccessSenderクラスを提供する。

SendTaskSuccessを用いて、StepFunctionsに処理結果を返却するためには、StepFunctionsがタスク実行時に発行するタスクトークンが必要となるため、Step Functionsのステートマシンの中で、AWS BatchのコンテナのOS環境変数を経由して受け渡すように、業務開発者が実装する。

ジョブの完了状態は、ジョブフロー（StepFunctionsのワークフロー）の状態と、AWS Batchで実行されるAPが管理するDB上のジョブの実行状態（Spring Batchのジョブ管理テーブル）の2か所で管理されるため、StepFunctionsがタスクを呼び出した後に、Step Functions側で異常が発生すると、APの実行状況に関係なく、タスクが中断されることから、「ジョブは成功したがStepFunctionsは失敗した」という不整合な状態になることがある。

特に、多重実行を実現するMapを使用した場合に、Map内の子ワークフローの1つでのタスク実行に失敗すると、他の子ワークフローが正常に実行されていても途中でタスクが中断されるため、不整合な状態が起きることがある。

ジョブフローが失敗したとき、StepFunctionsのリドライブ機能によりワークフローの再実行を行うが、例えば、Mapのフローを再実行する場合では、途中まで正常に実行されていた子ワークフロー上のジョブではフロー上は失敗していても、DB上は成功し正常に終了していることがあるため、もし何も対処を行わない場合には「[ジョブ実行時の重複実行制御](#ジョブ実行時の重複実行制御)」によりジョブの実行済例外が発生しシステムエラーとなり、StepFunctionsのタスクが正常終了せず、Spring Batchのジョブ管理テーブル群や業務のテーブルにDBパッチしないと復旧できない。このため、障害発生時のリカバリ運用が煩雑化する。

リカバリ運用を単純化するため、本機能は、当該ジョブインスタンスが正常終了していた場合には、処理はスキップし、前回ジョブ成功時にStepFunctionsへ送信した情報を永続化しておいたものを再送信することで、タスクを正常終了させ、リドライブ運用による自動リカバリを可能とする。

##### 初回ジョブ実行時

StepFunctionsへ処理結果を送信するとき、送信結果をStepFunctions送信結果テーブルに保存する。

そのとき、キー情報にはジョブのコンテキスト情報から取得したジョブインスタンスID（ジョブ名とジョブパラメータで一意となるID）を指定する。

##### ジョブ再実行時

ジョブ呼び出し時に、ジョブの実行済例外（JobInstanceAlreadyCompleteException）が発生した場合、基底クラスのStandardApplicationRunnerから呼び出されるhandleJobInstanceAlreadyCompleteメソッドを、FlowApplicationRunnerがオーバーライドして処理を行う。ジョブ名とジョブパラメータからジョブインスタンスIDを取得する。

StepFunctions送信結果テーブルに、ジョブインスタンスIDに該当する前回送信結果のレコードがあれば、StepFunctionsへ送信する。

StepFunctions送信にはタスクトークンも必要になるが、毎回異なる値が設定されるため初回ジョブ実行時の送信で使用した値ではない。

ソフトウェアフレームワークがタスクトークンを取得するためには、業務開発者が設定したタスクトークンの環境変数名を知る必要がある。

そのため、タスクトークンの環境変数名はプロパティ（「kenpoapp.standard.sfn.task-token-env-name」プロパティ）から取得できるようにしておき、業務APとSWFWで同じ環境変数名（通常は、デフォルトの「TASK_TOKEN」）を利用し取得できるようにする。

#### 例外ハンドリング

バッチAPの例外は、ジョブ実行時に発生する例外と、ジョブ実行中に発生する例外の2種類がある。

ジョブ実行時に発生する例外とは、ジョブIDやジョブパラメータの不備、ジョブの前回実行結果によってジョブ実行が制御されたときに発生する例外である。

##### ジョブ実行時の例外

Spring Batchの機能を用いてのジョブの実行制御と、「[ジョブ実行時の重複実行制御](#ジョブ実行時の重複実行制御)」を組み合わせることで例外を発生させる。

ジョブ実行時の例外をキャッチした場合には、エラーログを出力し、処理を失敗させる。

「[ジョブ実行時の重複実行制御](#ジョブ実行時の重複実行制御)」によって発生した例外をキャッチした場合は、警告ログを出力して処理を正常終了させる。このとき、「[後続のジョブへのデータの受け渡し](#後続のジョブへのデータの受け渡し)」に記載のとおり、前回ジョブ成功時の送信結果をStepFunctionsへ再送信し、ジョブフローの後続処理を継続する。

##### ジョブ実行中の例外

例外発生時にSpring Batchの機能を用いてのトランザクションのロールバックや、エラーログ出力を行う。

詳細は「FW_J_BACKEND_06 集約例外ハンドリング」も併せて参照すること。

#### ログ出力

ログ出力については、「FW_J_BACKEND_03 バッチAP実行制御（EventBridge）」の「[ログ出力](FW_J_BACKEND_03_バッチAP実行制御（EventBridge）_ソフトウェアフレームワーク機能設計書.md#ログ出力)」を参照のこと。DefaultJobExecutionListenerクラスによるジョブ開始・終了の業務ログ、BatchLogAspectによる性能ログ、スレッド間でのトレースIDの引き継ぎは、フロー処理方式でも同様である。

## 機能詳細

### API仕様

#### Spring Batchの標準機能のAPI

基本的には、Spring BatchのAPIを利用するため、[Spring Batchのドキュメント](https://docs.spring.io/spring-batch/reference/index.html)、[TERASOLUNA Batchの開発者ガイド](https://terasoluna-batch.github.io/guideline/current/ja/)を参照すること。

#### StepFunctionsTaskSuccessSenderインタフェース

Step Functionsへ後続ジョブへの値受け渡しを行うインタフェース。

デフォルト実装として、[DefaultStepFunctionsTaskSuccessSenderクラス](#defaultstepfunctionstasksuccesssenderクラス)を提供する。

#### DefaultStepFunctionsTaskSuccessSenderクラス

[StepFunctionsTaskSuccessSenderインタフェース](#stepfunctionstasksuccesssenderインタフェース)のデフォルト実装。StepFunctionsへ処理結果を送信し、送信結果をStepFunctions送信結果テーブルへ登録する。

##### send(String taskToken, String output)メソッド

###### 事前条件

ジョブから実行されていること。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| タスクトークン | taskToken | String | \- |
| タスクの出力データ | output | String | JSON文字列。 |

###### 出力情報

なし。

###### 処理ロジック

1. タスクの出力データをテーブルに登録

    タスクの出力データを、送信結果としてStepFunctions送信結果テーブルへ登録する。\
    主キーであるジョブインスタンスIDは、JobSynchronizationManagerクラスを用いて、現在のスレッドに紐づくジョブコンテキスト情報から取得する。

2. 成功通知リクエストの作成

    入力情報を用いて、成功通知リクエストを作成する。

3. 成功通知の送信

    成功通知リクエストを利用して、SfnClientのsendTaskSuccessを実行する。

###### 例外

- IllegalStateException

- JobSynchronizationManagerにてジョブのコンテキスト情報が取得できない場合、例外をスローする。

##### resend(String taskToken, String output)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| タスクトークン | taskToken | String | \- |
| タスクの出力データ | output | String | JSON文字列。 |

###### 出力情報

なし。

###### 処理ロジック

1. 成功通知リクエストの作成

    入力情報を用いて、成功通知リクエストを作成する。

2. 成功通知の送信

    成功通知リクエストを利用して、SfnClientのsendTaskSuccessを実行する。

###### 例外

- なし。

#### FlowApplicationRunnerクラス

フロー処理方式のジョブを実行するクラスであり、「FW_J_BACKEND_03 バッチAP実行制御（EventBridge）」のStandardApplicationRunnerクラスを継承する。コマンド実行時のジョブ実行（runメソッド）と、ジョブ実行結果のApplicationEventによる通知は基底クラスで行う。

本クラスでは、ジョブインスタンスが既に完了している場合の処理（前回送信結果のStep Functionsへの再送）を拡張する。

StandardBatchConfigの代わりにFlowBatchConfigにより、kenpoapp.batch.typeが「flow」の場合にBeanとして登録する。

##### handleJobInstanceAlreadyCompleteメソッド（オーバーライド）

基底クラスのStandardApplicationRunnerから、ジョブインスタンスが既に完了している（JobInstanceAlreadyCompleteException）場合に呼び出されるprotectedメソッドをオーバーライドする。

###### 事前条件

JobInstanceAlreadyCompleteExceptionが発生していること。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ジョブ名 | jobName | String | 実行対象のジョブ名（spring.batch.job.name）。 |
| ジョブパラメータ | jobParameters | JobParameters | ジョブ名とともにジョブインスタンスを特定する。 |

###### 出力情報

なし。

###### 処理ロジック

1. ジョブインスタンスIDの取得

    JobRepository.getJobInstanceにより、ジョブ名とジョブパラメータからジョブインスタンスを取得し、ジョブインスタンスIDを得る。

2. 前回送信結果の取得

    StepFunctions送信結果テーブルから、ジョブインスタンスIDに該当する前回送信結果（出力データ）を取得する。該当する送信結果がない場合は、何もせずに終了する。

3. タスクトークンの取得

    タスクトークンを、環境変数名（プロパティ「kenpoapp.standard.sfn.task-token-env-name」、デフォルト値「TASK_TOKEN」）の環境変数から取得する。環境変数が未設定の場合は、エラーログを出力し、SystemExceptionをスローする。

4. 成功通知の再送

    前回送信結果の出力データとタスクトークンを用いて、StepFunctionsTaskSuccessSenderのresendメソッドを呼び出し、成功通知を再送する。

###### 例外

- タスクトークンの環境変数が未設定の場合は、SystemExceptionをスローする。

##### run(ApplicationArguments args)メソッド（基底クラスから継承）

run(ApplicationArguments args)メソッドの処理は、基底クラスのStandardApplicationRunnerクラスと同一である（詳細は「FW_J_BACKEND_03 バッチAP実行制御（EventBridge）」を参照）。フロー処理方式での呼び出し時の仕様を以下に示す。

###### 事前条件

JavaコマンドでOSプロセスとして起動されていること。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| コマンドライン引数 | args | ApplicationArguments（org.springframework.boot） | 「--」から始まるオプション引数（または-Dオプション）をジョブ名、「--」で始まらない非オプション引数をジョブパラメータとして利用する。 |

###### 出力情報

なし。（ジョブの実行結果はJobExecutionとしてApplicationEventで通知し、終了コードに反映する。）

###### 処理ロジック

1. ジョブ名とジョブパラメータの取得

    コマンドライン引数から、オプション引数をジョブ名、非オプション引数をジョブパラメータとして取得する。

2. ジョブの実行

    JobOperator.startまたはJobOperator#restartメソッドを実行して、ジョブを実行する。

3. ジョブ実行結果の通知

    JobOperator.startまたはJobOperator#restartメソッドから返却されるJobExecutionを、ApplicationEventPublisher.publishEventメソッドでApplicationEventとして通知する。

    イベントを購読するApplicationListenerの実装として、JobExecutionExitCodeGeneratorが定義され、JobExecutionのBatchStatusに基づく終了コードを伝播する。

###### 例外

- ジョブの呼び出し自体に失敗した場合は、失敗ステータスである255を返却する。

- ジョブ起動時に妥当性検証に失敗した場合はInvalidJobParametersExceptionがスローされ、エラーログを出力してジョブが起動せずに終了する。

### プロパティ／環境変数

本機能で使用する設定は、Spring Bootのプロパティで設定する。

詳細は [Spring Framework のアプリケーションプロパティ設定一覧についてのドキュメント](https://docs.spring.io/spring-boot/appendix/application-properties/index.html)を参照のこと。

注意事項として、以下がある。

1. Spring Batch標準のコマンド実行機能が有効になり、アプリケーション起動時にJobConfigで定義した全ジョブが実行されないよう、「spring.batch.job.enabled」プロパティをfalseにする。

2. ディレード処理方式（async）、バッチ処理方式（standard）、フロー処理方式（flow）のいずれかを「kenpoapp.batch.type」設定で指定する。フロー処理方式の場合は「flow」を指定する。

3. フロー処理方式の場合は、「spring.batch.job.name」プロパティで、実行するジョブID（Spring Batchではジョブ名として扱われる）を指定する。通常はコマンドラインの引数で指定する。

また、Spring Boot3.2、Java21から、[仮想スレッドの対応](https://github.com/spring-projects/spring-boot/wiki/Spring-Boot-3.2-Release-Notes#support-for-virtual-threads)がされている。本システムのアプリケーションではSpring Bootのプロパティ「spring.threads.virtual.enabled」を「true」に設定することで、仮想スレッドによる動作を有効化することができる。これにより、スループットを大幅な改善が期待できる。詳細は、[Spring Bootのドキュメント](https://docs.spring.io/spring-boot/docs/current/reference/html/features.html#features.spring-application.virtual-threads)を参照のこと。

その他、ジョブ実行制御のメタデータテーブルの管理を行うため、本機能ではRDBとの接続情報の設定も必須である。ここでは省略するが、詳細は「FW_J_BACKEND_13 DBアクセス制御（RDB）」を参照すること。

以下の表に、プロパティを示す。

| プロパティ名称 | 必須 | 設定値<br>（ディレード） | 設定値<br>（フロー処理） | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- | --- |
| spring.batch.job.enabled | ○ | false | false | true | SpringBatch標準のコマンド実行機能が有効にならないようfalseにする。 |
| kenpoapp.batch.type | ○ | async | flow | - | バッチの起動タイプの指定。ディレード処理方式はasync、バッチ処理方式はstandard、フロー処理方式はflow。 |
| spring.batch.job.name | フロー処理方式の時のみ「○」 | 指定なし | 実行するジョブID<br>（Spring Batchのジョブ名） | - | -Dオプション等でJava実行時のコマンドラインで指定する。 |
| kenpoapp.standard.sfn.task-token-env-name | - | - | TASK_TOKEN | TASK_TOKEN | StepFunctionsへの成功通知のタスクトークン取得に利用する環境変数名。 |
| kenpoapp.standard.sfn.connection-timeout | - | | StepFunctions Clientの接続タイムアウト値（ミリ秒） | 5000 | StepFunctionsに接続するまでの待機上限時間（ミリ秒）。 |
| spring.threads.virtual.enabled | - | true | true | false | - |

なお、主にDBアクセスの性能ログ向けに、Repositoryクラス（MyBatisの@Mapper、@Repositoryアノテーションが付与されたクラス）のメソッドと、MyBatisBatchItemWriterクラスのwriteメソッドが呼び出されたときに処理で、メソッド開始、終了の旨と処理時間をTRACEレベルで出力するには、以下のプロパティを設定する。ログ出力がパフォーマンスに影響するため、開発、テスト時、必要な時のみ出力する。環境変数やSSMパラメータストア等を使用すると一時的に出力する設定がしやすい。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| logging.level.jp.or.kyoukaikenpo.kenpoapp.fw.batch.aspect.BatchLogAspect | \- | ログレベル | \- | TRACEに設定することで、 DBアクセス等の性能ログが出力。 |

#### application.ymlの記載例

フロー処理方式の場合のapplication.ymlの記載例を以下に示す。

```yaml
spring:
  batch:
    job:
      enabled: false #SpringBatchのデフォルト設定を無効化

  threads:
    virtual:
      enabled: true #仮想スレッドの有効化
kenpoapp:
  batch:
    type: flow #フロー処理方式を有効化
#   type: async #ディレードの場合はasync
#   type: standard #バッチ処理方式の場合はstandard
```

クラウド環境（各種テスト環境、本番環境）の場合、接続情報や性能評価に関わる設定はSystems Management パラメータストアに情報を設定し、「FW_J_BACKEND_11 プロパティ管理」機能を使って読み込むよう定義する。

詳細は「FW_J_BACKEND_11 プロパティ管理」を参照すること。

### フロー処理方式でのジョブ実行時の終了コード

フロー処理方式の場合は、JavaコマンドでOSプロセス起動されるため、コマンドにより実行されたジョブの処理結果に関して、終了コードの値で返却される。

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

### フロー処理方式での後続ジョブへのデータ受け渡し時の制約

後続ジョブへの処理結果の送信は、ジョブの最終STEPで一度だけ実行すること。

本機能が提供するStepFunctionsへの再送処理は、前回ジョブが成功（ステータスがCOMPLETED）している場合に処理を行うことから、StepFunctionsTaskSuccessSenderのsendメソッド利用には以下の制約があるため注意が必要である。

- ジョブ実行中以外はsendメソッドの呼び出しは行えない。

  - StepFunction送信結果テーブルの主キーとなる情報（ジョブインスタンスID）は、現在のジョブ実行情報から取得しているためである。

- sendメソッドの呼び出しは、タスクレットモデルで実装されたStep（Tasklet）で行う必要がある。チャンクモデルのItemProcessorからの呼び出しは行えない。

  - 1ジョブの正常終了に対して、StepFunction送信結果テーブルのDBコミットと、StepFunctionsへの送信がされることが前提のトランザクションモデルのため、チャンクモデルのように中間コミットが発生する中でsendメソッドを呼び出してしまうとデータの整合性が取れない。

  - チャンクモデルの場合は、チャンクモデルでの本処理のStepの後に、後処理のStepとしてTaskletを定義して、sendメソッドを呼び出すように実装すること。

- タスクレットモデル、チャンクモデルのいずれの場合でも、複数Stepで構成されたジョブでは、最後のStepのTaskletでsendメソッドを呼び出すこと。

  - StepFunctionsへの送信処理を途中のStepで実装した場合、ジョブの実行エラー時にStepFunctionsへの送信のStepまで正常終了していると、ジョブ再実行の際、ジョブのリスタート扱いになるため、当該StepはスキップされてStepFunctionsへの送信処理が呼ばれない可能性がある。

## 利用例

### pom.xml

本機能を利用するためには、以下の依存関係の設定が必要である。

```xml
<dependencies>
    <dependency>
        <groupId>jp.or.kyoukaikenpo.kenpoapp</groupId>
        <artifactId>kenpoapp-fw-common</artifactId>
    </dependency>
    <dependency>
        <groupId>jp.or.kyoukaikenpo.kenpoapp</groupId>
        <artifactId>kenpoapp-fw-batch</artifactId>
    </dependency>
</dependencies>
```

### JobConfigの作成

JobConfigの作成方法については、「FW_J_BACKEND_03 バッチAP実行制御（EventBridge）」の「[JobConfigの作成](FW_J_BACKEND_03_バッチAP実行制御（EventBridge）_ソフトウェアフレームワーク機能設計書.md#jobconfigの作成)」を参照のこと。フロー処理方式でも同様に、JobBuilder.listenerメソッドでDefaultJobExecutionListenerを登録する。

### TaskletまたはItemProcessorの作成

TaskletまたはItemProcessorの作成方法については、「FW_J_BACKEND_03 バッチAP実行制御（EventBridge）」の「[TaskletまたはItemProcessorの作成](FW_J_BACKEND_03_バッチAP実行制御（EventBridge）_ソフトウェアフレームワーク機能設計書.md#taskletまたはitemprocessorの作成)」を参照のこと。後続ジョブへデータを受け渡すTaskletの実装例は、「[アプリケーションの起動](#アプリケーションの起動)」の「前方ジョブの処理結果をStep Functionsへ受け渡す場合のTaskletの実装例」に示す。

### フロー処理方式でのジョブ起動

#### application.yml

フロー処理方式で起動するための最低限の設定を以下に示す。

```yaml
spring:
  batch:
    job:
      enabled: false #SpringBatchのデフォルト設定を無効化
  threads:
    virtual:
      enabled: true #仮想スレッドの有効化
kenpoapp:
  batch:
    type: flow # フロー処理方式の場合は、kenpoapp.batch.typeプロパティに「flow」の設定が必要
```

#### メインクラス

Spring Bootのメインクラスの実装例を示す。終了コードの返却のために、通常のWebアプリケーションでのmain関数と異なるため注意すること。

```java
@SpringBootApplication
public class SampleApplication {

    public static void main(String[] args) {
        System.exit( // (1)
                SpringApplication.exit(
                        SpringApplication.run(SampleApplication.class, args)));
    }
}
```

フロー処理方式の場合は、コマンド実行のため、終了コードを返却する必要がある。System.exitと SpringApplication.exit を指定することで、終了コードを呼び出し元へ返却する処理が有効化する。

#### アプリケーションの起動

- ローカル起動時のJavaコマンドの実行例

    開発端末等、ローカルでのジョブの起動方法を以下に示す。

    ```bash
    java -jar app.jar --spring.batch.job.name=JB_A0101_01_001 param01=someValue param02=anotherValue
    ```

- Step Functionsのワークフロー定義からAWS Batchのジョブを呼び出すための記載例

    通常、フロー処理方式によるAPは、Step Functionsを経由してAWS Batch上のコンテナで動作するバッチAPが起動し、ジョブ実行させる。

    ここでは、JB_A0101_01_001の実行結果をJB_A0101_01_002に受け渡す例を記載する。

    1. Dockerfileの作成

        以下に、前方ジョブ（JB_A0101_01_001）のDockerfileでの、Javaコマンドの記載例を示す。

        なお、実行時のコマンド引数をどこまで、DockerfileのENTRYPOINT、CMDに含めるかは、実際のAPの再利用性に合わせて定義すること。例えばコンテナイメージを使ってジョブ定義をする場合、AWS BatchまたはStep Functionsのステートマシンから上書きできるように、ジョブ名やバッチの引数は記載しない、もしくは、CMDに記載するなどの配慮が必要である。

        ```dockerfile
        ENTRYPOINT [ "java", "-jar", "app.jar" ]
        CMD [ "--xxxx=aaaa", "--yyyy=bbbb" ]
        ```

    2. AWS Batchのジョブ定義の作成

        上記のDockerfileをもとにコンテナイメージを作成しECRにデプロイするとともに、コンテナイメージを利用したAWS Batchのジョブ定義を行っておく。

        ジョブ定義の実装方法は省略するが、詳細は[AWS Batchの開発者ガイド](https://docs.aws.amazon.com/ja_jp/batch/latest/userguide/job_definitions.html)を参照すること。

        なお、「spring.profiles.active」プロパティ（SPRING_PROFILES_ACTIVE環境変数）は、環境に応じてSSMパラメータストアからジョブ定義等に設定されるよう指定しておくとよい。

    3. Step Functionsのステートマシン定義の作成

        Step Functionのステートマシンのタイプ「タスク」（Task）にてAWS Batchの呼び出しを行うように定義する。AWS Batchを呼び出す場合、Step Functionがリクエストの完了を待ってから次の状態に進む「ジョブの実行（.sync）」パターンを用いる必要がある。ResourceフィールドのリソースURIの後に「.sync」のサフィックスを追加すること。

        また、後続ジョブの呼び出しにあたっては、タスクトークン（{% $states.context.Task.Token %}）が必要となるため、EcsPropertiesOverride:TaskPropertiesのEnvironment フィールドを用いた環境変数、（またはCommandフィールドによるオプション引数）を経由して、AWS Batchへ引き渡すこと。

        ※タスクトークンを引き渡す際、Commandフィールドの非オプション引数（「--」がないコマンドライン引数）で値を受け渡してしまうと、毎回異なる値が設定されることになり、ジョブパラメータが毎回異なる値で設定されてしまうことになる。この設定ではSpring Batchや本機能で提供するジョブの重複実行制御が有効にならないため、注意すること。

        詳細は[AWS BatchとStep Functionsの連携に関するAWSの開発者ガイド](https://docs.aws.amazon.com/ja_jp/step-functions/latest/dg/connect-to-resource.html#connect-sync)を参照すること。

- Step Functionsのワークフロー定義の記載例

    Step Functionsの記述方式については、[AWS StepFunctionsの開発ガイド](https://docs.aws.amazon.com/ja_jp/step-functions/latest/dg/welcome.html)を参照すること。

    ※実行時のコマンド引数は、Dockerfile側の定義と整合を取り、APの特性に合わせて定義すること。

    ```yaml
    StartAt: BatchJob1
    QueryLanguage: JSONata
    States:
      BatchJob1:
        Type: Task
        Resource: arn:aws:states:::batch:submitJob.sync
        Arguments:
          EcsPropertiesOverride:
            JobDefinition: "java-batch-job:1"
            JobName: "JB_A0101_01_001"
            JobQueue: "kenpoapp-java-batch-queue"
            TaskProperties:
              - Containers:
                  - Command:
                      # ジョブのコマンド引数の上書きの例
                      - "--spring.profiles.active=prod"
                      # ジョブ名を指定する
                      - --spring.batch.job.name=JB_A0101_01_001
                      # StepFunctionからジョブパラメータを指定する例
                      - "param01=someValue"
                      - "param02=anotherValue"
                      # 後続ジョブへデータを受け渡すジョブは、環境変数を経由してタスクトークンを受け渡す
                    Environment:
                      - Name: TASK_TOKEN
                        Value: "{% $states.context.Task.Token %}"
        # 後続ジョブへのデータを受け渡す場合は、必要に応じてパラメータを整形する（省略可能）
        Output:
          jobResult: "{% $states.result.list %}"
        Next: BatchJob2

      BatchJob2:
        Type: Task
        Resource: arn:aws:states:::batch:submitJob.sync
        Arguments:
          EcsPropertiesOverride:
            JobDefinition: "java-batch-job:1"
            JobName: "JB_A0101_01_002"
            JobQueue: "kenpoapp-java-batch-queue"
            # 前方ジョブの結果をコマンド引数としてジョブパラメータ(この例ではinput)に引き渡す例
            TaskProperties:
              - Containers:
                  - Command:
                      - "--spring.profiles.active=prod"
                      - --spring.batch.job.name=JB_A0101_01_002
                      # JSONataによる記法で前方ジョブのOutputのデータ（この例ではjobResult）を取得
                      - "{% 'input=' & $states.input.jobResult %}"
                      - "param02=anotherValue"
        End: true
    ```

- 前方ジョブの処理結果をStep Functionsへ受け渡す場合のTaskletの実装例

    後続ジョブへの値の受け渡し例（ジョブ：JB_A0101_01_001）

    ```java
    @Slf4j
    @RequiredArgsConstructor
    public class JB_A0101_01_001Tasklet implements Tasklet {

        private final ObjectMapper objectMapper;

        // Step Functionsの成功終了通知用クラスをDI
        private final StepFunctionsTaskSuccessSender stepFunctionsTaskSuccessSender;

        // Step Functionsへの返却のためのタスクトークンを環境変数TASK_TOKENより取得
        @Value("#{systemEnvironment['TASK_TOKEN']}")
        private String taskToken;

        @Override
        public RepeatStatus execute(StepContribution contribution, ChunkContext chunkContext) throws Exception {
            // 例外処理を省略しているが、実装時は適切にエラーハンドリングすること。
            // omitted

            // 後続ジョブへ引き継ぐ処理結果（json形式の文字列）を生成
            Map<String, Object> resultMap = new HashMap<>();

            // 処理結果を渡す例（この例ではリストの値）
            resultMap.put("list", List.of(/* omitted */));

            String resultJson = objectMapper.writeValueAsString(resultMap);

            // Step Functionsへタスク成功の通知を送信
            stepFunctionsTaskSuccessSender.send(taskToken, resultJson);
            return RepeatStatus.FINISHED;
        }
    }
    ```

- 前方ジョブからの処理結果を後続のジョブで受け取る例（ジョブ：JB_A0101_01_002）

    ```java
    @Component
    @Slf4j
    @RequiredArgsConstructor
    public class JB_A0101_01_002Tasklet implements Tasklet {

        private final ObjectMapper objectMapper;

        @Override
        public RepeatStatus execute(StepContribution contribution, ChunkContext chunkContext) throws Exception {
            // 先行ジョブの処理結果をジョブパラメータより取得
            StepExecution stepExecution = chunkContext.getStepContext().getStepExecution();

            // 先行ジョブの処理結果が格納されたinputパラメータ（json文字列）を展開
            String inputJson = stepExecution.getJobParameters().getString("input");
            List<String> inputList = objectMapper.readValue(inputJson, new TypeReference<List<String>>() {});

            // omitted
            return RepeatStatus.FINISHED;
        }
    }
    ```

    なお、Taskletが@StepScopeの場合は、@Valueでもパラメータを受け取ることができる。

    ```java
    @Component
    @StepScope // StepScopeの場合
    @Slf4j
    @RequiredArgsConstructor
    public class JB_A0101_01_002Tasklet implements Tasklet {

        private final ObjectMapper objectMapper;

        // @Valueで先行ジョブの処理結果をジョブパラメータより取得
        @Value("#{jobParameters['input']}")
        private String inputJson;

        @Override
        public RepeatStatus execute(StepContribution contribution, ChunkContext chunkContext) throws Exception {
            List<String> inputList = objectMapper.readValue(inputJson, new TypeReference<List<String>>() {});

            // omitted
            return RepeatStatus.FINISHED;
        }
    }
    ```

## その他

### システム基盤とのインタフェース

フロー処理方式の実行に関しては、EventBridge、Step FunctionsやAWS Batchとの連携が必要になるため、システム基盤開発者と協力して、環境構築する必要がある。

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
| StepFunction送信結果テーブル | t_sfn_send_result | StepFunctionsへの送信結果を保持するテーブル。 |

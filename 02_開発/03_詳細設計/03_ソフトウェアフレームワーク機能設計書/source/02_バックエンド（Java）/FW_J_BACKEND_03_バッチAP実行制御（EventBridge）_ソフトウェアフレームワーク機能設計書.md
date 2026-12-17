# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_03：バッチAP実行制御（EventBridge））

## 機能概要

### 概要

本システムのバッチ処理方式を実現し、信頼性の高いバッチ処理を効率よく開発するため、以下の機能を提供する。

- ジョブの処理の流れを定型化して定義する機能の提供

  ジョブ、ステップといった従来型のバッチの概念を定義しバッチの処理の一連の流れを定型化し実装可能とする。

- 様々なジョブ起動方法の提供

  バッチジョブの起動方式は以下の3種類を想定しており、それぞれの起動方式に共通するバッチ処理の作り方を提供する。

  本機能が提供するジョブ起動クラス（StandardApplicationRunner）は、バッチ処理方式で利用するとともに、フロー処理方式のFlowApplicationRunner（「FW_J_BACKEND_04 フロー処理AP実行制御（Step Functions）」）の基底クラスとして利用される。

  - バッチ処理方式（本機能）：EventBridgeから単発ジョブを起動し、AWS Batchのコンテナ上でバッチ処理APのジョブを実行する。

  - ディレード処理方式：「FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）」により、クラウドのキューサービス（SQS）を介した非同期処理実行依頼に対してジョブを起動する。

  - フロー処理方式：「FW_J_BACKEND_04 フロー処理AP実行制御（Step Functions）」により、ジョブフローの各ジョブを順次実行する。
  
- ジョブ実行状況の管理と再実行の仕組みの提供

  ジョブの実行状況を永続化し、エラー時に以下の再実行を可能とする。

  - 「リラン」

    前回正常に処理できていたものも含めて、データ全体を再処理する方式。ジョブを異常終了するときに処理した内容をすべて取り消すか、あるいは異常終了した後に別のジョブを実行して処理を取り消す必要がある。

    本システムでは、原則、APの実装がシンプルとなる「リラン」を選択することとする。

  - 「リスタート」

    前回正常に処理できていたものをスキップし、未処理データの先頭から処理を再開する方式。ジョブを異常終了するときに処理の再開ポイントがわかるようになっている必要がある。

    APの実装難易度が高くなるため、原則禁止する。

### API一覧

本機能が独自に提供するAPIを以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| ジョブの業務ログ出力用リスナー | [DefaultJobExecutionListenerクラス](#defaultjobexecutionlistenerクラス) | ジョブの実行前、実行後のイベントをハンドリングし、業務ログを出力する。JobConfigのJobBuilder.listenerに登録して利用する。 |
| ジョブの性能ログ出力用アスペクト | [BatchLogAspectクラス](#batchlogaspectクラス) | Repositoryクラスのメソッド、およびMyBatisBatchItemWriterのwriteメソッドの開始・終了と処理時間をTRACEレベルで出力する。業務APが個別に呼び出す必要はない。 |
| ジョブの共通カラム設定用アスペクト | [BatchMapperAspectクラス](#batchmapperaspectクラス) | MyBatisBatchItemWriterのwriteメソッド呼び出し時に、BaseEntityの共通カラム（登録者、更新者、登録日時、更新日時）を設定する。業務APが個別に呼び出す必要はない。 |
| ジョブパラメータの変換用コンバータ | [KenpoappJobParametersConverterクラス](#kenpoappjobparametersconverterクラス) | 「key=値」形式のジョブパラメータを、値を文字列型・identifyingをtrueとしたJobParametersに変換する。値にカンマを含む文字列を受け渡せる。業務APが個別に呼び出す必要はない。 |
| ジョブパラメータの変換用コンバータの登録 | [ConverterConfigクラス](#converterconfigクラス) | KenpoappJobParametersConverterをSpring BatchのJobParametersConverterとしてBean登録する。業務APが個別に呼び出す必要はない。 |
| ジョブの共通設定 | [BatchJobConfigクラス](#batchjobconfigクラス) | @EnableJdbcJobRepositoryを付与し、ジョブ実行情報テーブル群への新規レコード作成時のトランザクション分離レベルをREAD COMMITTEDに設定する。業務APが個別に呼び出す必要はない。 |
| ジョブの起動 | [StandardApplicationRunnerクラス](#standardapplicationrunnerクラス) | コマンド実行時にジョブを1件実行する。重複実行制御を行い、ジョブ実行結果を終了コードに反映する。バッチ処理方式で利用し、フロー処理方式のFlowApplicationRunnerの基底クラスとなる。業務APが個別に呼び出す必要はない。 |

以下は、本機能が利用する外部API（Spring Batch）の概要と参照先である。

ジョブの実行はバッチアプリケーションのフレームワークであるSpring Batchを利用して実現する。Spring Batchでは、Springが持つDIコンテナやAOP、トランザクション機能をベースとし、上記の機能を標準で提供している。Spring Batchについての概要については、[Spring Batchのドキュメント](https://docs.spring.io/spring-batch/reference/index.html)、Spring Bootのバージョンが古いデメリットはあるがアーキテクチャ理解に役立つ[TERASOLUNA Batchの開発者ガイド](https://terasoluna-batch.github.io/guideline/current/ja/)を参照すること。

本書では、TERASOLUNAの開発者ガイドを参考情報として紹介するが、TERASOLUNAの開発者ガイドはSpring Boot 3系をベースに執筆されており、本システムが参照するSpring Boot 4系とのバージョン差異がある。そのため、サンプル実装を参考にする際はバージョンの違いに注意すること。

APIの利用にあたっては、[Spring Batchのドキュメント](https://docs.spring.io/spring-batch/reference/domain.html)、[TERASOLUNAのSpring Batchのアーキテクチャの章](https://terasoluna-batch.github.io/guideline/current/ja/Ch02_SpringBatchArchitecture.html#Ch02_SpringBatchArch)を参照し、ジョブ（Job）、ステップ（Step）、タスクレット（Tasklet）、アイテムプロセッサ（ItemProcessor）、アイテムリーダ・ライタ（ItemReader/Writer）といったバッチの概念、および、Spring Batchの以下のトランザクション管理における処理モデルも理解する必要がある。詳細は「[ジョブ実行フレームワークの提供](#ジョブ実行フレームワークの提供)」で説明する。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot: spring-boot-starter-batch-jdbc | Spring BootアプリケーションでSpring Batchを利用するためのスターターパッケージ。ジョブの実行状態を管理するメタテーブルを利用する。 |
| FW_J_BACKEND_13 DBアクセス制御（RDB） | RDBへのアクセスを提供する機能。ジョブ実行状態のメタデータをRDBにて管理するために利用する。 |
| org.springframework.boot: spring-boot-starter-aspectj | AOPを実現するためのライブラリ。BatchLogAspect（性能ログ）、BatchMapperAspect（共通カラムの設定）の実装に利用する。 |
| FW_J_BACKEND_05 入力チェック | ジョブパラメータの妥当性検証（JobParametersValidator）に利用する。 |
| FW_J_BACKEND_06 集約例外ハンドリング | ジョブ実行中の例外ハンドリング、およびDefaultJobExecutionListenerの例外時のログ出力に利用する。 |
| FW_J_BACKEND_09 ロギング | DefaultJobExecutionListenerおよびBatchLogAspectのログ出力に利用する。 |
| FW_J_BACKEND_11 プロパティ管理 | クラウド環境の接続情報や性能評価に関わる設定値（SSMパラメータストア）の読み込みに利用する。 |
| FW_J_BACKEND_27 分散トレーシング | トレースIDの伝播（ContextPropagatingTaskDecorator）に利用する。 |
| FW_J_BACKEND_28 重複実行制御 | ジョブの重複起動を防止するために利用する。 |

### コンポーネント構成

本機能を構成するコンポーネントの構成図と一覧を以下に示す。

*一覧に基づく構成図:*

```mermaid
flowchart LR
    classDef lib fill:#d9d9d9,stroke:#000000
    classDef impl fill:#ffc000,stroke:#000000
    classDef biz fill:#a9d18e,stroke:#000000

    subgraph MAIN[" "]
        direction TB
        EventBridge["EventBridge"]:::lib
        AwsBatch["AWS Batch"]:::lib
        SpringApp["SpringApplication"]:::biz
        JobConfig["JobConfig"]:::biz
        Job["Job"]:::biz
        Step["Step"]:::biz
        Tasklet["Tasklet"]:::biz
        BatchJobConfig["BatchJobConfig"]:::impl
        ConverterConfig["ConverterConfig"]:::impl
        KenpoappConverter["KenpoappJobParametersConverter"]:::impl
        JobListener["DefaultJobExecutionListener"]:::impl
        BatchLogAspect["BatchLogAspect"]:::impl
        BatchMapperAspect["BatchMapperAspect"]:::impl
        MapperAspect["MapperAspect"]:::impl
        JobOperator["JobOperator"]:::lib
        JobRegistry["JobRegistry"]:::lib
        JobRepository["JobRepository"]:::lib
        JobExecInfo[("ジョブ実行情報")]:::lib
        StdBatchConfig["StandardBatchConfig"]:::impl
        StdRunner["StandardApplicationRunner"]:::impl
        DupChecker["DuplicateExecutionChecker"]:::impl
        AppEventPub["ApplicationEventPublisher"]:::lib
        ExitCodeGen["JobExecutionExitCodeGenerator"]:::lib

        EventBridge --> AwsBatch --> SpringApp
        SpringApp --> BatchJobConfig
        SpringApp --> ConverterConfig
        SpringApp --> JobConfig
        ConverterConfig --> KenpoappConverter
        JobConfig --> Job
        Job --> Step
        Step --> Tasklet
        Job --> JobListener
        JobOperator --> JobRegistry
        JobRegistry --> Job
        JobOperator --> JobRepository
        JobRepository --> JobExecInfo
        BatchMapperAspect --> MapperAspect
        SpringApp --> StdBatchConfig
        StdBatchConfig --> StdRunner
        StdRunner --> DupChecker
        StdRunner --> JobOperator
        StdRunner --> AppEventPub --> ExitCodeGen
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
| ― | EventBridge | AWSが提供するイベントスケジューラーサービス（EventBridge SchedulerまたはEventBridgeルール）。ターゲットにAWS Batchのジョブ送信（SubmitJob）を指定し、バッチ処理APのジョブを単発で起動する。 |
| ― | AWS Batch | AWSが提供するバッチ実行サービス。EventBridgeから送信されたジョブを受け付け、ジョブ定義のコンテナを起動して業務APのバッチ処理（SpringApplication）を実行する。ジョブ定義は業務APのコンテナイメージをもとに作成する。 |
| ― | ジョブ実行情報 | SpringBatchが提供するメタデータテーブル。 |
| 業務APに依存 | SpringApplication | バッチAPのSpring Bootアプリケーションクラス。 |
| 業務APに依存 | JobConfig | 業務APのジョブ設定クラス。 |
| 業務APに依存 | Job | ジョブを表すSpring Batchのインタフェースを実装したもの。業務APのJobConfigでJobBuilderにより定義する。 |
| 業務APに依存 | Step | ジョブを構成する処理単位を表すSpring Batchのインタフェースを実装したもの。業務APのJobConfigでStepBuilderにより定義する。 |
| 業務APに依存 | Tasklet | Spring BatchのTaskletインタフェースを実装し、ジョブの実処理を記述するクラス。 |
| org.springframework.batch.core.configuration | JobRegistry | ジョブとジョブ名の組合せを管理するインタフェース。BatchJobConfigでは実装クラスのMapJobRegistryをBeanとして定義する。 |
| org.springframework.batch.core.launch | JobOperator | ジョブを実行するクラス。 |
| org.springframework.batch.core.listener | JobExecutionListener | ジョブ実行前後の処理を記載できるインタフェース。 |
| org.springframework.batch.core.repository | JobRepository | ジョブ実行情報を更新・管理するクラス。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.datasource | MapperAspect | 更新者情報の設定処理のため、認証情報を参照し、Entityに更新者情報を設定するクラス。「FW_J_BACKEND_13_DBアクセス制御（RDB）」で定義する。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.aspect | BatchLogAspect | ジョブの共通ログ出力クラス。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.aspect | BatchMapperAspect | 「FW_J_BACKEND_13_DBアクセス制御（RDB）」のMapperAspectをフィールドとして保持し、MyBatisBatchItemWriterによるテーブル更新が発生したときに、共通カラムの設定をMapperAspectへ委譲するクラス。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.config | BatchJobConfig | ジョブの共通設定クラス。JobRepository、JobOperator、JobRegistry、DefaultJobExecutionListener等のBeanを定義する。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.config | ConverterConfig | KenpoappJobParametersConverterを生成する設定クラス。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.core.converter | KenpoappJobParametersConverter | カンマ区切りのジョブパラメータに対応するコンバータクラス。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.listener | DefaultJobExecutionListener | JobExecutionListenerの実装。Jobの実行前後のイベントをハンドリングし業務ログを出力する。業務APはJob設定のListenerに登録する必要がある。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.standardbatch | StandardApplicationRunner | ApplicationRunnerとApplicationEventPublisherAwareを実装し、コマンド実行時にジョブを1件実行するクラス。バッチ処理方式で利用するとともに、フロー処理方式のFlowApplicationRunner（FW_J_BACKEND_04）の基底クラスとなる。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.standardbatch.config | StandardBatchConfig | kenpoapp.batch.typeが「standard」の場合に、StandardApplicationRunnerをBeanとして登録する設定クラス。 |
| FW_J_BACKEND_28参照 | DuplicateExecutionChecker | 重複実行制御用ロックの取得・解放を行うクラス。詳細は「FW_J_BACKEND_28 重複実行制御」を参照。 |

Spring Batch のコンポーネント構成の詳細は、[Spring Batchのドキュメント](https://docs.spring.io/spring-batch/reference/domain.html)、TERASOLUNA Batchの[Spring Batchの基本構造](https://terasoluna-batch.github.io/guideline/current/ja/Ch02_SpringBatchArchitecture.html#Ch02_SpringBatchArch_Overview_BasicStructure)や[処理全体の流れ](https://terasoluna-batch.github.io/guideline/current/ja/Ch02_SpringBatchArchitecture.html#Ch02_SpringBatchArch_Arch_ProcessFlow)を参照のこと。

### 実現方式

#### ジョブ実行フレームワークの提供

本機能はSpring Batchの標準機能を利用して実現する。\
Spring Batchの機能を利用するにあたっては、ジョブ（Job）、ステップ（Step）、タスクレット（Tasklet）、アイテムプロセッサ（ItemProcessor）、アイテムリーダ・ライタ（ItemReader/Writer）といったバッチの概念、および、Spring Batchの以下のトランザクション管理における処理モデルも理解する必要がある。

- タスクレットモデル

  ジョブのビジネスロジックの処理内容を、タスクレットと呼ばれるコンポーネントに手続き的に自由に処理を記述し1トランザクションで処理する処理モデル。
  Spring Batchが提供する、Job、Step、Taskletなどを定義し実装する。\
  Stepの開始に合わせて業務トランザクションが開始され、Step終了時に業務のトランザクションが終了する。　　

  ジョブに対して作成したステップの個数によって、ロールバックの範囲や再実行方式が変わるため、組み合わせを以下の表に記載する。

  | ジョブに対する<br>ステップの数 | ロールバックされる範囲 | 再実行方式 |
  | --- | --- | --- |
  | 単数 | 業務トランザクション全体 | リラン |
  | 複数 | 失敗したステップ<br>※処理が成功したステップはコミットされる | リスタート |

- チャンクモデル

  ファイルやDBを1件ずつ入力/加工/出力する定型的な処理として記述し、一定件数（「チャンク」とよぶ）のデータごとにまとめて中間コミットする処理モデル。
  Spring Batchが提供する、Job、Step、ItemProcessorなどを定義し実装する。

  チャンクごとに業務のトランザクションを中間コミットし、ロールバックはチャンクの範囲内に限られるため、再実行時に「リスタート」できるが、実装が複雑なモデル。

本システムは「リラン」での再実行となる設計を推奨しており、原則、タスクレットモデルかつ1ジョブ1ステップでの設計・実装を想定している。そのため、**<u>タスクレットモデルでの複数ステップの作成や、チャンクモデルでの設計・実装を行う場合はAP基盤Gへ相談すること。</u>**

バッチ処理で実装すべき一連の処理は以下の流れで共通しているため、処理の流れはソフトウェアフレームワーク側で提供し、業務開発者は、Job、Stepによるジョブの定義と、Tasklet等で業務個別のロジックの実装のみに注力可能とする。

1. 各起動方式におけるジョブ実行のトリガに応じて、受け取った入力情報のジョブIDに該当するジョブ（Job）のコンポーネントを取得する。

2. 受け取った入力情報のジョブパラメータ（JobParameter）を元にジョブを実行する。

3. 入力チェック結果に問題がなければ、各業務APのビジネスロジックを実行する。\
（後述の処理モデルが、タスクレットモデルであればTasklet、チャンクモデルであればItemProcessor）\
この時、バッチ特有の処理として、ファイルやDBといったデータの読み書き（ItemReader/Writer）をレコード単位で逐次実施しながら処理する。

4. 業務APのビジネスロジックとは別に、ソフトウェアフレームワーク側で、ジョブ実行状況を管理する目的でジョブのメタデータや実行結果をデータベースに保存する。

5. 何らかのエラーが発生した場合には共通のエラー処理を実施し、JobRepositoryの仕組みにて実行結果をデータベースに保存する。

なお、本機能の独自APIとして、Jobの実行前、実行後のイベントをハンドリングし業務ログを出力するリスナークラスを提供する。Spring Batchのジョブ定義の際にリスナを登録し利用する。

#### ジョブの実行状況の永続化

Spring Batch の JobRepositoryの機能を用いて、RDBへの実行状況の永続化を行う。
これにより、ジョブの再実行が可能になる。\
JobRepositoryの永続化対象となるテーブルは、事前に作成する必要がある。

ジョブ起動時等のSpringBatchのジョブ実行情報テーブル群への新規レコード作成処理に関するRDBのトランザクション分離レベルは、デフォルトではSERIALIZABLEとなっているため、複数のジョブを同時に起動できるよう、READ COMMITTEDに変更する。

このトランザクション分離レベルの設定は、ジョブの共通設定クラスであるBatchJobConfigで行う。BatchJobConfigは、@EnableJdbcJobRepositoryを付与し、JdbcJobRepositoryFactoryBeanによりJobRepositoryを生成する構成とする。ConverterConfig（ジョブパラメータの変換用コンバータの登録）とは別のクラスとして定義する。

#### ジョブ実行時の重複実行制御

ジョブの二重起動を防止するため、ジョブの起動前に重複実行制御を行う。Spring Batchの標準機能だけでは、同時に発生した同一ジョブの実行依頼を完全には排他できないため、本機能では独自の重複実行制御用ロックテーブルを用いた排他制御を行う。

StandardApplicationRunnerでは、JobOperatorのstartまたはrestartを呼び出す前に、DuplicateExecutionChecker.acquireExecutionLockで重複実行制御用のロックを登録する。呼び出し後のfinally句でreleaseExecutionLockを呼び出し、ロックを解放する。通常、ロックはDefaultJobExecutionListener#beforeJobでも解放される。

重複実行制御の詳細（二重起動が発生しうる要因、ロックテーブルを用いた実現方式、コンポーネント構成、API仕様）は、「FW_J_BACKEND_28 重複実行制御」を参照すること。

#### ジョブ名、ジョブパラメータの引き渡し方法

各処理方式で、ジョブ名とジョブパラメータの引き渡し方法が異なる。

##### ディレード処理方式の場合

ディレードの場合は、SQSのメッセージで、ジョブ名およびパラメータが受け渡される。詳細は、「FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）」を参照のこと。

##### バッチ処理方式の場合

EventBridgeからAWS Batchの単発ジョブとして起動され、コンテナ起動時のコマンド引数で、ジョブ名（--spring.batch.job.name）とジョブパラメータを受け渡す。詳細は、「利用例」の「EventBridgeからのAWS Batchへの起動設定」を参照のこと。

##### フロー処理方式の場合

フロー処理の場合は、Step FunctionsからAWS Batchにて実行され、AWS Batchの開始により業務APのバッチ処理が呼び出される。詳細は、「FW_J_BACKEND_04 フロー処理AP実行制御（Step Functions）」を参照のこと。

#### ジョブパラメータでのカンマを含む文字列の受け渡し

受け取ったジョブパラメータの文字列をSpring Batchで扱うジョブパラメータの値に変換するためのデフォルトの変換クラスである、[DefaultJobParametersConverterクラス](https://docs.spring.io/spring-batch/docs/current/api/org/springframework/batch/core/converter/DefaultJobParametersConverter.html)は、ジョブパラメータを「key=value,type,identifying」という、カンマ区切りの形式を命名規則として変換する。なお、「value」（値）は、実際のパラメータ値を表す文字列、「type」（型）は実際のJavaのデータ型を指定できるオプション、「identifying」は、当該パラメータをジョブインスタンスの一意性判定（同一ジョブインスタンスの重複実行防止の判定）の対象に含めるかの論理値（デフォルトtrue）である。

本システムでは、後述する「[後続のジョブへのデータの受け渡し](#後続のジョブへのデータの受け渡し)」で説明するように、先行するジョブの実行結果を後続のジョブのジョブパラメータとして渡す際、JSON文字列や、処理対象のキー情報をカンマ区切りのリストとして渡すことがある。

このため、デフォルト実装のDefaultJobParametersConverterクラスでは対応できないことから、JobParametersConverterインタフェースの具象クラスとしてKenpoappJobParametersConverterクラスを提供し、ジョブパラメータを「key=値」のシンプルな形で管理する。これにより、カンマ区切りの文字列を含むジョブパラメータを許容することができる。

一方、ジョブパラメータを「key=値」のシンプルな形で管理することになるため、「type」（型）指定はできないため、ジョブパラメータは全て文字列型として扱われる。

数値や日付形式でジョブパラメータを指定しても、ジョブ実行パラメータテーブルに登録される型や、Spring Batchの標準ログに出力されるジョブパラメータの型が文字列になるため注意すること。

また、「identifying」はデフォルト値と同様に一律「true」で扱うこととするため、ジョブパラメータに指定したものは、ジョブインスタンスの一意性判定の対象に含まれる。

KenpoappJobParametersConverterは、ConverterConfigによりBeanとして登録する。ConverterConfigは、Spring Batchの一般的な構成に倣い、KenpoappJobParametersConverterを生成してジョブパラメータの変換に用いられるよう設定するクラスである。BatchJobConfig（ジョブの共通設定）とは別のクラスとして定義する。【要既存実装確認】

#### ジョブパラメータの妥当性検証

Spring BatchのJobParametersValidatorインタフェースの仕組みを利用し、ジョブパラメータ値の妥当性を検証する。実装の詳細は「FW_J_BACKEND_05 入力チェック」および[TERASOLUNA Batch Framework開発ガイドライン – ジョブパラメータの妥当性検証](https://terasoluna-batch.github.io/guideline/current/ja/Ch04_JobParameter.html#Ch04_JobParameter_HowToUse_ParamsValidation)を参照すること。

ジョブ起動時に妥当性検証に失敗するとInvalidJobParametersExceptionがスローされ、バッチ処理方式の場合はStandardApplicationRunnerにより、フロー処理方式の場合は「FW_J_BACKEND_04 フロー処理AP実行制御（Step Functions）」のFlowApplicationRunnerにより、ディレード処理方式の場合は「FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）」により、エラーログを出力しジョブが起動せずに終了する。

#### 例外ハンドリング

バッチAPの例外は、ジョブ実行時に発生する例外と、ジョブ実行中に発生する例外の2種類がある。

ジョブ実行時に発生する例外とは、ジョブIDやジョブパラメータの不備、ジョブの前回実行結果によってジョブ実行が制御されたときに発生する例外である。

##### ジョブ実行時の例外

Spring Batchの機能を用いてのジョブの実行制御と、「FW_J_BACKEND_28 重複実行制御」を組み合わせることで例外を発生させる。

例外のハンドリングについては、処理方式によって対応方法が異なる。

バッチ処理方式の場合、StandardApplicationRunnerにおける例外と終了の扱いは以下のとおり。

- 重複実行の検知：警告ログを出力して正常終了する。
- ジョブ実行済み：警告ログを出力し、ジョブを再実行せずに正常終了する。
- ジョブ名未指定、ジョブが存在しない：エラーログを出力して異常終了する。
- 再起動失敗、ジョブパラメータ不正、ジョブの多重起動：エラーログを出力し、SystemExceptionをスローして終了する。

ディレード処理方式については「FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）」を参照すること。フロー処理方式については「FW_J_BACKEND_04 フロー処理AP実行制御（Step Functions）」を参照すること。

##### ジョブ実行中の例外

例外発生時にSpring Batchの機能を用いてのトランザクションのロールバックや、エラーログ出力を行う。\
詳細は「FW_J_BACKEND_06 集約例外ハンドリング」を参照すること。

#### ログ出力

DefaultJobExecutionListenerクラスにより、「FW_J_BACKEND_09 ロギング」と連携し、以下のログを出力する。

- 操作ログ、業務トレースログ

  - ジョブ実行前

    - ジョブ実行情報からジョブ名、ジョブID、ジョブ実行IDを取得し、ジョブ開始を示すメッセージIDを指定して、業務ログの情報ログを出力する。

  - ジョブ実行後

    - ジョブ実行情報からジョブ名、ジョブID、ジョブ実行ID、処理時間、ジョブのステータスを取得し、ジョブ終了を示すメッセージIDを指定して、業務ログの情報ログを出力する。

- 性能ログ

  - DefaultJobExecutionListenerでは実装されない、AOP機能を使った性能ログの出力についてはBatchLogAspectにて実施する。性能ログは主にDBアクセスに伴うログを、メソッドの開始終了、処理時間をTRACEレベルで出力する。

  - Spring Framework の AOP機能により、Repositoryクラス（MyBatisの@Mapper、@Repositoryアノテーションが付与されたクラス）のメソッドと、MyBatisBatchItemWriterクラスのwriteメソッドが呼び出されたときに処理を行うことで実現する。「FW_J_BACKEND_09 ロギング」も併せて参照すること。

バッチAPでは、分散トレーシング（ログ）の機能を利用し、トレースIDで処理を追跡することを可能にしている。詳細は「FW_J_BACKEND_27 分散トレーシング」を参照すること。

## 機能詳細

### API仕様

#### Spring Batchの標準機能のAPI

基本的には、Spring BatchのAPIを利用するため、[Spring Batchのドキュメント](https://docs.spring.io/spring-batch/reference/index.html)、[TERASOLUNA Batchの開発者ガイド](https://terasoluna-batch.github.io/guideline/current/ja/)を参照すること。

#### DefaultJobExecutionListenerクラス

本機能および「FW_J_BACKEND_06 集約例外ハンドリング」のためのAPIとして、Jobの実行前、実行後のイベントをハンドリングし業務ログを出力するリスナークラスを提供している。

JobConfigで、Spring BatchのJobBuilderクラスを用いてJobのBean定義をする際、[JobBuilder.listenerメソッド](https://spring.pleiades.io/spring-batch/docs/current/api/org/springframework/batch/core/job/builder/JobBuilder.html)で、DefaultJobExecutionListenerを設定する。

##### beforeJob(JobExecution jobExecution)メソッド

###### 事前条件

- Jobの実行が開始される前であること（Spring BatchのJobExecutionListenerとして呼び出される）。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| jobExecution | JobExecution | 要 | Spring Batchのジョブ実行情報。ジョブ名、ジョブID、ジョブ実行IDを取得する。 |

###### 出力情報

なし。

###### 処理ロジック

1. jobExecutionからジョブ名、ジョブID、ジョブ実行IDを取得する。
2. ジョブ開始を示すメッセージIDを指定し、業務ログの情報ログを出力する。
3. 重複実行制御用ロックテーブルから、当該ジョブのロックキーを削除する（詳細は「FW_J_BACKEND_28 重複実行制御」を参照）。

###### 例外

「FW_J_BACKEND_06 集約例外ハンドリング」を参照すること。

##### afterJob(JobExecution jobExecution)メソッド

###### 事前条件

- Jobの実行が終了した後であること（Spring BatchのJobExecutionListenerとして呼び出される）。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| jobExecution | JobExecution | 要 | Spring Batchのジョブ実行情報。ジョブ名、ジョブID、ジョブ実行ID、処理時間、ステータスを取得する。 |

###### 出力情報

なし。

###### 処理ロジック

1. jobExecutionからジョブ名、ジョブID、ジョブ実行ID、処理時間、ステータスを取得する。
2. ジョブ終了を示すメッセージIDを指定し、業務ログの情報ログを出力する。

###### 例外

「FW_J_BACKEND_06 集約例外ハンドリング」を参照すること。

#### StandardApplicationRunnerクラス

コマンド実行時にジョブを1件実行するクラス。ApplicationRunnerインタフェースを実装し、ApplicationEventPublisherAwareインタフェースも実装する。StandardBatchConfigにより、kenpoapp.batch.typeが「standard」の場合にBeanとして登録する。

バッチ処理方式で利用するとともに、フロー処理方式のFlowApplicationRunner（「FW_J_BACKEND_04 フロー処理AP実行制御（Step Functions）」）の基底クラスとして利用される。業務APが個別に呼び出す必要はない。

##### run(ApplicationArguments args)メソッド

###### 事前条件

- JavaコマンドでOSプロセスとして起動されていること。
- kenpoapp.batch.typeプロパティが「standard」（フロー処理方式の場合は「flow」）であること。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| コマンドライン引数 | args | ApplicationArguments | 「--」から始まるオプション引数からジョブ名（spring.batch.job.name）を取得する。「--」で始まらない非オプション引数（key=値）をジョブパラメータとして利用する。 |

###### 出力情報

なし。ジョブの実行結果はJobExecutionとしてApplicationEventで通知し、終了コードに反映する。

###### 処理ロジック

1. ジョブ名とジョブパラメータの取得

    コマンドライン引数から、ジョブ名とジョブパラメータを取得し、ジョブパラメータはJobParametersConverterにより変換する。ジョブ名が未指定の場合は、エラーログを出力し、終了コード255で終了する。

2. ジョブの存在確認

    JobRegistryからジョブ名に該当するJobを取得する。存在しない場合は、エラーログを出力し、終了コード255で終了する。

3. 再実行判定

    JobRepositoryから、ジョブ名とジョブパラメータに該当するジョブインスタンスを取得する。ジョブインスタンスが存在しない場合は初回実行、存在する場合は前回のジョブ実行結果を用いた再実行とする。

4. 重複実行制御とジョブの実行

    「重複実行制御」に記載のとおり、JobOperatorのstart（初回実行）またはrestart（再実行）を呼び出す前にロックを取得し、呼び出し後のfinally句でロックを解放する。

5. ジョブ実行結果の通知

    JobOperatorから返却されたJobExecutionを、ApplicationEventPublisher.publishEventによりApplicationEventとして通知する。JobExecutionExitCodeGeneratorが通知を受けて、JobExecutionのBatchStatusに基づく終了コードを返却する。

6. ジョブインスタンスが既に完了している場合の処理

    JobInstanceAlreadyCompleteExceptionが発生した場合は、警告ログを出力し、ジョブは実行せずに終了する。この際、protectedメソッドのhandleJobInstanceAlreadyCompleteを呼び出す。

###### 例外

- 再起動失敗、ジョブパラメータ不正（InvalidJobParametersException）、ジョブの多重起動の場合は、エラーログを出力し、SystemExceptionをスローする。ジョブは起動せずに終了する。
- 重複実行を検知した場合（DuplicateExecutionPreventedException）は、警告ログを出力し、正常終了する。

##### handleJobInstanceAlreadyCompleteメソッド（拡張ポイント）

ジョブインスタンスが既に完了している場合に、run(ApplicationArguments args)メソッドから呼び出されるprotectedメソッド。

###### 事前条件

- JobInstanceAlreadyCompleteExceptionが発生していること。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ジョブ名 | jobName | String | - |
| ジョブパラメータ | jobParameters | JobParameters | ジョブ名とともに、ジョブインスタンスを特定する。 |

###### 出力情報

なし。

###### 処理ロジック

標準実装では何も行わない。フロー処理方式のFlowApplicationRunnerでオーバーライドし、前回送信結果のStep Functionsへの再送を行う（「FW_J_BACKEND_04 フロー処理AP実行制御（Step Functions）」を参照）。

###### 例外

なし。

#### BatchLogAspectクラス

SpringフレームワークのAOP機能を利用して、DBアクセスに伴う性能ログを出力するアスペクトクラス。DefaultJobExecutionListenerでは実装されない、性能ログの出力を担当する。

BatchLogAspectは、以下のメソッドの呼び出しをポイントカットとして対象とする。業務APが個別に呼び出す必要はない。

- Repositoryクラス（MyBatisの@Mapper、@Repositoryアノテーションが付与されたクラス）のメソッド
- MyBatisBatchItemWriterクラスのwriteメソッド

ログの出力内容およびログ出力の仕組みは、「FW_J_BACKEND_09 ロギング」を参照すること。

##### aroundRepositoryLog(ProceedingJoinPoint jp)メソッド等の共通処理

BatchLogAspectには、ポイントカットの対象に応じて以下のAround通知メソッドを定義する。これらのメソッドは、いずれも以下の共通処理に従う。

- aroundRepositoryLog
- aroundMybatisMapperRepositoryLog
- aroundMybatisItemWriterLog

###### 事前条件

- ポイントカットに該当するメソッド（Repositoryクラスのメソッド、またはMyBatisBatchItemWriterクラスのwriteメソッド）が呼び出されたこと。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| jp | ProceedingJoinPoint | 要 | Spring AOPの結合点。呼び出し対象のクラス名・メソッド名の取得、および対象メソッドの実行（proceed）に利用する。 |

###### 出力情報

対象メソッドの戻り値をそのまま返却する。

###### 処理ロジック

1. jpから呼び出し対象のクラス名、メソッド名を取得する。
2. 処理開始時刻を記録し、メソッド開始を示すログをTRACEレベルで出力する。
3. jp.proceed()により対象メソッドを実行する。
4. 処理終了時刻から処理時間（開始から終了までの経過時間）を算出し、メソッド終了を示すログを処理時間とともにTRACEレベルで出力する（正常終了時と例外発生時のいずれも出力する）。
5. 対象メソッドの戻り値を呼び出し元へ返却する。

###### 例外

対象メソッドで例外が発生した場合も、手順4の終了ログは出力する。例外は捕捉せず、そのまま呼び出し元へ再スローする。例外のハンドリングおよびエラーログの出力は「FW_J_BACKEND_06 集約例外ハンドリング」を参照すること。

#### BatchMapperAspectクラス

「FW_J_BACKEND_13_DBアクセス制御（RDB）」のMapperAspectをフィールドとして保持（DI）し、処理を委譲する。MyBatisBatchItemWriterによるテーブル更新時に、BaseEntityの共通カラム（登録者、更新者、登録日時、更新日時）を設定するアスペクトクラス。業務APが個別に呼び出す必要はない。

MyBatisBatchItemWriterによる更新は、@Mapperが付与されたメソッドの呼び出しを経由しないと想定されるため、MapperAspectのポイントカットでは検知できない可能性がある。そのため、BatchMapperAspectでは、beforeMybatisItemWriter(JoinPoint)メソッドにより以下のメソッドの呼び出しをポイントカットとして対象とし、MapperAspectのbeforeRepositoryMethodへ処理を委譲する。

- MyBatisBatchItemWriterクラスのwriteメソッド

事前条件として、業務APは登録・更新者情報を取得するUserProviderインタフェースを実装していること。

共通カラムへの設定内容（登録者・更新者の取得、登録・更新日時の設定）は、「FW_J_BACKEND_13_DBアクセス制御（RDB）」の「テーブルの共通カラムの自動更新」を参照すること。

#### KenpoappJobParametersConverterクラス

「ジョブパラメータでのカンマを含む文字列の受け渡し」で説明した、「key=値」形式のジョブパラメータを扱うJobParametersConverterインタフェースの具象クラス。ConverterConfigにより生成され、業務APが個別に呼び出す必要はない。

ジョブパラメータの値はすべて文字列型として扱い、identifyingは一律trueとする。

##### getJobParameters(Properties properties)メソッド

###### 事前条件

- Spring Batchのジョブ起動処理から、ジョブパラメータの文字列がPropertiesとして渡されること（Spring BatchのJobParametersConverterとして呼び出される）。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| properties | Properties | 否 | 「key=値」形式のジョブパラメータ。値にカンマを含めることができる。nullまたは空の場合は、空のJobParametersを返却する。 |

###### 出力情報

各エントリを文字列型・identifyingをtrueとして追加したJobParametersを返却する。

###### 処理ロジック

1. propertiesがnullまたは空の場合は、空のJobParametersを返却する。
2. propertiesの各エントリ（キー、値）について、JobParametersBuilderのaddStringメソッドにより、値を文字列型・identifyingをtrueとして追加する。
3. 構築したJobParametersを返却する。

###### 例外

なし。

##### getProperties(JobParameters params)メソッド

###### 事前条件

- Spring BatchのJobParametersConverterの逆変換として呼び出されること。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| params | JobParameters | 否 | 変換対象のジョブパラメータ。nullまたは空の場合は、空のPropertiesを返却する。 |

###### 出力情報

各ジョブパラメータのパラメータ名をキー、値の文字列表現を値としたPropertiesを返却する。

###### 処理ロジック

1. paramsがnullまたは空の場合は、空のPropertiesを返却する。
2. paramsの各パラメータについて、パラメータ名をキー、値の文字列表現を値としてPropertiesに設定する。
3. 構築したPropertiesを返却する。

###### 例外

なし。

#### BatchJobConfigクラス

ジョブの共通設定を行う設定クラス。@EnableJdbcJobRepositoryを付与し、ジョブ実行情報テーブル群への新規レコード作成時のトランザクション分離レベルをREAD COMMITTEDに設定したJobRepositoryを生成する。また、JobOperator（@Primary）、JobRegistry、DefaultJobExecutionListener、ContextPropagatingTaskDecoratorのBeanを定義する。業務APが個別に呼び出す必要はない。

ConverterConfigクラス（ジョブパラメータの変換用コンバータの登録）とは別のクラスとして定義する。

##### createJobRepository(DataSource dataSource, PlatformTransactionManager transactionManager)メソッド

###### 事前条件

- Spring Bootアプリケーションの起動時に、JobRepositoryのBeanとして呼び出されること。

###### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| dataSource | DataSource | 要 | ジョブ実行情報テーブル群を格納するRDBへのデータソース。 |
| transactionManager | PlatformTransactionManager | 要 | JobRepositoryのトランザクションを管理するトランザクションマネージャ。 |

###### 出力情報

ジョブ実行情報テーブル群への新規レコード作成時のトランザクション分離レベルをREAD_COMMITTEDに設定したJobRepositoryを返却する。

###### 処理ロジック

1. JdbcJobRepositoryFactoryBeanを生成し、dataSourceおよびtransactionManagerを設定する。
2. 新規レコード作成時のトランザクション分離レベルとしてIsolation.READ_COMMITTEDを設定する（Spring Batchの既定値はSERIALIZABLE）。
3. afterPropertiesSetを呼び出した後、getObjectによりJobRepositoryを取得して返却する。

###### 例外

JobRepositoryの生成に失敗した場合は、例外をそのまま呼び出し元へスローする。

#### ConverterConfigクラス

「ジョブパラメータでのカンマを含む文字列の受け渡し」で説明したKenpoappJobParametersConverterを、Spring BatchのJobParametersConverterとしてBean登録する設定クラス。BatchJobConfig（ジョブの共通設定）とは別のクラスとして定義する。業務APが個別に呼び出す必要はない。

##### kenpoappJobParametersConverter()メソッド【要既存実装確認】

###### 事前条件

- Spring Bootアプリケーションの起動時に、設定クラスとして読み込まれること。

###### 入力情報

なし。

###### 出力情報

KenpoappJobParametersConverterのインスタンスを返却する。戻り値はBeanとして登録される。

###### 処理ロジック

1. KenpoappJobParametersConverterのインスタンスを生成して返却する。

###### 例外

なし。

### プロパティ／環境変数

本機能で使用する設定は、Spring Bootのプロパティで設定する。

設定ファイル（application.yml）は、環境依存の設定に応じて適切に管理を行う必要がある。

クラウド環境（各種テスト環境、本番環境）の場合、接続情報や性能評価に関わる設定はSystems Managerパラメータストアから取得する。

詳細は「FW_J_BACKEND_11 プロパティ管理」を参照すること。

詳細は [Spring Framework のアプリケーションプロパティ設定一覧についてのドキュメント](https://docs.spring.io/spring-boot/appendix/application-properties/index.html)を参照のこと。

注意事項として、以下がある。

1. Spring Batch標準のコマンド実行機能が有効になり、アプリケーション起動時にJobConfigで定義した全ジョブが実行されないよう、「spring.batch.job.enabled」プロパティをfalseにする。

2. バッチ処理方式の場合は、「kenpoapp.batch.type」プロパティに「standard」を指定する。ディレード処理方式（async）、フロー処理方式（flow）の場合は、それぞれの値を指定する。

3. 実行するジョブID（Spring Batchのジョブ名）は、「spring.batch.job.name」プロパティで指定する。通常はコマンドライン引数（--spring.batch.job.name）で指定する。

また、Spring Boot 3.2以降、Java 21から、[仮想スレッドの対応](https://github.com/spring-projects/spring-boot/wiki/Spring-Boot-3.2-Release-Notes#support-for-virtual-threads)がされている。本システムのアプリケーションではSpring Bootのプロパティ「spring.threads.virtual.enabled」を「true」に設定することで、仮想スレッドによる動作を有効化することができる。これにより、スループットの大幅な改善が期待できる。詳細は、[Spring Bootのドキュメント](https://docs.spring.io/spring-boot/docs/current/reference/html/features.html#features.spring-application.virtual-threads)を参照のこと。有効化する場合は、対象となる処理や依存ライブラリの動作を事前に検証したうえで適用すること。

その他、ジョブ実行制御のメタデータテーブルの管理を行うため、本機能ではRDBとの接続情報の設定も必須である。ここでは省略するが、詳細は「FW_J_BACKEND_13 DBアクセス制御（RDB）」を参照すること。

以下の表に、プロパティを示す。
バッチ処理方式で利用するプロパティを以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| spring.batch.job.enabled | ○ | false | true | SpringBatch標準のコマンド実行機能が有効にならないようfalseにする。 |
| kenpoapp.batch.type | ○ | standard | - | バッチの起動タイプの指定。バッチ処理方式はstandard、ディレード処理方式はasync、フロー処理方式はflow。 |
| spring.batch.job.name | ○ | 実行するジョブID | - | Spring Batchではジョブ名として扱われる。コマンドライン引数（--spring.batch.job.name）で指定する。 |
| spring.threads.virtual.enabled | - | true | false | 仮想スレッドの有効化。 |

なお、主にDBアクセスの性能ログ向けに、Repositoryクラス（MyBatisの@Mapper、@Repositoryアノテーションが付与されたクラス）のメソッドと、MyBatisBatchItemWriterクラスのwriteメソッドが呼び出されたときに、メソッド開始、終了の旨と処理時間をTRACEレベルで出力するには、以下のプロパティを設定する。ログ出力がパフォーマンスに影響するため、開発、テスト時、必要な時のみ出力する。環境変数やSSMパラメータストア等を使用すると一時的に出力する設定がしやすい。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| logging.level.jp.or.kyoukaikenpo.kenpoapp.fw.batch.aspect.BatchLogAspect | \- | ログレベル | \- | TRACEに設定することで、DBアクセス等の性能ログが出力される。 |

#### application.ymlの記載例

バッチ処理方式で起動するための最低限の設定を以下に示す。

Spring Bootの標準のジョブ起動機能（起動時にJobを実行するJobLauncherApplicationRunner）は無効化する。無効化しない場合、起動時に定義されている全ジョブが実行されるほか、StandardApplicationRunnerと二重に実行されるため、重複実行制御と終了コードの返却が正しく行われなくなる。ジョブの起動はStandardApplicationRunnerに一本化する。

```yaml
spring:
  batch:
    job:
      enabled: false #Spring Batchの標準のジョブ起動（起動時の自動実行）を無効化
  threads:
    virtual:
      enabled: true #仮想スレッドの有効化
kenpoapp:
  batch:
    type: standard #バッチ処理方式を有効化
#   type: async #ディレードの場合はasync
#   type: flow #フロー処理方式を有効化
```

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

### 共通のバッチ処理の作り方

バッチ処理AP、ディレード処理AP、フロー処理APの3つのバッチジョブ起動方式は、ジョブを起動する仕組みのみが異なり、業務APのバッチ処理の作り方は共通とする。業務開発者は以下の手順でジョブを作成する。

1. JobConfigでJob、Stepを定義する。Spring Batchのジョブ名（JobName）はジョブIDと同じ値とし、DefaultJobExecutionListenerを登録する。詳細は「[JobConfigの作成](#jobconfigの作成)」を参照すること。
2. TaskletまたはItemProcessorで業務ロジックを実装する。ジョブパラメータはStepExecutionから取得する。詳細は「[TaskletまたはItemProcessorの作成](#taskletまたはitemprocessorの作成)」を参照すること。
3. ジョブの起動方式（バッチ処理方式、ディレード処理方式、フロー処理方式）に応じて、ジョブIDとジョブパラメータを渡すのみとし、業務ロジックの実装は起動方式に依存させない。
4. ステップ数は原則1ジョブ1ステップ（タスクレットモデル）とし、再実行方式は「リラン」とする。詳細は「API一覧」の項を参照すること。

### JobConfigの作成

Job、Step、TaskletまたはItemProcessorといった、ジョブのBean定義を行う。

[Spring Batchのドキュメント](https://docs.spring.io/spring-batch/reference/job/configuring.html)を参照のこと。

Spring Bootベースではないため注意が必要だが、[TERASOLUNA Batchの開発者ガイド](https://terasoluna-batch.github.io/guideline/current/ja/)も参考にするとよい。

```java
@Configuration
@RequiredArgsConstructor
public class JBA010101002JobConfig {

    // コンストラクタインジェクションによるDI
    private final JobRepository createJobRepository; // (1)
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
    public Step jba010101002Step01() {
        return new StepBuilder("JB_A0101_01_002Step01", createJobRepository)
                .tasklet(jba010101002, transactionManager)
                .build();
    }
}
```

1. 本機能にてBean定義したJobRepositoryを利用するため、Bean名と同名のフィールド名で定義する。
2. JobExecutionListener（DefaultJobExecutionListener）をDIし、JobBuilder.listenerメソッドで登録することで、ジョブ開始終了時の業務ログ出力が出力されるようにすること。

### TaskletまたはItemProcessorの作成

TaskletやItemProcessorに対象ジョブの業務ロジックを記述する。利用方法の詳細は、[Spring Batchのドキュメント](https://docs.spring.io/spring-batch/reference/step/tasklet.html#exampleTaskletImplementation)を参照のこと。Spring Bootベースではないため注意が必要だが、[TERASOLUNA Batchの開発者ガイド](https://terasoluna-batch.github.io/guideline/current/ja/)も参考にするとよい。

なお、バッチの場合、大きなサイズのファイルや、大量のDBレコードからデータの読込・書込を行うケースがあるが、性能面に配慮したFileItemReader/WriterやMyBatisCursorItemReader、MyBatisBatchItemWriterによるデータ処理を行うことができる。それらの実装手順については、[Spring BatchのItemReader/ItemWriterのドキュメント](https://spring.pleiades.io/spring-batch/reference/readersAndWriters.html)や[TERASOLUNAのデータベースアクセス](https://terasoluna-batch.github.io/guideline/current/ja/Ch05_DBAccess.html)の実装例を参考にすること。

ここでは、Taskletの実装例を示す。

```java
@Component
@Slf4j
@RequiredArgsConstructor
public class JBA010101002Tasklet implements Tasklet {

    private static final ApplicationLogger appLogger = LoggerFactory.getApplicationLogger(log);

    private final FlatFileItemReader<TodoRecord> todoListFileReader;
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
                // 業務処理
                // omitted
            }

            // この例では省略するが、FileItemWriterやMyBatisBatchItemWriterを利用し書き込み
        } finally {
            todoListFileReader.close();
        }
        return RepeatStatus.FINISHED;
    }
}
```

### バッチ処理方式でのジョブ起動

EventBridgeからAWS Batchのジョブを単発で起動し、バッチ処理APのジョブを1回実行する。起動の流れは以下のとおり。

1. EventBridgeが、AWS Batchのジョブ送信（SubmitJob）をターゲットとして、単発の実行をトリガする。
2. AWS Batchが、ジョブ定義のコンテナを起動し、コマンド引数でジョブ名とジョブパラメータを渡す。
3. コンテナ内のSpring Bootアプリケーションが、StandardApplicationRunnerにより、「--spring.batch.job.name」で指定されたジョブを、重複実行制御を行ったうえでSpring Batchで実行する。
4. 業務APのJob、Step、Tasklet（またはItemProcessor）が業務処理を実行し、ジョブ実行状況はJobRepositoryによりRDBへ永続化される。

#### メインクラス

以下のようなメインクラスを利用する。AWS Batchがジョブの成否を判定できるよう、終了コードを返却する。

```java
@SpringBootApplication
public class SampleApplication {

    public static void main(String[] args) {
        System.exit( // 終了コードを呼び出し元（AWS Batch）へ返却する。
                SpringApplication.exit(
                        SpringApplication.run(SampleApplication.class, args)));
    }
}
```

#### ローカル起動

開発端末等、ローカルでのジョブの起動例を以下に示す。

```bash
java -jar app.jar --spring.batch.job.name=JB_A0101_01_003 param01=someValue param02=anotherValue
```

#### EventBridgeからのAWS Batchへの起動設定

1. Dockerfileの作成

    以下に、ジョブ（JB_A0101_01_003）のDockerfileでの、Javaコマンドの記載例を示す。

    なお、実行時のコマンド引数をどこまで、DockerfileのENTRYPOINT、CMDに含めるかは、実際のAPの再利用性に合わせて定義すること。例えばコンテナイメージを使ってジョブ定義をする場合、AWS Batchから上書きできるように、ジョブ名やバッチの引数は記載しないなどの配慮が必要である。

    ```dockerfile
    ENTRYPOINT [ "java", "-jar", "app.jar" ]
    CMD [ "--xxxx=aaaa", "--yyyy=bbbb" ]
    ```

2. AWS Batchのジョブ定義の作成

    上記のDockerfileをもとにコンテナイメージを作成しECRにデプロイするとともに、コンテナイメージを利用したAWS Batchのジョブ定義を行っておく。

    ジョブ定義の実装方法は省略するが、詳細は[AWS Batchの開発者ガイド](https://docs.aws.amazon.com/ja_jp/batch/latest/userguide/job_definitions.html)を参照すること。

    なお、「spring.profiles.active」プロパティ（SPRING_PROFILES_ACTIVE環境変数）は、環境に応じてSSMパラメータストアからジョブ定義等に設定されるよう指定しておくとよい。

3. EventBridgeの単発実行の設定

    EventBridge Schedulerの一回限りのスケジュール（at式）、またはEventBridgeルールのターゲットとして、AWS Batchのジョブ送信（SubmitJob）を指定する。ターゲットへの入力（SubmitJobのリクエスト）の例を以下に示す。

    ```json
    {
      "JobName": "JB_A0101_01_003",
      "JobDefinition": "java-batch-job:1",
      "JobQueue": "kenpoapp-java-batch-queue",
      "ContainerOverrides": {
        "Command": [
          "--spring.profiles.active=prod",
          "--spring.batch.job.name=JB_A0101_01_003",
          "param01=someValue",
          "param02=anotherValue",
          "executionId=<aws.scheduler.execution-id>"
        ]
      }
    }
    ```

    「executionId」には、EventBridge Schedulerの実行ID（`<aws.scheduler.execution-id>`）を指定する。EventBridgeのイベントが重複配信されても実行IDは同じ値となるため、同一のジョブインスタンスとして扱われる。

    同一の実行IDによる重複起動は、「FW_J_BACKEND_28 重複実行制御」の実行ロック（DuplicateExecutionChecker）により後続の起動を抑止する。また、ジョブインスタンスが既に完了している場合は、JobInstanceAlreadyCompleteExceptionが発生し、警告ログを出力して再実行せずに終了する。実行IDが異なる起動は、別のジョブインスタンスとして実行される。

## その他

### システム基盤とのインタフェース

バッチ処理方式の実行に関しては、EventBridge、AWS Batchとの連携が必要になるため、システム基盤開発者と協力して、環境構築する必要がある。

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
| 重複実行制御用ロックテーブル | t_job_duplicate_control | 重複実行かどうかを判別するためのテーブル。詳細は「FW_J_BACKEND_28 重複実行制御」を参照。 |

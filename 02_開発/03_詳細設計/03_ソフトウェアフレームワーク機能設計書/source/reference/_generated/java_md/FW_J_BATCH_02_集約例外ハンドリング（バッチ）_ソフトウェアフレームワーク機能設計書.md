# ソフトウェアフレームワーク機能設計書（FW_J_BATCH_02：集約例外ハンドリング（バッチ））

## 機能概要

### 概要

本機能はバッチ内の処理で発生したエラー（例外）をハンドリングし、開発者が意識することなく、RDBのトランザクションのロールバック、および、エラーログ出力およびエラーコードの設定を行う機能を提供する。

#### エラーの種類

本システムが扱うバッチ処理方式のエラーの定義を以下に示す。

| # | エラーの種類 | 概要 |
| --- | --- | --- |
| 1 | システムエラー | 外部システムから連携されるファイル等の入力チェックで発生する、システムの正常稼働時にも業務上起こりえる異常事態が発生した場合のエラー。 |
| 1 | システムエラー | データ不整合等、業務ロジックチェック時にエラーが発生し、システムの正常稼働時にも業務上起こりえる異常事態が発生した場合のエラー。<br>（例）<br>・システム運用で設定したマスタデータの不備によるデータ不整合 |
| 1 | システムエラー | 業務設計の想定範囲外の異常事態が発生し、以後の処理には復帰できない致命的なエラー。<br>（例）<br>・DB接続エラーや外部システムとの連携エラー<br>・コンテナAPやマネージドサービスのメモリ不足エラー |

#### エラーに対する例外

前述のエラーに対応する、Javaの例外クラスとの対応関係を以下に整理する。

バッチ内部で発生したエラーは、すべてシステムエラーに集約するため、本機能で専用の例外クラスを提供する必要がある。

| エラーの種類 | 例外の種類 | 概要 |
| --- | --- | --- |
|  | システム例外 | システムが正常稼働している時に、発生してはいけない状態を検知したことを通知する例外<br>本機能で提供する例外クラス（SystemException） |
|  | 予期しないシステム例外 | システムが、正常稼働している時には発生しない非検査例外<br>（上記以外のRuntimeException継承クラス） |
|  | 致命的なエラー | システム（アプリケーション）全体に影響を及ぼす、致命的な問題が発生していることを通知するエラー（Errorクラスの継承クラス） |

#### エラーハンドリング方法

ジョブ実行中にエラーが発生した場合は、処理方式設計に基づきシステム共通のエラーハンドリング処理を実施する必要がある。

本機能では、例外を集約し、これを実施する仕組みを提供する。

| # | エラーの種類 | エラー発生時の振る舞い |
| --- | --- | --- |
| 1 | システムエラー | 処理を中断する。<br>DBMSトランザクションを利用してのエラー発生時、未完了のトランザクションをロールバックする。<br>エラーレベルで、監視ログを出力する。<br>ジョブを異常終了する。 |

DBMSトランザクションのロールバックについて、「FW_J_COMMON_05 トランザクション管理機能」で実施する。なお、バッチの場合、ロールバックポイントは再実行方式によって異なる。

本機能では、「エラー発生時のログ出力」に関してシステム共通のエラーハンドリング処理を提供する。

### API一覧

#### 例外クラス

本機能の提供にあたり、システムエラーに対するシステム例外はソフトウェアフレームワーク（Spring）の標準機能で提供されないため、システム共通の例外クラスを提供する。

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 入力例外クラス | [ValidationExceptionクラス](#validationexceptionクラス) | バッチ処理内で発生した入力チェックエラーをラッピングする例外クラス。 |
| システム例外クラス | [SystemExceptionクラス](#systemexceptionクラス) | バッチ処理内で発生したシステムエラーをラッピングする例外クラス。 |

#### 例外ハンドリングクラス

システム共通のエラーハンドリング処理の実装を支援する以下のAPIも提供する。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 集約例外ハンドリングログ出力 | [DefaultJobExecutionListener.afterJob(JobExecution jobExecution)メソッド](#_Ref191590136) | バッチ処理の集約例外ハンドリングを行い、エラーログ出力を行う。業務開発者はクラスをBean定義して使用する。 |

バッチ処理固有のエラーハンドリングについては、「FW_J_BATCH_01 バッチAP実行制御」「FW_J_BATCH_03 非同期処理実行制御」を参照すること。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot/spring-boot-stater-batch-jdbc | Spring Bootアプリケーションでバッチ処理を迅速に構築するためのスターターパッケージ |

### コンポーネント構成

本機能を構成するコンポーネントとその関連を以下に示す。

- コンポーネント図

![](images/FW_J_BATCH_02/image1.png)

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| 業務APに依存 | JobConfig | ジョブ定義を行うクラス |
| 業務APに依存 | Job, Step, Tasklet | ジョブの処理を実行する |
| org.springframework.batch.core.launch.support | TaskExecutorJobOperator | ジョブの呼び出しを行うクラス |
| org.springframework.batch.core.listener | JobExecutionListener | ジョブ実行前後の処理を記載できるインタフェース |
| jp.or.kkh.yysk.fw.batch.listener | DefaultJobExecutionListener | JobExecutionListenerを実装したエラーハンドリングクラス |
| jp.or.kkh.yysk.fw.batch.exception | ExceptionHandler | 例外をハンドリングするインタフェース |
| jp.or.kkh.yysk.fw.batch.exception | DefaultExceptionHandler | ExceptionHanderの実装クラス。<br>例外に応じた監視ログを出力する。 |
| java.lang | Exception | 検査例外クラス。<br>業務APは非検査例外であるSystemExceptionにハンドリングしてthrowする。 |
| org.springframework.batch.item.validator | ValidationException | 入力チェックエラークラス |
| jp.or.kkh.yysk.fw.common.exception | SystemException | システムエラークラス |

### 実現方式

#### 集約例外ハンドリングの流れ

本機能が提供する範囲はSpring Batchによるジョブ実行が呼び出された後の処理であるため、本機能の提供範囲は下記図の赤枠内となる。

![](images/FW_J_BATCH_02/image2.png)

当該範囲について、以下に、集約例外ハンドリングの処理の流れを示す。

- 例外のスロー

  - 業務APでは、ビジネスロジックで外部システムから連携されるファイル等の入力エラーの場合は、入力チェック例外クラスのValidationExceptionがスローされるため、必要に応じてキャッチし、リスローする。

  - 業務APでは、ビジネスロジックで例外が発生した場合、システム例外クラスのSystemExceptionをスローする。

  - ソフトウェアフレームワーク機能、システム基盤で何らかの問題が発生すると、SystemExceptionまたはその他の予期せぬ例外がスローされる。

- DBMSトランザクションのロールバック

  - 「FW_J_COMMON_05 トランザクション管理機能」により、非検査例外が発生した場合には、DBへの変更操作をロールバックする。

- エラーハンドリングの集約

  - JobExecutionListener を実装してDefaultJobExecutionListener クラスを作成し、ジョブ内で発生したエラーを検知する。

- ログの出力

  - DefaultJobExecutionListenerクラスにてシステムエラーの例外を検知したとき、ExceptionHandlerインタフェースを呼び出し実際のエラーハンドリング処理であるエラーレベルのログ出力を行う。

- 純バッチの場合の終了コードの設定

  - 純バッチでのコマンド実行は、「FW_J_BATCH_01_バッチAP実行制御」の機能によりエラーの種類に応じたBatchStatusに対応する終了コードを返却する。

#### ValidationException

org.springframework.batch.item.validator.ValidationExceptionは、SpringValidatorにより発生する例外である。

#### JobParametersInvalidException

org.springframework.batch.core.JobParametersInvalidExceptionは、JobParametersValidatorインタフェースの実装クラスにより発生する例外である。

#### SystemException

システム例外を非検査例外（RuntimeException継承クラス）で実装する。

メッセージを統制して管理するため、「FW_J_COMMON_07 メッセージ管理機能」と連携し、メッセージID（エラーコード）から対応するメッセージを取得するよう実装するため、コンストラクタから、メッセージIDや置換文字列を渡せるようにする。

#### DefaultJobExecutionListener

本ソフトウェアフレームワークを使用する場合、「FW_J_COMMON_06　ロギング」と連携し、「FW_J_BATCH_01_バッチAP実行制御」機能にて、ジョブの開始・終了時に、処理実行や処理時間の出力、エラーログの出力を行うDefaultJobExecutionListenerクラスを実装する。

エラーログの出力のため、本機能のExceptionHandlerを呼び出す。

詳細は「FW_J_BATCH_01　バッチAP実行制御」を参照のこと。

#### ExceptionHandler

ジョブの実行結果（JobExecution）を受けて例外処理を行うインタフェース。

本機能では、デフォルト実装としてDefaultExceptionHandlerを実装する。以下のとおり、ジョブの実行結果から例外の種類に応じたERRORレベルのログ出力を行う。

1.  エラーがValidationExceptionの場合は、getCause()で取得した原因例外をBindExceptionにキャストしたうえで、予期せぬエラーを示すメッセージID、エラーオブジェクト、エラーになったフィールドのエラーを指定してログ出力を行う。エラーがSystemException、BusinessExceptionの場合は、エラーに設定されたメッセージID、エラーオブジェクト、エラーの引数を指定してログ出力を行う。

2.  上記以外の場合は、予期せぬエラーを示すメッセージID、エラーオブジェクトを指定してログ出力を行う。

3.  

## 機能詳細

### API仕様

#### ValidationExceptionクラス

org.springframework.batch.item.validator.ValidationExceptionは、SpringValidatorにより発生する例外である。\
詳細は[SpringのValidationExceptionのリファレンス](https://spring.pleiades.io/spring-batch/docs/current/api/org/springframework/batch/item/validator/ValidationException.html)を参照すること。

#### JobParametersInvalidExceptionクラス

org.springframework.batch.core.JobParametersInvalidExceptionは、JobParametersValidatorインタフェースの実装クラスにより発生する例外である。

詳細は[SpringのJobParametersInvalidExceptionのリファレンス](https://spring.pleiades.io/spring-batch/docs/current/api/org/springframework/batch/core/JobParametersInvalidException.html)を参照すること。

#### SystemExceptionクラス

SystemExceptionクラスで提供するコンストラクタを以下に示す。

本機能は、別機能と共通して提供する機能である。そのため、詳細は「FW_J_ONLINE_04 集約例外ハンドリング（オンライン）」を参照すること。

###### SystemException (String code, Object… args) コンストラクタ

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| メッセージID | code | String | 検索するメッセージコード |
| バインド変数 | args | Object... | メッセージフォーマットに埋め込む値を指定する |

###### SystemException (Throwable cause, String code, Object… args) コンストラクタ

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| エラーオブジェクト | cause | Throwable | 例外情報を保持するエラーオブジェクト |
| メッセージID | code | String | 検索するメッセージコード |
| バインド変数 | args | Object... | メッセージフォーマットに埋め込む値を指定する |

#### DefaultJobExecutionListenerクラス

JobConfigで、Spring BatchのJobBuilderクラスを用いてJobのBean定義をする際、[JobBuilder.listenerメソッド](https://spring.pleiades.io/spring-batch/docs/current/api/org/springframework/batch/core/job/builder/JobBuilder.html)で、DefaultJobExecutionListenerを設定する。

### プロパティ／環境変数

なし。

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

### Java Config

例外をハンドリングするHandlerをBean定義する。

※入力チェックを行うValidatorのBean定義は「ソフトウェアフレームワーク機能設計書_FW_J_COMMON_09_入力チェック（サーバ）」を参照。

// Job層のSpring Batchの設定クラス

@Configuration

public class JobConfig {

/\*\*

\* SWFWが提供するバッチ用の集約例外ハンドリングクラス

\*/

@Bean

ExceptionHandler defaultExceptionHandler(MessageSource messageSource) {

return new DefaultExceptionHandler(

// バリデーションエラーのメッセージIDを設定

MessageIds.E_EX_9002,

// 予期せぬエラーのメッセージIDを設定

MessageIds.E_EX_9001);

}

/\*\*

\* CSVファイルを読み込み、DTO(TodoRecord)にマッピングするクラス

\*

\* @param filePathName ファイルパス名

\*/

@StepScore

@Bean

FlatFileItemReader\<TodoRecord\> todoListFileReader(

@Value(“#{jobExecutionContext\[‘input.file.name’\]}”) String filePathName) {

return new FlatFileItemReaderBuilder\<TodoRecord\>().name(“todoListReader”)

.resource(new FIleSystemResource(filePathName)).delimited().delimiter(“,”).names(“todoTitle”)

.targetType(TodoRecord.class).encoding(“UTF-8”).build();

}

}

### 入力チェックエラーの例外スロー

BeanValidationを利用した入力ファイルのチェックにおいて、チェックNGとなった場合、javax.validation.ValidationExceptionが自動でスローされる。しかし、入力ファイルの何行目でエラーになったかをログ出力するためには、ValidationExceptionを一度キャッチしエラー発生した行番号を取得してログ出力した後にリスローしなければならない。

また、通常、集約例外ハンドリング機能により、個別にエラー処理を実装する必要はない。

【Recordクラス】

import org.hibernate.validator.constraints.NotBlank;

import jp.or.kkh.yysk.fw.common.validation.MaxStringLength

@Data

public class TodoRecord implements ItemCountAware {

private int count;

@NotBlank

private String todoTitle;

@Override

public void setItemCount(int count) {

this.count = count;

}

}

【Job側の例外処理】

ここではタスクレットモデルでの実装例を示すが、チャンクモデルでも同様である。

「ソフトウェアフレームワーク機能設計書_FW_J_COMMON_09_入力チェック（サーバ）」または[TERASOLUNA Batch Frameworkのドキュメント](https://terasoluna-batch.github.io/guideline/current/ja/Ch06_InputValidation.html#Ch06_InputValidation_Overview_Category)も併せて参考にするとよい。

@StepScore

@Component

@Slf4j

@RequiredArgsConstructor

public classJob001Tasklet implements Tasklet {

private static final ApplicationLogger appLogger = LoggerFactory.getApplicationLogger(log);

private final FlatFileItemReader\<TodoRecord\> todoListFileReader;

// 単項目チェック用のValidator

private final Validator\<TodoRecord\> validator;

ｒ

Private final Validator\<TodoRecord\> todoRecordSpringValidator;

// omitted

@Override

public RepeatStatus execute(StepContribution contribution, ChunkContext chunkContext) throws Exception{

// omitted

TodoRecord item;

try {

todoListFileReader.open(executionContext);

while ((item = todoListFileReader.read()) != null){

try {

validator.validate(item); // 単項目チェック

todoRecordSpringValidator.validate(item); // 相関項目チェック

} catch (ValidationException e) {

// レコードの行番号を指定してログを出力しリスロー

appLogger.warn(MessageIds.W_EX_2001, e, inputFileName, item.getCount());

throw e;

}

// omitted

}

} finally {

todoListFileReader.close();

}

return RepeatStatus.FINISHED;

}

}

### システム例外のスロー

実装上で発生してはいけない箇所でのエラーを検知した場合、業務APはエラーをキャッチしシステム例外クラスのSystemExceptionに置き換えてするように実装する。

@Component

public class SampleSharedService{

// omitted

public void process(){

try{

// omitted

} catch(Exception e){

throw new SystemException(String); // メッセージIDを指定

throw new SystemException(String, Object\[\]); // メッセージID、エラー引数を指定

throw new SystemException(Throwable, String, Object\[\]); // Exception、メッセージID、エラー引数を指定

}

}

}

### JobConfigの定義時のJobExecutionListenerの設定

エラーハンドリング機能は、DefaultJobExecutionListenerをJobのListenerに設定することで有効化されるので、JobConfig実装時には忘れずに設定すること。

@Configuration

@RequiredArgsConstructor

public class SampleJobConfig{

private static final String JOB_NAME = "sampleJob";

// コンストラクタインジェクションによるDI

private final JobRepository jobRepository;

private final JobExecutionListener defaultJobExecutionListener;

…

@Bean

public Job sampleJob(){

return new JobBuilder(JOB_NAME, jobRepository)

.listener(defaultJobExecutionListener)

.start(sampleStep()).build();

}

// Omitted

}

### ExceptionHandlerのカスタム実装

通常は、本機能が提供する、DefaultExceptionHandlerクラスを使用するので、ExceptionHandlerの実装は必要ない。

業務個別にエラーハンドリングのカスタマイズが必要な場合、ExceptionHandlerインタフェースを実装する。

以下に例を示す。

@Slf4j

public class SampleExceptionHandler implements ExceptionHandler{

private static final MonitoringLogger monitoringLogger = LoggerFactory.getMonitoringLogger(log);

// omitted

@Override

public void handler(final JobExecution jobExecution){

// 例外の有無チェック

List\<Throwable\> exceptions = jobExecution.getAllFailureExceptions();

if (exceptions.isEmpty()){

return;

}

// 例外を判別してログ出力

for (Throwable th : exceptions) {

if (th instanceof JsonMappingException error) {

monitoringLogger.error(“メッセージID”, error);

} else if (th instanceof JsonParseException error) {

monitoringLogger.error(“メッセージID”, error);

}

// omitted

}

}

}

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

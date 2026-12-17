# ソフトウェアフレームワーク機能設計書（FW_J_BATCH_03：非同期処理実行制御）

## 機能概要

### 概要

ディレードのオンラインAP（同期処理部分）を起因としたイベント通知により送信されたメッセージをポーリングし、メッセージ内容に基づいたジョブを実行する非同期処理実行制御の機能を提供する。

なお、本機能は標準キューにのみ対応しており、FIFOキューには対応しない。

ジョブの実行は、「FW_J_BATCH_01_バッチAP実行制御」の機能により実施される。

### API一覧

本機能は、内部的に実行制御を処理するため、APIの提供は行わない。

ディレードのジョブの定義に関するAPIは、「FW_J_BATCH_01_バッチAP実行制御」機能としてSpring Batch標準APIを利用する。

APIの詳細は、「FW_J_BATCH_01_バッチAP実行制御」のソフトウェアフレームワーク機能設計書を参照のこと。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
|  | Spring Framework が提供する JMS (Java Message Service) のサポートを含むスターターパッケージ<br>メッセージのポーリングに利用する |
| com.amazonaws:amazon-sqs-java-messaging-lib<br>（Amazon SQS Java Messaging Library） | Amazon SQSでJava Message Service (JMS)を使用する為のライブラリ |
| バッチAP実行制御<br>（Spring Batch） | ジョブの実行制御に利用する。 |
| org.elasticmq:elasticmq-rest-sqs_3<br>（ElasticMQ） | 製造・テスト支援機能としてSQSのローカル実行機能を提供するライブラリ。 |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

- コンポーネント図

- ![](images/FW_J_BATCH_03/image1.png)

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| ― | Amazon SQS | Amazonが提供するキューサービス |
| ― | ElasticMQ | 製造・単体テスト時に利用するSQSのローカル実行のFake |
| ― | ジョブ実行情報 | SpringBatchが提供するメタデータテーブル |
| ― | SQSトランザクション管理テーブル | 整合性チェックに利用するテーブル |
| ― | 非同期処理停止マスタテーブル | 非同期処理を安全に停止するためのテーブル |
| ― | AWS SQS Java Messaging Library | SpringJMSからの指示によりAWS SDKを利用してSQSへメッセージ取得する。 |
| Spring JMS | JmsListenerAnnotationBeanPostProcessor | Spring JMSによりSQSからメッセージ受信すると@JmsListenerが付与されたリスナーメソッドを実行する |
| Spring JMS | MessageListenerContainer | JMSListenerのスレッドを管理するクラス |
| Spring JMS | JMSListenerEndpointRegistry | JMSListenerの開始終了をコントロールできるエンドポイント |
| jp.or.kkh.yysk.fw.batch.async.listener | AsyncMessageListener | @JmsListenerを付与したメソッドを持ち、非同期処理実行を行うクラス |
| バッチAP実行制御<br>（Spring Batch） | JobOperator | ジョブ実行の機能を提供するインタフェース |
| バッチAP実行制御<br>（Spring Batch） | JobRepository | ジョブ実行情報を更新・管理するインタフェース |
| バッチAP実行制御<br>（Spring Batch） | JobRegistry | ジョブとジョブ名の組合せを管理できるインタフェース |
| 業務APに依存 | JobConfig | 業務APのジョブ設定クラス |
| jp.or.kkh.yysk.fw.batch.async.sqslocal | ElasticMQLocalExecutor | ElasticMQを起動しローカル動作確認用のキューを作成するクラス |
| jp.or.kkh.yysk.fw.batch.async.service | AsyncListenerStateController | 非同期処理実行制御の開始終了を管理する |
| jp.or.kkh.yysk.fw.batch.async.service | SqsTransactionService | SQSトランザクション管理テーブルを更新するためのサービス |
| jp.or.kkh.yysk.fw.common.async.repository | SqsTransactionManagementRepository | SQSトランザクション管理テーブルを操作するリポジトリ |

### 実現方式

本機能を利用するアプリケーションは、SQSからメッセージをポーリングし、メッセージの内容に基づいて、「FW_J_BATCH_01_バッチAP実行制御」機能を利用し、Spring Batchを用いたジョブを実行する。

さらに、非同期処理実行依頼のメッセージとRDBの業務データとの整合性チェック機能や、重複実行を防ぐ制御機能も本機能が担う。

これにより、業務実装者はジョブおよび業務ロジックの実装に専念することが可能となる。

#### 処理フロー

以下に、本機能の処理フローを示す。

※以降、本文中に登場する「ACK」および「NACK」は、JMS（Java Message Service）において以下の定義に基づくものとする。

- ACK（Acknowledge）: 正常に処理されたことを通知する応答。SQSのメッセージを削除する。

- NACK（Negative Acknowledge）: 正常に処理されなかったことを通知する応答。SQSのメッセージは削除しない。

<!-- -->

- 処理フロー

1.  メッセージの受信

    - オンラインAPまたはバッチAPによりSQSに送信されたメッセージを、本機能がポーリングし、受信する。

2.  整合性チェック

    - 受信したメッセージとDBの整合性が保たれていることを確認する。

    - 整合性チェックに失敗した場合は、異常なメッセージと判断し、メッセージをアクナレッジした上で警告ログを出力し、処理を終了する。

3.  SQSトランザクション管理テーブルの更新

    - 受信したメッセージに対してDBで管理されているメッセージのSQSメッセージIDが一致しない場合、DLQからのリドライブによる再実行と判断し、SQSトランザクション管理テーブルのリドライブSQSメッセージIDを更新する。

4.  再実行判定

    - 受信したメッセージが初回の実行か再実行かを判定する。

    - ジョブIDおよびジョブパラメータでジョブ実行テーブルを検索し、以下の通り判定する。

      - データが取得できない場合: 【初回実行】

      - データが取得できる場合: 【再実行】

    - 判定結果により、後続の処理を切り替える。

【初回実行の場合】

5.  ジョブの存在確認

    - 受信したジョブのジョブIDがBean登録されているかを確認する。

    - 未登録の場合は、ERRORログを出力してメッセージを削除する。

6.  重複実行制御

    - 重複実行制御用ロックテーブルに排他用レコードを登録することで、同一ジョブの重複実行を防ぐ。

詳細は「FW_J_BATCH_01_バッチAP実行制御」のソフトウェアフレームワーク機能設計書を参照のこと。

7.  ジョブの実行

    - ジョブを実行する。

      - ジョブ開始時に、メッセージIDやジョブ実行パラメータなどのジョブ実行情報をメタデータテーブルに格納し、永続化する。

8.  ジョブの実行結果確認

    - ジョブが正常終了した場合、メッセージを削除し、処理を終了する。

    - ジョブが異常終了した場合、例外理由に応じてログの出力および処理の終了方法を切り替える。\
      詳細は[2.3.7](#例外ハンドリング)[例外ハンドリング](#例外ハンドリング) を参照すること。

【再実行の場合】

9.  ジョブ実行ステータスの判定

    - ジョブ実行テーブルからジョブ実行ステータスを取得する。

    - ジョブ実行ステータスにより後続の処理を切り替える。

\[COMPLETEDの場合\]

10. 処理終了

    - ジョブ実行ステータスが「COMPLETED」の場合、すでにジョブが完了している為、不正な実行と判断し、WARNログを出力した後、メッセージをACK(削除)し、処理を終了する。

\[STARTED、STARTINGの場合\]

11. 処理終了

    - ジョブ実行ステータスが「STARTED、STARTING」の場合、既にジョブが実行されている為、不正な実行と判断し、WARNログを出力する。

    - ジョブ実行中に、ジョブ実行ステータスを更新できずにディレードAPが終了してしまった場合もジョブ実行ステータスは「STARTED、STARTING」となる。\
      この場合は、メッセージをACKしてしまうと失敗したジョブが正常終了されて検知できなくなってしまうため、メッセージをNACK（削除しない）する。メッセージが規定回数以上NACKされたときにDLQへ移動するため、DLQへの移動をもってジョブの異常検知を行う。

\[FAILED、STOPPEDの場合\]

12. ジョブ再実行指示

    - ジョブ実行ステータスが「FAILED、STOPPED」の場合、異常終了時のジョブの再実行と判断し、再実行処理へ進む。

13. ジョブ再実行時の重複実行制御

    - 重複実行制御用ロックテーブルに排他用レコードを登録することで、同一ジョブの重複実行を防ぐ。

詳細は「FW_J_BATCH_01_バッチAP実行制御」のソフトウェアフレームワーク機能設計書を参照のこと。

14. ジョブ再実行

    - ジョブを再実行する。

    - ジョブが正常終了した場合、メッセージをACK（削除）し処理を終了する。

    - ジョブが異常終了した場合、例外理由に応じてログの出力および処理の終了方法を切り替える。\
      詳細は[2.3.7](#例外ハンドリング)[例外ハンドリング](#例外ハンドリング) を参照すること。

\[それ以外の場合\]

15. 処理終了

    - ジョブ実行ステータスが\[それ以外\]の場合、不正な実行と判断し、WARNログを出力する。

    - UNKNOWNやABANDONEDといったジョブ管理テーブルのステータス上、自動で再実行ができない場合であり、運用対処によるデータ復旧後に再実行するケースである。このため、ジョブを正常終了させメッセージをACK（削除）してしまうと、データ復旧後にDLQリドライブを使用したジョブの再実行ができなくなってしてしまうため、メッセージをNACK（削除しない）する。

- 処理シーケンス

![](images/FW_J_BATCH_03/image2.png)

（次ページへ）

![](images/FW_J_BATCH_03/image2.png)

#### 非同期処理実行依頼のメッセージ仕様

本機能が想定するSQSへ送信する非同期処理実行依頼メッセージの仕様を以下に示す。

- オンラインAPからの実行依頼の場合

  - jobId　…　ジョブID（Spring BatchのJobNameに対応）

  - parameters　…　ジョブパラメータを、任意のキー名と値のペアで複数指定

```
{
    "jobId": "job001", // ジョブIDを指定
    "parameters": { // ジョブパラメータを指定(複数指定可)
        "param01": "aaa",
        "param02": "bbb"
    }
}
```

#### ジョブ実行

メッセージから取得したジョブIDおよびジョブパラメータを引き渡し、「FW_J_BATCH_01 バッチAP実行制御」機能の仕組みにより、Spring BatchのJobOperator.start()メソッドを使用し、ジョブを実行する。

SpringBatchに関するジョブ実行の仕組みの詳細は、「FW_J_BATCH_01 バッチAP実行制御」のソフトウェアフレームワーク機能設計書を参照のこと。

本機能の処理イメージ

![](images/FW_J_BATCH_03/image3.png)

#### メッセージのポーリング

ディレード処理方式における非同期処理実行依頼によりSQSに送信された非同期実行依頼のメッセージを定期的にポーリングする為、Spring JMSを使用して実現する。

AWS SDKだけではSpring JMSに対応できないため、SQSのJMS実装に対応したAmazon SQS Java Messaging Libraryを併用して使用する。

Spring JMSでは、メソッドに@JmsListenerアノテーションを付与することで、メッセージ受信時のイベントを検知し自動的にそのメソッドが実行されるようになる。

@JmsListener アノテーションの containerFactory 属性には、Amazon SQS Java Messaging Library の SQSContainerFactory をセットした DefaultJmsListenerFactory の Bean 名称を指定することで、SQS のメッセージを受信することが可能となる。

Spring JMSとAWS SQS Messaging Libraryの内部実装では複雑なマルチスレッド制御を行っている。なお、この部分については、Spring Bootの設定によるJavaの仮想スレッドは未対応である。

- Spring JMSがyysk.async.listener.concurrencyプロパティで事前に設定した数だけ、メッセージを並列処理するスレッド（実装上「JmsListenerEndpointContaier」というプレフィックスのスレッド名で、以降、「JMSListenerスレッド」と呼ぶ）とSQSへメッセージポーリングするスレッド（実装上、「ConsumerPrefetchThread」というプレフィックスのスレッド名で、以降、「ConsumerPrefetchスレッド」と呼ぶ）の2種類のスレッドが対になった状態で起動する。

  - JMSListenerスレッドは、Spring JMSのDefaultMessageListenerContainerクラスによって作成され、デフォルトではorg.springframework.core.task.SimpleAsyncTaskExecutor（VirtualThread設定なし）により管理されるスレッドで、DefaultMessageListenerContainer内部で管理されるRunnableインタフェースの実装によるメッセージ処理が実行される。

  - 対となるConsumerPrefetchスレッドは、AWS SQS Java Messaging LibraryのSQSMessageConsumerクラスによって作成され、java.util.concurrent.Executors.newSingleThreadExecutorメソッドによるExecutorServiceで管理されるスレッドで、Runnableインタフェースを実装したSQSMessageConsumerPrefetchクラスの実装によるSQSからのメッセージ取得処理が実行される。

- JMSListenerスレッドは、Amazon SQS Java Messaging Library側で動作するConsumerPrefetchスレッドに対して、メッセージ受信要求を行う。要求を行うとSQSMessageConsumerPrefetchクラス内の受信要求数（messagesRequested）がカウントアップし受信要求数が1になるが、受信処理が終わり次第0に戻る。

- SQSの標準キューに対して、ConsumerPrefetchスレッドは最大20秒（固定値）の待ち時間（waitTimeSeconds）でのロングポーリングを行い、メッセージを取得する。両スレッド間で安全に同期しメッセージをやり取りするためにSQSMessageConsumerPrefetchクラス内にキューの役割を持った変数（「messageQueue」と呼ぶ）を用意しており、ConsumerPrefetchスレッドは、取得したメッセージを当該変数に格納する。

  - この時、messageQueueへ実際にプリフェッチする数は、受信要求数とプリフェッチ数（yysk.async.listener.number-of-messages-to-prefetchプロパティ）の設定値のうち大きいほうの値である。

  - SQSへの1回の受信API（ReceiveMessage）呼び出し時、少なくとも1つ以上のメッセージが利用可能になっているとただちにメッセージを取得し返却する。なお、この時、APIの[MaxNumberOfMessages](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/APIReference/API_ReceiveMessage.html#SQS-ReceiveMessage-request-MaxNumberOfMessages)パラメータで指定した件数（最大10件）までメッセージを一度に取得できる。

  - ReceiveMessageのMaxNumberOfMessagesパラメータの値は、プリフェッチしたい数が10件以下ならその数で設定される。10件より大きいと1回に受信するメッセージを10件に設定して、SQSの受信APIを呼び出す。

- その後、「JMSListenerスレッド」側で同変数からメッセージを取得し、メッセージ内のジョブID、ジョブパラメータといった非同期処理実行依頼の情報をもとにSpring Batchのジョブを同期的に起動する。

つまり、本機能では、各ジョブは「JMSListenerスレッド」で起動するため、１つのJavaアプリケーション（Java VMプロセス）内でのジョブの並列実行数を上げるためには、concurrencyプロパティを調整する。

number-of-messages-to-prefetchプロパティでプリフェッチ数を上げると、並列数が小さい状態であってもSQSから1回あたりの受信API（ReceiveMessage）で取得できるメッセージ数が多くなり、コスト効率の高いAPI発行を行う。

しかしながら、ConsumerPrefetchスレッドがconcurrencyプロパティで設定した並列数分だけ起動する実装であることから、number-of-messages-to-prefetchプロパティの設定値を大きくして一つのConsumerPrefetchスレッドで一度に複数メッセージを受信した場合、他のConsumerPrefetchスレッドにメッセージが分散されず、一つのスレッドでジョブを処理することとなり、複数スレッドを活用することができない。

一方で、対となるJMSListenerスレッドが一度にジョブ実行するメッセージは1つであるため、プリフェッチされたメッセージがmessageQueue内でJMSListenerによる処理待ち中に可視性タイムアウト時間を超過してしまうと、他コンテナ上のAPや同AP上の他のConsumerPrefetchスレッドによって受信されてしまう。これによりSQSの受信回数の閾値（maxReceiveCount）を超過しやすくなり、DLQに移動するメッセージが多発する。

このため、本プロジェクトでは、プリフェッチ数（number-of-messages-prefetch）に「0」を設定することでプリフェッチ処理を行わないようにする。

![](images/FW_J_BATCH_03/image4.png)

ポーリング対象のキューの名称や、リスナーの並列実行数などは、SpringBootのプロパティ（application.yml等）にて設定する。設定内容については、「[[3.3](#プロパティ環境変数)](file:///C:\\Users\\yoshidamss\\tvc\\01_ソフトウェアフレームワーク機能設計書\\ソフトウェアフレームワーク機能設計書_FW_J_BATCH_03_非同期処理実行制御.docx#_プロパティ／環境変数)[プロパティ／環境変数](#プロパティ環境変数)を参照のこと。Spring JMSとAmazon SQS Java Messaging Libraryの実装では、メッセージの待機時間として20秒固定のロングポーリングが指定される。そのため、SQSのキュー側でメッセージ待機時間を設定しても、本機能の待機時間指定が優先されることに注意すること。

#### DBトランザクションとのデータ整合性のチェック

キューを使用したディレード処理において、前方のオンラインAPやバッチAPでの処理で、SQSへのメッセージの送信後にDBのコミットが失敗した場合など、キューのメッセージ受信状態とDBのコミット状態の整合性が取れなくなる可能性がある。データ整合性がとれない状態でジョブを実行してしまうとシステムの誤動作となる。

本機能では、ジョブ実行前にキューとDBの整合性が保たれていることを確認するため、メッセージを一意に特定する相関IDを利用した、以下の処理で整合性を保つことを実現する。相関IDを用いる理由については「[2.3.9](#dlqからのリドライブによるジョブのリカバリ) [DLQからのリドライブによるジョブのリカバリ](#dlqからのリドライブによるジョブのリカバリ)」を参照のこと。

1.  SQSトランザクション管理テーブルを参照し、受信した相関IDのレコードが存在するかを確認する。SQSトランザクション管理テーブルからのデータ取得は、「FW_J_COMMON_04_DBアクセス制御（RDB）」を利用する。\
    相関IDは「FW_J_COMMON_15_非同期処理実行依頼」にて生成されたUUIDである。相関IDとSQSメッセージIDは、SQSのメッセージに含まれるヘッダーのメッセージ属性に登録されており、Spring JMSのAPIではヘッダー情報として相関IDは「[jms_correlationId](https://docs.spring.io/spring-framework/docs/current/javadoc-api/constant-values.html#org.springframework.jms.support.JmsHeaders.CORRELATION_ID)」、SQSメッセージIDは「[jms_messageId](https://docs.spring.io/spring-framework/docs/current/javadoc-api/constant-values.html#org.springframework.jms.support.JmsHeaders.MESSAGE_ID)」から取得することができる。\
    この時、「FW_J_COMMON_15_非同期処理実行依頼」で相関IDを登録する場合はAWS SQS Messaging LibraryのAPIで定義されたメッセージ属性のキーとして「[JMS_SQSCorrelationID](https://javadoc.io/doc/com.amazonaws/amazon-sqs-java-messaging-lib/latest/constant-values.html#com.amazon.sqs.javamessaging.message.SQSMessage.JMS_SQS_CORRELATION_ID)」を使用しておりキーの名称が異なっているが、本機能ではSpring JMSのAPIで取得するため上記のキー情報でマッピングできることに留意する。

2.  同一の相関IDのレコードが存在する場合、正常にデータがコミットされているとみなし、処理を続行する

3.  同一の相関IDのレコードが存在しない場合、まだ、DBコミットが終わっていない可能性があるので、いったんエラーとしてメッセージを削除せず、可視性タイムアウト後再度受信し①を再試行する。再試行回数は、事前の設定した回数分（yysk.async.listener.max-receive-countプロパティ）実施する。

それでもレコードが存在しない場合は、キューとDBの整合性が取れていないと判断し、メッセージをACK（削除）し、処理を終了する

なお、メッセージを何回受信したかは、SQSからのメッセージに含まれるメッセージ属性の「ApproximateReceiveCount」の値を利用して判定する。（JMSとしては「JMSXDeliveryCount」の値として格納されている）

#### ジョブの重複実行制御

SQSの標準キューでは、複数同一のメッセージを受信する可能性があり、冪等性を持つように設計する必要がある。本機能では、重複実行を制御するために「FW_J_BATCH_01 バッチAP実行制御」機能の「ジョブ実行時の重複実行制御」を利用する。

#### 例外ハンドリング

##### ジョブ実行前の例外ハンドリング

「FW_J_BATCH_01_バッチAP実行制御」機能を利用し、Spring Batchを用いたジョブを起動する際、同一ジョブが既に完了している等のジョブの起動関連の例外は、MessageListenerにてキャッチする。

例外発生起因によりログレベルを切り分けてログを出力し、メッセージを削除する。ログレベルの切り分けは以下の通りである。

- WARN：Spring Batch起因によるエラー

- ERROR：業務APからスローされるエラーであり、ジョブ失敗を検知するためにエラーログを出力する。

MessageListenerにてキャッチするSpringBatchの例外は以下のとおりである。

| 例外 | 発生理由 | ログレベル |
| --- | --- | --- |
| JobInstanceAlreadyCompleteException | 同一ジョブが既に完了している | WARN |
| JobExecutionAlreadyRunningException | 同一ジョブが既に実行中 | WARN |
| JobRestartException | 同一ジョブの再実行に失敗 | WARN |
| InvalidJobParametersException | ジョブパラメータが無効 | ERROR |

##### ジョブ実行中の例外ハンドリング

Spring Batchジョブ実行中の発生するシステムエラーによる例外は、「FW_J_BATCH_02_集約例外ハンドリング（バッチ）」でハンドリングしERRORログを出力する。

その後、MessageListenerでバッチの実行結果のステータスを確認後、ジョブが正常終了していない場合には、WARNログを出力してからメッセージをNACK（削除しない）する。

これにより、SQSの可視性タイムアウトの経過後に自動的にジョブを再実行する仕組みを実現している。

なお、Spring JMSとSQS Java Messaging Libraryの仕組み上、デフォルトの実装ではNACK時に、可視性タイムアウトを0に設定してしまうため、即時再試行されてしまう。このため、AWS SDKのSQSClientでのChangeMessageVisibilityBatchRequestのAPIが呼ばれる処理をインターセプトして、事前に設定した開始性タイムアウト時間（yysk.async.messaging.visibility-timeoutプロパティ）で上書きするようにする。

##### 重複実行制御による例外ハンドリング

重複実行制御によりジョブの呼び出しに失敗した場合は、既に同一ジョブが実行されているため、WARNログを出力してからメッセージをNACK（削除しない）する。

メッセージのACKはジョブ呼び出しに成功したジョブが責任を持ち、呼び出しに失敗したジョブによるACKは行わない。

ジョブの実行時間によっては、実行中のジョブが終わる前にNACK（削除しない）したメッセージの可視性タイムアウトとなり、SQSによるジョブのリトライが発生する可能性がある。その場合はSpring Batchのメタテーブルの状態でジョブ呼び出しを失敗させることで、ジョブの重複実行を防止できる。

#### ジョブ再実行

Spring Batchでは、新規ジョブ実行時に、ジョブ実行IDが採番され、そのIDをもとに、ジョブの再実行を実施できる。

「[2.3.8](#ジョブ再実行)[ジョブ再実行](#ジョブ再実行)」での「メッセージ再受信による再実行時」には、受け取ったメッセージに含まれる同一ジョブID、ジョブパラメータで新規ジョブとして開始してしまうと、「[2.3.6](#ジョブの重複実行制御)[ジョブの重複実行制御](#ジョブの重複実行制御)」で記載したSpring Batchの重複実行制御の仕組みによりジョブが実行されずに終了してしまう。

そこで、ジョブ実行管理テーブルを確認し、該当のジョブIDが存在するかを確認し、ジョブが失敗状態の場合には、失敗時のジョブ実行IDを取得し、ジョブの再実行を実施するように実装する。

ジョブの再実行には、失敗時のジョブ実行情報を引き渡し、「FW_J_BATCH_01 バッチAP実行制御」機能の仕組みにより、Spring BatchのJobOperator.restart()メソッドを使用する。SpringBatchに関する仕組みの詳細は、「FW_J_BATCH_01 バッチAP実行制御」のソフトウェアフレームワーク機能設計書を参照のこと。

本機能では、ディレード処理方式による、キューから受信したメッセージをトリガとするジョブが失敗した場合、メッセージの再受信により、ジョブを再実行する。

- @JmsListenerアノテーションで定義されたメソッドから上位に例外をスローすることでNACK（否定応答）として扱われる。その結果、メッセージが可視性タイムアウトを迎えると、再度キューから同じメッセージが受信される。これにより、自動的にジョブの再実行が行われ、一時的なエラーに対応することが可能となる。

- 最大受信回数を超過したメッセージはDLQ（Dead Letter Queue）に移動される。再度同一のメッセージを利用し、再実行を行う場合、リドライブ（DLQから通常のキューにメッセージを戻す処理）により、再実行を可能とする。

なお、「FW_J_BATCH_01 バッチAP実行制御」機能の仕組みにより、ジョブの再実行方式のは「リラン」と「リスタート」の2つがある。ジョブの再実行は、通常、「リラン」で対応するシンプルなジョブ設計（タスクレット）にすることを推奨する。

- リラン

  - ジョブを最初から実行する

  - 1つのSTEPで構成されるタスクレットモデルの場合、リランとなる

- リスタート

  - 失敗したジョブの途中から再開する

  - チャンクモデルや複数のSTEPで構成されるタスクレットモデルの場合、リスタートとなる。

#### DLQからのリドライブによるジョブのリカバリ

「[2.3.8ジョブ再実行](#ジョブ再実行)」の仕組みにより、一定回数再実行されてもジョブが正常終了しない場合は、キューのメッセージはDLQへ移動される。

運用作業を経てエラー原因が解消された後、SQSのリドライブ機能を用いて、DLQから元のキューへメッセージを戻すことで、ジョブを再実行し復旧させることができる。

しかし、[AWSのドキュメント](https://docs.aws.amazon.com/ja_jp/AWSSimpleQueueService/latest/SQSDeveloperGuide/sqs-configure-dead-letter-queue-redrive.html#sqs-configure-dead-letter-queue-redrive-API)の通り、リドライブにより同一メッセージに対して新しいメッセージIDが採番される。このため、「[2.3.5](#dbトランザクションとのデータ整合性のチェック) [DBトランザクションとのデータ整合性のチェック](#dbトランザクションとのデータ整合性のチェック)」に使用するSQSトランザクションテーブルの主キーに、SQSメッセージIDを使用してしまうと、該当のレコードを取得できずデータ整合性チェックに失敗し、メッセージが削除されてしまう。

この問題への対策として、リドライブしても変わらない、メッセージを一意に特定できる相関IDが必要となる。「FW_J_COMMON_15_非同期処理実行依頼」では、メッセージ属性に相関IDを設定し送信し、SQSトランザクションテーブルの主キーとして登録するようにしている。

なお、「FW_J_COMMON_15_非同期処理実行依頼」ではクラウドサービス障害時の解析を容易にするため、送信時のSQSのメッセージIDを登録するが、本機能では、リドライブ時の新しいSQSメッセージIDもSQSトランザクション管理テーブルに保存する。

このとき、トランザクションを独立させることで、テーブル更新を即座にコミットするようにし、更新に失敗した場合も警告ログを出力して処理を継続させる。

#### 製造・テスト支援機能

製造／単体テスト時の場合は、アプリケーション起動時に、組み込み起動するElasticMQ（SQSのローカル実行のFake）を利用し、SQSへアクセスできない、開発端末ローカルでの動作確認やテスト実行時でも容易に動作確認できるようにする。

yysk.async.sqslocal.enabled=true時に、ElasticMQLocalExecutorクラスがBean定義され、@PostConstructによる初期化処理時に、ElasiticMQの起動を実施する。

#### 運用・保守支援機能

アプリケーションのデプロイやサーバのスケールインでコンテナを停止しなくてはいけないとき、実行中のジョブが停止されないよう、キューメッセージの受信を停止する予閉塞の機能を提供する。

キューメッセージの受信状態は、JmsListenerEndpointRegistryクラスのstartメソッドとstopメソッドで切り替えを行う。

AsyncListenerStateControllerクラスでは、Scheduledアノテーションを利用したスケジュール処理で、定期的に非同期処理停止マスタテーブルをSELECTし、自身のアプリケーション名が登録されている場合はキューメッセージの受信を停止し（stopメソッドを実行）、未登録の場合は受信を開始（startメソッドを実行）する。

なお、アプリーション名はspring.application.nameのプロパティ値を利用する。

また、Spring JMSのデフォルト設定では、AP起動時の非同期処理停止マスタテーブルの状態がメッセージ受信を停止する状態であっても、テーブル内容を確認するよりも前に、メッセージを受信するJMSListenerが自動起動してしまい、SQSからメッセージを取得してしまう問題が発生する。

そこで、DefaultJmsListenerContainerFactory#setAutoStartUp(false)を設定することでAP起動時のJMSListenerContainerの自動起動を無効化し、前述のAsyncListenerStateControllerのスケジュール処理にてマスタテーブルの状態を確認してからJMSListenerを明示的に開始（start）させる。

JMSListenerの起動タイミングがAsyncListenerStateControllerのスケジュール設定に依存するため、ScheduledアノテーションのinitialDelay（初回起動の実行を遅らせる設定、デフォルトは-1で、Bean生成時に即時実行される。）の設定を変更する場合は注意すること。

## 機能詳細

### API仕様

なし。

ジョブの定義に関するAPIは、「FW_J_BATCH_01_バッチAP実行制御」のソフトウェアフレームワーク機能設計書を参照のこと。

### 製造・テスト支援機能

製造時、テストコードでの動作確認の場合は、yysk.async.sqslocal.enabledプロパティを設定することで、アプリケーション起動時に、組み込みでElasticMQ（SQSのローカル実行のFake）を起動しキューを作成することができるので、SQSへアクセスできない開発端末ローカルでの動作確認やCIサーバでのテスト実行時でも容易に動作確認できるようになっている。

なお、クラウド環境上ではAWS SQSを利用するため、ElasticMQを起動するyysk.async.sqslocal.enabledの設定を有効化しないこと。

### プロパティ／環境変数

本機能で使用するプロパティについては「FW_J_COMMON_08_プロパティ管理」の機能を利用し、Spring Bootのプロパティに設定する。

設定ファイル（application.yml）は、環境依存の設定に応じて適切に管理を行う必要がある。

クラウド環境上では、接続情報や性能に関わる設定を、Systems Managerパラメータストアから取得する。

詳細は「FW_J_COMMON_08 プロパティ管理」を参照すること。

設定項目を以下に示す。

- 「FW_J_BATCH_01 バッチAP実行制御」関連のプロパティ

Spring Boot、Spring Batchのプロパティについては、Spring Bootのアプリケーションプロパティ一覧（[spring.batch.xxxのプロパティ](https://docs.spring.io/spring-boot/appendix/application-properties/index.html#appendix.application-properties.integration)）を参照のこと。また、本機能実行のためには、特に重要なプロパティとして以下がある。詳細については、「FW_J_BATCH_01 バッチAP実行制御」を参照すること。

1.  Spring Batch標準のコマンド実行機能が有効になり、アプリケーション起動時にJobConfigで定義した全ジョブが実行されないよう、「spring.batch.job.enabled」プロパティをfalseにする。

2.  バッチAPの実行制御機能を切り替えるため、「yysk.batch.type」にディレード処理方式による非同期処理実行を示す「async」を設定する。

また、Spring Boot3.2、Java21から、[仮想スレッドの対応](https://github.com/spring-projects/spring-boot/wiki/Spring-Boot-3.2-Release-Notes#support-for-virtual-threads)がされている。本システムのアプリケーションではSpring Bootのプロパティ「spring.threads.virtual.enabled」を「true」に設定することで、仮想スレッドによる動作を有効化することができる。これにより、スループットを大幅な改善が期待できる。詳細は、[Spring Bootのドキュメント](https://docs.spring.io/spring-boot/docs/current/reference/html/features.html#features.spring-application.virtual-threads)を参照のこと。なお、Spring JMSによるメッセージポーリングに関するスレッドは仮想スレッド対応していない。

| プロパティ名称                 | 必須 | ディレードでの設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| spring.batch.job.enabled       | ○    | false                | true         | \-   |
| yysk.batch.type                | ○    | async                | \-           | \-   |
| spring.threads.virtual.enabled | \-   | true                 | \-           | \-   |

- 本機能の拡張フレームワークによるSQS、Spring JMS関連のプロパティ

SQSからのメッセージ取得や並列実行等の本機能独自の性能パラメータについて、以下の設定がある。

特に、yysk.async.listener.receive-timeoutプロパティについては注意が必要である。

Spring JMSのDefaultJmsListenerContainerFactoryクラスのreceiveTimeoutプロパティに対応するプロパティである。Spring JMSとAmazon SQS Java Messaging Libraryの組み合わせでの利用する場合、DefaultJmsListenerContainerFactoryのreceiveTimeoutがデフォルト値（1秒=1000ミリ秒）のままだと、タイミングによって、メッセージがDLQへ移動してしまう事象が発生することが分かっており、この事象を回避するパラメータ値で上書きするようにしている。「[2.3.4](#メッセージのポーリング)[メッセージのポーリング](#メッセージのポーリング)」も参照してほしいがAmazon SQS Java Messaging Library側で動作するSQSMessageConsumerPrefetchスレッドがSQSからのメッセージ受信処理中、最大20秒のタイムアウト（固定値で実装されている）でロングポーリングする。並行して、JMSListener側スレッドの処理はreceiveTimeoutプロパティ値（＝デフォルト1秒）で待機となるが、SQSMessageConsumerPrefetchのロングポーリングに時間がかかり、1秒以内にメッセージが取得されないと、JMSListenerの待機処理がタイムアウトしJMSListenerが終了してしまう。この状態になると、SQSMessageConsumerPrefetchは、JMSListenerが終了し処理できないメッセージを取り消し（NACK）、SQSの可視性タイムアウトを0秒に強制設定し即時にAPがメッセージ受信しリトライできるようにする。この事象が繰り返されると、瞬時に指定回数（SQSのmaxReceiveCount）分、メッセージ処理に失敗してしまい、メッセージがDLQへ移動してしまう。この事象を防止するためには、JMS Listener側のタイムアウト値（receiveTimeoutプロパティ）を20秒以上に設定する必要がある。そこで、本プロパティのデフォルト値も25秒（25000L）として、通常設定不要にしている。また、yysk.async.visibility-timeoutプロパティでNACK時の可視性タイムアウトが0秒にならないように上書きしている。

| プロパティ名称 | プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- | --- |
| spring.application.name | spring.application.name | ○ | アプリケーション名 | - | アプリケーション名。<br><a href="#運用保守支援機能">2.3.11運用・保守支援機能</a>のメッセージ受信状態の切り替え機能を利用するために利用する。 |
| yysk.async.listener | yysk.async.listener | - | - | - | 非同期実行制御に利用する設定 |
|  | queue-name | 〇 | キュー名を表す文字列 | - | リスナー（JmsListener）が待ち受けするSQSのキュー名。 |
|  | number-of-messages-to-prefetch | - | 数値 | 10 | SQSのメッセージのプリフェッチ数。 |
|  | concurrency | - | “1”、“1-10”といった文字列 | “1-5” | リスナーの並列実行数。<br>本プロジェクトではプリフェッチを無効にするため、「0」を指定すること。 |
|  | receive-timeout | - | 数値（ミリ秒） | 25000L | リスナーがメッセージ取得時に待機するタイムアウト時間（ミリ秒）。必ず20000L（20秒）以上にすること。 |
|  | integrity-check | - | true/false<br>※通常true | true | 整合性チェックの有無。<br>trueの場合、整合性チェックを行う。<br>開発時の負担軽減を目的とした機能であるため、本番設定では必ずtrueとすること。 |
|  | max-receive-count | - | 数値 | 2 | 整合性チェックの再試行の最大回数。<br>指定した分だけSQSからメッセージを受信してデータ整合性チェックを再試行する。 |
|  | check-stop-interval-seconds | - | 数値 | 60 | メッセージ受信状態切替の周期時間（秒）。 |
| yysk.async.visibility-timeout | yysk.async.visibility-timeout | - | 数値（秒） | 30 | NACK応答時の可視性タイムアウト時間（秒） |

| プロパティ名称 | プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- | --- |
| yysk.async.sqslocal | yysk.async.sqslocal | - | - | - | ElasticMQの設定。<br>SQSをローカル起動する機能であるため、クラウド環境では有効化しないこと。 |
|  | enabled | - | true | - | ElasticMQの有効化設定。<br>trueの場合、ElasticMQを起動する。 |
|  | port | - | ポート | 9324 | ElasticMQの接続ポート。 |
|  | region | - | リージョン | ap-northeast-1 | ElasticMQのリージョン。 |
|  | listener.delay-seconds | - | 数値（秒） | 0 | ElasticMQの遅延配信時間。<br>整合性チェックを有効にしてローカル動作確認する場合は、本設定を1秒以上にしないとエラーになってしまうため注意。 |

- application.ymlの記載例

application.ymlの記載例を以下に示す。

```
# application.yml
spring:
  batch:
    job:
      enabled: false #SpringBatchのデフォルト設定を無効化

  thread:
    virtual:
      enabled: true #仮想スレッドの有効化
yysk:
  batch:
    type: async #非同期処理実行制御を有効化
```

製造・テスト支援機能の有効化や、キュー名等のSQSの接続情報は動作環境によって変わるため、製造時は、プロファイルごとのapplication-(プロファイル名).ymlで定義する。

製造時、プロファイル名をlocalとしてapplication-local.ymlを定義する。

```
# application-local.yml
yysk:
  async:
    sqslocal:
      enabled: true #ElasticMQを有効化
    listener:
      queue-name: que-name #キュー名を指定
```

クラウド環境（各種テスト環境、本番環境）の場合、接続情報や性能評価に関わる設定はSystems Management パラメータストアに情報を設定し、「FW_J_COMMON_08 プロパティ管理」機能を使って読み込むよう定義する。

詳細は「FW_J_COMMON_08 プロパティ管理」を参照すること。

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

### 非同期処理実行依頼メッセージの送信

本機能を呼び出すには、前方のオンラインAPまたは、ディレードのバッチAPにて、

「FW_J_COMMON_15 非同期処理実行依頼」機能を用いて、キュー（SQS）へ、非同期処理の実行を依頼するメッセージを送信するように実装する。

利用例の詳細は、「FW_J_COMMON_15 非同期処理実行依頼」のソフトウェアフレームワーク機能設計書を参照すること。

ここでは、オンラインAPから非同期処理実行依頼メッセージを送信する例を示す。

オンライン処理の場合は、Serviceクラスをトランザクション境界として、@Transactionalによるトランザクション管理を実施するが、さらに非同期処理実行依頼のメッセージ送信のトランザクションデータ整合性を担保するため@SqsTransactinalを追加で付与し、AsyncExecutionRequestRepositoryクラスの addAsyncExecutionRequestメソッドでメッセージを登録することで、SQSへ実行したいジョブID、ジョブパラメータを指定したメッセージを送信するように実装する。

なお、実際には、Serviceクラスのメソッドが終了しトランザクション境界から出る際にDBトランザクションとの整合性を担保しつつメッセージがSQSへ送信される。

@Service

@RequiredArgsConstructor

public class SampleAsyncExecutorService{

// コンストラクタインジェクションによるDI

private final AsyncExecutionRequestRepository asyncExecutionRequestRepository;

private static final QUEUE_NAME = “QUERE_NAME”;

@Transactinal

@SqsTransactinal

public void asyncExecutor() {

Map\<String, String\> param = new HashMap\<\>();

param.put("key1","param1");

param.put("key2","param2");

// 非同期処理実行依頼メッセージを作成(ジョブID、ジョブパラメータを指定)

JobRequest jobRequest = JobRequet.builder.

.jobId(**<u>“JB_A0101_01_002”</u>**)

.jobParameters(param)

.build();

// ジョブリクエストを非同期実行依頼のキューに追加

asyncExecutionRequestRepository.addAsyncExecutionRequest(QUEUE_NAME, jobRequest);

}

}

### 非同期処理ジョブの定義

ディレードの後方処理のバッチAPでは、本機能により、キュー（SQS）よりメッセージを受信すると、非同期実行依頼メッセージ内に記載されたジョブIDと一致するジョブを実行する。

「FW_J_BATCH_01_バッチAP実行制御」の仕組みにより、純バッチとまったく同じ実装方法で、Spring BatchのジョブをJobConfigに定義する。この時、非同期処理実行依頼メッセージのジョブIDと同じ値でSprinBatchのジョブ名（JobName）を定義する必要がある。

このため、利用例の詳細は、「ソフトウェアフレームワーク機能設計書_FW_J_BATCH_01_バッチAP実行制御」のソフトウェアフレームワーク設計書参照のこと。ここでは、ジョブのBean定義（JobConfig）の例を示す。

- JBA010101002JobConfig .java

@Configuration

@RequiredArgsConstructor

public class JBA010101002JobConfig{

// コンストラクタインジェクションによるDI

private final JobRepository createJobRepository; // (1)

private final PlatformTransactionManager transactionManager;

// JobのBean定義

@Bean

public Job jba010101002(JobExecutionListener listener) {

// 非同期処理実行依頼側で指定されるジョブIDと同じ

// ジョブID（Spring BatchではJobName（ジョブ名）で扱われる）を指定

return new JobBuilder(**<u>"</u>****<u>JB_A0101_01_002"</u>**, createJobRepository)

.listener(listener) // (2)

.start(sampleStep())

.build();

}

// StepのBean定義

@Bean

public jba010101002Step01(…){

return new StepBuilder("JB_A0101_01_002Step01"), createJobRepository)

.tasklet(jba010101002(…),transactionManager)

.build();

}

// TaskletのBean定義

@Bean

public jba010101002Tasklet(…){

return new JBA010101002Tasklet(…);

}

}

## その他

### システム基盤とのインタフェース

本機能は、SQSの標準キューの利用が必要である。システム基盤開発者と連携し、キュー、DLQの構築が必要となる。

また、アプリケーションのデプロイ、サーバのスケールインの運用時にキューメッセージの受信状態を切り替える機能を提供する。

#### キューメッセージの受信状態切り替え

キューメッセージの受信状態は、非同期処理停止マスタテーブルのレコードの有無により切り替えを行う。レコードがない状態を通常状態（キューメッセージを受信する状態）とし、アプリケーション名を含むレコードを登録すると停止状態に切替を行い、レコードを削除すると受信処理を再開する。

非同期処理停止マスタテーブルのレコードは定期的なチェックのため、即時反映ではないことに注意すること。

受信を停止した場合、ディレードAPが既に受信してあるキューメッセージの挙動は以下のようになる。

- ジョブが開始している場合

  - 実行済のジョブは最後まで処理を継続する。受信を停止してもジョブは停止しないので注意すること。

- ジョブが開始されていない場合

  - 最後に実行されるキューメッセージ取得処理のタイミングで、開始していないジョブのキューメッセージはNACK応答を返却する。

なお、アプリケーション名は「spring.application.name」で定義した名前になり、コンテナ名とは一致しないため注意すること。

### 利用するDBテーブル

本機能が利用するテーブルを以下の表に示す。

本機能で利用するテーブルは、あらかじめRDB上に作成しておくこと。

| テーブル名（論理） | テーブル名（物理） | 説明 |
| --- | --- | --- |
| SQSトランザクション管理テーブル | t_sqs_transaction_mngm | 相関ID、SQSのメッセージIDを保持するテーブル。RDSとメッセージの整合性の担保のために利用する。 |
| 非同期処理停止マスタテーブル | m_stop_async | 非同期処理実行制御のSQSからのメッセージ受信の可否を切り替えるテーブル。 |
| 重複実行制御用ロックテーブル | t_job_duplicate_control | バッチAP実行制御の重複実行を防止するためのテーブル。 |
| ジョブインスタンステーブル | batch_job_instance | Spring Batchのメタデータテーブル（batch_job_instance）の永続化用。 |
| ジョブ実行テーブル | batch_job_execution | Spring Batchのメタデータテーブル（batch_job_execution）の永続化用。 |
| ジョブ実行パラメータテーブル | batch_job_execution_params | Spring Batchのメタデータテーブル（batch_job_execution_params）の永続化用。 |
| ジョブ実行コンテキストテーブル | batch_job_execution_context | Spring Batchのメタデータテーブル（batch_job_execution_context）の永続化用。 |
| ステップ実行テーブル | batch_step_execution | Spring Batchのメタデータテーブル（batch_step_execution）の永続化用。 |
| ステップ実行コンテキストテーブル | batch_step_execution_context | Spring Batchのメタデータテーブル（batch_step_execution_context）の永続化用。 |

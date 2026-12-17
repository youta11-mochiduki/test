# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_12：ディレード処理実行依頼）

## 機能概要

### 概要

ディレード処理方式において、オンラインAPから後続の非同期APへジョブ実行の依頼を行う機能を提供する。

![](images/FW_J_COMMON_15/image1.png)

*Mermaid版（元画像を手作業で再現した参考図）:*

```mermaid
flowchart LR
    subgraph ONLINE ["オンラインAP"]
        APP1["業務アプリケーション"]
    end
    subgraph FW ["ソフトウェアフレームワーク"]
        CORE["本機能"]
    end
    Q[("キュー")]
    subgraph BATCH ["バッチAP"]
        APP2["業務アプリケーション"]
    end
    APP1 -->|"メッセージ送信<br/>機能の呼び出し"| CORE
    CORE -->|"メッセージ送信"| Q
    Q -->|"ポーリング"| APP2
    style ONLINE fill:#A4C2F4,stroke:#6D9EEB
    style FW fill:#B6D7A8,stroke:#6AA84F
    style BATCH fill:#A4C2F4,stroke:#6D9EEB
```

本機能は、キュー（SQS）にメッセージを登録することにより、非同期APへのジョブ実行依頼を実施するものである。\
登録されたメッセージは、「FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）」機能により逐次受信され、ジョブが実行される仕組みとなっている。\
なお、本機能はSQSの標準キューにのみ対応しており、FIFOキューには対応しない。

また、キューへのメッセージ送信処理は、DBトランザクションに参加できないため、前方のオンラインAPでの処理でSQSへのメッセージの送信後にDBのコミットが失敗した場合など、キューのメッセージ受信状態とDBのコミット状態の整合性が取れなくなる可能性があり、データ整合性がとれない状態でジョブを実行してしまうとシステムの誤動作となる。

本機能では、ジョブ実行前にキューとDBの整合性が保たれていることを確認するため、「FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）」機能と連携し、業務APにより更新されるRDBのテーブルデータとキュー（SQS）のメッセージ送信のデータ整合性を担保する機能も提供する。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 非同期処理実行依頼メッセージ追加 | <br>AsyncExecutionRequestRepository. addAsyncExecutionRequest (String queueName, JobRequest jobRequest)メソッド | SQSへのメッセージを送信依頼する機能。<br>実際に送信されるのはSQSトランザクションアノテーションが付与されたメソッドの呼び出しを抜けるときである。 |
| 非同期処理実行依頼メッセージ追加（オプションあり） | <br>AsyncExecutionRequestRepository. addAsyncExecutionRequest (String queueName, JobRequest jobRequest, Options options)メソッド | 配信遅延やメッセージ属性のオプションを指定して、SQSにメッセージを送信依頼する機能。 |
| 非同期処理実行依頼メッセージ取得<br>【テスト用】 | <br>AsyncExecutionRequestRepository. receiveJobRequests (String queueName)メソッド | キューに登録されている全てのメッセージを非同期実行依頼メッセージの形式で取得し、キューから削除する。<br>本メソッドは、非同期実行依頼メッセージが正しく送信されたかをキューからジョブリクエストを取得して確認するといった業務APのテストコード実装を目的している。業務処理では利用しないこと。 |
| メッセージ（生データ）取得<br>【テスト用】 | <br>AsyncExecutionRequestRepository. receiveMessages (String queueName)メソッド | キューに登録されている全てのメッセージを取得し、キューから削除する。<br>本メソッドは、メッセージが正しく送信されたかをキューからメッセージを取得してSQSのメッセージの制御情報含めて確認するといった主にソフトウェアフレームワーク機能のテストコード実装を目的している。業務処理では利用しないこと。 |
| SQSトランザクションアノテーション | <br>SqsTransactionalアノテーション | SQSへのメッセージ送信の結果を得られるメッセージIDの登録をトランザクション管理テーブルに自動で登録する。「FW_J_BACKEND_08 トランザクション管理」機能も利用し、業務APのテーブル更新処理と同一のDBトランザクションとして処理することでメッセージ送信とDB更新のデータ整合性を担保する機能。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| software.amazon.awssdk: sqs | AWSサービスを操作するためのAWS公式Javaライブラリ<br>SQSへのメッセージ送信に使用する |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

```mermaid
flowchart LR
    classDef lib fill:#D9D9D9,stroke:#666666
    classDef fw fill:#FFC000,stroke:#666666
    classDef biz fill:#A9D18E,stroke:#666666

    subgraph main[" "]
        direction LR
        subgraph gyomu["業務コンポーネント"]
            SERVICE["(Service)"]:::biz
        end

        subgraph fw["ソフトウェアフレームワーク"]
            ASYNCREPO["AsyncExecutionRequestRepository"]:::fw
            ASYNCSTORE["AsyncExecutionRequestStore"]:::fw
            SQSTX["SqsTransactional"]:::fw
            ASPECT["SqsTransactionalAspect"]:::fw
            SQSOP["SqsClientOperator"]:::fw
            TXREPO["SqsTransactionManagementRepository"]:::fw
        end
        subgraph springframework["software.amazon.awssdk.services.sqs"]
            SQSCLIENT["SqsClient"]:::lib
        end
        SQS[("Amazon SQS")]
        ELASTIC[("ElasticMQ<br/>※ローカル実行時のみ")]
        TXTBL[("SQSトランザクション管理テーブル")]

        SERVICE --> ASYNCREPO
        SERVICE --> SQSTX
        ASYNCREPO --> ASYNCSTORE
        ASPECT --> SQSTX
        ASPECT --> ASYNCSTORE
        ASPECT --> SQSOP
        ASPECT --> TXREPO
        SQSOP --> SQSCLIENT
        SQSCLIENT --> SQS
        SQSCLIENT --> ELASTIC
        TXREPO --> TXTBL
    end

    subgraph legend["凡例"]
        direction TB
        L1["ソフトウェアフレームワーク（ライブラリ利用）"]:::lib
        L2["ソフトウェアフレームワーク（実装）"]:::fw
        L3["業務コンポーネント（実装）"]:::biz
        L1 ~~~ L2 ~~~ L3
    end

    main ~~~ legend

    classDef invisible fill:transparent,stroke:transparent,color:transparent;
    class main invisible
```

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| - | Amazon SQS | Amazonが提供するキューサービス |
| - | ElasticMQ | 製造・単体テスト時に利用するSQSのローカル実行のFake |
| - | SQSトランザクション管理テーブル | 整合性チェックに利用するテーブル |
| 業務PJ | Service | 業務PJで実装するサービスクラス |
| jp.or.kyoukaikenpo.kenpoapp.fw.<br>common.aspect | SqsTransactionalAspect | 非同期処理依頼を実行するAOP |
| jp.or.kyoukaikenpo.kenpoapp.fw.<br>common.async.annotation | SqsTransactional | SQSトランザクションのアノテーション<br>業務PJのSQS呼び出しを行うServiceメソッドに付与する |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.<br>async.store | AsyncExecutionRequestStore | 非同期ジョブリクエストを保持するストアクラス |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.<br>async.repository | AsyncExecutionRequestRepository | 非同期ジョブリクエストをストアに登録するクラス |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.<br>async.repository | SqsTransactionManagementRepository | SQSトランザクション管理テーブルにメッセージを登録するインタフェース |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.<br>async.messaging | SqsClientOperator | SqsClientを操作するラッパークラス |
| software.amazon.awssdk.<br>services.sqs | SqsClient | AWS SDKが提供するSQSクライアント |

### 実現方式

ディレード処理方式では、AWSのキューサービスであるSQSを介して、非同期APの実行依頼を行う。

本機能では、SQSへのメッセージ送信と、後述するDB更新処理のデータ整合性担保のためのSQSトランザクション管理テーブルへの相関IDとSQSメッセージIDの登録機能を提供する。

非同期処理を実施するバッチAPがSQSのメッセージを定期的にポーリングし、メッセージを受信すると後続のジョブを実行する。この部分の機能は、「FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）」機能のソフトウェアフレームワーク設計書を参照のこと。

#### 非同期処理実行依頼メッセージ

非同期処理実行依頼を行う際のジョブ実行要求メッセージの形式を以下に示す。

| 項目名 | 説明 | 設定例 |
| --- | --- | --- |
| jobId | 実行対象のジョブIDを指定する。 | “jobId”: “JB_A0101_01_001” |
| parameters | ジョブの実行時に利用するパラメータを指定する。パラメータはJSON形式で、複数の項目を指定することが可能である。 | “parameters”: {<br>“paramA”: “valueA”,<br>“paramB”: “valueB”<br>} |

※ジョブIDの命名については、「名称付与基準」を参照のこと。

メッセージの例

```
{
    "jobId": "JB_A0101_01_001", // ジョブIDを指定
    "parameters": { // ジョブパラメータを指定(複数指定可)
        "paramA": "valueA",
        "paramB": "valueB"
    }
}
```

#### メッセージ送信処理

SQS（キュー）への非同期処理実行依頼メッセージ送信処理には、AWS SDK（software.amazon.awssdk:sqs）が提供するSqsClient#sendMessageメソッドを使用する。

本来であれば、「FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）」の実装方式と同じ、Spring JMSおよびSQSのJMS実装に対応したAmazon SQS Java Messaging Libraryを利用するのが通常である。\
DBトランザクションとのデータ整合性担保の実現にあたり、本機能ではSQSへメッセージ送信後採番されるSQSのメッセージIDを取得する必要があるが、Spring JMSのJmsTemplateクラスのメッセージ送信API（[convertAndSendメソッド](https://docs.spring.io/spring-framework/docs/current/javadoc-api/org/springframework/jms/core/JmsTemplate.html#convertAndSend(java.lang.String,java.lang.Object))等）の戻り値にメッセージIDは含まれない(void)ため、メッセージIDを取得できない。このため、AWS SDKを直接利用することとした。

本機能では、SqsClientOperatorクラスがAWS SDKの呼び出し処理をカプセル化する。

#### DBトランザクションとのデータ整合性担保

キューを使用したディレード処理において、前方のオンラインAPでの処理で、SQSへのメッセージの送信後にDBのコミットが失敗した場合など、キューのメッセージ受信状態とDBのコミット状態の整合性が取れなくなる可能性がある。データ整合性がとれない状態でジョブを実行してしまうとシステムの誤動作となる。

ジョブ実行前にキューとDBの整合性が保たれていることを確認するため、以下の処理で整合性を保つことを実現する。処理方式設計書における、非同期処理のトランザクション境界、および処理フローは以下の通りである。\
（図は、前方のAPがオンラインAPの場合を示す）

```mermaid
sequenceDiagram
    actor SYS as システム
    participant ELB as ロードバランサー
    participant API as オンラインAPサーバ
    participant DB as データストア（RDB）
    participant Q as キュー
    participant BATCH as バッチAPサーバ
    Note over SYS,ELB: トランザクション境界
    rect rgb(255, 220, 220)
    SYS->>ELB: リクエスト
    ELB->>API: リクエスト
    API->>DB: RDBデータ登録（業務）
    DB-->>API: 応答
    Note over API,DB: 【キュー送信前または送信中のエラー】<br/>まだRDBにデータがコミットされていないので、<br/>ロールバックし処理を中断。
    API->>Q: キューへデータ登録
    Q-->>API: 応答
    API->>DB: RDBデータ登録（メッセージメタ情報）
    DB-->>API: 応答
    API->>DB: コミット（業務/メッセージメタ情報）
    DB-->>API: 応答
    Note over API,DB: 【キュー送信後のエラー】<br/>キューにはメッセージが登録されているが、<br/>RDBへのデータ登録に失敗した状態。<br/>バッチAPサーバ側で整合性チェックを行うため、<br/>トランザクションをロールバックし処理を中断。<br/>この場合のデータ不整合の解消方法は、<br/>バッチAPサーバ側の【整合性チェック】を参照。
    API-->>ELB: 応答
    end
    BATCH->>Q: メッセージ取得
    Q-->>BATCH: 応答
```

1. 業務APのDB更新処理を実施し、当該ソフトウェアフレームワーク機能が非同期処理実行依頼を受け取る。非同期処理実行依頼はいったんオンメモリのストア（スレッドローカルな領域）に格納しておく。DBコミット直前に、ストアに格納しておいた非同期処理実行依頼メッセージに相関IDを付加してSQSへ送信する。なお、相関IDは一意な文字列とするためにUUIDを利用し、メッセージ属性に「JMS_SQSCorrelationID」のキーで登録する。\
前述の通り、「FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）」機能では、Spring JMSおよびSQSのJMS実装に対応したAmazon SQS Java Messaging Libraryを利用している。Amazon SQS Java Messaging Libraryを用いたSQSのメッセージ連携では、「[JMS_SQSCorrelationID](https://javadoc.io/doc/com.amazonaws/amazon-sqs-java-messaging-lib/latest/constant-values.html#com.amazon.sqs.javamessaging.message.SQSMessage.JMS_SQS_CORRELATION_ID)」というキー名でSQSのメッセージ属性を追加しておくと、JMSのAPIではMessageの相関IDを取得するAPI（[getJMSCorrelationIDメソッド](https://jakarta.ee/specifications/platform/8/apidocs/javax/jms/message#getJMSCorrelationID--)）や、Spring JMSのAPIではヘッダー（「[jms_correlationId](https://docs.spring.io/spring-framework/docs/current/javadoc-api/constant-values.html#org.springframework.jms.support.JmsHeaders.CORRELATION_ID)」）にマッピングされ取得することができる。「FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）」機能が受信したメッセージに対して相関IDを容易に取得することができる。\
本機能は、前述の通りSpring JMSのAPIを使用せず、直接AWS SDKを使って「JMS_SQSCorrelationID」というメッセージ属性（MessageAttribute）を追加するようにしている。\
また、SQSへのメッセージの送信に成功すると、SQSからメッセージIDが返却される。

2. 業務データと同一のトランザクション内で、「SQSトランザクション管理テーブル」に相関IDと当該SQSのメッセージIDを登録する。\
メッセージ送信失敗した場合は、結果的に③でDBトランザクションがロールバックされるので、データ整合性が担保される。\
なお、メッセージを一意に特定するためのテーブルの主キーには「相関ID」を使用する。\
SQSのメッセージIDを使用せず、「相関ID」とする理由は、エラー復旧後のリカバリ運用を考えた設計とするためである。\
後続のディレード処理のジョブが失敗した場合に、SQSの可視性タイムアウトを迎えると再度メッセージを受信することで一定回数のジョブの自動再試行が行われるが、それでも失敗した場合には、DLQへ移動する。エラーの原因解消後、DLQに移動したメッセージを再度、元のキューに戻す（リドライブ）することで、ジョブを再実行し復旧する運用を想定しているが、この場合、SQSのメッセージIDは新しい値が採番されるため、メッセージを一意に特定するための主キーとして利用できず整合性チェックが行えなくなるためである。なおリドライブでも失敗する場合はDLQに溜まったメッセージについて手動にて対応し、キューのクリーニングを行う。\
なお、SQSのメッセージIDは、クラウドサービスの障害等のエラー解析情報として必要なため、相関IDとともに永続化する。

3. 「FW_J_BACKEND_08 トランザクション管理」機能を使用し、「SQSトランザクション管理テーブル」への登録処理と、業務APのDB更新処理を同一DBトランザクションとしてコミットする。\
なお、オンラインAPの場合は@Transactionalアノテーションを付与したServiceクラスがトランザクション境界となる。

なお、上記1、2の処理は、@SqsTransactionalアノテーションが付与されているメソッドの呼び出しを抜ける際、SqsTransactionalAspectクラスによるAOP処理として実行される。このため、DBトランザクションの境界より内側で、SqsTransactionalAspectクラスのAOP処理が動作するようにする必要がある。オンラインAPの場合は、Serviceに@Transactionalと@SqsTransactionalアノテーションの両方を付与することになるため実行順序を明確化する必要がある。そこで@SqsTransactionalの優先順位が必ず低くなるように@Orderedの値を設定している。

```mermaid
flowchart LR
    API["オンラインAP"]
    SQS["SQS"]
    BATCH["バッチAP"]
    TXTBL[("SQSトランザクション管理テーブル")]
    BIZTBL[("業務の各テーブル")]
    API -->|"① 非同期実行依頼<br/>メッセージ送信"| SQS
    SQS -->|"メッセージ受信"| BATCH
    API -->|"② 送信メッセージの相関ID登録"| TXTBL
    BATCH -->|"④受信した相関IDの存在を確認<br/>（存在すれば、業務のテーブルもコミットされているのでデータ整合性が取れている）"| TXTBL
    TXTBL ---|"③ 同一トランザクションでコミット<br/>※「トランザクション管理」機能により実施"| BIZTBL
```

一方、非同期処理を実行するバッチAPは、SQSから受信したメッセージの相関IDがSQSトランザクション管理テーブルに格納されていることを確認することにより、前方APの処理でのDBトランザクションが正常に終了したと判断する。格納されていない場合、オンラインAP側で異常が発生し、トランザクションがロールバックされたと判断しジョブは実行せずメッセージを削除することで、結果的にデータ整合性が担保できる。バッチAP側のデータ整合性チェックの処理詳細は、「FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）」機能のソフトウェアフレームワーク設計書を参照のこと。

#### 重複実行制御

SQSの標準キューは、at-least-onceのサービスであり、メッセージの最低1回の配信が保証されるが、重複配信される可能性がある。\
その為、メッセージ受信側のバッチAPのアプリケーションレイヤーで、重複配信時の実行を制御するための機能を実装する必要がある。\
重複実行制御の機能については、「FW_J_BACKEND_28 重複実行制御」にて提供する。

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### AsyncExecutionRequestRepositoryクラス

非同期実行依頼を行うクラスである。

本クラスで提供するメソッドの一覧を以下に示す。また、メソッドの詳細について本項以降で示す。\
なお、「非同期処理実行依頼メッセージ送信」とあるが、実際には当該クラスのメソッドを呼び出した時点では、SQSへメッセージは送信されない。\
オンメモリの「ストア」（スレッドローカルな領域）に「非同期実行依頼を追加」するだけであり、実際にそのメッセージがSQSへ送信されるタイミングは、当該ソフトウェアフレームワーク機能が、@SqsTransactionalアノテーションを付与したメソッド呼び出しを抜けるときである。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| addAsyncExecutionRequest | 非同期実行依頼メッセージ追加 | I | キュー名 | queueName | String |
| addAsyncExecutionRequest | 非同期実行依頼メッセージ追加 | I | ジョブリクエスト | jobRequest | JobRequest |
| addAsyncExecutionRequest | 非同期実行依頼メッセージ追加 | O | - | - | - |
| addAsyncExecutionRequest | オプションを指定した非同期実行依頼メッセージ追加 | I | キュー名 | queueName | String |
| addAsyncExecutionRequest | オプションを指定した非同期実行依頼メッセージ追加 | I | ジョブリクエスト | jobRequest | JobRequest |
| addAsyncExecutionRequest | オプションを指定した非同期実行依頼メッセージ追加 | I | オプション(配信遅延、メッセージ属性) | options | Options |
| addAsyncExecutionRequest | オプションを指定した非同期実行依頼メッセージ追加 | O | - | - | - |
| receiveJobRequests | 非同期実行依頼メッセージ取得<br>【テスト用】 | I | キュー名 | queueName | String |
| receiveJobRequests | 非同期実行依頼メッセージ取得<br>【テスト用】 | O | ジョブリクエストのリスト | - | List&lt;JobRequest&gt; |
| receiveMessages | メッセージ（生データ）取得<br>【テスト用】 | I | キュー名 | queueName | String |
| receiveMessages | メッセージ（生データ）取得<br>【テスト用】 | O | メッセージ（生データ）のリスト | - | List&lt;software.amazon.awssdk.services.sqs.model.Message&gt; |

##### AsyncExecutionRequestRepository. addAsyncExecutionRequest (String queueName, JobRequest jobRequest)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| キュー名 | queueName | String | \- |
| ジョブリクエスト | jobRequest | JobRequest | \- |

###### 出力情報

なし

###### 処理ロジック

1. 非同期ジョブリクエストをストアに登録\
    オプションを空として、オプションを指定した非同期実行依頼の追加メソッド（[AsyncExecutionRequestRepository. addAsyncExecutionRequest (String queueName, JobRequest jobRequest, Options options)メソッド](#asyncexecutionrequestrepository-addasyncexecutionrequest-string-queuename-jobrequest-jobrequest-options-optionsメソッド)）を呼び出す。

###### 例外

なし

##### AsyncExecutionRequestRepository. addAsyncExecutionRequest (String queueName, JobRequest jobRequest, Options options)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| キュー名 | queueName | String | \- |
| ジョブリクエスト | jobRequest | JobRequest | \- |
| オプション(配信遅延、メッセージ属性) | options | Options | \- |

###### 出力情報

なし

###### 処理ロジック

1. 非同期ジョブリクエストの作成\
    引数のジョブリクエストとオプションをまとめた非同期ジョブリクエストを作成する。

2. ストアへの登録\
    作成した非同期ジョブリクエストをストアに登録する。

    登録された非同期ジョブリクエストは、非同期処理依頼を実行するAOPによって、@SqsTransactionalアノテーションが付与されたメソッドの呼び出しを抜ける際に処理される。

###### 例外

なし

##### AsyncExecutionRequestRepository. receiveJobRequests (String queueName)メソッド

キューに登録されている全てのメッセージを非同期実行依頼メッセージの形式（JobRequest）で取得し、キューから削除する。

ディレード処理方式でのキューからのメッセージ受信は、「FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）」により自動で実施されてジョブが起動し、ジョブが正常終了するとメッセージが削除される仕組みである。このため、業務開発者が、業務の処理を実装する際に、このメソッドを使用してはいけない。

**本メソッドは、非同期実行依頼メッセージが正しく送信されたかをキューからメッセージを取得して確認するといった業務APのテストコード実装を目的している。業務処理では利用しないこと。**

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| キュー名 | queueName | String | \- |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ジョブリクエストリスト | \- | List\<JobRequest\> | \- |

###### 処理ロジック

1. メッセージの取得\
    AsyncExecutionRequestRepository. receiveMessages (String queueName)メソッドを呼び出す

2. ジョブリクエストへの変換\
    取得したメッセージのボディをJSON文字列からジョブリクエストへ変換する。

3. ジョブリクエストへの返却\
    変換したジョブリクエストのリストを返却する。

###### 例外

- SystemException

  - JSON文字列の変換に失敗したときに発生する。

##### AsyncExecutionRequestRepository. receiveMessages (String queueName)メソッド

キューに登録されている全てのメッセージを取得し、キューから削除する。

ディレード処理方式でのキューからのメッセージ受信は、「FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）」により自動で実施されてジョブが起動し、ジョブが正常終了するとメッセージが削除される仕組みである。このため、業務開発者が、業務の処理を実装する際に、このメソッドを使用してはいけない。

**本メソッドは、メッセージが正しく送信されたかをキューからメッセージを取得して、SQSのメッセージを制御情報含めて確認するといった、主にソフトウェアフレームワークテストコード実装を目的している。業務処理では利用しないこと。**

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| キュー名 | queueName | String | \- |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| メッセージリスト | - | List&lt;software.amazon.awssdk.<br>services.sqs.model.Message&gt; | - |

###### 処理ロジック

1. キューのURLを生成\
    キュー名を利用してURLを生成する。

2. メッセージの取得\
    AWS SDK ClientのSQSClientのreceiveMessageを用いてメッセージを取得する。

    一度では全件は取得できない可能性があるため、取得完了するまでループする。

3. メッセージの削除\
    取得したメッセージのSQSメッセージID、取得時のハンドルを用いて、メッセージの削除を行う。

4. メッセージの返却\
    メッセージを返却する。

###### 例外

なし

#### SQSトランザクションアノテーション

#### SqsTransactionalアノテーション

SQSのキューメッセージ送信を行うサービスクラスのメソッドに付与するアノテーション。オンラインAPの場合、トランザクション境界とするServiceクラスに、Springが提供する@Transactionalが付与するが、Serviceクラスのメソッドに@SqsTransactionalアノテーションを付与することにより、SQSへの送信とSQSトランザクション管理テーブルへのデータ登録が行われるとともに、業務APで更新したDBのテーブルと同一のDBトランザクションで処理される。

### プロパティ／環境変数

本機能で使用するプロパティについては、SpringBootのプロパティ(application.yml等)に設定する。設定項目を以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| kenpoapp.async | - | - | - | SqsClientに課する設定 |
| kenpoapp.async.visibility-timeout | - | 数値（秒） | 30 | FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）機能にて利用する設定。<br>NACK応答時の可視性タイムアウト時間（秒）<br>※本機能では使用されないが、実装の都合上、AWS SDKのSqsClientに設定する必要があるため、非同期処理実行依頼と非同期処理実行制御の両機能で共通の設定となるため記載している。 |
| kenpoapp.async.connection-timeout | - | SqsClientの接続タイムアウト値（ミリ秒） | 5000 | SQSに接続するまでの待機上限時間（ミリ秒） |
| kenpoapp.async.sqslocal | - | - | - | FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）機能にて利用するElasticMQへ接続するためのSQSクライアントの設定。<br>SQSをローカル起動する機能であるため、クラウド環境では有効化しないこと。 |
| kenpoapp.async.sqslocal.enabled | - | true | - | ElasticMQの有効化設定。<br>trueの場合、ElasticMQのSQSクライアントを起動する。 |
| kenpoapp.async.sqslocal.port | - | ポート | 9324 | ElasticMQの接続ポート。 |
| kenpoapp.async.sqslocal.region | - | リージョン | ap-northeast-1 | ElasticMQのリージョン。 |

## 利用例

### pom.xml

本機能を利用するためには、以下の依存関係の設定が必要である。

```xml
<dependency>
    <groupId>jp.or.kyoukaikenpo.kenpoapp</groupId>
    <artifactId>kenpoapp-common</artifactId>
</dependency>
```

### 非同期処理実行依頼メッセージの送信

非同期処理を実行するには、非同期処理実行依頼メッセージに記載したジョブIDと一致するジョブを作成しておく必要がある。\
ジョブの作成方法については、「FW_J_BACKEND_02 ディレード処理AP実行制御（SQS）」を参照すること。

以下に、オンライン処理の実装例を示す。

オンライン処理の場合、Serviceクラスがトランザクション境界とする実装方針であるため、@SqsTransactionalを付与する。

オンライン処理の場合、業務AP側で、非同期実行依頼のみでDB更新処理がない場合であったとしても、トランザクション管理機能を利用するため、@Transactionalアノテーションも付与されている必要がある。更新処理を伴うため、readOnly属性はtrueにしてはいけない。

なお、@Transactionalアノテーションはクラスアノテーションとして利用できるが、@SqsTransactionalアノテーションはメソッドアノテーションであり、非同期処理実行依頼を伴う処理のメソッドに付与する。

```java
@Service
@RequiredArgsConstructor
@Transactional // 必ずTransactionalアノテーションを付与
public class SampleAsyncExecutorService{
    // コンストラクタインジェクションによるDI
    private final AsyncExecutionRequestRepository asyncExecutionRequestRepository;
    // JSON文字列からの再変換用にObjectMapperをDI
    private final ObjectMapper objectMapper;
    private static final String QUEUE_NAME = "QUEUE_NAME";
    // オンライン処理の場合、Serviceの該当メソッドに@SqsTransactionalアノテーションを付与
    @SqsTransactional
    public void asyncExecutor() {
        // サンプルのため省略するが実装時には適切にエラー処理を行うこと
        … // DBアクセス処理（Repository）があれば呼び出し
        Map<String, String> param = new HashMap<>();
        param.put("key1","param1");
        param.put("key2","param2");
        // 非同期処理実行依頼メッセージを作成(ジョブID、ジョブパラメータを指定)
        JobRequest jobRequest = JobRequest.builder()
            .jobId("JB_A0101_01_002")
            .jobParameters(param)
            .build();
        // ジョブリクエストを非同期実行依頼のキューに追加
        asyncExecutionRequestRepository.addAsyncExecutionRequest(QUEUE_NAME, jobRequest);
    }
}
```

なお、テストコードにてキュー内のメッセージを確認する場合は以下のように記述する。

```java
// テストコード内にてキューの内容を確認する場合
@Autowired
private AsyncExecutionRequestRepository asyncExecutionRequestRepository;
private static final String QUEUE_NAME = "QUEUE_NAME";
@Test
void testXxx(…) {
    …
    // ※いずれもキューからメッセージを削除するため、どちらか一方を使用すること
    // メッセージの生データを確認する場合
    List<Message> messages = asyncExecutionRequestRepository.receiveMessages(QUEUE_NAME);
    // 非同期実行依頼メッセージ（JobRequest）として確認する場合
    List<JobRequest> jobRequests = asyncExecutionRequestRepository.receiveJobRequests(QUEUE_NAME);
    // omitted 変換結果をもって確認作業を実施すること
}
```

## その他

### システム基盤とのインタフェース

アプリケーションの特性に応じて、SQSの「配信遅延」、「可視性タイムアウト」、「最大受信回数」、「DLQの利用」を適切に設定すること。

### 利用するDBテーブル

本機能が利用するテーブルを以下の表に示す。

本機能で利用するテーブルは、あらかじめRDB上に作成しておくこと。

| テーブル名（論理） | テーブル名（物理） | 説明 |
| --- | --- | --- |
| SQSトランザクション管理テーブル | t_sqs_transaction_mngm | 相関ID、SQSのメッセージIDを保持するテーブル。RDSとメッセージの整合性の担保のために利用する。 |

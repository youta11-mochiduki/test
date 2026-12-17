# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_06：ロギング）

## 機能概要

### 概要

APで発生した障害の検知、原因究明及び解析に使用する詳細情報、内部監査向けの証跡等を目的として、ログを出力するためのAPIを提供する。

また、動作環境によってログレベルやログ出力先を設定切替可能とする。

また、Spring Boot組み込みのTomcatのアクセスログの出力も可能にする。

#### APログ

本システムのアプリケーションが取り扱うログの種類について以下に示す。

| ログの種類 | 説明 |
| --- | --- |
| 業務ログ | 業務実行のトレース等、監視ログに記録されていない詳細なログを記録し、システムエラーの詳細な解析や業務処理時間・業務量の調査に利用するログ。開発時にログレベルを切り替えることで動作確認用のデバッグログ出力も可能である。 |
| 監視ログ | システムエラーの内容を記録し、システム基盤（運用管理ノードのログ監視機能）で検知するために出力するログ。 |

本システムで出力可能なログのレベルは次の５つに区分される。

| レベル | 概要 |
| --- | --- |
| トレース（TRACE） | 性能テストなど処理時間を計測する場合出力されるメッセージ |
| デバッグ（DEBUG） | デバッグモード時にのみ出力されるメッセージ |
| 情報（INFO） | 注目すべき処理の開始/終了時に出力するメッセージ |
| 警告（WARN） | 復旧が可能なエラー時に出力するメッセージ |
| エラー（ERROR） | 復旧が不可能なエラー時に出力するメッセージ |

各ログは、以下のログレベルで出力可能であり、本ソフトウェアフレームワークはログの種類ごとに、必要なログレベルで出力するAPIを提供する。

| ログの種類 | 出力可能なログレベル           |
| --- | --- |
| 業務ログ   | トレース、デバッグ、情報、警告 |
| 監視ログ   | エラー                         |

ログの出力に関して、ソフトウェアフレームワーク、業務アプリケーションでの責任分担は以下の通りである。ソフトウェアフレームワークは、「FW_J_COMMON_02　AOP」、「FW_J_BATCH_02　集約例外ハンドリング（バッチ）」、「FW_J_ONLINE_05　集約例外ハンドリング（オンライン）」、「FW_J_COMMON_11　HTTPクライアント」等と連携して、システム共通のログを自動で出力する。

| ログの種類 | ログレベル | 出力タイミング | 出力責務 | 運用時出力 |
| --- | --- | --- | --- | --- |
| 業務ログ | INFO | オンライン処理・ジョブの処理開始、終了 | ソフトウェアフレームワーク | ○ |
| 業務ログ | INFO | 外部のREST API呼び出しの開始、終了 | ソフトウェアフレームワーク | ○ |
| 業務ログ | INFO | 業務個別の処理の任意のタイミング | 業務AP | ○ |
| 業務ログ | WARN | 業務エラー発生時 | 業務AP（※） | ○ |
| 業務ログ | WARN | 警告エラー発生時 | ソフトウェアフレームワーク | ○ |
| 業務ログ | DEBUG | デバッグを目的とした任意のタイミング | 業務AP | - |
| 業務ログ | TRACE | 性能テストを目的とし、DBアクセスなどの処理開始、終了 | ソフトウェアフレームワーク | - |
| 監視ログ | ERROR | システムエラー発生時 | ソフトウェアフレームワーク | ○ |

（※）業務APは直接ログ出力を指示しないが、業務例外をスローすることで、ソフトウェアフレームワークの集約例外ハンドリング機能によりログ出力される。この時に例外に引き渡す、業務によるエラーメッセージの設計が必要となる。

#### Tomcatアクセスログ

APから出力するログとは別に、Tomcatのアクセスログを出力する為の機能を合わせて提供する。

Tomcatのアクセスログ出力についてはSpring Bootの組み込みWebサーバの標準機能で出力することも可能であるがファイル出力を行うことを想定した機能である。

本機能はコンテナ上でのAP動作を考慮し標準出力へのログ出力を可能とするため、logback-accessを利用し実現する。

#### 業務APのアクセスログ（監査ログ）

本システムでは、ソフトウェアフレームワーク側で機能提供しない。

業務AP側で、DBにアクセスログ（監査ログ）用のテーブルを設計し、要件に従い機能実装する。

### API一覧

APログに関して、本機能が提供するAPIの一覧を以下に示す。

なお、Tomcatアクセスログの機能は設定のみで対応できるため、APIはない。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| ロガー取得（業務ログ） | <br>LoggerFactory.getApplicationLogger(Logger delegateLogger)メソッド | 業務ログ用のロガーを取得する |
| ロガー取得（監視ログ） | <br>LoggerFactory.getMonitoringLogger(Logger delegateLogger)メソッド | 監視ログ用のロガーを取得する |
| 業務ログ（トレース） | ApplicationLogger.trace(String messageId, Object... args)メソッド | トレースログの出力 |
| 業務ログ（デバッグ） | <br>ApplicationLogger.debug(String format, Object... args)メソッド | デバッグログの出力 |
| 業務ログ（情報） | <br>ApplicationLogger.info(String messageId, Object... args)メソッド | 情報ログの出力 |
| 業務ログ（警告） | <br>ApplicationLogger.warn(String messageId, Throwable t, Object... args)メソッド | 警告ログの出力 |
| 業務ログ（警告・フォーマット指定あり） | <br>ApplicationLogger.warn(String messageId, String format, Throwable t, Object... args)メソッド | 警告ログの出力（フォーマット指定あり） |
| デバッグ有効判定 | <br>ApplicationLogger.isDebugEnabled()メソッド | デバッグレベルが有効か返却する。<br>可変長引数の配列生成コストを厳密に避けたい場合等に本メソッドを用いて、デバッグレベルが有効かをチェックすること。 |
| 監視ログ（エラー） | <br>MonitoringLogger.error(String messageId, Throwable t, Object... args)メソッド | 監視用のエラーログの出力 |
| 監視ログ（エラー・フォーマット指定あり） | <br>MonitoringLogger.error(String messageId, String format, Throwable t, Object... args)メソッド | 監視用のエラーログの出力（フォーマット指定あり） |

※フォーマット指定ありのログについて

フォーマット指定は共通のメッセージを使用したい場合等に利用する。

1.  メッセージIDと、バインド変数をもとにメッセージ解決を行い、メッセージを生成する。\
    ②その後、引数で渡されたフォーマットで再度整形する。その際、①で生成したメッセージは1番目のバインド引数（{0}）として扱われる。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot:spring-boot-starter-logging | LogbackやLog4jなどログフレームワークのインターフェースを提供するライブラリ。 |
| ch.qos.logback:logback | 実際にログを出力する処理を担うライブラリ。<br>logback-spring.xml等によりログの出力先やフォーマットを柔軟に変更が可能。 |
| ch.qos.logback.access:logback-access-common | サーブレットコンテナのHTTPアクセスログを取得するための、共通的なライブラリ。<br>アクセスログの出力に利用する。 |
| ch.qos.logback.access:logback-access-tomcat | Tomcatサーブレットコンテナ用のHTTPアクセスログを取得するためのライブラリ。<br>アクセスログの出力に利用する。 |
| net.logstash.logback:logstash-logback-encoder | LogbackのログをJSON形式で出力するためのエンコーダ・アペンダを提供するライブラリ。<br>アクセスログの出力に利用する。 |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

APログのインターフェースは、ApplicationLogger=業務ログ、MonitoringLogger=監視ログを抽象化したものである。抽象化することで、内部実装として、業務ログ、監視ログについて、ファイル等出力先またはシステム基盤のログ管理機能の転送先や、転送する際に必要に応じて振分に利用するキーワードを挿入するといったことも将来的に容易となるコンポーネント構造としている。

APログの出力機能ではログの出力の実装にSlf4jとLogbackを使用しているが、Slf4jのAPIを直接使用せず、本機能の利用者がメッセージIDを指定してログ出力できるように、独自のLoggerインターフェースでラップしている。

- APログ機能のコンポーネント図

![](images/FW_J_COMMON_06/image1.png)

*Mermaid版（元画像を手作業で再現した参考図）:*

```mermaid
flowchart LR
    classDef fw fill:#4472C4,stroke:#2F528F,color:#FFFFFF
    classDef plain fill:#FFFFFF,stroke:#333333,color:#000000

    subgraph BIZ["業務ロジック"]
        SVC("（Service）"):::fw
    end

    subgraph FWG["ソフトウェアフレームワーク機能"]
        subgraph LOG["logging"]
            AL["Application<br>Logger"]:::fw
            ML["Monitoring<br>Logger"]:::fw
            DL["DefaultLogger"]:::fw
        end
    end

    subgraph SLF["org.slf4j"]
        LG["Logger"]:::fw
    end

    LB["ch.qos.logback"]:::plain

    SVC -->|use| AL
    SVC -->|use| ML
    DL --> AL
    DL --> ML
    DL -->|use| LG
    LG -->|use| LB

    style LOG fill:#8FAADC,stroke:#4472C4
```

- 各LoggerとMessageSourceとの関係

![](images/FW_J_COMMON_06/image2.png)

*Mermaid版（元画像を手作業で再現した参考図）:*

```mermaid
flowchart TB
    classDef plain fill:#FFFFFF,stroke:#333333,color:#000000
    classDef file fill:#FFFFFF,stroke:#333333,stroke-dasharray:5 5,color:#000000

    DL["DefaultLogger"]:::plain

    subgraph SPR["spring framework"]
        MS["MessageSource"]:::plain
    end

    subgraph BIZP["業務プロジェクト"]
        MP["messages.properties"]:::file
    end

    subgraph FWP["ソフトウェアフレームワーク"]
        MFP["messages-fw.properties"]:::file
    end

    DL --> MS
    MS --> MP
    MS --> MFP
```

Tomcatアクセスログの出力機能はコンテナ上でのAP動作を考慮し標準出力へのログ出力を可能とするため、logback-accessを利用し実現する。

また、TomcatアクセスログとAPログの同一リクエストの紐づけができるように、X-Amzn-Trace-IdヘッダをサーブレットフィルタにMDCの格納する機能や、本番環境によいてセッションIDをそのままログに含めることは[OWASP Cheatsheet](https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html#logging-sessions-life-cycle-monitoring-creation-usage-and-destruction-of-session-ids)でもセキュリティ上好ましくないとされることからセッションIDをハッシュ化する機能を実装している。

- ![](images/FW_J_COMMON_06/image3.png)Tomcatアクセスログ機能のコンポーネント図

*Mermaid版（元画像を手作業で再現した参考図）:*

```mermaid
flowchart LR
    classDef fw fill:#4472C4,stroke:#2F528F,color:#FFFFFF
    classDef plain fill:#FFFFFF,stroke:#333333,color:#000000
    classDef ext fill:#D9D9D9,stroke:#333333,color:#000000

    subgraph BIZ["業務"]
        YML["application.yml"]:::plain
        XML["logback-access.xml"]:::plain
    end

    subgraph FWG["ソフトウェアフレームワーク機能"]
        subgraph SRV["servlet"]
            CFG["TomcatAccessLogConfig"]:::fw
            PROP["TomcatAccessLog<br>ConfigurationProperties"]:::fw
        end
        subgraph LBK["logback"]
            HSC["HashedSessionId<br>Converter"]:::fw
            MDC["LogMDCFilter"]:::fw
        end
    end

    TOM["ch.qos.logback-<br>access-tomcat"]:::plain

    subgraph COM["ch.qos.logback-<br>access-common"]
        AC["AccessConverter"]:::ext
    end

    subgraph JSV["jakarta.servlet"]
        FLT["Filter"]:::ext
    end

    SRV -->|use| BIZ
    SRV -->|use| TOM
    CFG --> PROP
    CFG --> MDC
    AC -.-> HSC
    FLT -.-> MDC

    style SRV fill:#8FAADC,stroke:#4472C4
    style LBK fill:#8FAADC,stroke:#4472C4
```

<!-- -->

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| jp.or.kkh.yysk.fw.common.logging | LoggerFactory | ロガーインスタンスを取得するためのクラス。 |
| jp.or.kkh.yysk.fw.common.logging | ApplicationLogger | 業務ログ出力用のインターフェース。 |
| jp.or.kkh.yysk.fw.common.logging | MonitoringLogger | 監視ログ出力用のインターフェース。 |
| jp.or.kkh.yysk.fw.common.logging | DefaultLogger | ログ出力インターフェースの具象クラス。 |
| org.springframework.context | MessageSource | プロパティファイルよりメッセージを取得する。 |
| org.slf4j | Logger | ログの出力形式、出力先、ログレベルを設定する。ログの出力を担う。 |
| jp.or.kkh.yysk.fw.web.servlet | TomcatAccessLogConfig | Tomcatアクセスログの設定を行うクラス |
| jp.or.kkh.yysk.fw.web.servlet | TomcatAccessLogConfigurationProperties | Tomcatアクセスログの設定を保持するクラス |
| jp.or.kkh.yysk.fw.web.logback | HashedSessionId<br>Converter | セッションIDをハッシュ化するクラス |
| jp.or.kkh.yysk.fw.web.logback | LogMDCFilter |  |

### 実現方式

なし。

「[2.2](#コンポーネント構成)[コンポーネント構成](#コンポーネント構成)」を参照のこと。

## 機能詳細

### API仕様

本機能が提供する、APログのAPIの仕様を以下に示す。

#### ロガー取得

##### LoggerFactoryクラス

APログ出力の際はソフトウェアフレームワーク提供しているロガーインターフェースを介してログ出力を行う必要がある。

開発者視点で意識する必要がある部分は以下の通り。

- LoggerFactoryクラス経由でログ出力のインスタンスを取得すること

- ログ出力インスタンスの使用方法について

LoggerFactoryクラスは以下のメソッドを提供しており、Slf4jアノテーションにより生成したロガーインスタンスを引数で渡すことにより、各ロガーを取得する。また、出力するログ区分により使用するロガーを使い分ける必要がある。ロガーの使用方法については次節以降で解説する。

LoggerFactoryクラスで提供するメソッドの一覧を以下に示す。\
また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| getApplicationLogger | 業務ログ用のロガーを取得する。 | I | SLF4Jロガー | delegateLogger | Logger |
| getApplicationLogger | 業務ログ用のロガーを取得する。 | O | 業務ログ用ロガー | applicationLogger | ApplicationLogger |
| getMonitoringLogger | 監視ログ用のロガーを取得する。 | I | SLF4Jロガー | delegateLogger | Logger |
| getMonitoringLogger | 監視ログ用のロガーを取得する。 | O | 監視ログ用ロガー | monitoringLogger | MonitoringLogger |

###### LoggerFactory.getApplicationLogger(Logger delegateLogger)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名   | 物理項目名     | データ型 | 備考                    |
| --- | --- | --- | --- |
| フォーマット | delegateLogger | Logger   | SLF4JのLoggerを指定する |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 業務ログ用ロガー | applicationLogger | ApplicationLogger | 業務ログ用ロガーを返却する |

####### 処理ロジック

######## ロガーインスタンスの生成

業務ログ用のロガーインスタンスを生成する

######## ロガーインスタンスの返却

生成した業務ログ用ロガーインスタンスを返却する

####### 例外

- IllegalArgumentException

  - delegateLoggerがnullの場合

###### LoggerFactory.getMonitoringLogger(Logger delegateLogger)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名   | 物理項目名     | データ型 | 備考                    |
| --- | --- | --- | --- |
| フォーマット | delegateLogger | Logger   | SLF4JのLoggerを指定する |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 監視ログ用ロガー | monitoringLogger | MonitoringLogger | 監視ログ用ロガーを返却する |

####### 処理ロジック

######## ロガーインスタンスの生成

監視ログ用のロガーインスタンスを生成する

######## ロガーインスタンスの返却

生成した監視ログ用のロガーインスタンスを返却する

####### 例外

- IllegalArgumentException

  - delegateLoggerがnullの場合

#### ロガー

APログを出力するロガーには、ログレベルに合わせたメソッドが提供されている。以降でAPIの仕様を示す。

##### ApplicationLoggerクラス

ApplicationLoggerクラスで提供するメソッドの一覧を以下に示す。\
また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| trace | トレースログの出力 | I | メッセージID | messageId | String |
| trace | トレースログの出力 | I | バインド変数 | args | Object... |
| trace | トレースログの出力 | O | - | - | - |
| debug | デバッグログの出力 | I | フォーマット | format | String |
| debug | デバッグログの出力 | I | バインド変数 | args | Object... |
| debug | デバッグログの出力 | O | - | - | - |
| info | 情報ログの出力 | I | メッセージID | messageId | String |
| info | 情報ログの出力 | I | バインド変数 | args | Object... |
| info | 情報ログの出力 | O | - | - | - |
| warn | 警告ログの出力 | I | メッセージID | messageId | String |
| warn | 警告ログの出力 | I | 例外オブジェクト | t | Throwable |
| warn | 警告ログの出力 | I | バインド変数 | args | Object... |
| warn | 警告ログの出力 | O | - | - | - |
| warn | 警告ログの出力（フォーマット指定あり） | I | メッセージID | messageId | String |
| warn | 警告ログの出力（フォーマット指定あり） | I | フォーマット | format | String |
| warn | 警告ログの出力（フォーマット指定あり） | I | 例外オブジェクト | t | Throwable |
| warn | 警告ログの出力（フォーマット指定あり） | I | バインド変数 | args | Object... |
| warn | 警告ログの出力（フォーマット指定あり） | O | - | - | - |
| isDebugEnabled | デバッグ有効判定 | I | - | - | - |
| isDebugEnabled | デバッグ有効判定 | O | 判定結果 | checkResult | boolean |

###### ApplicationLogger.trace(String messageId, Object... args)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| メッセージID | messageId | String | メッセージプロパティファイルで定義したIDを指定する |
| バインド変数 | args | Object... | メッセージに埋め込む値を指定する |

####### 出力情報

なし。

####### 処理ロジック

######## ログレベルのチェック

TRACEレベルのログが有効であることを確認する。

######## メッセージの取得

指定されたメッセージIDに紐づくメッセージをMessageSourceから取得する。

バインド変数が指定されている場合、メッセージにバインド変数を埋め込む。

指定されたメッセージIDに紐づくメッセージが存在しない場合、メッセージが存在しない旨が記載されたメッセージを以下のフォーマットで取得する。

- UNDEFINED-MESSAGE id:{メッセージID} arg:{バインド変数}

######## ログの出力

TRACEレベルのログを出力する。

####### 例外

なし。

###### ApplicationLogger.debug(String format, Object... args)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| フォーマット | format | String | メッセージフォーマットを指定する |
| バインド変数 | args | Object... | メッセージフォーマットに埋め込む値を指定する |

他のログレベルはメッセージ設計を強制しているが、debugメソッドは、開発用途なので、メッセージ定義が不要で、そのままメッセージのフォーマットの文字列を記載するので注意すること。

Slf4j、logbackのdebugメソッドを利用するため、ログメッセージのプレースホルダに引数を埋め込む場合は、プレースホルダの数分「{}」を入れる。他のメソッドでのメッセージ定義と違い「{0}、{1}」のような序数が入らないため注意すること。

####### 出力情報

なし。

####### 処理ロジック

######## ログの出力

DEBUGレベルのログを出力する。

フォーマットにバインド変数が埋め込まれたメッセージが出力される。

####### 例外

なし。

###### ApplicationLogger.info(String messageId, Object... args)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| メッセージID | messageId | String | メッセージプロパティファイルで定義したIDを指定する |
| バインド変数 | args | Object... | メッセージに埋め込む値を指定する |

####### 出力情報

なし。

####### 処理ロジック

######## ログレベルのチェック

INFOレベルのログが有効であることを確認する。

######## メッセージの取得

指定されたメッセージIDに紐づくメッセージをMessageSourceから取得する。

バインド変数が指定されている場合、メッセージにバインド変数を埋め込む。

指定されたメッセージIDに紐づくメッセージが存在しない場合、メッセージが存在しない旨が記載されたメッセージを以下のフォーマットで取得する。

- UNDEFINED-MESSAGE id:{メッセージID} arg:{バインド変数}

######## ログの出力

INFOレベルのログを出力する。

####### 例外

なし。

###### ApplicationLogger.warn(String messageId, Throwable t, Object... args)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| メッセージID | messageId | String | メッセージプロパティファイルで定義したIDを指定する |
| 例外オブジェクト | t | Throwable | 発生した例外オブジェクトを指定する |
| バインド変数 | args | Object... | メッセージに埋め込む値を指定する |

####### 出力情報

なし。

####### 処理ロジック

######## ログレベルのチェック

WARNレベルのログが有効であることを確認する。

######## メッセージの取得

指定されたメッセージIDに紐づくメッセージをMessageSourceから取得する。

バインド変数が指定されている場合、メッセージにバインド変数を埋め込む。

指定されたメッセージIDに紐づくメッセージが存在しない場合、メッセージが存在しない旨が記載されたメッセージを以下のフォーマットで取得する。

- UNDEFINED-MESSAGE id:{メッセージID} arg:{バインド変数}

######## ログの出力

WARNレベルのログを出力する。

####### 例外

なし。

###### ApplicationLogger.warn(String messageId, String format, Throwable t, Object... args)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| メッセージID | messageId | String | メッセージプロパティファイルで定義したIDを指定する |
| フォーマット | format | String | メッセージフォーマットを指定する |
| 例外オブジェクト | t | Throwable | 発生した例外オブジェクトを指定する |
| バインド変数 | args | Object... | メッセージに埋め込む値を指定する |

####### 出力情報

なし。

####### 処理ロジック

######## ログレベルのチェック

WARNレベルのログが有効であることを確認する。

######## メッセージの取得

指定されたメッセージIDに紐づくメッセージをMessageSourceから取得する。

バインド変数が指定されている場合、メッセージにバインド変数を埋め込む。

指定されたメッセージIDに紐づくメッセージが存在しない場合、メッセージが存在しない旨が記載されたメッセージを以下のフォーマットで取得する。

- UNDEFINED-MESSAGE id:{メッセージID} arg:{バインド変数}

メッセージが存在する場合、以下のフォーマットのメッセージを作成する。

- ERROR_CODE: {メッセージID} MESSAGE:{取得したメッセージ}

最後に、作成したメッセージをフォーマットに埋め込み、取得する。

######## ログの出力

WARNレベルのログを出力する。

####### 例外

なし。

###### ApplicationLogger.isDebugEnabled()メソッド

debug()メソッドによる性能面を考慮し、可変長引数の配列生成コストを厳密に避けたい場合等に本メソッドを用いて、デバッグレベルが有効かをチェックすること。

####### 事前条件

なし。

####### 入力情報

なし。

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 判定結果 | - | boolean | デバッグレベルが有効か確認する<br>有効の場合: true<br>無効の場合: false |

####### 処理ロジック

######## ログレベルのチェック

slf4jのLoggerクラスを用いてデバッグログが有効か確認する

######## チェック結果の返却

デバッグレベルが有効の場合はtrueを、無効の場合はfalseを返却する。

####### 例外

なし。

##### MonitoringLoggerクラス

MonitoringLoggerクラスで提供するメソッドの一覧を以下に示す。\
また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| error | 監視用のエラーログの出力 | I | メッセージID | messageId | String |
| error | 監視用のエラーログの出力 | I | 例外オブジェクト | t | Throwable |
| error | 監視用のエラーログの出力 | I | バインド変数 | args | Object... |
| error | 監視用のエラーログの出力 | O | - | - | - |
| error | 監視用のエラーログの出力（フォーマット指定あり） | I | メッセージID | messageId | String |
| error | 監視用のエラーログの出力（フォーマット指定あり） | I | フォーマット | format | String |
| error | 監視用のエラーログの出力（フォーマット指定あり） | I | 例外オブジェクト | t | Throwable |
| error | 監視用のエラーログの出力（フォーマット指定あり） | I | バインド変数 | args | Object... |
| error | 監視用のエラーログの出力（フォーマット指定あり） | O | - | - | - |

###### MonitoringLogger.error(String messageId, Throwable t, Object... args)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| メッセージID | messageId | String | メッセージプロパティファイルで定義したIDを指定する |
| 例外オブジェクト | t | Throwable | 発生した例外オブジェクトを指定する |
| バインド変数 | args | Object... | メッセージに埋め込む値を指定する |

####### 出力情報

なし。

####### 処理ロジック

######## ログレベルのチェック

ERRORレベルのログが有効であることを確認する。

######## メッセージの取得

指定されたメッセージIDに紐づくメッセージをMessageSourceから取得する。

バインド変数が指定されている場合、メッセージにバインド変数を埋め込む。

指定されたメッセージIDに紐づくメッセージが存在しない場合、メッセージが存在しない旨が記載されたメッセージを以下のフォーマットで取得する。

- UNDEFINED-MESSAGE id:{メッセージID} arg:{バインド変数}

######## ログの出力

ERRORレベルのログを出力する。

####### 例外

なし。

###### MonitoringLogger.error(String messageId, String format, Throwable t, Object... args)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| メッセージID | messageId | String | メッセージプロパティファイルで定義したIDを指定する |
| フォーマット | format | String | メッセージフォーマットを指定する |
| 例外オブジェクト | t | Throwable | 発生した例外オブジェクトを指定する |
| バインド変数 | args | Object... | メッセージに埋め込む値を指定する |

####### 出力情報

なし。

####### 処理ロジック

######## ログレベルのチェック

ERRORレベルのログが有効であることを確認する。

######## メッセージの取得

指定されたメッセージIDに紐づくメッセージをMessageSourceから取得する。

バインド変数が指定されている場合、メッセージにバインド変数を埋め込む。

指定されたメッセージIDに紐づくメッセージが存在しない場合、メッセージが存在しない旨が記載されたメッセージを以下のフォーマットで取得する。

- UNDEFINED-MESSAGE id:{メッセージID} arg:{バインド変数}

メッセージが存在する場合、以下のフォーマットのメッセージを作成する。

- ERROR_CODE: {メッセージID} MESSAGE:{取得したメッセージ}

最後に、作成したメッセージをフォーマットに埋め込み、取得する。

######## ログの出力

ERRORレベルのログを出力する。

####### 例外

なし。

### プロパティ／環境変数

#### APログのプロパティ

本機能で使用するプロパティについて、「FW_J_COMMON_08_プロパティ管理」の機能を利用し、Spring Bootのプロパティにより設定する。

設定項目を以下に示す。

なお、このほかにも、Spring Bootのロギングに関するプロパティを利用可能である。

「logging」から始まるプロパティで、特によく使用する代表的なプロパティとして、下表の「logging.level.\*」がある。下表に記載している以外のプロパティについては[Spring Bootの公式ドキュメント](https://docs.spring.io/spring-boot/appendix/application-properties/index.html)を参照されたい。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| spring.profiles.group.【環境識別子】 | 〇 | ・log_container<br>・log_default | - | 使用するログフォーマットを指定する |
| logging.level.rootまたは<br>logging.level.【パッケージ等】 | - | ・TRACE<br>・DEBUG<br>・INFO<br>・WARN<br>・ERROR | INFO | ログレベルを指定する |

application.ymlの設定例を以下に示す。

```
spring:
  profiles:
    group:
      dev:
        - dev
        - log_default
      prd:
        - prd
        - log_container
logging:
  level:
    root:
      - DEBUG
```

#### Tomcatアクセスログのプロパティ

本機能で使用するプロパティについて、「FW_J_COMMON_08_プロパティ管理」の機能を利用し、以下の設定が可能である。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| yysk.logback.access.enabled | - | true/false | true | Tomcatアクセスログの出力を有効化するかどうか。<br>trueの場合は有効。 |
| yysk.logback.access.config | - | logback-accessの設定ファイルのパス | conf/logback-access.xml<br>※logback-acesssのデフォルト値 | logback-accessの設定ファイルのパス。<br>環境によってログの形式を変更できるように、プロファイルによって読みこむ設定ファイルを切替可能にしている。 |

デフォルトで有効化されているため、環境によって明示的な設定が必要な場合に設定する。

yysk:

logback:

access:

\#明示的に設定したい場合

enabled: true

config: conf/logback-access-xxx.xml

### メッセージ定義

debug以外のメッセージは、メッセージ設計を強制している。これは、メッセージID（エラーの場合はエラーコード）を定義させることと、メッセージを設定ファイルに切り出し変更管理しやすくするためである。

メッセージの定義方法は、「FW_J_COMMON_07_メッセージ管理」機能に基づき、messages.properties（フレームワークの場合は、messages-fw.properites）に記載する。

messages.propertiesの記載方法は、「FW_J_COMMON_07_メッセージ管理」のソフトウェアフレームワーク機能設計書を参照すること。

### ログの設定

#### APログの設定（logback-spring.xml）

Logbackの設定ファイル(logback.xml)で、ログの出力先やフォーマットについて、設定ファイル（application.yml）でのプロパティ設定よりもきめ細やかな設定が可能である。

Spring Bootの場合、Logbackの設定ファイルの拡張を行っており、プロファイルにによる設定の切替が可能である。

Logbackの設定方法の詳細については、[Logbackの公式ドキュメント](https://logback.qos.ch/manual/configuration.html)、SpringBootのLogback拡張機能については、[Spring Bootの公式ドキュメント](https://docs.spring.io/spring-boot/reference/features/logging.html#features.logging.logback-extensions)を参照すること。

なお、通常は、logback-spring.xmlには、出力先やフォーマットの設定をする必要があるが、本機では、ソフトウェアフレームワーク側で、システム共通のlogback-spring.xmlの設定を提供する。業務アプリケーションのlogback-spring.xmlでは、「logging/logback-spring.xml」をincludeするだけでよい。詳細は、「[4.1.4](#_Ref189215652) [logback-spring.xmlの設定](#_Ref189215655)」を参照のこと。

#### Tomcatアクセスログの設定（logback-access.xml）

#### logback-accessの設定ファイル（テキスト形式のログ）

テキスト形式のログは、通常、開発時に利用することを想定している。開発する際は、人間が、読みやすい、従来のTomcatのログと同様テキスト形式を利用する。

- 設定ファイルの配置先

  - logback-accessの設定ファイルは、src/main/resources/フォルダ配下に設定ファイルを配置する。通常、「yysk.logback.access.config」プロパティのデフォルト値に基づき、src/main/resources/conf/logback-access.xmlに設定ファイルを配置する。

- テキスト形式ログの出力設定

  - logback-accessの標準機能に基づく設定を実施する。詳細はlogback-access のドキュメントの「[Logback-access configuration](https://logback.qos.ch/access.html)」を参照のこと。

- ログ出力不要なURIのパターンの設定

  - Tomcatアクセスログは、静的コンテンツ、Favicon、Spring Boot Actuatorのヘルスチェックエンドポイント等についても頻繁にログ出力されてしまうとログの量が肥大化し、コストの増加や、本当に必要なログの検索、解析がしにくくなってしまう。そこで、logbackの標準機能として[RequestURIEventEvaluator](https://logback.qos.ch/manual/filters.html#access_EvaluatorFilter)を使用して、ログ出力不要なURIのパターンを設定しておく。

#### logback-accessの設定ファイル（JSON形式のログ）

JSON形式のログは、本番環境または本番相当のテスト環境といったクラウド上での環境での利用を想定している。

クラウド、コンテナ上での動作を想定し、CloudWatchログ上にAPログと一緒に出力されるため、APログの形式と合わせて、JSON形式とするための設定を実施する。

- 設定ファイルの配置先

  - 開発環境用の設定と切り替える必要があるため、「yysk.logback.access.config」プロパティの値を「conf/logback-access-json.xml」に切替え、src/main/resources/conf/logback-access-json.xmlに設定ファイルを配置する。

  - 通常、JSON形式ログ出力も、APログと同じ、Spring Bootのプロファイルとして「log_container」プロファイルとするため、「application-log_container.yml」に「yysk.logback.access.config」プロパティの値を上書きしておく。

- JSON形式のログの出力設定

  - [Logstash Logback EncoderのAccess Event patterns](https://github.com/logfellow/logstash-logback-encoder?tab=readme-ov-file#accessevent-patterns)の標準機能に基づく設定を実施する。この機能を利用すると、logback-accessの標準のPattern Layoutと同じような設定方法で、JSON形式の出力設定が可能である。

- ログ出力不要なURIのパターンの設定

  - [RequestURIEventEvaluator](https://logback.qos.ch/manual/filters.html#access_EvaluatorFilter)によるログ出力不要なURIのパターンの設定は同様に可能である。

<!-- -->

- セッションIDのハッシュ化

  - Tomcatのアクセスログとして、セッションIDを出力することが可能であるが、本番環境向けには、セッションIDをそのままログに含めることは[OWASP Cheatsheet](https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html#logging-sessions-life-cycle-monitoring-creation-usage-and-destruction-of-session-ids)でもセキュリティ上好ましくないとされる。

本機能では、logbackのCustom Converterの仕組みを使用し、実装例として、SHA-256でハッシュ化したHEX文字列に変換した値を出力するHashedSessionIdConverterクラスを提供している。これを、conversionRuleに設定することで、生のセッションIDを出力する代わりにセッションIDをハッシュ化したものをログに出力することが可能である。

- テキスト形式のログでも利用可能であるが、通常、本番環境向けのJSON形式の設定で利用する。

<!-- -->

- X-Amzn-Trace-IdのAPログ出力

  - 本番環境向けには、AWS上でAPをECSで動作させる場合、ECSの手前にELBが配置される。ELBからは、X-Forwarded-For（実際のクライアントのIPアドレス）、X-Amzn-Trace-Id（トレース情報）等のヘッダも渡ってくるので、要件に応じて、Tomcatアクセスログに出力させるとよい。

X-Amzn-Trace-Idについては、本機能ではTomcatアクセスログを有効化すると、MDCにX-Amzn-Trace-Idの値を追加し、APログ側にも出力できるように拡張実装している。これにより、同一リクエストのTomcatアクセスログとAPログを紐づけることができる。APログは、Spring BootのStructured Loggingの機能によりJSON形式のAPログに関しては、MDCに格納された値はデフォルトで自動ログ出力されるようになっている。

- テキスト形式のログでも利用可能であるが、通常、クラウド上での本番環境、穂番相当の環境向けのJSON形式の設定で利用する。

#### logback-accessの設定ファイルのカスタマイズ設定

本機能では、テキスト形式、JSON形式に関わらず、以下の設定が可能である。

通常は、ソフトウェアフレームワーク機能側で、テキスト形式、JSON形式の当該設定を実施済のデフォルトのログ設定が、それぞれ「logging/localback.xml」、「logging/localback-json.xml」をincludeして利用すればよいのように提供されている。

詳細は、「[4](#利用例) [利用例](#利用例)」の「[4.2](#tomcatアクセスログの利用) [Tomcatアクセスログの利用](#tomcatアクセスログの利用)」を参照のこと。

なお、アプリケーションの特性に応じて設定を独自にカスタマイズすることもできる。

### ログフォーマット

#### APログのフォーマット

ログフォーマットはSpringBoot起動時のprofileを切り替えることで変更可能である。

- log_default

  - 開発時出力用のログフォーマットの出力指定プロファイル。

  - デフォルトではこちらのプロファイルが選択されるので、開発端末上ではこちらのprofileを選択すること。

- log_container

  - コンテナ出力ログフォーマットの出力指定プロファイル。

  - テスト環境、本番環境含めて、クラウド・コンテナ環境上ではこちらを選択する。

  - JSON形式のフォーマットとなっており、標準フォーマットでは複数行にわたって出力されてしまうようなログ（スタックトレース等）の場合も1行のログとして出力されるようにしている。

そうすることで、複数台のコンテナから出力されたログの各行がバラバラにならず、クラウドのログ管理サービス（AWSのCloudWatch）等で集約する場合もメッセージ内容の整合性をとれるようにしている。

#### 開発時出力ログフォーマット

- 正常系（DEBUG、INFO）

日時　ログレベル　プロセスID　\[トレースID-スパンID\]　---　\[スレッド名\]　ログクラス名 : ログメッセージ

出力される正常系ログは、上述したフォーマットに従ったものになる。開発者が意識する必要のある項目は、ログメッセージのみである。ログメッセージの詳細については次章で言及する。日時からログクラス名は自動出力されるため、開発者は意識する必要がない。それぞれの概要は次の表の通りである。

| 日時 | 形式「yyyy-MM-dd HH:mm:ss.SSS+09:00」で出力される |
| --- | --- |
| ログレベル | TRACE, DEBUG, INFO, WARN, ERRORの内どれか |
| プロセスID | プロセスID |
| トレースID | サービス間のログをトレース可能とするため、紐づく要求ごとに振られる一意のID |
| スパンID | 分散トレース内で個々の処理単位を識別する、トレースの中で一意となるID |
| スレッド名 | スレッド名（マルチスレッドの場合、同じプロセスIDで異なるスレッド名が存在することになる） |
| ログクラス名 | Slf4jでロガーを自動生成する際、そのクラスのFQDNがログクラス名として使用される<br>表示可能最大文字数は40であり、オーバーした場合は省略して表示される |

出力例：

```
2020-02-04 15:59:52:615+09:00  INFO  5884  [66864600d82a9bb22d228d6e63c1cc6b-4d589430ddfef1a0]  ---  [nTaskExecutor-7]  d.d.c.s.XxxxSharedServiceImplWebFlux  :  REST API呼び出しhttp://localhost:18080/api/vi/patient/01000001/*/00000990
```

- 異常系（WARN、ERROR）

日時　ログレベル　プロセスID　\[トレースID-スパンID\]　---　\[スレッド名\]　ログクラス名 : ERROR_CODE:メッセージID　MESSAGE:ログメッセージ

異常系（WARN及びERRORレベル）のログでは、ログのメッセージIDも併せ出力されるフォーマットとなっている。これにより、ログ解析時にどのエラーがどの程度の頻度で発生しているかを容易に判断することを可能とする。

出力例：

```
2020-02-04 15:59:52:615+09:00  ERROR  3443  [66864600d82a9bb22d228d6e63c1cc6b-4d589430ddfef1a0]  ---  [nTaskExecutor-7]  d.d.c.s.XxxxSharedServiceImplWebFlux  :  ERROR_CODE: e.frw.9001  MESSAGE:予期せぬエラーが発生しました。
```

- その他

日時　ログレベル　プロセスID　\[トレースID-スパンID\]　---　\[スレッド名\]　ログクラス名 :

UNDEFINED-MESSAGE　id:メッセージID　MESSAGE:引数

メッセージプロパティに定義されていないメッセージIDを指定した場合、UNDEFINED-MESSAGEであるとして、そのメッセージIDと引数がログ出力される。

#### コンテナ出力用JSONフォーマット

本フォーマットで出力される項目を下表に示す。

Spring Boot 3.4からの[Structured Logging](https://docs.spring.io/spring-boot/reference/features/logging.html#features.logging.structured)の機能を利用し、[LogstashのJSONフォーマット](https://docs.spring.io/spring-boot/reference/features/logging.html#features.logging.structured.logstash)を使用する。

| @timestamp | ※標準出力ログフォーマットの「日時」と同様 |
| --- | --- |
| @vesrion | フレームワークが設定する値、基本的に値は”1” |
| message | ※標準出力ログフォーマットの「ログメッセージ」と同様 |
| logger_name | ※標準出力ログフォーマットの「ログクラス名」と同様 |
| thread_name | ※標準出力ログフォーマットの「スレッド名」と同様 |
| level | ※標準出力ログフォーマットの「ログレベル」と同様 |
| level_value | levelに応じた値。フレームワークが設定する値。<br>（TRACE:5000, DEBUG:10000, INFO:20000, WARN:30000, ERROR:40000） |
| traceId | ※標準出力ログフォーマットの「トレースID」と同様 |
| spanId | ※標準出力ログフォーマットの「スパンID」と同様 |

上記の定義に対応して、出力されるログの例を以下に示す。

※実際に出力されるログは、「出力例（未成型）」のものであるが、わかりやすさのため「出力例（成形）」も記載しておく。

出力例（未成形）：

```
{"@timestamp":"2020-05-20T09:55:25.952+09:00","@version":"1","message":"Started SpringSampleBatchApplication in 16.048 seconds (JVM running for　18.57)","logger_name":"com.example.SpringSampleBatchApplication","thread_name":"restartedMain","level":"INFO","level_value":20000,"traceId":"66864600d82a9bb22d228d6e63c1cc6b", "spanId":"4d589430ddfef1a0"}
```

出力例（成型）：

```
{
    "@timestamp": "2020-05-20T09:55:25.952+09:00",
    "@version": "1",
    "message": "Started SpringSampleBatchApplication in 16.048 seconds (JVM running for 18.57)",
    "logger_name": "com.example.SpringSampleBatchApplication",
    "thread_name": "restartedMain",
    "level": "INFO",
    "level_value": 20000,
    "traceId": "66864600d82a9bb22d228d6e63c1cc6b",
    "spanId": "4d589430ddfef1a0"
}
```

#### トレースID等の対応

本システムは分散アーキテクチャを採用しており、サービス間のログの紐づけを可能とするため、トレース用のID（トレースID、スパンID）をログに出力する。

詳細については「FW_J_COMMON_27　分散トレーシング（ログ）」を参照すること。

#### Tomcatアクセスログのフォーマット

本機能では、logback-accessの設定に基づき、テキスト形式、標準的なログのフォーマットを利用している。

#### 開発時出力ログフォーマット

製造時等、IDE上で動作確認する際は、以下のような、人間に読みやすい、従来のTomcatのログと同様テキスト形式を利用する。

出力例：

```
[Tomcat] 0:0:0:0:0:0:0:1 0:0:0:0:0:0:0:1 - [2025-02-02T20:27:12.027+09:00] "GET /login HTTP/1.1" "482 ms" 200 "DA6BD88598982AB15B00A6E33AE35458" "localhost" "tomcat-handler-1" "-" "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36"
```

#### コンテナ出力用JSONフォーマット

クラウド、コンテナ上での動作を想定した形式で、CloudWatchログ上にAPログと一緒に出力されるため、APログの形式と合わせて、JSON形式とする。

出力例（成型）：

```
{
    "type": "tomcat access log",
    "@timestamp": "2025-02-02T22:12:17.963+09:00",
    "remote_host": "10.0.1.131",
    "remote_ip": "10.0.1.131",
    "x_forwared_for": "157.147.222.111",
    "request_url": "GET /login HTTP/1.1",
    "http_status": "200",
    "elapsed_time": "50 ms",
    "session_id": "null",
    "session_id_on_aws": "OWE5NGIzNDUtNTExOC00NTUyLTljYTQtMzNlZjcwNzE2ZjM4",
    "server_name": "demo-publicalb-1900367849.ap-northeast-1.elb.amazonaws.com",
    "thread_name": "tomcat-handler-45",
    "x_amzn_trace_id": "Root=1-679f6f31-4b35e2d30905c2343a76ba0b",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36"
}
```

## 利用例

本機能の利用例を以下に示す。

### APログの利用

#### ロガーによるAPログ出力

import jp.or.kkh.yysk.fw.common.logging.\*;

import jp.or.kkh.yysk.domain.constants.MessageIds;

import lombok.extern.slf4j.Slf4j; // (1)

@Slf4j // (1)

public class HelloLogging {

// (2)

private final ApplicationLogger appLogger = LoggerFactory.getApplicationLogger(log);

private final MonitoringLogger monLogger = LoggerFactory.getMonitoringLogger(log);

public void examplejob(final JobExecution jobExecution) {

// 業務開発者はオンラインやバッチの処理制御機能を使用するので、処理の開始終了のログを直接出力する必要はない。あくまでINFOログのAPIの利用例を示すもの。

appLogger.info(MessageIds.I_FRW_0001, jobId, jobExecutionId); // (3)

try {

// DEBUGログの例

appLogger.debug("変数1 = {}, 変数2={}", variable1, variable2); // (4)

} catch (Exception e) {

// 業務開発者は集約例外ハンドリングを使用するので、監視ログ（ERRORログ）を直接出力する必要はない。あくまでERRORログのAPIの利用を示すもの。

monLogger.error(MessageIds.E_FRW_9001, e, jobId, jobExecutionId); // (5)

}

appLogger.info(MessageIds.I_FRW_0002, elapse, jobId, jobExecutionId, exitStatus); // (3)

}

}

ロガーを利用しAPログを出力する例を示す。

1)  Slf4jアノテーションを付与し、ロガーを自動生成する。

2)  LoggerFactoryクラスのget○○メソッドを用いて、各ロガーインスタンスを取得する。

3)  ApplicationLoggerでINFOレベルの出力をする。第一引数はメッセージプロパティファイルで定義したIDを指定する。第二引数は可変長引数であり、第一引数に埋め込む値を指定する。上記の例で、I_FRW_00001はメッセージ定義ファイルで「ジョブ開始\[JobId:{0}\]\[JobExecutionId:{1}\]」と定義されているとすると、第二引数に変数jobIdとjobExecutionIdを指定することで、それぞれを{0}及び{1}に埋め込んだログが出力されることになる。

なお、通常、業務開発者は、「FW_J_ONLINE_01_オンラインAP実行制御」機能、「FW_J_BATCH_01_バッチAP実行制御」機能を使用するため、明示的に、処理の開始・終了示すINFOログの出力を実装する必要はない。あくまでAPIの利用例。

4)  ApplicationLoggerでDEBUGレベルの出力をする。

他のログレベルはメッセージ設計を強制しているが、debugメソッドは、開発用途なので、メッセージ定義が不要である。

第一引数は、そのままメッセージのフォーマットの文字列を記載するので注意すること。

Slf4j、logbackのdebugメソッドを利用するため、メッセージフォーマットにプレースホルダに引数を埋め込む場合は、プレースホルダの数分「{}」を入れる。他のメソッドでのメッセージ定義と違い「{0}、{1}」のような序数が入らないため注意すること。第二引数以降は可変長引数で、第一引数のプレースホルダ「{}」に埋め込む値を順番に指定する。

なお、DEBUGレベルのログ出力を行うためには、対象のロガーに対するログのログレベルの設定をDEBUGレベルにする必要がある。

5)  MonitoringLoggerでERRORレベルの監視ログを出力する。第一引数にメッセージIDを、第三引数に埋め込む値を指定する。第二引数には、キャッチした例外を指定する。

なお、通常、業務開発者は、「FW_J_ONLINE_04_集約例外ハンドリング（オンライン）」機能、「FW_J_BATCH_02_集約例外ハンドリング（バッチ）」機能を使用するため、明示的に、監視ログ(ERRORログ)の出力を実装する必要はない。あくまでAPIの利用例。

#### messages.propertiesの定義

DEBUGログ以外はログのメッセージを定義する。なお、業務AP側の業務エラー等は画面へ表示するメッセージと通常同じである。（一方、システムエラー以外は画面に表示さ

れるものは外部に必要以上の情報を出さない）

i.frw.00001=ジョブ開始\[JobId:{0}\]\[JobExecutionId:{1}\]

i.frw.00002=ジョブ終了\[処理時間:{0}ms, 処理開始時日時:{1}\]\[JobId:{2}\]\[JobExecutionId:{3}\]\[ExitStatus:{4}\]

e.frw.00001=システムエラーが発生しました\[JobId:{0}\]\[JobExecutionId:{1}\]

ここでは、メッセージ定義ファイルの例のみを示すが、メッセージIDに対する定数定義（利用例の場合MessageIds.I_FRW_00001等）をしておくとメンテナンス性がよい。

#### application.ymlの設定

APログのフォーマットには、ローカル環境向けのテキスト形式、コンテナ環境向けのJSON形式の二つが存在する。詳細は[ログフォーマット](#_ログフォーマット)を参照されたい。

#### テキスト形式のログの設定（ローカル環境向け）

まず、ローカル環境向けのテキスト形式のログ出力の設定を示す。

テキスト形式とするには、

spring:

application:

profiles:

active: local

group:

local:

\- local

\- log_default

プロファイル「log_default」で動作するように設定する。

通常、ローカル環境は「spring.applicaiton.profiles.active」で有効化しておくので、その設定にlog_defaultのプロファイルで動作するように設定するとよい。

#### JSON形式のログの設定（コンテナ環境向け）

コンテナ環境向けのJSON形式のログ出力の設定を示す。

JSON形式にするは、プロファイルでは「log_container」で動作するように設定する。

本番相当の環境ではlog_container」で動作するように設定するとよい。

spring:

application:

profiles:

・・・

group:

prd:

\- prd

\- log_container

#### logback-spring.xmlの設定

\<?xml version="1.0" encoding="UTF-8"?\>

\<configuration\>

\<include resource="logging/logback-spring.xml"/\>

\</configuration\>

ソフトウェアフレームワーク側で、システム共通のlogback-spring.xmlの設定を提供するので、業務アプリケーションのlogback-spring.xmlでは、logging/logback-spring.xmlをincludeするだけでよい。設定内容について以下に示す。

### Tomcatアクセスログの利用

#### Mavenの設定（pom.xml）

Tomcatアクセスログ出力のためには、さらに追加で以下の依存関係の設定が必要となる。

```
<!-- Logstash Logback Encoder -->
<dependency>
    <groupId>net.logstash.logback</groupId>
    <artifactId>logstash-logback-encoder</artifactId>
</dependency>
```

SpringBoot3.4のStructured Loggingの機能により、pom.xmlにLogstash Logback Encoderの依存関係の追加無しにJSON形式のログ出力が可能となった。

ただし、logback-accessによるTomcatのアクセスログの出力機能は、LogbackのLogstash Logback EncoderのAccessEventCompositeJsonEncoderクラスを利用してJSON形式の出力を行うため、pom.xmlに上記の依存関係の設定が必要となる。

#### テキスト形式のログの設定（ローカル環境向け）

#### application.yml

「yysk.logback.access.enabled」プロパティがデフォルト「true」で、通常はTomcatアクセスログが有効になっているので何も設定しなくてよい。

また、参照する設定ファイルもパス「conf/logback-access.xml」となっている。特定の環境（プロファイル）に対して、参照するlogback-accessの設定ファイルを変更したい場合は明示的に設定を変更するとよい。

```
yysk:
  logback:
   access:
     # 明示的に修正した場合のみ設定
      config: conf/logback-access-xxx.xml
```

#### logback-access.xml

- logback-accessの設定ファイル（テキスト形式のログ）の例

ソフトウェアフレームワーク機能側で、すでにデフォルトのログ設定がlogging/localback-access.xmlとして提供されているので、通常は、それを利用すること。

以下のlogback-access.xmlの設定例を示す。

通常はデフォルトの設定に合わせて、「src/main/resources」フォルダに「conf/logback-access.xml」に配置する。

```
<?xml version="1.0" encoding="UTF-8"?>
<configuration>
    <include resource="logging/logback-access.xml" />
</configuration>
```

- logback-access.xmlのカスタマイズ

業務AP側で独自にカスタマイズが必要な場合は、ソフトウェアフレームワークのデフォルトの設定内容を参考に上書き設定することもできる。

- includeしたソフトウェアフレームワーク機能側でのlogback-access-json.xmlのデフォルトの設定ファイル（テキスト形式のログ例）

```
<?xml version="1.0" encoding="UTF-8"?>
<configuration>
    <import class="ch.qos.logback.core.filter.EvaluatorFilter" />
    <import class="ch.qos.logback.access.common.boolex.RequestURIEventEvaluator" />

    <!-- https://logback.qos.ch/manual/layouts.html#customConversionSpecifier -->
    <!-- %HS: Hashed SessionID Custom Conveter -->
    <conversionRule conversionWord="HS"
        class="com.nttdata.techbase.fw.web.tomcat.logback.HashedSessionIdConverter" />

    <appender name="STDOUT" class="ch.qos.logback.core.ConsoleAppender">
        <!-- https://logback.qos.ch/manual/filters.html#evaluatorFilter -->
        <filter class="EvaluatorFilter">
            <evaluator class="RequestURIEventEvaluator">
                <regex>
                    ^/webjars/|^/css/|^/js/|^/favicon.ico|^/actuator|^/h2-console
            </regex>
            </evaluator>
            <onMatch>DENY</onMatch>
            <onMismatch>NEUTRAL</onMismatch>
        </filter>
        <encoder>
        <!-- https://logback.qos.ch/access.html -->
        <!-- https://logback.qos.ch/manual/layouts.html#AccessPatternLayout -->
        <!-- %h: Remote host
            %a: Remote IP address
            %i{X-Forwarded-For}: ALB forwards the original client IP address in the X-Forwarded-For header
            %t: Date and time
            %r: Request URL
            %D: elapsed time in milliseconds
            %s: HTTP status code
            %S: Session ID(JSESSSIONID)
            %HS: Hashed Session ID(JSESSIONID or SESSION)
            %v: Server name
            %I: Thread Name
            %i{X-Amzn-Trace-Id}: ALB forwards the Trace ID in the X-Amzn-Trace-Id header
            %i{User-Agent}: User agent
        -->
            <Pattern>[Tomcat] %h %a %i{X-Forwarded-For} [%t{yyyy-MM-dd'T'HH:mm:ss.SSSXXX}] "%r" "%D ms" %s "%S" "%HS" "%v" "%I" "%i{X-Amzn-Trace-Id}" "%i{User-Agent}"</Pattern>
        </encoder>
    </appender>

    <appender-ref ref="STDOUT" />
</configuration>
```

#### JSON形式のログの設定（コンテナ環境向け）

#### application-log_container.yaml

通常、APログのコンテナログ出力用プロファイル「log_container」プロファイルとするた」と合わせるため、「application-log_container.yml」に、logback-accessのJSON形式用の設定ファイルを読み込むよう切り替える。

```
yysk:
  logback:
   access:
      config: conf/logback-access-json.xml
```

#### logback-access-json.xml

- logback-accessの設定ファイル（JSON形式のログ）の例

ソフトウェアフレームワーク機能側で、すでにデフォルトのログ設定がlogging/localback-json.xmlとして提供されているので、通常は、それを利用すること。

```
<?xml version="1.0" encoding="UTF-8"?>
<configuration>
    <include resource="logging/logback-access-json.xml" />
</configuration>
```

- logback-access-json.xmlのカスタマイズ

- 業務AP側で独自にカスタマイズが必要な場合は、ソフトウェアフレームワークのデフォルトの設定内容を参考に上書き設定することもできる。

  - includeしたソフトウェアフレームワーク機能側でのlogback-access-json.xmlのデフォルトの設定ファイル（JSON形式のログ例）

```
<?xml version="1.0" encoding="UTF-8"?>
<configuration>
    <import class="ch.qos.logback.core.filter.EvaluatorFilter" />
    <import class="ch.qos.logback.access.common.boolex.RequestURIEventEvaluator" />

    <!-- https://logback.qos.ch/manual/layouts.html#customConversionSpecifier -->
    <!-- %HS: Hashed SessionID Custom Conveter -->
    <conversionRule conversionWord="HS"
        class="com.nttdata.techbase.fw.web.tomcat.logback.HashedSessionIdConverter" />

    <appender name="STDOUT" class="ch.qos.logback.core.ConsoleAppender">
        <!-- https://logback.qos.ch/manual/filters.html#evaluatorFilter -->
        <filter class="EvaluatorFilter">
            <evaluator class="RequestURIEventEvaluator">
                <regex>
                    ^/webjars/|^/css/|^/js/|^/favicon.ico|^/actuator|^/h2-console
            </regex>
            </evaluator>
            <onMatch>DENY</onMatch>
            <onMismatch>NEUTRAL</onMismatch>
        </filter>
        <encoder
            class="net.logstash.logback.encoder.AccessEventCompositeJsonEncoder">
            <providers>
                <!--
                https://github.com/logfellow/logstash-logback-encoder?tab=readme-ov-file#accessevent-patterns -->
                <!--
                https://logback.qos.ch/manual/layouts.html#AccessPatternLayout -->
                <!--
                    %t: Date and time
                    %h: Remote host
                    %a: Remote IP address
                    %i{X-Forwarded-For}: ALB forwards the original client IP address in the X-Forwarded-For header
                    %r: Request URL
                    %s: HTTP status code
                    %D: elapsed time in milliseconds
                    %S: Session ID(JSESSSIONID)
                    %reqCookie{SESSION}: Session ID (Not JSESSIONID but SESSION on Spring Session
                        Default Configuration)
                        https://docs.spring.io/spring-session/reference/configuration/common.html#custom-cookie-options
                    %HS: Hashed Session ID(JSESSIONID or SESSION)
                    %v: Server name
                    %I: Thread Name
                    %i{X-Amzn-Trace-Id}: ALB forwards the Trace ID in the X-Amzn-Trace-Id header
                    %i{User-Agent}: User agent
                -->
                <pattern>
                    <pattern>
                        {
                            "type": "tomcat access log",
                            "@timestamp": "%t{yyyy-MM-dd'T'HH:mm:ss.SSSXXX}",
                            "remote_host": "%h",
                            "remote_ip": "%a",
                            "x_forwared_for": "%i{X-Forwarded-For}",
                            "request_url": "%r",
                            "http_status": "%s",
                            "elapsed_time": "%D ms",
                            "hashed_session_id": "%HS",
                            "server_name": "%v",
                            "thread_name": "%I",
                            "x_amzn_trace_id": "%i{X-Amzn-Trace-Id}",
                            "user_agent": "%i{User-Agent}"
                        }
                    </pattern>
                </pattern>
            </providers>
        </encoder>
    </appender>
    <appender-ref ref="STDOUT" />
</configuration>
```

## その他

### システム基盤とのインターフェース

本機能を使用したアプリケーションは、AWSのECS上で動作することを想定している。

ECSでは、コンテナの標準出力(stdout)及び標準エラー(stderr)に出力されるログをCloudWatch Logsに転送することができる。

ECSタスクの定義で、awslogsログドライバーを使用することで、標準出力をAmazon CloudWatch Logsに転送する。

```
{
"logConfiguration": {
"logDriver": "awslogs",
"options": {
"awslogs-group": "/ecs/application_name",
"awslogs-region": "ap-northeast-1",
"awslogs-stream-prefix": "ecs"
}
}
}
```

以下にタスク定義の例を示す。

### 利用するDBテーブル

なし。

# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_32：GCログ等転送）

## 機能概要

### 概要

本機能は、GCログ等を定期的にオブジェクトストレージに転送する機能を提供する。

また、予期せぬエラー発生による異常終了時にエラーファイルをオブジェクトストレージに転送したりする機能も提供する。

アプリケーションのパフォーマンスやリソースの使用状況を把握するためのメトリクス転送機能についても、本機能の関連機能として提供する。

### API一覧

アプリケーション側の改修なしで利用可能なように、シェルスクリプトを介してアプリケーションを起動する方式を採用する。

Docker、Java、AWS CLIなどの機能を利用するため、APIの提供は行わない。

メトリクス転送機能は、Spring Boot Actuatorを利用して、CloudWatchのメトリクスを転送するため、APIの提供は行わない。プロパティ／環境変数で有効化できるように自動構成機能のみ提供する。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot: spring-boot-starter-actuator | Spring Boot アプリケーションに運用支援機能を簡単に追加するためのスターターパッケージ。アプリケーションの監視やメトリクス収集、ヘルスチェックなどの機能を提供する。 |
| io.awspring.cloud: spring-cloud-aws-starter-metrics | AWS上で動作するSpring Bootアプリケーションに対して、CloudWatchを使ったメトリクス収集機能を簡単に追加するためのスターターパッケージ。CloudWatchへのメトリクス送信機能の設定を追加する。 |
| io.micrometer: micrometer-registry-cloudwatch2 | Spring BootアプリケーションのメトリクスをCloudWatchに送信するためのライブラリ。spring-boot-starter-actuatorの拡張機能として、CloudWatchへのメトリクス送信機能を追加する。 |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

- メトリクス転送機能のコンポーネント図

![](images/FW_J_COMMON_32/image1.emf)

### 実現方式

Dockerfileから、javaコマンドで直接APを起動するのではなく、本機能を実装したシェルスクリプトを経由してAP起動することで、業務AP側では改修なく、GCログ等を転送できるようにする。

シェルスクリプトでは、環境変数を取得し不備ないかを確認後、GCログやクラスヒストグラム、エラーファイル出力オプション、JFR出力オプションを有効化し、JavaコマンドによってAP起動する。

メトリクス転送機能では、シェルスクリプトで取得したECS/Fargateのタスクメタデータをディメンションに設定し、JVMメトリクス等をCloudWatchに転送する。

#### GCログの出力

GCログを出力するためのJavaのオプションは以下の通りである。

```
-Xlog:gc*=（ログレベル）:file=(GCログ出力先) :time,timemillis,level,tags:filecount=（ローテーション数）,filesize=(ログファイルのサイズ)
```

※-Xlogオプションの形式

-Xlog\[:what\]\[:\[output\]\[:\[decorators\]\[:output-options\[,…\]\]\]\]\]

- what：出力させるタグとログレベル

- output：出力先

  - file：GCログ出力先（ローカルのファイルパス）

- decorators：デコレータ（ログに追記する情報）

  - time：ISO-8601形式の現在の日付と時刻。

  - timemillies：System.currentTimeMillis()によって生成された値と同じ値

  - level：ログメッセージのレベル

  - tags：タグ・セット

- output-options：ログローテートの設定

  - filesize：ログのファイルサイズ

  - filecount：ローテーション数

#### クラスヒストグラムの出力

GCログに加えて、OutOfMemoryエラー時に、ヒープ領域の利用状況を解析する支援として定期的にクラスヒストグラムも出力する。

「-Xlog」オプションに、下記のオプションを追加設定することで、Full GCの時にクラスヒストグラムの出力ができる。以下にオプションの例を示す。

実際には、ログレベルを設定によりオフ（off）にもできるように環境変数化する。

```
-Xlog:…,classhisto*=trace
```

#### エラーファイルの出力

JVMでエラーが発生した場合にエラーファイルを出力するようにし、OutOfMemoryErrorが発生するとJVMを終了するように、以下のオプションを指定する。

```
-XX:+ExitOnOutOfMemoryError -XX:ErrorFile=（エラーファイル出力先）
```

#### JFR(Java Flight Recorder)の出力

性能試験実施時など、Javaアプリケーションのパフォーマンス分析を行うために、JFRを出力する。

JFRは必要に応じて出力有無を切替可能とするため、環境変数に「イベント設定名」が設定された場合のみ、「JFR_OPTS」にJavaのオプションを設定する。

JFRを出力するためのJavaのオプションは以下の通りである。

```
-XX:StartFlightRecording=disk=true,dumponexit=true,settings=（イベント設定名）.jfc
,filename=（JFRファイル出力先）/（イベント設定名）-%t.jfr
[,delay=（遅延時間）][,duration=（継続時間）]
[,maxage=（最大保持期間）][,maxsize=（最大サイズ）]
```

※-XX:StartFlightRecordingオプションの形式

-XX:StartFlightRecording=\[delay=*time*\]\[,disk={true\|false}\]\[,dumponexit={true\|false}\]\
\[,duration=*time*\]\[,filename=*path*\]\[,maxage=*time*\]\[,maxsize=*size*\]\[,settings=*path*\]

- delay：記録を開始するまでの遅延時間。省略時：0（遅延なし）

- disk：記録中にディスクに書き込むかどうか。

- dumponexit：JVM停止時に記録をダンプするかどうか。

- duration：記録の継続時間。省略時：0（制限なし）

- filename：記録が書き込まれるファイルのパスと名前

- maxage：ディスク・データの最大保持期間。省略時：0（制限なし）

- maxsize：ディスク・データの最大サイズ。省略時：0（制限なし）

- settings：イベント設定ファイル（\*.jfc）のパス

  - default.jfc：デフォルト構成

  - profile.jfc：プロファイリング構成

#### Javaコマンドの例

本機能での実際のjavaコマンドを示す。

なお、Amazon Corretto JDK25で指定可能なVMオプションについては、[VM Options Explorerのサイト](https://chriswhocodes.com/corretto_jdk25_options.html)を参考にするとよい。

```
java -XX:+UseG1GC -XX:+ExitOnOutOfMemoryError -XX:ErrorFile=${LOG_DIR}/hserr/hs-err-%t.log -Xlog:gc*=${XLOG_GC_LEVEL},classhisto*=${XLOG_CLSHIST_LEVEL}:file=${LOG_DIR}/gc/gc-%t.log:time,timemillis,level,tags:filecount=${XLOG_GC_FILECOUNT},filesize=${XLOG_GC_FILESIZE} ${JFR_OPTS} -XX:+PrintCommandLineFlags -Xshare:off -jar （jarファイル名）
```

※変数LOG_DIRは、ログをファイルシステム上に出力する一時ディレクトリ（/tmp/app/log)。

※環境変数XLOG_GC_LEVEL、XLOG_CLSHIST_LEVEL、XLOG_GC_FILESIZEについては、「[3.2.1](#os環境変数の設定) [OS環境変数の設定](#os環境変数の設定)」を参照のこと。

※環境変数JFR_OPTSについては、「[2.3.4JFR(Java Flight Recorder)の出力](#jfrjava-flight-recorderの出力)」を参照のこと。

#### Java起動シェルスクリプト（GCログ等転送）

当該シェルスクリプトではJava起動、ログ転送など以下の処理を実現する。

- シェルスクリプト実行に対するログ出力（必要箇所で出力）

- 必要なOS環境変数の有無チェック、取得

- [ECS/Fargateのタスクメタデータエンドポイント](https://docs.aws.amazon.com/ja_jp/AmazonECS/latest/developerguide/task-metadata-endpoint-v4-fargate.html)よりのコンテナ情報の取得

- ログ出力先一時ディレクトリの書き込みチェック

- Java起動オプション付き（GCログ・クラスヒストグラム、エラーファイル、JFRファイルの設定等）でJava APを起動

- AWS CLIで定期的なGCログ、エラーファイルをS3に転送（バックグラウンド処理）

- ローテートファイルの削除処理

- Java AP終了時のGCログ・クラスヒストグラム、エラーファイル、JFRファイルのS3転送処理

なお、GCログ等を出力する一時ディレクトリは、/tmp/app/log/フォルダ配下の以下のディレクトリとする。

```
# GCログおよびクラスヒストグラム
/tmp/app/log/gc
# エラーファイル
/tmp/app/log/hserr
# JFRファイル
/tmp/app/log/jfr
```

一時ディレクトリに保存されたGCログ等は、オブジェクトストレージ（Amazon S3）に転送する。Java AP起動中に、AWS CLIを用いて定期的にS3へ転送する。

また、AP終了時には、転送していない残りのGCログおよび、エラーファイル、JFRファイルがあればS3へ転送する。

なお、シェルスクリプトのログ内で出力する実行コンテナを特定するための情報や、S3の転送先が複数コンテナでファイルパスが競合しないようにするための情報として、ECS/Fargateのタスクメタデータエンドポイントから取得できるエンドポイントを利用する。

- 「\${ECS_CONTAINER_METADATA_URI_V4/task」：タスクのメタデータ

  - Cluster：　　　クラスタのARN

  - TaskARN：　　タスクのARN

  - Family：　　　タスク定義のファミリー

  - Revision：　　タスク定義のリビジョン

- \${ECS_CONTAINER_METADATA_URI_V4}：コンテナのメタデータ

  - Name：　コンテナ名

  - LogOptions.awslogs-group：対応するAWS CloudWatchのロググループ

  - LogOptions.awslogs-stream：対応するAWS CloudWatchのログストリーム

エンドポイントから取得した情報は、以下の環境変数に設定する。

| 環境変数名                 | メタデータ                          |
| --- | --- |
| ECS_CLUSTER_NAME           | task.Cluster                        |
| ECS_TASK_ID                | task.TaskARN                        |
| ECS_TASKDEF_FAMILY         | task.Family                         |
| ECS_TASKDEF_REVISION       | task.Revision                       |
| ECS_TASKDEF_CONTAINER_NAME | container.Name                      |
| AWSLOGS_GROUP              | container.LogOptions.awslogs-group  |
| AWSLOGS_STREAM             | container.LogOptions.awslogs-stream |

一時ディレクトリ内のファイル削除タイミングについては、GCログ、エラーファイル、JFRファイルをS3に転送する度に、転送したローテートファイルの削除処理を行う。

#### グレースフルシャットダウン対応

グレースフルシャットダウンへの対処も実施している。

通常、ECSでは、タスクが停止すると、各コンテナのエントリプロセス（通常はPID 1）に SIGTERM シグナルを送信する。設定したタイムアウト（デフォルト30秒、ECS/Fargateの場合、タスクのパラメータのstopTimeoutで調整可能）が経過すると、今度はSIGKILLシグナルをプロセスに送信し強制終了する。しかし、Dockerfileから起動するエントリポイントがシェルスクリプトになると、シェルスクリプトはSIGTERMシグナルを無視する。シェルから呼び出されるJavaプロセスは子プロセスになるため、コンテナ停止時に、SIGTERMがJavaのプロセスに伝わらず、タイムアウトによりSIGKILLされてしまい、安全にAPをシャットダウンできないことになる。

そこで、記事[「ECSのアプリケーションを正常にシャットダウンする方法」](https://aws.amazon.com/jp/blogs/news/graceful-shutdowns-with-ecs/)の通り、execコマンドを利用しJavaをシェルと同一プロセス（PID 1）として実行するか、親プロセス側のシェルスクリプトがSIGTERMシグナルを待ち受けJavaの子プロセスにもSIGTERMを投げるように実装する必要がある。

#### CloudWatchメトリクスの出力

##### ディメンション（共通タグ）の設定

プロパティ／環境変数の設定に応じて、メトリクスに共通タグを追加する。メトリクスの共通タグは、CloudWatchメトリクスのディメンションとして連携される。

本機能はデフォルトでは無効化されているため、環境ごとに有効化する必要がある。

また、デフォルトでは環境変数から取得した値を、以下の共通タグに設定する。共通タグ名・環境変数名を変更したい場合は、環境ごとに設定を変更すること。

| 共通タグ名           | 環境変数名                 |
| --- | --- |
| TaskDefinitionFamily | ECS_TASKDEF_FAMILY         |
| TaskId               | ECS_TASK_ID                |
| container_name       | ECS_TASKDEF_CONTAINER_NAME |

##### MyBatisメトリクスの取得（オプション）

Spring Boot ActuatorはMyBatisのメトリクス取得に対応しないため、MyBatisの[plugins](https://mybatis.org/mybatis-3/ja/configuration.html#plugins)として[Interceptor](https://mybatis.org/mybatis-3/apidocs/org/apache/ibatis/plugin/Interceptor.html)インタフェースを実装し、Micrometerの[ObservationRegistory](https://javadoc.io/doc/io.micrometer/micrometer-observation/latest/io/micrometer/observation/ObservationRegistry.html)を利用して独自のメトリクスを取得する。

本機能はデフォルトでは無効化されているため、環境ごとに有効化する必要がある。

##### CloudWatchメトリクスの出力

Spring Boot Actuatorで収集したメトリクスをCloudWatchメトリクスに出力する。

デフォルトでは収集可能なすべてのメトリクスが出力されるため、以下を参考に必要なメトリクスのみ有効化すること。

```
management:
  metrics:
    enable:
      all: false        # デフォルトを無効化
      system: true      # システムメトリクスを有効化
      process: true     # プロセスメトリクスを有効化
      disk: true        # ディスクメトリクスを有効化
      jvm: true         # JVMメトリクスを有効化
      tomcat: true      # Tomcatメトリクスを有効化
      hikaricp: true    # HikariCPメトリクスを有効化
```

#### メトリクスログの出力

##### メトリクスログの出力（オプション）

CloudWatch等のモニタリングシステムが存在しない開発環境でメトリクスを出力する必要がある場合、Micrometerの[LoggingMeterRegistry](https://javadoc.io/doc/io.micrometer/micrometer-core/latest/io/micrometer/core/instrument/logging/LoggingMeterRegistry.html)を利用して、メトリクスをログに出力する。

本機能はデフォルトでは無効化されているため、環境ごとに有効化する必要がある。

## 機能詳細

### API仕様

なし。

### プロパティ／環境変数

#### OS環境変数の設定

OS環境変数として、Java起動スクリプト内で使用する以下の環境変数を設定する。（必須でない項目は、デフォルト値が推奨値であり、調整必要な場合のみ指定すること）

| 環境変数 | 必須 | デフォルト値 | 説明 | 設定要否 |
| --- | --- | --- | --- | --- |
| GC_S3_BUCKET_NAME | ○ | - | GCログ、エラーファイルの転送先として使用するS3のバケット名 | 要 |
| GC_S3_PATH | ○ | - | GCログ、エラーファイルの転送先として使用するS3のベースパス<br>（プレフィックス、文字列の最初と最後に「/」は不要）※１ | 要 |
| SCRIPT_LOG_LEVEL | - | INFO | 当該シェルスクリプトのログレベル（「INFO」または「DEBUG」） | 不要<br>一時的にDEBUGにしたい場合等に指定 |
| GC_UPLOAD_INTERVAL_SEC | - | 600 | GCログアップデート間隔（秒） | 不要<br>パフォーマンス調整が必要な場合に指定 |
| DISABLE_GC_LOG_UPLOAD | - | 0 | GCログのS3アップロードを無効化するフラグ（0：有効化、1：無効化） | 不要<br>一時的にログ転送を無効化する場合に指定 |
| XLOG_GC_LEVEL | - | info | JavaのGCログレベル（-Xlog:gc*オプションの指定値）※２ | 不要<br>一時的にログレベルを変更する場合に指定 |
| XLOG_GC_FILECOUNT | - | 30 | JavaのGCログローテートファイル数<br>（-Xlog: : : :filecountオプションの指定値。なお、0だとローテートされない） | 不要<br>パフォーマンス調整が必要な場合に指定 |
| XLOG_GC_FILESIZE | - | 2M | JavaのGCログファイルサイズ※３ | 不要<br>パフォーマンス調整が必要な場合に指定 |
| XLOG_CLSHIST_LEVEL | - | trace | クラスヒストグラムログレベル※2 | 不要<br>パフォーマンス調整が必要な場合に指定 |
| JFR_SETTINGS | - | - | JFRのイベント設定名※4 | 不要<br>JFRファイルを出力する場合に指定 |
| JFR_DELAY | - | - | JFR記録開始までの遅延時間※5 | 不要<br>JFR記録開始を遅延させたい場合に指定 |
| JFR_DURATION | - | - | JFR記録の継続時間※5 | 不要<br>JFR記録の継続時間を制限したい場合に指定 |
| JFR_MAX_AGE | - | - | JFRディスク・データの最大保持期間※5 | 不要<br>JFRディスク・データの最大保持期間を制限したい場合に指定 |
| JFR_MAX_SIZE | - | - | JFRディスク・データの最大サイズ※6 | 不要<br>JFRディスク・データの最大サイズを制限したい場合に指定 |

※１　環境変数GC_S3_BUCKET_NAMEおよびGC_S3_PATH、およびECSのメタデータの値に基づきGCログ等の転送先は、以下になる。

- GCログ、クラスヒストグラム

s3://\${GC_S3_BUCKET_NAME}/\${GC_S3_PATH}/gc/\${ECS_TASK_ID}-（起動年月日）/

- エラーファイル

s3://\${GC_S3_BUCKET_NAME}/\${GC_S3_PATH}/hserr/\${ECS_TASK_ID}-（起動年月日）/

- JFRファイル

s3://\${GC_S3_BUCKET_NAME}/\${GC_S3_PATH}/jfr/\${ECS_TASK_ID}-（起動年月日）/

（例）GC_S3_BUCKET_NAME = myBucket GC_S3_PATH = xxx/yyy の場合、

　　　GCログは、s3://myBucket/xxx/yyy/gc/(TaskARN)-20250101/…

※２　-Xlogで使用可能なログレベル

「off」,「trace」,「debug」,「info」,「warning」,「error」

※３　-Xlog: : : :filesizeオプションの指定値で、「K」、「M」、「G」のサフィクスを含むファイルサイズ

※4　JFRのイベント設定名

- default：デフォルト設定ファイル（default.jfc）を使用する。

  - 低いオーバーヘッドで定義済の情報セットを収集するため、パフォーマンスに及ぼす影響は最小となり、継続的に実行される記録で使用できる。

- profile：プロファイリング用設定ファイル（profile.jfc）を使用する。

  - デフォルト構成より多くのデータを収集できるが、オーバーヘッドおよびパフォーマンスに影響を与える可能性があるため、より多くの情報が必要な場合にのみ短期間で使用する。

※5　JFRオプションで指定可能な時間単位

「s」（秒）、「m」（分）、「h（時間）」、「d（日）」

※5　JFRオプションで指定可能なファイルサイズのサフィックス

「m」または「M」（メガバイト）、「g」または「G」（ギガバイト）

GC_S3_BUCKET_NAMEに設定するS3バケットの詳細はディレクトリ設計書を参照すること。

#### CloudWatchメトリクスの設定

CloudWatchメトリクスの設定で使用するプロパティについては設定ファイル（application.yml）に設定する。

代表的な設定項目を以下に示す。設定方法の詳細は、Spring Boot公式ドキュメントの[メトリクス](https://spring.pleiades.io/spring-boot/reference/actuator/metrics.html)および[CloudWatchメトリクス](https://spring.pleiades.io/spring-cloud-aws/docs/4.0.0/reference/html/index.html#cloudwatch-metrics)を参照のこと。

| プロパティ名称 | プロパティ名称 | プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| server.tomcat | server.tomcat | server.tomcat | - | Tomcat設定 |  |  |
|  | mbeanregistry | mbeanregistry | - | MBean登録設定 |  |  |
|  |  | enabled | - | MBean登録有効化 | false | Tomcatメトリクスを取得する場合、trueを設定する必要がある。 |
| management.metrics | management.metrics | management.metrics | - | メトリクス設定 |  |  |
|  | enable | enable | - | メトリクス有効化 |  |  |
|  |  | all | - | すべてのメトリクス | true | 個別に有効化するため、falseを設定する。 |
|  |  | {メトリクス名} | - | 指定したメトリクス |  | 個別に有効化するため、必要なメトリクスのみtrueを設定する。 |
| management.cloudwatch.metrics | management.cloudwatch.metrics | management.cloudwatch.metrics | - | CloudWatchメトリクス設定 |  |  |
|  | export | export | - | CloudWatchメトリクス出力設定 |  |  |
|  |  | enabled | - | CloudWatchメトリクス出力有効化 | true | ローカル開発環境では、falseを設定する。 |
|  |  | namespace | ○ | CloudWatchメトリクスの名前空間 |  | CloudWatchメトリクスを出力する場合、必ず設定する必要がある。 |
|  |  | step | - | CloudWatchメトリクスの出力間隔 | 1m | 値+時間単位（s:秒、m:分、h:時間など）で指定すること。<br>詳細は<a href="https://spring.pleiades.io/spring-boot/reference/features/external-config.html#features.external-config.typesafe-configuration-properties.conversion.durations">Spring Boot公式ドキュメント</a>参照。 |

なお、management.cloudwatch.metrics.stepプロパティは、デフォルトの1分（1m）の場合は標準解像度だが、10秒（10s）等、1分より短い値で設定した場合には、自動的に[高解像度メトリクス](https://docs.aws.amazon.com/ja_jp/AmazonCloudWatch/latest/monitoring/publishingMetrics.html#high-resolution-metrics)として発行される。高解像度のメトリクスでは詳細にメトリクスの変動を確認できるが、高解像度でメトリクス登録のAPIを頻繁に呼び出し続けるとAWSの利用料金が高額になる可能性があるため、必要に応じて設定すること。

#### ディメンション（共通タグ）の設定

ディメンション（共通タグ）の設定で使用するプロパティについては設定ファイル（application.yml）に設定する。

設定項目を以下に示す。

| プロパティ名称 | プロパティ名称 | プロパティ名称 | プロパティ名称 | プロパティ名称 | 必須 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| yysk.metrics | yysk.metrics | yysk.metrics | yysk.metrics | - | - | - | - |  |  |
|  | common-tags | common-tags | common-tags | - | - | 共通タグ設定 | 共通タグ設定 |  |  |
|  |  | enabled | enabled | - | - | 共通タグ機能有効化フラグ<br>・true：有効化する<br>・false：無効化する | 共通タグ機能有効化フラグ<br>・true：有効化する<br>・false：無効化する | false |  |
|  |  | tags | tags | - | - | 共通タグリスト | 共通タグリスト | ※ | 2.3.8<br>(1)<br>ディメンション（共通タグ）の設定 |
|  |  |  | key | - | - | 共通タグのキー名 | 共通タグのキー名 | ※ | 2.3.8<br>(1)<br>ディメンション（共通タグ）の設定 |
|  |  |  | environment | - | - | 共有タグの値を取得する環境変数名 | 共有タグの値を取得する環境変数名 | ※ | 2.3.8<br>(1)<br>ディメンション（共通タグ）の設定 |

#### MyBatisメトリクスの設定

MyBatisメトリクスの設定で使用するプロパティについては設定ファイル（application.yml）に設定する。

設定項目を以下に示す。

| プロパティ名称 | プロパティ名称 | プロパティ名称 | プロパティ名称 | 必須 | 必須 | 設定値 | デフォルト値 | 備考 |  |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| yysk.metrics | yysk.metrics | yysk.metrics | - | - | - | - |  |  |  |
|  | mybatis | mybatis | - | - | MyBatisメトリクス設定 | MyBatisメトリクス設定 |  |  |  |
|  |  | enabled | - | - | MyBatisメトリクス有効化フラグ<br>・true：有効化する<br>・false：無効化する | MyBatisメトリクス有効化フラグ<br>・true：有効化する<br>・false：無効化する | false |  |  |
|  |  | name | - | - | MyBatisメトリクス名 | MyBatisメトリクス名 | mybatis.query |  |  |

#### メトリクスログの設定

メトリクスログの設定で使用するプロパティについては設定ファイル（application.yml）に設定する。

設定項目を以下に示す。

| プロパティ名称 | プロパティ名称 | プロパティ名称 | プロパティ名称 | 必須 | 必須 | 設定値 | デフォルト値 | 備考 |  |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| yysk.metrics | yysk.metrics | yysk.metrics | - | - | - | - |  |  |  |
|  | logging | logging | - | - | メトリクスログ設定 | メトリクスログ設定 |  |  |  |
|  |  | enabled | - | - | ログ出力機能有効化フラグ<br>・true：有効化する<br>・false：無効化する | ログ出力機能有効化フラグ<br>・true：有効化する<br>・false：無効化する | false |  |  |
|  |  | step | - | - | ログ出力間隔 | ログ出力間隔 | 1m | 値+時間単位（s:秒、m:分、h:時間など）で指定すること。<br>詳細は<a href="https://spring.pleiades.io/spring-boot/reference/features/external-config.html#features.external-config.typesafe-configuration-properties.conversion.durations">Spring Boot公式ドキュメント</a>参照。 | 値+時間単位（s:秒、m:分、h:時間など）で指定すること。<br>詳細は<a href="https://spring.pleiades.io/spring-boot/reference/features/external-config.html#features.external-config.typesafe-configuration-properties.conversion.durations">Spring Boot公式ドキュメント</a>参照。 |

## 利用例

### CloudWatchメトリクスの設定

```
server:
  tomcat:
    mbeanregistory:
      enabled: true     # (1)
management:
  metrics:
    enable:
      all: false        # (2)
      system: true      # (3)
      process: true
      disk: true
      jvm: true
      tomcat: true
      hikaricp: true
  cloudwatch:
    metrics:
      export:
        enabled: true               # (4)
        namespace: ECS/SpringBoot   # (5)
        step: 1m                    # (6)
```

1)  Tomcatメトリクスを取得するため、MBean登録を有効化する。

2)  メトリクスを個別に有効化するため、デフォルトを無効化する。

3)  メトリクスを個別に有効化するため、メトリクスごとに有効化する。

4)  CloudWatchメトリクスを出力するため、有効化する。\
    ローカル開発環境プロファイルでは、無効化すること。

5)  CloudWatchメトリクスの名前空間を設定する。\
    この例では「ECS/SpringBoot」に集約するため、固定値を指定する。

6)  CloudWatchメトリクスの出力間隔を設定する。\
    値+時間単位（s:秒、m:分、h:時間など）で指定すること。

### ディメンション（共通タグ）の設定

```
yysk:
  metrics:
    common-tags:
      enabled: true     # (1)
      tags:             # (2)
        - key: TaskDefinitionFamily
          environment: ECS_TASKDEF_FAMILY
        - key: TaskId
          environment: ECS_TASK_ID
        - key: container_name
          environment: ECS_TASKDEF_CONTAINER_NAME
```

1)  ディメンション（共通タグ）の設定を有効化する。

2)  ディメンション（共通タグ）を追加・変更する場合、共通タグ名・値を取得する環境変数名のリストを指定する。\
    デフォルトのまま利用する場合は、設定しなくてよい。

### MyBatisメトリクスの設定

```
management:
  metrics:
    enable:
      mybatis: true         # (1)
yysk:
  metrics:
    mybatis:
      enabled: true         # (2)
      name: mybatis.query   # (3)
```

1)  MyBatisメトリクスを有効化する。

2)  MyBatisメトリクスの設定を有効化する。

3)  MyBatisメトリクスの名称を変更する場合、任意の名称を指定する。\
    (1)では、ここで指定した名称を指定すること。\
    デフォルトのまま利用する場合は、設定しなくてよい。

### メトリクスログの設定

```
yysk:
  metrics:
    logging:
      enabled: true     # (1)
      step: 1m          # (2)
```

1)  メトリクスログ出力の設定を有効化する。

2)  メトリクスログの出力間隔を設定する。\
    値+時間単位（s:秒、m:分、h:時間など）で指定すること。

## その他

### システム基盤とのインタフェース

#### S3バケットの作成

本機能は、GCログ等の転送先となるS3バケットを作成する必要がある。

GCログ等が蓄積されつづけるため、ライフサイクル設定等、適切な削除運用も考慮する必要がある。

#### OS環境変数

「[3.2.1](#os環境変数の設定)[OS環境変数の設定](#os環境変数の設定)」で定義したOS環境変数を、ECSタスク定義で設定する必要がある。S３バケット名やパスといった設定が必須の項目があるので注意すること。

### 利用するDBテーブル

なし。

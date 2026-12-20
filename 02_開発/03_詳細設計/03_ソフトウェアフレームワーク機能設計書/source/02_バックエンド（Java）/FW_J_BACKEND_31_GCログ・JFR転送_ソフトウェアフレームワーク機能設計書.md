# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_31：GCログ・JFR転送）

## 機能概要

### 概要

本機能は、Javaアプリケーションの障害解析に使用するGCログおよびJDK Flight Recorder（JFR）の記録を収集し、Amazon S3に転送して保管する機能を提供する。

Javaアプリケーションは、Amazon ECS（AWS Fargate）上で稼働する。コンテナ内のファイルはタスクの停止時に失われるため、障害解析に必要なGCログおよびJFR記録をコンテナ外のAmazon S3へ転送する。

本機能は、以下の仕組みで構成する。

- GCログの出力
  - JVMの起動オプションでGCログをファイルへ出力し、ローテーションを行う。
- JFR記録の取得
  - JVMの起動オプションでJFR記録を開始する。記録の開始タイミングおよび記録時間は、運用設計で定めた値を指定する。
- S3への転送
  - Spring の `@Scheduled` により定期的に、書き込みが完了したGCログおよび停止したJFR記録をAmazon S3へ転送し、転送に成功したローカルファイルを削除する。
  - アプリケーションの終了時には、残っているGCログおよびJFR記録をすべて転送する。

### API一覧

本機能は独自のAPIを提供しない。

- JVMの起動オプションは、ECSタスク定義の環境変数 `JAVA_TOOL_OPTIONS` で設定する（「システム基盤とのインタフェース」を参照）。
- 転送処理は、アプリケーション内部で自動的に実行する。設定値は「プロパティ／環境変数」を参照する。
- 内部処理の仕様は、「API仕様」の`DiagnosticsTransferService`を参照する。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| JVM標準のGCログ機能（-Xlog） | GCログをファイルへ出力し、サイズ単位でローテーションする。 |
| JDK Flight Recorder（jdk.jfr） | JFR記録の取得、停止状態の確認、ダンプ（ファイル出力）及びクローズを行う。 |
| java.nio.file（Java標準） | 転送対象ファイルの一覧取得、削除を行う。 |
| FW_J_BACKEND_14 オブジェクトストレージアクセス | Amazon S3へのファイルのアップロードを行う。 |
| FW_J_BACKEND_09 ロギング | 転送結果を監視ログとして出力する。 |
| FW_J_BACKEND_11 プロパティ管理 | 転送先、転送周期等の設定値を取得する。 |
| FW_J_BACKEND_25 UUID発行 | 起動単位を識別するIDを発行する。 |
| FW_J_BACKEND_26 システム時刻取得 | 転送日時の取得に利用する。 |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

```mermaid
flowchart LR

    classDef lib fill:#D9D9D9,stroke:#000000,color:#000000
    classDef impl fill:#FFC000,stroke:#000000,color:#000000
    classDef biz fill:#A9D18E,stroke:#000000,color:#000000


    subgraph MAIN[" "]
        direction LR
        subgraph jvm["JVM起動オプション"]
            GCOPT["-Xlog:gc*（GCログ出力）"]:::lib
            JFROPT["-XX:StartFlightRecording（JFR記録開始）"]:::lib
        end
        subgraph jdk["JDK（jdk.jfr）"]
            FR["FlightRecorder / Recording"]:::lib
        end
        subgraph fw["ソフトウェアフレームワーク"]
            SCH["DiagnosticsTransferScheduler"]:::impl
            SVC["DiagnosticsTransferService"]:::impl
        end
        subgraph objstore["FW_J_BACKEND_14 オブジェクトストレージアクセス"]
            OSA["ObjectStorageAccessor"]:::impl
        end
        LOCAL[("/tmp/kenpoapp/jvm-diag")]:::lib
        S3[("S3")]:::lib

        GCOPT --> LOCAL
        JFROPT --> FR
        SCH --> SVC
        SVC --> LOCAL
        SVC --> FR
        SVC --> OSA
        OSA --> S3
    end

    subgraph LEGEND["凡例"]
        direction LR
        L1["ソフトウェアフレームワーク（ライブラリ利用）"]:::lib
        L2["ソフトウェアフレームワーク（実装）"]:::impl
        L3["業務コンポーネント（実装）"]:::biz
    end

    MAIN ~~~ LEGEND
    classDef invisible fill:transparent,stroke:transparent,color:transparent;
    class MAIN invisible

```

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.diagnostics | DiagnosticsTransferScheduler | `@Scheduled`により、定期的に転送処理を起動する。 |
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.diagnostics | DiagnosticsTransferService | GCログ及びJFR記録の収集、S3への転送、転送後のローカルファイルの削除を行う。 |
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.diagnostics | DiagnosticsTransferProperties | `kenpoapp.diagnostics-transfer` 配下の設定値を保持する（@ConfigurationProperties）。 |
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.objectstorage | ObjectStorageAccessor | S3へファイルをアップロードする（FW_J_BACKEND_14）。 |
| jdk.jfr | FlightRecorder、Recording | 実行中のJFR記録の取得、ダンプ、停止、クローズを行うJDK標準のAPI。 |

### 実現方式

#### 出力先ディレクトリとファイル構成

JVMの出力先は、一時ファイル用の専用領域（FW_J_BACKEND_33）とは別の、以下のディレクトリとする。

| パス | 内容 | 出力元 |
| --- | --- | --- |
| /tmp/kenpoapp/jvm-diag/gc/gc.log | 出力中のGCログ | JVM |
| /tmp/kenpoapp/jvm-diag/gc/gc.log.N（N は 0 以上の整数） | ローテーション済みのGCログ | JVM |
| /tmp/kenpoapp/jvm-diag/jfr/*.jfr | 停止したJFR記録をダンプしたファイル | 本機能 |

- JVMはGCログの出力先ディレクトリを作成しないため、Dockerfileでディレクトリを作成しておく。
- 本ディレクトリは「FW_J_BACKEND_33 ローカルファイルアクセス」の定期削除の対象外とする。本機能の転送処理が転送後に削除する。

#### JVM起動オプション

JVMの起動オプションは、ECSタスク定義の環境変数 `JAVA_TOOL_OPTIONS` で設定する。`JAVA_TOOL_OPTIONS` は「FW_J_BACKEND_27 分散トレーシング」のJava Agent指定（`-javaagent`）と同じ変数であるため、両方の値をスペース区切りで1つの値に含める。

```text
-Xlog:gc*:file=/tmp/kenpoapp/jvm-diag/gc/gc.log:time,uptime,level,tags:filecount=5,filesize=20M
-XX:StartFlightRecording=name=kenpoapp,settings=default,disk=true,maxsize=200M
```

| オプション | 説明 |
| --- | --- |
| -Xlog:gc*:file=... | GCに関するログを、指定したファイルへ出力する。ファイルサイズ（filesize）に達すると、ローテーションを行う。 |
| filecount=5 / filesize=20M | ローテーション世代数とファイル1本あたりのサイズ上限。運用設計で負荷に応じて定める。 |
| -XX:StartFlightRecording | JFR記録を開始する。`disk=true`によりディスクに記録データを保持する。 |
| settings | 記録の設定。通常は `default`、性能調査時のみ `profile` を指定する。 |
| maxsize | JFR記録データの上限サイズ。上限を超えると古いデータから破棄される。 |
| delay / duration（任意） | 記録の開始までの待機時間、記録時間。運用設計で定めたタイミングで記録する場合に指定する。指定しない場合は起動直後から記録し続ける。 |

※JFRの`destination`（出力先ファイル）と`dumponexit`は指定しない。記録は本機能が`jdk.jfr`のAPIを通じて停止後にダンプする。

#### 起動時の動作

1. 機能の有効化
   - プロパティ `kenpoapp.diagnostics-transfer.enabled` が false の場合、転送機能は動作しない。定期転送（DiagnosticsTransferScheduler）及び終了時の転送は実行しない。
   - クラウド環境では、環境変数 `KENPOAPP_DIAGNOSTICS_TRANSFER_ENABLED=true` で有効化する。

2. 起動時の設定検証
   - `enabled` が true の場合、アプリケーションの起動時に `bucket` と `base-path` が設定されていることを検証する。いずれかが未設定の場合は、アプリケーションの起動を失敗させる。

3. 定期転送の開始
   - `enabled` が true の場合、アプリケーションの起動後、`initial-delay` の経過後に最初の定期転送を実行する。
   - 以降は、前回の転送完了から `fixed-delay` の間隔で実行する。

4. GCログ及びJFR記録の出力
   - GCログ及びJFR記録の出力は、JVMの起動オプション（「JVM起動オプション」を参照）により、転送機能の有効／無効に関係なく JVM 起動時から行われる。
   - `enabled` が false の場合、出力されたファイルは転送されず、ローカルに残る。ECSタスクの停止時に失われるため、JVM起動オプションと転送機能の有効化は、同じ環境で揃えて設定する。

5. 終了時の転送
   - `enabled` が true の場合のみ、アプリケーションの終了時に全件の転送（「終了時の転送」を参照）を実行する。

#### GCログの転送

1. 転送対象
   - `gc/`配下のうち、ファイル名が`gc.log.N`（ローテーション済み）のものを対象とする。ローテーション済みのファイルは、JVMによる書き込みが完了している。
   - 出力中の`gc.log`は、定期転送の対象としない。アプリケーション終了時の転送で対象とする。

2. 転送先のS3キー
   - `{base-path}/{起動単位ID}/gc/{ファイル名}-{転送日時（yyyyMMddHHmmss）}`
   - 起動単位IDは、起動日時（yyyyMMddHHmmss）とUUIDを連結した値とする。プロセスの起動ごとに1回発行する。
   - 転送日時を付与することで、ローテーションにより同じファイル名が再利用された場合も、キーが重複しないようにする。

3. 削除
   - 転送に成功したローカルファイルは削除する（`delete-after-upload`がtrueの場合）。
   - 転送に失敗した場合は削除せず、次回の周期で再試行する。

4. 欠損の防止
   - ローテーションにより古いGCログは上書きされる。転送周期は、ローテーションの発生間隔より短くなるよう、運用設計で定める。

#### JFR記録の転送

1. 転送対象
   - `jdk.jfr`のAPIで、実行中の記録（Recording）の一覧を取得する。
   - 状態が停止（STOPPED）になった記録を対象とする。記録時間の満了などにより、記録が停止したものが該当する。

2. 処理
   - 対象の記録を`jfr/`配下にダンプ（`Recording.dump`）する。
   - ダンプしたファイルを、GCログと同じ規則でS3へ転送する（キーの`gc/`は`jfr/`とする）。
   - 転送成功後、記録をクローズ（`Recording.close`）する。クローズ後は同じ記録を再度転送しない。

3. 記録中の転送
   - 記録中（RUNNING）のJFR記録は、定期転送の対象としない。記録途中のファイルは不完全なため、転送対象は停止後の記録とする。
   - 長時間の記録が必要な場合は、運用設計で記録時間を分割して開始する。

#### 終了時の転送

- アプリケーションの終了処理（`@PreDestroy`）で、以下をすべて転送する。
  - `gc/`配下のすべてのGCログ（出力中の`gc.log`を含む）
  - 状態が実行中（RUNNING）又は停止（STOPPED）のJFR記録。実行中の記録は停止してからダンプする。
- 出力中の`gc.log`は書き込み途中のため、末尾の行が欠ける場合がある。これは許容する。
- 終了時の転送は、ECSタスクの停止猶予時間（stopTimeout）内に完了する必要がある。転送に要する時間を考慮して、stopTimeoutを設定する（「システム基盤とのインタフェース」を参照）。

#### 排他と失敗時の扱い

- 定期転送と終了時の転送が同時に実行されないよう、排他制御を行う。
- 転送に失敗した場合は、監視ログ（WARN又はERROR）を出力する。アプリケーションの処理は中断しない。
- 監視ログは、「FW_J_BACKEND_09 ロギング」の監視ログとして出力する。

#### 処理の全体像

定期転送の処理シーケンスを以下に示す。

```mermaid
sequenceDiagram
    participant Sch as DiagnosticsTransferScheduler
    participant Svc as DiagnosticsTransferService
    participant Loc as ローカルの出力先
    participant FR as JFR FlightRecorder
    participant OSA as ObjectStorageAccessor
    participant S3

    Sch->>Svc: transferPendingDiagnostics
    activate Svc
    loop ローテーション済みのGCログ
        Svc->>Loc: 対象ファイルを一覧取得
        Svc->>OSA: uploadFile（バケット、キー、ファイルパス）
        OSA->>S3: アップロード
        Svc->>Loc: 転送成功後にファイルを削除
    end
    loop 停止したJFR記録
        Svc->>FR: dump（jfr配下へ出力）
        Svc->>OSA: uploadFile（バケット、キー、ファイルパス）
        OSA->>S3: アップロード
        Svc->>FR: close
    end
    deactivate Svc
```

## 機能詳細

### API仕様

本機能は独自の公開APIを提供しない。内部で以下の処理を行う。

#### 転送処理

##### DiagnosticsTransferService.transferPendingDiagnostics()メソッド

###### 事前条件

- プロパティ `kenpoapp.diagnostics-transfer.enabled` が true であること。

###### 入力情報

なし。

###### 出力情報

なし。

###### 処理ロジック

1. ローテーション済みのGCログの転送\
    `gc/`配下のローテーション済みGCログを、S3へ転送する。転送に成功したファイルを削除する。

2. 停止したJFR記録の転送\
    状態が停止（STOPPED）のJFR記録をダンプし、S3へ転送する。転送後、記録をクローズする。

###### 例外

本メソッドから例外はスローしない。転送に失敗した場合は、監視ログを出力して次回の周期で再試行する。

##### DiagnosticsTransferService.transferAllDiagnostics()メソッド

###### 事前条件

- プロパティ `kenpoapp.diagnostics-transfer.enabled` が true であること。

###### 入力情報

なし。

###### 出力情報

なし。

###### 処理ロジック

1. 排他の取得\
    定期転送と同時に実行されないよう、排他を取得する。

2. GCログの転送\
    `gc/`配下のすべてのGCログ（出力中の`gc.log`を含む）を、S3へ転送する。

3. JFR記録の転送\
    状態が実行中（RUNNING）の記録を停止し、停止（STOPPED）になった記録をすべてダンプして、S3へ転送する。

4. 排他の解放\
    処理の完了後、排他を解放する。

###### 例外

本メソッドから例外はスローしない。転送に失敗した場合は、監視ログを出力する。

## プロパティ／環境変数

本機能で使用するプロパティについて、「FW_J_BACKEND_11 プロパティ管理」の機能を利用し、Spring Bootのプロパティにより設定する。
転送先のバケット名は環境ごとに異なるため、FW_J_BACKEND_11の方針に従い管理し、プロパティとして取得する。

設定項目を以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| kenpoapp.diagnostics-transfer.enabled | - | true/false | false | 転送機能の有効化。クラウド環境では環境変数 `KENPOAPP_DIAGNOSTICS_TRANSFER_ENABLED=true` で有効化する。ローカル環境では無効とする。 |
| kenpoapp.diagnostics-transfer.bucket | ○（有効時） | バケット名 | なし | 転送先のS3バケット名。FW_J_BACKEND_11の機能により取得する。 |
| kenpoapp.diagnostics-transfer.base-path | ○（有効時） | キーのプレフィックス（例：`kenpoapp/sample-ap`） | なし | 転送先のS3キーの先頭部分。 |
| kenpoapp.diagnostics-transfer.local-dir | - | ディレクトリパス | /tmp/kenpoapp/jvm-diag | JVMの起動オプションの出力先と一致させること。 |
| kenpoapp.diagnostics-transfer.initial-delay | - | Duration（例：PT5M） | PT5M | 起動後、最初の転送までの待機時間。 |
| kenpoapp.diagnostics-transfer.fixed-delay | - | Duration（例：PT10M） | PT10M | 定期転送の実行間隔（前回の転送完了からの間隔）。 |
| kenpoapp.diagnostics-transfer.delete-after-upload | - | true/false | true | 転送成功後にローカルファイルを削除するかどうか。 |

application.ymlの設定例を以下に示す。

```yaml
kenpoapp:
  diagnostics-transfer:
    enabled: false
    bucket: # 転送先のS3バケット名（環境ごとにパラメータストアから取得する）
    base-path: kenpoapp/sample-ap
    local-dir: /tmp/kenpoapp/jvm-diag
    initial-delay: PT5M
    fixed-delay: PT10M
    delete-after-upload: true
```

## 利用例

### JVM起動オプションの設定

ECSタスク定義の環境変数に、以下のように`JAVA_TOOL_OPTIONS`を設定する。`-javaagent`の指定（FW_J_BACKEND_27）と併記する場合は、スペース区切りで1つの値とする。

```text
JAVA_TOOL_OPTIONS=-javaagent:/opt/aws-opentelemetry-agent.jar -Xlog:gc*:file=/tmp/kenpoapp/jvm-diag/gc/gc.log:time,uptime,level,tags:filecount=5,filesize=20M -XX:StartFlightRecording=name=kenpoapp,settings=default,disk=true,maxsize=200M
```

### 転送機能の有効化

クラウド環境の環境変数に、以下を設定する。

```text
KENPOAPP_DIAGNOSTICS_TRANSFER_ENABLED=true
KENPOAPP_DIAGNOSTICS_TRANSFER_BASE_PATH=kenpoapp/sample-ap
```

## その他

### システム基盤とのインタフェース

#### Dockerfileの設定

GCログの出力先ディレクトリを、JVMの起動前に作成する。

```dockerfile
RUN mkdir -p /tmp/kenpoapp/jvm-diag/gc /tmp/kenpoapp/jvm-diag/jfr
```

#### ECSタスク定義の設定

- 環境変数 `JAVA_TOOL_OPTIONS` に、JVMの起動オプションを設定する（利用例を参照）。
- stopTimeout（タスク停止時の猶予時間）を、終了時の転送に要する時間を考慮して設定する。
- ECSタスクロールに、転送先バケットへの書き込み権限（`s3:PutObject`）を付与する。権限は、転送先のキーのプレフィックスに限定する。

#### S3の保管設定

- 転送されたファイルの保管期間及びライフサイクルルールは、運用設計で定める。
- GCログ及びJFR記録には、アプリケーションの内部情報が含まれるため、バケットの閲覧権限は必要な範囲に限定する。

### 利用するDBテーブル

なし。

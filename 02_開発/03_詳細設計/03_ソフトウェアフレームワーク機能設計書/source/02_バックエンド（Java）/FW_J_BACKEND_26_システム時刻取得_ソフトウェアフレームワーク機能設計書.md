# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_26：システム時刻取得）

## 機能概要

### 概要

システム日時およびシステム日付を取得する機能を提供する。\
また、コマンドライン引数又はOSの環境変数にシステム日時を設定することで、テスト時にシステム日時を変更することを可能とする。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| システム日時取得 | SystemDate.now()メソッド | サーバのシステム日時を取得する。<br>外部パラメータでシステム日時の設定がある場合は設定値の日付部分を取得する。 |
| システム日付取得 | SystemDate.today()メソッド | サーバのシステム日付を取得する。<br>外部パラメータでシステム日時の設定がある場合は設定値の日付部分を取得する。 |
| 時間の差分取得 | SystemDateUtils.calcElapsedTimeByMilliSeconds(Temporal startDateTime, Temporal endDateTime)メソッド | 引数の開始時間と終了時間の差分を取得する。戻り値はミリ秒。 |
| UNIX時間の差分取得 | SystemDateUtils.calcElapsedTimeByMilliSeconds(long startTime, long endTime)メソッド | UNIX時間に対して、開始時間と終了時間の差分を取得する。戻り値はミリ秒。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。\
システム日時の取得には、Java標準のAPIであるDate and Time APIを使用する。

| ライブラリ名 | 説明 |
| --- | --- |
| Java Date and Time API | Java標準の日付と日時を扱うAPI |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

```mermaid
flowchart LR
    classDef biz fill:#A9D18E,stroke:#000000,color:#000000
    classDef fw fill:#FFC000,stroke:#000000,color:#000000
    classDef libUse fill:#D9D9D9,stroke:#000000,color:#000000

    subgraph MAIN[" "]
        subgraph BIZ["業務ロジック"]
            CFG["（Config）"]:::biz
            SVC["（Service）"]:::biz
        end
        subgraph FW["ソフトウェアフレームワーク機能"]
            SDC["SystemDateConfig"]:::fw
            SDCP["SystemDateConfigurationProperties"]:::fw
            DSD["DefaultSystemDate"]:::fw
            SD["SystemDate"]:::fw
            APP["application.yml"]:::fw
            SDU["SystemDateUtils"]:::fw
        end
        CFG --> SDC
        SVC --> SD
        SDC --> SDCP
        APP --> SDCP
        SDC --> DSD
        DSD --> SD
    end
    subgraph LEG["凡例"]
        L1["ソフトウェアフレームワーク（ライブラリ利用）"]:::libUse
        L2["ソフトウェアフレームワーク（実装）"]:::fw
        L3["業務コンポーネント（実装）"]:::biz
        L1 ~~~ L2 ~~~ L3
    end
    MAIN ~~~ LEG

    classDef invisible fill:transparent,stroke:transparent,color:transparent;
    class MAIN invisible

```

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.systemdate | SystemDate | システム日時取得機能 |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.systemdate | DefaultSystemDate | SystemDateの実装クラス |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.systemdate.config | SystemDateConfig | 本機能のコンフィグクラス |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.systemdate.config | SystemDateConfigurationProperties | 設定ファイルの読み込みクラス |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.util | SystemDateUtils | システム日時利用時のユーティリティクラス |

### 実現方式

java実行時に設定可能なインタフェースを準備することで、サーバのシステム日時に依存しないシステム日時を取得できる機能を提供する。

テストの実施条件により、現在日時と異なるテスト日時を設定したい場合、外部のパラメータで設定されたシステム日時を返却できるようにする。\
SystemDateによるシステム日時取得処理では、外部のパラメータとして、以下のいずれかの方法で、kenpoapp.systemdateプロパティが設定されている場合は当該設定値を返却し、未設定の場合は、サーバのシステムの現在日時を取得し返却する。

| 設定方法 | 説明 |
| --- | --- |
| application.yml | Spring Bootの設定ファイル |
| Command Line Arguments | Spring Bootアプリケーション起動時のコマンドライン引数 |
| Environment Variable | OSの環境変数（KENPOAPP_SYSTEMDATE環境変数） |

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### SystemDateインタフェース

本インタフェースで提供するメソッドの詳細について本項以降で示す。

##### SystemDate.now()メソッド

###### 事前条件

なし

###### 入力情報

なし

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| システム日時 | \- | LocalDateTime | タイムゾーン情報を除去したシステム日時 |

###### 処理ロジック

1. システム日時の返却

    外部パラメータが設定されていれば外部パラメータの設定値、未設定の場合はサーバのシステム日時を返却する。

###### 例外

- SystemException

  - 外部パラメータがLocalDateTimeのparseに変換失敗したときに発生する。

##### SystemDate.today()メソッド

###### 事前条件

なし

###### 入力情報

なし

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| システム日付 | \- | LocalDate | システム日付 |

###### 処理ロジック

1. システム日付の返却

    外部パラメータが設定されていれば外部パラメータの設定値から時分を除いた日付、未設定の場合はサーバのシステム日付を返却する。

###### 例外

- SystemException

  - 外部パラメータがLocalDateのparseに変換失敗したときに発生する。

#### SystemDateUtilsクラス

処理時間のログ出力のため処理時間の計測を支援等、システム日時に関連したユーティリティを提供するクラスで、通常は、ソフトウェアフレームワーク内での利用を目的としているが、業務アプリケーション内での特定の時間計測にも利用できる。

本クラスで提供するメソッドの詳細について本項以降で示す。

##### SystemDateUtils.calcElapsedTimeByMilliSeconds(Temporal startDateTime, Temporal endDateTime)メソッド

###### 事前条件

なし

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 開始日時 | startDateTime | Temporal | \- |
| 終了日時 | endDateTime | Temporal | \- |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 処理時間 | \- | double | ミリ秒小数点第三位の精度 |

###### 処理ロジック

1. 引数の開始日時と終了日時の差を取得する。

2. 小数点第三位の精度を持つミリ秒の表現に変換して返却する。

###### 例外

なし

##### SystemDateUtils.calcElapsedTimeByMilliSeconds(long startTime, long endTime)メソッド

###### 事前条件

なし

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 開始UNIX時間 | startTime | long | \- |
| 終了UNIX時間 | endTime | long | \- |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 処理時間 | \- | double | ミリ秒小数点第三位の精度 |

###### 処理ロジック

1. 引数の開始UNIX時間と終了UNIX時間の差を取得する。

2. 小数点第三位の精度を持つミリ秒の表現に変換して返却する。

###### 例外

なし

### プロパティ／環境変数

本機能で使用するプロパティは、環境変数やコマンド引数にて設定したときに値が設定される。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| kenpoapp.systemdate | - | - | 現在日時 | テスト日時を設定したい場合に使用する。<br>環境変数やコマンド引数で指定した値が設定される。 |

## 利用例

### pom.xml

本機能を利用するためには、以下の依存関係の設定が必要である。

```xml
<dependencies>
    <dependency>
        <groupId>jp.or.kyoukaikenpo.kenpoapp</groupId>
        <artifactId>kenpoapp-fw-common</artifactId>
    </dependency>
</dependencies>
```

### テスト用システム日時の設定

テスト実施等でシステム日時を変更したい場合には、コマンドライン引数又はOSの環境変数に変更したいシステム日時を設定することで、設定日時をシステム日時として返却できるようにする。\
コマンドライン引数及びOSの環境変数にシステム日時の設定がない場合は、直接サーバのシステム日時（日本標準時）を取得して返却する。\
なお、コマンドライン引数とOSの環境変数の双方が設定されている場合は、コマンドライン引数の値が優先される。

#### コマンドライン引数での設定

コマンドライン引数からシステム日時を設定する場合の設定例を以下に示す。

```bash
$ mvn spring-boot:run -Dkenpoapp.systemdate="2020-12-31T23:59:59.123"
```

#### OSの環境変数での設定

OSの環境変数からシステム日時を設定する場合の設定例を以下に示す。

※例はLinuxでの設定例

```bash
$ export KENPOAPP_SYSTEMDATE="2020-12-31T23:59:59.123"
$ mvn spring-boot:run
```

### システム日時の取得

システム日時取得の利用例を以下に示す。

業務開発者は、サーバのシステム日時を取得する場合、必ず本機能を利用して取得を行うこと。なお、業務開発者がDate and Time API等Java標準のAPIからサーバのシステム日時を直接取得することは禁止する。

```java
import jp.or.kyoukaikenpo.kenpoapp.fw.common.systemdate.SystemDate;
import java.time.LocalDate;
import java.time.LocalDateTime;

@Component
@RequiredArgsConstructor
public class SampleService {
    // omitted

    // SystemDateをDI（コンストラクタインジェクション）
    private final SystemDate systemDate;

    private void sample(…){
        // システム日時を取得
        LocalDateTime localDateTime = systemDate.now();

        // システム日付を取得
        LocalDate localDate = systemDate.today();
        // omitted
    }
}
```

取得したサーバのシステム日時を操作（文字列変換等）する場合については、Date and Time API等Java標準のAPIを使用して操作を行うこと。

取得したサーバのシステム日時を操作する例を以下に示す。

```java
import jp.or.kyoukaikenpo.kenpoapp.fw.common.systemdate.SystemDate;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.time.temporal.ChronoUnit;

@Component
@RequiredArgsConstructor
public class MyService {
    // omitted

    // SystemDateをDI（コンストラクタインジェクション）
    private final SystemDate systemDate;

    private void sample(…){

        LocalDateTime nowTime = systemDate.now();

        //日時の文字列変換（※yyyy/MM/dd形式に変換）
        DateTimeFormatter formatter = DateTimeFormatter.ofPattern("yyyy/MM/dd");
        String formattedNowTime = nowTime.format(formatter);

        //日時の加減算（※1か月後の取得）
        LocalDateTime nextMonth = nowTime.plusMonths(1);

        //日時の比較（※秒単位）
        LocalDateTime compareTime = systemDate.now();
        long difference = ChronoUnit.SECONDS.between(nowTime, compareTime);

        // omitted
    }
}
```

## その他

### システム基盤とのインタフェース

本機能は、アプリケーションの実行環境であるOSのタイムゾーンに依存して日時情報が返却される。

Linuxの場合、通常、TZ環境変数を"Asia/Tokyo"に指定することで、日本のタイムゾーンで取得できる。

クラウド環境上では、ECSやAWS Batchといったコンテナ上で起動することを想定しているため、システム基盤開発者と連携し、ECSのタスク定義での環境変数、AWS Batchのジョブ環境変数を設定する必要がある。

### 利用するDBテーブル

なし。

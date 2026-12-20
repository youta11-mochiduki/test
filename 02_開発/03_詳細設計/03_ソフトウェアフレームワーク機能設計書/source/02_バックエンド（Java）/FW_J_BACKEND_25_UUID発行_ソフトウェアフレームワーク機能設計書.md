# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_25：UUID発行）

## 機能概要

### 概要

UUIDを発行する機能を提供する。

UUIDは業務で一意なIDが必要な場合（例：処理の相関ID）に利用する。\
UUIDには、ランダムなバージョン4と、時刻順に並ぶバージョン7がある。DBで管理する識別子（主キーなど）には、バージョン7の利用を推奨する。

UUID（バージョン7）の生成方法は以下の2通りがあり、目的に応じて使い分けること。

- 本機能のJava API（`Uuid#getUuidV7()`）で生成する方法
- PostgreSQLの関数`uuidv7()`で生成する方法（PostgreSQL 18以降で利用可能）

なお、採用するJava（JDK 25）の標準APIはUUID（バージョン7）に対応していないため、本機能では外部ライブラリ（java-uuid-generator）を使用する。

### 前提条件

なし。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| Uuidの登録 | UuidConfig#uuid() | Uuidのインスタンス（Springの管理Bean）を登録する。詳細は「[UuidConfig. uuid ()メソッド](#uuidconfig-uuid-メソッド)」を参照。 |
| UUID（バージョン4）の取得 | Uuid#getUuid() | UUID（バージョン4）を取得する。詳細は「[Uuid. getUuid ()メソッド](#uuid-getuuid-メソッド)」を参照。 |
| UUID（バージョン7）の取得 | Uuid#getUuidV7() | UUID（バージョン7）を取得する。詳細は「[Uuid. getUuidV7 ()メソッド](#uuid-getuuidv7-メソッド)」を参照。 |

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | java.util.UUID（JDK標準） | UUID（バージョン4）を生成する。`UUID.randomUUID()`を利用する。 |
| 2 | com.fasterxml.uuid:java-uuid-generator | UUID（バージョン7）を生成する。`Generators.timeBasedEpochGenerator()`を利用する。 |

### コンポーネント構成

#### コンポーネント図

本機能を構成する主要コンポーネントとその関連を以下に示す。

```mermaid
flowchart LR
    classDef lib fill:#D9D9D9,stroke:#666666
    classDef fw fill:#FFC000,stroke:#666666
    classDef biz fill:#A9D18E,stroke:#666666

    subgraph main[" "]
        direction LR
        subgraph gyomu["業務コンポーネント"]
            BIZ["(ビジネスロジック)"]:::biz
        end

        subgraph fw["ソフトウェアフレームワーク"]
            UUID["Uuid"]:::fw
            DEFAULTUUID["DefaultUuid"]:::fw
            UUIDCONFIG["UuidConfig"]:::fw
        end
        subgraph jdk["java.util"]
            JDKUUID["UUID"]:::lib
        end
        subgraph fasterxml["com.fasterxml.uuid"]
            GENERATORS["Generators"]:::lib
        end

        BIZ --> UUID
        UUIDCONFIG --> DEFAULTUUID
        DEFAULTUUID --> UUID
        DEFAULTUUID --> JDKUUID
        DEFAULTUUID --> GENERATORS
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

#### コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| 業務PJ | ビジネスロジック | 業務PJで実装する業務の処理を行うクラス。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.<br>common.uuid | Uuid | UUID発行機能のインタフェース |
| jp.or.kyoukaikenpo.kenpoapp.fw.<br>common.uuid | DefaultUuid | UUID発行機能の実装クラス |
| jp.or.kyoukaikenpo.kenpoapp.fw.<br>common.uuid | UuidConfig | Uuidを登録する設定クラス。`DefaultUuid`を生成し、Springの管理Beanとして登録する |
| java.util | UUID | UUID（バージョン4）を生成するJDK標準のクラス |
| com.fasterxml.uuid | Generators | UUID（バージョン7）を生成するクラス（com.fasterxml.uuid:java-uuid-generator） |

### 実現方式

UUID（バージョン4）は、`java.util.UUID.randomUUID()`で生成する（ランダムなUUID）。生成した値は文字列（`toString()`）で返す。

UUID（バージョン7）は、`com.fasterxml.uuid:java-uuid-generator`の`Generators.timeBasedEpochGenerator().generate()`で生成する（時刻順に並ぶUUID）。生成した値は文字列で返す。

Uuidは、Springの管理Beanとして登録する。`UuidConfig`が`DefaultUuid`を生成して登録する。業務ロジックは、コンストラクタインジェクションで`Uuid`を受け取る。

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### UuidConfigクラス

UUID発行機能のインタフェース（`Uuid`）を登録する設定クラスである。

本クラスで提供するメソッドの詳細について本項以降で示す。

##### uuid ()メソッド

Uuidを登録する（Springの管理Beanを生成する）。

###### 事前条件

なし。

###### 入力情報

なし

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| UUID発行機能のインタフェース | - | Uuid | UUIDを発行するインタフェース。Springの管理Beanとして登録される。 |

###### 処理ロジック

1. Uuidの生成と登録\
    `DefaultUuid`を生成し、`Uuid`としてSpringの管理Beanに登録する。

###### 例外

なし

#### Uuidインタフェース

UUIDを発行するインタフェースである。実装クラスは`DefaultUuid`で、Springの管理Beanとして登録される。

本インタフェースで提供するメソッドの詳細について本項以降で示す。

##### getUuid ()メソッド

UUID（バージョン4）を取得する。

###### 事前条件

`Uuid`がSpringの管理Beanとして登録されていること（DIされていること）。

###### 入力情報

なし

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| UUID | - | String | UUID（バージョン4）。 |

###### 処理ロジック

1. UUIDの生成\
    `UUID.randomUUID()`でUUID（バージョン4）を生成し、文字列で返す。

###### 例外

なし

##### getUuidV7 ()メソッド

UUID（バージョン7）を取得する。

###### 事前条件

`Uuid`がSpringの管理Beanとして登録されていること（DIされていること）。

###### 入力情報

なし

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| UUID | - | String | UUID（バージョン7）。 |

###### 処理ロジック

1. UUIDの生成\
    `Generators.timeBasedEpochGenerator().generate()`でUUID（バージョン7）を生成し、文字列で返す。

###### 例外

なし

※確認事項：ライブラリ内部で例外（乱数源の取得失敗など）が発生した場合は、実行時例外（`RuntimeException`系）としてそのまま呼び出し元に送出する。フレームワーク共通の例外（`SystemException`など）への変換要否を確認する。

### プロパティ／環境変数

本機能で使用するプロパティはない。

## 利用例

本機能の利用例を以下に示す。

### 初期化処理（業務ロジックへのDI）

```java
package jp.or.kkh.yysk.sample.service;

import jp.or.kyoukaikenpo.kenpoapp.fw.common.uuid.Uuid;
import org.springframework.stereotype.Service;

// (1) 業務ロジックのクラス定義（Uuidをコンストラクタインジェクションで受け取る）
@Service
public class SampleService {

    private final Uuid uuid;

    // (2) 初期化処理（Springが登録済みのUuidを注入する）
    public SampleService(Uuid uuid) {
        this.uuid = uuid;
    }

    // (3) ビジネスロジックの実行
    public void execute() {

        // omitted

        // (4) UUID（バージョン4）の取得と出力
        System.out.println(uuid.getUuid());

        // (5) UUID（バージョン7）の取得（DBで管理するIDに利用する）
        String sampleId = uuid.getUuidV7();

        // omitted
    }
}
```

1. （1）業務ロジックのクラスに`@Service`を付与し、Uuidをコンストラクタで受け取る。
2. （2）Springが登録済みのUuidを、コンストラクタの引数に注入する。
3. （3）ビジネスロジックの実行処理。
4. （4）UUID（バージョン4）を取得して出力する。
5. （5）UUID（バージョン7）を取得する。DBの主キーなど、時刻順に並ぶIDが必要な場合に利用する。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

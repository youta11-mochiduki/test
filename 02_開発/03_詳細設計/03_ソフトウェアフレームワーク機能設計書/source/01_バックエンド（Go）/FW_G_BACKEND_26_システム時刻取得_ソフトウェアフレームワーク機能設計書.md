# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_26：システム時刻取得）

## 機能概要

### 概要

システム時刻（現在日時）を取得する機能を提供する。テスト時には固定の時刻を設定でき、時刻に依存する処理をテストできる。

### 前提条件

前提条件を以下に示す。

- 時刻は実行環境のロケーション（TZ環境変数）に従って扱う。
- 別のタイムゾーンの時刻が必要な場合は、業務側でGetNowSystemTimeの戻り値にtime.Time.In(time.LoadLocation(…))を適用して変換すること。
- 業務開発者は、システム時刻を取得する場合、必ず本機能を利用すること。time.Now()など標準ライブラリから直接現在時刻を取得してはならない（テスト用時刻が反映されないため）。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| Dateの生成 | NewDate() Date | Dateを生成する。詳細は「[NewDate](#newdate)」を参照。 |
| システム時刻の取得 | Date.GetNowSystemTime() time.Time | 現在のシステム時刻を取得する。テスト用時刻が設定されている場合は、その時刻を返す。詳細は「[Date.GetNowSystemTime](#dategetnowsystemtime)」を参照。 |
| テスト用時刻の設定 | Date.Reset(testTime string) | テスト用時刻を設定する。空文字を指定すると、テスト用時刻の設定を解除する。詳細は「[Date.Reset](#datereset)」を参照。 |
| テスト用時刻の取得元の設定 | Date.ResetFromConfig(getWithContainsFunc func(key string) (string, bool)) | テスト用時刻を取得するための関数（apconfig.Config.GetWithContainsメソッド）を設定する。詳細は「[Date.ResetFromConfig](#dateresetfromconfig)」を参照。 |
| テスト用時刻のパースエラーの取得 | Date.GetTestError() error | テスト用時刻のパースに失敗した場合のエラーを返す。詳細は「[Date.GetTestError](#dategettesterror)」を参照。 |

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | time | Go標準ライブラリ。システム時刻の取得、テスト用時刻のパース、フォーマットに使用する。 |

### コンポーネント構成

#### コンポーネント図

コンポーネントの相関図を以下に示す。

```mermaid
flowchart TB
    subgraph BL["業務ロジック"]
        direction TB
        Biz["ビジネスロジック"]:::struct
    end

    subgraph FW["ソフトウェアフレームワーク機能"]
        direction TB
        subgraph DATE["date"]
            direction TB
            DateIf["Date"]:::iface
            DefaultMgr["defaultSystemDateManager"]:::struct
        end
    end

    subgraph OTHERS["本機能以外のソフトウェアフレームワーク機能群"]
        direction TB
        AppCfg["apconfig"]:::struct
    end

    subgraph STD["標準ライブラリ"]
        direction TB
        TimePkg["time"]:::struct
    end

    subgraph LEG["凡例"]
        direction TB
        LIface["インタフェース"]:::iface
        LStruct["構造体"]:::struct
    end

    Biz --- DateIf
    DateIf --- DefaultMgr
    DefaultMgr --- AppCfg
    DefaultMgr --- TimePkg

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style DATE fill:#cce5ff,stroke:#000000
    style FW fill:#ffffff,stroke:#000000
    style BL fill:#ffffff,stroke:#000000
    style OTHERS fill:#ffffff,stroke:#000000
    style STD fill:#ffffff,stroke:#000000
    style LEG fill:#ffffff,stroke:#000000
```

date（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | Date | システム時刻取得のインタフェース。 |
| 3 | defaultSystemDateManager | Dateを実装する構造体。テスト用時刻を保持する。 |
| 4 | apconfig | テスト用時刻（Y00_TEST_TIME）を取得する（【[FW_G_BACKEND_11 プロパティ管理](./FW_G_BACKEND_11_プロパティ管理_ソフトウェアフレームワーク機能設計書.md)】を参照）。 |
| 5 | time | Go標準ライブラリ。時刻の取得、パース、フォーマットに使用する。 |

### 実現方式

#### テスト用時刻の動作

- テスト用時刻が設定されている場合、GetNowSystemTimeはその時刻を返す。
- Resetでテスト用時刻を設定すると、apconfig（プロパティ管理）からのテスト用時刻の取得は行わない。
- テスト用時刻のパースに失敗した場合、GetNowSystemTimeはゼロ値の時刻（0001年1月1日）を返す。パースのエラーはGetTestErrorで確認すること。

## 機能詳細

### API仕様

システム時刻取得のAPI仕様を以下に示す。

#### NewDate

Dateを生成する。

##### 事前条件

なし。

##### 入力情報

なし。

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| システム時刻取得 | Date | システム時刻を取得するインタフェース。 |

##### 処理ロジック

1. テスト用時刻を設定していないdefaultSystemDateManagerを生成し、Dateとして返す。

##### 例外

なし。

#### Date.GetNowSystemTime

現在のシステム時刻を取得する。

##### 事前条件

なし。

##### 入力情報

なし。

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| システム時刻 | time.Time | テスト用時刻が設定されている場合は、その時刻を返す。 |

##### 処理ロジック

1. Resetでテスト用時刻が設定されている場合は、その時刻を返す。
2. ResetFromConfigで関数が設定されている場合は、その関数でテスト用時刻（Y00_TEST_TIME）を取得する。値が設定されている場合は、その時刻を返す。
3. テスト用時刻が設定されていない場合は、time.Now()で取得した現在時刻を返す。

##### 例外

なし。テスト用時刻のパースに失敗した場合はゼロ値の時刻を返す（「[テスト用時刻の動作](#テスト用時刻の動作)」を参照）。

#### Date.Reset

テスト用時刻を設定する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| testTime | string | 要 | テスト用時刻。フォーマットは「2006/01/02 15:04:05」。空文字（""）を指定すると、テスト用時刻の設定を解除する。 |

##### 出力情報

なし。

##### 処理ロジック

1. 空文字の場合は、テスト用時刻の設定を解除する。
2. 空文字以外の場合は、テスト用時刻としてパースして保持する。以降、apconfigからのテスト用時刻の取得は行わない。

##### 例外

なし。パースに失敗した場合のエラーはGetTestErrorで取得する。

#### Date.ResetFromConfig

テスト用時刻を取得するための関数を設定する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| getWithContainsFunc | func(key string) (string, bool) | 要 | apconfig.Config.GetWithContainsメソッド。 |

##### 出力情報

なし。

##### 処理ロジック

1. 引数の関数を保持する。設定後は、この関数でテスト用時刻（Y00_TEST_TIME）を取得する。

##### 例外

なし。

#### Date.GetTestError

テスト用時刻のパースに失敗した場合のエラーを返す。

##### 事前条件

なし。

##### 入力情報

なし。

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | テスト用時刻のパースのエラー。パースに成功した場合、またはテスト用時刻が未設定の場合は、nilを返す。 |

##### 処理ロジック

1. テスト用時刻のパースで発生したエラーを返す。

##### 例外

なし。

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| Y00_TEST_TIME（テスト用時刻） | 不要 | テスト用の固定時刻。フォーマットは「2006/01/02 15:04:05」。 | 未設定（現在時刻を返す） | 取得元：AppConfig |

## 利用例

本機能の利用例を以下に示す。

取得したシステム時刻を操作（書式変換、加減算、比較等）する場合は、timeパッケージを使用する。

### 初期化処理

```golang
// 業務の初期化処理
func initBiz(ac component.ApplicationContext) {
    // omitted
    // (1) Dateを取得し、ビジネスロジックに渡す
    sample := NewSample(ac.GetDate())
    // omitted
}
```

- （1） ビジネスロジックの初期化時に、ApplicationContextからDateを取得し、ビジネスロジックに渡す。

### テストでの時刻の固定

```golang
// (1) テスト用の時刻を固定する
dt := ac.GetDate() // 業務ロジックに渡したものと同じDate
dt.Reset("2026/01/01 00:00:00")
now := dt.GetNowSystemTime() // 2026-01-01 00:00:00
```

- （1） テスト用時刻を設定する。テストの後は空文字を指定して解除する。テスト用時刻はDateの構造体ごとに保持するため、DateはApplicationContextから取得したものを利用すること。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

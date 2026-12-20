# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_25：UUID発行）

## 機能概要

### 概要

UUIDを発行する機能を提供する。

UUIDは業務で一意なIDが必要な場合（例：処理の相関ID）に利用する。

UUIDには、ランダムなバージョン4と、時刻順に並ぶバージョン7がある。DBで管理する識別子（主キーなど）には、バージョン7の利用を推奨する。

### 前提条件

なし。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| Uuidの生成 | NewUuid(config apconfig.Config) Uuid | Uuidを生成する。詳細は「[NewUuid](#newuuid)」を参照。 |
| UUID（バージョン4）の取得 | Uuid.GetUuid() string | UUID（バージョン4）を取得する。詳細は「[Uuid.GetUuid](#uuidgetuuid)」を参照。 |
| UUID（バージョン7）の取得 | Uuid.GetUuidV7() (string, error) | UUID（バージョン7）を取得する。詳細は「[Uuid.GetUuidV7](#uuidgetuuidv7)」を参照。 |

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No  | ライブラリ名           | 説明                         |
| --- | --- | --- |
| 1   | github.com/google/uuid | UUID（バージョン4・バージョン7）を生成する。バージョン7の生成にはv1.6.0以降が必要である。 |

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
        subgraph UUID["uuid"]
            direction TB
            Uuid["Uuid"]:::iface
            UuidImpl["uuidImpl"]:::struct
        end
    end

    subgraph OSS["OSS"]
        direction TB
        GoogleUuid["github.com/google/uuid"]:::struct
    end

    subgraph LEG["凡例"]
        direction TB
        LIface["インタフェース"]:::iface
        LStruct["構造体"]:::struct
    end

    Biz --- Uuid
    Uuid --- UuidImpl
    UuidImpl --- GoogleUuid

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style UUID fill:#cce5ff,stroke:#000000
    style FW fill:#ffffff,stroke:#000000
    style BL fill:#ffffff,stroke:#000000
    style OSS fill:#ffffff,stroke:#000000
    style LEG fill:#ffffff,stroke:#000000
```

uuid（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | Uuid | UUID発行機能のインタフェース。 |
| 3 | uuidImpl | UUID発行機能の構造体。 |
| 4 | github.com/google/uuid | UUIDを生成する。 |

### 実現方式

UUID（バージョン4）は、github.com/google/uuidのuuid.New()で生成する（ランダムなUUID）。

UUID（バージョン7）は、github.com/google/uuidのuuid.NewV7()で生成する（時刻順に並ぶUUID）。uuid.NewV7()はv1.6.0以降で利用できる。

テスト用UUID（Y00_TEST_UUID）が設定されている場合は、uuid.New()およびuuid.NewV7()を呼び出さず、その値を返す。GetUuidとGetUuidV7のどちらも同じ値を返す。

## 機能詳細

### API仕様

UUID発行機能のAPI仕様を以下に示す。

#### NewUuid

Uuidを生成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| config | apconfig.Config | 要 | 設定値。テスト用UUID（Y00_TEST_UUID）の取得に使用する。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| UUID発行機能のインタフェース | Uuid | UUIDを発行するインタフェース。 |

##### 処理ロジック

1. 引数の設定値を保持したuuidImplを生成し、Uuidとして返す。

##### 例外

なし。

#### Uuid.GetUuid

UUID（バージョン4）を取得する。

##### 事前条件

- NewUuidでUuidを生成していること。

##### 入力情報

なし。

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| UUID | string | UUID（バージョン4）。テスト用UUIDが設定されている場合は、その値を返す。 |

##### 処理ロジック

1. テスト用UUID（Y00_TEST_UUID）が設定されている場合は、その値を返す。
2. 設定されていない場合は、uuid.New()でUUID（バージョン4）を生成し、文字列で返す。

##### 例外

なし。

#### Uuid.GetUuidV7

UUID（バージョン7）を取得する。

##### 事前条件

- NewUuidでUuidを生成していること。

##### 入力情報

なし。

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| UUID | string | UUID（バージョン7）。テスト用UUIDが設定されている場合は、その値を返す。 |
| エラーオブジェクト | error | 「例外」を参照。正常の場合はnil。 |

##### 処理ロジック

1. テスト用UUID（Y00_TEST_UUID）が設定されている場合は、その値を返す。
2. 設定されていない場合は、uuid.NewV7()でUUID（バージョン7）を生成し、文字列で返す。

##### 例外

- 乱数の取得に失敗した場合はエラーを返す。

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| Y00_TEST_UUID（テスト用UUID） | 不要 | テスト用UUID。設定された場合は、そのUUIDを返す。 | 空文字（未設定の場合はランダムなUUIDを返す） | 取得元：AppConfig |

## 利用例

本機能の利用例を以下に示す。

### 初期化処理

```golang
// 業務の初期化処理
func initBiz(ac component.ApplicationContext, r *gin.Engine) {
    // omitted

    // (1) ビジネスロジックの作成
    sampleService := service.New(ac.GetUuid())

    // omitted
}
```

- （1） ビジネスロジックの初期化時に、ApplicationContextからUuidを取得し、ビジネスロジックに渡す。

### ビジネスロジックでの利用

```golang
package service

// (1) インポート
import (
    "fmt"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/uuid"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// ビジネスロジック構造体の定義
type sampleService struct {
    uuidApp uuid.Uuid
}

// (2) 初期化処理
func New(uuidApp uuid.Uuid) SampleService {
    return &sampleService{
        uuidApp: uuidApp,
    }
}

// (3) ビジネスロジックの実行
func (s *sampleService) Execute() (*entity.Sample, error) {

    // omitted

    // (4) UUIDの出力
    fmt.Println(s.uuidApp.GetUuid())

    // omitted
}
```

- （1） インポートするパッケージ。
- （2） ビジネスロジックの構造体の初期化処理。受け取ったUuidをフィールドに設定する。
- （3） ビジネスロジックの実行処理。
- （4） UUID（バージョン4）を取得して出力する。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

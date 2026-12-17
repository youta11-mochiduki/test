# ソフトウェアフレームワーク機能設計書（FW_G_COMMON_21：UUID発行）

## 機能概要

### 概要

UUIDを発行する機能を提供する。

### 前提条件

前提条件を以下に示す。

なし。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No  | ライブラリ名           | 説明                         |
| --- | --- | --- |
| 1   | github.com/google/uuid | UUIDの生成および検査をする。 |

### コンポーネント

#### コンポーネント図

コンポーネントの相関図を以下に示す。

![](images/uuid_component.png)

uuid（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | ビジネスロジック。<br>ビジネスロジックの構造体。ビジネスロジックの関数、フィールドを使用するため、ビジネスロジック毎に実装する。 |
| 2 | Uuid | UUID発行機能のインターフェイス。 |
| 3 | uuidImpl | UUID発行機能の構造体。 |
| 4 | github.com/google/uuid | UUIDの生成および検査をする。 |

## 機能詳細

### API仕様

UUID発行機能のAPI仕様を以下に示す。

| No  | メソッド名 | 関数説明         | 引数/戻値 | 型     | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1   | GetUuid    | UUIDを取得する。 | 引数      | \-     | \-         | \-   |
| 1   | GetUuid    | UUIDを取得する。 | 戻値      | string | UUID       | \-   |

### プロパティ

本機能で使用するプロパティを以下に示す。

| No | キー（論理名） | キー（物理名） | 概要 | デフォルト値 |
| --- | --- | --- | --- | --- |
| 1 | テストUUID | TEST_UUID | テスト用UUID。環境変数にセットされた場合、そのUUIDを返す。 | 空文字 |

## 使用例

使用例を以下に示す。

初期化処理

```golang
// 業務の初期化処理
func initBiz(ac component.ApplicationContext, r *gin.Engine) {
    // omitted

    // (1) ビジネスロジックの作成
    sampleService := service.New(ac.GetUuid())

    // omitted
}
```

- （1） ビジネスロジック初期化時に、componentからUUID発行機能を取得し、ビジネスロジック側で利用できる状態にする。

ビジネスロジック

```golang
package service

// (1) インポート
import (
    "fmt"
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/uuid"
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

// (3) 業務処理
func (s *sampleService)Execute() (*entity.Sample, error) {

    // omitted

    // (4) UUIDの出力
    fmt.Println(s.uuidApp.GetUuid())

    // omitted
}
```

- （1） インポートするパッケージ。
- （2） ビジネスロジック構造体の初期化処理、UUID発行機能を受け取りフィールドにセットする。
- （3） ビジネスロジックの実行処理。
- （4） UUIDの出力。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

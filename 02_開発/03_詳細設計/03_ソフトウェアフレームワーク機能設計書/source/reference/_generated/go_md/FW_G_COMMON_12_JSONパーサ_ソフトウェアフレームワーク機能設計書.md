# ソフトウェアフレームワーク機能設計書（FW_G_COMMON_12：JSONパーサ）

## 機能概要

### 概要

JSONデータに対し、パース処理を行う機構を提供する。

### 前提条件

なし。

### 利用ライブラリ

利用ライブラリを以下に示す。

<https://pkg.go.dev/encoding/json>

### コンポーネント

なし。

## 機能詳細

### API仕様

JSONパーサのAPI仕様を以下に示す。

- <https://pkg.go.dev/encoding/json>

### プロパティ

なし。

## 使用例

使用例を以下に示す。

ビジネスロジック

```golang
package service

// インポート（1）
import (
    "encoding/json"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// サービス構造体の定義
type sampleServiceImpl struct {
    
}

// 業務処理（2）
func (s *sampleServiceImpl)Execute() (*entity.Sample, error) {

    // ommited

    // JSONの設定データを読み込み（3）
    if err := json.Unmarshal(data, &cfg); err != nil {
        return nil, err
    }

    // ommited
}
```

- （1） インポートするパッケージ。
- （2） サービスの実行処理。
- （3） JSONデータをパースする処理。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

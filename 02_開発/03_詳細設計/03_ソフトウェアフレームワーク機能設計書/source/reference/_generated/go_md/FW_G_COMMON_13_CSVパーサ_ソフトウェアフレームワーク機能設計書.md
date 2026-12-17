# ソフトウェアフレームワーク機能設計書（FW_G_COMMON_13：CSVパーサ）

## 機能概要

### 概要

CSVデータに対し、パース処理を行う機構を提供する。

### 前提条件

なし。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | [pkg.go.dev/encoding/csv](https://pkg.go.dev/encoding/csv) | Go標準ライブラリを使用する。 |

### コンポーネント

なし。

## 機能詳細

### API仕様

CSVパーサのAPI仕様を以下に示す。

<https://pkg.go.dev/encoding/csv>

### プロパティ

なし。

## 使用例

使用例を以下に示す。

ビジネスロジック

```golang
package service

// インポート（1）
import (
    "encoding/csv"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// サービス構造体の定義
type sampleServiceImpl struct {
    
}

//業務処理（2）
func (s *sampleServiceImpl)Execute() (*entity.Sample, error) {

    // ommited

    // csv文字列を[][]stringに変換する（3）
    records, err := csv.NewReader(strings.NewReader(master.CHECKUP_MASTER_CSV)).ReadAll()
    if err != nil {
        return nil, err
    }

    // ommited
}
```

- （1） インポートするパッケージ。
- （2） サービスの実行処理。
- （3） CSVデータをパースする処理。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

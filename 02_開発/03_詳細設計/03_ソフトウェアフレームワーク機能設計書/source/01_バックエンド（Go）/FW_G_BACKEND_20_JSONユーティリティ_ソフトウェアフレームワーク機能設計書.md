# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_20：JSONユーティリティ）

## 機能概要

### 概要

JSONデータの変換（シリアライズ、デシリアライズ）を行う。本機能は独自のラッパーを持たず、標準ライブラリ `encoding/json` を各機能から直接利用する。

### 前提条件

なし。

### 利用ライブラリ

利用ライブラリを以下に示す。

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | encoding/json | Goの標準ライブラリ。JSONの変換を行う。 |

### コンポーネント

なし。

## 機能詳細

### API仕様

本機能は、NDJSON形式での出力を提供する。JSONの変換そのものは、`encoding/json` のAPIを直接利用する。主に次のAPIを用いる。

- `json.Marshal`、`json.Unmarshal`（データと JSON の相互変換）
- `json.NewDecoder`（ストリームからの読み込み）
- `json.NewEncoder`（ストリームへの書き出し）

APIの詳細は、<https://pkg.go.dev/encoding/json> を参照すること。

#### NDJSON出力

データを1件ずつ JSON に変換し、改行コードで区切って、NDJSON形式で出力する。

| 項目 | 内容 |
| --- | --- |
| 関数名 | WriteNDJSON |
| 引数 | out io.Writer：NDJSONを出力する先 |
| 引数 | data []T：変換対象のデータ |
| 引数 | lineSeparator LineSeparator：改行コード（LF、CR、CRLF のいずれか） |
| 戻値 | error：エラーオブジェクト |

- 各データを `json.Marshal` で JSON に変換し、行の区切りとして改行コードを挟んで、out に書き出す。最後のデータの後には、改行コードを付けない。
- out は本機能ではクローズしない。呼び出し側が、クローズを行うこと。
- JSONの生成または書き出しに失敗した場合は、エラーを返す。

### プロパティ

なし。

## 使用例

使用例を以下に示す。

ビジネスロジック

```golang
package service

// (1) インポート
import (
    "encoding/json"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// サービス構造体の定義
type sampleServiceImpl struct {
    
}

// (2) 業務処理
func (s *sampleServiceImpl)Execute() (*entity.Sample, error) {

    // ommited

    // (3) JSONの設定データを読み込み
    if err := json.Unmarshal(data, &cfg); err != nil {
        return nil, err
    }

    // ommited
}
```

- （1） インポートするパッケージ。
- （2） サービスの実行処理。
- （3） JSONデータをパースする処理。

NDJSON出力の例を以下に示す。

```golang
package service

// (1) インポート
import (
    "bytes"

    "kenpoapp-fw-go.git/pkg/json"
)

// (2) 業務処理
func (s *sampleServiceImpl) Export(items []entity.Sample) ([]byte, error) {
    var buf bytes.Buffer

    // (3) 出力先（buf）にデータを1件ずつNDJSON形式で出力する
    if err := json.WriteNDJSON(&buf, items, json.CRLF); err != nil {
        return nil, err
    }

    // (4) 出力先はクローズを行わない（本例ではbytes.Bufferのため不要）
    return buf.Bytes(), nil
}
```

- （1） インポートするパッケージ。
- （2） 業務処理。
- （3） データを改行コード（CRLF）で区切り、NDJSON形式で出力する。
- （4） 出力先は本機能ではクローズしないため、呼び出し側で行う。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

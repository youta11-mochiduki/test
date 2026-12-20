# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_20：JSONユーティリティ）

## 機能概要

### 概要

JSONデータの変換（シリアライズ、デシリアライズ）を行う機能を提供する。JSONの変換は、標準ライブラリ `encoding/json` を業務側から直接利用する。本機能は標準ライブラリで提供されない機能を独自のAPIとして提供する。

### 前提条件

なし。

### API一覧

本機能は、NDJSON形式での出力を提供する。本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| NDJSON出力 | WriteNDJSON\[T any\](out io.Writer, data \[\]T, lineSeparator LineSeparator) error | データを1件ずつJSONに変換し、改行コードで区切って、NDJSON形式で出力する。詳細は「[WriteNDJSON](#writendjson)」を参照。 |
| 改行コード | LineSeparator（定数LF、CR、CRLF） | WriteNDJSONで行の区切りに使用する改行コード。 |

JSONの変換そのものは、`encoding/json` のAPIを直接利用する。主に次のAPIを用いる。

- `json.Marshal`、`json.Unmarshal`（データとJSONの相互変換）
- `json.NewDecoder`（ストリームからの読み込み）
- `json.NewEncoder`（ストリームへの書き出し）

APIの詳細は、<https://pkg.go.dev/encoding/json> を参照すること。

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | encoding/json | Goの標準ライブラリ。JSONの変換を行う。 |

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
        subgraph JSONPKG["json"]
            direction TB
            JsonPkg["json（パッケージ）"]:::struct
        end
    end

    subgraph STD["標準ライブラリ"]
        direction TB
        EncJson["encoding/json"]:::struct
    end

    subgraph LEG["凡例"]
        direction TB
        LStruct["構造体"]:::struct
    end

    Biz --- JsonPkg
    Biz --- EncJson
    JsonPkg --- EncJson

    classDef struct fill:#ffffff,stroke:#000000
    style JSONPKG fill:#cce5ff,stroke:#000000
    style FW fill:#ffffff,stroke:#000000
    style BL fill:#ffffff,stroke:#000000
    style STD fill:#ffffff,stroke:#000000
    style LEG fill:#ffffff,stroke:#000000
```

json（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | json | JSONユーティリティのパッケージ。NDJSON出力（WriteNDJSON）と改行コードの定数（LineSeparator）を提供する。 |
| 3 | encoding/json | Goの標準ライブラリ。JSONの変換を行う。ビジネスロジックからも直接利用する。 |

### 実現方式

NDJSON出力は、各データを `json.Marshal` でJSONに変換し、改行コードで区切って書き出す。処理の流れは「[WriteNDJSON](#writendjson)」の処理ロジックを参照。

## 機能詳細

### API仕様

JSONユーティリティのAPI仕様を以下に示す。

#### WriteNDJSON

データを1件ずつJSONに変換し、改行コードで区切って、NDJSON形式で出力する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| out | io.Writer | 要 | NDJSONを出力する先。本機能ではクローズしない。 |
| data | \[\]T | 要 | 変換対象のデータ。Tは型パラメータ（`[T any]`）。 |
| lineSeparator | LineSeparator | 要 | 改行コード。定数 `json.LF`（\n）、`json.CR`（\r）、`json.CRLF`（\r\n）のいずれか。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | 「例外」を参照。 |

##### 処理ロジック

1. 各データを `json.Marshal` でJSONに変換する。
2. 行の区切りとして改行コードを挟んで、outに書き出す。最後のデータの後には、改行コードを付けない。

outは本機能ではクローズしない。呼び出し側がクローズを行うこと。

##### 例外

- JSONの生成または書き出しに失敗した場合は、エラーを返す。

### プロパティ／環境変数

なし。

## 利用例

本機能の利用例を以下に示す。

### JSONデータのパース

`encoding/json` を直接利用して、JSONデータをパースする例を以下に示す。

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

// (2) ビジネスロジックの実行
func (s *sampleServiceImpl) Execute() (*entity.Sample, error) {

    // omitted

    // (3) JSONの設定データを読み込む
    if err := json.Unmarshal(data, &cfg); err != nil {
        return nil, err
    }

    // omitted
}
```

- （1） パッケージをインポートする。
- （2） ビジネスロジックを実行する。
- （3） JSONデータをパースする。

### NDJSON出力

NDJSON出力の例を以下に示す。

```golang
package service

// (1) インポート
import (
    "bytes"

    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/json"
)

// (2) ビジネスロジックの実行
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

- （1） パッケージをインポートする。
- （2） ビジネスロジックを実行する。
- （3） データを改行コード（CRLF）で区切り、NDJSON形式で出力する。
- （4） 出力先は本機能ではクローズしないため、呼び出し側でクローズする。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

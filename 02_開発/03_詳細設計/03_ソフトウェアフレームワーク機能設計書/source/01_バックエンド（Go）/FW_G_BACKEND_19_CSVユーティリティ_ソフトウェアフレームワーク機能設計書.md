# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_19：CSVユーティリティ）

## 機能概要

### 概要

CSVデータに対し、読み込み（パース）および出力（書き込み）を行う機構を提供する。

### 前提条件

なし。

### API一覧

本機能は独自のAPIを提供しない。CSVの読み込みは`csv.Reader`、出力は`csv.Writer`を直接利用する。APIの詳細は「[API仕様](#api仕様)」を参照。

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | [pkg.go.dev/encoding/csv](https://pkg.go.dev/encoding/csv) | Go標準ライブラリを使用する。読み込みは`csv.Reader`、出力は`csv.Writer`を使用する。 |
| 2 | [pkg.go.dev/golang.org/x/text](https://pkg.go.dev/golang.org/x/text) | 文字コード（Shift_JIS）からUTF-8への変換に使用する。 |

### コンポーネント構成

なし。

### 実現方式

#### 設定項目

CSVの構造に関する設定項目を以下に示す。

| 項目 | 設定 | 本機能での値 |
| --- | --- | --- |
| 区切り文字 | `Reader.Comma`、`Writer.Comma` | カンマ（,）。既定値のまま使用する。 |
| 囲い文字（読み込み） | （設定項目なし） | `encoding/csv`の仕様に従い、ダブルクォーテーションで囲まれたフィールドを扱う。 |
| 囲い文字（出力） | （設定項目なし） | `encoding/csv`の既定に従い、区切り文字、改行、ダブルクォーテーションを含むフィールドのみ囲む。 |
| 改行コード（出力） | `Writer.UseCRLF` | LF（\n）とする。CRLF（\r\n）が必要な場合は、`w.UseCRLF = true`を指定する。 |
| 改行（読み込み） | （設定項目なし） | CRLFとLFのどちらも扱える。読み込んだフィールド内の改行（CR、LF）は、業務側で取り除く。 |
| 文字コード（読み込み） | （設定項目なし） | UTF-8以外のフィールドは、Shift_JISとみなしてUTF-8に変換する。`encoding/csv`は変換しないため、業務側で`golang.org/x/text`を使用して変換する（「[ビジネスロジック（読み込み：ファイルからのパース）](#ビジネスロジック読み込みファイルからのパース)」の`normalizeField`を参照）。 |
| ヘッダ行 | （設定項目なし） | 出力時は、先頭行にヘッダを書き込む。読み込み時は、先頭行（`records[0]`）をヘッダとして扱う。ヘッダの有無は、ビジネスロジックで判断する。 |
| フィールド数（読み込み） | `Reader.FieldsPerRecord` | 既定値（0）。先頭行のフィールド数に揃え、以降の行の列数が一致しない場合はエラーにする。 |

#### 行単位の読み込み

入力を1行ずつ分割して（例：`bufio.Scanner`）、行ごとに`csv.Reader`で読み込む場合（行単位のプロセッサ）は、次の設定とする。

- `Reader.LazyQuotes` は`true`とする。
- `Reader.FieldsPerRecord` は`-1`とし、列数の検査を行わない。

`csv.Reader.Read`は1レコードずつ読み込む関数であり、引用符で囲まれたフィールドの中の改行は、フィールドの一部として扱う（レコードの区切りにはならない）。改行を含むデータを扱えないのは、入力を行ごとに分割してから`csv.Reader`に渡す場合だけである。

1行ずつ読み込む方式では、引用符で囲まれたフィールドの中に改行を含むデータは扱えない。改行の位置でフィールドが分断され、データが壊れる。

#### 列の順序

列の順序は、ヘッダとデータを同じ配列の順序で明示的に定義する。構造体のフィールド順やマップの順序には依存させない。

## 機能詳細

### API仕様

CSVの読み込みは`csv.Reader`、出力は`csv.Writer`のAPI仕様に準ずる。APIの詳細は、<https://pkg.go.dev/encoding/csv> を参照すること。

### プロパティ／環境変数

なし。

## 利用例

本機能の利用例を以下に示す。

### ビジネスロジック（読み込み：文字列からのパース）

CSV形式の文字列をパースする例を以下に示す。

```golang
package service

// (1) インポート
import (
    "encoding/csv"
    "strings"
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

    // (3) CSV文字列を[][]stringに変換する
    records, err := csv.NewReader(strings.NewReader(master.CHECKUP_MASTER_CSV)).ReadAll()
    if err != nil {
        return nil, err
    }

    // omitted
}
```

- （1） パッケージをインポートする。
- （2） ビジネスロジックを実行する。
- （3） CSVデータをパースする。

### ビジネスロジック（読み込み：ファイルからのパース）

ファイルを読み込み、フィールドを正規化する例を以下に示す。

```golang
package service

import (
    "encoding/csv"
    "os"
    "strings"
    "unicode/utf8"

    "golang.org/x/text/encoding/japanese"
    "golang.org/x/text/transform"
)

func (s *sampleServiceImpl) Import(path string) ([][]string, error) {
    // ファイルを開く
    f, err := os.Open(path)
    if err != nil {
        return nil, err
    }
    defer f.Close()

    // (1) 全行を読み込む。列数は先頭行に揃える（既定）
    records, err := csv.NewReader(f).ReadAll()
    if err != nil {
        return nil, err
    }

    // (2) 各フィールドを正規化する
    for i := range records {
        for j := range records[i] {
            v, err := normalizeField(records[i][j])
            if err != nil {
                return nil, err
            }
            records[i][j] = v
        }
    }

    // (3) 先頭行をヘッダとして扱い、データ行を返す
    if len(records) == 0 {
        return nil, nil
    }
    return records[1:], nil
}

// UTF-8以外はShift_JISからUTF-8に変換し、改行を取り除く
func normalizeField(s string) (string, error) {
    if !utf8.ValidString(s) {
        converted, _, err := transform.String(japanese.ShiftJIS.NewDecoder(), s)
        if err != nil {
            return "", err
        }
        s = converted
    }
    return strings.NewReplacer("\r\n", "", "\n", "", "\r", "").Replace(s), nil
}
```

- （1） 列数は、先頭行に揃える（既定）。列数が一致しない場合は、エラーとして返す。
- （2） 文字コードと改行を正規化する。
- （3） 先頭行はヘッダとして扱う。形式が不正な場合のエラーは、ビジネスロジックで業務エラーに変換する（【[FW_G_BACKEND_06 集約例外ハンドリング](./FW_G_BACKEND_06_集約例外ハンドリング_ソフトウェアフレームワーク機能設計書.md)】を参照）。

### ビジネスロジック（出力：ファイルへの書き込み）

ファイルへ書き込む例を以下に示す。

```golang
package service

import (
    "encoding/csv"
    "os"
    "strconv"
)

func (s *sampleServiceImpl) Export(path string, persons []*entity.Person) error {
    // (1) 出力先ファイルを作成する
    f, err := os.Create(path)
    if err != nil {
        return err
    }
    defer f.Close()

    // (2) ヘッダ行とデータ行を、列の順序どおりに並べる
    rows := [][]string{{"氏名", "生年月日", "年齢"}}
    for _, p := range persons {
        rows = append(rows, []string{p.Name, p.BirthDate, strconv.Itoa(p.Age)})
    }

    // (3) 書き込む。改行はLFとする
    w := csv.NewWriter(f)
    return w.WriteAll(rows)
}
```

- （1） 出力先ファイルを作成する。
- （2） ヘッダとデータを、同じ配列の順序で書き込む。
- （3） 改行コードをCRLFにする場合は、`w.UseCRLF = true`を指定する。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

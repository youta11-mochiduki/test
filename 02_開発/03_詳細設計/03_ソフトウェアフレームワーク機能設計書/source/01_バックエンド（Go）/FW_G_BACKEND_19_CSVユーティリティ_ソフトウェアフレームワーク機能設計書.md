# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_19：CSVユーティリティ）

## 機能概要

### 概要

CSVデータに対し、読み込み（パース）および出力（書き込み）を行う機構を提供する。

### 前提条件

なし。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | [pkg.go.dev/encoding/csv](https://pkg.go.dev/encoding/csv) | Go標準ライブラリを使用する。読み込みは`csv.Reader`、出力は`csv.Writer`を使用する。 |
| 2 | [pkg.go.dev/golang.org/x/text](https://pkg.go.dev/golang.org/x/text) | 文字コード（Shift_JIS）からUTF-8への変換に使用する。 |

### コンポーネント

なし。

## 機能詳細

### API仕様

CSVの読み込みは`csv.Reader`、出力は`csv.Writer`のAPI仕様に準ずる。

<https://pkg.go.dev/encoding/csv>

### 設定項目

CSVの構造に関する設定項目を以下に示す。

| 項目 | 設定 | 本機能での値 |
| --- | --- | --- |
| 区切り文字 | `Reader.Comma`、`Writer.Comma` | カンマ（,）。既定値のまま使用する。 |
| 囲い文字（読み込み） | （設定項目なし） | `encoding/csv`の仕様に従い、ダブルクォーテーションで囲まれたフィールドを扱う。 |
| 囲い文字（出力） | （設定項目なし） | 次の2つの出力方法を使い分ける。<br>・引用符付き出力：すべてのフィールドをダブルクォーテーションで囲む。<br>・標準の出力：区切り文字、改行、ダブルクォーテーションを含むフィールドのみ囲む（`encoding/csv`の既定）。 |
| 改行コード（出力） | `Writer.UseCRLF` | 引用符付き出力は、CRLF（\r\n）とする。標準の出力は、LF（\n）とする。 |
| 改行（読み込み） | （設定項目なし） | CRLFとLFのどちらも扱える。読み込んだフィールド内の改行（CR、LF）は、取り除く。 |
| 文字コード（読み込み） | （設定項目なし） | UTF-8以外のフィールドは、Shift_JISとみなしてUTF-8に変換する。 |
| ヘッダー行 | （設定項目なし） | 出力時は、先頭行にヘッダーを書き込む。読み込み時は、先頭行（`records[0]`）をヘッダーとして扱う。ヘッダーの有無は、業務ロジックで判断する。 |
| フィールド数（読み込み） | `Reader.FieldsPerRecord` | 既定値（0）。先頭行のフィールド数に揃え、以降の行の列数が一致しない場合はエラーにする。 |

### 行単位の読み込み

1行ずつ読み込む場合（行単位のプロセッサ）は、次の設定とする。

- `Reader.LazyQuotes` は`true`とする。
- `Reader.FieldsPerRecord` は`-1`とし、列数の検査を行わない。

1行ずつ読み込む方式では、引用符で囲まれたフィールドの中に改行を含むデータは扱えない。改行の位置でフィールドが分断され、データが壊れる。改行を含むデータが入る可能性がある場合は、全行を読み込む方式（`ReadAll`）を使用する。

### 列の順序

列の順序は、ヘッダーとデータを同じ配列の順序で明示的に定義する。構造体のフィールド順やマップの順序には依存させない。

## 使用例

### ビジネスロジック（読み込み：文字列からのパース）

使用例を以下に示す。

```golang
package service

// (1) インポート
import (
    "encoding/csv"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// サービス構造体の定義
type sampleServiceImpl struct {
    
}

//(2) 業務処理
func (s *sampleServiceImpl)Execute() (*entity.Sample, error) {

    // ommited

    // (3) csv文字列を[][]stringに変換する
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

    // (3) 先頭行をヘッダーとして扱い、データ行を返す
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
- （3） 先頭行はヘッダーとして扱う。形式が不正な場合のエラーは、業務ロジックで業務エラーに変換する（[FW_G_BACKEND_06 集約例外ハンドリング](./FW_G_BACKEND_06_集約例外ハンドリング_ソフトウェアフレームワーク機能設計書.md)を参照）。

### ビジネスロジック（出力：ファイルへの書き込み）

標準の出力で、ファイルへ書き込む例を以下に示す。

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

    // (2) ヘッダー行とデータ行を、列の順序どおりに並べる
    rows := [][]string{{"氏名", "生年月日", "年齢"}}
    for _, p := range persons {
        rows = append(rows, []string{p.Name, p.BirthDate, strconv.Itoa(p.Age)})
    }

    // (3) 標準の出力で書き込む。改行はLFとする
    w := csv.NewWriter(f)
    return w.WriteAll(rows)
}
```

- （1） 出力先ファイルを作成する。
- （2） ヘッダーとデータを、同じ配列の順序で書き込む。
- （3） 改行コードをCRLFにする場合は、`w.UseCRLF = true`を指定する。[引用符付き出力](#設定項目)（すべてのフィールドを囲む出力）は、CRLFとする。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

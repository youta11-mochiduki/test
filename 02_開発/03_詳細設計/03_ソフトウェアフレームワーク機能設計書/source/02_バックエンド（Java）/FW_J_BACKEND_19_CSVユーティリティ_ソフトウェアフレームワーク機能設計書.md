# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_19：CSVユーティリティ）

## 機能概要

### 概要

業務APでの、CSV形式のファイルの読み込み、および、出力を支援するための共通機能を提供する。

### API一覧

実現にはJacksonが提供するCSVのデータフォーマットライブラリを利用する。\
なお、データフォーマットライブラリをJackson CsvMapperと呼称する。

Jackson CsvMapperを直接利用する方針のため、独自の API提供は行わない。

詳細は[Jacksonの公式リポジトリのWiki](https://github.com/FasterXML/jackson-dataformats-text/wiki)を参照。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| tools.jackson.dataformat:<br>jackson-dataformat-csv | Jacksonが提供する、CSVの読み書きに対しての共通機能を提供するライブラリ。 |

### コンポーネント構成

Jackson Core および Jackson CsvMapperのAPI仕様に準ずる。

詳細は [Jackson Coreのjavadoc](https://javadoc.io/doc/tools.jackson.core/jackson-core/latest/index.html) および[Jackson CsvMapperのjavadoc](https://javadoc.io/doc/tools.jackson.dataformat/jackson-dataformat-csv/latest/tools.jackson.dataformat.csv/tools/jackson/dataformat/csv/CsvMapper.html) を参照。

### 実現方式

なし。

## 機能詳細

### API仕様

Jackson Core および Jackson CsvMapperのAPI仕様に準ずる。

詳細は [Jackson Coreのjavadoc](https://javadoc.io/doc/tools.jackson.core/jackson-core/latest/index.html) および[Jackson CsvMapperのjavadoc](https://javadoc.io/doc/tools.jackson.dataformat/jackson-dataformat-csv/latest/tools.jackson.dataformat.csv/tools/jackson/dataformat/csv/CsvMapper.html) を参照。

### プロパティ／環境変数

なし。

## 利用例

### pom.xml

本機能を利用するためには、以下の依存関係の設定が必要である。

```xml
<dependencies>
    <dependency>
        <groupId>tools.jackson.dataformat</groupId>
        <artifactId>jackson-dataformat-csv</artifactId>
    </dependency>
</dependencies>
```

### 共通的な考え方

Jackson CsvMapperを利用する際のクラス構成を以下に示す。

| クラス | 概要 |
| --- | --- |
| CsvSchema | ヘッダー行の有無やカラムの区切り文字や引用符などの、CSVの構造を定義する。 |
| データクラス | JavaオブジェクトとCSVデータのマッピングをアノテーションにて紐づける。 |
| CsvMapper | CsvSchemaおよびデータクラスのマッピング情報を用いて、CSVの読み込みおよび書き込みを行う。 |

詳細は、jackson-dataformat-csvの [CsvSchemaのリファレンス](https://javadoc.io/doc/tools.jackson.dataformat/jackson-dataformat-csv/latest/tools.jackson.dataformat.csv/tools/jackson/dataformat/csv/CsvSchema.html) および [CsvMapperのリファレンス](https://www.javadoc.io/doc/tools.jackson.dataformat/jackson-dataformat-csv/latest/tools.jackson.dataformat.csv/tools/jackson/dataformat/csv/CsvMapper.html) を参照すること。

### CSVのエクスポート

データクラスを定義する際はクラス変数の定義順番に依存しないよう、JsonPropertyOrderを用いてフィールドの並び順を明示的に定義すること。

```java
@JsonPropertyOrder({"氏名", "生年月日", "年齢"})
public class SampleDto {
    @JsonProperty("氏名")
    private String name;

    @JsonFormat(shape = JsonFormat.Shape.STRING, pattern = "yyyy-MM-dd")
    @JsonProperty("生年月日")
    private LocalDate birthDate;

    @JsonProperty("年齢")
    private int age;
}
```

CSV出力の利用例を以下に示す。

```java
import tools.jackson.core.JacksonException;
import tools.jackson.dataformat.csv.CsvMapper;
import tools.jackson.dataformat.csv.CsvSchema;

@Service
public class CsvExportService {
    // omitted
    public void exportToCsv(List<SampleDto> persons, Path filePath) {
        try {
            CsvMapper mapper = CsvMapper.builder().build();
            CsvSchema schema = CsvSchema.builder()
                .addColumn("氏名") // ヘッダーの日本語名の指定
                .addColumn("生年月日")
                .addColumn("年齢")
                .setUseHeader(true) // ヘッダー指定あり
                .setQuoteChar('"') // 囲い文字：ダブルクォーテーション
                .setLineSeparator("\r\n") // 改行コード CRLF
                .build();
            mapper.writer(schema).writeValue(filePath.toFile(), persons);
        } catch (JacksonException e) {
            // omitted
        }
    }
}
```

### CSVのインポート

CSVインポートを行う際、フィールドと列名との紐づけを行うには、@JsonPropertyでの列名の指定を行う。

```java
@JsonPropertyOrder({"氏名", "生年月日", "年齢"})
public class SampleDto {
    @JsonProperty("氏名")
    private String name;

    @JsonFormat(shape = JsonFormat.Shape.STRING, pattern = "yyyy-MM-dd")
    @JsonProperty("生年月日")
    private LocalDate birthDate;

    @JsonProperty("年齢")
    private int age;
}
```

CSVインポートの利用例を以下に示す。

CSVのフォーマットはCSV出力のフォーマットと同じ条件とし、ヘッダーあり、囲い文字はダブルクォーテーション、改行コードはCRLFとしている。

```java
import tools.jackson.core.JacksonException;
import tools.jackson.databind.MappingIterator;
import tools.jackson.dataformat.csv.CsvMapper;
import tools.jackson.dataformat.csv.CsvSchema;

@Service
public class CsvImportService {
    // omitted
    public List<SampleDto> importFromCsv(Path filePath) {
        try {
            CsvMapper mapper = CsvMapper.builder().build();
            CsvSchema schema = CsvSchema.builder()
                .addColumn("氏名") // ヘッダーの日本語名の指定
                .addColumn("生年月日")
                .addColumn("年齢")
                .setUseHeader(true) // ヘッダー指定あり
                .setQuoteChar('"') // 囲い文字：ダブルクォーテーション
                .setLineSeparator("\r\n") // 改行コード：CRLF
                .build();
            try (MappingIterator<SampleDto> iter = mapper
                .readerFor(SampleDto.class)
                .with(schema)
                .readValues(filePath.toFile())) {
                return iter.readAll(new ArrayList<>());
            }
        } catch (JacksonException e) {
            // omitted
            throw new SystemException(e, "e_0001");
        }
    }
}
```

### 区切り文字の変更

カンマ以外の区切り文字を利用する場合は、`CsvSchema.Builder`の`setColumnSeparator()`で区切り文字を指定する。データクラスの定義は、カンマ区切りの場合と同一でよい。

区切り文字の指定例を以下に示す。

| 区切り文字 | 指定値 | 形式の例 |
| --- | --- | --- |
| カンマ（既定値） | `','` | CSV |
| タブ | `'\t'` | TSV |
| セミコロン | `';'` | セミコロン区切りCSV |
| 縦線（パイプ） | `'\|'` | パイプ区切り |

区切り文字をタブにした場合のエクスポートの利用例を以下に示す。

```java
import tools.jackson.core.JacksonException;
import tools.jackson.dataformat.csv.CsvMapper;
import tools.jackson.dataformat.csv.CsvSchema;

@Service
public class TsvExportService {
    // omitted
    public void exportToTsv(List<SampleDto> persons, Path filePath) {
        try {
            CsvMapper mapper = CsvMapper.builder().build();
            CsvSchema schema = CsvSchema.builder()
                .addColumn("氏名")
                .addColumn("生年月日")
                .addColumn("年齢")
                .setUseHeader(true)
                .setColumnSeparator('\t') // 区切り文字を指定する
                .setQuoteChar('"')
                .setLineSeparator("\r\n")
                .build();
            mapper.writer(schema).writeValue(filePath.toFile(), persons);
        } catch (JacksonException e) {
            // omitted
        }
    }
}
```

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

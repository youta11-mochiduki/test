# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_21：CSVユーティリティ）

## 機能概要

### 概要

業務APでの、CSV形式のファイルの読み込み、および、出力を支援するための共通機能を提供する。

### API一覧

実現にはJacksonが提供するCSVのデータフォーマットライブラリを利用する。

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

```
<dependencies>
    <dependency>
        <groupId>com.fasterxml.jackson.dataformat</groupId>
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
| CsvMapper | CsvSchemaおよびデータクラスのマッピング情報を用いて、CSVの読み込み及び書き込みを行う。 |

詳細は、jackson-dataformat-csvの [CsvSchemaのリファレンス](https://javadoc.io/doc/tools.jackson.dataformat/jackson-dataformat-csv/latest/tools.jackson.dataformat.csv/tools/jackson/dataformat/csv/CsvSchema.html) および [CsvMapperのリファレンス](https://www.javadoc.io/doc/tools.jackson.dataformat/jackson-dataformat-csv/latest/tools.jackson.dataformat.csv/tools/jackson/dataformat/csv/CsvMapper.html) を参照すること。

**\**

### CSVのエクスポート

データクラスを定義する際は、IDEの整形処理でフィールドの並び順が書き換わることもあるため、クラス変数の定義順番に依存しないように、JsonPropertyOrderを用いてフィールドの並び順を明示的に定義すること。

| @JsonPropertyOrder({"氏名", "生年月日", "年齢"})<br>public class SampleDto {<br>@JsonProperty("氏名")<br>private String name;<br>@JsonFormat(shape = JsonFormat.Shape.STRING, pattern = "yyyy-MM-dd")<br>@JsonProperty("生年月日")<br>private LocalDate birthDate;<br>@JsonProperty("年齢")<br>private int age;<br>} |
| --- |

CSV出力の利用例を以下に示す。

| import tools.jackson.core.JacksonException;<br>import tools.jackson.dataformat.csv.CsvMapper;<br>import tools.jackson.dataformat.csv.CsvSchema;<br>@Service<br>public class CsvExportService {<br>// Omitted<br>public void exportToCsv(List&lt;SampleDto&gt; persons, Path filePath) {<br>try {<br>CsvMapper mapper = CsvMapper.builder().build();<br>CsvSchema schema = CsvSchema.builder()<br>.addColumn("氏名") // (1)<br>.addColumn("生年月日")<br>.addColumn("年齢")<br>.setUseHeader(true) // (2)<br>.setQuoteChar('"') // (3)<br>.setLineSeparator("\r\n") // (4)<br>.build();<br>mapper.writer(schema).writeValue(filePath.toFile(), persons);<br>} catch (JacksonException e) {<br>// Ommited<br>}<br>}<br>} |
| --- |

1)  ヘッダーの日本語名の指定

2)  ヘッダー指定あり

3)  囲い文字：ダブルクォーテーション

4)  改行コード：CRLF（\r\n）

### CSVのインポート

CSVインポートを行う際、フィールドと列名との紐づけを行うには、@JsonPropertyでの列名の指定を行う。

| @JsonPropertyOrder({"氏名", "生年月日", "年齢"})<br>public class SampleDto {<br>@JsonProperty("氏名")<br>private String name;<br>@JsonFormat(shape = JsonFormat.Shape.STRING, pattern = "yyyy-MM-dd")<br>@JsonProperty("生年月日")<br>private LocalDate birthDate;<br>@JsonProperty("年齢")<br>private int age;<br>} |
| --- |

CSVインポートの利用例を以下に示す。

CVSのフォーマットはCSV出力のフォーマットと同じ条件とし、ヘッダーあり、囲い文字はダブルクォーテーション、改行コードはCRLFとしている。

| import tools.jackson.core.JacksonException;<br>import tools.jackson.databind.MappingIterator;<br>import tools.jackson.dataformat.csv.CsvMapper;<br>import tools.jackson.dataformat.csv.CsvSchema;<br>@Service<br>public class CsvImportService {<br>// Omitted<br>public List&lt;SampleDto&gt; importFromCsv(Path filePath) {<br>try {<br>CsvMapper mapper = CsvMapper.builder().build();<br>CsvSchema schema = CsvSchema.builder()<br>.addColumn("氏名") // (1)<br>.addColumn("生年月日")<br>.addColumn("年齢")<br>.setUseHeader(true) // (2)<br>.setQuoteChar('"') // (3)<br>.setLineSeparator("\r\n") // (4)<br>.build();<br>try (MappingIterator&lt;SampleDto&gt; iter = mapper<br>.readerFor(SampleDto.class)<br>.with(schema)<br>.readValues(filePath.toFile())) {<br>return iter.readAll(new ArrayList&lt;&gt;());<br>}<br>} catch (JacksonException e) {<br>// Omitted<br>throw new SystemException(e, "e_0001");<br>}<br>}<br>} |
| --- |

1)  ヘッダーの日本語名の指定

2)  ヘッダー指定あり

3)  囲い文字：ダブルクォーテーション

4)  改行コード：CRLF（\r\n）

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

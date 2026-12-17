# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_18：文字列ユーティリティ）

## 機能概要

### 概要

本機能では、文字列の汎用的な操作を行うユーティリティを提供する。

- 汎用的な文字列操作（文字列のnullチェックや空文字への変換処理、トリム、パディング、サプレス）

- 全角・半角変換

- 文字種判定

- JIS第3・第4水準のサロゲートペアに対応した文字列長取得

- 縮退対象文字変換

### API一覧

- 汎用的な文字列操作

    文字列のnullチェックや空文字への変換処理、トリム、パディング、サプレスといった標準的な文字列操作についてはApache Commons Langが提供するStringUtilsをそのまま利用する。または、Spring Frameworkが提供するStringUtilsも利用できる。

    Apache CommonsのStringUtilsのAPIは、[Apache Commons Langの公式Javadoc](https://commons.apache.org/proper/commons-lang/apidocs/org/apache/commons/lang3/StringUtils.html)、Spring FrameworkのStringUtilsについては[TERASOLUNAの文字列処理機能のドキュメント](https://terasolunaorg.github.io/guideline/5.9.0.RELEASE/ja/ArchitectureInDetail/GeneralFuncDetail/StringProcessing.html)を参照すること。

- 全角・半角変換

    本システムでは、日本語特有の処理として全角、半角を扱うことも想定される。

    そこでTERASOLUNA Server Frameworkが提供する全角半角変換文字列変換の機能（FullHalfConverter）をラップしたAPIを提供する。

    FullHalfConverterのAPIは、[TERASOLUNAの文字列処理機能のドキュメント](https://terasolunaorg.github.io/guideline/5.9.0.RELEASE/ja/ArchitectureInDetail/GeneralFuncDetail/StringProcessing.html)を参照すること。

- 文字種判定

    本システムで取り扱う文字集合の範囲のチェックや、英数字、ひらがな、カタカナ、漢字といった文字種の判定についてはTERASOLUNA Server Frameworkが提供する文字種判定機能のAPI（CodePoints）をそのまま利用する。CodePointsのAPIは、[TERASOLUNAの文字列処理機能のドキュメント](https://terasolunaorg.github.io/guideline/5.2.1.RELEASE/ja/ArchitectureInDetail/GeneralFuncDetail/StringProcessing.html)を参照すること。

- サロゲートペアに対応した文字列長取得

    本システムでは、JISの第3水準、第4水準の漢字を扱うため、文字列長の取得についてはサロゲートペアを考慮する必要がある。Java標準のStringクラスのlengthメソッドを使用すると文字数の判定を誤ってしまうため、サロゲートペアに対応した、文字列長取得APIを提供する。

- 縮退対象文字変換

    本システムでは、「FW_J_BACKEND_05 入力チェック」で縮退対象文字を使用可能文字として追加で許容している。当該文字をそのまま外部システムに連携すると、JIS X 0213の外字として扱われるため、対応するJIS X 0213内文字へ変換するAPIを提供する。

    入力チェックについての詳細は、「FW_J_BACKEND_05 入力チェック」の@KenpoappCharacterSetWithVariantsを参照すること。

    本機能のうち、全角半角変換、サロゲートペア対応、縮退対象文字変換に関して独自に提供するAPIを以下に示す。

    | API名（論理） | API名（物理） | 説明 |
    | --- | --- | --- |
    | 文字列長取得 | [JapaneseStringUtils.getCodePointLength(String str)メソッド](#japanesestringutils.getcodepointlengthstring-strメソッド) | サロゲートペアを考慮した文字数の取得を行う。 |
    | 全角文字変換 | [JapaneseStringUtils.toFullwidth(String str)メソッド](#japanesestringutils.tofullwidthstring-strメソッド) | 半角文字を全角文字へ変換する。 |
    | 半角文字変換 | [JapaneseStringUtils.toHalfwidth(String str)メソッド](#japanesestringutils.tohalfwidthstring-strメソッド) | 全角文字を半角文字へ変換する。 |
    | 縮退対象文字変換 | JapaneseStringUtils.toJisX0213NoVariants(String str)メソッド | 縮退対象文字を、対応するJIS X 0213内文字へ変換する。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.apache.commons:commons-lang3 | Apache Commonsが提供するライブラリ。 |
| org.terasoluna.gfw:terasoluna-gfw-string | TERASOLUNAが提供する共通ライブラリ。全角半角変換機能を提供する。 |
| org.terasoluna.gfw:terasoluna-gfw-codepoints | TERASOLUNAが提供する共通ライブラリ。対象の文字列を構成するコードポイントがコードポイント集合に含まれることをチェックする機能を提供する。 |

### コンポーネント構成

```mermaid
flowchart LR
    subgraph APACHE["Apache Commons"]
        SU["StringUtils"]
    end
    subgraph FW["ソフトウェアフレームワーク機能"]
        JSU["JapaneseStringUtils"]
        subgraph TERA["Terasoluna Framework "]
            FHC["FullHalfConverter"]
            CP["CodePoints"]
        end
    end
    APACHE ~~~ FW
    JSU --> FHC
```

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| org.apache.commons | StringUtils | 文字列操作を提供するクラス。 |
| org.terasoluna.gfw.common.fullhalf | FullHalfConverter | 全角半角変換を提供するクラス。 |
| org.terasoluna.gfw.codepoints | CodePoints | 文字種判定を提供するクラス。 |
| jp.or.kyoukaikenpo.kenpoapp.common.utils | JapaneseStringUtils | 文字列長取得、全角半角変換、および縮退対象文字変換を提供するクラス。 |

### 実現方式

#### サロゲートペアに対応した文字列長取得の実現

サロゲートペアを考慮した文字列長取得は、Java標準のStringクラスのlengthメソッドを使用すると文字数の判定を誤ってしまう。Apache CommonsやTERASOLUNA Server Frameworkの標準機能では提供されないため、Java標準のStringクラスのcodePointCountメソッドを使用した、APIを実装する。

#### 全角半角文字変換の実現

TERASOLUNAが提供するFullHalfConverterのtoFullwidthとtoHalfwidthを、JapaneseStringUtilsクラスでラップしAPI提供する。ラップし、実装を隠蔽することにより、要件変更が発生し文字変換のルールをカスタマイズする場合であっても、APIを利用する業務への修正影響を局所化することができる。

#### 縮退対象文字変換の実現

JapaneseStringUtilsクラスのAPIとして、縮退対象文字をJIS X 0213内文字へ変換する処理を提供する。変換対象文字は「FW_J_BACKEND_05 入力チェック」で定義する縮退対象文字と同一とし、内部定義した変換表を利用する。変換表に定義されていない文字は変換しない。また、JIS X 0213内文字から縮退対象文字への逆変換は行わない。

なお、全角半角文字変換と併用する場合は、縮退対象文字変換を先に実行する。

#### 原文保持と変換の適用方針

氏名等、原文の保持が求められる項目は原文を基本とする。全角半角変換及び縮退対象文字変換は、対象項目を限定して呼び出し側で明示的に適用し、互換正規化及び異体字変換を無条件に適用しない。

## 機能詳細

### API仕様

#### 汎用的な文字列操作

Apache CommonsのStringUtilsのAPIは、[Apache Commons Langの公式Javadoc](https://commons.apache.org/proper/commons-lang/apidocs/org/apache/commons/lang3/StringUtils.html)を参照すること。\
SpringのStringUtilsについては[TERASOLUNAの文字列処理機能のドキュメント](https://terasolunaorg.github.io/guideline/5.9.0.RELEASE/ja/ArchitectureInDetail/GeneralFuncDetail/StringProcessing.html)を参照すること。

#### 全角半角変換

JapaneseStringUtilsクラスが、TERASOLUNAのFullHalfConverterをラップしたAPIを提供する。FullHalfConverterについては、[TERASOLUNAの文字列処理機能のドキュメント](https://terasolunaorg.github.io/guideline/5.9.0.RELEASE/ja/ArchitectureInDetail/GeneralFuncDetail/StringProcessing.html#stringprocessinghowtousefullhalfconverter)を参照すること。

##### JapaneseStringUtils.toFullwidth(String str)メソッド

###### 事前条件

なし

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 半角文字列 | str | String | 全角文字の混在は許容する |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 全角文字列 | fullwidthStr | String | |

###### 処理ロジック

1. nullチェック

    引数がnullでないかチェックする。
    nullの場合、nullを返却する。

2. 全角文字列の返却

    引数を全角文字列に変換し、返却する。

###### 例外

なし

##### JapaneseStringUtils.toHalfwidth(String str)メソッド

###### 事前条件

なし

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 全角文字列 | str | String | 半角文字の混在は許容する |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 半角文字列 | halfwidthStr | String | |

###### 処理ロジック

1. nullチェック

    引数がnullでないかチェックする。
    nullの場合、nullを返却する。

2. 半角文字列の返却

    引数を半角文字列に変換し、返却する。

###### 例外

なし

#### 文字種判定

CodePointsのAPIは、[TERASOLUNAの文字列処理機能のドキュメント](https://terasolunaorg.github.io/guideline/5.9.0.RELEASE/ja/ArchitectureInDetail/GeneralFuncDetail/StringProcessing.html)を参照すること。

#### サロゲートペアに対応した文字列長取得

JapaneseStringUtilsクラスが、Java標準で提供されているString#codePointCountメソッドを活用し、文字列長を取得するAPIを提供する。

##### JapaneseStringUtils.getCodePointLength(String str)メソッド

###### 事前条件

なし

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| チェック文字列 | str | String | カウント対象文字列を指定する |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 文字列長 | length | int | サロゲートペアを考慮した文字数を返却する |

###### 処理ロジック

1. nullチェック

    チェック文字列がnullでないかチェックする。

    nullの場合、0を返却する。

2. 文字列長の返却

###### 例外

なし

#### 縮退対象文字変換

JapaneseStringUtilsクラスが、縮退対象文字を変換するAPIを提供する。

##### JapaneseStringUtils.toJisX0213NoVariants(String str)メソッド

###### 事前条件

なし

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 変換対象文字列 | str | String | 縮退対象文字および対象外文字の混在を許容する |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 変換後文字列 | convertedStr | String | 縮退対象文字をJIS X 0213内文字へ変換した文字列を返却する |

###### 処理ロジック

1. nullチェック

    引数がnullでないかチェックする。
    nullの場合、nullを返却する。

2. 変換後文字列の返却

    縮退対象文字を対応するJIS X 0213内文字へ変換し、返却する。

    本APIにおける縮退対象文字と変換後文字の対応関係を以下に示す。

    | No. | 変換前<br>文字 | 変換前<br>コードポイント | 変換後<br>文字 | 変換後<br>コードポイント | JIS X 0213<br>面-区-点 |
    | --- | --- | --- | --- | --- | --- |
    | 1 | ― | U+2015 | — | U+2014 | 01-01-29 |
    | 2 | ＼ | U+FF3C | \ | U+005C | 01-01-32 |
    | 3 | ～ | U+FF5E | 〜 | U+301C | 01-01-33 |
    | 4 | ∥ | U+2225 | ‖ | U+2016 | 01-01-34※ |
    | 5 | － | U+FF0D | − | U+2212 | 01-01-61 |
    | 6 | ￠ | U+FFE0 | ¢ | U+00A2 | 01-01-81 |
    | 7 | ￡ | U+FFE1 | £ | U+00A3 | 01-01-82 |
    | 8 | ￢ | U+FFE2 | ¬ | U+00AC | 01-02-44 |

    ※「∥」はJIS X 0213の「1-2-52」で定義されるため厳密には外字ではないが、JIS縮退マップでは01-01-34にマッピングしており01-02-52は外されている。このため、「FW_J_BACKEND_05 入力チェック」機能の文字集合との定義とともに、JIS縮退マップに合わせて、変換するように定義する。「FW_J_BACKEND_05 入力チェック」が提供するJIS X 0213の追加非漢字の文字集合も「∥」は対象外になっているので注意すること。

###### 例外

なし

### プロパティ／環境変数

なし

## 利用例

### pom.xml

本機能を利用するためには、以下の依存関係の設定が必要である。

```xml
<dependencies>
    <dependency>
        <groupId>jp.or.kyoukaikenpo.kenpoapp</groupId>
        <artifactId>kenpoapp-fw-common</artifactId>
    </dependency>
</dependencies>
```

文字種判定に関しては、追加で、TERASOLUNAの文字集合ライブラリの依存関係を追加する。

詳細は[TERASOLUNAのコードポイント集合クラスのドキュメント](https://terasolunaorg.github.io/guideline/5.9.0.RELEASE/ja/ArchitectureInDetail/GeneralFuncDetail/StringProcessing.html#stringprocessinghowtousecodepointsclasses)を参照すること。

```xml
<dependencies>
    <dependency>
        <groupId>org.terasoluna.gfw</groupId>
        <artifactId>terasoluna-gfw-codepoints</artifactId>
    </dependency>
    <dependency>
        <groupId>org.terasoluna.gfw.codepoints</groupId>
        <artifactId>terasoluna-gfw-codepoints-jisx0201</artifactId>
    </dependency>
    <dependency>
        <groupId>org.terasoluna.gfw.codepoints</groupId>
        <artifactId>terasoluna-gfw-codepoints-jisx0208</artifactId>
    </dependency>
    <dependency>
        <groupId>org.terasoluna.gfw.codepoints</groupId>
        <artifactId>terasoluna-gfw-codepoints-jisx0208kanji</artifactId>
    </dependency>
    <dependency>
        <groupId>org.terasoluna.gfw.codepoints</groupId>
        <artifactId>terasoluna-gfw-codepoints-jisx0213kanji</artifactId>
    </dependency>
</dependencies>
```

### 汎用的な文字列操作

Apache CommonsのStringUtilsクラスのAPIから代表的な実装例を示す。

```java
public class Sample {
    public void test (String str) {
        if (StringUtils.isBlank(str)) { // 文字列がnullか空白ならtrue
            // omitted
        } else if (StringUtils.contains(str, "name")) { // 第2引数の文字列が含まれていればtrue
            // omitted
        }
    }
}
```

### 全角半角変換

JapaneseStringUtilsクラスの利用例を示す。

```java
public class Sample {
    public void test1 (String str) {
        String fullwidth = JapaneseStringUtils.toFullwidth(str); // 文字列を全角に変換する
    }

    public void test2 (String str) {
        String halfwidth = JapaneseStringUtils.toHalfwidth(str); // 文字列を半角に変換する
    }
}
```

### 文字種判定

CodePointsクラスの利用例を示す。

```java
public class Sample {
    public boolean test (String str) {
        CodePoints jisX0208Kana = CodePoints.of(JIS_X_0208_Katakana.class);
        return jisX0208Kana.containsAll(str); // 引数の文字列が指定の文字集合に含まれていればtrue
    }
}
```

### サロゲートペアに対応した文字列長取得

JapaneseStringUtilsクラスの利用例を示す。

```java
public class Sample {
    public void test (String str) {
        int length = JapaneseStringUtils.getCodePointLength(str); // サロゲートペアを考慮した文字列長取得
        // omitted
    }
}
```

### 縮退対象文字変換

JapaneseStringUtilsクラスの利用例を示す。

```java
public class Sample {
    public void test (String str) {
        String convertedStr =
                JapaneseStringUtils.toJisX0213NoVariants(str); // 縮退対象文字をJIS X 0213内文字に変換する
        // omitted
    }
}
```

バッチ処理において、CSVファイル等の入力ファイル読込時に縮退対象文字の変換が必要な場合は、FlatFileItemReaderのBean定義でJapaneseStringUtils.toJisX0213NoVariantsメソッドを呼び出すように設定する。

FlatFileItemReaderのBean定義例を以下に示す。

```java
    @StepScope
    @Bean
    FlatFileItemReader<TourRecord> tourFileReader(
            @Value("#{jobExecutionContext['input.file.name']}") String filePathName) {

        final DelimitedLineTokenizer tokenizer = new DelimitedLineTokenizer();
        tokenizer.setDelimiter(",");
        tokenizer.setNames("tourId", "tourName", "tourDescription", "hotelId", "numOfNights",
                "price");

        final BeanWrapperFieldSetMapper<TourRecord> fieldSetMapper = new BeanWrapperFieldSetMapper<>();
        fieldSetMapper.setTargetType(TourRecord.class);

        final DefaultLineMapper<TourRecord> lineMapper = new DefaultLineMapper<>();
        lineMapper.setLineTokenizer(tokenizer);
        lineMapper.setFieldSetMapper(fieldSetMapper);

        return new FlatFileItemReaderBuilder<TourRecord>().name("tourFileReader")
                .resource(new FileSystemResource(filePathName))
                .lineMapper((line, lineNumber) -> {
                    // 縮退対象文字を JIS X 0213 内文字に変換
                    String converted = JapaneseStringUtils.toJisX0213NoVariants(line);
                    return lineMapper.mapLine(converted, lineNumber);
                })
                .encoding("UTF-8")
                .build();

    }
```

## その他

### システム基盤とのインタフェース

なし

### 利用するDBテーブル

なし

# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_21：XMLユーティリティ）

## 機能概要

### 概要

XML(Extensible Markup Language)は、データの構造を定義し、異なるシステム間でのデータ交換を容易にするためのマークアップ言語である。XMLはタグを使用してデータを表現するが、カスタムタグを定義することで柔軟なデータ構造を作成することができる。

本機能は、業務APでのXML形式のファイルの読み込みおよび出力を支援するための共通機能を提供する。

### API一覧

本機能は、Jacksonが提供するXMLのデータフォーマットライブラリを利用する。\
なお、データフォーマットライブラリをJackson XmlMapperと呼称する。

Jackson XmlMapperを直接利用する方針のため、独自のAPI提供は行わない。

詳細は[Jacksonの公式リポジトリのWiki](https://github.com/FasterXML/jackson-dataformat-xml/wiki)を参照。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| tools.jackson.dataformat:<br>jackson-dataformat-xml | Jacksonが提供する、XMLの読み書きに対しての共通機能を提供するライブラリ。 |

### コンポーネント構成

Jackson Core および Jackson XmlMapperのAPI仕様に準ずる。\
詳細は [Jackson Coreのjavadoc](https://javadoc.io/doc/tools.jackson.core/jackson-core/latest/index.html) および[Jackson XmlMapperのjavadoc](https://javadoc.io/doc/tools.jackson.dataformat/jackson-dataformat-xml/latest/tools.jackson.dataformat.xml/tools/jackson/dataformat/xml/XmlMapper.html) を参照。

### 実現方式

なし。

## 機能詳細

### API仕様

Jackson Core および Jackson XmlMapperのAPI仕様に準ずる。\
詳細は [Jackson Coreのjavadoc](https://javadoc.io/doc/tools.jackson.core/jackson-core/latest/index.html) および[Jackson XmlMapperのjavadoc](https://javadoc.io/doc/tools.jackson.dataformat/jackson-dataformat-xml/latest/tools.jackson.dataformat.xml/tools/jackson/dataformat/xml/XmlMapper.html) を参照。

### プロパティ／環境変数

なし。

## 利用例

### pom.xml

本機能を利用するためには、以下の依存関係の設定が必要である。

```xml
<dependencies>
    <dependency>
        <groupId>tools.jackson.dataformat</groupId>
        <artifactId>jackson-dataformat-xml</artifactId>
    </dependency>
</dependencies>
```

### 一般的なXMLデータの利用

#### XMLのエクスポート

XML出力の利用例を以下に示す。\
エンティティのクラス構成、および、出力ファイルは [エンティティクラスとxmlファイル](#エンティティクラスとxmlファイル) を参照すること。

```java
@Service
public class XmlExportService {

    // Omitted

    public void exportToXml(File file) throws JacksonException {
        // サンプルデータ作成
        List<Child> childList = List.of(
            new Child("Child1", 1, "Note1"),
            new Child("Child2", 2, "Note2")
        );

        Parent parent = Parent.builder()
            .name("ParentName")
            .skipAttribute(null)
            .alwaysAttribute(null)
            .version(1)
            .childList(childList)
            .build();

        // Mapperの準備
        // PrettyPrintを有効にし、改行やインデントなどを設定したフォーマットでXMLを出力する。
        XmlMapper xmlMapper = XmlMapper.builder()
            .enable(SerializationFeature.INDENT_OUTPUT)
            .build();

        // 出力
        xmlMapper.writeValue(file, parent); // XMLの出力を行う。
    }
}
```

#### XMLのインポート

XMLインポートの利用例を以下に示す。\
エンティティのクラス構成、および、出力ファイルは [エンティティクラスとxmlファイル](#エンティティクラスとxmlファイル) を参照すること。

```java
@Service
public class XmlImportService {

    // Omitted

    public Parent importFromXml(File file) throws JacksonException {
        XmlMapper xmlMapper = XmlMapper.builder().build();
        return xmlMapper.readValue(file, Parent.class); // XMLファイルのインポートを行う。
    }
}
```

#### エンティティクラスとxmlファイル

前項で利用したエンティティと、それに伴うXMLファイルを以下に示す。\
XML出力のアノテーションの詳細は[jackson-dataformat-xmlのjavadoc](https://javadoc.io/doc/tools.jackson.dataformat/jackson-dataformat-xml/latest/index.html)および[Jackson Annotationsのリポジトリ](https://github.com/FasterXML/jackson-annotations)を参照すること。

- 親クラス（Parent.java）

    ```java
    @NoArgsConstructor // XMLファイルの取り込み時に必要となるコンストラクタの設定。
    @AllArgsConstructor // XMLファイルの取り込み時に必要となるコンストラクタの設定。
    @Builder
    @Data
    public class Parent {

        private String name;
        private int version;

        @JsonInclude(Include.NON_EMPTY) // 値が設定されているときのみ出力
        private String skipAttribute;

        @JsonInclude(Include.ALWAYS) // 値が設定されなくてもタグが出力される
        private String alwaysAttribute;

        // localNameに指定した値で親タグを作成し、親タグの下に子のタグを出力する。
        // useWrapping=falseを設定することで、親のタグを出力しないようにすることも可能。
        @JacksonXmlElementWrapper(localName = "children", useWrapping = true)
        @JacksonXmlProperty(localName = "child") // XMLに出力する子のタグ名を指定する
        private List<Child> childList;
    }
    ```

- 子クラス（Child.java）

    ```java
    @AllArgsConstructor
    @NoArgsConstructor
    @Data
    public class Child {

        private String name;
        private int order;
        private String note;
    }
    ```

- 出力されるファイル

    ```xml
    <Parent>
        <name>ParentName</name>
        <version>1</version>
        <alwaysAttribute/> <!-- ALWAYSを設定した場合、値が空の場合でもタグが出力される。 -->
        <children> <!-- JacksonXmlElementWrapper のLocalNameで指定した名称で親のタグが作成される。 -->
            <child> <!-- JacksonXmlProperty のLocalNameで指定した名称で子のタグが作成される。 -->
                <name>Child1</name>
                <order>1</order>
                <note>Note1</note>
            </child>
            <child>
                <name>Child2</name>
                <order>2</order>
                <note>Note2</note>
            </child>
        </children>
    </Parent>
    ```

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

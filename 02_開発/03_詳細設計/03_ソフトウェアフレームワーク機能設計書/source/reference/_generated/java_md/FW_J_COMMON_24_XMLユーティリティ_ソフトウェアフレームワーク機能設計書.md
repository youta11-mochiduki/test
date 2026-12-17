# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_24：XMLユーティリティ）

## 機能概要

### 概要

XML(Extensible Markup Language)は、データの構造を定義し、異なるシステム間でのデータ交換を容易にするためのマークアップ言語である。XMLはタグを使用してデータを表現するが、カスタムタグを定義することで柔軟なデータ構造を作成することができる。

本機能は、業務APでのXML形式のファイルの読み込みおよび出力を支援するための共通機能を提供する。

FHIR開発延期により削除

~~なお、本機能の主な利用目的は、医療機関から連携されるFHIR（JSONデータ）の電文がXMLにラップされているため、XMLデータを解析し、元データを取得することを想定している。~~

- ~~FHIRとは、医療情報のデータ連携を標準化する国際規格である。詳細は[FHIRの公式サイト](https://hl7.org/fhir/R4/index.html)、および、「FW_J_COMMON_14 FHIRバリデーション・FHIR解析変換」を参照すること。~~

### API一覧

本機能は、Jacksonが提供するXMLのデータフォーマットライブラリを利用する。

なお、データフォーマットライブラリをJackson XmlMapperと呼称する。

Jackson XmlMapperを直接利用する方針のため、独自の API提供は行わない。

詳細は[Jacksonの公式リポジトリのWiki](https://github.com/FasterXML/jackson-dataformat-xml/wiki)を参照。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| tools.jackson.dataformat:<br>jackson-dataformat-xml | Jacksonが提供する、XMLの読み書きに対しての共通機能を提供するライブラリ。 |

### コンポーネント構成

Jackson Core および Jackson XmlMapperのAPI仕様に準ずる。

詳細は [Jackson Coreのjavadoc](https://javadoc.io/doc/tools.jackson.core/jackson-core/latest/index.html) および[Jackson XmlMapperのjavadoc](https://javadoc.io/doc/tools.jackson.dataformat/jackson-dataformat-xml/latest/tools.jackson.dataformat.xml/tools/jackson/dataformat/xml/XmlMapper.html) を参照。

### 実現方式

なし。

## 機能詳細

### API仕様

Jackson Core および Jackson XmlMapperのAPI仕様に準ずる。

詳細は [Jackson Coreのjavadoc](https://javadoc.io/doc/tools.jackson.core/jackson-core/latest/index.html) および[Jackson XmlMapperのjavadoc](https://javadoc.io/doc/tools.jackson.dataformat/jackson-dataformat-xml/latest/tools.jackson.dataformat.xml/tools/jackson/dataformat/xml/XmlMapper.html) を参照。

### プロパティ／環境変数

なし。

## 利用例

### pom.xml

本機能を利用するためには、以下の依存関係の設定が必要である。

\<dependencies\>

\<dependency\>

\<groupId\>tools.jackson.dataformat\</groupId\>

\<artifactId\>jackson-dataformat-xml\</artifactId\>

\</dependency\>

\</dependencies\>

### ~~FHIRデータの解析時の利用~~

~~FHIRデータは、一般的に、特定の医療文書においては医師等による電子署名も行えるよう、HPKIを使ったXAdES (XML Advanc~~

FHIR開発延期により削除

~~ed Electronic Signatures)と呼ばれる仕組みにより、JSONで作成したデータをBase64文字列にしてXML形式で扱う。~~

~~その後、REST APIによる電文としてやり取りするため、JSONデータ内にXMLをさらにBase64形式で埋め込み連携される。~~

~~本章では、連携された電文を解析し、FHIRデータを読み取る際に必要なXML解析の利用例を示す。~~

~~実際のXMLのフォーマットは、外部インタフェース仕様に基づくが、例えば、以下のような構成である。~~

- ~~XMLデータ構成~~

~~\<Document\>~~

~~\<FHIRDocument\>FHIRをBase64したデータ\</FHIRDocument\>~~

~~\<FHIRDocumentSign\>電子署名\</FHIRDocumentSign\>~~

~~\</Document\>~~

FHIR開発延期により削除

~~FHIRデータを含むREST APIの電文を受け取ると以下のような実装が必要となる。~~

1.  ~~RestControllerで、JSON電文をResourceクラスにマッピングする。~~

2.  ~~Resourceクラスに含まれるFHIRのXMLデータの項目を~~~~Base64デコードし、XML文字列を取得する。~~

3.  ~~本機能を用いてXML文字列を解析し、JavaBean（上記のDocumentクラス）に変換する。~~

4.  ~~JavaBean中の、FHIRを含む文字列のデータ項目（上記のFHIIRDocumentプロパティ）を取得し、さらに、Base64デコードし、FHIR(JSON)文字列を取得する~~

~~ここでは、上記の3、４番目のステップでのXMLデータを解析しFHIRの文字列を取得するのみを以下に示す。~~

~~なお、変換を行うにあたり、「FW_J_COMMON_23 Base64ユーティリティ」も利用している。詳細は、当該ソフトウェアフレームワーク機能設計書を参照すること。~~

- ~~XMLデータのJavaBean~~

~~@Data~~

~~@JacksonXmlRootElement(localName = "Document")~~

~~public class Document {~~

~~@JacksonXmlProperty(localName = "FHIIRDocument")~~

~~private String FHIIRDocument;~~

~~@JacksonXmlProperty(localName = "FHIIRDocumentSign")~~

~~private String FHIIRDocumentSign;~~

~~}~~

- ~~XML文字列を解析し、FHIRに変換する例~~

~~既にRestControllerクラスで上記1、2番目のステップを実施した後のビジネスロジックを想定し、入力引数として渡されたXML文字列を解析しFHIRデータ文字列を返却する例を示す。~~

FHIR開発延期により削除

~~public class FhirDataConverter {~~

~~public String~~ ~~convertFhirData(String xmlString) {~~

~~// XMLデータを解析し、Documentクラスにマッピングする。~~

~~XmlMapper xmlMapper = new XmlMapper();~~

~~Document document = xmlMapper.readValue(xmlString, Document.class);~~

~~// FHIRのBase64データを取得。~~

~~String fhirBase64 = document.getFHIIRDocument()~~

~~// Base64デコードし、FHIRの文字列を復元。~~

~~byte\[\] decodedBytes = Base64.getDecoder().decode(fhirBase64);~~

~~// FHIR（JSON）文字列を返却~~

~~return new String(decodedBytes);~~

~~}~~

~~}~~

### 一般的なXMLデータの利用

#### XMLのエクスポート

XML出力の利用例を以下に示す。

エンティティのクラス構成、および、出力ファイルは [4.3.3**エンティティクラスとxmlファイル**](#エンティティクラスとxmlファイル) を参照すること。

@Service

public class XmlExportService {

// Omitted

public void exportToXml(File file) throws JacksonException {

// サンプルデータ作成

List\<Child\> childList = List.of(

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

XmlMapper xmlMapper = XmlMapper.builder()

.enable(SerializationFeature.INDENT_OUTPUT) // (1)

.build();

// 出力

xmlMapper.writeValue(file, parent); // (2)

}

}

1)  PrettyPrintを有効にし、改行やインデントなどを設定したフォーマットでXMLを出力する。

2)  XMLの出力を行う。

#### XMLのインポート

XMLインポートの利用例を以下に示す。

エンティティのクラス構成、および、出力ファイルは [4.3.3**エンティティクラスとxmlファイル**](#エンティティクラスとxmlファイル) を参照すること。

@Service

public class XmlImportService {

// Omitted

public Parent importFromXml(File file) throws JacksonException {

XmlMapper xmlMapper = XmlMapper.builder().build();

return xmlMapper.readValue(file, Parent.class); // (1)

}

}

1)  XMLファイルのインポートを行う。

#### エンティティクラスとxmlファイル

前項で利用したエンティティと、それに伴うXMLファイルを以下に示す。

XML出力のアノテーションの詳細は[Jackson Coreのjavadoc](https://javadoc.io/doc/tools.jackson.core/jackson-core/latest/index.html)を参照すること。

- 親クラス（Parent.java）

@NoArgsConstructor // (1)

@AllArgsConstructor // (1)

@Builder

@Data

public class Parent {

private String name;

private int version;

@JsonInclude(Include.NON_EMPTY) //(2)

private String skipAttribute;

@JsonInclude(Include.ALWAYS) // (3)

private String alwaysAttribute;

@JacksonXmlElementWrapper(localName = "children", useWrapping = true) //(4)

@JacksonXmlProperty(localName = "children") //(5)

private List\<Child\> childList;

}

1)  XMLファイルの取り込み時に必要となるコンストラクタの設定。

2)  NON_EMPTYを設定することで、値が設定されているときのみ出力され、未設定の場合はタグ出力されなくなる。

3)  ALWAYSを設定することで、値が設定されなくてもタグが出力されるようになる。

4)  localNameに指定した値で親タグを作成し、親タグの下に子のタグを出力する。

useWrapping=falseを設定することで、親のタグを出力しないようにすることも可能。

5)  XMLに出力する子のタグ名を指定する。

・子クラス（Child.java）

特筆する事項がないため、説明は省略する。

@AllArgsConstructor

@NoArgsConstructor

@Data

public class Child {

private String name;

private int order;

private String note;

}

・出力されるファイル

\<Parent\>

\<Name\>ParentName\</Name\>

\<version\>1\</version\>

\<alwaysAttribute/\> // (1) (2)

\<children\> // (3)

\<child\> //(4)

\<name\>Child1\</name\>

\<order\>1\</order\>

\<note\>Note1\</note\>

\</child\>

\<child\>

\<name\>Child2\</name\>

\<order\>2\</order\>

\<note\>Note2\</note\>

\</child\>

\</children\>

\</Parent\>

1)  NON_EMPTYを設定した場合、値が空の場合はタグが出力されない。

2)  ALWAYSを設定した場合、値が空の場合でもタグが出力される。

3)  JacksonXmlElementWrapper のLocalNameで指定した名称で親のタグが作成される。

4)  JacksonXmlProperty のLocalNameで指定した名称で子のタグが作成される。

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

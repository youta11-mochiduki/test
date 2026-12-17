# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_03：ボイラープレート排除）

## 機能概要

### 概要

ボイラープレートコードとは、言語仕様上省く事ができない定型的なコードの事である。

ボイラープレートコード（getter/setterメソッドやロガーインスタンスの生成等、言語仕様上、省略できない定型的なコード）の記載を省略可能とし、開発生産性を向上する機能を提供する。

### API一覧

Lombokを利用して実現する。

Lombokの機能を直接利用する方針のため、独自のAPI提供は行わない。

詳細は、[Lombokの公式ドキュメント](https://projectlombok.org/features/)を参照すること。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.projectlombok:lombok | Java言語におけるボイラープレートコードをソースコードから省略するために使用するライブラリ。 |

### コンポーネント構成

LombokのAPI仕様に準ずる。

### 実現方式

#### Lombokとは

Lombok とは、Java言語におけるボイラープレートコードをソースコードから排除するために使用するライブラリである。ボイラープレートコードは本質的なロジックでないため、アプリケーションを実装する上で冗長なコードとなる。Java言語における代表的なボイラープレートコードの使用用途を、以下に記載する。

　•メンバー変数にアクセスするための getter / setter メソッド

　•equals/hashCodeメソッド

　•toStringメソッド

　•コンストラクタの生成

　•リソース(入出力ストリーム等)のクローズ処理

　•ロガーインスタンスの生成

Lombokは、これらのボイラープレートコードをコンパイル時に生成することで、 開発者が実装するソースコード上から冗長なコードを取り除く仕組みを提供している。

## 機能詳細

### API仕様

LombokのAPI仕様に準ずる。

### プロパティ・環境変数

なし

## 利用例

### Lombokアノテーション

以下に、Lombokで用いられる代表的なアノテーションについて説明する。

#### @Data

@Dataを付与することで以下のアノテーションが付与された状態と同様となる。

各アノテーションの詳細については後述する。

　•@Getter

　•@Setter

　•@ToString

　•@EqualsAndHashCode

　•@RequiredArgsConstructor

利用例は下記の通り。

| @Data<br>public class Sample {<br>private String id;<br>private String name;<br>private Integer age;<br>} |
| --- |

#### @Builder

@Builderをクラスに付与することで、ビルダーを生成する。

コンストラクタのパラメータが4つ以上の場合に、@Builderを使用する。

利用例は下記の通り。

| import lombok.Builder;<br>import lombok.ToString;<br>/**<br>* 生徒の成績表をまとめたクラス<br>*/<br>@Builder<br>@ToString<br>public class StudentGrade {<br>//総合評価<br>private final String total;<br>//算数<br>private final String arithmetic;<br>//化学<br>private final String chemistry;<br>//国語<br>private final String language;<br>//英語<br>private final String english;<br>//社会<br>private final String social;<br>//歴史<br>private final String history;<br>} |
| --- |

呼び出し方は以下の通り。

| public class Main {<br>public static void main(String[] args) throws Exception {<br>StudentGrade studentGrade = StudentGrade.builder()<br>.total("A")<br>.arithmetic("C")<br>.chemistry("B")<br>.language("E")<br>.english("D")<br>.social("G")<br>.history("C")<br>.build();<br>System.out.println(studentGrade);<br>}<br>} |
| --- |

**\**

#### @NoArgsConstructor/@AllArgsConstructor

@NoArgsConstructor、@AllArgsConstructorをクラスに付与することで、コンストラクタを生成する。各アノテーションが生成するコンストラクタの特徴は以下の通りである。

- @NoArgsConstructor ：デフォルトコンストラクタ

- @AllArgsConstructor ：全フィールドに対する初期化値を引数にとるコンストラクタ

利用例は下記の通り。

| @NoArgsConstructor<br>@AllArgsConstructor<br>public class Sample {<br>private String id;<br>private String name;<br>private Integer age;<br>} |
| --- |

| Sample.class<br>private String id;<br>private String name;<br>private Integer age;<br>public Sample() {<br>};<br>public Sample (String id, String name, Integer age) {<br>this.id = id;<br>this.name = name;<br>this.age = age;<br>}<br>} |
| --- |

#### @RequiredArgsConstructor

@RequiredArgsConstructorをクラスに付与することで、finalフィールドに対する初期化値を引数にとるコンストラクタを生成する。

以下のSample.javaをコンパイルすると、

| Sample.java<br>@RequiredArgsConstructor<br>public class Sample {<br>private final String id;<br>private final String name;<br>private Integer age;<br>} |
| --- |

以下のSample.classが作られる。

| Sample.class<br>public class Sample {<br>private final String id;<br>private final String name;<br>public Sample(String id, String name) {<br>this.id = id;<br>this.name = name;<br>}<br>} |
| --- |

**<u>データの格納を目的とするクラス（DTO、Entity）に本アノテーションを付与することは想定しない。DTOもしくはEntityに対して本アノテーションを付与する場合は、AP基盤チームに相談すること。</u>**

**<u>以降、記載しているアノテーションを使用する場合は、AP基盤チームに相談すること。</u>**

#### @Getter/@Setter

クラス、またはフィールドに@Getter、@Setterを付与することで、getter、setterを実装できる。

以下のようなSample.javaを実装した場合、

| @Getter<br>@Setter<br>public class Sample {<br>private String id;<br>private String name;<br>private Integer age;<br>} |
| --- |

上記をコンパイルしてSample.classを確認すると、以下の通りになる。

| Sample.class<br>public class Sample {<br>private String name;<br>private Integer age;<br>public String getId() {<br>return this.id;<br>}<br>public String getName() {<br>return this.name;<br>}<br>public Integer getAge() {<br>}<br>public void setId(String id) {<br>this.id = id;<br>}<br>public void setName(String name) {<br>this.name = name;<br>}<br>public void setAge(Integer age) {<br>this.age = age;<br>}<br>} |
| --- |

この例ではclassに対して付与している。特定のフィールドごとに@Getter、@Setterを付与することもできる。

#### @ToString

@ToStringを付与することで、toStringをオーバーライドすることができる。

フィールドに@ToString.excludeを指定することで、ToStringの出力対象から除外することができる。詳細は[Lombokの公式ガイド](https://projectlombok.org/features/ToString)を参照のこと。

| Sample.java<br>@ToString(exclude = “age”)<br>public class Sample {<br>private String id;<br>private String name;<br>private String age;<br>} |
| --- |

| Sample.class<br>private String id;<br>private String name;<br>private String age;<br>@override<br>public String toString() {<br>return “Sample(id=” + this.id + ”, name=” + this.name + “)”);<br>}<br>} |
| --- |

#### @EqualsAndHashCode

@EqualsAndHashCodeを使用することで、equalsとhashCodeがオーバーライドされる。

| Sample.java<br>@EqualsAndHashCode<br>public class Sample {<br>private String name;<br>private int age;<br>} |
| --- |

| Sample.class<br>private String name;<br>private int age;<br>public boolean equals(Object o) {<br>if (o == this) return true;<br>if (!(o instanceof Person)) return false;<br>final Person other = (Person) o;<br>if (!other.canEqual((Object) this)) return false;<br>final Object this$name = this.name;<br>final Object other$name = other.name;<br>if (this$name == null ? other$name != null : !this$name.equals(other$name)) return false;<br>if (this.age != other.age) return false;<br>return true;<br>}<br>public int hashCode() {<br>final int PRIME = 59;<br>int result = 1;<br>final Object $name = this.name;<br>result = result * PRIME + ($name == null ? 0 : $name.hashCode());<br>result = result * PRIME + this.age;<br>return result;<br>}<br>return other instanceof Person;<br>}<br>} |
| --- |

#### @Value

@Valueを付与することで以下のアノテーションが付与され、イミュータブル（変更不可）なオブジェクトとなる。

　•@Getter

　•@ToString

　•@EqualsAndHashCode

　•@AllArgsConstructor

　•クラス及び各フィールドに自動でfinalが付与されるため、finalの付与が不要

　•各フィールドの可視性が自動でprivateになるため、privateの付与が不要

生成時にコンストラクタによって値を設定し、値の変更が不可能になる。

staticConstructorオプションを設定することで、staticなファクトリメソッドを生成できる。

その場合、コンストラクタはprivateに変更されるので、ファクトリメソッドを通さないとインスタンスが生成できなくなる。

### Lombokアノテーションの組み合わせ

Lombokのアノテーションを組み合わせることで、例えば以下のようなクラスオブジェクトを、冗長なコードなしに生成できるようになる。

#### Entityクラス

オブジェクト生成やフィールドの設定に必要な処理を自動で生成する。

　•@Data

　•@Builder ※フィールドが4つ以上の場合は付与を検討すること

　•@NoArgsConstructor and/or @AllArgsConstructor

#### イミュータブルなオブジェクト用のクラス

Builderで生成したオブジェクトをイミュータブル（変更不可）にする。

　•@Value

　•@Builder

## その他

### システム基盤とのインタフェース

なし

### 利用するDBテーブル

なし

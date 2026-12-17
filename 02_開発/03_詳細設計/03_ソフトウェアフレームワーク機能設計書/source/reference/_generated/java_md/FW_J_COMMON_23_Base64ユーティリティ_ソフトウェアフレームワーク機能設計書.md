# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_23：Base64ユーティリティ）

## 機能概要

### 概要

本機能は、Base64のエンコード、およびデコードを行うユーティリティクラスを提供する。

Base64は、バイナリデータ（画像や音声ファイルなど）を、文字列として表現するためのエンコーディング方式で、メールの添付データ送付やURLのエンコーディング等にも利用されている。64種類のASCII文字（A-Z, a-z, 0-9, +, /）を使って、バイナリデータを文字列に変換する。

FHIR開発延期により削除

~~本システムでは、WebAPIでリクエストされるデータ内にBase64エンコードされて埋め込まれたFHIRデータ等を、Base64デコードする用途での利用が想定される。~~

### API一覧

本機能は、Apache Commons Codecライブラリを使用する。

Apache Common Codecの機能を直接利用する方針のため、独自のAPI提供は行わない。

詳細は、[Apache Commons Codecの公式ドキュメント](https://commons.apache.org/proper/commons-codec/apidocs/org/apache/commons/codec/binary/Base64.html)を参照すること。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| commons-codec:commons-codec | Base64のエンコードおよびデコードを行うためのJavaライブラリ。 |

### コンポーネント構成

なし

### 実現方式

なし

## 機能詳細

### API仕様

詳細は、[Apache Commons CodecのAPI仕様](https://commons.apache.org/proper/commons-codec/apidocs/index.html)を参照すること。

- 基本的なユーティリティクラスの詳細：[Base64](https://commons.apache.org/proper/commons-codec/apidocs/org/apache/commons/codec/binary/Base64.html)

- Base64デコードの際に使用するAPI詳細：[Base64InputStream](https://commons.apache.org/proper/commons-codec/apidocs/org/apache/commons/codec/binary/Base64InputStream.html)

- Base64エンコードの際に使用するAPI詳細：[Base64OutputStream](https://commons.apache.org/proper/commons-codec/apidocs/org/apache/commons/codec/binary/Base64OutputStream.html)

### プロパティ／環境変数

なし

### 利用上の注意

数MB～数十MB以上等、大きなデータをエンコード/デコードする場合、OutOfMemoryを防ぐためにストリームの利用を検討すること。

## 利用例

### pom.xml

本機能を利用するためには、以下の依存関係の設定が必要である。

\<dependencies\>

\<dependency\>

\<groupId\> commons-codec\</groupId\>

\<artifactId\>commons-codec\</artifactId\>

\</dependency\>

\</dependencies\>

### Base64エンコード

ここでは、Base64クラスを利用した最も簡単な例を示す。

なお、データサイズが大きいものは、メモリ枯渇によるOutOfMemeoryエラーのリスクがあるためBase64InputStreamを利用すること。

public class Sample {

public void encodeBase64 (String input) {

// omitted

// 文字列のバイト配列をエンコード

String encodeStr = Base64.encodeBase64String(input.getBytes(StandardCharsets.UTF_8));

}

}

### Base64デコード

Base64クラスを利用した最も簡単な例を示す。

なお、データサイズが大きいものは、メモリ枯渇によるOutOfMemeoryエラーのリスクがあるためBase64OutputStreamを利用すること。

public class Sample {

public void decodeBase64 (String input) {

// omitted

byte\[\] decodeBytes = Base64.decodeBase64(input); // 文字列のバイト配列へデコード

String decodeStr = new String(decodeBytes, StandardCharsets.UTF_8);

}

}

## その他

### システム基盤とのインタフェース

なし

### 利用するDBテーブル

なし

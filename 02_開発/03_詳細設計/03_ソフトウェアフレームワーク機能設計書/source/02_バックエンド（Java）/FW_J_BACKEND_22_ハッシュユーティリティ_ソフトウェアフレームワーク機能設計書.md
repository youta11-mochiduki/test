# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_22：ハッシュユーティリティ）

## 機能概要

### 概要

本機能では、ハッシュ値の生成ユーティリティを提供する。

ハッシュ値とは、任意の長さの入力データをハッシュ関数による特定のアルゴリズムを適用し、固定長のデータに変換した値である。一般的なハッシュアルゴリズムとして、MD5、SHA-1、SHA-256、SHA-3、SHA-512等がある。\
MD5およびSHA-1は、異なる入力から同一のハッシュ値を意図的に生成する衝突攻撃の手法が公開されており、データの改ざん検知や同一性の保証に用いるには安全性が不十分である。このため、本機能では利用しないこととする。\
SHA-256は、現時点で実用上十分な安全性が確認されているため、本機能における原則のハッシュアルゴリズムとして使用することとする。SHA-3、SHA-512も利用可能であるが、システム内でのアルゴリズムの統一を図るため、特別な理由がない限りSHA-256を使用すること。\
なお、本機能は高速なハッシュ値の生成を目的としたものであり、パスワードの保存には適さない。パスワードを扱う場合は、bcrypt、scrypt、PBKDF2、Argon2等のパスワードハッシュ専用の方式を別途用いること。

### API一覧

実現には、Apache Software Foundationが提供するオープンソースライブラリであるApache Common CodecのDigestUtilsクラスを使用する。\
Apache Commons Codecの機能を直接利用する方針のため、独自のAPI提供は行わない。

詳細は、[Apache Commons Codecの公式ドキュメント](https://commons.apache.org/proper/commons-codec/apidocs/org/apache/commons/codec/digest/DigestUtils.html)を参照すること。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| commons-codec:commons-codec | データからハッシュ生成を行うためのJavaライブラリ。 |

### コンポーネント構成

なし

### 実現方式

なし

## 機能詳細

### API仕様

Apache Commons CodecのDigestUtilsクラスのAPI仕様に準ずる。詳細は、[Apache Commons Codecの公式ドキュメント](https://commons.apache.org/proper/commons-codec/apidocs/org/apache/commons/codec/digest/DigestUtils.html)を参照すること。

### プロパティ／環境変数

なし

## 利用例

【pom.xml】

```xml
<dependencies>
    <dependency>
        <groupId>commons-codec</groupId>
        <artifactId>commons-codec</artifactId>
    </dependency>
</dependencies>
```

【Javaコード】

ハッシュ値生成について利用例を示す。

```java
public class Sample {

    public void sample(String input) {
        String sha256Hex = DigestUtils.sha256Hex(input); // SHA-256ハッシュ値の生成
    }
}
```

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

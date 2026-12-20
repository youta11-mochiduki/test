# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_21：XMLユーティリティ）

## 機能概要

### 概要

XMLデータをXMLスキーマ（XSD）に対して検証する機能を提供する。

XMLの読み書き（パース、出力）については、本機能では独自のAPIを提供しない。業務側で標準ライブラリ（encoding/xml）を直接利用する。

### 前提条件

前提条件を以下に示す。

- ビルド環境が整っていること。詳細は「[ビルド環境](#ビルド環境)」を参照すること。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| XMLの検証 | ValidXml(xsdPath string, inXml []byte) (*ValidErrors, error) | XMLをXSDに対して検証する。詳細は「[ValidXml](#validxml)」を参照。 |
| 検証エラー情報 | ValidErrors | 検証で検出されたエラーのメッセージ（Messages）を格納する構造体。 |
| エラー種別 | ErrXsdParse、ErrXmlParse、ErrXmlValid、ErrSystem | ValidXmlが返すエラーの種類。errors.Isで判定する。 |
| XSD検証ライブラリの呼び出し（本機能内部で使用） | Xsdvalidate（Init、Cleanup、NewXsdHandlerUrl、NewXmlHandlerMem） | ValidXmlが内部で使用するgo-xsd-validateの呼び出しをまとめたインタフェース。業務側は本インタフェースを使用せず、ValidXmlを呼び出す。 |

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 2 | github.com/terminalstatic/go-xsd-validate | libxml2を使用してXMLを検証する。 |
| 3 | encoding/xml | Go標準ライブラリ。XMLの読み書きに使用する（業務側で直接利用）。 |

### コンポーネント構成

#### コンポーネント図

コンポーネントの相関図を以下に示す。

```mermaid
flowchart TB
    subgraph BL["業務ロジック"]
        direction TB
        Biz["ビジネスロジック"]:::struct
    end

    subgraph FW["ソフトウェアフレームワーク機能"]
        direction TB
        subgraph XV["xmlvalidate"]
            direction TB
            Xsd["Xsdvalidate"]:::iface
            Impl["xsdvalidateImpl"]:::struct
        end
    end

    subgraph OSS["OSS"]
        direction TB
        GoXsd["github.com/terminalstatic/go-xsd-validate"]:::struct
        CRErr["github.com/cockroachdb/errors"]:::struct
    end

    subgraph LEG["凡例"]
        direction TB
        LIface["インタフェース"]:::iface
        LStruct["構造体"]:::struct
    end

    Biz --- Xsd
    Xsd --- Impl
    Impl --- GoXsd
    Impl --- CRErr

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style XV fill:#cce5ff,stroke:#000000
    style FW fill:#ffffff,stroke:#000000
    style BL fill:#ffffff,stroke:#000000
    style OSS fill:#ffffff,stroke:#000000
    style LEG fill:#ffffff,stroke:#000000
```

xmlvalidate（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | Xsdvalidate | XSD検証ライブラリ（go-xsd-validate）を扱うインタフェース。 |
| 3 | xsdvalidateImpl | Xsdvalidateの実装。go-xsd-validateを呼び出す。 |
| 4 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 5 | github.com/terminalstatic/go-xsd-validate | libxml2を使用してXMLを検証する。 |

### 実現方式

go-xsd-validate（libxml2）を使用し、XSDに対してXMLを検証する。処理の流れは「[ValidXml](#validxml)」の処理ロジックを参照。

ライブラリ（libxml2）の初期化（Init）と解放（Cleanup）は呼び出しごとに行う。

## 機能詳細

### API仕様

XMLユーティリティのAPI仕様を以下に示す。

#### ValidXml

XMLデータをXSDに対して検証する。

##### 事前条件

- ビルド環境が整っていること（「[ビルド環境](#ビルド環境)」を参照）。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| xsdPath | string | 要 | XSDファイルのパス。 |
| inXml | \[\]byte | 要 | 検証対象のXMLのバイト列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 検証エラー情報（XSD検証のエラーメッセージ一覧） | \*ValidErrors | XSD検証ライブラリのエラーのメッセージを文字列の配列で保持する。検証エラーがない場合はnil。「例外」を参照。 |
| エラーオブジェクト | error | XSDのパースに失敗した場合（ErrXsdParse）。<br>XMLデータのパースに失敗した場合（ErrXmlParse）。<br>XMLの検証でエラーが検出された場合（ErrXmlValid）。<br>上記以外のエラーが発生した場合（ErrSystem）。<br>「例外」を参照。 |

検証に成功した場合はValidErrors・errorともにnilを返す。

検証エラーのメッセージは下記の構造体（ValidErrors）に格納される。

```golang
type ValidErrors struct {
    Messages []string
}
```

例：Versionの値が不正で、必須項目がない場合。

```text
validerrors.Messages[0] = "message: Element 'Version', attribute 'Value': The value '1.0' does not match the fixed value constraint 'EPD1.0'."
validerrors.Messages[1] = "message: Element 'DispensingDocument': [facet 'minLength'] The value has a length of '0'; this underruns the allowed minimum length of '1'."
```

##### 処理ロジック

1. ライブラリ（libxml2）を初期化する（Init）。初期化に失敗した場合は以降の処理を行わず、ErrSystemを返す。
2. XSDファイルを指定されたパスから読み込む（go-xsd-validateのNewXsdHandlerUrl）。パースに失敗した場合はErrXsdParseを返す。
3. XMLデータをメモリから読み込む（NewXmlHandlerMem）。パースに失敗した場合はErrXmlParseを返す。
4. XSDに対してXMLを検証する（Validate）。検証エラーがある場合はそのメッセージをValidErrors.Messagesに格納し、ErrXmlValidを返す。
5. 2〜4でパースエラー・検証エラー以外のエラー（libxml2のエラー）が発生した場合は、ErrSystemを返す。
6. 処理の終了時にライブラリ（libxml2）を解放する（Cleanup）。

##### 例外

エラーパターンを以下に示す。

| No | ケース | ValidErrors | error型 | errorメッセージ | 対応 |
| --- | --- | --- | --- | --- | --- |
| 1 | XSDフォーマット外のデータ | nil | ErrXsdParse | XSDファイルのパースエラー | 呼出元にエラーを返す（システムエラーとして扱う）。 |
| 2 | XMLフォーマット外のデータ | nil | ErrXmlParse | XMLファイルのパースエラー | 呼出元にエラーを返す（入力データ不正として業務側で扱う）。 |
| 3 | XML検証エラー | 検証エラー情報 | ErrXmlValid | XMLの検証で1件以上のエラー | 検証エラー情報を返す。 |
| 4 | 上記以外のエラー（libxml2の初期化（Init）の失敗、XSD・XMLの読み込みや検証でのlibxml2のエラーなど） | nil | ErrSystem | システムエラー | 呼出元にエラーを返す（システムエラーとして扱う）。 |

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。  
なし。

### XSD検証の基本例

XSDによる検証の基本的な例を以下に示す。

#### 検証のサンプル

XMLファイルをXSDファイルに対して検証する例を示す。XSDで必須の要素（nickname）がXMLにないため、検証エラーとなる。

**XMLファイル（検証対象）**

```xml
<?xml version="1.0"?>
<class>
    <student rollno="493">
        <firstname>Vaneet</firstname>
        <lastname>Gupta</lastname>
        <!-- <nickname>Van</nickname> -->
        <marks>95</marks>
    </student>
</class>
```

**XSDファイル（検証基準）**

```xml
<?xml version="1.0"?>
<xs:schema xmlns:xs="http://www.w3.org/2001/XMLSchema">
    <!-- classはルート要素 -->
    <xs:element name="class">
        <xs:complexType>
            <xs:sequence>
                <!-- studentは0回以上出現できる -->
                <xs:element name="student" type="StudentType" minOccurs="0" maxOccurs="unbounded"/>
            </xs:sequence>
        </xs:complexType>
    </xs:element>

    <xs:complexType name="StudentType">
        <xs:sequence>
            <!-- firstnameはminOccurs省略時の既定値（1回）で必須 -->
            <xs:element name="firstname" type="xs:string"/>
            <!-- lastnameはminOccurs省略時の既定値（1回）で必須 -->
            <xs:element name="lastname" type="xs:string"/>
            <!-- nicknameはminOccurs省略時の既定値（1回）で必須 -->
            <xs:element name="nickname" type="xs:string"/>
            <!-- marksは正の整数 -->
            <xs:element name="marks" type="xs:positiveInteger"/>
        </xs:sequence>
        <!-- rollnoは属性。use指定がないため省略可 -->
        <xs:attribute name="rollno" type="xs:positiveInteger"/>
    </xs:complexType>
</xs:schema>
```

検証の流れを以下に示す。

```mermaid
flowchart LR
    XML["XMLファイル（検証対象）"]:::struct --> V["xmlvalidate（XSD検証）"]:::struct
    XSD["XSDファイル（検証基準）"]:::struct --> V
    V --> R["検証エラー：nicknameがない"]

    classDef struct fill:#ffffff,stroke:#000000
```

上記の場合、XSDで必須のnicknameがXMLにないため、以下の検証エラーを返す。

```text
message: Element 'marks': This element is not expected. Expected is ( nickname ).
```

## 利用例

XML検証の実装例を以下に示す。

### XMLの検証

```golang
package main

// (1) インポート
import (
    "os"
    "strings"

    "github.com/cockroachdb/errors"
    customerrors "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/xmlvalidate"
)

// omitted

func (s *SampleService) Execute() error {

    xsdFilePath := "./resource/xsd/ED.xsd"
    xmlPath := "./resource/xml/sample.xml"

    // (2) 検証対象のXMLファイルを読み込む
    inXml, err := os.ReadFile(xmlPath)
    if err != nil {
        // ファイルの読み込みに失敗した場合
        return errors.Wrap(err, "file read error")
    }

    // (3) 関数の呼び出し
    res, err := xmlvalidate.ValidXml(xsdFilePath, inXml)

    // (4) エラーハンドリング
    switch {
    case err == nil:
        // 検証に成功した場合は後続処理に進む
    case errors.Is(err, xmlvalidate.ErrXmlValid):
        // 検証エラーの場合は検証エラー情報のメッセージを業務エラーに詰めて返す
        return customerrors.NewBusinessErrorWithCause(err, message.W_SAMPLE_5001, strings.Join(res.Messages, "\n"))
    case errors.Is(err, xmlvalidate.ErrXmlParse):
        // XMLのパースエラーは入力データ不正として返す
        return customerrors.NewValidationErrorWithCause(err, message.W_SAMPLE_2001)
    default:
        // ErrXsdParse、ErrSystemはシステムエラーとして返す
        return customerrors.NewSystemError(err, message.E_SAMPLE_9001)
    }

    // omitted（後続処理）
    return nil
}
```

- （1） インポートするパッケージ。
- （2） 検証対象のXMLファイルを読み込む。
- （3） ValidXmlでXMLを検証する。
- （4） エラーの種類に応じて処理を分ける。メッセージID（message.W_SAMPLE_5001 など）は業務で定義したものを使用する。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

「[ビルド環境](#ビルド環境)」を参照。

### 利用するDBテーブル

### ビルド環境

本機能は、go-xsd-validate（github.com/terminalstatic/go-xsd-validate）を使用するため、次の環境が必要となる。

- libxml2-develがインストールされていること。libxml2-develのインストールについては[ライブラリのReadme](https://github.com/terminalstatic/go-xsd-validate#readme)を参照すること。

go-xsd-validateはcgoでlibxml2を呼び出すため、cgoを有効にしてビルドする必要がある。

- gccがインストールされていること。
- Goの環境変数CGO_ENABLEDが"1"に設定されていること。

```shell
$ go env -w CGO_ENABLED="1"
$ go env
CGO_ENABLED="1"
```

CGO_ENABLEDが"1"に設定されていない場合はビルド時に"undefined: xsdvalidate"のエラーとなる。

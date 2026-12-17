# ソフトウェアフレームワーク機能設計書（FW_G_COMMON_11：XMLパーサ・スキーマチェック）

## 機能概要

### 概要

XMLデータに対し、パース処理を行う機構を提供する。

### 前提条件

前提条件を以下に示す。

- ビルド環境が整っていること。詳細は[4.1 ビルド環境](#user-content-ビルド環境)を参照されたい。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 2 | github.com/terminalstatic/go-xsd-validate | libxml2を使用してXMLを検証する。 |

### コンポーネント

#### コンポーネント図

コンポーネントの相関図を以下に示す。

![](images/xmlvalidate_component.png)

xmlvalidate（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | ビジネスロジック。<br>ビジネスロジックの構造体。ビジネスロジックの関数、フィールドを使用するため、ビジネスロジック毎に実装する。 |
| 2 | Xsdvalidate | XMLパーサのインターフェイス。 |
| 3 | xsdvalidateImpl | XMLパーサの構造体。 |
| 4 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 5 | github.com/terminalstatic/go-xsd-validate | libxml2を使用してXMLを検証する。 |

## 機能詳細

### API仕様

XMLパーサ・スキーマチェックのAPI仕様を以下に示す。

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | ValidXml | XMLデータの検証。 | 引数 | string | XSDパス | XSD格納パス。 |
| 1 | ValidXml | XMLデータの検証。 | 引数 | \[\]byte | XMLデータ | 検証対象のXMLバイト文字列。 |
| 1 | ValidXml | XMLデータの検証。 | 戻値 | \*ValidErrors | ポインタ | バリデーションエラー情報。<br>XSDバリデーションライブラリのエラー構造体をstring配列に格納。 ※1 |
| 1 | ValidXml | XMLデータの検証。 | 戻値 | error | エラーオブジェクト※1 | XSDがパースに失敗した場合。<br>XMLデータがパースに失敗した場合。<br>XMLの検証でエラーが発生した場合。 |

※1 エラーパターンを以下にまとめる。

| No | ケース | ValidErrors | error型 | errorメッセージ | 対応 |
| --- | --- | --- | --- | --- | --- |
| 1 | xsdフォーマット外のデータ | nil | ErrXsdParse | XSDファイルのパースエラー | エラー処理（回復見込みのないエラー）。 |
| 2 | xmlフォーマット外のデータ | nil | ErrXmlParse | XMLファイルのパースエラー | 結果を返却。 |
| 3 | xml検証エラー | チェック結果 | ErrXmlValid | XMLのバリデーションで１件以上のエラー | 結果リストを返却。 |
| 4 | その他（環境問題）等エラー | nil | ErrSystem | システムエラー | エラー処理（回復見込みのないエラー）。 |

ValidErrorsは下記構造体に格納される。

```golang
type ValidErrors struct {
    Messages []string
}
```

例）Version不正・項目必須不正の場合。

```
validerrors.Messages[0] = "message: Element 'Version', attribute 'Value': The value '1.0' does not match the fixed value constraint 'EPD1.0'."
validerrors.Messages[1] = "message: Element 'DispensingDocument': [facet 'minLength'] The value has a length of '0'; this underruns the allowed minimum length of '1'."
```

### プロパティ

本機能で使用するプロパティを以下に示す。  
なし。

### XSD検証の基本例

XSDによる検証の基本的な例を示す。

![](images/xmlvalidate_xsd_xml_relation.png)

上記の場合、nicknameがXSDで定義されているにもかかわらず、xmlに設定されていない為、以下結果を返す。

```
message: Element 'marks': This element is not expected. Expected is ( nickname ).
```

## 使用例

XML検証の実装例を以下に示す。

ビジネスロジック

```golang
package main

// (1) インポート
import (
        "ioutil"
        "os"
        "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/xmlvalidate"
)

// omitted

func (s *SampleService) Execute(request events.APIGatewayProxyRequest) (events.APIGatewayProxyResponse, error) {

    xsdFilePath := "./resource/xsd/ED.xsd"
    
    // omitted
    // (2) 事前情報（検証対象）を取得
    xmlFile, err := os.Open(path)
    if err != nil {
        // FileOpenに失敗した場合
        // omitted
        return nil, errors.Wrap(err, "file open error")
    }
    defer xmlFile.Close()
    inXml, err := ioutil.ReadAll(xmlFile)
    if err != nil {
        // FileReadに失敗した場合
        // omitted
        return nil, errors.Wrap(err, "file read error")
    }
    // (3) 関数の呼び出し
    res, err := xmlvalidate.ValidXml(xsdFilePath, inXml)
    // (4) エラーハンドリング
    if errors.Is(err, xmlvalidate.ErrSystem) {
        // omitted
        return nil, err
    } else if errors.Is(err, xmlvalidate.ErrXsdParse) {
        // omitted
        return nil, err
    } else if errors.Is(err, xmlvalidate.ErrXmlParse) {
        // omitted
        return nil, err
    } else if errors.Is(err, xmlvalidate.ErrXmlValid) {
        // omitted
        return nil, err
    }
    //後続処理
}
```

- （1） インポートするパッケージ。
- （2） 事前情報（検証対象）を取得。
- （3） 関数の呼び出し。
- （4） エラーハンドリング。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

### ビルド環境

本機能は"github.com/terminalstatic/go-xsd-validate"パッケージを使用している為、 このパッケージを使用するには以下環境が必要となる。

・libxml2-develがインストールされていること。  
libxml2-develのインストールについては[ライブラリのReadme](https://github.com/terminalstatic/go-xsd-validate#readme)を参照されたい。

libxml2-develを使用するためにはクロスコンパイルが必要。  
・gccがインストールされていること。  
・GO環境変数 CGO_ENABLEDが"1"に設定されていること。

```shell
$ go env -w CGO_ENABLED="1"
$ go env
CGO_ENABLED="1"
```

設定されていない場合、"undefined: xsdvalidate"のエラーとなる。

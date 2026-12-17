# ソフトウェアフレームワーク機能設計書（FW_G_COMMON_08：メッセージ管理）

## 機能概要

### 概要

メッセージの設定変更をしやすくするよう、メッセージを設定ファイルに切り出し、メッセージIDに対応するメッセージを取得する機能を提供する。

### 前提条件

前提条件を以下に示す。

- メッセージファイルが存在していること。

- メッセージIDマッピングファイルが存在していること。

※それぞれのファイルについては[設定ファイル](#設定ファイル)を参照されたい。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 利用ライブラリ説明 |
| --- | --- | --- |
| 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 2 | gopkg.in/yaml.v3 | YAMLをエンコードおよびデコードする。 |

### コンポーネント

#### コンポーネント図

コンポーネントの相関図を以下に示す。

![](images/message_component.png)

message（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | コンポーネント概要 |
| --- | --- | --- |
| 1 | ビジネスロジック | ビジネスロジック。<br>ビジネスロジックの構造体。ビジネスロジックの関数、フィールドを使用するため、ビジネスロジック毎に実装する。 |
| 2 | MessageSource | メッセージのインタフェース。 |
| 3 | Message | メッセージの構造体。 |
| 4 | embedresource | 埋め込みリソース、メッセージ定義など。 |
| 5 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 6 | gopkg.in/yaml.v3 | YAMLをエンコードおよびデコードする。 |

## 機能詳細

### API仕様

メッセージ管理のAPI仕様を以下に示す。

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | LoadMessage | 指定するファイルからメッセージをマップに一括取得する。 | 引数 | \[\]byte | メッセージ | 業務処理に関連するファイルデータやファイルパスを保持するオブジェクト。 |
| 1 | LoadMessage | 指定するファイルからメッセージをマップに一括取得する。 | 引数 | \[\]byte | メッセージIDマッピング情報 | メッセージIDと対応する情報をバイナリ形式で格納したデータ。 |
| 1 | LoadMessage | 指定するファイルからメッセージをマップに一括取得する。 | 戻値 | error | エラーオブジェクト | - |
| 1 | LoadMessage | 指定するファイルからメッセージをマップに一括取得する。 | 戻値 | なし | - | - |
| 2 | GetMessage | 指定されたメッセージIDに紐づくメッセージを取得する。 | 引数 | string | メッセージID | メッセージマップに紐づくキー。 |
| 2 | GetMessage | 指定されたメッセージIDに紐づくメッセージを取得する。 | 引数 | ...any ※1 | 埋め込み文字（可変長配列） | メッセージに埋め込む文字列。 |
| 2 | GetMessage | 指定されたメッセージIDに紐づくメッセージを取得する。 | 戻値 | string | 文字列型 | マップから取得したメッセージIDに対応するメッセージ。 |
| 2 | GetMessage | 指定されたメッセージIDに紐づくメッセージを取得する。 | 戻値 | error | エラーオブジェクト。 | メッセージIDが空文字の場合。<br>メッセージマップからメッセージの取得に失敗した場合。 |
| 3 | GetMessageObj | 指定された内部メッセージIDに紐づくメッセージ構造体オブジェクトを取得する。 | 引数 | string | メッセージID | メッセージマップに紐づくキー。 |
| 3 | GetMessageObj | 指定された内部メッセージIDに紐づくメッセージ構造体オブジェクトを取得する。 | 引数 | ...any ※1 | 埋め込み文字（可変長配列） | メッセージに埋め込む文字列。 |
| 3 | GetMessageObj | 指定された内部メッセージIDに紐づくメッセージ構造体オブジェクトを取得する。 | 戻値 | \*Message<br>メッセージ構造体{内部メッセージID,外部メッセージID,メッセージ内容} | ポインタ | マップ、マッピングファイルから取得したメッセージと外部メッセージで作成するメッセージオブジェクト。 |
| 3 | GetMessageObj | 指定された内部メッセージIDに紐づくメッセージ構造体オブジェクトを取得する。 | 戻値 | error | エラーオブジェクト | メッセージIDが空文字の場合。<br>メッセージマップからメッセージの取得に失敗した場合。 |
| 4 | GetOutsideMessage | 外部メッセージIDとメッセージを取得する。<br>メッセージIDが存在しない場合、エラーオブジェクトを返却する。 | 引数 | string | ID | メッセージ定義で定義されているID。 |
| 4 | GetOutsideMessage | 外部メッセージIDとメッセージを取得する。<br>メッセージIDが存在しない場合、エラーオブジェクトを返却する。 | 引数 | …any | 埋め込み文字（可変長配列） | メッセージに埋め込む文字列。 |
| 4 | GetOutsideMessage | 外部メッセージIDとメッセージを取得する。<br>メッセージIDが存在しない場合、エラーオブジェクトを返却する。 | 戻値 | string | 文字列型 | 外部メッセージID。 |
| 4 | GetOutsideMessage | 外部メッセージIDとメッセージを取得する。<br>メッセージIDが存在しない場合、エラーオブジェクトを返却する。 | 戻値 | string | 文字列型 | メッセージ。 |
| 4 | GetOutsideMessage | 外部メッセージIDとメッセージを取得する。<br>メッセージIDが存在しない場合、エラーオブジェクトを返却する。 | 戻値 | error | エラーオブジェクト | - |

※1：Sprintfを使用するため下記の型のいずれかでないといけない。  
論理値  
符号付き整数  
符号なし整数  
浮動小数点数  
複素数  
文字列  
スライス  
ポインタ

### プロパティ

本機能で使用するプロパティを以下に示す。  
なし

### 設定ファイル

メッセージファイルにはメッセージID※1とメッセージ※2を登録する。  
メッセージIDマッピングファイルには内部メッセージID（メッセージID）と外部メッセージID（レスポンスに設定するID）の紐付けを登録する。  
これらの設定ファイルはyaml形式で設定する。また、可読性と読み込み処理の簡便さを両立するため、embedを用いてバイト配列として変数に設定することを推奨する。

ソフトウェアフレームワークではパッケージごとで設定ファイルを持つと管理が煩雑になるため、設定ファイル読み込み用のembedresourceパッケージにて一括で管理する。

設定ファイルは初期化時に読み込まれ、マップに設定される。

※1：メッセージIDの設定は開発ガイドラインの「01_名称付与基準.xlsx」を参照されたい。

※2：メッセージに設定する埋め込み文字の、フォーマット指定を以下に示す。

| 型                              | verb |
| --- | --- |
| デフォルト                      | %v   |
| 論理値（bool）                  | %t   |
| 符号付き整数（int, int8など）   | %d   |
| 符号なし整数（uint, uint8など） | %d   |
| 浮動小数点数（float64など）     | %g   |
| 複素数（complex128など）        | %g   |
| 文字列（string）                | %s   |
| チャネル（chan）                | %p   |
| ポインタ（pointer）             | %p   |

## 使用例

使用例を以下に示す。

初期化処理

```golang

//go:embed messages.yaml
var Messages_yaml []byte
//go:embed msg_id_mapping.yaml
var MsgIdMappingBinary []byte

// 業務の初期化処理
func initBiz(ac component.ApplicationContext, r *gin.Engine) {

    // メッセージの設定
    msg := ac.GetMessageSource()

    // メッセージファイル、メッセージIDマッピングファイルの読み込み（1）
    msg.LoadMessage(Messages_yaml, MsgIdMappingBinary)
    if err != nil {
        panic(err)
    }

    // ビジネスロジックの作成（2）
    sampleService := service.New(msg)

    // omitted
}
```

- （1） メッセージの読み込み処理。
- （2） ビジネスロジック初期化時に、componentからメッセージ管理機能を取得し、ビジネスロジックで利用できる状態にする。

ビジネスロジック

```golang
// インポート （1）
import (
    "fmt"

    "github.com/cockroachdb/errors"
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/message"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// ビジネスロジック構造体の定義
type sampleServiceImpl struct {
    messageApp message.MessageSource
}

// 初期化処理（2）
func New(messageApp message.MessageSource) SampleService {
    return &sampleServiceImpl{
        messageApp: messageApp,
    }
}

// 業務処理（3）
func (s *sampleServiceImpl)Execute() (*entity.Sample, error) {

    str := "message"

    // 指定されたメッセージIDに紐づくメッセージを取得する
    msg, err := s.messageApp.GetMessage("i.oniw.0001", str)
    // エラー処理（4）
    if err != nil {
        // 実行結果がエラーだった場合
        // omitted
    }

    // 指定された内部メッセージIDに紐づくメッセージ構造体オブジェクトを取得する
    msgObj, err := s.messageApp.GetMessage("i.oniw.0001", str)
    // エラー処理（4）
    if err != nil {
        // 実行結果がエラーだった場合
        // omitted
    }
}
```

- （1） インポートするパッケージ。
- （2） ビジネスロジック構造体の初期化処理、メッセージ管理機能を受け取りフィールドにセットする。
- （3） ビジネスロジックの実行処理。
- （4） エラー処理。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

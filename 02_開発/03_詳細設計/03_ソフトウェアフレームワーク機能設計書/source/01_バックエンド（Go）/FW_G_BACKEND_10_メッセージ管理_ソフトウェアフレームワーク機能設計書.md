# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_10：メッセージ管理）

## 機能概要

### 概要

メッセージの設定変更をしやすくするよう、メッセージを設定ファイルに切り出し、メッセージIDに対応するメッセージを取得する機能を提供する。

#### メッセージID

メッセージIDとは、メッセージを取得する際にキーとなるIDである。

エラーのメッセージIDはエラーコードの役割も持つ。ログ出力などアプリケーション全体で管理され、ログの運用監視、障害解析にも利用される。

同一のメッセージを使用したい場合は同一のIDを使用する。別のIDで同一のメッセージを登録してはならない。
メッセージファイルが複数ある場合でも、同一のメッセージIDを複数のファイルで定義してはならない。

メッセージIDの付与ルールは「[名称付与基準](https://pmwbv-portalv002.almcloud.nttdata.com/ads/7217VGdHpf/kenpoapp/_git/guideline?path=%2Fdocs%2F10_%E5%90%8D%E7%A7%B0%E4%BB%98%E4%B8%8E%E5%9F%BA%E6%BA%96%2F03_%E5%90%8D%E7%A7%B0%E4%BB%98%E4%B8%8E%E5%9F%BA%E6%BA%96_ID.md&version=GBmain&_a=preview&anchor=6.-%E3%83%87%E3%83%BC%E3%82%BF%E3%83%BB%E3%83%A1%E3%83%83%E3%82%BB%E3%83%BC%E3%82%B8%E3%83%BB%E3%82%B9%E3%82%B1%E3%82%B8%E3%83%A5%E3%83%BC%E3%83%ABid)」に従う。複数のAPが動作するシステム全体で、異なるメッセージに同一のIDが割り当てられないよう、一意性を保証すること。

メッセージIDの先頭の区分と、対応するログレベルは次のとおりである（区分の詳細は「[名称付与基準](https://pmwbv-portalv002.almcloud.nttdata.com/ads/7217VGdHpf/kenpoapp/_git/guideline?path=%2Fdocs%2F10_%E5%90%8D%E7%A7%B0%E4%BB%98%E4%B8%8E%E5%9F%BA%E6%BA%96%2F03_%E5%90%8D%E7%A7%B0%E4%BB%98%E4%B8%8E%E5%9F%BA%E6%BA%96_ID.md&version=GBmain&_a=preview&anchor=6.-%E3%83%87%E3%83%BC%E3%82%BF%E3%83%BB%E3%83%A1%E3%83%83%E3%82%BB%E3%83%BC%E3%82%B8%E3%83%BB%E3%82%B9%E3%82%B1%E3%82%B8%E3%83%A5%E3%83%BC%E3%83%ABid)」に従う）。

| 区分 | 用途 | 対応するログレベル |
| --- | --- | --- |
| i | 情報メッセージ | INFO |
| w | 警告メッセージ、業務エラー | WARN |
| e | システムエラー | ERROR |

#### 外部メッセージIDのマッピング

本システムでは、連携システムのメッセージIDのコード体系と、本システムのコード体系が異なる場合がある。その際、連携システム側のコード体系に適合したメッセージIDを連携システムに返却する必要がある。

本機能では、内部メッセージID（本システム内で使用するメッセージID）を外部メッセージID（連携システムで使用するメッセージID）に変換する処理を提供する。マッピングが必要な業務APでは、メッセージIDマッピングファイルを作成する。

### 前提条件

前提条件を以下に示す。

- メッセージファイルが存在していること。

- メッセージIDマッピングファイルは、外部メッセージIDが必要な業務APでのみ作成する。作成しない場合、外部メッセージIDは空文字となる。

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

```mermaid
flowchart TB
    subgraph BL["業務ロジック"]
        Biz["ビジネスロジック"]:::struct
    end

    subgraph FW["ソフトウェアフレームワーク機能"]
        subgraph MSG["message"]
            direction TB
            MessageSource("MessageSource"):::iface
            Message["Message"]:::struct
            Embed["embedresource"]:::struct

            MessageSource --- Message
            Message --- Embed
        end
    end

    subgraph OSS["OSS"]
        direction TB
        Errors["github.com/cockroachdb/errors"]:::struct
        Yaml["gopkg.in/yaml.v3"]:::struct

        %% 見えない線で縦に並べる
        Errors ~~~ Yaml
    end

    subgraph LEGEND["凡例"]
        LegendIf("インターフェイス"):::iface
        LegendSt["構造体"]:::struct

        %% 見えない線で縦書きにする
        LegendIf ~~~ LegendSt
    end

    Biz --- MSG
    Message --- Errors
    Message --- Yaml

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style MSG fill:#cce5ff,stroke:#000000
```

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

設定ファイルの扱いは、以下のとおりである。

- メッセージIDマッピングファイルは、空の場合も読み込みエラーとならない。
- 外部メッセージIDは、マッピングファイルに定義されていない内部メッセージIDの場合、空文字となる（エラーにはならない）。
- ソフトウェアフレームワーク共通のメッセージ（embedresourceパッケージ）は、業務のメッセージと同じメッセージIDが定義されている場合、共通側のメッセージが優先される。業務側でフレームワーク共通のメッセージIDを使用しないこと。
- 設定ファイルの拡張子は、実装に合わせて「.yml」とする（使用例の「.yaml」の記載は、実装に合わせて修正すること）。

※1：メッセージIDの設定は開発ガイドラインの「[10_名称付与基準](https://pmwbv-portalv002.almcloud.nttdata.com/ads/7217VGdHpf/kenpoapp/_git/guideline?path=%2Fdocs%2F10_%E5%90%8D%E7%A7%B0%E4%BB%98%E4%B8%8E%E5%9F%BA%E6%BA%96%2F03_%E5%90%8D%E7%A7%B0%E4%BB%98%E4%B8%8E%E5%9F%BA%E6%BA%96_ID.md&version=GBmain&_a=preview&anchor=6.-%E3%83%87%E3%83%BC%E3%82%BF%E3%83%BB%E3%83%A1%E3%83%83%E3%82%BB%E3%83%BC%E3%82%B8%E3%83%BB%E3%82%B9%E3%82%B1%E3%82%B8%E3%83%A5%E3%83%BC%E3%83%ABid)」を参照されたい。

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

本システムの場合、集約例外ハンドリングやロギングといったソフトウェアフレームワーク機能を利用することで、業務開発者が直接メッセージを取得するケースは少ない。ここでは、メッセージIDからメッセージを取得する利用例を示す。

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

    // (1) メッセージファイル、メッセージIDマッピングファイルの読み込み
    msg.LoadMessage(Messages_yaml, MsgIdMappingBinary)
    if err != nil {
        panic(err)
    }

    // (2) ビジネスロジックの作成
    sampleService := service.New(msg)

    // omitted
}
```

- （1） メッセージの読み込み処理。
- （2） ビジネスロジック初期化時に、componentからメッセージ管理機能を取得し、ビジネスロジックで利用できる状態にする。

ビジネスロジック

```golang
// (1) インポート
import (
    "fmt"

    "github.com/cockroachdb/errors"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/message"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// ビジネスロジック構造体の定義
type sampleServiceImpl struct {
    messageApp message.MessageSource
}

// (2) 初期化処理
func New(messageApp message.MessageSource) SampleService {
    return &sampleServiceImpl{
        messageApp: messageApp,
    }
}

// (3) 業務処理
func (s *sampleServiceImpl)Execute() (*entity.Sample, error) {

    str := "message"

    // 指定されたメッセージIDに紐づくメッセージを取得する
    msg, err := s.messageApp.GetMessage("i.oniw.0001", str)
    // (4) エラー処理
    if err != nil {
        // 実行結果がエラーだった場合
        // omitted
    }

    // 指定された内部メッセージIDに紐づくメッセージ構造体オブジェクトを取得する
    msgObj, err := s.messageApp.GetMessageObj("i.oniw.0001", str)
    // (4) エラー処理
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

### メッセージIDの定数定義

メンテナンス性を考慮し、メッセージIDの文字列は定数として定義しておくことを推奨する。

```golang
package message

// メッセージIDの定数定義（実装のcode.goと同じ命名規則に従う）
const (
    I_B01_0001 = "i.B01.0001"
    W_B01_8001 = "w.B01.8001"
    E_COMN_9001 = "e.comn.9001"
)
```

### メッセージファイルの作成例

メッセージファイルは、メッセージIDとメッセージを1対1で対応させて記述する。埋め込み文字は`fmt.Sprintf`のフォーマット（`%s`など）で指定する（「[設定ファイル](#設定ファイル)」の表を参照）。

```yaml
i.B01.0001: "ホテル情報[id=%s]を取得しました。"
w.B01.8001: "ホテル情報[id=%s]の登録に失敗しました。"
e.comn.9001: "システムエラーが発生しました。"
```

### メッセージIDマッピングファイルの作成例

メッセージIDマッピングファイルは、内部メッセージIDと外部メッセージIDを1対1で対応させて記述する。外部メッセージIDは、連携システムのコード体系に合わせて定義する。

```yaml
w.B01.8001: "EPSB3036E"
```

### 外部メッセージIDの取得

内部メッセージIDに紐づく外部メッセージIDとメッセージを取得する例を以下に示す。

```golang
// (1) 内部メッセージID w.B01.8001 に紐づく外部メッセージIDとメッセージを取得する
externalID, msg, err := s.messageApp.GetOutsideMessage(W_B01_8001, "hotel-001")
if err != nil {
    // omitted
}
```

- （1） 内部メッセージIDを指定すると、メッセージIDマッピングファイルの外部メッセージIDと、メッセージファイルのメッセージを返却する。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

- 国際化（多言語対応）は行わない。
- メッセージ文言には、環境依存文字（機種依存文字、外字など）を使用しない。
- メッセージファイルの文字コードはUTF-8とする。

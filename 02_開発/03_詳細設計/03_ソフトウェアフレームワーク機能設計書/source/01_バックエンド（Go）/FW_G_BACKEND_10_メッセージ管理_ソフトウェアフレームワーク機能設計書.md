# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_10：メッセージ管理）

## 機能概要

### 概要

メッセージを変更しやすくするため、メッセージを設定ファイルに切り出し、メッセージIDに対応するメッセージを取得する機能を提供する。

#### メッセージID

メッセージIDとは、メッセージを取得する際にキーとなるIDである。

エラーのメッセージIDはエラーコードの役割も持つ。ログ出力などアプリケーション全体で管理し、ログの運用監視や障害解析にも利用する。

同一のメッセージを使用したい場合は同一のIDを使用する。別のIDで同一のメッセージを登録してはならない。

メッセージ定義ファイルが複数ある場合でも、同一のメッセージIDを複数のファイルで定義してはならない。

メッセージIDの付与ルールは【[名称付与基準](https://pmwbv-portalv002.almcloud.nttdata.com/ads/7217VGdHpf/kenpoapp/_git/guideline?path=%2Fdocs%2F10_%E5%90%8D%E7%A7%B0%E4%BB%98%E4%B8%8E%E5%9F%BA%E6%BA%96%2F03_%E5%90%8D%E7%A7%B0%E4%BB%98%E4%B8%8E%E5%9F%BA%E6%BA%96_ID.md&version=GBmain&_a=preview&anchor=6.-%E3%83%87%E3%83%BC%E3%82%BF%E3%83%BB%E3%83%A1%E3%83%83%E3%82%BB%E3%83%BC%E3%82%B8%E3%83%BB%E3%82%B9%E3%82%B1%E3%82%B8%E3%83%A5%E3%83%BC%E3%83%ABid)】に従う。複数のAPが動作するシステム全体で、異なるメッセージに同一のIDが割り当てられないよう、一意性を保証すること。

メッセージIDの先頭のレベルと、対応するログレベルは次のとおりである（詳細は【[名称付与基準](https://pmwbv-portalv002.almcloud.nttdata.com/ads/7217VGdHpf/kenpoapp/_git/guideline?path=%2Fdocs%2F10_%E5%90%8D%E7%A7%B0%E4%BB%98%E4%B8%8E%E5%9F%BA%E6%BA%96%2F03_%E5%90%8D%E7%A7%B0%E4%BB%98%E4%B8%8E%E5%9F%BA%E6%BA%96_ID.md&version=GBmain&_a=preview&anchor=6.-%E3%83%87%E3%83%BC%E3%82%BF%E3%83%BB%E3%83%A1%E3%83%83%E3%82%BB%E3%83%BC%E3%82%B8%E3%83%BB%E3%82%B9%E3%82%B1%E3%82%B8%E3%83%A5%E3%83%BC%E3%83%ABid)】に従う）。

| レベル | 用途 | 対応するログレベル |
| --- | --- | --- |
| i | 情報メッセージ | INFO |
| w | 警告メッセージ、業務エラー | WARN |
| e | システムエラー | ERROR |

#### 外部メッセージIDのマッピング

本システムでは、連携システムのメッセージIDのコード体系と、本システムのコード体系が異なる場合がある。その場合は、連携システム側のコード体系に適合したメッセージIDを連携システムに返す必要がある。

本機能では、内部メッセージID（本システム内で使用するメッセージID）を外部メッセージID（連携システムで使用するメッセージID）に変換する処理を提供する。マッピングが必要な業務APでは、メッセージIDマッピングファイルを作成する。

### 前提条件

前提条件を以下に示す。

- メッセージ定義ファイルが存在していること。
- メッセージIDマッピングファイルは、外部メッセージIDが必要な業務APでのみ作成する。作成しない場合、外部メッセージIDは空文字となる。

※それぞれのファイルについては「[設定ファイル](#設定ファイル)」を参照すること。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| メッセージの読み込み | MessageSource.LoadMessage(bizfile []byte, msgIdMappingBinary []byte) error | メッセージ定義ファイルとメッセージIDマッピングファイルの内容を読み込み、マップに設定する。詳細は「[MessageSource.LoadMessage](#messagesourceloadmessage)」を参照。 |
| メッセージの取得 | MessageSource.GetMessage(msgId string, args ...any) (string, error) | メッセージIDに対応するメッセージを取得する。詳細は「[MessageSource.GetMessage](#messagesourcegetmessage)」を参照。 |
| メッセージ構造体の取得 | MessageSource.GetMessageObj(msgId string, args ...any) (\*Message, error) | 内部メッセージIDに対応するメッセージ構造体を取得する。詳細は「[MessageSource.GetMessageObj](#messagesourcegetmessageobj)」を参照。 |
| 外部メッセージIDとメッセージの取得 | MessageSource.GetOutsideMessage(id string, args ...any) (string, string, error) | 内部メッセージIDに対応する外部メッセージIDとメッセージを取得する。詳細は「[MessageSource.GetOutsideMessage](#messagesourcegetoutsidemessage)」を参照。 |

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 2 | gopkg.in/yaml.v3 | YAMLをエンコードおよびデコードする。 |

### コンポーネント構成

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
        LegendIf("インタフェース"):::iface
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

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | MessageSource | メッセージのインタフェース。 |
| 3 | Message | メッセージの構造体。 |
| 4 | embedresource | 埋め込みリソース（メッセージ定義など）。 |
| 5 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 6 | gopkg.in/yaml.v3 | YAMLをエンコードおよびデコードする。 |

### 実現方式

メッセージ定義ファイルとメッセージIDマッピングファイルの内容を初期化時に読み込んでマップに設定し、メッセージIDをキーにメッセージを取得する。

#### 設定ファイル

メッセージ定義ファイルにはメッセージID（※2）とメッセージ（※3）を登録する。

メッセージIDマッピングファイルには、内部メッセージID（メッセージID）と外部メッセージID（レスポンスに設定するID）の対応を登録する。

これらの設定ファイルはYAML形式で記述する。また、可読性と読み込み処理の簡便さを両立するため、embedを用いてバイト配列として変数に設定することを推奨する。

ソフトウェアフレームワークでは、パッケージごとに設定ファイルを持つと管理が煩雑になるため、設定ファイル読み込み用のembedresourceパッケージで一括管理する。

設定ファイルは初期化時に読み込み、マップに設定する。

設定ファイルの扱いは、以下のとおりである。

- メッセージIDマッピングファイルは、空の場合も読み込みエラーとならない。
- 外部メッセージIDは、マッピングファイルに定義されていない内部メッセージIDの場合、空文字となる（エラーにはならない）。
- ソフトウェアフレームワーク共通のメッセージ（embedresourceパッケージ）は、業務のメッセージと同じメッセージIDが定義されている場合、共通側のメッセージが優先される。業務側でソフトウェアフレームワーク共通のメッセージIDを使用しないこと。
- 設定ファイル名は、【名称付与基準（物理名：Go）】に従い「messages.yaml」「msg_id_mapping.yaml」とする。

※2：メッセージIDの設定は、開発ガイドラインの【[名称付与基準](https://pmwbv-portalv002.almcloud.nttdata.com/ads/7217VGdHpf/kenpoapp/_git/guideline?path=%2Fdocs%2F10_%E5%90%8D%E7%A7%B0%E4%BB%98%E4%B8%8E%E5%9F%BA%E6%BA%96%2F03_%E5%90%8D%E7%A7%B0%E4%BB%98%E4%B8%8E%E5%9F%BA%E6%BA%96_ID.md&version=GBmain&_a=preview&anchor=6.-%E3%83%87%E3%83%BC%E3%82%BF%E3%83%BB%E3%83%A1%E3%83%83%E3%82%BB%E3%83%BC%E3%82%B8%E3%83%BB%E3%82%B9%E3%82%B1%E3%82%B8%E3%83%A5%E3%83%BC%E3%83%ABid)】を参照すること。

※3：メッセージに設定する埋め込み文字の、フォーマット指定を以下に示す。

| 型 | verb |
| --- | --- |
| デフォルト | %v |
| 論理値（bool） | %t |
| 符号付き整数（int、int8など） | %d |
| 符号なし整数（uint、uint8など） | %d |
| 浮動小数点数（float64など） | %g |
| 複素数（complex128など） | %g |
| 文字列（string） | %s |
| スライス（slice） | %v |
| チャネル（chan） | %p |
| ポインタ（pointer） | %p |

## 機能詳細

### API仕様

メッセージ管理のAPI仕様を以下に示す。

※1：埋め込み文字はfmt.Sprintfでメッセージに埋め込むため、次のいずれかの型とすること。

- 論理値
- 符号付き整数
- 符号なし整数
- 浮動小数点数
- 複素数
- 文字列
- スライス
- チャネル
- ポインタ

#### MessageSource.LoadMessage

業務のメッセージ定義ファイルとメッセージIDマッピングファイルの内容（バイト配列）を読み込み、本機能が持つ共通メッセージとまとめてマップに設定する。YAMLの解析に失敗した場合はエラーを返す。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| メッセージ | \[\]byte | 要 | 業務のメッセージ定義ファイル（YAML）の内容のバイト配列。 |
| メッセージIDマッピング情報 | \[\]byte | 要 | メッセージIDマッピングファイル（YAML）の内容のバイト配列。マッピングが不要な場合は空（長さ0）を指定する。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | YAMLの解析に失敗した場合に返す。 |

##### 処理ロジック

1. 業務のメッセージ定義ファイルの内容を、YAMLとして解析する。
2. 本機能が持つ共通メッセージ（embedresourceパッケージ）を、YAMLとして解析する。
3. メッセージIDマッピング情報が空でない場合は、YAMLとして解析し、メッセージIDのマッピングとして保持する。空の場合は解析しない。
4. 業務のメッセージと共通メッセージをまとめてマップに設定する。同じメッセージIDが定義されている場合は、共通メッセージを優先する。

##### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| error | 業務のメッセージ定義ファイル、共通メッセージ、メッセージIDマッピング情報のいずれかで、YAMLの解析に失敗した場合。 | エラーを返す。 |

#### MessageSource.GetMessage

指定したメッセージIDに対応するメッセージを取得する。

##### 事前条件

- 業務のメッセージを取得する場合は、LoadMessageでメッセージ定義ファイルを読み込んでいること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| メッセージID | string | 要 | メッセージマップのキー。 |
| 埋め込み文字（可変長配列） | ...any ※1 | 不要 | メッセージに埋め込む文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| メッセージ | string | マップから取得したメッセージIDに対応するメッセージ。 |
| エラーオブジェクト | error | メッセージIDが空文字の場合、またはメッセージマップからメッセージの取得に失敗した場合に返す。 |

##### 処理ロジック

1. メッセージIDが空文字の場合は、エラーを返す。
2. メッセージマップから、メッセージIDに対応するメッセージを取得する。メッセージIDがメッセージマップにない場合は、エラーを返す。
3. 埋め込み文字を指定した場合は、fmt.Sprintfでメッセージに埋め込んで返す。指定しない場合は、取得したメッセージをそのまま返す。

##### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| error | メッセージIDが空文字の場合。 | エラーを返す。 |
| error | メッセージマップからメッセージの取得に失敗した場合（メッセージIDがメッセージマップにない場合）。 | エラーを返す。 |

#### MessageSource.GetMessageObj

指定した内部メッセージIDに対応するメッセージ構造体を取得する。

##### 事前条件

- 業務のメッセージを取得する場合は、LoadMessageでメッセージ定義ファイルを読み込んでいること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| メッセージID | string | 要 | メッセージマップのキー（内部メッセージID）。 |
| 埋め込み文字（可変長配列） | ...any ※1 | 不要 | メッセージに埋め込む文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| メッセージ構造体（内部メッセージID：InsideMsgId、外部メッセージID：OutsideMsgId、メッセージ：Msg） | \*Message | メッセージマップから取得したメッセージと、メッセージIDマッピングファイルから取得した外部メッセージIDで作成するメッセージ構造体。 |
| エラーオブジェクト | error | メッセージIDが空文字の場合、またはメッセージマップからメッセージの取得に失敗した場合に返す。 |

##### 処理ロジック

1. メッセージIDが空文字の場合は、エラーを返す。
2. メッセージマップから、メッセージIDに対応するメッセージを取得する。メッセージIDがメッセージマップにない場合は、エラーを返す。
3. メッセージIDのマッピングから、外部メッセージIDを取得する。マッピングに定義されていない場合は、外部メッセージIDを空文字とする。
4. 埋め込み文字を指定した場合は、fmt.Sprintfでメッセージに埋め込む。
5. 内部メッセージID、外部メッセージID、メッセージを設定したメッセージ構造体を返す。

##### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| error | メッセージIDが空文字の場合。 | エラーを返す。 |
| error | メッセージマップからメッセージの取得に失敗した場合（メッセージIDがメッセージマップにない場合）。 | エラーを返す。 |

#### MessageSource.GetOutsideMessage

外部メッセージIDとメッセージを取得する。メッセージIDが存在しない場合は、エラーを返す。

##### 事前条件

- LoadMessageでメッセージ定義ファイルとメッセージIDマッピングファイルを読み込んでいること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| 内部メッセージID | string | 要 | メッセージ定義ファイルで定義されている内部メッセージID。 |
| 埋め込み文字（可変長配列） | ...any ※1 | 不要 | メッセージに埋め込む文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 外部メッセージID | string | 内部メッセージIDに対応する外部メッセージID。マッピングに定義されていない場合は空文字。 |
| メッセージ | string | 内部メッセージIDに対応するメッセージ。 |
| エラーオブジェクト | error | メッセージIDが空文字の場合、またはメッセージマップからメッセージの取得に失敗した場合に返す。 |

##### 処理ロジック

1. 「[MessageSource.GetMessageObj](#messagesourcegetmessageobj)」と同じ手順で、メッセージ構造体を作成する。
2. メッセージ構造体の作成でエラーになった場合は、外部メッセージIDとメッセージを空文字とし、エラーを返す。
3. メッセージ構造体の外部メッセージIDとメッセージを返す。

##### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| error | メッセージIDが空文字の場合。 | 外部メッセージIDとメッセージを空文字とし、エラーを返す。 |
| error | メッセージマップからメッセージの取得に失敗した場合（メッセージIDがメッセージマップにない場合）。 | 外部メッセージIDとメッセージを空文字とし、エラーを返す。 |

### プロパティ／環境変数

なし。

## 利用例

本機能の利用例を以下に示す。

本システムでは、集約例外ハンドリングやロギングといったソフトウェアフレームワーク機能を利用するため、業務開発者が直接メッセージを取得するケースは少ない。ここでは、メッセージIDからメッセージを取得する利用例を示す。

### 初期化処理

```golang
//go:embed messages.yaml
var Messages_yaml []byte

//go:embed msg_id_mapping.yaml
var MsgIdMappingBinary []byte

// 業務の初期化処理
func initBiz(ac component.ApplicationContext, r *gin.Engine) {
    // メッセージの設定
    msg := ac.GetMessageSource()

    // (1) メッセージ定義ファイル、メッセージIDマッピングファイルの読み込み
    err := msg.LoadMessage(Messages_yaml, MsgIdMappingBinary)
    if err != nil {
        panic(err)
    }

    // (2) ビジネスロジックの作成
    sampleService := service.New(msg)

    // omitted
}
```

- （1） メッセージ定義ファイルとメッセージIDマッピングファイルを読み込む。
- （2） ビジネスロジックの初期化時に、ApplicationContextからメッセージ管理機能を取得し、ビジネスロジックで利用できるようにする。

### ビジネスロジックでの利用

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

// (3) ビジネスロジックの実行
func (s *sampleServiceImpl) Execute() (*entity.Sample, error) {
    str := "message"

    // 指定されたメッセージIDに紐づくメッセージを取得する
    msg, err := s.messageApp.GetMessage("i.oniw.0001", str)
    // (4) エラー処理
    if err != nil {
        // 実行結果がエラーだった場合
        // omitted
        return nil, errors.WithStack(err)
    }

    // 指定された内部メッセージIDに紐づくメッセージ構造体を取得する
    msgObj, err := s.messageApp.GetMessageObj("i.oniw.0001", str)
    // (4) エラー処理
    if err != nil {
        // 実行結果がエラーだった場合
        // omitted
        return nil, errors.WithStack(err)
    }

    // (5) 取得したメッセージの利用
    fmt.Println(msg, msgObj.Msg)

    return nil, nil
}
```

- （1） 本機能のパッケージをインポートする。
- （2） ビジネスロジック構造体を初期化し、受け取ったメッセージ管理機能をフィールドに設定する。
- （3） ビジネスロジックを実行する。
- （4） メッセージの取得に失敗した場合のエラー処理を行う。
- （5） 取得したメッセージを利用する。

### メッセージIDの定数定義

メンテナンス性を考慮し、メッセージIDの文字列は定数として定義しておくことを推奨する。

```golang
package message

// メッセージIDの定数定義（実装のcode.goと同じ命名規則に従う）
const (
    I_B01_0001  = "i.B01.0001"
    W_B01_8001  = "w.B01.8001"
    E_COMN_9001 = "e.comn.9001"
)
```

### メッセージ定義ファイルの作成例

メッセージ定義ファイルは、メッセージIDとメッセージを1対1で対応させて記述する。埋め込み文字は`fmt.Sprintf`のフォーマット（`%s`など）で指定する（「[設定ファイル](#設定ファイル)」の表を参照）。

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

- （1） 内部メッセージIDを指定し、メッセージIDマッピングファイルの外部メッセージIDと、メッセージ定義ファイルのメッセージを取得する。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

- 国際化（多言語対応）は行わない。
- メッセージ文言には、環境依存文字（機種依存文字、外字など）を使用しない。
- メッセージ定義ファイルの文字コードはUTF-8とする。

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

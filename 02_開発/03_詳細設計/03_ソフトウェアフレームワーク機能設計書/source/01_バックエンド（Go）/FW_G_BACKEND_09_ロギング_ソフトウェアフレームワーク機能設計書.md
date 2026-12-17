# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_09：ロギング）

## 機能概要

### 概要

APで発生した障害の検知のために監視ログを出力したり、原因究明及び解析に使用する詳細情報を業務ログに出力したりする。  
また、内部監査向けに監査証跡として監査ログを出力する。  
ログ出力先などの環境依存値をAPから切り出し外部管理する。

#### ログの種類

APログとして取り扱うログの種類は、監視ログ・業務ログ・監査ログの3種類とする。後述に記載されたログ（運用ログ、統計分析ログ、リクエストデータ出力ログ、業務監査ログ）は、次のとおりいずれかの種類に対応する。

| ログの種類 | 説明 | 既存の記載 |
| --- | --- | --- |
| 業務ログ | 業務実行のトレース等、監視ログに記録されていない詳細なログを記録し、障害の詳細な解析や業務処理時間・業務量の調査に利用するログ。開発時にログレベルを切り替えることで、動作確認用のデバッグログの出力も可能である。 | 運用ログ（INFO）、統計分析ログ（S3 へ転送して分析に使うもの）、リクエストデータ出力ログ |
| 監視ログ | 障害の内容を記録し、システム基盤（運用管理のログ監視機能）で検知するために出力するログ。 | 運用ログ（WARN・ERROR） |
| 監査ログ | 内部監査向けに、監査証跡として記録するログ。 | 業務監査ログ |

#### 機密情報のマスク

機密情報（認証情報、秘密情報、個人情報など）は、ログに出力する際にマスクする必要がある。

ログのメッセージ（業務ログ、監視ログ、監査ログのメッセージ、エラーのスタックトレースを含む）には、秘匿性の高い情報（認証情報、秘密情報など）を出力してはならない。マスクは補助的な仕組みであり、秘匿性の高い情報をログに出力しないことは、実装者が出力内容を確認して担保する。

- 業務ログとして構造体を出力する場合は、構造体のフィールドに `mask` タグを付け、`MaskForStruct` でマスクしてから出力する。
- ヘッダは、`MaskForMap` で許可リストに含まれるキーのみ出力する。
- 構造体を経由しない文字列の出力は、実装者が責任を持つ。

#### ログ出力の責任分担

ソフトウェアフレームワークは、「[FW_G_BACKEND_06 集約例外ハンドリング](./FW_G_BACKEND_06_集約例外ハンドリング_ソフトウェアフレームワーク機能設計書.md)」、「[FW_G_BACKEND_17 HTTPクライアント](./FW_G_BACKEND_17_HTTPクライアント_ソフトウェアフレームワーク機能設計書.md)」等と連携して、システム共通のログを自動で出力する。業務APは、業務個別のログを出力する。

| ログの種類 | ログレベル | 出力タイミング | 出力責務 | 運用時出力 |
| --- | --- | --- | --- | --- |
| 業務ログ | INFO | オンライン処理・バッチ処理の開始、終了 | ソフトウェアフレームワーク | ○ |
| 業務ログ | INFO | 外部のAPI（HTTP）呼び出しの開始、終了 | ソフトウェアフレームワーク | ○ |
| 業務ログ | INFO | 業務個別の処理の任意のタイミング | 業務AP | ○ |
| 業務ログ | WARN | 業務エラー発生時 | 業務AP（※） | ○ |
| 業務ログ | WARN | 警告エラー発生時 | ソフトウェアフレームワーク | ○ |
| 業務ログ | DEBUG | デバッグを目的とした任意のタイミング | 業務AP | - |
| 監視ログ | ERROR | システムエラー発生時 | ソフトウェアフレームワーク | ○ |

（※）業務APは直接ログ出力を指示しないが、業務例外をスローすることで、「[FW_G_BACKEND_06 集約例外ハンドリング](./FW_G_BACKEND_06_集約例外ハンドリング_ソフトウェアフレームワーク機能設計書.md)」によりログが出力される。この時、例外に渡す業務のエラーメッセージの設計が必要となる。

業務APが業務個別の処理でINFOログを過剰に出力すると、性能劣化（処理時間の増加、ログの転送や保存のコストの増加）を招くおそれがある。業務APは、必要最小限のINFOログに絞ること。ループの中など頻繁に実行される箇所では、INFOログを出力しないこと。詳細な調査に必要な情報は、DEBUGレベルで出力する（運用時は出力しない）。

### 前提条件

前提条件を以下に示す。

なし。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 2 | github.com/google/uuid | UUIDの生成および検査をする。 |
| 3 | log/slog | Go標準ライブラリ。構造化ログを出力する。 |

### コンポーネント

#### コンポーネント図

コンポーネントの相関図を以下に示す。

```mermaid
flowchart TB
    subgraph BL["業務ロジック"]
        Biz["ビジネスロジック"]:::struct
    end

    subgraph FW["ソフトウェアフレームワーク機能"]
        subgraph LOG["logging"]
            Logger("Logger"):::iface
            LoggerImpl["LoggerImpl"]:::struct
        end
        subgraph APCONF["apconfig"]
            AppConfigConfig["appConfigConfig"]:::struct
        end
        subgraph DATE["date"]
            Date["Date"]:::struct
        end
        subgraph MSG["message"]
            MsgBlank[" "]:::blank
        end
    end

    subgraph OSS["OSS"]
        direction TB
        Errors["github.com/cockroachdb/errors"]:::struct
        Slog["log/slog"]:::struct
        Uuid["github.com/google/uuid"]:::struct

        %% 見えない線で縦に並べる
        Errors ~~~ Slog
        Slog ~~~ Uuid
    end

    subgraph LAMBDA["Lambda"]
        Stdout(["標準出力"])
    end


    subgraph LEGEND["凡例"]
        LegendIf("インターフェイス"):::iface
        LegendSt["構造体"]:::struct
    end

    Biz --- Logger
    Logger --- LoggerImpl
    LoggerImpl --- Date
    LoggerImpl --- AppConfigConfig
    LoggerImpl --- MsgBlank
    LoggerImpl --- Errors
    LoggerImpl --- Slog
    LoggerImpl --- Uuid
    LoggerImpl --- Stdout

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    classDef blank fill:#ffffff,stroke:#ffffff
    style LOG fill:#cce5ff,stroke:#000000
```

logging（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**loggingパッケージのコンポーネント一覧**

| No | コンポーネント名 | コンポーネント概要 |
| --- | --- | --- |
| 1 | Logger | ロギングのインターフェイス。 |
| 2 | LoggerImpl | ロギングの構造体。 |
| 3 | Date | システム時刻取得機能の構造体。 |
| 4 | appConfigConfig | リソースや環境設定の設定をする。 |
| 5 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 6 | log/slog | Go標準ライブラリ。構造化ログを出力する。 |
| 7 | message | メッセージ管理のパッケージ。 |
| 8 | 標準出力 | Lambdaの標準出力。<br>標準出力に出力されたログはLambdaがCloudWatch Logsに記録する。<br>記録されたログはCloudWatch Logsで閲覧できる。 |
| 9 | ビジネスロジック | ビジネスロジック。<br>ビジネスロジックの構造体。ビジネスロジックの関数、フィールドを使用するため、ビジネスロジック毎に実装する。 |
| 10 | github.com/google/uuid | UUIDの生成および検査をする。 |

### ログの設定値

ログの出力形式、出力先、出力するログレベルを以下に示す。

<a id="operationInfo"></a>

#### 運用ログの設定値

**運用ログ設定値**

| No | 設定項目 | 設定値 | 説明 |
| --- | --- | --- | --- |
| 1 | 出力形式 | json（固定値） | ログの出力形式を設定する。json形式で固定。 |
| 2 | 出力先 | stdout（可変） | ログの出力先を設定する。変更する場合は環境変数の「LOGCONFIG_LOGPATH」に設定する。<br>デフォルトの設定値は「stdout」 |
| 3 | ログレベル | info（可変） | 出力するログレベルを設定する。設定したログレベル以上のログが出力される。<br>ログレベルがinfoなら出力されるログレベルはINFO, WARN, ERROR<br>変更する場合は環境変数の「LOGCONFIG_LOGLEVEL」に設定する。<br>デフォルトの設定値は「debug」 |

#### 統計分析ログの設定値

統計分析のログは標準出力にプリントする。

#### 業務監査ログの設定値

業務監査のログは標準出力にプリントする。

## 機能詳細

### API仕様

ロギングのAPI仕様を以下に示す。

**ID,メッセージのみのログ出力（関数の末尾無し）**

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Debug | メッセージをログに出力する。 | 引数 | string | メッセージ | - |
| 1 | Debug | メッセージをログに出力する。 | 引数 | …any | 埋め込み文字（可変長配列） | - |
| 1 | Debug | メッセージをログに出力する。 | 戻値 | - | - | - |
| 2 | Info | メッセージIDと置換文字列を受け渡し、対応したメッセージをログとして出力する。 | 引数 | string | メッセージID | - |
| 2 | Info | メッセージIDと置換文字列を受け渡し、対応したメッセージをログとして出力する。 | 引数 | …any | 埋め込み文字（可変長配列） | - |
| 2 | Info | メッセージIDと置換文字列を受け渡し、対応したメッセージをログとして出力する。 | 戻値 | - | - | - |
| 3 | Warn | メッセージIDと置換文字列を受け渡し、対応したメッセージをログとして出力する。 | 引数 | string | メッセージID | - |
| 3 | Warn | メッセージIDと置換文字列を受け渡し、対応したメッセージをログとして出力する。 | 引数 | …any | 埋め込み文字（可変長配列） | - |
| 3 | Warn | メッセージIDと置換文字列を受け渡し、対応したメッセージをログとして出力する。 | 戻値 | - | - | - |
| 4 | Error | メッセージIDと置換文字列を受け渡し、対応したメッセージをログとして出力する。 | 引数 | string | メッセージID | - |
| 4 | Error | メッセージIDと置換文字列を受け渡し、対応したメッセージをログとして出力する。 | 引数 | …any | 埋め込み文字（可変長配列） | - |
| 4 | Error | メッセージIDと置換文字列を受け渡し、対応したメッセージをログとして出力する。 | 戻値 | - | - | - |

**エラーのログ出力（関数の末尾E）**

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | DebugE | エラー情報と文字列をログとして出力する。 | 引数 | error | エラー情報 | - |
| 1 | DebugE | エラー情報と文字列をログとして出力する。 | 引数 | string | メッセージ | - |
| 1 | DebugE | エラー情報と文字列をログとして出力する。 | 引数 | …any | 埋め込み文字（可変長配列） | - |
| 1 | DebugE | エラー情報と文字列をログとして出力する。 | 戻値 | - | - | - |
| 2 | InfoE | エラー情報とメッセージIDを引数に受け渡し、対応した文章をログとして呼び出す関数。 | 引数 | error | エラー情報 | - |
| 2 | InfoE | エラー情報とメッセージIDを引数に受け渡し、対応した文章をログとして呼び出す関数。 | 引数 | string | メッセージID | - |
| 2 | InfoE | エラー情報とメッセージIDを引数に受け渡し、対応した文章をログとして呼び出す関数。 | 引数 | …any | 埋め込み文字（可変長配列） | - |
| 2 | InfoE | エラー情報とメッセージIDを引数に受け渡し、対応した文章をログとして呼び出す関数。 | 戻値 | - | - | - |
| 3 | WarnE | エラー情報とメッセージIDを引数に受け渡し、対応した文章をログとして呼び出す関数。 | 引数 | error | エラー情報 | - |
| 3 | WarnE | エラー情報とメッセージIDを引数に受け渡し、対応した文章をログとして呼び出す関数。 | 引数 | string | メッセージID | - |
| 3 | WarnE | エラー情報とメッセージIDを引数に受け渡し、対応した文章をログとして呼び出す関数。 | 引数 | …any | 埋め込み文字（可変長配列） | - |
| 3 | WarnE | エラー情報とメッセージIDを引数に受け渡し、対応した文章をログとして呼び出す関数。 | 戻値 | - | - | - |
| 4 | ErrorE | エラー情報とメッセージIDを引数に受け渡し、対応した文章をログとして呼び出す関数。 | 引数 | error | エラー情報 | - |
| 4 | ErrorE | エラー情報とメッセージIDを引数に受け渡し、対応した文章をログとして呼び出す関数。 | 引数 | string | メッセージID | - |
| 4 | ErrorE | エラー情報とメッセージIDを引数に受け渡し、対応した文章をログとして呼び出す関数。 | 引数 | …any | 埋め込み文字（可変長配列） | - |
| 4 | ErrorE | エラー情報とメッセージIDを引数に受け渡し、対応した文章をログとして呼び出す関数。 | 戻値 | - | - | - |

#### ログ情報関係のAPI仕様

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | AddInfo | ログに出力するキーと値のペアを追加する。 | 引数 | …any | 追加するキーと値のペア | - |
| 1 | AddInfo | ログに出力するキーと値のペアを追加する。 | 戻値 | - | - | - |
| 2 | AddStatisticsInfo | ログに出力するキーと値のペアを追加する。 | 引数 | …any | 追加するキーと値のペア | - |
| 2 | AddStatisticsInfo | ログに出力するキーと値のペアを追加する。 | 戻値 | - | - | - |
| 3 | ClearInfo | ログに出力する情報を初期化する。 | 引数 | - | - | - |
| 3 | ClearInfo | ログに出力する情報を初期化する。 | 戻値 | - | - | - |
| 4 | ClearStatisticsInfo | ログに出力する情報を初期化する。 | 引数 | - | - | - |
| 4 | ClearStatisticsInfo | ログに出力する情報を初期化する。 | 戻値 | - | - | - |

#### 統計分析ログのAPI仕様

**統計分析ログのAPI仕様**

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Statistics | 受け取ったログメッセージをjsonにして出力する。 | 引数 | string | ログの種類。<br>ログの種類の詳細は[statistics](#statistics)を参照されたい。 | - |
| 1 | Statistics | 受け取ったログメッセージをjsonにして出力する。 | 引数 | string | カテゴリ。<br>カテゴリの詳細は[statistics](#statistics)を参照されたい。 | - |
| 1 | Statistics | 受け取ったログメッセージをjsonにして出力する。 | 引数 | map\[string\]any{} | ログメッセージ。<br>json.Marshalが使用できる型を使用すること。<br><https://pkg.go.dev/encoding/json#Marshal> | - |
| 1 | Statistics | 受け取ったログメッセージをjsonにして出力する。 | 戻値 | error | エラー情報。 | - |

#### 業務監査ログのAPI仕様

**業務監査ログのAPI仕様**

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Audit | 受け取ったログメッセージをjsonにして出力する。 | 引数 | string | ログの種類。<br>カテゴリの詳細は[Audit](#Audit)のログを参照されたい。 | - |
| 1 | Audit | 受け取ったログメッセージをjsonにして出力する。 | 引数 | string | カテゴリ。<br>カテゴリの詳細は[Audit](#Audit)のログを参照されたい。 | - |
| 1 | Audit | 受け取ったログメッセージをjsonにして出力する。 | 引数 | map\[string\]string | ログメッセージ | - |
| 1 | Audit | 受け取ったログメッセージをjsonにして出力する。 | 戻値 | - | - | - |

#### リクエストデータ出力ログのAPI仕様

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | OutputRequestData | 受け取ったリクエスト内容をjsonにして出力する。 | 引数 | string | リクエストID | - |
| 1 | OutputRequestData | 受け取ったリクエスト内容をjsonにして出力する。 | 引数 | map\[string\]string | リクエストヘッダ | 許可リストに含まれるキーのみ出力する（MaskForMapで絞り込む。キーは大文字小文字を区別しない）。 |
| 1 | OutputRequestData | 受け取ったリクエスト内容をjsonにして出力する。 | 引数 | int | リクエストボディのサイズ | 内容は出力しない。サイズのみ出力する。 |
| 1 | OutputRequestData | 受け取ったリクエスト内容をjsonにして出力する。 | 戻値 | - | - | - |
| 2 | SetOutputRequestData | リクエストログを出力するかの設定を行う。<br>出力する場合は引数にtrueを設定し呼び出す。 | 引数 | bool | リクエストログの出力要否 | - |
| 2 | SetOutputRequestData | リクエストログを出力するかの設定を行う。<br>出力する場合は引数にtrueを設定し呼び出す。 | 戻値 | - | - | - |

#### CodableError付きエラーのログ出力のAPI仕様

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | WarnWithCodableError | エラーが持つメッセージID（エラーコード）、置き換え文字列に対応するメッセージで警告レベルのログを出力する。codeに対応するメッセージがない場合はそのまま出力する。 | 引数 | CodableError | エラーコード定義つきエラー情報 | - |
| 1 | WarnWithCodableError | エラーが持つメッセージID（エラーコード）、置き換え文字列に対応するメッセージで警告レベルのログを出力する。codeに対応するメッセージがない場合はそのまま出力する。 | 戻値 | - | - | - |
| 2 | ErrorWithCodableError | エラーが持つメッセージID（エラーコード）、置き換え文字列に対応するメッセージでエラーレベルのログを出力する。codeに対応するメッセージがない場合はそのまま出力する。 | 引数 | CodableError | エラーコード定義つきエラー情報 | - |
| 2 | ErrorWithCodableError | エラーが持つメッセージID（エラーコード）、置き換え文字列に対応するメッセージでエラーレベルのログを出力する。codeに対応するメッセージがない場合はそのまま出力する。 | 戻値 | - | - | - |
| 3 | ErrorWithUnexpectedError | 予期せぬエラーをログに出力する。 | 引数 | error | エラーコード定義つきエラー情報 | - |
| 3 | ErrorWithUnexpectedError | 予期せぬエラーをログに出力する。 | 戻値 | - | - | - |
| 4 | WarnWithMultiCodableError | 複数のエラーを持つエラーを警告レベルのログに出力する。 | 引数 | MultiCodableError | エラーコード定義つきエラー情報 | - |
| 4 | WarnWithMultiCodableError | 複数のエラーを持つエラーを警告レベルのログに出力する。 | 戻値 | - | - | - |
| 5 | ErrorWithUnexpectedError | CodableError付きの文章をログに呼び出す関数。 | 引数 | MultiCodableError | エラーコード定義つきエラー情報 | - |
| 5 | ErrorWithUnexpectedError | CodableError付きの文章をログに呼び出す関数。 | 戻値 | - | - | - |
| 6 | Sync | バッファリングされたエラー情報を返却する。 | 引数 | - | - | - |
| 6 | Sync | バッファリングされたエラー情報を返却する。 | 戻値 | error | エラー情報 | - |

### プロパティ

本機能で使用するプロパティを以下に示す。

| No | キー（論理名） | キー（物理名） | 概要 | デフォルト値 |
| --- | --- | --- | --- | --- |
| 1 | ログレベル | LOGCONFIG_LOGLEVEL | ログレベル<br>本番相当の環境（環境変数「ENV」が「stg」、「prd」、「stg2-a」のいずれかの場合）では「info」とし、それ以外の環境では「debug」とする。 | Info |
| 2 | 出力先 | LOGCONFIG_LOGPATH | ログの出力先 | stdout |
| 3 | 出力形式 | LOGCONFIG_DEVELOPMENT | ログフォーマットの設定<br>ローカル環境（環境変数「ENV」が「local」または「localTest」の場合）では「true」とし、それ以外の環境では「false」とする。 | false |

### ログフォーマット

<a id="operation"></a>

#### 運用ログのログフォーマット

{"Timestamp":"日時","Level":"ログレベル","MessageObj":{"内部MsgID":"内部メッセージID","外部MsgID":"外部メッセージID","メッセージ":"ログメッセージ"},"RequestID":"LambdaのリクエストID","ServiceName":"サービス名","ProcessName":"処理名","ExecutionRequestID":"実行依頼ID（該当する場合）"}

出力されるINFOレベルのログは、上述したフォーマットに従ったものになる。業務開発者が意識する必要のある項目は、ログメッセージのみである。 それぞれの概要は次の表に示す。

**運用ログの詳細**

| 項目 | 概要 | Key |
| --- | --- | --- |
| 日時 | ログ出力対象の処理が実行された現在日時（JST）を示す。形式「yyyy-MM-dd HH:mm:ss.SSS」で出力される。 | Timestamp |
| ログレベル | DEBUG, INFO, WARN, ERRORの内どれか。 | Level |
| ログメッセージ | メッセージIDから解決したメッセージ（内部MsgID、外部MsgID、メッセージを含むオブジェクト）。<br>DEBUGレベルのみ、メッセージを文字列として出力する。 | MessageObj（DEBUGのみMessage） |
| リクエストID | LambdaのリクエストID。運用ログ、リクエストデータ出力ログ、統計分析ログを紐づけるためのID。Lambdaの実行コンテキストから取得する（API Gatewayのリクエストでは、x-amzn-lambda-contextヘッダの値と同じ）。 | RequestID |
| サービス名 | ログを出力したサービスの名称。 | ServiceName |
| 処理名 | ログを出力した処理の名称。 | ProcessName |
| 結果 | 処理の結果（処理完了時のログに付与する）。 | Result |
| 所要時間 | 処理の所要時間（処理完了時のログに付与する）。 | ElapsedTime |
| 実行依頼ID | 処理の識別に用いる実行依頼ID（該当する場合）。 | ExecutionRequestID |

出力例:

{"Timestamp":"2020-02-04 15:59:52:615","Level":"INFO","MessageObj":{"内部MsgID":"内部メッセージID","外部MsgID":"外部メッセージID","メッセージ":"REST API呼び出し[http://localhost:18080/api/vi/patient/01000001/\*/00000990]"},"RequestID":"LambdaのリクエストID","ServiceName":"サービス名","ProcessName":"処理名","ExecutionRequestID":"実行依頼ID（該当する場合）"}

【 エラー出力時のログ 】

{"Timestamp":"日時","Level":"ログレベル","MessageObj":{"内部MsgID":"内部メッセージID","外部MsgID":"外部メッセージID","メッセージ":"ログメッセージ"},"StackTrace":"エラーのスタックトレース","RequestID":"LambdaのリクエストID","ServiceName":"サービス名","ProcessName":"処理名","ExecutionRequestID":"実行依頼ID（該当する場合）"}

WARN、ERRORレベルのログでは、ログのメッセージIDも併せて出力されるフォーマットとなっている。これにより、ログ解析時にどのエラーがどの程度の頻度で発生しているかを容易に判断することを可能とする。

| 項目 | 説明 | Key |
| --- | --- | --- |
| 日時 | ログ出力対象の処理が実行された現在日時（JST）を示す。形式「yyyy-MM-dd HH:mm:ss.SSS」で出力される。 | Timestamp |
| ログレベル | DEBUG, INFO, WARN, ERRORの内どれか。 | Level |
| ログメッセージ | メッセージIDから解決したメッセージ（内部MsgID、外部MsgID、メッセージを含むオブジェクト）。 | MessageObj |
| スタックトレース | エラーオブジェクトのスタックトレース（%+v形式で出力）。 | StackTrace |
| リクエストID | LambdaのリクエストID。運用ログの通常出力と同じ値を出力する。 | RequestID |

出力例:

{"Timestamp":"2020-02-04 15:59:52:615","Level":"INFO","MessageObj":{"内部MsgID":"内部メッセージID","外部MsgID":"外部メッセージID","メッセージ":"REST API呼び出し[http://localhost:18080/api/vi/patient/01000001/\*/00000990]"},"StackTrace":"func1,func2,func3","RequestID":"LambdaのリクエストID","ServiceName":"サービス名","ProcessName":"処理名","ExecutionRequestID":"実行依頼ID（該当する場合）"}

トレースID・スパンID等の分散トレース情報の出力については、「[FW_G_BACKEND_27 分散トレーシング](./FW_G_BACKEND_27_分散トレーシング_ソフトウェアフレームワーク機能設計書.md)」を参照すること。

<a id="statistics"></a>

#### 統計分析ログのログフォーマット

{"archive":"アーカイブ","type":"ログの種類","category":"カテゴリ","time":"日時","logId":"UUID","requestId":"LambdaのリクエストID","request_body_size":"APIGatewayProxyRequestのBodyのサイズ","任意のデータキー1":"任意のデータ値1","任意のデータキー2":"任意のデータ値2"}

出力される統計分析のログは、上述したフォーマットに従ったものになる。業務開発者が意識する必要のある項目は、任意のデータ値のみである。 それぞれの概要は次の表に示す。

**統計分析ログの詳細**

| 項目 | 概要 | Key |
| --- | --- | --- |
| アーカイブ | ログ収集要否のフラグを示す。trueとすることで、CloudWatch Logsのサブスクリプション・フィルタのフィルター条件となる。<br>統計分析は出力するので常にtrue。 | archive |
| ログの種類 | ログの種類を示す。種類は、statistics（統計分析）とする。 | type |
| カテゴリ | ログの業務区分を示す。本属性の値により、ログ格納先が振り分けられる。<br>prescription, dispensing, duplicate-medications-checkの内どれか。 | category |
| 日時 | ログ出力対象の処理が実行された現在日時（JST）を示す。形式は「yyyy-MM-dd HH:mm:ss」とする。 | time |
| UUID | 一意の値。重複実行が発生した場合に重複排除するための情報。 | logId |
| LambdaのリクエストID | LambdaのリクエストIDを示す。アクセスログとの紐付けをするための情報。<br>Lambdaの実行コンテキストから取得する（API Gatewayのリクエストでは、Lambda Web Adapterが付与する`x-amzn-lambda-context`ヘッダの値と同じ）。API Gateway以外のトリガでも取得できるよう、ヘッダには依存しない。 | requestId |
| APIGatewayリクエストのBodyのサイズ | API Gatewayから受け取ったリクエストのBodyのサイズを示す。<br>文字列の長さを取っているためbyte数とは異なる可能性がある。 | request_body_size |
| 任意のデータ値 | 任意の値。 | 任意のデータキー |

出力例:

{"archive":"true","type":"statistics","category":"prescription","time":"2006-01/02 15:04:05","logId":"6CD36833-CA46-4F89-A65C-86DD674FB320","requestId":"xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx","request_body_size":"100","key1":"val1"}

<a id="Audit"></a>

#### 業務監査ログのログフォーマット

{"archive":"アーカイブ","type":"ログの種類","category":"カテゴリ","time":"日時","logId":"UUID","任意のデータキー1":"任意のデータ値1","任意のデータキー2":"任意のデータ値2"}

出力される業務監査のログは、上述したフォーマットに従ったものになる。業務開発者が意識する必要のある項目は、任意のデータ値のみである。 それぞれの概要は次の表に示す。

**業務監査ログの詳細**

| 項目 | 概要 | Key |
| --- | --- | --- |
| アーカイブ | ログ収集要否のフラグを示す。trueとすることで、CloudWatch Logsのサブスクリプション・フィルタのフィルター条件となる。<br>業務監査のログは出力するので常にtrue。 | archive |
| ログの種類 | ログの種類を示す。種類は、opeaudit（業務監査）とする。 | type |
| カテゴリ | ログの業務区分を示す。本属性の値により、ログ格納先が振り分けられる。<br>opeauditのみ。 | category |
| 日時 | ログ出力対象の処理が実行された現在日時（JST）を示す。形式は「yyyy-MM-dd HH:mm:ss」とする。 | time |
| UUID | 一意の値。重複実行が発生した場合に重複排除するための情報。 | logId |
| 任意のデータ値 | 任意の値。 | 任意のデータキー |

出力例:

{"archive":"true","type":"opeaudit","category":"opeaudit","time":"2006-01/02 15:04:05","logId":"6CD36833-CA46-4F89-A65C-86DD674FB320","key":"value","key2":…}

<a id="requestLogFormat"></a>

#### リクエストデータ出力ログのログフォーマット

{"type":"ログの種類","time":"日時","requestID":"リクエストID","requestHeader":"リクエストヘッダ","requestBodySize":"リクエストボディのサイズ"}

リクエストデータ出力ログは、上述したフォーマットに従ったものになる。業務開発者が意識する必要のある項目は、リクエストID、リクエストボディのサイズのみである。 それぞれの概要は次の表に示す。

**リクエストデータ出力ログの詳細**

| 項目 | 概要 | Key |
| --- | --- | --- |
| ログの種類 | ログの種類を示す。種類は、requestdata_nons3transfer固定とする。 | type |
| 日時 | ログ出力対象の処理が実行された現在日時（JST）を示す。形式は「yyyy-MM-dd HH:mm:ss」とする。 | time |
| リクエストID | 運用ログと紐づけするためのID。 | requestID |
| リクエストヘッダ | リクエストヘッダ（許可リストに含まれるキーのみ）。 | requestHeader |
| リクエストボディのサイズ | リクエストボディのサイズ（バイト数）。内容は出力しない。 | requestBodySize |

出力例:

{"type":"requestdata_nons3transfer","time":"2006-01/02 15:04:05","requestID":"I0001","requestHeader":"リクエストヘッダ","requestBodySize":"リクエストボディのサイズ"}

### ログレベル

本システムで出力可能なログのレベルを以下に示す。

| レベル | 概要 |
| --- | --- |
| DEBUG | 開発モード時にのみ出力されるメッセージ、開発時のデバッグに用いる。 |
| INFO | 注目すべき処理の開始/終了時に出力するメッセージ、業務量の把握に用いる。 |
| WARN | 復旧が可能なエラー時に出力するメッセージ、業務エラーの記録に用いる。 |
| ERROR | 復旧が不可能なエラー時に出力するメッセージ、システム運用の継続が困難な事象の記録に用いる。 |

## 使用例

### 初期化処理

初期化処理

```golang
// 業務の初期化処理
func initBiz(ac component.ApplicationContext, r *gin.Engine) {
    // omitted

    // (1) ビジネスロジックの作成
    sampleService := service.New(ac.GetLogger())

    // omitted
}
```

- （1） ビジネスロジック初期化時に、componentからロギング機能を取得し、ビジネスロジック側で利用できる状態にする。

### 運用ログの使用例

ログ出力の実装例を以下に示す。

```golang
package service 
 // (1) インポート
import ( 
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/logging"
) 

type SampleService interface {
    Execute() (*entity.Sample, error)
}

type sampleService struct { 
    log logging.Logger 
} 

// (2) 初期化処理
func New(log logging.Logger) SampleService {
    return &sampleService{
        log: log,
    }
}

// (3) 関数呼び出し
func (s *sampleService)Example() (*entity.Sample, error) { 
    
    // ommited

    // (4) ログ出力
    // Debugログ出力
    s.log.Debug("メッセージ") 

    // Infoログ出力
    s.log.Info("i.fraw.0001", "埋め込み文字列") 

    // Warnログ出力
    s.log.Warn("w.fraw.0001", "埋め込み文字列")

    // Errorログ出力
    s.log.Error("e.fraw.0001", "埋め込み文字列")  

    // ommited

} 
```

- （1） インポートするパッケージ。
- （2） ビジネスロジック構造体の初期化処理、ソフトウェアフレームワーク機能の「ロギング」機能を受け取りフィールドにセットする。
- （3） ビジネスロジックの実行処理。
- （4） 各種ログ出力。

なお、業務開発者は、オンライン処理・バッチ処理の制御機能を使用するため、処理の開始・終了のINFOログや、システムエラーのERRORログを直接出力する必要はない。上記は、ロギングAPIの利用例である。

### 統計分析ログの使用例

統計分析のログ出力の実装例を以下に示す。

```golang
package service

// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/logging"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// (2) 構造体宣言
type sampleMap struct {
    Key string
    Val string
}

// (3) 初期化処理
func New(log logging.Logger) SampleService {
    return &sampleMap{
        Key: "sampleKey",
        Val: "sampleVal",
    }
}


// (4) 関数呼び出し
func (s *SampleService)Example() (*entity.Sample, error) {

    // ommited

    logmsg := [3]sampleMap{}
    logmsg[0].Key = "key1"
    logmsg[0].Val = "val1"
    logmsg[1].Key = "key2"
    logmsg[1].Val = "val2"
    logmsg[2].Key = "key3"
    logmsg[2].Val = "val3"
    logmap := map[string]interface{}{"log1": "message1", "test": logmsg}
    // (5) 統計分析のログ出力
    s.log.Statistics("statistics", "prescription", logmap)

    // ommited

}
```

- （1） インポートするパッケージ。
- （2） 構造体を宣言する。
- （3） ビジネスロジック構造体の初期化処理、ソフトウェアフレームワーク機能の「ロギング」機能を受け取りフィールドにセットする。
- （4） ビジネスロジックの実行処理。
- （5） 受け取ったログメッセージを出力する。

### 業務監査ログの使用例

業務監査のログ出力の実装例を以下に示す。

```golang
package service

// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/logging"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// (2) 構造体宣言
type sampleMap struct {
    Key string
    Val string
}


// (3) 初期化処理
func New(log logging.Loger) SampleService {
    return &sampleService{
        log logging
    }
}


// (4) 関数呼び出し
func (s *sampleService)example() (*entity.Sample, error) {

    // ommited
    
    logmsg := map[string]string{"key1": "value1"}
    // (5) 業務監査のログ出力
    s.log.Audit("opeaudit", "opeaudit", logmsg)

    // ommited
    
}
```

上記のログ出力の出力例を以下に示す。

- （1） インポートするパッケージ。
- （2） 構造体を宣言する。
- （3） ビジネスロジック構造体の初期化処理、ソフトウェアフレームワーク機能の「ロギング」機能を受け取りフィールドにセットする。
- （4） ビジネスロジックの実行処理。
- （5） 受け取ったログメッセージを出力する。

### リクエストデータ出力ログの使用例

リクエストデータ出力ログの実装例を次に示す。

```golang
package main

// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/logging"
)

// 初期化処理
func initBiz(ac component.ApplicationContext, r *gin.Engine) {

    // omitted

    // (2) リクエストデータ出力ログ出力要否
    ac.GetLogger().SetOutputRequestData(truse)

    // omitted
}
```

- （1） インポートするパッケージ。
- （2） リクエストデータ出力ログを出力する設定。ログの出力はソフトウェアフレームワークにて実施するため、ビジネスロジックでの呼び出しは不要。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

ログは標準出力に出力される。標準出力に出力されたログは、Lambdaの実行環境によりCloudWatch Logsに記録される。CloudWatch Logsへの記録は、本機能では行わない。

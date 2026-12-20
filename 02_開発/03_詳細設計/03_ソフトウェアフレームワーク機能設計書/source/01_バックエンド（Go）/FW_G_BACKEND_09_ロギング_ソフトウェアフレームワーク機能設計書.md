# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_09：ロギング）

## 機能概要

### 概要

APで発生した障害を検知するために監視ログを出力し、原因究明および解析に使用する詳細情報を業務ログに出力する。また、内部監査向けに監査証跡として監査ログを出力する。ログの出力先などの環境依存値はAPから切り出し、外部で管理する。

#### ログの種類

APログとして取り扱うログの種類は、監視ログ・業務ログ・監査ログの3種類とする。本書で後述するログ（運用ログ、統計分析ログ、リクエストデータ出力ログ、業務監査ログ）は、次のとおりいずれかの種類に対応する。

| ログの種類 | 説明 | 既存の記載 |
| --- | --- | --- |
| 業務ログ | 業務実行のトレース等、監視ログに記録されていない詳細なログを記録し、障害の詳細な解析や業務の処理時間・業務量の調査に利用するログ。開発時にログレベルを切り替えることで、動作確認用のデバッグログも出力できる。 | 運用ログ（INFO・WARN）、統計分析ログ（S3へ転送して分析に使うもの）、リクエストデータ出力ログ |
| 監視ログ | 障害の内容を記録し、システム基盤（運用管理のログ監視機能）で検知するために出力するログ。 | 運用ログ（ERROR） |
| 監査ログ | 内部監査向けに、監査証跡として記録するログ。 | 業務監査ログ |

#### 機密情報のマスク

機密情報（認証情報、秘密情報、個人情報など）は、ログに出力する際にマスクする必要がある。

ログのメッセージ（業務ログ、監視ログ、監査ログのメッセージ、エラーのスタックトレースを含む）には、秘匿性の高い情報（認証情報、秘密情報など）を出力してはならない。マスクは補助的な仕組みであり、秘匿性の高い情報をログに出力しないことは、実装者が出力内容を確認して担保する。

- 業務ログとして構造体を出力する場合は、構造体のフィールドに `mask` タグを付け、`MaskForStruct` でマスクしてから出力する。
- リクエストヘッダは、ソフトウェアフレームワークが `MaskForMap` で許可リストに含まれるキーだけに絞り込んでから出力する。業務がmapの情報をログに出力する場合は、構造体にして `MaskForStruct` でマスクする。
- 構造体を経由しない文字列の出力は、実装者が責任を持つ。

#### ログ出力の責任分担

ソフトウェアフレームワークは、【[FW_G_BACKEND_06 集約例外ハンドリング](./FW_G_BACKEND_06_集約例外ハンドリング_ソフトウェアフレームワーク機能設計書.md)】、【[FW_G_BACKEND_17 HTTPクライアント](./FW_G_BACKEND_17_HTTPクライアント_ソフトウェアフレームワーク機能設計書.md)】等と連携して、システム共通のログを自動で出力する。業務APは、業務個別のログを出力する。

| ログの種類 | ログレベル | 出力タイミング | 出力責務 | 運用時出力 |
| --- | --- | --- | --- | --- |
| 業務ログ | INFO | オンライン処理・バッチ処理の開始、終了 | ソフトウェアフレームワーク | ○ |
| 業務ログ | INFO | 外部のAPI（HTTP）呼び出しの開始、終了 | ソフトウェアフレームワーク | ○ |
| 業務ログ | INFO | 業務個別の処理の任意のタイミング | 業務AP | ○ |
| 業務ログ | WARN | 業務エラー発生時 | 業務AP（※） | ○ |
| 業務ログ | WARN | 警告エラー発生時 | ソフトウェアフレームワーク | ○ |
| 業務ログ | DEBUG | デバッグを目的とした任意のタイミング | 業務AP | - |
| 監視ログ | ERROR | システムエラー発生時 | ソフトウェアフレームワーク | ○ |
| 監査ログ | - | 監査証跡の記録が必要なビジネスロジックの任意のタイミング | 業務AP | ○ |

（※）業務APは直接ログの出力を指示しないが、業務エラーを返すことで、【[FW_G_BACKEND_06 集約例外ハンドリング](./FW_G_BACKEND_06_集約例外ハンドリング_ソフトウェアフレームワーク機能設計書.md)】によりログが出力される。このため、エラーに渡す業務のエラーメッセージを設計する必要がある。

業務APが業務個別の処理でINFOログを過剰に出力すると、性能劣化（処理時間の増加、ログの転送や保存のコストの増加）を招くおそれがある。業務APは、必要最小限のINFOログに絞ること。ループの中など頻繁に実行される箇所では、INFOログを出力しないこと。詳細な調査に必要な情報は、DEBUGレベルで出力する（運用時は出力しない）。

### 前提条件

なし。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| ログ出力 | Logger.Debug(string, ...any)<br>Logger.Info(string, ...any)<br>Logger.Warn(string, ...any)<br>Logger.Error(string, ...any) | メッセージ、またはメッセージIDに対応したメッセージを、各レベルのログとして出力する。詳細は「[Logger.Debug／Info／Warn／Error](#loggerdebuginfowarnerror)」を参照。 |
| エラー情報付きのログ出力 | Logger.DebugE(error, string, ...any)<br>Logger.InfoE(error, string, ...any)<br>Logger.WarnE(error, string, ...any)<br>Logger.ErrorE(error, string, ...any) | エラー情報とメッセージ（またはメッセージIDに対応したメッセージ）を、各レベルのログとして出力する。詳細は「[Logger.DebugE／InfoE／WarnE／ErrorE](#loggerdebugeinfoewarneerrore)」を参照。 |
| ログ情報の設定 | Logger.AddInfo(...any)<br>Logger.AddStatisticsInfo(...any) | 運用ログ、統計分析ログに出力するキーと値のペアを設定する。詳細は「[Logger.AddInfo／AddStatisticsInfo](#loggeraddinfoaddstatisticsinfo)」を参照。 |
| ログ情報の初期化 | Logger.ClearInfo()<br>Logger.ClearStatisticsInfo() | 運用ログ、統計分析ログに出力する情報を初期化する。詳細は「[Logger.ClearInfo／ClearStatisticsInfo](#loggerclearinfoclearstatisticsinfo)」を参照。 |
| 統計分析ログの出力 | Logger.Statistics(string, string, map\[string\]any) error | 受け取ったログメッセージをJSONにして出力する。詳細は「[Logger.Statistics](#loggerstatistics)」を参照。 |
| 業務監査ログの出力 | Logger.Audit(string, string, map\[string\]string) | 受け取ったログメッセージをJSONにして出力する。詳細は「[Logger.Audit](#loggeraudit)」を参照。 |
| リクエストデータ出力ログの出力 | Logger.OutputRequestData(string, map\[string\]string, int) | 受け取ったリクエスト内容をJSONにして出力する。詳細は「[Logger.OutputRequestData](#loggeroutputrequestdata)」を参照。 |
| リクエストデータ出力ログの出力要否の設定 | Logger.SetOutputRequestData(bool) | リクエストデータ出力ログを出力するかを設定する。詳細は「[Logger.SetOutputRequestData](#loggersetoutputrequestdata)」を参照。 |
| CodableErrorのログ出力 | Logger.WarnWithCodableError(CodableError)<br>Logger.ErrorWithCodableError(CodableError) | エラーが持つメッセージID（エラーコード）に対応するメッセージで、WARNまたはERRORレベルのログを出力する。詳細は「[Logger.WarnWithCodableError／ErrorWithCodableError](#loggerwarnwithcodableerrorerrorwithcodableerror)」を参照。 |
| 予期せぬエラーのログ出力 | Logger.ErrorWithUnexpectedError(error) | 予期せぬエラーをログに出力する。詳細は「[Logger.ErrorWithUnexpectedError](#loggererrorwithunexpectederror)」を参照。 |
| MultiCodableErrorのログ出力 | Logger.WarnWithMultiCodableError(MultiCodableError) | 複数のエラーを持つエラーを、WARNレベルのログに出力する。詳細は「[Logger.WarnWithMultiCodableError](#loggerwarnwithmulticodableerror)」を参照。 |
| ログの書き出し | Logger.Sync() error | バッファリングされたログを書き出す（フラッシュする）。詳細は「[Logger.Sync](#loggersync)」を参照。 |
| 構造体のマスク | MaskForStruct(v any) any | 構造体の `mask` タグを付けたフィールドの値をマスクした値を返す。詳細は「[MaskForStruct](#maskforstruct)」を参照。 |
| ヘッダの絞り込み | MaskForMap(v map\[string\]string) map\[string\]string | 許可リストに含まれるキーだけを残したmapを返す。ソフトウェアフレームワーク内（リクエストデータ出力ログ）でのみ使用し、業務からは呼び出さない。詳細は「[MaskForMap](#maskformap)」を参照。 |

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 2 | github.com/google/uuid | UUIDの生成および検査をする。 |
| 3 | log/slog | Go標準ライブラリ。構造化ログを出力する。 |

### コンポーネント構成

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
            Date("Date"):::iface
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
        LegendIf("インタフェース"):::iface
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

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | Logger | ロギングのインタフェース。 |
| 3 | LoggerImpl | ロギングの構造体。 |
| 4 | Date | 【[FW_G_BACKEND_26 システム時刻取得](./FW_G_BACKEND_26_システム時刻取得_ソフトウェアフレームワーク機能設計書.md)】機能のインタフェース。 |
| 5 | appConfigConfig | リソースや環境設定の設定をする。 |
| 6 | message | メッセージ管理のパッケージ。 |
| 7 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 8 | log/slog | Go標準ライブラリ。構造化ログを出力する。 |
| 9 | github.com/google/uuid | UUIDの生成および検査をする。 |
| 10 | 標準出力 | Lambdaの標準出力。<br>標準出力に出力されたログは、LambdaがCloudWatch Logsに記録する。<br>記録されたログはCloudWatch Logsで閲覧できる。 |

### 実現方式

#### ログの設定値

ログの出力形式、出力先、出力するログレベルを以下に示す。

<a id="operationInfo"></a>

##### 運用ログの設定値

**運用ログ設定値**

| No | 設定項目 | 設定値 | 説明 |
| --- | --- | --- | --- |
| 1 | 出力形式 | json（可変） | ログの出力形式を設定する。通常はjson形式で出力する。<br>環境変数「LOGCONFIG_DEVELOPMENT」が「true」の場合（ローカル環境（ENVが「local」または「localTest」）の既定値）は、開発用のテキスト形式（時刻、ログレベル、呼び出し元、メッセージのタブ区切り。スタックトレースは出力しない）で出力する。この場合、出力先とログレベルの設定は適用されない（出力先はstderr、ログレベルはdebug）。 |
| 2 | 出力先 | stdout（可変） | ログの出力先を設定する。変更する場合は、環境変数「LOGCONFIG_LOGPATH」に設定する。<br>デフォルトの設定値は「stdout」。 |
| 3 | ログレベル | info（可変） | 出力するログレベルを設定する。設定したログレベル以上のログが出力される。<br>ログレベルがinfoの場合、出力されるログレベルはINFO、WARN、ERRORとなる。<br>変更する場合は、環境変数「LOGCONFIG_LOGLEVEL」に設定する。<br>デフォルトの設定値は、本番相当の環境（環境変数「ENV」が「stg」、「prd」、「stg2-a」のいずれか）では「info」、それ以外の環境では「debug」。 |

##### 統計分析ログの設定値

統計分析ログは標準出力に出力する。

##### 業務監査ログの設定値

業務監査ログは標準出力に出力する。

#### ログフォーマット

<a id="operation"></a>

##### 運用ログのログフォーマット

{"timestamp":"日時","level":"ログレベル","messageObj":{"内部MsgID":"内部メッセージID","外部MsgID":"外部メッセージID","メッセージ":"ログメッセージ"},"requestId":"LambdaのリクエストID","traceId":"TraceID","serviceName":"サービス名","processName":"処理名","executionRequestId":"実行依頼ID（該当する場合）","result":"結果（処理完了時）","elapsedTime":"所要時間（処理完了時）"}

出力されるINFOレベルのログは、上記のフォーマットに従う。業務開発者が意識する必要のある項目は、ログメッセージのみである。各項目の概要を次の表に示す。

**運用ログの詳細**

| 項目 | 概要 | Key |
| --- | --- | --- |
| 日時 | ログ出力対象の処理が実行された現在日時（JST）を示す。形式「yyyy-MM-dd HH:mm:ss.SSS」で出力される。 | timestamp |
| ログレベル | DEBUG、INFO、WARN、ERRORのいずれか。 | level |
| ログメッセージ | メッセージIDから解決したメッセージ（内部MsgID、外部MsgID、メッセージを含むオブジェクト）。<br>DEBUGレベルのみ、メッセージを文字列として出力する。 | messageObj（DEBUGのみmessage） |
| リクエストID | LambdaのリクエストID。運用ログ、リクエストデータ出力ログ、統計分析ログを紐づけるためのID。Lambdaの実行コンテキストから取得する（API Gatewayのリクエストでは、x-amzn-lambda-contextヘッダの値と同じ）。 | requestId |
| TraceID | 分散トレーシングのTraceID。contextのスパン情報（trace.SpanContextFromContext(ctx).TraceID()）から取得する（【[FW_G_BACKEND_27 分散トレーシング](./FW_G_BACKEND_27_分散トレーシング_ソフトウェアフレームワーク機能設計書.md)】を参照）。 | traceId |
| サービス名 | ログを出力したサービスの名称。 | serviceName |
| 処理名 | ログを出力した処理の名称。 | processName |
| 結果 | 処理の結果（処理完了時のログに付与する）。 | result |
| 所要時間 | 処理の所要時間（処理完了時のログに付与する）。単位はナノ秒とする（Goのtime.Durationの値）。 | elapsedTime |
| 実行依頼ID | 処理の識別に用いる実行依頼ID（該当する場合）。 | executionRequestId |

出力例：

{"timestamp":"2020-02-04 15:59:52.615","level":"INFO","messageObj":{"内部MsgID":"内部メッセージID","外部MsgID":"外部メッセージID","メッセージ":"REST API呼び出し[http://localhost:18080/api/vi/patient/01000001/\*/00000990]"},"requestId":"LambdaのリクエストID","traceId":"TraceID","serviceName":"サービス名","processName":"処理名","executionRequestId":"実行依頼ID（該当する場合）"}

**エラー出力時のログ**

{"timestamp":"日時","level":"ログレベル","messageObj":{"内部MsgID":"内部メッセージID","外部MsgID":"外部メッセージID","メッセージ":"ログメッセージ"},"stackTrace":"エラーのスタックトレース","requestId":"LambdaのリクエストID","traceId":"TraceID","serviceName":"サービス名","processName":"処理名","executionRequestId":"実行依頼ID（該当する場合）"}

DEBUG以外のレベルのログでは、内部メッセージIDと外部メッセージIDも併せて出力されるフォーマットとなっている。これにより、ログの解析時に、どのエラーがどの程度の頻度で発生しているかを容易に判断できる。

| 項目 | 説明 | Key |
| --- | --- | --- |
| 日時 | ログ出力対象の処理が実行された現在日時（JST）を示す。形式「yyyy-MM-dd HH:mm:ss.SSS」で出力される。 | timestamp |
| ログレベル | DEBUG、INFO、WARN、ERRORのいずれか。 | level |
| ログメッセージ | メッセージIDから解決したメッセージ（内部MsgID、外部MsgID、メッセージを含むオブジェクト）。 | messageObj |
| スタックトレース | エラーオブジェクトのスタックトレース（%+v形式で出力）。 | stackTrace |
| リクエストID | LambdaのリクエストID。運用ログの通常出力と同じ値を出力する。 | requestId |
| TraceID | 分散トレーシングのTraceID。運用ログの通常出力と同じ値を出力する。 | traceId |
| サービス名 | ログを出力したサービスの名称。 | serviceName |
| 処理名 | ログを出力した処理の名称。 | processName |
| 実行依頼ID | 処理の識別に用いる実行依頼ID（該当する場合）。 | executionRequestId |

出力例：

{"timestamp":"2020-02-04 15:59:52.615","level":"ERROR","messageObj":{"内部MsgID":"内部メッセージID","外部MsgID":"外部メッセージID","メッセージ":"REST API呼び出し[http://localhost:18080/api/vi/patient/01000001/\*/00000990]"},"stackTrace":"func1,func2,func3","requestId":"LambdaのリクエストID","traceId":"TraceID","serviceName":"サービス名","processName":"処理名","executionRequestId":"実行依頼ID（該当する場合）"}

トレースID・スパンID等の分散トレース情報の出力については、【[FW_G_BACKEND_27 分散トレーシング](./FW_G_BACKEND_27_分散トレーシング_ソフトウェアフレームワーク機能設計書.md)】を参照すること。

<a id="statistics"></a>

##### 統計分析ログのログフォーマット

{"archive":"アーカイブ","type":"ログの種類","category":"カテゴリ","time":"日時","logId":"UUID","requestId":"LambdaのリクエストID","requestBodySize":"APIGatewayProxyRequestのBodyのサイズ","任意のデータキー1":"任意のデータ値1","任意のデータキー2":"任意のデータ値2"}

出力される統計分析ログは、上記のフォーマットに従う。業務開発者が意識する必要のある項目は、任意のデータ値のみである。各項目の概要を次の表に示す。

**統計分析ログの詳細**

| 項目 | 概要 | Key |
| --- | --- | --- |
| アーカイブ | ログ収集要否のフラグを示す。trueとすることで、CloudWatch Logsのサブスクリプション・フィルタのフィルタ条件となる。<br>統計分析ログでは常にtrueとする。 | archive |
| ログの種類 | ログの種類を示す。種類は、statistics（統計分析）とする。 | type |
| カテゴリ | ログの業務区分を示す。本属性の値により、ログの格納先が振り分けられる。<br>prescription、dispensing、duplicate-medications-checkのいずれか。 | category |
| 日時 | ログ出力対象の処理が実行された現在日時（JST）を示す。形式は「yyyy/MM/dd HH:mm:ss」とする（運用ログのtimestampとは書式が異なる）。 | time |
| UUID | 一意の値。重複実行が発生した場合に重複排除するための情報。 | logId |
| LambdaのリクエストID | LambdaのリクエストIDを示す。アクセスログと紐付けるための情報。<br>Lambdaの実行コンテキストから取得する（API Gatewayのリクエストでは、Lambda Web Adapterが付与する`x-amzn-lambda-context`ヘッダの値と同じ）。API Gateway以外のトリガでも取得できるよう、ヘッダには依存しない。 | requestId |
| API GatewayリクエストのBodyのサイズ | API Gatewayから受け取ったリクエストのBodyのサイズを示す。<br>文字列の長さを取っているため、byte数とは異なる可能性がある。 | requestBodySize |
| 任意のデータ値 | 任意の値。 | 任意のデータキー |

出力例：

{"archive":"true","type":"statistics","category":"prescription","time":"2006/01/02 15:04:05","logId":"6CD36833-CA46-4F89-A65C-86DD674FB320","requestId":"xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx","requestBodySize":"100","key1":"val1"}

<a id="Audit"></a>

##### 業務監査ログのログフォーマット

{"archive":"アーカイブ","type":"ログの種類","category":"カテゴリ","time":"日時","logId":"UUID","任意のデータキー1":"任意のデータ値1","任意のデータキー2":"任意のデータ値2"}

出力される業務監査ログは、上記のフォーマットに従う。業務開発者が意識する必要のある項目は、任意のデータ値のみである。各項目の概要を次の表に示す。

**業務監査ログの詳細**

| 項目 | 概要 | Key |
| --- | --- | --- |
| アーカイブ | ログ収集要否のフラグを示す。trueとすることで、CloudWatch Logsのサブスクリプション・フィルタのフィルタ条件となる。<br>業務監査ログでは常にtrueとする。 | archive |
| ログの種類 | ログの種類を示す。種類は、opeaudit（業務監査）とする。 | type |
| カテゴリ | ログの業務区分を示す。本属性の値により、ログの格納先が振り分けられる。<br>opeauditのみ。 | category |
| 日時 | ログ出力対象の処理が実行された現在日時（JST）を示す。形式は「yyyy/MM/dd HH:mm:ss」とする（運用ログのtimestampとは書式が異なる）。 | time |
| UUID | 一意の値。重複実行が発生した場合に重複排除するための情報。 | logId |
| 任意のデータ値 | 任意の値。 | 任意のデータキー |

出力例：

{"archive":"true","type":"opeaudit","category":"opeaudit","time":"2006/01/02 15:04:05","logId":"6CD36833-CA46-4F89-A65C-86DD674FB320","key":"value","key2":…}

<a id="requestLogFormat"></a>

##### リクエストデータ出力ログのログフォーマット

{"type":"ログの種類","time":"日時","requestId":"リクエストID","requestHeader":"リクエストヘッダ","requestBodySize":"リクエストボディのサイズ"}

リクエストデータ出力ログは、上記のフォーマットに従う。業務開発者が意識する必要のある項目はない（ソフトウェアフレームワークが出力する）。各項目の概要を次の表に示す。

**リクエストデータ出力ログの詳細**

| 項目 | 概要 | Key |
| --- | --- | --- |
| ログの種類 | ログの種類を示す。種類は、requestdata_nons3transfer（固定）とする。 | type |
| 日時 | ログ出力対象の処理が実行された現在日時（JST）を示す。形式は「yyyy/MM/dd HH:mm:ss」とする（運用ログのtimestampとは書式が異なる）。 | time |
| リクエストID | LambdaのリクエストID。運用ログと紐づけるためのID。 | requestId |
| リクエストヘッダ | リクエストヘッダ（許可リストに含まれるキーのみ）。 | requestHeader |
| リクエストボディのサイズ | リクエストボディのサイズ（バイト数）。内容は出力しない。 | requestBodySize |

出力例：

{"type":"requestdata_nons3transfer","time":"2006/01/02 15:04:05","requestId":"xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx","requestHeader":"リクエストヘッダ","requestBodySize":"リクエストボディのサイズ"}

#### ログレベル

本システムで出力可能なログのレベルを以下に示す。

| レベル | 概要 |
| --- | --- |
| DEBUG | 開発モード時にのみ出力するメッセージ。開発時のデバッグに用いる。 |
| INFO | 注目すべき処理の開始・終了時に出力するメッセージ。業務量の把握に用いる。 |
| WARN | 復旧が可能なエラーの発生時に出力するメッセージ。業務エラーの記録に用いる。 |
| ERROR | 復旧が不可能なエラーの発生時に出力するメッセージ。システム運用の継続が困難な事象の記録に用いる。 |

## 機能詳細

### API仕様

ロギングのAPI仕様を以下に示す。

#### Logger.Debug／Info／Warn／Error

メッセージ、またはメッセージIDに対応したメッセージを、各レベルのログとして出力する。

| 関数 | 説明 |
| --- | --- |
| Debug | メッセージをDEBUGレベルのログとして出力する。 |
| Info | メッセージIDと置換文字列を受け渡し、対応したメッセージをINFOレベルのログとして出力する。 |
| Warn | メッセージIDと置換文字列を受け渡し、対応したメッセージをWARNレベルのログとして出力する。 |
| Error | メッセージIDと置換文字列を受け渡し、対応したメッセージをERRORレベルのログとして出力する。 |

##### 事前条件

なし。

##### 入力情報

| 関数 | 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- | --- |
| Debug | メッセージ | string | 要 | 出力するメッセージ。 |
| Info、Warn、Error | メッセージID | string | 要 | 出力するメッセージのメッセージID。 |
| 共通 | 埋め込み文字（可変長配列） | ...any | 不要 | メッセージに埋め込む文字。 |

##### 出力情報

なし。

##### 処理ロジック

1. Info、Warn、Errorは、メッセージIDに対応するメッセージ（内部メッセージID、外部メッセージID、メッセージ）を取得し、埋め込み文字を埋め込む。
2. Debugは、メッセージを文字列として出力する。
3. 関数に対応するログレベルで、「[運用ログのログフォーマット](#operation)」に従ってログを出力する。設定したログレベル未満のログは出力しない（「[運用ログの設定値](#operationInfo)」を参照）。

##### 例外

なし。

#### Logger.DebugE／InfoE／WarnE／ErrorE

エラー情報とメッセージ（またはメッセージIDに対応したメッセージ）を、各レベルのログとして出力する。

| 関数 | 説明 |
| --- | --- |
| DebugE | エラー情報と文字列をDEBUGレベルのログとして出力する。 |
| InfoE | エラー情報とメッセージIDを受け渡し、対応したメッセージをINFOレベルのログとして出力する。 |
| WarnE | エラー情報とメッセージIDを受け渡し、対応したメッセージをWARNレベルのログとして出力する。 |
| ErrorE | エラー情報とメッセージIDを受け渡し、対応したメッセージをERRORレベルのログとして出力する。 |

##### 事前条件

なし。

##### 入力情報

| 関数 | 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- | --- |
| 共通 | エラー情報 | error | 要 | 出力するエラー。 |
| DebugE | メッセージ | string | 要 | 出力するメッセージ。 |
| InfoE、WarnE、ErrorE | メッセージID | string | 要 | 出力するメッセージのメッセージID。 |
| 共通 | 埋め込み文字（可変長配列） | ...any | 不要 | メッセージに埋め込む文字。 |

##### 出力情報

なし。

##### 処理ロジック

1. InfoE、WarnE、ErrorEは、メッセージIDに対応するメッセージを取得し、埋め込み文字を埋め込む。DebugEは、メッセージを文字列として出力する。
2. エラー情報のスタックトレース（%+v形式）を加えて、「[運用ログのログフォーマット](#operation)」（エラー出力時のログ）に従ってログを出力する。設定したログレベル未満のログは出力しない。

##### 例外

なし。

#### Logger.AddInfo／AddStatisticsInfo

ログに出力するキーと値のペアを設定する。

| 関数 | 説明 |
| --- | --- |
| AddInfo | 運用ログに出力するキーと値のペアを設定する。前回設定した内容は置き換える。 |
| AddStatisticsInfo | 統計分析ログに出力するキーと値のペアを設定する。前回設定した内容は置き換える。 |

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| 追加するキーと値のペア | ...any | 要 | キーと値を交互に並べる。キーは文字列であること。 |

##### 出力情報

なし。

##### 処理ロジック

1. AddInfoは、以降の運用ログに出力するキーと値のペアとして、引数の内容を設定する。前回設定した内容は置き換える。
2. AddStatisticsInfoは、以降の統計分析ログに出力するキーと値のペアとして、引数の内容を設定する。前回設定した内容は置き換える。

##### 例外

なし。

#### Logger.ClearInfo／ClearStatisticsInfo

ログに出力する情報を初期化する。

| 関数 | 説明 |
| --- | --- |
| ClearInfo | 運用ログに出力する情報（AddInfoで設定したもの）を初期化する。 |
| ClearStatisticsInfo | 統計分析ログに出力する情報（AddStatisticsInfoで設定したもの）を初期化する。 |

##### 事前条件

なし。

##### 入力情報

なし。

##### 出力情報

なし。

##### 処理ロジック

1. AddInfo（ClearInfoの場合）、またはAddStatisticsInfo（ClearStatisticsInfoの場合）で設定した情報を破棄する。

##### 例外

なし。

#### Logger.Statistics

受け取ったログメッセージをJSONにして、統計分析ログとして出力する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ログの種類 | string | 要 | ログの種類。詳細は「[統計分析ログのログフォーマット](#statistics)」を参照すること。 |
| カテゴリ | string | 要 | カテゴリ。詳細は「[統計分析ログのログフォーマット](#statistics)」を参照すること。 |
| ログメッセージ | map\[string\]any | 要 | 出力する任意のデータ。json.Marshalが使用できる型を使用すること（<https://pkg.go.dev/encoding/json#Marshal>）。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラー情報 | error | 出力に失敗した場合のエラー情報。 |

##### 処理ロジック

1. 「[統計分析ログのログフォーマット](#statistics)」の項目（アーカイブ、ログの種類、カテゴリ、日時、UUID等）に、AddStatisticsInfoで設定したキーと値、ログメッセージを加える。
2. JSONに変換し、標準出力に出力する。

##### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| error | AddStatisticsInfoで設定した情報がキーと値のペアになっていない場合、またはJSONへの変換に失敗した場合 | システムエラー（E_FRAW_0001）を返す。ログは出力しない。 |

#### Logger.Audit

受け取ったログメッセージをJSONにして、業務監査ログとして出力する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ログの種類 | string | 要 | ログの種類。詳細は「[業務監査ログのログフォーマット](#Audit)」を参照すること。 |
| カテゴリ | string | 要 | カテゴリ。詳細は「[業務監査ログのログフォーマット](#Audit)」を参照すること。 |
| ログメッセージ | map\[string\]string | 要 | 出力する任意のデータ。 |

##### 出力情報

なし。

##### 処理ロジック

1. 「[業務監査ログのログフォーマット](#Audit)」の項目（アーカイブ、ログの種類、カテゴリ、日時、UUID）に、ログメッセージを加える。
2. JSONに変換し、標準出力に出力する。

##### 例外

なし。

#### Logger.OutputRequestData

受け取ったリクエスト内容をJSONにして、リクエストデータ出力ログとして出力する。本関数はソフトウェアフレームワークが呼び出すため、ビジネスロジックで呼び出す必要はない。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| リクエストID | string | 要 | LambdaのリクエストID。 |
| リクエストヘッダ | map\[string\]string | 要 | 許可リストに含まれるキーのみ出力する（MaskForMapで絞り込む。キーは大文字・小文字を区別しない）。 |
| リクエストボディのサイズ | int | 要 | 内容は出力しない。サイズのみ出力する。 |

##### 出力情報

なし。

##### 処理ロジック

1. SetOutputRequestDataで出力する設定になっていない場合は、何も出力せずに終了する。
2. リクエストヘッダを、MaskForMapで許可リストに含まれるキーに絞り込む。
3. 「[リクエストデータ出力ログのログフォーマット](#requestLogFormat)」に従ってJSONに変換し、標準出力に出力する。

##### 例外

なし。

#### Logger.SetOutputRequestData

リクエストデータ出力ログを出力するかを設定する。出力する場合は、引数にtrueを指定して呼び出す。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| リクエストログの出力要否 | bool | 要 | trueの場合はリクエストデータ出力ログを出力する。 |

##### 出力情報

なし。

##### 処理ロジック

1. 引数の出力要否を保持する。OutputRequestDataは、この設定に従って出力するかを判断する。

##### 例外

なし。

#### Logger.WarnWithCodableError／ErrorWithCodableError

エラーが持つメッセージID（エラーコード）と置き換え文字列に対応するメッセージで、ログを出力する。エラーコードに対応するメッセージがない場合は、そのまま出力する。

| 関数 | 説明 |
| --- | --- |
| WarnWithCodableError | WARNレベルのログを出力する。 |
| ErrorWithCodableError | ERRORレベルのログを出力する。 |

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| エラーコード定義付きエラー情報 | CodableError | 要 | 出力するエラー。 |

##### 出力情報

なし。

##### 処理ロジック

1. エラーからメッセージID（エラーコード）と置き換え文字列を取得し、対応するメッセージを取得する。
2. エラーのスタックトレースを加えて、WARN（WarnWithCodableError）またはERROR（ErrorWithCodableError）レベルのログを出力する。

##### 例外

なし。

#### Logger.ErrorWithUnexpectedError

予期せぬエラーをログに出力する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| エラー情報 | error | 要 | 出力する予期せぬエラー。 |

##### 出力情報

なし。

##### 処理ロジック

1. 予期せぬエラーを表すメッセージ（E_FRAW_0004）に、エラーのスタックトレースを加えて、ERRORレベルのログを出力する。

##### 例外

なし。

#### Logger.WarnWithMultiCodableError

複数のエラーを持つエラーを、WARNレベルのログに出力する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| エラーコード定義付きエラー情報 | MultiCodableError | 要 | 複数のエラーを持つエラー。 |

##### 出力情報

なし。

##### 処理ロジック

1. エラーが持つ各エラーについて、メッセージID（エラーコード）と置き換え文字列に対応するメッセージを取得する。
2. 取得したメッセージをまとめて、WARNレベルのログとして出力する。

##### 例外

なし。

#### Logger.Sync

バッファリングされたログを書き出す（フラッシュする）。

##### 事前条件

なし。

##### 入力情報

なし。

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラー情報 | error | 書き出しに失敗した場合のエラー情報。 |

##### 処理ロジック

1. バッファリングされたログを出力先に書き出す。

##### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| error | 書き出しに失敗した場合 | エラーを返す。 |

#### MaskForStruct

構造体の `mask` タグを付けたフィールドの値をマスクした値を返す。業務ログとして構造体を出力する場合は、本関数でマスクしてから出力する（「[機密情報のマスク](#機密情報のマスク)」を参照）。

##### 事前条件

- マスクしたいフィールドに `mask` タグを付けていること。

`mask` タグの書式を以下に示す。

| タグ | マスクの方法 |
| --- | --- |
| `mask:"full"` | 値のすべての文字を「*」に置き換える。 |
| `mask:"phone"` | 下4桁を残し、それより前の文字を「*」に置き換える。 |

タグの指定例を以下に示す。

```golang
type User struct {
    Name  string `json:"name"`
    Email string `json:"email" mask:"full"`
    Tel   string `json:"tel" mask:"phone"`
}
```

マスクでは、値の文字を「*」に置き換える。`mask:"full"` は、値のすべての文字を「*」に置き換える（文字数は変えない）。`mask:"phone"` は、下4桁を残し、それより前の文字を「*」に置き換える（例：「090-1234-5678」→「*********5678」）。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| v | any | 要 | マスクする構造体（構造体のポインタを含む）。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| マスク後の値 | any | `mask` タグを付けたフィールドの値をマスクした値。引数の値は変更しない。 |

##### 処理ロジック

1. 引数の構造体のフィールドを走査し、`mask` タグを付けたフィールドの値を、タグの種類に応じてマスクする。
2. マスクした値を返す。`mask` タグのないフィールドは、そのままの値とする。

##### 例外

なし。構造体以外の値を渡した場合は、マスクせずにそのまま返す。

#### MaskForMap

許可リストに含まれるキーだけを残したmapを返す。ソフトウェアフレームワークがリクエストデータ出力ログにリクエストヘッダを出力する際に使用する専用の関数であり、業務からは呼び出さない。任意のmapの出力には使用できない（業務のmapのキーは、ソフトウェアフレームワークの許可リストでは判断できないため）（「[機密情報のマスク](#機密情報のマスク)」を参照）。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| v | map\[string\]string | 要 | 絞り込むmap（リクエストヘッダなど）。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 絞り込み後のmap | map\[string\]string | 許可リストに含まれるキーだけを持つmap。引数のmapは変更しない。 |

##### 処理ロジック

1. 引数のmapのキーを、許可リストと大文字・小文字を区別せずに照合する。
2. 許可リストに含まれるキーと値だけを、新しいmapに格納して返す。許可リストに含まれないキー（Authorization、Cookie など）は出力しない。

許可リストは、ソフトウェアフレームワークのコードで定義する。一般にログに出力してよいキーを、次のとおり登録する。

| キー | 内容 |
| --- | --- |
| Accept | 受け入れるメディアタイプ |
| Accept-Encoding | 受け入れるエンコーディング |
| Accept-Language | 受け入れる言語 |
| Cache-Control | キャッシュの制御 |
| Content-Encoding | ボディのエンコーディング |
| Content-Length | ボディのサイズ |
| Content-Type | ボディのメディアタイプ |
| Host | 接続先のホスト |
| Origin | リクエストの送信元のオリジン |
| User-Agent | クライアントの種類 |
| X-Forwarded-Port | 接続先のポート（ロードバランサが付与） |
| X-Forwarded-Proto | 接続に使用したプロトコル（ロードバランサが付与） |
| X-Amzn-Trace-Id | AWS X-Ray形式のトレースID |
| traceparent | W3C Trace Contextのトレース情報 |
| tracestate | W3C Trace Contextのベンダ固有のトレース情報 |
| X-Request-Id | リクエストの識別子 |

次のキーは、認証情報や個人情報を含むため許可リストに登録しない（出力しない）。

- 認証情報を含むキー：Authorization、Cookie、Set-Cookie、X-Api-Key、X-Amz-Security-Token
- 個人情報を含むおそれのあるキー：X-Forwarded-For（クライアントのIPアドレス）、Referer（URLのクエリ文字列）
- 認可の情報を含むキー：x-amzn-request-context、x-amzn-lambda-context（Lambda Web Adapterが付与するリクエストコンテキスト）

キーを追加する場合は、ログに出力しても問題がないことを確認したうえで、ソフトウェアフレームワークのコードに追加する。

##### 例外

なし。

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| LOGCONFIG_LOGLEVEL（ログレベル） | 不要 | 出力するログレベル。設定したログレベル以上のログを出力する。 | 本番相当の環境（環境変数「ENV」が「stg」、「prd」、「stg2-a」のいずれか）では「info」、それ以外の環境では「debug」 | 取得元：環境変数 |
| LOGCONFIG_LOGPATH（出力先） | 不要 | ログの出力先。 | stdout | 取得元：環境変数 |
| LOGCONFIG_DEVELOPMENT（出力形式） | 不要 | ログフォーマットの設定。ローカル環境（環境変数「ENV」が「local」または「localTest」の場合）では「true」とし、それ以外の環境では「false」とする。 | false | 取得元：環境変数 |

## 利用例

本機能の利用例を以下に示す。

### 初期化処理

業務の初期化処理で、ロギング機能をビジネスロジックに渡す例を以下に示す。

```golang
// 業務の初期化処理
func initBiz(ac component.ApplicationContext, r *gin.Engine) {
    // omitted

    // (1) ビジネスロジックの作成
    sampleService := service.New(ac.GetLogger())

    // omitted
}
```

- （1） ビジネスロジックの初期化時に、componentからロギング機能を取得し、ビジネスロジックで利用できるようにする。

### 運用ログの利用例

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
func (s *sampleService) Execute() (*entity.Sample, error) {

    // omitted

    // (4) ログ出力
    // Debugログ出力
    s.log.Debug("メッセージ")

    // Infoログ出力
    s.log.Info("i.fraw.0001", "埋め込み文字列")

    // Warnログ出力
    s.log.Warn("w.fraw.0001", "埋め込み文字列")

    // Errorログ出力
    s.log.Error("e.fraw.0001", "埋め込み文字列")

    // omitted

}
```

- （1） ロギング機能のパッケージをインポートする。
- （2） ビジネスロジックの構造体を初期化する。ロギング機能（Logger）を受け取り、フィールドに設定する。
- （3） ビジネスロジックを実行する。
- （4） 各レベルのログを出力する。

なお、業務開発者は、オンライン処理・バッチ処理の制御機能を使用するため、処理の開始・終了のINFOログや、システムエラーのERRORログを直接出力する必要はない。上記は、ロギングAPIの利用例である。

### 統計分析ログの利用例

統計分析ログの出力の実装例を以下に示す。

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
type sampleService struct {
    log logging.Logger
}

type sampleMap struct {
    Key string
    Val string
}

// (3) 初期化処理
func New(log logging.Logger) SampleService {
    return &sampleService{
        log: log,
    }
}

// (4) 関数呼び出し
func (s *sampleService) Execute() (*entity.Sample, error) {

    // omitted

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

    // omitted

}
```

- （1） ロギング機能のパッケージをインポートする。
- （2） ビジネスロジックの構造体と、ログメッセージに使う構造体を宣言する。
- （3） ビジネスロジックの構造体を初期化する。ロギング機能（Logger）を受け取り、フィールドに設定する。
- （4） ビジネスロジックを実行する。
- （5） 統計分析ログを出力する。

### 業務監査ログの利用例

業務監査ログの出力の実装例を以下に示す。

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
type sampleService struct {
    log logging.Logger
}

// (3) 初期化処理
func New(log logging.Logger) SampleService {
    return &sampleService{
        log: log,
    }
}

// (4) 関数呼び出し
func (s *sampleService) Execute() (*entity.Sample, error) {

    // omitted

    logmsg := map[string]string{"key1": "value1"}
    // (5) 業務監査のログ出力
    s.log.Audit("opeaudit", "opeaudit", logmsg)

    // omitted

}
```

- （1） ロギング機能のパッケージをインポートする。
- （2） ビジネスロジックの構造体を宣言する。
- （3） ビジネスロジックの構造体を初期化する。ロギング機能（Logger）を受け取り、フィールドに設定する。
- （4） ビジネスロジックを実行する。
- （5） 業務監査ログを出力する。

### リクエストデータ出力ログの利用例

リクエストデータ出力ログの実装例を以下に示す。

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
    ac.GetLogger().SetOutputRequestData(true)

    // omitted
}
```

- （1） ロギング機能のパッケージをインポートする。
- （2） リクエストデータ出力ログを出力するように設定する。ログの出力はソフトウェアフレームワークが行うため、ビジネスロジックで呼び出す必要はない。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

ログは標準出力に出力される。標準出力に出力されたログは、Lambdaの実行環境によりCloudWatch Logsに記録される。CloudWatch Logsへの記録は、本機能では行わない。

### 利用するDBテーブル

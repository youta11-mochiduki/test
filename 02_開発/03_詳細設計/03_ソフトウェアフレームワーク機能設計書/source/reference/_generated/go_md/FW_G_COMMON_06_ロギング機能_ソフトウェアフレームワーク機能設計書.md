# ソフトウェアフレームワーク機能設計書（FW_G_COMMON_06：ロギング機能）

## 機能概要

### 概要

APで発生した障害の検知のために監視ログを出力したり、原因究明及び解析に使用する詳細情報を業務ログに出力したりする。  
また、内部監査向けに監査証跡として監査ログを出力する。  
ログ出力先などの環境依存値をAPから切り出し外部管理する。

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
| 3 | go.uber.org/zap | 標準ライブラリより高速にログを記録する。 |

### コンポーネント

#### コンポーネント図

コンポーネントの相関図を以下に示す。

![](images/logging_component.png) logging（着色部）：本機能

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
| 6 | go.uber.org/zap | 標準ライブラリより高速にログを記録する。 |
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
| 1 | OutputRequestData | 受け取ったリクエスト内容をjsonにして出力する。 | 引数 | map\[string\]string | リクエストヘッダ | - |
| 1 | OutputRequestData | 受け取ったリクエスト内容をjsonにして出力する。 | 引数 | string | リクエストボディ | - |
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

{"Timestamp":"日時","Level":"ログレベル","Message":"ログメッセージ"}

出力されるINFOレベルのログは、上述したフォーマットに従ったものになる。業務開発者が意識する必要のある項目は、ログメッセージのみである。 それぞれの概要は次の表に示す。

**運用ログの詳細**

| 項目 | 概要 | Key |
| --- | --- | --- |
| 日時 | ログ出力対象の処理が実行された現在日時（JST）を示す。形式「yyyy-MM-dd HH:mm:ss.SSS」で出力される。 | Timestamp |
| ログレベル | DEBUG, INFO, WARN, ERRORの内どれか。 | Level |
| ログメッセージ | ログメッセージ。 | Message |

出力例:

{"Timestamp":"2020-02-04 15:59:52:615","Level":"INFO","Message":"REST API呼び出し[http://localhost:18080/api/vi/patient/01000001/\*/00000990"}](http://localhost:18080/api/vi/patient/01000001/*/00000990"})

【 エラー出力時のログ 】

{"Timestamp":"日時","Level":"ログレベル","Message":"ログメッセージ","ErrorMessage":"エラーメッセージ"}

WARN、ERRORレベルのログでは、ログのメッセージIDも併せて出力されるフォーマットとなっている。これにより、ログ解析時にどのエラーがどの程度の頻度で発生しているかを容易に判断することを可能とする。

| 項目 | 説明 | Key |
| --- | --- | --- |
| 日時 | ログ出力対象の処理が実行された現在日時（JST）を示す。形式「yyyy-MM-dd HH:mm:ss.SSS」で出力される。 | Timestamp |
| ログレベル | DEBUG, INFO, WARN, ERRORの内どれか。 | Level |
| ログメッセージ | ログメッセージ。 | Message |
| エラーメッセージ | エラーメッセージ。 | Traceback |

出力例:

{"Timestamp":"2020-02-04 15:59:52:615","Level":"INFO","Message":"REST API呼び出し[http://localhost:18080/api/vi/patient/01000001/\*/00000990","Traceback":"func1,func2,func3"}](http://localhost:18080/api/vi/patient/01000001/*/00000990","Traceback":"func1,func2,func3"})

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
| LambdaのリクエストID | LambdaのリクエストIDを示す。アクセスログとの紐付けをするための情報。 | requestId |
| APIGatewayProxyRequestのBodyのサイズ | APIGatewayProxyRequestのBodyのサイズを示す。<br>文字列の長さを取っているためbyte数とは異なる可能性がある。 | request_body_size |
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

{"type":"ログの種類","time":"日時","requestID":"リクエストID","requestHeader":"リクエストヘッダ","requestData":"リクエスト内容"}

リクエストデータ出力ログは、上述したフォーマットに従ったものになる。業務開発者が意識する必要のある項目は、リクエストID、リクエスト内容のみである。 それぞれの概要は次の表に示す。

**リクエストデータ出力ログの詳細**

| 項目 | 概要 | Key |
| --- | --- | --- |
| ログの種類 | ログの種類を示す。種類は、requestdata_s3transfer固定とする。 | type |
| 日時 | ログ出力対象の処理が実行された現在日時（JST）を示す。形式は「yyyy-MM-dd HH:mm:ss」とする。 | time |
| リクエストID | 運用ログと紐づけするためのID。 | requestID |
| リクエストヘッダ | リクエストヘッダ。 | requestHeader |
| リクエスト内容 | リクエスト内容。 | requestData |

出力例:

{"type":"requestdata_nons3transfer","time":"2006-01/02 15:04:05","requestID":"I0001","requestHeader":"リクエストヘッダ","requestData":"リクエスト内容"}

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

    // ビジネスロジックの作成（1）
    sampleService := service.New(ac.GetLogger())

    // omitted
}
```

- （1） ビジネスロジック初期化時に、componentからロギング機能を取得し、ビジネスロジック側で利用できる状態にする。

### 運用ログの使用例

ログ出力の実装例を以下に示す。

```golang
package service 
 // インポート（1）
import ( 
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/logging"
) 

type SampleService interface {
    Execute() (*entity.Sample, error)
}

type sampleService struct { 
    log logging.Logger 
} 

// 初期化処理（2）
func New(log logging.Logger) SampleService {
    return &sampleService{
        log: log,
    }
}

// 関数呼び出し（3）
func (s *sampleService)Example() (*entity.Sample, error) { 
    
    // ommited

    // ログ出力（4）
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

### 統計分析ログの使用例

統計分析のログ出力の実装例を以下に示す。

```golang
package service

// インポート（1）
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/logging"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// 構造体宣言（2）
type sampleMap struct {
    Key string
    Val string
}

// 初期化処理（3）
func New(log logging.Logger) SampleService {
    return &sampleMap{
        Key: "sampleKey",
        Val: "sampleVal",
    }
}


// 関数呼び出し（4）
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
    // 統計分析のログ出力 （5）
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

// インポート（1）
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/logging"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// 構造体宣言（2）
type sampleMap struct {
    Key string
    Val string
}


// 初期化処理（3）
func New(log logging.Loger) SampleService {
    return &sampleService{
        log logging
    }
}


// 関数呼び出し（4）
func (s *sampleService)example() (*entity.Sample, error) {

    // ommited
    
    logmsg := map[string]string{"key1": "value1"}
    // 業務監査のログ出力（5）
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

// インポート （1）
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/logging"
)

// 初期化処理
func initBiz(ac component.ApplicationContext, r *gin.Engine) {

    // omitted

    // リクエストデータ出力ログ出力要否 （2）
    ac.GetLogger().SetOutputRequestData(truse)

    // omitted
}
```

- （1） インポートするパッケージ。
- （2） リクエストデータ出力ログを出力する設定。ログの出力はソフトウェアフレームワークにて実施するため、ビジネスロジックでの呼び出しは不要。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

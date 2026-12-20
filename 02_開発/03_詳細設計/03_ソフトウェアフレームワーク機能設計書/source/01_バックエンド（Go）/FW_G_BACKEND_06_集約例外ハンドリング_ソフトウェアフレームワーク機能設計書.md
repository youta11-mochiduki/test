# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_06：集約例外ハンドリング）

## 機能概要

### 概要

APで発生したエラーを集約的に処理し、エラー種別に応じた応答、ログ出力および呼び出し元へのエラー通知を行う機構を提供する。

業務のエラーはエラーの型（ValidationError、BusinessError、BusinessErrors、OtherError、SystemError）で表す。エラーの型に応じて、ログのレベルとエラー応答を決める。

#### エラーの種類

本機能が扱うエラーの種類を以下に示す。

| No | エラーの種類 | 概要 |
| --- | --- | --- |
| 1 | 入力エラー | 入力チェックのエラー。ユーザの再入力または外部システムからの再処理要求により業務再実行可能。 |
| 2 | 業務エラー | ビジネスロジックでのチェック（入力チェックではチェックできない、リクエストデータ以外の情報と照合する必要があるチェック）のエラー。発生後はユーザの画面操作または外部システムからの再処理要求によりシステムの正常ルートへの復帰が可能。<br>例：<br>・在庫切れエラー<br>・排他制御エラー<br>・一意制約違反エラー |
| 3 | 警告エラー | 認証・認可または共通の要求受付条件を満たさず、要求を受け付けられない場合のエラー（【処理方式設計書】7.4 エラー定義）。<br>例：<br>・不正なURLの指定、未対応のHTTPメソッド（AP基盤が検出）<br>・要求データサイズの上限超過<br>・未認証、アクセス権限不足（認証基盤が検出。本機能の対象外） |
| 4 | システムエラー | 業務設計の想定範囲外の異常事態が発生し、以後の処理には復帰できない致命的なエラー。<br>例：<br>・DB接続エラーや外部システムとの連携エラー<br>・業務上発生しえない不整合状態の検知 |

※警告エラーはエラーの分類名であり、ログレベルのWARNを一律に指定するものではない。

#### エラーの型と処理

エラーの種類ごとの型、ログのレベル、エラー応答を以下に示す。型とログのレベルは実装（pkg/errors、pkg/logging）に従う。エラー応答は業務側が実装する`api.ErrorResponses`の各メソッドに対応する。

| エラーの種類 | エラーの型 | 作成関数 | ログのレベル | エラー応答（ErrorResponses） |
| --- | --- | --- | --- | --- |
| 入力エラー | ValidationError | NewValidationError、NewValidationErrorWithCause | WARN | ValidationErrorResponse |
| 業務エラー（単独） | BusinessError | NewBusinessError、NewBusinessErrorWithCause、NewBusinessErrorWithAdditionalInfo、NewBusinessErrorWithCauseAndAdditionalInfo | WARN | BusinessErrorResponse（単独の業務エラーは、BusinessError.AsによりBusinessErrorsとして扱われる） |
| 業務エラー（複数） | BusinessErrors | NewBusinessErrors | WARN | BusinessErrorResponse |
| 警告エラー（APが検出。業務の設計範囲外の要求など） | OtherError（その他エラー） | NewOtherError | WARN | UnexpectedErrorResponse（専用の応答メソッドはない） |
| 警告エラー（AP基盤が検出。不正なURL・未対応のHTTPメソッド） | NoRouteError（NOT_FOUND）、NoMethodError（METHOD_NOT_ALLOWED） | - | 出力しない（DEBUGのみ） | WarnErrorResponse |
| システムエラー | SystemError | NewSystemError | ERROR | SystemErrorResponse |
| 想定外のエラー（上記以外のerror、panic） | コードを持たないerror | - | ERROR（ErrorWithUnexpectedError） | UnexpectedErrorResponse |
| 致命的なエラー | - | - | 本機能の対象外 | - |

#### 各エラーのハンドリング方法

オンライン処理でエラーが発生した場合、エラーの種類ごとに以下のハンドリングを行う。本機能ではこれを集約して実施する仕組みを提供する。

| No | エラーの種類 | エラーハンドリング方法 |
| --- | --- | --- |
| 1 | 入力エラー | 処理を中断する。<br>WARNレベルのログを出力する。<br>クライアントへの応答にエラー情報を出力する。 |
| 2 | 業務エラー | 処理を中断する。<br>ExecuteTransactionがロールバックする（DBへは書き込まれず、S3の補償トランザクションが実行される）。<br>WARNレベルのログを出力する。<br>クライアントへの応答にエラー情報を出力する。 |
| 3 | 警告エラー | 処理を中断する。<br>APが検出した場合（OtherError）は、ExecuteTransactionがロールバックし（DBへは書き込まれず、S3の補償トランザクションが実行される）、WARNレベルのログを出力する。<br>AP基盤が検出した不正なURL・未対応のHTTPメソッドは、ビジネスロジックを呼び出さずに応答し、ログは出力しない。<br>クライアントへの応答にエラー情報を出力する。 |
| 4 | システムエラー | 処理を中断する。<br>ExecuteTransactionがロールバックする（DBへは書き込まれず、S3の補償トランザクションが実行される）。<br>ERRORレベルで監視ログを出力する（システム基盤の機能で運用管理者へ通知される）。<br>クライアントへの応答にエラー情報を出力する。 |

DBトランザクションのロールバックは【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】で実施する。

エラー時の応答内容は【[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)】のエラーレスポンスの設定に従い、ログ出力は【[FW_G_BACKEND_09 ロギング](./FW_G_BACKEND_09_ロギング_ソフトウェアフレームワーク機能設計書.md)】と連携する。

### 前提条件

なし。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 入力エラーの作成 | NewValidationError(errorCode string, args ...any) *ValidationError | ValidationErrorを作成する。詳細は「[NewValidationError](#newvalidationerror)」を参照。 |
| 入力エラーの作成（原因あり） | NewValidationErrorWithCause(cause error, errorCode string, args ...any) *ValidationError | 原因となるエラーを指定して、ValidationErrorを作成する。詳細は「[NewValidationErrorWithCause](#newvalidationerrorwithcause)」を参照。 |
| 入力エラーの詳細取得 | (*ValidationError).ErrorDetails() map[string]string | 項目ごとの入力エラーの詳細を返す。詳細は「[ValidationError.ErrorDetails](#validationerrorerrordetails)」を参照。 |
| 業務エラーの作成 | NewBusinessError(errorCode string, args ...any) *BusinessError | BusinessErrorを作成する。詳細は「[NewBusinessError](#newbusinesserror)」を参照。 |
| 業務エラーの作成（原因あり） | NewBusinessErrorWithCause(cause error, errorCode string, args ...any) *BusinessError | 原因となるエラーを指定して、BusinessErrorを作成する。詳細は「[NewBusinessErrorWithCause](#newbusinesserrorwithcause)」を参照。 |
| 業務エラーの作成（追加情報あり） | NewBusinessErrorWithAdditionalInfo(info map[string]any, errorCode string, args ...any) *BusinessError | 追加情報を指定して、BusinessErrorを作成する。詳細は「[NewBusinessErrorWithAdditionalInfo](#newbusinesserrorwithadditionalinfo)」を参照。 |
| 業務エラーの作成（原因・追加情報あり） | NewBusinessErrorWithCauseAndAdditionalInfo(info map[string]any, cause error, errorCode string, args ...any) *BusinessError | 追加情報と原因となるエラーを指定して、BusinessErrorを作成する。詳細は「[NewBusinessErrorWithCauseAndAdditionalInfo](#newbusinesserrorwithcauseandadditionalinfo)」を参照。 |
| 業務エラー（複数）の作成 | NewBusinessErrors(errs ...*BusinessError) *BusinessErrors | BusinessErrorsを作成する。詳細は「[NewBusinessErrors](#newbusinesserrors)」を参照。 |
| 業務エラーの追加情報の設定 | (*BusinessErrors).WithInfo(info any) | 追加情報を設定する。詳細は「[BusinessErrors.WithInfo](#businesserrorswithinfo)」を参照。 |
| 業務エラーの追加情報の取得 | (*BusinessErrors).Info() any | 追加情報を取得する。詳細は「[BusinessErrors.Info](#businesserrorsinfo)」を参照。 |
| その他エラーの作成 | NewOtherError(cause error, errorCode string, args ...any) *OtherError | OtherErrorを作成する。詳細は「[NewOtherError](#newothererror)」を参照。 |
| システムエラーの作成 | NewSystemError(cause error, errorCode string, args ...any) *SystemError | SystemErrorを作成する。詳細は「[NewSystemError](#newsystemerror)」を参照。 |
| エラーの文字列変換 | ErrorToString(err any) string | エラー情報を文字列に変換する。詳細は「[ErrorToString](#errortostring)」を参照。 |
| エラー応答の定義 | api.ErrorResponses | 業務側が実装するインタフェース。エラーの型ごとに、応答を作成する。詳細は「[ErrorResponses](#errorresponses)」を参照。 |
| エラー応答の振り分けの作成 | api.NewApiResponseFormatter(log logging.Logger) ApiResponseFormatter | ApiResponseFormatterを作成する。詳細は「[NewApiResponseFormatter](#newapiresponseformatter)」を参照。 |
| エラー応答の振り分け | (ApiResponseFormatter).ReturnResponseBody(ctx *gin.Context, errResponses ErrorResponses) | エラーの型に応じて、ErrorResponsesの対応するメソッドを呼び出し、応答を返す。詳細は「[ApiResponseFormatter.ReturnResponseBody](#apiresponseformatterreturnresponsebody)」を参照。 |
| エラーログの出力 | logging.LogError(log Logger, err error) | エラーの型に応じたレベルで、ログを出力する。詳細は「[LogError](#logerror)」を参照。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 2 | github.com/go-playground/validator/v10 | 入力チェックのエラーから、項目ごとの詳細（ValidationErrorのErrorDetails）を作成する。 |

### コンポーネント構成

#### コンポーネント図

コンポーネントの相関図を以下に示す。

```mermaid
flowchart LR
    subgraph BL["業務ロジック"]
        Biz["ビジネスロジック"]:::struct
    end

    subgraph FW["ソフトウェアフレームワーク機能"]
        subgraph ERRORS["errors"]
            Codable("CodableError<br>MultiCodableError"):::iface
            Errs["BusinessError<br>BusinessErrors<br>OtherError<br>SystemError<br>ValidationError"]:::struct
        end
        subgraph HANDLER["handler"]
            APIHandler["APILambdaHandler"]:::struct
        end
        subgraph APIPKG["api"]
            ErrorResponses("ErrorResponses"):::iface
            Formatter("ApiResponseFormatter"):::iface
        end
        subgraph LOGGING["logging"]
            LogError[["LogError"]]:::struct
        end
    end

    subgraph OSS["OSS"]
        OSS1["github.com/cockroachdb/errors"]:::struct
        OSS2["github.com/go-playground/validator/v10"]:::struct

        %% 見えない線で縦書きにする
        OSS1 ~~~ OSS2
    end

    subgraph LEGEND["凡例"]
        LegendIf("インタフェース"):::iface
        LegendSt["構造体"]:::struct
        LegendFn[["関数"]]:::struct

        %% 見えない線で縦書きにする
        LegendIf ~~~ LegendSt
        LegendSt ~~~ LegendFn
    end

    Biz --- Codable
    Biz --- ErrorResponses
    Errs --- Codable
    Errs --- OSS
    APIHandler --- Formatter
    APIHandler --- LogError
    Formatter --- ErrorResponses
    Formatter --- Errs
    LogError --- Errs

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style ERRORS fill:#cce5ff,stroke:#000000
```

errors（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | CodableError | エラーコード（ErrorCode）と引数（Args）を持つエラーのインタフェース。 |
| 3 | MultiCodableError | 複数のCodableErrorを保持するインタフェース。 |
| 4 | BusinessError | 業務エラーの構造体。 |
| 5 | BusinessErrors | 業務エラー（複数）の構造体。 |
| 6 | OtherError | その他エラーの構造体。 |
| 7 | SystemError | システムエラーの構造体。 |
| 8 | ValidationError | 入力エラーの構造体。 |
| 9 | ErrorResponses | エラー応答を作成するインタフェース。業務側で実装する。 |
| 10 | ApiResponseFormatter | エラーの型に応じて、ErrorResponsesのメソッドを振り分ける。 |
| 11 | APILambdaHandler | APIのエラー応答を行う。panicを回復し、想定外のエラーとして応答する。 |
| 12 | logging.LogError | エラーの型に応じたレベルで、ログを出力する。 |
| 13 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 14 | github.com/go-playground/validator/v10 | 入力チェックのエラーから、項目ごとの詳細を作成する。 |

### 実現方式

#### 集約例外ハンドリングの流れ（API）

- エラーの返却
  1. 入力エラー：入力チェックでエラーになった場合はValidationErrorを返す。
  2. 業務エラー：ビジネスロジックでビジネスルールの違反を検知した場合はBusinessErrorを返す。複数の場合はBusinessErrorsを返す。
  3. 警告エラー：個別の業務の設計範囲外のエラーはOtherError（その他エラー）を返す。
  4. システムエラー：業務の実装上発生してはいけない状態を検知した場合はSystemErrorを返す。
  5. 想定外のエラー：フレームワーク機能やシステム基盤で問題が発生すると、コードを持たないerrorが返される。
  6. 条件不成立：DB操作の条件不成立は業務エラーとして返す。一意制約違反（SQLSTATE 23505）は【[FW_G_BACKEND_13 DBアクセス制御（RDB）](./FW_G_BACKEND_13_DBアクセス制御（RDB）_ソフトウェアフレームワーク機能設計書.md)】のIsUniqueViolationで判定し、更新対象0件はビジネスロジックが発行したSQLの結果（sql.ResultのRowsAffected）で判定する。
  7. SQLの実行エラー：ビジネスロジックが、【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】のExecuteTransactionから受け取ったtxで発行したSQLが、上記の条件不成立以外のエラーを返した場合は、システムエラー（SystemError）として扱う。
- ログの出力
  1. コントローラの戻り値のエラーは、インタセプタ（defaultHandlerInterceptor）で、logging.LogErrorによりエラーの型に応じたレベルで出力する（「[LogError](#logerror)」を参照）。
- エラー応答の作成
  1. インタセプタはエラーをコンテキストに格納する。
  2. ApiResponseFormatter.ReturnResponseBodyは、格納されたエラーの型に応じて、ErrorResponsesの対応するメソッドを呼び出し、応答を返す。複数のエラーが格納されている場合は、1つのエラーに結合して判定する。
  3. 不正なURL（NoRouteError）と未対応のHTTPメソッド（NoMethodError）はWarnErrorResponseで応答する。
- panicの回復
  1. APILambdaHandlerは、panicを回復し、想定外のエラーとしてERRORレベルのログを出力する。応答はUnexpectedErrorResponseで返す。
  2. ExecuteTransaction内でpanicが発生した場合は、ExecuteTransactionがロールバックしたうえで、panicを上位に伝播する（【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】を参照）。
- DBトランザクションのロールバック
  1. ExecuteTransactionが、ビジネスロジックのエラーでDBトランザクションをロールバックし、S3の補償トランザクションを実行する（【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】を参照）。

#### 非APIのLambdaハンドラの流れ

- SimpleLambdaHandler
  1. 重複実行チェックのエラー（idempotency.DuplicationCheckError）は、エラーとせず、`{"duplication_check": true}`を返して正常終了する。
  2. 上記以外のエラーはそのまま返す。ログはインタセプタでまとめて出力する。
  3. panicは回復し、エラーとして返す。想定外のエラーとしてERRORレベルのログを出力する。
- 非同期（SQS）のLambdaハンドラ
  1. メッセージを1件ずつ処理する。エラーになったメッセージのIDを、BatchItemFailuresに登録する。コントローラ（Controller）が返すerrorは、エラーの型で振り分けず、そのまま判定する。コントローラがnilを返した場合はBatchItemFailuresに登録されず、メッセージは削除される。errorを返した場合はBatchItemFailuresに登録され、再受信される。
  2. panicは回復し、ItemIdentifierを空文字としてBatchItemFailuresに登録する。これにより、すべてのメッセージを失敗として扱う。

#### 二重ラップの検査

causeに、既存のValidationError、BusinessError、SystemError、OtherErrorを渡すと、二重ラップとして検知する。開発環境（本番、ステージング、ステージング2A以外）ではpanicし、本番、ステージング、ステージング2Aではログを出力する。

## 機能詳細

### API仕様

集約例外ハンドリングのAPI仕様を以下に示す。

#### NewValidationError

入力エラー（ValidationError）を作成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| エラーコード | string | 要 | メッセージIDとなるエラーコード。 |
| 置換文字列 | ...any | 不要 | エラーメッセージの置換文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 入力エラー | *ValidationError | 作成した入力エラー。 |

##### 処理ロジック

1. スタック情報を持つ原因エラーを作成する。
2. エラーコードと置換文字列を保持したValidationErrorを作成して返す。

##### 例外

なし。

#### NewValidationErrorWithCause

原因となるエラーを指定して、入力エラー（ValidationError）を作成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| 原因となるエラー | error | 要 | 入力チェックのエラー等。既存のValidationError、BusinessError、SystemError、OtherErrorは指定しない（「[二重ラップの検査](#二重ラップの検査)」を参照）。 |
| エラーコード | string | 要 | メッセージIDとなるエラーコード。 |
| 置換文字列 | ...any | 不要 | エラーメッセージの置換文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 入力エラー | *ValidationError | 作成した入力エラー。 |

##### 処理ロジック

1. 原因となるエラーにスタック情報を付けてラップする。原因となるエラーがnilの場合はスタック情報を持つ原因エラーを作成する。
2. 二重ラップを検査する（「[二重ラップの検査](#二重ラップの検査)」を参照）。
3. 原因となるエラー、エラーコード、置換文字列を保持したValidationErrorを作成して返す。

##### 例外

| No | 発生条件 | 扱い |
| --- | --- | --- |
| 1 | 原因となるエラーが、既存のValidationError、BusinessError、SystemError、OtherErrorである（二重ラップ） | 開発環境ではpanicする。本番、ステージング、ステージング2Aではログを出力し、処理を続ける。 |

#### ValidationError.ErrorDetails

項目ごとの入力エラーの詳細を返す。

##### 事前条件

なし。

##### 入力情報

なし。

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 入力エラーの詳細 | map[string]string | 項目ごとの入力エラーの内容。 |

##### 処理ロジック

1. 原因となるエラーから、validator/v10の入力チェックのエラーを取り出す。
2. 取り出せた場合は項目ごとのエラーの内容（日本語のメッセージ）に変換して返す。取り出せない場合は空のmapを返す。

##### 例外

なし。

#### NewBusinessError

業務エラー（BusinessError）を作成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| エラーコード | string | 要 | メッセージIDとなるエラーコード。 |
| 置換文字列 | ...any | 不要 | エラーメッセージの置換文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 業務エラー | *BusinessError | 作成した業務エラー。 |

##### 処理ロジック

1. スタック情報を持つ原因エラーを作成する。
2. エラーコードと置換文字列を保持したBusinessErrorを作成して返す。

##### 例外

なし。

#### NewBusinessErrorWithCause

原因となるエラーを指定して、業務エラー（BusinessError）を作成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| 原因となるエラー | error | 要 | 業務エラーの原因となったエラー。既存のValidationError、BusinessError、SystemError、OtherErrorは指定しない（「[二重ラップの検査](#二重ラップの検査)」を参照）。 |
| エラーコード | string | 要 | メッセージIDとなるエラーコード。 |
| 置換文字列 | ...any | 不要 | エラーメッセージの置換文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 業務エラー | *BusinessError | 作成した業務エラー。 |

##### 処理ロジック

1. 原因となるエラーにスタック情報を付けてラップする。原因となるエラーがnilの場合はスタック情報を持つ原因エラーを作成する。
2. 二重ラップを検査する（「[二重ラップの検査](#二重ラップの検査)」を参照）。
3. 原因となるエラー、エラーコード、置換文字列を保持したBusinessErrorを作成して返す。

##### 例外

| No | 発生条件 | 扱い |
| --- | --- | --- |
| 1 | 原因となるエラーが、既存のValidationError、BusinessError、SystemError、OtherErrorである（二重ラップ） | 開発環境ではpanicする。本番、ステージング、ステージング2Aではログを出力し、処理を続ける。 |

#### NewBusinessErrorWithAdditionalInfo

追加情報を指定して、業務エラー（BusinessError）を作成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| 追加情報 | map[string]any | 要 | 業務エラーに付加する情報。 |
| エラーコード | string | 要 | メッセージIDとなるエラーコード。 |
| 置換文字列 | ...any | 不要 | エラーメッセージの置換文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 業務エラー | *BusinessError | 作成した業務エラー。 |

##### 処理ロジック

1. スタック情報を持つ原因エラーを作成する。
2. 追加情報、エラーコード、置換文字列を保持したBusinessErrorを作成して返す。

##### 例外

なし。

#### NewBusinessErrorWithCauseAndAdditionalInfo

追加情報と原因となるエラーを指定して、業務エラー（BusinessError）を作成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| 追加情報 | map[string]any | 要 | 業務エラーに付加する情報。 |
| 原因となるエラー | error | 要 | 業務エラーの原因となったエラー。既存のValidationError、BusinessError、SystemError、OtherErrorは指定しない（「[二重ラップの検査](#二重ラップの検査)」を参照）。 |
| エラーコード | string | 要 | メッセージIDとなるエラーコード。 |
| 置換文字列 | ...any | 不要 | エラーメッセージの置換文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 業務エラー | *BusinessError | 作成した業務エラー。 |

##### 処理ロジック

1. 二重ラップを検査する（「[二重ラップの検査](#二重ラップの検査)」を参照）。
2. 原因となるエラーにスタック情報を付けてラップする。
3. 追加情報、原因となるエラー、エラーコード、置換文字列を保持したBusinessErrorを作成して返す。

##### 例外

| No | 発生条件 | 扱い |
| --- | --- | --- |
| 1 | 原因となるエラーが、既存のValidationError、BusinessError、SystemError、OtherErrorである（二重ラップ） | 開発環境ではpanicする。本番、ステージング、ステージング2Aではログを出力し、処理を続ける。 |

#### NewBusinessErrors

複数の業務エラーをまとめた業務エラー（複数）（BusinessErrors）を作成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| 業務エラー | ...*BusinessError | 要 | まとめる業務エラー。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 業務エラー（複数） | *BusinessErrors | 作成した業務エラー（複数）。 |

##### 処理ロジック

1. 引数の業務エラーを保持したBusinessErrorsを作成して返す。

##### 例外

なし。

#### BusinessErrors.WithInfo

業務エラー（複数）に追加情報を設定する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| 追加情報 | any | 要 | 業務エラー（複数）に付加する情報（mapなど）。 |

##### 出力情報

なし。

##### 処理ロジック

1. 追加情報を設定する。設定済みの追加情報は上書きする。

##### 例外

なし。

#### BusinessErrors.Info

業務エラー（複数）の追加情報を取得する。

##### 事前条件

なし。

##### 入力情報

なし。

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 追加情報 | any | WithInfoで設定した追加情報。設定していない場合は、nil。 |

##### 処理ロジック

1. 設定された追加情報を返す。

##### 例外

なし。

#### NewOtherError

その他エラー（OtherError）を作成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| 原因となるエラー | error | 要 | その他エラーの原因となったエラー。既存のValidationError、BusinessError、SystemError、OtherErrorは指定しない（「[二重ラップの検査](#二重ラップの検査)」を参照）。 |
| エラーコード | string | 要 | メッセージIDとなるエラーコード。 |
| 置換文字列 | ...any | 不要 | エラーメッセージの置換文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| その他エラー | *OtherError | 作成したその他エラー。 |

##### 処理ロジック

1. 原因となるエラーにスタック情報を付けてラップする。原因となるエラーがnilの場合はスタック情報を持つ原因エラーを作成する。
2. 二重ラップを検査する（「[二重ラップの検査](#二重ラップの検査)」を参照）。
3. 原因となるエラー、エラーコード、置換文字列を保持したOtherErrorを作成して返す。

##### 例外

| No | 発生条件 | 扱い |
| --- | --- | --- |
| 1 | 原因となるエラーが、既存のValidationError、BusinessError、SystemError、OtherErrorである（二重ラップ） | 開発環境ではpanicする。本番、ステージング、ステージング2Aではログを出力し、処理を続ける。 |

#### NewSystemError

システムエラー（SystemError）を作成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| 原因となるエラー | error | 要 | システムエラーの原因となったエラー。既存のValidationError、BusinessError、SystemError、OtherErrorは指定しない（「[二重ラップの検査](#二重ラップの検査)」を参照）。 |
| エラーコード | string | 要 | メッセージIDとなるエラーコード。 |
| 置換文字列 | ...any | 不要 | エラーメッセージの置換文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| システムエラー | *SystemError | 作成したシステムエラー。 |

##### 処理ロジック

1. 原因となるエラーにスタック情報を付けてラップする。原因となるエラーがnilの場合はスタック情報を持つ原因エラーを作成する。
2. 二重ラップを検査する（「[二重ラップの検査](#二重ラップの検査)」を参照）。
3. 原因となるエラー、エラーコード、置換文字列を保持したSystemErrorを作成して返す。

##### 例外

| No | 発生条件 | 扱い |
| --- | --- | --- |
| 1 | 原因となるエラーが、既存のValidationError、BusinessError、SystemError、OtherErrorである（二重ラップ） | 開発環境ではpanicする。本番、ステージング、ステージング2Aではログを出力し、処理を続ける。 |

#### ErrorToString

エラー情報を受け取り、文字列に変換する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| エラー情報 | any | 要 | 文字列に変換するエラー情報。構造体を渡した場合は、フィールド名も出力される。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 文字列に変換したエラー情報 | string | エラー情報（%+v）に、呼び出し元の関数名、ファイル、行を付加した文字列。 |

##### 処理ロジック

1. エラー情報を%+vで文字列に変換する。
2. 呼び出し元の関数名、ファイル、行を付加して返す。

##### 例外

なし。

#### ErrorResponses

エラー応答を作成するインタフェース（apiパッケージ）。業務側で実装し、ApiResponseFormatter.ReturnResponseBodyに渡す。メソッドを以下に示す。

| メソッド | 引数 | 戻り値 | 呼び出される条件 |
| --- | --- | --- | --- |
| ValidationErrorResponse | *errors.ValidationError | (int, any) | 入力エラー（ValidationError）の場合。 |
| BusinessErrorResponse | *errors.BusinessErrors | (int, any) | 業務エラー（BusinessError、BusinessErrors）の場合。 |
| WarnErrorResponse | error | (int, any) | 不正なURL（NoRouteError）、未対応のHTTPメソッド（NoMethodError）の場合。 |
| SystemErrorResponse | *errors.SystemError | (int, any) | システムエラー（SystemError）の場合。 |
| UnexpectedErrorResponse | error | (int, any) | 上記以外のエラー（OtherError、コードを持たないerror）の場合。 |

戻り値は応答のHTTPステータスコードと応答ボディである。

##### 事前条件

なし。

##### 入力情報

なし。

##### 出力情報

なし。

##### 処理ロジック

なし。業務側で実装する。

##### 例外

なし。

#### NewApiResponseFormatter

エラー応答を振り分けるApiResponseFormatter（apiパッケージ）を作成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ロガー | logging.Logger | 要 | ログの出力に使用する。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラー応答の振り分け | ApiResponseFormatter | 応答を返すインタフェース。 |

##### 処理ロジック

1. ロガーを保持したApiResponseFormatterを作成して返す。

##### 例外

なし。

#### ApiResponseFormatter.ReturnResponseBody

コンテキストに格納されたエラーの型に応じて、ErrorResponsesの対応するメソッドを呼び出し、応答を返す。

##### 事前条件

- インタセプタが、コントローラの戻り値（処理結果またはエラー）をコンテキストに格納していること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| コンテキスト | *gin.Context | 要 | エラーと処理結果を格納したコンテキスト。 |
| エラー応答の定義 | ErrorResponses | 要 | 業務側で実装したエラー応答。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 応答 | - | コンテキストに、HTTPステータスコードと応答ボディ（JSON）を書き込む。 |

##### 処理ロジック

1. コンテキストにエラーが格納されている場合は、エラーの型に応じて応答する。複数のエラーが格納されている場合は、1つのエラーに結合して判定する。
   1. ValidationErrorの場合はValidationErrorResponseで応答する。
   2. BusinessErrorsの場合（単独のBusinessErrorを含む）はBusinessErrorResponseで応答する。
   3. SystemErrorの場合はSystemErrorResponseで応答する。
   4. NoRouteError、NoMethodErrorの場合はWarnErrorResponseで応答する。
   5. 上記以外の場合（OtherErrorを含む）はUnexpectedErrorResponseで応答する。
2. エラーが格納されていない場合は処理結果をHTTPステータスコード200で応答する。処理結果も格納されていない場合は、ERRORレベルのログを出力し、UnexpectedErrorResponseで応答する。

##### 例外

なし。

#### LogError

エラーの型に応じたレベルで、エラー情報をログに出力する（loggingパッケージ）。ロギングの機能は【[FW_G_BACKEND_09 ロギング](./FW_G_BACKEND_09_ロギング_ソフトウェアフレームワーク機能設計書.md)】を参照すること。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ロガー | Logger | 要 | ログの出力に使用する。 |
| エラー情報 | error | 要 | ログに出力するエラー。 |

##### 出力情報

なし。

##### 処理ロジック

1. エラーの型に応じたレベルで、ログを出力する（「[エラーの型と処理](#エラーの型と処理)」を参照）。
   1. ValidationError、BusinessErrors（単独のBusinessErrorを含む）、OtherErrorの場合はWARNレベルで出力する。
   2. SystemErrorの場合はERRORレベルで出力する。
   3. 上記以外の場合は想定外のエラーとしてERRORレベル（ErrorWithUnexpectedError）で出力する。

##### 例外

なし。

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。

なし。

## 利用例

本機能の利用例を以下に示す。

### 入力エラー（コントローラ）

```golang
// (1) インポート
import (
    customerrors "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
)

type SampleController interface {
    Execute(ctx *gin.Context) (any, error)
}

// 構造体の定義
type sampleControllerImpl struct {
    log                logging.Logger
    transactionManager transaction.TransactionManager
    service            service.SampleService
}

// リクエストデータの構造体
type Request struct {
    // SampleTitle は、Sampleのタイトルです。
    SampleTitle             string `json:"sample_title" binding:"required"`
    ArbitraryFileIdentifier string `json:"ArbitraryFileIdentifier"`
}

// (2) ビジネスロジック呼び出し
func (c *sampleControllerImpl) Execute(ctx *gin.Context) (any, error) {
    // POSTデータをバインド
    var request Request
    // (3) 入力チェックエラーのハンドリング
    if err := ctx.ShouldBindJSON(&request); err != nil {
        return nil, customerrors.NewValidationErrorWithCause(err, message.W_EX_5001)
    }

    // omitted

}
```

- （1） 必要なパッケージをインポートする。
- （2） ビジネスロジックを呼び出す。
- （3） 入力チェックを行い、エラーの場合は入力エラーを返す。

### 単独の業務エラー（コントローラ）

```golang
// (1) インポート
import (
    customerrors "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
)

type SampleController interface {
    Execute(ctx *gin.Context) (any, error)
}

// 構造体の定義
type sampleControllerImpl struct {
    log                logging.Logger
    transactionManager transaction.TransactionManager
    service            service.SampleService
}

// (2) ビジネスロジック呼び出し
func (c *sampleControllerImpl) Execute(ctx *gin.Context) (any, error) {
    // 実行
    ret, err := c.service.Execute()

    // (3) サービスのエラーをそのまま返す
    if err != nil {
        return nil, err
    }

    return ret, nil
}
```

- （1） 必要なパッケージをインポートする。
- （2） ビジネスロジックを呼び出す。
- （3） ビジネスロジックが返したエラーをそのまま返す。

### 単独の業務エラー（ビジネスロジック）

```golang
// (1) インポート
import (
    customerrors "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// ビジネスロジック構造体の定義
type sampleServiceImpl struct{}

// (2) ビジネスロジック
func (s *sampleServiceImpl) Execute() (*entity.Sample, error) {
    result, err := sampleMethod()
    if err != nil {
        // (3) 業務エラー情報の作成
        info := map[string]any{"XXX_RET_A": "処理Aの結果"}
        return nil, customerrors.NewBusinessErrorWithCauseAndAdditionalInfo(info, err, message.W_EX_8001, "hoge")
    }
    return result, nil
}
```

- （1） 必要なパッケージをインポートする。
- （2） ビジネスロジックを実行する。
- （3） 業務エラーを作成して返す。

### 複数の業務エラー（コントローラ）

```golang
// (1) インポート
import (
    "errors"

    customerrors "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
)

type SampleController interface {
    Execute(ctx *gin.Context) (any, error)
}

// 構造体の定義
type sampleControllerImpl struct {
    log                logging.Logger
    transactionManager transaction.TransactionManager
    service            service.SampleService
}

// (2) ビジネスロジック呼び出し
func (c *sampleControllerImpl) Execute(ctx *gin.Context) (any, error) {
    var request Request

    // 実行
    ret, err := c.service.Execute()

    // 業務エラーの場合
    var businesserrors *customerrors.BusinessErrors
    if errors.As(err, &businesserrors) {
        // (3) リクエストを設定
        businesserrors.WithInfo(map[string]any{"ArbitraryFileIdentifier": request.ArbitraryFileIdentifier})
        return nil, businesserrors
    }

    return ret, nil
}
```

- （1） 必要なパッケージをインポートする。
- （2） ビジネスロジックを呼び出す。
- （3） 業務エラー（複数）に追加情報を設定して返す。

### 複数の業務エラー（ビジネスロジック）

```golang
// (1) インポート
import (
    customerrors "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// ビジネスロジック構造体の定義
type sampleServiceImpl struct{}

// (2) ビジネスロジック
func (s *sampleServiceImpl) Execute() (*entity.Sample, error) {
    var errs []*customerrors.BusinessError

    result, err := doSomething1()
    if err != nil {
        info := make(map[string]any)
        info["XXX_RET_A"] = "処理Aの結果"
        err := customerrors.NewBusinessErrorWithAdditionalInfo(info, message.W_EX_8001, "hoge")
        errs = append(errs, err)
    }

    _, err = doSomething2()
    if err != nil {
        info := make(map[string]any)
        info["XXX_RET_B"] = "処理Bの結果"
        cause := fmt.Errorf("原因のエラー：複数２")
        err := customerrors.NewBusinessErrorWithCauseAndAdditionalInfo(info, cause, message.W_EX_8001, "hoge")
        errs = append(errs, err)
    }

    if len(errs) > 0 {
        // (3) 複数業務エラー情報の作成
        return nil, customerrors.NewBusinessErrors(errs...)
    }

    return result, nil
}
```

- （1） 必要なパッケージをインポートする。
- （2） ビジネスロジックを実行する。
- （3） 業務エラー（複数）を作成して返す。

### システムエラー

システムエラーは、業務上発生しえない不整合状態をビジネスロジックで検知した場合に限り発生させる（例は「[バッチ処理でのシステムエラー](#バッチ処理でのシステムエラー)」を参照）。

### その他エラー（コントローラ）

```golang
// (1) インポート
import (
    customerrors "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
)

type SampleController interface {
    Execute(ctx *gin.Context) (any, error)
}

// 構造体の定義
type sampleControllerImpl struct {
    log                logging.Logger
    transactionManager transaction.TransactionManager
    service            service.SampleService
}

// (2) ビジネスロジック呼び出し
func (c *sampleControllerImpl) Execute(ctx *gin.Context) (any, error) {
    // 実行
    ret, err := c.service.Execute()

    // omitted
}
```

- （1） 必要なパッケージをインポートする。
- （2） ビジネスロジックを呼び出す。

### その他エラー（ビジネスロジック）

```golang
// (1) インポート
import (
    customerrors "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// ビジネスロジック構造体の定義
type sampleServiceImpl struct{}

// (2) ビジネスロジック
func (s *sampleServiceImpl) Execute() (*entity.Sample, error) {
    result, err := sampleMethod()
    if err != nil {
        // (3) その他エラー情報の作成
        return nil, customerrors.NewOtherError(err, message.W_EX_8001, "hoge")
    }
    return result, nil
}
```

- （1） 必要なパッケージをインポートする。
- （2） ビジネスロジックを実行する。
- （3） その他エラーを作成して返す。

### バッチ処理でのシステムエラー

```golang
// (1) インポート
import (
    customerrors "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"
)

// (2) ビジネスロジック
func (s *sampleBatchService) Execute() error {
    if err := sampleMethod(); err != nil {
        // (3) システムエラーとして返す
        return customerrors.NewSystemError(err, message.E_EX_9001)
    }
    return nil
}
```

- （1） 必要なパッケージをインポートする。
- （2） バッチ処理を実行する。
- （3） システムエラー（SystemError）を返す。

### 二重ラップの誤り（NG例）

既存のBusinessErrorを原因として、SystemErrorを作成する例を以下に示す。開発環境ではpanicする。

```golang
// NG: 既存の業務エラーを原因に、システムエラーを作成している
err := customerrors.NewBusinessError(message.W_EX_8001)
return nil, customerrors.NewSystemError(err, message.E_EX_9001)
```

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

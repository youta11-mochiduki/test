# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_06：集約例外ハンドリング）

## 機能概要

### 概要

本機能は、オンラインAPおよびバッチAPで発生したエラー（例外）をハンドリングし、開発者が意識することなく、エラーログ出力およびエラーコードの設定を行う機能を提供する。例外処理とトランザクション制御は分離し、DBのロールバックは「FW_J_BACKEND_08 トランザクション管理」に委ねる。

#### エラーの種類

本システムが扱うオンライン処理方式およびバッチ処理方式のエラーの定義を以下に示す。

| # | エラーの種類 | オンライン | バッチ | 概要 |
| --- | --- | --- | --- | --- |
| 1 | 入力エラー | 〇 | × | 入力チェックのエラー。<br>ユーザの再入力または外部システムからの再処理要求により業務再実行可能。 |
| 2 | 業務エラー | 〇 | × | 業務ロジックチェック（入力チェックではチェックできない、DBの外部のデータと突き合わせる必要があるチェック）のエラー。発生後はユーザの画面操作または外部システムからの再処理要求によりシステムの正常ルートへの復帰が可能。<br>（例）<br> ・商品を注文する際の在庫切れエラー<br> ・データの同時更新に起因して発生する排他制御エラー<br> ・データの同時登録に起因して発生する一意制約違反エラー |
| 3 | 警告エラー | 〇 | × | 個別の業務の設計範囲外のエラーではあるが、ユーザの画面操作または外部システムからの再処理要求によりシステムの正常ルートへの復帰が可能。<br>（例）<br>・アップロードするファイルサイズの上限値の超過<br>・不正なURLの指定<br>・API認可エラー |
| 4 | システムエラー | × | 〇 | 外部システムから連携されるファイル等の入力チェックで発生する、システムの正常稼働時にも業務上起こりえる異常事態が発生した場合のエラー。 |
| 4 | システムエラー | 〇 | 〇 | データ不整合等業務ロジックチェック時にエラーが発生し、システムの正常稼働時にも業務上起こりえる異常事態が発生した場合の復旧できないエラー。<br>（例）システム運用で設定したマスタデータの不備によるデータ不整合 |
| 4 | システムエラー | 〇 | 〇 | ソフトウェアフレームワーク機能やシステム基盤で、業務設計の想定範囲外の異常事態が発生し、以後の処理には復帰できない致命的なエラー。<br>（例）<br>・DB接続エラーや外部システムとの連携エラー<br>・Java仮想マシンのメモリ不足エラー<br>・コンテナAPやマネージドサービスのメモリ不足エラー |

#### 各エラーに対する例外

前述の各エラーとJavaの例外クラスとの対応関係を以下に整理する。

| エラーの種類 | 例外の種類 | 概要 |
| --- | --- | --- |
| 入力エラー | 入力エラー例外 | サーバ入力エラーを検知したことを通知する例外。<br>ソフトウェアフレームワークの標準機能が提供する以下のような例外クラス。<br>・org.springframework.validation.BindException<br>・org.springframework.web.bind.MethodArgumentNotValidException<br>・org.springframework.http.converter.HttpMessageNotReadableException<br>・org.springframework.web.method.annotation.HandlerMethodValidationException<br>・tools.jackson.core.exc.StreamReadException<br>・tools.jackson.databind.DatabindException<br>等 |
| 業務エラー | ビジネス例外 | ビジネスルールの違反を検知したことを通知する例外。<br>本機能で提供する例外クラス。（BusinessException） |
| 業務エラー | 正常稼働時に発生するライブラリ例外 | DBの一意性制約や悲観的ロックによる例外等、フレームワーク及びライブラリ内で発生する例外のうち、システムが正常稼働している時に発生する可能性のある例外。<br>Javaまたはソフトウェアフレームワークの標準機能が提供する以下のような例外クラス。<br>・org.springframework.dao.DuplicateKeyException<br>・org.springframework.dao.CannotAcquireLockException<br>等<br>当該例外は、キャッチしてBusinessExceptionにスローし直す。 |
| 警告エラー | リクエスト不正時に発生するフレームワーク例外 | 不正画面遷移時など、フレームワークがリクエスト内容の不正を検知したことを通知する例外。<br>ソフトウェアフレームワークが提供する以下のような例外クラス。<br>・org.springframework.web.servlet.resource.NoResourceFoundException<br>・org.springframework.web.servlet.NoHandlerFoundException<br>・org.springframework.web.HttpRequestMethodNotSupportedException<br>等 |
| システムエラー | システム例外 | システムが正常稼働している時に、発生してはいけない状態を検知したことを通知する例外。<br>本機能で提供する例外クラス。（SystemException） |
| システムエラー | 予期しないシステム例外 | システムが正常稼働している時には発生しない非検査例外。<br>上記以外のRuntimeException継承クラス。 |
| システムエラー | 致命的なエラー | システム（アプリケーション）全体に影響を及ぼす、致命的な問題が発生していることを通知する例外。（Errorクラスの継承クラス） |

業務エラーに対するビジネス例外、システムエラーに対するシステム例外は、ソフトウェアフレームワーク（Spring）の標準機能で提供されないため、本機能で専用の例外クラスを提供する必要がある。

#### 各エラーのハンドリング方法

オンライン処理時、サーバAPでエラーが発生した場合は、処理方式設計に基づきエラーの種類ごとに以下のシステム共通のエラーハンドリング処理を実施する必要がある。\
本機能ではこの仕組みを提供する。

| # | エラーの種類 | エラーハンドリング方法 |
| --- | --- | --- |
| 1 | 入力エラー<br>（クライアント） | ・処理を中断する。<br>・業務が指定したエラーメッセージを当該入力画面に表示する。 |
| 2 | 入力エラー<br>（サーバ） | ・処理を中断する。<br>・必要に応じて警告レベルで業務ログを出力する。<br>・クライアントへの応答電文にエラー情報を出力する。<br>・Webブラウザ上で動作するアプリケーションの場合、業務が指定したエラーメッセージを当該入力画面に表示する。 |
| 3 | 業務エラー | ・処理を中断する。<br>・DBMSトランザクション利用時はロールバックする。<br>・警告レベルで業務ログを出力する。<br>・クライアントへの応答電文にエラー情報を出力する。<br>・Webブラウザ上で動作するアプリケーションの場合、業務が指定したメッセージIDおよびエラーメッセージを当該入力画面に表示する。 |
| 4 | 警告エラー | ・処理を中断する。<br>・DBMSトランザクション利用時はロールバックする。<br>・警告レベルで業務ログを出力する。<br>・クライアントへの応答電文にエラー情報を出力する。<br>・Webブラウザ上で動作するアプリケーションの場合、共通のエラー画面に遷移し、その旨のメッセージIDおよびエラーメッセージを表示する。 |
| 5 | システムエラー | ・処理を中断する。<br>・DBMSトランザクション利用時はロールバックする。<br>・エラーレベルで監視ログを出力する。（システム基盤の機能で運用管理者へ障害発生について通知される。）<br>・クライアントへの応答電文にエラー情報を出力する。<br>・WebブラウザAPの場合、共通のエラー画面に遷移し、システム管理者へ連絡する旨のメッセージIDおよびエラーメッセージを画面に表示する。 |

DBMSトランザクションのロールバックについては、「FW_J_BACKEND_08 トランザクション管理」で実施する。\
本機能では、「エラーの種類に応じたログレベルでのログの出力」、「エラーの種類に応じたエラー時の応答電文の出力」に関してシステム共通のエラーハンドリング処理を提供する。

認証・認可エラー（例：API認可エラー）は、「認証・認可ライブラリのエラー処理機能」に委ねる。

再試行が必要な例外は、正常終了として扱わず、エラーとして通知する。再試行の方式は「FW_J_BACKEND_07 リトライ制御」に従う。

エラー応答（クライアントへの応答電文）には、システム内部情報（スタックトレース、内部の例外クラス名等）や個人情報を含めない。

### API一覧

#### 例外クラス

本機能の提供にあたり、業務エラーに対するビジネス例外、システムエラーに対するシステム例外は、ソフトウェアフレームワーク（Spring）の標準機能で提供されないため、システム共通の例外クラスを提供する。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 入力例外クラス | [ValidationException](#validationexceptionクラス) | 処理内で発生した入力チェックエラーをラッピングする例外クラス。 |
| ビジネス例外クラス | [BusinessException](#BusinessExceptionクラス) | 処理内で発生した業務エラーをラッピングする例外クラス。 |
| システム例外クラス | [SystemExceptionクラス](#systemexceptionクラス) | システムエラーをラッピングする例外クラス。 |

#### 例外ハンドリングクラス

また、本機能では、「エラーの種類に応じたログレベルでのログの出力」、「エラーの種類に応じたエラー時の応答電文の出力」に関してシステム共通のエラーハンドリング処理の実装を支援する以下のAPIも提供する。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 集約例外ハンドリング基底クラス（オンライン） | AbstractRestControllerAdvice | RestAPIの集約例外ハンドリングの基底クラス。<br>業務開発者が継承して作成する。 |
| エラーレスポンス作成用インタフェース | ErrorResponseCreator | オンライン処理の業務開発者がインタフェース要件に合わせてエラーレスポンスを作成するために実装するインタフェース。 |
| エラーレスポンス作成用デフォルトクラス | DefaultErrorResponseCreator | ErrorResponseCreatorインタフェースのデフォルト実装クラス。 |
| エラーレスポンス作成用属性クラス | DefaultErrorAttributes | サーブレットコンテナレベルで発生したエラー（Spring MVCの処理前に発生するエラー）のエラーレスポンスを作成するクラス。<br>業務開発者がインタフェース要件に合わせて継承して実装する。 |
| 集約例外ハンドリングクラス（バッチ） | DefaultJobExecutionListener | バッチ処理の集約例外ハンドリングを行い、エラーログ出力を行う。業務開発者はクラスをBean定義して使用する。 |

バッチ処理固有のエラーハンドリングについては、「FW_J_BACKEND_03 バッチAP実行制御（EventBridge Scheduler）」も参照すること。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot:spring-boot-starter-webmvc | Spring BootアプリケーションでWebアプリケーション、RESTful Webサービスを迅速に構築するためのスターターパッケージ |
| org.springframework.boot/spring-boot-starter-batch-jdbc | Spring Bootアプリケーションでバッチ処理を迅速に構築するためのスターターパッケージ |

### コンポーネント構成

本機能を構成するコンポーネントとその関連を以下に示す。

オンライン

```mermaid
flowchart LR
    classDef lib fill:#D9D9D9,stroke:#000,color:#000
    classDef impl fill:#FFC000,stroke:#000,color:#000
    classDef biz fill:#A9D18E,stroke:#000,color:#000

    subgraph main[" "]
        direction TB
        subgraph gyomu["業務プロジェクト"]
            RC["RestController"]:::biz
            RCA["RestControllerAdvice"]:::biz
            EERC["ExtendedErrorResponseCreator"]:::biz

            RCA -->|use| EERC
        end

        subgraph fw_exception["fw.common.exception"]
            BE["BusinessException"]:::impl
            SE["SystemException"]:::impl
        end

        subgraph fw_advice["fw.web.advice"]
            ARCA["«abstract»<br>AbstractRestControllerAdvice"]:::impl
            ERC["«interface»<br>ErrorResponseCreator"]:::impl
            DERC["DefaultErrorResponseCreator"]:::impl
        end

        subgraph springframework["springframework"]
            REH["ResponseEntityExceptionHandler"]:::lib
        end

        ARCA -->|extends| REH
        ARCA -->|use| ERC
        DERC -->|implements| ERC

        RC -->|throws| fw_exception
        EERC -->|implements| ERC
        RCA -->|extends| ARCA
    end

    subgraph legend["凡例"]
        direction TB
        L1["ソフトウェアフレームワーク（ライブラリ利用）"]:::lib
        L2["ソフトウェアフレームワーク（実装）"]:::impl
        L3["業務プロジェクト（実装）"]:::biz
        L1 ~~~ L2 ~~~ L3
    end

    main ~~~ legend

    classDef invisible fill:transparent,stroke:transparent,color:transparent;
    class main invisible
```

バッチ

```mermaid
flowchart LR
    classDef lib fill:#D9D9D9,stroke:#000,color:#000
    classDef impl fill:#FFC000,stroke:#000,color:#000
    classDef biz fill:#A9D18E,stroke:#000,color:#000

    subgraph main[" "]
        subgraph gyomu["業務プロジェクト"]
            JC["JobConfig"]:::biz
            JobN["Job"]:::biz
            StepN["Step"]:::biz
            Tasklet["Tasklet"]:::biz
            JPV["JobParametersValidator"]:::biz
        end

        subgraph fw_batch_listener["fw.batch.listener"]
            DJEL["DefaultJobExecutionListener"]:::impl
        end

        subgraph fw_batch_exception["fw.batch.exception"]
            EH["«interface»<br>ExceptionHandler"]:::impl
            DEH["DefaultExceptionHandler"]:::impl
            DEH -->|implements| EH
        end

        subgraph springframework["springframework"]
            TJO["TaskExecutorJobOperator"]:::lib
            JEL["«interface»<br>JobExecutionListener"]:::lib
            TJO -->|use| JEL
        end

        subgraph exceptions["exceptions"]
            VE["springframework.batch.item.validator<br>ValidationException"]:::lib
            JPIE["springframework.batch.core<br>JobParametersInvalidException"]:::lib
            SysE["fw_common_exception<br>SystemException"]:::impl
        end

        DJEL -->|implements| JEL
        DJEL -->|use| DEH
        TJO -->|use| JobN
        JobN -->|use| JPV
        JobN -->|use| StepN
        StepN -->|use| Tasklet
        Tasklet -->|throws| exceptions

    end
    subgraph legend["凡例"]
        direction TB
        L1["ソフトウェアフレームワーク（ライブラリ利用）"]:::lib
        L2["ソフトウェアフレームワーク（実装）"]:::impl
        L3["業務プロジェクト（実装）"]:::biz
        L1 ~~~ L2 ~~~ L3
    end

    main ~~~ legend

    classDef invisible fill:transparent,stroke:transparent,color:transparent;
    class main invisible
```

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| 業務APに依存 | JobConfig | ジョブ定義を行うクラス |
| 業務APに依存 | Job, Step, Tasklet | ジョブの処理を実行する |
| org.springframework.batch.core.launch.support | TaskExecutorJobOperator | ジョブの呼び出しを行うクラス |
| org.springframework.batch.core.listener | JobExecutionListener | ジョブ実行前後の処理を記載できるインタフェース |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.listener | DefaultJobExecutionListener | JobExecutionListenerを実装したエラーハンドリングクラス |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.exception | ExceptionHandler | 例外をハンドリングするインタフェース |
| jp.or.kyoukaikenpo.kenpoapp.fw.batch.exception | DefaultExceptionHandler | ExceptionHandlerの実装クラス。<br>例外に応じた監視ログを出力する。 |
| java.lang | Exception | 検査例外クラス。<br>業務APは非検査例外であるSystemExceptionにハンドリングしてthrowする。 |
| org.springframework.batch.item.validator | ValidationException | 入力チェックエラークラス |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.exception | SystemException | システムエラークラス |

### 実現方式

#### オンライン

##### 集約例外ハンドリングの流れ

クライアントからのリクエストを受信すると、リクエストに不備があれば、以下の流れで例外がスローされる。

- 例外のスロー

  - 不正なリクエストURLの指定による例外のスロー

    1. 存在しないURLが指定された場合に、NoResourceFoundExceptionがスローされる。

    2. 指定されたURLに対する処理可能なハンドラ実装が見つからない場合は、NoHandlerFoundExceptionがスローされる。（ただし、既存のフレームワークが標準でさまざまなハンドラを設定済みなので通常発生することはない。）

    3. URLに対してサポートしないHTTPメソッドが指定された場合に、HttpRequestMethodNotSupportedExceptionがスローされる。

  - 入力エラーによる例外のスロー

    1. URL内のパスパラメータやクエリパラメータの入力チェックでエラーになった場合

        - HandlerMethodValidationExceptionがスローされる。

    2. 入力電文の読み取りに失敗した場合

        - HttpMessageNotReadableExceptionがスローされる。

        - 実際にはエラー原因に応じて、原因例外（cause）にいずれかが含まれる。

          - 入力電文の解析に失敗した場合はStreamReadExceptionが含まれる。

          - 入力電文のデータ項目の形式が、Resourceクラスのデータ項目にマッピングできなかった場合は、DatabindExceptionの継承クラスが含まれる。具象例外クラスとしては以下が挙げられる。

            - InvalidFormatException

              - 電文（JSON）上の文字列が、日付型や数値型等で定義したResourceクラスのフィールドへの型変換に失敗した場合

            - UnrecognizedPropertyException

              - Resourceクラスのフィールドに存在しないフィールドがJSONに指定されていた場合

              - なお、Spring Bootの「spring.jackson.deserialization.fail-on-unknown-properties」プロパティがtrueの場合（デフォルトfalse）のみスローされる。

    3. 入力電文の入力チェックでエラーになった場合

        - MethodArgumentNotValidException（BindException継承クラス）がスローされる。

        - 当該例外のBindingResultに実際の入力エラー情報が含まれる。

  - 業務エラーによる例外のスロー

      業務APでは、ビジネスロジック内でビジネスルール違反を検知した場合は、明示的に業務例外クラスのBusinessExceptionをスローする。

  - システムエラーによる例外のスロー

    1. 業務APの実装上発生してはいけない状態をビジネスロジック内で検知した場合や、明示的にシステム例外クラスのSystemExceptionをスローする。

    2. ソフトウェアフレームワーク機能、システム基盤で何らかの問題が発生すると、SystemExceptionまたはその他の予期せぬ例外（Exception）がスローされる。

- DBMSトランザクションのロールバック

  1. 例外発生時、DBトランザクション処理中の場合、ロールバック条件（チェック例外を含む）は「FW_J_BACKEND_08 トランザクション管理」に従い、DBへの変更操作をロールバックする。

- ログの出力

  1. 「FW_J_BACKEND_01 オンラインAP実行制御（ALB／ECS）」機能にて Spring Framework の AOP機能を利用し実装したOnlineLogAspectクラスを実装する。業務のビジネスロジック（Service）クラスのメソッドの開始終了時にOnlineLogAspectが動作するように設定する。

  2. OnlineLogAspectは、例外を補足すると、エラーの種類に応じたログレベルでログを出力する。

      - 業務エラーに対応する例外を捕捉した場合は警告レベルのログを出力する。

      - システムエラーに対応する補足した場合はエラーレベルのログを出力する。

- エラー応答電文の作成

  1. Spring MVCにおいてControllerクラス横断の共通処理を実装するRestControllerAdviceの仕組みを用いて、例外の情報を元に、応答電文にエラー情報を出力し、JSON形式にてクライアントに返却する。

  2. 本機能では、@ExceptionHandlerアノテーションにより、エラーの種類に応じて、システム共通の例外ハンドリング処理を実現するAbstractRestControllerAdviceを実装する。各業務APでは、本クラスを継承し、RestControllerAdviceを実装する@RestControllerAdviceを付与する。

  3. エラーレスポンスの形式は業務のインタフェース要件によって決まるため、各業務APでErrorResponseCreatorインタフェースを用いて業務共通のエラーレスポンスの作成処理を実装する。

  4. ErrorResponseCreatorの実装クラスをRestControllerAdviceにDIすることで、クライアントに、適切なエラーレスポンスを返却する。

- サーバエラー時の画面遷移、エラーメッセージの表示

  1. サーバからエラーレスポンスを受け取ると、クライアントAPでは「FW_S_WEBFRONT_11 集約例外ハンドリング（フロントエンド）機能」を利用して、エラー時の画面遷移、画面へのエラーメッセージの表示等を実施する。

##### 例外クラス

###### BusinessException

ビジネス例外jp.or.kyoukaikenpo.kenpoapp.fw.common.exception.BusinessExceptionを、非検査例外で（RuntimeException継承クラス）で実装する。

メッセージを統制して管理するため、「FW_J_BACKEND_10 メッセージ管理」と連携し、メッセージID（エラーコード）から対応するメッセージを取得するよう実装するため、コンストラクタから、メッセージIDや置換文字列を渡せるようにする。

###### SystemException

システム例外jp.or.kyoukaikenpo.kenpoapp.fw.common.exception.SystemExceptionを非検査例外（RuntimeException継承クラス）で実装する。

メッセージを統制して管理するため、「FW_J_BACKEND_10 メッセージ管理」と連携し、メッセージID（エラーコード）から対応するメッセージを取得するよう実装するため、コンストラクタから、メッセージIDや置換文字列を渡せるようにする。

##### 例外ハンドリングクラス

###### AbstractRestControllerAdvice

業務APが作成するRestControllerAdviceの基底クラスとして、SpringフレームワークのResponseEntityExceptionHandlerクラスを拡張し実装する。

本機能で定義する例外については、@ExceptionHandlerを付与した例外ハンドリングメソッドを実装する。

- @ExceptionHandler(BusinessException.class)（ビジネス例外）

- @ExceptionHandler(SystemException.class)（システム例外）

- @ExceptionHandler(Exception.class)（予期せぬシステム例外）

また、ResponseEntityExceptionHandlerクラスで、@ExceptionHandlerを付与し、すでに実装している例外ハンドリングメソッドの場合は、必要に応じてoverrideし実装する。

ErrorResponseCreatorインタフェース実装クラスをもとに応答電文作成後、handleExceptionInternalメソッドを使って、ResponseEntity\<Object\>を作成して例外ハンドリングメソッドの戻り値（レスポンス）として返却する。

AbstractRestControllerAdviceがエラーレスポンス作成する際、例外に対応する応答電文の標準のステータスコードを以下に示す。

もし、個別にステータスコードを変更する場合は、該当の例外ハンドリングメソッドをoverrideするものとする。

| エラーの種類 | エラー詳細 | 例外 | HttpStatus |
| --- | --- | --- | --- |
| 入力エラー | URL内のパスパラメータやクエリパラメータに対する入力チェックでエラー | HandlerMethodValidationException | 400 |
| 入力エラー | 入力電文の読み取りエラー | HttpMessageNotReadableException | 400 |
| 入力エラー | 入力電文に対する入力チェックエラー | MethodArgumentNotValidException | 400 |
| 入力エラー | 入力電文に対する入力チェックエラー | BindException | 400 |
| 業務エラー | ビジネスルールに違反した場合の業務エラー | BusinessException | 400 |
| 警告エラー | 存在しないURL | NoResourceFoundException | 404 |
| 警告エラー | 存在しないURL | NoHandlerFoundException | 404 |
| 警告エラー | サポートしないHTTPメソッド | HttpRequestMethodNotSupportedException | 405 |
| システムエラー | システム例外 | SystemException | 500 |
| システムエラー | 予期せぬ例外 | 上記以外の例外 | 500 |

###### ErrorResponseCreator

ErrorResponseCreatorインタフェースを提供することで、業務AP側でインタフェース要件に応じたエラーレスポンスの作成を実装できるようにする。

###### DefaultErrorResponseCreator

画面AP向けには、クライアントのソフトウェアフレームワーク機能と連動できるデフォルトのErrorResponseCreatorインタフェース実装クラスとしてDefaultErrorResponseCreatorクラスを提供する。なお、外部システムとのWebAPI向けは、当該クラスを参考に、業務開発者が外部インタフェース仕様に基づき個別に実装する必要がある。

本クラスは、発生した例外に応じて、ソフトウェアフレームワークで定義したメッセージ形式に基づいたエラーメッセージを作成し、ErrorResponseオブジェクトに格納して返却する。

```json
{
  "code": "w.ex.5001",
  "message": "Todoリソースは入力エラーです。",
  "details": [
    "Todoタイトルは、1桁以上、30桁以下で入力してください。"
  ]
}
```

JSONのエラーレスポンスのイメージを以下に示す。　※入力エラーの例

- code：エラーコード

  - 入力エラー時は、設定されたメッセージIDのメッセージが設定される。

  - 業務エラー、システムエラー（システム例外）時はBusinessException、SystemExceptionに含まれるエラーコード（メッセージID）対応するメッセージが設定される。

  - 警告エラー（不正なリクエストURL）時は、ステータスコード（404、405）が設定される。

  - システムエラー（予期せぬ例外）時は、設定されたメッセージIDのメッセージが設定される。

- message：エラーメッセージ

  - 警告エラー（不正なリクエストURL）時だけ、ステータスコードに対応したメッセージが設定される。

  - それ以外は全てエラーコード（メッセージID）に対応してメッセージ定義ファイルに定義したメッセージが設定される。

- details：エラーメッセージ詳細

  - detailsは、入力エラー時のみ、入力チェック機能による、項目ごとの詳細なValidationエラーメッセージのリストを格納する。

なお、エラーレスポンスがユーザに分かりやすいメッセージを出力するための工夫として、以下の実装を行っている。

- 入力エラーの一種として、入力電文をオブジェクトにマッピングするときに型が一致しなかった場合、HttpMessageNotReadableExceptionがスローされ、その原因例外としてDatabindExceptionが発生する。この時ソフトウェアフレームワークでは、変換に失敗したフィールドとエラー情報を応答電文に出力する際、エラー内容を解析して、@Schema、@JsonPropertyDescriptionによるフィールドの日本語名が付与されている場合は取得し、日本語ラベル名での入力エラーメッセージが出るように拡張する。なお日本語ラベル取得時には、JacksonExceptionからデシリアライズ先のリソースクラス情報を取得するが、リソースクラス側に引数付きコンストラクタ（@AllArgsConstructor/@RequiredArgsConstructor）などがある場合、Jackson3がProperty-based Creatorとしてリソースクラスを使用する。この場合、デシリアライズ時点でリソースクラスのオブジェクトが生成されないため、JacksonExceptionに格納されるクラスが通常と異なる。日本語ラベル取得処理は、Property-based Creatorか否かに依存しないよう実装する。

- 入力エラーの一種として、入力電文の入力チェックエラーが発生した場合、MethodArgumentNotValidExceptionが発生する。この時、エラーレスポンスの項目「message」には、入力エラーメッセージIDで指定されたメッセージのプレースホルダ（{0}）を、別途Resourceクラスのオブジェクト名等をキーとしてメッセージ定義した日本語のラベル名に置換するように機能拡張する。

###### OnlineLogAspect

本ソフトウェアフレームワークを使用する場合、Spring Framework の AOP機能および「FW_J_BACKEND_09 ロギング」機能を使用し、「FW_J_BACKEND_01 オンラインAP実行制御（ALB／ECS）」機能にてControllerのメソッド開始・終了やServiceのメソッド開始・終了時に、処理実行や処理時間や、エラー発生時にはエラーの種類に応じたログ出力を実施するOnlineLogAspectクラスを実装する。

詳細は「FW_J_BACKEND_01 オンラインAP実行制御（ALB／ECS）」の設計書を参照のこと。

###### ExtendedErrorAttributes

サーブレットコンテナレベルで発生したエラー（Spring MVCの処理前に発生するエラー）は、org.springframework.boot.autoconfigure.web.ErrorMvcAutoConfigurationによりBasicErrorControllerにハンドリングされている。業務APは、BasicErrorController を利用して、DefaultErrorAttributesを拡張するクラス（ここでは、ExtendedErrorAttributesと呼ぶ）を作成することでサーブレットコンテナレベルエラーをハンドリングする。

業務AP側でErrorAttributesを継承するクラスの作成でgetErrorAttributesメソッドを上書き、JSONレスポンスで返却する項目を定義する。

#### バッチの場合

##### 集約例外ハンドリングの流れ

本機能が提供する範囲はSpring Batchによるジョブ実行が呼び出された後の処理であるため、本機能の提供範囲は下記図の赤枠内となる。

```mermaid
sequenceDiagram
    box rgb(221,235,247) AWS
    actor Trigger as バッチ実行契機
    end
    box rgb(226,239,218) Java Spring Batch
    participant JL as JobLauncher
    participant Job as Job
    participant ST as Step/Tasklet
    end

    actor Trigger
    Trigger-->>JL: ジョブ呼び出し
    activate JL
    rect rgb(255, 224, 224)
    JL->>Job: ジョブ実行
    activate Job
    Job->>ST: 処理実行
    activate ST
    ST-->>Job: 結果返却
    deactivate ST
    Job-->>JL: 結果返却
    deactivate Job
    end
    deactivate JL
```

当該範囲について、以下に、集約例外ハンドリングの処理の流れを示す。

- 例外のスロー

  - 業務APでは、ビジネスロジックで外部システムから連携されるファイル等の入力エラーの場合は、入力チェック例外クラスのValidationExceptionがスローされるため、必要に応じてキャッチし、リスローする。

  - 業務APでは、ビジネスロジックで例外が発生した場合、システム例外クラスのSystemExceptionをスローする。

  - ソフトウェアフレームワーク機能、システム基盤で何らかの問題が発生すると、SystemExceptionまたはその他の予期せぬ例外がスローされる。

- DBMSトランザクションのロールバック

  - ロールバック条件（チェック例外を含む）は「FW_J_BACKEND_08 トランザクション管理」に従い、DBへの変更操作をロールバックする。

- エラーハンドリングの集約

  - JobExecutionListener を実装してDefaultJobExecutionListener クラスを作成し、ジョブ内で発生したエラーを検知する。

- ログの出力

  - DefaultJobExecutionListenerクラスにてシステムエラーの例外を検知したとき、ExceptionHandlerインタフェースを呼び出し実際のエラーハンドリング処理であるエラーレベルのログ出力を行う。

- 純バッチの場合の終了コードの設定

  - 純バッチでのコマンド実行は、「FW_J_BACKEND_03 バッチAP実行制御（EventBridge Scheduler）」の機能によりエラーの種類に応じたBatchStatusに対応する終了コードを返却する。

##### 例外クラス

###### ValidationException

org.springframework.batch.item.validator.ValidationExceptionは、SpringValidatorにより発生する例外である。

###### JobParametersInvalidException

org.springframework.batch.core.JobParametersInvalidExceptionは、JobParametersValidatorインタフェースの実装クラスにより発生する例外である。

###### SystemException

システム例外を非検査例外（RuntimeException継承クラス）で実装する。

メッセージを統制して管理するため、「FW_J_BACKEND_10 メッセージ管理」と連携し、メッセージID（エラーコード）から対応するメッセージを取得するよう実装するため、コンストラクタから、メッセージIDや置換文字列を渡せるようにする。

##### 例外ハンドリングクラス

###### DefaultJobExecutionListener

本ソフトウェアフレームワークを使用する場合、「FW_J_BACKEND_09 ロギング」と連携し、「FW_J_BACKEND_03 バッチAP実行制御（EventBridge Scheduler）」機能にて、ジョブの開始・終了時に、処理実行や処理時間の出力、エラーログの出力を行うDefaultJobExecutionListenerクラスを実装する。

エラーログの出力のため、本機能のExceptionHandlerを呼び出す。

詳細は「FW_J_BACKEND_03 バッチAP実行制御（EventBridge Scheduler）」を参照のこと。

###### ExceptionHandler

ジョブの実行結果（JobExecution）を受けて例外処理を行うインタフェース。

本機能では、デフォルト実装としてDefaultExceptionHandlerを実装する。以下のとおり、ジョブの実行結果から例外の種類に応じたERRORレベルのログ出力を行う。

1. エラーがValidationExceptionの場合は、getCause()で取得した原因例外をBindExceptionにキャストしたうえで、予期せぬエラーを示すメッセージID、エラーオブジェクト、エラーになったフィールドのエラーを指定してログ出力を行う。エラーがSystemException、BusinessExceptionの場合は、エラーに設定されたメッセージID、エラーオブジェクト、エラーの引数を指定してログ出力を行う。

2. 上記以外の場合は、予期せぬエラーを示すメッセージID、エラーオブジェクトを指定してログ出力を行う。

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### BusinessException

BusinessExceptionクラスで提供するコンストラクタを以下に示す。

##### BusinessException (String code, Object... args) コンストラクタ

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| メッセージID | code | String | 検索するメッセージコード |
| バインド変数 | args | Object... | メッセージフォーマットに埋め込む値を指定する |

###### 出力情報

なし。

###### 処理ロジック

1. インスタンスの生成\
パラメータに指定したメッセージID、バインド変数（オプション）でBusinessExceptionクラスのインスタンスを生成する。

###### 例外

なし。

##### BusinessException (Throwable cause, String code, Object... args) コンストラクタ

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| エラーオブジェクト | cause | Throwable | 例外情報を保持するエラーオブジェクト |
| メッセージID | code | String | 検索するメッセージコード |
| バインド変数 | args | Object... | メッセージフォーマットに埋め込む値を指定する |

###### 出力情報

なし。

###### 処理ロジック

1. インスタンスの生成\
パラメータに指定したエラーオブジェクト、メッセージID、バインド変数（オプション）でBusinessExceptionクラスのインスタンスを生成する。

###### 例外

なし。

#### SystemException

SystemExceptionクラスで提供するコンストラクタを以下に示す。

##### SystemException (String code, Object... args) コンストラクタ

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| メッセージID | code | String | 検索するメッセージコード |
| バインド変数 | args | Object... | メッセージフォーマットに埋め込む値を指定する |

###### 出力情報

なし。

###### 処理ロジック

1. インスタンスの生成\
パラメータに指定したメッセージID、バインド変数（オプション）でSystemExceptionクラスのインスタンスを生成する。

###### 例外

なし。

##### SystemException (Throwable cause, String code, Object... args) コンストラクタ

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| エラーオブジェクト | cause | Throwable | 例外情報を保持するエラーオブジェクト |
| メッセージID | code | String | 検索するメッセージコード |
| バインド変数 | args | Object... | メッセージフォーマットに埋め込む値を指定する |

###### 出力情報

なし。

###### 処理ロジック

1. インスタンスの生成\
パラメータに指定したエラーオブジェクト、メッセージID、バインド変数（オプション）でSystemExceptionクラスのインスタンスを生成する。

###### 例外

なし。

#### ValidationExceptionクラス

org.springframework.batch.item.validator.ValidationExceptionは、SpringValidatorにより発生する例外である。\
詳細は[SpringのValidationExceptionのリファレンス](https://spring.pleiades.io/spring-batch/docs/current/api/org/springframework/batch/item/validator/ValidationException.html)を参照すること。

#### JobParametersInvalidExceptionクラス

org.springframework.batch.core.JobParametersInvalidExceptionは、JobParametersValidatorインタフェースの実装クラスにより発生する例外である。\
詳細は[SpringのJobParametersInvalidExceptionのリファレンス](https://spring.pleiades.io/spring-batch/docs/current/api/org/springframework/batch/core/JobParametersInvalidException.html)を参照すること。

#### AbstractRestControllerAdvice

本機能が提供する基底クラスAbstractRestControllerAdviceクラスを継承して実装する。

AbstractRestControllerAdviceクラスで提供するメソッドを以下に示す。\
AbstractRestControllerAdviceクラスの親クラスであるResponseEntityExceptionHandlerのメソッドについては、[当該クラスのJavadoc](https://docs.spring.io/spring-framework/docs/current/javadoc-api/org/springframework/web/servlet/mvc/method/annotation/ResponseEntityExceptionHandler.html)を参照のこと。

通常は当該クラスのコンストラクタを用いて継承クラスを実装するのみで問題ないが、AP個別でエラー時の処理を上書きの必要がある場合のみ、これらのメソッドをオーバーライドする。

AbstractRestControllerAdviceクラスで提供するコンストラクタを以下に示す。

##### AbstractRestControllerAdvice (ErrorResponseCreator errorResponseCreator) コンストラクタ

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| エラーレスポンス生成インタフェース | errorResponseCreator | ErrorResponseCreator | 業務AP側でインタフェース要件に応じたエラーレスポンスを作成する |

###### 出力情報

なし。

###### 処理ロジック

1. インスタンスの生成\
パラメータに指定したエラーレスポンス生成オブジェクトでAbstractRestControllerAdviceクラスのインスタンスを生成する。

###### 例外

なし。

##### AbstractRestControllerAdvice.businessExceptionHandler (final BusinessException e, final WebRequest request) メソッド

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 業務例外 | e | BusinessException | 業務例外オブジェクト |
| リクエストオブジェクト | request | WebRequest | リクエスト情報を保持するオブジェクト |

###### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| レスポンスオブジェクト | ResponseEntity\<Object\> | 業務AP側指定したステータス、レスポンスボディなどの情報により作成されたレスポンスオブジェクトを返す |

###### 処理ロジック

1. 業務例外（BusinessException）のハンドリング\
@ExceptionHandlerを付与した業務例外（BusinessException）をハンドリングする処理を実装する。業務APで実装したErrorResponseCreatorインタフェース実装クラスをもとに応答電文作成後、ResponseEntityExceptionHandlerクラスのhandleExceptionInternalメソッドを使って、ResponseEntity\<Object\>を作成して例外ハンドリングメソッドの戻り値（レスポンス）として返却する。

###### 例外

なし。

##### AbstractRestControllerAdvice.systemExceptionHandler (final SystemException e, final WebRequest request) メソッド

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| システム例外 | e | SystemException | システム例外オブジェクト |
| リクエストオブジェクト | request | WebRequest | リクエスト情報を保持するオブジェクト |

###### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| レスポンスオブジェクト | ResponseEntity\<Object\> | 業務AP側指定したステータス、レスポンスボディなどの情報により作成されたレスポンスオブジェクトを返す |

###### 処理ロジック

1. システム例外（SystemException）のハンドリング\
@ExceptionHandlerを付与したシステム例外（SystemException）をハンドリングする処理を実装する。業務APで実装したErrorResponseCreatorインタフェース実装クラスをもとに応答電文作成後、ResponseEntityExceptionHandlerクラスのhandleExceptionInternalメソッドを使って、ResponseEntity\<Object\>を作成して例外ハンドリングメソッドの戻り値（レスポンス）として返却する。

###### 例外

なし。

##### AbstractRestControllerAdvice.exceptionHandler (final Exception e, final WebRequest request) メソッド

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 予期せぬシステム例外 | e | Exception | 予期せぬシステム例外オブジェクト |
| リクエストオブジェクト | request | WebRequest | リクエスト情報を保持するオブジェクト |

###### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| レスポンスオブジェクト | ResponseEntity\<Object\> | 業務AP側指定したステータス、レスポンスボディなどの情報により作成されたレスポンスオブジェクトを返す |

###### 処理ロジック

1. 予期せぬシステム例外（Exception）のハンドリング\
@ExceptionHandlerを付与した予期せぬシステム例外（Exception）をハンドリングする処理を実装する。業務APで実装したErrorResponseCreatorインタフェース実装クラスをもとに応答電文作成後、ResponseEntityExceptionHandlerクラスのhandleExceptionInternalメソッドを使って、ResponseEntity\<Object\>を作成して例外ハンドリングメソッドの戻り値（レスポンス）として返却する。

###### 例外

なし。

#### ErrorResponseCreator

ErrorResponseCreatorインタフェースで提供するメソッドを以下に示す。

業務開発者は、インタフェース仕様に合わせて各種エラーに対するエラーレスポンスを生成する処理を実装する。

##### ErrorResponseCreator.createRequestParseErrorResponse(StreamReadException e, WebRequest request) メソッド

リクエストパースエラー時のレスポンス生成処理を実装する。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| JSONパース例外 | e | StreamReadException | JSONパース例外オブジェクト |
| リクエストオブジェクト | request | WebRequest | リクエスト情報を保持するオブジェクト |

###### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| レスポンスオブジェクト | ErrorResponse | 業務AP側指定したステータス、レスポンスボディ情報を保持するオブジェクトを返す |

###### 処理ロジック

なし。

###### 例外

なし。

##### ErrorResponseCreator.createRequestMappingErrorResponse(List\<InvalidFormatField\> invalidFormatFields, DatabindException e, WebRequest request)

リクエストメッセージからResourceオブジェクトへの変換に失敗した時のレスポンス生成処理を実装する。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 例外原因フィールドリスト | invalidFormatFields | List\<InvalidFormatField\> ※1 | 例外が発生する原因となったフィールド情報のリスト |
| JSONマッピング例外 | e | DatabindException | JSONマッピング例外オブジェクト |
| リクエストオブジェクト | request | WebRequest | リクエスト情報を保持するオブジェクト |

※1: InvalidFormatFieldは、DatabindExceptionの発生原因フィールドの情報(fieldName, description)を格納するためにSWFWが提供するDTOクラスである。

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| フィールド名 | fieldName | String | 入力チェック対象のリクエストデータのJSONのフィールド名。 |
| フィールドの説明 | description | String | fieldNameは、プログラム上の英名になってしまうため、画面へのエラーメッセージ表示用のユーザフレンドリーなラベル情報として利用 |

fieldNameは、JSONデータのフィールド名が格納される。Resourceクラス上の@JsonPropertyが付与されている場合はその値が格納される。付与されていない場合は、Resourceクラスのフィールド名から、Jacksonの「PropertyNamingStrategy」（SpringBootの場合「spring.jackson.property-naming-strategy」プロパティで設定したもの）に基づき決定されるJSONのフィールド名となる。

また、JSONデータとマッピングするResourceクラス(JavaBean)に対象フィールドに、@JsonPropertyDescriptionまたは、@Schemaの定義をしておくと、その値が、「InvalidFormatField.description」プロパティに格納される。付与されていない場合は、nullになるため、fieldNameしか利用できない。

また、通常は、他のフィールドでエラーが発生する要因があっても、あるフィールドで入力エラーが発生した時点で入力エラーがハンドリングされるため、InvalidFormatFieldは、通常1つであるが、例えば、親Resource内に子Resourceがネストしている場合、子ResourceでDatabindExceptionが発生すると、エラー対象の子フィールドと、そのフィールドを持つ親フィールドの情報をそれぞれList\<InvalidFormatField\>に格納するため複数件格納されることがある。このため、List型になっている。

以下に、ネストしたクラス構造を持ったResourceクラスの例にマッピングに失敗した場合のinvalidFormatFieldsの値を示す。

```Java
@Data
public class ParentResource {

    private int parentId; // jsonフィールド名は、fieldNameに格納

    @JsonProperty("child") // jsonフィールド名は、fieldNameに格納
    @JsonPropertyDescription("子ども") // descriptionに格納
    @Schema(description = "子ども2") // descriptionに格納(JsonPropertyDescriptionがある場合はそちらを優先)
    private ChildResource childResource;

}

@Data
public class ChildResource {

    @Schema(description = "子供ID")
    private int childId; // マッピングに失敗したフィールド情報がInvalidFormatFieldsに入る

}
```

【ネストしたResourceクラスの例】

上の例で、childIdのマッピングに失敗しエラーが発生すると、invalidFormatFieldsには、下記の情報が格納される。

- ParentResource.childResource　※入力エラーとなったフィールドの親フィールド

  - fieldname: 「child」（@JsonPropertyの値）

  - description: 「子供」（@ JsonPropertyDescriptionの値）

- ChildResource.childId　　　　　※入力エラーとなったフィールド

  - fieldname: 「child_id」（PropertyNamingStrategy が「SNAKE_CASE」の場合）

  - description: 子どもID（@Schemaのdescriptionの値）

###### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| レスポンスオブジェクト | ErrorResponse | 業務AP側指定したステータス、レスポンスボディ情報を保持するオブジェクトを返す |

###### 処理ロジック

なし。

###### 例外

なし。

##### ErrorResponseCreator.createValidationErrorResponse(BindingResult bindingResult, WebRequest request) メソッド

入力エラー時のレスポンス生成処理を実装する。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| バインド結果オブジェクト | bindingResult | BindingResult | バインド結果（入力エラー）オブジェクト |
| リクエストオブジェクト | request | WebRequest | リクエスト情報を保持するオブジェクト |

###### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| レスポンスオブジェクト | ErrorResponse | 業務AP側指定したステータス、レスポンスボディ情報を保持するオブジェクトを返す |

###### 処理ロジック

なし。

###### 例外

なし

##### ErrorResponseCreator.createParameterValidationErrorResponse(List\<ParameterValidationResult\> validationResults, WebRequest request) メソッド

URLに指定されたパスパラメータやクエリパラメータが入力エラー時の場合のレスポンス生成を行う。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| パラメータの検証結果リスト | validationResults | List<br>&lt;ParameterValidationResult&gt; | パラメータの検証結果リスト |
| リクエストオブジェクト | request | WebRequest | リクエスト情報を保持するオブジェクト |

###### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| レスポンスオブジェクト | ErrorResponse | 業務AP側で指定したステータス、レスポンスボディ情報を保持するオブジェクトを返す |

###### 処理ロジック

なし

###### 例外

なし

##### ErrorResponseCreator.createBusinessErrorResponse(BusinessException e, WebRequest request) メソッド

業務エラー時のレスポンス生成処理を実装する。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 業務例外 | e | BusinessException | 業務例外オブジェクト |
| リクエストオブジェクト | request | WebRequest | リクエスト情報を保持するオブジェクト |

###### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| レスポンスオブジェクト | ErrorResponse | 業務AP側指定したステータス、レスポンスボディ情報を保持するオブジェクトを返す |

###### 処理ロジック

なし

###### 例外

なし。

##### ErrorResponseCreator.createWarnErrorResponse(Exception e, HttpStatusCode statusCode, WebRequest request) メソッド

警告エラー時のレスポンス生成処理を実装する。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 予期せぬシステム例外 | e | Exception | 予期せぬシステム例外オブジェクト |
| Httpステータスコードオブジェクト | statusCode | HttpStatusCode | Httpステータスコードオブジェクト |
| リクエストオブジェクト | request | WebRequest | リクエスト情報を保持するオブジェクト |

###### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| レスポンスオブジェクト | ErrorResponse | 業務AP側指定したステータス、レスポンスボディ情報を保持するオブジェクトを返す |

###### 処理ロジック

なし。

###### 例外

なし。

##### ErrorResponseCreator.createSystemErrorResponse(SystemException e, WebRequest request) メソッド

システムエラー（システム例外）時のレスポンス生成処理を実装する。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| システム例外 | e | SystemException | システム例外オブジェクト |
| リクエストオブジェクト | request | WebRequest | リクエスト情報を保持するオブジェクト |

###### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| レスポンスオブジェクト | ErrorResponse | 業務AP側指定したステータス、レスポンスボディ情報を保持するオブジェクトを返す |

###### 処理ロジック

なし。

###### 例外

なし。

##### ErrorResponseCreator.createUnexpectedErrorResponse(Exception e, WebRequest request) メソッド

システムエラー（予期せぬシステム例外）時のレスポンス生成処理を実装する。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 予期せぬシステム例外 | e | Exception | 予期せぬシステム例外オブジェクト |
| リクエストオブジェクト | request | WebRequest | リクエスト情報を保持するオブジェクト |

###### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| レスポンスオブジェクト | ErrorResponse | 業務AP側指定したステータス、レスポンスボディ情報を保持するオブジェクトを返す |

###### 処理ロジック

なし。

###### 例外

なし。

#### DefaultErrorResponseCreator

ErrorResponseCreatorインタフェースのデフォルト実装クラスであるDefaultErrorResponseCreatorクラスで提供するメソッドを以下に示す。業務開発者がErrorResponseCreatorインタフェースを実装しない場合、当クラスがエラーレスポンスを生成する。

##### DefaultErrorResponseCreator(MessageSource messageSource, String inputErrorMessageId, String unknownErrorMessageId, String inputErrorMessageIdWithPlaceholder) コンストラクタ

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| メッセージソース | messageSource | MessageSource | メッセージを取得するオブジェクト |
| 入力エラーメッセージID | inputErrorMessageId | String | 入力エラー発生時のエラーメッセージのID |
| 不明エラーメッセージID | unknownErrorMessageId | String | 不明なエラー発生時のエラーメッセージID |
| プレースホルダ付き入力エラーメッセージID | inputErrorMessageIdWithPlaceholder | String | リクエストボディに対するバリデーションエラー発生時に、対応するResourceクラスの日本語名ラベル名をプレースホルダ{0}で表示できるエラーメッセージID<br>※省略可。省略時はinputErrorMessageIdと同値を自動設定する |

※なお、コンストラクタと同等のBuilderメソッドも提供する。

###### 出力情報

なし。

###### 処理ロジック

1. インスタンスの生成\
パラメータに指定したメッセージソース、入力エラーメッセージID、不明エラーメッセージIDでDefaultErrorResponseCreatorクラスのインスタンスを生成する。

###### 例外

なし。

##### DefaultErrorResponseCreator.createRequestParseErrorResponse(StreamReadException e, WebRequest request) メソッド

リクエストパースエラー時のレスポンスを生成する。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| JSONパース例外 | e | StreamReadException | JSONパース例外オブジェクト |
| リクエストオブジェクト | request | WebRequest | リクエスト情報を保持するオブジェクト |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスオブジェクト | \- | ErrorResponse | エラーレスポンス情報を保持するオブジェクト |

###### 処理ロジック

1. エラー詳細メッセージの取得\
ソフトウェアフレームワークで定義されたメッセージIDに基づき、エラー詳細メッセージを取得する。

2. エラーメッセージの取得\
ソフトウェアフレームワークで定義されたメッセージIDに基づき、エラーメッセージを取得する。ここで指定するメッセージIDは、エラー詳細メッセージ取得時のものとは異なる。

3. エラーレスポンスオブジェクトの返却\
以下をエラーレスポンスオブジェクトにセットして返却する。

    - コード：エラーメッセージの取得に用いたメッセージID
    - メッセージ：エラーメッセージ
    - 詳細：エラー詳細メッセージ

###### 例外

なし。

##### DefaultErrorResponseCreator.createRequestMappingErrorResponse(List\<InvalidFormatField\> invalidFormatFields, DatabindException e, WebRequest request) メソッド

リクエストメッセージからResourceオブジェクトへの変換に失敗したときのレスポンスを生成する。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 例外原因フィールドリスト | invalidFormatFields | List\<InvalidFormatField\> | 例外が発生する原因となったフィールド情報のリスト |
| JSONマッピング例外 | e | DatabindException | JSONマッピング例外オブジェクト |
| リクエストオブジェクト | request | WebRequest | リクエスト情報を保持するオブジェクト |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスオブジェクト | \- | ErrorResponse | エラーレスポンス情報を保持するオブジェクト |

###### 処理ロジック

1. エラー詳細メッセージの作成\
例外原因フィールドリストを元に、エラー詳細メッセージを作成する。

2. エラーメッセージの取得\
ソフトウェアフレームワークで定義されたメッセージIDに基づき、エラーメッセージを取得する。

3. エラーレスポンスオブジェクトの返却\
以下をエラーレスポンスオブジェクトにセットして返却する。

    - コード：エラーメッセージの取得に用いたメッセージID
    - メッセージ：エラーメッセージ
    - 詳細：エラー詳細メッセージ

##### DefaultErrorResponseCreator.createParameterValidationErrorResponse(List\<ParameterValidationResult\> validationResults, WebRequest request) メソッド

URLに指定されたパスパラメータやクエリパラメータが入力エラー時の場合のレスポンス生成を行う。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 例外原因フィールドリスト | invalidFormatFields | List\<InvalidFormatField\> | 例外が発生する原因となったフィールド情報のリスト |
| JSONマッピング例外 | e | DatabindException | JSONマッピング例外オブジェクト |
| リクエストオブジェクト | request | WebRequest | リクエスト情報を保持するオブジェクト |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスオブジェクト | \- | ErrorResponse | エラーレスポンス情報を保持するオブジェクト |

###### 処理ロジック

1. パラメータ名の取得\
パラメータの検証結果リストからパラメータ名（メソッドの引数名）を取得する

2. 置換文字列の生成\
パラメータの論理名をmessages.propertiesから取得し、置換用文字列とする\
論理名が取得できない場合は、置換用文字列にはパラメータ文字列を指定する。

3. エラーメッセージの取得\
ソフトウェアフレームワークで定義されたメッセージIDに基づき、エラーメッセージを取得する。

4. パラメータ名を置換用文字列で置換\
メッセージのプレースホルダ（パラメータ{0}）を置換用文字列で置換する。

5. エラーレスポンスオブジェクトの返却\
以下をエラーレスポンスオブジェクトにセットして返却する。

    - コード：エラーメッセージの取得に用いたメッセージID
    - メッセージ：エラーメッセージ
    - 詳細：エラー詳細メッセージ

##### DefaultErrorResponseCreator.createValidationErrorResponse(BindingResult bindingResult, WebRequest request) メソッド

入力エラー時のレスポンスを生成する。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| バインド結果オブジェクト | bindingResult | BindingResult | バインド結果（入力エラー）オブジェクト |
| リクエストオブジェクト | request | WebRequest | リクエスト情報を保持するオブジェクト |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスオブジェクト | \- | ErrorResponse | エラーレスポンス情報を保持するオブジェクト |

###### 処理ロジック

1. エラー詳細メッセージの作成\
バインド結果を元に、エラー詳細メッセージを作成する。

2. エラーメッセージの取得\
ソフトウェアフレームワークで定義されたメッセージIDに基づき、エラーメッセージを取得する。

3. エラーレスポンスオブジェクトの返却\
以下をエラーレスポンスオブジェクトにセットして返却する。

    - コード：エラーメッセージの取得に用いたメッセージID
    - メッセージ：エラーメッセージ\
    バリデーションエラーメッセージIDで指定されたメッセージのプレースホルダ（{0}）を、別途Resourceクラスのオブジェクト名等をキーとしてメッセージ定義した日本語のラベル名に置換する。なお、ラベル名のメッセージキーには以下を使用することができる。
        - Resourceクラスのオブジェクト名（クラス名の頭を小文字にしたもの）
        - Resourceクラスのクラス名
        - ResourceクラスのFQDN名
    - 詳細：エラー詳細メッセージ

###### 例外

なし

##### DefaultErrorResponseCreator.createBusinessErrorResponse(BusinessException e, WebRequest request) メソッド

業務エラー時のレスポンスを生成する。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 業務例外 | e | BusinessException | 業務例外オブジェクト |
| リクエストオブジェクト | request | WebRequest | リクエスト情報を保持するオブジェクト |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスオブジェクト | \- | ErrorResponse | エラーレスポンス情報を保持するオブジェクト |

###### 処理ロジック

1. エラーメッセージの作成\
例外から取得したエラーコードに基づき、エラー詳細メッセージを作成する。

2. エラーレスポンスオブジェクトの返却\
以下をエラーレスポンスオブジェクトにセットして返却する。

    - コード：例外から取得したエラーコード
    - メッセージ：エラーメッセージ

###### 例外

なし

##### DefaultErrorResponseCreator.createWarnErrorResponse(Exception e, HttpStatusCode statusCode, WebRequest request) メソッド

警告エラー時のレスポンスを生成する。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 予期せぬシステム例外 | e | Exception | 予期せぬシステム例外オブジェクト |
| Httpステータスコードオブジェクト | statusCode | HttpStatusCode | Httpステータスコードオブジェクト |
| リクエストオブジェクト | request | WebRequest | リクエスト情報を保持するオブジェクト |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスオブジェクト | \- | ErrorResponse | エラーレスポンス情報を保持するオブジェクト |

###### 処理ロジック

1. httpステータスの取得\
httpステータスコードから、httpステータスを取得する。

2. エラーレスポンスオブジェクトの返却\
以下をエラーレスポンスオブジェクトにセットして返却する。

    - コード：httpステータスコード
    - メッセージ：httpステータス名

###### 例外

なし。

##### DefaultErrorResponseCreator.createSystemErrorResponse(SystemException e, WebRequest request) メソッド

システムエラー（システム例外）時のレスポンスを生成する。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| システム例外 | e | SystemException | システム例外オブジェクト |
| リクエストオブジェクト | request | WebRequest | リクエスト情報を保持するオブジェクト |

###### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| レスポンスオブジェクト | ErrorResponse | 業務AP側指定したステータス、レスポンスボディ情報を保持するオブジェクトを返す |

###### 処理ロジック

1. エラーメッセージの作成\
例外から取得したエラーコードに基づき、エラー詳細メッセージを作成する。

2. エラーレスポンスオブジェクトの返却\
以下をエラーレスポンスオブジェクトにセットして返却する。

    - コード：例外から取得したエラーコード
    - メッセージ：エラーメッセージ

###### 例外

なし

##### ErrorResponseCreator.createUnexpectedErrorResponse(Exception e, WebRequest request) メソッド

システムエラー（予期せぬシステム例外）時のレスポンスを生成する。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 予期せぬシステム例外 | e | Exception | 予期せぬシステム例外オブジェクト |
| リクエストオブジェクト | request | WebRequest | リクエスト情報を保持するオブジェクト |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスオブジェクト | response | ErrorResponse | エラーレスポンス情報を保持するオブジェクト |

###### 処理ロジック

1. エラーメッセージの作成\
例外から取得したエラーコードに基づき、エラー詳細メッセージを作成する。

2. エラーレスポンスオブジェクトの返却\
以下をエラーレスポンスオブジェクトにセットして返却する。

    - コード：例外から取得したエラーコード
    - メッセージ：エラーメッセージ

###### 例外

なし

#### DefaultErrorAttributes

サーブレットコンテナレベルで発生したエラー（Spring MVCの処理前に発生するエラー）のエラーレスポンスを作成するErrorAttributesインタフェースのSpring Frameworkのデフォルト実装クラスである。Spring Frameworkが提供するクラスであるため、API仕様については、[当該クラスのjavadoc](https://docs.spring.io/spring-boot/api/java/org/springframework/boot/web/reactive/error/DefaultErrorAttributes.html)を参照のこと。

業務開発者、このクラスを継承しgetErrorAttributesメソッドをオーバーライドすることで、インタフェース要件に従い、エラーレスポンスのフォーマットに必要なデータ項目を定義する。

#### DefaultJobExecutionListenerクラス

JobConfigで、Spring BatchのJobBuilderクラスを用いてJobのBean定義をする際、[JobBuilder.listenerメソッド](https://spring.pleiades.io/spring-batch/docs/current/api/org/springframework/batch/core/job/builder/JobBuilder.html)で、DefaultJobExecutionListenerを設定する。

### プロパティ／環境変数

なし。

## 利用例

### オンライン

#### 入力エラーの実装

リクエストボディ、リクエストURL中のパスパラメータやクエリパラメータに関する入力エラーが発生した場合、「FW_J_BACKEND_05 入力チェック」機能により該当する例外が自動的にスローされる。

サーバの入力チェックの実装方法は、ソフトウェアフレームワーク設計書を参照すること。

#### ビジネス例外のスロー

業務エラー時に、業務例外をスローする実装例を以下に示す。

```Java
@Service
@RequiredArgsConstructor
public class TestService {

    private final TestTblRepository testTblRepository;

    // omitted

    @Transactional
    public TestTblEntity getTestTbl(String testTblId) {
        TestTblEntity testTblEntity = testTblRepository.findOneById(testTblId);
        if (testTblEntity == null) {
            // ビジネス例外をスロー
            Object[] args = { "検索対象が存在ありません" };
            throw new BusinessException(MessageIds.KenpoAppXXXW0001, args);
        }
    }

    // omitted
}
```

#### システム例外のスロー

システム例外は、通常ソフトウェアフレームワークからスローされるので、業務APでキャッチしリスローする必要はない。

業務APで発生したチェック例外を、システムエラーのため、システム例外をスローする実装例を以下に示す。

```Java
@Component
@RequiredArgsConstructor
public class SampleSharedService {

    // omitted

    public SampleEntity getXXX(String id) {
        // omitted

        try {
            String result = xxxx.createXXXFile();
        } catch (IOException e) {
            // チェック例外が発生し、システム例外としてリスロー
            Object[] args = { "ｘｘｘｘ" };
            throw new SystemException(MessageIds.KenpoAppXXXE0001, args);
        }
    }

    // omitted
}
```

#### RestControllerAdviceクラスの定義

本機能が提供する基底クラスAbstractRestControllerAdviceクラスを継承して実装する。

クラスに@RestControllerAdviceアノテーションを付与する。

本システムでは、接続元（画面を実装するクライアントAP、各種外部システム）によって、インタフェース要件が異なることが想定され、その場合は、エラー時のレスポンスの返却方法を切り替える必要があるため、接続元の種類ごとにRestControllerAdviceを複数作成し、当該RestControllerAdviceを適用するRestControllerの範囲を設定する必要がある。

この場合は、RestControllerAdviceのbasePackagesClasses属性を指定することで、特定のパッケージ配下のRestControllerのみに適用することができる。

接続元が画面APのRestControllerを配置するviewパッケージを表すインタフェースの例

```Java
package com.example.app.view;

/**
 * viewパッケージを表す空のインタフェース。RestControllerのbasePackageClassesに利用
 */
public interface ViewPackage {
}
```

（中身は空でよい）

RestControllerAdviceの実装例

```Java
// @RestControllerAdviceアノテーションを付与する
// 例ではviewパッケージ配下のRestControllerに適用するようbasePackageClassesを指定
@RestControllerAdvice(basePackageClasses = { ViewPackage.class })
public class ViewGlobalRestControllerAdvice extends AbstractRestControllerAdvice {

    public ViewGlobalRestControllerAdvice(ErrorResponseCreator errorResponseCreator) {
        super(errorResponseCreator);
    }
}
```

また、通常、デフォルトの動作でよいため、基底クラスの例外ハンドリングメソッドを上書きする必要はないが、AP個別でエラー時の処理を上書きの必要がある場合には、基底クラスのメソッドをオーバーライドすることができる。

```Java
// omitted

// @RestControllerAdviceアノテーションを付与する
@RestControllerAdvice(basePackageClasses = { XxxAPIPackage.class })
public class WebAPIGlobalRestControllerAdvice extends AbstractRestControllerAdvice {

    public WebAPIGlobalRestControllerAdvice(ErrorResponseCreator errorResponseCreator) {
        super(errorResponseCreator);
    }
}

/**
 * デフォルトの例外ハンドリングメソッドを上書きする例　（通常は上書き不要）
 * 入力エラーのハンドリング （HttpMessageNotReadableException）
 * JSONからResourceオブジェクトを生成する際にエラーが発生した場合、handleHttpMessageNotReadableをオーバーライドする
 */
@Override
protected ResponseEntity<Object> handleHttpMessageNotReadable(
        HttpMessageNotReadableException ex, HttpHeaders headers,
        HttpStatusCode statusCode, WebRequest request) {
    // 業務エラーレスポンスを生成する
    ErrorResponseBody errorResponseBody = new ErrorResponseBody("status_code", "error_message");
    return handleExceptionInternal(ex, errorResponseBody, headers,
            HttpStatus.OK, request);
}
```

#### DefaultErrorResponseCreatorのBean定義

ソフトウェアフレームワークが提供するエラーレスポンス（DefaultErrorResponseCreator）を利用する場合、クライアント側に表示されるエラーメッセージ（入力エラーまたは不明なエラー発生時のメッセージ）を指定する必要がある。そのため、業務開発者でDefaultErrorResponseCreatorのBean定義を行う。

```Java
// 業務側のBean定義クラス
import jp.or.kyoukaikenpo.kenpoapp.fw.web.advice.DefaultErrorResponseCreator;

@Configuration
public class KenpoAppVaccinationWebApplicationConfig {

    /**
     * エラーレスポンス作成クラス
     */
    @Bean
    ErrorResponseCreator errorResponseCreator(MessageSource messageSource) {
        // コンストラクタを使用した定義の例
        /*
        return new DefaultErrorResponseCreator(
                messageSource,
                MessageIds.W_COMN_5001,
                MessageIds.E_COMN_9001
                MessageIds.W_COMN_5002); //オプション（未指定時はW_COMN_5001を利用）
        */

        // Builderを使った定義の例
        return DefaultErrorResponseCreator.builder()
                .messageSource(messageSource)
                .inputErrorMessageId(MessageIds.W_COMN_5001)
                .unknownErrorMessageId(MessageIds.E_COMN_9001)
                .requestBodyValidationErrorMessageId(MessageIds.W_COMN_5002)
                .build();
    }
}
```

また、コンストラクタのオプション引数inputErrorMessageIdWithPlaceholder（または、BuilderのrequestBodyValidationErrorMessageId()メソッド）に対応するメッセージIDについてプレースホルダ{0}付きのバリデーションエラーメッセージを定義し、かつ、エラー対象のResourceクラスに対する物理名（オブジェクト名、クラス名、FQDN名のいずれか）をキーとして日本語名をmessages.propertiesに定義することで、リクエストボディに対するバリデーションエラーが発生した場合に、メッセージ本文にエラーが発生したリソースを表示させることができる。

```properties
# 通常の入力エラーメッセージ（プレースホルダなし）
w.comn.5001=入力エラーです。
# プレースホルダ付きのバリデーションエラーメッセージを定義
# 例： 「Todo情報は、入力エラーです」で表示
w.comn.5002={0}は入力エラーです。
# リソースクラスの物理名に対応する日本語ラベルを定義
# この例はTodoResourceクラスに対するオブジェクト名（todoResource）をキーとして定義
todoResource=Todo情報
```

#### エラーレスポンスクラスの実装

前章の実装を行えばDefaultErrorResponseCreatorが利用可能である。一方、独自の応答を行いたい場合は、JSON形式で応答電文を出力するため、レスポンス専用のクラスを作成する。

[spring.jackson.property-naming-strategy](https://spring.pleiades.io/spring-boot/appendix/application-properties/#application-properties.json.spring.jackson.property-naming-strategy)プロパティの設定に応じてクラスのプロパティ名から、JSONの電文項目のキャメルケース、スネークケース等で自動変換される。

また、必要に応じて、@JsonPropertyを使って、個別でJSON電文の項目名を定義することができる。

```json
{
    "code": "w.ex.5001",
    "message": "Todoリソースは入力エラーです。",
    "details": [
        "Todoタイトルは、1桁以上、30桁以下で入力してください。"
    ]
}
```

JSONのエラーレスポンスのイメージを以下に示す。

- code：エラーコード

- message：エラーメッセージ

- details：エラーメッセージ詳細（例：入力エラー時の項目ごとの詳細なメッセージ）

エラーレスポンスクラスの実装例を以下に示す。

```Java
@Data
@Builder
// omitted
public class ErrorResponse {

    @JsonProperty("code") // 省略可
    private String code;

    @JsonProperty("message")
    private String message; // 省略可

    // エラーメッセージ詳細
    @JsonProperty("details") // 省略可
    private List<String> details;

}
```

※上記クラスはソフトウェアフレームワークで既に提供している。必要に応じて、業務開発者がエラーレスポンスクラスを作成すること。

#### ErrorResponseCreatorインタフェースの実装

本機能では、画面AP向けのエラーレスポンスを想定したErrorResponseCreatorのデフォルト実装（DefaultErrorResponseCreator）を提供するが、

外部システムとのWebAPIのインタフェース向けには、業務AP側でインタフェース要件に応じたErrorResponseCreatorインタフェースを実装しエラーレスポンスを作成する。

```Java
@RequiredArgsConstructor
public class CustomErrorResponseCreator implements ErrorResponseCreator {

    private final MessageSource messageSource;

    private final String inputErrorMessageId;

    // omitted

    /**
     * 入力エラー（リクエストメッセージのJSONが不正な構文でパースに失敗）の場合の
     * エラーレスポンスを作成する {@inheritDoc}
     */
    @Override
    public Object createRequestParseErrorResponse(StreamReadException e, WebRequest request) {
        List<String> errorDetails = new ArrayList<>();
        String localizedMessage = messageSource.getMessage("MessageID_XX", null, request.getLocale());
        errorDetails.add(localizedMessage);
        String message = messageSource.getMessage(inputErrorMessageId, null, request.getLocale());
        return ErrorResponse.builder().code(inputErrorMessageId).message(message)
                .details(errorDetails).build();
    }

    /**
     * 入力エラー（リクエストメッセージからResourceオブジェクトへの変換に失敗）の場合の
     * エラーレスポンスを生成する {@inheritDoc}
     */
    @Override
    public Object createRequestMappingErrorResponse(List<InvalidFormatField> invalidFields, DatabindException e, WebRequest request) {
        List<String> errorDetails = new ArrayList<>();
        invalidFields.forEach(field -> {
            if (StringUtils.hasLength(field.getDescription())) {
                String localizedMessage = messageSource.getMessage("MessageID_YY",
                        new Object[] { field.getDescription(), field.getFieldName() }, request.getLocale());
                errorDetails.add(localizedMessage);
            } else {
                String localizedMessage = messageSource.getMessage("MessageID_YY",
                        new Object[] { field.getFieldName() }, request.getLocale());
                errorDetails.add(localizedMessage);
            }
        });
        String message = messageSource.getMessage(inputErrorMessageId, null, request.getLocale());
        return ErrorResponse.builder()
                .code(inputErrorMessageId).message(message)
                .details(errorDetails).build();
    }

    /**
     * 入力エラー（Validationエラー）の場合のエラーレスポンスを作成する
     *
     * @param bindingResult BindingResult
     * @param request WebRequest
     * @return エラーレスポンス
     */
    @Override
    public Object createValidationErrorResponse(final BindingResult bindingResult, final WebRequest request) {
        // 入力エラーの情報を詳細情報に格納し
        ArrayList<String> errorDetails = new ArrayList<>();
        for (FieldError fieldError : bindingResult.getFieldErrors()) {
            String localizedMessage = messageSource.getMessage(fieldError, request.getLocale());
            errorDetails.add(localizedMessage);
        }
        for (ObjectError objectError : bindingResult.getGlobalErrors()) {
            String localizedMessage = messageSource.getMessage(objectError, request.getLocale());
            errorDetails.add(localizedMessage);
        }
        String message = messageSource.getMessage(inputErrorMessageId, null, request.getLocale());
        return ErrorResponse.builder()
                .code(inputErrorMessageId).message(message).details(errorDetails).build();
    }

    /**
     * 入力エラー（HandlerMethodValidationException）の場合のエラーレスポンスを作成する
     * @param validationResults 検証結果のリスト
     * @param request WebRequest
     * @return エラーレスポンス
     */
    @Override
    public Object createParameterValidationErrorResponse(
            final List<ParameterValidationResult> validationResults, final WebRequest request) {
        // 入力エラーの情報を詳細情報に格納
        ArrayList<String> errorDetails = new ArrayList<>();
        for (ParameterValidationResult result : validationResults) {
            // パラメータ名に対するメッセージを取得
            String parameterName = result.getMethodParameter().getParameterName();
            String parameterLabel = null;
            if (StringUtils.hasLength(parameterName)) {
                parameterLabel = messageSource.getMessage(Objects.requireNonNull(parameterName),
                        null, request.getLocale());
            }
            if (!StringUtils.hasLength(parameterLabel)) {
                // パラメータ名がメッセージソースに登録されていない場合は、パラメータ名をそのまま使用
                parameterLabel = parameterName;
            }
            List<MessageSourceResolvable> errors = result.getResolvableErrors();
            for (MessageSourceResolvable error : errors) {
                // 各エラーのメッセージ取得
                String message = error.getDefaultMessage();
                // メッセージに{0}を含む場合は、正規表現でチェックして置換
                if (StringUtils.hasLength(message) && message.contains(PLACEHOLDER_ZERO)) {
                    message = message.replace(PLACEHOLDER_ZERO, parameterLabel);
                }
                errorDetails.add(message);
            }
        }
        String message = messageSource.getMessage(inputErrorMessageId, null, request.getLocale());
        return ErrorResponse.builder().code(inputErrorMessageId).message(message).details(errorDetails).build();
    }

    /**
     * 業務エラー発生時のエラーレスポンスを生成する {@inheritDoc}
     */
    @Override
    public ErrorResponse createBusinessErrorResponse(BusinessException e, WebRequest request) {
        // エラーレスポンスのレスポンスボディを生成
        ErrorResponseBody errorResponseBody = new ErrorResponseBody();
        errorResponseBody.setCode("biz_error_code");
        errorResponseBody.setMessage("biz_error_message");
        // エラーレスポンスの返却
        return ErrorResponse.builder().responseBody(errorResponseBody).statusCode(HttpStatus.OK)
                .build();
    }

    // omitted

    /**
     * システムエラーが発生した場合のエラーレスポンスを生成する {@inheritDoc}
     */
    @Override
    public ErrorResponse createSystemErrorResponse(SystemException e, WebRequest request) {
        // エラーレスポンスのレスポンスボディを生成
        ErrorResponseBody errorResponseBody = new ErrorResponseBody();
        errorResponseBody.setCode("sys_error_code");
        errorResponseBody.setMessage("sys_error_message");
        // エラーレスポンスの返却
        return ErrorResponse.builder()
                .responseBody(errorResponseBody).statusCode(HttpStatus.OK).build();
    }

    /**
     * 予期していないExceptionが発生した場合のエラーレスポンスを生成する {@inheritDoc}
     */
    @Override
    public ErrorResponse createUnexpectedErrorResponse(Exception e, WebRequest request) {
        // エラーレスポンスのレスポンスボディを生成
        ErrorResponseBody errorResponseBody = new ErrorResponseBody();
        errorResponseBody.setCode("unex_error_code");
        errorResponseBody.setMessage("unex_error_message");
        // エラーレスポンスの返却
        return ErrorResponse.builder()
                .responseBody(errorResponseBody)
                .statusCode(HttpStatus.INTERNAL_SERVER_ERROR)
                .build();
    }

    // omitted
}
```

#### ExtendedErrorAttributesクラスの定義

業務APはExtendedErrorAttributesクラスを作成することで、サーブレットコンテナレベルエラー（Spring MVCの処理前に発生するエラー）をハンドリングできる。ExtendedErrorAttributesクラスでgetErrorAttributesメソッドを上書き、エラーレスポンス（JSON）項目の設定を行う。

```Java
@Component
public class ExtendedErrorAttributes extends DefaultErrorAttributes {

    /**
     * エラー属性の取得<br>
     * <p>
     * getErrorAttributesメソッドを上書き、エラーレスポンス（JSON）項目の設定を行う。
     */
    @Override
    public Map<String, Object> getErrorAttributes(WebRequest webRequest,
            ErrorAttributeOptions options) {
        // デフォルトのエラー属性を取得
        Map<String, Object> errorAttributes = super.getErrorAttributes(webRequest, options);
        // カスタムエラー属性の追加
        errorAttributes.put("code", "xxx-xxx-xxx");
        errorAttributes.put("message", "xxxxx");
        return errorAttributes;
    }
}
```

JSONイメージ

ExtendedErrorAttributesを実装することで設定すべきデータ項目JSONのイメージ。

この例では、code（エラーコード）、message（エラーメッセージ）といった項目であるが、実際の外部インタフェース要件に基づく項目を実装すること。

```json
{
    "code": "xxx-xxx-xxx",
    "message": "xxxxx"
}
```

### バッチ

#### pom.xml

本機能を利用するためには、以下の依存関係の設定が必要である。

```xml
<dependencies>
    <dependency>
        <groupId>jp.or.kyoukaikenpo.kenpoapp</groupId>
        <artifactId>kenpoapp-fw-common</artifactId>
    </dependency>
    <dependency>
        <groupId>jp.or.kyoukaikenpo.kenpoapp</groupId>
        <artifactId>kenpoapp-fw-batch</artifactId>
    </dependency>
</dependencies>
```

#### Java Config

例外をハンドリングするHandlerをBean定義する。

※入力チェックを行うValidatorのBean定義は「ソフトウェアフレームワーク機能設計書_FW_J_BACKEND_05 入力チェック」を参照。

```Java
// Job層のSpring Batchの設定クラス
@Configuration
public class JobConfig {

    /**
     * SWFWが提供するバッチ用の集約例外ハンドリングクラス
     */
    @Bean
    ExceptionHandler defaultExceptionHandler(MessageSource messageSource) {
        return new DefaultExceptionHandler(
                // バリデーションエラーのメッセージIDを設定
                MessageIds.E_EX_9002,
                // 予期せぬエラーのメッセージIDを設定
                MessageIds.E_EX_9001);
    }

    /**
     * CSVファイルを読み込み、DTO(TodoRecord)にマッピングするクラス
     *
     * @param filePathName ファイルパス名
     */
    @StepScope
    @Bean
    FlatFileItemReader<TodoRecord> todoListFileReader(
            @Value("#{jobExecutionContext['input.file.name']}") String filePathName) {
        return new FlatFileItemReaderBuilder<TodoRecord>().name("todoListReader")
                .resource(new FileSystemResource(filePathName)).delimited().delimiter(",").names("todoTitle")
                .targetType(TodoRecord.class).encoding("UTF-8").build();
    }
}
```

#### 入力チェックエラーの例外スロー

BeanValidationを利用した入力ファイルのチェックにおいて、チェックNGとなった場合、javax.validation.ValidationExceptionが自動でスローされる。しかし、入力ファイルの何行目でエラーになったかをログ出力するためには、ValidationExceptionを一度キャッチしエラー発生した行番号を取得してログ出力した後にリスローしなければならない。

また、通常、集約例外ハンドリング機能により、個別にエラー処理を実装する必要はない。

【Recordクラス】

```Java
import org.hibernate.validator.constraints.NotBlank;
import jp.or.kyoukaikenpo.kenpoapp.fw.common.validation.MaxStringLength;

@Data
public class TodoRecord implements ItemCountAware {

    private int count;

    @NotBlank
    private String todoTitle;

    @Override
    public void setItemCount(int count) {
        this.count = count;
    }
}
```

【Job側の例外処理】

ここではタスクレットモデルでの実装例を示すが、チャンクモデルでも同様である。

「ソフトウェアフレームワーク機能設計書_FW_J_BACKEND_05 入力チェック」または[TERASOLUNA Batch Frameworkのドキュメント](https://terasoluna-batch.github.io/guideline/current/ja/Ch06_InputValidation.html#Ch06_InputValidation_Overview_Category)も併せて参考にするとよい。

```Java
@StepScope
@Component
@Slf4j
@RequiredArgsConstructor
public class Job001Tasklet implements Tasklet {

    private static final ApplicationLogger appLogger = LoggerFactory.getApplicationLogger(log);

    private final FlatFileItemReader<TodoRecord> todoListFileReader;

    // 単項目チェック用のValidator
    private final Validator<TodoRecord> validator;

    private final Validator<TodoRecord> todoRecordSpringValidator;

    // omitted

    @Override
    public RepeatStatus execute(StepContribution contribution, ChunkContext chunkContext) throws Exception {
        // omitted

        TodoRecord item;
        try {
            todoListFileReader.open(executionContext);
            while ((item = todoListFileReader.read()) != null) {
                try {
                    validator.validate(item); // 単項目チェック
                    todoRecordSpringValidator.validate(item); // 相関項目チェック
                } catch (ValidationException e) {
                    // レコードの行番号を指定してログを出力しリスロー
                    appLogger.warn(MessageIds.W_EX_2001, e, inputFileName, item.getCount());
                    throw e;
                }
                // omitted
            }
        } finally {
            todoListFileReader.close();
        }
        return RepeatStatus.FINISHED;
    }
}
```

#### システム例外のスロー

実装上で発生してはいけない箇所でのエラーを検知した場合、業務APはエラーをキャッチしシステム例外クラスのSystemExceptionに置き換えるように実装する。

```Java
@Component
public class SampleSharedService {

    // omitted

    public void process() {
        try {
            // omitted
        } catch (Exception e) {
            throw new SystemException(String); // メッセージIDを指定
            throw new SystemException(String, Object[]); // メッセージID、エラー引数を指定
            throw new SystemException(Throwable, String, Object[]); // Exception、メッセージID、エラー引数を指定
        }
    }
}
```

#### JobConfigの定義時のJobExecutionListenerの設定

エラーハンドリング機能は、DefaultJobExecutionListenerをJobのListenerに設定することで有効化されるので、JobConfig実装時には忘れずに設定すること。

```Java
@Configuration
@RequiredArgsConstructor
public class SampleJobConfig {

    private static final String JOB_NAME = "sampleJob";

    // コンストラクタインジェクションによるDI
    private final JobRepository jobRepository;
    private final JobExecutionListener defaultJobExecutionListener;

    // omitted

    @Bean
    public Job sampleJob() {
        return new JobBuilder(JOB_NAME, jobRepository)
                .listener(defaultJobExecutionListener)
                .start(sampleStep()).build();
    }

    // Omitted
}
```

#### ExceptionHandlerのカスタム実装

通常は、本機能が提供する、DefaultExceptionHandlerクラスを使用するので、ExceptionHandlerの実装は必要ない。

業務個別にエラーハンドリングのカスタマイズが必要な場合、ExceptionHandlerインタフェースを実装する。

以下に例を示す。

```Java
@Slf4j
public class SampleExceptionHandler implements ExceptionHandler {

    private static final MonitoringLogger monitoringLogger = LoggerFactory.getMonitoringLogger(log);

    // omitted

    @Override
    public void handler(final JobExecution jobExecution) {

        // 例外の有無チェック
        List<Throwable> exceptions = jobExecution.getAllFailureExceptions();

        if (exceptions.isEmpty()) {
            return;
        }

        // 例外を判別してログ出力
        for (Throwable th : exceptions) {
            if (th instanceof JsonMappingException error) {
                monitoringLogger.error("メッセージID", error);
            } else if (th instanceof JsonParseException error) {
                monitoringLogger.error("メッセージID", error);
            }
            // omitted
        }
    }
}
```

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

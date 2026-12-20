# ソフトウェアフレームワーク機能設計書（FW_S_WEBFRONT_11：集約例外ハンドリング（フロントエンド））

## 機能概要

### 概要

サーバ側からクライアントへのレスポンスに含まれるエラー情報に含まれるメッセージIDおよびエラーメッセージ、または、クライアント側で業務が指定したメッセージIDに紐づくエラーメッセージを共通エラー画面に遷移し、表示する。

#### エラー一覧

本システムが扱うエラーの定義を以下に示す。

| # | エラーの種類 | 概要 |
| --- | --- | --- |
| 1 | 入力エラー | 入力チェックのエラー。<br>ユーザの再入力により業務再実行可能。 |
| 2 | 警告エラー | 個別の業務の設計範囲外のエラーではあるが、ユーザの画面操作によりシステムの正常ルートへの復帰が可能。<br>（例）<br>・アップロードするファイルサイズの上限値の超過<br>・不正なURLの指定のエラー<br>・API認可エラー |
| 3 | 業務エラー | 業務ロジックチェック（入力チェックではチェックできない、DBの外部のデータと突き合わせる必要があるチェック）のエラー。エラー発生後はユーザの画面操作によりシステムの正常ルートへの復帰が可能。<br>（例）<br>・商品を注文する際の在庫切れエラー<br>・データの同時更新に起因して発生する排他制御エラー<br>・データの同時登録に起因して発生する一意制約違反エラー |
| 4 | システムエラー<br>（業務ロジックチェック時） | 業務ロジックチェック時にデータ不整合等エラーが発生し、システムの正常稼働時にも業務上起こりえる異常事態が発生した場合の復旧できないエラー。<br>（例）<br>・システム運用で設定したマスタデータの不備によるデータ不整合 |
| 5 | システムエラー<br>（想定外のエラー） | 業務設計の想定範囲外の異常事態が発生し、以後の処理には復帰できない致命的なエラー。<br>（例）<br>・DB接続エラーや外部システムとの連携エラー<br>・コンテナAP（Java仮想マシン）等のメモリ不足エラー。 |

#### 各エラーに対する例外

前述の各エラーに対応する、クライアントAPで例外を扱うための、TypeScriptのErrorクラスとの対応関係を以下に整理する。
また、業務エラーに対するビジネス例外、システムエラーに対するシステム例外は、TypeScriptの標準機能で提供されないため、本機能で専用のErrorクラスを提供する必要がある。

| エラーの種類 | 概要 |
| --- | --- |
| 入力エラー<br>（クライアント） | 例外は発生しない。<br>「FW_S_WEBFRONT_05_入力チェック（フロントエンド）」のソフトウェアフレームワーク機能による入力エラー判定によりハンドリングする。詳細は、当該ソフトウェアフレームワーク機能設計書を参照のこと。 |
| 業務エラー <br>（BusinessError）| クライアントAPに閉じた処理においてビジネスルールの違反を検知したことによる例外、サーバAP処理での入力エラー、ビジネスルールの違反を検知したことによる例外。 |
| 警告エラー <br>（OtherError）| 不正なURLの指定、API認可エラー等、フレームワークがサーバAPへのリクエスト内容の不正を検知したことを通知する例外。 |
| システムエラー<br>（SystemError）  | クライアントAPまたはサーバAPで、システムが正常稼働している時に、発生してはいけない状態を検知したことを通知する例外。 |
| システムエラー<br>(上記以外のErrorクラス) | クライアントAPまたはサーバAPで、システム（アプリケーション）全体に影響を及ぼす、致命的な問題が発生していることを通知する例外。 |

#### 各エラーのハンドリング方法

オンライン処理時、エラーが発生した場合は、エラーの種類ごとにシステム共通のエラーハンドリング処理を実施する必要がある。

本機能は、サーバ側でのエラーハンドリングは「FW_J_ONLINE_06_集約例外ハンドリング（オンライン）」機能で実施し、以下を実施する仕組みを提供する必要がある。

| # | エラーの種類 | エラーハンドリング方法 |
| --- | --- | --- |
| 1 | 入力エラー<br>（クライアント） | クライアント処理を中断する。業務が指定したエラーメッセージを当該入力画面に表示する。 |
| 2 | 入力エラー<br>（サーバ） | サーバ処理を中断しエラー応答を返却する。サーバ側からクライアントへのレスポンスに含まれるエラー情報をもとにエラーメッセージを当該入力画面に表示する。 |
| 3 | 業務エラー | サーバ処理を中断しエラー応答を返却する。サーバ側からクライアントへのレスポンスに含まれるエラー情報に含まれるメッセージIDおよびエラーメッセージを当該入力画面に表示する。<br>クライントに閉じた処理内での業務エラーがあれば、同様に、業務が指定したメッセージIDおよびエラーメッセージを当該入力画面に表示する。 |
| 4 | 警告エラー | サーバ処理を中断しエラー応答を返却する。サーバ側からクライアントへのレスポンスに含まれるエラー情報に含まれるメッセージIDおよびエラーメッセージ、または、クライアント側で業務が指定したメッセージIDに紐づくエラーメッセージを共通エラー画面に遷移し、表示する。<br>クライントに閉じた処理内での業務エラーがあれば、同様に、業務が指定したメッセージIDおよびエラーメッセージを共通エラー画面に遷移し、表示する。 |
| 5 | システムエラー | サーバ処理を中断しエラー応答を返却する。サーバ側からクライアントへのレスポンスに含まれるエラー情報に含まれるメッセージIDおよびエラーメッセージ、または、クライアント側で業務が指定したメッセージIDに紐づくエラーメッセージを共通エラー画面に遷移し、表示する。<br>クライントに閉じた処理内での業務エラーがあれば、同様に、業務が指定したメッセージIDおよびエラーメッセージを共通エラー画面に遷移し、表示する。 |

このうち、入力エラー（クライアント）は、「FW_S_WEBFRONT_05 入力チェック（フロントエンド）」機能を利用して実施する。

また、クライアントAPに閉じた処理での業務エラー時は、判定条件やBusinessErrorによる例外等から各画面でハンドリングして、画面共通部品を用いてバナーの表示等を実施する。

サーバAPで発生した入力エラー、業務エラー時は、「FW_S_WEBFRONT_08_AJAXクライアント」機能と連携しサーバからのエラーレスポンスの内容からクライアントAPでBusinessErrorに変換しスローすることで、各画面でエラーハンドリングし、画面共通部品を用いてバナーの表示等を実施することができる。

サーバAPで発生した、警告エラー時、システムエラー時は、「FW_S_WEBFRONT_08_AJAXクライアント」機能と連携しサーバからのエラーレスポンスの内容からOtherErrorやSystemErrorなどに変換しスローすることで、「FW_S_WEBFRONT_13_ロギング(フロントエンド)」機能による開発時用のログ出力や、「FW_S_WEBFRONT_06_画面遷移制御」機能を利用した共通エラー画面への遷移といった共通的な処理、集約的に例外ハンドリングするよう機能提供する。

### API一覧

#### 例外クラス

本機能の提供にあたり、業務エラーに対するビジネス例外、システムエラーに対するシステム例外等は、TypeScriptの標準機能で提供されないため、システム共通の例外クラスを提供する。APIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 業務エラー | BusinessError | 業務エラーを表すクラス。 |
| システムエラー | SystemError | システムエラーを表すクラス。 |
| その他エラー（警告エラー） | OtherError | その他エラー（警告エラー）を表すクラス。 |
| 認証エラー | AuthenticationError | 認証エラーを表すクラス。<br>その他エラーの一種でOtherErrorを継承する。 |
| 認可エラー | AuthorizationError | 認可エラーを表すクラス。<br>警告エラーの一種でOtherErrorを継承する。 |
| 同時ログイン制御エラー | ConflictError | 同時ログイン制御エラーを表すクラス。<br>その他エラーの一種でOtherErrorを継承する。 |

#### 例外ハンドリングモジュール

また、本機能では、エラーの種類に応じたログの出力や、警告エラーやシステムエラー時のエラー画面遷移等、システム共通のエラーハンドリング処理の実装を支援する以下のAPIも提供する。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| エラーバウンダリコンポーネント | ErrorBoundary | Reactコンポーネントツリー内で発生する未処理エラーをキャッチし、カスタマイズ可能な処理を行う。 |
| グローバルエラーハンドラー初期化関数 | setupGlobalErrorHandler | ブラウザのグローバルエラー、Promise の未処理エラー等をキャッチし、カスタマイズ可能な処理を行うためのハンドラーを設定する。 |
| グローバルエラーストア | useGlobalErrorStore | 集約例外ハンドリングでキャッチしたエラーを格納するためのZustandストアを取得するカスタムフック。 |

注1：　非同期処理の結果をコールバックで実装する組み込みのオブジェクト<https://developer.mozilla.org/ja/docs/Web/JavaScript/Reference/Global_Objects/Promise>

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| react | ErrorBoundaryコンポーネントを使用し、Reactコンポーネントツリー内でのグローバルなエラーハンドラーを実装する。<br><a href="https://react.dev/reference/react/Component#catching-rendering-errors-with-an-error-boundary">ReactのError Boundaryのドキュメント</a> |
| zustand | Reactアプリケーションの状態管理ライブラリ。軽量でシンプルなAPIを提供する。<br><a href="https://zustand-demo.pmnd.rs/">Zustandのドキュメント</a> |
| react-router-dom | Reactでのルーティングを提供するライブラリ。<br><a href="https://reactrouter.com/">React Routerのドキュメント</a> |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。
```mermaid
classDiagram
    direction LR

    namespace exceptionパッケージ {
        class CodableError
        class BusinessError
        class SystemError
        class OtherError
        class AuthenticationError
        class AuthorizationError
        class ConflictError
    }

    namespace exceptionhandlerパッケージ {
        class ErrorBoundary
        class setupGlobalErrorHandler
        class useGlobalErrorStore
    }

    namespace 業務AP {
        class customGlobalErrorHandler
    }

    %% exceptionパッケージ：継承関係
    CodableError <|-- BusinessError
    CodableError <|-- SystemError
    CodableError <|-- OtherError

    OtherError <|-- AuthenticationError
    OtherError <|-- AuthorizationError
    OtherError <|-- ConflictError

    %% exceptionhandlerパッケージ：依存関係
    ErrorBoundary ..> useGlobalErrorStore : 使用
    setupGlobalErrorHandler ..> useGlobalErrorStore : 使用

    %% 業務APへの呼び出し関係
    ErrorBoundary ..> customGlobalErrorHandler : 呼び出し
    setupGlobalErrorHandler ..> customGlobalErrorHandler : 呼び出し
```
- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| exception | CodableError | 全ての例外クラスの基底となる例外クラス。 |
| exception | BusinessError | クライアントAPにおける業務エラーを表す例外クラス。 |
| exception | SystemError | クライアントAPにおけるシステムエラーを表す例外クラス。 |
| exception | OtherError | クライアントAPにおける警告エラー（その他のエラー）を表す例外クラス。 |
| exception | AuthenticationError | サーバの認証処理でのエラーを表す例外クラス。 |
| exception | AuthorizationError | サーバのAPI認可処理でのエラーを表す例外クラス。 |
| exception | ConflictError | サーバの認証処理での同時ログイン制御エラーを表す例外クラス。 |
| exeptionhandler | ErrorBoundary | Reactコンポーネントツリー内で発生する未処理エラーをキャッチするコンポーネント。 |
| exeptionhandler | setupGlobalErrorHandler | ブラウザレベルのグローバルエラーハンドラーを設定する関数。 |
| exeptionhandler | useGlobalErrorStore | 共通のエラー画面へ遷移する際に、画面に表示するエラーコードやエラーメッセージといったエラー情報の受け渡しを実現するZustandストアを取得するカスタムフック。 |

### 実現方式

#### 集約例外ハンドリングの流れ

```mermaid
flowchart LR

    %% 通常処理
    VIEW["対象画面のComponent"]
    SERVICE["Service"]
    REPO["Repository"]

    subgraph HTTP["AJAXクライアント機能"]
        ERR_HANDLER["DefaultHttpClient<br/>ErrorHandler<br/>クラス"]
    end

    SERVER["サーバAP"]

    %% 正常フロー
    VIEW -->|呼び出し| SERVICE
    SERVICE -->|呼び出し| REPO
    REPO -->|HTTP通信| ERR_HANDLER
    ERR_HANDLER -->|リクエスト| SERVER

    %% 例外処理（サーバエラー）
    SERVER -->|HTTPステータスコード<br/>エラーレスポンス| ERR_HANDLER
    ERR_HANDLER -->|例外スロー| REPO
    REPO -->|例外伝播| SERVICE
    SERVICE -->|例外伝播| VIEW

    %% 業務エラーの個別ハンドリング
    BANNER["画面のバナーに<br/>エラーメッセージ表示"]
    VIEW -->|例外キャッチ| BANNER

    %% 集約例外ハンドリング機能
    subgraph EXCEPTION_HANDLER["集約例外ハンドリング機能"]
        direction TB
        ERROR_BOUNDARY["ErrorBoundary"]
        GLOBAL_HANDLER["setupGlobalErrorHandler"]
        ERROR_STORE["useGlobalErrorStore<br/>（Zustandストア）"]
        
        ERROR_BOUNDARY -->|エラー格納| ERROR_STORE
        GLOBAL_HANDLER -->|エラー格納| ERROR_STORE
    end

    %% 警告エラー・システムエラーの集約ハンドリング
    VIEW -->|例外キャッチ<br/>（対象Componentでキャッチされなかった全て）| ERROR_BOUNDARY
    
    %% グローバルエラーハンドリング（ブラウザレベル）
    GLOBAL_HANDLER -.->|window.onerror<br/>unhandledrejection<br/>監視| VIEW
    
    %% エラー画面遷移
    ERROR_VIEW["専用エラー画面のComponent"]
    ERROR_MESSAGE["エラーメッセージを表示"]
    
    ERROR_STORE -->|エラー情報取得| ERROR_VIEW
    ERROR_VIEW -->|表示| ERROR_MESSAGE

    %% ログ出力
    LOG["ロギング機能<br/>（コンソール出力）"]
    ERROR_BOUNDARY -.->|開発環境のみ| LOG
    GLOBAL_HANDLER -.->|開発環境のみ| LOG

    %% スタイル
    classDef normal fill:#ffffff,stroke:#333333,color:#333333
    classDef handler fill:#d9d9d9,stroke:#333333,color:#333333
    classDef message fill:#4472c4,stroke:#24446e,color:#ffffff
    classDef store fill:#fff2cc,stroke:#d6b656,color:#333333
    classDef log fill:#e2efda,stroke:#a8d08d,color:#333333

    class VIEW,SERVICE,REPO,SERVER,ERROR_VIEW normal
    class ERR_HANDLER,ERROR_BOUNDARY,GLOBAL_HANDLER handler
    class BANNER,ERROR_MESSAGE message
    class ERROR_STORE store
    class LOG log

    style HTTP fill:#ffffff,stroke:#333333,stroke-width:1px
    style EXCEPTION_HANDLER fill:#f4f4f4,stroke:#666666,stroke-width:2px
```
- サーバ処理の例外発生時のレスポンス返却

  - サーバでエラーが発生した場合、「FW_J_BACKEND_06_集約例外ハンドリング（オンライン）機能」を利用し、発生した例外に応じたレスポンスをクライアントに返却する。

- クライアント処理の例外のスロー

  - サーバ側からエラーレスポンスを受け取ると、「FW_S_WEBFRONT_08_AJAXクライアント」機能と連携しサーバからのエラーレスポンスの内容に応じて例外を作成しスローする。

    - サーバ側での入力エラーや業務エラーの場合は、個別の処理でキャッチし、入力画面のバナー表示（共通部品で作成するもの）に、メッセージID（エラーコード）やエラーメッセージを表示する。

  - クライアントに閉じた処理でも、ReferenceErrorなどの例外発生時に例外をスローする。

    - クライアントでの業務エラーであれば個別の処理でキャッチし、入力画面のバナー表示（共通部品で作成するもの）に、メッセージID（エラーコード）やエラーメッセージを表示する。

  - 個別の処理で、その例外を処理しなかった場合、集約例外ハンドリングの機能で後続の処理へ進む。

- ログの出力

  - 警告エラーやシステムエラー等、個別の画面でハンドリングされなかった例外は、「FW_S_WEBFRONT_13_ロギング(フロントエンド)機能」を利用し、開発時に解析しやすいようログを出力する。ログはロギング(フロントエンド)機能により開発環境でのみ出力され、それ以外の環境では出力されない。

- 共通エラー画面遷移

  - 警告エラーやシステムエラー等、個別の画面でハンドリングされなかった例外は「FW_S_WEBFRONT_06_画面遷移制御」を使用しエラー画面への遷移や、「FW_S_WEBFRONT_12_メッセージ管理（フロントエンド）機能」を使用したエラーメッセージの取得を実施し、画面表示を実施する。

#### 例外クラス


| 例外クラス | 説明 |
|---|---|
| CodableError | 全ての例外クラスの基底となる例外。システム全体でエラーコードやメッセージを統制して管理するため、主に、サーバAP側でのエラーレスポンスを受け取りメッセージID（エラーコード）および、メッセージを、Errorオブジェクトに格納できるようにする。これにより、画面へのエラーコードやエラーメッセージの表示を可能にする。<br>本クラスはエラーの種別の意味をもたないため、継承して使用する。インスタンス化しないよう抽象クラスとしている。 |
| BusinessError | クライアントAPにおける業務エラーを表す例外クラス。CodableErrorを継承することで、メッセージID（エラーコード）および、メッセージを渡せるようにする。 |
| SystemError | クライアントAPにおけるシステムエラーを表す例外クラス。CodableErrorを継承することで、メッセージID（エラーコード）および、メッセージを渡せるようにする。 |
| OtherError | クライアントAPにおける警告エラー（その他のエラー）を表す例外クラス。CodableErrorを継承することで、メッセージID（エラーコード）および、メッセージを渡せるようにする。 |
| AuthenticationError | サーバの認証処理でのエラーを表す例外クラス。業務エラーの一種であるが、エラーハンドリングでエラーの種類を区別しcatchできるようOtherErrorを継承している。<br>本エラーは「FW_J_BACKEND_15_ユーザ管理/認証/認可」機能から返却される。<br>認証エラーは、ログイン処理時にエラーが返却されるケースと、一定時間システムにアクセスせずセッションタイムアウトにより未ログイン状態になった場合もこのケースのエラーとなる。 |
| AuthorizationError | サーバのAPI認可処理でのエラーを表す例外クラス。警告エラーの一種であるが、エラーハンドリングでエラーの種類を区別しcatchできるようOtherErrorを継承している。<br>本エラーは「FW_J_BACKEND_15_ユーザ管理/認証/認可」機能から返却される。 |
| ConflictError | サーバの同時ログイン制御処理でのエラーを表す例外クラス。警告エラーの一種であるが、エラーハンドリングでエラーの種類を区別しcatchできるようOtherErrorを継承している。<br>本エラーは「FW_J_BACKEND_15_ユーザ管理/認証/認可」機能から返却される。 |

#### 例外ハンドリングモジュール

##### ErrorBoundary
- Reactの[ErrorBoundary](https://ja.react.dev/reference/react/Component#catching-rendering-errors-with-an-error-boundary)を利用し、業務開発者が容易に集約例外ハンドリングの機能を追加できるコンポーネントを提供する。
- ErrorBoundaryのプロパティとして、業務開発者は、要件に応じたエラー処理を指定できるようにする。
- ErrorBoundaryは、Reactコンポーネントツリー内で発生するレンダリングエラーやライフサイクルメソッド内のエラーをキャッチする。

##### setupGlobalErrorHandler
- ブラウザレベルのグローバルエラーをハンドリングする仕組みを設定する関数。ReactのErrorBoundaryでは捕捉できない、イベントハンドラ内のエラーや非同期処理のエラーを集約的にハンドリングする。
- 本関数により、クライアントAPで発生するエラーを集約的にハンドリング可能な箇所として、以下があり、それぞれ掌握するエラーの範囲が異なるため、全ての箇所をハンドリングする。これにより、全てのエラーを漏れなく集約例外ハンドリングする。

  | エラーハンドリング方式 | 説明 |
  |---|---|
  | ErrorBoundary（React Error Boundary） | Reactコンポーネントツリー内で発生する未処理エラーをハンドリングする。 |
  | window.addEventListener('error') | [Window:errorイベント](https://developer.mozilla.org/ja/docs/Web/API/Window/error_event)をハンドリングする。<br>Reactアプリケーションの管理外で発生する未処理のエラーがある場合にハンドリングする。 |
  | window.addEventListener('unhandledrejection') | [Window:unhandledrejectionイベント](https://developer.mozilla.org/ja/docs/Web/API/Window/unhandledrejection_event)をハンドリングする。<br>Reactアプリケーションの管理外で発生する非同期処理（Promise）での未処理の拒否（reject）がある場合にハンドリングする。 |

##### useGlobalErrorStore
- 共通のエラー画面へ遷移する際に、画面に表示するエラーコードやエラーメッセージといったエラー情報の受け渡しを実現するため、Zustandを利用し、エラー情報を格納するためのストアを取得するカスタムフックを提供する。

## 機能詳細

### API仕様

#### 例外クラス
#### CodableErrorクラス
抽象（abstract）クラスとして定義され、全ての例外クラスの基底となる。

######  事前条件

なし。

######  入力情報

| 論理項目名       | 物理項目名 | データ型   | 備考     |
| --- | --- | --- | --- |
| エラーコード     | code       | string     |          |
| エラーメッセージ | message    | string     |          |
| エラー詳細       | details    | string\[\] | 省略可能 |
| エラーチェイン   | cause      | unknown    | 省略可能 |

######  出力情報

なし

###### 処理ロジック
1. コンストラクタ

    引数として受け取ったエラーコード、エラーメッセージ、エラー詳細、エラーチェインをプロパティに設定する。

#### BusinessErrorクラス
業務エラーを表すクラス。CodableErrorクラスを継承。

#### SystemErrorクラス
システムエラーを表すクラス。CodableErrorクラスを継承。

#### OtherErrorクラス
その他エラー（警告エラー）を表すクラス。CodableErrorクラスを継承。

#### AuthenticationErrorクラス
認証エラーを表すクラス。OtherErrorクラスを継承。

#### AuthorizationErrorクラス
認可エラーを表すクラス。OtherErrorクラスを継承。

#### ConflictErrorクラス
サーバの同時ログイン制御処理でのエラーを表す例外クラス。OtherErrorクラスを継承。

#### 例外ハンドリングモジュール

#### ErrorBoundary

クライアントアプリケーションのReactコンポーネントツリー内で発生するエラーを一元処理するためのコンポーネント。Reactコンポーネントのレンダリング中のエラーをキャッチし、カスタマイズ可能な処理を行う。

##### componentDidCatchメソッド

Reactコンポーネントツリー内で発生したエラーをキャッチし、handler関数を呼び出す。

###### 事前条件

なし。

###### 入力情報（Props）

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 子要素 | children | React.ReactNode | ErrorBoundaryでラップされるコンポーネント |
| カスタムエラーハンドラー | onError | (*error*: Error, *errorInfo*: React.ErrorInfo) =\> void | 省略可能 |
| フォールバックUI | fallback | React.ReactNode | 省略可能。エラー発生時に表示するUI |

###### 出力情報

なし。

###### 処理ロジック

1. エラーのキャッチ

    Reactコンポーネントツリー内で発生した未処理エラーをcomponentDidCatchメソッドでキャッチする。

2. ログの出力

    開発環境のみエラーをコンソールに出力する。

3. Zustandストアへの登録

    ZustandストアであるglobalErrorStoreへエラーを登録する。エラーが基底クラスであるCodableErrorを満たしているか判定し、満たしていない場合は想定外エラーのエラーコードを利用して新たにSystemErrorを作成して登録する。

4. カスタムエラーハンドラーの実行

    業務APから引数として受け取ったカスタムエラーハンドラーを実行する。

5. フォールバックUIの表示

    エラー発生時にfallback propで指定されたUIを表示する。未指定の場合はデフォルトのエラーメッセージを表示する。

#### setupGlobalErrorHandler

ブラウザのグローバルエラーをハンドリングする仕組みを設定する関数。

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| カスタムグローバルエラーハンドラー | customGlobalErrorHandler | (*err*: unknown) =\> void |  |
| 想定外エラーコード | unexpectedErrorCode | string |  |

###### 出力情報

クリーンアップ関数（登録したイベントリスナーを削除する関数）

###### 処理ロジック

1. ブラウザのグローバルエラーリスナーの登録

    window.addEventListener('error')とwindow.addEventListener('unhandledrejection')を設定し、未処理のブラウザのグローバルエラーとPromiseエラーをキャッチし、handler関数を呼び出す。

2. handler関数

    window.addEventListenerから呼び出され、ログ出力、Zustandストアへの登録、カスタムハンドラーの実行などを行う。

    1. エラーのログ出力：開発環境のみエラーをコンソールに出力する。
    2. Zustandストアへの登録：ZustandストアであるglobalErrorStoreへエラーを登録する。
    3. カスタムグローバルエラーハンドラーの実行：業務APから引数として受け取ったカスタムグローバルエラーハンドラー実行する。

#### useGlobalErrorStore

集約例外ハンドリングでキャッチしたエラーを格納するためのZustandストアを取得するカスタムフック。

##### 事前条件

なし。

##### 入力情報

なし。

##### 出力情報

以下のプロパティ、メソッドを持つZustandストアを返却する。

| プロパティ/メソッド名（論理） | プロパティ/メソッド名（物理） | 説明 |
| --- | --- | --- |
| エラープロパティ | error | CodableError型のエラーを格納する。初期値はnull。 |
| セットエラーメソッド | setError | CodableError型のエラーを引数として受け取り、エラープロパティに設定する。 |
| リセットメソッド | reset | エラープロパティを初期化する。 |

##### 処理ロジック

1. 集約例外ハンドリングのエラーストアの取得

    集約例外ハンドリングのエラーストアのZustandストアを返却する。

### プロパティ／環境変数

なし。

## 利用例

### クライアントAPに閉じた処理での例外スロー

クライアントAPに閉じた処理ロジックでの例外をスローしたい場合の実装例を以下に示す。

```typescript
export class SampleService {
  // ...

  export const execute = async ( … ) => {
    if (…) {
      // (1)
      throw new BusinessError('w.A01.8001', Message.getMessage('w.A01.8001'))
    }
  }
}
```

以下では、BusinessErrorをスローする例を示す。

1)  BusinessErrorを作成しスローする。BusinessErrorのコンストラクタの引数としてエラーに応じたメッセージID（エラーコード）、メッセージIDに対応するメッセージを「FW_S_WEBFRONT_12_メッセージ管理（フロントエンド）」機能を利用して引き渡す。

### サーバエラー時の例外スロー

基本的には「FW_S_WEBFRONT_08_AJAXクライアント」機能のデフォルトのエラーハンドラーと集約例外ハンドリングの機能（DefaultHttpClientErrorHandler）を使用することで、サーバのエラーレスポンスの内容をもとに、上位の呼び出し元へ例外をスローされるため、業務開発者が通常、サーバで発生したエラーの例外をスローすることはない。

なお、業務独自でエラーハンドリングをしたい場合は、DefaultHttpClientErrorHandler を継承するか、HttpClientErrorHandlerインタフェースを直接実装して、カスタムエラーハンドラーを定義し、HttpClientのコンストラクタで渡すことで適用することができる。

詳細は、「FW_S_WEBFRONT_08_AJAXクライアント」のソフトウェアフレームワーク機能設計書を参照すること。

### 業務エラーのハンドリング

業務エラーは、処理対象の画面で、画面共通部品を用いてバナーの表示等を実施するため、通常、対象画面で、BusinessErrorをハンドリングする。

なお、認証エラー（AuthenticationError）は、警告エラー（OtherError）の一種であるため、BusinessErrorのcatch句ではハンドリング対象にならない。

認証エラーは、通常の処理ではセッションタイムアウトによる認証エラーがほとんどであるためキャッチする必要はないが、ログイン画面での処理時の認証エラーは、当該ログイン画面のバナーに表示する必要があるため、個別にAuthenticationErrorもキャッチすること。

```typescript
import { Message } from 'yysk-webfront-fw'
import { useState } from 'react'

const SampleComponent: React.FC = () => {
  const [bannerMessage, setBannerMessage] = useState<string>('')

  const onSubmit = async () => {
    try {
      // xxx情報の登録処理
      await xxxService.create(…)
      // 登録成功時の処理
      // ...
    } catch (error) {
      // (1)
      if (error instanceof BusinessError) {
        setBannerMessage(Message.getMessage('w.A01.8001'))
        return
      }
      // (2)
      throw error
    }
  }

  return (
    // JSX
  )
}
```

1)  業務エラー発生時のメッセージ（警告メッセージ）を取得し、画面共通部品で提供されるバナーメッセージを設定する。ここではあくまで例であり、実際のバナーの画面共通部品の実装に応じた設定を行うこと。

2)  業務エラー以外のエラー（警告エラーやシステムエラー）の場合には、上位へスローすることで、集約例外ハンドリングに処理を任せる。

ただし、ログイン画面での処理時の認証エラーは、当該ログイン画面のバナーに表示する必要があるため、個別にAuthenticationErrorもキャッチすること。

### 警告エラー、システムエラーのハンドリング

不正なURL指定や認証エラー（セッションタイムアウト時）、API認可エラー等の警告エラーや、システムエラーは、共通のエラー画面へ遷移することが想定されるので、集約的に例外ハンドリングする処理を実装する。

#### エラーページの実装

API認可エラーやシステムエラー等のエラーの種類に応じた、専用のエラーページへ画面遷移する処理を実装する。

「FW_S_WEBFRONT_01_ページ生成」機能（React等）により、エラーページの画面を実装する。

共通のエラー画面へ遷移する際に、画面に表示するエラーコードやエラーメッセージといったエラー情報の受け渡しには、本機能のグローバルエラーストアを利用する必要がある。

なお、並行処理時など、エラーが2回発生して同じ画面に遷移する場合、React Routerには同じルートへの不要な遷移を防ぐ仕様により、2回目以降の遷移は行われない。

そのため、ReactのライフサイクルフックであるuseEffectフックが実行されずコンポーネントを再度マウントしないため、ストアの更新が画面に反映されない可能性がある。

その場合は、[Zustand公式のドキュメント](https://zustand-demo.pmnd.rs/)を参照し、subscribeなどを用いて、ストアの状態監視の実装を検討すること。

以下に、システムエラー用のエラーページの実装例を示す。

```typescript
import { useEffect, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { useGlobalErrorStore } from 'yysk-webfront-fw'

const SystemErrorPage: React.FC = () => {
  const globalErrorStore = useGlobalErrorStore()
  const navigate = useNavigate()

  // エラーコード
  const [errorCode, setErrorCode] = useState<string>('')
  // エラーメッセージ
  const [errorMessage, setErrorMessage] = useState<string>('')

  // ホームへ戻るボタンのクリックイベント
  const onBackToDashboardButtonClick = () => {
    navigate('/dashboard')
  }

  useEffect(() => {
    // (1)
    const error = globalErrorStore.error
    setErrorCode(error?.code ?? '')
    setErrorMessage(error?.message ?? '')
  }, [])

  return (
    <>
      <HeaderArea title="システムエラー"></HeaderArea>
      <div className="flex items-start justify-center min-h-screen pt-16">
        <div className="text-center">
          <h1 className="text-2xl leading-relaxed">{errorCode}</h1>
          <h1 className="text-2xl leading-relaxed">{errorMessage}</h1>
          <p className="leading-loose">管理者にお問い合わせください。</p>
          {/* ボタンにクリックイベントを設定 */}
          <Button
            text="ホームへ戻る"
            variant="text"
            type="button"
            onClick={onBackToDashboardButtonClick}
            className="mt-4"
          />
        </div>
      </div>
    </>
  )
}
```

（省略）

1)  本機能のグローバルエラーストアからエラーコードやエラーメッセージを取得し、Reactの状態管理機能により画面に表示する。

#### カスタマイズしたグローバルエラーハンドラーの実装

エラーの種類に応じて、業務側で定義したエラーページへ画面遷移するなど、業務AP側でカスタマイズするグローバルエラーハンドラーを実装する。このエラーハンドラーを集約例外ハンドリング機能の設定時に渡すことで実行可能となる。

なお、「FW_S_WEBFRONT_06_画面遷移制御」機能（React Router）により、エラー画面のルーティング定義しておくこと。

```typescript
import { useNavigate } from 'react-router-dom'

// (1)
export function customGlobalErrorHandler(err: unknown): void {
  const navigate = useNavigate()
  
  // (2)
  if (err instanceof AuthorizationError) {
    navigate('/authorization-error')
  } else {
    navigate('/error')
  }
}
```

1)  集約例外ハンドリング機能で実行するための、カスタマイズしたエラーハンドリング処理を実装する。

2)  この実装例では、認可エラーの場合に認可エラーページに遷移し、その他のエラー（システムエラー）は、共通のエラーページに遷移させる。

#### App.tsxの実装例

集約例外ハンドリング処理を有効にするため、App.tsxにて設定する必要がある。

```typescript
import { useEffect } from 'react'
import { BrowserRouter } from 'react-router-dom'
import { ErrorBoundary, setupGlobalErrorHandler } from 'yysk-webfront-fw'
import { customGlobalErrorHandler } from './errorHandlers'
import { CommonMessageId } from './constants'

const App: React.FC = () => {
  useEffect(() => {
    // (2)
    const cleanup = setupGlobalErrorHandler({
      customGlobalErrorHandler,
      unexpectedErrorCode: CommonMessageId.E_XXXX99_9999
    })
    
    return cleanup
  }, [])

  return (
    // (1)
    <ErrorBoundary
      onError={customGlobalErrorHandler}
      fallback={<div>エラーが発生しました</div>}
    >
      <BrowserRouter>
        {/* アプリケーションのルート */}
      </BrowserRouter>
    </ErrorBoundary>
  )
}

export default App
```

1)  ErrorBoundaryコンポーネントでアプリケーション全体をラップする。onErrorプロパティにカスタムエラーハンドラーを、fallbackプロパティにエラー発生時の代替UIを指定する。

2)  setupGlobalErrorHandler関数を呼び出し、ブラウザのグローバルエラーハンドラーを設定する。引数として、カスタマイズしたグローバルエラーハンドラー、メッセージIDのリストから取得した想定外エラー時のエラーコードを渡す。

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

# 4.4 お知らせ・Push通知

協会職員が作成・承認したお知らせを、配信予定日時に従ってアプリユーザへ配信する方式である。Push通知の対象となるお知らせは、お知らせ1件につき1メッセージをPush通知用のSQSキューへ登録し、Push通知処理（Lambda）がFirebase Cloud Messaging（FCM）へ端末への通知を依頼する。アプリユーザはけんぽアプリで配信済のお知らせを閲覧する。

## 4.4.1 お知らせの作成・承認

管理者WebアプリからAPI受付（ALB）を経由してAPIサーバ（ECS）へ要求し、協会職員が作成したお知らせを承認待ちで登録する。承認操作により承認済へ更新する。

以下にそのシーケンス図を示す。

```mermaid
sequenceDiagram
    actor AuthorApprover as 協会職員（作成者/承認者）
    participant Web as Webブラウザ
    participant Entry as API受付（ALB）
    participant API as APIサーバ（ECS）
    participant DB as データストア

    Note over AuthorApprover,Web: 管理者Webアプリを表示済み（初期表示は3.3を参照）
    AuthorApprover->>Web: お知らせの作成を完了
    activate Web
    Web->>Entry: お知らせ登録要求
    activate Entry
    Entry->>API: お知らせ登録要求
    activate API
    API->>DB: お知らせを承認待ちで登録
    activate DB
    DB-->>API: 登録結果
    deactivate DB
    API-->>Entry: 登録結果
    deactivate API
    Entry-->>Web: 登録結果
    deactivate Entry
    Web-->>AuthorApprover: 登録結果を表示
    deactivate Web

    AuthorApprover->>Web: 対象のお知らせを承認
    activate Web
    Web->>Entry: 承認要求
    activate Entry
    Entry->>API: 承認要求
    activate API
    API->>DB: 当該お知らせを承認済に更新
    activate DB
    DB-->>API: 更新結果
    deactivate DB
    API-->>Entry: 承認結果
    deactivate API
    Entry-->>Web: 承認結果
    deactivate Entry
    Web-->>AuthorApprover: 承認結果を表示
    deactivate Web
```

## 4.4.2 お知らせ配信・Push通知

事前にけんぽアプリがFCM SDKを通じて通知先識別子を取得し、アプリユーザの認証後にAPI受付（API Gateway）経由でAPIサーバ（Lambda）へ登録する。初回起動時等の取得および識別子の変更時に、アプリユーザとの紐付けおよび更新日時をデータストアへ保存・更新する。通知先識別子はFCMに登録済みのアプリインスタンスを識別する情報（登録トークン等）とし、認証用アクセストークンとは区別する。

配信対象者に紐付けて登録した通知先識別子宛てに配信する。具体的な識別子および取得・更新方法は詳細設計で定める。

以下に通知先の登録・更新のシーケンス図を示す。通知の利用に必要な許可を取得済みの正常系を示す。

```mermaid
sequenceDiagram
    participant App as けんぽアプリ
    participant Push as プッシュ通知配信サービス（FCM）
    participant Entry as API受付（API Gateway）
    participant API as APIサーバ（Lambda）
    participant DB as データストア

    Note over App: 初回起動時等・通知先識別子の変更時
    activate App
    App->>Push: FCM SDKによる通知先識別子の取得・更新
    activate Push
    Push-->>App: 通知先識別子
    deactivate Push
    App->>Entry: 通知先登録・更新要求
    activate Entry
    Entry->>API: 通知先識別子・アプリユーザ情報
    activate API
    API->>DB: 通知先識別子・アプリユーザの紐付け・更新日時を保存
    activate DB
    DB-->>API: 登録・更新結果
    deactivate DB
    API-->>Entry: 登録・更新結果
    deactivate API
    Entry-->>App: 登録・更新結果
    deactivate Entry
    deactivate App
```

ログアウト・アプリユーザ切替時は旧アプリユーザと通知先識別子の紐付けを解除する。お知らせの詳細は4.4.3のAPIでアプリユーザごとの閲覧可否を確認する。

お知らせ公開処理（Go/Lambda）を1分間隔で実行し、配信予定日時に達した承認済のお知らせを取得して配信済へ更新する。公開したお知らせのうちPush通知対象について、お知らせIDを含むメッセージを1件ずつ、共通のPush通知用SQSキューへ登録する。

以下に、お知らせの公開・Push通知依頼の登録のシーケンス図を示す。

```mermaid
sequenceDiagram
    participant Scheduler as スケジューラ（EventBridge Scheduler）
    participant Publish as お知らせ公開処理（Go/Lambda）
    participant DB as データストア
    participant Queue as Push通知用SQSキュー

    Scheduler-)Publish: 1分間隔で実行
    activate Publish
    Publish->>DB: 配信予定日時に達した承認済のお知らせを取得
    activate DB
    DB-->>Publish: 対象のお知らせ一覧
    deactivate DB
    Publish->>DB: 対象のお知らせを配信済に更新
    activate DB
    DB-->>Publish: 更新結果
    deactivate DB

    loop 公開したお知らせごと
        opt Push通知対象
            Publish->>Queue: メッセージを登録（お知らせID）
            activate Queue
            Queue-->>Publish: 登録結果
            deactivate Queue
        end
    end
    deactivate Publish
```

イベントソースマッピングのバッチサイズを1とし、1メッセージにつきPush通知処理（Go/Lambda）を1回呼び出す。複数のお知らせの配信依頼は、それぞれ独立した実行として並列に処理する。Push通知処理はお知らせIDを基にDBから通知内容および通知先識別子を取得し、FCMへ配信を依頼して受付結果を保存する。正常終了後のメッセージ削除はイベントソースマッピングが行う。

以下に、Push通知の非同期実行のシーケンス図を示す。SQSの取得・削除はイベントソースマッピングの処理として示す。

```mermaid
sequenceDiagram
    participant ESM as イベントソースマッピング（AWS管理）
    participant Worker as Push通知処理（Go/Lambda）
    participant DB as データストア
    participant Push as プッシュ通知配信サービス（FCM）
    participant Mobile as モバイル端末

    activate ESM
    ESM->>ESM: Push通知用SQSキューからメッセージを取得
    Note over ESM,Worker: お知らせごとに並列実行（1メッセージ/1実行）
    ESM->>Worker: Push通知依頼（お知らせID）
    activate Worker
    Worker->>DB: お知らせIDに対応する通知内容・通知先識別子を取得
    activate DB
    DB-->>Worker: 通知内容・通知先識別子一覧
    deactivate DB
    Worker->>Push: 対象の通知先識別子宛てに配信を依頼
    activate Push
    Push-->>Worker: 受付結果
    deactivate Push
    par 依頼結果の記録
        Worker->>DB: お知らせIDに対応する依頼結果を保存
        activate DB
        DB-->>Worker: 保存結果
        deactivate DB
    and 端末への配信（非同期）
        activate Push
        Push-)Mobile: Push通知（iOSはAPNs経由）
        deactivate Push
    end
    Worker-->>ESM: 処理完了
    deactivate Worker
    ESM->>ESM: 正常終了したメッセージをSQSから削除
    deactivate ESM
```

「配信済」はお知らせを閲覧可能とした状態であり、キュー登録完了、Push通知の端末到達および既読とは区別する。大量配信時の実行時間対策および送信速度の制御は別途検討する。

## 4.4.3 お知らせ閲覧

けんぽアプリがAPI受付（API Gateway）を経由してAPIサーバ（Lambda）へ要求し、当該アプリユーザに配信済のお知らせ一覧および詳細を取得して表示する。詳細の表示後、対象のお知らせの閲覧状態を既読へ更新する。

以下にそのシーケンス図を示す。

```mermaid
sequenceDiagram
    actor AppUser as アプリユーザ
    participant App as けんぽアプリ
    participant Entry as API受付（API Gateway）
    participant API as APIサーバ（Lambda）
    participant DB as データストア

    AppUser->>App: お知らせ一覧を開く
    activate App
    App->>Entry: お知らせ一覧取得要求
    activate Entry
    Entry->>API: お知らせ一覧取得要求
    activate API
    API->>DB: 当該アプリユーザに配信済のお知らせ一覧を取得
    activate DB
    DB-->>API: 取得結果（お知らせ一覧）
    deactivate DB
    API-->>Entry: お知らせ一覧
    deactivate API
    Entry-->>App: お知らせ一覧
    deactivate Entry
    App-->>AppUser: お知らせ一覧を表示
    deactivate App

    AppUser->>App: 対象のお知らせを選択
    activate App
    App->>Entry: お知らせ詳細取得要求
    activate Entry
    Entry->>API: お知らせ詳細取得要求
    activate API
    API->>DB: 当該アプリユーザに配信済の対象お知らせを取得
    activate DB
    DB-->>API: 取得結果（お知らせ詳細）
    deactivate DB
    API-->>Entry: お知らせ詳細
    deactivate API
    Entry-->>App: お知らせ詳細
    deactivate Entry
    App-->>AppUser: お知らせ詳細を表示

    App->>Entry: 閲覧状態更新要求
    activate Entry
    Entry->>API: 閲覧状態更新要求
    activate API
    API->>DB: 当該アプリユーザの対象お知らせを既読に更新
    activate DB
    DB-->>API: 更新結果
    deactivate DB
    API-->>Entry: 更新結果
    deactivate API
    Entry-->>App: 更新結果
    deactivate Entry
    deactivate App
```

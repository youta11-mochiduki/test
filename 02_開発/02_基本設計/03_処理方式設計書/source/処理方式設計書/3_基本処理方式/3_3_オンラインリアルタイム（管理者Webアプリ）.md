# 3.3 オンラインリアルタイム（管理者Webアプリ）

Webブラウザが静的Webコンテンツを取得し、JavaScriptを実行して管理者Webアプリの画面を表示する方式である。協会職員の画面操作に応じてAPIサーバへビジネスロジックの実行を要求し、返却された処理結果を画面に表示する。API受付はALB、APIサーバはECS上の業務APに対応する。

以下に正常系のシーケンス図を示す。異常時の処理は7.5「エラーハンドリング・再実行方式」のオンラインリアルタイム処理に従う。

```mermaid
sequenceDiagram

    actor Staff as 協会職員
    participant Web as Webブラウザ
    box けんぽアプリクラウド基盤
        participant Static as 静的コンテンツ提供機能
        participant Entry as API受付（ALB）
        participant API as APIサーバ（ECS）
    end

    Staff->>Web: 管理者Webアプリを開く
    activate Web
    Web->>Static: 静的Webコンテンツ取得
    activate Static
    Static-->>Web: 静的Webコンテンツ返却
    deactivate Static
    Web->>Web: JavaScriptを実行・画面を描画
    Web-->>Staff: 管理者Webアプリを表示
    deactivate Web

    Staff->>Web: 画面操作
    activate Web
    Web->>Entry: 業務API要求
    activate Entry
    Entry->>API: 業務API要求
    activate API
    Note over API: 4.6 認証・認可を参照
    API->>API: 入力チェック・ビジネスロジックを実行
    API-->>Entry: 処理結果
    deactivate API
    Entry-->>Web: 処理結果
    deactivate Entry
    Web-->>Staff: 処理結果表示
    deactivate Web
```

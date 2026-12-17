# 3.4 ディレード（管理者Webアプリ）

協会職員の画面操作を契機に、管理者Webアプリから受け付けた実行依頼をSQSへ送信し、受付結果を先に返却する方式である。受付後、ECS上に常駐するJavaのディレード実行部品がSQSから実行依頼を取得し、業務処理を非同期に実行する。APIサーバとディレード実行部品は別のECSサービスとして配置する。

## 3.4.1 受付（管理者Webアプリ）

管理者Webアプリの表示後、APIサーバが認証・認可および業務上の受付可否を確認し、処理種別、処理に必要なパラメータおよび実行依頼IDをSQSへ送信する。送信後、実行依頼IDを含む受付結果を返却する。

以下にそのシーケンス図を示す。

```mermaid
sequenceDiagram

    actor Staff as 協会職員
    participant Web as Webブラウザ
    box けんぽアプリクラウド基盤
        participant Entry as API受付（ALB）
        participant API as APIサーバ（ECS）
        participant Queue as SQS
    end

    Note over Staff,Web: 管理者Webアプリを表示済み
    Staff->>Web: 画面操作
    activate Web
    Web->>Entry: 業務API要求
    activate Entry
    Entry->>API: 実行依頼受付要求
    activate API
    Note over API: 4.6 認証・認可を参照
    API->>API: 入力チェック・業務上の受付可否判定
    API->>Queue: 実行依頼を送信（処理種別・パラメータ・実行依頼ID）
    activate Queue
    Queue-->>API: 送信結果
    deactivate Queue
    API-->>Entry: 受付結果（実行依頼ID）
    deactivate API
    Entry-->>Web: 受付結果（実行依頼ID）
    deactivate Entry
    Web-->>Staff: 受付結果表示
    deactivate Web
```

## 3.4.2 非同期実行（ECS常駐ワーカー）

ECS上に常駐するディレード実行部品が、SQSから実行依頼をロングポーリングで取得し、処理種別に応じた業務処理を実行する。業務データの更新および処理結果の保存が完了した後、処理済みメッセージを削除し、次の実行依頼の取得を継続する。

以下にそのシーケンス図を示す。

```mermaid
sequenceDiagram

    box けんぽアプリクラウド基盤
        participant Queue as SQS
        participant Worker as ディレード実行部品（ECS）
    end

    Note over Worker: Javaの常駐ワーカーとして稼働
    loop ワーカー稼働中
        Worker->>Queue: 実行依頼を取得（ロングポーリング）
        activate Queue
        Queue-->>Worker: 実行依頼（1件または複数件）
        deactivate Queue
        activate Worker
        Worker->>Worker: 処理種別に応じた業務処理・結果保存
        Worker->>Queue: 処理済みメッセージを削除
        activate Queue
        Queue-->>Worker: 削除結果
        deactivate Queue
        deactivate Worker
    end
```

標準キューまたはFIFOを使用し、受信件数、ロングポーリングの待機時間、ワーカー数およびワーカー内の同時実行数を処理ごとに定義する。FIFOでは同一メッセージグループ内の処理順序を維持する。実行依頼がない場合は待機し、待機終了後も取得を継続する。ワーカーの配置・停止制御は6.2、再試行および重複実行制御は7.6・7.7に従う。

処理状態および結果を照会する場合は、実行依頼IDを用いてAPIサーバから取得する。受付情報の保存およびSQSへの送信整合性は、業務要件および共通制御の方式に従う。

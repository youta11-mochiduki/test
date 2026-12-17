# ソフトウェアフレームワーク機能設計書（FW_F_MOBILE_10：セキュアストレージ管理）

## 機能概要

### 概要

本機能は、モバイルアプリにおける機密情報の保存、取得、更新、削除、破損対策、および利用制御を一貫した方式で管理するための共通基盤を定義する。

本機能の対象は、認証トークン、リフレッシュトークン、端末識別情報、セッションキー、秘密情報、暗号化に利用する鍵情報など、端末内に保存されるべき機密性の高いデータである。これらの情報は、一般的なローカルデータベースやアプリ設定とは分離し、専用の安全な保存領域に管理する。

本機能の主な役割は以下のとおりである。

- 機密情報の保存先の確定
- 保存データの鍵設計とネームスペース管理
- 安全な読み出し・書き込み処理
- 不正アクセスや破損時の例外制御
- ログアウト時のセキュアデータ削除
- セッション更新および再認証に必要な情報の再構築

### 設計方針

- 機密情報は `SecureStorage` 等のセキュアな保存領域へ格納する。
- `Hive` や通常のローカルDBにはパスワード、トークン、個人情報を保存しない。
- 端末設定やドラフトなどの非機密情報と、セキュア情報を明確に分離する。
- 保存時にはキー名とスコープを明示し、管理しやすい名前空間を定義する。
- 認証状態とセッション状態は、ログイン前後で削除対象と保持対象を分離する。
- 失敗時はアプリを停止させるのではなく、セッション再構築または再認証の方向へ誘導する。
- 保存有効期限や失効判定を、アプリの認証制御と連携させる。

### 対象範囲

本機能が管理する情報は以下のとおりである。

- アクセストークン
- リフレッシュトークン
- 認証シークレット
- セッションキー
- 端末識別情報
- 端末認証に関わる鍵情報
- アプリ利用時に必要な秘密情報

以下の情報は本機能の対象外とする。

- アプリ設定値
- 表示用ラベル
- 画面状態
- ドラフトや待ちデータ
- ログイン前後で共通に使う一般設定
- ユーザーの利用記録などの非機密データ

本機能は、認証機能自体を実行するのではなく、認証に必要な情報を安全に保持・管理する役割に限定する。

## 前提条件

- モバイルアプリのセキュア保存領域を利用できること。
- 機密情報の保存先が暗号化されていること。
- 認証制御とセキュアストレージ管理の境界が明確であること。
- 保存するキーとスコープ名が事前に定義されていること。
- ログアウト時に削除対象を特定できること。
- セッション失効時に再認証フローへ遷移できること。

## API一覧

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| SecureStorageRepository.write | `SecureStorageRepository.write(...)` | 機密情報を安全に保存する。 |
| SecureStorageRepository.read | `SecureStorageRepository.read(...)` | 保存済み機密情報を取得する。 |
| SecureStorageRepository.delete | `SecureStorageRepository.delete(...)` | 単一キーのセキュアデータのみ削除する。一部データの再発行や不整合解消時に利用する。 |
| SecureStorageRepository.clearSessionKey | `SecureStorageRepository.clearSessionKey()` | ログアウト時に利用し、ユーザー依存のセッション情報に関連する鍵のみ削除する。 |
| SecureStorageRepository.clearAllForReset | `SecureStorageRepository.clearAllForReset(...)` | 端末再設定、障害復旧、運用者承認済みのリセット時のみ、全セキュア情報を削除する。通常ログアウトでは利用しない。実行時は監査ログに理由を必須記録する。 |
| SecureStorageRepository.rotate | `SecureStorageRepository.rotate(...)` | トークン更新時に値を置換する。 |
| SecureStorageKeyResolver.resolve | `SecureStorageKeyResolver.resolve(...)` | キー名とスコープを決定する。 |
| SecureStorageValidator.validate | `SecureStorageValidator.validate(...)` | 保存前後の整合性を確認する。 |
| SessionStateReader.read | `SessionStateReader.read()` | セッション状態を読む。 |
| SessionStateWriter.write | `SessionStateWriter.write(...)` | セッション状態を保存する。 |

## 機能実現方式

### コンポーネント構成

```mermaid
flowchart LR
    A[Authentication Flow] --> B[SecureStorageRepository]
    B --> C[SecureStorageKeyResolver]
    B --> D[SecureStorageValidator]
    B --> E[SessionStateReader]
    B --> F[SessionStateWriter]
    C --> G[SecureStorage]
    D --> H[整合性確認]
    E --> I[認証状態]
    F --> J[セッション更新]
```

### 利用ライブラリ

| 区分 | 利用要素 | 説明 |
| --- | --- | --- |
| Flutter SDK | `Future`, `async/await`, `Map<String, dynamic>` | 非同期の保存・取得処理 |
| 機密保存 | `flutter_secure_storage` | パスワード、トークン、シークレットの保存 |
| セッション管理 | `flutter_session_manager` | セッションの読み込み、書き込み、削除などの管理を行う |
| 設定領域 | `AppConfig` | 非機密設定のみ格納 |
| 認証基盤 | `AuthSession` | 認証状態と期限を扱う |
| ストレージ制御 | `StorageScope` | スコープを識別する |

### 保存領域の整理

本機能では、保存先を以下のように明確に分類する。

| 保存先 | 区分 | 保存対象 |
| --- | --- | --- |
| `SecureStorage` | 機密情報 | トークン、セッションキー、識別子 |
| Hive / SQLite | 通常状態データ | ドラフト、画面状態、キャッシュ |
| メモリ | 一時状態 | アクティブ画面、短期の認証一時情報 |

### 保存対象の分離ルール

- `SecureStorage` に保存するもの
  - 認証に必要な情報
  - 再認証に必要な情報
  - 端末上で保護が必要な値
- `Hive` / `SQLite` に保存するもの
  - 端末設定
  - 選択状態
  - ドラフト
  - 取得済みキャッシュ
- メモリに保存するもの
  - 短時間のセッションキャッシュ
  - 画面遷移時の一時値

### キー設計とスコープ設計

キーは用途単位で固定し、スコープで削除単位を分離する。

#### キー命名規約

- 形式: `{scope}.{domain}.{name}`
- 例: `user.auth.access_token`, `device.identity.device_id`

#### スコープ定義

| スコープ | 説明 | ログアウト時 |
| --- | --- | --- |
| `user` | ユーザーに紐づく機密情報 | 削除する |
| `session` | セッション単位の短期情報 | 削除する |
| `device` | 端末共通の識別情報 | 原則保持 |

#### キー例

| キー | スコープ | 保存先 | 用途 |
| --- | --- | --- | --- |
| `user.auth.access_token` | `user` | SecureStorage | APIアクセス用トークン |
| `user.auth.refresh_token` | `user` | SecureStorage | トークン再発行用 |
| `session.auth.expires_at` | `session` | SecureStorage | セッション期限判定の参照値 |
| `device.identity.device_id` | `device` | SecureStorage | 端末識別 |
| `device.identity.installation_id` | `device` | SecureStorage | インストール識別 |

### 本案件での保存値例示

本案件（モバイルアプリのログ収集・送信基盤）で扱う代表値の保存先を以下に示す。

| 値 | 保存先 | スコープ | ログアウト時 |
| --- | --- | --- | --- |
| APIアクセストークン | SecureStorage | `user` | 削除 |
| APIリフレッシュトークン | SecureStorage | `user` | 削除 |
| セッション有効期限 (`expires_at`) | SecureStorage | `session` | 削除 |
| 端末識別子 (`device_id`) | SecureStorage | `device` | 保持 |
| インストールID (`installation_id`) | SecureStorage | `device` | 保持 |
| FCMトークン（Push送信用） | SecureStorage | `device` | 原則保持（ユーザー紐付け解除は実施） |
| ユーザー別ドラフト | Hive / SQLite | `user` | 削除 |
| 送信待ちログキュー（ユーザー依存） | Hive / SQLite | `user` | 削除 |
| 端末共通の機能フラグキャッシュ | Hive / SQLite | `device` | 保持 |
| 画面遷移時の一時入力値 | メモリ | `session` | 破棄 |

補足として、Push トークン自体は端末資産のため保持可能だが、ログアウト時にはサーバー側のユーザー紐付けを解除し、再ログイン時に再関連付けする。

## 機能詳細

### 1. 保存処理

`SecureStorageRepository.write` は、指定されたキーと値を安全な保存先へ格納する。

#### 入力情報

| 項目名 | 型 | 必須 | 説明 |
| --- | --- | --- | --- |
| `key` | `String` | 要 | ストレージ上のキー。 |
| `value` | `String` | 要 | 保存する値。 |
| `scope` | `StorageScope` | 要 | 保存範囲。 |
| `ttl` | `Duration?` | 任意 | 期限がある場合の有効期間。 |

#### 処理ロジック

1. キーとスコープを解析し、保存対象を決定する。
2. `SecureStorageValidator.validate` により、保存可能な値か確認する。
3. 署名または暗号化が必要な値であればその前処理を行う。
4. 安全な保存領域へ書き込みを実行する。
5. 失敗した場合は例外を返し、認証制御側が再認証または再取得へ誘導する。

### 2. 取得処理

`SecureStorageRepository.read` は、保存された機密情報を安全に取得する。

#### 取得ルール

- キーが存在しない場合は `null` を返す。
- 形式に不正があれば検知対象とし、例外を返す。
- 期限切れデータは自動的に削除対象とする。
- 認証に使うデータは必ず別の処理層で検証する。

### 3. 削除処理

`SecureStorageRepository.delete` と `clearSessionKey` は、攻撃や情報漏えいを防ぐために明示的に削除する。`clearAllForReset` は通常運用では使用せず、端末リセット用途に限定する。

#### 削除対象

- ログアウト時のトークン
- セッションキー
- 再認証用の秘密情報
- 期限切れの認証情報

#### 方針

- ユーザー別にスコープを持つ鍵は、ログアウト時にまとめて削除する。
- 端末共通の識別子は保持対象とするが、ログイン依存の認証情報は削除する。
- 例外が発生した場合、削除が完了できていないことをログに残し、再試行を行う。
- 全件削除は運用者承認済みの初期化フローでのみ許可し、通常のログアウトからは呼び出さない。

### 4. ローテーション処理

認証情報の更新時には、既存トークン（更新前に保存されているトークン）を即座に削除せず、更新後の整合性確認を行ったうえで置き換える。

#### 処理順序

1. 新しいトークンを取得する。
2. 既存トークンの検証を行う。
3. 新トークンを保存する。
4. 既存トークンを失効対象として削除する。
5. 認証状態を更新する。

### 5. セッション状態管理

`SessionStateWriter` と `SessionStateReader` は、セッション状態の読み書きを管理し、保存領域を `SecureStorage` と分離して運用する。

#### 取り扱う情報

- 認証状態
- セッションの有効期限
- 再認証が必要かどうか
- 端末ログイン時刻

#### 取り扱わない情報

- 通常の端末設定
- ドラフトや一覧の状態
- 表示用のラベルや長時間保持のキャッシュ

## 例外とエラーハンドリング

| 例外種別 | 内容 | 対応 |
| --- | --- | --- |
| `SecureStorageReadException` | 保存情報の取得に失敗 | エラー記録と再試行 |
| `SecureStorageWriteException` | 保存に失敗 | 再試行または再認証へ誘導 |
| `SecureStorageDeleteException` | 削除に失敗 | ログ記録と再削除 |
| `TokenExpiredException` | トークンの有効期限超過 | 再認証を要求 |
| `InvalidSecretException` | 不正キーや破損データ | 初期化または再取得 |

## 監査と運用ルール

- 認証情報の取得・更新・削除操作は監査ログに残す。
- 失敗時には再認証が必要になるかを明確に判定する。
- トークンの更新時には、有効期限のついた古い値を残さない。
- ログアウト時にユーザー依存のセキュア情報を削除し、端末共通情報は保持する。
- 設計上、機密情報の本体は `SecureStorage` のみに保持し、一般データベースには置かない。

## 実装上の注意事項

- `flutter_secure_storage` のキー名は固定値化しすぎず、スコープごとに明示的に管理する。
- 一つのボックスまたはキーに複数の役割を持たせない。
- 認証情報を保存する処理は、常に `Future` として非同期で実行する。
- 機密情報の保存・取得・削除時は、エラー時の fallback までを含めて設計する。
- 各キーはログイン後とログイン前の利用方針が異なるため、`user` スコープと `device` スコープを区別する。

## まとめ

FW_F_MOBILE_10_セキュアストレージ管理は、モバイルアプリにおける機密情報の保存基盤を定義する機能である。認証トークンや端末識別情報のような情報は、通常のローカルデータベースには保存せず、`SecureStorage` などの専用保存領域で保護する。


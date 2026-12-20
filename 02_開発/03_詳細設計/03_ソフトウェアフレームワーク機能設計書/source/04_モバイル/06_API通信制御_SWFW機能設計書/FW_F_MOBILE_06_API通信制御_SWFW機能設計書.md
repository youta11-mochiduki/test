# ソフトウェアフレームワーク機能設計書（FW_F_MOBILE_06：API通信制御）

## 機能概要

### 概要

モバイルアプリにおける外部サービスとの通信処理を共通化し、HTTPリクエストの発行、レスポンス解析、通信失敗時の制御、再試行判定、認証失敗時のハンドリング、ログ出力を一貫した方式で管理する機能を提供する。

本機能は、各画面や業務処理ごとに通信処理の実装を散在させることを防ぎ、以下を共通化する。

- 通信先URL、メソッド、ヘッダー、タイムアウト設定の統一
- リクエスト/レスポンスの共通処理の集約
- 400 Bad Request、401 Unauthorized、403 Forbidden、404 Not Foundなどの4xx、500 Internal Server Error、502 Bad Gateway、503 Service Unavailableなどの5xx/ネットワーク失敗（タイムアウト、接続エラー、DNS解決失敗）などの例外をマッピングする
- 再試行の可否判定結果を受け取り、呼び出し元へ返却する制御
- 認証失敗時のリダイレクトや再ログイン要求の制御
- 通信処理の監査ログと障害解析の支援

API通信制御は、単なる HTTP クライアントのラッパーではなく、アプリの状態変化と業務処理に応じて通信の品質と可観測性を確保するための制御層である。これにより、画面実装や業務処理から通信詳細が分離され、障害時の切り分けが容易になる。

#### 全体フロー

```mermaid
flowchart TD
    A[画面/業務処理] --> B[ApiClient.execute]
    B --> C[RequestBuilder]
    C --> D[HTTP Client]
    D --> E{通信成功?}
    E -->|Yes| F[ResponseParser]
    E -->|No| G[ApiErrorMapper]
    F --> H[業務処理へ返却]
    G --> I{RetryDecision.isRetryable}
    I -->|Yes| J[FW_F_MOBILE_07へ委譲]
    I -->|No| K[FailureResult]
    J --> L[再実行 or 画面通知]
    H --> M[ログ出力]
    K --> M
```

上図は、通信処理の発行、レスポンス解析、エラー分類、再試行判定、通知処理が一貫して制御される設計を示している。画面層では通信の詳細を扱わず、共通部品に委譲することで、通信失敗時の表示とログの整合性を保つ。

### 設計方針

- 通信処理は業務ロジックから分離し、共通の API 通信制御コンポーネントとして実装する。
- HTTPメソッド、ヘッダー、タイムアウト、時系列制約を共通定義にまとめる。
- 通信エラーはネットワーク断、タイムアウト、HTTP 4xx/5xx、認証失敗などに分類して処理する。
- 再試行の可否判定は FW_F_MOBILE_07 のリトライ制御設計に委譲し、本機能はその判定結果を受け取る。
- 成功/失敗の判定だけでなく、失敗時に画面表示やログ出力に必要な情報を保持する。

### Flutterアプリ特有の設計ポイント

Flutter では、アプリの通信処理は UI の描画と並行して動作するため、以下の点を考慮する必要がある。

- `async/await` による非同期制御と、UI 側の状態更新時の未処理を防ぐ
- 一時的なネットワーク断やアプリバックグラウンド移行時に通信が中断する可能性がある
- `Dio` や `http` を使う場合、タイムアウトとリトライの管理が共通処理に必要になる
- 認証トークンの有効期限切れ時に、再認証フローへ遷移させる仕組みが必要になる
- `ApiResult` や `FailureResult` を返却することで画面側に通信実装の詳細を意識させない

このため、本機能は「通信そのもの」の実装を隠蔽し、画面や業務ロジックに対しては結果オブジェクトとエラー種別を返す設計とする。

#### 秘匿性と実装隠蔽の役割分担

通信の安全性は以下の2つの層で確保される：

- **通信内容の秘匿（HTTPS）**: HTTPSプロトコルにより、リクエスト/レスポンス本文の暗号化・秘匿を実現する。これはプロトコルレベルで実装される。
- **通信実装の隠蔽（ApiResult/FailureResult）**: 本機能が提供するApiResult/FailureResultは、画面層や業務ロジック層に対して、通信実装の詳細（リトライ戦略、各ステータスコードの分類、エラー処理ロジック）を隠蔽する。これにより、実装の複雑性を軽減し、責務を分離する。

両者は異なる役割を担うため、混同しないこと。

## 前提条件

- API 通信は共通的なクライアントを通じて発行すること。
- リクエスト時にタイムアウト、ヘッダー、共通パラメータを一元管理すること。
- 失敗時は HTTP ステータスや、ネットワーク異常、認証異常の種別を識別できること。
- 例外は画面表示用メッセージではなく、システム制御用のエラー種別として扱うこと。
- 通信結果は、成功時のデータと失敗時の例外情報を分けて保持すること。

## API一覧

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| ApiClient.execute | `ApiClient.execute(...)` | 共通 HTTP クライアントを使用して通信を実行する。 |
| ApiRequestFactory.create | `ApiRequestFactory.create(...)` | リクエストモデルを生成し、URL・方法・ヘッダーを組み立てる。 |
| ApiErrorMapper.map | `ApiErrorMapper.map(...)` | HTTPステータスや例外から業務エラーに変換する。 |
| RetryDecision.isRetryable | `RetryDecision.isRetryable(...)` | 再試行可否は FW_F_MOBILE_07 の判定を参照し、結果を受け取る。 |
| ResponseParser.parse | `ResponseParser.parse(...)` | レスポンス本文からドメインモデルへ変換する。 |
| ApiResultFactory.success | `ApiResultFactory.success(...)` | 正常系結果を返却する。 |
| ApiResultFactory.failure | `ApiResultFactory.failure(...)` | 失敗系結果を返却する。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| HTTP通信基盤 | `http` / `dio` などの HTTP クライアント。 |
| JSON変換基盤 | `jsonEncode` / `jsonDecode` または `json_serializable` による変換。 |
| ネットワーク状態基盤 | 通信可能性や無通信状態の判定用。 |
| ロギング基盤 | 通信失敗時の追跡情報やエラーコードを記録する。 |
| UI表示基盤 | `SnackBar` や `Dialog` によるユーザー通知に利用する。 |

### コンポーネント構成

本機能を構成する主要コンポーネントの関係を以下に示す。責務を分離し、画面層や業務層が通信詳細を直接扱わない構造とする。

```mermaid
flowchart LR
    A[画面 / 業務層] --> B[ApiClient]
    B --> C[RequestBuilder]
    B --> D[HTTP Client]
    D --> E[ResponseParser]
    B --> F[ApiErrorMapper]
    F --> G["RetryDecision\n(FW_F_MOBILE_07)"]
    E --> H[ApiResult]
    F --> H
    H --> I[UI / ログ / 業務処理]
```

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| `fw.mobile.api` | `ApiClient` | 通信の入口としてリクエストを実行し、結果を統一形式で返す。 |
| `fw.mobile.api` | `RequestBuilder` | URL、HTTPメソッド、ヘッダー、クエリパラメータを組み立てる。 |
| `fw.mobile.api` | `ResponseParser` | HTTPレスポンス本文からドメインモデルまたは JSON マップを生成する。 |
| `fw.mobile.api` | `ApiErrorMapper` | 例外やHTTPステータスを業務エラー種別へ変換する。 |
| `fw.mobile.retry` | `RetryDecision` | 再試行可否の判定は FW_F_MOBILE_07 の責務として委譲する。 |
| `fw.mobile.logging` | `AppLogger` | 通信失敗の監査情報やリファレンス情報を記録する。 |

### 実現方式

API通信制御は、以下の順で処理を行う。

1. 画面または業務処理が、対象APIと入力データを `ApiClient.execute` に渡す。
2. `RequestBuilder` が URL、HTTPメソッド、ヘッダー、クエリ、ボディを構築する。
3. HTTPクライアントによりリクエストを実行する。
4. 応答が成功した場合、`ResponseParser` によりデータモデルへ変換する。
5. 応答が失敗した場合、`ApiErrorMapper` が HTTPコードや例外種別を業務エラーへ変換する。
6. 失敗時は FW_F_MOBILE_07 の `RetryDecision` により再試行可否を判定し、その結果を受け取る。
7. 最終結果を `ApiResult` として返却し、呼び出し元は成功時と失敗時を分けて処理する。
8. 必要に応じて、監査ログや画面通知用のメッセージコードを記録する。

#### 通信種別と制御方針

通信は、利用目的に応じて以下の種別に分けて制御する。

| 種別 | 説明 | 例 |
| --- | --- | --- |
| `read` | 参照系の通信 | 画面情報取得 |
| `write` | 更新系の通信 | 登録、更新、削除 |
| `auth` | 認証系の通信 | ログイン、トークン更新 |
| `sync` | 同期系の通信 | バックグラウンド同期 |
| `bulk` | 一括処理通信 | 一括取得、一括更新 |

## 機能詳細

### API仕様

#### `ApiClient.execute`

共通ソケット/HTTPクライアントを用いて、リクエストを送信し、結果を統一形式で返却する。

##### 事前条件

- 通信先URLとHTTPメソッドが指定されていること。
- 必要なヘッダーとリクエストデータが構築されていること。
- タイムアウト値と認証情報の定義が完了していること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| `request` | `ApiRequest` | 要 | 通信対象のリクエスト定義。 |
| `options` | `RequestOptions` | 任意 | タイムアウト・ヘッダー・リトライ設定。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| `ApiResult<T>` | `ApiResult<T>` | 成功/失敗を含む統一結果。 |

##### 処理ロジック

1. 指定されたリクエスト定義をもとに HTTP クライアントに渡す。
2. 通信開始時にログ情報を出力する。
3. 応答を受け取り、成功失敗を判定する。
4. 成功時は `ResponseParser` でデータへ変換する。
5. 失敗時は `ApiErrorMapper` でエラー種別に変換する。
6. 失敗種別を `RetryDecision` へ渡し、再試行可否の判定結果を受け取る。
7. 最終結果を `ApiResult` として返却する。

##### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| `NetworkException` | ネットワーク未接続またはタイムアウト | 再試行判定と通知処理を行う。 |
| `UnauthorizedException` | 認証失敗 | トークン更新または再ログイン要求へ遷移する。 |
| `ApiProtocolException` | HTTP応答の本文/形式異常 | 解析失敗として処理する。 |

#### `RequestBuilder`

URL、ヘッダー、クエリ、ボディを組み立て、通信リクエストを生成する。

##### 事前条件

- エンドポイントとメソッドが定義済みであること。
- 必要なパラメータが格納済みであること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| `endpoint` | `String` | 要 | APIのベースURLまたはパス。 |
| `method` | `HttpMethod` | 要 | GET / POST / PUT / DELETE 等。 |
| `params` | `Map<String, dynamic>` | 任意 | クエリまたはリクエストパラメータ。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| `RequestConfig` | `RequestConfig` | 実行用の設定。 |

##### 処理ロジック

1. 共通ヘッダーを付与する。
2. 認証情報と必要なクエリを付与する。
3. JSONエンコードを適用する。
4. 生成した設定を返却する。

#### `ApiErrorMapper`

HTTPステータスや例外内容を、業務処理で扱いやすいエラー種別へ変換する。

##### 事前条件

- HTTP応答または例外を受け取っていること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| `error` | `Object` | 要 | 例外またはHTTPエラー情報。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| `ApiFailure` | `ApiFailure` | 失敗時の詳細情報。 |

##### 処理ロジック

1. HTTP ステータスコードを確認する。
2. 認証不備、サーバ障害、タイムアウト、データ異常を区分する。
3. 画面表示用メッセージコードとログ用の補足情報を抽出する。
4. `ApiFailure` として返却する。

#### 再試行判定の委譲

再試行の可否判定と待機時間計算は、FW_F_MOBILE_07 のリトライ制御設計で実施する。本機能は、通信失敗を `ApiFailure` として返し、呼び出し元が `RetryDecision.isRetryable(...)` の判定結果を参照して再試行の実施可否を判断する。

本設計では、API通信制御は「失敗を分類して返す」責務に留まり、再試行の実体制御は 07 の `RetryExecutor` / `RetryPolicy` / `RetryBackoffCalculator` に委譲する。これにより、通信層と再試行層の責務が分離される。

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| `mobile.api.timeoutMs` | 要 | 数値 | `30000` | 通信タイムアウト。 |
| `mobile.api.baseUrl` | 要 | 文字列 | なし | API ベースURL。 |
| `mobile.api.logRequestBody` | 要 | `true` / `false` | `false` | リクエスト本文のログ出力可否。 |
| `mobile.api.retryPolicyRef` | 任意 | 文字列 | `FW_F_MOBILE_07` | 再試行判定の参照先設計。 |

## 利用例

### 基本的な GET リクエスト

```dart
final result = await ApiClient.execute(
  ApiRequest.get('/users/me'),
  options: RequestOptions(timeoutMs: 30000),
);

if (result.isSuccess) {
  final user = result.data as User;
  print(user.name);
} else {
  final failure = result.failure;
  print(failure.code);
}
```

1. `ApiClient.execute` にリクエスト内容を渡す。
2. 共通ヘッダーやタイムアウト設定を付与する。
3. HTTPレスポンスをパースし、`ApiResult` に包む。
4. 呼び出し元は `isSuccess` と `failure` により分岐する。

### エラー時の再試行判定

```dart
final result = await ApiClient.execute(request);

if (!result.isSuccess) {
  final retryable = RetryDecision.isRetryable(
    result.failure,
    attemptCount: 1,
  );

  if (retryable) {
    // 実際の待機・再実行は FW_F_MOBILE_07 の RetryExecutor で実施
  }
}
```

1. 通信失敗時に `ApiFailure` を取得する。
2. `RetryDecision.isRetryable` で再試行可否を判定する。
3. 実際の待機と再実行は FW_F_MOBILE_07 のリトライ制御側で実施する。

### 認証失敗時の挙動

```dart
if (result.failure is UnauthorizedException) {
  await authService.refreshToken();
  // 失敗時の再認証またはログイン画面遷移を実行
}
```

1. `UnauthorizedException` を検知する。
2. トークン更新または再認証処理を起動する。
3. 通信制御側では UI への遷移や再ログイン指示をまとめて制御する。

> 注記: Flutter では `Future`、`async/await`、`Dio` または `http` のような非同期通信基盤を使うため、通信の成功/失敗と画面の状態更新を分離して設計するのが重要である。

## 付録: 具体的な事例

### 事例1: 画面起動時のユーザー情報取得

起動時にユーザー情報を取得する場合、通信は以下の流れで制御される。

- API: `GET /users/me`
- 成功時: `User` モデルを返却
- 失敗時: `NetworkException` または `UnauthorizedException` を返却
- 画面制御: ローディング表示 → 成功時に画面更新 → 失敗時にスナックバー表示

### 事例2: 認証トークン更新

アクセストークンが失効した場合、通信制御層で以下を行う。

- 401 応答を受け取る
- `UnauthorizedException` に変換する
- `TokenRefreshService` を呼び出す
- 再試行の判定を行う
- 必要に応じてログイン画面へ遷移する

### 事例3: 一括同期処理

バックグラウンドでデータ同期を行う場合、通信制御層で以下を管理する。

- 同期バッチの開始判定
- 通信失敗時の再試行回数管理
- 配信済みデータと未送信データの分離
- ログの保存と失敗時の再試行予約

これらの制御は、画面表示に混ざらず、通信制御層に集約される。

## その他

### システム基盤とのインタフェース

本機能は、画面、業務ロジック、認証基盤、監査ログ基盤と連携する。責務は以下に整理される。

- UI側は `ApiResult` を受け取り、表示と遷移を制御する。
- 共通部品側が HTTP 通信と再試行判断を担当する。
- 認証基盤はトークン更新や再ログイン要求を処理する。
- ログ基盤は通信失敗の原因とコンテキストを記録する。

### 利用するDBテーブル

なし。

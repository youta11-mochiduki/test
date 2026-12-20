# ソフトウェアフレームワーク機能設計書（FW_F_MOBILE_05：入力チェック）

## 機能概要

### 概要

モバイルアプリにおける入力値の妥当性確認を共通化し、画面入力、APIリクエスト、ローカル保存データ、ユーザー操作イベントなどから受け取るデータの品質を一貫して担保する機能を提供する。

本機能は、業務ロジックごとに個別に入力値の判定を実装することを防ぎ、以下を共通化する。

- 必須入力の確認
- 形式チェック（メールアドレス、電話番号、日付、数値、URL 等）
- 長さ・範囲チェック
- 文字種制約・正規表現チェック
- 事前条件やビジネスルールに基づくチェック
- エラーメッセージの標準化
- 検証結果の集約と画面側への通知

入力チェックは「入力値の不正を防ぐ」だけではなく、「入力ミスを早期に検出し、ユーザーに分かりやすい理由を返す」役割も持つ。これにより、業務ロジックが不正データで動作することを防止し、データ品質の安定を図る。

#### 全体フロー

```mermaid
flowchart TD
    A[画面入力 / API入力 / ローカルデータ] --> B[InputValidator.validate]
    B --> C{入力値の存在確認}
    C -->|未入力| D[ValidationError: required]
    C -->|入力あり| E{形式・長さ・範囲チェック}
    E -->|不正| F[ValidationError: format/length/range]
    E -->|妥当| G{業務ルールチェック}
    G -->|NG| H[ValidationError: business rule]
    G -->|OK| I[正常結果を返却]
    D --> J[画面にエラー表示]
    F --> J
    H --> J
```

上図は、入力値を業務処理に渡す前に妥当性を確認し、エラー発生時に不正データが業務ロジックへ流れ込まないように設計する意図を示している。入力チェックと業務処理を分離することで、入力ミスの原因を早期に検出しやすくなる。

### 設計方針

- 入力チェックは業務ロジックから分離し、共通の検証コンポーネントとして実装する。
- 形式チェックと業務ルールチェックを分け、責務を明確にする。
- **バックエンド側でも同一の入力チェック**を実施する。モバイルアプリのチェックはUX向上を目的とし、バックエンドはセキュリティ防御を目的とする多層防御とする。
- **必須項目と任意項目の区別**：「必須」とは値の存在を求めるもの。任意項目でも存在する場合は形式・範囲・業務ルールチェックを必ず適用する。
- **任意項目のセキュリティ確保**：SQL インジェクション、XSS、業務ルール違反防止のため、任意項目でも形式チェック・範囲チェック・業務ルールチェックを適用する。
- 例外を投げるよりも、検証結果オブジェクトで結果を返却し、表示層で適切に処理する。
- エラーメッセージは画面表示やログ記録に使える表現で統一する。
- すべての入力値を「有効・無効」の二値で判定せず、エラーコードとメッセージで詳細を保持する。

### 用語解説

- 「必須入力」とは、値が空または未設定である場合に失敗とする検証を指す。
- 「任意入力」とは、値が空であることを許可する検証を指す。ただし、値が存在する場合は形式・範囲・業務ルールチェックを適用する。
- 「形式チェック」とは、メールアドレス・電話番号・URL・日付などの表記ルールに合っているかを確認する処理を指す。
- 「範囲チェック」とは、数値や文字数の最小・最大値を判定する処理を指す。
- 「業務ルールチェック」とは、利用可能期間、重複禁止、許可値集合など、ドメイン固有の制約を確認する処理を指す。

## 前提条件

- 画面入力値は正規化（trim、変換等）処理の後に検証対象とする。
- 不正な入力があっても、業務ロジックへはそのまま渡さない。
- 監査ログ・運用ログは入力エラーの発生箇所を特定できる状態とする。
- API入力や外部データの検証対象は、アプリケーション側で受け取った値をそのまま利用しない。

## API一覧

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| InputValidator.validate | `InputValidator.validate(...)` | 1件の入力値または入力セットに対して検証を実施する。 |
| ValidationRule.of | `ValidationRule.of(...)` | 個別のチェック条件を定義する。 |
| ValidationResult.addError | `ValidationResult.addError(...)` | エラー情報を集約し、検証結果として保持する。 |
| ErrorMessageResolver.resolve | `ErrorMessageResolver.resolve(...)` | エラーコードから画面表示用メッセージを取得する。 |
| InputValidationException | `InputValidationException` | 検証失敗時に呼び出し元へ通知する例外。 |

## 機能実現方式

### 利用ライブラリ

| ライブラリ名 | 説明 |
| --- | --- |
| 正規表現エンジン | 形式チェックのためのパターンマッチングを行う。 |
| 文字列正規化ユーティリティ | 前後空白や全角/半角の統一などを行う。 |
| 数値変換・比較基盤 | 整数、少数、範囲チェックに使用する。 |
| ロギング機能 | 入力エラーの発生箇所、項目名、値の概要を記録する。 |
| UI表示基盤 | エラーメッセージの表示とフォーカス制御を行う。 |

### コンポーネント構成

```mermaid
flowchart LR
    A[Form / API Request / Local Data] --> B[InputValidator]
    B --> C[ValidationRuleSet]
    B --> D[ValueNormalizer]
    C --> E[RequiredRule]
    C --> F[FormatRule]
    C --> G[RangeRule]
    C --> H[BusinessRule]
    B --> I[ValidationResult]
    I --> J[ErrorMessageResolver]
    J --> K[UI Error Display]
    I --> L[Logger]
```

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| `fw.mobile.input` | `InputValidator` | 入力を受け取り検証結果を返却する。 |
| `fw.mobile.input` | `ValidationRule` | 一つのチェック条件を定義する。 |
| `fw.mobile.input` | `ValidationRuleSet` | 複数チェック条件をまとめて評価する。 |
| `fw.mobile.input` | `ValidationResult` | 成功／失敗とエラー一覧を保持する。 |
| `fw.mobile.i18n` | `ErrorMessageResolver` | エラーコードからメッセージを取得する。 |
| `fw.mobile.logging` | `AppLogger` | エラー種別と発生箇所を記録する。 |

### 実現方式

入力チェックは、入力値を受け取った直後に以下の順で処理する。

1. 入力値の前処理（trim、空白除去、型変換）を行う。
2. 入力値の存在確認を行う。存在しない場合、必須項目かどうか判定する。
   - **必須項目で未入力** → required エラーで終了
   - **任意項目で未入力** → 検証を終了し OK を返す
   - **値が存在** → ステップ3へ進む
3. 文字列長、数値範囲、文字種、正規表現などの形式ルールを適用する。**任意項目でも値が存在すれば形式チェックを実施する。**
4. 業務ルール（利用可能期間、重複禁止、許可値制約など）を評価する。**任意項目でも値が存在すれば業務ルールチェックを実施する。**
5. 検証結果を `ValidationResult` として集約する。
6. エラーがある場合は `ErrorMessageResolver` により画面表示メッセージを取得する。
7. 正常時のみ、次の業務処理へ値を渡す。

本機能は、入力値を業務層へ受け渡す前にガードレールを設けることを目的としている。これは、ユーザーの入力エラーを早期に発見し、バックエンドへ不正データが流れることを止めるためである。また、任意項目に対する不正なデータ（例：有効期限切れ、許可値外の値）が業務ロジックに到達することを防ぐため、形式・範囲・業務ルール検証を必ず適用する。

#### 判定フロー

```mermaid
flowchart TD
    A[入力値受領] --> B[正規化]
    B --> C{入力値が存在するか?}
    C -->|No/Empty| D{必須項目?}
    D -->|Yes| E[required エラー]
    D -->|No| K[検証OK]
    C -->|存在| F{フォーマット適合?}
    F -->|No| G[format エラー]
    F -->|Yes| H{範囲チェック適合?}
    H -->|No| I[range エラー]
    H -->|Yes| J{業務ルール適合?}
    J -->|No| L[business rule エラー]
    J -->|Yes| K
    E --> M[ValidationResult返却]
    G --> M
    I --> M
    L --> M
    K --> N[正常処理へ進行]
```

## 機能詳細

### API仕様

#### `InputValidator.validate`

入力データに対して、必須・形式・範囲・業務ルールを順次評価し、最終結果を返却する。

##### 事前条件

- 入力データが取得済みであること。
- 正規化処理の前提が整っていること。
- 評価対象のルールセットが登録済みであること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| `fieldName` | `String` | 要 | バリデーション対象の項目名。 |
| `value` | `Object` | 要 | 入力値。 |
| `rules` | `List<ValidationRule>` | 要 | 適用する検証ルール。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| `ValidationResult` | `ValidationResult` | 検証の成否、エラー一覧、メッセージを保持する。 |

##### 処理ロジック

1. 受け取った値を正規化する。
2. 必須入力チェックを実行する。
3. 各 `ValidationRule` を順番に評価する。
4. エラーが発生した場合は `ValidationResult` に追加する。
5. 最後に結果を返却する。

##### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| `InputValidationException` | 検証失敗を強制的に通知したい場合 | 画面表示・ログ出力のために利用する。 |

#### `ValidationRule.of`

単一の検証ルールを定義する。ルール名、対象型、比較値、エラーコードを保持する。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| `name` | `String` | 要 | ルールの識別名。 |
| `type` | `enum` | 要 | `required`, `length`, `regex`, `range`, `enum`, `business` 等。 |
| `value` | `Object` | 任意 | 比較対象の値。 |
| `messageCode` | `String` | 要 | エラーコード。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| `ValidationRule` | `ValidationRule` | 検証条件を保持したオブジェクト。 |

##### 処理ロジック

1. ルール種別に応じた比較処理を呼び出す。
2. 条件が満たされなかった場合、失敗として扱う。
3. `messageCode` を保持して結果へ返す。

#### `ValidationResult.addError`

検証結果へエラーを追加し、最終的な失敗理由を集約する。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| `fieldName` | `String` | 要 | エラーが発生した項目名。 |
| `code` | `String` | 要 | エラーコード。 |
| `message` | `String` | 要 | 表示用メッセージ。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| `void` | `-` | エラーを内部リストに格納する。 |

##### 処理ロジック

1. エラーリストへ追加する。
2. 検証失敗状態を `isValid = false` に更新する。
3. 画面表示用に必要なメッセージを保持する。

#### `ErrorMessageResolver.resolve`

エラーコードから、表示するメッセージを取得する。

##### 事前条件

- エラーコードが登録済みであること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| `code` | `String` | 要 | エラーコード。 |
| `args` | `Object[]` | 任意 | 置換対象の引数。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| `String` | `String` | 表示メッセージ。 |

### 代表的な検証ルール

本機能で扱う主なルール群を以下に示す。

| ルール種別 | 説明 | 例 |
| --- | --- | --- |
| `required` | 必須入力の判定 | 氏名、メールアドレス、パスワード |
| `length` | 最小最大文字数の適用 | 氏名 1〜20文字 |
| `regex` | 正規表現による形式チェック | 電話番号、メールアドレス |
| `range` | 数値または日付の範囲制約 | 年齢 18〜100、金額 0〜1000000 |
| `enum` | 許容値集合の確認 | 性別=male/female/other |
| `business` | 業務ルールの適用 | 利用可能期間、重複禁止制約 |
| `controlCharCheck` | 制御文字の禁止 | null文字、改行文字、タブ等の排除 |
| `forbiddenCharacters` | 共通禁止文字の設定 | SQL特殊文字（`'`、`;`）、スクリプト開始タグ（`<script>`）の排除 |
| `fileExtension` | ファイル拡張子チェック | 許可された拡張子のみ許容（jpg、png等） |
| `domainValidation` | URLやメールのドメイン検証 | 許可されたドメインのみ受け入れ |

### プロパティ／環境変数

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| `mobile.validation.maxStringLength` | 要 | `1` ～ `256` | `128` | 共通の最大文字数上限。 |
| `mobile.validation.allowEmptyString` | 要 | `true`/`false` | `false` | 空文字の許容可否。 |
| `mobile.validation.emailRegex` | 要 | 正規表現 | 既定値 | メールアドレスの形式ルール。 |
| `mobile.validation.phoneRegex` | 要 | 正規表現 | 既定値 | 電話番号の形式ルール。 |
| `mobile.validation.passwordMinLength` | 要 | `8` ～ `32` | `8` | パスワード最小長。 |
| `mobile.validation.locale` | 要 | `ja` / `en` | `ja` | エラーメッセージの言語。 |

## 利用例

### 画面入力時のバリデーション

```dart
final rules = [
  // 必須項目の例：メールアドレス
  ValidationRule(
    fieldName: 'email',
    type: ValidationRuleType.required,
    messageCode: 'E_REQUIRED',
  ),
  ValidationRule(
    fieldName: 'email',
    type: ValidationRuleType.regex,
    value: RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$'),
    messageCode: 'E_EMAIL_FORMAT',
  ),
  // 必須項目の例：年齢
  ValidationRule(
    fieldName: 'age',
    type: ValidationRuleType.required,
    messageCode: 'E_REQUIRED',
  ),
  ValidationRule(
    fieldName: 'age',
    type: ValidationRuleType.range,
    value: {'min': 18, 'max': 100},
    messageCode: 'E_AGE_RANGE',
  ),
  // 任意項目の例：電話番号（入力時のみチェック）
  ValidationRule(
    fieldName: 'phone',
    type: ValidationRuleType.regex,
    value: RegExp(r'^[0-9\-\+]+$'),
    messageCode: 'E_PHONE_FORMAT',
  ),
  ValidationRule(
    fieldName: 'phone',
    type: ValidationRuleType.length,
    value: {'min': 10, 'max': 15},
    messageCode: 'E_PHONE_LENGTH',
  ),
];

final result = InputValidator.validate(
  fieldName: 'userInfo',
  value: {
    'email': 'test@example.com',
    'age': 15,
    'phone': '090-1234-5678',  // 存在する場合、形式と長さチェックを適用
  },
  rules: rules,
);

if (!result.isValid) {
  for (final error in result.errors) {
    showError(error.fieldName, error.message);
  }
}
```

**重要**: 任意項目（`phone`）でも、値が入力されている場合は形式チェック（`regex`）と長さチェック（`length`）を適用します。値が空である場合のみスキップされます。

1. 入力値を `ValidationRule` の集合で評価する。
2. 必須項目は `required` ルールを適用。任意項目は値の有無で判定。
3. 存在する値に対しては、必須・任意を問わず `regex` / `range` / `length` を適用する。
4. 1件でも不正があれば `ValidationResult` に格納する。
5. 画面側でエラーコードと表示メッセージを表示する。

> 注記: Flutter では `Map<String, dynamic>` と `RegExp` を使うのが自然で、UI 側のエラー表示は `Form` と `TextFormField` の `validator` 連携と整合する。

## その他

### システム基盤とのインタフェース

本機能は、画面入力、API入力、設定値の取り込みなど複数の入力データソースから利用される。最終的な責務は以下に整理される。

- UI入力は項目ごとにエラーを表示する。
- API入力は業務処理前に不正値を弾く。
- ローカルデータは保存前に規約に適合しているか確認する。
- エラーは画面メッセージとして返却し、必要に応じて監査ログへ出力する。

### 利用するDBテーブル

なし。

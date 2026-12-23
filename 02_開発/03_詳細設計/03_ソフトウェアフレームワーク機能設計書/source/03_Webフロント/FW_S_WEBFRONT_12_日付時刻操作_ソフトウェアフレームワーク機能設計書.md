# ソフトウェアフレームワーク機能設計書（FW_S_WEBFRONT：日付時刻操作）

## 機能概要

### 概要

日付時刻の解析（パース）、整形（フォーマット）、加減算および比較（前後・一致判定）を行う共通機能を提供する。

### API一覧

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 日付・日時正規化 | `DateTime.normalize(input: string): Date` | タイムゾーン付き日時文字列を解析し、`Date`を返す。 |
| UTC文字列変換 | `DateTime.toUtc(date: Date): string` | UTCのISO 8601日時文字列を返す。 |
| JST文字列変換 | `DateTime.toJst(date: Date): string` | JSTの日時文字列を返す。 |
| 日時加減算 | `DateTime.add(date: Date, amount: number, unit: dateUnit): Date` | 指定単位・量で日時を加減算する。 |
| 日付前後判定 | `DateTime.isBeforeDate(date: Date, compare: Date): boolean` | JSTの日付単位で前後関係を判定する。 |
| 日付同一判定 | `DateTime.isSameDate(date: Date, compare: Date): boolean` | JSTの日付単位で同一日付かどうかを判定する。 |
| 日時前後判定 | `DateTime.isBefore(date: Date, compare: Date): boolean` | 日時単位で前後関係を判定する。 |
| 日時同一判定 | `DateTime.isSame(date: Date, compare: Date): boolean` | 日時単位で同一の瞬間かどうかを判定する。 |
| 文字列変換 | `DateTime.format(date: Date, pattern: string): string` | 実行環境のローカルタイムゾーンで指定形式の日時文字列に変換する。 |

`normalize` は、日付のみの文字列およびタイムゾーン指定のない日時文字列を受け付けず、例外を送出する。

## 機能実現方式

### 利用ライブラリ

| No. | ライブラリ名 | 用途 |
| --- | --- | --- |
| 1 | `date-fns` | 解析・整形・加減算・比較 |

### コンポーネント構成

本機能を構成するコンポーネントの構成図と一覧を以下に示す。


```mermaid
flowchart LR
  subgraph biz["業務AP"]
    ui["画面・業務ロジック"]
  end
  subgraph fw["ソフトウェアフレームワーク機能（date）"]
    dt["DateTime"]
  end
  subgraph oss["OSS"]
    lib["date-fns"]
  end
  ui -->|"解析・整形・加減算・比較"| dt
  dt --> lib
```

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| `date` | `DateTime` | 日付操作のためのクラス。 |

### 実現方式

#### DateTimeクラス

日付・日時に関する計算、比較、判定、形式変換を行うため、本機能では date-fns を利用する。
date-fns については、[date-fnsの公式ドキュメント](https://date-fns.org/v4.1.0/docs/Getting-Started)を参照されたい。
日付ピッカーの画面については、[デジタル庁が提供している日付ピッカー](https://design.digital.go.jp/dads/components/date-picker)を参照されたい。

日時を `Date` として保持する。JST文字列への変換と日付単位の比較は `Intl.DateTimeFormat` に `Asia/Tokyo` を指定する。`format` は実行環境のローカルタイムゾーンで整形し、実行環境がJSTに設定されていることを前提とする。暦単位の加減算はdate-fnsに委譲し、JST固定は指定していない。

#### 加減算単位について

`DateUnit` は `DateTime` とは別にエクスポートする。`dateUnit` はその値のユニオン型であり、型自体はエクスポートされていない。

| キー | 値 | 単位 | 利用するdate-fns関数 |
| --- | --- | --- | --- |
| `years` | `0` | 年 | `addYears` |
| `months` | `1` | 月 | `addMonths` |
| `weeks` | `2` | 週 | `addWeeks` |
| `days` | `3` | 日 | `addDays` |
| `hours` | `4` | 時 | `addHours` |
| `minutes` | `5` | 分 | `addMinutes` |
| `seconds` | `6` | 秒 | `addSeconds` |

## 機能詳細

### API仕様

#### DateTime.normalize(input: string): Date

タイムゾーン付き日時文字列を `Date` に変換する。


##### 事前条件

- 正規表現上は `YYYY-MM-DDTHH:mm` に、任意の秒・小数秒と必須の `Z` または `±HH:mm` を続ける。小数秒は秒がある場合のみ指定できる。正規表現は大文字・小文字を区別しないが、解析結果は `parseISO` にも依存する。
- 日付のみ、タイムゾーン指定なし、およびオフセットのコロンなしの入力は受け付けない。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| `input` | `string` | 要 | 解析するタイムゾーン付き日時文字列。例：`2026-12-15T00:00:00.000Z` |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | `Date` | 入力された日時文字列を変換した日時 |

##### 処理ロジック

1. 正規表現で入力形式を確認する。
2. `date-fns`の`parseISO`で解析する。
3. `isValid`で有効性を確認し、`Date`型を返す。

##### 例外

形式不一致の場合は `Error('タイムゾーン付き日時文字列を指定してください')`、解析結果が無効な場合は `Error('不正な日時文字列です')` を送出する。日時・オフセットの妥当性判定は使用するdate-fnsの `parseISO` と `isValid` に依存する。

#### DateTime.toUtc(date: Date): string

`Date` の日時をUTCのISO 8601日時文字列に変換する。`Date` 自体はJSTやUTCの表記を保持しない。

##### 事前条件

- `date`は有効な`Date`型とする。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| `date` | `Date` | 要 | UTCの日時文字列に変換する日時 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | `string` | 入力日時をUTCで表したISO 8601形式の日時文字列。例：`2026-12-15T00:00:00.000Z` |

##### 処理ロジック

`Date.toISOString()`でUTCのISO文字列を返す。独自の入力検証は行わない。

##### 例外

無効な `Date` では `toISOString()` が `RangeError` を送出する。

#### DateTime.toJst(date: Date): string

`Date` の日時をJSTの日時文字列に変換する。

##### 事前条件

- `date`は有効な`Date`型とする。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| `date` | `Date` | 要 | JSTの日時文字列に変換する日時 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | `string` | 入力日時をJSTで表した日時文字列。形式は `yyyy-MM-dd HH:mm:ss`。例：`2026-12-15 09:00:00` |

##### 処理ロジック

`Intl.DateTimeFormat` にロケール `sv-SE`、タイムゾーン `Asia/Tokyo`、年月日時分秒および `hourCycle: 'h23'` を指定して整形する。ミリ秒やオフセットは出力しない。

##### 例外

無効な `Date` では `Intl.DateTimeFormat.format` が `RangeError` を送出する。

#### DateTime.add(date: Date, amount: number, unit: dateUnit): Date

指定単位・量で日時を加減算する。

##### 事前条件

- `date` は有効な `Date`、`unit` は定義済みの `DateUnit` の値とする。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| `date` | `Date` | 要 | 加算または減算する元の日時。 |
| `amount` | `number` | 要 | 加算または減算する量。負数を指定すると減算する。 |
| `unit` | `dateUnit` | 要 | 加算または減算する量の単位。`DateUnit`の年・月・週・日・時・分・秒から指定する。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | `Date` | 入力日時に指定された量を加算または減算した日時。元の日時は変更しない。 |

##### 処理ロジック

1. `unit` に応じて対応するdate-fnsの加算関数を呼び出す。
2. 計算後の `Date` を返す。JST基準の暦日加算は指定していない。

##### 例外

独自の入力検証や例外送出はない。不正な日時・量の扱いはdate-fnsに依存する。型検査を回避するなどして未定義の単位を渡した場合、どの分岐にも該当せず `undefined` が返るため、宣言された戻り値型と実行時挙動に差が生じる。

#### DateTime.isBeforeDate(date: Date, compare: Date): boolean

JSTでの暦日が比較対象より前か判定する。

##### 事前条件

- 両引数は有効なDateとする。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| `date` | `Date` | 要 | 日付の前後関係を判定する日時。 |
| `compare` | `Date` | 要 | `date`の日付が前かどうかを判定する際の比較対象の日時。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | `boolean` | JSTの日付で、`date`が`compare`より前なら`true`、それ以外は`false` |

##### 処理ロジック

両日時を `Intl.DateTimeFormat`（`sv-SE`、`Asia/Tokyo`）で年月日の文字列に変換し、文字列の順序を比較する。

##### 例外

無効な `Date` では `Intl.DateTimeFormat.format` が `RangeError` を送出する。

#### DateTime.isSameDate(date: Date, compare: Date): boolean

JSTでの暦日が一致するか判定する。

##### 事前条件

- 両引数は有効なDateとする。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| `date` | `Date` | 要 | 日付の一致を判定する日時。 |
| `compare` | `Date` | 要 | `date`と日付が同じかどうかを判定する際の比較対象の日時。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | `boolean` | JSTの日付で、`date`と`compare`の年月日が同じなら`true`、異なれば`false` |

##### 処理ロジック

両日時を `Intl.DateTimeFormat`（`sv-SE`、`Asia/Tokyo`）で年月日の文字列に変換し、文字列が一致するか判定する。

##### 例外

無効な `Date` では `Intl.DateTimeFormat.format` が `RangeError` を送出する。

#### DateTime.isBefore(date: Date, compare: Date): boolean

時点として比較元が比較対象より前か判定する。

##### 事前条件

- 両引数は有効なDateとする。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| `date` | `Date` | 要 | 日時の前後関係を判定する日時。 |
| `compare` | `Date` | 要 | `date`が前かどうかを判定する際の比較対象の日時。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | `boolean` | `date`が`compare`より前の日時なら`true`、それ以外は`false` |

##### 処理ロジック

date-fnsの`isBefore`で比較する。UTC／JSTの文字列表現の違いはDate型への解析時に吸収される。

##### 例外

無効な `Date` の扱いはdate-fnsの `isBefore` に依存する。

#### DateTime.isSame(date: Date, compare: Date): boolean

時点として同一か判定する。

##### 事前条件

- 両引数は有効なDateとする。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| `date` | `Date` | 要 | 日時の一致を判定する日時。 |
| `compare` | `Date` | 要 | `date`と同じ日時かどうかを判定する際の比較対象の日時。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | `boolean` | `date`と`compare`がミリ秒精度で同じ日時を表すなら`true`、異なれば`false` |

##### 処理ロジック

date-fnsの`isEqual`で比較する。

##### 例外

独自の入力検証や例外送出はなく、無効な `Date` の扱いはdate-fnsの `isEqual` に依存する。

#### DateTime.format(date: Date, pattern: string): string

date-fnsを使用し、実行環境のローカルタイムゾーンで日時を指定形式の文字列に整形する。実行環境がJSTに設定されていることを前提とし、JST固定は保証しない。

##### 事前条件

- `date`は有効なDateとする。
- 実行環境のタイムゾーンはJSTを前提とする。
- `pattern`はサポートするdate-fnsのフォーマットトークンで構成する。詳細は[date-fnsのformatドキュメント](https://date-fns.org/v4.1.0/docs/format)を参照する。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| `date` | `Date` | 要 | 指定形式の文字列に変換する日時。 |
| `pattern` | `string` | 要 | 出力形式を指定するdate-fnsのフォーマットパターン。例：`yyyy/MM/dd HH:mm:ss` |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | `string` | 入力日時を実行環境のローカルタイムゾーンで指定形式に変換した日時文字列。 |

##### 処理ロジック

date-fnsの `format(date, pattern)` に委譲する。タイムゾーンは指定しない。

##### 例外

無効な `Date` や不正なパターンなどの扱いはdate-fnsの `format` に依存する。

### プロパティ／環境変数

## 利用例

本機能の利用例を以下に示す。

### 日付時刻操作機能の呼び出し

```typescript
import { DateTime, DateUnit } from 'crab-client-fw'

// UTC日時を解析し、時点として保持する
const date = DateTime.normalize('2026-12-15T00:00:00.000Z')

// UTCとJSTに変換する
const utc = DateTime.toUtc(date)
// '2026-12-15T00:00:00.000Z'
const jst = DateTime.toJst(date)
// '2026-12-15 09:00:00'

// 実行環境がJSTの場合の表示例
const display = DateTime.format(date, 'yyyy/MM/dd HH:mm:ss')
// '2026/12/15 09:00:00'

// 加減算・日時比較
const nextYear = DateTime.add(date, 1, DateUnit.years)
const earlierDate = DateTime.isBeforeDate(date, nextYear)
const earlier = DateTime.isBefore(date, nextYear)
const sameInstant = DateTime.isSame(
  date,
  DateTime.normalize('2026-12-15T09:00:00.000+09:00'),
) // true

// 日付単位の比較はJST基準
const sameCalendarDay = DateTime.isSameDate(date, nextYear)
```

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。


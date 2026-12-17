# ソフトウェアフレームワーク機能設計書（FW_S_WEBFRONT_05：入力チェック）

## 機能概要

### 概要

クライアント処理における単項目チェック、相関チェック等の入力チェックを行う機能を提供する。

フォーム管理ライブラリ（React Hook Form）で入力値および検証エラーを管理し、入力検証ライブラリ（Zod）を利用して単項目チェックおよび相関チェックを行う。検証ルールはZodのスキーマとして定義し、同じスキーマからフォームの入力値のTypeScriptの型を導出する。フォームの送信前に検証し、エラーがある場合は登録・更新処理を実行しない。

サーバ側の入力チェックで発生した入力エラーの表示は、本機能の対象外とする。

#### 入力チェックの分類

入力チェックは、単項目チェック、相関項目チェックに分類される。

| 分類 | 説明 | 例 |
| --- | --- | --- |
| 単項目チェック | 単一の項目で完結するチェック | ・必須チェック<br>・文字数チェック<br>・文字種チェック |
| 相関項目チェック | 複数の項目を比較するチェック | ・開始日と終了日の前後関係のチェック<br>・パスワードと確認用パスワードの一致チェック<br>・条件付き必須チェック |

#### 入力エラーメッセージの表示

入力エラーメッセージの表示位置を以下に示す。

| エラーの種類 | 表示位置 |
| --- | --- |
| 単項目チェックのエラー | エラーが発生した項目の直下に表示する。 |
| 相関項目チェックのエラー | スキーマで指定した項目（`path`）の直下に表示する。 |

### API一覧

本機能は、Zod、React Hook Formの標準機能に加えて、本システムの入力チェックルールに対応する検証関数を提供する。

提供するAPIは、パッケージ`webfront-fw/validation`に格納する。

#### 単項目チェック

単項目チェックのAPIを以下に示す。実現方針が「本機能で提供」のAPIは、本機能が提供する検証関数である。各関数は入力値を検証して判定結果（boolean）を返却する。業務APは、Zodの`refine`メソッドに各関数を指定して、スキーマに検証ルールを定義する。実現方針が「Zod標準機能」のAPIは、Zodの標準機能を使用する。

| API名（論理） | API名（物理） | 説明 | 実現方針 |
| --- | --- | --- | --- |
| 必須（入力） | isRequired | 入力文字列が空白以外の文字を1文字以上含むことを検証する。 | 本機能で提供 |
| 必須（ファイル） | isFileRequired | ファイルが1つ以上選択されていることを検証する。 | 本機能で提供 |
| 空ファイル | isFileNotEmpty | 選択されたファイルの容量が0バイトより大きいことを検証する。 | 本機能で提供 |
| ファイルサイズ | isMaxFileSize | 選択されたファイルの容量が指定の値（MiB）以下であることを検証する。 | 本機能で提供 |
| 拡張子 | isFileExtension | 選択されたファイルの拡張子が指定の拡張子のいずれかであることを検証する。 | 本機能で提供 |
| メールアドレス | isKenpoAppEmail | 入力文字列がメールアドレスの形式であることを検証する。 | 本機能で提供 |
| 郵便番号 | isZipCode | 入力文字列が「xxx-xxxx」形式（xは半角数字）であることを検証する。 | 本機能で提供 |
| 半角英字 | isHalfWidthAlphabet | 入力文字列が半角英字のみであることを検証する。 | 本機能で提供 |
| 半角数字 | isHalfWidthNumber | 入力文字列が半角数字のみであることを検証する。 | 本機能で提供 |
| 半角英数字 | isHalfWidthAlphabetNumber | 入力文字列が半角英数字のみであることを検証する。 | 本機能で提供 |
| 半角英数記号 | isHalfWidthAlphabetNumberSymbol | 入力文字列が半角英数記号（半角スペースを除く）のみであることを検証する。 | 本機能で提供 |
| 半角カナ | isHalfWidthKana | 入力文字列が半角カナのみであることを検証する。 | 本機能で提供 |
| 全角カナ | isFullWidthKana | 入力文字列が全角カナのみであることを検証する。 | 本機能で提供 |
| 印字可能ASCII | isPrintableAscii | 入力文字列が印字可能ASCII文字（半角スペースを含む）のみであることを検証する。 | 本機能で提供 |
| 必須（選択） | `min(value, params)` | 選択項目の値（文字列）が空文字でないことを検証する。`value`に1を指定する。 | Zod標準機能 |
| 固定文字列長 | `length(value, params)` | 入力文字列が指定の文字数であることを検証する。サロゲートペアを1文字として数える。 | Zod標準機能 |
| 最大文字列長 | `max(value, params)` | 入力文字列が指定の文字数以内であることを検証する。サロゲートペアを1文字として数える。 | Zod標準機能 |
| 最小文字列長 | `min(value, params)` | 入力文字列が指定の文字数以上であることを検証する。サロゲートペアを1文字として数える。 | Zod標準機能 |
| 日付（実日付） | `iso.date(params)` | 入力文字列が「yyyy-MM-dd」形式で、存在する日付であることを検証する。 | Zod標準機能 |
| 数値 | `number()` | 数値であることを検証する。入力欄の値はReact Hook Formの`register`の`valueAsNumber`オプションで数値に変換する。 | Zod標準機能 |
| 整数 | `int()` | 数値が整数であることを検証する。 | Zod標準機能 |
| 最大値 | `max(value, params)` | 数値が指定の値以下であることを検証する。範囲内のチェックは、最小値と組み合わせて行う。 | Zod標準機能 |
| 最小値 | `min(value, params)` | 数値が指定の値以上であることを検証する。範囲内のチェックは、最大値と組み合わせて行う。 | Zod標準機能 |
| 正規表現 | `regex(regex, params)` | 入力文字列が指定の正規表現に一致することを検証する。 | Zod標準機能 |
| 任意検証 | `refine(check, params)` | 指定の関数で検証する。本機能の検証関数を指定する場合に使用する。 | Zod標準機能 |

#### 相関項目チェック

相関項目チェックは、Zodの標準機能を使用する。

| API名（論理） | API名（物理） | 説明 | 実現方針 |
| --- | --- | --- | --- |
| オブジェクトの任意検証 | `refine(check, params)` | オブジェクト（フォーム全体）の値を受け取る関数で、複数の項目を比較して検証する。`params`の`path`にエラーを表示する項目名を指定する。 | Zod標準機能 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| react-hook-form | フォームの入力値、検証エラー、送信状態を管理するライブラリ。 |
| @hookform/resolvers | React Hook Formと外部の入力検証ライブラリを連携するライブラリ。本機能ではZod用の`zodResolver`を使用する。 |
| zod | スキーマの定義、入力値の検証、スキーマからのTypeScriptの型の導出を行うライブラリ。文字列の長さをコードポイント単位で判定するため、4.5.0以降を使用する。 |

### コンポーネント構成

本機能を構成するコンポーネントの構成図と一覧を以下に示す。

- コンポーネント図

  ```mermaid
  flowchart LR
      view["画面コンポーネント"]

      subgraph fw["ソフトウェアフレームワーク（webfront-fw/validation）"]
          validators["検証関数"]
      end

      subgraph oss["OSS"]
          rhf["React Hook Form"]
          resolvers["@hookform/resolvers"]
          zod["Zod"]
      end

      view --> rhf
      rhf --> resolvers
      resolvers --> zod
      view --> zod
      view --> validators
  ```

- コンポーネント一覧

| コンポーネント | 説明 |
| --- | --- |
| 画面コンポーネント | 業務APが実装する、入力フォームを表示する画面。Zodで入力スキーマ（検証ルール）を定義し、React Hook Formでフォームの入力値および検証エラーを管理する。入力エラーメッセージを表示する。 |
| 検証関数 | 本システムの入力チェックルールに対応する検証関数（`isRequired`、`isKenpoAppEmail`、他）。パッケージ`webfront-fw/validation`に格納する。 |

### 実現方式

#### スキーマの定義

業務APは、フォームごとに入力スキーマを`z.object`で定義し、`z.infer`で導出したフォームの入力値の型を`useForm`の型引数に指定する。入力スキーマは`zodResolver`で`useForm`に指定する。

- 単項目チェックは、Zodの標準機能（`min`、`max`、`regex`、`iso.date`等）、または本機能の検証関数（`refine`で指定）を項目のスキーマに指定して定義する。
- 相関項目チェックは、`z.object(...)`の`refine`で定義する。
- 検証ルールはスキーマに集約し、React Hook Formの`register`の検証オプションは使用しない。

#### 入力チェックの実行タイミング

`useForm`の`mode`、`reValidateMode`は、React Hook Formの既定値（送信時に全項目を検証し、送信後は値の変更時に再検証する）を標準とする。相関項目チェックでは、比較元の項目の`register`の`deps`オプションにエラーを表示する項目名を指定し、比較元の項目の変更時に再検証させる。

#### 送信前の検証

フォームの送信には、React Hook Formの`handleSubmit`を使用する。検証エラーがある場合は送信処理を呼び出さないため、API要求を送信しない。ブラウザ標準の入力検証と重複しないように、`form`要素に`noValidate`属性を指定する。

#### 入力エラーメッセージ

入力エラーメッセージは、業務APが検証ルールの`params`に`{ error: エラーメッセージ }`で指定する。指定漏れ時にZodの既定の英語のメッセージが表示されないように、`z.config`で既定のエラーメッセージを設定する（「[入力チェックの共通設定](#入力チェックの共通設定)」）。エラーメッセージはJSXの式（`{message}`）で文字列として表示し、`dangerouslySetInnerHTML`は使用しない。

## 機能詳細

### API仕様

本機能が提供するAPI（検証関数）の仕様を以下に示す。

Zod、React Hook Formの標準機能の詳細は、[Zodの公式ドキュメント](https://zod.dev/)および[React Hook Formの公式ドキュメント](https://react-hook-form.com/docs)を参照のこと。

#### isRequired(value: string): boolean

入力文字列が未入力でないことを検証する。必須（入力）のチェックに使用する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| value | string | 要 | 検証する入力文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | boolean | 未入力でない場合は`true`、未入力の場合は`false`。 |

##### 処理ロジック

1. 入力文字列が、U+0020（半角スペース）以下の文字（制御文字、半角スペース）以外の文字を1文字以上含む場合（正規表現`/[^\x00-\x20]/`に一致する場合）は`true`を返却する。
2. 上記以外（空文字、制御文字・半角スペースのみの文字列）の場合は`false`を返却する。

##### 例外

なし。

#### isHalfWidthAlphabet(value: string): boolean

入力文字列が半角英字のみであることを検証する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| value | string | 要 | 検証する入力文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | boolean | 半角英字のみの場合、または空文字の場合は`true`、それ以外は`false`。 |

##### 処理ロジック

1. 入力文字列が空文字の場合は`true`を返却する。
2. 入力文字列が正規表現`/^[A-Za-z]+$/`に一致する場合は`true`、一致しない場合は`false`を返却する。

##### 例外

なし。

#### isHalfWidthNumber(value: string): boolean

入力文字列が半角数字のみであることを検証する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| value | string | 要 | 検証する入力文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | boolean | 半角数字のみの場合、または空文字の場合は`true`、それ以外は`false`。 |

##### 処理ロジック

1. 入力文字列が空文字の場合は`true`を返却する。
2. 入力文字列が正規表現`/^[0-9]+$/`に一致する場合は`true`、一致しない場合は`false`を返却する。

##### 例外

なし。

#### isHalfWidthAlphabetNumber(value: string): boolean

入力文字列が半角英数字のみであることを検証する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| value | string | 要 | 検証する入力文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | boolean | 半角英数字のみの場合、または空文字の場合は`true`、それ以外は`false`。 |

##### 処理ロジック

1. 入力文字列が空文字の場合は`true`を返却する。
2. 入力文字列が正規表現`/^[A-Za-z0-9]+$/`に一致する場合は`true`、一致しない場合は`false`を返却する。

##### 例外

なし。

#### isHalfWidthAlphabetNumberSymbol(value: string): boolean

入力文字列が半角英数記号（U+0021～U+007E）のみであることを検証する。半角スペースは含まない。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| value | string | 要 | 検証する入力文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | boolean | 半角英数記号のみの場合、または空文字の場合は`true`、それ以外は`false`。 |

##### 処理ロジック

1. 入力文字列が空文字の場合は`true`を返却する。
2. 入力文字列が正規表現`/^[\x21-\x7E]+$/`に一致する場合は`true`、一致しない場合は`false`を返却する。

##### 例外

なし。

#### isHalfWidthKana(value: string): boolean

入力文字列が半角カナ（JIS X 0201のカタカナ、U+FF61～U+FF9F）のみであることを検証する。半角の句読点（｡､）、かぎ括弧（｢｣）、中点（･）、長音（ｰ）、濁点（ﾞ）、半濁点（ﾟ）を含む。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| value | string | 要 | 検証する入力文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | boolean | 半角カナのみの場合、または空文字の場合は`true`、それ以外は`false`。 |

##### 処理ロジック

1. 入力文字列が空文字の場合は`true`を返却する。
2. 入力文字列が正規表現`/^[\uFF61-\uFF9F]+$/`に一致する場合は`true`、一致しない場合は`false`を返却する。

##### 例外

なし。

#### isFullWidthKana(value: string): boolean

入力文字列が全角カナ（U+30A1「ァ」～U+30F6「ヶ」、U+30FC「ー」）のみであることを検証する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| value | string | 要 | 検証する入力文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | boolean | 全角カナのみの場合、または空文字の場合は`true`、それ以外は`false`。 |

##### 処理ロジック

1. 入力文字列が空文字の場合は`true`を返却する。
2. 入力文字列が正規表現`/^[\u30A1-\u30F6\u30FC]+$/`に一致する場合は`true`、一致しない場合は`false`を返却する。

##### 例外

なし。

#### isPrintableAscii(value: string): boolean

入力文字列が印字可能ASCII文字（U+0020～U+007E）のみであることを検証する。半角スペースを含む。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| value | string | 要 | 検証する入力文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | boolean | 印字可能ASCII文字のみの場合、または空文字の場合は`true`、それ以外は`false`。 |

##### 処理ロジック

1. 入力文字列が空文字の場合は`true`を返却する。
2. 入力文字列が正規表現`/^[\x20-\x7E]+$/`に一致する場合は`true`、一致しない場合は`false`を返却する。

##### 例外

なし。

#### isKenpoAppEmail(value: string): boolean

入力文字列がメールアドレスの形式であることを検証する。サーバ側の`@KenpoAppEmail`と同じ正規表現で検証する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| value | string | 要 | 検証する入力文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | boolean | メールアドレスの形式の場合、または空文字の場合は`true`、それ以外は`false`。 |

##### 処理ロジック

1. 入力文字列が空文字の場合は`true`を返却する。
2. 入力文字列が以下の正規表現に一致する場合は`true`、一致しない場合は`false`を返却する。

   ```text
   ^(([\w\-+]+(?:\.[\w\-+]+)*)@((?:[\w-]+\.)*\w[\w-]{0,})\.([a-z]{2,}(?:\.[a-z]{2})?))?$
   ```

   - ローカル部（`@`より前）：英数字、`_`、`-`、`+`で構成し、`.`で区切ることができる。先頭と末尾に`.`は使用できない。
   - ドメイン部（`@`より後）：英数字、`_`、`-`で構成するラベルを`.`で区切る。末尾のラベル（トップレベルドメイン）は2文字以上の英小文字とし、後に「`.`＋英小文字2文字」を1つ付けることができる。
   - `\w`は、JavaScriptとJavaのいずれも半角英数字と`_`（`[A-Za-z0-9_]`）に一致する。

##### 例外

なし。

#### isZipCode(value: string): boolean

入力文字列が郵便番号の形式（「xxx-xxxx」、xは半角数字）であることを検証する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| value | string | 要 | 検証する入力文字列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | boolean | 郵便番号の形式の場合、または空文字の場合は`true`、それ以外は`false`。 |

##### 処理ロジック

1. 入力文字列が空文字の場合は`true`を返却する。
2. 入力文字列が正規表現`/^[0-9]{3}-[0-9]{4}$/`に一致する場合は`true`、一致しない場合は`false`を返却する。

##### 例外

なし。

#### isFileRequired(files: FileList | readonly File[]): boolean

ファイルが1つ以上選択されていることを検証する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| files | FileList \| readonly File[] | 要 | 選択されたファイル。`input type="file"`の値（FileList）、またはFileの配列。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | boolean | ファイルが1つ以上選択されている場合は`true`、選択されていない場合は`false`。 |

##### 処理ロジック

1. `files`の要素数が1以上の場合は`true`、0の場合は`false`を返却する。

##### 例外

なし。

#### isFileNotEmpty(files: FileList | readonly File[]): boolean

選択されたファイルの容量が0バイトより大きいことを検証する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| files | FileList \| readonly File[] | 要 | 選択されたファイル。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | boolean | すべてのファイルの容量が0バイトより大きい場合、またはファイルが選択されていない場合は`true`、それ以外は`false`。 |

##### 処理ロジック

1. `files`の要素数が0の場合は`true`を返却する。
2. すべてのファイルの`size`プロパティが0より大きい場合は`true`、0のファイルが1つ以上ある場合は`false`を返却する。

##### 例外

なし。

#### isMaxFileSize(files: FileList | readonly File[], maxSizeMiB: number): boolean

選択されたファイルの容量が指定の値以下であることを検証する。容量の単位はMiB（1MiB＝1,048,576バイト）とし、サーバ側の`@MaxFileSize`と合わせる。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| files | FileList \| readonly File[] | 要 | 選択されたファイル。 |
| maxSizeMiB | number | 要 | ファイル1件あたりの最大容量（MiB）。0より大きい数値。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | boolean | すべてのファイルの容量が最大容量以下の場合、またはファイルが選択されていない場合は`true`、それ以外は`false`。 |

##### 処理ロジック

1. `maxSizeMiB`が0より大きい有限の数値でない場合は、RangeErrorをスローする。
2. `files`の要素数が0の場合は`true`を返却する。
3. すべてのファイルの`size`プロパティ（バイト）が`maxSizeMiB × 1,048,576`以下の場合は`true`、超えるファイルが1つ以上ある場合は`false`を返却する。

##### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| RangeError | `maxSizeMiB`が0より大きい有限の数値でない場合。 | JavaScript標準のエラー。スキーマ定義の誤りであるため、業務APでキャッチしない。 |

#### isFileExtension(files: FileList | readonly File[], allowedExtensions: readonly string[]): boolean

選択されたファイルの拡張子が、指定の拡張子のいずれかであることを検証する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| files | FileList \| readonly File[] | 要 | 選択されたファイル。 |
| allowedExtensions | readonly string[] | 要 | 許可する拡張子の一覧。先頭の`.`を含めずに指定する（例：`['pdf', 'png']`）。1件以上。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 戻り値 | boolean | すべてのファイルの拡張子が許可する拡張子のいずれかである場合、またはファイルが選択されていない場合は`true`、それ以外は`false`。 |

##### 処理ロジック

1. `allowedExtensions`の要素数が0の場合は、RangeErrorをスローする。
2. `files`の要素数が0の場合は`true`を返却する。
3. 各ファイルの`name`プロパティから、最後の`.`より後の文字列を拡張子として取得する。`.`を含まないファイル名、および`.`で終わるファイル名は、拡張子なしとして`false`を返却する。
4. 拡張子と`allowedExtensions`の各要素を英小文字に変換して比較し、すべてのファイルの拡張子が`allowedExtensions`のいずれかと一致する場合は`true`、一致しないファイルが1つ以上ある場合は`false`を返却する。

拡張子のチェックはファイル名で判定するため、ファイルの内容が拡張子と一致することは保証しない。ファイルの内容の検証はサーバ側で行う。

##### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| RangeError | `allowedExtensions`の要素数が0の場合。 | JavaScript標準のエラー。スキーマ定義の誤りであるため、業務APでキャッチしない。 |

### プロパティ／環境変数

なし。

### 入力チェックの共通設定

アプリケーションの初期化時（`main.tsx`）に、Zodの`z.config`で既定のエラーメッセージを設定する。既定のエラーメッセージは、検証ルールにエラーメッセージを指定していない場合に使用される。設定はアプリケーション全体に適用されるため、初期化時に1回だけ実行する。

| 設定項目 | 設定値 | 説明 |
| --- | --- | --- |
| customError | 既定のエラーメッセージを返却する関数 | 検証ルールにエラーメッセージを指定していない場合に、Zodの英語のメッセージの代わりに使用するメッセージを返却する。 |

設定方法は「[利用例](#入力チェックの共通設定-1)」を参照のこと。設定の詳細は[Zodの公式ドキュメント（Customizing errors）](https://zod.dev/error-customization)を参照のこと。


> ### 補足：利用を避ける標準機能
>
> Zod、React Hook Formの標準機能のうち利用を推奨しないものを以下に示す。
>
> | 標準機能 | 機能の内容 | 利用を推奨しない理由 | 代替 |
> | --- | --- | --- | --- |
> | `z.email()` | メールアドレスの形式を検証する。 | サーバ側の`@KenpoAppEmail`と検証内容が異なる。 | isKenpoAppEmail |
> | `z.coerce.number()` | 入力値を数値に変換して検証する。 | `Number('')`は`0`となるため、未入力の数値項目が0として検証を通過する。 | `register`の`valueAsNumber`オプションと`z.number()` |
> | `register`の検証オプション（`required`、`minLength`、`maxLength`、`pattern`、`validate`） | React Hook Formの組込みの検証を行う。 | 検証ルールがスキーマと画面に分散し、スキーマから導出した型と検証内容が一致しなくなるため。 | 入力スキーマの検証ルール |

## 利用例

本機能の利用例を以下に示す。業務APのサービスおよびHttpClientのインスタンスは、FW_S_WEBFRONT_08_AJAXクライアントの設計書の利用例に従って実装されているものとする。二重送信防止はFW_S_WEBFRONT_04_二重送信防止、画面遷移はFW_S_WEBFRONT_06_画面遷移制御に従う。ファイルのパス（`@/schemas`、`@/services`）は例である。

### 入力チェックの共通設定

アプリケーションの初期化時に、既定のエラーメッセージを設定する。

```tsx
import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import { z } from 'zod'
import { App } from '@/App'

// (1)
z.config({
  customError: () => '入力内容に誤りがあります。',
})

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <App />
  </StrictMode>,
)
```

1. `z.config`の`customError`に、既定のエラーメッセージを返却する関数を指定する。検証ルールにエラーメッセージを指定していない場合に、このメッセージが表示される。メッセージの文言は例であり、FW_S_WEBFRONT_12_メッセージ管理で管理するメッセージを使用する。

### 共通の検証ルールの定義

複数のフォームで使用する項目のスキーマを、共通のモジュールに定義する。

```typescript
import { z } from 'zod'
import { isKenpoAppEmail, isRequired, isZipCode } from 'webfront-fw/validation'

// (1)
export const zipCodeSchema = z
  .string()
  .refine(isZipCode, { error: '郵便番号は「xxx-xxxx」の形式で入力してください。' })

// (2)
export const emailSchema = z
  .string()
  .max(254, { error: 'メールアドレスは254文字以内で入力してください。' })
  .refine(isKenpoAppEmail, { error: 'メールアドレスの形式で入力してください。' })

// (3)
export const requiredEmailSchema = emailSchema.refine(isRequired, { error: 'メールアドレスを入力してください。' })
```

（`@/schemas/commonSchema.ts`）

1. 郵便番号の項目のスキーマを定義する。`refine`の第1引数に本機能の検証関数を指定し、第2引数の`error`にエラーメッセージを指定する。
2. メールアドレスの項目のスキーマを定義する。1つの項目に複数の検証ルールを指定する場合は、検証ルール（`max`、`refine`）を連結する。最大文字数（254文字）は例である。
3. 必須のメールアドレスの項目は、共通のスキーマに必須チェックを追加して定義する。React Hook Formは項目ごとに最初のエラーのみを`formState.errors`に設定するため（`useForm`の`criteriaMode`オプションの既定値`'firstError'`）、未入力の場合は、検証関数が空文字を許容しない必須チェックのエラーのみが表示される。

### 単項目チェック

ユーザを登録するフォームで、単項目チェックを行う。登録完了後は完了画面へ遷移する。

- 入力スキーマの定義

  ```typescript
  import { z } from 'zod'
  import { isRequired } from 'webfront-fw/validation'
  import { requiredEmailSchema } from '@/schemas/commonSchema'

  // (1)
  export const userRegisterSchema = z.object({
    name: z
      .string()
      .refine(isRequired, { error: '氏名を入力してください。' })
      .max(30, { error: '氏名は30文字以内で入力してください。' }),
    email: requiredEmailSchema,
  })

  // (2)
  export type UserRegisterForm = z.infer<typeof userRegisterSchema>
  ```

  （`@/schemas/userRegisterSchema.ts`）

  1. `z.object`でフォームの入力スキーマを定義する。各項目のキーは、`register`に指定する項目名と一致させる。
  2. `z.infer`で、入力スキーマからフォームの入力値の型を導出する。この例では`{ name: string; email: string }`となる。

- 画面コンポーネントの実装

  ```tsx
  import { useRef, useState } from 'react'
  import { useForm } from 'react-hook-form'
  import { zodResolver } from '@hookform/resolvers/zod'
  import { useNavigate } from 'react-router-dom'
  import { BusinessError, OtherError } from 'webfront-fw/error'
  import { userRegisterSchema, type UserRegisterForm } from '@/schemas/userRegisterSchema'
  import { registerUser } from '@/services/userService'

  export function UserRegisterPage() {
    const navigate = useNavigate()
    const [isSubmitting, setIsSubmitting] = useState(false)
    const submittingRef = useRef(false)
    const [bannerMessage, setBannerMessage] = useState<string>()

    // (1)
    const {
      register,
      handleSubmit,
      formState: { errors },
    } = useForm<UserRegisterForm>({
      resolver: zodResolver(userRegisterSchema),
      defaultValues: { name: '', email: '' },
    })

    // (2)
    const onValid = async (data: UserRegisterForm) => {
      if (submittingRef.current) {
        return
      }
      submittingRef.current = true
      setIsSubmitting(true)
      // (3)
      setBannerMessage(undefined)

      try {
        const result = await registerUser({ name: data.name, email: data.email }, crypto.randomUUID())
        navigate('/users/register/complete', { state: { id: result.id } })
      } catch (error) {
        const isUnknownResult = error instanceof OtherError && error.code === 'w.fwsc08.8001'
        if (!isUnknownResult) {
          submittingRef.current = false
          setIsSubmitting(false)
        }
        // (4)
        if (error instanceof BusinessError) {
          setBannerMessage(error.message)
          return
        }
        throw error
      }
    }

    return (
      // (5)
      <form onSubmit={(e) => void handleSubmit(onValid)(e)} noValidate>
        {bannerMessage && <p role="alert">{bannerMessage}</p>}
        <div>
          <label htmlFor="name">氏名</label>
          {/* (6) */}
          <input
            id="name"
            type="text"
            {...register('name')}
            aria-invalid={errors.name ? true : false}
            aria-describedby={errors.name ? 'name-error' : undefined}
          />
          {/* (7) */}
          {errors.name && (
            <p id="name-error" className="text-red-600">
              {errors.name.message}
            </p>
          )}
        </div>
        <div>
          <label htmlFor="email">メールアドレス</label>
          <input
            id="email"
            type="email"
            {...register('email')}
            aria-invalid={errors.email ? true : false}
            aria-describedby={errors.email ? 'email-error' : undefined}
          />
          {errors.email && (
            <p id="email-error" className="text-red-600">
              {errors.email.message}
            </p>
          )}
        </div>
        <button type="submit" disabled={isSubmitting} className="disabled:opacity-50">
          {isSubmitting ? '処理中...' : '登録'}
        </button>
      </form>
    )
  }
  ```

  1. `useForm`でフォームを管理する。型引数に入力スキーマから導出した型を指定し、`resolver`に`zodResolver`で入力スキーマを指定する。`defaultValues`に全項目の初期値を指定する。初期値を指定しない項目は値が`undefined`となり、`z.string()`の型のエラーとなる。
  2. 送信処理を定義する。送信処理は、入力チェックでエラーがない場合のみ呼び出される。先頭でFW_S_WEBFRONT_04_二重送信防止の実行中フラグを確認する。二重送信防止の処理（実行中フラグ、結果不明の判定）の詳細は、FW_S_WEBFRONT_04_二重送信防止の利用例を参照のこと。
  3. 送信処理の開始時に、前回の送信で表示したバナーのメッセージを消去する。
  4. サーバ側の業務エラーの場合は、エラーメッセージを画面のバナーに表示する。バナーの表示は例であり、画面共通部品の実装に従う。それ以外のエラーはスローし、FW_S_WEBFRONT_11_集約例外ハンドリング（フロントエンド）でハンドリングする。
  5. `form`の`onSubmit`に`handleSubmit`を指定する。`handleSubmit`はフォームの既定の送信動作を抑止し、入力チェックを実行する。入力エラーがある場合は送信処理を呼び出さず、最初のエラー項目にフォーカスを移動する。`noValidate`属性でブラウザ標準の入力検証を無効にする。
  6. `register`で入力欄をフォームに登録する。`aria-invalid`、`aria-describedby`で、入力欄とエラーメッセージを支援技術に関連付ける。
  7. 項目の入力エラーメッセージを、`formState.errors`の項目名の`message`で取得し、項目の直下に表示する。

### 相関項目チェック

パスワードの変更フォームで、相関項目チェックを行う。各項目の入力条件は以下のとおりとする。

- パスワードと確認用パスワードが一致すること。
- 区分が「1」の場合は、区分詳細が必須であること。
- 有効期間の終了日が開始日以降であること。

```typescript
import { z } from 'zod'
import { isHalfWidthAlphabetNumberSymbol, isRequired } from 'webfront-fw/validation'

const isIsoDate = (value: string) => z.iso.date().safeParse(value).success

export const passwordChangeSchema = z
  .object({
    password: z
      .string()
      .refine(isRequired, { error: 'パスワードを入力してください。' })
      .min(8, { error: 'パスワードは8文字以上で入力してください。' })
      .refine(isHalfWidthAlphabetNumberSymbol, { error: 'パスワードは半角英数記号で入力してください。' }),
    passwordConfirm: z.string().refine(isRequired, { error: '確認用パスワードを入力してください。' }),
    category: z.string().min(1, { error: '区分を選択してください。' }),
    categoryDetail: z.string(),
    // (1)
    startDate: z
      .string()
      .refine(isRequired, { error: '開始日を入力してください。' })
      .pipe(z.iso.date({ error: '開始日は存在する日付を入力してください。' })),
    endDate: z
      .string()
      .refine(isRequired, { error: '終了日を入力してください。' })
      .pipe(z.iso.date({ error: '終了日は存在する日付を入力してください。' })),
  })
  // (2)
  .refine((data) => !isRequired(data.passwordConfirm) || data.password === data.passwordConfirm, {
    error: 'パスワードと確認用パスワードが一致しません。',
    path: ['passwordConfirm'],
  })
  // (3)
  .refine((data) => data.category !== '1' || isRequired(data.categoryDetail), {
    error: '区分が「1」の場合は区分詳細を入力してください。',
    path: ['categoryDetail'],
  })
  // (4)
  .refine(
    (data) => !isIsoDate(data.startDate) || !isIsoDate(data.endDate) || data.startDate <= data.endDate,
    {
      error: '終了日は開始日以降の日付を入力してください。',
      path: ['endDate'],
    },
  )

export type PasswordChangeForm = z.infer<typeof passwordChangeSchema>
```

（`@/schemas/passwordChangeSchema.ts`）

1. 必須の日付の項目は、`isRequired`の後に`pipe`で`z.iso.date`を指定する。未入力の場合は、必須チェックのエラーのみが表示される。
2. `z.object(...)`の`refine`で、パスワードと確認用パスワードの一致を検証する。`path`にエラーを表示する項目名を指定する。確認用パスワードが未入力の場合は単項目チェックのエラーを表示するため、相関項目チェックではエラーとしない。
3. 区分が「1」の場合のみ、区分詳細の必須チェックを行う。
4. 終了日が開始日以降であることを検証する。いずれかの日付が未入力、または存在しない日付の場合は単項目チェックのエラーを表示するため、相関項目チェックではエラーとしない。日付の妥当性は、`z.iso.date`の`safeParse`で判定する。「yyyy-MM-dd」形式の文字列は、文字列の比較で日付の前後を判定できる。

相関項目チェックの関数は、各項目が単項目チェックを満たさない値の場合でも、例外をスローせずに判定結果を返却するように実装する。

```tsx
import { useForm } from 'react-hook-form'
import { zodResolver } from '@hookform/resolvers/zod'
import { passwordChangeSchema, type PasswordChangeForm } from '@/schemas/passwordChangeSchema'

export function PasswordChangePage() {
  const {
    register,
    handleSubmit,
    formState: { errors },
  } = useForm<PasswordChangeForm>({
    resolver: zodResolver(passwordChangeSchema),
    defaultValues: { password: '', passwordConfirm: '', category: '', categoryDetail: '', startDate: '', endDate: '' },
  })

  const onValid = async (data: PasswordChangeForm) => {
    // 送信処理は「単項目チェック」の利用例と同様のため省略する。
  }

  return (
    <form onSubmit={(e) => void handleSubmit(onValid)(e)} noValidate>
      {/* (1) */}
      <input id="password" type="password" {...register('password', { deps: ['passwordConfirm'] })} />
      {errors.password && <p className="text-red-600">{errors.password.message}</p>}
      <input id="passwordConfirm" type="password" {...register('passwordConfirm')} />
      {errors.passwordConfirm && <p className="text-red-600">{errors.passwordConfirm.message}</p>}

      <select id="category" {...register('category', { deps: ['categoryDetail'] })}>
        <option value="">選択してください</option>
        <option value="1">区分1</option>
        <option value="2">区分2</option>
      </select>
      {errors.category && <p className="text-red-600">{errors.category.message}</p>}
      <input id="categoryDetail" type="text" {...register('categoryDetail')} />
      {errors.categoryDetail && <p className="text-red-600">{errors.categoryDetail.message}</p>}

      {/* (2) */}
      <input id="startDate" type="date" {...register('startDate', { deps: ['endDate'] })} />
      {errors.startDate && <p className="text-red-600">{errors.startDate.message}</p>}
      <input id="endDate" type="date" {...register('endDate')} />
      {errors.endDate && <p className="text-red-600">{errors.endDate.message}</p>}

      <button type="submit">変更</button>
    </form>
  )
}
```

（`label`要素、アクセシビリティの属性および二重送信防止は「[単項目チェック](#単項目チェック-1)」の利用例と同様のため省略する。）

1. 比較元の項目（パスワード、区分）の`register`の`deps`オプションに、相関項目チェックのエラーを表示する項目名を指定する。送信後に比較元の項目を変更した場合に、エラーを表示する項目も再検証され、エラーメッセージが更新される。相関項目チェックのエラーは、`path`に指定した項目の`formState.errors`で取得する。
2. 開始日と終了日の入力欄に`input type="date"`を使用する。入力値は「yyyy-MM-dd」形式の文字列となる。

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

# ソフトウェアフレームワーク機能設計書（FW_S_CLIENT_03：入力チェック（クライアント））

## 機能概要

### 概要

クライアント処理における単項目チェック、相関チェック等の入力チェックを行う機能を実現する。

#### 入力チェックの分類

入力チェックは、単項目チェック、相関項目チェックに分類される。

| 分類 | 説明 | 例 |
| --- | --- | --- |
| 単項目チェック | 単一のフィールドで完結するチェック | ・必須チェック<br>・桁数チェック |
| 相関項目チェック | 複数のフィールドを比較するチェック | ・開始日と終了日のチェック<br>・条件付き必須チェック |

#### 入力エラーメッセージの表示

画面の要件に応じて、フォームの入力時や、フォーム送信のボタン押下時は、入力チェックで発生したエラーメッセージを出力する。一般的に単項目チェックエラーは、フィールド自体のすぐ近くにエラーメッセージを表示するのがUIとしてよいとされているが、本機能で保持するエラー情報を、業務側で画面レイアウトを構築すれば、任意のスタイルで自由にメッセージ表示できる。

なお、相関チェックエラーのメッセージは、チェック内容に応じて、各フィールド自体のすぐ近くに出すか、画面全体の入力エラーメッセージ領域のいずれかに表示できる。

### API一覧

#### 単項目チェック

VeeValidate、yupライブラリが提供する機能を利用して、単項目チェックを実現する。yupのバリデーションスキーマを定義することで、入力チェックが可能な仕組みとする。

VeeValidateの詳細は[VeeValidateの公式ドキュメント](https://vee-validate.logaretm.com/v4/guide/overview/)を参照のこと。また、yupの詳細は[yupの公式ドキュメント](https://github.com/jquense/yup?tab=readme-ov-file#yup)を参照のこと。

<span id="単項目チェックのAPI一覧" class="anchor"></span>単項目チェックのAPI一覧を以下に示す。

| 論理名 | 物理名 | チェック内容 | 標準機能利用 |
| --- | --- | --- | --- |
| 必須（入力） | required | 入力項目に1文字以上入力されていること | yup標準 |
| 必須（選択） | required | 選択項目が1つ以上選択されていること | yup標準 |
| 必須（ファイル） | required | ファイルが1つ以上選択されていること | yup標準 |
| 固定文字列長 | <span>fixedStringLength</span> | 入力文字列が指定の文字列長であること | カスタム |
| 最大文字列長 | <span>maxStringLength</span> | 入力文字列が指定の文字列長以内であること | カスタム |
| 最小文字列長 | <span>minStringLength</span> | 入力文字列が指定の文字列長以上であること | カスタム |
| 空ファイル | <span>fileNotEmpty</span> | 添付ファイルの容量が0バイトより大きい<br>値であること | カスタム |
| ファイルサイズ | <span>fileSize</span> | 添付ファイルの容量が指定の値以下であること<br>単位はMBとする | カスタム |
| 拡張子 | <span>fileExtension</span> | 添付ファイルの拡張子が指定された拡張子であること | カスタム |
| メールアドレス | <span>yyskEmail</span> |  | カスタム |
| 郵便番号 | <span>zipCode</span> | 「xxx-xxxx」形式であること | カスタム |
| 日付（実日付） | date | 存在する日付が入力されていること | yup標準 |
| 数値 | integer | 数値型であること | yup標準 |
| 最大値 | max | 指定した最大値より大きな値が入力されて<br>いないこと | yup標準 |
| 最小値 | min | 指定した最小値より小さな値が入力されて<br>いないこと | yup標準 |
| 範囲内 | range | 指定した範囲内の値が入力されていること | カスタム |
| 半角英字 | <span>halfWidthAlphabet</span> | 入力文字列が半角英字であること | カスタム |
| 半角数字 | <span>halfWidthNumber</span> | 入力文字列が半角数字であること | カスタム |
| 半角英数字 | <span>halfWidthAlphabetNumber</span> | 入力文字列が半角英数字であること | カスタム |
| 半角英数記号 | <span>halfWidthAlphabetNumberSymbol</span> | 入力文字列が半角英数記号であること | カスタム |
| 半角カナ | <span>halfWidthKana</span> | 入力文字列が半角カナ文字であること | カスタム |
| 全角カナ | <span>fullWidthKana</span> | 入力文字列が全角カナ文字であること | カスタム |
| 正規表現 | matches | 指定した正規表現でチェックができること | yup標準 |
| 印字可能ASCII | <span>printableAscii</span> | 入力文字列が印字可能ASCII文字（スペース含む）であること。 | カスタム |

#### 相関項目チェック

単項目チェックと同様に、VeeValidate、yupライブラリが提供する機能を利用して実現する。

また、相関項目チェックによく使用するAPI一覧を以下に示す。

| 論理名 | 物理名 | チェック内容 |
| --- | --- | --- |
| 一致 | oneOf | 指定された値と一致するかを検証する。後述のref関数と合わせて、別フィールドの値と一致するかなどの相関チェックを可能とする。 |
| 参照 | ref | 他の入力項目の値を参照するなどの相関チェックを可能とする。 |
| 条件分岐 | when | 特定の値が選択された場合に必須にするなどの条件分岐による相関チェックを可能とする。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| vee-validate | Vue.jsアプリケーションで入力チェックを提供するライブラリ。 |
| @vee-validate/yup | VeeValidateとyupを連携するためのライブラリ。 |
| yup | 入力チェック実行時の値の解析と検証を行うライブラリ。 |

### コンポーネント構成

コンポーネントの相関図と一覧を以下に示す。

- コンポーネント図

![](images/FW_S_CLIENT_03/image1.png)

- コンポーネント一覧

| コンポーネント名 | 説明           |
| --- | --- |
| View             | 画面。         |
| validation       | 入力チェック。 |

### 実現方式

VeeValidateライブラリはVue.jsに特化しており、入力チェックルールの作成、フォームの状態管理が容易である。

yupライブラリは再利用可能なスキーマ定義が可能で、組み込みの入力チェックを組み合わせるなどで、カスタム入力チェックの定義が容易に実現できる。

上記の理由から、VeeValidate、yupライブラリを使用し実現することとする。

VeeValidate、yupライブラリが提供する機能を利用し、入力チェックロジックをコンポーネントから分離し、再利用可能な入力チェックスキーマとして定義する。これにより、入力チェックの機能と入力エラーメッセージの表示を分離し、任意のスタイルで自由にメッセージの表示が可能となる。

VeeValidateで、フォームの送信時に入力チェックが実行される仕組みを実現する。詳細は[Handling Submissions](https://vee-validate.logaretm.com/v4/guide/composition-api/handling-forms/#handling-submissions)を参照。

VeeValidate のuseFormを使用することで、フォームの入力フィールドが変更されるたびに入力チェックが実行され、エラーメッセージがリアルタイムで表示・更新される仕組みを実現する。

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### VeeValidate、yupの標準機能

VeeValidateのAPI詳細は[VeeValidateの公式ドキュメント](https://vee-validate.logaretm.com/v4/guide/overview/)を参照のこと。また、yupのAPIは[yupの公式ドキュメント](https://github.com/jquense/yup?tab=readme-ov-file#yup)を参照のこと。

#### カスタム入力チェック

カスタム入力チェックはyupを拡張して提供するため、標準のyupライブラリではなく、本機能で提供する拡張したyupライブラリを使用する。

本機能で提供するyupライブラリは、標準のyupからデフォルトエラーメッセージの変更、カスタムメソッドの追加がされている。

カスタムメソッド追加後の単項目チェックのAPIは[<u>単項目チェックのAPI一覧</u>](#単項目チェックのAPI一覧)を参照のこと。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| yyskEmail | 入力文字列が「username@domain.com」形式であることを入力チェックする。 | I | エラーメッセージ | errorMessage | string |
| yyskEmail | 入力文字列が「username@domain.com」形式であることを入力チェックする。 | O | ― | ― | ― |
| fileNotEmpty | 添付ファイルの容量が0バイトより大きい値であることをチェックする。 | I | エラーメッセージ | errorMessage | string |
| fileNotEmpty | 添付ファイルの容量が0バイトより大きい値であることをチェックする。 | O | ― | ― | ― |
| fileSize | 添付ファイルの容量が指定の値以下であることをチェックする。 | I | 最大ファイルサイズ（MB） | limitSize | number |
| fileSize | 添付ファイルの容量が指定の値以下であることをチェックする。 | I | エラーメッセージ | errorMessage | string |
| fileSize | 添付ファイルの容量が指定の値以下であることをチェックする。 | O | ― | ― | ― |
| fileExtension | 添付ファイルの拡張子が指定された拡張子であることをチェックする。 | I | 拡張子 | allowedExtensions | []string |
| fileExtension | 添付ファイルの拡張子が指定された拡張子であることをチェックする。 | I | エラーメッセージ | errorMessage | string |
| fileExtension | 添付ファイルの拡張子が指定された拡張子であることをチェックする。 | O | ― | ― | ― |
| zipCode | 入力文字列が「xxx-xxxx」形式であることをチェックする。 | I | エラーメッセージ | errorMessage | string |
| zipCode | 入力文字列が「xxx-xxxx」形式であることをチェックする。 | O | ― | ― | ― |
| halfWidthAlphabet | 入力文字列が半角英字であることをチェックする。 | I | エラーメッセージ | errorMessage | string |
| halfWidthAlphabet | 入力文字列が半角英字であることをチェックする。 | O | ― | ― | ― |
| halfWidthNumber | 入力文字列が半角数字であることをチェックする。 | I | エラーメッセージ | errorMessage | string |
| halfWidthNumber | 入力文字列が半角数字であることをチェックする。 | O | ― | ― | ― |
| halfWidthAlphabetNumber | 入力文字列が半角英数字であることをチェックする。 | I | エラーメッセージ | errorMessage | string |
| halfWidthAlphabetNumber | 入力文字列が半角英数字であることをチェックする。 | O | ― | ― | ― |
| halfWidthAlphabetNumberSymbol | 入力文字列が半角英数記号であることをチェックする。 | I | エラーメッセージ | errorMessage | string |
| halfWidthAlphabetNumberSymbol | 入力文字列が半角英数記号であることをチェックする。 | O | ― | ― | ― |
| halfWidthKana | 入力文字列が半角カナ文字であることをチェックする。 | I | エラーメッセージ | errorMessage | string |
| halfWidthKana | 入力文字列が半角カナ文字であることをチェックする。 | O | ― | ― | ― |
| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| fullWidthKana | 入力文字列が全角カナ文字であることをチェックする。 | I | エラーメッセージ | errorMessage | string |
| fullWidthKana | 入力文字列が全角カナ文字であることをチェックする。 | O | ― | ― | ― |
| printableAscii | 入力文字列が印字可能ASCII文字（スペース含む）であることをチェックする。 | I | エラーメッセージ | errorMessage | string |
| printableAscii | 入力文字列が印字可能ASCII文字（スペース含む）であることをチェックする。 | O | ― | ― | ― |
| range | 入力文字列が指定された範囲内の数値であることをチェックする。 | I | 最小値 | min | number |
| range | 入力文字列が指定された範囲内の数値であることをチェックする。 | I | 最大値 | max | number |
| range | 入力文字列が指定された範囲内の数値であることをチェックする。 | I | エラーメッセージ | errorMessage | string |
| range | 入力文字列が指定された範囲内の数値であることをチェックする。 | O | ― | ― | ― |
| fixedStringLength | 指定の文字列長であることをチェックする。<br>※サロゲートペア対応 | I | 文字数 | length | number |
| fixedStringLength | 指定の文字列長であることをチェックする。<br>※サロゲートペア対応 | I | エラーメッセージ | errorMessage | string |
| fixedStringLength | 指定の文字列長であることをチェックする。<br>※サロゲートペア対応 | O | ― | ― | ― |
| maxStringLength | 指定の文字列長以内であることをチェックする。<br>※サロゲートペア対応 | I | 最大文字数 | max | number |
| maxStringLength | 指定の文字列長以内であることをチェックする。<br>※サロゲートペア対応 | I | エラーメッセージ | errorMessage | string |
| maxStringLength | 指定の文字列長以内であることをチェックする。<br>※サロゲートペア対応 | O | ― | ― | ― |
| minStringLength | 指定の文字列長以上であることをチェックする。<br>※サロゲートペア対応 | I | 最小文字数 | min | number |
| minStringLength | 指定の文字列長以上であることをチェックする。<br>※サロゲートペア対応 | I | エラーメッセージ | errorMessage | string |
| minStringLength | 指定の文字列長以上であることをチェックする。<br>※サロゲートペア対応 | O | ― | ― | ― |

###### fileNotEmpty(errorMessage: string)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| エラーメッセージ | errorMessage | string | 入力チェック失敗時のエラーメッセージを指定する。 |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ―          | ―          | ―        | ―    |

####### 処理ロジック

######## ファイルサイズチェック

ファイルサイズが0バイトより大きいかを確認する。

######## 結果返却

入力値をチェックし成否判定を行う。チェック失敗時にエラーメッセージを表示する。

####### 例外

なし。

###### fileSize(limitSize: number, errorMessage: string)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 最大ファイルサイズ | limitSize | number | ファイルの最大サイズを指定する。<br>※単位はMB |
| エラーメッセージ | errorMessage | string | 入力チェック失敗時のエラーメッセージを指定する。 |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ―          | ―          | ―        | ―    |

####### 処理ロジック

######## ファイルサイズチェック

添付ファイルの容量が、最大ファイルサイズ以下であることを確認する。

######## 結果返却

入力値をチェックし成否判定を行う。チェック失敗時にエラーメッセージを表示する。

####### 例外

なし。

###### fileExtension(allowedExtensions: \[\]string, errorMessage: string)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 拡張子 | allowedExtensions | \[\]string | 許可する拡張子を指定する。 |
| エラーメッセージ | errorMessage | string | 入力チェック失敗時のエラーメッセージを指定する。 |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ―          | ―          | ―        | ―    |

####### 処理ロジック

######## 拡張子チェック

ファイルの拡張子を確認する。

######## 結果返却

入力値をチェックし成否判定を行う。チェック失敗時にエラーメッセージを表示する。

####### 例外

なし。

###### yyskEmail(errorMessage: string)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| エラーメッセージ | errorMessage | string | 入力チェック失敗時のエラーメッセージを指定する。 |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ―          | ―          | ―        | ―    |

####### 処理ロジック

######## メールアドレス形式チェック

メールアドレスの形式が「example@domain.com」や「user.name@domain.co.jp」などの形式であることを確認する。

以下の正規表現にマッチするかをチェックする。

^(\[\w\\+\]+(?:\\\[\w\\+\]+)\*)@((?:\[\w-\]+\\)\*\w\[\w-\]{0,})\\(\[a-z\]{2,}(?:\\\[a-z\]{2})?)\$

- ローカル部

  - @より前の「(\[\w-\]+(?:\\\[\w-\]+)\*)」の部分。

  - 英数,_,-,.いずれか。ただし、頭に.は許可しない。

- ドメイン部１

  - 「@」、「\\」（ピリオド）で区切られる「((?:\[\w-\]+\\)\*\w\[\w-\]{0,})」の部分。

  - 英数,_,-,.いずれか。英数,_は必ず入る。

- ドメイン部２

  - 2つ目の「\\」（ピリオド）で区切られる「(\[a-z\]{2,}(?:\\\[a-z\]{2})?)」の部分。

  - 英字いずれか。「2文字以上 + . + 2文字」または「2文字以上」。

######## 結果返却

入力値をチェックし成否判定を行う。チェック失敗時にエラーメッセージを表示する。

####### 例外

なし。

###### zipCode(errorMessage: string)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| エラーメッセージ | errorMessage | string | 入力チェック失敗時のエラーメッセージを指定する。 |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ―          | ―          | ―        | ―    |

####### 処理ロジック

######## 郵便番号チェック

「xxx-xxxx」形式であることを確認する。

######## 結果返却

入力値をチェックし成否判定を行う。チェック失敗時にエラーメッセージを表示する。

####### 例外

なし。

###### range(min: number, max: number, errorMessage: string)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 最小値 | min | number | 範囲の最小値 |
| 最大値 | max | number | 範囲の最大値 |
| エラーメッセージ | errorMessage | string | 入力チェック失敗時のエラーメッセージを指定する。 |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ―          | ―          | ―        | ―    |

####### 処理ロジック

######## 範囲内チェック

入力文字列が指定した数値の範囲内であることを確認する。

######## 結果返却

入力値をチェックし成否判定を行う。チェック失敗時にエラーメッセージを表示する。

####### 例外

なし。

###### fixedStringLength(length: number, errorMessage: string)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 文字数 | length | number | 文字数 |
| エラーメッセージ | errorMessage | string | 入力チェック失敗時のエラーメッセージを指定する。 |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ―          | ―          | ―        | ―    |

####### 処理ロジック

######## 文字数チェック

入力文字列が指定した文字数と同じ文字数であることを確認する。

######## 結果返却

入力値をチェックし成否判定を行う。チェック失敗時にエラーメッセージを表示する。

####### 例外

なし。

###### maxStringLength(max: number, errorMessage: string)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 最大文字数 | max | number | 範囲の最大値 |
| エラーメッセージ | errorMessage | string | 入力チェック失敗時のエラーメッセージを指定する。 |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ―          | ―          | ―        | ―    |

####### 処理ロジック

######## 文字数チェック

入力文字列が指定した文字数の範囲内であることを確認する。

######## 結果返却

入力値をチェックし成否判定を行う。チェック失敗時にエラーメッセージを表示する。

####### 例外

なし。

###### minStringLength(min: number, errorMessage: string)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 最小文字数 | min | number | 範囲の最小値 |
| エラーメッセージ | errorMessage | string | 入力チェック失敗時のエラーメッセージを指定する。 |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ―          | ―          | ―        | ―    |

####### 処理ロジック

######## 文字数チェック

入力文字列が指定した文字数以上であることを確認する。

######## 結果返却

入力値をチェックし成否判定を行う。チェック失敗時にエラーメッセージを表示する。

####### 例外

なし。

###### halfWidthAlphabet(errorMessage: string)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| エラーメッセージ | errorMessage | string | 入力チェック失敗時のエラーメッセージを指定する。 |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ―          | ―          | ―        | ―    |

####### 処理ロジック

######## 半角英字チェック

入力文字列が半角英字であることを確認する。

######## 結果返却

入力値をチェックし成否判定を行う。チェック失敗時にエラーメッセージを表示する。

####### 例外

なし。

###### halfWidthNumber(errorMessage: string)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| エラーメッセージ | errorMessage | string | 入力チェック失敗時のエラーメッセージを指定する。 |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ―          | ―          | ―        | ―    |

####### 処理ロジック

######## 半角数字チェック

入力文字列が半角数字であることを確認する。

######## 結果返却

入力値をチェックし成否判定を行う。チェック失敗時にエラーメッセージを表示する。

####### 例外

なし。

###### halfWidthAlphabetNumber(errorMessage: string)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| エラーメッセージ | errorMessage | string | 入力チェック失敗時のエラーメッセージを指定する。 |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ―          | ―          | ―        | ―    |

####### 処理ロジック

######## 半角英数字チェック

入力文字列が半角英数字であることを確認する。

######## 結果返却

入力値をチェックし成否判定を行う。チェック失敗時にエラーメッセージを表示する。

####### 例外

なし。

###### halfWidthAlphabetNumberSymbol(errorMessage: string)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| エラーメッセージ | errorMessage | string | 入力チェック失敗時のエラーメッセージを指定する。 |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ―          | ―          | ―        | ―    |

####### 処理ロジック

######## 半角英数記号チェック

入力文字列が半角英数記号であることを確認する。

######## 結果返却

入力値をチェックし成否判定を行う。チェック失敗時にエラーメッセージを表示する。

####### 例外

なし。

###### halfWidthKana(errorMessage: string)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| エラーメッセージ | errorMessage | string | 入力チェック失敗時のエラーメッセージを指定する。 |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ―          | ―          | ―        | ―    |

####### 処理ロジック

######## 半角カナ文字チェック

入力文字列が半角カナ文字であることを確認する。

######## 結果返却

入力値をチェックし成否判定を行う。チェック失敗時にエラーメッセージを表示する。

####### 例外

なし。

###### fullWidthKana(errorMessage: string)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| エラーメッセージ | errorMessage | string | 入力チェック失敗時のエラーメッセージを指定する。 |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ―          | ―          | ―        | ―    |

####### 処理ロジック

######## 全角カナ文字チェック

入力文字列が全角カナ文字であることを確認する。

######## 結果返却

入力値をチェックし成否判定を行う。チェック失敗時にエラーメッセージを表示する。

####### 例外

なし。

###### printableAscii(errorMessage: string)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| エラーメッセージ | errorMessage | string | 入力チェック失敗時のエラーメッセージを指定する。 |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ―          | ―          | ―        | ―    |

####### 処理ロジック

######## 印字可能ASCII文字チェック

入力文字列が印字可能ASCII文字であることを確認する。

######## 結果返却

入力値をチェックし成否判定を行う。チェック失敗時にエラーメッセージを表示する。

####### 例外

なし。

### プロパティ／環境変数

VeeValidateはバリデーションタイミングをオプションでグローバルに管理している。

VeeValidateのバリデーション設定を変更することで、入力チェックが走るタイミングを任意に変更可能となる。基本的に一度変更することでグローバルな設定が変更されるため、初期化時に一度だけ変更すればよい。

オプションや、詳細は[バリデーションの設定](https://vee-validate.logaretm.com/v4/api/configuration/)を参照。

### 入力エラーメッセージ定義ファイル

以下の通り、入力チェックのエラーメッセージを、システム全体で統一したエラーメッセージに設定する必要がある。

#### yup標準提供の入力チェックルールの場合

yup標準の入力チェックのデフォルトのエラーメッセージは英語のメッセージであるため、setLocaleによるメッセージの国際化（i18n)対応の機能を利用して、メッセージを変更する。

LocaleObjectでデフォルトメッセージを定義し、setLocaleで設定することで適用される。一度設定するとコンポーネント全体で有効になるため、基本的に初期化時に一度変更するのみでよい。

設定方法の詳細は[yupのLocalization and i18nドキュメント](https://github.com/jquense/yup?tab=readme-ov-file#localization-and-i18n)を参照のこと。

#### 本機能が提供するカスタム入力チェックルールの場合

setLocaleでのデフォルトメッセージの変更は、yup標準の入力チェックにのみ適用できないため、本機能が提供するカスタム入力チェックルールでのデフォルトメッセージの変更の場合は、対象チェックルールのメソッドの呼び出し時にメッセージを設定する必要がある。利用例も併せて参照すること。

### 利用を避ける標準機能のチェックルール

以下にyup標準で提供されるメソッドのうち、利用を推奨しないものを列挙する。

| メソッド | チェック内容 | 利用を推奨しない理由 |
| --- | --- | --- |
| length | 文字列の長さが指定した文字数であること。 | 本システムが扱う文字集合にはサロゲートペアが含まれており、yup標準メソッドはString.lengthで文字数の判定を行う。String.lengthはサロゲートペアに対応した長さチェックができないため。 |
| min | 文字列の長さが指定した文字数以上であること。 | 本システムが扱う文字集合にはサロゲートペアが含まれており、yup標準メソッドはString.lengthで文字数の判定を行う。String.lengthはサロゲートペアに対応した長さチェックができないため。 |
| max | 文字列の長さが指定した文字数以内であること。 | 本システムが扱う文字集合にはサロゲートペアが含まれており、yup標準メソッドはString.lengthで文字数の判定を行う。String.lengthはサロゲートペアに対応した長さチェックができないため。 |
| email | Eメールアドレスとして適切であること。 | 厳密にRFC2822に準拠していることチェックするものではなく、また、実際にはRFC2822に準拠しないEメールアドレスが利用されている現状がある。また、本システムでは、サーバ側の入力チェックルールとチェック内容を合わせた実装を用意するため使用しないこととした。 |

## 利用例

本機能の利用例を以下に示す。

### 単項目チェックの実装例

本項で示す単項目チェックの実装例は、ユーザーIDとパスワードを入力して、登録ボタンを押下することで後続処理が実行される入力フォームの実装例である。

各入力項目は、以下の例とする。

- ユーザーID

  - 必須

  - 7桁

- パスワード

  - 必須

  - ８桁以上

  - 半角英数記号

#### 入力エラーメッセージ定義ファイルの実装

import type \* as yup from 'yup' // (1)

// (2)

export const mixed: yup.LocaleObject\['mixed'\] = {

  default: ({ label }) =\> (label ? label + 'の' : '') + '値が不正です。',

  required: ({ label }) =\> (label ? label + 'は' : '') + '必須入力です。',

}

export const string: yup.LocaleObject\['string'\] = {

  required: ({ label }) =\> (label ? label + 'は' : '') + '必須入力です。',

  matches: ({ label, regex }) =\>

    (label ? label + 'は' : '') + \`以下の形式である必要があります。: \${regex}\`,

}

export const number: yup.LocaleObject\['number'\] = {

  min: ({ label, min }) =\> (label ? label + 'には' : '') + \`\${min}以上の数のみ入力可能です\`,

  max: ({ label, max }) =\> (label ? label + 'には' : '') + \`\${max}以下の数のみ入力可能です\`,

}

// (2)

export const messages: yup.LocaleObject = {

  mixed,

  string,

  number,

}

yup標準の入力チェックルールのエラーのメッセージ定義部分の実装例

（/usecases/shared/messages/validation-messages.ts）

1)  yupライブラリをimportする。

2)  入力チェック失敗時のデフォルトエラーメッセージの設定。

#### 入力エラーメッセージ定義適用の実装

入力エラーメッセージ定義適用部分の実装例

import { yup } from 'yysk-client-fw' // (1)

import \* as ja from '@/usecases/shared/messages/validation_messages_ja' // (2)

// (3)

yup.setLocale(ja.messages)

（main.ts）

1)  ソフトウェアフレームワーク機能で型定義を拡張したyupをimportする。

2)  入力エラーメッセージ定義をimportする。

3)  入力エラーメッセージ定義の適用。以降はyupライブラリを使用した際の入力チェック失敗時のエラーメッセージに定義されたメッセージが出力される。

#### VeeValidateのバリデーション設定

import { configure } from 'vee-validate' // (1)

// (2)

configure({

  validateOnModelUpdate: false,

})

バリデーション設定の実装例

1)  vee-validateをimportする。

2)  入力チェックのグローバル設定の変更。実装例ではv-modelの更新時のバリデーション実行設定をオフにしている。

#### 入力フォームのチェックの実装

\<script setup lang="ts"\>

import { useForm } from 'vee-validate'; // (1)

import { yup } from 'yysk-client-fw'; // (2)

const { handleSubmit, errors, defineField } = useForm({  // (3)

  validationSchema: yup.object({

    userid: yup.string()

      .label('ユーザーID')

      .required() // (4)

      .fixedStringLength(7),

    password: yup.string()

      .label('パスワード')

      .required()

      .minStringLength(8)

      .halfwidthAlphabetNumberSymbol('パスワードは半角英数記号以外を含めることはできません'), // (5)

  }),

});

const \[ userid \] = defineField('userid'); // (6)

const \[ password \] = defineField('password'); // (6)

// (7)

const onValidSubmit = async () =\> {

// 入力チェック成功時のクライアント処理を実装

};

const onInvalidSubmit = () =\> {

// 入力エラー時の処理があれば実装（エラーメッセージ表示は自動で実施されるので実装不要）

};

const onSubmit = handleSubmit(onValidSubmit, onInvalidSubmit);

\</script\>

\<script\>部分の実装例

1)  vee-validateをimportする。

2)  ソフトウェアフレームワーク機能で型定義を拡張したyupをimportする。

3)  useFormを使用しフォームおよび入力チェックルールを定義する。

4)  入力チェック時に引数にエラーメッセージを設定しない場合、通常、入力エラーメッセージ定義ファイルに定義したデフォルトの日本語のメッセージが使用される。個別にメッセージを変更する場合には引数で明示的に指定する。yupの標準ルールの場合はlabelを指定することでフィールド名も指定の日本語で表示される。

5)  カスタム入力チェックの呼び出し。使用可能な入力チェックについては[単項目チェックのAPI一覧](#単項目チェックのAPI一覧)を参照のこと。エラーメッセージを変更する場合には引数で明示的に指定する。

6)  defineFieldを使用し入力フィールドとの紐づけをする。これにより、入力フィールドの状態を監視し、値が変更されるたびに入力チェックを実施する。defineFieldは配列を返すため、分割代入を使用して値を取得する（例：const \[userid\] = defineField('userid')）。返される配列の1番目の要素はフィールドの値、2番目の要素はメタデータ（touched, dirty, valid等の状態情報）となっている。

この基本的な機能に加えて、動的なフィールド名の設定やフィールドのリセットなどの制御が可能なuseFieldも用意されている。基本的にはdefineFieldを使用し、詳細な制御が必要な場合はuseFieldを使用する。useFieldの使用例については[useField関数を使用した実装](#usefield関数を使用した実装)を参照のこと。

7)  handleSubmitを利用し、入力チェック成功の処理を記載する。任意で入力エラー時の処理を記載することができる。エラーメッセージ表示は、HTMLテンプレート側のバインド設定により自動で実施されるので、実装不要である。

#### HTMLテンプレートの実装

\<template\>

  \<form @submit="onSubmit"\>\<!-- (1) --\>

    \<div\>

      \<label for="userid"\>ユーザーID:\</label\>

      \<input type="text" id="userid" v-model="userid" /\> \<!-- (2) --\>

      \<span v-if="errors.userid"\>{{ errors.userid }}\</span\> \<!-- (3) --\>

    \</div\>

    \<div\>

      \<label for="password"\>パスワード:\</label\>

      \<input type="text" id="password" v-model="password" /\> \<!-- (2) --\>

      \<span v-if="errors.password"\>{{ errors.password }}\</span\> \<!-- (3) --\>

    \</div\>

    \<button type="submit"\>登録\</button\> \<!-- (4) --\>

  \</form\>

\</template\>

\<template\>部分の実装例

1)  formの@submitで、submitイベントとonSubmitハンドラ関数（VeeValidateのhandleSubmitを参照している）を紐づける。

なお、通常は、「@submit.prevent」といったprevent修飾子が必要だが、VeeValidateのhandleSubmit関数を利用する場合は、デフォルトのフォーム送信操作を自動的にキャンセルしてれる（event.preventDefault()される）ため、「@submit」として.privent修飾子を省略可能である。詳細は[VeeValidateの公式ガイド](https://vee-validate.logaretm.com/v4/guide/composition-api/handling-forms/#javascript-submissions-ajax)を参照のこと。

なお、ボタンが複数ある場合等、ボタンごとに処理を分けたい時には、buttonの@clickで、clickイベントとハンドラ関数を紐づけて実装してもよい。

2)  v-modelで入力フォームとフィールドを双方向バインドする。

3)  (1)でバインドした値の入力チェックでエラーが発生した場合、エラーメッセージを表示するようメッセージ表示エリアを定義する。エラーメッセージはVeeValidateにより生成され、「errors.（フィールド名）」で取得できる。

4)  ボタンクリック時にonSubmitハンドラ関数が実行されるため、VeeValidateのhandleSubmitが実行することで入力チェック処理が実施される。入力チェック正常の場合、後続の動作を実行する。

#### useField関数を使用した実装

入力フォームとVeeValidateのバインディングは、通常useForm関数の戻り値として取得したdefineField関数を使用して行う。

一方、useField関数を使用することで、以下のような実装が可能である。

- 動的なフィールド名の設定

入力用のUIコンポーネント側にVeeValidateのバインド定義を含めることで、画面側でのフィールド定義を不要にすることができる。

詳細は[VeeValidate公式ガイド](https://vee-validate.logaretm.com/v4/guide/composition-api/custom-inputs/#creating-a-custom-input-component)を参照のこと。

- フィールド単位での詳細な制御

入力値のリセットや、バリデーションの実行タイミングの制御、フィールドの状態（dirty、touched等）の個別管理が可能である。

詳細は[VeeValidate APIリファレンス](https://vee-validate.logaretm.com/v4/api/use-field/#composable-api)を参照のこと。

以下に、動的なフィールド名の設定を行う入力コンポーネントの実装例を示す。

このコンポーネントは、propsで渡されたname属性を基に動的にバリデーションルールを設定し、入力フィールドとバリデーションを紐付ける。

\<script setup lang="ts"\>

import { defineProps } from 'vue'

import { useField, useForm } from 'vee-validate' // (1)

import { yup } from 'yysk-client-fw'

// propsやemit、変数定義等を実装

const { errors } = useForm({

  validationSchema: yup.object({

    \[props.name\]: yup.string()  // (2)

      .label(props.label)

      .required('この項目は必須です')

      .halfWidthAlphabetNumberSymbol('半角英数記号以外を含めることは出来ません。')

  })

})

const { value } = useField(props.name) // (3)

\</script\>

\<template\>

  \<input type="text" :id="name" v-model="value" /\> \<!-- (4) --\>

  \<!-- その他のUI要素を実装 --\>

\</template\>

1)  vee-validateから、useField関数をインポートする。

2)  propsで渡されたnameをバリデーションルールのフィールド名として使用する。

3)  useField関数にprops.nameを指定し、valueとバリデーションルールを紐付ける。

valueには、コンポーネント内で値の用途を明確にしたい場合に分割代入で名前を付けることができる（例：const { value: inputValue } = useField(props.name)）。

4)  useFieldから取得したvalueをv-modelに指定することで、入力フィールドにバリデーションチェックが適用される。

valueに名前を付けた場合は、その名前をv-modelに指定する（例：v-model="inputValue"）。

### 相関項目チェックの実装例

本項で示す相関項目チェックの実装例は、パスワード、パスワード（確認用）と区分、区分詳細を入力して、登録ボタンを押下することで後続処理が実行される入力フォームの実装例である。

- パスワードとパスワード（確認用）が一致する

- 区分が1の時には、区分詳細が必須項目

#### 入力エラーメッセージ定義ファイルの実装

[<u>入力エラーメッセージ定義ファイルの実装</u>を参照](#入力エラーメッセージ定義ファイルの実装)

#### 入力エラーメッセージ定義適用の実装

[<u>入力エラーメッセージ定義適用の実装</u>を参照](#入力エラーメッセージ定義適用の実装)

#### VeeValidateのバリデーション設定

[<u>VeeValidateのバリデーション設定</u>](#veevalidateのバリデーション設定)を参照

#### 入力フォームのチェックの実装

\<script\>部分の実装例

\<script setup lang="ts"\>

import { useForm } from 'vee-validate';

import { yup } from 'yysk-client-fw';

const { handleSubmit, errors } = useForm({

  validationSchema: yup.object({

    password: yup.string()

      .label('パスワード')

      .required(),

    password2: yup.string()

      .label('パスワード確認用')

      .required()

      .oneOf(\[yup.ref('password')\], 'パスワードと一致しません'), // (1)

    category: yup.string()

      .label('区分')

      .required(),

    categoryDetail: yup.string()

      .when('category', { // (2)

        is: '1',

        then: (validationSchema) =\> validationSchema.required('区分1の場合は必須です'),

        otherwise: (validationSchema) =\> validationSchema.notRequired(),

    }),

  }),

});

const \[password\] = defineField('password'); // (3)

const \[password2\] = defineField('password2'); // (3)

const \[category\] = defineField('category'); // (3)

const \[categoryDetail\] = defineField('categoryDetail'); // (3)

const handleSubmitForm = handleSubmit((value) =\> {

   

});

\</script\>

1)  refを使用し、パスワードを参照。oneOfを使用し、パスワードと一致するかを確認する。refを使用して参照することで、パスワードを変更するたびにパスワード確認用と一致するかを判定することが可能となる。

・・・

const { handleSubmit, errors } = useForm({

    validationSchema: yup.object({

      category: yup.string()

        .label('区分')

        .required(),

      categoryDetail: yup.string()

        .when('category', {

          is: '1',

          then: (validationSchema) =\> validationSchema

            .required('区分1の場合は必須です')

            .fixedStringLength(3, '区分1の場合は3文字で設定してください'),

          otherwise: (validationSchema) =\> validationSchema

            .when('category', {

              is: '2',

              then: (validationSchema) =\> validationSchema

                .required('区分2の場合は必須です')

                .fixedStringLength(2, '区分2の場合は2文字で設定してください'),

              otherwise: (validationSchema) =\> validationSchema,

          }),

      }),

    }),

  });

  }),

});

const { value: password } = useField('password');

const { value: password2 } = useField('password2');

const { value: category } = useField('category');

const { value: categoryDetail } = useField('categoryDetail');

const handleSubmitForm = handleSubmit((value) =\> {

    // (3)

});

\</script\>

whenを使用し、区分に対して、チェックを実施するかを設定する。上の例の場合、区分が1の場合に必須チェックを実施し、それ以外の場合、必須としないような作りとなっている。

より複雑な条件を設定したい場合、whenを追加することで実現可能となる。以下の例は、whenを使用し区分1の場合3文字で、区分2の場合2文字でチェックする例。

2)  defineFieldを使用し入力フィールドとの紐づけをする。これにより、入力フィールドの状態を監視し、値が変更されるたびに入力チェックを実施する。defineFieldは配列を返すため、分割代入を使用して値を取得する（例：const \[password\] = defineField(' password ')）。返される配列の1番目の要素はフィールドの値、2番目の要素はメタデータ（touched, dirty, valid等の状態情報）となっている。

単項目チェックと同様にuseFieldを使用することも可能である。useFieldの使用例については[useField関数を使用した実装](#usefield関数を使用した実装-1)を参照のこと。

#### HTMLテンプレートの実装

\<template\>

    \<form @submit="handleSubmitForm"\>

      \<div\>

        \<label for="password"\>パスワード:\</label\>

        \<input type="text" id="password" v-model="password" /\>

        \<span v-if="errors.password"\>{{ errors.password }}\</span\>

      \</div\>

      \<div\>

        \<label for="password2"\>パスワード確認用:\</label\>

        \<input type="text" id="password2" v-model="password2" /\> \<!-- (1) --\>

        \<span v-if="errors.password2"\>{{ errors.password2 }}\</span\> \<!-- (1) --\>

      \</div\>

    \<div\>

      \<label for="category"\>区分:\</label\>

      \<select id="category" v-model="category"\>

        \<option value="1"\>区分1\</option\>

        \<option value="2"\>区分2\</option\>

      \</select\>

      \<span v-if="errors.category"\>{{ errors.category }}\</span\>

    \</div\>

    \<div\>

      \<label for="categoryDetail"\>区分詳細:\</label\>

      \<input type="text" id="categoryDetail" v-model="categoryDetail" /\>

      \<span v-if="errors.categoryDetail"\>{{ errors.categoryDetail }}\</span\>

    \</div\>

      \<button type="submit"\>登録\</button\>

    \</form\>

  \</template\>

\<template\>部分の実装例

1)  v-modelで入力フォームをバインドし、エラー発生時に出力する。templateの構造は単項目チェックで示した内容と同等でよく、相関チェック特有の設定はない。

#### useField関数を使用した実装

相関項目チェックにおいても単項目チェックと同様にuseField関数を使用することができる。useField関数に関する詳細は[useField関数を使用した実装](#usefield関数を使用した実装)を参照のこと。

以下に、開始日と終了日の期間チェックを行うコンポーネントでの実装例を示す。

\<script setup lang="ts"\>

import { defineProps } from 'vue'

import { useField, useForm } from 'vee-validate' // (1)

import { yup } from 'yysk-client-fw'

// propsやemit、変数定義等を実装

const { errors } = useForm({

  validationSchema: yup.object({

    \[props.startName\]: yup.date()  // (2)

      .label(props.startLabel)

      .required(),

    \[props.endName\]: yup.date()    // (2)

      .label(props.endLabel)

      .required()

      .min(yup.ref(props.startName), '終了日は開始日以降の日付を指定してください')

  })

})

const { value: startDate } = useField(props.startName) // (3)

const { value: endDate } = useField(props.endName) // (3)

\</script\>

\<template\>

  \<input :type="type" :id="startName" v-model="startDate" /\> \<!-- (4) --\>

  \<input :type="type" :id="endName" v-model="endDate" /\> \<!-- (4) --\>

  \<!-- その他のUI要素を実装 --\>

\</template\>

1)  vee-validateから、useField関数をインポートする。

2)  propsで渡されたnameをバリデーションルールのフィールド名として使用する。

3)  useField関数にprops.nameを指定し、valueとバリデーションルールを紐付ける。複数の入力値を扱うため、分割代入でvalueに名前を付ける。

4)  useFieldから取得したvalueをv-modelに指定することで、入力フィールドにバリデーションチェックが適用される。

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

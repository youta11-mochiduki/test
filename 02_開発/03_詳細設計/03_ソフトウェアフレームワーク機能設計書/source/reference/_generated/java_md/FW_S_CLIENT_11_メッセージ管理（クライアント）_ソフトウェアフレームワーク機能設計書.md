# ソフトウェアフレームワーク機能設計書（FW_S_CLIENT_11：メッセージ管理（クライアント））

## 機能概要

### 概要

エラーメッセージ・通知メッセージ・確認ダイアログなど、アプリケーション内で使用されるメッセージを統一的に管理する。本機能では、定義されたメッセージIDを基に、アプリケーション内で使用するメッセージを統一的に取得できるようにする。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| メッセージ定義読込 | Message.load&lt;T extends { [key: string]: string }&gt;(messages: T): voidメソッド | インスタンス生成時の初期化処理をする。<br>messagesに使用するメッセージの定義を設定する。 |
| メッセージ取得 | Message.getMessage(messageId: string, replaceElements?: string[]): stringメソッド | メッセージIDに紐づくメッセージ値を取得し返却する。 |

## 機能実現方式

### 利用ライブラリ

なし。

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

- Messageパッケージコンポーネント図

![](images/FW_S_CLIENT_11/image1.png)

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| messages | Message | メッセージ管理のためのクラス。シングルトンパターンで実装され、アプリケーション全体で1つのインスタンスを共有する。 |

### 実現方式

### Messageクラス

シングルトンパターンで実装するため、コンストラクタはprivateアクセス修飾子を付与し定義することで外部からのインスタンス生成を制限する。

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### メッセージ管理

##### Messageクラス

本機能が提供するメソッドの一覧を以下に示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| メッセージ定義読込 | Message.load | I | メッセージリスト | messages | T extends { [key: string]: string } |
| メッセージ定義読込 | Message.load | O | ― | ― | ― |
| メッセージ取得 | Message. getMessage | I | メッセージID | messageId | string |
| メッセージ取得 | Message. getMessage | I | 置換文字列配列 | replaceElements | string[] |
| メッセージ取得 | Message. getMessage | O | メッセージ | ― | string |

###### Message.load\<T extends { \[key: string\]: string }\>(messages: T): voidメソッド

staticメソッドとして定義され、インスタンスを生成せずに呼び出すことができる。

####### 事前条件

なし。

####### 入力情報

| 論理項目名       | 物理項目名 | データ型 | 備考                                 |
| --- | --- | --- | --- |
| メッセージリスト | messages   | T        | 使用するメッセージの定義を設定する。 |

####### 出力情報

なし。

####### 処理ロジック

1.  メッセージリストのマージ

入力情報で受け取った業務APで使用するメッセージリストに、ソフトウェアフレームワーク機能で使用するメッセージリストをマージする。

2.  インスタンスの生成

引数で受け取ったオブジェクトを使用して自己インスタンス化を行い、staticなインスタンス変数instanceに保持する。

####### 例外

なし。

###### Message.getMessage(messageId: string, replaceElements?: string\[\]): stringメソッド

staticメソッドとして定義され、インスタンスを生成せずに呼び出すことができる。

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| メッセージID | messageId | keyof T | コンストラクタで設定されたオブジェクトのキーのみを許容する型 |
| 置換文字列配列 | replaceElements | string \[\] | 省略可能 |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考                           |
| --- | --- | --- | --- |
| メッセージ | \-         | string   | 置換処理済みのメッセージ文字列 |

####### 処理ロジック

######## インスタンス生成確認

インスタンスが生成されていない場合、メッセージIDとプレースホルダーを返却する。

また、開発向けにwarnログでメッセージを出力する。

######## メッセージIDの存在確認

指定されたメッセージIDが存在しない場合、メッセージIDとプレースホルダーを返却する。

また、開発向けにwarnログでメッセージを出力する。

######## メッセージの取得

指定されたメッセージIDに紐づくメッセージを、インスタンス変数instanceのmessagesから取得する。

######## プレースホルダーの置換

置換文字列配列が指定されている場合、メッセージ内の{0}, {1}...のプレースホルダーを配列の要素で順次置換する。

######## メッセージの返却

置換処理済みのメッセージを返却する。

####### 例外

なし。

### プロパティ／環境変数

なし。

## 利用例

本機能の利用例を以下に示す。

### メッセージリストの作成

メッセージリストは、メッセージIDとメッセージ文字列の定義を分けて作成する。これにより、画面やロジックで使用する際にID定数のみを参照する形となり、文言修正時の影響範囲を限定できるため、保守性や可読性の向上を目的としている。メッセージIDは定数として定義し、アプリケーション内で使用する際はこの定数を使用する。

// 共通メッセージID（アプリ側から参照する定数）

export const COMMON_MESSAGE_ID = {

  I_COMMON_001: 'i.common.001',

  I_COMMON_002: 'i.common.002',

  W_COMMON_001: 'w.common.001',

  E_COMMON_001: 'e.common.001'

} as const

// 共通メッセージ一覧（ID → メッセージ文字列）

export const COMMON_MESSAGE_LIST = {

  \[COMMON_MESSAGE_ID.I_COMMON_001\]: '処理が完了しました。',

  \[COMMON_MESSAGE_ID.I_COMMON_002\]: '{0}の登録が完了しました。',

  \[COMMON_MESSAGE_ID.W_COMMON_001\]: '入力内容に不備があります。確認してください。',

  \[COMMON_MESSAGE_ID.E_COMMON_001\]: 'システムエラーが発生しました。'

} as const

メッセージリストファイル実装例

### アプリケーション起動時のメッセージ定義読み込み

単一のインスタンスでメッセージを管理するため、メッセージ定義の読み込みは1か所のみで行う必要がある。読み込み箇所に関しては、メッセージ機能を使用する前に初期化を行うため、アプリケーション起動時の処理を記述するmain.tsに実装することを推奨する。複数の業務や機能に分けてメッセージ定義する場合は、それらを結合してからMessageクラスのstaticメソッドであるloadメソッドに渡す。

また、loadメソッドを複数回実行すると、メッセージ定義のリスト全体が最後に読み込んだメッセージ定義で上書きされることに注意が必要である。

- main.tsの実装例

import { createApp } from 'vue'

import App from './App.vue'

import { Message } from 'yysk-client-fw' // (1)

import { COMMON_MESSAGE_LIST } from './usecases/shared/messages/messageList'

import { VACCINATION_MESSAGE_LIST } from './usecases/vaccination/shared/messages/messageList'

import { BILLING_MESSAGE_LIST } from './usecases/billing/shared/messages/messageList'

// スプレッド構文を使用してメッセージ定義を結合

const MESSAGE_LIST = {

  ...COMMON_MESSAGE_LIST,

  ...VACCINATION_MESSAGE_LIST,

  ...BILLING_MESSAGE_LIST

}

Message.load(MESSAGE_LIST) // (2)

const app = createApp(App)

// app.use等のアプリケーションの設定を記載

app.mount('#app')

1)  メッセージ機能を使用するために必要なライブラリをインポート。

2)  結合したメッセージ定義を読み込む。

### コンポーネントでのメッセージ取得

MessageクラスのstaticメソッドであるgetMessageメソッドにより、メッセージID定数を指定してメッセージを取得する。必要に応じてプレースホルダーの置換も可能である。

\<script setup lang="ts"\>

import { ref } from 'vue'

import { Message } from 'yysk-client-fw' // (1)

import { VACCINATION_MESSAGE_ID } from './usecases/vaccination/shared/messages/messageList' // (2)

const message1 = ref('')

const message2 = ref('')

const checkType = () =\> {

  message1.value = Message.getMessage(VACCINATION_MESSAGE_ID.I_A01_001) // (3)

  message2.value = Message.getMessage(VACCINATION_MESSAGE_ID.I_A01_002, \['置換文字'\]) // (4)

}

\</script\>

getMessage()の実装例

1)  メッセージ機能を使用するために必要なライブラリをインポート。

2)  メッセージIDの定数をインポート。

3)  パラメータ置換が不要なメッセージを取得。getMessage()の第1引数にメッセージID定数を指定。

4)  パラメータ置換が必要なメッセージを取得。getMessage()の第2引数に配列を指定し、メッセージ内の{0}, {1}...のプレースホルダーを配列の要素で順次置換する。

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

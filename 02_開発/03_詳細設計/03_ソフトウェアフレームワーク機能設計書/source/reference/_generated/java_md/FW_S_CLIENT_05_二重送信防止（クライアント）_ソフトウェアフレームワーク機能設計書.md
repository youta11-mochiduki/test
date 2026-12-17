# ソフトウェアフレームワーク機能設計書（FW_S_CLIENT_05：二重送信防止（クライアント））

## 機能概要

### 概要

ボタンのダブルクリック等により同じ処理が誤って複数回更新処理が実行される等、ユーザの誤操作等による不正画面遷移を防止する。

### API一覧

ボタン押下時の処理中は非活性にすることで、二重送信防止策を実現する。本機能では、ボタンの活性状態の取得・更新、クライアントの処理状態を取得するAPIを提供する。

#### ボタンの非活性/活性化

Web APIが提供するHTMLButtonElementのdisabled属性を利用するため、独自のAPIを提供する必要はない。

詳細は [HTMLButtonElement: disabled プロパティ](https://developer.mozilla.org/ja/docs/Web/API/HTMLButtonElement/disabled)を参照。

#### クライアント処理状態の取得

formの処理状態の取得は、「FW_S_CLIENT_03_入力チェック（クライアント）」機能のライブラリVeeValidateが持つ標準機能のAPIを使用する。

formの送信イベント処理の状態をisSubmittingという変数で管理しており、isSubmittingとボタンのdispabed属性とバインドすることで、クライアント処理実行中はボタンを非活性にし、完了時は自動で活性に戻るといったことが容易に実現できる。

VeeValidateのisSummitingの詳細は[VeeValidateの公式ドキュメント](https://vee-validate.logaretm.com/v4/guide/composition-api/handling-forms/#submission-progress)を参照のこと。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明                                                       |
| --- | --- |
| vee-validate | Vue.jsアプリケーションで入力チェックを提供するライブラリ。 |

### コンポーネント構成

なし。

### 実現方式

VeeValidateのuseFormから取得したhandleSubmitとisSubmittingを使用することで、二重送信防止の状態管理を実現する。

isSubmittingは実行中の状態を管理し、処理をhandleSubmitでラップすることで、処理方式（同期・非同期）や処理結果（成功・失敗）に関わらず、handleSubmit実行中はボタンを非活性にし、完了時は自動で活性に戻る。

VeeValidateにおけるhandleSubmitとisSubmittingの挙動については[VeeValidateの公式ドキュメント](https://vee-validate.logaretm.com/v4/guide/composition-api/handling-forms/#submission-behavior)を参照のこと。

## 機能詳細

### API仕様

特になし。

VeeValidateのisSummitingの詳細は[VeeValidateの公式ドキュメント](https://vee-validate.logaretm.com/v4/guide/composition-api/handling-forms/#submission-progress)を参照のこと。

### プロパティ／環境変数

なし。

## 利用例

本機能の利用例を以下に示す。

### ボタン押下時の処理の実装

VueのSFCの\<script\>部分の実装例

\<script setup lang="ts"\>

import { useForm } from 'vee-validate'

const { handleSubmit, isSubmitting } = useForm() // (1)

const onSubmit = handleSubmit( () =\> { // (2)

    // ボタン押下時の処理をここに記載する

})

\</script\>

1)  VeeValidateのuseFormからhandleSubmitとisSubmittingを取得。

2)  同期、非同期処理ともに、handleSubmitでラップし、ボタン押下時の処理をアロー関数内に記述する。

上記は、同期の例。非同期の場合は、アロー関数で記載する際、async/awaitを用いること。

### HTMLテンプレートの実装

\<template\>

\<!-- (1) ---\>

\<form @submit="onSubmit"\>

・・・

\<!-- (2) --\>

\<button :disabled=" isSubmitting " \>登録 \</button\>

\<button :disabled=" isSubmitting "\>キャンセル\</button\>

\</form\>

\</template\>

VueのSFCの\<template\>部分の実装例

1)  formの作成例。v-on:submit(@submit)で、formのsubmitイベント時に、onSubmit（handleSubmitを使って作成したメソッドハンドラ）の処理を実行するよう設定する。

    - buttonの@clickイベント側にハンドラを設定するやり方もある。

2)  ボタン作成時の設定例。v-bind:disabled(:disabled)で、disabled属性にisSubmittingをバインドする。これにより、formのsubmit処理中は非活性となる。

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

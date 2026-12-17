# ソフトウェアフレームワーク機能設計書（FW_S_CLIENT_04：イベント処理制御）

## 機能概要

### 概要

初期画面表示やクリック時等のイベントに対して、一連のクライアント処理を起動する。

### API一覧

Vue.jsの標準機能を使用し、イベント処理制御の実現が可能なため、独自のAPIを提供しない。利用する機能については以下を参照のこと。

- \<script setup\>：[Vue.js公式ガイドの\<script setup\>](https://ja.vuejs.org/api/sfc-script-setup#script-setup)

  - Composition API を使用して、画面、画面部品等のコンポーネントに対する初期表示時の処理や、イベント発火時のクライアント処理のメソッドを定義する。

- v-on ディレクティブ：[Vue.js公式ガイドのv-onディレクティブ](https://ja.vuejs.org/guide/essentials/event-handling#listening-to-events)

  - v-on:click（または@click）、v-on:submitなど、イベント発火時に、コンポーネントに定義されたメソッドを実行する。

  - v-on:submit.preventなど、必要に応じてイベント修飾子：[Vue.js公式ガイドのイベント修飾子](https://ja.vuejs.org/guide/essentials/event-handling#event-modifiers)を併用する。

- ライフサイクルフックAPI：[Vue.js公式ガイドのライフサイクルフック](https://ja.vuejs.org/api/composition-api-lifecycle)

  - コンポーネントがマウントされた後や、リアクティブな状態変更によって DOM ツリーを更新した後などのタイミングで処理を実行する。

なお、「FW_S_CLIENT_03_入力チェック（クライアント）」機能が使用する、バリデーションを行うためのライブラリであるVeeValidateが、handleSubmitやisSubmitting等の機能によりフォーム送信時にイベント処理制御や、「FW_S_CLIENT_05_二重送信防止（クライアント）」で利用されるイベント処理中の状態管理を行う機能も持っており、これも併用する。VeeValidateの詳細は[VeeValidateの公式ドキュメント](https://vee-validate.logaretm.com/v4/guide/overview/)を参照のこと。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| vue | SPAによるユーザインタフェース構築のためのフレームワーク |
| VeeValidate | バリデーションを行うためのライブラリ。handleSubmitやisSubmitting等の機能によりフォーム送信時にイベント処理制御や状態管理を行う。 |

### コンポーネント構成

特になし。

### 実現方式

Vue.jsの標準機能を使用する。

\<script setup\>ブロックを使用することで、単一ファイルコンポーネント（SFC）内でComposition APIを用いて簡潔な処理を記載することができる。

\<script setup\>ブロックに、画面、画面部品等のコンポーネントに対する、初期表示時の処理やイベント発火時のクライアント処理のメソッドを定義する。

詳細は[Vue.js公式ガイドの\<script setup\>](https://ja.vuejs.org/api/sfc-script-setup#script-setup)を参照。

クリックなどのイベント時に、コンポーネントに定義したメソッドの処理を実行する場合はv-on ディレクティブを使用する。なおv-onディレクティブは、@という短縮形式により簡潔に記述できる。なお、トリガとなるDOMイベントの一覧は[MDN Web Docsのイベントリファレンス](https://developer.mozilla.org/ja/docs/Web/Events)を参照すること。

詳細は[Vue.js公式ガイドのv-onディレクティブ](https://ja.vuejs.org/guide/essentials/event-handling#listening-to-events)を参照。

Vue.jsはイベント修飾子と呼ばれる特別な修飾子を提供しており、イベントのデフォルト動作を制御したり、イベントの伝播を管理できる。

詳細は[Vue.js公式ガイドのイベント修飾子](https://ja.vuejs.org/guide/essentials/event-handling#event-modifiers)を参照。

## 機能詳細

### API仕様

特になし。

### プロパティ／環境変数

特になし。

## 利用例

\<script setup lang="ts"\> //(1)

function register() {

  // 実際には、登録処理をここに追加

  alert('ユーザーが登録されました');

}

\</script\>

\<template\>

  \<!-- (2) --\>

  \<button @click="register"\>登録\</button\>

\</template\>

script setup, v-onディレクティブの利用例

1)  \<script setup\>タグ内のコードはコンポーネントのインスタンスが作成されるたびに実行される。

2)  呼び出したいイベント処理の関数(function)の名前を指定することでイベント発火できる。

### VeeValidateとイベント修飾子の利用例

\<script setup lang="ts"\>

import { useForm } from 'vee-validate';

const { handleSubmit, isSubmitting } = useForm(); // (1)

const onSubmit = handleSubmit( () =\> { // (2)

    // ボタン押下時の処理をここに記載する

});

\</script\>

\<template\>

    \<!-- (3) --\>

    \<!-- VeeVaidateを利用した場合は@submitでも可 --\>

    \<form @submit.prevent="onSubmit"\>

      \<button type="submit"\>送信\</button\>

    \</form\>

\</template\>

1)  VeeValidateのuseFormからhandleSubmitとisSubmittingを取得する。詳細はソフトウェアフレームワーク機能設計書の二重送信防止（クライアント）を参照のこと。

2)  同期、非同期処理ともに、handleSubmitでラップし、ボタン押下時の処理をアロー関数内に記述する。詳細はソフトウェアフレームワーク機能設計書の二重送信防止（クライアント）を参照のこと。

3)  .prevent修飾子でデフォルトのフォーム送信動作（ページリロードなど）をキャンセルする。

ただし、この例のようにVeeValidateのhandleSubmit関数を利用する場合は、デフォルトのフォーム送信操作を自動的にキャンセルしてれる（event.preventDefault()される）ため、「@submit」として.privent修飾子を省略可能である。詳細は[VeeValidateの公式ガイド](https://vee-validate.logaretm.com/v4/guide/composition-api/handling-forms/#javascript-submissions-ajax)を参照のこと。

\<script setup lang="ts"\>

import { onMounted, ref } from 'vue';

const users = ref(\[\]);

onMounted(async () =\> { //(1)

  // マウント時に実行したい処理を記載する。

  // 例）ユーザ一覧の取得

  users.value = await fetchUsers();

})

ライフサイクルフックAPIの利用例

1)  onMountedライフサイクルフックを利用し、コンポーネントがDOMにマウントされた後に処理を実行する。

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

# ソフトウェアフレームワーク機能設計書（FW_S_CLIENT_06：モーダル管理）

## 機能概要

### 概要

確認メッセージや完了メッセージ等、指定した業務側のダイアログのコンポーネントを表示し、（はい/いいえ/キャンセルなど）ユーザの操作結果をもとに、後続のイベント処理を実施するといった実装を支援する機能。

### API一覧

UIコンポーネントの外観を管理せずに、機能性だけを提供するライブラリであるheadless UIを使用して実現可能なため、独自のAPIを提供しない。

headless UIのDialogコンポーネントと、DialogPanel、DialogTitle、DialogDescription といったサブコンポーネントを組み合わせて、モーダルの構造を定義し、v-modelディレクティブを使用し、モーダルの表示制御を実施する。

利用する機能については以下を参照。

headless UI Dialog：[Dialogの公式ガイド](https://headlessui.com/v1/vue/dialog)

v-modelディレクティブ：[v-modelディレクティブの公式ガイド](https://ja.vuejs.org/guide/components/v-model)

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| @headlessui/vue | UIコンポーネントの外観を管理せずに、機能性だけを提供するライブラリ。 |

### コンポーネント構成

なし。

### 実現方式

headless UIのDialogコンポーネントは、以下のような特徴がある。

・UIの外観を管理せずに機能のみを提供する。そのため、アプリケーション側で自由にスタイリングが可能である。

・キーボード操作やスクリーンリーダー、オーバーレイなどのアクセシビリティ機能を内包しており、ライブラリの使用のみで実現可能である。

はい／いいえ／キャンセルなどのユーザの操作に応じて、後続のイベント処理を発火する。後続のイベント処理の実行として、同期の場合は直接処理を呼び出し、非同期の場合はPromiseやasync/awaitを使って非同期の処理を実行する。

また、ダイアログ画面のレイアウトはAP基盤で提供しない。

## 機能詳細

### API仕様

なし。

### プロパティ／環境変数

なし。

## 利用例

本機能の利用例を以下に示す。

### モーダルコンポーネントの実装例

headless UIを使用してモーダルを実装した例を示す。

モーダルコンポーネントは、汎用的なモーダルダイアログの枠組みを子コンポーネントとして実装し、親コンポーネントボタンなど任意のコンテンツ追加を行い、利用できるようにようにするとよい。

実装例では、以下を考慮している。

- オーバーレイ

  - ダイアログ表示時に、元の画面を半透明にする。

- モーダルコンテナ

  - 画面全体で固定表示する。

- モーダル表示位置

  - 画面中央に表示する。

- コンテンツ領域の追加

  - ボタン等を想定し、親コンポーネント側で任意に定義できるようにする。

※モーダルのデザインに関してはTailwind CSSを使用している。詳細は「ソフトウェアフレームワーク機能設計書_FW_S_CLIENT_01_ページ生成.docx」を参照。

\<template\>部分の実装例

\<template\>

    \<!-- (1) --\>

    \<Dialog as="div" :open="isOpen" @close="onClosed" class="relative z-10"\>

        \<div class="fixed inset-0 bg-gray-500 bg-opacity-75" /\>

        \<div class="fixed inset-0 z-10 overflow-y-auto"\>

            \<div class="flex min-h-full items-center justify-center p-4"\>

                \<DialogPanel class="w-full max-w-md rounded bg-white p-6"\>

                    \<DialogTitle class="text-lg font-medium"\>

                        \<!-- (2) --\>

                        {{ props.title }}

                    \</DialogTitle\>

                    \<DialogDescription class="mt-4 text-gray-500"\>

                        \<!-- (2) --\>

                        {{ props.description }}

                    \</DialogDescription\>

                    \<!-- (3) --\>

                    \<slot\>\</slot\>

                \</DialogPanel\>

            \</div\>

        \</div\>

    \</Dialog\>

\</template\>

（/component/dialog/ModalComponent.vue）

1)  モーダル画面の土台となるコンポーネント。

- :open ：表示/非表示状態を変数にバインド。

- @close：ダイアログクローズイベントのハンドラを設定。headlessUIのダイアログでは、[closeイベント](https://headlessui.com/v1/vue/dialog#showing-and-hiding-your-dialog)は、ダイアログ領域の外側をクリックするかESCキー押下時にイベントが発火する。

2)  モーダル画面のタイトル(title)、説明。親コンポーネントで指定したメッセージ(description)をプロパティから取得し表示する。

3)  Slotによる任意のコンテンツ追加用の定義。親コンポーネントで追加したコンテンツを表示する。Slotについては[Vue公式ガイドのSlot](https://ja.vuejs.org/guide/components/slots)を参照。

\<script setup lang="ts"\>

import { ref } from 'vue';

import { Dialog, DialogPanel, DialogTitle, DialogDescription } from '@headlessui/vue'; // (1)

import { defineProps } from 'vue';

 // (2)

interface Props {

    title: string;

    description: string;

    closeOnClickOrEsc: boolean;

}

const props = defineProps\<Props\>();

const isOpen = ref(false);

// (3)

function setIsOpen(value: boolean) {

    isOpen.value = value;

}

// (4)

defineExpose({

    setIsOpen,

});

// (5)

function onClosed() {

    if (props.closeOnClickOrEsc) {

        isOpen.value = false;

    }

}

\</script\>

\<script\>部分の実装例

2)  headless UIをimportする。これによりtemplate部でheadless UIのコンポーネントが使用可能となる。

3)  モーダルの各種プロパティの定義。親コンポーネントから利用する際に設定することで、template部でのタイトル、メッセージ等に使用される。

4)  モーダルの表示/非表示状態を切り替える。

5)  モーダルの表示/非表示状態を切り替えるメソッドを親コンポーネントから呼び出せるようにする。親コンポーネントで任意のタイミングで呼び出すことで、モーダルの表示/非表示状態を管理できる。

6)  ダイアログ領域の外側をクリックするかESCキー押下時にクローズイベントが発火し実行される。この例では、Propsで、実際にダイアログを閉じるかどうかのプロパティ（close-on-click-or-esc）を定義しておき、親コンポーネント側で閉じるかどうかを任意で設定可能にしている。当該プロパティが有効になっている場合のみダイアログを閉じる。

### モーダルコンポーネントを使用する親コンポーネントの実装例

親コンポーネントとして、入力フォームにユーザID、パスワードを入力し、登録ボタンを押下した際に、登録するかの確認用のモーダルが表示される例を示す。

親コンポーネントはモーダルの設定内容を以下とする。

- ダイアログに表示する、タイトルとメッセージを表示。

- ESCキーの入力、背景クリック時のモーダルの開閉

  - ダイアログを閉じる

- モーダルダイアログのコンテンツ

  - 「登録」ボタン、「キャンセル」ボタンを追加

\<template\>

    \<form @submit="onSubmit"\>

        \<div\>

            \<label for="userid"\>ユーザーID:\</label\>

            \<input type="text" id="userid" v-model="userid" /\>

            \<span v-if="errors.userid"\>{{ errors.userid }}\</span\>

        \</div\>

        \<div\>

            \<label for="password"\>パスワード:\</label\>

            \<input type="text" id="password" v-model="password" /\>

            \<span v-if="errors.password"\>{{ errors.password }}\</span\>

        \</div\>

        \<button type="submit"\>登録\</button\>

    \</form\>

    \<!-- (1) --\>

    \<ModalComponent

        ref="modalComponent"

        title="登録内容の確認"

        description="登録しますか？"

        :close-on-click-or-esc=true\>

    \<!-- (2) --\>

        \<button @click="onConfirmClick" class="px-4 py-2 rounded bg-blue-500 text-black"\>登録\</button\>

        \<button @click="onCancelClick" class="px-4 py-2 rounded bg-gray-200 text-black"\>キャンセル\</button\>

    \</ModalComponent\>

\</template\>

\<template\>部分の実装例

1)  モーダルの設定。モーダルコンポーネントで定義した以下をそれぞれ設定する。

    - ref：モーダルの表示/非表示の設定。script部で表示/非表示の状態を管理し、フォームの入力やボタン押下の結果などに応じてモーダルの表示を切り替える。

    - title：モーダルのタイトル。

    - description：モーダルの説明。

    - close-on-click-or-esc：ESCキー、背景クリック時にモーダルを閉じる。falseにした場合、ESCキー、背景クリック時にモーダルを閉じないようにすることが可能。

2)  モーダルコンポーネントのslot部へ、登録ボタン、キャンセルボタンを定義し、モーダル画面のコンテンツとして追加する。

\<script setup lang="ts"\>

import { useField, useForm } from 'vee-validate';

import { ref } from 'vue';

import fwYup from 'yysk-client-fw/validation';

import ModalComponent from '@/components/dialog/ModalComponent.vue'; // (1)

const { handleSubmit, errors } = useForm({

    // 入力フォームのバリデーション

});

const { value: userid } = useField('userid');

const { value: password } = useField('password');

const modalComponent = ref(); // (2)

const onSubmit = handleSubmit(() =\> {

    modalComponent.value.setIsOpen(true); // (3)

});

 // (4)

 const onConfirmClick = async() =\> {

    modalComponent.value.setIsOpen(false); // (3)

    try {

        // 登録ボタン押下時の処理

        // 例: await api.register({ userid: userid.value, password: password.value });

        // 登録成功後の処理

    } catch (error) {

        // 登録失敗時の処理

    }

};

 // (5)

const onCancelClick = () =\> {

    modalComponent.value.setIsOpen(false); // (3)

};

\</script\>

\<script\>部分の実装例

1)  モーダルコンポーネントをimportする。

2)  モーダル画面の表示/非表示を管理する。ModalComponentを参照し、モーダルコンポーネントで公開しているsetIsOpen関数を呼び出し可能にする。

3)  submit時にModalComponent のsetIsOpen関数を呼び出し、モーダルコンポーネントで定義しているisOpen変数の値を変更する。

    - true：モーダル画面を表示する。

    - false：モーダル画面を非表示にする。

4)  モーダル画面の登録ボタンクリック時の処理を記載する。その際、モーダル画面の表示/非表示の変数をfalseに切り替えて、表示しないようにしている。この処理はasyncを使用しての非同期処理での登録処理となっている。

5)  モーダル画面のキャンセルボタンクリック時の処理を記載する。同様に、モーダル画面の表示/非表示の変数をfalseに切り替えて非表示している。この処理はESCキー押下時や背景クリック時には動作しないため注意すること。

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

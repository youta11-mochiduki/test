# ソフトウェアフレームワーク機能設計書（FW_S_CLIENT_02：データバインディング）

## 機能概要

### 概要

本機能は、Vue.js におけるデータバインディングを定義し、コンポーネント間のデータ共有を実現する。

ref/reactiveを使用したリアクティブな状態管理、およびv-bind/v-model/props/emit/ Provide/Inject を活用したデータの同期を含む。

なお、Pinia によるグローバル状態管理は本設計書の対象外とする。

### API一覧

Vue.jsの機能を使用して実現するため、独自のAPIを提供しない。

本機能では以下の API を利用する。

- ref/reactive：単一コンポーネント内のリアクティブなデータ管理に使用。

[ref/reactiveの公式ガイド](https://ja.vuejs.org/guide/essentials/reactivity-fundamentals.html)

- v-bind：HTMLの属性の設定に使用。

[v-bindの公式ガイド](https://ja.vuejs.org/api/built-in-directives.html#v-bind)

- v-model：フォーム入力とのデータ同期に使用。

[v-modelの公式ガイド](https://ja.vuejs.org/guide/components/v-model.html)

- props：親コンポーネントから子コンポーネントへのデータ受け渡しに使用。

[propsの公式ガイド](https://ja.vuejs.org/guide/components/props.html)

- emit： 子コンポーネントから親コンポーネントへのデータ送信（イベント）に使用。

[emitの公式ガイド](https://ja.vuejs.org/guide/components/events.html)

- Provide/Inject：中間コンポーネントを介さずに、親→孫など階層を超えてデータ共有を行うために使用。なお、グローバルな状態管理が必要な場合は Pinia の利用を推奨する。

[Provide/Injectの公式ガイド](https://ja.vuejs.org/guide/components/provide-inject.html)

データバインディングの手段は他にも存在するが、主に上記の機能を使用する。その他の機能については[公式ガイド](https://ja.vuejs.org/guide/introduction.html)を参照。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明                                                    |
| --- | --- |
| vue          | SPAによるユーザインタフェース構築のためのフレームワーク |

### コンポーネント構成

なし。

### 実現方式

v-bindおよび、v-modelによるフォーム（画面の入出力）とデータの紐付けとref/reactiveによる状態管理を組み合わせてデータバインディングを実現する。

また、親子関係のコンポーネント間のデータ同期手段として、親から子へのデータの連携にProps、イベントによる子から親へデータの連携にEmitを使用する。

Provide/Inject は 親、子、孫といった2階層以上で深くネストしたコンポーネントツリー間でのデータの受け渡しにPropsを使うと親→子→孫とバケツリレーで受け渡す煩雑なプログラムになるため、親から孫といった階層を超えてデータを直接共有する場面に使用する。

なお、「FW_S_CLIENT_12_セッション管理（クライアント）」の機能を使用し、Piniaによる状態管理を利用することでも実現できるが、主に、画面間でのデータの受け渡し等、親子関係のない複数の独立したコンポーネント間で状態を共有する場合に適している。

また、Piniaを利用すると、状態に対する参照処理だけでなく更新処理もストア側のロジックで一元管理できる。Piniaの詳細は、当該機能のソフトウェアフレームワーク設計書を参照のこと。

例えば、以下のように使い分ける。

- 親 → 子のデータ受け渡し　：Props

- 子 → 親のイベントによるデータの受け渡し　：Emits

- 親 → 孫などの 2 階層以上で、直接データを受け渡す：　 Provide/Inject

- 親子関係なし　→ Pinia（「セッション管理（クライアント）機能」）

## 機能詳細

### API仕様

なし。

### プロパティ／環境変数

なし。

## 利用例

本機能の利用例を以下に示す。

### リアクティブ機能とバインディング機能の実装

ユーザー登録フォームを例に、リアクティブ機能(ref、reactive)とバインディング機能(v-bind、v-model)の実装方法を示す。

また、フォームのデータバインディングは、Vue.jsの基本機能を使用する方法の他に、フォーム管理とバリデーションを効率的に行うためのライブラリVeeValidateを使用する方法もある。

VeeValidateは、defineFieldで定義した変数をVue.jsのv-modelで使用できる独自のデータバインディングの仕組みを提供している。これにより、Vue.jsのref/reactiveと同様にリアクティブな状態管理を実現できる。

なお、VeeValidateの詳細な説明や導入方法については、「FW_S_CLIENT_03_入力チェック（クライアント）」を参照すること。

本例では、この2つの実装パターンを記載する。

#### Vue.jsの基本機能による実装例

##### \<template\>部分の実装例

\<template\>

    \<div\>

        \<!-- (1) --\>

        \<p\>\<input v-model="name" placeholder="名前" /\>\</p\>

        \<p\>\<input v-model="userInfo.email" placeholder="メールアドレス" /\>\</p\>

        \<p\>\<input v-model="userInfo.postalCode" placeholder="郵便番号" /\>\</p\>

        \<p\>\<input v-model="userInfo.address" placeholder="住所" /\>\</p\>

        \<!-- (2) --\>

        \<button :disabled="isSubmitting" @click="register"\>登録\</button\>

        \<!-- (3) --\>

        \<p\>入力された名前: {{ name }}\</p\>

        \<p\>入力されたメールアドレス: {{ userInfo.email }}\</p\>

        \<p\>入力された郵便番号: {{ userInfo.postalCode }}\</p\>

        \<p\>入力された住所: {{ userInfo.address }}\</p\>

    \</div\>

\</template\>

1)  リアクティブな変数・オブジェクトと紐づく入力欄。v-modelで双方向バインドする。

2)  クリック時に、:disabledによってボタンの活性/非活性を制御する。isSubmittingという処理中状態を管理する変数とバインド。なお、「:」はv-bind:disabledの省略形であり、v-bindは省略形で記載すること。

3)  リアクティブな変数・オブジェクトをマスタッシュ構文「{{ }}」で、HTMLに表示する。

##### \<script\>部分の実装例

\<script setup lang="ts"\>

import { ref, reactive } from 'vue' // (1)

import axios from 'axios'

const name = ref('') // (2)

const userInfo = reactive({ // (3)

    email: '',

    postalCode: '',

    address: ''

})

const isSubmitting = ref(false) // (4)

const register = async () =\> {

    isSubmitting.value = true

    try {

        // FW_S_CLIENT_08_AJAXクライアントの利用例が記載されたら修正予定。

        const response = await axios.post('https://api.example.com/register', {

            // (5)

            name: name.value,

            email: userInfo.email,

            postalCode: userInfo.postalCode,

            address: userInfo.address

        })

    } catch (error) {

        // エラー発生時の処理をここに記載する。

    } finally {

        isSubmitting.value = false

    }

}

\</script\>

1)  refとreactiveをインポートする。

2)  リアクティブな変数を宣言する。変数だけでなくオブジェクトも定義可能。

3)  リアクティブなオブジェクトを宣言する。reactiveはオブジェクトのみ定義可能で、オブジェクトを扱う場合はこちらの方法が推奨される。

4)  ボタンの活性状態を管理する変数。実際の実装では、VeeValidateが提供する機能（isSubmitting）を使用することを推奨するが、ここではVue.jsの基本機能の説明のためにref関数による実装例を示している。

5)  リクエスト先へ送るデータを設定する。refで定義した場合は変数名.value（オブジェクトは変数名.value.プロパティ名）、reactiveで定義したオブジェクトはオブジェクト名.プロパティ名で、値の取得や代入ができる。

#### VeeValidateを使用した実装例

##### \<template\>部分の実装例

\<template\>

    \<div\>

        \<!-- (1) --\>

        \<p\>\<input v-model="name" placeholder="名前" /\>\</p\>

        \<p\>\<input v-model="email" placeholder="メールアドレス" /\>\</p\>

        \<p\>\<input v-model="postalCode" placeholder="郵便番号" /\>\</p\>

        \<p\>\<input v-model="address" placeholder="住所" /\>\</p\>

        \<!-- (2) --\>

        \<button :disabled="isSubmitting" @click="register"\>登録\</button\>

        \<!-- (3) --\>

        \<p\>入力された名前: {{ name }}\</p\>

        \<p\>入力されたメールアドレス: {{ email }}\</p\>

        \<p\>入力された郵便番号: {{ postalCode }}\</p\>

        \<p\>入力された住所: {{ address }}\</p\>

    \</div\>

\</template\>

1)  defineFieldで定義した変数と紐づく入力欄をv-modelで双方向バインドする。

2)  クリック時に、:disabledによってボタンの活性/非活性を制御する。isSubmittingというVeeValidateでの処理中状態を管理する変数とバインド。なお、「:」はv-bind:disabledの省略形であり、v-bindは省略形で記載すること。

3)  defineFieldで定義した変数をマスタッシュ構文「{{ }}」で、HTMLに表示する。

\<script setup lang="ts"\>

import { useForm } from 'vee-validate' // (1)

import axios from 'axios'

const { handleSubmit, defineField, isSubmitting } = useForm() // (2)

// (3)

const \[name\] = defineField('name')

const \[email\] = defineField('email')

const \[postalCode\] = defineField('postalCode')

const \[address\] = defineField('address')

// (4)

const register = handleSubmit(async (values) =\> {

    try {

        // FW_S_CLIENT_08_AJAXクライアントの利用例が記載されたら修正予定。

        const response = await axios.post('https://api.example.com/register', {

            // (5)

            name: values.name,

            email: values.email,

            postalCode: values.postalCode,

            address: values.address

        })

    } catch (error) {

        // エラー発生時の処理をここに記載する。

    } finally {

        // 処理完了時の処理をここに記載する。

    }

})

\</script\>

\<script\>部分の実装例

1)  vee-validateライブラリをインポートする。

2)  vee-validateライブラリのuseFormから、defineField（フォームの値を管理するための関数）とisSubmitting（送信中状態を管理する変数）を取得する。前述の\<template\>側でバインドしている。

3)  defineFieldを使用して、各入力フィールドの値を管理する変数を定義する。なお、reactiveのようなオブジェクトでの値の管理はdefineFieldではサポートされていないため、各フィールドを個別に定義する必要がある。

4)  handleSubmitを使用して送信処理を定義する。defineFieldで設定した全てのフィールドの値がvaluesオブジェクトに自動的に含まれる。

5)  リクエスト先へ送るデータを設定する。values.フィールド名で値の取得や代入ができる。なお、defineFieldで設定した全ての値を送信する場合は、単にvaluesを指定することも可能。

### propsの実装例

ボタンの設定を、propsで親コンポーネントから子コンポーネントに渡すことにより、子コンポーネントを汎用的なボタンコンポーネントとして実現した例を示す。

#### 親コンポーネントの実装例

##### \<template\>部分の実装例

\<template\>

    \<div class="user-register"\>

        \<h1\>ユーザー登録\</h1\>

        \<form @submit.prevent="handleSubmit"\>

            \<div\>

                \<label\>名前：\</label\>

                \<input type="text" v-model="userData.name" /\>

            \</div\>

            \<div\>

                \<label\>メールアドレス：\</label\>

                \<input type="email" v-model="userData.email" /\>

            \</div\>

            \<!-- (1) --\>

            \<CommonButton :buttonConfig="submitButtonConfig" @click="handleSubmit" /\>

            \<CommonButton :buttonConfig="cancelButtonConfig" @click="handleCancel" /\>

        \</form\>

    \</div\>

\</template\>

1)  子コンポーネントの呼び出し。v-bind（省略記法:）を使って変数や式の値を、子コンポ―ネントに渡す。固定の文字列を渡す場合は、v-bindは不要。

子コンポーネントで定義したデータ名と、親コンポーネントから渡す際の属性名は一致させる必要がある。属性名はケバブケース、データ名はキャメルケースを使用するが、Vue.jsはこれらを自動的に変換し、同じデータとして認識する。

\<script setup lang="ts"\>

    import CommonButton from "../components/CommonButton.vue" // (1)

    import type { ButtonConfig } from "./types/button"

    import { reactive } from "vue"

    const userData = reactive({

        name: "",

        email: ""

    })

    const submitButtonConfig: ButtonConfig = {

        text: "登録",

        color: "primary",

        disabled: false,

        size: "small"

    }

    const cancelButtonConfig: ButtonConfig = {

        text: "キャンセル",

        color: "danger",

        disabled: false,

        size: "medium"

    }

    const handleSubmit = () =\> {

        // 登録ボタン押下時の処理をここに記載する。

    }

    const handleCancel = () =\> {

        // キャンセルボタン押下時の処理をここに記載する。

    }

\</script\>

\<script\>部分の実装例

1)  子コンポーネントをインポート。

\<template\>

    \<button :class="\[

        \<!--(1) --\>

        \`btn-\${buttonConfig.color}\`,

        \`btn-\${buttonConfig.size}\`,

        className

    \].filter(Boolean)" :disabled="buttonConfig.disabled" :type="type"\>

        {{ buttonConfig.text }}

    \</button\>

\</template\>

\<script setup lang="ts"\>

import type { ButtonConfig } from "../types/button"

interface Props {

    buttonConfig: ButtonConfig,

    className?: string,

    type?: "button" \| "submit" \| "reset"

}

defineProps\<Props\>() // (2)

\</script\>

子コンポーネントの実装例

1)  親コンポーネントから受け取ったデータでボタンを設定。

2)  親コンポーネントからデータを受け取るための設定。

### emitの実装

入力欄の種類を、親コンポーネントから受け取り、子コンポーネントの入力チェック結果をemitで親コンポーネントに渡すことにより、子コンポーネントを汎用的な入力フォームコンポーネントとして実現した例を示す。

※入力チェックの実装例になっているが、「FW_S_CLIENT_03_入力チェック（クライアント）」を利用すると異なる実装なので、あくまでemitの例として見ること

#### 親コンポーネントの実装例

##### \<template\>部分の実装例

\<template\>

    \<div\>

        \<h2\>ユーザー情報入力\</h2\>

        \<div class="form-group"\>

            \<label\>メールアドレス：\</label\>

            \<!-- (1) --\>

            \<ValidationInput type="email" @validation-error="handleValidationError('email', \$event)" /\>

            \<div v-if="errors.email" class="form-error"\>

                {{ errors.email }}

            \</div\>

        \</div\>

        \<div class="form-group"\>

            \<label\>電話番号：\</label\>

            \<ValidationInput type="tel" @validation-error="handleValidationError('phone', \$event)" /\>

            \<div v-if="errors.phone" class="form-error"\>

                {{ errors.phone }}

            \</div\>

        \</div\>

    \</div\>

\</template\>

1)  子コンポーネントの呼び出し。v-on（省略記法@）を使って子コンポーネントからのイベントを受け取る。

\<script setup lang="ts"\>

    import { reactive } from "vue"

    import ValidationInput from "../components/ValidationInput.vue" // (1)

    const errors = reactive({

        email: "",

        phone: ""

    })

    const handleValidationError = (field: "email" \| "phone", error: string) =\> {

        errors\[field\] = error

    }

\</script\>

\<script\>部分の実装例

1)  子コンポーネントをインポート。

#### 子コンポーネントの実装例

\<template\>

    \<div\>

        \<input :type="type" v-model="inputValue" @blur="handleBlur" /\>

    \</div\>

\</template\>

\<template\>部分の実装例

\<script setup lang="ts"\>

import { ref } from 'vue'

const inputValue = ref('')

interface Props {

    type: string,

}

const props = defineProps\<Props\>()

interface Emit {

    (e: 'validation-error', error: string): void

}

const emit = defineEmits\<Emit\>() // (1)

const handleBlur = () =\> {

    const value = inputValue.value

    if (!value) {

        return emit('validation-error', '入力は必須です') // (2)

    }

    if (props.type === 'email') {

        const emailPattern = /^\[a-zA-Z0-9._%+-\]+@\[a-zA-Z0-9.-\]+\\\[a-zA-Z\]{2,}\$/

        if (!emailPattern.test(value)) {

            return emit('validation-error', 'メールアドレスの形式が正しくありません')

        }

    }

    if (props.type === 'tel') {

        const telPattern = /^\[0-9-\]{10,13}\$/

        if (!telPattern.test(value)) {

            return emit('validation-error', '電話番号は10-13桁の数字とハイフンで入力してください')

        }

    }

    emit('validation-error')

}

\</script\>

\<script\>部分の実装例

1)  親コンポーネントのイベントにデータを送信するための設定。

2)  親コンポーネントのイベントに送信する値を設定する。emit('イベント名', 【第一引数】,【第二引数】,…)と複数の引数を設定することも可能。

### v-modelでの値の渡し方な使い方

親コンポーネントから子コンポーネントへのデータの受け渡し（props）と子コンポーネントから親コンポーネントへのイベント通知（emit）を組み合わせて使用する場合、個別に記述が必要な定義をv-modelを使用することで1つの記述で実現できる。

本例ではファイル情報を、propsで親コンポーネントから子コンポーネントに渡し、子コンポーネントでサイズをチェックしemitで親コンポーネントに結果を返すことにより、子コンポーネントを再利用可能なファイルアップロードコンポーネントとして実現した例を示す。

#### 親コンポーネントの実装例

\<template\>

  \<div\>

    \<!-- (1) --\>

    \<FileUpload

      v-model="selectedFile"

      @file-selected="handleFileSelected"

      @file-size-zero="handleFileSizeZero"

      @file-cleared="handleFileCleared"

    /\>

    \<!-- メッセージを表示 --\>

    \<p v-if="message" style="color: red"\>

      {{ message }}

    \</p\>

    \<!-- 登録ボタン --\>

    \<button :disabled="isDisabled" @click="handleRegister"\>

      登録

    \</button\>

  \</div\>

\</template\>

\<template\>部分の実装例

1)  子コンポーネントの呼び出し。以下の設定をしている。

- v-model: 選択されたファイル情報の受け渡し。複数のv-modelを使用する場合や、より明確な名前を付けたい場合は、v-model:name="selectedFile"のように別名を指定できる。この場合、子コンポーネント側のprops名とemit名も対応する必要がある。

- @file-selected: ファイルが正常に選択された時のイベント。

- @file-size-zero: ファイルサイズが0の時のイベント。

- @file-cleared: クリアボタンでファイルがクリアされた時のイベント。

\<script setup lang="ts"\>

import { ref } from 'vue'

import FileUpload from './FileUpload.vue' // (1)

const selectedFile = ref\<File \| null\>(null) // 選択されたファイル情報を保持。

const message = ref('') // メッセージを保持。

const isDisabled = ref(true) // 登録ボタンの活性状態を保持。

const handleFileSelected = () =\> {

  // ファイルが正常に選択された時の処理をここに記載する。

  isDisabled.value = false // 登録ボタンの活性状態を変更。

}

const handleFileSizeZero = () =\> {

  // ファイルサイズが0の時の処理をここに記載する。

  isDisabled.value = true // 登録ボタンの活性状態を変更。

}

const handleFileCleared = () =\> {

  // ファイルがクリアされた時の処理をここに記載する。

  isDisabled.value = true // 登録ボタンの活性状態を変更。

}

const handleRegister = () =\> {

  // 登録ボタンクリック時の処理をここに記載する。

}

\</script\>

\<script\>部分の実装例

1)  子コンポーネントのインポート。

#### 子コンポーネントの実装例

- \<template\>部分の実装例

\<template\>

    \<div class="file-upload"\>

        \<!-- ファイル選択ボタン --\>

        \<!-- type=fileの標準UIではデザインがブラウザ依存でUIの一貫性が保てないため、カスタムボタンを使用 --\>

        \<button @click="handleClick"\>

            ファイルを選択

        \</button\>

        \<!-- クリアボタン --\>

        \<button v-if="modelValue" @click="clearFile"\>

            クリア

        \</button\>

        \<!-- 実際のファイル選択用要素 --\>

        \<input type="file" ref="fileInput" @change="handleFileSelect" style="display: none" /\>

    \</div\>

\</template\>

\<script setup lang="ts"\>

import { ref } from 'vue'

const fileInput = ref\<HTMLInputElement \| null\>(null) // ファイル選択用のHTML要素をリアクティブな変数として定義。

// (1)

defineProps\<{

    modelValue: File \| null

}\>()

// (2)

interface Emit {

    (e: 'update:modelValue', value: File \| null): void

    (e: 'file-selected'): void

    (e: 'file-size-zero'): void

    (e: 'file-cleared'): void

}

const emit = defineEmits\<Emit\>()

const handleClick = () =\> {

    // ファイル選択ボタンクリック時の処理をここに記載する。

}

const handleFileSelect = (event: Event) =\> {

    // ファイル選択時の処理をここに記載する。

}

const clearFile = () =\> {

    // ファイル選択解除の処理をここに記載する。

}

\</script\>

\<script\>部分の実装例

1)  propsの定義。v-modelで使用する場合、デフォルトではmodelValueという名称で値を受け取る。親コンポーネントでv-model:name="value"のように別名を指定した場合は、props名もnameとする必要がある

2)  emitの型定義。以下を設定している。

- update:modelValue: v-modelの値を更新するためのイベント。親コンポーネントでv-model:name="value"のように別名を指定した場合は、emit名もupdate:nameとする必要がある

- file-selected: ファイルが選択された時のイベント。

- file-size-zero: ファイルサイズが0の時のイベント。

- file-cleared: クリアボタンでファイルがクリアされた時のイベント。

### Provide/Injectの実装

親コンポーネントではprovideを使用してユーザー情報を提供し、中間の子コンポーネントを経由せずに、孫コンポーネントでinjectを使用して直接ユーザー情報を受け取る機能を実現した例を示す。

\<template\>

    \<!-- omitt --\>

\</template\>

\<script setup lang="ts"\>

    import { ref, provide, reactive } from 'vue' // (1)

    import FunctionPage from './FunctionPage.vue' // (2)

    const showFunction = ref(false)

    const userInfo = reactive({

        name: '',

        password: ''

        email: " ",

        department: "",

    })

    const handleLogin = () =\> {

        // ログインの処理をここに記載する。

        showFunction.value = true

    }

    provide('userContext', { // (3)

        userInfo

    })

\</script\>

親コンポーネントの実装例

1)  provideをインポートする。

2)  子コンポーネントをインポートする。

3)  userContextというKeyでオブジェクトを下位階層で使えるようにする。

\<template\>

    \<!-- omitt --\>

\</template\>

\<script setup lang="ts"\>

    import { ref } from 'vue'

    import ApplicationPage from './ApplicationPage.vue' // (1)

    const showApplication = ref(false)

\</script\>

子コンポーネントの実装例

1)  孫コンポーネントをインポートする。

\<template\>

    \<!-- omitt --\>

\</template\>

\<script setup lang="ts"\>

    import { inject, reactive } from 'vue' // (1)

    import type { UserContext } from '../types/user'

    const userContext = inject \< UserContext \> ('userContext') // (2)

    if (!userContext) {

        throw new Error('UserContext must be provided')

    }

    const formData = reactive({

        name: userContext.userInfo.name,

        email: userContext.userInfo.email,

        department: userContext.userInfo.department,

        content: ''

    })

    const handleSubmit = () =\> {

        // 申請処理の記載をここに記載する。

    }

\</script\>

孫コンポーネントの実装例

1)  injectをインポートする。

2)  ‘UserContext 'というキーに対応する値を変数に代入する。第二引数にデフォルト値を設定可能。provideで設定されていないキーを指定した場合、デフォルト値が使用される。

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

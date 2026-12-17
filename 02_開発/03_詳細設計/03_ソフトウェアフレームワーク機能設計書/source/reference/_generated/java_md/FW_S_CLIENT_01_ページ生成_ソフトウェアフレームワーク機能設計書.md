# ソフトウェアフレームワーク機能設計書（FW_S_CLIENT_01：ページ生成）

## 機能概要

### 概要

UI規約に基づき統制された画面レイアウトやCSSのデザインを実装支援する機能を提供する。

### API一覧

HTMLのレンダリングは、Vue.jsの単一ファイルコンポーネント（SFC）の\<template\>ブロックおよびテンプレート構文の機能を利用し、独自のAPIを提供しない。

Vue.jsのテンプレート構文及び、v-if、v-forなどレンダリング機能については、以下を参照のこと。

- [Vue.js公式ガイドのテンプレート構文](https://ja.vuejs.org/guide/essentials/template-syntax.html)

- [Vue.js公式ガイドの\<template\>ブロック](https://ja.vuejs.org/api/sfc-spec#language-blocks)

- [Vue.js公式ガイドの条件付きレンダリング](https://ja.vuejs.org/guide/essentials/conditional.html)

- [Vue.js公式ガイドのリストレンダリング](https://ja.vuejs.org/guide/essentials/list)

CSSのスタイル定義については、Tailwind CSSを使用するため、独自のAPIを提供しない。

Tailwind CSSについては、[Tailwind CSSの公式ドキュメント](https://tailwindcss.com/docs/installation)を参照のこと。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| vue | SPAによるユーザインタフェース構築のためのフレームワーク。 |
| tailwindcss | Webページのデザインを支援するCSSフレームワーク。 |
| tailwindcss/forms | &lt;input&gt;などのフォーム要素のデフォルトのスタイルを定義するtailwindcssの公式プラグイン。 |
| tailwindcss/plugin | Tailwind CSSの機能を拡張する独自のプラグインを作成するためのモジュール。 |
| digital-go-jp/tailwind-theme-plugin | デジタル庁が提供している、<a href="https://design.digital.go.jp/">デジタル庁のデザインシステム</a>をベースとしたtailwindcssのプラグイン。<br>※PJのデザインに関する方針に応じて、利用有無を判断する。 |

### コンポーネント構成

特になし。

### 実現方式

#### HTMLのレンダリングについて

HTMLのレンダリングについては、Vue.jsの単一ファイルコンポーネント（SFC）の\<template\>ブロックおよびテンプレート構文の機能を利用する。

詳細は以下を参照。

- [Vue.js公式ガイドのテンプレート構文](https://ja.vuejs.org/guide/essentials/template-syntax.html)

- [Vue.js公式ガイドの\<template\>ブロック](https://ja.vuejs.org/api/sfc-spec#language-blocks)

#### 条件付きレンダリング（v-if、v-show）

条件付きレンダリングについてはv-if、v-showなどディレクティブを利用して表示/非表示を切り替えることができる。v-if、v-showはどちらもディレクティブの式が真の値を返す場合のみレンダリングされるが、v-ifは要素が完全にDOMから削除されるのに対して、v-showは要素がDOMに残りCSSプロパティのdisplayを切り替える。

v-ifはより高い切り替えコストを持っているのに対して、v-showはより高い初期レンダリングコストを持っている。よって、実行時に切り替えがほとんど発生しない場合はv-ifを選択し、頻繁に切り替える場合はv-showを選択する。

具体的には以下のようなケースでv-showを利用する。

・アコーディオンUI（開閉切り替え）

・タブ切り替え

・モーダルやドロップダウンの表示切替（モーダルは重い処理はv-ifで可 )

・ツールチップなどの軽量UI

詳細は[vue.js公式ガイドのv-if vs v-show](https://ja.vuejs.org/guide/essentials/conditional#v-if-vs-v-show)を参照。

#### Tailwind CSS

CSSによるスタイルは、Tailwind CSSを使用して実現する。

Tailwind CSSにより提供されたユーティリティクラス（特定のスタイリングのための小さなクラス）を使用してスタイリングを行う。

ユーティリティクラスを利用するメリットとしては、以下がある。

- 事前定義されたクラスを利用するため開発速度が向上する。

- 一般的に煩雑になりがちなCSSクラス名の命名を行う必要がない。

- HTMLファイルとCSSファイルを行き来して作業する必要がない。

- Vue.jsなどのフレームワークによりコンポーネント化するためクラス名による冗長な抽象化を回避できる。

Tailwind CSSには「ユーティリティファースト」というコンセプトがあり、最初からCSSクラスとして抽象化した設計とするのではなく、まずはユーティリティクラスを利用して作り、必要に応じてVue.jsなどのフレームワークでコンポーネント化（抽象化）することで、煩雑な設計を回避することができる。

## 機能詳細

### API仕様

Vueについては、以下を参照のこと。

- [Vue.js公式ガイドのテンプレート構文](https://ja.vuejs.org/guide/essentials/template-syntax.html)

- [Vue.js公式ガイドの\<template\>ブロック](https://ja.vuejs.org/api/sfc-spec#language-blocks)

- [Vue.js公式ガイドの条件付きレンダリング](https://ja.vuejs.org/guide/essentials/conditional.html)

- [Vue.js公式ガイドのリストレンダリング](https://ja.vuejs.org/guide/essentials/list)

Tailwind CSSについては、[Tailwind CSSの公式ドキュメント](https://tailwindcss.com/docs/installation)を参照のこと。

### プロパティ／環境変数

特になし。

## 利用例

\<script setup lang="ts"\>

import { ref } from 'vue';

const isError = ref(false);

const errorMessage = ref('');

const inputValue = ref('');

const validateInput = () =\> {

  // 実際には入力チェックの処理を記載

  if (inputValue.value === '') {

    isError.value = true;

    errorMessage.value = '入力エラーです';

  }

};

\</script\>

\<!-- (1) --\>

\<template\>

  \<div\>

    \<input v-model="inputValue" @input="validateInput" placeholder="入力してください" /\>

    \<!-- (2) --\>

    \<div v-if="isError"\>

      \<span\>{{ errorMessage }}\</span\>

    \</div\>

  \</div\>

\</template\>

条件付きレンダリング（v-if）の利用例

1)  \<template\>タグにHTMLのマークアップやVue.js特有のディレクティブを記述することでHTMLをレンダリングする。

2)  v-ifディレクティブを利用してisErrorの判定結果により、エラー時のみ、\<div\>タグ配下を出力することで、エラーメッセージを表示する

\
-

\<template\>

  \<div\>

    \<div\>

      \<button @click="activeTab = 'tab1'"\>Tab 1\</button\>

      \<button @click="activeTab = 'tab2'"\>Tab 2\</button\>

      \<button @click="activeTab = 'tab3'"\>Tab 3\</button\>

    \</div\>

    \<!-- (1) --\>

    \<div\>

      \<div v-show="activeTab === 'tab1'"\>Tab 1 Content\</div\>

      \<div v-show="activeTab === 'tab2'"\>Tab 2 Content\</div\>

      \<div v-show="activeTab === 'tab3'"\>Tab 3 Content\</div\>

    \</div\>

  \</div\>

\</template\>

\<script setup\>

import { ref } from 'vue';

const activeTab = ref('tab1');

\</script\>

条件付きレンダリング（v-show）の利用例

1)  v-showを利用し、activeTabの値に応じてタブを切り替える。タブ切替のように頻繁に表示、非表示の切り替えが発生する場合はv-ifと比較してv-showの方が適している。

### リストレンダリング（v-for）の利用例

1)  v-forディレクティブを利用して

\<script setup lang="ts"\>

import { ref } from 'vue';

// ユーザーデータを定義

const users = ref(\[

  { id: 1, name: '山田 太郎', email: 'taro.yamada@example.com' },

  { id: 2, name: '鈴木 次郎', email: 'jiro.suzuki@example.com' },

  { id: 3, name: '佐藤 花子', email: 'hanako.sato@example.com' }

\]);

\</script\>

\<template\>

  \<div\>

    \<h1\>ユーザーリスト\</h1\>

    \<table border="1"\>

      \<tbody\>

        \<!-- (1) --\>

        \<tr v-for="user in users" :key="user.id"\>

          \<td\>{{ user.id }}\</td\>

          \<td\>{{ user.name }}\</td\>

          \<td\>{{ user.email }}\</td\>

        \</tr\>

      \</tbody\>

    \</table\>

  \</div\>

\</template\>

users配列の要素をuserとしてループ処理し、レンダリングする。key 属性にuser.idを指定している。key 属性は、各要素を一意に識別することで、リスト内の要素を効率的に追跡し、状態管理を適切に行うことができる。v-forのkey属性は効率的な DOM 更新と状態管理のために可能な限り指定することを推奨する。

### TailwindCSSの利用例

\<template\>

  \<!-- (1) --\>

  \<div class="flex min-h-screen items-center justify-center bg-gray-100"\>

    \<div class="bg-white p-8 shadow-lg rounded-8 w-96"\>

      \<!-- (2) --\>

      \<h1 class="text-2xl font-bold text-center mb-4"\>予予・請求システム\</h1\>

      \<h2 class="text-xl font-semibold text-center mb-2"\>ログイン\</h2\>

      \<form class="mt-4" @submit.prevent="onSubmit"\>

        \<div class="mb-4"\>

          \<label for="userId" class="block text-sm font-semibold"\>ユーザーID\</label\>

          \<!-- (3) --\>

          \<input

            id="userId"

            v-model="userId"

            type="text"

            class="w-full p-2 border rounded-4 focus:ring focus:ring-blue-300"

            required

          /\>

        \<!-- （省略） --\>

      \</form\>

    \</div\>

  \</div\>

\</template\>

<figure>
![](images/FW_S_CLIENT_01/image1.png)
<figcaption><p>図 1 レンダリングされた画面イメージ</p></figcaption>
</figure>

1)  全体のレイアウトとして以下のTailwindCSSユーティリティクラスを指定している。

    - flex: フレックスボックスレイアウトを使用

    - min-h-screen: 最小高さを画面全体に設定

    - items-center: 垂直方向に中央揃え

    - justify-center: 水平方向に中央揃え

    - bg-gray-100: 背景色を薄いグレーに設定

2)  見出しの書式設定として以下のクラスを指定している。

    - text-2xl, text-xl: 文字サイズを設定（2xlは1.5rem、xlは1.25rem）

    - font-bold, font-semibold: フォントの太さを設定（boldは700、semiboldは600）

    - text-center: テキストを中央揃え

    - mb-4, mb-2: 下部マージンを設定（mb-4は1rem、mb-2は0.5rem）

3)  入力フィールドのレイアウトはtailwindcss/formsプラグインによりデフォルトのスタイルが提供される。加えて以下のクラスを指定している。

    - w-full: 幅を100%に設定

    - p-2: パディングを設定（上下左右すべてに0.5remのパディング）

    - border: ボーダーを適用

    - rounded-4: 角を丸くする（4pxの半径）

    - focus:ring, focus:ring-blue-300: フォーカス時のリングを設定（focus:ringはデフォルトのリング、focus:ring-blue-300は青色のリング）

なお、以下のようなクラスは、デジタル庁Tailwind CSSプラグイン（digital-go-jp/tailwind-theme-plugin）によって拡張された設定を使用している。

- **色 (colors)\**
  text-blue-600、text-blue-500、bg-gray-100、bg-white などのクラスは、プラグインで定義されたカラーパレット（tokens.Color）を使用している。\
  例: text-blue-600 は tokens.Color.Primitive.Blue\[600\].\$value に対応している。

- **フォントサイズ (fontSize)\**
  text-lg、text-2xl、text-xl などのクラスは、プラグインで拡張されたフォントサイズ設定を使用している。\
  例: text-lg は tokens.FontSize\[18\].\$value に対応している。

- **フォントウェイト (fontWeight)\**
  font-bold クラスは、プラグインで設定されたフォントウェイト（tokens.FontWeight）を使用している。\
  例: font-bold は tokens.FontWeight\[700\].\$value に対応している。

## その他

### システム基盤とのインタフェース

特になし。

### 利用するDBテーブル

特になし。

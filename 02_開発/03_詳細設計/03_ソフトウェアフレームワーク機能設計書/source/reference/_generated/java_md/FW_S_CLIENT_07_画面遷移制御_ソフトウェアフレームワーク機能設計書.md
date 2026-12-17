# ソフトウェアフレームワーク機能設計書（FW_S_CLIENT_07：画面遷移制御）

## 機能概要

### 概要

指定されたURLのパスに対応する画面をクライアント側で処理する機能である。

画面間のキー情報の受け渡し、共通レイアウトと個別の画面レイアウトを分離して個別の画面レイアウト部分だけを遷移させるといったことも可能とする。

### API一覧

Vue Routerの標準機能を利用して実現するため、独自のAPIを提供しない。画面遷移の制御を Vue Router に統一することで、シンプルなコード構成と一貫性のあるルーティング管理を実現する。

Vue Routerの詳細は[Vue Routerの公式ドキュメント](https://router.vuejs.org/)を参照。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明                                         |
| --- | --- |
| vue-router   | Vue.jsでのルーティングを提供するライブラリ。 |

### コンポーネント構成

なし。

### 実現方式

本機能では、Vue Router を使用し、クライアント側の画面遷移を制御する。本システムは SPA（Single Page Application） であり、画面遷移時にサーバーリクエストは発生しない。

トップ画面に対するルートコンポーネントに共通部分（ヘッダーやフッター等）のレイアウトを定義し、個別画面部分に\<RouterView /\>（または\<router-view /\>）コンポーネントを配置することで、共通部分の画面レイアウトを再利用しながら、個別の画面レイアウトのみの開発に注力できる。

createRouter()でrouterインスタンスを作成する際、遷移先の個別画面のコンポーネントとURL等のマッピングを定義しておく。

画面遷移時は、\<RouterView /\>を記載した箇所に、URLに対応した画面のHTMLが作成される。

画面遷移の方法として、画面上でのハイパーリンクの場合は\<RouterLink\>（\<router-link\>）コンポーネントを使うことができる。また、イベント処理後、プログラミングによる画面遷移処理を実装する場合は、userRouter()でrouterインスタンスを取得しrouter.pushを使用する。画面間のキー情報の受け渡しはURLパラメータやクエリパラメータを使用する。

 なお、Vue Router を使用し、1つのtsファイルで管理してしまうと、複数チーム、複数人での同時に同じファイルを製造・保守することになるため、複数チーム、複数人での並行開発が難しい。

一般的に、「共通業務画面」（ログイン・メニュー画面等）→「個別業務画面」（各業務・機能の個別画面）の画面遷移になるが、「共通業務」にせよ、「個別業務」にせよ

プロジェクト全体「ルータ定義」→「業務」の「ルート定義」→「機能」の「ルート定義」として、階層化・分割して、管理することで、業務、機能ごとに、画面遷移定義が分割統治されるので、複数チーム、複数人での並行開発が容易になるようにする。

## 機能詳細

### API仕様

なし。

### プロパティ／環境変数

なし。

## 利用例

本機能の利用例を以下に示す。

### コンポーネントとURL等のマッピング定義

複数チーム、複数人での並行開発運用を容易にするため、Vue Routerを使用する際は、「ルーター定義」と「ルート定義」に分けて作成する。

「ルーター定義」はプロジェクトで1つ作成し、Vue Routerの基本設定やルーターインスタンスの生成を行う。「ルート定義」は、対象業務または機能内の画面についてURLパターンと画面のコンポーネントの紐づけを定義する。業務または機能単位に分割して作成することができるので、開発者が独立して設計・実装しやすいAP構造となる。

#### ルーター定義の実装

ルーター定義では、Vue RouterのcreateRouterにより、各業務または機能単位に分割したルート定義を取りまとめて登録するプロジェクト全体のルーティング設定をする。

必要に応じてbeforeEachといったナビゲーションガード等の追加設定を行うことができる。

- ルーター定義ファイルの実装例（yysk-client

// import部分

import { createRouter, createWebHistory, type RouteLocationNormalized } from "vue-router"

import …

// ルーティングの基本設定部分

export const router = createRouter({

  // historyモードの設定（必須）

  // ルート定義（必須）

  // その他オプション設定（任意）

})

// 追加設定

router.beforeEach((to, from, next) =\> {

  // 認証チェックなど、遷移前に必要な処理を記載

})

export default router

/src/usecases/shared/router/index.ts）

##### importの実装例

// (1)

import { createRouter, createWebHistory, type RouteLocationNormalized } from "vue-router"

// (2)

import { commonRouter } from "../common/shared/router/commonRouter"

import { recipientRouter } from "../vaccination/shared/router/recipientRouter"

import { questionnaireRouter } from "../vaccination/shared/router/questionnaireRouter"

import { recordRouter } from "../vaccination/shared/router/recordRouter"

import { usecaseRouter } from "../billing/shared/router/usecaseRouter"

VueRouterだけでなく、取りまとめる各業務または機能単位のルート定義をインポートしておく。

1.  Vue Routerの必要な機能をインポート。

2.  各機能のルート定義をインポート。

##### ルーティングの基本設定の実装例

- VueRouterのネストされたルート設定の機能を利用し、この例では、業務単位のルート定義、importした機能単位のルート定義を取りまとめている。

これにより、「業務」→「機能」で階層化してルート定義の管理が可能となる。

// vaccination業務のルート定義

const vaccinationRoutes = {

  path: "/A01", // (1)

  redirect: { path: " /A01/A0101" }, // (2)

  children: \[

```
    {
      path: "A0101",
      children: recipientRouter, // (3)
    },
```

    // A0102以降の機能画面を記載

    ・・・

  \],

}

// billing業務のルート定義

const billingRoutes = {

  // ommit

}

// 各機能のルート定義をスプレッド構文で結合して一つの配列を作成

const appRoutes = \[

 ...commonRouter,

  vaccinationRoutes,

  billingRoutes,

\]

1.  URLのパスを設定。

2.  リダイレクトを設定。当該業務のトップのパスへアクセスしたとき、指定した機能画面のパスへリダイレクトし遷移する。

3.  画面IDのパスを定義したルート定義を設定。

export const router = createRouter({

  history: createWebHistory(import.meta.env.BASE_URL), // (1)

  routes: appRoutes, // (2)

  scrollBehavior(to, from, savedPosition) { // (3)

    if (savedPosition) {

      // スクロール位置の取得

      return new Promise((resolve) =\> {

        setTimeout(() =\> {

          resolve(savedPosition)

        })

      }

    }

    // 通常遷移時は画面トップへスクロール

    return { left: 0, top: 0 }

  },

})

ルーターインスタンスの作成

1.  historyモードの設定。HTML Living StandardのHistory APIを使用してURLを管理し、SPAでもブラウザの戻る/進むボタンによる履歴操作を可能にする。ベースとなるパスはViteの環境変数で設定したパスを指定。

2.  ルーティング定義。ルーティング設定を、オプションを持つオブジェクトの配列で定義する。今回は別で定義したルート設定（appRoutes）を使用。

3.  ページ遷移時のスクロール位置を制御する。ブラウザの戻る/進むの場合は遷移前の位置、リンクや送信ボタンなどによる遷移の場合はトップに移動する。

##### 追加設定の実装例

ここでは、beforeEach、afterEaehを用いたナビゲーションガードの実装例を示す。

router.beforeEach((to, from, next) =\> {

  // 認証チェックなど、遷移前に必要な処理を記載

})

router.afterEach((to: RouteLocationNormalized) =\> {

  // アクセス解析の送信など、遷移後に必要な処理を記載

})

その他のVue Routerの追加設定（Navigation Guards、Route Meta Fields、Scroll Behaviorなど）については、[公式ドキュメント](https://router.vuejs.org/guide/)のAdvancedセクションを参照のこと。

#### ルート定義の実装

##### 共通業務画面のルート定義の実装例

「共通業務画面」とはログイン画面やメニュー画面等、業務横断で利用する機能の画面を指す。

プログラムの保守性を考慮し、画面IDと機能名を定数定義（routeNames.ts）に管理する。

また、定数を使用した実際のルート定義（commonRouter.ts）に管理する。

- 画面IDと機能名称の定数定義

（yysk-client/src/usecases/common/shared/router/routeNames.ts）

export const ROUTE_NAMES = {

  LOGIN: "SC_Z9999_01",

  DASHBOARD: "SC_A0001_01",

  // その他共通画面のnameと画面IDを定義

}

- 共通画面のルート定義

import { ROUTE_NAMES } from '../routeNames' // (1)

export const commonRouter= \[

```
  {
    path: "/login", // (2)
    name: ROUTE_NAMES.LOGIN, // (3)
    component: () =\> import("@/usecases/common/login/views/Login.vue"), // (4)
  },
```

  // 他の共通処理を記載

\]

（yysk-client/src/usecases/common/shared/router/commonRouter.ts）

1.  画面IDを定数として管理しているファイルをインポート。

2.  ブラウザのURLに表示されるパスを指定。

3.  画面遷移時に使用する画面IDを定数から指定。パスが変更されても画面IDは変更されないため、画面遷移の記述を修正する必要がない。

4.  画面のコンポーネントを設定する。初期ロード時の負荷軽減のため、動的インポートを使用。

※遷移方法については「4.3. ページ遷移の実装方法」を参照。

##### 個別業務画面のルート定義の実装例

「個別業務画面」は、通常、メニュー画面等の「共通業務画面」から遷移してくる、各個別の機能の業務画面を指す。

「共通業務画面」と同様に、画面IDと機能名を定数定義し、定数を使用した実際のルート定義を管理する。

- 個別業務画面のルート定義

ここでは、接種対象者（recipient）の機能におけるルート定義を例に示す。

export const recipientRouter = \[

```
  {
    path: "",
    redirect: "SC_A0101_01", // (1)
  },
```

```
  {
    path: "SC_A0101_01",
    name: "SC_A0101_01", // (2)
    component: () =\> import("../views/RecipientListView.vue"),
    children: \[
```
      // 配下画面のルート定義を記載

    \]

  },

```
  {
    path: "SC_A0101_02/:id", // (3)
    name: " SC_A0101_02",
    component: () =\> import("../views/RecipientDetailView.vue"),
    props: true, // (4)
  },
```

  // 他画面のルート定義を記載

\]

（yysk-client/src/usecases/vaccination/shared/router/recipientRouter.ts）

1.  当該機能のトップのパスへアクセス時、指定の画面のパスへリダイレクトし遷移。

2.  実際の物理的なpathに依存しない、nameを指定。ここでは画面IDとしている。

3.  URLパラメータ':id'を含むパスを設定した例。対象データを特定するためのidをURLパラメータとして受け取る。クエリパラメータはルート定義では設定不要。パラメータの設定に関しては[公式ドキュメント](https://router.vuejs.org/guide/essentials/dynamic-matching.html)を参照。遷移時のパラメータの受け渡し方法は「4.3. ページ遷移の実装方法」を参照。

4.  URLパラメータをpropsとして渡すことを有効化。URLパラメータをコンポーネントのpropsとして直接受け取ることができvue-routerに依存しないようになる。

※遷移方法については「4.3. 画面遷移の実装方法」を参照。

### コンポーネントの基本実装

ルーティング機能を使うための土台となる設定をルートコンポーネントで行う。

\<template\>

  \<div\>

    \<nav\>

      \<!-- (1) --\>

    \<RouterView /\>

  \</div\>

\</template\>

\<script setup lang="ts"\>

import { RouterView } from 'vue-router' // (2)

\</script\>

App.vueの実装例

1.  VueRouterで呼び出されたコンポーネントが表示される領域。

2.  vue-routerのインストール。

また、ルート定義がネストされている場合、親コンポーネントでも\<RouterView /\>を記載する必要がある。

\<template\>

  \<!-- ヘッダーなど記載 --\>

  \<div\>

    \<RouterView /\>

  \</div\>

\</template\>

\<script setup lang="ts"\>

import { RouterView } from 'vue-router'

// ommit

\</script\>

RecipientListView.vueの実装例

### 画面遷移の実装

画面遷移の方法は、用途に応じて以下のように使い分ける。

router-link → 静的な遷移（ナビゲーションメニュー、一覧のリンクなど）

router.push → ユーザー操作後に画面遷移（ボタン押下、フォーム送信後の遷移など）

router.replace → ブラウザの戻るボタンを無効にしたい場合（ログイン後のダッシュボード遷移など）

router.go(-1) → ユーザーの「戻る」アクションを実装する場合

以降で、実装例を示す。

\<template\>

  \<div\>

    \<!-- (1) --\>

    \<router-link :to="{

      name: ROUTE_NAMES.DASHBOARD

    }"\>ダッシュボードへ\</router-link\>

    \<!-- (2) --\>

    \<router-link :to="{

      name: 'SC_A0101_02',

      params: { id: recipient.id },

      query: { mode: 'edit' }

    }"\>詳細画面へ\</router-link\>

    \<!-- (3) --\>

    \<router-link

      :to="\`/A01/A0101/SC_A0101_02/\${recipient.id}?mode=edit\`"

    \>詳細画面へ\</router-link\>

  \</div\>

\</template\>

\<script setup lang="ts"\>

import { ref } from 'vue'

import { ROUTE_NAMES } from '@/router/routeNames' // (4)

const recipient = ref(await fetchRecipient()) // APIなどからデータを取得

\</script\>

router-linkによる遷移の実装例

1.  インポートした定数からnameを指定してオプション形式で遷移リンクを作成。

2.  画面IDをnameに指定してオプション形式で遷移リンクを作成。

3.  pathを記載して遷移リンクを作成。外部から提供されたURLを直接使用する場合などで使用する。共通画面・業務画面どちらの場合も記載方法は同じ。

4.  画面IDを定数として管理しているファイルをインポート。

※パスの変更に強く、パラメータの扱いが明確なため、画面遷移にはオプション形式を使用する。

#### router.pushによる遷移の実装例

\<template\>

  \<!-- ommit --\>

\</template\>

\<script setup lang="ts"\>

  import { ref } from "vue";

  import { useRouter } from "vue-router"; // (1)

  import { ROUTE_NAMES } from "@/router/routeNames"; // (2)

  const router = useRouter(); // (3)

  const recipient = ref(await fetchRecipient()); // APIなどからデータを取得

  const toDashboardByOptions = () =\> {

    // (4)

    router.push({

      name: ROUTE_NAMES.DASHBOARD,

    });

  };

  const toDetailByOptions = () =\> {

    // (5)

    router.push({

      name: 'SC_A0101_02',

      params: { id: recipient.value.id },

      query: { mode: "edit" },

    });

  };

  const toDetailByPath = () =\> {

    router.push(\`/A01/A0101/SC_A0101_02/\${recipient.value.id}?mode=edit\`); // (6)

  };

\</script\>

1.   Vue Routerが提供するルーター操作用の関数をインポート。

2.  共通画面の画面IDを定数として管理しているファイルをインポート。

3.  ルーターのインスタンスを取得。

4.  インポートした定数からnameを指定してオプション形式で画面遷移を実行。

5.  画面IDをnameに指定してオプション形式で画面遷移を実行。

6.  pathを記載して画面遷移を実行。外部から提供されたURLを直接使用する場合などで使用する。共通画面・業務画面どちらの場合も記載方法は同じ。

※パスの変更に強く、パラメータの扱いが明確なため、画面遷移にはオプション形式を使用する。

\<template\>

  \<!-- ommit --\>

\</template\>

\<script setup lang="ts"\>

  import { ref } from "vue"

  import { useRouter } from "vue-router" // (1)

  import { ROUTE_NAMES } from "@/router/routeNames" // (2)

  const router = useRouter(); // (3)

  const recipient = ref(await fetchRecipient()) // APIなどからデータを取得

  const goToDashboard = () =\> {

    // (4)

    router.replace({

      name: ROUTE_NAMES.DASHBOARD,

    })

  }

  const goToDetail = () =\> {

    // (5)

    router.replace({

      name: 'SC_A0101_02',

      params: { id: recipient.value.id },

      query: { mode: "edit" },

    })

  }

  const goToDetailWithPath = () =\> {

    router.replace(\`/A01/A0101/SC_A0101_02/\${recipient.value.id}?mode=edit\`) // (6)

  }

\</script\>

router.replaceによる遷移の実装例

1.   Vue Routerが提供するルーター操作用の関数をインポート。

2.  共通画面の画面IDを定数として管理しているファイルをインポート。

3.  ルーターのインスタンスを取得。

4.  インポートした定数からnameを指定してオプション形式で画面遷移を実行。

5.  画面IDをnameに指定してオプション形式で画面遷移を実行。

6.  pathを記載して画面遷移を実行。外部から提供されたURLを直接使用する場合などで使用する。共通画面・業務画面どちらの場合も記載方法は同じ。

※パスの変更に強く、パラメータの扱いが明確なため、画面遷移にはオプション形式を使用する。

\<template\>

  \<div\>

    \<button @click="goBack"\>前の画面へ戻る\</button\>

  \</div\>

\</template\>

\<script setup lang="ts"\>

import { useRouter } from 'vue-router' // (1)

const router = useRouter() // (2)

// (3)

const goBack = () =\> {

  router.go(-1)

}

\</script\>

router.go(-1)による遷移の実装例

1.  Vue Routerが提供するルーター操作用の関数をインポート。

2.  ルーターのインスタンスを取得。

3.  「戻る」ボタンの実装

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

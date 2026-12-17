# ソフトウェアフレームワーク機能設計書（FW_S_CLIENT_12：セッション管理（クライアント））

## 機能概要

### 概要

ユーザのブラウザ上での一連の操作において画面間で引き継ぎアクセスが必要な一時保存情報を管理する機能を実現する。

### API一覧

Vue.js の状態管理ライブラリを利用する方針のため、独自の API提供は行わない。

詳細は[Pinia](https://pinia.vuejs.org/)および[Pinia Plugin Persitedstate](https://prazdevs.github.io/pinia-plugin-persistedstate/)のドキュメントを参照のこと。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名                | 説明                                        |
| --- | --- |
| pinia                       | Vue.js用の状態管理ライブラリ                |
| pinia-plugin-persistedstate | Piniaの状態をブラウザに永続化するプラグイン |

### コンポーネント構成

なし。

### 実現方式

Piniaを使用してデータ管理を実装する。Piniaは、Vue.js用の状態管理ライブラリである。

Piniaを採用した主な理由は以下となる。

1.  Vue.js公式が現在推奨する状態管理ライブラリである

2.  従来の状態管理ライブラリであるVuexと比較して、シンプルな実装と型推論などのTypeScriptのサポートが充実している

3.  Vue標準機能と比較して、ストアを機能単位で分割できるため、コードの管理や修正が容易である

4.  VuexやVue標準機能と比較して、Vue.js用の開発者ツール（Vue DevTools）での状態変更の追跡やデバッグ機能が充実している

なお、Piniaのデータはメモリ上に保持されるため、画面リロード時にデータは初期化され、タブ間共有されない。そのため、pinia-plugin-persistedstateプラグインを使用してデータをWeb Storage APIのlocalStorageと同期することで、画面リロード時のデータ復元やタブ間共有を実現する。不要なセッションのデータはログイン時にストアの初期化を行う。

localStorageの詳細は [Window: localStorage プロパティ](https://developer.mozilla.org/ja/docs/Web/API/Window/localStorage) を参照。

### 同一オリジンポリシー

ブラウザの同一オリジンポリシーにより、localStorageで共有ができるのは共通のドメインから取得した情報に原則限る。

## 機能詳細

### API仕様

詳細は[Pinia](https://pinia.vuejs.org/)および[Pinia Plugin Persitedstate](https://prazdevs.github.io/pinia-plugin-persistedstate/)のドキュメントを参照のこと。

### プロパティ／環境変数

なし。

## 利用例

本機能の利用例を以下に示す。

### ストアの実装

ストアの定義の実装例を示す。

import { defineStore } from 'pinia'

import { ref, computed } from 'vue'

export const useStore = defineStore('storeName', () =\> {

  // refで、ストアで管理する状態データ(state)を定義

  const user = ref('')

  // computedプロパティで算出データを取得する関数(getter)を定義

  const isLoggedIn = computed((): boolean =\> { // ログイン済みかどうかを返す算出プロパティ

    return !!user.value

  })

// 状態を更新するアクションをfunctionで定義

  function reset() { // ストア情報をリセットするメソッド

    user.value = null

  }

  return { user, isLoggedIn, reset } // 外部から使用したいデータ、算出プロパティ、関数を記載

}, {

  persist: true  // (1)

})

VueのOption APIと同じ方法もあるが、ここでは、Vueの実装方法と合わせて[Composite APIと同じ方法](https://pinia.vuejs.org/core-concepts/#Setup-Stores)で定義する例を示す。なお、Composite APIの場合は、Option APIのときに提供させる\$resetメソッドがないため、リセットするメソッドは独自に実装する。

1.  永続化オプション。trueを設定することで、Pinia Plugin Persistedstateの機能によりブラウザのローカルストレージに保存される。

永続化オプションに関してより細かい設定が必要な場合、[Pinia Plugin Persitedstate](https://prazdevs.github.io/pinia-plugin-persistedstate/guide/config.html)のドキュメントを参照すること。

### ストアで管理する状態の操作処理の実装

- ユーザ検索に関する状態管理を行うストアの設定例

import { defineStore } from "pinia"

import { ref } from "vue"

import type { SearchUser } from "../types/searchUsers" // 検索結果の型定義

export const useStore = defineStore("storeName", () =\> {

    const store = useStore(); // 自分自身のストアを取得

    // ストアで管理するデータを定義

    const userId = ref("")

    const userName = ref("")

    const email = ref("")

    const results = ref\<SearchUser\[\]\>(\[\])

    // 同期処理メソッドを記載

    function syncLocalStorage() {

      ※次ページ参照 // (1)

    }

    // リセットメソッドを記載

    function reset() {

      store.\$patch({

        userId: "",

        userName: "",

        email: "",

        results: \[\],

      })

    }

    return { userId, userName, email, results, syncLocalStorage, reset }

  },

```
  {
    persist: true, // 永続化オプション
  }
```

)

1.  同期処理メソッドの処理について

Pinia Plugin Persistedstateは、ブラウザの更新ボタンによる再描画や、初期画面表示でのアプリケーション起動時（JavaScriptが完全に再読み込みされる時）にlocalStorageから状態を自動で復元する。

SPAでの画面遷移時は、単なるコンポーネントの切り替えであり、上記のようなJavaScriptの再読み込みは発生しないため、localStorageに対する自動的な同期は行われない。入力した内容を、別タブで表示している画面へも共有・反映したい等のケースでは、ストアが管理するデータの最新状態を反映する同期処理を実装し、明示的に呼び出す必要がある。

    function syncLocalStorage() {

      // localStorageから'userSearch'というキーで保存されているデータを取得。

      const savedState = localStorage.getItem("userSearch")

      if (savedState) {

        // localStorageから取得した文字列データをJavaScriptのオブジェクトに変換。

        const state = JSON.parse(savedState)

        // 全状態まとめて同期する場合の同期方法

        store.\$patch({state})

        // 特定の状態を同期する場合の同期方法

        store.\$patch({

          userId: state.userId \|\| "",

          userName: state.userName \|\| "",

          email: state.email \|\| "",

        })

      }

    }

- ユーザ検索画面の\<script\>部分の実装例

import { useUserSearchStore } from "../stores/userSearch" // ストアのインポート

const userSearchStore = useUserSearchStore() // ストアのインスタンスを生成

userSearchStore.syncLocalStorage() // ストアの同期処理を実行

// (1)

userSearchStore.userId = "user1"

userSearchStore.results = \[

  { userId: "user1", userName: "山田太郎", email: "yamada@example.com" },

  { userId: "user2", userName: "鈴木一郎", email: "suzuki@example.com" },

\]

// (2)

const storeUserId = userSearchStore.userId

const displayResults = userSearchStore.results

1.  ストアで管理している状態を更新。

2.  ストアで管理している状態を参照。

### ストアで管理する状態の初期化について

#### 初期化処理の実装

不要なセッションのデータはストアの初期化を行う。初期化処理は各ストアで定義する。

import { useRegisterUserStore } from "../stores/registerUser"

const store = useRegisterUserStore()

store.reset() // (1)

登録完了画面の\<script\>部分の実装例

1.  ストアで定義した初期化メソッドを使用して、ストア内のすべての状態を初期化する。

#### ログイン時の初期化処理の実装

ストアは永続化されているため、ログイン時に前回ログイン時の引き継ぎ不要なデータ（表示するページ数など）を全て初期化する必要がある。そのため、業務単位でストアを一括で初期化するモジュールを作成し、ログイン時に実行する必要がある。

##### ストア初期化モジュールの実装例

// (1)

import { useRecipientStore } from "../stores/recipientStore"

import { useQuestionnaireStore } from "../stores/questionnaireStore"

import { useRecordStore } from "../stores/recordStore"

// (2)

export const resetVaccinationStores = () =\> {

  // (3)

  const recipientStore = useRecipientStore()

  const questionnaireStore = useQuestionnaireStore()

  const recordStore = useRecordStore()

  // (4)

  recipientStore.reset()

  questionnaireStore.reset()

  recordStore.reset()

}

1.  初期化が必要なストアをインポート。

2.  リセット用の関数を定義。

3.  各ストアのインスタンスを取得。

4.  各ストアで定義した初期化処理を実施。

##### ログイン処理の\<script\>部分の実装例

// (1)

import { resetVaccinationStores } from "../utils/resetVaccinationStores"

import { resetBillingStores } from "../utils/resetBillingStores"

const login = async () =\> {

  try {

    // ログイン処理

    // (2)

    resetVaccinationStores()

    resetBillingStores()

    // ログイン後の画面遷移

  } catch (error) {

    // エラー処理

  }

}

1.  業務単位でモジュール化した初期化処理をインポート。

2.  ストア初期化関数を実行。

### 保存データを難読化する場合の実装

localStorageに保存されたデータは開発者ツールから確認や改ざんが可能なため、ログイン状態やユーザロールの情報を直接編集され、意図しない画面遷移を許してしまう可能性がある。そのためユーザの権限情報や認証情報など、機密性の高いデータを保存する場合に難読化が必要となる。なお、子の難読化は簡易的なものであり、完全なセキュリティを担保するものではない。そのため、パスワードなど読み取られてはならない重要な機密情報はlocalStorageへの保存を避けるべきである。

localStorageに保存されるデータを難読化する場合、persistオプションのserializerを使用する。

persistオプションのserializerには、以下のようにデータの保存時の変換処理(serialize)と読み込み時の復元処理(deserialize)をオブジェクト形式で定義する必要がある。ここではエンコード方式としてURLエンコードとBase64エンコードを使用する例を示す。

import { defineStore } from "pinia";

import type { StateTree } from "pinia"; // serializerオプションで使用する型：StateTreeをインポート

interface AuthStoreState {

  ※次ページ参照 // (1)

}

function isAuthStoreState(data: unknown): data is AuthStoreState {

  ※次ページ参照 // (2)

}

export const useAuthStore = defineStore("store",() =\> {

  // omit

},{

  persist: {

    serializer: {  ※次ページ参照 // (3)

      serialize: (value: StateTree): string =\> {},

      deserialize: (value: string): StateTree =\> {}

    }

  }

})

また、復元処理時の型安全性のために状態の型定義と型ガードをストア外で実装する必要がある。

1.  状態の型定義について

ストアで管理する状態の型定義を行う。serializerオプションでの型チェックやデシリアライズ時の型ガードで型を再利用するため、ストア外で型を定義する必要がある。ストア内で定義した場合、これらの処理で型を参照できないため、型安全性を確保できない。

この型定義により、TypeScriptの型チェック機能を活用でき、コード補完やリファクタリング時の安全性を確保できる。また、localStorageからデータを復元する際の型安全性を確保する上でも重要な役割を果たす。

interface AuthStoreState {

  userRole: string

}

2.  型ガードの実装について

型ガードは、デシリアライズ時に復元したデータが正しい型であることを検証する関数として実装する。localStorageから取得したデータは任意の形式である可能性があるため、型安全性を確保するために必要となる。

function isAuthStoreState(data: unknown): data is AuthStoreState {

  return (

    typeof data === 'object' && // オブジェクトであることを確認

    data !== null && // nullでないことを確認

    typeof (data as any).userRole === 'string' // userRoleプロパティが文字列型であることを確認

    // 必要に応じて他のプロパティのチェックを追加

  )

}

3.  Serializerオプションの設定について

localStorageへの保存時のデータ変換処理(serialize)と読み込み時の復元処理(deserialize)をオブジェクト形式で実装する。serializeメソッドでデータの変換を行い、deserializeメソッドでデータの復元を行う。deserializeメソッドでは型ガードを使用して復元データの型安全性を確保する。

export const useAuthStore = defineStore("store",() =\> {

  // omit

},{

  persist: {

    serializer: {

      serialize: (value: StateTree): string =\> {

        const json = JSON.stringify(value) // オブジェクトをJSON文字列に変換

        const encoded = encodeURIComponent(json) // URLエンコード

        return btoa(encoded) // Base64エンコード

      },

      deserialize: (value: string): StateTree =\> {

        try {

          const decoded = atob(value) // Base64デコード

          const json = decodeURIComponent(decoded) // URLデコード

          parsed = JSON.parse(json) // JSON文字列をオブジェクトに変換

          if (isAuthStoreState(parsed)) { // 型チェック

            return parsed

          }

          console.error("データの形式が正しくありません", parsed)

        } catch (e) {

          console.error("localStorage復号に失敗しました", e)

        }

        return { userRole: "" } as AuthStoreState // エラー時は初期値を返却

      }

    }

  }

})

#### 難読化処理の共通定義による実装

タブ間共有のための同期処理でもデコード処理が必要となるため、変換処理は共通定義として切り出すことで、同じロジックを再利用できる。

以下に共通定義を用いた実装例を示す。

import { defineStore, StateTree } from 'pinia'

import type { StateTree } from 'pinia'

interface AuthStoreState { // 状態の型定義

  userRole: string

}

function isAuthStoreState(data: unknown): data is AuthStoreState { // 型ガード

  return (

    typeof data === 'object' &&

    data !== null &&

    typeof (data as any).userRole === 'string'

  )

}

const serializer = { // (1)

  serialize: (value: StateTree): string =\> {

    const json = JSON.stringify(value)

    const encoded = encodeURIComponent(json)

    return btoa(encoded)

  },

  deserialize: (value: string): StateTree =\> {

    try {

      const decoded = atob(value)

      const json = decodeURIComponent(decoded)

      parsed = JSON.parse(json)

      if (isAuthStoreState(parsed)){

        return parsed

      }

      console.error("データの形式が正しくありません。", parsed)

    } catch (e){

      console.error('localStorage復号に失敗しました', e)

    }

    return { userRole: '' } as AuthStoreState

  },

}

export const useAuthStore = defineStore('auth', () =\> {

  …（ストア定義部分）

保存データの難読化処理を含むストアの実装例（前提定義部分）

- 保存データの難読化処理を含むストアの実装例（ストア定義部分）

…（前提定義部分）

export const useAuthStore = defineStore('auth', () =\> {

  const userRole = ref\<AuthStoreState\['userRole'\]\>('')

 

  function syncLocalStorage() {

    const savedState = localStorage.getItem("auth")

    if (savedState) {

      const parsedState = serializer.deserialize(savedState) // 共通定義のシリアライズ処理を使用

      if (!parsedState) {

        console.error('LocalStorageからのデータ復元に失敗しました。')

       return

      }

      userRole.value = state.userRole

    }

  }

  return { userRole, syncLocalStorage }

}, {

  persist: {

    serializer: serializer // (2)

  }

})

1.  シリアライズ処理を共通処理として定義。serializerオブジェクトとして、データの保存時の変換処理(serialize)と読み込み時の復元処理(deserialize)を作成。

2.  共通定義したシリアライズ処理を使用してpersistオプションを設定。これにより、localStorageへの保存時にデータが難読化され、読み込み時に復元される。

#### ユーティリティとしての難読化処理の実装

複数のストアで同じ難読化処理を使用する場合は、ユーティリティとして切り出して各ストアでimportして使用することも可能である。

以下にユーティリティとして切り出した難読化処理の実装例を示す。

- ユーティリティの実装例（例：utils/seralizer.ts）

import type { StateTree } from "pinia"

export type Serializer = { // (1)

  serialize: (value: StateTree) =\> string;

  deserialize: (value: string) =\> StateTree;

}

export const createSerializer = \<T extends StateTree\>( // (2)

  isValid: (data: unknown) =\> data is T, // 復元したデータがT型であることを検証する型ガード関数

  defaultValue: T // エラー時に返却するデフォルト値

) Serializer =\> ({

  serialize: (value: StateTree): string =\> {

    const json = JSON.stringify(value)

    const encoded = encodeURIComponent(json)

    return btoa(encoded)

  },

  deserialize: (value: string): StateTree =\> {

    try {

      const decoded = atob(value);

      const json = decodeURIComponent(decoded)

      const parsed = JSON.parse(json)

      if (isValid(parsed)) {

        return parsed

      }

      console.error("データの形式が正しくありません", parsed)

    } catch (e) {

      console.error("データの復元に失敗しました", e)

    }

    return defaultValue  // デフォルト値を返す

  }

})

1.  serializeとdeserializeという2つの関数プロパティを持つオブジェクトの型を定義。

2.  シリアライズ処理とデシリアライズ処理を定義した関数。任意のデータの型に対応できるようジェネリクス型Tを定義する。型ガード関数とデフォルト値を引数に受け取り、データの難読化（エンコード）と復号（デコード）の処理を含むオブジェクトを返す。

- ユーティリティによる難読化処理を含むストアの実装例（前提定義部分）

import { defineStore } from "pinia"

import { ref } from "vue"

import { createSerializer, type Serializer } from "../utils/serializer" // (1)

interface AuthStoreState { // 状態の型定義

  userRole: string

}

function isAuthStoreState(data: unknown): data is AuthStoreState { // 型ガード

  return (

    typeof data === "object" &&

    data !== null &&

    typeof (data as any).userRole === "string"

  )

}

const defaultState: AuthStoreState = { // (2)

  userRole: "",

}

const serializer: Serializer = createSerializer\<AuthStoreState\>(isAuthStoreState, defaultState) // (3)

export const useAuthStore = defineStore("auth",() =\> {

…（ストア定義部分）

1.  共通定義したシリアライズ処理の型定義(Serializer)とシリアライザーを生成する関数(createSerializer)をインポート。

2.  ストアで管理する状態のデフォルト値を定義し一元管理。シリアライズ処理のエラー時の返却値としても使用される。

3.  AuthStoreState型と型ガード関数、デフォルト値を指定してシリアライズ処理用のオブジェクトを生成。

- ユーティリティによる難読化処理を含むストアの実装例（ストア定義部分）

…（前提定義部分）

export const useAuthStore = defineStore("auth",() =\> {

  const userRole = ref\<AuthStoreState\["userRole"\]\>(defaultState.userRole) // defaultStateのデフォルト値を使用

  function syncLocalStorage() {

    const savedState = localStorage.getItem("auth")

    if (savedState) {

      const parsedState = serializer.deserialize(savedState)

      if (!parsedState) {

        console.error("LocalStorageからのデータ復元に失敗しました。")

        return

      }

      userRole.value = state.userRole

    }

  }

  return { userRole, syncLocalStorage }

},{

  persist: {

    serializer: serializer

  }

})

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

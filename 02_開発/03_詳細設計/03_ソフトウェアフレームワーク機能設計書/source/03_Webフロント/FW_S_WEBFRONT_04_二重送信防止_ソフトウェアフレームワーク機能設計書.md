# ソフトウェアフレームワーク機能設計書（FW_S_WEBFRONT_04：二重送信防止）

## 機能概要

### 概要

ボタンの連続クリックやフォームの重複送信等により、同一の登録・更新処理が重複して起動されることを抑止する機能を提供する。

- 二重送信防止の対象

  - 本機能の対象は、サーバのデータを登録・更新・削除する操作（以下、更新操作）とする。
  - 参照のみの操作（検索、一覧表示）は、重複して起動されてもデータが重複しないため、本機能の対象外とする。

- 処理結果が不明な状態

  - 更新操作の要求を送信した後、タイムアウトや通信断によりサーバからの応答を受信できない場合、サーバで処理が完了したか否かをクライアントは判定できない。本書では、この状態を「処理結果が不明な状態（以下、結果不明）」と呼ぶ。
  - 結果不明の状態で同じ要求を無条件に再送すると、サーバで処理が完了していた場合に重複更新となる。そのため、結果不明の場合は対象操作を無効化したままブラウザに保持し、業務APが処理結果を確認した後、または利用者の明示的な操作による再送（同一取引IDを使用）に限って再実行を許可する。

### API一覧

二重送信防止はReactおよびブラウザの標準機能を使用し、独自のAPIは提供しない。


| No | 区分 | 機能 | 説明 | 参照先 |
| --- | --- | --- | --- | --- |
| 1 | React（Hooks） | `useState` | 処理中か否かの状態を管理し、ボタンの非活性化および処理中の表示に使用する。 | [React公式ドキュメントのuseState](https://ja.react.dev/reference/react/useState) |
| 2 | React（Hooks） | `useRef` | 処理中か否かのフラグ（以下、実行中フラグ）および取引IDを保持し、同一処理の重複起動の抑止に使用する。 | [React公式ドキュメントのuseRef](https://ja.react.dev/reference/react/useRef) |
| 3 | ブラウザ標準（HTML） | ボタンの`disabled`属性 | 処理中のボタンを非活性にする。 | [MDNのHTMLButtonElement: disabledプロパティ](https://developer.mozilla.org/ja/docs/Web/API/HTMLButtonElement/disabled) |
| 4 | ブラウザ標準（Web Crypto API） | `crypto.randomUUID()` | サーバ側の重複実行制御に用いる取引IDを生成する。<br>安全なコンテキスト（HTTPSまたはlocalhost）でのみ利用可能である。 | [MDNのCrypto: randomUUID()メソッド](https://developer.mozilla.org/ja/docs/Web/API/Crypto/randomUUID) |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| react | UIの構築とライフサイクル管理のためのライブラリ |

### コンポーネント構成

なし。

### 実現方式

Reactの標準機能であるHooks（`useState`、`useRef`）と、ボタンの`disabled`属性を利用して、二重送信防止を実現する。業務APの画面コンポーネントは、以下の実装ルールに従って更新操作のイベントハンドラを実装することを推奨する。

> 補足：本設計書では、ボタンのdisabled属性によりボタンを非活性にし、実行中フラグを用いて更新操作のイベントハンドラを実行させない状態とすることを「対象操作を無効化する」と記載している。

#### 重複起動の抑止

更新操作のイベントハンドラでは、`useRef`の実行中フラグと`useState`の処理中の状態を併用する。

- `useRef`（実行中フラグ）：イベントハンドラの先頭で確認し、処理中であれば処理を実行せずに終了する。同一処理の重複起動の抑止に使用する。
- `useState`（処理中の状態）：ボタンの`disabled`属性に設定し、処理中のボタンを非活性にする。処理中の表示（「処理中...」の表示）にも使用する。

`useState`で管理する状態は、更新後の再レンダリングで画面に反映される。そのため、再レンダリング前に同じイベントハンドラが再度呼び出された場合（連続クリック、Enterキーの連続入力）、`useState`の値だけでは処理中であることを判定できない。`useRef`の値は代入と同時に参照できるため、実行中フラグで重複起動を抑止する。一方、`useRef`の値を更新しても再レンダリングは行われないため、ボタンの非活性化には`useState`を使用する。

ボタンの`disabled`属性はHTML標準の機能であり、`disabled`属性が設定されたボタンはクリックイベントを発生させない。また、HTMLの仕様では、フォームの既定の送信ボタンが`disabled`の場合、入力欄でのEnterキーによる暗黙の送信は行われない。

>補足：Reactのアクション機能を使用しない理由
>
>Reactでは、非同期処理の実行中状態を管理するアクション機能（`useActionState`、`useTransition`、react-domの`useFormStatus`）が提供されている。ただし、`useActionState`が返すディスパッチ関数を連続して呼び出した場合、各呼び出しはキューに格納されて順に実行されるため、同一処理の重複起動の抑止にはならない。また、結果不明の状態の保持や、取引IDの引継ぎは提供されない。そのため、本機能ではアクション機能を使用せず、`useState`と`useRef`で処理中の状態を管理する。詳細は[React公式ドキュメントのuseActionState](https://ja.react.dev/reference/react/useActionState)を参照のこと。

#### 処理結果に応じた操作可否の更新

更新操作の処理結果に応じて、実行中フラグおよび処理中の状態を以下のとおり更新する。

| 処理結果 | 判定条件 | 対象操作の扱い |
| --- | --- | --- |
| 成功 | 更新操作が正常に終了した場合。 | 完了画面へ遷移する画面では、遷移するまで対象操作を無効のまま保持する。同じ画面で更新を繰り返す画面（編集画面で保存を繰り返す画面）では、対象操作を有効化する。 |
| 失敗 | 更新操作がエラーで終了し、結果不明のエラーでない場合（業務エラー、入力エラー、認可エラー等）。サーバが処理結果を応答しているため、処理が完了していないと判定できる。 | 対象操作を有効化し、利用者が入力内容を修正して再実行できるようにする。 |
| 結果不明 | 更新操作がエラーで終了し、結果不明のエラーである場合（タイムアウト、通信断）。 | 対象操作を無効のまま保持する。自動での再送は行わない。 |

#### 結果不明時の対応

結果不明の状態では、自動での再送を行わない。業務APは、以下のいずれかの方法で利用者に対応させる。
※APIサーバ側が取引IDによる重複実行制御に対応していない更新操作では、No.2の方法を使用しない。

| No | 適用条件 | 対応方法 |
| --- | --- | --- |
| 1 | 処理結果を参照APIで確認できる更新操作。 | 処理結果を確認する。業務APが参照APIで登録・更新の結果を取得し、処理が完了していれば完了時の処理を行い、完了していなければ対象操作を有効化して再操作を許可する。 |
| 2 | APIサーバが取引IDによる重複実行制御に対応している更新操作。 | 利用者の明示的な再送操作（「再送信」ボタンの押下）により、同一の取引IDで再送する。サーバは取引IDで重複を判定し、処理済みの場合は再処理しない。 |


#### 取引IDの管理

サーバ側の重複実行制御に用いる取引IDは、以下のとおり管理する。

- 更新操作の開始時に、`crypto.randomUUID()`で新しい取引IDを生成し、`useRef`で保持する。
- 業務APのサービスは、取引IDをHTTPヘッダに設定してAPIを呼び出す。
- 結果不明の状態から再送する場合は、保持している取引IDを引き継ぐ。
- 失敗の状態から再実行する場合は、新しい取引IDを生成する。利用者が入力内容を修正して再実行する場合に、同一の取引IDで異なる要求内容を送信しないためである。

#### 本機能の適用範囲

処理中の状態は、画面コンポーネントのインスタンスごとに保持する。以下の操作による重複はクライアント側では防止できないため、サーバ側の重複実行制御で防止する。

- ブラウザの再読込、ブラウザの戻る操作の後の再操作
- 画面遷移後に同じ画面へ戻った後の再操作
- 複数のタブ・ウィンドウからの同時操作
- 別ブラウザからの同時操作（例：ブラウザ1"Chrome"、ブラウザ2"Edge"からの同時操作）

同じ画面内の複数のボタンから同一の更新操作を起動する場合は、1つの実行中フラグおよび処理中の状態を各ボタンで共有する。（例：長い入力画面の上部と下部に「保存」ボタンを配置される場合）


## 機能詳細

### API仕様

特になし。

### プロパティ／環境変数

なし。

## 利用例

本機能の利用例を以下に示す。（業務APのサービスおよびHttpClientのインスタンスは、FW_S_WEBFRONT_08_AJAXクライアントに従って実装されているものとする。）

利用例では、業務APのサービスとして以下の関数が実装されているものとする。

  - `registerUser(data, transactionId)`: 利用者を登録するAPIを呼び出し、登録結果（登録した利用者のID（`id`））を返す。引数の登録内容（`data`）は`RegisterUserRequest`型（氏名（`name`）、メールアドレス（`email`））とする。引数の取引ID（`transactionId`）は、HTTPヘッダに設定してAPIサーバへ送信する。 
  - `fetchUserByEmail(email)`:メールアドレスで利用者を検索する参照APIを呼び出し、該当する利用者を返す。該当しない場合は`undefined`を返す。

### 登録ボタンの二重送信防止

登録フォームの送信時に、登録処理の重複起動を抑止する。登録完了後は完了画面へ遷移する。

```tsx
import { useRef, useState, type FormEvent } from 'react'
import { useNavigate } from 'react-router-dom'
import { OtherError } from 'webfront-fw/error'
import { registerUser, type RegisterUserRequest } from '@/services/userService'

export function UserRegisterPage() {
  const navigate = useNavigate()
  const [formData, setFormData] = useState<RegisterUserRequest>({ name: '', email: '' })

  // (1)
  const [isSubmitting, setIsSubmitting] = useState(false)
  // (2)
  const submittingRef = useRef(false)

  const handleSubmit = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault()
    // (3)
    if (submittingRef.current) {
      return
    }
    submittingRef.current = true
    setIsSubmitting(true)

    try {
      const result = await registerUser(formData, crypto.randomUUID())
      // (4)
      navigate('/users/register/complete', { state: { id: result.id } })
    } catch (error) {
      // (5)
      const isUnknownResult = error instanceof OtherError && error.code === 'w.fwsc08.8001'
      if (!isUnknownResult) {
        submittingRef.current = false
        setIsSubmitting(false)
      }
      throw error
    }
  }

  return (
    <form onSubmit={(e) => void handleSubmit(e)}>
      {/* omitted */}
      {/* (6) */}
      <button type="submit" disabled={isSubmitting} className="disabled:opacity-50">
        {isSubmitting ? '処理中...' : '登録'}
      </button>
    </form>
  )
}
```

1. `useState`で処理中の状態を管理する。ボタンの非活性化と処理中の表示に使用する。
2. `useRef`で実行中フラグを管理する。再レンダリング前の連続操作による重複起動の抑止に使用する。
3. イベントハンドラの先頭で実行中フラグを確認し、処理中であれば処理を実行せずに終了する。処理を開始する場合は、実行中フラグと処理中の状態を`true`にする。
4. 登録処理が正常に終了した場合は、完了画面へ遷移する。遷移するまでボタンは非活性のままとする。
5. 登録処理がエラーで終了した場合は、結果不明のエラーか否かを判定する。結果不明のエラーでない場合は、実行中フラグと処理中の状態を`false`にしてボタンを有効化する。結果不明のエラーの場合は、ボタンを非活性のまま保持する。いずれの場合もエラーをスローし、FW_S_WEBFRONT_11_集約例外ハンドリング（フロントエンド）でハンドリングする。
6. ボタンの`disabled`属性に処理中の状態を設定する。非活性時の外観は、Tailwind CSSの`disabled:`バリアントで指定する。

### 処理結果が不明な場合の対応

登録処理でタイムアウトまたは通信断が発生した場合に、利用者に処理結果の確認または再送を選択させる。APIサーバが取引IDによる重複実行制御に対応していることを前提とする。

```tsx
import { useRef, useState, type FormEvent } from 'react'
import { useNavigate } from 'react-router-dom'
import { BusinessError, OtherError } from 'webfront-fw/error'
import { fetchUserByEmail, registerUser, type RegisterUserRequest } from '@/services/userService'

// (1)
type SubmitStatus = 'idle' | 'pending' | 'unknown'

export function UserRegisterPage() {
  const navigate = useNavigate()
  const [formData, setFormData] = useState<RegisterUserRequest>({ name: '', email: '' })
  const [errorMessage, setErrorMessage] = useState<string>()
  const [status, setStatus] = useState<SubmitStatus>('idle')
  const submittingRef = useRef(false)
  // (2)
  const transactionIdRef = useRef<string | undefined>(undefined)

  // (3)
  const execute = async () => {
    if (submittingRef.current || transactionIdRef.current === undefined) {
      return
    }
    submittingRef.current = true
    setStatus('pending')
    setErrorMessage(undefined)

    try {
      const result = await registerUser(formData, transactionIdRef.current)
      navigate('/users/register/complete', { state: { id: result.id } })
    } catch (error) {
      submittingRef.current = false
      // (4)
      if (error instanceof OtherError && error.code === 'w.fwsc08.8001') {
        setStatus('unknown')
        setErrorMessage('登録結果を確認できませんでした。登録状況を確認するか、再送信してください。')
        return
      }
      setStatus('idle')
      if (error instanceof BusinessError) {
        setErrorMessage(error.message)
        return
      }
      throw error
    }
  }

  // (5)
  const handleSubmit = (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault()
    if (submittingRef.current || status === 'unknown') {
      return
    }
    transactionIdRef.current = crypto.randomUUID()
    void execute()
  }

  // (6)
  const handleResend = () => {
    void execute()
  }

  // (7)
  const handleConfirm = async () => {
    const user = await fetchUserByEmail(formData.email)
    if (user) {
      navigate('/users/register/complete', { state: { id: user.id } })
      return
    }
    transactionIdRef.current = undefined
    setErrorMessage(undefined)
    setStatus('idle')
  }

  return (
    <form onSubmit={handleSubmit}>
      {/* omitted */}
      {errorMessage && <p className="text-red-600">{errorMessage}</p>}
      <button type="submit" disabled={status !== 'idle'}>
        {status === 'pending' ? '処理中...' : '登録'}
      </button>
      {/* (8) */}
      {status === 'unknown' && (
        <>
          <button type="button" onClick={handleResend}>再送信</button>
          <button type="button" onClick={() => void handleConfirm()}>登録状況を確認</button>
        </>
      )}
    </form>
  )
}
```

1. 処理中の状態に加えて結果不明の状態を管理するため、`useState`で`idle`（初期状態）、`pending`（処理中）、`unknown`（結果不明）の3つの状態を管理する。
2. 取引IDを`useRef`で保持する。結果不明の状態から再送する場合に、同一の取引IDを引き継ぐ。
3. 登録処理を実行する関数を定義する。実行中フラグが`true`の場合、または取引IDを保持していない場合は、処理を実行しない。
4. 結果不明のエラーの場合は、状態を`unknown`にしてメッセージを表示する。結果不明のエラーを画面でキャッチすることで、共通エラー画面への遷移による状態と取引IDの破棄を防ぐ。業務エラーの場合は、状態を`idle`に戻してメッセージを表示する。それ以外のエラーはスローし、FW_S_WEBFRONT_11_集約例外ハンドリング（フロントエンド）でハンドリングする。
5. 「登録」ボタンの押下時に、新しい取引IDを生成して登録処理を実行する。結果不明の状態では処理を実行しない。
6. 「再送信」ボタンの押下時に、保持している取引IDを引き継いで登録処理を再送する。APIサーバは取引IDで重複を判定し、処理済みの場合は再処理しない。
7. 「登録状況を確認」ボタンの押下時に、参照APIで登録結果を確認する。登録済みの場合は完了画面へ遷移する。未登録の場合は取引IDを破棄し、状態を`idle`に戻して再操作を許可する。参照APIの呼び出し（`fetchUserByEmail`）は例であり、業務の参照APIに従う。
8. 状態が`unknown`の場合のみ、「再送信」ボタンと「登録状況を確認」ボタンを表示する。結果不明の状態では「登録」ボタンは非活性のままである。

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

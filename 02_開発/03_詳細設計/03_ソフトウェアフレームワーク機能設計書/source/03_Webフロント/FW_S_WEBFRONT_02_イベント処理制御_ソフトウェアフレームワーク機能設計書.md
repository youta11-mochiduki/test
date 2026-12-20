# ソフトウェアフレームワーク機能設計書（FW_S_WEBFRONT_02：イベント処理制御）

## 機能概要

### 概要

初期画面表示やクリック時等のイベントに対して、一連のクライアント処理を起動する機能を提供する。

### API一覧

イベント処理制御はReactの標準機能を使用し、独自のAPIは提供しない。利用する機能については以下を参照のこと。

- Hooks：[React公式ドキュメントのHooks](https://ja.react.dev/reference/react)

  - `useState`や`useEffect`などのHooksを使用して、コンポーネントの状態管理やライフサイクル処理を実装する。

- イベントハンドラ：[React公式ドキュメントのイベントの追加](https://ja.react.dev/learn/responding-to-events)

  - `onClick`、`onSubmit`などのイベントハンドラにより、ユーザインタラクションに応答する処理を実装する。

- `useCallback`：[React公式ドキュメントのuseCallback](https://ja.react.dev/reference/react/useCallback)

  - `memo`でメモ化した子コンポーネントへの受け渡し時は、イベントハンドラ関数をメモ化して不要な再レンダリングを防ぐ。
    - `memo`：コンポーネントをメモ化するReactのAPI。propsが変更されていない場合に、コンポーネントの再レンダリングをスキップする。[React公式ドキュメントのmemo](https://ja.react.dev/reference/react/memo)
    - メモ化：関数やコンポーネントをキャッシュして再利用し、不要な再生成・再レンダリングを防ぐこと。

- `useEffect`：[React公式ドキュメントのuseEffect](https://ja.react.dev/reference/react/useEffect)

  - コンポーネントのマウント、更新、アンマウント時に、副作用処理（API呼び出し、初期化など）を実行する。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| react | UIの構築とライフサイクル管理のためのライブラリ |

### コンポーネント構成

特になし。

### 実現方式

Reactの標準機能とTypeScriptを利用する。

関数型コンポーネントとHooksを組み合わせることで、シンプルかつ効率的なイベント処理制御を実装する。

初期表示時の処理やイベント発火時のクライアント処理は、コンポーネント内で定義したハンドラ関数により実装する。

詳細は[React公式ドキュメント](https://ja.react.dev/)を参照。

イベントハンドラはコンポーネント内で関数として定義するか、直接JSX内に記述する。ただし、`memo`でメモ化した子コンポーネントにイベントハンドラを渡す場合、または`useEffect`などHooksの依存配列にイベントハンドラを含める場合は、`useCallback`でメモ化して定義する。

詳細は[React公式ドキュメントのuseCallback](https://ja.react.dev/reference/react/useCallback)を参照。

`useEffect`を使用して、マウント時、更新時、アンマウント時の処理を制御する。

詳細は[React公式ドキュメントのuseEffect](https://ja.react.dev/reference/react/useEffect)を参照。

## 機能詳細

### API仕様

特になし。

### プロパティ／環境変数

特になし。

## 利用例

### 基本的なイベントハンドラの使用例

関数型コンポーネント内でクリックイベントを処理する基本的な例を以下に示す。

```typescript
// (1) useStateで状態管理を行うためのHooksをインポート
import { useState } from 'react';

export function UserRegistration() {
  // (2) 登録完了状態を管理するstate
  const [isRegistered, setIsRegistered] = useState(false);

  // (3) ボタンクリック時に実行するハンドラ関数
  const handleRegister = () => {
    // 登録処理をここに追加
    setIsRegistered(true);
    alert('ユーザーが登録されました');
  };

  return (
    <div>
      {/* (4) onClickイベントハンドラにハンドラ関数を指定 */}
      <button onClick={handleRegister}>登録</button>
      {isRegistered && <p>登録完了</p>}
    </div>
  );
}
```

1. `useState`をインポートして状態管理を行う。
2. `useState`フックで状態変数`isRegistered`と更新関数`setIsRegistered`を定義する。
3. ハンドラ関数`handleRegister`を定義し、ボタンクリック時に実行する処理を記載する。
4. `onClick`イベントハンドラに`handleRegister`関数を指定する。

### useCallbackを使用したメモ化の例

`memo`でメモ化した子コンポーネントにイベントハンドラを渡す際に、`useCallback`でメモ化する例を以下に示す。

```typescript
import { memo, useCallback, useState } from 'react';

// (1) memoでメモ化した子コンポーネント。propsが変わらない限り再レンダリングされない
const AddUserButton = memo(function AddUserButton({ onAdd }: { onAdd: (userName: string) => void }) {
  return <button onClick={() => onAdd('New User')}>ユーザー追加</button>;
});

export function UserList() {
  const [users, setUsers] = useState<string[]>([]);

  // (2) useCallbackでハンドラ関数をメモ化し、再レンダリング時も同じ関数を子に渡す
  const handleAddUser = useCallback((userName: string) => {
    // ユーザ追加処理
    setUsers(prevUsers => [...prevUsers, userName]);
  }, []);

  return (
    <div>
      {/* (3) メモ化したハンドラを、memoでメモ化した子コンポーネントに渡す */}
      <AddUserButton onAdd={handleAddUser} />
      <ul>
        {users.map((user) => (
          <li key={user}>{user}</li>
        ))}
      </ul>
    </div>
  );
}
```

1. `memo`で子コンポーネントをメモ化し、propsが変わらない場合は再レンダリングされないようにする。
2. `useCallback`でハンドラ関数をメモ化する。依存配列が空のため、再レンダリング時も同じ関数が返される。
3. メモ化したハンドラを子コンポーネントに渡すことで、親の再レンダリング時に子の不要な再レンダリングを防ぐ。

### useEffectを使用したライフサイクル処理の例

コンポーネントのマウント時に初期化処理を行い、アンマウント時にクリーンアップを行う例を以下に示す。

```typescript
import { useEffect, useState } from 'react';

interface User {
  id: number;
  name: string;
}

export function UserListPage() {
  const [users, setUsers] = useState<User[]>([]);
  const [loading, setLoading] = useState(true);

  // (1) マウント時の初期化処理をuseEffectで実行
  useEffect(() => {
    let ignore = false;

    // マウント時に実行する初期化処理
    const fetchUsers = async () => {
      try {
        // ユーザ一覧の取得（API呼び出し）
        const response = await fetch('/api/users');
        const data = await response.json();
        // (2) クリーンアップ済みの場合は結果を反映しない
        if (!ignore) {
          setUsers(data);
        }
      } catch (error) {
        console.error('ユーザ取得エラー:', error);
      } finally {
        if (!ignore) {
          setLoading(false);
        }
      }
    };

    fetchUsers();

    // (3) クリーンアップ関数で、以降の通信結果を無視するようにする
    return () => {
      ignore = true;
    };
  }, []); // 依存関係の配列が空なので、マウント時にのみ実行

  if (loading) {
    return <div>読み込み中...</div>;
  }

  return (
    <div>
      <h1>ユーザー一覧</h1>
      <ul>
        {users.map(user => (
          <li key={user.id}>{user.name}</li>
        ))}
      </ul>
    </div>
  );
}
```

1. `useEffect`の第1引数に副作用関数を指定し、マウント時にユーザ一覧をAPI呼び出しで取得する。
2. 通信結果を反映する前に`ignore`を確認し、クリーンアップ済みの場合は反映しない。
3. クリーンアップ関数で`ignore`を`true`にする。これで、アンマウント後や開発環境での再実行時に、古い通信結果が反映されないようにする。

### フォーム送信時のイベント処理例

フォーム送信時に検証と送信処理を行う例を以下に示す。

```typescript
import { useState } from 'react';

interface FormData {
  name: string;
  email: string;
}

export function UserForm() {
  const [formData, setFormData] = useState<FormData>({ name: '', email: '' });
  const [isSubmitting, setIsSubmitting] = useState(false);

  // (1) 入力フィールド変更時のハンドラ
  const handleInputChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    const { name, value } = e.currentTarget;
    setFormData(prev => ({
      ...prev,
      [name]: value
    }));
  };

  // (2) フォーム送信時のハンドラ
  const handleSubmit = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault(); // デフォルトのフォーム送信を防止

    // 簡易バリデーション
    if (!formData.name || !formData.email) {
      alert('すべてのフィールドを入力してください');
      return;
    }

    setIsSubmitting(true);

    try {
      // フォーム送信処理（API呼び出し）
      const response = await fetch('/api/users', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(formData)
      });

      if (response.ok) {
        alert('送信完了しました');
        setFormData({ name: '', email: '' });
      } else {
        alert('送信に失敗しました');
      }
    } catch (error) {
      console.error('送信エラー:', error);
      alert('エラーが発生しました');
    } finally {
      setIsSubmitting(false);
    }
  };

  return (
    <form onSubmit={handleSubmit}>
      {/* (3) */}
      <div>
        <label>名前</label>
        <input
          type="text"
          name="name"
          value={formData.name}
          onChange={handleInputChange}
        />
      </div>
      <div>
        <label>メール</label>
        <input
          type="email"
          name="email"
          value={formData.email}
          onChange={handleInputChange}
        />
      </div>
      {/* (4) */}
      <button type="submit" disabled={isSubmitting}>
        {isSubmitting ? '送信中...' : '送信'}
      </button>
    </form>
  );
}
```

1. `onChange`イベントハンドラでinput要素の値の変更を監視し、フォームデータを更新する。
2. `onSubmit`イベントハンドラでフォーム送信処理を実行する。`e.preventDefault()`でデフォルトのフォーム送信（ページリロード）を防止する。
3. 入力フィールドの`onChange`イベントにハンドラを指定する。
4. 送信中（`isSubmitting === true`）の間、ボタンを`disabled`にして二重送信を防止する。

### 注意事項

イベント処理を実装する際の注意事項を以下に示す。

#### 1. ハンドラには関数を渡す

イベントハンドラには関数そのものを渡す。関数の呼び出し結果を渡すと、クリック時ではなくレンダリングのたびに実行される。

避けるべき例：

```typescript
<button onClick={handleClick()}>登録</button>
```

推奨例：

```typescript
<button onClick={handleClick}>登録</button>

// 引数を渡す場合はアロー関数で包む
<button onClick={() => handleClick(id)}>登録</button>
```

詳細は[React公式ドキュメントのイベントへの応答](https://ja.react.dev/learn/responding-to-events)を参照。

#### 2. ユーザ操作を起点とする処理はイベントハンドラに記述する

ボタン押下などユーザ操作を起点とする処理は、`useEffect`ではなくイベントハンドラに記述する。`useEffect`は、コンポーネントが表示されたことを起点とする処理（初期データの取得など）に限定する。

避けるべき例：

```typescript
// stateの変化をuseEffectで検知して送信処理を起動している
useEffect(() => {
  if (submitted) {
    post(formData);
  }
}, [submitted]);
```

推奨例：

```typescript
// 送信処理はイベントハンドラ内で実行する
const handleSubmit = () => {
  post(formData);
};
```

詳細は[React公式ドキュメントの「そのエフェクトは不要かも」](https://ja.react.dev/learn/you-might-not-need-an-effect)を参照。

#### 3. useEffectで開始した処理はクリーンアップ関数で解除する

`useEffect`内で開始したタイマー、イベントリスナー、通信などは、クリーンアップ関数で解除する。なお、開発環境（StrictMode）ではエフェクトが「実行→クリーンアップ→再実行」と2回動作するため、2回実行されても問題が生じない実装とする。

避けるべき例：

```typescript
useEffect(() => {
  const id = setInterval(tick, 1000);
}, []);
```

推奨例：

```typescript
useEffect(() => {
  const id = setInterval(tick, 1000);
  // アンマウント時（および再実行前）にタイマーを解除する
  return () => clearInterval(id);
}, []);
```

詳細は[React公式ドキュメントのエフェクトを使って同期を行う](https://ja.react.dev/learn/synchronizing-with-effects)を参照。

#### 4. useCallbackは効果がある場合に限って使用する

`useCallback`によるメモ化が効果を持つのは、`memo`でメモ化した子コンポーネントに関数を渡す場合と、`useEffect`などHooksの依存配列に関数を含める場合に限られる。それ以外の場合はメモ化しても効果がないため使用しない。

避けるべき例：

```typescript
// ネイティブのbutton要素に渡すだけのため、メモ化の効果がない
const handleClick = useCallback(() => {
  setCount(c => c + 1);
}, []);

return <button onClick={handleClick}>追加</button>;
```

推奨例：

```typescript
// memoでメモ化した子コンポーネントに渡す場合に使用する
const handleClick = useCallback(() => {
  setCount(c => c + 1);
}, []);

return <MemoizedChild onClick={handleClick} />;
```

詳細は[React公式ドキュメントのuseCallback](https://ja.react.dev/reference/react/useCallback)を参照。

#### 5. 直前の値をもとにstateを更新する場合は更新関数を使用する

stateの更新は次回のレンダリングまで反映されないため、更新直後に同じハンドラ内で変数を参照しても更新前の値のままである。直前の値をもとに更新する場合は、更新関数を使用する。

避けるべき例：

```typescript
const handleClick = () => {
  // countは更新前の値のままのため、1しか増えない
  setCount(count + 1);
  setCount(count + 1);
};
```

推奨例：

```typescript
const handleClick = () => {
  // 更新関数を使用することで、直前の値をもとに更新され2増える
  setCount(c => c + 1);
  setCount(c => c + 1);
};
```

詳細は[React公式ドキュメントの「一連のstateの更新をキューに入れる」](https://ja.react.dev/learn/queueing-a-series-of-state-updates)を参照。

#### 6. イベントの伝播を考慮する

Reactでは`onScroll`を除くすべてのイベントが親要素に伝播する。親要素のハンドラを動作させたくない場合は、`e.stopPropagation()`で伝播を停止する。

避けるべき例：

```typescript
// 削除ボタンのクリックが親要素に伝播し、詳細表示も実行される
<tr onClick={openDetail}>
  <td>
    <button onClick={deleteRow}>削除</button>
  </td>
</tr>
```

推奨例：

```typescript
const handleDelete = (e: React.MouseEvent<HTMLButtonElement>) => {
  // 親要素への伝播を停止する
  e.stopPropagation();
  deleteRow();
};

<tr onClick={openDetail}>
  <td>
    <button onClick={handleDelete}>削除</button>
  </td>
</tr>
```

詳細は[React公式ドキュメントのイベントへの応答](https://ja.react.dev/learn/responding-to-events)を参照。

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

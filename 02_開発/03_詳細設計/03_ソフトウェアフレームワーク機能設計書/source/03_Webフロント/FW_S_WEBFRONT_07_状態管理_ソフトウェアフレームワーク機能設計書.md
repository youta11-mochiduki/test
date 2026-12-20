# ソフトウェアフレームワーク機能設計書（FW_S_WEBFRONT_07：状態管理）

## 機能概要

### 概要

ユーザのブラウザ上での一連の操作において画面間で引き継ぎアクセスが必要な一時保存情報を管理する機能を提供する。

### API一覧

本システムではUI状態の共有やクライアント側での一時的な状態管理が必要な場合に、Zustandを使用する。

Redux等の大規模状態管理ライブラリはボイラープレートコードが多く、ファイルサイズが大きいため、軽量なZustandを採用する。

#### Zustand選定理由

- ボイラープレートコードが最小限で、学習コストが低い
- TypeScript型推論が充実し、型安全性を確保できる
- バンドルサイズが小さい（1.2KB gzipped）で、アプリケーションサイズへの影響が最小
- React Hooksとの相性が良く、React Routerを利用したSPA構成（CSR）環境で動作確認済み

詳細は以下のドキュメントを参照のこと。

- [Zustand公式ドキュメント](https://github.com/pmndrs/zustand)

## 機能実現方式

### 利用ライブラリ

ブラウザ側の状態管理が必要な場合、以下のライブラリを使用する。

| ライブラリ名 | 説明 | 用途 |
| --- | --- | --- |
| react | UIライブラリ。状態管理ライブラリはReactコンポーネント内で動作。 | UIコンポーネント構築 |
| zustand | 軽量なReact状態管理ライブラリ。シンプルなAPI、小さいバンドルサイズ（1.2KB gzipped）。 | UI状態、フォーム状態、フィルタ条件等の一時的な状態管理 |

### コンポーネント構成

特になし。

### 実現方式

#### SPA環境での状態管理の基本方針

本システムはReact Routerを利用したSPA構成（クライアントサイドレンダリング：CSR）で実装されるため、以下の基本方針に従う。

- **ページレベルの状態**：URLに含める（クエリパラメータ、Dynamic Routes）
- **UI状態**：必要に応じてクライアント側で管理
- **認証情報**：BFF（Backend For Frontend）のセッション管理（HttpOnlyクッキー等）
- **一時的なフォーム入力**：クライアント側で管理またはURL/リクエストボディで受け渡し

#### ストア定義の分割方針

Zustandのストア定義は業務単位または機能単位で分割し、各チームが独立して開発できる構造を実現する。

#### ブラウザストレージの使用

ブラウザをリロード後も状態を保持する必要がある場合は、localStorage等のブラウザストレージを活用する。ただし、機密情報（パスワード、認証トークン等）はブラウザストレージに保存しない。

## 機能詳細

### API仕様

React、Zustandを利用して実現するため、独自のAPIを提供しない。

### プロパティ／環境変数

特になし。

## 利用例

### URLパラメータによる状態管理

SPA環境では、ページ固有の状態（フィルタ条件、ソート順等）をURLに含める方法を推奨する。

```typescript
// (1) React RouterのuseSearchParamsをインポート
import { useSearchParams } from 'react-router-dom';
import React, { useEffect, useState } from 'react';

interface User {
  id: number;
  name: string;
  status: string;
}

export function UserListPage() {
  // (2) クエリパラメータを管理
  const [searchParams, setSearchParams] = useSearchParams();
  const [users, setUsers] = useState<User[]>([]);

  const sort = searchParams.get('sort') || 'name';
  const filter = searchParams.get('filter') || '';
  const page = parseInt(searchParams.get('page') || '1', 10);

  // (3) URLパラメータが変更されるたびにクライアント側でデータを取得
  useEffect(() => {
    const fetchUsers = async () => {
      const params = new URLSearchParams({ sort, filter, page: page.toString() });
      const response = await fetch(`/api/users?${params}`);
      const data: User[] = await response.json();
      setUsers(data);
    };
    fetchUsers();
  }, [sort, filter, page]);

  return (
    <div>
      <h1>ユーザー一覧</h1>
      {/* (4) URLパラメータを更新するリンクを提供 */}
      <div className="mb-4 flex gap-4">
        <button
          onClick={() => setSearchParams({ sort: 'name', filter, page: '1' })}
          className={sort === 'name' ? 'font-bold' : ''}
        >
          名前でソート
        </button>
        <button
          onClick={() => setSearchParams({ sort: 'date', filter, page: '1' })}
          className={sort === 'date' ? 'font-bold' : ''}
        >
          日付でソート
        </button>
      </div>
      {/* (5) ユーザー一覧を表示 */}
      <ul>
        {users.map((user) => (
          <li key={user.id}>{user.name} ({user.status})</li>
        ))}
      </ul>
    </div>
  );
}
```

1. React Routerの`useSearchParams`をインポートし、クエリパラメータを管理する。
2. `useSearchParams()`でクエリパラメータと更新関数を取得する。
3. URLパラメータが変更されるたびに`useEffect`でAPIを呼び出し、クライアント側でデータを取得する。
4. ボタンクリックで`setSearchParams`を呼び出し、URLパラメータを更新する。
5. 取得したユーザー一覧を画面に表示する。

### Zustandを使用したクライアント側の状態管理

UI状態やフォーム入力等の一時的な状態が必要な場合、Zustandを使用する。

```typescript
// lib/stores/uiStore.ts
import { create } from 'zustand';

interface UIState {
  // (1) 状態定義
  sidebarOpen: boolean;
  theme: 'light' | 'dark';
  
  // (2) アクション定義
  toggleSidebar: () => void;
  setTheme: (theme: 'light' | 'dark') => void;
  reset: () => void;
}

// (3) createで状態オブジェクトとアクションを持つストアを作成
export const useUIStore = create<UIState>((set) => ({
  // 初期状態
  sidebarOpen: true,
  theme: 'light',

  // アクション
  toggleSidebar: () => set((state) => ({ sidebarOpen: !state.sidebarOpen })),
  setTheme: (theme) => set({ theme }),
  reset: () => set({ sidebarOpen: true, theme: 'light' }),
}));
```

1. ストアで管理する状態を定義する。
2. 状態を変更するアクション（関数）を定義する。
3. createで状態オブジェクトとアクションを持つストアを作成する。

### クライアント側でのZustandストアの使用

```typescript
// (1) Client Componentとして実行（useStoreはクライアント側でのみ使用可能）
'use client';

import { useUIStore } from '@/lib/stores/uiStore';

export function Layout({ children }: { children: React.ReactNode }) {
  // (2) セレクタを分離してメモ化（レンダリング最適化：不要な再レンダリングを削減）
  const sidebarOpen = useUIStore((state) => state.sidebarOpen);
  const theme = useUIStore((state) => state.theme);
  const toggleSidebar = useUIStore((state) => state.toggleSidebar);

  return (
    <div className={theme}>
      {/* (3) 状態の更新はアクション呼び出しで実行 */}
      <button onClick={toggleSidebar}>
        {sidebarOpen ? 'サイドバー閉じる' : 'サイドバー開く'}
      </button>

      {/* (4) ストアの状態に基づいて条件付きレンダリング */}
      {sidebarOpen && (
        <aside className="w-64 bg-gray-100 p-4">
          {/* サイドバーコンテンツ */}
        </aside>
      )}

      <main>{children}</main>
    </div>
  );
}
```

1. `'use client'`ディレクティブを指定してClient Componentとする。
2. セレクタを個別に分離してメモ化（`theme` 変更時に不要な `sidebarOpen` ロジックの再実行を削減）。
3. 状態の更新はアクションの呼び出しで実行する。
4. ストアの状態に基づいて条件付きレンダリングを行う。

### フォーム状態の管理

複数ステップのフォームや、複雑なフォーム入力が必要な場合、Zustandでフォーム状態を管理する。

```typescript
// lib/stores/formStore.ts
import { create } from 'zustand';

interface FormState {
  // (1) フォームの各入力フィールドと検証エラーを状態で管理
  userId: string;
  userName: string;
  email: string;
  errors: Record<string, string>;

  // (2) 各フィールドの更新と検証エラー設定、フォームリセットをアクション定義
  setUserId: (value: string) => void;
  setUserName: (value: string) => void;
  setEmail: (value: string) => void;
  setError: (field: string, error: string) => void;
  clearErrors: () => void;
  resetForm: () => void;
}

export const useFormStore = create<FormState>((set) => ({
  userId: '',
  userName: '',
  email: '',
  errors: {},

  setUserId: (value) => set({ userId: value, errors: {} }),
  setUserName: (value) => set({ userName: value, errors: {} }),
  setEmail: (value) => set({ email: value, errors: {} }),
  setError: (field, error) =>
    set((state) => ({
      errors: { ...state.errors, [field]: error },
    })),
  clearErrors: () => set({ errors: {} }),
  resetForm: () => set({
    userId: '',
    userName: '',
    email: '',
    errors: {},
  }),
}));
```

1. フォームの各入力フィールドと検証エラーを状態で管理する。
2. 各フィールドの更新と検証エラーの設定、フォームのリセットをアクションで定義する。

### フォーム状態の使用例

```typescript
'use client';

import { useFormStore } from '@/lib/stores/formStore';

export function UserRegistrationForm() {
  const {
    userId,
    userName,
    email,
    errors,
    setUserId,
    setUserName,
    setEmail,
    setError,
    resetForm,
  } = useFormStore();

  // (1) フォーム送信時に検証とAPI呼び出しを実行
  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();

    // (2) 各フィールドのバリデーションエラーを設定
    let hasError = false;
    if (!userId) {
      setError('userId', 'ユーザーIDは必須です');
      hasError = true;
    }
    if (!userName) {
      setError('userName', 'ユーザー名は必須です');
      hasError = true;
    }
    if (!email) {
      setError('email', 'メールアドレスは必須です');
      hasError = true;
    }

    if (hasError) return;

    try {
      // (3) 登録処理をAPI経由で実行
      const response = await fetch('/api/users', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ userId, userName, email }),
      });

      if (response.ok) {
        alert('ユーザーが登録されました');
        resetForm();
      } else {
        setError('submit', '登録に失敗しました');
      }
    } catch (error) {
      setError('submit', 'エラーが発生しました');
    }
  };

  return (
    <form onSubmit={handleSubmit} className="max-w-md mx-auto p-4">
      {/* (4) ユーザーID入力フィールド */}
      <div className="mb-4">
        <label htmlFor="userId" className="block text-sm font-semibold">
          ユーザーID
        </label>
        <input
          id="userId"
          type="text"
          value={userId}
          onChange={(e) => setUserId(e.target.value)}
          className="w-full border rounded p-2"
        />
        {errors.userId && (
          <span className="text-red-500 text-sm">{errors.userId}</span>
        )}
      </div>

      {/* (5) ユーザー名入力フィールド */}
      <div className="mb-4">
        <label htmlFor="userName" className="block text-sm font-semibold">
          ユーザー名
        </label>
        <input
          id="userName"
          type="text"
          value={userName}
          onChange={(e) => setUserName(e.target.value)}
          className="w-full border rounded p-2"
        />
        {errors.userName && (
          <span className="text-red-500 text-sm">{errors.userName}</span>
        )}
      </div>

      {/* (6) メールアドレス入力フィールド */}
      <div className="mb-6">
        <label htmlFor="email" className="block text-sm font-semibold">
          メールアドレス
        </label>
        <input
          id="email"
          type="email"
          value={email}
          onChange={(e) => setEmail(e.target.value)}
          className="w-full border rounded p-2"
        />
        {errors.email && (
          <span className="text-red-500 text-sm">{errors.email}</span>
        )}
      </div>

      {/* (7) 送信ボタン */}
      <button
        type="submit"
        className="w-full bg-blue-500 text-white font-semibold py-2 rounded hover:bg-blue-600"
      >
        登録
      </button>

      {errors.submit && (
        <div className="mt-4 p-3 bg-red-100 text-red-700 rounded">
          {errors.submit}
        </div>
      )}
    </form>
  );
}
```

1. フォーム送信時に検証とAPI呼び出しを行う。
2. 各フィールドのバリデーションエラーを設定する。
3. 登録処理をAPI経由で実行する。
4-6. 各入力フィールドでストアの状態を参照し、onChangeでアクションを呼び出す。
7. エラーメッセージが存在する場合は表示する。

### localStorage との連携

ブラウザをリロード後も状態を保持する必要がある場合、Zustandのpersistミドルウェアを使用する。

```typescript
// lib/stores/persistedStore.ts
import { create } from 'zustand';
import { persist } from 'zustand/middleware';

interface PersistedState {
  userPreferences: {
    theme: 'light' | 'dark';
    language: 'ja' | 'en';
  };
  setTheme: (theme: 'light' | 'dark') => void;
  setLanguage: (language: 'ja' | 'en') => void;
}

// (1) persistミドルウェアでストアをラップしてlocalStorageに永続化
export const usePersistedStore = create<PersistedState>()(
  persist(
    (set) => ({
      userPreferences: {
        theme: 'light',
        language: 'ja',
      },
      setTheme: (theme) =>
        set((state) => ({
          userPreferences: { ...state.userPreferences, theme },
        })),
      setLanguage: (language) =>
        set((state) => ({
          userPreferences: { ...state.userPreferences, language },
        })),
    }),
    {
      // (2) localStorageに保存する際のキー名を指定
      // localStorageのキー名
      name: 'user-preferences', 
      // (3) 機密情報は保存しない
      // パスワードやトークンは含めない
    }
  )
);
```

1. persistミドルウェアでストアをラップする。
2. localStorageに保存する際のキー名を指定する。
3. ユーザーの設定等、非機密情報のみを保存する。

### 注意事項：機密情報の管理

**重要**：ブラウザストレージ（localStorage、sessionStorage）のデータは開発者ツールから閲覧・改ざん可能なため、以下の情報は保存しない。

- ログイン認証情報（アクセストークン、リフレッシュトークン）
- パスワード
- ユーザーの権限情報（直接保存の場合）
- API キーやシークレット

これらの情報はHTTP-Onlyなサーバーサイドセッション（Cookie）で管理する。

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

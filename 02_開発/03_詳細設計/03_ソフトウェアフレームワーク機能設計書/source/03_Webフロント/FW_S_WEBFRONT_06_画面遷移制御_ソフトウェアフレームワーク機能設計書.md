# ソフトウェアフレームワーク機能設計書（FW_S_WEBFRONT_06：画面遷移制御）

## 機能概要

### 概要

指定されたURLのパスに対応する画面を表示する機能を提供する。

画面間のキー情報の受け渡し、共通レイアウトと個別の画面レイアウトを分離して個別の画面レイアウト部分だけを遷移させるといった機能を提供する。

### API一覧

React Routerの標準機能を利用して実現するため、独自のAPIを提供しない。画面遷移の制御をReact Routerに統一することで、シンプルなコード構成と一貫性のあるルーティング管理を実現する。

React Routerの詳細は[React Router公式ドキュメント](https://reactrouter.com/)を参照。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| react-router-dom | URLのパスと画面コンポーネントを対応付けるルーティングライブラリ。Link、NavLink、useNavigate、useParams、useSearchParams、Outlet等の機能を提供。 |
| react | UIライブラリ。コンポーネント構築とライフサイクル管理のために使用。 |

### コンポーネント構成

特になし。

### 実現方式

本機能では、React Routerを利用して、URLのパスと画面コンポーネントの対応をルートとして定義する。

クライアントサイドレンダリング（Client-Side Rendering）によるSPA（Single Page Application）構成とし、URLの変更に応じてクライアント側でコンポーネントを切り替えることで画面遷移を実現する。

ルート定義では、画面パスごとにコンポーネントを指定し、URLパラメータ（Dynamic Routes）またはクエリパラメータによる画面間のキー情報の受け渡しに対応する。

共通レイアウト部分（ヘッダーやフッター等）と個別の画面レイアウトはネストしたルート構成で分離し、Outletを利用して共通レイアウト内の個別画面を切り替える。

画面間のキー情報の受け渡しは、URLパラメータ（`:id`等）またはクエリパラメータ（`?sort=name&filter=active`等）を使用する。

複数チーム、複数人での並行開発を容易にするため、業務単位または機能単位でルート定義を分割し、各チームが独立して開発できる構造を実現する。

画面遷移は、`Link`コンポーネントによる静的な遷移（ナビゲーションメニュー、リンク等）または、`useNavigate`フックによるプログラミング遷移（ボタン押下、フォーム送信後の遷移等）の2つの方法を使い分ける。

## 機能詳細

### API仕様

特になし。

### プロパティ／環境変数

特になし。

## 利用例

### ルート定義とコンポーネントマッピング

React Routerを使用したルート定義の例を以下に示す。

```typescript
// (1) React Routerのルートコンポーネント等をインポート
import { BrowserRouter, Routes, Route, Outlet } from 'react-router-dom';
import React from 'react';

// (2) 各画面コンポーネントをインポート
import Layout from '@/components/layout/Layout';
import UserListPage from '@/pages/users/UserListPage';
import UserDetailPage from '@/pages/users/UserDetailPage';
import DashboardPage from '@/pages/dashboard/DashboardPage';
import NotFoundPage from '@/pages/not-found/NotFoundPage';

// (3) ルート定義：パスと画面コンポーネントを対応付け
export default function App() {
  return (
    <BrowserRouter>
      <Routes>
        {/* (4) 共通レイアウトを持つパス定義（Outletで個別画面を表示） */}
        <Route element={<Layout />}>
          <Route path="/" element={<DashboardPage />} />
          <Route path="/users" element={<UserListPage />} />
          
          {/* (5) URLパラメータで動的パス対応（:idはパラメータプレースホルダ） */}
          <Route path="/users/:id" element={<UserDetailPage />} />
          
          {/* (6) Not Foundページ（定義されないパスを処理） */}
          <Route path="*" element={<NotFoundPage />} />
        </Route>
      </Routes>
    </BrowserRouter>
  );
}
```

1. React RouterのBrowserRouter、Routes、Route、Outletをインポートする。
2. 各画面コンポーネントをインポートする。
3. BrowserRouterでアプリケーション全体をラップし、ルーティング機能を有効化する。
4. 共通レイアウト（Layout）を親ルートとし、その子ルート内で個別画面を定義する。Outletは共通レイアウト内で個別画面のコンテンツが表示される場所を指定する。
5. Dynamic Routes（`:id`）を使用して、同じパターンのパスに対応する複数の画面を処理する。
6. `*`パスで定義されないURLにマッチさせ、Not Foundページを表示する。

### 共通レイアウトコンポーネント

共通レイアウトコンポーネントの実装例を以下に示す。

```typescript
// (1) React Routerおよび必要なライブラリをインポート
import { Outlet } from 'react-router-dom';
import React from 'react';

export function Layout() {
  return (
    <div className="flex flex-col min-h-screen">
      {/* (2) ヘッダー部分（すべてのページに表示） */}
      <header className="bg-blue-600 text-white p-4 shadow">
        <h1 className="text-2xl font-bold">アプリケーション</h1>
      </header>

      <div className="flex flex-1">
        {/* (3) サイドバー部分（すべてのページに表示） */}
        <aside className="w-64 bg-gray-100 p-4 border-r">
          <nav>
            <ul className="space-y-2">
              <li><a href="/" className="text-blue-600 hover:underline">ダッシュボード</a></li>
              <li><a href="/users" className="text-blue-600 hover:underline">ユーザー一覧</a></li>
            </ul>
          </nav>
        </aside>

        {/* (4) メインコンテンツエリア（ルートごとに異なるコンポーネントを表示） */}
        <main className="flex-1 p-6">
          <Outlet />
        </main>
      </div>

      {/* (5) フッター部分（すべてのページに表示） */}
      <footer className="bg-gray-800 text-white p-4 text-center">
        <p>&copy; 2025 アプリケーション. All rights reserved.</p>
      </footer>
    </div>
  );
}
```

1. OutletをReact Routerからインポートする。
2. ヘッダーはすべてのページで共通に表示される。
3. サイドバーはすべてのページで共通に表示される。
4. Outletプレースホルダーで、ルート定義に基づいて個別のページコンポーネントが表示される。
5. フッターはすべてのページで共通に表示される。

### 静的ナビゲーション（Linkコンポーネント）

Linkコンポーネントを使用した静的なナビゲーションの例を以下に示す。

```typescript
// (1) React RouterのLinkコンポーネントとNavLinkをインポート
import { Link, NavLink } from 'react-router-dom';
import React from 'react';

export function Navigation() {
  return (
    <nav className="flex gap-4 p-4 bg-white border-b">
      {/* (2) 通常のLinkコンポーネント（シンプルなリンク） */}
      <Link to="/" className="text-blue-600 hover:underline">
        ホーム
      </Link>

      {/* (3) NavLinkコンポーネント（アクティブ状態を自動判定） */}
      <NavLink
        to="/users"
        className={({ isActive }) =>
          isActive
            ? 'text-blue-600 font-bold border-b-2 border-blue-600'
            : 'text-blue-600 hover:underline'
        }
      >
        ユーザー一覧
      </NavLink>

      {/* (4) クエリパラメータ付きリンク */}
      <Link
        to="/users?sort=name&filter=active"
        className="text-blue-600 hover:underline"
      >
        アクティブユーザー
      </Link>

      {/* (5) 動的パスパラメータ付きリンク */}
      <Link to={`/users/${123}`} className="text-blue-600 hover:underline">
        ユーザー詳細
      </Link>
    </nav>
  );
}
```

1. LinkとNavLinkをReact Routerからインポートする。
2. Linkコンポーネントを使用して画面遷移を定義する。`to`属性でリンク先を指定する。
3. NavLinkコンポーネントは、現在のURLがリンク先と一致した場合、アクティブ状態を自動的に適用する。
4. クエリパラメータを含むリンクの例。クエリデリミタ（`?`）以降にパラメータを記載。
5. 動的パスパラメータを含むリンクの例。テンプレートリテラルで値を埋め込む。

### プログラミングによるナビゲーション（useNavigate）

useNavigateフックを使用したプログラミング遷移の例を以下に示す。

```typescript
// (1) React RouterのuseNavigateをインポート
import { useNavigate } from 'react-router-dom';
import React, { useState } from 'react';

interface FormData {
  name: string;
  email: string;
}

export function UserRegistrationForm() {
  const navigate = useNavigate(); // (2) useNavigateフックで遷移関数を取得
  const [formData, setFormData] = useState<FormData>({ name: '', email: '' });
  const [isSubmitting, setIsSubmitting] = useState(false);

  // (3) フォーム送信時の処理
  const handleSubmit = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    setIsSubmitting(true);

    try {
      // (4) API呼び出し（ユーザー登録）
      const response = await fetch('/api/users', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(formData),
      });

      if (response.ok) {
        const result = await response.json();
        alert('ユーザーが登録されました');
        
        // (5) ユーザー一覧ページへ遷移
        navigate('/users');
      } else {
        alert('登録に失敗しました');
      }
    } catch (error) {
      console.error('登録エラー:', error);
      alert('エラーが発生しました');
    } finally {
      setIsSubmitting(false);
    }
  };

  return (
    <form onSubmit={handleSubmit} className="max-w-md mx-auto p-4">
      <div className="mb-4">
        <label htmlFor="name" className="block text-sm font-medium">
          ユーザー名
        </label>
        <input
          id="name"
          type="text"
          value={formData.name}
          onChange={(e) => setFormData(prev => ({ ...prev, name: e.target.value }))}
          className="w-full px-3 py-2 border rounded"
        />
      </div>

      <div className="mb-6">
        <label htmlFor="email" className="block text-sm font-medium">
          メールアドレス
        </label>
        <input
          id="email"
          type="email"
          value={formData.email}
          onChange={(e) => setFormData(prev => ({ ...prev, email: e.target.value }))}
          className="w-full px-3 py-2 border rounded"
        />
      </div>

      <button
        type="submit"
        disabled={isSubmitting}
        className="w-full px-4 py-2 rounded bg-blue-500 text-white disabled:opacity-50"
      >
        {isSubmitting ? '処理中...' : '登録'}
      </button>
    </form>
  );
}
```

1. useNavigateをReact Routerからインポートする。
2. useNavigateフックを呼び出し、画面遷移用の関数を取得する。
3. フォーム送信時の処理を定義する。
4. API呼び出しで登録処理を実行する。
5. 登録成功時にユーザー一覧ページへ遷移する。navigate('新しいパス')で画面遷移を実行。

### URLパラメータの取得（useParams）

URLパラメータを取得して使用する例を以下に示す。

```typescript
// (1) React RouterのuseParamsをインポート
import { useParams } from 'react-router-dom';
import React, { useEffect, useState } from 'react';

interface User {
  id: number;
  name: string;
  email: string;
}

export function UserDetailPage() {
  const { id } = useParams<{ id: string }>(); // (2) URLパラメータからidを取得
  const [user, setUser] = useState<User | null>(null);
  const [loading, setLoading] = useState(true);

  // (3) コンポーネントマウント時にユーザー情報を取得
  useEffect(() => {
    const fetchUser = async () => {
      try {
        // (4) URLパラメータのidを使用してAPI呼び出し
        const response = await fetch(`/api/users/${id}`);
        const data: User = await response.json();
        setUser(data);
      } catch (error) {
        console.error('ユーザー取得エラー:', error);
      } finally {
        setLoading(false);
      }
    };

    fetchUser();
  }, [id]); // (5) idが変更されるたびに再度ユーザー情報を取得

  if (loading) {
    return <div>読み込み中...</div>;
  }

  if (!user) {
    return <div>ユーザーが見つかりません</div>;
  }

  return (
    <div className="max-w-2xl mx-auto p-4">
      <h1 className="text-2xl font-bold mb-6">{user.name}</h1>
      <div className="space-y-2">
        <p>
          <strong>ID:</strong> {user.id}
        </p>
        <p>
          <strong>メール:</strong> {user.email}
        </p>
      </div>
    </div>
  );
}
```

1. useParamsをReact Routerからインポートする。
2. useParamsフックを使用してURLパラメータを取得する。ルート定義で`:id`として定義したパラメータをここで取得。
3. useEffectを使用してコンポーネントマウント時の初期化処理を定義。
4. URLパラメータのidを使用してAPI呼び出しを行う。
5. 依存配列に[id]を指定し、URLパラメータが変更されるたびに処理を再実行。

### クエリパラメータの取得と使用（useSearchParams）

クエリパラメータを取得して使用する例を以下に示す。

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
  const [searchParams, setSearchParams] = useSearchParams(); // (2) クエリパラメータ管理
  const [users, setUsers] = useState<User[]>([]);
  const [loading, setLoading] = useState(true);

  const sort = searchParams.get('sort') || 'name'; // (3) sortパラメータを取得
  const filter = searchParams.get('filter') || ''; // (4) filterパラメータを取得
  const page = parseInt(searchParams.get('page') || '1', 10); // (5) pageパラメータを取得

  // (6) クエリパラメータが変更されるたびにユーザー一覧を取得
  useEffect(() => {
    const fetchUsers = async () => {
      try {
        const params = new URLSearchParams({
          sort,
          filter,
          page: page.toString(),
        });
        const response = await fetch(`/api/users?${params}`);
        const data: User[] = await response.json();
        setUsers(data);
      } catch (error) {
        console.error('ユーザー取得エラー:', error);
      } finally {
        setLoading(false);
      }
    };

    fetchUsers();
  }, [sort, filter, page]); // (7) パラメータ変更時に再実行

  // (8) ソート条件を更新（setSearchParamsはオブジェクトまたはURLSearchParamsを受け入れる）
  const handleSortChange = (newSort: string) => {
    setSearchParams({ sort: newSort, filter, page: '1' }); // ページをリセット
  };

  // (9) フィルタ条件を更新（setSearchParamsはオブジェクトまたはURLSearchParamsを受け入れる）
  const handleFilterChange = (newFilter: string) => {
    setSearchParams({ sort, filter: newFilter, page: '1' }); // ページをリセット
  };

  if (loading) {
    return <div>読み込み中...</div>;
  }

  return (
    <div className="max-w-6xl mx-auto p-4">
      <h1 className="text-2xl font-bold mb-6">ユーザー一覧</h1>

      {/* (10) ソート・フィルタ操作 */}
      <div className="mb-4 flex gap-4">
        <button
          onClick={() => handleSortChange('name')}
          className={sort === 'name' ? 'font-bold' : ''}
        >
          名前でソート
        </button>
        <button
          onClick={() => handleSortChange('date')}
          className={sort === 'date' ? 'font-bold' : ''}
        >
          日付でソート
        </button>

        <select onChange={(e) => handleFilterChange(e.target.value)} value={filter}>
          <option value="">全て</option>
          <option value="active">アクティブ</option>
          <option value="inactive">非アクティブ</option>
        </select>
      </div>

      {/* (11) ユーザー一覧表示 */}
      <table className="w-full border-collapse border">
        <thead>
          <tr className="bg-gray-100">
            <th className="border p-2">ID</th>
            <th className="border p-2">名前</th>
            <th className="border p-2">ステータス</th>
          </tr>
        </thead>
        <tbody>
          {users.map((user) => (
            <tr key={user.id}>
              <td className="border p-2">{user.id}</td>
              <td className="border p-2">{user.name}</td>
              <td className="border p-2">{user.status}</td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
```

1. useSearchParamsをReact Routerからインポートする。
2. useSearchParamsフックを使用してクエリパラメータを管理する。
3. sortパラメータを取得する。デフォルト値は'name'。
4. filterパラメータを取得する。
5. pageパラメータを取得して数値に変換。
6. クエリパラメータが変更されるたびにAPI呼び出しを実行。
7. 依存配列に[sort, filter, page]を指定。
8. ソート条件を変更する関数。setSearchParamsでURLパラメータを更新。
9. フィルタ条件を変更する関数。
10. ボタンクリックでソート・フィルタ条件を更新。
11. 取得したユーザー一覧を表示。

### 後戻りボタンの実装

back()メソッドを使用して前のページに戻る例を以下に示す。

```typescript
// (1) React RouterのuseNavigateをインポート
import { useNavigate } from 'react-router-dom';
import React from 'react';

export function DetailPage() {
  const navigate = useNavigate();

  // (2) 前のページへ戻る関数
  const handleGoBack = () => {
    navigate(-1); // (3) 履歴内で1つ前のページへ戻る
  };

  return (
    <div className="max-w-2xl mx-auto p-4">
      <button
        onClick={handleGoBack}
        className="px-4 py-2 rounded bg-gray-500 text-white hover:bg-gray-600"
      >
        戻る
      </button>

      <h1 className="text-2xl font-bold mt-4">詳細ページ</h1>
      <p>コンテンツをここに表示します。</p>
    </div>
  );
}
```

1. useNavigateをReact Routerからインポートする。
2. 戻るボタンのクリック時に実行する関数を定義。
3. navigate(-1)で履歴内で1つ前のページへ戻る。navigate(-2)なら2つ前へ戻る。

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

# ソフトウェアフレームワーク機能設計書（FW_S_WEBFRONT_01：ページ生成）

## 機能概要

### 概要

UI規約に基づき統制された画面レイアウトやCSSのデザインを実装支援する機能を提供する。

### API一覧

HTMLのレンダリングは、Reactの標準機能を利用し、独自のAPIを提供しない。

ReactのJSX構文および、条件付きレンダリング、リストレンダリング等のレンダリング機能については、以下を参照のこと。

- [React公式ドキュメントのJSX](https://ja.react.dev/learn/writing-markup-with-jsx)

- [React公式ドキュメントの条件付きレンダリング](https://ja.react.dev/learn/conditional-rendering)

- [React公式ドキュメントのリストのレンダリング](https://ja.react.dev/learn/rendering-lists)

CSSのスタイル定義については、Tailwind CSSを使用するため、独自のAPIを提供しない。

Tailwind CSSについては、[Tailwind CSSの公式ドキュメント](https://tailwindcss.com/docs/installation)を参照のこと。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| react | UIの構築とライフサイクル管理のためのライブラリ。 |
| tailwindcss | Webページのデザインを支援するCSSフレームワーク。 |
| tailwindcss/forms | \<input\>などのフォーム要素のデフォルトのスタイルを定義するtailwindcssの公式プラグイン。 |
| tailwindcss/plugin | Tailwind CSSの機能を拡張する独自のプラグインを作成するためのモジュール。 |
| digital-go-jp/tailwind-theme-plugin | デジタル庁が提供している、[デジタル庁のデザインシステム](https://design.digital.go.jp/)をベースとしたtailwindcssのプラグイン。※プロジェクトのデザインに関する方針に応じて、利用有無を判断する。 |

### コンポーネント構成

特になし。

### 実現方式

#### HTMLのレンダリングについて

HTMLのレンダリングについては、Reactの関数型コンポーネントおよびJSX構文を利用する。

詳細は以下を参照。

- [React公式ドキュメントのJSX](https://ja.react.dev/learn/writing-markup-with-jsx)

- [React公式ドキュメントのコンポーネント](https://ja.react.dev/learn/your-first-component)

#### 条件付きレンダリング

条件付きレンダリングについては、JavaScriptの条件演算子（? :）や短絡評価（&&）を利用して表示/非表示を切り替えることができる。

Reactの場合、条件分岐は常にDOMツリーから要素を削除する挙動に相当する。条件によって表示/非表示を切り替える場合は、以下のパターンを使い分ける。

- 条件が変化しない場合：条件演算子を利用
- 頻繁に切り替える場合（パフォーマンス最適化が必要な場合）：CSSのdisplayプロパティやclassNameの切り替えを利用

具体的には以下のようなケースでCSSクラスの切り替えを利用する。

- アコーディオンUI（開閉切り替え）

- タブ切り替え

- モーダルやドロップダウンの表示切替

- ツールチップなどの軽量UI

詳細は[React公式ドキュメントの条件付きレンダリング](https://ja.react.dev/learn/conditional-rendering)を参照。

#### Tailwind CSS

CSSによるスタイルは、Tailwind CSSを使用して実現する。

Tailwind CSSにより提供されたユーティリティクラス（特定のスタイリングのための小さなクラス）を使用してスタイリングを行う。

ユーティリティクラスを利用するメリットとしては、以下がある。

- 事前定義されたクラスを利用するため開発速度が向上する。

- 一般的に煩雑になりがちなCSSクラス名の命名を行う必要がない。

- HTMLファイルとCSSファイルを行き来して作業する必要がない。

- Reactなどのフレームワークによりコンポーネント化するためクラス名による冗長な抽象化を回避できる。

[補足]<br>
Tailwind CSSには「ユーティリティファースト」というコンセプトがあり、最初からCSSクラスとして抽象化した設計とするのではなく、まずはユーティリティクラスを利用して作り、必要に応じてReactのコンポーネント化により、煩雑な設計を回避することができる。

## 機能詳細

### API仕様

Reactについては、以下を参照のこと。

- [React公式ドキュメントのJSX](https://ja.react.dev/learn/writing-markup-with-jsx)

- [React公式ドキュメントの条件付きレンダリング](https://ja.react.dev/learn/conditional-rendering)

- [React公式ドキュメントのリストのレンダリング](https://ja.react.dev/learn/rendering-lists)

Tailwind CSSについては、[Tailwind CSSの公式ドキュメント](https://tailwindcss.com/docs/installation)を参照のこと。

### プロパティ／環境変数

特になし。

## 利用例

### 条件付きレンダリング（条件演算子）の利用例

JavaScriptの条件演算子を使用して、エラー状態の表示/非表示を制御する例を以下に示す。

```typescript
// (1) useStateで状態管理用のHooksをインポート
import { useState } from 'react';

export function UserInput() {
  const [inputValue, setInputValue] = useState('');
  const [isError, setIsError] = useState(false);
  const [errorMessage, setErrorMessage] = useState('');

  // (2) 入力値の検証関数
  const validateInput = () => {
    if (inputValue === '') {
      setIsError(true);
      setErrorMessage('入力エラーです');
    } else {
      setIsError(false);
    }
  };

  return (
    <div>
      <input
        value={inputValue}
        onChange={(e) => setInputValue(e.target.value)}
        onBlur={validateInput}
        placeholder="入力してください"
      />
      {/* (3) 短絡評価でエラーメッセージを条件付き表示 */}
      {isError && (
        <div className="text-red-500 text-sm mt-2">
          <span>{errorMessage}</span>
        </div>
      )}
    </div>
  );
}
```

1. useStateで入力値、エラー状態、エラーメッセージを管理する。
2. 入力値が空の場合にエラー状態を設定する検証関数を定義する。
3. 短絡評価（&&）を使用してisErrorがtrueの場合のみエラーメッセージを表示する。

### CSSクラスの切り替えによる表示/非表示制御の利用例

タブ切り替えなど、頻繁に表示/非表示が切り替わる場合、CSSクラスを切り替える例を以下に示す。

```typescript
import { useState } from 'react';

export function TabContainer() {
  const [activeTab, setActiveTab] = useState('tab1');

  return (
    <div>
      <div className="flex border-b">
        {/* (1) タブボタンのクリック時にactiveTabを更新 */}
        <button
          onClick={() => setActiveTab('tab1')}
          className={`px-4 py-2 ${activeTab === 'tab1' ? 'border-b-2 border-blue-500' : ''}`}
        >
          Tab 1
        </button>
        <button
          onClick={() => setActiveTab('tab2')}
          className={`px-4 py-2 ${activeTab === 'tab2' ? 'border-b-2 border-blue-500' : ''}`}
        >
          Tab 2
        </button>
        <button
          onClick={() => setActiveTab('tab3')}
          className={`px-4 py-2 ${activeTab === 'tab3' ? 'border-b-2 border-blue-500' : ''}`}
        >
          Tab 3
        </button>
      </div>

      <div>
        {/* (2) Tailwind CSSのhiddenクラスで非アクティブなタブコンテンツを非表示 */}
        <div className={`${activeTab === 'tab1' ? '' : 'hidden'}`}>
          Tab 1 Content
        </div>
        <div className={`${activeTab === 'tab2' ? '' : 'hidden'}`}>
          Tab 2 Content
        </div>
        <div className={`${activeTab === 'tab3' ? '' : 'hidden'}`}>
          Tab 3 Content
        </div>
      </div>
    </div>
  );
}
```

1. setActiveTabでactiveTabを更新し、ボタンのactiveTab値に応じてスタイルを切り替える。
2. Tailwind CSSのhiddenクラスを使用して、非アクティブなタブのコンテンツを非表示にする。

### リストレンダリング（map関数）の利用例

map関数を使用してリストを動的にレンダリングする例を以下に示す。

```typescript
import { useState } from 'react';

interface User {
  id: number;
  name: string;
  email: string;
}

export function UserList() {
  // (1) useStateでユーザーデータの配列を定義
  const [users] = useState<User[]>([
    { id: 1, name: '山田 太郎', email: 'taro.yamada@example.com' },
    { id: 2, name: '鈴木 次郎', email: 'jiro.suzuki@example.com' },
    { id: 3, name: '佐藤 花子', email: 'hanako.sato@example.com' }
  ]);

  return (
    <div>
      <h1 className="text-2xl font-bold mb-4">ユーザーリスト</h1>
      {/* (2) tableタグとtbodyタグでテーブル構造を定義 */}
      <table className="w-full border-collapse border border-gray-300">
        <tbody>
          {/* (3) map関数でusers配列をループし、各要素をtableのtrとして出力 */}
          {users.map((user) => (
            <tr key={user.id}>
              <td className="border border-gray-300 p-2">{user.id}</td>
              <td className="border border-gray-300 p-2">{user.name}</td>
              <td className="border border-gray-300 p-2">{user.email}</td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
```

1. useStateでユーザーデータの配列を定義する。
2. tableタグとtbodyタグでテーブル構造を定義する。
3. map関数でusers配列をループ処理し、各要素を\<tr\>要素として出力する。key属性にuser.idを指定することで、各要素を一意に識別し、効率的なDOM更新と状態管理を実現する。key属性は可能な限り指定することを推奨する。

### Tailwind CSSの利用例

Tailwind CSSのユーティリティクラスを使用してログイン画面を実装する例を以下に示す。

```typescript
import { useState } from 'react';

export function LoginForm() {
  const [userId, setUserId] = useState('');
  const [password, setPassword] = useState('');

  const handleSubmit = (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    // ログイン処理
    console.log('Login:', { userId, password });
  };

  return (
    // (1) 全体レイアウト（flex、中央揃え、背景色）
    <div className="flex min-h-screen items-center justify-center bg-gray-100">
      <div className="bg-white p-8 shadow-lg rounded-lg w-96">
        {/* (2) 見出しの書式設定（フォントサイズ、太さ、中央揃え、マージン） */}
        <h1 className="text-2xl font-bold text-center mb-4">予約・請求システム</h1>
        <h2 className="text-xl font-semibold text-center mb-6">ログイン</h2>

        <form className="mt-4" onSubmit={handleSubmit}>
          <div className="mb-4">
            <label htmlFor="userId" className="block text-sm font-semibold mb-2">
              ユーザーID
            </label>
            {/* (3) 入力フィールドのレイアウト（幅、パディング、ボーダー、フォーカス時のリング） */}
            <input
              id="userId"
              value={userId}
              onChange={(e) => setUserId(e.target.value)}
              type="text"
              className="w-full p-2 border rounded focus:ring focus:ring-blue-300 focus:outline-none"
              required
            />
          </div>

          <div className="mb-6">
            <label htmlFor="password" className="block text-sm font-semibold mb-2">
              パスワード
            </label>
            {/* (3) パスワード入力フィールド */}
            <input
              id="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              type="password"
              className="w-full p-2 border rounded focus:ring focus:ring-blue-300 focus:outline-none"
              required
            />
          </div>

          <button
            type="submit"
            className="w-full bg-blue-500 text-white font-semibold py-2 rounded hover:bg-blue-600"
          >
            ログイン
          </button>
        </form>
      </div>
    </div>
  );
}
```

1. 全体のレイアウトとして以下のTailwind CSSユーティリティクラスを指定している。

   - flex：フレックスボックスレイアウトを使用
   - min-h-screen：最小高さを画面全体に設定
   - items-center：垂直方向に中央揃え
   - justify-center：水平方向に中央揃え
   - bg-gray-100：背景色を薄いグレーに設定

2. 見出しの書式設定として以下のクラスを指定している。

   - text-2xl, text-xl：文字サイズを設定（2xlは1.5rem、xlは1.25rem）
   - font-bold, font-semibold：フォントの太さを設定（boldは700、semiboldは600）
   - text-center：テキストを中央揃え
   - mb-4, mb-2, mb-6：下部マージンを設定

3. 入力フィールドのレイアウトはtailwindcss/formsプラグインによりデフォルトのスタイルが提供される。加えて以下のクラスを指定している。

   - w-full：幅を100%に設定
   - p-2：パディングを設定（上下左右すべてに0.5remのパディング）
   - border：ボーダーを適用
   - rounded：角を丸くする
   - focus:ring, focus:ring-blue-300：フォーカス時のリングを設定

なお、以下のようなクラスは、デジタル庁Tailwind CSSプラグイン（digital-go-jp/tailwind-theme-plugin）によって拡張された設定を使用している。

- **色（colors）**
  text-blue-600、text-blue-500、bg-gray-100、bg-white などのクラスは、プラグインで定義されたカラーパレット（tokens.Color）を使用している。
  例：text-blue-600 は tokens.Color.Primitive.Blue\[600\].\$value に対応している。

- **フォントサイズ（fontSize）**
  text-lg、text-2xl、text-xl などのクラスは、プラグインで拡張されたフォントサイズ設定を使用している。
  例：text-lg は tokens.FontSize\[18\].\$value に対応している。

- **フォントウェイト（fontWeight）**
  font-bold クラスは、プラグインで設定されたフォントウェイト（tokens.FontWeight）を使用している。
  例：font-bold は tokens.FontWeight\[700\].\$value に対応している。

## その他

### システム基盤とのインタフェース

特になし。

### 利用するDBテーブル

特になし。

# ソフトウェアフレームワーク機能設計書（FW_S_WEBFRONT_03：モーダルダイアログ制御）

## 機能概要

### 概要

確認メッセージや完了メッセージ等、指定した業務側のダイアログのコンポーネントを表示し、（はい/いいえ/キャンセルなど）ユーザの操作結果をもとに、後続のイベント処理実装を支援する機能を提供する。

### API一覧

Radix Primitivesのダイアログコンポーネント機能を使用して実現可能なため、独自のAPIを提供しない。

利用する機能については以下を参照。

- Radix Primitives Dialog：[Dialog公式ガイド](https://www.radix-ui.com/docs/primitives/components/dialog)

- React Hooks（useState）：[React公式ドキュメント](https://ja.react.dev/reference/react/useState)

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| @radix-ui/react-dialog | UIコンポーネントの外観を管理せずに、機能性だけを提供するライブラリ。Dialog・Select・Popover等に利用。 |
| react | UIの構築とライフサイクル管理のためのライブラリ。 |

### コンポーネント構成

特になし。

### 実現方式

Radix PrimitivesのDialogコンポーネントは、以下のような特徴がある。

- UIの外観を管理せずに機能のみを提供する。そのため、アプリケーション側で自由にスタイリング（Tailwind CSS）が可能である。

- キーボード操作やスクリーンリーダー、オーバーレイなどのアクセシビリティ機能を内包しており、ライブラリの使用のみで実現可能である。

はい／いいえ／キャンセルなどのユーザの操作に応じて、後続のイベント処理を実行する。後続のイベント処理の実行として、同期の場合は直接処理を呼び出し、非同期の場合はPromiseやasync/awaitを使って非同期の処理を実行する。

## 機能詳細

### API仕様

特になし。

### プロパティ／環境変数

特になし。

## 利用例

### モーダルコンポーネントの実装例

Radix Primitivesを使用してモーダルを実装した例を示す。

モーダルコンポーネントは、汎用的なモーダルダイアログの枠組みを実装し、親コンポーネント側でコンテンツをカスタマイズして利用できるようにするとよい。

実装例では、以下を考慮している。

| 対象 | 考慮内容 |
| --- | --- |
| オーバーレイ | ダイアログ表示時に、元の画面を半透明にする。|
| モーダルコンテナ | ダイアログ表示時に、元の画面を半透明にする。 |
| モーダル表示位置 | 画面中央に表示する。 |
| コンテンツ領域のカスタマイズ | ボタン等を想定し、親コンポーネント側で任意に定義できるようにする。 |


```typescript
// (1) Radix UIのDialogコンポーネントと関連モジュールをインポート
import * as Dialog from '@radix-ui/react-dialog';
import React, { ReactNode } from 'react';

interface ModalProps {
  isOpen: boolean;
  title: string;
  description: string;
  children: ReactNode;
  onClose: () => void;
  closeOnClickOrEsc?: boolean;
}

// (2) ModalComponentのPropsを定義
export function ModalComponent({
  isOpen,
  title,
  description,
  children,
  onClose,
  closeOnClickOrEsc = true
}: ModalProps) {
  // (3) クローズ処理（条件付き）
  const handleClose = () => {
    if (closeOnClickOrEsc) {
      onClose();
    }
  };

  return (
    // (4) Dialog.Rootでモーダルの制御を管理
    <Dialog.Root open={isOpen} onOpenChange={handleClose}>
      <Dialog.Portal>
        {/* (5) オーバーレイ（背景を半透明にする） */}
        <Dialog.Overlay className="fixed inset-0 bg-gray-500 bg-opacity-75 z-40" />

        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 overflow-y-auto">
          {/* (6) Dialog.Contentでコンテンツエリアを定義 */}
          <Dialog.Content className="w-full max-w-md rounded bg-white p-6 shadow-lg">
            <div>
              <Dialog.Title className="text-lg font-medium">
                {/* (7) タイトルと説明文を表示 */}
                {title}
              </Dialog.Title>

              <p className="mt-4 text-gray-500">
                {/* (7) 説明文 */}
                {description}
              </p>

              {/* (8) 子要素（ボタン等）をレンダリング */}
              <div className="mt-6">
                {children}
              </div>
            </div>
            <Dialog.Close asChild>
              <button
                aria-label="Close"
                className="absolute right-4 top-4 text-gray-400 hover:text-gray-600"
              >
                ×
              </button>
            </Dialog.Close>
          </Dialog.Content>
        </div>
      </Dialog.Portal>
    </Dialog.Root>
  );
}
```

1. Radix UIのDialogコンポーネントと関連コンポーネントをimportする。
2. ModalComponentプロップスのインタフェースを定義する。isOpenで表示/非表示を制御し、onCloseでクローズ時の処理を指定する。
3. closeOnClickOrEscがtrueの場合、オーバーレイをクリックしたりESCキーを押した時にモーダルを閉じる。
4. Dialog.Rootコンポーネントで、open属性にisOpenをバインドし、onOpenChangeでクローズイベントを設定する。
5. Dialog.Overlayでオーバーレイ要素として、背景を半透明にする。
6. Dialog.ContentでモーダルのコンテンツエリアをTailwind CSSでスタイリングする。
7. Dialog.Title及び説明文のp要素でタイトルと説明文を表示する。
8. childrenでボタン等、任意のコンテンツを表示できるようにする。

### モーダルコンポーネントを使用する親コンポーネントの実装例

親コンポーネントとして、入力フォームにユーザID、パスワードを入力し、登録ボタンを押下した際に、登録するかの確認用のモーダルが表示される例を示す。

親コンポーネントはモーダルの設定内容を以下とする。

- ダイアログに表示する、タイトルとメッセージを表示

- ESCキーの入力、背景クリック時のモーダルの開閉

  - ダイアログを閉じる

- モーダルダイアログのコンテンツ

  - 「登録」ボタン、「キャンセル」ボタンを追加

```typescript
// (1) 必要なコンポーネント、Hooksをインポート
import { useState } from 'react';
import { ModalComponent } from '@/components/dialog/ModalComponent';

interface FormData {
  userid: string;
  password: string;
}

interface FormErrors {
  userid?: string;
  password?: string;
}

export function UserRegistrationForm() {
  // (2) フォームデータ、エラー、モーダル表示状態、送信状態をmanage
  const [formData, setFormData] = useState<FormData>({ userid: '', password: '' });
  const [errors, setErrors] = useState<FormErrors>({});
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [isSubmitting, setIsSubmitting] = useState(false);

  // (3) フォーム入力値の検証
  const validateForm = (): boolean => {
    const newErrors: FormErrors = {};
    if (!formData.userid) {
      newErrors.userid = 'ユーザーIDは必須です';
    }
    if (!formData.password) {
      newErrors.password = 'パスワードは必須です';
    }
    setErrors(newErrors);
    return Object.keys(newErrors).length === 0;
  };

  // (4) 入力フィールド変更時の処理
  const handleInputChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    const { name, value } = e.currentTarget;
    setFormData(prev => ({
      ...prev,
      [name]: value
    }));
    // 入力時にエラーをクリア
    if (errors[name as keyof FormErrors]) {
      setErrors(prev => ({
        ...prev,
        [name]: undefined
      }));
    }
  };

  // (5) フォーム送信時の処理
  const handleSubmit = (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    
    if (validateForm()) {
      setIsModalOpen(true); // (6) バリデーション成功時にモーダル表示
    }
  };

  // (7) モーダルの登録ボタン押下時の処理
  const handleConfirmClick = async () => {
    setIsModalOpen(false);
    setIsSubmitting(true);

    try {
      // 登録処理（API呼び出し）
      await api.register({ userid: formData.userid, password: formData.password });
      
      // 登録成功後の処理
      alert('ユーザーが登録されました');
      setFormData({ userid: '', password: '' });
    } catch (error) {
      console.error('登録エラー:', error);
      alert('登録に失敗しました');
    } finally {
      setIsSubmitting(false);
    }
  };

  // (8) モーダルのキャンセルボタン押下時の処理
  const handleCancelClick = () => {
    setIsModalOpen(false);
  };

  return (
    <div className="max-w-md mx-auto p-4">
      <form onSubmit={handleSubmit}>
        {/* (9) ユーザIDとパスワードの入力フィールド */}
        <div className="mb-4">
          <label htmlFor="userid" className="block text-sm font-medium">
            ユーザーID:
          </label>
          <input
            type="text"
            id="userid"
            name="userid"
            value={formData.userid}
            onChange={handleInputChange}
            className="w-full px-3 py-2 border rounded"
          />
          {errors.userid && (
            <span className="text-red-500 text-sm">{errors.userid}</span>
          )}
        </div>

        <div className="mb-6">
          <label htmlFor="password" className="block text-sm font-medium">
            パスワード:
          </label>
          <input
            type="password"
            id="password"
            name="password"
            value={formData.password}
            onChange={handleInputChange}
            className="w-full px-3 py-2 border rounded"
          />
          {errors.password && (
            <span className="text-red-500 text-sm">{errors.password}</span>
          )}
        </div>

        <button
          type="submit"
          disabled={isSubmitting}
          className="w-full px-4 py-2 rounded bg-blue-500 text-white disabled:opacity-50"
        >
          {isSubmitting ? '処理中...' : '登録'}
        </button>
      </form>

      {/* (10) ModalComponentでモーダルダイアログを定義（送信中は背景クリックで閉じない） */}
      <ModalComponent
        isOpen={isModalOpen}
        title="登録内容の確認"
        description="登録しますか？"
        onClose={handleCancelClick}
        closeOnClickOrEsc={!isSubmitting}
      >
        <div className="flex gap-3 justify-end">
          {/* (11) 登録ボタン */}
          <button
            onClick={handleConfirmClick}
            className="px-4 py-2 rounded bg-blue-500 text-white hover:bg-blue-600"
            disabled={isSubmitting}
          >
            登録
          </button>
          {/* (12) キャンセルボタン */}
          <button
            onClick={handleCancelClick}
            className="px-4 py-2 rounded bg-gray-200 text-black hover:bg-gray-300"
            disabled={isSubmitting}
          >
            キャンセル
          </button>
        </div>
      </ModalComponent>
    </div>
  );
}
```

1. 必要なコンポーネント、Hooksをimportする。
2. useStateで、フォームデータ、エラー、モーダル表示状態、送信状態を管理する。
3. フォーム入力値を検証する関数。エラーがある場合、errorsステートに格納する。
4. input要素の入力値の変更をハンドルする。入力時にエラーをクリアする。
5. フォーム送信時の処理。validateFormで検証を行い、成功時にmodalを表示する。
6. バリデーション成功時にisModalOpenをtrueにしてモーダルを表示する。
7. モーダルの登録ボタンクリック時の処理。非同期でAPI呼び出しを行い、成功後にフォームをリセットする。
8. モーダルのキャンセルボタンクリック時の処理。isModalOpenをfalseにしてモーダルを閉じる。
9. ユーザIDとパスワードの入力フィールド。エラーメッセージがあれば表示する。
10. ModalComponentに、isOpen、title、description、onClose、closeOnClickOrEscプロップスを設定し、モーダルの動作を定義する。
11. 登録ボタン。handleConfirmClickをonClickハンドラに指定する。
12. キャンセルボタン。handleCancelClickをonClickハンドラに指定し、モーダルを閉じる。

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

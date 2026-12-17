# ソフトウェアフレームワーク機能設計書（FW_S_CLIENT_10：ロギング(クライアント)）

## 機能概要

### 概要

開発中のデバッグを目的として、ブラウザの開発者ツールのコンソールにクライアント処理のログを出力する機能を提供する。本番環境向けの出力切り替え設定を可能とする。

### API一覧

TypeScriptの組み込み関数であるconsoleを使用する。詳細は<https://developer.mozilla.org/ja/docs/Web/API/console>を参照。

## 機能実現方式

### 利用ライブラリ

| ライブラリ名 | 説明 |
| --- | --- |
| console | TypeScriptの組み込み関数 |
| vite-plugin-remove-consoleプラグイン | 本番環境向けに、全てのconsoleを削除するviteプラグイン |

### コンポーネント構成

なし。

### 実現方式

ロギングAPIは、TypeScript標準の機能であるconsole（console.info、console. warn、console.error）を利用し実現する。

また、本システムのクライアントAPは、ビルドツールとしてViteを用いたプロジェクト構成するため、vite-plugin-remove-consoleプラグインを利用し、開発時のみログ出力し本番環境では不要なログ出力しないように切り替可能にする制御を、Viteのビルド設定（vite.config.ts）で実現する。なお、本プラグインでは外部パッケージ内のconsoleメソッドは削除できないので注意すること。

## 機能詳細

### API仕様

<https://developer.mozilla.org/ja/docs/Web/API/console>を参照のこと。

### プロパティ／環境変数

本機能で使用する環境変数については環境変数定義ファイル（.env.\[環境名\]）に設定する。

| 変数名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| REMOVE_CONSOLE | \- | true | false | コンソールメソッドをビルド時に削除するかどうかを制御する環境変数。 |

### Viteのビルド設定

デバッグログの環境による出力制御を実現するため、業務APのプロジェクトにあるViteの設定ファイル（vite.config.ts）に、以下の設定をしておく必要がある。

vite.config.tsの設定については、[Viteのドキュメント](https://ja.vite.dev/config/shared-options.html)を参照のこと

具体的には、vite-plugin-remove-consoleプラグインをインポートしremoveConsole()関数を利用できるよう設定する。設定方法の詳細は、[vite-plugin-revemovoe-consoleプラグインの公式サイト](https://github.com/xiaoxian521/vite-plugin-remove-console)を参照のこと。

なお、引数にincludeを渡すことで、削除の必要があるコンソールの種類を指定することができる。includes が渡されない場合はconsole.logのみデフォルトで削除される。

defineConfig関数内の[plugins設定](https://ja.vite.dev/config/shared-options.html#plugins)に、[loadEnvヘルパー](https://ja.vite.dev/config/#%E7%92%B0%E5%A2%83%E5%A4%89%E6%95%B0%E3%82%92%E8%A8%AD%E5%AE%9A%E3%81%AB%E4%BD%BF%E7%94%A8%E3%81%99%E3%82%8B)を用いてた環境変数定義ファイル（.env.\[環境名\]）から取得した「REMOVE_CONSOLE」の値がtrueの場合、consoleのメソッドの削除を実行する仕組みとしておく。

これにより、リリース先の環境に応じたモードを指定してビルド（vite build –mode \[環境名\]）すること、開発時のビルド資材では、Webブラウザの開発者ツールにログ出力されるが、本番環境等のリリース向けのビルド資材ではログ出力されないように切り替えることができる。

import { defineConfig, loadEnv } from 'vite'  // loadEnvをインポート

import removeConsole from 'vite-plugin-remove-console'  // consoleメソッドを削除するプラグインをインポート

export default defineConfig(({ mode }) =\> {  // modeを使用するため、関数形式に変更

    const env = loadEnv(mode, process.cwd())  // 環境変数定義ファイルを取得

    return {

　　　　// ommited

        plugins: \[

            ・・・,

            env. REMOVE_CONSOLE === 'true' // consoleメソッド削除の制御フラグ判定

                ? \[removeConsole({ includes: \['log', 'info', 'warn', 'error', 'debug'\] })\]

                : \[\]

        \],

    }

})

Viteの設定ファイル

## 利用例

開発者ツールのコンソールでは、各consoleメソッドの出力が色や記号で区別され、サイドバーでメソッド別の表示をフィルタリングが確認できる。そのため、ログの内容に応じて適切なメソッドを使い分けることで、デバッグ作業を効率化できる。

\<script setup lang="ts"\>

  // infoログを出力

  console.info('infoログ')

  // warnログを出力

  console.warn('warnログ')

  // errorログを出力

  console.error('errorログ')

\</script\>

## その他

### システム基盤とのインターフェース

なし。

### 利用するDBテーブル

なし。

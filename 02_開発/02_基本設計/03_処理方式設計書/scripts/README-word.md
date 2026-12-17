# 処理方式設計書

## 概要

処理方式設計書を複数の Markdown で管理し、1つの統合ドキュメントへ出力します。

## 入力と出力

- 入力フォルダ: [source/処理方式設計書](../source/処理方式設計書/)
- Word出力: `03_処理方式設計書` 直下
- ビルド中間物（統合Markdown）の出力フォルダ: `_build/`
- Mermaidの出力フォルダ: `_build/images/`（`.mmd` と `.png`）

主な出力ファイル:

- [`_build/architectture-design-doc.md`](../_build/architectture-design-doc.md)
- `処理方式設計書.docx`

`_build/` は再生成できる中間物の置き場です。統合Markdownは直接編集せず、入力のMarkdownを編集してください。Azure DevOpsでプレビューできるように、統合Markdownと `_build/images/` 配下のMermaidの `.png`・`.mmd` はセットでGit管理します。統合Markdownから直接参照するのはPNGです。`.mmd` は対応する図のソースとして残します。Puppeteerの設定はOSの一時フォルダーに作成し、変換終了時に削除します。

Wordを更新せずに統合MarkdownとMermaidの生成物だけを更新する場合は、`.\scripts\build.ps1 -NoWord -NoMermaid` を実行します。ここで `-NoMermaid` がスキップするのはDraw.io出力処理のみで、統合MarkdownのMermaid図はPNGに変換されます。

Word出力では、統合Markdownには含めない表紙、改版履歴、目次を前付けとして自動挿入します。表紙と改版履歴の内容は [document-metadata.json](../source/処理方式設計書/document-metadata.json) で変更できます。表紙・改版履歴・目次にはページ番号を表示せず、本文（「1. 共通」）からページ番号を1で開始します。

表紙の初期値は次のとおりです。

- 調達件名: けんぽアプリバージョン１のアプリケーション開発及び基盤構築並びに保守業務一式
- ドキュメント名: 処理方式設計書
- 版: 1.0版
- 日付: 令和8年10月31日
- 組織名: 全国健康保険協会

統合Markdownでは、sourceのフォルダ名・ファイル名の連番を引き継ぎ、見出しに章節項番号を自動付与します（例: `1.1`、`1.1.1`、`4.10`）。ファイル名・フォルダ名は `_` 区切り、生成Markdownの章・節・項は `.` 区切りとし、連番は2桁以上の任意の桁数に対応します。

図表名を明示する場合は、入力Markdownで対象の直前に `figure` または `table` コメントを書きます。`figure` コメントのない画像は代替テキストを使い、Mermaidのシーケンス図は直前の見出し名（章節項番号なし）に「のシーケンス図」を付けます。`table` コメントのない本文の表には、直前の見出し名（章節項番号なし）を使います。図（画像とMermaid）と本文の表は別々に、章ごとの出現順で1から採番します（例: `図6_1`、`表6_1`）。改版履歴は採番しません。

````markdown
<!-- figure: システム概要 -->
```mermaid
...
```

<!-- table: 用語・略語 -->
| 用語 | 定義 |
|---|---|
````

基本的な記載は各章のMarkdownで行います。UML・シーケンス図などはMermaidブロックで記述し、ビルド時にPNG画像へ変換します。アーキテクチャ図などはdraw.ioで作成したPNG画像をMarkdownへ埋め込みます。

Wordでは図名を図の下、表名を表の上に中央揃えで配置し、図表とキャプションが別ページにならないようにします。図キャプションの後には空行を1行入れ、図表とキャプションの間には入れません。1ページに収まらない表は複数ページに続きます。表頭は水色で上下中央揃え、データは上揃え、セル内の文字は左揃えです。ページ途中の節・項見出しの前には空行を1行入れますが、ページ先頭や見出しが連続する箇所には入れません。見出しと本文の間にも空行は入れません。改版履歴の見出しは中央揃えとし、表との間に空行を入れません。
左端の表頭が `No` の本文表は、Word出力時にその列を10 mmに固定します。複数列の場合は表全体の幅を保ち、残りの列にはMarkdownの区切り行のハイフンで指定した比率に沿って幅を配分します。説明などの長文列にハイフンを多めにすると、折り返しを減らせます。

表紙の版数・更改日付は游明朝とし、それ以外の表紙要素は従来のWordテーマのフォント設定を使います。表紙以外の見出し・本文・表・改版履歴・目次は、日本語・英数字ともに游明朝です。図に埋め込まれた文字のフォントは元画像に依存します。改版履歴の表頭は上下中央揃えとし、セル内の段落前後に余白を付けません。

図の前と表キャプションの前には空行を1行入れます。ただし、Word出力時のページ先頭ではこの空行を省きます。章節のMarkdownファイルへの相対リンク（例: `../4_付帯処理方式/4_6_認証・認可.md#46-認証認可`）は、Word出力時に該当見出しのブックマークへのリンクに変換します。対象見出しを解決できない場合はビルドを中断します。

## フォルダ構成

```text
03_処理方式設計書/
├── 処理方式設計書.docx
├── 別紙_ソフトウェアフレームワーク機能一覧.xlsx
├── source/
│   ├── 別紙_ソフトウェアフレームワーク機能一覧/
│   └── 処理方式設計書/
│       ├── document-metadata.json
│       ├── 1_共通/ ～ 7_共通制御方式/
│       └── images/drawio/
├── scripts/
│   ├── build-document.ps1
│   ├── build.ps1
│   ├── convert-mermaid.ps1
│   ├── merge-markdown.ps1
│   ├── generate-word.ps1
│   ├── generate-diagrams.ps1
│   ├── setup-dependencies.ps1
│   └── utils.ps1
└── _build/
    ├── architectture-design-doc.md
    └── images/
```

## ビルド手順

### クイックスタート

`03_処理方式設計書` から実行します。

```powershell
.\scripts\build.ps1
```

### 前提条件

依存関係をまとめて導入する場合は、PowerShellで次を実行します。wingetを優先し、利用できない場合はChocolateyを使用します。

```powershell
.\scripts\setup-dependencies.ps1
```

1. Windows PowerShell 5.1 以上

```powershell
$PSVersionTable.PSVersion
```

2. Pandoc（Word生成に必須）

```powershell
choco install pandoc
# または https://github.com/jgm/pandoc/releases から手動インストール
```

確認:

```powershell
pandoc --version
```

3. Node.js/npm と Mermaid CLI（Mermaid図の変換に必須）

Mermaid図は各Markdownファイルへ直接埋め込みます。ビルド時にはMermaid CLI（`mmdc`）で一時PNGへ変換し、その画像をWordへ埋め込みます。変換にはChromeまたはEdgeも必要です。

```powershell
npm install -g @mermaid-js/mermaid-cli
```

4. ChromeまたはEdge（Mermaid CLIの画像変換に必須）
5. Microsoft Word（Word生成に必須）

Word生成後の目次更新、ページ番号更新、OpenXML整形にWordのCOM機能を使用します。Microsoft Word本体はセットアップスクリプトでは導入しません。

Draw.ioで作成した図は `source/処理方式設計書/images/drawio/` にPNG形式で保存します。

### ビルドコマンド

フルビルド:

```powershell
.\scripts\build.ps1
```

図と表のキャプションは、ソースMarkdownでは番号を省略して記述できます。ビルド時にソースファイルの並び順で文書全体の通し番号を付与します。

```markdown
<!-- figure: オンラインAPI処理方式 -->
```

```markdown
<!-- table: 処理方式一覧 -->
```

既存の番号付き記述も利用できますが、ビルド時に番号は振り直されます。

Draw.io図の処理をスキップ:

```powershell
.\scripts\build.ps1 -NoMermaid
```

`_build/` の統合MarkdownとMermaid生成物を掃除してから実行:

```powershell
.\scripts\build.ps1 -Clean
```

### 個別実行

Markdown 統合:

```powershell
.\scripts\merge-markdown.ps1 `
  -SourceDir '.\source\処理方式設計書' `
  -OutputPath .\_build\architectture-design-doc.md
```

図生成:

```powershell
.\scripts\generate-diagrams.ps1 `
  -DiagramDir '.\source\処理方式設計書\images' `
  -Type drawio `
  -Format png
```

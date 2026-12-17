# Excel生成スクリプトの互換入口・補助ツール

一覧系のExcel設計書の生成処理は、[`..\build-document.ps1`](../build-document.ps1)に集約しています。共通の表紙・改版履歴テンプレートと各文書のテンプレートを組み合わせ、Markdownと`document-metadata.json`からExcelファイルを生成します。

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\scripts\build-document.ps1" -DocumentName "業務一覧"
```

文書名を省略すると、一覧系の生成対象のうち、設定・テンプレート・入力が揃っている文書をすべて生成します。既存の出力を更新する場合は`-Force`を指定します。専用スクリプトの対象文書と実行方法は[scripts/README.md](../README.md)を参照してください。

## 旧コマンドとの互換性

旧コマンドの`md2xlsx.ps1`と`convert-md2xlsx.ps1`は、現在は`build-document.ps1`へ処理を転送する互換入口です。`-Target`は文書名の指定、`-OverWrite`は`-Force`と同じ意味です。旧形式の`-FileName`、`-SourceRoot`、`-OutputRoot`はサポートしていません。

`md2xlsx\template`に残っている旧形式のブックはアーカイブであり、現在の生成処理では使用しません。現行テンプレートは`scripts\templates`で管理します。

## Excel調査・調整ツール

- `inspect-body.ps1`、`inspect-hist.ps1`：指定したExcelファイルの本文・改版履歴シートを調査します。
- `resize-body-table.ps1`：指定したExcelファイルの本文表の列幅・結合幅を調整します。

これらは生成処理ではありません。実行対象のファイルは`-Path`で明示してください。過去のテンプレート作成スクリプトは廃止しました。

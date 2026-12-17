# 03_ソフトウェアフレームワーク機能設計書

ソフトウェアフレームワーク機能設計書の成果物と、別プロジェクトの参照資料、およびその変換ツールを格納するフォルダー。

## ディレクトリ構造

```text
03_ソフトウェアフレームワーク機能設計書/
├── README.md                                本ファイル
├── 01_バックエンド（Go）/                   MS-Office形式の成果物格納先（未着手: .gitkeep のみ）
├── 02_バックエンド（Java）/                 MS-Office形式の成果物格納先（未着手: .gitkeep のみ）
├── 03_Webフロント/                          MS-Office形式の成果物格納先（未着手: .gitkeep のみ）
├── 04_モバイル/                             MS-Office形式の成果物格納先（未着手: .gitkeep のみ）
└── source/
    ├── 01_バックエンド（Go）/               MD形式成果物の格納先（未着手: .gitkeep のみ）
    ├── 02_バックエンド（Java）/             MD形式成果物の格納先（未着手: .gitkeep のみ）
    ├── 03_Webフロント/                      MD形式成果物の格納先（未着手: .gitkeep のみ）
    ├── 04_モバイル/                         MD形式成果物の格納先（未着手: .gitkeep のみ）
    └── reference/                           別プロジェクトの参照資料と変換ツール（成果物ではない）
        ├── go_adoc/                         変換元: Go 版の設計書（AsciiDoc, 28 件）
        │   └── images/                      adoc から参照する画像（.png, .drawio）
        ├── java-docx/                       変換元: Java / Web フロント版の設計書（Word, 59 件）と SWFW_メッセージ設計書.xlsx
        ├── _generated/                      変換結果（Markdown）
        │   ├── go_md/                       go_adoc の変換結果（28 件）
        │   │   └── images/                  画像（フラット配置）
        │   └── java_md/                     java-docx の変換結果（59 件: FW_J_ 47 件 / FW_S_ 12 件）
        │       └── images/<機能ID>/         docx から抽出した画像
        ├── _template/
        │   └── ソフトウェアフレームワーク機能設計書_機能ID_機能名.md    新規作成時の雛形
        └── _scripts/
            ├── adoc2md/                     AsciiDoc → Markdown 変換（adoc2md.ps1 / adoc2md.lua / README.md）
            ├── docx2md/                     Word → Markdown 変換（docx2md.ps1 / README.md）
            └── skills/
                └── doc-image-to-mermaid/    画像を Mermaid 図へ変換するスキル（SKILL.md）
```

## 変換ツール

`source/reference` をカレントディレクトリにして、引数なしで実行できる（要 Pandoc、Windows PowerShell 5.1）。

```powershell
# AsciiDoc → Markdown（go_adoc → _generated\go_md）
powershell -NoProfile -File .\_scripts\adoc2md\adoc2md.ps1 [-Force]

# Word → Markdown（java-docx → _generated\java_md）
powershell -NoProfile -File .\_scripts\docx2md\docx2md.ps1 [-Force]
```

- 変換元より出力 `.md` が新しい場合はスキップする。再変換は `-Force` を指定する。
- `-Force` の再実行では、`_generated` 配下への手修正（Mermaid 図の追加、コードブロックの手修正など）が上書きされる。必要なら事前に退避する。
- 詳細は各 README を参照する。
  - [adoc2md/README.md](source/reference/_scripts/adoc2md/README.md)（`java_md` テンプレートとの章立ての差異の調査結果を含む）
  - [docx2md/README.md](source/reference/_scripts/docx2md/README.md)

## 画像の Mermaid 化

画像のみの図には、Mermaid 図を併記する。手順は
[doc-image-to-mermaid/SKILL.md](source/reference/_scripts/skills/doc-image-to-mermaid/SKILL.md)
に従う（チャットで `/doc-image-to-mermaid` を実行する）。


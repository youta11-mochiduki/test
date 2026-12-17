# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_22：Excelユーティリティ）

## 機能概要

### 概要

Excelファイルの読み込み、および出力を行うユーティリティを提供する。

### API一覧

実現にはApacheが提供するオープンソースライブラリであるApache POIを使用する。Apache POIの機能を直接利用する方針のため、独自のAPI提供は行わない。

詳細は、[Apache POIの公式ドキュメント](https://poi.apache.org/components/spreadsheet/quick-guide.html)を参照すること。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

Apache POIは、Javaアプリケーション上でMicrosoft Officeのファイル（Excel、Word、PowerPointなど）を操作するためのオープンソースライブラリである。Apache POIを使用することで、Excelファイル（xlsx、xlsファイル）の操作をJavaアプリケーション上で行うことができる。

| ライブラリ名 | 説明 |
| --- | --- |
| org.apache.poi:poi | Javaアプリケーション上でMicrosoft Officeのファイル（Excel、Word、PowerPointなど）を操作するためのライブラリ。 |
| org.apache.poi:poi-ooxml | Javaアプリケーション上でOffice Open XMLのファイル（Excel、Word、PowerPointなど）を操作するためのライブラリ。 |

### コンポーネント構成

なし

### 実現方式

なし

## 機能詳細

### API仕様

Apache POIのAPI仕様に準ずる。

### プロパティ／環境変数

なし

### Apache POI利用上の注意事項

- Excelには、シートの保護、マクロ、グラフ、数式などの特殊な機能がある。これらの機能に対してApache POIではサポートできないものもある。

- xlsxファイルを扱う際のクラスとしてXSSFがあるが、メモリ消費が大きくなりやすい。そのため、サイズが大きなファイル（数十万行以上）を処理する場合は、SXSSF（StreamingXML Spreadsheet Format）を使ってストリームで処理すること。SXSSFは部分的にデータを処理するためメモリ消費を抑えられるが、ファイル書き込み時のパフォーマンスには注意すること。

## 利用例

### pom.xmlの設定

業務APにて利用が必要なライブラリの記載例を以下に記載する。

\<dependencies\>

\<dependency\>

\<groupId\>org.apache.poi\</groupId\>

\<artifactId\>poi\</artifactId\>

\</dependency\>

\<dependency\>

\<groupId\>org.apache.poi\</groupId\>

\<artifactId\>poi-ooxml\</artifactId\>

\</dependency\>

\</dependencies\>

### ブックの読み込み

import org.apache.poi.ss.usermodel.Workbook;

import org.apache.poi.ss.usermodel.WorkbookFactory;

import org.apache.poi.xssf.usermodel.XSSFWorkbook;

// omitted

public class Sample {

// ブックの読込を行う

// filePathはパス + ファイル名を指定

public Workbook loadWorkbook (String filePath) throws IOException {

Workbook workbook = null;

try (InputStream inputStream = Files.newInputStream(Paths.get(filePath))) {

workbook = WorkbookFactory.create(inputStream);

}

return workbook;

}

// セルの値(文字列)を取得する

public String getCellValueString(Workbook wb, int sheet, int row, int column) {

// getStringCellValue部分は、取得したいセルの型に応じて変更する

return wb.getSheetAt(sheet).getRow(row).getCell(column).getStringCellValue();

}

}

※Excelファイルでは、セルに対してさまざまなデータ型（文字列、数値、日付など）が使用されるため、セルの型を確認してから、適切なメソッドで値を取得すること。

### ブックの作成

#### 新規ブックを作成

import org.apache.poi.ss.usermodel.Workbook;

import org.apache.poi.ss.usermodel.WorkbookFactory;

import org.apache.poi.xssf.usermodel.XSSFWorkbook;

// omitted

public class Sample {

// filePathはパス + ファイル名を指定

public Workbook createNewWorkbook (String filePath) throws IOException {

Workbook workbook = new XSSFWorkbook(); // Excelワークブックオブジェクトを生成

try (OutputStream outputStream = Files.newOutputStream(Paths.get(filePath))) {

workbook.write(outputStream); // Excelをファイルシステムに書き込み

}

return workbook;

}

}

#### テンプレートをベースにして作成

import org.apache.poi.ss.usermodel.Workbook;

import org.apache.poi.ss.usermodel.WorkbookFactory;

import org.apache.poi.xssf.usermodel.XSSFWorkbook;

// omitted

public class Sample {

// templatePathとnewPathはパス + ファイル名を指定

public Workbook copyWorkbook (String templatePath, String newPath) throws IOException {

Workbook workbook = null;

try (

InputStream inputStream = Files.newInputStream(Paths.get(templatePath));

OutputStream outputStream = Files.newOutputStream(Paths.get(newPath))

) {

workbook = WorkbookFactory.create(inputStream); // テンプレートを元にWorkbookを作成

workbook.write(outputStream); // 新たなExcelファイルを作成

}

return workbook;

}

}

## その他

### システム基盤とのインタフェース

なし

### 利用するDBテーブル

なし

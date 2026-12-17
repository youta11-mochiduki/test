# ソフトウェアフレームワーク機能設計書（FW_J_ONLINE_03：ファイルダウンロード）

## 機能概要

### 概要

本機能では、ファイルダウンロードのHTTPリクエストを受信した際に返却するレスポンスの仕様（Content-TypeやContent-Disposition等）をシステム内で統一するための、レスポンス作成用のユーティリティ機能を提供する。

本機能では、Excel・PDF・CSV・その他ZIPファイル等のダウンロードに対応したレスポンス作成機能を提供する。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| レスポンス作成(PDF)（InputStream用） | <br>ResponseUtil.createPdfResponse(String fileName, InputStream inputStream, long fileSizeBytes)メソッド | ファイルデータのInputStreamを受け取り、Content-Typeにapplication/pdfを指定したResponseEntity&lt;Resource&gt;を返却する。<br>Content-Dispositionには、受け取ったファイル名をダウンロード時のファイル名として設定する。<br>Content-Lengthには、受け取ったファイルサイズ（バイト単位）を設定する。 |
| レスポンス作成(PDF)（File用） | <br>ResponseUtil.createPdfResponse(String fileName, File file)メソッド | ファイルデータのFileを受け取り、Content-Typeにapplication/pdfを指定したResponseEntity&lt;Resource&gt;を返却する。<br>Content-Dispositionには、受け取ったファイル名をダウンロード時のファイル名として設定する。<br>Content-Lengthは、Springの機能によりファイルサイズを自動設定する。 |

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| レスポンス作成(PDF)（Path用） | <br>ResponseUtil.createPdfResponse(String fileName, Path path)メソッド | ファイルのPathを受け取り、Content-Typeにapplication/pdfを指定したResponseEntity&lt;Resource&gt;を返却する。<br>Content-Dispositionには、受け取ったファイル名をダウンロード時のファイル名として設定する。<br>Content-Lengthは、Springの機能によりファイルサイズを自動設定する。 |
| レスポンス作成（Excel）（InputStream用） | <br>ResponseUtil.createExcelResponse(String fileName, InputStream input, long fileSizeBytes)メソッド | ファイルデータのInputStreamを受け取り、Content-Typeにapplication/vnd.openxmlformats-officedocument.spreadsheetml.sheetを指定したResponseEntity&lt;Resource&gt;を返却する。<br>Content-Dispositionには、受け取ったファイル名をダウンロード時のファイル名として設定する。<br>Content-Lengthには、受け取ったファイルサイズ（バイト単位）を設定する。 |
| レスポンス作成（Excel）（File用） | <br>ResponseUtil.createExcelResponse(String fileName, File file)メソッド | ファイルデータのFileを受け取り、Content-Typeにapplication/vnd.openxmlformats-officedocument.spreadsheetml.sheetを指定したResponseEntity&lt;Resource&gt;を返却する。<br>Content-Dispositionには、受け取ったファイル名をダウンロード時のファイル名として設定する。<br>Content-Lengthは、Springの機能によりファイルサイズを自動設定する。 |
| レスポンス作成（Excel）（Path用） | <br>ResponseUtil.createExcelResponse(String fileName, Path path)メソッド | ファイルのPathを受け取り、Content-Typeにapplication/vnd.openxmlformats-officedocument.spreadsheetml.sheetを指定したResponseEntity&lt;Resource&gt;を返却する。<br>Content-Dispositionには、受け取ったファイル名をダウンロード時のファイル名として設定する。<br>Content-Lengthは、Springの機能によりファイルサイズ自動設定する。 |

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| レスポンス作成（CSV）（InputStream用） | <br>ResponseUtil.createCsvResponse(String fileName, InputStream inputStream, long fileSizeBytes)メソッド | ファイルデータのInputStreamを受け取り、Content-Typeにtext/csvを指定したResponseEntity&lt;Resource&gt;を返却する。<br>Content-Dispositionには、受け取ったファイル名をダウンロード時のファイル名として設定する。<br>Content-Lengthには、受け取ったファイルサイズ（バイト単位）を設定する。 |
| レスポンス作成（CSV）（File用） | <br>ResponseUtil.createCsvResponse(String fileName, File file)メソッド | ファイルデータのFileを受け取り、Content-Typeにtext/csvを指定したResponseEntity&lt;Resource&gt;を返却する。<br>Content-Dispositionには、受け取ったファイル名をダウンロード時のファイル名として設定する。<br>Content-Lengthは、Springの機能によりファイルサイズ自動設定する。 |
| レスポンス作成（CSV）（Path用） | <br>ResponseUtil.createCsvResponse(String fileName, Path path)メソッド | ファイルのPathを受け取り、Content-Typeにtext/csvを指定したResponseEntity&lt;Resource&gt;を返却する。<br>Content-Dispositionには、受け取ったファイル名をダウンロード時のファイル名として設定する。<br>Content-Lengthは、Springの機能によりファイルサイズ自動設定する。 |
| レスポンス作成（汎用）（InputStream用） | <br>ResponseUtil.createOctetStreamResponse(String fileName, InputStream inputStream, long fileSizeBytes)メソッド | PDF、CSV、Excel以外の用途（ZIPファイル等）で利用する。<br>ファイルデータのInputStreamを受け取り、Content-Typeにapplication/octet-streamを指定したResponseEntity&lt;Resource&gt;を返却する。<br>Content-Dispositionには、受け取ったファイル名をダウンロード時のファイル名として設定する。<br>Content-Lengthには、受け取ったファイルサイズ（バイト単位）を設定する。 |

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| レスポンス作成（汎用）（File用） | <br>ResponseUtil.createOctetStreamResponse(String fileName, File file)メソッド | PDF、CSV、Excel以外の用途（ZIPファイル等）で利用する。<br>ファイルデータのFileを受け取り、Content-Typeにapplication/octet-streamを指定したResponseEntity&lt;Resource&gt;を返却する。<br>Content-Dispositionには、受け取ったファイル名をダウンロード時のファイル名として設定する。<br>Content-Lengthは、Springの機能によりファイルサイズを自動設定する。 |
| レスポンス作成（汎用）（Path用） | <br>ResponseUtil.createOctetStreamResponse(String fileName, Path path)メソッド | PDF、CSV、Excel以外の用途（ZIPファイル等）で利用する。<br>ファイルのPathを受け取り、Content-Typeにapplication/octet-streamを指定したResponseEntity&lt;Resource&gt;を返却する。<br>Content-Dispositionには、受け取ったファイル名をダウンロード時のファイル名として設定する。<br>Content-Lengthは、Springの機能によりファイルサイズを自動設定する。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot:spring-boot-starter-webmvc | Spring Bootを使用してWebアプリケーションを開発するためのスターターパッケージ |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

- コンポーネント図

![](images/FW_J_ONLINE_03/image1.png)

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| jp.or.kkh.yysk.fw.common.web.filedownload | ResponseUtil | HTTPレスポンスを作成するためのユーティリティクラス |
| jp.or.kkh.yysk.fw.common.web.filedownload | CustomMediaType | Spring FrameworkのMediaTypeクラスにはないContent-typeを保持するためのクラス |
| jp.or.kkh.yysk.fw.common.web.filedownload | CustomInputStreamResource | Spring FrameworkのInputStreamResourceクラスを拡張し、Content-Lengthを設定するためのクラス |
| org.springframework.http | ResponseEntity | HTTPレスポンスのカプセル化に使用されるクラス |
| org.springframework.http | MediaType | 代表的なメディアタイプを定数として提供しているクラス |
| org.springframework.http | InputStreamResource | InputStreamからResourceを生成するためのクラス |

### 実現方式

HTTPレスポンスを返却する際は、Spring FrameworkのResponseEntity\<Resource\>を利用する。

ResponseEntityは、HTTPレスポンスのカプセル化に使用されるクラスである。

ResponseEntityのType ParameterにResourceを指定することで、InputStreamやFileをレスポンスとして返却することができる。

ResponseEntityには、HTTPレスポンスに関する以下の内容を設定することが可能である。本機能での設定内容と合わせて以下に記載する。

- HTTPステータスコード

HTTPステータスコードは、ResponseEntitiyクラスが提供するok()メソッドやinternalServerError()メソッド等を使用して設定する。

本機能では、以下の通りHTTPステータスコードを設定する。

- 正常時: 200

- 異常時: 例外ハンドリング（オンライン）機能にて設定する

<!-- -->

- HTTPヘッダー

HTTPヘッダーは、ResponseEntitiy.BodyBuilderクラスが提供するcontentType()メソッドおよびheader()メソッドを使用する。

- Content-Type

ファイルの形式によって適切なContent-Typeを設定する。

- PDF: application/pdf

- Excel: application/vnd.openxmlformats-officedocument.spreadsheetml.sheet

- CSV: text/csv

- その他: application/octet-stream

<!-- -->

- Content-Disposition

ファイルのダウンロードの設定およびファイル名を設定する。

ContentDisposition.attachment()メソッドおよびfilename()メソッドを使用し、以下をヘッダーに設定する。

- attachment　※ファイルのダウンロードを強制するよう設定

- filename={任意のファイル名}　※利用者が指定する

※日本語のファイル名に対応するためUTF-8でURLエンコードする。

※[パストラバーサル](https://owasp.org/www-community/attacks/Path_Traversal)の対策として、以下の無害化処理を実施する。

- 制御文字（x00～x1F,x7F）を除去

- ディレクトリ名を指定する文字列（最後に出現するパス区切り文字「/」または「\\以前の文字列全て）を除去

- URLエンコードされたパス区切り文字（%25：「%」、%2eまたは%2E：「.」、%2fまたは%2F：「/」、%5cまたは%5C：「\\）を除去

- 末尾の半角スペースとピリオド（.）を除去

- ファイル名に使用できない文字（:\*?"\<\>\|）を”_”に置換

  - Content-Length

バイト単位でファイルのサイズを指定する。

本来、Spring FrameworkのResourceインタフェースをボディにもつResponseEntityをレスポンスとして返却する場合、Content-Lengthは、ResourceインタフェースのcontentLength()メソッドの値を、自動的に設定される。このため、FileやPathを扱う場合は、Spring Framework標準のFileSystemResourceを使用する。この場合は、指定したファイルのサイズをcontentLength()メソッドで返却し、Spring Frameworkが自動でContent-Lengthが設定する。

一方、InputStreamを扱う場合は、InputStreamResourceを元にしてResponseEntityを作成することになるが、Spring Frameworkは、

InputStreamResourceの場合、contentLength()を実行する処理をスキップするため、Content-Lengthの自動設定が行われない。

そこで、InputStreamResourceを拡張したCustomInputStreamResourceクラスを実装する。これにより、CustomInputStreamResourceでは利用者が指定したサイズをcontentLength()メソッドで返却し、自動でContent-Lengthが設定されるようにする。

- Cache-Control

キャッシュの有効期限や有効／無効を設定する。Cache-Controlはデフォルトでは設定されない為、ブラウザに依存したキャッシュの設定が採用される。明示的にキャッシュを無効化するため、no-storeを設定する。

- no-store

## 機能詳細

### API仕様

#### ファイルダウンロードレスポンス作成

##### ResponseUtilクラス

PDF、Excel、CSVのファイルの形式に合わせたContent-Typeを設定したResponseEntity\<Resource\>オブジェクトを生成するstaticメソッドを提供するクラス。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| createPdfResponse | PDFダウンロード用のResponseEntityを生成する(InputStream用) | I | ファイル名 | fileName | String |
| createPdfResponse | PDFダウンロード用のResponseEntityを生成する(InputStream用) | I | PDFファイルデータ | inputStream | InputStream |
| createPdfResponse | PDFダウンロード用のResponseEntityを生成する(InputStream用) | I | ファイルサイズ | fileSizeBytes | long |
| createPdfResponse | PDFダウンロード用のResponseEntityを生成する(InputStream用) | O | レスポンスエンティティ | - | ResponseEntity&lt;Resource&gt; |
| createPdfResponse | PDFダウンロード用のResponseEntityを生成する(File用) | I | ファイル名 | fileName | String |
| createPdfResponse | PDFダウンロード用のResponseEntityを生成する(File用) | I | PDFファイルデータ | file | File |
| createPdfResponse | PDFダウンロード用のResponseEntityを生成する(File用) | O | レスポンスエンティティ | - | ResponseEntity&lt;Resource&gt; |
| createPdfResponse | PDFダウンロード用のResponseEntityを生成する(Path用) | I | ファイル名 | fileName | String |
| createPdfResponse | PDFダウンロード用のResponseEntityを生成する(Path用) | I | PDFファイルパス | path | Path |
| createPdfResponse | PDFダウンロード用のResponseEntityを生成する(Path用) | O | レスポンスエンティティ | - | ResponseEntity&lt;Resource&gt; |
| createExcelResponse | Excelダウンロード用のResponseEntityを生成する(InputStream用) | I | ファイル名 | fileName | String |
| createExcelResponse | Excelダウンロード用のResponseEntityを生成する(InputStream用) | I | Excelファイルデータ | inputStream | InputStream |
| createExcelResponse | Excelダウンロード用のResponseEntityを生成する(InputStream用) | I | ファイルサイズ | fileSizeBytes | long |
| createExcelResponse | Excelダウンロード用のResponseEntityを生成する(InputStream用) | O | レスポンスエンティティ | - | ResponseEntity&lt;Resource&gt; |
| createExcelResponse | Excel ダウンロード用のResponseEntityを生成する(File用) | I | ファイル名 | fileName | String |
| createExcelResponse | Excel ダウンロード用のResponseEntityを生成する(File用) | I | Excelファイルデータ | file | File |
| createExcelResponse | Excel ダウンロード用のResponseEntityを生成する(File用) | O | レスポンスエンティティ | - | ResponseEntity&lt;Resource&gt; |
| createExcelResponse | Excel ダウンロード用のResponseEntityを生成する(Path用) | I | ファイル名 | fileName | String |
| createExcelResponse | Excel ダウンロード用のResponseEntityを生成する(Path用) | I | Excelファイルパス | path | Path |

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| createCsvResponse | CSVダウンロード用のResponseEntityを生成する(InputStream用) | I | ファイル名 | fileName | String |
| createCsvResponse | CSVダウンロード用のResponseEntityを生成する(InputStream用) | I | CSVファイルデータ | inputStream | InputStream |
| createCsvResponse | CSVダウンロード用のResponseEntityを生成する(InputStream用) | I | ファイルサイズ | fileSizeBytes | long |
| createCsvResponse | CSVダウンロード用のResponseEntityを生成する(InputStream用) | O | レスポンスエンティティ | - | ResponseEntity&lt;Resource&gt; |
| createCsvResponse | CSVダウンロード用のResponseEntityを生成する(File用) | I | ファイル名 | fileName | String |
| createCsvResponse | CSVダウンロード用のResponseEntityを生成する(File用) | I | CSVファイルデータ | file | File |
| createCsvResponse | CSVダウンロード用のResponseEntityを生成する(File用) | O | レスポンスエンティティ | - | ResponseEntity&lt;Resource&gt; |
| createCsvResponse | CSVダウンロード用のResponseEntityを生成する(Path用) | I | ファイル名 | fileName | String |
| createCsvResponse | CSVダウンロード用のResponseEntityを生成する(Path用) | I | CSVファイルパス | path | Path |
| createCsvResponse | CSVダウンロード用のResponseEntityを生成する(Path用) | O | レスポンスエンティティ | - | ResponseEntity&lt;Resource&gt; |
| createOctetStreamResponse | 汎用的なファイルダウンロード用のResponseEntityを生成する(InputStream用) | I | ファイル名 | fileName | String |
| createOctetStreamResponse | 汎用的なファイルダウンロード用のResponseEntityを生成する(InputStream用) | I | ファイルデータ | inputStream | InputStream |
| createOctetStreamResponse | 汎用的なファイルダウンロード用のResponseEntityを生成する(InputStream用) | I | ファイルサイズ | fileSizeBytes | long |
| createOctetStreamResponse | 汎用的なファイルダウンロード用のResponseEntityを生成する(InputStream用) | O | レスポンスエンティティ | - | ResponseEntity&lt;Resource&gt; |
| createOctetStreamResponse | 汎用的なファイルダウンロード用のResponseEntityを生成する(File用) | I | ファイル名 | fileName | String |
| createOctetStreamResponse | 汎用的なファイルダウンロード用のResponseEntityを生成する(File用) | I | ファイルデータ | file | File |
| createOctetStreamResponse | 汎用的なファイルダウンロード用のResponseEntityを生成する(File用) | O | レスポンスエンティティ | - | ResponseEntity&lt;Resource&gt; |
| createOctetStreamResponse | 汎用的なファイルダウンロード用のResponseEntityを生成する(Path用) | I | ファイル名 | fileName | String |
| createOctetStreamResponse | 汎用的なファイルダウンロード用のResponseEntityを生成する(Path用) | I | ファイルパス | path | Path |
| createOctetStreamResponse | 汎用的なファイルダウンロード用のResponseEntityを生成する(Path用) | O | レスポンスエンティティ | - | ResponseEntity&lt;Resource&gt; |

<span id="_Ref191053129" class="anchor"></span>

###### ResponseUtil.createPdfResponse(String fileName, InputStream inputStream, long fileSizeBytes)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ファイル名 | fileName | String | ダウンロード時のファイル名を指定する |
| PDFファイルデータ | inputStream | InputStream | ダウンロードするPDFファイルのデータを指定する |
| ファイルサイズ | fileSizeBytes | long | ファイルサイズをバイト単位で指定する<br><strong>※ここで指定するファイルサイズは、ダウンロード時のファイルのサイズにも影響する為、適切な値を設定すること</strong> |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスエンティティ | \- | ResponseEntity\<Resource\> | ダウンロード用のPDFファイルをHTTPレスポンスとして返すオブジェクト |

####### 処理ロジック

######## CustomInputStreamの生成

引数のinputStreamを入力に、CustomInputStreamインスタンスを生成する。

######## ResponseEntity\<Resouce\>の生成

ResponseEntity\<Resouce\>を以下の設定で生成する。

- Content-Typeの設定

  - MediaType.APPLICATION_PDF(application/pdf)を指定することで、PDFファイルであることを明示する。

- Content-Dispositionヘッダーの設定

  - クライアントにダウンロードさせるため、Content-Disposition: attachmentを設定する。

- Cache-Controlの設定

  - キャッシュを無効化する為、Cache-Control: no-storeを設定する。

- Content-Lengthの設定

  - ファイルダウンロード時の進捗バーを表示する為、入力のfileSizeBytesを設定する。

- ファイル名の設定

  - パストラバーサル文字を無害化する。

  - 日本語などのマルチバイト文字に対応するため、URLEncoder.encodeを用いてファイル名をUTF-8でエンコードし、設定する。

<!-- -->

- レスポンスボディの設定

  - [CustomInputStreamの生成](#custominputstreamの生成)で生成したインスタンスを設定する。

######## 戻り値の返却

上記の処理で作成したResponseEntity\<Resouce\>を返却する。

####### 例外

なし。

<span id="_ResponseUtil.createPdfResponse(Stri" class="anchor"></span>

###### ResponseUtil.createPdfResponse(String fileName, File file)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ファイル名 | fileName | String | ダウンロード時のファイル名を指定する |
| PDFファイルデータ | file | File | ダウンロードするPDFファイルのデータを指定する |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスエンティティ | \- | ResponseEntity\<Resource\> | ダウンロード用のPDFファイルをHTTPレスポンスとして返すオブジェクト |

####### 処理ロジック

######## Fileの存在チェック

引数のfileが存在することを確認する為、File#exists()メソッドを呼び出す。

ファイルが存在しない場合、SystemExceptionをスローする。

######## FileSystemResourceの生成

引数のfileを入力に、FileSystemResourceインスタンスを生成する。

######## ResponseEntity\<Resouce\>の生成.

ResponseEntity\<Resouce\>を以下の設定で生成する。

- Content-Typeの設定

  - MediaType.APPLICATION_PDF(application/pdf)を指定することで、PDFファイルであることを明示する。

- Content-Dispositionヘッダーの設定

  - クライアントにダウンロードさせるため、Content-Disposition: attachmentを設定する。

- Cache-Controlの設定

  - キャッシュを無効化する為、Cache-Control: no-storeを設定する。

- Content-Lengthの設定

  - Springにより、自動設定される。

- ファイル名の設定

  - パストラバーサル文字を無害化する。

  - 日本語などのマルチバイト文字に対応するため、URLEncoder.encodeを用いてファイル名をUTF-8でエンコードし、設定する。

<!-- -->

- レスポンスボディの設定

  - [FileSystemResourceの生成](#filesystemresourceの生成)で生成したインスタンスを設定する。

######## 戻り値の返却

上記の処理で作成したResponseEntity\<Resouce\>を返却する。

####### 例外

- SystemException

  - 指定されたファイルが存在しない場合

<span id="_Ref191077679" class="anchor"></span>

###### ResponseUtil.createPdfResponse(String fileName, Path path)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ファイル名 | fileName | String | ダウンロード時のファイル名を指定する |
| PDFファイルパス | path | Path | ダウンロードするPDFファイルのパスを指定する |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスエンティティ | \- | ResponseEntity\<Resource\> | ダウンロード用のPDFファイルをHTTPレスポンスとして返すオブジェクト |

####### 処理ロジック

######## PathをFileに変換

引数で受け取ったpathをFileクラスに変換する。

######## [ResponseUtil.createPdfResponse(String fileName, File file)メソッド](#_ResponseUtil.createPdfResponse(Stri)の呼び出し

生成したFileと引数のfileNameを引数に渡す。

######## 戻り値の返却

上記の戻り値を返却する

####### 例外.

- SystemException

  - 指定されたファイルが存在しない場合

<span id="_Ref191053146" class="anchor"></span>

###### ResponseUtil.createExcelResponse(String fileName, InputStream input, long fileSizeBytes)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ファイル名 | fileName | String | ダウンロード時のファイル名を指定する |
| Excelファイルデータ | inputStream | InputStream | ダウンロードするExcelファイルのデータを指定する |
| ファイルサイズ | fileSizeBytes | long | ファイルサイズをバイト単位で指定する<br><strong>※ここで指定するファイルサイズは、ダウンロード時のファイルのサイズにも影響する為、適切な値を設定すること</strong> |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスエンティティ | \- | ResponseEntity\<Resource\> | ダウンロード用のExcelファイルをHTTPレスポンスとして返すオブジェクト |

####### 処理ロジック

######## CustomInputStreamResourceの生成

引数のinputStreamを入力に、CustomInputStreamインスタンスを生成する。

######## ResponseEntityの生成

ResponseEntity\<Resouce\>を以下の設定で生成する。

- Content-Typeの設定

  - CustomMediaType.APPLICATION_EXCEL(application/vnd.openxmlformats-officedocument.spreadsheetml.sheet)を指定することで、Excelファイルであることを明示する。

- Content-Dispositionヘッダーの設定

  - クライアントにダウンロードさせるため、Content-Disposition: attachmentを設定する。

- Cache-Controlの設定

  - キャッシュを無効化する為、Cache-Control: no-storeを設定する。

- Content-Lengthの設定

  - ファイルダウンロード時の進捗バーを表示する為、入力のfileSizeBytesを設定.する。

- ファイル名の設定

  - パストラバーサル文字を無害化する。

  - 日本語などのマルチバイト文字に対応するため、URLEncoder.encodeを用いてファイル名をUTF-8でエンコードし、設定する。

- レスポンスボディの設定

  - [CustomInputStreamResourceの生成](#custominputstreamresourceの生成)で生成したインスタンスを設定する。

######## 戻り値の返却

上記の処理で作成したResponseEntity\<Resouce\>を返却する。

<span id="_ResponseUtil.createExcelResponse(St" class="anchor"></span>

###### ResponseUtil.createExcelResponse(String fileName, File file)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ファイル名 | fileName | String | ダウンロード時のファイル名を指定する |
| Excelファイルデータ | file | File | ダウンロードするExcelファイルのデータを指定する |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスエンティティ | \- | ResponseEntity\<Resource\> | ダウンロード用のExcelファイルをHTTPレスポンスとして返すオブジェクト |

####### 処理ロジック

######## Fileの存在チェック

引数のfileが存在することを確認する為、File#exists()メソッドを呼び出す。

ファイルが存在しない場合、SystemExceptionをスローする。

######## FileSystemResourceの生成

引数のfileを入力に、FileSystemResourceインスタンスを生成する。

######## ResponseEntity\<Resouce\>の生成

ResponseEntity\<Resouce\>を以下の設定で生成する。

- Content-Typeの設定

  - CustomMediaType.APPLICATION_EXCEL(application/vnd.openxmlformats-officedocument.spreadsheetml.sheet)を指定することで、Excelファイルであることを明示する。

- Content-Dispositionヘッダーの設定

  - クライアントにダウンロードさせるため、Content-Disposition: attachmentを設定する

- Cache-Controlの設定

  - キャッシュを無効化する為、Cache-Control: no-storeを設定する。

- Content-Lengthの設定

  - Springにより、自動設定される

- ファイル名の設定

  - パストラバーサル文字を無害化する。

  - 日本語などのマルチバイト文字に対応するため、URLEncoder.encodeを用いてファイル名をUTF-8でエンコードし、設定する。

<!-- -->

- レスポンスボディの設定

  - [FileSystemResourceの生成](#filesystemresourceの生成-1)で生成したインスタンスを設定する。

######## 戻り値の返却

上記の処理で作成したResponseEntity\<Resouce\>を返却する。

####### 例外

- SystemException

  - 指定されたファイルが存在しない場合

<span id="_Ref191077690" class="anchor"></span>

###### ResponseUtil.createExcelResponse(String fileName, Path path)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ファイル名 | fileName | String | ダウンロード時のファイル名を指定する |
| Excelファイルパス | path | Path | ダウンロードするExcelファイルのパスを指定する |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスエンティティ | \- | ResponseEntity\<Resource\> | ダウンロード用のExcelファイルをHTTPレスポンスとして返すオブジェクト |

####### 処理ロジック

######## PathをFileに変換

引数で受け取ったpathをFileクラスに変換する。

######## [ResponseUtil.createExcelResponse(String fileName, File file)メソッド](#_ResponseUtil.createExcelResponse(St)の呼び出し

生成したFileと引数のfileNameを引数に渡す。

######## 戻り値の返却

上記の戻り値を返却する

####### 例外

- SystemException

  - 指定されたファイルが存在しない場合

<span id="_Ref191053164" class="anchor"></span>

###### ResponseUtil.createCsvResponse(String fileName, InputStream inputStream, long fileSizeBytes)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ファイル名 | fileName | String | ダウンロード時のファイル名を指定する |
| CSVファイルデータ | input | InputStream | ダウンロードするCSVファイルのデータを指定する |
| ファイルサイズ | fileSizeBytes | long | ファイルサイズをバイト単位で指定する<br><strong>※ここで指定するファイルサイズは、ダウンロード時のファイルのサイズにも影響する為、適切な値を設定すること</strong> |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスエンティティ | \- | ResponseEntity\<Resource\> | ダウンロード用のCSVファイルをHTTPレスポンスとして返すオブジェクト |

####### 処理ロジック

######## CustomInputStreamResourceの作成

引数のinputStreamを入力に、CustomInputStreamインスタンスを生成する。

######## ResponseEntity\<Resouce\>の作成

ResponseEntity\<Resouce\>を以下の設定で生成する。

- Content-Typeの設定

  - CustomMediaType.TEXT_CSV(text/csv)を指定することで、CSVファイルであることを明示する。

- Content-Dispositionヘッダーの設定

  - クライアントにダウンロードさせるため、Content-Disposition: attachmentを設定する。

- Cache-Controlの設定

  - キャッシュを無効化する為、Cache-Control: no-storeを設定する。

- Content-Lengthの設定

  - ファイルダウンロード時の進捗バーを表示する為、入力のfileSizeBytesを設定する。

- ファイル名の設定

  - パストラバーサル文字を無害化する。

  - 日本語などのマルチバイト文字に対応するため、URLEncoder.encodeを用いてファイル名をUTF-8でエンコードし、設定する。

- レスポンスボディの設定

  - [CustomInputStreamResourceの作成](#custominputstreamresourceの作成)で生成したインスタンスを設定する。

######## 戻り値の返却

上記の処理で作成したResponseEntity\<Resouce\>を返却する。.

####### 例外

なし。

<span id="_ResponseUtil.createCsvResponse(Stri" class="anchor"></span>

###### ResponseUtil.createCsvResponse(String fileName, File file)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ファイル名 | fileName | String | ダウンロード時のファイル名を指定する |
| CSVファイルデータ | file | File | ダウンロードするCSVファイルのデータを指定する |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスエンティティ | \- | ResponseEntity\<Resource\> | ダウンロード用のCSVファイルをHTTPレスポンスとして返すオブジェクト |

####### 処理ロジック

######## Fileの存在チェック

引数のfileが存在することを確認する為、File#exists()メソッドを呼び出す。

ファイルが存在しない場合、SystemExceptionをスローする。

######## FileSystemResourceの生成

引数のfileを入力に、FileSystemResourceインスタンスを生成する。

######## ResponseEntity\<Resouce\>の生成

ResponseEntity\<Resouce\>を以下の設定で生成する。

- Content-Typeの設定

  - CustomMediaType.TEXT_CSV(text/csv)を指定することで、CSVファイルであることを明示する。

- Content-Dispositionヘッダーの設定

  - クライアントにダウンロードさせるため、Content-Disposition: attachmentを設定する

- Cache-Controlの設定

  - キャッシュを無効化する為、Cache-Control: no-storeを設定する。

- Content-Lengthの設定

  - Springにより、自動設定される。

- ファイル名の設定

  - パストラバーサル文字を無害化する。

  - 日本語などのマルチバイト文字に対応するため、URLEncoder.encodeを用いてファイル名をUTF-8でエンコードし、設定する。

<!-- -->

- レスポンスボディの設定

  - [FileSystemResourceの生成](#filesystemresourceの生成-2)で生成したインスタンスを設定する。

######## 戻り値の返却

上記の処理で作成したResponseEntity\<Resouce\>を返却する。

####### 例外

- SystemException

  - 指定されたファイルが存在しない場合

<span id="_Ref191077703" class="anchor"></span>

###### ResponseUtil.createCsvResponse(String fileName, Path path)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ファイル名 | fileName | String | ダウンロード時のファイル名を指定する |
| CSVファイルパス | path | Path | ダウンロードするCSVファイルのパスを指定する |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスエンティティ | \- | ResponseEntity\<Resource\> | ダウンロード用のCSVファイルをHTTPレスポンスとして返すオブジェクト |

####### 処理ロジック

######## PathをFileに変換

引数で受け取ったpathをFileクラスに変換する。

######## [ResponseUtil.createCsvResponse(String fileName, File file)メソッド](#_ResponseUtil.createCsvResponse(Stri)の呼び出し

生成したFileと引数のfileNameを引数に渡す。

######## 戻り値の返却

上記の戻り値を返却する。

####### 例外

- SystemException

  - 指定されたファイルが存在しない場合

<span id="_Ref191053184" class="anchor"></span>

###### ResponseUtil.createOctetStreamResponse(String fileName, InputStream inputStream, long fileSizeBytes)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ファイル名 | fileName | String | ダウンロード時のファイル名を指定する |
| ファイルデータ | input | InputStream | ダウンロードするファイルのデータを指定する |
| ファイルサイズ | fileSizeBytes | long | ファイルサイズをバイト単位で指定する<br><strong>※ここで指定するファイルサイズは、ダウンロード時のファイルのサイズにも影響する為、適切な値を設定すること</strong> |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスエンティティ | \- | ResponseEntity\<Resource\> | ダウンロード用のファイルをHTTPレスポンスとして返すオブジェクト |

####### 処理ロジック

######## CustomInputStreamResourceの作成

引数のinputStreamを入力に、CustomInputStreamインスタンスを生成する。

######## ResponseEntity\<Resouce\>の作成

ResponseEntity\<Resouce\>を以下の設定で生成する。

- Content-Typeの設定

  - MediaType.OCTET_STREAM(application/octet-stream)を指定することで、CSVファイルであることを明示する。

- Content-Dispositionヘッダーの設定

  - クライアントにダウンロードさせるため、Content-Disposition: attachmentを設定する。

- Cache-Controlの設定

  - キャッシュを無効化する為、Cache-Control: no-storeを設定する。

- Content-Lengthの設定

  - ファイルダウンロード時の進捗バーを表示する為、入力のfileSizeBytesを設定する。

- ファイル名の設定

  - パストラバーサル文字を無害化する。

  - 日本語などのマルチバイト文字に対応するため、URLEncoder.encodeを用いてファイル名をUTF-8でエンコードし、設定する。

- レスポンスボディの設定

  - [CustomInputStreamResourceの作成](#custominputstreamresourceの作成-1)で生成したインスタンスを設定する。

######## 戻り値の返却

上記の処理で作成したResponseEntity\<Resouce\>を返却する。

####### 例外

なし。

<span id="_ResponseUtil.createOctetStreamRespo" class="anchor"></span>

###### ResponseUtil.createOctetStreamResponse(String fileName, File file)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ファイル名 | fileName | String | ダウンロード時のファイル名を指定する |
| ファイルデータ | file | File | ダウンロードするファイルのデータを指定する |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスエンティティ | \- | ResponseEntity\<Resource\> | ダウンロード用のファイルをHTTPレスポンスとして返すオブジェクト |

####### 処理ロジック

######## Fileの存在チェック

引数のfileが存在することを確認する為、File#exists()メソッドを呼び出す。

ファイルが存在しない場合、SystemExceptionをスローする。

######## FileSystemResourceの生成

引数のfileを入力に、FileSystemResourceインスタンスを生成する。

######## ResponseEntity\<Resouce\>の生成

ResponseEntity\<Resouce\>を以下の設定で生成する。

- Content-Typeの設定

  - MediaType. OCTET_STREAM (application/octet-stream)を指定することで、ファイルであることを明示する。

- Content-Dispositionヘッダーの設定

  - クライアントにダウンロードさせるため、Content-Disposition: attachmentを設定する。

- Cache-Controlの設定

  - キャッシュを無効化する為、Cache-Control: no-storeを設定する。

- Content-Lengthの設定

  - Springにより、自動設定される。

- ファイル名の設定

  - パストラバーサル文字を無害化する。

  - 日本語などのマルチバイト文字に対応するため、URLEncoder.encodeを用いてファイル名をUTF-8でエンコードし、設定する。

<!-- -->

- レスポンスボディの設定

  - [FileSystemResourceの生成](#filesystemresourceの生成-3)で生成したインスタンスを設定する。

######## 戻り値の返却

上記の処理で作成したResponseEntity\<Resouce\>を返却する。

####### 例外

- SystemException

  - 指定されたファイルが存在しない場合

<span id="_Ref191077719" class="anchor"></span>

###### ResponseUtil.createOctetStreamResponse(String fileName, Path path)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名   | 物理項目名 | データ型 | 備考                                     |
| --- | --- | --- | --- |
| ファイル名   | fileName   | String   | ダウンロード時のファイル名を指定する     |
| ファイルパス | path       | Path     | ダウンロードするファイルのパスを指定する |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| レスポンスエンティティ | \- | ResponseEntity\<Resource\> | ダウンロード用のファイルをHTTPレスポンスとして返すオブジェクト |

####### 処理ロジック

######## PathをFileに変換

引数で受け取ったpathをFileクラスに変換する。

######## [ResponseUtil.createOctetStreamResponse(String fileName, File file)メソッド](#_ResponseUtil.createOctetStreamRespo)の呼び出し

生成したFileと引数のfileNameを引数に渡す

######## 戻り値の返却

上記の戻り値を返却する。

####### 例外

- SystemException

  - 指定されたファイルが存在しない場合

### プロパティ／環境変数

なし。

## 利用例

ダウンロード対象のファイルデータを表すInputStream・File・Pathを生成し、ファイルをダウンロードするエンドポイントを作成する例を以下に示す。

以下はPDFファイルの例だが、Excel・CSVについても同様の利用方法の為、割愛する。

@RestController

@RequiredArgsConstructor

public class FileDownloadController {

private final OutputReportService service;

/\*\*

\* PDFファイルのダウンロード用エンドポイント

\*/

@GetMapping("/download/pdf")

public ResponseEntity\<Resource\> downloadPdf() throws FileNotFoundException {

// ファイル名

String fileName = "サンプル.pdf";

// PDF帳票を作成するビジネスロジックを実行

ReportDto reportDto = service.createReport();

InputStream reportData = reportDto.getReportData();

long reportSize = reportDto.getSize();

// InputStreamを作成した後、レスポンス返却前に

// 例外が発生する可能性がある場合、明示的にcloseすること

// try {

// InputStream reportData = reportDto.getReportData();

// …

// （例外が発生しうる業務処理を実行）

// …

// } catch (Exception e) {

// try {

// reportData.close(); // InputStreamをclose

// } catch (IOException e) {

// // 何もしない

// }

// }

// PDFファイルのレスポンスを生成して返す

// return後、ResponseEntity\<Resource\>内のInputStreamはSpring Frameworkによりcloseされる

return ResponseUtil.createPdfResponse(fileName, reportData, reportSize);

}

}

InputStreamからレスポンスを作成する例

@RestController

public class FileDownloadController {

private static final String BASE_DIR = "/path/to/files"; // ファイル保存ディレクトリを指定

/\*\*

\* PDFファイルのダウンロード用エンドポイント

\*/

@GetMapping("/download/pdf")

public ResponseEntity\<Resource\> downloadPdf() {

// ファイル名

String fileName = "サンプル.pdf";

// ファイルの作成

// ダウンロード後も、サーバ上のファイルシステムに一時ファイルが残存しディスク枯渇しないよう

// 「FW_J_COMMON_16_ファイルアクセス」が提供する機能を利用しファイルを作成すること

File file = Xxxx.yyyy(BASE_DIR, fileName);

// PDFのレスポンスを生成して返す

return ResponseUtil.createPdfResponse(fileName, file);

}

}

Fileからレスポンスを作成する例

@RestController

public class FileDownloadController {

private static final String BASE_DIR = "/path/to/files"; // ファイル保存ディレクトリを指定

/\*\*

\* PDFファイルのダウンロード用エンドポイント

\*/

@GetMapping("/download/pdf")

public ResponseEntity\<Resource\> downloadPdf() {

// ファイル名

String fileName = "サンプル.pdf";

// ファイルパスの作成

// ダウンロード後も、サーバ上のファイルシステムに一時ファイルが残存しディスク枯渇しないよう

// 「FW_J_COMMON_16_ファイルアクセス」が提供する機能を利用しファイルを作成すること

Path path = Xxxx.yyyy(BASE_DIR, fileName);

// PDFのレスポンスを生成して返す

return ResponseUtil.createPdfResponse(fileName, path);

}

}

Pathからレスポンスを作成する例

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

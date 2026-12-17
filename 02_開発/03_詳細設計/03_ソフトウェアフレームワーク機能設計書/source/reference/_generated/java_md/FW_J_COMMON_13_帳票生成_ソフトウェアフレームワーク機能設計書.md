# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_13：帳票生成）

## 機能概要

### 概要

本機能は、PDF帳票を作成するための機能を提供する。

生成するPDFには電子署名の付与を可能とする。また、電子署名に使用する暗号鍵の管理も実施する。

本システムでは、複雑なレイアウトの帳票を扱うため、帳票様式をデザイナツールで設計し、一覧表示等、出力対象のデータをもとに動的な帳票レイアウトで出力できるような帳票製品を利用する。帳票製品としてはOSSのJasper Reportsを利用する。

本機能は、帳票製品固有APIやPDF特有の難しいセキュリティ設定をカプセル化し、業務開発者に対して汎用的な帳票出力のAPIを提供する。

PDFへの電子署名は、PDFの国際規格に準拠したデジタル署名の一般的な形式であるPAdES（PDF Advanced Electronic Signatures）による電子署名を行うための汎用的なAPIを提供する。電子署名実現のための技術詳細は「[2.3.6](#電子署名付与および鍵管理)[電子署名付与および鍵管理](#電子署名付与および鍵管理)」で述べるが、AATL(Adobe Approved Trust List)対応の証明書を発行して利用することで、ユーザ側で証明書の設定等を行わずとも、Adobe Acrobat Readerの検証器でPDFの検証を行うことが可能とする。AATL対応には、署名に利用する暗号鍵の管理として、技術的なFIPS 140-2 レベル2以上の耐タンパ性のあるハードウェアモジュールでの管理が技術要件として求められており、この規格に準拠したクラウドの鍵管理サービス（AWS KMS）を利用した署名生成や、証明書発行に関する運用ツールも提供する。

### API一覧

本機能では、帳票生成に関してシステム共通の処理の実装を支援する以下のAPIも提供する。

業務開発者が帳票作成処理を依頼するAPIは以下の通りである。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 帳票生成 | AbstractJapserReportCreator.createPDFReport(final T data) | 帳票用のデータ(JavaBean)を帳票様式にセットし、PDF形式の帳票を出力する。 |
| 帳票生成<br>（個別設定オプション指定有り） | AbstractJapserReportCreator.createPDFReport(final T data, final PDFOptions options) | 帳票用のデータ(JavaBean)を帳票様式にセットし、PDF形式の帳票を出力する。(個別設定オプション指定有り) |
| コンパイル後帳票様式ファイル（Jasperファイル）ディレクトリパスの取得 | AbstractJasperReportCreator.getJasperDirPathメソッド | AP起動時に帳票様式ファイルがコンパイルされたファイル（jasperファイル）が配置されるディレクトリのパスを取得する。 |
| 署名付与 | ReportSigner.sign(final Report report) | PDF形式の帳票に電子署名を付与する。 |
| 署名付与<br>（個別設定オプション指定有り） | ReportSigner.sign(final Report report) | PDF形式の帳票に電子署名を付与する。(個別設定オプション指定有り) |

また、各帳票の固有の処理を実装するため、以下のメソッドをオーバライドする必要がある。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 帳票様式ファイルの指定 | AbstractJasperReportCreator.getMainJRXMLFile() | メソッドをオーバライドして、コンパイル対象になる帳票様式ファイル（.jrxml）を指定する。<br>【オーバライド必須】 |
| サブレポート用帳票様式ファイルの指定 | AbstractJasperReportCreator.getSubReportJRXMLFiles() | サブレポートの機能を利用する場合、オーバライドして、コンパイル対象になるサブレポート用帳票様式ファイル（.jrxml）を指定する。 |
| 帳票出力用パラメータの指定 | AbstractJasperReportCreator.getParameters(final T data) | 帳票様式内にパラメータを定義する場合のみオーバライドして、帳票作成に必要なパラメータを指定する。 |
| 帳票出力用データソースの指定 | AbstractJasperReportCreator.getDataSource(final T data) | 帳票作成に必要なデータソースを指定する。<br>【オーバライド必須】 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot/spring-boot-starter | Spring Bootアプリケーションで Web アプリケーション、RESTful Webサービスを迅速に構築するためのスターターパッケージ |
| net.sf.jasperreports/jasperreports | JasperReportsのコア機能を提供する<br>（v7.ｘ使用） |
| net.sf.jasperreports/jasperreports-pdf | JasperReportsで高度なPDF生成機能を提供する<br>（v7.ｘ使用） |
| eu.europa.ec.joinup.sd-dss:<br>.dss-pades<br>.dss-token<br>.dss-pades-openpdf<br>.dss-utils-apache-commons<br>.dss-cms-object | 電子署名作成機能を提供するオープンソース。<br>※DSS 6.3へのバージョンアップに伴い、CAdES署名等の処理に必要なASN.1/CMS関連クラスが別モジュール（dss-cms-object）へ分離・移動されたため、「dss-cms-object」の指定が必要となる。 |
| ファイルアクセス機能 | PDFを一時ファイルとして作成し、定期的に削除する機能を提供する |
| software.amazon.awssdk: kms | AWS KMS (Key Management Service) 機能を提供する。KMSに管理されているキーでデータの暗号化、署名などの処理を行う。 |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

![](images/FW_J_COMMON_13/image1.png)

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| jp.or.kkh.yysk.fw.common.reports | AbstractJasperReportCreator | 基本となる帳票生成機能として、帳票テンプレートのコンパイル、帳票生成など共通処理を提供する ReportCreatorの基底クラス |
| jp.or.kkh.yysk.fw.common.digitalsignature | ReportSigner | 帳票への電子署名付与機能を提供するインタフェース |
| jp.or.kkh.yysk.fw.common.keymanagement | KeyManager | 電子署名付与機能に必要な、暗号鍵を管理するキーストア（実装はAWS KMS）へのアクセスや、CSRや証明書作成に関連する機能を提供するインタフェース |

### 実現方式

本機能では、PDFの帳票作成機能、電子署名付与機能、電子署名付与のための鍵管理機能、CSR等作成する運用ツールから構成される。以下に、全体像を図に示す。

![](images/FW_J_COMMON_13/image2.png)

#### JasperReportsによる帳票作成

帳票作成は、OSSの帳票作成ライブラリであるJasperReports v7.xを利用して実現する。

Jaspersoft Studioのマニュアルの[Concepts of JasperReports - Data Sources and Print Formats](https://community.jaspersoft.com/documentation/jaspersoft%C2%AE-studio/tibco-jaspersoft-studio-user-guide/v900/jss-user-_-data-sources-print-formats/#jss-user_basicnotions_2905227221_1018389)に記載の通り、以下の仕組みである。

- JasperReportsでは、Jaspersoft Studioでデザインした帳票をjrxmlというXML形式で保存する。

- JavaアプリケーションはJasperReportのライブラリを利用して、あらかじめjrxmlファイルをコンパイルしjasperファイルを生成しておく。

- JavaアプリケーションはJasperReportのライブラリを利用して、jasperファイルに、帳票様式に定義したパラメータデータ(Map)と、帳票様式が参照するデータソース（JavaBeanのコレクションデータやDB等のJRDataSourceインタフェース）を帳票出力するデータとして渡すことで、帳票オブジェクト(JasperPrint)を作成することができる。（下図の「JasperReportEngine」のあたり）

- 帳票オブジェクト(JasperPrint)を、PDF等の形式にエクスポートすることで、帳票を出力する。（下図の「Run and export」のあたり）

![](images/FW_J_COMMON_13/image3.png)

#### AbstractJasperReportCreatorクラス

どの帳票も作成する処理の流れは以下の通りとなるため、基底クラスとしてAbstractJasperReportCreatorクラスを実装し、帳票様式のコンパイル等の初期化処理、業務APから受け渡された帳票データをもとにしたPDF生成といった共通部分の処理を実装し、業務開発者は基底クラスをReportCreatorの具象クラスを定義する際、帳票によって異なる処理だけを差分としてメソッドオーバライドし実装するAPI形態にする。

![](images/FW_J_COMMON_13/image4.png)

##### アプリケーション起動時の初期化処理（initメソッド）

JasperReportsでは、デザイナで作成した様式ファイル（jrxml）を、事前にJavaのオブジェクト形式にコンパイルしたjasperファイルを作成する。各処理で同じものを使いまわして利用するため、@PostConstructを利用してAP起動時の初期化処理として、コンパイルする。

まず、コンパイル対象の帳票様式ファイルを取得する。業務AP側で、本機能提供する帳票生成基底クラス（AbstractJasperReportCreator）のメソッドgetMainJRXMLFileをオーバライドして指定する。

サブレポートを利用する場合、メソッドgetSubReportJRXMLFilesをオーバライドして指定する。

次に、JasperReportsのコンパイル機能のAPI（JasperCompileManager）を使用し、指定した帳票テンプレートファイル（.jrxml）をコンパイルする。コンパイル済みのファイル（.jasper）を、以下の一時ディレクトリに保存する。

- ベースパス：環境変数の「java.io.tmpdir」を使用する

- 一時フォルダ名：「jasper」

- 一時ディレクトリ：「ベースパス」＋「一時フォルダ名」

##### 帳票の生成

以下の流れで帳票を作成する。

1.  帳票生成処理の呼び出し（createPDFReportメソッド）

業務AP側で帳票作成に必要なデータ（帳票データ）と、PDFセキュリティ設定に必要なオプション情報（PDFOptions）をもとに帳票作成処理が呼び出されると、以降の②～④を実行する。

2.  帳票作成に必要なパラメータ取得（getParametersメソッド）

帳票作成に必要なパラメータを取得する。帳票テンプレートにパラメータを定義する場合のみ、業務AP側でgetParameterメソッドをオーバライドし引き渡される。Map\<String, Object\>インタフェースで返却し、業務AP側で帳票データをもとにMapを作成する。

3.  帳票作成に必要なデータソース取得（getDataSourceメソッド）

帳票作成に必要なデータソースを取得する。

業務AP側でgetDataSourceメソッドをオーバライドし引き渡される。業務AP側で帳票データJasperReportsのJRDataSourceインタフェースで返却し、業務AP側で帳票データをもとにJRDataSourceを返却するようにする。本機能では、以下のデータソースに対応している。

- JavaBean（JRBeanCollectionDataSource）

- CSVファイル（JRCsvDataSource）

4.  帳票生成の本処理

初期化時にコンパイル済の帳票様式ファイル（jasperファイル）と②、③で取得したパラメータとデータソースをもとに、JasperReportsのPDF出力API（JRPdfExporter）を利用してPDF帳票生成処理を行う。

##### アプリケーション終了時処理（destroyメソッド）

@PreDestroyで、クラスインスタンスが破棄される前に、コンパイル対象の帳票様式を保存した上記の「一時ディレクトリ」をクリアする処理を行う。

#### PDFOptionsクラス

全帳票共通の設定は、設定ファイル等のプロパティで管理するが、

ある帳票を生成する際に、当該帳票個別のセキュリティ設定を行うケースもある。

PDFOptionsクラスは、createPDFReportメソッドを呼び出す際に引数で渡すことで、下記の当該帳票の個別設定を実施できるようにする。

- セキュリティ設定

<!-- -->

- ユーザパスワードの設定

- 管理者パスワードの設定

- 128Bit暗号化の設定

<!-- -->

- PDF操作権限の設定

<!-- -->

- 拒否する操作権限の設定（印刷、コピー、編集など、「3.2プロパティ／環境変数」の拒否操作の設定を参照）

<!-- -->

- PDF設定適用の優先順位\
  同じ設定が複数箇所で定義される場合、PDFOptionsが最優先され、以降は以下の順に優先して設定が適用される。

<!-- -->

- PDFOptions　→　application.yml　→　jasperreports.properties

#### 帳票作成時の一時ファイルの取り扱い

大量の帳票作成処理を同時に実施する場合、生成したPDFをオンメモリで保持すると、メモリ枯渇しOutOfMemoryErrorのリスクがあるため、本機能では、オンメモリで保持する方式ではなく、一時ファイルに保存する方式で実装する。

なお、ダウンロード処理等を想定して、当該処理内で削除することができないため、一時保存されたPDFファイル、ファイルアクセス機能の機能を利用して非同期で定期に削除するようにする必要がある。

「FW_J_COMMON_16 ファイルアクセス」機能を利用して、帳票のPDFファイルを一時ディレクトリ配下に生成することで、非同期で定期に削除される。

#### ログ出力

一般的にPDFの作成には時間がかかることが多いため、本機能では、帳票の処理時間の測定を行い、INFOレベルでログ出力する。

2025-03-24T20:29:58.681+09:00 INFO xxxx.AbstractJasperReportCreator : 帳票ID\[xxx_001\]＜帳票名＞の作成開始

2025-03-24T20:30:03.285+09:00 INFO xxxx.AbstractJasperReportCreator : 帳票ID\[xxx_001\]＜帳票名＞の作成完了： 処理時間4,599.36ms

ログイメージ（タブ区切りの場合の例）

#### 電子署名付与および鍵管理

本機能では、PDFファイルに対して、電子署名を付与する機能を提供する。

署名を付与できる対象は、セキュリティ設定なし（パスワードなし）のPDFとする。

##### 署名形式

PDFの国際規格に準拠したデジタル署名の一般的な形式であり、Adobe Acrobat Readerでも署名の検証に対応していることから、PAdES（PDF Advanced Electronic Signatures）を利用する。なお、PAdESの形式の中でも、PAdES Baseline ProfieのBレベル「PAdES-B-B」（署名のみタイムスタンプ無し）を使用する。

なお、本システムでは、PDFの不可視署名の形式をサポートする。

（参考）

- [ETSI TS 103 172 V2.2.2 ESI PAdES Baseline Profile](https://www.etsi.org/deliver/etsi_ts/103100_103199/103172/02.02.02_60/ts_103172v020202p.pdf)

- [ETSI EN 319 142-1 V1.1.1 ESI PAdES digital signatures Part 1: Building blocks and PAdES baseline signatures](https://www.etsi.org/deliver/etsi_en/319100_319199/31914201/01.01.01_60/en_31914201v010101p.pdf)

- [ETSI EN 319 142-2 V1.1.1 ESI PAdES digital signatures Part 2: Additional PAdES signatures profiles](https://www.etsi.org/deliver/etsi_en/319100_319199/31914202/01.01.01_60/en_31914202v010101p.pdf)

##### 署名アルゴリズム

「[電子政府における調達のために参照すべき暗号のリスト（CRYPTREC暗号リスト）](https://www.cryptrec.go.jp/list/cryptrec-ls-0001-2022r1.pdf)」や

「[電子署名及び認証業務に関する法律](https://www.digital.go.jp/policies/digitalsign_law)」（電子署名法）における「[電子署名及び認証業務に関する法律に基づく特定認証業務の認定に係る指針](https://www.digital.go.jp/assets/contents/node/basic_page/field_ref_resources/614eb74c-d84f-4945-8293-8f36d3a2d4c7/20210901_digitalsign_law_01.pdf)」でも指定されている安全性および実装性能が確認された信頼性の高い暗号技術であるため、ECDSA、SHA-256を採用する。

- デジタル署名アルゴリズム：ECDSA

- ハッシュ関数：SHA-256

##### 使用するPDF電子署名ライブラリ

PAdES形式での電子署名を付与し、署名アルゴリズムとしてECSDA、SHA-256をサポートする必要があるため、技術的な要件を満たす電子署名の生成処理を実装支援するライブラリとして、オープンソースのライブラリである[DSS](https://github.com/esig/dss)を使用し、PDF電子署名を行う。

DSS（Digital Signature Service）は、欧州委員会によって開発された電子署名用のライブラリである。

- [DSSのドキュメントでのアルゴリズムのサポート状況](https://github.com/esig/dss/blob/master/dss-cookbook/src/main/asciidoc/_chapters/signature-creation.adoc#115-signature-algorithms)

なお、DSSの詳細は、[公式サイトのドキュメント](tps://github.com/esig/dss/blob/master/dss-cookbook/src/main/asciidoc/dss-documentation.adoc)を参照のこと。

- [Generic information](https://github.com/esig/dss/blob/master/dss-cookbook/src/main/asciidoc/_chapters/generic-information.adoc)

- [How to start with DSS](https://github.com/esig/dss/blob/master/dss-cookbook/src/main/asciidoc/_chapters/how-to-start-with-dss.adoc)

- [Signature creation](https://github.com/esig/dss/blob/master/dss-cookbook/src/main/asciidoc/_chapters/signature-creation.adoc)

- [Specificities of signature creation in different signature formats](https://github.com/esig/dss/blob/master/dss-cookbook/src/main/asciidoc/_chapters/signature-creation-different-formats.adoc)

特に電子署名の実装方法については、以下を参照のこと。

- PKCS#12証明書キーストア取得・署名付与サンプルコード（[PKCS12Snippet.java](https://github.com/esig/dss/blob/master/dss-cookbook/src/test/java/eu/europa/esig/dss/cookbook/example/snippets/PKCS12Snippet.java)）

- PAdES形式での署名付与サンプルコード（[SignPdfPadesBTest.java](https://github.com/esig/dss/blob/master/dss-cookbook/src/test/java/eu/europa/esig/dss/cookbook/example/sign/SignPdfPadesBTest.java)）

- PAdES形式での可視署名付与サンプルコード（[SignPdfPadesBVisibleTest.java](https://github.com/esig/dss/blob/master/dss-cookbook/src/test/java/eu/europa/esig/dss/cookbook/example/sign/SignPdfPadesBVisibleTest.java)）

実装にあたって理解しておくべきDSSの代表的なインタフェース・クラスを挙げておく。

- eu.europa.esig.dss.model.DSSDocumentインタフェース

  - DSSで扱う電子署名対象のドキュメントを表すインタフェース

  - ファイル向けの実装としてeu.europa.esig.dss.model.FileDocumentクラス、オンメモリのデータ向けの実装としてeu.europa.esig.dss.model.InMemoryDocumentクラスがある。

- eu.europa.esig.dss.token.SignatureTokenConnectionインタフェース

  - 署名作成装置（本システムだとPKCS#12やKMS等のキーストア）へ接続し署名を生成するためのインタフェース

  - 標準実装の１つに、PKCS#12ファイルに接続するための実装であるeu.europa.esig.dss.token.Pkcs12SignatureTokenクラスがある。

- eu.europa.esig.dss.pades.signature.PAdESServiceクラス

  - 電子署名サービスのPAdES形式での実装クラス

  - PDFにPAdES形式の署名を付与する。

- eu.europa.esig.dss.pades.PAdESSignatureParametersクラス

  - PAdES形式での電子署名付与の際のさまざまな設定を行うためのパラメータクラス

##### 公開鍵証明書の準備

PAdESによる電子署名には、ECDSAの鍵ペアを生成し、公開鍵証明書を発行し含める必要がある。AATL(Adobe Approved Trust List)対応の証明書を発行して利用することで、ユーザ側で信頼済み証明書の登録設定等を行わずとも、Adobe Acrobat Readerの検証器でPDFの検証を行うことが可能となる。

なお、本システムではAATL対応の証明書発行機関の１つであるCyberTrust社のeシール証明書（組織証明書）を利用する。本システムでは、公開鍵をもとにCSR（Certificate Signing Request）を作成し、CyberTrust社へ公開鍵証明書の発行を申請するシステム運用が必要となる。

CSRの作成には、本機能が持つ鍵管理の機能を利用した「CSR作成ツール」を別途準備することとする。ツールについては「[5.1.2](#csr生成ツール) [CSR生成ツール](#csr生成ツール)」を参照のこと。

証明書発行機関ではCSRをもとに公開鍵証明書を作成する。なお、CyberTrust社では暗号化アルゴリズムRSAを使って証明書内の署名を作成する。PDF署名用の鍵が扱う暗号化アルゴリズム（ECSDA）と、証明書内の署名に使用した暗号化アルゴリズム（RSA）は異なるため、実装にあたっては、証明書内に記載のアルゴリズム名の情報を使用しないように注意して実装する。

証明書の有効期間は最長3年である。証明書の更新サイクルについては、「最低1年間の有効期間」を確保することを前提に2年サイクルで更新する運用とする。

![](images/FW_J_COMMON_13/image5.png)

なお、開発中は、証明書発行機関から受領する本番向けの公開鍵証明書を受領できない時期があるため、本番向けの公開鍵証明書がなくてもテストできるように、CSRをもとに、本システムの秘密鍵を利用して署名する自己署名証明書を作成することとする。自己署名証明書は「CSR作成ツール」がCSRの生成時に作成することとする。ツールについては「[5.1.2](#csr生成ツール) [CSR生成ツール](#csr生成ツール)」を参照のこと。

なお、CSRや公開鍵の証明書の作成、読み込みを支援するオープンソースのライブラリとしてBouncy Castleを用いる。

##### AWS KMSによる秘密鍵の管理

AATL対応するため、PDFの電子署名に使用する秘密鍵は、FIPS 140-2 レベル2以上の耐タンパ性のあるハードウェアモジュールでの管理が技術要件として求められており、AWSのサービスにおいては、この規格に準拠したKMS（AWS Key Management Service）またはCloud HSMを用いる必要がある。本システムでは、Cloud HSMのコストが高価であることを鑑み、KMSでのフィジビリティ検証ができたことから、KMSでの鍵管理を行うこととする。

KMSは、AWSが提供するマネージドな鍵管理サービスで、対称/非対称鍵のライフサイクル管理、暗号化・復号・署名・検証等のクリプト操作をAPI（AWS SDK）経由で安全に実行できる。秘密鍵はKMS内で保護され、アプリケーション側に秘密鍵が露出しない。AWS KMSの詳細は、[公式サイトのドキュメント](https://docs.aws.amazon.com/ja_jp/kms/latest/developerguide/overview.html)を参照のこと。

AWS KMSは、本システムが実装する、署名アルゴリズム「ECDSA_SHA_256」をサポートしており、以下の設定で鍵を作成する必要がある。

- キーのタイプ：非対称

- キーの仕様：ECC_NIST_P256

- 署名アルゴリズム：ECDSA_SHA_256

- キーの使用法：署名および検証（SIGN_VERIFY）

また、AWSの東京リージョンで大規模障害があり、バックアップサイトである大阪リージョンでPDF署名を行う業務を継続可能とする場合は、マルチリージョンキーで構築し、大阪リージョンでは東京リージョンのプライマリキーをもとにレプリカキーを作成しておく。

KMSで作成した鍵には、一意にキーIDが付与される。マルチリージョンキーのキーIDは「mrk-」で始まる値で、プライマリキーとレプリカキーのキーIDは同じ値である。

通常の鍵の運用として、証明書の再発行の際も同じ鍵を利用するが、セキュリティ対策上の理由により、新しい鍵を再作成する運用も想定される。

KMSでは、新しい鍵の作成によりキーIDが変わっても、アプリケーションが参照するキーの名称を変更しなくて済むように、キーエイリアス名を利用することができる。

鍵の作成時にキーエイリアス名を付与しておく。新しい鍵を再作成する際には、古い鍵に付与されていたキーエイリアス名を削除し、新しい鍵に付与し直す。

##### 公開鍵証明書のファイル管理

証明書発行機関で作成した公開鍵証明書は、PDF電子署名の際に、PDFに署名データともに含めるため、アプリケーションからアクセス可能なストレージ上に配置し利用できるようにしておく必要がある。公開鍵証明書は、外部に公開して問題ない情報であることから、本システムではオブジェクトストレージ（S3）に管理することとする。

前述の通り、鍵の運用上、新しい鍵を作成するケースも考えられることから、証明書ファイルの配置先を区別できるように、事前に設定したバケット配下に、キーエイリアス名ではなく、キーIDに基づくフォルダ名で、証明書を配置しておくこととする。

本機能では、事前に設定したキーエイリアス名から、KMSのAPIを用いてキーID情報を取得し、アプリケーション起動時に公開鍵証明書が格納されたS3のバケットのフォルダを特定する。

オブジェクトストレージからの証明書ファイルの取得には「FW_J_COMMON_17 オブジェクトストレージアクセス」機能を使用する。

なお、アプリケーションが参照するキーエイリアス名の設定は「[3.2](#プロパティ環境変数)[プロパティ／環境変数](#プロパティ環境変数)」を参照のこと。

##### 証明書ファイルフォーマット

証明書ファイルのフォーマットとして以下に対応している。

なお、本機能は、署名作成の際、証明書が正しい発行元のものかどうかの検証を行ってから署名作成する。

###### デフォルトのファイルフォーマット（PKCS#7）

KMSによる鍵管理により署名付与を行う場合、通常、こちらのフォーマットを利用する。

証明書発行機関から受領する証明書ファイルのフォーマットで、署名生成に使用する証明書チェーンを保存するPKCS#7 / CMS（Cryptographic Message Syntax）（拡張子：「.p7b」）を使用する。

CyberTrust社からの証明書はPKCS#7の形式で受領する。また、本システムの証明書だけでなく、CyberTrust社の上位の証明書を含む証明書チェーンとなっている。PKCS#7内の証明書の形式としてDER、PEMの両形式に対応可能するが、PEM形式を想定する。

前述の通り、PKCS#7証明書は、オブジェクトストレージ（S3）の以下の場所に配置する。本機能はオブジェクトストレージから証明書を取得する実装とする。

- 証明書ファイル格納場所：{バケット名}/doc-sign-certs/{KMSキーID}

※バケット名、キーIDの設定は「[3.2プロパティ／環境変数](#プロパティ環境変数)」を参照すること。

###### 開発時のファイルフォーマット（PEM形式）

KMSによる鍵管理により署名付与を行う場合、CSR作成ツールにより作成したテスト用の自己署名証明書を使用する場合には、PEM形式のファイルを利用する。

###### 開発時のファイルフォーマット（PKCS#12）

本機能は、PKCS#12のファイルフォーマットの証明書にも対応している。

開発時に、AWS KMSへアクセスできない環境下では、ローカルファイルシステムに配置したテスト用のPKCS#12のキーストアでも動作確認できるように、一時的にPDF電子署名の実装に切り替えた場合に使用する。

PKCS#12は署名生成に使用する秘密鍵と公開鍵証明書を保存するファイルフォーマットである。

PKCS#12は秘密鍵情報を含むためパスワードで保護される必要があるため、PKCS#12証明書ファイルのストアパスとパスワード情報を、Spring Bootのプロパティから取得できるようにする。

#### ReportSignerインタフェース

PDFファイルに電子署名を付与するためのインタフェースである。

インタフェースの実装クラスとしてキーストアの種類に応じて２つ用意しており、本番向けのAWS KMSが管理する鍵を使った実装であるAWSKmsPAdESReportSignerクラスと、開発時にAWS KMSに接続できない環境向けに利用するためのローカルファイル上のPKCS#12ファイル内に管理する鍵を使った実装であるPKCS12PAdESReportSiginerクラスを提供する。

#### PKCS12PAdESReportSiginerクラス

KMSにアクセスできない環境下でも開発、動作確認ができるように、ローカルファイル上のPKCS#12ファイル内に管理する秘密鍵を用いてPAdES署名を付与するReportSignerの実装クラスである。

「[(3)使用するPDF電子署名ライブラリ](#使用するpdf電子署名ライブラリ)」でのDSSのドキュメント及びサンプルAP実装に従い、DSSの標準機能を用いた実装である。

主な処理の流れとしては以下の通りである。

1.  署名対象のPDF帳票ファイル（Reportオブジェクト）を取得し、DSSで電子署名対象のオブジェクトとして扱うため、DSSDocumentを作成する。Reportの実体がファイルであればFileDocument、それ以外の場合はInMemoryDocumentで扱う。

2.  署名生成処理を実装するSignatureTokenConnectionインタフェースとしてPKCS#12ファイル用のPkcs12SignatureTokenクラスを利用する。

3.  PKCS#12に含まれる公開鍵証明書の有効性を確認する。

4.  Spring Bootのプロパティで定義した設定情報等をもとに電子署名に必要なパラメータをPAdESSignatureParametersに設定する。

5.  指定のハッシュアルゴリズムに基づき署名対象のハッシュ値を計算する。

6.  Pkcs12SignatureTokenクラスは、ハッシュ値をもとに署名データを生成する。

7.  PAdESServiceクラスは、生成した署名データをもとに、PDF帳票（DSSDocument）に、PAdES署名を付与する。

8.  署名を付与したPDF帳票ファイル（Reportオブジェクト）を作成し返却する。

#### AWSKmsPAdESReportSignerクラス

AWS KMSが管理する鍵を使用して、PAdES署名を付与するReportSignerの実装クラスである。

PKCS12PAdESReportSiginerクラスと同様、対象のPDFファイルに、PAdESServiceクラスのAPIを用いて電子署名を付与する一連の処理の流れは変わらない。

署名生成処理を実装するSignatureTokenConnectionインタフェースについて、DSSにはAWS KMSを使った電子署名を行うための標準実装は存在しないため、後述する鍵管理（KeyManager）インタフェースのAWS KMS実装クラス（AWSKmsKeyManager）を呼び出しKMSに接続し電子署名を生成するといったSignatureTokenConnectionインタフェースを独自に実装したクラス（AWSKmsSignatureToken）に置き換えて処理する。

主な処理の流れとしては以下の通りである。

1.  AP起動時に、KeyManagerインタフェース（AWSKmsKeyManager）を利用して、キーエイリアス名に対応するキーIDを取得し、事前に設定されたS3バケット上のキーIDに基づくフォルダ（プレフィックス）に配置された公開鍵証明書の証明書チェーンを取得する。この時に、正しい証明書かどうか以下も確認する。

    1)  証明書チェーンに含まれる各公開鍵証明書を解析し、有効性を確認する。

    2)  最初の証明書が本システムの公開鍵証明書（エンドエンティティ証明書）になるように証明書をソートする。

    3)  公開鍵証明書のオブジェクトストレージ上への配置する際のオペミス検知を目的として、KMSから取得した公開鍵とエンドエンティティ証明書に含まれる公開鍵が一致し、対応する公開鍵証明書であることを確認する。

2.  公開鍵証明書の中の署名対象のPDF帳票ファイル（Reportオブジェクト）を取得し、DSSで電子署名対象のオブジェクトとして扱うため、DSSDocumentを作成する。Reportの実体がファイルであればFileDocument、それ以外の場合はInMemoryDocumentで扱う。署名生成処理を実装するSignatureTokenConnectionインタフェースとしてKMS用のAWSKmsSignatureTokenクラスを利用する。

3.  Spring Bootのプロパティで定義した設定情報等をもとに電子署名に必要なパラメータをPAdESSignatureParametersに設定する。

4.  指定のハッシュアルゴリズムに基づき署名対象のハッシュ値を計算する。

5.  AWSKmsSignatureTokenクラスは、KeyManagerインタフェース（AWSKmsKeyManager）を用いてハッシュ値をもとに署名データを生成する。

6.  PAdESServiceクラスは、生成した署名データをもとに、PDF帳票（DSSDocument）に、PAdES署名を付与する。

<!-- -->

1.  署名を付与したPDF帳票ファイル（Reportオブジェクト）を作成し返却する。

#### SignOptionsクラス

署名共通の設定は、設定ファイル等のプロパティで管理するが、帳票個別の設定はSignOptionsクラスで行う。

SignOptionsクラスは、signメソッドを呼び出す際に引数で渡すことで、下記の署名の個別設定を実施できるようにする。

- 署名プロパティの設定

<!-- -->

- 署名理由の設定

- 署名場所の設定

#### KeyManagerインタフェース

キーストアで管理された秘密鍵を使用した署名の生成、公開鍵の取得、CSRの生成、自己署名証明書の作成等を行うための鍵管理機能を具備するためのインタフェースである。

インタフェースの実装クラスはキーストアの種類に応じて用意する必要があり、デフォルト実装として、AWS KMSをキーストアとする鍵管理の実装であるAWSKmsKeyManagerクラスを提供する。

なお、PKCS#12の鍵管理はOpenSSLコマンドを使用するため不要とし、実装提供しない。

インタフェースの詳細は、「[3.1.5](#keymanagerインタフェース-1)[KeyManagerインタフェース](#keymanagerインタフェース-1)」を参照のこと。

#### AWSKmsKeyManagerクラス

KeyManagerインタフェースのデフォルト実装として、AWS KMSをキーストアとする鍵管理の実装であるAWSKmsKeyManagerクラスを提供する。

## 機能詳細

### API仕様

#### ReportCreatorアノテーション

本機能が提供する帳票アノテーションReportCreatorを付けることで、帳票ID、帳票名の指定ができる。

| アノテーション設定項目 | 説明   |
| --- | --- |
| id                     | 帳票ID |
| name                   | 帳票名 |

#### Reportインタフェース

本機能が提供する帳票インタフェースReportで、生成された帳票ファイルのバイナリデータ、帳票ファイルのサイズが取得できる。

| メソッド       | データ型    | 処理                                         |
| --- | --- | --- |
| getInputStream | InputStream | 生成された帳票ファイルのバイナリデータを返す |
| getSize        | long        | 生成された帳票ファイルのサイズを返す         |

#### AbstractJasperReportCreatorクラス

業務開発者は、本機能が提供する帳票生成基底クラスAbstractJasperReportCreatorを継承し帳票出力するReportCreatorの具象クラスを作成する。

帳票作成は、どの帳票でも同じ流れであるため、業務開発者には、帳票によって処理が異なる部分だけを以下のメソッドをオーバライドし実装する仕組みとしている。

| メソッド | 処理 |
| --- | --- |
| getMainJRXMLFile | 帳票様式ファイル(jrxmlファイル)取得処理 |
| getSubReportJRXMLFiles | サブフォーム帳票様式ファイル(jrxmlファイル)取得処理 |
| getParameters | 帳票作成に必要なパラメータ取得処理 |
| getDataSource | 帳票作成に必要なデータソース取得処理 |
| getJaperDirPath | コンパイル後の帳票様式ファイル（jasperファイル）格納ディレクトリパス取得処理 |

ReportCreatorの具象クラスを実装後、業務ロジックから以下のメソッドを呼び出し帳票生成する。

なお、帳票個別のセキュリティ設定が必要な場合は、個別設定オプション（PDFOptions）を引数で指定する。

| メソッド        | 処理         |
| --- | --- |
| createPDFReport | 帳票生成処理 |

##### AbstractJasperReportCreator.getMainJRXMLFileメソッド

オーバライドして、コンパイル対象になる帳票様式ファイル（.jrxml）パスを指定する。（abstractメソッド。オーバライド必須。）

####### 入力情報

なし。

####### 出力情報

| 論理項目名   | データ型 | 備考                                         |
| --- | --- | --- |
| ファイルパス | String   | 業務AP側指定した帳票様式ファイルパスを返す。 |

####### 処理ロジック

######## 帳票様式ファイルの返却

業務AP側でオーバライドして、コンパイル対象になる帳票様式ファイル（.jrxml）パスを返却する。

####### 例外

なし。

##### AbstractJasperReportCreator.getSubReportJRXMLFilesメソッド

サブレポートを利用する場合、オーバライドして、コンパイル対象になるサブレポート用帳票様式ファイル（.jrxml）パスを指定する。（オプション）

####### 入力情報

なし。

####### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| ファイルパスリスト | List\<String\> | 業務AP側指定した帳票様式ファイル（サブレポート）パスリストを返す。 |

####### 処理ロジック

######## 帳票様式ファイルリストの返却

業務AP側でオーバライドして、コンパイル対象になる帳票様式ファイル（サブレポート）（.jrxml）パスリストを返却する。

####### 例外

なし。

##### AbstractJasperReportCreator.getParametersメソッド

帳票様式内にパラメータを定義する場合のみオーバライドして、帳票作成に必要なパラメータを指定する。（オプション）

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 帳票情報を保持するオブジェクト | data | ジェネリクス\<T\> | 帳票情報を保持するオブジェクトを指定する |

####### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| 帳票パラメータ情報を保持するマップオブジェクト | Map\<String, Object\> | 帳票情報から取得された帳票パラメータをマップオブジェクトに設定して返却する。 |

####### 処理ロジック

######## 帳票パラメータの返却

業務AP側でオーバライドして、引数で指定した帳票情報から取得された帳票パラメータをマップオブジェクトに設定して返却する。

####### 例外

なし。

##### AbstractJasperReportCreator.getDataSourceメソッド

帳票作成に必要なデータソースを指定する。（abstractメソッド。オーバライド必須。）

JasperReportsのJRDataSourceインタフェースで返却する必要があり、本機能では、以下のデータソースに対応している。

- JavaBean（JRBeanCollectionDataSource）

- CSVファイル（JRCsvDataSource）

####### 入力情報

| 論理項目名             | 物理項目名 | データ型          | 備考                 |
| --- | --- | --- | --- |
| 帳票データオブジェクト | data       | ジェネリクス\<T\> | 帳票データを指定する |

####### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| 帳票データソースオブジェクト | JRDataSource | 帳票データを帳票データソースに設定して返却する。 |

####### 処理ロジック

######## 帳票データソースの返却

業務AP側でオーバライドして、引数で指定した帳票データを帳票データソースに設定して返却する。

####### 例外

なし。

##### AbstractJasperReportCreator.getJasperDirPathメソッド

AP起動時にコンパイルされた帳票様式ファイル（jasperファイル）が格納されるディレクトリのパスを取得する。

サブレポートの機能を利用する場合、メインの様式ファイル（jrxmlファイル）でサブレポートを参照する式で、jasperファイルの絶対パスを指定する必要があるため、メインの様式にファイルのパラメータとして引き渡す際、当該メソッドで取得された値を使用する。

####### 入力情報

なし。

####### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| Japserファイルディレクトリパス | Path | コンパイルされた帳票様式ファイル（jasperファイル）が格納されるディレクトリパス。 |

####### 処理ロジック

######## Japserファイルのパスを取得

AP起動時に作成されたJapserファイルを一時保存するディレクトリのパスを返却する。

####### 例外

なし。

##### AbstractJasperReportCreator.createPDFReportメソッド

帳票作成に必要なデータ（帳票データ）をもとに、帳票作成処理を呼び出す。

####### 入力情報

| 論理項目名             | 物理項目名 | データ型          | 備考                 |
| --- | --- | --- | --- |
| 帳票データオブジェクト | data       | ジェネリクス\<T\> | 帳票データを指定する |

####### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| 帳票オブジェクト | Report | 帳票データで生成された帳票オブジェクトを返却する。 |

####### 処理ロジック

######## 帳票PDFの生成

業務AP側で呼び出して、引数で指定した帳票データで生成された帳票のPDFバイナリデータを返却する。

####### 例外

なし。

##### AbstractJasperReportCreator.createPDFReportメソッド（個別設定オプション指定有り）

パスワードの指定や権限設定など、当該帳票個別のPDFセキュリティ設定が明示的に必要な場合に、オプション情報（PDFOptions）も指定して、帳票作成処理を呼び出す。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 帳票データオブジェクト | data | ジェネリクス\<T\> | 帳票データを指定する |
| 個別設定オプション | options | PDFOptions | パスワードなど帳票出力の個別設定を指定する |

PDFOptionsで設定できる項目を以下に示す。

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ユーザパスワード | userPassword | String | PDFを開くためのパスワード<br>（ユーザ用のパスワード） |
| 権限パスワード | ownerPassword | String | PDFの権限設定を変更するためのパスワード<br>（管理者用のパスワード） |
| 128bit暗号化 | is128bitKey | Boolean | 暗号化キーの長さ設定<br>true: 128ビットキーを使用<br>false: 40ビットキーを使用 |
| 権限拒否設定 | permissionsDenied | List&lt;PdfPermissionsEnum&gt; | PDFで拒否する操作の設定※１ |

※１　設定できる拒否オプション。

- ALL: すべての操作を拒否

- PRINTING: 印刷を拒否

- MODIFY_CONTENTS: 内容の修正を拒否

- COPY: コピーを拒否

- MODIFY_ANNOTATIONS: 注釈の修正を拒否

- FILL_IN: フォームフィールドの入力を拒否

- SCREEN_READERS: スクリーンリーダーの使用を拒否

- ASSEMBLY: ドキュメントのアセンブリを拒否

- DEGRADED_PRINTING: 低解像度印刷を拒否

####### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| 帳票オブジェクト | Report | 帳票データで生成された帳票オブジェクトを返却する。 |

####### 処理ロジック

######## 帳票PDFの生成

業務AP側で呼び出して、引数で指定した帳票データと帳票出力の個別設定で生成された帳票のPDFバイナリデータを返却する。

####### 例外

なし。

#### ReportSignerインタフェース

署名付与機能を提供するインタフェース。業務APはこのインタフェースの実装クラスで帳票PDFに署名を付与できる。

##### ReportSigner.signメソッド

ユーザパスワードで読み取り保護設定されていないPDF帳票に対して電子署名を付与する。オプション情報（SignOptions）で署名プロパティの指定ができる。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 署名対象の帳票オブジェクト | report | Report | 署名対象の帳票オブジェクトを指定する |
| 個別設定オプション | options | SignOptions | 署名理由など署名の個別設定を指定する |

SignOptionsで設定できる項目を以下に示す。

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 署名理由 | reason | String | 署名理由を設定する。<br>（オプション） |
| 署名場所 | location | String | 署名場所を設定する。<br>（オプション） |

####### 出力情報

| 論理項目名       | データ型 | 備考                                   |
| --- | --- | --- |
| 帳票オブジェクト | Report   | 署名された帳票オブジェクトを返却する。 |

####### 処理ロジック

######## PDF帳票への署名付与

業務APが引数で指定した帳票Reportオブジェクトに対して、署名を付与する。署名された帳票のPDFバイナリデータを返却する。

ReportSignerの各実装による詳細な処理ロジックは、「[2.3.8](#pkcs12padesreportsiginerクラス) [PKCS12PAdESReportSiginerクラス](#pkcs12padesreportsiginerクラス)」「[2.3.9](#awskmspadesreportsignerクラス) [AWSKmsPAdESReportSignerクラス](#awskmspadesreportsignerクラス)」を参照のこと。

####### 例外

なし。

#### KeyManagerインタフェース

キーストア（実装はAWS KMS）で管理された秘密鍵を使用した署名の生成、公開鍵の取得、CSRの生成、自己署名証明書の作成等を行うための鍵管理機能を具備するためのインタフェースである。

業務APが当該インタフェースを直接使用することはなく、署名付与機能（ReportSignerインタフェースの実装）や、CSRや自己署名証明書を生成するツール内から呼び出される。

##### KeyManager.findKeyByAliasメソッド

キーストア（KMS）で設定したキーエイリアスに対応する暗号鍵の情報（キーID等）を取得する。

####### 入力情報

| 論理項目名       | 物理項目名 | データ型 | 備考                              |
| --- | --- | --- | --- |
| キーエイリアス名 | alias      | String   | KMSに登録しているキーエイリアス名 |

####### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| 暗号鍵の情報を保持するオブジェクト | KeyInfo | キーエイリアスに対応する暗号鍵の情報を保持するオブジェクトを返却する。 |

####### 処理ロジック

######## 暗号鍵情報の取得

引数で指定したキーエイリアス名に対応するキーID等の暗号鍵情報を取得する。取得された暗号鍵情報をKeyInfoオブジェクトに設定して返却する。

####### 例外

なし。

##### KeyManager.getPublicKeyメソッド

キーストアより指定された暗号鍵の公開鍵を取得する。

####### 入力情報

| 論理項目名                         | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 暗号鍵の情報を保持するオブジェクト | keyInfo    | KeyInfo  | \-   |

####### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| 公開鍵の情報を保持するオブジェクト | PublicKey | 公開鍵の情報を保持するオブジェクトを返却する。 |

####### 処理ロジック

######## 公開鍵情報の取得

引数で指定した暗号鍵情報で、KMSから公開鍵情報を取得する。取得された公開鍵情報をPublicKeyオブジェクトに設定して返却する。

####### 例外

なし。

##### KeyManager.createCsrメソッド

指定した暗号鍵情報に対応する公開鍵に対して、CSR（証明書署名要求）を作成する。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 暗号鍵の情報を保持するオブジェクト | keyInfo | KeyInfo | - |
| CSRサブジェクト情報 | subject | String | DN例：<br>“CN=Sample Organizations, O= Sample Organizations, L=Chiyoda-ku, ST=Tokyo, C=JP” |

####### 出力情報

| 論理項目名                                 | データ型                  | 備考 |
| --- | --- | --- |
| 証明書署名要求の情報を保持するオブジェクト | CertificateSigningRequest | \-   |

####### 処理ロジック

######## 公開鍵の取得

引数で指定した暗号鍵情報をもとに、getPublicKeyメソッドにより公開鍵を取得する。

######## CSR（証明書署名要求）作成

取得した公開鍵と引数指定したCSRサブジェクト情報をもとに、CSR情報を保持するCertificateSigningRequestオブジェクトを作成して返却する。

なお、CSRの作成に必要な署名は、暗号鍵情報オブジェクトKeyInfoで指定したキーストア（KMS）中の秘密鍵を用いて生成する。

####### 例外

なし。

##### KeyManager.createSelfSignedCertificateメソッド

CSR（証明書署名要求）を使ってテスト用に自己署名証明書を作成する。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 証明書署名要求の情報を保持するオブジェクト | csr | CertificateSigningRequest | \- |
| 暗号鍵の情報を保持するオブジェクト | keyInfo | KeyInfo | \- |

####### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| 自己署名証明書の情報を保持するオブジェクト | Certificate | 自己署名証明書の情報を保持するオブジェクトを返却する。 |

####### 処理ロジック

######## 自己署名証明書の作成

引数で指定したCSR(証明書署名要求)を、自己署名証明書情報を保持するオブジェクトCertificateを作成して返却する。

なお、自己署名は、暗号鍵情報オブジェクトKeyInfoで指定したキーストア（KMS）中の秘密鍵を用いて生成する。

####### 例外

なし。

##### KeyManager.saveSelfSignedCertificateToObjectStorageメソッド

オブジェクトストレージに自己署名証明書を保存する。

####### 入力情報

| 論理項目名                                 | 物理項目名  | データ型    | 備考 |
| --- | --- | --- | --- |
| 自己署名証明書の情報を保持するオブジェクト | certificate | Certificate | \-   |
| 暗号鍵の情報を保持するオブジェクト         | keyInfo     | KeyInfo     | \-   |

####### 出力情報

なし。

####### 処理ロジック

######## オブジェクトストレージに自己署名証明書の保存

引数で指定した自己署名証明書情報を保持するオブジェクトCertificateをもとにPEM形式のファイルを生成し、事前に指定したオブジェクトストレージ（S3）のバケット上の、暗号鍵情報オブジェクトKeyInfoに含まれるキーIDに基づくフォルダ（プレフィックス）にPEMファイルを保存する。

####### 例外

なし。

##### KeyManager.getSelfSignedCertificatesFromObjectStorageメソッド

オブジェクトストレージに保存されたテスト用の自己署名証明書を取得する。

####### 入力情報

| 論理項目名                         | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 暗号鍵の情報を保持するオブジェクト | keyInfo    | KeyInfo  | \-   |

####### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| 証明書の情報を保持するオブジェクトリスト | List\<Certificate\> | 自己署名証明書の情報を保持するオブジェクトリストを返却する。 |

####### 処理ロジック

######## 自己署名証明書の取得

事前に指定したオブジェクトストレージ（S3）のバケット上のある、引数で指定された暗号鍵情報オブジェクトKeyInfoに含まれるキーIDに基づくフォルダ（プレフィックス）から自己署名証明書ファイルを取得する。

取得された自己署名証明書ファイルから証明書情報を取得して証明書情報を保持するオブジェクトリストに設定して返却する。

証明書のファイル形式は、PKCS#7、PKCS#12、PEM形式に対応している。

####### 例外

なし。

##### KeyManager.getCertificatesFromObjectStorageメソッド

オブジェクトストレージに保存された本番向けの証明書を取得する。

####### 入力情報

| 論理項目名                         | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 暗号鍵の情報を保持するオブジェクト | keyInfo    | KeyInfo  | \-   |

####### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| 証明書の情報を保持するオブジェクトリスト | List\<Certificate\> | 証明書の情報を保持するオブジェクトリストを返却する。 |

####### 処理ロジック

######## 証明書情報の取得

事前に指定したオブジェクトストレージ（S3）のバケット上のある、引数で指定された暗号鍵情報オブジェクトKeyInfoに含まれるキーIDに基づくフォルダ（プレフィックス）から証明書ファイルを取得する。

取得された証明書ファイルから証明書情報を取得して証明書情報を保持するオブジェクトリストに設定して返却する。

証明書のファイル形式は、PKCS#7、PKCS#12、PEM形式に対応している。

####### 例外

なし。

##### KeyManager.createSignatureFromDigestメソッド

メッセージダイジェスト（ハッシュ）データをもとに、キーストア上の秘密鍵を用いて署名を作成する。

署名対象データをハッシュ済の場合に使用する。

####### 入力情報

| 論理項目名                                         | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 署名対象のメッセージダイジェスト（ハッシュ）データ | digestData | byte\[\] | \-   |
| 暗号鍵の情報を保持するオブジェクト                 | keyInfo    | KeyInfo  | \-   |

####### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| 署名情報を保持するオブジェクト | Signature | 署名情報を保持するオブジェクトを返却する。 |

####### 処理ロジック

######## 署名の作成

引数で指定した署名対象のメッセージダイジェスト（ハッシュ）データに対して、暗号鍵情報オブジェクトKeyInfoのキーIDに対応する暗号鍵を指定してキーストア（KMS）へ署名作成を依頼する。

####### 例外

なし。

##### KeyManager.createSignatureFromRawメソッド

署名対象データをもとに、キーストア上の秘密鍵を用いて電子署名を作成する。

署名対象データをハッシュ化していない生データに署名する場合に使用する。

[キーストアのデフォルト実装（AWS KMS）の場合、署名APIの仕様上](https://docs.aws.amazon.com/kms/latest/APIReference/API_Sign.html)、4096バイトまでしか対象データを渡せないので、4096バイトを超える場合は本メソッドを使用せず、予め証明対象データをハッシュ化し、createSignatureFromDigestメソッドを用いて署名すること。

####### 入力情報

| 論理項目名                         | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 署名対象データ                     | data       | byte\[\] | \-   |
| 暗号鍵の情報を保持するオブジェクト | keyInfo    | KeyInfo  | \-   |

####### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| 暗号鍵の情報を保持するオブジェクト | KeyInfo | 暗号鍵の情報を保持するオブジェクトを返却する。 |

####### 処理ロジック

######## 署名の作成

引数で指定した署名対象データに対して、暗号鍵情報オブジェクトKeyInfoのキーIDに対応する暗号鍵を指定してキーストア（KMS）へ署名作成を依頼する。

作成された署名情報をSignatureオブジェクトに設定して返却する。

####### 例外

なし。

#### KeyInfoクラス

本機能が提供する暗号鍵の情報を保持するクラスKeyInfoで、キーストア（KMS）から取得した暗号鍵情報を保持できる。

| 論理項目名     | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| キーID         | keyId      | String   | \-   |
| キーの作成状態 | state      | String   | \-   |

#### Signatureクラス

本機能が提供する署名情報を保持するクラスSignatureで、作成した署名情報を保持できる。

| 論理項目名               | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 署名情報のバイナリデータ | value      | byte\[\] | \-   |

#### Certificateクラス

本機能が提供する公開鍵証明書を表すためのクラスで、証明書情報の取得や指定した形式でのエクスポートができる。

| 論理項目名                            | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| DER形式でエンコードされた証明書データ | der        | byte\[\] | \-   |

| メソッド | 処理 |
| --- | --- |
| getX509Certificate | X509Certificateオブジェクトを取得する。 |
| exportPemTo(String filePath) | PEM形式でCERTIFICATEデータをファイルにエクスポートする。 |
| exportPemTo(Writer writer) | PEM形式でCERTIFICATEデータを指定されたWriterにエクスポートする。 |
| exportPKCS12To | PFX形式でCERTIFICATEデータをファイルにエクスポートする。 |

#### CertificateSigningRequestクラス

本機能が提供する証明書署名要求（CSR:Certificate Signing Request）データを表すクラスCertificateSigningRequestで、証明書署名要求情報の取得や指定した形式でのエクスポートができる。

| 論理項目名                         | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| DER形式でエンコードされたCSRデータ | der        | byte\[\] | \-   |

| メソッド | 処理 |
| --- | --- |
| exportPemTo(String filePath) | PEM形式でCSRデータをファイルにエクスポートする。 |
| exportPemTo(Writer writer) | PEM形式でCSRデータを指定されたWriterにエクスポートする。 |

### プロパティ／環境変数

#### 帳票出力機能（reportsパッケージ）の設定

以下いずれか2つの設定方法で、全帳票に共通の設定を行うことができる。

##### Spring Bootのプロパティ管理の設定

Spring Bootの仕組みの中でできる本機能独自の設定方法である。以下の特徴がある。

- 独自の仕組みのため、本システムでよく使う設定のみにプロパティが限定される。

- 同じ設定に関しては、後述のjasperreports.propertiesの設定よりも優先される。

- 通常は、application.ymlで設定するが、Spring Bootのプロパティ管理の「プロファイル」の仕組みにより、動作環境に応じて設定ファイルを切り替えたり、OS環境変数、SSMパラメータストア等で設定内容を上書きしたりすることができる。

- Spring Bootの仕組みで動作するため、IDEを使った製造時、設定ファイル修正後にSpring DevToolsによる自動再起動で設定変更が反映される。

application.ymlで設定できるプロパティを以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| yysk.report.jasper-file-tmpdir | \- | ディレクトリ名 | jasper | コンパイル済の帳票様式を保存するデフォルトの一時ディレクトリ名 |
| yysk.report.128bit-key | \- | true/false | true | 128bit暗号化する場合はtrue |
| yysk.report.pdf-permission-denied | \- | 拒否オプション | すべて許可 | 暗号化設定されたPDFの場合の共通の権限拒否設定※1 |

※１　設定できる拒否オプション。複数指定する場合は「\|」で区切る。

- ALL: すべての操作を拒否

- PRINTING: 印刷を拒否

- MODIFY_CONTENTS: 内容の修正を拒否

- COPY: コピーを拒否

- MODIFY_ANNOTATIONS: 注釈の修正を拒否

- FILL_IN: フォームフィールドの入力を拒否

- SCREEN_READERS: スクリーンリーダーの使用を拒否

- ASSEMBLY: ドキュメントのアセンブリを拒否

- DEGRADED_PRINTING: 低解像度印刷を拒否

yysk:

report:

\# PDFの権限拒否設定

pdf-permission-denied: COPY\|PRINTING\|MODIFY_CONTENTS

\# PDFの暗号化レベル設定

128bit-key: false

application.ymlの設定例を以下に示す。

本機能は、FW_J_COMMON_16のファイルアクセス機能の利用で、帳票ファイルを一時ディレクトリに一時ファイルを生成して保存する。保存したファイルがファイルアクセス機能の利用で定期削除される。一時ファイルに関連する設定例を以下に示す。（詳細はFW_J_COMMON_16のファイルアクセス機能に参照すること。）

yysk:

file:

baseDir: /tmp/work \#事前にフォルダーを作成しておくこと

expirationMinutes: 30

delete:

cron: “\* \*/10 \* \* \* \*”

（10分毎に、作成から30分以上たったディレクトリを削除する例）

##### japerreports.propertiesでの設定

JasperReports標準のプロパティファイルである。以下の特徴がある。

- JasperReportsで設定できる項目がすべて設定できるので、きめ細やかな対応ができるのがメリット。

- 利用時の注意点として以下があるため、開発時にあまり使い勝手がよくない。このため、通常、本設定は使用しないが、どうしても、JasperReportsの設定を使用しないと回避できない場合に使用することとする。

  - Spring Bootの仕組みと関係しない。このため、動作環境に応じて設定を切り替える仕組みがないため、全て環境一律の設定しかできない。

  - 製造時、japerreports.propertiesを修正後にSpring DevToolsによる自動再起動で設定変更が反映されないので、APを再度起動する等、煩雑な運用になる。

  - ISO 8859-1形式のエンコーディングを前提としているため、UTF-8形式のファイルに変えてしまうと日本語が文字化消することが分かっている。このため、日本語はUnicodeエスケープが必要となる。

japserreports.propertiesで設定できる項目は、JapserReportsの標準機能により規定されている。詳細は、公式サイト[JasperReports - Configuration Reference](https://jasperreports.sourceforge.net/config.reference.html)で定義されているプロパティを参考すること。

本書では、帳票出力に関連する設定できる主な設定項目を以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト設定値 | 備考 |
| --- | --- | --- | --- | --- |
| net.sf.jasperreports.export.pdf<br>.metadata.author | - | 著者情報 | - | PDFのメタデータに設定する著者情報 |
| net.sf.jasperreports.export.pdf<br>.encrypted | - | true/false | false | PDFファイルの暗号化設定 |
| net.sf.jasperreports.export.pdf<br>.128.bit.key | - | true/false | false | 暗号化キーの長さ設定<br>true: 128ビットキーを使用<br>false: 40ビットキーを使用 |
| net.sf.jasperreports.export.pdf<br>.user.password | - | パスワード | - | PDFを開くためのパスワード<br>（ユーザ用のパスワード） |
| net.sf.jasperreports.export.pdf<br>.owner.password | - | パスワード | - | PDFの権限設定を変更するためのパスワード<br>（管理者用のパスワード） |
| net.sf.jasperreports.export.pdf<br>.permissions.allowed | - | 許可オプション | - | PDFで許可する操作の設定<br>※１、※２ |
| net.sf.jasperreports.export.pdf<br>.permissions.denied | - | 拒否オプション | - | PDFで拒否する操作の設定<br>※１、※２ |

※１　設定できる許可／拒否オプション。複数指定する場合は「\|」で区切る。

- ALL: すべての操作を許可／拒否

- PRINTING: 印刷を許可／拒否

- MODIFY_CONTENTS: 内容の修正を許可／拒否

- COPY: コピーを許可／拒否

- MODIFY_ANNOTATIONS: 注釈の修正を許可／拒否

- FILL_IN: フォームフィールドの入力を許可／拒否

- SCREEN_READERS: スクリーンリーダーの使用を許可／拒否

- ASSEMBLY: ドキュメントのアセンブリを許可／拒否

- DEGRADED_PRINTING: 低解像度印刷を許可／拒否

※２　複数の操作を制限する場合は「\|」で区切る

\# PDFの権限拒否設定

net.sf.jasperreports.export.pdf.permissions.denied=COPY\|PRINTING\|MODIFY_CONTENTS

\# PDFの暗号化レベル設定

net.sf.jasperreports.export.pdf.128.bit.key=false

・japserreports.propertiesの設定例を以下に示す。

##### 日本語フォントの設定

デフォルトのフォントでは、日本語の出力ができないため、日本語フォントを利用できるように、以下の設定をする必要がある。

なお、本システムは、フォントを一元管理にするので、以下の設定はソフトウェアフレーム側で行う。

- 日本語フォントをダウンロードする。

<!-- -->

- IPAフォントの[ダウンロードサイト](https://moji.or.jp/ipafont/ipafontdownload/)

<!-- -->

- AP側で、src/main/resources配下の任意のフォルダ（fonts）に、フォントファイル（IPAex明朝の場合はipaexm.ttf、IPAゴシックの場合はipaexg.ttf）を配置する。

- src/main/resources配下の任意のフォルダ（fonts）に、フォントを定義するファイル（fontsfamily-ipa.xml）を作成する。

\<?xml version="1.0" encoding="UTF-8"?\>

\<fontFamilies\>

\<!-- IPAex明朝 --\>

\<fontFamily name="ipaexm"\>

\<normal\>fonts/ipaexm.ttf\</normal\>

\<pdfEncoding\>Identity-H\</pdfEncoding\>

\<pdfEmbedded\>true\</pdfEmbedded\>

\</fontFamily\>

\</fontFamilies\>

fontsfamily-ipa.xml　※IPAex明朝の設定例

- src/main/resources配下に、jasperreports_extension.propertiesファイルを作成し、フォントを指定する。

net.sf.jasperreports.extension.registry.factory.fonts=net.sf.jasperreports.engine.fonts.SimpleFontExtensionsRegistryFactory

net.sf.jasperreports.extension.simple.font.families.ipafonts=fonts/fontsfamily-ipa.xml

jasperreports_extension.properties

#### 電子署名機能（digitalsignatureパッケージ）の設定

電子署名機能について、application.ymlで設定できるプロパティを以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| yysk.digitalsignature.type | 〇 | 署名タイプ | - | 署名タイプを指定する。<br /> 設定値：<br /> ・aws-kms-pades（AWS KMSを使う場合）<br>・pkcs12-pades（PKCS#12証明書を使う場合） |
| yysk.digitalsignature.application-name | - | 署名アプリ名 | yysk-app | 署名に設定できる項目 |
| yysk.digitalsignature. pkcs12.keystore-file-path | - | PKCS#12証明書のファイルパス | 空文字 | PKCS#12証明書を使う場合のみ設定 |
| yysk.digitalsignature. pkcs12.password | - | PKCS#12証明書パスワード | 空文字 | PKCS#12証明書を使う場合のみ設定 |

#### 鍵管理機能（keymanagementパッケージ）の設定

鍵管理機能について、application.ymlで設定できるプロパティを以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| yysk.keymanagement.key-factory-algorithm |  | KeyFactoryのアルゴリズム名 | EC | java.securityのKeyFactoryで指定するアルゴリズム<br>（デフォルト: EC = 楕円曲線暗号。RSAにする場合はRSASA-PSS。） |
| yysk.keymanagement.signature-algorithm | - | 署名のアルゴリズム名 | SHA256WITHECDSA | 署名アルゴリズム<br>（デフォルト： SHA256WITHECDSA = SHA-256ハッシュとECDSA署名の組み合わせ。RSAにする場合はSHA256WITHRSAANDMGF1。） |
| yysk.keymanagement.hash-algorithm | - | 署名のハッシュアルゴリズム名 | SHA256 | 署名のハッシュアルゴリズム名<br>（デフォルト：SHA256） |
| yysk.keymanagement.certs-bucket | 〇 | バケット名 | 空文字 | 証明書ファイルのオブジェクトストレージ配置先のバケット名 |
| yysk.keymanagement.certs-base-prefix | 〇 | ベースプレフィックス | certs/ | 証明書ファイルのオブジェクトストレージ配置先のベースプレフィックス |
| yysk.keymanagement.csr-file-name | 〇 | CSRファイル名 | csr.pem | CSR（証明書署名要求）のファイル名 |
| yysk.keymanagement.cert-file-name | 〇 | 証明書ファイル名 | certificate.pem | 証明書のファイル名 |
| yysk.keymanagement.self-signed-cert-file-name | - | 自己署名証明書ファイル名 | self-certificate.pem | 自己署名証明書のファイル名 |
| yysk.keymanagement.self-signed-cert-validity-days | - | 自己署名証明書の有効期限 | 365 | 自己署名証明書作成時の有効期間<br>（デフォルト：365日） |
| yysk.keymanagement.aws-kms.key-alias | 〇 | キーIDのエイリアス名 | 空文字 | KMSに登録しているキーIDのエイリアス |
| yysk.keymanagement.aws-kms.kms-signing-algorithm-spec | - | KMSの署名アルゴリズム名 | ECDSA_SHA_256 | KMSの署名アルゴリズム名<br>（デフォルト：ECDSA_SHA_256。<br>RSAにする場合はRSASSA_PSS_SHA_256。） |
| yysk.keymanagement.aws-kms.connection-timeout | - | KMSClientの接続タイムアウト値（ミリ秒） | 5000 | KMSに接続するまでの待機上限時間（ミリ秒） |

## 利用例

### 帳票様式の作成

- 業務開発者は、帳票のデザイナツールであるJaspersoft Studioを使って帳票様式をデザインし、jrxmlというXML形式のファイルを作成する。

※Jaspersoft Studioは[公式サイトからダウンロード](https://community.jaspersoft.com/download-jaspersoft/community-edition/)できる。

※Jaspersoft Studioの使い方は[公式サイトのドキュメント](https://community.jaspersoft.com/documentation/jaspersoft%C2%AE-studio/tibco-jaspersoft-studio-user-guide/v900/jss-user-_-getting-started/)を参照すること。

Jaspersoft Studioデザインイメージ![](images/FW_J_COMMON_13/image6.png)

- 通常、帳票様式ファイルは、クラスパス上に配置することとし、src/main/resourcesフォルダ配下の規定のフォルダに格納する。

例：src/main/resource/reports/＜帳票ID＞/＜帳票ファイル＞.jrxml

- 帳票様式内で定義するパラメータ名やフィールド名は、ReportCreator具象クラスから引き渡すパラメータのMapのキー名、データソースとして渡すJavaBeanやCSVのフィールド名と一致させておく必要がある。

### ReportCreator具象クラスの作成

本機能が提供する帳票生成基底クラスAbstractJasperReportCreatorを継承し帳票出力するReportCreatorの具象クラスを作成する例を、以下に示す。

#### データソースの種類にかかわらず共通の実装例

帳票の入力データソースをJavaBean（DB等から取得してビジネスロジックの結果）とするか、CSVファイルにするかによって、一部の実装が異なる。

ここでは、データソースの種類にかかわらず共通な部分の実装例を示す。

/\*\*

\* ReportCreatorの実装クラス\<br\>

\* \<p\>

\* 帳票出力のフレームワーク機能を利用して実装している

\*/

@ReportCreator(id = "R_A01_01", name = "接種請求書") // (1)

public class SampleReportCreator extends AbstractJasperReportCreator\<SampleReportRecord\> { // (2)

/\*\*

\* JRXMLファイルのパス

\*/

private static final String JRXML_FILE_PATH = "classpath:reports/samole_001/sample_report.jrxml"; // (3)

/\*\*

\* サブレポートのJRXMLファイルのパス

\*/

private static final String JRXML_FILE_PATH_SUB_1 = "classpath:reports/samole_001/samole_001_subreport.jrxml"; // (4)

// 続き

(1)@ReportCreatorアノテーションを利用して、帳票IDと帳票名を指定する。

(2)基底クラスAbstractJasperReportCreatorを継承する。

(3)帳票様式ファイルJRXMLのパスを指定する。

(4)帳票様式ファイルJRXML（サブレポート）のパスを指定する。

// 続き

/\*\*

\* 請求書（PDF）を出力する

\*

\* @param data 請求書データ

\* @return 請求書の帳票ファイルオブジェクト

\*/

public Report createSampleReport(SampleReportRecord data) {

// PDFの読み取りパスワードのオプション設定例

PDFOptions options = PDFOptions.builder() // (5)

// 読み取りパスワード

.userPassword(data.getUserPassword())

// 権限パスワード

.ownerPassword(data.getOwnerPassword())

// 特定の処理個別の暗号化レベル設定

.is128bitKey(false)

// 特定の処理個別の権限設定

.permissionsDenied(List.of(

PdfPermissionsEnum.COPY,

PdfPermissionsEnum.PRINTING,

PdfPermissionsEnum.MODIFY_CONTENTS

))

.build();

return createPDFReport(data, options);

}

(5)帳票出力メソッドを作成して、帳票作成に必要なデータを引数で受けて、基底クラス（AbstractJasperReportCreator）の帳票作成処理のメソッド（createPDFReport）を呼び出す。PDF個別設定を行う場合、PDFOptionsを利用して指定する。

サンプルの例では、PDF読込パスワード、権限パスワード、コピー・印刷・変更不可の個別設定が指定されている。

// 続き

/\*\*

\* {@inheritDoc}

\*/

@Override

protected String getMainJRXMLFile() throws FileNotFoundException { // (6)

return JRXML_FILE_PATH;

}

/\*\*

\* {@inheritDoc}

\*/

@Override

protected List\<String\> getSubReportJRXMLFiles() throws FileNotFoundException { // (7)

List\<String\> jrxmlFileList = new ArrayList\<\>();

jrxmlFileList.add(JRXML_FILE_PATH_SUB_1);

return jrxmlFileList;

}

(6)基底クラス（AbstractJasperReportCreator）のメソッドgetMainJRXMLFileをオーバライドしてコンパイル対象の帳票様式ファイルパスを指定する。

(7)基底クラス（AbstractJasperReportCreator）のメソッドgetSubReportJRXMLFilesをオーバライドしてコンパイル対象のサブレポートの帳票様式ファイルパスリストを指定する。（サブレポートが必要な場合の例）

// 続き

/\*\*

\* {@inheritDoc}

\*/

@Override

protected Map\<String, Object\> getParameters(SampleReportRecord data) { // (9)

Map\<String, Object\> parameters = new HashMap\<\>();

parameters.put("SampleReportTitle", "請 求 書（ 接 種 ）");

parameters.put("SampleReportSumNum1", 120L);

parameters.put("SampleReportSumPrice1", 150000L);

parameters.put("SampleReportCityName", " ○ ○ ");

parameters.put("SampleReportPayerName", " 役職名 ");

// サブレポートの場合に、jasperファイルの絶対パスをパラメータで渡す例

parameters.put("SampleSubReportDir", getJasperDirPath() + ”/”);

return parameters;

}

(8)基底クラス（AbstractJasperReportCreator）のメソッドgetParametersをオーバライドして帳票様式ファイルのパラメータを指定する。帳票テンプレートにパラメータを定義する場合のみ、業務AP側でgetParameterメソッドをオーバライドし引き渡される。Map\<String, Object\>インタフェースで返却し、業務AP側で帳票データをもとにMapを作成する。

※パラメータ名は帳票様式ファイルに定義されているパラメータフィールド名と一致すること。

なお、サブレポート機能を使用する場合には、メインの様式側で、サブレポートのjasperファイルの絶対パスを指定する必要があるため、パラメータを使って、jasperファイルのディレクトリを渡すようにするとよい。

#### JavaBeanを入力データソースとする場合の実装例

@Override

protected JRDataSource getDataSource(SampleReportRecord data) {

return new JRBeanCollectionDataSource(data.getItems());

}

帳票データの入力を、JavaBean（DB等から取得し値を格納したデータクラス）のCollectionを、帳票の入力データソースとする場合、JRBeanCollectionDataSourceを返却するようにする。

なお、データソースに格納するJavaBeanのプロパティ名は、Jasper Reportsの様式ファイル上のフィールド名が一致するように、実装する必要がある。

なお、CSVの各カラムと、Jasper Reportsの様式ファイル上のフィールド名の対応関係をとうるように実装する必要がある。

- 帳票の鏡部分は、Collectionの最初の行のデータのみ指定すればよい。

- 帳票の明細一覧部分は、明細の数分のCollectionのデータを繰り返し指定する。

※鏡と明細のある帳票のデータイメージ

この表の1行がJavaBeanで、繰り返しがCollectionとして見てもらえるとよい。

![](images/FW_J_COMMON_13/image7.png)

なお、帳票データの繰り返し項目がさらに入れ子になるような場合は、1行のJavaBeanにさらにCollectionデータを持つようにすればよい。（このケースは、後述のCSVファイルでは実現ができないので、JavaBeanのほうが複雑なデータ構造の帳票に対応できる）

#### CSVファイルを入力データソースとする場合の実装例

帳票データの入力を、CSVファイルを直接帳票の入力データソースとする場合、JRCsvDataSourceを返却するように実装する。

なお、CSVの各カラムと、Jasper Reportsの様式ファイル上のフィールド名の対応関係をとるように実装する必要がある。

この時、帳票特有の鏡（非繰り返しの項目部分）と明細（繰り返し項目）のデータの指定方法は以下のようにする。

- CSVファイルの1行目がフィールドを表すカラムヘッダーとするか、ヘッダーがないCSVは、下記の実装例のようにJRCsvDataSource.setColumnNamesで指定

- 帳票の鏡部分は、CSVの最初の行のデータのみ指定すればよい。

- 帳票の明細一覧部分は、明細の数の行データを繰り返し指定する。

※鏡と明細のある帳票のCSVデータイメージ（後述の実装例とは一致してないので注意）

![](images/FW_J_COMMON_13/image7.png)

なお、帳票データの繰り返し項目がさらに入れ子になるような場合はCSVファイルをデータソースとした実装は難しいので、JavaBeanでの実装を検討する。

// 続き

/\*\*

\* {@inheritDoc}

\*/

@Override

protected JRDataSource getDataSource(SampleReportRecord data) { // (1)

try {

JRCsvDataSource dataSource = new JRCsvDataSource(ResourceUtils.getFile(data.getCsvFile()));

dataSource.setUseFirstRowAsHeader(false);

Map\<String, Integer\> colMap = new HashMap\<\>();

colMap.put("SampleReportTypeA", 0);

colMap.put("SampleReportTypeB", 1);

colMap.put("SampleReportSubListStr", 2);

dataSource.setColumnNames(colMap.keySet().toArray(new String\[0\]));

return dataSource;

} catch (FileNotFoundException e) {

throw new BusinessException(e, "E_XXXXX_9001");

}

}

}

(1)基底クラス（AbstractJasperReportCreator）のメソッドgetDataSourceをオーバライドして帳票作成に必要なデータソースを指定する。業務AP側で帳票データをもとにJRDataSourceを返却するようにする。サンプルの例ではCSVファイルからデータソース（JRCsvDataSource）を作成する。

※CSVデータ以外のデータ（JavaBean）を指定する場合、データソース（JRBeanCollectionDataSource）を使用すること。

#### 帳票（PDF）に電子署名を付与する実装例

// …省略…

/\*\*

\* デジタル署名インタフェース

\*/

private final ReportSigner reportSigner; // (1)

/\*\*

\* 請求書（PDF）を出力する

\*

\* @param data 請求書データ

\* @return 請求書の帳票ファイルオブジェクト

\*/

public Report createSampleReportWithSign(SampleReportRecord data) {

// 帳票生成

Report report = createPDFReport(data, options);

// 帳票署名付与

SignOptions signOptions = SignOptions.builder().build();

return reportSigner.sign (report, signOptions); // (2)

}

// …省略…

メソッドcreatePDFReportで生成されたPDFに対して電子署名を付与する実装例を示す。

(1)デジタル署名インタフェースをDIする。

(2)メソッドcreatePDFReportで生成されたReportオブジェクトを引数としてインタフェース（ReportSigner）のメソッドsignを呼び出す。返却された署名済の帳票Reportオブジェクトを本メソッドの戻り値として返却する。

なお、本システムでは、環境ごとに以下の設定をすることを想定しており、以降に、環境ごとの電子署名の設定例を示す。

1.  利用前提

- KMSの環境が準備されていない、ローカル起動（プロファイルlocal）で、電子署名処理の動作確認する場合は、PKCS#12キーストアのファイルを使用した鍵管理とする。

- 単体テスト（プロファイルut）では、署名機能自体使用せず、ReportSignerのMockに切り替えるため考慮不要とする。

- 処理結合テスト（プロファイルit）は、プロファイルlocalと同じ考え方とする。

- クラウドの開発環境（プロファイルdev）、保守環境（プロファイルmnt）は、KMSでの鍵管理とするが、AATL対応の証明書発行機関（サイバートラスト社）からのものでない、自己署名証明書を代わりに証明書として使用することとする。

- クラウドの接続検証環境（プロファイルstg）、本番環境（プロファイルprd）は、KMSでの鍵管理として、AATL対応の証明書発行機関が発行した公開鍵証明書として使う。

2.  設定内容

電子署名のアルゴリズムに関する設定は、アルゴリズムの変更が入らない限り、通常、ソフトウェアフレームワーク機能のデフォルト値のままでよい。利用前提に基づくと、通常、以下を設定することとなる。

- yysk.digitalsignature.typeプロパティ

  - プロファイルlocalは「pkcs12-pades」

  - クラウドでの各環境（プロファイルdev/stg/mnt/prd）は、「aws-kms-pades」

- yysk.digitalsignature. pkcs12.keystore-file-path、yysk.digitalsignature. pkcs12.passwordプロパティ

  - プロファイルlocalの場合のみ、opensslコマンドで、ダミーのPKC#12のキーストアファイルを作成しておき、そのファイルパスやパスワードを設定する。

- yysk.keymanagement.certs-bucketプロパティ

  - クラウドでの各環境（プロファイルdev/stg/mnt/prd）での設定が必要となる。

  - 証明書の配置先のS3バケット名を設定する。

  - この例では、「yysk-{プロファイル名}-s3-apne1-common」とする。

- yysk.keymanagement.certs-base-prefixプロパティ

  - 証明書の配置先のS3のディレクトリ（プレフィックス名）を指定する。

  - この例では、「doc-sign-certs」とする。

- yysk.keymanagement.cert-file-nameプロパティ

  - クラウドの開発環境、保守環境（プロファイルdev/mnt）の場合は、KMSの鍵から作った自己署名証明書のファイル名を指定する。

  - クラウドの接続検証環境、本番環境（プロファイルstg/prd）は、AATL対応の証明書発行機関からの受領した公開鍵証明書のファイル名を指定する。

  - 証明書の有効期間の経過に基づき、再発行運用が発生する。ファイル名が都度変更になるため、SSMパラメータストアで管理することとする。

    - 例）

      - プロファイルstg： 202511262000086_5000027.p7b

      - プロファイルprd： 202511262000085_5000026.p7b

- yysk.keymanagement.aws-kms.key-aliasプロパティ

  - システム基盤でKMSの鍵作成時にしていたキーエイリアス名（”alias/”は除く）を設定する。

    - この例では「yysk/{プロファイル名}/doc-sign」とする。

3.  設定例

yysk:

\# 電子署名機能の設定

digitalsignature:

\# 署名タイプ

type: pkcs12-pades

pkcs12:

\# PKCS#12のキーストアファイル名

keystore-file-path: certs/keystore.p12

\# PKCS#12のキーストアパスワード

password: password123

ローカル（P12キーストア）の設定例を以下に示す。

- KMSの設定例（環境ごとで設定、以下は、本番環境prdの例）

yysk:

\# 鍵管理機能の設定

keymanagement:

\# 証明書の格納先

certs-bucket: yysk-prd-s3-apne1-common

certs-base-prefix: doc-sign-certs/

\# 証明書ファイル名（dev、mntは自己署名証明書のファイル名、stg、prdは、証明書発行機関SSMパラメータストアから取得。

cert-file-name: \${cert-file-name-from-ssm:self-certificate.pem}

\# KMSの設定

aws-kms:

\# キーエイリアス

key-alias: yysk/prd/doc-sign

\# 電子署名機能の設定

digitalsignature:

\# 署名タイプ

type: aws-kms-pades

yysk:

keymanagement:

…

key-factory-algorithm: RSASSA-PSS

signature-algorithm: SHA256WITHRSAANDMGF1

aws-kms:

kms-signing-algorithm-spec: RSASSA_PSS_SHA_256

・・・

なお、将来的に署名の暗号化アルゴリズムを変更する場合には、APはアルゴリズムに関する設定を追記するだけで対応できる。以下は、暗号化アルゴリズムをRSAに変えて、署名アルゴリズムをRSASA-PSS、ハッシュアルゴリズムをSHA256にした例である。

## その他

### システム基盤とのインタフェース

#### Spring Bootの実行可能jar起動時の注意事項

本機能を使っているAPを起動する際に、Jasper Reportsのライブラリにてjrxmlファイルのコンパイルが行われる。通常、Spring Bootの場合は、実行可能Jarの形式で起動するが、実行可能Jarのまま起動すると、Jasper Reportsのライブラリをクラスパスから解決できず、JRExceptionエラーが発生する。

回避策として、Spring Bootの効率的な起動方法としても知られている、実行可能jarを解凍したものをjavaコマンド実行する方法でAP起動することでクラスパスの解決が行われ、正常に起動できる。詳細は下記Spring Bootのリファレンスを参照のこと。

[Spring Bootのリファレンス](https://spring.pleiades.io/spring-boot/reference/packaging/efficient.html)

そのため、業務APのDockerfileでの実行可能jarの解凍後、AP起動する処理が必要となる。

\# 実行可能Jarをextractフォルダに解凍

java **-Djarmode=tools -jar** \<実行可能Jarファイル名\>.jar **extract --destination extract**

\# 解凍したJarの実行

java -jar extact**/**\<元の実行可能Jarファイル名\>.jar

（コマンド例）

\# 実行可能Jarの解凍

RUN java **-Djarmode=tools -jar** app.jar **extract --destination extract**

\# 解凍したJarの実行

CMD \[ “-jar”, “extract**/**app.jar” \]

（Dockerfileの例）

#### CSR生成ツール

本機能は、証明書発行機関に申請する際に必要となる証明書署名要求CSR（Certificate Signing Request）ファイルの作成ツールを提供する。

CSR生成ツールは、Spring Bootで作成されたコマンドラインアプリケーションである。

このツールは、証明書署名要求CSR（Certificate Signing Request）及びテスト用の自己署名証明書を生成するために使用される。

生成されたCSRは、以下の用途で利用できる。

- 証明書発行機関（CA）への提出

生成されたCSRを証明書発行機関（CA）に提出することで、正式な証明書を発行してもらうことができる。

生成されたCSR、テスト用の自己署名証明書ファイルは、ツールのフォルダ内に保存される。

##### CSR生成ツールの実行環境

- OS: Windows

- Java 21

- 下記のAWSサービスのアクセス権限が必要

  - KMS (AWS Key Management Service)

##### CSR生成ツールの構成

\- CSR-Generation-Tool

\- csr_generation_tool_dev.bat

\- ツール実行用バッチファイル（開発、保守環境用）

\- csr_generation_tool_prd.bat

\- ツール実行用バッチファイル（本番、接続検証環境用）

\- yysk-tool-csr-0.0.1-RELEASE.jar

\- ツールの実行Jarファイル

\- tool.properties

\- ツールの設定ファイル

\- README.md

\- このドキュメント

\- certs（自動生成）

\- (生成されたCSRと自己署名証明書が保存されるフォルダ、変更可能)

\- {KMSキーID}

\- (KMSキーIDのフォルダ、KMSキーID毎にフォルダが生成される)

\- CSRファイル(csr.pem)

\- (生成されたCSRファイル)

\- 自己署名証明書ファイル(self-certificate.pem)

\- (生成された自己署名証明書ファイル)

\- logs（自動生成）

\- (ツールの実行ログが保存されるフォルダ)

##### CSR生成ツールの実行方法

###### 実行前の準備

CSR生成ツールは、AWSリソースにアクセスするため、実行端末がAWSのリソースではない場合、AWS CLIの設定が必要。

以下の手順で、対象環境（AWSアカウント）でのIAMユーザに対する設定を実施する。

- AWS CLIをインストールしていない場合は、公式ドキュメントを参考にインストールする。

- ターミナルで「aws configure」のコマンドを実行し、対象環境のIAMユーザに対応するアクセスキーID、シークレットアクセスキー、リージョンを設定する。

※設定内容は、端末の「.aws」フォルダ内の「credentials」および「config」ファイルに保存されている。

###### ツールの実行

対象環境の任意の場所に配置したツールフォルダにアクセスして、環境に該当するバッチファイルを実行する。

- csr_generation_tool_dev.bat

ツール実行用バッチファイル（開発、保守環境用）

- csr_generation_tool_prd.bat

ツール実行用バッチファイル（本番、接続検証環境用）

ツールの実行は、KMSに暗号化キーペアが既に作成され、キーIDのエイリアスが登録されているは前題とする。

- KMSのキーIDのエイリアスの設定

  - キーIDのエイリアスの指定はツール内部設定ファイルの「application-{env}.yml」で設定する。環境ごとにキーエイリアス名が異なるため、各環境用の「application-xxx.yml」（例： 「application-dev.yml」、「application-prd.yml」）に設定する。

  - デフォルトの設定

開発・保守環境の設定：yysk.keymanagement.kms.key-alias: **yysk/dev/doc-sign**

接検・本番環境の設定：yysk.keymanagement.kms.key-alias: **yysk/prd/doc-sign**

※詳細はツールの設定を参照

処理内容として、下記の処理が行われる。

- キーIDのエイリアスからKMSキーID、公開鍵情報の取得

- ツールのフォルダにCSR(Certificate Signing Request)の生成

- ツールのフォルダにテスト用自己署名証明書の生成

- ツール実行ログの出力

##### CSR生成ツールの設定

CSR生成ツールでは以下の2つの設定ファイルがある。

- tool.properties

ツール実行時に必要となるCSRサブジェクト情報の設定を行う。

- application.yml

ツール自体の設定を行う。

このファイルを編集した場合は、再ビルドが必要となる。また、各環境向けに「application-{env}.yml」も用意されている。

以下に、外部設定ファイルの「tool.properties」の主要な設定項目を示す。

\# CSR、証明書を生成するためのサブジェクト情報の設定例（必須）

yysk.keymanagement.csr.subject=CN=www.example.co.jp, O=Example Corp, L=Minato Ctiy, ST=Tokyo, C=JP

\# CSR、証明書を生成するための保存先ディレクトリの設定例（任意、デフォルト：certs/）

yysk.keymanagement.csr.local.dir=certs/

yysk:

keymanagement:

aws-kms:

\# キーエイリアス

key-alias: **yysk/dev/doc-sign**

※ツール内部設定ファイルの「application-{env}.yml」の主要な設定項目を示す。

（開発環境の場合、application-dev.yml）

#### KMSキー、署名証明書の管理

##### KMSキーの管理

本機能を利用する際は、システム基盤にて署名に使用するAWS KMSで暗号鍵を事前に作成しておくこと。

KMSキーの設定

- キーのタイプ：非対称

- キーの仕様：ECC_NIST_P256

- 署名アルゴリズム：ECDSA_SHA_256

- キーの使用法：署名および検証（SIGN_VERIFY）

- キーエイリアス（※1）

yysk/dev/doc-sign（開発環境）

yysk/prd/doc-sign（接続・検証環境）

- マルチリージョンキー： true（※2）

（※1）CloudFormationやAWS SDK等ではプレフィックス「alias/」を付与する。

（※2）マルチリージョンキーとする場合には、別途、大阪リージョンへレプリカキーを作成する。

##### 署名証明書の管理

本機能を使用する場合は、あらかじめ署名に使用する公開鍵証明書をオブジェクトストレージの指定のバケット、フォルダに格納しておくこと。

証明書の申請は「CSR生成ツール」で生成されたCSRを使って、証明書発行機関（認証局）に申請を行い、受領した証明書を以下の格納先に手動で配置する運用とする。

公開鍵証明書の格納先

- S3のバケット：

yysk-dev-s3-apne1-common（開発環境）

yysk-prd-s3-apne1-common（接続・検証環境）

- フォルダ（プレフィックス）

doc-sign-certs/｛キーID｝/

　　※KMSで作成した暗号鍵のキーID

### 利用するDBテーブル

なし。

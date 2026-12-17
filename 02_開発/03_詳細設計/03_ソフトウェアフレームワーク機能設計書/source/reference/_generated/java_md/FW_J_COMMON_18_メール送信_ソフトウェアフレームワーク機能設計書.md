# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_18：メール送信）

## 機能概要

### 概要

本機能は、メール送信の機能を提供する。

本システムでは、クラウドのメール送信サービスとしてAmazon SESを利用する。開発者には実装技術を隠蔽し、メール送信のための汎用的なAPIを提供する。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| メール送信 | SesMailClientOperator.sendMail(SendMailDto dto)メソッド | 指定された送信元メールアドレス、送信先メールアドレス、メッセージ本文などに基づいてメールを送信する。<br>戻り値として、メール送信が受け入れられた場合は、メッセージIDを返却する。 |
| メール送信（インラインテンプレート） | SesMailClientOperator.sendInlineTemplatedMail(SendMailTemplateDto dto) | インラインテンプレートを使用し、メールを送信する。インラインテンプレートにデータを埋め込んだメールが送信される。<br>戻り値として、メール送信が受け入れられた場合は、メッセージIDを返却する。 |
| 一括メール送信（インラインテンプレート）<br>【非推奨】（※3） | SesMailClientOperator.asyncSendInlineTemplatedBulkMail(SendBulkMailTemplateDto) | インラインテンプレートを使用し、メールを一括送信する。インラインテンプレートにデータを埋め込んだメールが送信される。（※1）（※2）<br>戻り値として、宛先ごとのメッセージIDと送信結果のステータスをリスト形式で返却する。 |
| メール送信（保存済テンプレート）<br>【非推奨】（※4） | SesMailClientOperator.sendTemplatedMail(SendMailTemplateDto dto) | 指定された内容をもとに保存済みテンプレートを作成し、テンプレートにデータを埋め込んだメールを送信する。<br>戻り値として、メール送信が受け入れられた場合は、メッセージIDを返却する。 |
| 一括メール送信（保存済テンプレート）<br>【非推奨】（※3）（※4） | <br>SesMailClientOperator.asyncSendBulkMail(SendBulkMailTemplateDto) | 指定された内容をもとに保存済テンプレート作成し、メールを一括送信する。<br>テンプレートにデータを埋め込んだメールを送信する。（※1）（※2）<br>戻り値として、宛先ごとのメッセージIDと送信結果のステータスをリスト形式で返却する。 |

（※1） SESの一括メール送信APIには、1回のSES APIの呼出につき、最大50件までという制限があるが、本メール送信機能の呼出時に50件を超えたとしても、内部処理で50件に分割と送信を繰り返して送信を行うため、本機能の呼出で50件の制限を意識する必要はない。しかし、上記の制限の他に、1件のメールにつき、50件の宛先（TO、CC、BCC含め）の制限があるため、これについては業務実装者が意識すること。

（※2）数万件を超えるメールを一括で送信する場合、リクエストに長時間かかる可能性がある。即時にレスポンスを返却する必要がある場合、非同期実行依頼・実行制御を利用した、非同期バッチを検討すること。

（※3）以下のメソッドでは、一括メール送信の為に内部でSESのSendBulkEmailのAPIを使用している。

現状、SESの[APIのクォータ](https://docs.aws.amazon.com/ja_jp/ses/latest/dg/quotas.html#quotas-email-general)として、SendEmail、SendRawEmail、および SendTemplatedEmailのAPI以外は1秒あたり1つのリクエストの呼び出しレートのハードリミットがある。本システムのメール送信業務の特性を踏まえると、当該メソッドを使用した処理要求が複数同時にあるとAPIがスロットリングする等、スループットが出ない恐れがあることから、商用向けの業務機能として原則非推奨とする。（運用ツール、テスト利用のみ）

・SesMailClientOperator.asyncSendInlineTemplatedBulkMail(SendBulkMailTemplateDto)

・SesMailClientOperator.asyncSendBulkMail(SendBulkMailTemplateDto)

（※4）以下のメソッドでは、実装内部でメソッドの呼び出しごとに保存済みテンプレートの作成・削除するために内部でSESのCreateEmailTemplateやDeleteEmailTemplateのAPIを使用している。

現状、SESの[APIのクォータ](https://docs.aws.amazon.com/ja_jp/ses/latest/dg/quotas.html#quotas-email-general)として、SendEmail、SendRawEmail、および SendTemplatedEmailのAPI以外は1秒あたり1つのリクエストの呼び出しレートのハードリミットがある。本システムのメール送信業務の特性を踏まえると、当該メソッドを使用した処理要求が複数同時にあるとAPIがスロットリングする等、スループットが出ない恐れがある。SESのAPIにおいて、インラインテンプレートを使用しての送信機能に対応したことから商用向けの業務機能として原則非推奨とする。（運用ツール、テスト利用のみ）

・SesMailClientOperator.sendTemplatedMail(SendMailTemplateDto dto)

・SesMailClientOperator.asyncSendBulkMail(SendBulkMailTemplateDto)

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| software.amazon.awssdk:sesv2 | SES V2 APIを利用する為のライブラリ。メール送信やテンプレート管理、一括送信が可能。 |
| org.apache.commons:commons-collections4 | Java の標準コレクションフレームワークを拡張するためのライブラリ。リストの分割に利用する。 |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

![](images/FW_J_COMMON_18/image1.png)

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| jp.or.kkh.yysk.fw.common.mail | MailClientOperator | メールクライアントを操作するためのインタフェース。 |
| jp.or.kkh.yysk.fw.common.mail | SesMailClientOperator | AWS SESのクライアントを操作するための実装クラス。 |
| jp.or.kkh.yysk.fw.common.dto | SendMailDto | メール送信に必要な情報(件名、宛先等)を受け渡すためのDTOクラス。 |
| jp.or.kkh.yysk.fw.common.dto | SendMailTemplateDto | テンプレート用のメール送信に必要な情報(件名、宛先、テンプレート)を受け渡すためのDTOクラス。 |
| jp.or.kkh.yysk.fw.common.dto.bulk | SendBulkMailTemplateDto | テンプレートを利用した一括メール送信用のDTOクラス。<br>送信先情報(SendBulkMailEntry)、送信元メールアドレス、件名、HTMLおよびテキストのテンプレート、デフォルトのテンプレートデータ等をまとめて保持する。 |
| jp.or.kkh.yysk.fw.common.dto.bulk | SendBulkMailEntry | メール送信対象の個々のエントリを表すクラス。<br>宛先、宛先ごとのテンプレートデータなど、1件分のメール送信情報を保持する。 |
| jp.or.kkh.yysk.fw.common.dto.bulk | SendBulkMailResult | 一括メール送信の結果と送信先情報を保持するクラス。 |
| jp.or.kkh.yysk.fw.common.config | MailClientConfig | 各クライアントの生成やMailClientOperatorの設定を行うコンフィグクラス。 |
| jp.or.kkh.yysk.fw.common.config | MailClientProperties | メール送信に関する設定値を保持するプロパティクラス。 |

### 実現方式

本機能は、Amazonが提供するAWS SDKのライブラリを利用し、開発者が利用しやすいようにラッピングすることで機能提供を行う。

AWS SDKについての概要は [SDK for Java SES API 2.xユーザーガイド](https://docs.aws.amazon.com/ja_jp/sdk-for-java/latest/developer-guide/java_sesv2_code_examples.html)を参照のこと。

#### メールの送信方式

Amazon SESでは、メールの送信方式として、SMTPとSES APIの2つの手段が提供されている。

本機能では、スループット向上の施策としてSES APIの利用が[AWS公式のデベロッパーガイド](https://docs.aws.amazon.com/ja_jp/ses/latest/dg/troubleshoot-throughput-problems.html)で推奨されていることに加え、テンプレートや一括送信の機能が利用できることから、SES APIを採用する。

#### メールテンプレート

Amazon SESでは、テンプレートを使用したメール送信に対応している。

テンプレートの指定方法として、SESに事前に登録したテンプレートを使用する「保存済みテンプレート」とメール送信時にテンプレートを直接指定する「インラインテンプレート」が提供されている。詳細は[AWS公式のデベロッパーガイド](https://docs.aws.amazon.com/ja_jp/ses/latest/dg/send-personalized-email-api.html)を参照のこと。

- 保存済みテンプレート

この方法では、事前にSESに登録されたテンプレートを指定し、テンプレートデータを埋め込むことでカスタマイズされたメールを送信することが可能である。

以下に、保存済みテンプレートを使ったメール送信処理の流れについて示す。

1.  【業務処理】業務実装側で、RDBのテーブルからテンプレートを取得する

2.  【本機能処理】業務実装からテンプレートを文字列で受け取り、ユニークなテンプレート名を付与し、SESにテンプレートを登録する

3.  【本機能処理】SESに登録したテンプレートを指定し、メールを送信する

4.  【本機能処理】メールの送信後、SESに登録したテンプレートを削除する

なお、本システムでは、保存済みテンプレートを使用する場合、テンプレート原本をRDBのテーブルで管理する方針から、事前にSESをテンプレート保存し管理はせず、都度、RDBから取得したテンプレートをSESに登録し、メール送信後のタイミングでテンプレートの削除を行う利用方法としている。このため、前述の通り、メール送信処理要求時に都度、保存済テンプレートの作成する場合に、頻繁にメール処理要求がある業務特性の場合には、APIのクォータのハードリミットの問題から、テンプレート作成・削除に関するAPIがスロットリングする可能性がある等、スループットが出ない恐れがある。

- インラインテンプレート

インラインテンプレートは、SESのテンプレートリソースを管理する必要がなく、アプリケーションロジックでインラインテンプレートと変数 (プレースホルダー) を含むテンプレートデータを埋め込むことでカスタマイズされたメールを送信することが可能である。

SESのメール送信APIでもインラインテンプレートを使用することができるようになった。

以下にインラインテンプレートを使ったメール送信処理の流れについて示す。

1.  【業務処理】業務実装側で、RDBのテーブルからテンプレートを取得する

2.  【本機能処理】SESに、インラインテンプレートコンテンツを指定しメールを送信する

#### テンプレートデータの形式

テンプレートに埋め込むテンプレートデータは、[Template.Bulder#templateData(String templateData)](https://sdk.amazonaws.com/java/api/latest/software/amazon/awssdk/services/sesv2/model/Template.Builder.html#templateData(java.lang.String))で設定する。

一括送信の場合のテンプレートデータは、[ReplacementTemplate.Builder#replacementTemplateData(String templateData)](https://sdk.amazonaws.com/java/api/latest/software/amazon/awssdk/services/sesv2/model/ReplacementTemplate.Builder.html#replacementTemplateData(java.lang.String))で設定する。

これらのテンプレートデータはJSON形式の文字列を設定する必要がある。

その為、ObjectMapperを用いて、JavaBeanをJSON形式の文字列に変換して設定することとする。

メールテンプレートとテンプレートデータの形式について以下に示す。

Subject: "こんにちは、{{name}}さん！",

Text: " {{name}}さん、\r\nあなたの好きな動物は{{favoriteanimal}}です。",

Html: "\<h1\>こんにちは{{name}}さん！\</h1\>\<p\>あなたの好きな動物は {{favoriteanimal}}です。\</p\>"

メールテンプレート

※Textにはプレーンテキストメール、HtmlにはHTMLメール（リッチフォーマット対応）のメール文章を記載する。両方の本文（TextとHtml）を指定した場合、受信者の環境に応じて適切な形式で表示される。

```
{
\\name\\: \\太郎\\,
\\favoriteanimal\\: \\猫\\
}
```

テンプレートデータ

#### 一括送信

SES APIでは、メールを一括送信するためのAPIが提供されている。

SES APIの仕様として、メールの一括送信を行う際には、必ずテンプレートを指定する必要がある。

テンプレートは「[2.3.2](#メールテンプレート)[メールテンプレート](#メールテンプレート)」に記載した方法と同様の方法で指定する。

一括送信には、[SesV2Client#sendBulkEmail](https://sdk.amazonaws.com/java/api/latest/software/amazon/awssdk/services/sesv2/SesV2Client.html#sendBulkEmail(software.amazon.awssdk.services.sesv2.model.SendBulkEmailRequest))を使用する。

[SesV2Client#sendBulkEmail](https://sdk.amazonaws.com/java/api/latest/software/amazon/awssdk/services/sesv2/SesV2Client.html#sendBulkEmail(software.amazon.awssdk.services.sesv2.model.SendBulkEmailRequest))の仕様として、一括送信できるメールの件数には最大50件の制約がある。その為、50件以上の一括送信依頼を受けた際は、内部的に50件ごとに分割し、送信する。

また、前述の通り、頻繁に一括メール処理要求がある業務特性の場合には、一括送信のAPIのクォータのハードリミットの問題から、スロットリングする可能性がある等、スループットが出ない恐れがある。

このことから、本システムの業務特性上、インラインテンプレートの1件送信のAPIが最も適していると考えられる。

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

##### SendMailDto

メール情報を格納するためのDTOクラス。テンプレートを使用せず1件ずつメールを送信する際に使用する。

本クラスはSesMailClientOperatorのメール送信機能の引数として使用する。

| 論理項目名 | 物理項目名 | データ型 | Null可否 | 備考 |
| --- | --- | --- | --- | --- |
| 送信元メールアドレス | fromAddress | String | 不可 | 送信元として指定するメールアドレス。 |
| 送信先メールアドレスリスト | toAddresses | List&lt;String&gt; | 不可 | 送信先として指定するメールアドレスのリスト。<br>複数件指定可。※1 |
| CCメールアドレスリスト | ccAddresses | List&lt;String&gt; | 可 | CCとして指定するメールアドレスのリスト。<br>複数件指定可。※1 |
| BCCメールアドレスリスト | bccAddresses | List&lt;String&gt; | 可 | BCCとして指定するメールアドレスのリスト。<br>複数件指定可。※1 |
| 件名 | subject | String | 不可 | メールの件名。 |
| 本文(HTML) | bodyHtml | String | 可 | HTMLをサポートするメールクライアント用のメール本文。※2 |
| 本文(TEXT) | bodyText | String | 可 | HTMLをサポートしないメールクライアント用のメール本文。※2 |
| 設定セット名 | configurationSetName | String | 可 | SESの設定セットを設定する。通常、システム基盤の設定値をSSMパラメータストアから取得しセットする。 |

※1: 1通のメッセージにつき、TO、CC、BCCに指定できる宛先の合計は最大50件まで。詳細は公式ドキュメントの[SESの送信クォータ](https://docs.aws.amazon.com/ja_jp/ses/latest/dg/quotas.html)を参照のこと。

※2: メール形式はHTMLとTEXTどちらを指定すること（フレームワーク側はどちらも設定しない場合、システム例外をスローする）。

##### SendMailTemplateDto

メール情報を格納するためのDTOクラス。テンプレートを指定し、1件ずつメールを送信する際に使用する。

本クラスは、SesMailClientOperatorのメール送信（テンプレート指定）機能の引数として使用する。

| 論理項目名 | 物理項目名 | データ型 | Null可否 | 備考 |
| --- | --- | --- | --- | --- |
| 送信元メールアドレス | fromAddress | String | 不可 | 送信元として指定するメールアドレス。 |
| 送信先メールアドレスリスト | toAddresses | List&lt;String&gt; | 不可 | 送信先として指定するメールアドレスのリスト。<br>複数件指定可。※1 |
| CCメールアドレスリスト | ccAddresses | List&lt;String&gt; | 可 | CCとして指定するメールアドレスのリスト。<br>複数件指定可。※1 |
| BCCメールアドレスリスト | bccAddresses | List&lt;String&gt; | 可 | BCCとして指定するメールアドレスのリスト。<br>複数件指定可。※1 |
| 件名 | subject | String | 不可 | メールの件名。 |
| テンプレート (HTML) | templateHtml | String | 可 | テンプレートデータの形式 |
| テンプレート(TEXT) | templateText | String | 可 | テンプレートデータの形式 |
| テンプレートデータ | templateData | Object | 不可 | テンプレートに埋め込むデータのJavaBeanを指定する。 |
| 設定セット名 | configurationSetName | String | 可 | SESの設定セットを設定する。通常、システム基盤の設定値をSSMパラメータストアから取得しセットする。 |

※1: 1通のメッセージにつき、TO、CC、BCCに指定できる宛先の合計は最大50件まで。詳細は公式ドキュメントの[SESの送信クォータ](https://docs.aws.amazon.com/ja_jp/ses/latest/dg/quotas.html)を参照のこと。

※2: メール形式はHTMLとTEXTどちらを指定すること（フレームワーク側はどちらも設定しない場合、システム例外をスローする）。

##### SendBulkMailTemplateDto

メール情報を格納するためのDTOクラス。テンプレートを指定し、複数件のメールを一括で送信する際に使用する。

本クラスは、SesMailClientOperatorの一括メール送信（テンプレート指定）機能の引数として使用する。

| 論理項目名 | 物理項目名 | データ型 | Null可否 | 備考 |
| --- | --- | --- | --- | --- |
| 一括送信メールリスト | sendBulkMailEntries | List&lt;SendBulkMailEntry&gt; | 不可 | 一括送信するメールの情報をリストで指定する。各エントリには、宛先(TO、CC、BCC)、個別のテンプレートデータを指定する。 |
| 送信元メールアドレス | fromAddress | String | 不可 | 送信元として指定するメールアドレス。 |
| 件名 | subject | String | 不可 | メールの件名。 |
| テンプレート (HTML) | templateHtml | String | 可 | テンプレートデータの形式 |
| テンプレート(TEXT) | templateText | String | 可 | テンプレートデータの形式 |
| デフォルトテンプレートデータ | defaultTemplateData | Object | 不可 | テンプレートに埋め込むデータのJavaBeanを指定する。<br>個別にテンプレートデータが指定されなかった場合、デフォルトテンプレートデータを利用する。 |
| 設定セット名 | configurationSetName | String | 可 | SESの設定セットを設定する。通常、システム基盤の設定値をSSMパラメータストアから取得しセットする。 |

※1: メール形式はHTMLとTEXTどちらを指定すること（フレームワーク側はどちらも設定しない場合、システム例外をスローする）。

##### SendBulkMailEntry

一括送信対象の個々のメールエントリを表すクラス。

各メールエントリをリストにまとめ、SendBulkMailTemplateDtoにセットする。

| 論理項目名 | 物理項目名 | データ型 | Null可否 | 備考 |
| --- | --- | --- | --- | --- |
| 送信先メールアドレスリスト | toAddresses | List&lt;String&gt; | 不可 | 送信先として指定するメールアドレスのリスト。<br>複数件指定可。※1 |
| CCメールアドレスリスト | ccAddresses | List&lt;String&gt; | 可 | CCとして指定するメールアドレスのリスト。<br>複数件指定可。※1 |
| BCCメールアドレスリスト | bccAddresses | List&lt;String&gt; | 可 | BCCとして指定するメールアドレスのリスト。<br>複数件指定可。※1 |
| テンプレートデータ | templateData | Object | 可 | テンプレートに埋め込むデータのJavaBeanを指定する。 |

##### SendBulkMailResult

一括メール送信の結果を保持するクラス。

送信対象のメールエントリのリストと、それに対応する、メッセージIDおよび送信ステータスを含む送信結果を保持する。

| 論理項目名 | 物理項目名 | データ型 | Null可否 | 備考 |
| --- | --- | --- | --- | --- |
| 送信対象メールリスト | sentEntries | List\<SendBulkMailEntry\> | 不可 | 一括送信のメールエントリを格納する。最大50件のエントリを格納する。 |
| 送信結果リスト | results | List\<BulkEmailEntryResult\> | 可 | 各エントリに対して得られた送信結果（ステータス、メッセージID）のリスト。リストの順序は送信対象メールリストと一致する為、紐づけが可能。 |
| 例外 | Throwable | List\<String\> | 可 | 一括メール送信時に発生した例外を記録する。 |

##### SesMailClientOperator

sesv2ライブラリのSesV2ClinetとSesV2AsyncClientをラップし、メールを送信する機能を提供するクラス。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| sendMail | 1件のメールを送信する | I | メール送信DTO | dto | SendMailDto |
| sendMail | 1件のメールを送信する | O | メッセージID | - | String |
| sendInlineTemplatedMail | インラインテンプレートを使用し1件のメールを送信する | I | メール送信テンプレートDTO | dto | SendMailTemplateDto |
| sendInlineTemplatedMail | インラインテンプレートを使用し1件のメールを送信する | O | メッセージID | - | String |
| asyncInlineSendBulkMail<br>【非推奨】 | インラインテンプレートを使用し複数件のメールを一括送信する | I | 一括メール送信テンプレートDTO | dto | SendBulkMailTemplateDto |
| asyncInlineSendBulkMail<br>【非推奨】 | インラインテンプレートを使用し複数件のメールを一括送信する | O | 一括メール送信結果リスト | - | List&lt;SendBulkMailResult&gt; |
| sendTemplatedMail<br>【非推奨】 | 保存済みテンプレートを作成し、1件のメールを送信する | I | メール送信テンプレートDTO | dto | SendMailTemplateDto |
| sendTemplatedMail<br>【非推奨】 | 保存済みテンプレートを作成し、1件のメールを送信する | O | メッセージID | - | String |
| asyncSendBulkMail<br>【非推奨】 | 保存済みテンプレートを指定し、複数件のメールを一括送信する | I | 一括メール送信テンプレートDTO | dto | SendBulkMailTemplateDto |
| asyncSendBulkMail<br>【非推奨】 | 保存済みテンプレートを指定し、複数件のメールを一括送信する | O | 一括メール送信結果リスト | - | List&lt;SendBulkMailResult&gt; |

###### SesMailClientOperator.sendMail(SendMailDto dto) 

####### 事前条件

なし

####### 入力情報

| 論理項目名    | 物理項目名 | データ型    | 備考 |
| --- | --- | --- | --- |
| メール送信DTO | dto        | SendMailDto |      |

####### 出力情報

| 論理項目名   | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| メッセージID | \-         | String   |      |

####### 処理ロジック

以降、AWS SDKのクラスと本機能のクラスが登場し、煩雑となるため、AWS SDKのクラスには(sesv2)を、本機能のクラスには(swfw)を付与することとする。

######## メール送信リクエストの生成

- 引数で受け取ったDTOの情報を元に、SesV2Client(sesv2)のsendEmailメソッドに渡すためのSendEmailRequest(sesv2)を生成する。SendEmailRequest(sesv2)には、設定セット名、送信元メールアドレス、送信先メールアドレス(TO、CC、BCC)、件名、本文(HTML、TEXT)を指定する。

######## メールの送信

- 生成したSendEmailRequest(sesv2)を引数として、SesV2Client(sesv2)#sendEmailメソッドを呼び出す。

######## メッセージIDの返却

- SesV2Client(sesv2)#sendEmailメソッドの結果から、メッセージIDを取得し、返却する。

####### 例外

- [SesV2Client(sesv2)#sendEmailのAPI仕様](https://sdk.amazonaws.com/java/api/latest/software/amazon/awssdk/services/sesv2/SesV2Client.html#sendEmail(software.amazon.awssdk.services.sesv2.model.SendEmailRequest))を参照

###### SesMailClientOperator.sendInlineTemplatedMail(SendMailTemplateDto dto) 

####### 事前条件

なし

####### 入力情報

| 論理項目名                | 物理項目名 | データ型            | 備考 |
| --- | --- | --- | --- |
| メール送信テンプレートDTO | dto        | SendMailTemplateDto |      |

####### 出力情報

| 論理項目名   | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| メッセージID | \-         | String   |      |

####### 処理ロジック

######## メールリクエストの生成

- 引数で受け取ったDTOの情報を元に、SesV2Client(sesv2)#sendEmailメソッドに渡すためのSendEmailRequest(sesv2)を生成する。SendEmailRequest(sesv2)には、設定セット名、送信元メールアドレス、送信先メールアドレス(TO、CC、BCC)、件名、本文インラインテンプレート(HTML、TEXT)、埋め込むテンプレートデータを指定する。

######## メールの送信

- 生成したSendEmailRequest(sesv2)を引数として、SesV2Client(sesv2)#sendEmailメソッドを呼び出す。

######## メッセージIDの返却

- SesV2Client(sesv2)#sendEmailメソッドの結果から、メッセージIDを取得し、返却する。

####### 例外

- [SesV2Client(sesv2)#sendEmailのAPI仕様](https://sdk.amazonaws.com/java/api/latest/software/amazon/awssdk/services/sesv2/SesV2Client.html#sendEmail(software.amazon.awssdk.services.sesv2.model.SendEmailRequest))を参照

###### SesMailClientOperator.asyncSendInlineTemplatedBulkMail(SendBulkMailTemplateDto)

【非推奨】

####### 事前条件

なし

####### 入力情報

| 論理項目名                    | 物理項目名 | データ型                | 備考 |
| --- | --- | --- | --- |
| 一括メール送信テンプレートDTO | dto        | SendBulkMailTemplateDto |      |

####### 出力情報

| 論理項目名   | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| メッセージID | \-         | String   |      |

####### 処理ロジック

######## 一括メール送信エントリの分割

- DTOに格納されているSendBulkMailEntry(swfw)のリストを、一括送信可能な件数の50件ごとに分割する。

######## 非同期での一括メール送信処理

分割したSendBulkMailEntry(swfw)（以降、チャンクと呼ぶ）ごとに一括メール送信処理を実行する。

- 各チャンクの送信リクエスト作成

  - 各チャンクに対して、送信元メールアドレスと共通的なメール情報を含むSendBulkEmailRequest(sesv2)を生成する。

  - また、各送信エントリ（SendBulkMailEntry(swfw)）を元に、設定セット名、送信先情報(TO、CC、BCC)や個別のテンプレートデータを設定したBulkEmailEntry(sesv2)を生成する。

- 非同期送信実行

  - SESの非同期クライアント(SesV2AsyncClient(sesv2))のsendBulkEmailメソッドに、生成したSendBulkEmailRequest(sesv2)を渡し、一括メール送信を行う。

  - 送信の成功時は、sendBulkEmailメソッドのレスポンスから、送信結果およびメッセージIDを取得し、BulkSendMailResult(swfw)にセットする。

  - 送信の失敗時は、発生した例外をBulkSendMailResult(swfw)にセットする。

- 結果の統合

  - CompletableFuture.allOfで、全ての非同期処理の完了を待ち、各処理結果をまとめたリストを生成し、返却する。

####### 例外

- [SesV2AsyncClient(sesv2)#sendBulkEmailのAPI仕様](https://sdk.amazonaws.com/java/api/latest/software/amazon/awssdk/services/sesv2/SesV2AsyncClient.html#sendBulkEmail(software.amazon.awssdk.services.sesv2.model.SendBulkEmailRequest))を参照

###### SesMailClientOperator.sendTemplatedMail(SendMailTemplateDto dto) 

【非推奨】

####### 事前条件

なし

####### 入力情報

| 論理項目名                | 物理項目名 | データ型            | 備考 |
| --- | --- | --- | --- |
| メール送信テンプレートDTO | dto        | SendMailTemplateDto |      |

####### 出力情報

| 論理項目名   | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| メッセージID | \-         | String   |      |

####### 処理ロジック

######## 保存済テンプレートの作成

- 引数で受け取ったDTOから、テンプレートを取得し、それを元に、SESの保存済テンプレートを作成する。テンプレート名は、”template_” + 【ユニークID】を設定する。テンプレートを作成する際は、SesV2Client(sesv2)#createEmailTemplateメソッドを使用する。

- 作成した保存済テンプレートの名前とテンプレートデータを指定し、Template(sesv2)オブジェクトを生成する。テンプレートデータには、DTOから取得したオブジェクトをJSON文字列に変換し、指定する。

######## メールリクエストの生成

- 引数で受け取ったDTOの情報を元に、SesV2Client(sesv2)#sendEmailメソッドに渡すためのSendEmailRequest(sesv2)を生成する。SendEmailRequest(sesv2)には、設定セット名、送信元メールアドレス、送信先メールアドレス(TO、CC、BCC)、件名、本文(HTML、TEXT)、生成したTemplate(sesv2)オブジェクトを指定する。

######## メールの送信

- 生成したSendEmailRequest(sesv2)を引数として、SesV2Client(sesv2)#sendEmailメソッドを呼び出す。

######## メッセージIDの返却

- SesV2Client(sesv2)#sendEmailメソッドの結果から、メッセージIDを取得し、返却する。

######## 保存済テンプレートの削除

- finally句により、保存済テンプレートを削除する。テンプレートを削除する際は、SesV2Client(sesv2)#deleteEmailTemplateメソッドを使用する。

####### 例外

- [SesV2Client(sesv2)#sendEmailのAPI仕様](https://sdk.amazonaws.com/java/api/latest/software/amazon/awssdk/services/sesv2/SesV2Client.html#sendEmail(software.amazon.awssdk.services.sesv2.model.SendEmailRequest))を参照

- SystemException: テンプレートデータのJSON文字列変換に失敗した場合

###### SesMailClientOperator.asyncSendBulkMail(SendBulkMailTemplateDto)

【非推奨】

####### 事前条件

なし

####### 入力情報

| 論理項目名                    | 物理項目名 | データ型                | 備考 |
| --- | --- | --- | --- |
| 一括メール送信テンプレートDTO | dto        | SendBulkMailTemplateDto |      |

####### 出力情報

| 論理項目名   | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| メッセージID | \-         | String   |      |

####### 処理ロジック

######## 保存済テンプレートの作成

- 引数で受け取ったDTOから、テンプレートを取得し、それを元に、SESの保存済テンプレートを作成する。テンプレート名は、”template_” + 【ユニークID】を設定する。テンプレートを作成する際は、SesV2Client(sesv2)#createEmailTemplateメソッドを使用する。

- 作成した保存済テンプレートの名前と、デフォルトのテンプレートデータを指定し、Templateオブジェクトを生成する。テンプレートデータは、DTOから取得したオブジェクトをJSON文字列に変換し、指定する。デフォルトのテンプレートデータは、個別にテンプレートデータが設定されない場合に利用される。

######## 一括メール送信エントリの分割

- DTOに格納されているSendBulkMailEntry(swfw)のリストを、一括送信可能な件数の50件ごとに分割する。

######## 非同期での一括メール送信処理

分割したSendBulkMailEntry(swfw)（以降、チャンクと呼ぶ）ごとに一括メール送信処理を実行する。

- 各チャンクの送信リクエスト作成

  - 各チャンクに対して、送信元メールアドレスと共通的なメール情報を含むSendBulkEmailRequest(sesv2)を生成する。

  - また、各送信エントリ（SendBulkMailEntry(swfw)）を元に、設定セット名、送信先情報(TO、CC、BCC)や個別のテンプレートデータを設定したBulkEmailEntry(sesv2)を生成する。

- 非同期送信実行

  - SESの非同期クライアント(SesV2AsyncClient(sesv2))のsendBulkEmailメソッドに、生成したSendBulkEmailRequest(sesv2)を渡し、一括メール送信を行う。

  - 送信の成功時は、sendBulkEmailメソッドのレスポンスから、送信結果およびメッセージIDを取得し、BulkSendMailResult(swfw)にセットする。

  - 送信の失敗時は、発生した例外をBulkSendMailResult(swfw)にセットする。

- 結果の統合

  - CompletableFuture.allOfで、全ての非同期処理の完了を待ち、各処理結果をまとめたリストを生成し、返却する。

######## 保存済テンプレートの削除

- finally句により、保存済テンプレートを削除する。テンプレートを削除する際は、SesV2Client(sesv2)#deleteEmailTemplateメソッドを使用する。

####### 例外

- [SesV2AsyncClient(sesv2)#sendBulkEmailのAPI仕様](https://sdk.amazonaws.com/java/api/latest/software/amazon/awssdk/services/sesv2/SesV2AsyncClient.html#sendBulkEmail(software.amazon.awssdk.services.sesv2.model.SendBulkEmailRequest))を参照

- SystemException: テンプレートデータのJSON文字列変換に失敗した場合

### プロパティ／環境変数

本機能で使用するプロパティについては設定ファイル（application.yml）に設定する。

application.ymlで設定できるプロパティを以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| yysk.mail.sync.max-connections | \- | 同期クライアント最大接続数 | 200 | 同期クライアントのオプション |
| yysk.mail.async.max-concurrency | \- | 非同期クライアント最大並行数 | 200 | 非同期クライアントのオプション |
| yysk.mail.connection-timeout | \- | 接続タイムアウト値 | 5000 | 同期クライアントと非同期クライアント両方のオプション |
| yysk.mail.connection-acquisition-timeout | \- | 接続取得のタイムアウト値 | 15000 | 同期クライアントと非同期クライアント両方のオプション |

上記のプロパティの設定によって、AWS SESへのメール送信における接続数（多重度）と各種タイムアウト上限の調整で柔軟なパフォーマンスチューニングができる。

- 接続数と多重度の制御（max-connections / max-concurrency）

同期・非同期処理でAWS SESへのHTTPコネクションや処理の接続数・並列数を管理する。

- 接続タイムアウト（connection-timeout）

接続確立の待機上限を設定する。スレッドが長期間ブロックされるのを防ぎ、遅延を抑止する。

- コネクションプールの待機制御（connection-acquisition-timeout）

コネクションプール上限に達した際、空きリソースの順番待ち時間を制限する。

yysk:

mail:

\# 同期クライアント設定

sync:

\# 同期クライアント最大接続数

max-connections: 200

\# 非同期クライアント設定

async:

\# 非同期クライアント最大並行数

max-concurrency: 200

\# 接続タイムアウト

connection-timeout: 5000

\# 接続取得タイムアウト

connection- acquisition -timeout: 15000

application.ymlの設定例を以下に示す。

## 利用例

@Component

@RequiredArgsConstructor

public class HelloMailServiceClientImpl implements HelloMailServiceClient {

private final MailClientOperator sesMailClientOperator;

public String sendHelloMail() {

// メール情報

String subject = "サンプルメール";

String bodyHtml = "\<h1\>豊洲太郎さん！\</h1\>\<p\>あなたの好きな動物は犬ですね！\</p\>";

String bodyText = "豊洲太郎さん！\nあなたの好きな動物は犬ですね！";

String from = "example_from@example.com";

List\<String\> to = List.of("toyosu_taro@example.com");

List\<String\> cc = List.of("toyosu_hanako@example.com");

List\<String\> bcc = List.of("toyosu_jiro@example.com");

String configSet = "setting_from_ssm";

// メール送信用のDTOを作成

SendMailDto dto = SendMailDto.builder()

.configurationSetName(configSet)

.fromAddress(from)

.toAddresses(to)

.ccAddresses(cc)

.bccAddresses(bcc)

.subject(subject)

.bodyHtml(bodyHtml)

.bodyText(bodyText)

.build();

try {

// メール送信処理

return sesMailClientOperator.sendMail(dto);

} catch (SesV2Exception e) {

throw new BusinessException("E.XXX.XXX", "メール送信に失敗しました。", e);

}

}

}

1件のメール送信

- インラインテンプレートを指定した1件のメール送信

@Component

@RequiredArgsConstructor

public class HelloMailServiceClientImpl implements HelloMailServiceClient {

private final MailClientOperator sesMailClientOperator;

public String sendHelloMailTemplate() {

// メール情報

String subject = "サンプルメール";

String templateHtml = "\<h1\>{{name}}さん！\</h1\>\<p\>あなたの好きな動物は{{favoriteAnimal}}ですね！\</p\>";

String templateText = "{{name}}さん！\nあなたの好きな動物は{{favoriteAnimal}}ですね！";

String from = "example_from@example.com";

List\<String\> to = List.of("toyosu_taro@example.com");

Human templateData = new Human();

templateData.setName("豊洲太郎");

templateData.setFavoriteAnimal("犬");

String configSet = "setting_from_ssm";

// メール送信用のDTOを作成

SendMailTemplateDto dto = SendMailTemplateDto.builder()

.configurationSetName(configSet)

.fromAddress(from)

.toAddresses(to)

.subject(subject)

.templateHtml(templateHtml)

.templateText(templateText)

.templateData(templateData)

.build();

try {

// メール送信処理

return sesMailClientOperator.sendInlineTemplatedMail(dto);

} catch (SesV2Exception e) {

throw new BusinessException("E.XXX.XXX", "メール送信に失敗しました。", e);

}

}

}

@Component

@RequiredArgsConstructor

public class HelloMailServiceClientImpl implements HelloMailServiceClient

private final MailClientOperator sesMailClientOperator;

private final UserRepository userRepository;

public void sendHelloMailBulkTemplate() {

// 共通メール情報

String subject = "サンプルメール";

String templateHtml = "\<h1\>{{name}}さん！\</h1\>\<p\>あなたの好きな動物は{{favoriteAnimal}}ですね！\</p\>";

String templateText = "{{name}}さん！\nあなたの好きな動物は{{favoriteAnimal}}ですね！";

String from = "example_from@example.com";

Human defaultTemplateData = new Human();

defaultTemplateData.setName("no name");

defaultTemplateData.setFavoriteAnimal("no favorite animal");

List\<SendBulkMailEntry\> bulkMailEntries = new ArrayList\<\>();

String configSet = "setting_from_ssm";

// メールエントリの作成

// ユーザ情報の取得

List\<User\> users = userRepository.findAll();

for (User user : users) {

Human templateData = new Human();

templateData.setName(user.getName());

templateData.setFavoriteAnimal(user.getFavoriteAnimal());

// メール送信用のDTOを作成

SendBulkMailEntry entry = SendBulkMailEntry

.builder()

.toAddresses(List.of(user.getAddress()))

.templateData(templateData).build();

// メールエントリの追加

bulkMailEntries.add(entry);

}

// メール送信用のDTOを作成

SendBulkMailTemplateDto dto = SendBulkMailTemplateDto.builder()

.configurationSetName(configSet)

.fromAddress(from)

.subject(subject)

.templateHtml(templateHtml)

.templateText(templateText)

.bulkSendMailEntries(bulkMailEntries)

.defaultTemplateData(defaultTemplateData)

.build();

インラインテンプレートを指定した複数件のメール送信　【非推奨】

// メール送信処理

List\<SendBulkMailResult\> results = sesMailClientOperator.asyncSendInlineTemplatedBulkMail(dto);

// エラーが発生したエントリを取得

List\<SendBulkMailEntry\> errorEntriesDueToThrowable = results.stream()

.filter(result -\> result.getThrowable() != null)

.flatMap(result -\> result.getSentEntries().stream())

.toList();

// SUCCESSでないエントリを取得

List\<SendBulkMailEntry\> errorEntriesDueToStatus = results.stream()

.filter(result -\> result.getThrowable() == null)

.flatMap(result -\> IntStream.range(0, result.getResults().size())

.filter(i -\> !"SUCCESS".equals(result.getResults().get(i).status().name()))

.mapToObj(i -\> result.getSentEntries().get(i)))

.toList();

}

}

@Data // @Dataアノテーションを付与し、setter, getterを自動生成

public class Human {

// 名前

private String name;

// 好きな動物

private String favoriteAnimal;

}

テンプレートデータのJavaBeanの例

- 保存済テンプレートを指定した1件のメール送信　【非推奨】

@Component

@RequiredArgsConstructor

public class HelloMailServiceClientImpl implements HelloMailServiceClient {

private final MailClientOperator sesMailClientOperator;

public String sendHelloMailTemplate() {

// メール情報

String subject = "サンプルメール";

String templateHtml = "\<h1\>{{name}}さん！\</h1\>\<p\>あなたの好きな動物は{{favoriteAnimal}}ですね！\</p\>";

String templateText = "{{name}}さん！\nあなたの好きな動物は{{favoriteAnimal}}ですね！";

String from = "example_from@example.com";

List\<String\> to = List.of("toyosu_taro@example.com");

Human templateData = new Human();

templateData.setName("豊洲太郎");

templateData.setFavoriteAnimal("犬");

// メール送信用のDTOを作成

SendMailTemplateDto dto = SendMailTemplateDto

.builder()

.fromAddress(from)

.toAddresses(to)

.subject(subject)

.templateHtml(templateHtml)

.templateText(templateText)

.templateData(templateData)

.build();

try {

// メール送信処理

return sesMailClientOperator.sendTemplatedMail(dto);

} catch (SesV2Exception e) {

throw new BusinessException("E.XXX.XXX", "メール送信に失敗しました。", e);

}

}

}

- 保存済

@Component

@RequiredArgsConstructor

public class HelloMailServiceClientImpl implements HelloMailServiceClient

private final MailClientOperator sesMailClientOperator;

private final UserRepository userRepository;

public void sendHelloMailBulkTemplate() {

// 共通メール情報

String subject = "サンプルメール";

String templateHtml = "\<h1\>{{name}}さん！\</h1\>\<p\>あなたの好きな動物は{{favoriteAnimal}}ですね！\</p\>";

String templateText = "{{name}}さん！\nあなたの好きな動物は{{favoriteAnimal}}ですね！";

String from = "example_from@example.com";

Human defaultTemplateData = new Human();

defaultTemplateData.setName("no name");

defaultTemplateData.setFavoriteAnimal("no favorite animal");

List\<SendBulkMailEntry\> bulkMailEntries = new ArrayList\<\>();

// メールエントリの作成

// ユーザ情報の取得

List\<User\> users = userRepository.findAll();

for (User user : users) {

Human templateData = new Human();

templateData.setName(user.getName());

templateData.setFavoriteAnimal(user.getFavoriteAnimal());

// メール送信用のDTOを作成

SendBulkMailEntry entry = SendBulkMailEntry

.builder()

.toAddresses(List.of(user.getAddress()))

.templateData(templateData).build();

// メールエントリの追加

bulkMailEntries.add(entry);

}

// メール送信用のDTOを作成

SendBulkMailTemplateDto dto = SendBulkMailTemplateDto

.builder()

.fromAddress(from)

.subject(subject)

.templateHtml(templateHtml)

.templateText(templateText)

.bulkSendMailEntries(bulkMailEntries)

.defaultTemplateData(defaultTemplateData)

.build();

テンプレートを指定した複数件のメール送信　【非推奨】

// メール送信処理

List\<SendBulkMailResult\> results = sesMailClientOperator.asyncSendBulkMail(dto);

// エラーが発生したエントリを取得

List\<SendBulkMailEntry\> errorEntriesDueToThrowable = results.stream()

.filter(result -\> result.getThrowable() != null)

.flatMap(result -\> result.getSentEntries().stream())

.toList();

// SUCCESSでないエントリを取得

List\<SendBulkMailEntry\> errorEntriesDueToStatus = results.stream()

.filter(result -\> result.getThrowable() == null)

.flatMap(result -\> IntStream.range(0, result.getResults().size())

.filter(i -\> !"SUCCESS".equals(result.getResults().get(i).status().name()))

.mapToObj(i -\> result.getSentEntries().get(i)))

.toList();

}

}

## その他

### システム基盤とのインタフェース

本機能の利用には、システム基盤開発者と連携して、SESの環境構築が必要である。

また、[設定セット](https://docs.aws.amazon.com/ja_jp/ses/latest/dg/using-configuration-sets.html)を使用すると、バウンス数、苦情数等含むメール送信に関する各種メトリクス取得やアラート通知する、メール送信時の送信元IPを専用IPにする、用途ごとの設定に分離するといったことができる。

システム基盤で作成した設定セット名は、本機能のAPIの入力引数として渡す必要があるため、SSMパラメータストア等で業務APが受け取れるようにする必要がある。

### 利用するDBテーブル

なし。

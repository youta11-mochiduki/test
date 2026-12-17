# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_16：メール送信）

## 機能概要

### 概要

本機能は、メール送信の機能を提供する。

本システムでは、クラウドのメール送信サービスとしてAmazon SESを利用する。開発者には実装技術を隠蔽し、メール送信のための汎用的なAPIを提供する。

### 前提条件

前提条件を以下に示す。

- 送信元メールアドレスは、SESで検証済みであること。
- SESの環境（検証済みのドメインやアドレス、設定セットなど）は、システム基盤開発者と連携して構築されていること。
- 本機能ではファイル添付機能は取り扱わない。
- 件名および本文はUTF-8とする。UTF-8として不正な文字列（他の文字コードを含む）は文字化けして送信される。
- 機種依存文字および外字は送信可能だが、表示可否は受信側のメールクライアントに依存するため、使用しないことを推奨する。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/aws/aws-sdk-go-v2/service/sesv2 | SES V2 APIを利用する。メール送信、テンプレートの管理、一括送信が可能。 |
| 2 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| No | API名（論理） | API名（物理） | 説明 |
| --- | --- | --- | --- |
| 1 | メール送信 | SendMail | 送信元メールアドレス、送信先メールアドレス、本文などに基づいてメールを送信する。戻り値として、メール送信が受け付けられた場合は、メッセージIDを返却する。 |
| 2 | メール送信（インラインテンプレート） | SendInlineTemplatedMail | インラインテンプレートにデータを埋め込んだメールを送信する。戻り値として、メッセージIDを返却する。 |
| 3 | 一括メール送信（インラインテンプレート）<br>【非推奨】（※1） | SendBulkInlineTemplatedMail | インラインテンプレートにデータを埋め込んだメールを、宛先ごとに一括送信する。戻り値として、宛先ごとのメッセージIDと送信結果のステータスを返却する。（※2） |
| 4 | メール送信（保存済テンプレート）<br>【非推奨】（※3） | SendTemplatedMail | 保存済テンプレートを作成し、テンプレートにデータを埋め込んだメールを送信する。戻り値として、メッセージIDを返却する。 |
| 5 | 一括メール送信（保存済テンプレート）<br>【非推奨】（※1）（※3） | SendBulkTemplatedMail | 保存済テンプレートを作成し、テンプレートにデータを埋め込んだメールを、宛先ごとに一括送信する。戻り値として、宛先ごとのメッセージIDと送信結果のステータスを返却する。（※2） |

（※1）一括送信は、1回のSESのAPI呼び出しで送信できるエントリ数に上限がある。本機能の呼び出し時に上限を超えた場合は、内部で上限ごとに分割して送信するため、呼び出し元は分割を意識する必要はない。ただし、1通のメールの宛先（TO、CC、BCC の合計）は最大50件であり、この制限は業務実装者が意識すること。

（※2）数万件を超えるメールを一括で送信する場合、リクエストに長時間かかる可能性がある。即時にレスポンスを返却する必要がある場合は、「[FW_G_BACKEND_12 ディレード処理実行依頼](./FW_G_BACKEND_12_ディレード処理実行依頼_ソフトウェアフレームワーク機能設計書.md)」・「[FW_G_BACKEND_02 ディレード処理AP実行制御（SQS）](./FW_G_BACKEND_02_ディレード処理AP実行制御（SQS）_ソフトウェアフレームワーク機能設計書.md)」を利用した非同期バッチを検討すること。

（※3）保存済テンプレートの作成と削除には、SESのAPIを使用する。SES APIのクォータでは、SendEmail と SendBulkEmail 以外のAPIは、1秒あたり1リクエストに制限されている。そのため、メール送信処理の要求が同時に多数あると、スロットリングによりスループットが出ないおそれがある。商用の業務機能としては、原則として非推奨とする（運用ツール、テスト利用のみ）。

## 機能実現方式

### 実現方式

本機能は、AWS SDK for Go v2のSES V2クライアント（sesv2）をラップし、開発者が利用しやすいように機能を提供する。

#### メールの送信方式

Amazon SESでは、メールの送信方式として、SMTPとSES APIの2つの手段が提供されている。

本機能では、SES APIを採用する。SES APIは、テンプレートや一括送信の機能が利用でき、スループットの面でも推奨されているため。

#### メールテンプレート

テンプレートの指定方法には、次の2つがある。

- 保存済テンプレート：事前にSESに登録したテンプレートを指定する。
- インラインテンプレート：メール送信時に、テンプレートの内容（件名、HTML、テキスト）を直接指定する。

本システムでは、インラインテンプレートを優先して使用する。保存済テンプレートは、テンプレートの作成と削除にSESのAPIを使うため、スループットの面で不利なためである。

インラインテンプレートを使ったメール送信処理の流れは、次のとおりである。

1. 【業務処理】業務実装側で、RDBのテーブルからテンプレートを取得する。
2. 【本機能処理】SESに、インラインテンプレートの内容とテンプレートデータを指定してメールを送信する。

保存済テンプレートを使ったメール送信処理の流れは、次のとおりである（非推奨）。

1. 【業務処理】業務実装側で、RDBのテーブルからテンプレートを取得する。
2. 【本機能処理】ユニークなテンプレート名を付与し、SESにテンプレートを登録する。
3. 【本機能処理】SESに登録したテンプレートを指定し、メールを送信する。
4. 【本機能処理】メールの送信後、SESに登録したテンプレートを削除する。

#### テンプレートデータの形式

テンプレートに埋め込むデータは、JSON形式の文字列としてSESに渡す。本機能では、業務側が指定した構造体を、encoding/jsonで文字列に変換する。

テンプレートのプレースホルダ名（例：`{{name}}`）と、構造体のJSONのキー名は、大文字と小文字を含めて一致させること。

インラインテンプレート（SESのTemplate.TemplateContent）の仕様は、次のとおりである。

- TemplateContent は、件名（Subject）、HTML（Html）、テキスト（Text）を持つ。
- SendEmail と SendBulkEmail で、テンプレートの内容を直接指定する場合、SESは単純な置換（`{{name}}` のような変数の置換）のみに対応する。条件分岐や繰り返しは使用できない。
- TemplateData（テンプレートに埋め込むデータ）は、キーと値のペアのJSON文字列であり、最大262,144文字（256KB）である。
- 保存済テンプレートは、TemplateName または TemplateArn で指定する。
- インラインテンプレートを使う場合、入力JSONファイルは最大1MB（テキスト部分とHTML部分の合計）である。保存済テンプレートは、テンプレート1個あたり最大500KB、リージョンあたり最大20,000個である。
- 置換変数の数に上限はない。

#### 一括送信

SESの一括送信（SendBulkEmail）では、テンプレートを必ず指定する必要がある。

- 1回のSendBulkEmailリクエストで送信できるのは、最大50個の送信先オブジェクト（BulkEmailEntries）である。分割の単位は50件とする。
- 1回の呼び出しで連絡できる送信先の数は、アカウントの最大送信レートによって制限される場合がある。
- 送信クォータ（24時間あたりの送信数、1秒あたりの送信数）は、受信者の数で数える。一括送信で50件の宛先に送ると、50件分のクォータを使う。
- 1通のメールの宛先（TO、CC、BCC の合計）は最大50件である（SESのクォータ）。
- SES API V2 の SendBulkEmail は、1秒あたり1リクエストの制限の対象外である（SESのクォータ）。

#### 送信の並行化

一括送信で分割したリクエストは、並行して送信する。並行数は、プロパティで設定する（「[プロパティ](#プロパティ)」参照）。並行送信の結果は、リクエストごとの成功・失敗をまとめて返却する。

#### 送信の制限

- アカウントがSESのサンドボックスにある場合、送信できるメールは1秒あたり1通までである（SESのクォータ）。本番利用には、サンドボックスの解除が必要である。
- テンプレートの最大サイズは500KBである（SESのクォータ）。

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### SendMailInput

メール情報を格納するための構造体。テンプレートを使用せず、1件ずつメールを送信する際に使用する。

| 論理項目名 | 物理項目名（Go） | データ型 | 必須 | 備考 |
| --- | --- | --- | --- | --- |
| 送信元メールアドレス | FromAddress | string | 必須 | 送信元として指定するメールアドレス。SESで検証済みであること。 |
| 送信先メールアドレスリスト | ToAddresses | []string | 必須 | 送信先として指定するメールアドレスのリスト。※1 |
| CCメールアドレスリスト | CcAddresses | []string | 任意 | CCとして指定するメールアドレスのリスト。※1 |
| BCCメールアドレスリスト | BccAddresses | []string | 任意 | BCCとして指定するメールアドレスのリスト。※1 |
| 件名 | Subject | string | 必須 | メールの件名。 |
| 本文（HTML） | BodyHTML | string | 任意 | HTMLをサポートするメールクライアント用のメール本文。※2 |
| 本文（TEXT） | BodyText | string | 任意 | HTMLをサポートしないメールクライアント用のメール本文。※2 |
| 設定セット名 | ConfigurationSetName | string | 任意 | SESの設定セット名。通常、システム基盤の設定値を使用する。 |

※1：TO、CC、BCCの宛先の合計は、1通につき最大50件まで。

※2：HTMLとTEXTのどちらか一方以上を指定すること。両方とも指定されていない場合は、エラーとする。

#### SendMailTemplateInput

テンプレートを指定し、1件ずつメールを送信する際に使用する構造体。

| 論理項目名 | 物理項目名（Go） | データ型 | 必須 | 備考 |
| --- | --- | --- | --- | --- |
| 送信元メールアドレス | FromAddress | string | 必須 | SendMailInputと同じ。 |
| 送信先メールアドレスリスト | ToAddresses | []string | 必須 | SendMailInputと同じ。 |
| CCメールアドレスリスト | CcAddresses | []string | 任意 | SendMailInputと同じ。 |
| BCCメールアドレスリスト | BccAddresses | []string | 任意 | SendMailInputと同じ。 |
| 件名 | Subject | string | 必須 | メールの件名。 |
| テンプレート（HTML） | TemplateHTML | string | 任意 | テンプレートのHTML。プレースホルダ（`{{name}}`）を含めることができる。※2 |
| テンプレート（TEXT） | TemplateText | string | 任意 | テンプレートのテキスト。プレースホルダを含めることができる。※2 |
| テンプレートデータ | TemplateData | any | 必須 | テンプレートに埋め込むデータ。JSON形式に変換できる構造体を指定する。 |
| 設定セット名 | ConfigurationSetName | string | 任意 | SendMailInputと同じ。 |

※2：テンプレート（HTML）とテンプレート（TEXT）のどちらか一方以上を指定すること。両方とも指定されていない場合は、エラーとする。

#### SendBulkMailTemplateInput

テンプレートを指定し、複数件のメールを一括で送信する際に使用する構造体。

| 論理項目名 | 物理項目名（Go） | データ型 | 必須 | 備考 |
| --- | --- | --- | --- | --- |
| 一括送信メールリスト | BulkMailEntries | []SendBulkMailEntry | 必須 | 一括送信するメールの情報。各エントリには、宛先と個別のテンプレートデータを指定する。 |
| 送信元メールアドレス | FromAddress | string | 必須 | SendMailInputと同じ。 |
| 件名 | Subject | string | 必須 | メールの件名。 |
| テンプレート（HTML） | TemplateHTML | string | 任意 | テンプレートのHTML。 |
| テンプレート（TEXT） | TemplateText | string | 任意 | テンプレートのテキスト。 |
| デフォルトテンプレートデータ | DefaultTemplateData | any | 必須 | 個別にテンプレートデータが指定されなかった場合に使用するデータ。 |
| 設定セット名 | ConfigurationSetName | string | 任意 | SendMailInputと同じ。 |

※HTMLとTEXTのどちらか一方以上を指定すること。両方とも指定されていない場合は、エラーとする。

#### SendBulkMailEntry

一括送信対象の個々のメールエントリを表す構造体。

| 論理項目名 | 物理項目名（Go） | データ型 | 必須 | 備考 |
| --- | --- | --- | --- | --- |
| 送信先メールアドレスリスト | ToAddresses | []string | 必須 | 送信先として指定するメールアドレスのリスト。※1 |
| CCメールアドレスリスト | CcAddresses | []string | 任意 | CCとして指定するメールアドレスのリスト。※1 |
| BCCメールアドレスリスト | BccAddresses | []string | 任意 | BCCとして指定するメールアドレスのリスト。※1 |
| テンプレートデータ | TemplateData | any | 任意 | 宛先ごとのテンプレートデータ。未指定の場合は、デフォルトテンプレートデータを使用する。 |

※1：TO、CC、BCCの宛先の合計は、1通につき最大50件まで。

#### SendBulkMailResult

一括メール送信の結果を保持する構造体。

| 論理項目名 | 物理項目名（Go） | データ型 | 備考 |
| --- | --- | --- | --- |
| 送信対象メールリスト | SentEntries | []SendBulkMailEntry | 送信対象のメールエントリ。 |
| 送信結果リスト | Results | []BulkEmailEntryResult | 各エントリの送信結果（ステータス、メッセージID、エラー）。順序は送信対象メールリストと一致するため、紐づけが可能。 |
| エラー | Err | error | 送信時に発生したエラー。エラーがない場合は nil。 |

#### MailClient

SES V2クライアントをラップし、メールを送信する機能を提供するインターフェイス。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名（Go） | データ型 |
| --- | --- | --- | --- | --- | --- |
| SendMail | 1件のメールを送信する | I | メール送信情報 | input | SendMailInput |
| SendMail | 1件のメールを送信する | O | メッセージID | messageID | string |
| SendInlineTemplatedMail | インラインテンプレートを使用し、1件のメールを送信する | I | メール送信テンプレート情報 | input | SendMailTemplateInput |
| SendInlineTemplatedMail | インラインテンプレートを使用し、1件のメールを送信する | O | メッセージID | messageID | string |
| SendBulkInlineTemplatedMail【非推奨】 | インラインテンプレートを使用し、複数件のメールを一括送信する | I | 一括メール送信情報 | input | SendBulkMailTemplateInput |
| SendBulkInlineTemplatedMail【非推奨】 | インラインテンプレートを使用し、複数件のメールを一括送信する | O | 一括メール送信結果 | results | []SendBulkMailResult |
| SendTemplatedMail【非推奨】 | 保存済テンプレートを作成し、1件のメールを送信する | I | メール送信テンプレート情報 | input | SendMailTemplateInput |
| SendTemplatedMail【非推奨】 | 保存済テンプレートを作成し、1件のメールを送信する | O | メッセージID | messageID | string |
| SendBulkTemplatedMail【非推奨】 | 保存済テンプレートを指定し、複数件のメールを一括送信する | I | 一括メール送信情報 | input | SendBulkMailTemplateInput |
| SendBulkTemplatedMail【非推奨】 | 保存済テンプレートを指定し、複数件のメールを一括送信する | O | 一括メール送信結果 | results | []SendBulkMailResult |

各メソッドは、引数に context.Context を受け取る。

#### 処理ロジック（SendMail）

1. 入力情報から、SESのSendEmailの入力（送信元、宛先（TO、CC、BCC）、件名、本文（HTML、TEXT）、設定セット名）を生成する。
2. SESのSendEmailを呼び出す。
3. 応答のメッセージIDを返却する。

#### 処理ロジック（SendInlineTemplatedMail）

1. 入力情報から、SESのSendEmailの入力を生成する。コンテンツには、インラインテンプレート（件名、HTML、テキスト）と、JSON形式に変換したテンプレートデータを指定する。
2. SESのSendEmailを呼び出す。
3. 応答のメッセージIDを返却する。

#### 処理ロジック（SendBulkInlineTemplatedMail、SendBulkTemplatedMail）

1. エントリを、50件ごとに分割する（チャンク）。
2. チャンクごとに、SESのSendBulkEmailの入力を生成し、並行して送信する。
3. 各チャンクの結果を、SendBulkMailResultにまとめて返却する。送信に失敗したチャンクは、エラーを保持する。

SendBulkTemplatedMailでは、送信の前に保存済テンプレートを作成し、送信後に（成功・失敗にかかわらず）削除する。

#### エラー

- テンプレートデータのJSON変換に失敗した場合は、システムエラーとする。
- SESのAPIがエラーを返した場合は、エラーを呼び出し元に返却する。

## プロパティ

本機能で使用するプロパティを以下に示す。

| No | キー（論理名） | キー（物理名） | 概要 | デフォルト値 |
| --- | --- | --- | --- | --- |
| 1 | 並行送信数 | Y00_MAIL_CONCURRENCY | 一括送信で、リクエストを並行して送信する数。 | 200 |

接続タイムアウトは、HTTPクライアントの設定（Y00_HTTPCLIENTCONFIG_DIALERTIMEOUT）で設定する。

### 使用例

#### 1件のメール送信

```golang
package service

import (
    "context"

    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/mail"
)

func (s *sampleServiceImpl) SendHelloMail(ctx context.Context) (string, error) {
    input := mail.SendMailInput{
        FromAddress:          "example_from@example.com",
        ToAddresses:          []string{"toyosu_taro@example.com"},
        CcAddresses:          []string{"toyosu_hanako@example.com"},
        Subject:              "サンプルメール",
        BodyHTML:             "<h1>豊洲太郎さん！</h1><p>あなたの好きな動物は犬ですね！</p>",
        BodyText:             "豊洲太郎さん！\nあなたの好きな動物は犬ですね！",
        ConfigurationSetName: "setting_from_ssm",
    }

    messageID, err := s.mailClient.SendMail(ctx, input)
    if err != nil {
        return "", err
    }
    return messageID, nil
}
```

#### インラインテンプレートを使った1件のメール送信

```golang
// テンプレートデータ（JSONのキー名は、テンプレートのプレースホルダと一致させる）
type Human struct {
    Name          string `json:"name"`
    FavoriteAnimal string `json:"favoriteAnimal"`
}

func (s *sampleServiceImpl) SendHelloMailTemplate(ctx context.Context) (string, error) {
    input := mail.SendMailTemplateInput{
        FromAddress:  "example_from@example.com",
        ToAddresses:  []string{"toyosu_taro@example.com"},
        Subject:      "サンプルメール",
        TemplateHTML: "<h1>{{name}}さん！</h1><p>あなたの好きな動物は{{favoriteAnimal}}ですね！</p>",
        TemplateText: "{{name}}さん！\nあなたの好きな動物は{{favoriteAnimal}}ですね！",
        TemplateData: Human{Name: "豊洲太郎", FavoriteAnimal: "犬"},
    }

    messageID, err := s.mailClient.SendInlineTemplatedMail(ctx, input)
    if err != nil {
        return "", err
    }
    return messageID, nil
}
```

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

本機能の利用には、システム基盤開発者と連携して、SESの環境構築が必要である。

SESの設定セットを使用すると、バウンス数や苦情数などのメール送信に関するメトリクスの取得、アラート通知、送信元IPの専用IP化、用途ごとの設定の分離などができる。

システム基盤で作成した設定セット名は、本機能のAPIの入力として渡す必要があるため、SSMパラメータストア等で業務APが受け取れるようにすること。

### 利用するDBテーブル

なし。

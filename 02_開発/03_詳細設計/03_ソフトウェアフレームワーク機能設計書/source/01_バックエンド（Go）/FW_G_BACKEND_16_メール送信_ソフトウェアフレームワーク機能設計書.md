# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_16：メール送信）

## 機能概要

### 概要

本機能は、メール送信の機能を提供する。

本システムでは、クラウドのメール送信サービスとしてAmazon SESを利用する。開発者には実装技術を隠蔽し、メール送信のための汎用的なAPIを提供する。

### 前提条件

前提条件を以下に示す。

- 送信元メールアドレスは、SESで検証済みであること。
- SESの環境（検証済みのドメインやアドレス、設定セットなど）は、システム基盤開発者と連携して構築されていること。
- 本機能には、ファイルを添付する機能はない。
- 件名と本文の文字コードはUTF-8とする。UTF-8として不正な文字列（他の文字コードの文字列を含む）は、文字化けして送信される。
- 機種依存文字と外字は送信できるが、表示できるかは受信側のメールクライアントに依存するため、使用しないことを推奨する。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| メール送信 | MailClient.SendMail(context.Context, SendMailInput) (string, error) | 送信元メールアドレス、送信先メールアドレス、本文などに基づいてメールを送信する。戻り値として、メール送信が受け付けられた場合は、メッセージIDを返す。詳細は「[MailClient.SendMail](#mailclientsendmail)」を参照。 |
| メール送信（インラインテンプレート） | MailClient.SendInlineTemplatedMail(context.Context, SendMailTemplateInput) (string, error) | インラインテンプレートにデータを埋め込んだメールを送信する。戻り値として、メッセージIDを返す。詳細は「[MailClient.SendInlineTemplatedMail](#mailclientsendinlinetemplatedmail)」を参照。 |
| 一括メール送信（インラインテンプレート）（※1）（※2） | MailClient.SendBulkInlineTemplatedMail(context.Context, SendBulkMailTemplateInput) ([]SendBulkMailResult, error) | インラインテンプレートにデータを埋め込んだメールを、宛先ごとに一括送信する。戻り値として、宛先ごとのメッセージIDと送信結果のステータスを返す。詳細は「[MailClient.SendBulkInlineTemplatedMail](#mailclientsendbulkinlinetemplatedmail)」を参照。 |
| メール送信（保存済みテンプレート）<br>【非推奨】（※3） | MailClient.SendTemplatedMail(context.Context, SendMailTemplateInput) (string, error) | 保存済みテンプレートを作成し、テンプレートにデータを埋め込んだメールを送信する。戻り値として、メッセージIDを返す。詳細は「[MailClient.SendTemplatedMail](#mailclientsendtemplatedmail)」を参照。 |
| 一括メール送信（保存済みテンプレート）<br>【非推奨】（※1）（※3） | MailClient.SendBulkTemplatedMail(context.Context, SendBulkMailTemplateInput) ([]SendBulkMailResult, error) | 保存済みテンプレートを作成し、テンプレートにデータを埋め込んだメールを、宛先ごとに一括送信する。戻り値として、宛先ごとのメッセージIDと送信結果のステータスを返す。（※2）詳細は「[MailClient.SendBulkTemplatedMail](#mailclientsendbulktemplatedmail)」を参照。 |

（※1）一括送信は、1回のSESのAPI呼び出しで送信できるエントリ数に上限がある。本機能の呼び出し時に上限を超えた場合は、内部で上限ごとに分割して送信するため、呼び出し元は分割を意識する必要はない。ただし、1通のメールの宛先（TO、CC、BCCの合計）は最大50件であり、この制限は業務実装者が意識すること。

（※2）数万件を超えるメールを一括で送信する場合、リクエストに長時間かかる可能性がある。即時にレスポンスを返す必要がある場合は、【[FW_G_BACKEND_12 ディレード処理実行依頼](./FW_G_BACKEND_12_ディレード処理実行依頼_ソフトウェアフレームワーク機能設計書.md)】と【[FW_G_BACKEND_02 ディレード処理AP実行制御（Amazon SQS）](./FW_G_BACKEND_02_ディレード処理AP実行制御（Amazon%20SQS）_ソフトウェアフレームワーク機能設計書.md)】を利用した非同期バッチを検討すること。

（※3）保存済みテンプレートの作成と削除には、SESのAPIを使用する。SES APIのクォータでは、SendEmailとSendBulkEmail以外のAPIは、1秒あたり1リクエストに制限されている。そのため、メール送信処理の要求が同時に多数あると、スロットリングによりスループットが出ないおそれがある。商用の業務機能としては、原則として非推奨とする（運用ツール、テストでの利用に限る）。

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/aws/aws-sdk-go-v2/service/sesv2 | SES V2 APIを利用する。メール送信、テンプレートの管理、一括送信ができる。 |
| 2 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### コンポーネント構成

#### コンポーネント図

コンポーネントの相関図を以下に示す。

```mermaid
flowchart TB
    subgraph BL["業務ロジック"]
        direction TB
        Biz["ビジネスロジック"]:::struct
    end
    subgraph FW["ソフトウェアフレームワーク機能"]
        direction TB
        subgraph MAIL["mail"]
            direction TB
            MailClient["MailClient"]:::iface
            Impl["mailClientImpl"]:::struct
        end
    end
    subgraph OTHERS["本機能以外のソフトウェアフレームワーク機能群"]
        direction TB
        subgraph APC["apconfig"]
            Config["Config"]:::iface
        end
    end
    subgraph OSS["OSS"]
        direction TB
        SES["github.com/aws/aws-sdk-go-v2/service/sesv2"]:::struct
        CRErr["github.com/cockroachdb/errors"]:::struct
    end
    subgraph LEG["凡例"]
        direction TB
        LIface["インタフェース"]:::iface
        LStruct["構造体"]:::struct
    end
    Biz --- MailClient
    MailClient --- Impl
    Impl --- OTHERS
    Impl --- SES
    Impl --- CRErr
    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style MAIL fill:#cce5ff,stroke:#000000
    style FW fill:#ffffff,stroke:#000000
    style OTHERS fill:#ffffff,stroke:#000000
    style BL fill:#ffffff,stroke:#000000
    style OSS fill:#ffffff,stroke:#000000
    style LEG fill:#ffffff,stroke:#000000
```

mail（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | MailClient | SES V2クライアントをラップし、メールを送信する機能を提供するインタフェース（mailパッケージ）。 |
| 3 | mailClientImpl | メール送信の構造体。SES V2クライアント（sesv2）を使ってメールを送信する。 |
| 4 | Config | プロパティ管理のインタフェース（apconfig.Config）。並行送信数（Y00_MAIL_CONCURRENCY）を取得する。 |
| 5 | github.com/aws/aws-sdk-go-v2/service/sesv2 | SES V2 APIを利用する。 |
| 6 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### 実現方式

本機能は、AWS SDK for Go v2のSES V2クライアント（sesv2）をラップし、開発者が利用しやすいように機能を提供する。

#### メールの送信方式

Amazon SESでは、メールの送信方式として、SMTPとSES APIの2つの手段が提供されている。

本機能では、SES APIを採用する。SES APIは、テンプレートや一括送信の機能を利用でき、スループットの面でも推奨されているためである。

#### メールテンプレート

テンプレートの指定方法には、次の2つがある。

- 保存済みテンプレート：事前にSESに登録したテンプレートを指定する。
- インラインテンプレート：メール送信時に、テンプレートの内容（件名、HTML、テキスト）を直接指定する。

本システムでは、インラインテンプレートを優先して使用する。保存済みテンプレートは、テンプレートの作成と削除にSESのAPIを使うため、スループットの面で不利である。

インラインテンプレートを使ったメール送信処理の流れは、次のとおりである。

1. 【ビジネスロジック】RDBのテーブルからテンプレートを取得する。
2. 【本機能】SESに、インラインテンプレートの内容とテンプレートデータを指定してメールを送信する。

保存済みテンプレートを使ったメール送信処理の流れは、次のとおりである（非推奨）。

1. 【ビジネスロジック】RDBのテーブルからテンプレートを取得する。
2. 【本機能】ユニークなテンプレート名を付与し、SESにテンプレートを登録する。
3. 【本機能】SESに登録したテンプレートを指定し、メールを送信する。
4. 【本機能】メールの送信後、SESに登録したテンプレートを削除する。

#### テンプレートデータの形式

テンプレートに埋め込むデータは、JSON形式の文字列としてSESに渡す。本機能では、業務側が指定した構造体を、encoding/jsonで文字列に変換する。

テンプレートのプレースホルダ名（例：`{{name}}`）と、構造体のJSONのキー名は、大文字と小文字を含めて一致させること。

インラインテンプレート（SESのTemplate.TemplateContent）の仕様は、次のとおりである。

- TemplateContentは、件名（Subject）、HTML（Html）、テキスト（Text）を持つ。
- SendEmailとSendBulkEmailで、テンプレートの内容を直接指定する場合、SESは単純な置換（`{{name}}`のような変数の置換）のみに対応する。条件分岐や繰り返しは使用できない。
- TemplateData（テンプレートに埋め込むデータ）は、キーと値のペアのJSON文字列であり、最大262,144文字（256KB）である。
- 保存済みテンプレートは、TemplateNameまたはTemplateArnで指定する。
- インラインテンプレートを使う場合、入力JSONファイルは最大1MB（テキスト部分とHTML部分の合計）である。保存済みテンプレートは、テンプレート1個あたり最大500KB、リージョンあたり最大20,000個である。
- 置換変数の数に上限はない。

#### 一括送信

SESの一括送信（SendBulkEmail）では、テンプレートを必ず指定する必要がある。

- 1回のSendBulkEmailリクエストで送信できるのは、最大50個の送信先オブジェクト（BulkEmailEntries）である。分割の単位は50件とする。
- 1回の呼び出しで送信できる送信先の数は、アカウントの最大送信レートによって制限される場合がある。
- 送信クォータ（24時間あたりの送信数、1秒あたりの送信数）は、受信者の数で数える。一括送信で50件の宛先に送ると、50件分のクォータを使う。
- 1通のメールの宛先（TO、CC、BCCの合計）は最大50件である（SESのクォータ）。
- SES API V2のSendBulkEmailは、1秒あたり1リクエストの制限の対象外である（SESのクォータ）。

#### 送信の並行化

一括送信で分割したリクエストは、並行して送信する。並行数は、プロパティで設定する（「[プロパティ／環境変数](#プロパティ環境変数)」を参照）。並行送信の結果は、リクエストごとの成功・失敗をまとめて返す。

#### 送信の制限

- アカウントがSESのサンドボックスにある場合、送信できるメールは1秒あたり1通までである（SESのクォータ）。本番利用には、サンドボックスの解除が必要である。
- 保存済みテンプレートの最大サイズは500KB、インラインテンプレートを使う場合の入力は最大1MBである（SESのクォータ）。

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### MailClient.SendMail

テンプレートを使用せず、1件のメールを送信する。

##### 事前条件

- 送信元メールアドレスが、SESで検証済みであること（「[前提条件](#前提条件)」を参照）。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ctx | context.Context | 要 | コンテキスト。 |
| input | SendMailInput | 要 | メール送信情報（「[SendMailInput](#sendmailinput)」を参照）。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| messageID | string | メッセージID。 |
| err | error | エラーオブジェクト。エラーがない場合はnil。 |

##### 処理ロジック

1. 本文（HTML）と本文（TEXT）が両方とも指定されていない場合は、エラーを返す。
2. 宛先（TO、CC、BCC）の合計が50件を超える場合は、エラーを返す。
3. 入力情報から、SESのSendEmailの入力（送信元、宛先（TO、CC、BCC）、件名、本文（HTML、TEXT）、設定セット名）を生成する。
4. SESのSendEmailを呼び出す。
5. 応答のメッセージIDを返す。

##### 例外

| No | 発生条件 | 返すエラー | 扱い |
| --- | --- | --- | --- |
| 1 | 本文（HTML）と本文（TEXT）が両方とも指定されていない | 入力チェックのエラー | メールを送信せずに返す。 |
| 2 | 宛先（TO、CC、BCC）の合計が50件を超える | 入力チェックのエラー | メールを送信せずに返す。 |
| 3 | SESのAPIがエラーを返した | SESのエラー | そのまま呼び出し元に返す。 |

#### MailClient.SendInlineTemplatedMail

インラインテンプレートを使用し、1件のメールを送信する。

##### 事前条件

- 送信元メールアドレスが、SESで検証済みであること（「[前提条件](#前提条件)」を参照）。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ctx | context.Context | 要 | コンテキスト。 |
| input | SendMailTemplateInput | 要 | メール送信テンプレート情報（「[SendMailTemplateInput](#sendmailtemplateinput)」を参照）。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| messageID | string | メッセージID。 |
| err | error | エラーオブジェクト。エラーがない場合はnil。 |

##### 処理ロジック

1. テンプレート（HTML）とテンプレート（TEXT）が両方とも指定されていない場合は、エラーを返す。
2. 宛先（TO、CC、BCC）の合計が50件を超える場合は、エラーを返す。
3. テンプレートデータを、JSON形式の文字列に変換する（「[テンプレートデータの形式](#テンプレートデータの形式)」を参照）。
4. 入力情報から、SESのSendEmailの入力を生成する。コンテンツには、インラインテンプレート（件名、HTML、テキスト）と、JSON形式に変換したテンプレートデータを指定する。
5. SESのSendEmailを呼び出す。
6. 応答のメッセージIDを返す。

##### 例外

| No | 発生条件 | 返すエラー | 扱い |
| --- | --- | --- | --- |
| 1 | テンプレート（HTML）とテンプレート（TEXT）が両方とも指定されていない | 入力チェックのエラー | メールを送信せずに返す。 |
| 2 | 宛先（TO、CC、BCC）の合計が50件を超える | 入力チェックのエラー | メールを送信せずに返す。 |
| 3 | テンプレートデータのJSON変換に失敗した | システムエラー（SystemError） | メールを送信せずに返す。 |
| 4 | SESのAPIがエラーを返した | SESのエラー | そのまま呼び出し元に返す。 |

#### MailClient.SendBulkInlineTemplatedMail

インラインテンプレートを使用し、複数件のメールを一括送信する。

##### 事前条件

- 送信元メールアドレスが、SESで検証済みであること（「[前提条件](#前提条件)」を参照）。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ctx | context.Context | 要 | コンテキスト。 |
| input | SendBulkMailTemplateInput | 要 | 一括メール送信情報（「[SendBulkMailTemplateInput](#sendbulkmailtemplateinput)」を参照）。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| results | []SendBulkMailResult | 一括メール送信結果（「[SendBulkMailResult](#sendbulkmailresult)」を参照）。 |
| err | error | エラーオブジェクト。エラーがない場合はnil。 |

##### 処理ロジック

1. テンプレート（HTML）とテンプレート（TEXT）が両方とも指定されていない場合は、エラーを返す。
2. エントリごとの宛先（TO、CC、BCC）の合計が50件を超える場合は、エラーを返す。
3. デフォルトテンプレートデータと、エントリごとのテンプレートデータを、JSON形式の文字列に変換する。
4. エントリを、50件ごとに分割する（チャンク）。
5. チャンクごとに、SESのSendBulkEmailの入力を生成し、並行して送信する（「[送信の並行化](#送信の並行化)」を参照）。
6. 各チャンクの結果を、SendBulkMailResultにまとめて返す。送信に失敗したチャンクは、エラーを保持する。

##### 例外

| No | 発生条件 | 返すエラー | 扱い |
| --- | --- | --- | --- |
| 1 | テンプレート（HTML）とテンプレート（TEXT）が両方とも指定されていない | 入力チェックのエラー | メールを送信せずに返す。 |
| 2 | エントリごとの宛先（TO、CC、BCC）の合計が50件を超える | 入力チェックのエラー | メールを送信せずに返す。 |
| 3 | テンプレートデータのJSON変換に失敗した | システムエラー（SystemError） | メールを送信せずに返す。 |
| 4 | SESのAPIがエラーを返した | SESのエラー | 送信に失敗したチャンクのSendBulkMailResultに保持する。 |

#### MailClient.SendTemplatedMail

【非推奨】保存済みテンプレートを作成し、1件のメールを送信する。

##### 事前条件

- 送信元メールアドレスが、SESで検証済みであること（「[前提条件](#前提条件)」を参照）。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ctx | context.Context | 要 | コンテキスト。 |
| input | SendMailTemplateInput | 要 | メール送信テンプレート情報（「[SendMailTemplateInput](#sendmailtemplateinput)」を参照）。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| messageID | string | メッセージID。 |
| err | error | エラーオブジェクト。エラーがない場合はnil。 |

##### 処理ロジック

「[メールテンプレート](#メールテンプレート)」の、保存済みテンプレートを使ったメール送信処理の流れを参照。

##### 例外

| No | 発生条件 | 返すエラー | 扱い |
| --- | --- | --- | --- |
| 1 | テンプレート（HTML）とテンプレート（TEXT）が両方とも指定されていない | 入力チェックのエラー | メールを送信せずに返す。 |
| 2 | 宛先（TO、CC、BCC）の合計が50件を超える | 入力チェックのエラー | メールを送信せずに返す。 |
| 3 | テンプレートデータのJSON変換に失敗した | システムエラー（SystemError） | メールを送信せずに返す。 |
| 4 | SESのAPIがエラーを返した | SESのエラー | そのまま呼び出し元に返す。 |

#### MailClient.SendBulkTemplatedMail

【非推奨】保存済みテンプレートを作成し、複数件のメールを一括送信する。

##### 事前条件

- 送信元メールアドレスが、SESで検証済みであること（「[前提条件](#前提条件)」を参照）。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ctx | context.Context | 要 | コンテキスト。 |
| input | SendBulkMailTemplateInput | 要 | 一括メール送信情報（「[SendBulkMailTemplateInput](#sendbulkmailtemplateinput)」を参照）。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| results | []SendBulkMailResult | 一括メール送信結果（「[SendBulkMailResult](#sendbulkmailresult)」を参照）。 |
| err | error | エラーオブジェクト。エラーがない場合はnil。 |

##### 処理ロジック

1. テンプレート（HTML）とテンプレート（TEXT）が両方とも指定されていない場合は、エラーを返す。
2. エントリごとの宛先（TO、CC、BCC）の合計が50件を超える場合は、エラーを返す。
3. デフォルトテンプレートデータと、エントリごとのテンプレートデータを、JSON形式の文字列に変換する。
4. ユニークなテンプレート名を付与し、SESに保存済みテンプレートを作成する。
5. エントリを、50件ごとに分割する（チャンク）。
6. チャンクごとに、SESのSendBulkEmailの入力を生成し、並行して送信する（「[送信の並行化](#送信の並行化)」を参照）。
7. 送信後に（成功・失敗にかかわらず）、作成した保存済みテンプレートを削除する。
8. 各チャンクの結果を、SendBulkMailResultにまとめて返す。送信に失敗したチャンクは、エラーを保持する。

##### 例外

| No | 発生条件 | 返すエラー | 扱い |
| --- | --- | --- | --- |
| 1 | テンプレート（HTML）とテンプレート（TEXT）が両方とも指定されていない | 入力チェックのエラー | メールを送信せずに返す。 |
| 2 | エントリごとの宛先（TO、CC、BCC）の合計が50件を超える | 入力チェックのエラー | メールを送信せずに返す。 |
| 3 | テンプレートデータのJSON変換に失敗した | システムエラー（SystemError） | メールを送信せずに返す。 |
| 4 | SESのAPIがエラーを返した | SESのエラー | 送信に失敗したチャンクのSendBulkMailResultに保持する。 |

#### 入出力の構造体

APIの入出力に使用する構造体を以下に示す。

##### SendMailInput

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

※1：TO、CC、BCCの宛先の合計は、1通につき最大50件までとする。

※2：HTMLとTEXTのどちらか一方以上を指定すること。両方とも指定されていない場合は、エラーとする。

##### SendMailTemplateInput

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

##### SendBulkMailTemplateInput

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

##### SendBulkMailEntry

一括送信対象の個々のメールエントリを表す構造体。

| 論理項目名 | 物理項目名（Go） | データ型 | 必須 | 備考 |
| --- | --- | --- | --- | --- |
| 送信先メールアドレスリスト | ToAddresses | []string | 必須 | 送信先として指定するメールアドレスのリスト。※1 |
| CCメールアドレスリスト | CcAddresses | []string | 任意 | CCとして指定するメールアドレスのリスト。※1 |
| BCCメールアドレスリスト | BccAddresses | []string | 任意 | BCCとして指定するメールアドレスのリスト。※1 |
| テンプレートデータ | TemplateData | any | 任意 | 宛先ごとのテンプレートデータ。未指定の場合は、デフォルトテンプレートデータを使用する。 |

※1：TO、CC、BCCの宛先の合計は、1通につき最大50件までとする。

##### SendBulkMailResult

一括メール送信の結果を保持する構造体。

| 論理項目名 | 物理項目名（Go） | データ型 | 備考 |
| --- | --- | --- | --- |
| 送信対象メールリスト | SentEntries | []SendBulkMailEntry | 送信対象のメールエントリ。 |
| 送信結果リスト | Results | []BulkEmailEntryResult | 各エントリの送信結果（ステータス、メッセージID、エラー）。順序は送信対象メールリストと一致するため、紐づけができる。 |
| エラー | Err | error | 送信時に発生したエラー。エラーがない場合はnil。 |

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| Y00_MAIL_CONCURRENCY（並行送信数） | 不要 | 一括送信で、リクエストを並行して送信する数。 | 200 | 取得元：AppConfig |

接続タイムアウトは、AWS SDK共通のHTTPクライアントの設定（Y00_HTTPCLIENTCONFIG_DIALERTIMEOUT。【[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)】の「プロパティ」を参照）で設定する。

## 利用例

本機能の利用例を以下に示す。

### 1件のメール送信

```golang
package service

// (1) インポート
import (
    "context"

    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/mail"
)

func (s *sampleServiceImpl) SendHelloMail(ctx context.Context) (string, error) {
    // (2) メール送信情報の作成
    input := mail.SendMailInput{
        FromAddress:          "example_from@example.com",
        ToAddresses:          []string{"toyosu_taro@example.com"},
        CcAddresses:          []string{"toyosu_hanako@example.com"},
        Subject:              "サンプルメール",
        BodyHTML:             "<h1>豊洲太郎さん！</h1><p>あなたの好きな動物は犬ですね！</p>",
        BodyText:             "豊洲太郎さん！\nあなたの好きな動物は犬ですね！",
        ConfigurationSetName: "sample_configuration_set",
    }

    // (3) メール送信
    messageID, err := s.mailClient.SendMail(ctx, input)
    if err != nil {
        return "", err
    }
    return messageID, nil
}
```

- （1） パッケージをインポートする。
- （2） メール送信情報を作成する。設定セット名には、システム基盤で作成した設定セット名を指定する（「[システム基盤とのインタフェース](#システム基盤とのインタフェース)」を参照）。
- （3） メールを送信し、メッセージIDを受け取る。

### インラインテンプレートを使った1件のメール送信

```golang
// (1) テンプレートデータ（JSONのキー名は、テンプレートのプレースホルダと一致させる）
type Human struct {
    Name           string `json:"name"`
    FavoriteAnimal string `json:"favoriteAnimal"`
}

func (s *sampleServiceImpl) SendHelloMailTemplate(ctx context.Context) (string, error) {
    // (2) メール送信テンプレート情報の作成
    input := mail.SendMailTemplateInput{
        FromAddress:  "example_from@example.com",
        ToAddresses:  []string{"toyosu_taro@example.com"},
        Subject:      "サンプルメール",
        TemplateHTML: "<h1>{{name}}さん！</h1><p>あなたの好きな動物は{{favoriteAnimal}}ですね！</p>",
        TemplateText: "{{name}}さん！\nあなたの好きな動物は{{favoriteAnimal}}ですね！",
        TemplateData: Human{Name: "豊洲太郎", FavoriteAnimal: "犬"},
    }

    // (3) メール送信
    messageID, err := s.mailClient.SendInlineTemplatedMail(ctx, input)
    if err != nil {
        return "", err
    }
    return messageID, nil
}
```

- （1） テンプレートデータの構造体を定義する。JSONのキー名は、テンプレートのプレースホルダ名と一致させる。
- （2） インラインテンプレートとテンプレートデータを指定して、メール送信テンプレート情報を作成する。
- （3） メールを送信し、メッセージIDを受け取る。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

本機能の利用には、システム基盤開発者と連携して、SESの環境構築が必要である。

SESの設定セットを使用すると、バウンス数や苦情数などのメール送信に関するメトリクスの取得、アラート通知、送信元IPの専用IP化、用途ごとの設定の分離などができる。

システム基盤で作成した設定セット名は、本機能のAPIの入力として渡す必要があるため、【[FW_G_BACKEND_11 プロパティ管理](./FW_G_BACKEND_11_プロパティ管理_ソフトウェアフレームワーク機能設計書.md)】（AppConfigまたは環境変数）で業務APが受け取れるようにすること。

### 利用するDBテーブル

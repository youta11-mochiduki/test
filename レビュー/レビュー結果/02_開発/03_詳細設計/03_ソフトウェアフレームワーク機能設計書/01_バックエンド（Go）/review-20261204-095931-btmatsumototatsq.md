# 修正計画: ソフトウェアフレームワーク機能設計書 バックエンド（Go）FW_G_BACKEND_01〜30

- 作成日時: 2026-12-04 09:59:31
- レビュー対象ブランチ: feature/apinfra/design-FW_G_BACKEND_sync
- 対象: source（`review` の `-s` / `-d`。`apply` は source のみ対象）
- 対象ファイル（`02_開発/03_詳細設計/03_ソフトウェアフレームワーク機能設計書/source/01_バックエンド（Go）/` 配下。以下、指摘の「対象」では `FW_G_BACKEND_xx` の部分だけを書く）:
  - FW_G_BACKEND_01_オンラインAP実行制御（API Gateway）_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_02_ディレード処理AP実行制御（SQS）_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_03_バッチAP実行制御（EventBridge）_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_04_フロー処理AP実行制御（Step Functions）_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_05_入力チェック_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_06_集約例外ハンドリング_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_07_リトライ制御_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_09_ロギング_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_10_メッセージ管理_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_11_プロパティ管理_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_12_ディレード処理実行依頼_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_13_DBアクセス制御（RDB）_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_14_オブジェクトストレージアクセス_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_15_ユーザ管理・認証・認可_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_16_メール送信_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_17_HTTPクライアント_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_18_文字列ユーティリティ_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_19_CSVユーティリティ_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_20_JSONユーティリティ_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_21_XMLユーティリティ_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_22_ハッシュユーティリティ_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_23_JWTユーティリティ_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_24_日付ユーティリティ_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_25_UUID発行_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_26_システム時刻取得_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_27_分散トレーシング_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_28_重複実行制御_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_29_テスト支援_ソフトウェアフレームワーク機能設計書.md
  - FW_G_BACKEND_30_ファイル暗号化・復号_ソフトウェアフレームワーク機能設計書.md
- 適用した観点表（版）: common 1.0、software-framework-design 1.0、体裁チェック 1.0、名称付与基準 1.0
- 用語集（版）: レビュー/チェック観点表/glossary.md 1.0
- 主な参照先:
  - 雛形: `source/reference/_template/ソフトウェアフレームワーク機能設計書_機能ID_機能名.md`
  - 機能一覧: `02_開発/02_基本設計/03_処理方式設計書/source/別紙_ソフトウェアフレームワーク機能一覧/ソフトウェアフレームワーク機能一覧.md`（以下【機能一覧】）
  - 変換済み参照資料: `source/reference/_generated/go_md/FW_G_COMMON_*`

## 記入方法

1. 各指摘の「判定」を次のいずれかに書き換える。
   - `修正する`: 修正案どおりに修正する。
   - `修正しない`: 修正しない。
   - `手動修正`: AI は修正しない。利用者が自分で修正する。
   - `保留`: 判断が決まるまで変更しない。
2. 修正案と違う内容にしたい場合は、「修正方針」に書く。書かれた内容が修正案より優先する。
3. 用語候補の「判定」を次のいずれかに書き換える。
   - `登録する`: 用語集に追加する。「正式表記」と「使わない表記」は、必要に応じて書き換えてよい。
   - `登録しない`: 用語集に追加しない。
   - `保留`: 判断が決まるまで用語集に追加しない。
4. 記入後、`/review-doc apply <このファイルのパス>` を実行する。

## サマリ

| 重要度 | 件数 |
| --- | --- |
| 重要 | 63 |
| 推奨 | 182 |
| 参考 | 5 |
| 用語候補 | 52 |

※ 指摘1〜20は、複数文書に共通する指摘をまとめたもの。21以降は文書ごとの指摘。

## 確認できなかった項目

- メッセージID・定数（E_EX_9001、E_EX_9003、W_EX_5001、W_EX_8001、W_EX_8002、I_FRAW_0017、0018、W_FRAW_0021、0022、E_FRAW_0006〜0009、i.fraw.0005、i.fraw.0006、w.fraw.0002 など）: メッセージ設計書がリポジトリ内に Markdown で見つからず（`source/reference/java-docx/SWFW_メッセージ設計書.xlsx` のみ）、存在を確認できなかった。書式（I_FRAW_0017 など）は名称付与基準のメッセージID（例: i.A01.0001）と異なる。
- プロパティキー（Y00_GIN_DEBUG_MODE、Y00_TEST_UUID、Y00_TEST_TIME、Y00_IDEMPOTENCY_EXPIRES_AFTER_SECONDS、Y00_FILE_CRYPTO_KEY_*、Y00_RDB_*、Y00_S3_*、Y00_COGNITO_*、Y00_MAIL_CONCURRENCY など）: プロパティ一覧が見つからず、登録を照合できなかった。
- テーブル定義（重複チェックテーブル duplication_check、SQSメッセージIDテーブル）: テーブル一覧・テーブル定義書が見つからず、データモデリングの設計書との整合を確認できなかった。
- FW_G_BACKEND_06:74, 150, 167 の `logging.LogError`: FW_G_BACKEND_09 の API仕様に見つからない（ErrorWithUnexpectedError 等のみ）。名前の不一致かは判断できなかった。
- FW_G_BACKEND_06:190 の環境名「本番、ステージング、ステージング2A」、FW_G_BACKEND_09:290 の ENV 値「stg2-a」: 環境一覧が見つからず照合できなかった。
- FW_G_BACKEND_02:127 のコンテキストキー `DelayedHandlerInfoKey` を「削除時間」と説明している点と、FW_G_BACKEND_08 の Y00_SQSCONFIG_TTLDURATION との関係。
- FW_G_BACKEND_08:403 の「定期削除ジョブ」: ジョブID、実行周期、管理主体がどの文書にも見つからない。
- FW_G_BACKEND_08:45, 137 の `TransactionalDelayedAccessor`: 使用例と他文書に出てこず、DelayedTemplate との違いを確認できなかった。
- FW_G_BACKEND_09:356, 365, 544 のカテゴリ値（prescription、dispensing、duplicate-medications-check）: FW_G_COMMON_06 と同じ値で、参照元案件の値が残っている可能性があるが、根拠を確認できなかった。
- FW_G_BACKEND_09:346, 360 の request_body_size（APIGatewayProxyRequest の Body のサイズ）: FW_G_BACKEND_01 は Lambda Web Adapter と Gin の構成で、取得可否を確認できなかった。
- FW_G_BACKEND_10:18, 20, 179 の外部リンク（guideline リポジトリ）と、10:294 の「実装のcode.go」: 参照先を確認できなかった。
- FW_G_BACKEND_13:162 のページ内リンク（`#rds-proxy利用時の注意ピン留め`）、13:191 の他文書アンカー（`#トランザクション管理のapi仕様`）: ビルド設定（mkdocs.yml 等）が見つからず、slug 規則で解決するか確認できなかった。
- FW_G_BACKEND_14:127 の sdkhttpclient を定義している設計書、FW_G_BACKEND_16:251 のタイムアウトの設定先: 特定できなかった。
- FW_G_BACKEND_15 の CognitoProxy、FW_G_BACKEND_16 の MailClient、FW_G_BACKEND_22:155 の `ac.GetHash()` を ApplicationContext から取得するメソッド: FW_G_BACKEND_01 に記述がない。
- FW_G_BACKEND_18:135, 174 の golang.org/x/text/width による単独の半角濁点（U+FF9E）・半濁点（U+FF9F）の変換結果: width は Unicode の互換分解に基づくため、結合用の U+3099・U+309A に変わる可能性がある（05:187 でも結合用の濁点・半濁点を扱っている）。Java版（TERASOLUNA FullHalfConverter）の結果（U+309B ゛、U+309C ゜）と一致するかは、ライブラリを実際に動かさないと確認できない（元の指摘 179 を取り下げてここに移した）。
- FW_G_BACKEND_20:49「最後のデータの後には、改行コードを付けない」が NDJSON の仕様に合うか。
- FW_G_BACKEND_21: cgo で動的リンクする場合の Lambda 実行環境への libxml2 の配置方法（Lambda レイヤ、静的リンクなど）、および Init／Cleanup を呼び出しごとに行う方式で並行呼び出しが問題ないか。
- FW_G_BACKEND_23:123「Java版（nimbus-jose-jwt）では、フレームワークが署名検証を行う」: `source/02_バックエンド（Java）/` に設計書がなく、根拠を確認できなかった。
- FW_G_BACKEND_24 のパッケージ jdate のインポートパス: 文書に記載がなく、参照先も見つからなかった。
- FW_G_BACKEND_20／22 のパッケージ名 `json`・`hash` が Go 標準パッケージ名と重なる点の別名規約: 規約が見つからなかった。
- FW_G_BACKEND_29 の「Floci」が FW_G_BACKEND_14 の「AWS Emulator」と同じものか。
- FW_G_BACKEND_04 の Lambda が SimpleLambdaHandler を使うかどうか（FW_G_BACKEND_28:245 の「それ以外のハンドラでは、エラーのまま返す」との関係）。
- 雛形の「API一覧」の物理名は「Word の相互参照で 3.1 API仕様へリンク」とされているが、Markdown での代替（アンカーリンク等）の運用ルールが見つからなかった。
- document-metadata.json は対象フォルダにないため、改版履歴・documentTitle の照合は行っていない。
- 参照資料（`_generated/go_md/FW_G_COMMON_*`）との主な食い違い（観点表 4. により「確認」として報告。意図した変更かを確認すること）:
  - 01 ↔ COMMON_01: COMMON は aws-lambda-go-api-proxy（ginadapter）と APITriggeredLambdaHandlerFunc、BACKEND は AWS Lambda Web Adapter と http.Handler（機能一覧の実現方式には BACKEND が合う）。DuplicationCheck の使用箇所も変更（BACKEND は FW_G_BACKEND_28 と整合）。
  - 03 ↔ COMMON_03: events.EventBridgeEvent／event.ID → input.SchedulerEvent／ExecutionID。
  - 04 ↔ COMMON_04: events.EventBridgeEvent → SampleEvent.ExecutionID。"EBSF" はそのまま残っている（指摘 37）。
  - 06 ↔ COMMON_07: BACKEND でエラー種類と処理の表、panic の回復、二重ラップの検査を追加。
  - 07 ↔ COMMON_24: COMMON は利用ライブラリ「なし。」、BACKEND は aws-sdk-go-v2 とリトライ戦略を追加。
  - 08 ↔ COMMON_25: COMMON は DynamoDB トランザクション前提（TTL 自動削除、Y00_DYNAMODBCONFIG_TTLDURATION）、BACKEND は RDB 前提（定期削除ジョブ、Y00_SQSCONFIG_TTLDURATION）。
  - 12 ↔ COMMON_09: BACKEND で DelayedTemplate と SendTo* を追加。概要は COMMON_09 と同文のまま。
  - 14 ↔ COMMON_15: ローカル実行が minio → AWS Emulator。実現方式（排他制御等）を追加。API仕様の型誤り・排他オプション漏れは COMMON_15 から継承。
  - 17 ↔ COMMON_17: TokenAPI 認証と Y00_HTTPCLIENT_OQS_* を削除、X-Ray SDK → otelhttp、RegisterResponseHandler の引数変更、RetryPolicy 追加。
  - 19 ↔ COMMON_13: BACKEND で出力・Shift_JIS 変換・行単位の読み込みを追加。
  - 20 ↔ COMMON_12: BACKEND で NDJSON 出力（WriteNDJSON）を追加。
  - 21 ↔ COMMON_11: COMMON は「パース処理を行う」、BACKEND は「パースは対象外」。構造体名 xsdvalidateImpl → XsdvalidateImpl。
  - 22 ↔ COMMON_19: 利用ライブラリ「なし」→ crypto/sha256・fmt。NewHash を追加。
  - 23 ↔ COMMON_18: golang-jwt v4 → v5。GetClaimsFromJwtUnverifiedIdtoken の説明変更。「内部医療機関番号について」「クレームの設定内容について」の節を削除。
  - 25 ↔ COMMON_21: テスト用 UUID が TEST_UUID（環境変数）→ Y00_TEST_UUID（プロパティ）。GetUuidV7、NewUuid を追加。
  - 26 ↔ COMMON_22: COMMON の WARNING（ApplicationContext の Date を使うこと）と、Y00_TEST_TIME はローカルのみとする注記が BACKEND にない。
  - 27 ↔ COMMON_26: AWS X-Ray SDK → OpenTelemetry と ADOT。
  - 28 ↔ COMMON_28: COMMON の対象にある DynamoDB Streams、Kinesis、Step Functions（EBSF）が BACKEND にない。
  - 29 ↔ COMMON_29: DynamoDB → Aurora、DynamoDB Local → Floci。AssertObjectList の引数の不一致は COMMON から継承。
  - 13・15・16・18・24・30 には対応する FW_G_COMMON がない。FW_G_COMMON_20（年齢計算）に対応する FW_G_BACKEND 文書はない。

## 指摘

### 1. [推奨] 構造: 見出し構成が雛形と異なる（全30文書）

- 対象: FW_G_BACKEND_01〜30（代表: FW_G_BACKEND_25:131）
- 原文:
  > ## 使用例
- 指摘内容: 雛形は「## 機能概要（### 概要、### API一覧）」「## 機能実現方式（### 利用ライブラリ、### コンポーネント構成、### 実現方式）」「## 機能詳細（### API仕様、### プロパティ／環境変数）」「## 利用例」「## その他（### システム基盤とのインタフェース、### 利用するDBテーブル）」の順。各文書には次の差がある。
  - 「## 機能実現方式」がなく、利用ライブラリ・コンポーネントが「## 機能概要」の下にある（01〜05、07〜14、17〜30）。実現方式が「## 機能詳細」の下にある（21、22、24）。
  - 「### API一覧」がない（01〜05、07〜14、17、18、20、23、28、29）。
  - 見出し名が「コンポーネント」（雛形は「コンポーネント構成」）、「プロパティ」（雛形は「プロパティ／環境変数」）、「設定項目」（19）、「使用例」（雛形は「利用例」）になっている。15・16 は利用例が H3。14・17 は利用例の小見出しが地の文。
  - 「### システム基盤とのインタフェース」「### 利用するDBテーブル」がない（01、03〜13、17〜26、29、30。09 は「利用するDBテーブル」のみなし）。
- 根拠: 雛形 ソフトウェアフレームワーク機能設計書_機能ID_機能名.md、software-framework-design.md「1. 記載構成」、「1.2 API一覧」「5.1 システム基盤とのインタフェース」の記述ガイド
- 修正案: 各文書の見出しを雛形の順（機能概要／概要・API一覧、機能実現方式／利用ライブラリ・コンポーネント構成・実現方式、機能詳細／API仕様・プロパティ／環境変数、利用例、その他／システム基盤とのインタフェース・利用するDBテーブル）に並べ替え、「## 使用例」は「## 利用例」にする。該当しない見出しには「なし。」と書く。全文書共通のため、方針を決めてから一括で直すことを推奨する。
- 判定: 修正する
- 修正方針:案通り（FW_G_BACKEND_04 の分は、現状使わない見込みのため保留し、修正しない。）
- 結果: FW_G_BACKEND_04: 未適用（修正方針により保留）／FW_G_BACKEND_21: 適用済／FW_G_BACKEND_22: 適用済／FW_G_BACKEND_23: 適用済／FW_G_BACKEND_24: 適用済／FW_G_BACKEND_25: 適用済／FW_G_BACKEND_26: 適用済／FW_G_BACKEND_27: 適用済／FW_G_BACKEND_28: 適用済／FW_G_BACKEND_29: 適用済／FW_G_BACKEND_30: 適用済／FW_G_BACKEND_01: 適用済／FW_G_BACKEND_02: 適用済／FW_G_BACKEND_03: 適用済／FW_G_BACKEND_05: 適用済／FW_G_BACKEND_06: 適用済／FW_G_BACKEND_07: 適用済／FW_G_BACKEND_08: 適用済／FW_G_BACKEND_09: 適用済／FW_G_BACKEND_10: 適用済／FW_G_BACKEND_11: 適用済／FW_G_BACKEND_12: 適用済／FW_G_BACKEND_13: 適用済／FW_G_BACKEND_14: 適用済／FW_G_BACKEND_15: 適用済／FW_G_BACKEND_16: 適用済／FW_G_BACKEND_17: 適用済／FW_G_BACKEND_18: 適用済／FW_G_BACKEND_19: 適用済／FW_G_BACKEND_20: 適用済

### 2. [推奨] 粒度: API仕様がAPIごとのH4見出し（事前条件・入力情報・出力情報・処理ロジック・例外）で書かれていない

- 対象: FW_G_BACKEND_01:181、02:92、03:82、04:43、05:238、06:198、08:164, 172, 203、09:185-282、10:128、11:155、12:123、13、14:175-342、15、17:108-135、20:37、21、22、24、25:104、26:109、28:115、29:99、30:143
- 原文:
  > | No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
- 指摘内容: 複数APIの関数・引数・戻値を1つの表にまとめており、事前条件、処理ロジック、例外（エラーの発生条件と扱い）が書かれていない。入力情報の「必須」列や引数の物理名もない。FW_G_BACKEND_18 は APIごとに H4/H5 で書いている。
- 根拠: software-framework-design.md「2. 記載粒度」「3. 記述の具体性（異常系）」、雛形「#### ＜クラス名・メソッド名等＞」、FW_G_BACKEND_18:86-139
- 修正案: APIごとに「#### <レシーバ型>.<関数名>」を置き、「##### 事前条件／##### 入力情報（項目名・型・必須・説明・制約）／##### 出力情報（項目名・型・説明）／##### 処理ロジック／##### 例外」を書く。該当しない項目は「なし。」と書く。
- 判定: 修正する
- 修正方針:案通り（FW_G_BACKEND_04 の分は、現状使わない見込みのため保留し、修正しない。）
- 結果: FW_G_BACKEND_04: 未適用（修正方針により保留）／FW_G_BACKEND_21: 適用済／FW_G_BACKEND_22: 適用済／FW_G_BACKEND_23: 適用済（対象の一覧に23はないが、指摘1と同じ内容のため利用者の指示で適用）／FW_G_BACKEND_24: 適用済／FW_G_BACKEND_25: 適用済／FW_G_BACKEND_26: 適用済／FW_G_BACKEND_28: 適用済／FW_G_BACKEND_29: 適用済／FW_G_BACKEND_30: 適用済／FW_G_BACKEND_01: 適用済／FW_G_BACKEND_02: 適用済／FW_G_BACKEND_03: 適用済／FW_G_BACKEND_05: 適用済／FW_G_BACKEND_06: 適用済／FW_G_BACKEND_08: 適用済／FW_G_BACKEND_09: 適用済／FW_G_BACKEND_10: 適用済／FW_G_BACKEND_11: 適用済／FW_G_BACKEND_12: 適用済／FW_G_BACKEND_13: 適用済／FW_G_BACKEND_14: 適用済／FW_G_BACKEND_15: 適用済／FW_G_BACKEND_16: 適用済／FW_G_BACKEND_17: 適用済／FW_G_BACKEND_20: 適用済／FW_G_BACKEND_18: 未適用（既にAPIごとのH4・H5で記載済みのため。列は指摘180で修正）

### 3. [推奨] 用語: 用語集の「使わない表記」である「インターフェイス」を使っている

- 対象: FW_G_BACKEND_01:45, 183, 187、03:264、04:167、05:80、06:113, 140, 141, 147、08:108, 136-148, 527, 530、09:112, 142、10:89、11:109, 139, 141、12:75, 103, 108, 110, 115、14:88, 122, 125, 126、15:79、16:201、17:93, 95, 98、21:68, 97、22:45, 76, 104, 106, 116, 117、24:85、25:35, 68, 96, 109、26:30, 70, 100, 113, 145, 151、28:72, 102, 108, 123、30:11, 47, 48, 92, 131, 134, 147-150, 204, 210
- 原文:
  > LegendIf("インターフェイス"):::iface
- 指摘内容: 用語集の正式表記は「インタフェース」。01、06、10、15、28 では同じ文書内で「インタフェース」とも書いており、揺れている。
- 根拠: glossary.md「インタフェース｜インターフェース、インターフェイス」
- 修正案: 「インターフェイス」をすべて「インタフェース」にする（例: `LegendIf("インタフェース"):::iface`）。
- 判定: 修正する
- 修正方針:案通り（FW_G_BACKEND_04 の分は、現状使わない見込みのため保留し、修正しない。）
- 結果: FW_G_BACKEND_04: 未適用（修正方針により保留）／FW_G_BACKEND_21: 適用済／FW_G_BACKEND_22: 適用済／FW_G_BACKEND_24: 適用済／FW_G_BACKEND_25: 適用済／FW_G_BACKEND_26: 適用済／FW_G_BACKEND_28: 適用済／FW_G_BACKEND_30: 適用済／FW_G_BACKEND_01: 適用済／FW_G_BACKEND_03: 適用済／FW_G_BACKEND_05: 適用済／FW_G_BACKEND_06: 適用済／FW_G_BACKEND_08: 適用済／FW_G_BACKEND_09: 適用済／FW_G_BACKEND_10: 適用済／FW_G_BACKEND_11: 適用済／FW_G_BACKEND_12: 適用済／FW_G_BACKEND_13: 適用済／FW_G_BACKEND_14: 適用済／FW_G_BACKEND_15: 適用済／FW_G_BACKEND_16: 適用済／FW_G_BACKEND_17: 適用済

### 4. [推奨] 用語: 用語集の「使わない表記」である「ユーザー」「サーバー」を使っている

- 対象: FW_G_BACKEND_05:7、15:19, 27, 51, 122（ユーザー）、17:153, 259, 279（サーバー）
- 原文:
  > ユーザーが入力した値や外部システムから受信した、電文、ファイルの値等、妥当かどうかを検証する機能を提供する。
- 指摘内容: 用語集の正式表記は「ユーザ」「サーバ」。15 は 7・26 行ほかで「ユーザプール」と書いており、同じ文書内でも揺れている。
- 根拠: glossary.md「ユーザ｜ユーザー」「サーバ｜サーバー」
- 修正案: 05:7 は「ユーザが入力した値や外部システムから受信した電文、ファイル等の値について、妥当性を検証する機能を提供する。」、15 は「Cognitoユーザプールオーサライザー」、17 は「サーバ」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_05: 適用済／FW_G_BACKEND_15: 適用済／FW_G_BACKEND_17: 適用済

### 5. [推奨] リンク: 他文書への参照に【】、同一文書内の参照に「」を使っていない

- 対象: FW_G_BACKEND_02:24, 81-83, 127, 139, 150, 154, 221, 234, 235、03:14, 71, 73, 89, 160, 166, 168, 175, 248、04:11, 29, 35, 50, 61, 152、05:22, 24, 109, 132, 218, 379、06:48, 50, 164, 165, 174, 176、07:11, 67, 83, 84、08:143, 144, 148, 150, 228, 262, 387、09:33, 45, 340、10:18, 20, 179、12:155, 162、13:26, 106, 138, 177, 186, 190, 191、15:27, 123, 124, 139, 144, 169, 242-245、16:46、17:23, 99, 403, 406、18:217、19:170, 207、22:37、26:102、28:11, 33, 227, 245, 254, 265, 288, 306、30:11, 136
- 原文:
  > - HTTP通信のリトライ（「[FW_G_BACKEND_17 HTTPクライアント](./FW_G_BACKEND_17_HTTPクライアント_ソフトウェアフレームワーク機能設計書.md)」で実施）
- 指摘内容: 他文書への参照を「」で囲む、括弧なし、ID なし（08:228, 387、28:288, 306）、リンクなし（17:99, 403、18:217）と書き方が混在している。02:24, 127 は「トランザクション」と略しており、機能名とも一致しない。同一文書内の参照（19:207、28:227, 265）に「」がない。10 は名称付与基準へのリンク表示名が「名称付与基準」と「10_名称付与基準」で揺れている。
- 根拠: 体裁チェック.md「同一文書内の参照はカギカッコ「」…他文書への参照は墨付カッコ【】」
- 修正案: 他文書は「【[FW_G_BACKEND_xx 機能名](./…md)】」、同一文書内は「「[見出し名](#アンカー)」」に統一する（例: 「【[FW_G_BACKEND_17 HTTPクライアント](./FW_G_BACKEND_17_HTTPクライアント_ソフトウェアフレームワーク機能設計書.md)】で実施」）。18:217 は「【[FW_G_BACKEND_05 入力チェック](./FW_G_BACKEND_05_入力チェック_ソフトウェアフレームワーク機能設計書.md)】で定義する縮退対象文字（8文字）と同一とする。」、22:37 は「Date（【[FW_G_BACKEND_26 システム時刻取得](./FW_G_BACKEND_26_システム時刻取得_ソフトウェアフレームワーク機能設計書.md)】）を利用する。」にする。
- 判定: 修正する
- 修正方針:案通り（FW_G_BACKEND_04 の分は、現状使わない見込みのため保留し、修正しない。）
- 結果: FW_G_BACKEND_04: 未適用（修正方針により保留）／FW_G_BACKEND_22: 適用済／FW_G_BACKEND_26: 適用済／FW_G_BACKEND_28: 適用済／FW_G_BACKEND_30: 適用済／FW_G_BACKEND_02: 適用済／FW_G_BACKEND_03: 適用済／FW_G_BACKEND_05: 適用済／FW_G_BACKEND_06: 適用済／FW_G_BACKEND_07: 適用済／FW_G_BACKEND_08: 適用済／FW_G_BACKEND_09: 適用済／FW_G_BACKEND_10: 適用済／FW_G_BACKEND_12: 適用済／FW_G_BACKEND_13: 適用済／FW_G_BACKEND_14: 適用済／FW_G_BACKEND_15: 適用済／FW_G_BACKEND_16: 適用済／FW_G_BACKEND_17: 適用済／FW_G_BACKEND_18: 適用済／FW_G_BACKEND_19: 適用済

### 6. [推奨] 表記ゆれ: 「本サービス」と書いている（本機能を指す）

- 対象: FW_G_BACKEND_01:336、02:225、03:319、04:220、05:252, 383、06:517、07:108、08:525, 529、09:639、10:336、11:190, 256、12:225、13:295、14:382, 683、15:228、16:314、17:747、18:320、25:197、26:166、28:393、29:493、30:234
- 原文:
  > その他の本サービスに係る特記すべき事項を以下に示す。
- 指摘内容: 本文では「本機能」と書いている。業務の「サービス（Service）」層とも紛らわしい。16:17 は「当機能」と書いている。
- 根拠: common.md 1.（同じ概念を複数の語で書かない）
- 修正案: 「その他の本機能に係る特記すべき事項を以下に示す。」（14:382 は「本機能の利用例を以下に示す。」、16:17 は「- 本機能には、ファイルを添付する機能はない。」）
- 判定: 修正する
- 修正方針:「本機能」に統一（FW_G_BACKEND_04 の分は、現状使わない見込みのため保留し、修正しない。）
- 結果: FW_G_BACKEND_04: 未適用（修正方針により保留）／FW_G_BACKEND_25: 適用済／FW_G_BACKEND_26: 適用済／FW_G_BACKEND_28: 適用済／FW_G_BACKEND_29: 適用済／FW_G_BACKEND_30: 適用済／FW_G_BACKEND_01: 適用済／FW_G_BACKEND_02: 適用済／FW_G_BACKEND_03: 適用済／FW_G_BACKEND_05: 適用済／FW_G_BACKEND_06: 適用済／FW_G_BACKEND_07: 適用済／FW_G_BACKEND_08: 適用済／FW_G_BACKEND_09: 適用済／FW_G_BACKEND_10: 適用済／FW_G_BACKEND_11: 適用済／FW_G_BACKEND_12: 適用済／FW_G_BACKEND_13: 適用済／FW_G_BACKEND_14: 適用済／FW_G_BACKEND_15: 適用済／FW_G_BACKEND_16: 適用済／FW_G_BACKEND_17: 適用済／FW_G_BACKEND_18: 適用済／FW_G_BACKEND_19: 適用済／FW_G_BACKEND_20: 適用済

### 7. [推奨] 整合性: ソフトウェアフレームワークのモジュールパスが、文書内・文書間・名称付与基準で一致しない

- 対象: FW_G_BACKEND_08:420-421, 469-471、09:451, 508, 566, 619、10:240、11:216、12:167-168、18:262, 297, 310、20:107
- 原文:
  > "kenpoapp-fw-go.git/pkg/delayed"
- 指摘内容: 多くの文書は「gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/…」だが、ホスト部を省いた「kenpoapp-fw-go.git/pkg/…」が混在している（08 は同じ文書内で混在）。また名称付与基準では Go 用 SWFW のリポジトリ名を appbase としている。01 は「gitlab.ere.cicd.local/…/appbase.git」を使っている（指摘 22）。
- 根拠: 名称付与基準.md「6. 被参照系リポジトリ規約」（SWFW（Go/appbase）→ appbase）、FW_G_BACKEND_21:239、22:180、23:142、common.md 1.（パッケージパスを一致させる）
- 修正案: 正式なモジュールパスを決め（現状多数派なら `"gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/…"`）、全文書の import をそのパスに統一する。appbase と異なる場合は名称付与基準の改訂も行う。
- 判定: 修正する。
- 修正方針:`"gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/…"`で良い。レビュー観点表の名称付与基準（Gitリポジトリ）も `C:\Users\btmatsumototatsq\repository\guideline\docs\10_名称付与基準\05_名称付与基準_Gitリポジトリ名.md` の内容で更新が必要
- 結果: FW_G_BACKEND_08: 適用済／FW_G_BACKEND_12: 適用済／FW_G_BACKEND_18: 適用済／FW_G_BACKEND_20: 適用済／FW_G_BACKEND_09: 適用済（既に統一済み）／FW_G_BACKEND_10: 適用済（既に統一済み）／FW_G_BACKEND_11: 適用済（既に統一済み）／名称付与基準（観点表）: 適用済（guideline の main の名称付与基準と、CI/CD設計書の別紙_リポジトリ設計（HEAD）から観点表を作り直し、version 2.0 にした）

### 8. [推奨] 表記ゆれ: 誤字「ommited」

- 対象: FW_G_BACKEND_03:309、04:209、05:268, 292, 336、06:241, 443、09:472 ほか、19:90, 98、20:83, 90
- 原文:
  > // ommited
- 指摘内容: 綴りの誤り。03:230、21:242 などでは「omitted」と書いている。
- 根拠: 体裁チェック.md「明らかな誤字脱字がないこと」
- 修正案: 「// omitted」
- 判定: 修正する
- 修正方針:案通り（FW_G_BACKEND_04 の分は、現状使わない見込みのため保留し、修正しない。）
- 結果: FW_G_BACKEND_04: 未適用（修正方針により保留）／FW_G_BACKEND_03: 適用済／FW_G_BACKEND_05: 適用済／FW_G_BACKEND_06: 適用済／FW_G_BACKEND_09: 適用済／FW_G_BACKEND_19: 適用済／FW_G_BACKEND_20: 適用済

### 9. [推奨] 表記ゆれ: 「シグニチャ」（雛形は「シグネチャ」）

- 対象: FW_G_BACKEND_01:192、02:97, 99、03:92, 94
- 原文:
  > #### http.Handlerのシグニチャ
- 指摘内容: 雛形では「メソッドシグネチャ」と書いている。
- 根拠: 雛形 22行
- 修正案: 「#### http.Handlerのシグネチャ」（他の箇所も「シグネチャ」）
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_01: 適用済／FW_G_BACKEND_02: 適用済／FW_G_BACKEND_03: 適用済

### 10. [推奨] 整合性: 使用例の Service 構造体名が名称付与基準（camelCase＋Impl）に従っていない

- 対象: FW_G_BACKEND_08:475、09:458、11:224、12:177、22:187-199
- 原文:
  > type sampleService struct {
- 指摘内容: Service の構造体名は「Serviceインターフェース名のcamelCase化 + "Impl"」。FW_G_BACKEND_10:248 は sampleServiceImpl と書いており、文書間でも揺れている。
- 根拠: 名称付与基準.md「名称付与基準（物理名: Go）」3.3 No.9
- 修正案: 「type sampleServiceImpl struct {」にし、New の戻り値（&sampleServiceImpl{…}）とレシーバも合わせる。
- 判定: 修正不要
- 修正方針:サンプルコードであるため
- 結果: 未適用（判定: 修正不要）

### 11. [推奨] 用語: 「前提条件」の見出しの下で「事前条件」と書いている

- 対象: FW_G_BACKEND_05:30、28:15
- 原文:
  > 事前条件を以下に示す。
- 指摘内容: 見出し（### 前提条件）と本文の語が一致していない。25、26、29、30 は「前提条件を以下に示す。」と書いている。
- 根拠: 同文書 05:28、28:13、FW_G_BACKEND_25:15
- 修正案: 「前提条件を以下に示す。」
- 判定: 修正する
- 修正方針:そもそも前提条件がないので「前提条件を以下に示す。」自体いらない。
- 結果: FW_G_BACKEND_28: 適用済（「事前条件を以下に示す。」を削除）／FW_G_BACKEND_05: 適用済（「事前条件を以下に示す。」を削除）

### 12. [推奨] 整合性: 利用ライブラリに AWS X-Ray SDK が載っており、分散トレーシングの方式（OpenTelemetry）と矛盾する

- 対象: FW_G_BACKEND_12:24, 70, 112、14:28, 81, 94, 129
- 原文:
  > | 2 | github.com/aws/aws-xray-sdk-go | AWS X-Rayを使用する。 |
- 指摘内容: FW_G_BACKEND_27 は AWS SDK の呼び出しを otelaws で計装し、ADOT Collector へ送信すると定めており、X-Ray SDK は使っていない。FW_G_BACKEND_17 も X-Ray SDK を otelhttp に置き換えている。12 は /v2 付き（24行）と /v2 なし（70、112行）でパスも揺れている。
- 根拠: FW_G_BACKEND_27:18, 33-38, 75、FW_G_BACKEND_13 コンポーネント一覧
- 修正案: 「| 2 | go.opentelemetry.io/contrib/instrumentation/github.com/aws/aws-sdk-go-v2/otelaws | AWS SDKの呼び出しをOpenTelemetryで計装する（【FW_G_BACKEND_27 分散トレーシング】の方式）。 |」に置き換え、図とコンポーネント一覧も同じように直す。X-Ray SDK を使い続ける場合は、パスを統一し FW_G_BACKEND_27 との関係を書く。
- 判定: 既に修正済みのため修正しない
- 修正方針:
- 結果: 未適用（判定: 既に修正済みのため修正しない）

### 13. [推奨] 表記ゆれ: テーブル名が「SQSメッセージIDテーブル」「キューメッセージIDテーブル」「メッセージIDテーブル」に揺れている

- 対象: FW_G_BACKEND_02:12, 24, 80, 122, 127, 131, 234、08:138, 385, 389, 396
- 原文:
  > メッセージIDテーブルのステータスを complete に更新し
- 指摘内容: 同じテーブルを 02 は「キューメッセージIDテーブル」、08 は「SQSメッセージIDテーブル」「メッセージIDテーブル」と呼んでいる。物理名も書かれていない。
- 根拠: common.md 1.（同じ項目を文書間で別の名称で書かない）
- 修正案: 名称を1つに決め（例: SQSメッセージIDテーブル）、02 と 08 の全箇所を統一する。08:385 は「SQSメッセージIDテーブルのステータスを complete に更新し」にする。物理名は「利用するDBテーブル」（指摘 77）に書く。
- 判定: 修正する
- 修正方針:「キューメッセージIDテーブル」に統一
- 結果: FW_G_BACKEND_02: 適用済（既に「キューメッセージIDテーブル」に統一済み）／FW_G_BACKEND_08: 適用済

### 14. [推奨] 整合性: RDBアクセサのインタフェース名が 08（Accessor）と 13（RDBAccessor）で一致しない

- 対象: FW_G_BACKEND_08:64, 92-93, 143、13:57, 100, 101, 113, 117-120
- 原文:
  > Accessor("Accessor"):::iface
- 指摘内容: 08 は db パッケージの「Accessor」、13 は「RDBAccessor」と書いている。13 はパッケージ名を書いていない（125行は「dbパッケージ」）。
- 根拠: FW_G_BACKEND_08:63-64, 143、FW_G_BACKEND_13 コンポーネント一覧 No.3
- 修正案: 名称を1つに決め（例: `db.RDBAccessor`）、08 は「RDBAccessor("RDBAccessor"):::iface」「| 9 | RDBAccessor |」、13 は「| 3 | RDBAccessor | RDB接続を管理するインタフェース（dbパッケージ）。`*sql.DB` を提供する。 |」にする。
- 判定: 修正する
- 修正方針:「RDBAccessor」で統一
- 結果: FW_G_BACKEND_08: 適用済／FW_G_BACKEND_13: 適用済

### 15. [推奨] 具体性: 未確定の事項を【TODO】で書いていない

- 対象: FW_G_BACKEND_01:347、13:140, 161、15:128, 152, 163、17:399, 411
- 原文:
  > ※以下の物理名と既定値は、案である。
- 指摘内容: 未確定の事項は【TODO】と書き、確定を待つ理由を併記する決まり。15:163 は「対象外とする」と言い切った直後に「対象に含めるかは、実装前に確認する」と書いており、矛盾して読める。
- 根拠: common.md 5.
- 修正案: 13:140 は「【TODO】以下の物理名と既定値は案である。性能試験の結果とプロパティ一覧の確定後に見直す。」、01:347 は「…【TODO】要否は実機検証の結果で確定する。」、15:128 は「【TODO】検証するトークンの種類（IDトークン／アクセストークン）は、オーサライザーの設定の確定後に決める。」、15:163 は断定文と「【TODO】対象に含めるかは、基盤グループとの役割分担の確定後に決める。」に分ける、17:411 は「【TODO】リクエストID（X-Eps-Root-Request-Id）に本番で設定する値の取得方法は、連携先との仕様調整後に決める（現状はダミー値 dummy_request_id）。」にする（17:399 も同様）。
- 判定: 修正する
- 修正方針: 13:140 は「※以下の物理名と既定値は、案である。」を行削除、01:347 は「要否は実機で確認する。」の部分を削除、15:128 はどちらでも検証可能なので行削除してよい、15:163 は「対象に含めるかは、実装前に確認する。」の部分を削除、17:399 は「※TLSの最低バージョンと、接続先の証明書をLambdaのルート証明書ストアで検証できることは、業務側で接続先ごとに確認する。」、17:411 は別件で修正済みなので対応不要にする
- 結果: FW_G_BACKEND_01: 適用済／FW_G_BACKEND_17: 適用済／FW_G_BACKEND_13: 適用済（13:140を削除。13:161は修正方針で触れていないため残した）／FW_G_BACKEND_15: 適用済（15:128を削除し、15:163の後半を削除。15:152は修正方針で触れていないため残した）／FW_G_BACKEND_17（17:411）: 未適用（修正方針: 別件で修正済みのため対応不要）

### 16. [推奨] 構造: コードブロックに言語の指定がない

- 対象: FW_G_BACKEND_17:368, 376, 386, 425, 445、21:136, 220
- 原文:
  > validerrors.Messages[0] = "message: Element 'Version'
- 指摘内容: コードブロックの言語が指定されていない。
- 根拠: common.md 5.
- 修正案: 17:368, 376, 386, 445 は「```json」、17:425 は「```go」、21:136, 220 は「```text」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_21: 適用済／FW_G_BACKEND_17: 適用済

### 17. [推奨] 表記ゆれ: 「なし」に句点がない

- 対象: FW_G_BACKEND_18:90, 112, 118, 141, 147, 170, 199, 238, 324, 328、23:129
- 原文:
  > なし
- 指摘内容: 雛形と他の文書は「なし。」と書いている。
- 根拠: 雛形 150行、software-framework-design.md 2.（該当しない項目は「なし。」）
- 修正案: 「なし。」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_23: 適用済／FW_G_BACKEND_18: 適用済

### 18. [推奨] 用語: 略語（SWFW、ADOT、OTLP）の正式名称を初出で示していない

- 対象: FW_G_BACKEND_03:120, 146、27:18, 35, 45
- 原文:
  > 実行IDなど、基盤側で定型化する項目は、SWFWの標準の構造体（`input.SchedulerEvent`）として定義する。
- 指摘内容: 略語は初出で正式名称を示す決まり。
- 根拠: common.md 1.（略語は初出で正式名称を示す）
- 修正案: 03:120 は「…ソフトウェアフレームワークの標準の構造体（`input.SchedulerEvent`）として定義する。」、27:45 は「各ソフトウェアフレームワーク機能では」、27:18 は「ADOT（AWS Distro for OpenTelemetry）Collector」、27:35 は「OTLP（OpenTelemetry Protocol）」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_27: 適用済／FW_G_BACKEND_03: 適用済

### 19. [推奨] 体裁: 表の項目番号の列名と番号の書き方が揃っていない

- 対象: FW_G_BACKEND_06:15, 41（#）、17:90（NO）、17:127、21:121（全角「１」）
- 原文:
  > | # | エラーの種類 | 概要 |
- 指摘内容: 項目番号の列名は「No」とする決まり。英数字は原則半角。
- 根拠: 体裁チェック.md「項目番号は、Noの記載とする。」「英数字について、原則半角であること。」
- 修正案: 「| No | エラーの種類 | 概要 |」（06:41 も同じ）、17:90 は「| No | コンポーネント名 | 説明 |」、17:127 は「1.リトライ要否」、21:121 は「XMLのバリデーションで1件以上のエラー」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_21: 適用済／FW_G_BACKEND_06: 適用済／FW_G_BACKEND_17: 適用済

### 20. [推奨] 粒度: プロパティの表の列が雛形（必須、設定値、備考）と異なり、環境変数とプロパティキーが区別されていない

- 対象: FW_G_BACKEND_08:234、09:288、11:181、12:148、14:348、16:247、17:195（2026-12-10 追加: 01:217、08:330、13:142、15:171、25:127、26:123、27:61、28:134、29:185、30:196。レビュー時の対象の書き漏れ。13・15 は「必須」の列はあるが、他の列が雛形と異なる）
- 原文:
  > | No | キー（論理名） | キー（物理名） | 概要 | デフォルト値 |
- 指摘内容: 「必須」の列がない。09 の LOGCONFIG_* と 11 の APPCONFIG_*_URL は環境変数（09:166、11:27）で、Y00_ 形式のプロパティキーIDと同じ表に区別なく並んでいる。
- 根拠: 雛形「| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |」、名称付与基準.md「7. プロパティキーID」
- 修正案: 列を「| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |」にし、備考に取得元（AppConfig、環境変数、設定ファイル）を書く。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_25: 適用済（取得元は利用者の確認により AppConfig）／FW_G_BACKEND_26: 適用済（取得元は本文の記述（AppConfigからのテスト用時刻の取得）により AppConfig）／FW_G_BACKEND_27: 適用済（取得元は本文の記述（Lambda関数の環境変数）により環境変数）／FW_G_BACKEND_28: 適用済（取得元は apconfig 経由のため AppConfig）／FW_G_BACKEND_29: 適用済（取得元は設定ファイル。ローカル実行時のみ使うプロパティのため）／FW_G_BACKEND_30: 適用済（取得元は本文の記述（AppConfigの設定プロファイルから取得）により AppConfig）／FW_G_BACKEND_01: 適用済／FW_G_BACKEND_08: 適用済／FW_G_BACKEND_09: 適用済／FW_G_BACKEND_11: 適用済／FW_G_BACKEND_12: 適用済／FW_G_BACKEND_13: 適用済／FW_G_BACKEND_14: 適用済／FW_G_BACKEND_15: 適用済／FW_G_BACKEND_16: 適用済／FW_G_BACKEND_17: 適用済

### 21. [重要] 整合性: 機能名が機能一覧の機能名と一致しない（01〜04）

- 対象: FW_G_BACKEND_01:1、02:1、03:1、04:1（ファイル名と他文書のリンクも同じ）
- 原文:
  > # ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_01：オンラインAP実行制御（API Gateway））
- 指摘内容: 機能一覧の機能名は No.1「オンラインAP実行制御（Amazon API Gateway）」、No.2「ディレード処理AP実行制御（Amazon SQS）」、No.3「バッチAP実行制御（Amazon EventBridge Scheduler）」、No.4「フロー処理AP実行制御（AWS Step Functions）」。設計書の H1 とファイル名は括弧内の製品名が短い形になっている。
- 根拠: 【機能一覧】バックエンド（Go）No.1〜4、software-framework-design.md「ソフトウェアフレームワーク機能名がソフトウェアフレームワーク機能一覧の機能名と一致していること」
- 修正案: H1 を「# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_01：オンラインAP実行制御（Amazon API Gateway））」にする（02〜04 も機能一覧の名称にする）。ファイル名と他文書のリンクも合わせる。機能一覧のほうを変える方針もありうるため、どちらに合わせるかを判定で決める。
- 判定: 修正する
- 修正方針:機能一覧に合わせる。ファイル名の変更は差分が追えるように「git mv」コマンドで行うこと。（FW_G_BACKEND_04 の分は、現状使わない見込みのため保留し、修正しない。）
- 結果: FW_G_BACKEND_01: 適用済（H1とファイル名を機能一覧の名称にした）／FW_G_BACKEND_02: 適用済（同上）／FW_G_BACKEND_03: 適用済（同上）／他の文書のリンク・機能名: 適用済（bulkcorrect、04、28 の各ブランチで新しい名称に揃えた）

### 22. [重要] 整合性: 01 の import パスとリポジトリの例が、参照元案件の値のまま残っている

- 対象: FW_G_BACKEND_01:252, 299-303, 316
- 原文:
  > "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/component" //（1）
- 指摘内容: 同じフォルダの他の設計書は「gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/...」を使っている。「gitlab.ere.cicd.local/…/appbase.git」と「apigw-lambda-template.git」は 01 にしかなく、変換元 FW_G_COMMON_01 と同じ値。
- 根拠: FW_G_BACKEND_02:165、03:188、06:218、go_md/FW_G_COMMON_01:209, 254-258、common.md 5.（テンプレートのサンプル文書の語句を残さない）
- 修正案: 「"gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/component" //（1）」にする（指摘7で決めたパスに合わせる）。業務側のパッケージ（apigw-lambda-template.git/...）も本プロジェクトのリポジトリ名に置き換える。
- 判定: 修正する
- 修正方針:案通りだが、業務側のパッケージはドメイン部分（gitlab.ere.cicd.local）を当プロジェクトのドメイン（gitlab.dev.kenpoapp.local）に変更する。
- 結果: 適用済／FW_G_BACKEND_01: 適用済

### 23. [重要] 整合性: 01 の使用例が DynamoDB を使い、未定義の変数を参照している

- 対象: FW_G_BACKEND_01:316-317
- 原文:
  > sampleRepositoryDB := repository.NewSampleRepositoryForDynamoDB(ac.GetDynamoDBAccessor(), ac.GetDynamoDBTemplate(), ac.GetLogger(), ac.GetUuid())
- 指摘内容: バックエンド（Go）の機能一覧に DynamoDB の機能はなく、DB アクセスは FW_G_BACKEND_13（PostgreSQL）を使う。317行の「sampleRepositorySQS」はどこにも定義されていない。
- 根拠: 【機能一覧】No.13、FW_G_BACKEND_08:25
- 修正案: RDB 用のリポジトリ生成（FW_G_BACKEND_13 のアクセサを使うもの）に置き換え、sampleRepositorySQS を定義するか引数から外す。
- 判定: 修正する
- 修正方針:案通り
- 結果: 適用済／FW_G_BACKEND_01: 適用済

### 24. [重要] リンク: 存在しない機能「ストリーム処理AP実行制御（Streams）」を参照している

- 対象: FW_G_BACKEND_01:155
- 原文:
  > ※バッチAP実行制御（EventBridge）、フロー処理AP実行制御（Step Functions）、ストリーム処理AP実行制御（Streams）で使用。
- 指摘内容: バックエンド（Go）の機能一覧（No.1〜30）にストリーム処理の機能はない。FW_G_COMMON_01 の記述が残っている。
- 根拠: 【機能一覧】バックエンド（Go）
- 修正案: 「※バッチAP実行制御（EventBridge）、フロー処理AP実行制御（Step Functions）で使用。」（指摘21の判定に合わせて機能名を直す）
- 判定: 修正する
- 修正方針:案通り（ただし FW_G_BACKEND_04 を使わない見込みのため、「フロー処理AP実行制御（Step Functions）」も削除し、「※バッチAP実行制御（EventBridge）で使用。」とする。指摘250を参照。）
- 結果: 適用済／FW_G_BACKEND_01: 適用済

### 25. [重要] 整合性: ライブラリ名の誤記（cockroachdb/error）

- 対象: FW_G_BACKEND_01:170
- 原文:
  > | 21 | github.com/cockroachdb/error | エラーにデバッグ情報やスタック情報を追加する。 |
- 指摘内容: 利用ライブラリ（31行）と図（115行）は「github.com/cockroachdb/errors」。
- 根拠: 同文書 31行、115行
- 修正案: 「| 21 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_01: 適用済

### 26. [重要] 具体性: 引数の型が誤記で型として読めない（corsCofig）

- 対象: FW_G_BACKEND_01:184
- 原文:
  > | 引数 | corsCofig | CORS設定 |
- 指摘内容: 「型」の列に「corsCofig」と書かれている。「config」の誤記で、型名でもない。
- 根拠: 同文書 360行「CORS設定をGetDefaultGinEngine関数に渡す」
- 修正案: 実装の型（例: 「\*cors.Config」）を書く。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_01: 適用済

### 27. [重要] 整合性: 使用例の注釈（6）に対応する番号がコードにない

- 対象: FW_G_BACKEND_01:279, 290
- 原文:
  > - （6） AWS_LWA_PORT（未設定時は8080）で待ち受けを開始する。
- 指摘内容: コードには（1）〜（5）しか番号がない。
- 根拠: software-framework-design.md 3.（使用例の注釈番号と説明が1対1で対応）
- 修正案: 279行を「    if err := http.ListenAndServe(":"+port, httpHandler); err != nil { //（6）」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_01: 適用済

### 28. [重要] 整合性: 02〜04 が参照するインタセプタの API（AsyncHandle、SimpleHandle）が、参照先の 01 に書かれていない

- 対象: FW_G_BACKEND_02:149, 215、03:89, 242、04:50, 146（参照先: FW_G_BACKEND_01:189-190）
- 原文:
  > 非同期処理のインタセプタ（`AsyncHandle`）は、呼び出しごとに設定を再読み込み（`apconfig.Reload`）し、業務処理の開始と終了をログに出力する。
- 指摘内容: 02〜04 は「インタセプタの API 仕様は FW_G_BACKEND_01 参照」としているが、01 の API 仕様にあるインタセプタ用の関数は「Handle」（No.3）だけ。
- 根拠: FW_G_BACKEND_01:189-190
- 修正案: 01 の API 仕様に HandlerInterceptor.AsyncHandle と HandlerInterceptor.SimpleHandle（引数: AsyncControllerFunc／SimpleControllerFunc、戻値）を追加する。
- 判定: 修正不要
- 修正方針:
- 結果: 未適用（判定: 修正不要）

### 29. [推奨] 整合性: appConfigConfig の説明が FW_G_BACKEND_11 と異なり、env と同じ説明になっている

- 対象: FW_G_BACKEND_01:162
- 原文:
  > | 13 | appConfigConfig | Ginフレームワークの実行環境に関する設定情報を管理する。 |
- 指摘内容: 11 では appConfigConfig を「プロパティ管理の構造体」としている。01:159 の env も同じく「Ginフレームワークの実行環境に関する情報を管理する」と書かれている。
- 根拠: FW_G_BACKEND_11:140
- 修正案: 「| 13 | appConfigConfig | プロパティ管理の構造体。インタセプタが設定のリロードに使用する。 |」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_01: 適用済

### 30. [推奨] 論理: API Gateway を「AWS Lambda実行環境」の中に置いている

- 対象: FW_G_BACKEND_01:120-122
- 原文:
  > APIGW["API Gateway"]:::struct
- 指摘内容: API Gateway は Lambda の実行環境の外にあるサービス。
- 根拠: 同文書 34行（LWA は Lambda 拡張機能）
- 修正案: APIGW を subgraph LAMBDA の外（例: subgraph AWS["AWSサービス"]）に移す。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_01: 適用済

### 31. [参考] 構造: 01 の利用ライブラリに Go 標準の net/http がない

- 対象: FW_G_BACKEND_01:27-34
- 原文:
  > | 6 | AWS Lambda Web Adapter | Lambda拡張機能（Goモジュールではない）。
- 指摘内容: 機能一覧の実現方式に「HTTPサーバーにはGo標準のHTTPサーバー機能を利用する」とある。使用例の注釈（285行）にはあるが、表にない。
- 根拠: 【機能一覧】No.1 実現方式
- 修正案: 「| 7 | net/http（Go標準） | HTTPサーバとして待ち受け、LWAから転送されたリクエストを受け付ける。 |」を追加する。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_01: 適用済

### 32. [推奨] 論理: 02 の責務「重複実行を防止する」と、本文「ハンドラ自体は重複を判定しない」が食い違う

- 対象: FW_G_BACKEND_02:14, 139
- 原文:
  > - 標準キューでは同じメッセージが複数回届くことがあるため、重複実行を防止する。
- 指摘内容: 本機能の責務として重複防止を挙げているが、139行では重複の制御は業務処理（Controller）が FW_G_BACKEND_28 で行い、ハンドラは判定しないとしている。
- 根拠: 同文書 139行、FW_G_BACKEND_28:11
- 修正案: 「- 処理済み（complete）のメッセージは業務処理を呼び出さずに削除する。業務処理の重複実行の制御は、業務処理が【FW_G_BACKEND_28 重複実行制御】を利用して行う。」
- 判定: 修正する
- 修正方針:案通り。他機能の参照はリンク化すること。
- 結果: FW_G_BACKEND_02: 適用済

### 33. [推奨] 具体性: パニック時に第一戻り値と第二戻り値の両方を返すことが読み取れない

- 対象: FW_G_BACKEND_02:129（関連: 116）
- 原文:
  > 4. **パニック時**: 回復し、`ItemIdentifier` を空文字にした `BatchItemFailures` を返す。SQSでは、これによりバッチ全体が失敗として扱われる。
- 指摘内容: 116行は「パニック時は第二戻り値でエラーを返す」、129行は「ItemIdentifier を空文字にした BatchItemFailures を返す」と書いている。参考実装はパニック時にこの両方を返すため、どちらの記述も正しいが、両方を返すことが読み取れず、どちらか一方を返すように読める。
- 根拠: 同文書 116行。流用元での記載誤りのため。
- 修正案: 129行を「4. **パニック時**: 回復し、エラーを第二戻り値で返す。あわせて、`ItemIdentifier` を空文字にした `BatchItemFailures` を第一戻り値で返す。SQSでは、どちらによってもバッチ全体が失敗として扱われる。」にする。116行は変更しない。
- 判定: 修正する
- 修正方針:案通り。
- 結果: FW_G_BACKEND_02: 適用済

### 34. [推奨] 整合性: 02 の概要が機能一覧の概要と異なる（「バッチAP」「応答を返却」）

- 対象: FW_G_BACKEND_02:7
- 原文:
  > へ依頼されたジョブがないかSQSのイベントソースマッピングにより、メッセージを受信したらLambdaを随時起動し、該当のビジネスロジックを実行し応答を返却する一連の制御機能を提供する。
- 指摘内容: 機能一覧の概要は「Amazon SQSから受け付けた実行依頼に基づき、AWS Lambda上で該当するビジネスロジックを非同期に実行し、処理結果を記録する」。非同期処理部分を「バッチAP」と書いているが、バッチAPは 03 の対象。
- 根拠: 【機能一覧】No.2、software-framework-design.md「1.1 概要の記載が…概要をもとに文章が開始されている」
- 修正案: 「起動契機がAmazon SQSの場合に、Amazon SQSから受け付けた実行依頼に基づき、AWS Lambda上で該当するビジネスロジックを非同期に実行し、処理結果を記録する一連の制御機能を提供する。」
- 判定: 修正する
- 修正方針:案通り。
- 結果: FW_G_BACKEND_02: 適用済

### 35. [重要] 構造: 03・04 の利用ライブラリに aws-lambda-go がない

- 対象: FW_G_BACKEND_03:24、04:21
- 原文:
  > | 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
- 指摘内容: 使用例は「github.com/aws/aws-lambda-go/lambda」を import して lambda.Start を呼んでいる（03:192, 214、04:96, 118）。機能一覧 No.4 の実現方式にも「AWS Lambda用イベント処理ライブラリを利用して」とある。
- 根拠: software-framework-design.md「2.1 利用ライブラリに、機能一覧の実現方式のライブラリが含まれていること」
- 修正案: 「| 2 | github.com/aws/aws-lambda-go | AWSのLambda機能を使用する。 |」を追加する。
- 判定: 修正する
- 修正方針:案通り。（FW_G_BACKEND_04 の分は、現状使わない見込みのため保留し、修正しない。）
- 結果: FW_G_BACKEND_04: 未適用（修正方針により保留）／FW_G_BACKEND_03: 適用済

### 36. [重要] 論理: 03 の重複時の扱いが FW_G_BACKEND_28 と食い違う

- 対象: FW_G_BACKEND_03:168
- 原文:
  > 同一の実行IDが処理中、または完了済みに届いた場合は、ビジネスロジックを実行しない。重複制御（
- 指摘内容: 03 は処理中・完了済みのどちらでも重複制御がエラーを返すと読める。28 では、COMPLETE の重複は nil を返し、エラー（DuplicationCheckError）を返すのは INPROGRESS の場合だけ。
- 根拠: FW_G_BACKEND_28:244-245
- 修正案: 「同一の実行IDが完了済みで届いた場合は、ビジネスロジックを実行せずnilを返す。処理中に届いた場合は、重複制御がエラー（DuplicationCheckError）を返し、バッチAPのハンドラがそのエラーを正常終了に変換する。」
- 判定: 修正する
- 修正方針:案通り。
- 結果: FW_G_BACKEND_03: 適用済

### 37. [重要] 整合性: 04 の重複キー「EBSF」が、28 のキー情報のルールと前提条件にない

- 対象: FW_G_BACKEND_04:65, 198-202、FW_G_BACKEND_28:7, 17, 210-213
- 原文:
  > 判定のキーは、"EBSF" （Event Bridge + Step Functionsの略）と実行IDで構成する。
- 指摘内容: 28 の前提条件とキー情報には SQS（SQS_キュー名_メッセージID）と EventBridge（EB_実行ID）しかない。04 は Step Functions の実行IDを使うので、「Event Bridge + Step Functions」という略語の意味とも合わない（FW_G_COMMON_04 の名残）。
- 根拠: FW_G_BACKEND_28:17, 210-213、go_md/FW_G_COMMON_04:173, 190、FW_G_COMMON_28:23, 107
- 修正案: 28 の前提条件に「- Step Functions」を追加し、キー情報の表に Step Functions 用の行（例: 「| 3 | Step Functions | SF_ステップ名_実行ID | … |」）を追加する。概要（28:7）は「SQS、EventBridge、Step Functionsで起動するLambdaの重複実行を制御する機能を提供する。」とする。04 の記述とコードを 28 のキーに合わせる。
- 判定: 修正しない
- 修正方針:FW_G_COMMON_04は現状使わない予定である。したがってFW_G_COMMON_28にはFW_G_COMMON_04に関する記述がなく、差異が発生するのは許容する。
- 結果: FW_G_BACKEND_04: 未適用（判定: 修正しない）

### 38. [重要] 論理: 04 でステップ単位に重複を制御するとしているのに、キーにステップを区別する要素がない

- 対象: FW_G_BACKEND_04:65, 198
- 原文:
  > // idsは、"EBSF" と、Step Functionsの実行IDで構成する。
- 指摘内容: 65行では制御の単位を「各Lambda（ステップ）」としているが、キーが「EBSF＋実行ID」だけだと、同じ実行の2つ目以降のステップも同じキーになり、完了済みの重複と判定されて実行されない。
- 根拠: 同文書 65行、FW_G_BACKEND_28:208, 215
- 修正案: キーにステップ（Lambda関数名またはステート名）を含める。例: `ProcessIdempotency(..., "SF", stepName, event.ExecutionID)`。
- 判定: 保留
- 修正方針:FW_G_BACKEND_04 は現状使わない見込みのため保留する。
- 結果: FW_G_BACKEND_04: 未適用（判定: 保留）

### 39. [重要] 論理: 04 の重複時の応答（duplication_check）が、コード例と 28 の仕様に合わない

- 対象: FW_G_BACKEND_04:69-70, 204
- 原文:
  > - 同じ実行IDで、処理が成功済みの場合は、後続処理を実行しない。Lambdaは正常終了し、応答に `{"duplication_check": true}` を返す。
- 指摘内容: 28 では完了済みの重複は nil を返し、`duplication_check` に変換されるのは処理中の重複エラーだけ。成功済みの場合はコード例（return nil, err）のとおり応答が null になり、Step Functions が分岐に使う値が成立しない。
- 根拠: FW_G_BACKEND_28:244-245、FW_G_BACKEND_06:181
- 修正案: 成功済みの重複でもフラグを返す仕組み（28 の拡張、または業務側の戻り値）を決めて記載する。決まるまでは「【TODO】成功済み重複時の応答（28の仕様と調整中）」と書く。
- 判定: 保留
- 修正方針:FW_G_BACKEND_04 は現状使わない見込みのため保留する。
- 結果: FW_G_BACKEND_04: 未適用（判定: 保留）

### 40. [重要] 構造: 04 の「その他」が「なし。」だが、システム基盤に依頼する設定がある

- 対象: FW_G_BACKEND_04:218-222
- 原文:
  > その他の本サービスに係る特記すべき事項を以下に示す。
- 指摘内容: 本文は Standard ワークフローの実行名（67行）、Retry と Catch の設定（78、80行）、実行IDを Payload に渡すこと（175行の ExecutionID）を前提にしているが、「システム基盤とのインタフェース」に書かれていない。03 は同種の情報を 323-325行に書いている。
- 根拠: software-framework-design.md「5.1 システム基盤とのインタフェース」、FW_G_BACKEND_03:321-325
- 修正案: 「### システム基盤とのインタフェース」を追加し、「ステートマシンはStandardワークフローとする。TaskステートのPayloadに実行ID（`$$.Execution.Id`）を `executionId` として渡す。RetryとCatchはステートマシン定義で設定する。」と書く。
- 判定: 保留
- 修正方針:FW_G_BACKEND_04 は現状使わない見込みのため保留する。
- 結果: FW_G_BACKEND_04: 未適用（判定: 保留）

### 41. [推奨] 論理: 03・04 の前提条件が、01 の前提条件（LWA・Gin）をそのまま参照している

- 対象: FW_G_BACKEND_03:14、04:11
- 原文:
  > [FW_G_BACKEND_01 オンラインAP実行制御（API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)参照。
- 指摘内容: 01 の前提条件は「Ginエンジンを生成してHTTPサーバとして待ち受ける」「Lambda Web Adapter（LWA）がHTTPリクエストに変換」で、lambda.Start で起動する 03・04 には当てはまらない。
- 根拠: FW_G_BACKEND_01:13-16、03:214、04:118
- 修正案: 02:20-23 と同じように、「Lambdaの初期化処理（init）でApplicationContextと業務の初期化を行い、mainでlambda.Startを呼ぶこと。セットアップ処理はコールドスタート時のみ呼び出される。」と本文に書く。
- 判定: 修正する
- 修正方針:案通り。FW_G_BACKEND_04も念のため修正しておく。
- 結果: FW_G_BACKEND_04: 適用済／FW_G_BACKEND_03: 適用済

### 42. [推奨] 構造: 04 のコンポーネント図・一覧を 01 の参照で済ませているが、01 に 04 のコンポーネントがない

- 対象: FW_G_BACKEND_04:29, 35
- 原文:
  > コンポーネントの相関図を以下に示す。
- 指摘内容: 04 の API である SimpleLambdaHandlerGenericFuncAdapter と、使っている IdempotencyManager は、01 の図・一覧にない。03 は独自の図を持っている（32〜61行）。
- 根拠: FW_G_BACKEND_01:42-173、FW_G_BACKEND_03:32-74
- 修正案: 03 と同じ形で、04 のコンポーネント図と一覧を書く。
- 判定: 保留
- 修正方針:FW_G_BACKEND_04 は現状使わない見込みのため保留する。
- 結果: FW_G_BACKEND_04: 未適用（判定: 保留）

### 43. [推奨] 整合性: 03 の対象に S3 の配置イベントを含めているが、機能一覧の範囲外で扱いも書かれていない

- 対象: FW_G_BACKEND_03:7, 118
- 原文:
  > 起動契機がEventBridge Scheduler、またはS3の配置イベントの場合に、Lambdaで該当のビジネスロジックを実行する一連の制御機能を提供する。
- 指摘内容: 機能一覧 No.3 は「定期的に起動されるバッチAP」「Amazon EventBridge SchedulerからAWS Lambdaを起動」。S3 イベントの場合の重複キー（実行IDがない）や、型パラメータ（214行は input.SchedulerEvent に固定）が書かれていない。
- 根拠: 【機能一覧】No.3
- 修正案: S3 を範囲から外して「起動契機がAmazon EventBridge Schedulerの場合に、…」とする。残す場合は機能一覧に S3 を追加し、重複キーと型パラメータを書く。
- 判定: 修正しない
- 修正方針:S3が契機となる旨は機能一覧への記載漏れ。修正予定。
- 結果: 未適用（判定: 修正しない）

### 44. [推奨] 整合性: 03 のコード例のコメントが SQS 用のまま

- 対象: FW_G_BACKEND_03:266
- 原文:
  > // Execute は、SQSメッセージとして受け取ったTodoのリストを全て登録します。
- 指摘内容: EventBridge Scheduler から受け取った Input を処理する Controller なのに、SQS メッセージと書いている（FW_G_COMMON_03 のまま）。敬体にもなっている。
- 根拠: 同文書 283行（input.SchedulerEvent にキャスト）、common.md 5.（常体）
- 修正案: 「// Execute は、EventBridge Schedulerから受け取った入力でバッチ処理を実行する。」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_03: 適用済

### 45. [推奨] 整合性: 03・04 の初期化処理のコード例のパッケージ宣言が「package service」

- 対象: FW_G_BACKEND_03:227、04:131
- 原文:
  > package service
- 指摘内容: initBiz は main の init から呼ばれ、中で service.New を呼んでいる。01 ではこの関数を「package main」で書いている。
- 根拠: FW_G_BACKEND_01:295, 307
- 修正案: 「package main」にする。
- 判定: 修正する
- 修正方針:案通り。FW_G_BACKEND_04も念のため修正。
- 結果: FW_G_BACKEND_04: 適用済／FW_G_BACKEND_03: 適用済

### 46. [推奨] 整合性: 03 のジョブIDの例が名称付与基準の書式（実行契機IDを含む）に合わない

- 対象: FW_G_BACKEND_03:145, 147
- 原文:
  > Param1 string `json:"param1"` // ジョブJB_A0101_01のみ個別に入力で渡す項目
- 指摘内容: ジョブIDは「JB_実行契機ID_機能ID_連番2桁」（例: JB_M_A0101_01）で、実行契機ID が抜けている。
- 根拠: 名称付与基準.md「5. ジョブ・共通処理・共通部品ID」ジョブID
- 修正案: 「JB_M_A0101_01」にし、構造体名を「JBMA010101Input」にする。
- 判定: 修正する
- 修正方針:案通り。
- 結果: FW_G_BACKEND_03: 適用済

### 47. [推奨] 表記ゆれ: 「トリガ」と「トリガー」が混在する

- 対象: FW_G_BACKEND_01:153, 154、03:111（トリガ）、02:80, 94, 95, 99, 120, 154, 230、03:293, 296（トリガー）
- 原文:
  > 第一戻り値は、処理結果として任意の構造体を返せるが、EventBridgeトリガのバッチでは利用されないため
- 指摘内容: 03 の文書内でも、01〜03 の文書間でも揺れている。
- 根拠: common.md 1.（長音）
- 修正案: どちらかに統一する（用語候補 U7 で決める）。
- 判定: 修正する
- 修正方針:案通り。
- 結果: FW_G_BACKEND_01: 適用済／FW_G_BACKEND_02: 適用済／FW_G_BACKEND_03: 適用済

### 48. [推奨] 表記ゆれ: 製品名「APIGatewayサービス」「SQSサービス」「Event Bridge」

- 対象: FW_G_BACKEND_03:90、04:51, 65
- 原文:
  > ※1：APIGatewayサービス、SQSサービス以外のAWSサービスが起動契機の場合
- 指摘内容: 他の箇所では「API Gateway」「SQS」「EventBridge」と書いている。
- 根拠: common.md 1.
- 修正案: 「※1：Amazon API Gateway、Amazon SQS以外のAWSサービスが起動契機の場合」。04:65 は「EventBridge」にする。
- 判定: 修正する
- 修正方針:用語集に従う
- 結果: FW_G_BACKEND_04: 適用済／FW_G_BACKEND_03: 適用済

### 49. [重要] 整合性: ライブラリ名の不一致（go-playground/locale）と「ロケーション」の誤り

- 対象: FW_G_BACKEND_05:111（関連: 43）
- 原文:
  > | 5 | github.com/go-playground/locale | **ロケーションの設定を行う。** |
- 指摘内容: 利用ライブラリ（43行）と図（73行）は「github.com/go-playground/locales」。説明だけ太字になっている。locales はロケール（言語・地域）のライブラリで「ロケーション」は誤り（43行も同じ）。
- 根拠: 同文書 43行、73行
- 修正案: 「| 5 | github.com/go-playground/locales | ロケールの設定を行う。 |」。43行も「ロケールの設定を行う。」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_05: 適用済

### 50. [推奨] 整合性: 05 のカスタムバリデータ登録の呼び出し名が import の別名と一致しない

- 対象: FW_G_BACKEND_05:311, 327
- 原文:
  > myvalidator.AddCustomValidator("testTag2", IsValid)
- 指摘内容: import の別名は「cvalidator」（311行。264行も同じ）。
- 根拠: 同文書 311行
- 修正案: 「cvalidator.AddCustomValidator("testTag2", IsValid)」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_05: 適用済

### 51. [推奨] 整合性: 05 のルール表と使用例が矛盾する（required の使い方）

- 対象: FW_G_BACKEND_05:280, 363-364
- 原文:
  > Min int `json:"min" binding:"required"`
- 指摘内容: ルール表では文字列の必須は `notblank` を使い、`required` は「数値型には使わない」としている（140、141行）。使用例では文字列（280行）と int（363〜364行）に `required` を付けている。
- 根拠: 同文書 140、141行
- 修正案: 280行は `binding:"notblank"` にする。363〜364行は `Min *int \`json:"min" binding:"required"\`` のようにポインタ型にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_05: 適用済

### 52. [推奨] 表記ゆれ: 「Resource構造体」とコード例の「Request」構造体

- 対象: FW_G_BACKEND_05:117
- 原文:
  > Resource構造体のフィールドにbindingタグでルールを指定することで実現する。
- 指摘内容: 使用例の構造体は「Request」（278、314行）。
- 根拠: 同文書 278行
- 修正案: 「リクエスト構造体（Request）のフィールドにbindingタグでルールを指定することで実現する。」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_05: 適用済

### 53. [推奨] 構造: 相関項目チェックの説明が2か所で重複している

- 対象: FW_G_BACKEND_05:127-132, 224-230
- 原文:
  > ### 相関項目チェック（実装方法）
- 指摘内容: 「#### 相関項目チェック」（127行）と「### 相関項目チェック（実装方法）」（224行）が、ほぼ同じ内容を書いている。見出しレベルも異なる。
- 根拠: common.md 6.
- 修正案: 224〜230行の内容（required_if など）を127行の節に統合し、224行の節を削除する。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_05: 適用済

### 54. [推奨] 表記ゆれ: 文字集合の名称が表と本文で一致しない

- 対象: FW_G_BACKEND_05:209, 211
- 原文:
  > 罫線素片、漢字、JIS X 0213追加非漢字（全角、記号、その他）。
- 指摘内容: 表（205〜207行）の名称は「JIS X 0213追加非漢字」「JIS X 0213追加非漢字の記号」「JIS X 0213追加非漢字のその他」。「全角」という集合も「JIS X 0213追加非漢字の全角文字」（211行）もない。
- 根拠: 同文書 205〜207行
- 修正案: 「…罫線素片、漢字、JIS X 0213追加非漢字、JIS X 0213追加非漢字の記号、JIS X 0213追加非漢字のその他。」。211行も「JIS X 0213追加非漢字」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_05: 適用済

### 55. [推奨] 具体性: 日付の書式についての記述が、ルール表と矛盾して読める

- 対象: FW_G_BACKEND_05:169
- 原文:
  > 日付の書式は、バインド時の設定で扱うため、このルールでは実装しない。
- 指摘内容: 152行では「日付（実日付）| `datetime=2006-01-02`」をルールに入れている。どの型の項目をどの設定で扱うのかが読み取れない。
- 根拠: 同文書 152行
- 修正案: 「time.Time型の項目の日付書式は、バインド時の設定（time_format タグ）で扱う。文字列型の項目は `datetime` タグで判定する。」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_05: 適用済

### 56. [推奨] 論理: 入力エラー時の連携先が、オンラインとバッチしか書かれていない

- 対象: FW_G_BACKEND_05:22-24
- 原文:
  > バッチ処理の場合は、「[FW_G_BACKEND_06 集約例外ハンドリング]
- 指摘内容: ディレード処理（SQS）とフロー処理（Step Functions）の場合の扱いが書かれていない。06:178-186 では非 API のハンドラの扱いを書いている。
- 根拠: FW_G_BACKEND_06:178-186、common.md 3.（条件分岐の抜け）
- 修正案: 「オンライン処理以外（バッチ、ディレード、フロー）の場合は、…エラーログとして出力し、実行基盤へのエラー通知は【FW_G_BACKEND_06 集約例外ハンドリング】に従う。」
- 判定: 修正する
- 修正方針:案通り。他設計書への参照はリンク化すること。
- 結果: FW_G_BACKEND_05: 適用済

### 57. [推奨] 表記ゆれ: 「ウェブフレームワーク」「WEBフレームワーク」「Ginウェブフレームワーク」

- 対象: FW_G_BACKEND_05:42, 110、29:23, 89
- 原文:
  > | 4 | github.com/gin-gonic/gin | GoのWEBフレームワーク。 |
- 指摘内容: 05 の文書内で「ウェブフレームワーク」（42行）と「WEBフレームワーク」（110行）が混在している。01:33 は「HTTP Webフレームワーク」。
- 根拠: common.md 1.
- 修正案: 「| 4 | github.com/gin-gonic/gin | GoのWebフレームワーク。 |」（42行、29:23, 89 も「Webフレームワーク」にする）
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_29: 適用済／FW_G_BACKEND_05: 適用済

### 58. [推奨] 構造: 05 の文字集合のパッケージ（charset）がコンポーネント一覧にない

- 対象: FW_G_BACKEND_05:183, 222
- 原文:
  > 文字集合（コードポイント集合）を、`charset`パッケージで持つ。
- 指摘内容: コンポーネント図・一覧（53〜113行）にあるのは validator と message だけ。
- 根拠: software-framework-design.md「2.2 コンポーネント構成」
- 修正案: コンポーネント図と一覧に「charset | 入力チェックで使う文字集合と縮退対象文字の定数を持つパッケージ。」を追加する。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_05: 適用済

### 59. [参考] 具体性: カスタムバリデータの登録をリクエストのたびに行う例になっている

- 対象: FW_G_BACKEND_05:327
- 原文:
  > myvalidator.AddCustomValidator("testTag2", IsValid)
- 指摘内容: リクエストを処理する関数（Register）の中で登録しているので、リクエストのたびに登録が走る。初期化処理（initBiz）で登録する例のほうが誤用しにくい。
- 根拠: 観点表にない改善案
- 修正案: 登録を初期化処理（initBiz）に移した例にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_05: 適用済

### 60. [重要] 整合性: 06 の API 一覧に書いた API の多くが、API 仕様に書かれていない

- 対象: FW_G_BACKEND_06:64-74, 198
- 原文:
  > | エラーの文字列変換 | ErrorToString(err any) string | エラー情報を文字列に変換する（「[機能詳細 > API仕様](#api仕様)」を参照）。 |
- 指摘内容: API 一覧には11件（NewValidationError、ErrorDetails、NewBusinessError系、NewBusinessErrors、WithInfo/Info、NewOtherError、NewSystemError、ErrorToString、api.ErrorResponses、NewApiResponseFormatter/ReturnResponseBody、logging.LogError）あるが、API 仕様に書かれているのは ErrorToString だけ。
- 根拠: software-framework-design.md「3.1 API仕様の各APIについて」
- 修正案: API 一覧の各 API について、API 仕様に H4 見出しを追加する。他機能が提供する API（logging.LogError など）は参照先の文書を示す。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_06: 適用済

### 61. [重要] 整合性: 06 のロールバックの説明が FW_G_BACKEND_08 と矛盾する

- 対象: FW_G_BACKEND_06:176
- 原文:
  > DBトランザクションは開始していないため、DBの処理は行わず、S3の補償トランザクションのみを実行する
- 指摘内容: 08 では ExecuteTransaction が業務処理の前に BeginTx で DB トランザクションを開始し、業務処理のエラー時は DB トランザクションをロールバックしてから S3 の補償トランザクションを実行する。06 の 44〜48行（ロールバックは 08 で実施）とも矛盾する。
- 根拠: FW_G_BACKEND_08:214, 264
- 修正案: 「1. ExecuteTransactionが、業務処理のエラーでDBトランザクションをロールバックし、S3の補償トランザクションを実行する（【FW_G_BACKEND_08 トランザクション管理】を参照）。」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_06: 適用済

### 62. [重要] 整合性: 06 が参照する 08 の API（IsTransactionConditionNotMet、トランザクションアイテムの追加）が 08 にない

- 対象: FW_G_BACKEND_06:164-165
- 原文:
  > のIsTransactionConditionNotMetで判定し、業務エラーとして返却する。
- 指摘内容: 08 に IsTransactionConditionNotMet と「トランザクションアイテムの追加（CreateOneWithTransactionなど）」はない（DynamoDB 版の名残）。08 では業務処理が tx で SQL を発行し、一意制約違反の判定は 13 の IsUniqueViolation が提供している。
- 根拠: FW_G_BACKEND_08:205、FW_G_BACKEND_13:129
- 修正案: 6を「【FW_G_BACKEND_13 DBアクセス制御（RDB）】のIsUniqueViolationで判定し…」に直し、更新対象0件の判定方法も書く。7は 08 の方式（tx による SQL 発行）に合わせて書き直すか、削除する。
- 判定: 修正する
- 修正方針:案通り。7も書き直す。
- 結果: FW_G_BACKEND_06: 適用済

### 63. [推奨] 表記ゆれ: エラーパッケージの別名（myerrors／customerrors）が文書間で揺れ、import と一致しない

- 対象: FW_G_BACKEND_03:260, 280、04:164, 188、05:290, 334、06:218, 238, 311, 389, 472, 495, 511
- 原文:
  > return nil, customerrors.NewValidationErrorWithCause(err, message.W_EX_5001)
- 指摘内容: 03・04 は `myerrors "…/pkg/errors"` と別名を付けている。06 は別名なしで `…/pkg/errors` を import しながら `customerrors.` を使っている。05 は import がない。
- 根拠: common.md 1.、3.（使用例の名称が本文の定義と一致）
- 修正案: 別名を1つに統一し、import に別名を書く（例: `customerrors "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/errors"`）。
- 判定: 修正する
- 修正方針:案通り。customerrorsで統一してよい。
- 結果: FW_G_BACKEND_04: 適用済／FW_G_BACKEND_03: 適用済／FW_G_BACKEND_05: 適用済／FW_G_BACKEND_06: 適用済

### 64. [推奨] 整合性: 06 のコンポーネント図と一覧の要素が一致しない

- 対象: FW_G_BACKEND_06:91-127, 147-150
- 原文:
  > | 9 | ErrorResponses | エラー応答を作成するインターフェイス。業務側で実装する。 |
- 指摘内容: 一覧にある ErrorResponses、ApiResponseFormatter、APILambdaHandler、logging.LogError が図にない。
- 根拠: common.md 1.（図中のノード名と一覧の名称を一致させる）
- 修正案: 図に api（ErrorResponses、ApiResponseFormatter）、handler（APILambdaHandler）、logging（LogError）を追加する。
- 判定: 修正する
- 修正方針:案通り。
- 結果: FW_G_BACKEND_06: 適用済

### 65. [推奨] 論理: システムエラーを返す主体の説明が文書内で矛盾する

- 対象: FW_G_BACKEND_06:417
- 原文:
  > - システムエラーは原則ビジネスロジックで発生させるエラーでない。
- 指摘内容: 162行では「業務の実装上発生してはいけない状態を検知した場合、SystemErrorを返却する」としており、20行の例と 491〜496行の使用例もビジネスロジックで発生させている。
- 根拠: 同文書 20、162、491〜496行
- 修正案: 「- システムエラーは、業務上発生しえない不整合状態をビジネスロジックで検知した場合に限り発生させる（例は「バッチ処理でのシステムエラー」を参照）。」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_06: 適用済

### 66. [重要] 整合性: エラーの「分類」「型の名前」「ログのレベル」が混在し、警告エラーの定義が処理方式設計書と異なる

- 対象: FW_G_BACKEND_06:15-20, 26-35, 41-46, 69, 144, 161、FW_G_BACKEND_28:247
- 原文:
  > | 3 | 警告エラー | 処理を中断する。<br>ExecuteTransactionがロールバックする（DBへは書き込まれず、S3の補償トランザクションが実行される）。<br>警告レベルのログを出力する。<br>クライアントへの応答にエラー情報を出力する。 |
- 指摘内容: 06 では「警告」を次の3つの意味で使っており、区別できない。
  - 分類（エラーの種類）としての「警告エラー」: 06:19、45、161。【処理方式設計書】7.4 は入力・業務・警告・システムの4分類を定め、警告エラーを「認証・認可または共通の要求受付条件を満たさず、要求を受け付けられない場合のエラー」としている。06:19 の定義（「個別の業務の設計範囲外のエラー…」）は、これと異なる。
  - 型の名前としての「警告エラー」: 06:31、69、144、28:247 で OtherError を「警告エラー」と呼んでいる。参考実装と変換元 FW_G_COMMON_07 では、OtherError は「その他エラー」で、06:419・450・471 も「その他エラー」と書いている。
  - ログのレベルとしての「警告」: 06:28-34 の「ログのレベル」列、06:43-46 の「警告レベルのログ」「エラーレベルで監視ログ」。【処理方式設計書】7.4 は「警告エラーはエラーの分類名であり、ログレベルのWARNを一律に指定するものではない」としている。
  - この混在のため、06:45 は警告エラー全体について「ロールバックする」「警告レベルのログを出力する」と書いているが、同じ警告エラーに入る NoRouteError・NoMethodError（06:32）は、業務処理を呼ばずに応答し、ログも DEBUG だけで出力しない。06:45 と 06:32 が矛盾している。
- 根拠: 【処理方式設計書】7_共通制御方式/7_4_エラー定義.md「エラーの種類」No.3、「分類時の取り扱い」、7_5_エラーハンドリング・再実行方式.md No.3。
- 修正案: 次の3つを書き分ける。
  - 分類は【処理方式設計書】7.4 の4分類（入力エラー、業務エラー、警告エラー、システムエラー）を使う。
  - 型は型名で書き、OtherError の日本語名は「その他エラー」とする（「OtherError（その他エラー）」）。
  - ログのレベルは「WARN」「ERROR」「DEBUG」と書き、「警告」「エラー」とは書かない。

  各行は次のように直す。
  - 06:19（エラーの種類 No.3）: 「| 3 | 警告エラー | 認証・認可または共通の要求受付条件を満たさず、要求を受け付けられない場合のエラー（【処理方式設計書】7.4 エラー定義）。<br>（例）<br>・不正なURLの指定、未対応のHTTPメソッド（AP基盤が検出）<br>・要求データサイズの上限超過<br>・未認証、アクセス権限不足（認証基盤が検出。本機能の対象外） |」。表の後に「※警告エラーはエラーの分類名であり、ログレベルのWARNを一律に指定するものではない。」を追加する。
  - 06:28-34（エラーの型と処理）の「ログのレベル」列: 「警告」→「WARN」、「エラー」→「ERROR」、「エラー（ErrorWithUnexpectedError）」→「ERROR（ErrorWithUnexpectedError）」にする。
  - 06:31: 「| 警告エラー（APが検出。業務の設計範囲外の要求など） | OtherError（その他エラー） | NewOtherError | WARN | UnexpectedErrorResponse（専用の応答メソッドはない） |」
  - 06:32: 「| 警告エラー（AP基盤が検出。不正なURL・未対応のHTTPメソッド） | NoRouteError（NOT_FOUND）、NoMethodError（METHOD_NOT_ALLOWED） | - | 出力しない（DEBUGのみ） | WarnErrorResponse |」
  - 06:43・44・46: 「警告レベルのログを出力する。」→「WARNレベルのログを出力する。」、「エラーレベルで監視ログを出力する」→「ERRORレベルで監視ログを出力する」
  - 06:45: 「| 3 | 警告エラー | 処理を中断する。<br>APが検出した場合（OtherError）は、ExecuteTransactionがロールバックし（DBへは書き込まれず、S3の補償トランザクションが実行される）、WARNレベルのログを出力する。<br>AP基盤が検出した不正なURL・未対応のHTTPメソッドは、業務処理を呼び出さずに応答し、ログは出力しない。<br>クライアントへの応答にエラー情報を出力する。 |」
  - 06:69: 「| 警告エラーの作成 |」→「| その他エラーの作成 |」
  - 06:144: 「| 6 | OtherError | 警告エラーの構造体。 |」→「| 6 | OtherError | その他エラーの構造体。 |」
  - 06:161: 「3. 警告エラー：個別の業務の設計範囲外のエラーは、OtherErrorを返却する。」→「3. 警告エラー：個別の業務の設計範囲外のエラーは、OtherError（その他エラー）を返却する。」（分類名は残し、型名を補う）
  - 28:247: 「※重複エラーは、再処理が目的のため、業務エラーではなく、警告エラー（OtherError）として扱う。」→「※重複エラーは、再処理が目的のため、業務エラーではなく、警告エラーとして扱う（型はOtherError（その他エラー））。」
  - 変更しない箇所: 06:419・450・471（型の名前としての「その他エラー」）、09:41。
  - 確認: OtherError の応答は UnexpectedErrorResponse（システムエラーの想定外と同じ応答）で、【処理方式設計書】7.5 の警告エラーの扱い（「認証・認可または共通の受付条件に応じたエラーを返却する」）と合うか。合わない場合は、OtherError を WarnErrorResponse で応答するかを決める必要がある（本指摘では変更しない）。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_28: 適用済（28:247。あわせて、利用者の指示で「ログのレベルはINFO・WARN・ERRORと書く」考え方を 28 のエラーとログの表と本文にも適用）／FW_G_BACKEND_06: 適用済

### 67. [推奨] 整合性: 06 の使用例がコンパイルできない（構造体の中身、レシーバ名、文法）

- 対象: FW_G_BACKEND_06:222, 226-230, 270, 274, 308, 342, 346, 439, 441, 469
- 原文:
  > result err := sampleMethod()
- 指摘内容: 226〜230行は sampleControllerImpl にリクエスト項目を定義しており、Request 型が定義されていない。222行と233行でインタフェースとメソッドのシグネチャが一致しない。270、342、439行はレシーバ s を宣言しながら c.service を使っている。308、469行の `result err :=` は文法の誤りで、311行の info と cause が未定義。
- 根拠: common.md 3.（使用例の名称・引数・型の一致）
- 修正案: 308・469行は「result, err := sampleMethod()」、270行は「func (c *sampleControllerImpl) Execute(ctx *gin.Context) (any, error) {」とし、226〜230行は「type Request struct {…}」と sampleControllerImpl を分けて定義する。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_06: 適用済

### 68. [推奨] 整合性: WithInfo の引数に文字列を渡している（API は map）

- 対象: FW_G_BACKEND_06:352
- 原文:
  > businesserrors.WithInfo(request.ArbitraryFileIdentifier)
- 指摘内容: API 一覧（66、68行）では「infoは追加情報（map）」としており、使用例（387行）でも map[string]any を使っている。
- 根拠: 同文書 66、68、387行
- 修正案: 「businesserrors.WithInfo(map[string]any{"ArbitraryFileIdentifier": request.ArbitraryFileIdentifier})」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_06: 適用済

### 69. [推奨] 表記ゆれ: 「伝搬」（08 は「伝播」）

- 対象: FW_G_BACKEND_06:174
- 原文:
  > panicを上位に伝搬する
- 指摘内容: 08 では「伝播」と書いている。
- 根拠: FW_G_BACKEND_08:217
- 修正案: 「panicを上位に伝播する」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_06: 適用済

### 70. [参考] 具体性: 06 の概要が機能一覧の概要をもとにしていない

- 対象: FW_G_BACKEND_06:7
- 原文:
  > APで発生した例外をハンドリングし、DBロールバックやエラーログ出力等、APが意識することなく、集約的にエラー処理する機構を提供する。
- 指摘内容: 機能一覧の概要は「APで発生したエラーを集約的に処理し、エラー種別に応じた応答、ログ出力および呼び出し元へのエラー通知を行う」。DB ロールバックは本文（48行）で 08 が実施するとしている。
- 根拠: 【機能一覧】No.6
- 修正案: 「APで発生したエラーを集約的に処理し、エラー種別に応じた応答、ログ出力および呼び出し元へのエラー通知を行う機構を提供する。」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_06: 適用済

### 71. [重要] 整合性: 07 の実現方式に、機能一覧の「個別実装」と「二重更新・多重リトライの防止」が書かれていない

- 対象: FW_G_BACKEND_07:36
- 原文:
  > AWS SDK for Go v2のリトライ機能を使用する。AWS SDKのクライアントには標準のリトライ設定が施されているため、追加の実装は行わない。
- 指摘内容: 機能一覧の実現方式に「標準機能で対応できない再試行は、個別に実装する。再試行による二重更新や多重リトライを防止する。」とある。本書には、どちらの方式も、HTTP クライアント・AWS SDK・Lambda/SQS の再実行が重なる場合の扱いも書かれていない。
- 根拠: 【機能一覧】No.7 実現方式、software-framework-design.md「2.3 実現方式は機能一覧の実現方式をもとに書く」
- 修正案: 「#### 標準機能で対応できない再試行」と「#### 二重更新・多重リトライの防止」を追加し、対象、実装する主体、防止方法（例: 冪等にする、リトライ層を一つに限る）を書く。未確定なら「【TODO】（方式の確定待ち）」と書く。
- 判定: 修正する
- 修正方針:案通り。TODOは残さない。
- 結果: FW_G_BACKEND_07: 適用済

### 72. [推奨] 論理: 07 の概要に書いた対象（DB、ファイル）と、本機能の対象（2種類）が一致しない

- 対象: FW_G_BACKEND_07:7, 9-12
- 原文:
  > システム内の別のノード（DB、ファイル、他サービス）へのアクセスや
- 指摘内容: 9〜12行の対象は HTTP 通信と AWS SDK の2種類だけで、RDB（PostgreSQL）のリトライの扱いが書かれていない。08:228 では DB エラーの判定は業務処理が行うとしている。
- 根拠: FW_G_BACKEND_08:228、FW_G_BACKEND_13:125-134（IsTransactionConflict）
- 修正案: 14行の後に「RDB（PostgreSQL）へのアクセスのリトライは本機能の対象外とする。トランザクションの競合の判定は、業務処理で【FW_G_BACKEND_13 DBアクセス制御（RDB）】の判定関数（IsTransactionConflict）を使って行う。」を追記する。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_07: 適用済

### 73. [推奨] 具体性: 07 で採用する最大試行回数とタイムアウトの値が書かれておらず、「プロパティ」は「なし。」になっている

- 対象: FW_G_BACKEND_07:54, 59, 73, 79, 101
- 原文:
  > 既定値はSDKのバージョンにより異なるため、採用値は設定で明示する。
- 指摘内容: 54行は「既定値を用いる」と「採用値は設定で明示する」が同じ文の中にある。採用値は使用例（101行）の3だけ。59行のコネクションタイムアウトの値がない。73行で環境変数（AWS_RETRY_MODE、AWS_MAX_ATTEMPTS）で指定できると書きながら「プロパティ」は「なし。」としている。
- 根拠: common.md 2.（数値に単位や上限・下限）
- 修正案: 54行を「- 最大試行回数（初回試行を含む）は3回とし、config.WithRetryMaxAttempts で設定する（「使用例」を参照）。」にする。59行にコネクションタイムアウトの値（秒）を書く。環境変数を使わない場合は73行に「本システムでは使用しない。」と書き添える。
- 判定: 修正する
- 修正方針:プロパティ欄に表を足すのがいいと思う。直接環境変数を使うのでプロパティキーは無しで、値取得元の環境変数を書く。また、省略時のデフォルト値なども書く形。
- 結果: FW_G_BACKEND_07: 適用済

### 74. [推奨] 表記ゆれ: 「リトライ戦略」と「再試行戦略」が混在している

- 対象: FW_G_BACKEND_07:38, 40, 72
- 原文:
  > #### リトライ戦略
- 指摘内容: 見出しは「リトライ戦略」、本文（40、72行）は「再試行戦略」。
- 根拠: common.md 1.
- 修正案: 40、72行の「再試行戦略」を「リトライ戦略」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_07: 適用済

### 75. [推奨] 整合性: 07 のコンポーネントを「なし。」としているが、他の文書は sdkhttpclient が SDK のタイムアウトとリトライを設定すると書いている

- 対象: FW_G_BACKEND_07:30-32
- 原文:
  > ### コンポーネント
- 指摘内容: 59行のコネクションタイムアウトを設定するコンポーネントが示されていない。12 と 14 では sdkhttpclient を「タイムアウトやリトライ設定を行う。」コンポーネントとしている。
- 根拠: FW_G_BACKEND_12:107、FW_G_BACKEND_14:127
- 修正案: 「なし。」を表に置き換え、「| 1 | sdkhttpclient | AWS SDKが利用するHTTPクライアントのタイムアウトとリトライを設定する。 |」を書く。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_07: 適用済（sdkhttpclientの説明は、リトライではなく接続タイムアウトを設定する旨にした）

### 76. [重要] 論理: SQS 送信の失敗時とパニック時に、S3 の補償トランザクションを実行すると書かれていない

- 対象: FW_G_BACKEND_08:260（関連: 217, 249, 307）
- 原文:
  > 1の送信に失敗した場合は、エラーを返し、DBトランザクションをロールバックする。
- 指摘内容: 補償トランザクションの実行条件は「業務処理の異常終了」と「コミットの失敗」だけ（249行、307行）。SQS 送信失敗（260行）とパニック（217行）では DB のロールバックだけが書かれており、アップロード済みの S3 データが残る。
- 根拠: common.md 3.（条件分岐の抜け）、同文書 249、264行
- 修正案: 260行を「1の送信に失敗した場合は、エラーを返し、DBトランザクションをロールバックする。そのうえで、S3の補償トランザクションを実行する。」にする。217行と249行にも SQS 送信の失敗とパニックの場合を加え、307行の条件を「[業務処理エラー、SQS送信失敗またはコミット失敗]」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_08: 適用済

### 77. [重要] 構造: 08 は DB を使う機能なのに「利用するDBテーブル」がなく、「システム基盤とのインタフェース」もない

- 対象: FW_G_BACKEND_08:523-538
- 原文:
  > その他の本サービスに係る特記すべき事項を以下に示す。
- 指摘内容: SQS メッセージIDテーブルを登録・更新している（257、400-403行）のに、「利用するDBテーブル」がない。S3 バケットのバージョニング（199行）や定期削除ジョブ（403行）など、システム基盤に依頼する事項も書かれていない。
- 根拠: software-framework-design.md「DBを使う機能の場合は、5.2 利用するテーブルにテーブル情報が記載されていること」「5.1 システム基盤とのインタフェース」
- 修正案: 「## その他」に「### システム基盤とのインタフェース」（S3 バケットのバージョニングの有効化、SQS メッセージIDテーブルの定期削除ジョブ）と「### 利用するDBテーブル」（| SQSメッセージIDテーブル | ＜物理名＞ | キュー名_メッセージID、削除時間、メッセージステータスを保持する。 |）を追加する。
- 判定: 修正する
- 修正方針:案通り。ただし用語集で名称を確認すること。
- 結果: FW_G_BACKEND_08: 適用済

### 78. [推奨] 論理: S3 のバージョニングを前提としているのに、「前提条件」は「なし。」になっている

- 対象: FW_G_BACKEND_08:13, 199
- 原文:
  > そのため、対象バケットでバージョニングが有効であることを前提とする。
- 指摘内容: API 仕様の中で前提を書いているが、「前提条件」（13行）は「なし。」のまま。
- 根拠: common.md 3.（事前条件と処理内容の矛盾）
- 修正案: 13行の「なし。」を「- 補償トランザクションの対象のS3バケットで、バージョニングが有効であること。」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_08: 適用済

### 79. [推奨] 論理: 業務データを登録する時点がシーケンスと矛盾している

- 対象: FW_G_BACKEND_08:244
- 原文:
  > メッセージの送信後、DBにデータとメタ情報（SQSメッセージIDテーブル）を同一のトランザクションで登録する。
- 指摘内容: シーケンスでは業務データは業務処理中（1）に登録し、送信後（5）に登録するのはメタ情報だけ。243行とも内容が重複している。
- 根拠: 同文書 285行「データ登録（SQL）（1）」、302行「SQSメッセージIDの登録（5）」
- 修正案: 「業務データは業務処理中に、メタ情報（SQSメッセージIDテーブル）はメッセージの送信後に、同一のDBトランザクションで登録する。」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_08: 適用済

### 80. [推奨] 整合性: メッセージIDを取得できない場合のコンシューマの扱いが FW_G_BACKEND_02 と異なる

- 対象: FW_G_BACKEND_08:353-354, 383
- 原文:
  > ・ （2）でメッセージIDを取得できなかった場合。
- 指摘内容: 本書ではメッセージIDがなければ正常終了としている。02 では 0.5秒間隔で最大5回再確認し、受信回数が2回未満ならエラーを返して再受信させる。
- 根拠: FW_G_BACKEND_02:122-124
- 修正案: 「・ （2）で再確認（0.5秒間隔で最大5回）してもメッセージIDを取得できず、受信回数が2回以上の場合。」にし、353行の分岐も同じ条件にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_08: 適用済

### 81. [推奨] 整合性: SQS メッセージIDテーブルの登録主体が、シーケンス図とコンポーネント一覧で異なる

- 対象: FW_G_BACKEND_08:302-304（関連: 272-279 の参加者、324 の手順表（5））
- 原文:
  > TM->>REPO: SQSメッセージIDの登録（5）
- 指摘内容: シーケンスでは TransactionManager が Repository（業務）を呼んで登録しているが、コンポーネント一覧では MessageManager（No.4）と QueueMessageId（No.8）がこのテーブルの CRUD を担う。参考実装では、TransactionManager から呼ばれた TransactionalDelayedAccessor が、メッセージを送信した後に送信したメッセージごとに MessageManager の Register を呼び、MessageManager が QueueMessageId のリポジトリを通して、業務データと同じ DB トランザクションに登録している。登録を呼び出すのは TransactionManager でも業務の Repository でもない。
- 根拠: 同文書 136-142行（コンポーネント一覧 No.3・4・8）。流用元での記載誤りのため。
- 修正案:
  - 参加者に「participant MM as MessageManager」と「participant QMR as QueueMessageId」を追加する（DLY の後に置く）。
  - 300〜304行の「DLY-->>TM: 結果返却」「TM->>REPO: SQSメッセージIDの登録（5）」「REPO->>DB: INSERT（同一トランザクション）」「DB-->>REPO: 結果返却」を、次の行に置き換える。
    ```text
            DLY->>MM: キューメッセージIDの登録（5）
            MM->>QMR: 登録
            QMR->>DB: INSERT（同一トランザクション）
            DB-->>QMR: 結果返却
            QMR-->>MM: 結果返却
            MM-->>DLY: 結果返却
            DLY-->>TM: 結果返却
    ```
  - 324行の手順表（5）を「| （5） | キューメッセージIDの登録（DB） | TransactionalDelayedAccessor が、（4）で送信したメッセージごとに、メッセージID、削除時間を MessageManager を通して同一のDBトランザクション内で登録する。 |」にする。
  - 参加者「DLY」（現在は「Delayed」）は、指摘82では名前を変えない案になっている。参考実装でコミット時に TransactionManager が呼ぶのは TransactionalDelayedAccessor（コンポーネント一覧 No.3）なので、「participant DLY as TransactionalDelayedAccessor」にすることを推奨する（指摘82と合わせて判定する）。テーブル名は用語集 1.1 の「キューメッセージIDテーブル」に合わせる。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_08: 適用済

### 82. [推奨] 整合性: 08 のシーケンスの参加者名が、使用例・コンポーネント名と一致しない

- 対象: FW_G_BACKEND_08:275-276, 289, 291, 298
- 原文:
  > participant DLY as Delayed
- 指摘内容: 業務処理が呼ぶのは DelayedTemplate と TransactionalS3Accessor（478-479、501、506行）。シーケンスでは Delayed と S3Accessor になっている。FW_G_BACKEND_12 では Delayed はコミット時の送信に使い、業務からは呼ばないとしている。
- 根拠: 同文書 478-479行、FW_G_BACKEND_12:158
- 修正案: 「participant DT as DelayedTemplate」を追加し、（2）は「BL->>DT」、（4）は「TM->>DLY」にする。「participant S3A as S3Accessor」は「participant S3A as TransactionalS3Accessor」にする。
- 判定: 修正する
- 修正方針:No.81の指摘に合わせて修正。
- 結果: FW_G_BACKEND_08: 適用済

### 83. [推奨] 整合性: DelayedTemplate のパッケージが、08 の図と使用例・FW_G_BACKEND_12 で異なる

- 対象: FW_G_BACKEND_08:44, 51, 78-80, 136
- 原文:
  > DT("DelayedTemplate"):::iface
- 指摘内容: 図ではインタフェース DelayedTemplate を transaction パッケージの中に描いている。使用例は `delayed.DelayedTemplate` で、12 の図でも delayed パッケージに置いている。参考実装では、インタフェース `DelayedTemplate` は delayed パッケージにあり、その実装（`defaultTransactionalDelayedTemplate`）と生成関数 `NewDelayedTemplate` は transaction パッケージにある。インタフェースと実装でパッケージが異なることが、図からも一覧からも読み取れない。
- 根拠: 同文書 469、478行、FW_G_BACKEND_12:40-41。流用元での記載誤りのため。
- 修正案:
  - 図（44〜51行）: transaction のサブグラフから「DT("DelayedTemplate"):::iface」を削除し、見えない線を「TDLA ~~~ TS3」「MM ~~~ TXI」に組み直す（TM は単独で置く）。
  - 図（78〜80行）: PkgDelayed のサブグラフを「subgraph PkgDelayed["delayed"]」「Delayed("Delayed"):::iface」「DT("DelayedTemplate"):::iface」「end」にする。
  - 図は依存の矢印を描かない形式のため、実装のパッケージは図には描かず、コンポーネント一覧で示す。
  - 136行（コンポーネント一覧 No.2）: 「| 2 | DelayedTemplate | トランザクション管理用のディレード送信機能のテンプレートのインタフェース（delayedパッケージ）。実装は本機能（transactionパッケージの NewDelayedTemplate）が提供し、TransactionalDelayedAccessor にメッセージを蓄積する。 |」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_08: 適用済

### 84. [推奨] 整合性: 08 の図の OSS に、利用ライブラリの pgx（github.com/jackc/pgx/v5）と database/sql がない

- 対象: FW_G_BACKEND_08:99-105
- 原文:
  > OSS2["github.com/cockroachdb/errors"]:::struct
- 指摘内容: 利用ライブラリとコンポーネント一覧にあるライブラリが図に描かれていない。
- 根拠: common.md 1.（図中のノード名と一覧の名称を一致させる）、同文書 25-27、154-156行
- 修正案: 指摘135に合わせ、pgx はモジュール `github.com/jackc/pgx/v5` の1つのノードにまとめる（stdlib パッケージのノードは作らない）。
  - OSS サブグラフに「OSS3["github.com/jackc/pgx/v5"]:::struct」を追加し、見えない線を「OSS1 ~~~ OSS2 ~~~ OSS3」にする。
  - 標準ライブラリとして「subgraph STD["標準ライブラリ"]」「STD1["database/sql"]:::struct」「end」を追加する。
- 判定: 修正する
- 修正方針:案通り（指摘135に合わせて、pgx は github.com/jackc/pgx/v5 の1つにまとめる）。
- 結果: FW_G_BACKEND_08: 適用済

### 85. [推奨] 具体性: 08 の Update の内容が「登録する」になっていて、更新後の値がない

- 対象: FW_G_BACKEND_08:402
- 原文:
  > コンシューマの業務処理終了後に「メッセージステータス」を登録する（UPDATE）。
- 指摘内容: 更新後の値（complete）が書かれていない。
- 根拠: 同文書 385、394行
- 修正案: 「コンシューマの業務処理終了後に「メッセージステータス」を complete に更新する（UPDATE）。」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_08: 適用済

### 86. [推奨] 粒度: 08 の概要が1文だけで、機能一覧の概要と責任分界が書かれていない

- 対象: FW_G_BACKEND_08:7
- 原文:
  > DBトランザクションの整合性を確保する機能を提供する。
- 指摘内容: 機能一覧の概要（RDBMS（PostgreSQL）の複数のDB操作を一つのトランザクションとして管理する）から書き始めていない。SQS と S3 の整合性担保や、業務と AP 基盤の責任分界も概要に書かれていない。
- 根拠: 【機能一覧】No.8、software-framework-design.md「1.1 概要」の記述ガイド
- 修正案: 「RDBMS（PostgreSQL）における複数のDB操作を一つのトランザクションとして管理し、データの整合性を確保する機能を提供する。あわせて、DBトランザクションに参加できないSQSへのメッセージ送信とS3へのアップロードについて、整合性を担保する仕組みを提供する。業務APは業務処理（ServiceFunc）を実装し、コミットとロールバックは本機能が行う。」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_08: 適用済

### 87. [推奨] 構造: 08 の使用例の注釈番号（2）が重複し、import に repository がない

- 対象: FW_G_BACKEND_08:464-488, 517
- 原文:
  > // (2) ビジネスロジックの構造体
- 指摘内容: 474行と482行の両方が（2）。477行の repository.SampleRepository に対応する import もない。
- 根拠: software-framework-design.md 3.（注釈番号と説明の1対1対応）、common.md 3.
- 修正案: 482行以降の番号を（3）〜（7）に振り直し、516-521行の説明も合わせる。import に業務の repository パッケージを追加する。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_08: 適用済

### 88. [重要] 論理: 09 の WARN ログの分類が「ログの種類」と「ログ出力の責任分担」で矛盾している

- 対象: FW_G_BACKEND_09:17-18, 40-41
- 原文:
  > | 監視ログ | 障害の内容を記録し、システム基盤（運用管理のログ監視機能）で検知するために出力するログ。 | 運用ログ（WARN・ERROR） |
- 指摘内容: 18行では WARN を監視ログとし、40-41行では WARN を業務ログとしている。
- 根拠: 同文書 40-41行
- 修正案: 17行の「既存の記載」列の「運用ログ（INFO）」を「運用ログ（INFO・WARN）」に、18行の「運用ログ（WARN・ERROR）」を「運用ログ（ERROR）」にする。40-41行（WARN を業務ログとする行）は変更しない。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済

### 89. [重要] 論理: 09 のログレベルのデフォルト値が本文とプロパティ表で異なる

- 対象: FW_G_BACKEND_09:167, 290
- 原文:
  > デフォルトの設定値は「debug」
- 指摘内容: 167行はデフォルトを debug とし、290行はデフォルト値を「Info」とし、さらに環境によって info と debug を切り替えるとしている。大文字・小文字も揺れている。
- 根拠: common.md 3.（設定値の決まり方が本文と表で異なる）
- 修正案: 167行を「デフォルトの設定値は、本番相当の環境（環境変数「ENV」が「stg」、「prd」、「stg2-a」のいずれか）では「info」、それ以外の環境では「debug」」にし、290行も同じ内容（小文字）にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済

### 90. [重要] 論理: 09 で出力形式を「json（固定値）」としているが、LOGCONFIG_DEVELOPMENT で出力形式が変わる

- 対象: FW_G_BACKEND_09:165, 292
- 原文:
  > | 1 | 出力形式 | json（固定値） | ログの出力形式を設定する。json形式で固定。 |
- 指摘内容: 292行ではローカル環境で LOGCONFIG_DEVELOPMENT を true にするとログフォーマットが変わるとしている。そのときの形式も書かれていない。
- 根拠: 同文書 292行
- 修正案: 165行を「| 1 | 出力形式 | json（可変） | ログの出力形式を設定する。通常はjson形式で出力する。<br>環境変数「LOGCONFIG_DEVELOPMENT」が「true」の場合（ローカル環境（ENVが「local」または「localTest」）の既定値）は、開発用のテキスト形式（時刻、ログレベル、呼び出し元、メッセージのタブ区切り。スタックトレースは出力しない）で出力する。 |」にする。
  - 任意: 開発用のテキスト形式では、出力先は stderr、ログレベルは debug になり、「LOGCONFIG_LOGPATH」「LOGCONFIG_LOGLEVEL」の設定は使われない。必要であれば、上の説明の末尾に「この場合、出力先とログレベルの設定は適用されない（出力先はstderr、ログレベルはdebug）。」を追加する。
- 判定: 修正する
- 修正方針:案通り。任意欄の修正も適用する。
- 結果: FW_G_BACKEND_09: 適用済

### 91. [重要] 構造: 09 のマスク用の MaskForStruct と MaskForMap が API 仕様に書かれていない

- 対象: FW_G_BACKEND_09:27-28, 261
- 原文:
  > - 業務ログとして構造体を出力する場合は、構造体のフィールドに `mask` タグを付け、`MaskForStruct` でマスクしてから出力する。
- 指摘内容: 業務開発者が使う API なのに、引数・戻り値・許可リストの設定方法が API 仕様にない。他の文書にも定義がない。
- 根拠: software-framework-design.md「3.1 API仕様の各APIについて」
- 修正案: API 仕様に「#### マスクのAPI仕様」を追加し、MaskForStruct と MaskForMap の引数、戻り値、mask タグの書式、許可リストの設定先を書く。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済（09のレビューで合意した仕様（MaskForStruct(v any) any、MaskForMap(v map[string]string) map[string]string、maskタグ、大文字・小文字を区別しない許可リスト）で記載した。利用者の指示で、マスクは「*」に置き換え（phoneは下4桁を残す）、MaskForMapはリクエストヘッダ専用のFW内の関数とし、許可リストはコードで定義して一般にログに出してよいキーを登録した）

### 92. [重要] 論理: 09 の関数名 ErrorWithUnexpectedError が異なる引数で2回定義されている

- 対象: FW_G_BACKEND_09:279-280
- 原文:
  > | 5 | ErrorWithUnexpectedError | CodableError付きの文章をログに呼び出す関数。 | 引数 | MultiCodableError | エラーコード定義つきエラー情報 | - |
- 指摘内容: No.3 と No.5 が同じ名前。Go では同じ名前のメソッドを重ねて定義できない。参考実装の Logger インタフェースには、No.5 に当たる関数（MultiCodableError を受け取るエラーレベルの関数）はない（FW_G_COMMON_06:182 の記載がそのまま残ったもの）。
- 根拠: 同文書 275、277行。流用元での記載誤りのため。
- 修正案: No.5 の2行（279・280行）を削除し、No.6 Sync を No.5 に繰り上げる。Sync の説明は、参考実装の処理（ログのフラッシュ）に合わせて「| 5 | Sync | バッファリングされたログを書き出す（フラッシュする）。 | 引数 | - | - | - |」「| 5 | Sync | バッファリングされたログを書き出す（フラッシュする）。 | 戻値 | error | 書き出しに失敗した場合のエラー情報 | - |」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済

### 93. [重要] 論理: 09 の使用例のコードにコンパイルできない誤りがある

- 対象: FW_G_BACKEND_09:455/470, 522-531, 533, 546, 581-583, 589, 591, 597, 628
- 原文:
  > func New(log logging.Loger) SampleService {
- 指摘内容: 581行の logging.Loger（綴り）、583行の「log logging」（構文）、628行の SetOutputRequestData(truse)、523・531行の SampleService として sampleMap を返しインタフェースのポインタをレシーバにしている点、455行のインタフェースは Execute で 470行の実装は Example、589行の非公開 example。
- 根拠: common.md 3.、同文書 264行（SetOutputRequestData の引数は bool）
- 修正案: 581-583行は「func New(log logging.Logger) SampleService {」「    return &sampleService{」「        log: log,」にする。628行は「ac.GetLogger().SetOutputRequestData(true)」にする。統計分析・業務監査の例は運用ログの例（458-467行）と同じ構造体を使い、メソッド名を Execute に揃える。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済

### 94. [推奨] 具体性: 09 の ErrorWithUnexpectedError の引数（error）の論理項目名が誤っている

- 対象: FW_G_BACKEND_09:275
- 原文:
  > | 3 | ErrorWithUnexpectedError | 予期せぬエラーをログに出力する。 | 引数 | error | エラーコード定義つきエラー情報 | - |
- 指摘内容: 型は error なのに、論理項目名が CodableError と同じ「エラーコード定義つきエラー情報」になっている。
- 根拠: 同文書 204行（error 型は「エラー情報」）
- 修正案: 「| 3 | ErrorWithUnexpectedError | 予期せぬエラーをログに出力する。 | 引数 | error | エラー情報 | - |」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済

### 95. [推奨] 論理: 09 の Audit の「ログの種類」の説明が「カテゴリの詳細は」になっている

- 対象: FW_G_BACKEND_09:251
- 原文:
  > | 1 | Audit | 受け取ったログメッセージをjsonにして出力する。 | 引数 | string | ログの種類。<br>カテゴリの詳細は[Audit](#Audit)のログを参照されたい。 | - |
- 指摘内容: 「ログの種類」の行に、カテゴリの参照が書かれている。
- 根拠: 同文書 240行（Statistics は「ログの種類の詳細は」）
- 修正案: 「ログの種類。<br>ログの種類の詳細は[Audit](#Audit)のログを参照されたい。」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済

### 96. [推奨] 表記ゆれ: 09 の Statistics の引数の型が値の式（{}付き）になっている

- 対象: FW_G_BACKEND_09:242
- 原文:
  > | map\[string\]any{} |
- 指摘内容: 型の欄にコンポジットリテラルの書き方をしている。
- 根拠: 同文書 253行「map\[string\]string」
- 修正案: 「| map\[string\]any |」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済

### 97. [推奨] 具体性: 09 の AddInfo・AddStatisticsInfo・ClearInfo・ClearStatisticsInfo の説明で、対象のログと設定の動きが区別できない

- 対象: FW_G_BACKEND_09:225-232
- 原文:
  > | 2 | AddStatisticsInfo | ログに出力するキーと値のペアを追加する。 | 引数 |
- 指摘内容: AddInfo と AddStatisticsInfo、ClearInfo と ClearStatisticsInfo が同じ説明文で、どのログ（運用ログか統計分析ログか）を対象にするのかが区別できない。また参考実装では、AddInfo・AddStatisticsInfo は呼ぶたびに前回設定した内容を置き換えるため、「追加する」と書くと積み増す動きに読める。
- 根拠: common.md 2.（処理の結果）
- 修正案: 関数説明の列を、次のように直す（各関数の「引数」「戻値」の2行とも）。
  - AddInfo（225・226行）: 「運用ログに出力するキーと値のペアを設定する。前回設定した内容は置き換える。」
  - AddStatisticsInfo（227・228行）: 「統計分析ログに出力するキーと値のペアを設定する。前回設定した内容は置き換える。」
  - ClearInfo（229・230行）: 「運用ログに出力する情報（AddInfoで設定したもの）を初期化する。」
  - ClearStatisticsInfo（231・232行）: 「統計分析ログに出力する情報（AddStatisticsInfoで設定したもの）を初期化する。」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済

### 98. [推奨] 表記ゆれ: 09 の関数説明「ログとして呼び出す関数」が他の行の「ログとして出力する」と揃っていない

- 対象: FW_G_BACKEND_09:208-219, 279
- 原文:
  > | 2 | InfoE | エラー情報とメッセージIDを引数に受け渡し、対応した文章をログとして呼び出す関数。 | 引数 | error |
- 指摘内容: 他の行は「〜をログとして出力する。」と書いている。
- 根拠: 同文書 190行
- 修正案: 「エラー情報とメッセージIDを受け渡し、対応したメッセージをログとして出力する。」（208-219行のすべて）
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済

### 99. [推奨] 構造: 09 の API 仕様の小見出しが、太字ラベルと H4 見出しで混在している

- 対象: FW_G_BACKEND_09:183, 200, 236, 247
- 原文:
  > **ID,メッセージのみのログ出力（関数の末尾無し）**
- 指摘内容: 221、234行などは H4 見出し、183、200行は太字だけ。
- 根拠: software-framework-design.md 2.（APIごとにH4見出し）
- 修正案: 「#### ID・メッセージのみのログ出力のAPI仕様（関数の末尾無し）」「#### エラーのログ出力のAPI仕様（関数の末尾E）」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済

### 100. [推奨] 整合性: 09 の運用ログの日時の形式と出力例が一致しない（ミリ秒の区切り）

- 対象: FW_G_BACKEND_09:308, 320, 330, 338
- 原文:
  > {"Timestamp":"2020-02-04 15:59:52:615","Level":"INFO","MessageObj":{"内部MsgID":"内部メッセージID","外部MsgID":"外部メッセージID","メッセージ":"REST API呼び出し[http://localhost:18080/api/vi/patient/01000001/\*/00000990]"},"RequestID":"LambdaのリクエストID","ServiceName":"サービス名","ProcessName":"処理名","ExecutionRequestID":"実行依頼ID（該当する場合）"}
- 指摘内容: 形式は「yyyy-MM-dd HH:mm:ss.SSS」なのに、出力例ではミリ秒の前がコロンになっている（338行も同じ）。
- 根拠: 同文書 308、330行
- 修正案: 320行と338行の「15:59:52:615」を「15:59:52.615」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済

### 101. [推奨] 整合性: 09 の統計分析・業務監査・リクエストデータ出力ログの日時の形式と出力例が一致しない

- 対象: FW_G_BACKEND_09:357, 365, 382, 388, 403, 410
- 原文:
  > | 日時 | ログ出力対象の処理が実行された現在日時（JST）を示す。形式は「yyyy-MM-dd HH:mm:ss」とする。 | time |
- 指摘内容: 本文（357、382、403行）の形式は「yyyy-MM-dd HH:mm:ss」、出力例（365、388、410行）は「2006-01/02 15:04:05」で、一致しない。参考実装では、これらのログの time は「2006/01/02 15:04:05」（スラッシュ区切り、ミリ秒なし）で出力しており、本文と出力例のどちらも実装と合わない。また、運用ログの Timestamp（「yyyy-MM-dd HH:mm:ss.SSS」）と書式が異なることが読み取れない。
- 根拠: 同文書 308、357、382、403行。流用元での記載誤りのため。
- 修正案:
  - 357、382、403行: 「形式は「yyyy-MM-dd HH:mm:ss」とする。」を「形式は「yyyy/MM/dd HH:mm:ss」とする（運用ログの Timestamp とは書式が異なる）。」にする。
  - 365、388、410行: 出力例の「2006-01/02 15:04:05」を「2006/01/02 15:04:05」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済

### 102. [推奨] 整合性: 09 の運用ログの詳細にある「結果」と「所要時間」がフォーマットにない

- 対象: FW_G_BACKEND_09:300, 314-315
- 原文:
  > | 結果 | 処理の結果（処理完了時のログに付与する）。 | Result |
- 指摘内容: 300行のフォーマットに Result と ElapsedTime がない。
- 根拠: common.md 1.（表・本文・コード例で同じ名称）
- 修正案: 300行のフォーマットに「,"Result":"結果（処理完了時）","ElapsedTime":"所要時間（処理完了時）"」を加え、所要時間の単位を書く。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済（所要時間の単位は、利用者の指示でGoのtime.Durationの最小単位のナノ秒とした）

### 103. [推奨] 整合性: 09 のエラー出力時の項目表にフォーマットの項目が足りず、出力例の Level が INFO になっている

- 対象: FW_G_BACKEND_09:324, 328-334, 338
- 原文:
  > "StackTrace":"func1,func2,func3"
- 指摘内容: 328-334行の表に ServiceName、ProcessName、ExecutionRequestID がない。エラー出力時の出力例なのに Level が "INFO"。
- 根拠: 同文書 324、326行
- 修正案: 338行の "Level":"INFO" を "Level":"ERROR" にし、表にサービス名、処理名、実行依頼IDの行を追加する。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済

### 104. [推奨] 論理: 09 でメッセージIDは WARN・ERROR だけが出力するとしているが、INFO のフォーマットにも含まれている

- 対象: FW_G_BACKEND_09:326
- 原文:
  > WARN、ERRORレベルのログでは、ログのメッセージIDも併せて出力されるフォーマットとなっている。
- 指摘内容: 300、310行では INFO でも内部MsgID と外部MsgID を出力している（DEBUG だけが文字列）。
- 根拠: 同文書 300、310行
- 修正案: 「DEBUG以外のレベルのログでは、内部メッセージIDと外部メッセージIDも併せて出力されるフォーマットとなっている。」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済

### 105. [推奨] 論理: 09 のリクエストデータ出力ログの説明と出力例が、運用ログの定義と食い違っている

- 対象: FW_G_BACKEND_09:396, 404, 410, 635
- 原文:
  > 業務開発者が意識する必要のある項目は、リクエストID、リクエストボディのサイズのみである。
- 指摘内容: 635行ではログの出力はフレームワークが行い業務での呼び出しは不要としている。311行ではリクエストIDは Lambda のリクエストIDとしているが、出力例は "I0001"。
- 根拠: 同文書 311、635行
- 修正案: 396行を「業務開発者が意識する必要のある項目はない（ソフトウェアフレームワークが出力する）。」、404行を「LambdaのリクエストID。運用ログと紐づけするためのID。」、410行の "I0001" を "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx" にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済

### 106. [推奨] 表記ゆれ: 09 のログの JSON キーで、リクエストIDとボディサイズの表記が揺れている

- 対象: FW_G_BACKEND_09:300, 346, 394
- 原文:
  > "requestID":"リクエストID"
- 指摘内容: RequestID（運用ログ）、requestId（統計分析ログ）、requestID（リクエストデータ出力ログ）、request_body_size と requestBodySize が混在している。
- 根拠: common.md 1.（大文字・小文字）
- 修正案: 本プロジェクトの FW では camelCase の `requestId`・`requestBodySize` に統一する。09 の 346行の `request_body_size` を `requestBodySize` に、394行の `"requestID"` を `"requestId"` にする。300行の運用ログの `RequestID` も、他の項目（Timestamp、Level 等）と同じ PascalCase のまま残すか、`requestId` にそろえるかを判定で決める。
- 判定: 修正する
- 修正方針:すべてcamelCaseで統一。
- 結果: FW_G_BACKEND_09: 適用済（利用者の指示で、運用ログのすべてのキーをcamelCaseにした。17のログの出力例も合わせた）／FW_G_BACKEND_27: 適用済

### 107. [推奨] 表記ゆれ: 09 で「フィルタ」と「フィルター」が混在している

- 対象: FW_G_BACKEND_09:354, 379
- 原文:
  > trueとすることで、CloudWatch Logsのサブスクリプション・フィルタのフィルター条件となる。<br>統計分析は出力するので常にtrue。
- 指摘内容: 同じ文の中で長音の有無が揺れている（379行も同じ）。
- 根拠: common.md 1.（長音）
- 修正案: 「フィルター条件」を「フィルタ条件」にする（354、379行）。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済

### 108. [推奨] 論理: 09 の「ログ出力の責任分担」に監査ログの行がない

- 対象: FW_G_BACKEND_09:35-43
- 原文:
  > | 監視ログ | ERROR | システムエラー発生時 | ソフトウェアフレームワーク | ○ |
- 指摘内容: 13行でログを3種類としているのに、責任分担の表には業務ログと監視ログしかない。使用例（595行）では業務APが Audit を呼んでいる。
- 根拠: 同文書 13、595行
- 修正案: 43行の後に「| 監査ログ | - | 監査証跡の記録が必要な業務処理の任意のタイミング | 業務AP | ○ |」を追加する。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済

### 109. [推奨] 整合性: 09 で Date を構造体としているが、FW_G_BACKEND_26 ではインタフェース

- 対象: FW_G_BACKEND_09:88, 144
- 原文:
  > | 3 | Date | システム時刻取得機能の構造体。 |
- 指摘内容: 26 では Date は「システム時刻取得のインターフェイス」で、構造体は defaultSystemDateManager。
- 根拠: FW_G_BACKEND_26:100-101
- 修正案: 「| 3 | Date | 【FW_G_BACKEND_26 システム時刻取得】機能のインタフェース。 |」にし、88行を「Date("Date"):::iface」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済

### 110. [推奨] 構造: 09 の「出力例を以下に示す」の後に出力例がない

- 対象: FW_G_BACKEND_09:602
- 原文:
  > 上記のログ出力の出力例を以下に示す。
- 指摘内容: この文の後は注釈の説明リストで、出力例がない。
- 根拠: common.md 3.（参照が実在するか）
- 修正案: この行を削除する（または、注釈の後に出力例の JSON を追加する）。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_09: 適用済

### 111. [重要] 整合性: 10 で設定ファイルの拡張子を「.yml」とする記述が名称付与基準と食い違い、作業指示も残っている

- 対象: FW_G_BACKEND_10:177（関連: 205, 207）
- 原文:
  > - 設定ファイルの拡張子は、実装に合わせて「.yml」とする（使用例の「.yaml」の記載は、実装に合わせて修正すること）。
- 指摘内容: 名称付与基準（物理名: Go）ではファイル名は messages.yaml と msg_id_mapping.yaml に固定されている。使用例も .yaml のままで、文書の修正指示が本文に残っている。
- 根拠: 名称付与基準.md「5. 設定ファイル・メッセージ関連」No.37、No.38
- 修正案: 本プロジェクトの FW は新しく作るため、名称付与基準どおり .yaml とする。177行を「- 設定ファイル名は、【名称付与基準】（物理名: Go）に従い「messages.yaml」「msg_id_mapping.yaml」とする。」にし、作業指示（「使用例の「.yaml」の記載は、実装に合わせて修正すること」）は削除する。使用例（205、207行）の .yaml は変更しない。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_10: 適用済

### 112. [重要] 論理: 10 の使用例で LoadMessage の戻り値を受け取らずに err を判定している

- 対象: FW_G_BACKEND_10:217-218, 279
- 原文:
  > msg.LoadMessage(Messages_yaml, MsgIdMappingBinary)
- 指摘内容: err が定義されていないためコンパイルできない。Execute（260-279行）にも return がない。
- 根拠: FW_G_BACKEND_01:309「err := ac.GetMessageSource().LoadMessage(...)」
- 修正案: 「    err := msg.LoadMessage(Messages_yaml, MsgIdMappingBinary)」にする。279行の前に、msg と msgObj を使う処理と「    return nil, nil」を追加する。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_10: 適用済

### 113. [推奨] 用語: 10 でメッセージIDの先頭の要素を「区分」と呼んでいて、名称付与基準と食い違う

- 対象: FW_G_BACKEND_10:20, 22
- 原文:
  > メッセージIDの先頭の区分と、対応するログレベルは次のとおりである
- 指摘内容: 名称付与基準では先頭は「レベル（i/w/e）」、2番目が「メッセージ区分（fraw、comn、A01）」。
- 根拠: 名称付与基準.md「6. データ・メッセージ・スケジュールID」メッセージID
- 修正案: 「メッセージIDの先頭のレベルと、対応するログレベルは次のとおりである」とし、表の見出しを「| レベル | 用途 | 対応するログレベル |」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_10: 適用済

### 114. [推奨] 具体性: 10 の LoadMessage の説明・備考が引数（バイト配列）と合っていない

- 対象: FW_G_BACKEND_10:130-132
- 原文:
  > | 業務処理に関連するファイルデータやファイルパスを保持するオブジェクト。 |
- 指摘内容: 引数は YAML の内容をバイト配列にしたもので、ファイルパスやオブジェクトではない。131行の「バイナリ形式」も同様。また参考実装では、業務のメッセージに加えて本機能が持つ共通メッセージもまとめてマップに設定すること、マッピング情報は空（長さ0）でもよいこと、YAML の解析に失敗した場合にエラーを返すことが、関数説明と備考から読み取れない。
- 根拠: 同文書 166、205-208行。流用元での記載誤りのため。
- 修正案: 130〜132行（LoadMessage の3行）を次のようにする。
  - 関数説明（3行とも）: 「業務のメッセージ定義ファイルとメッセージマッピングファイルの内容（バイト配列）を読み込み、本機能が持つ共通メッセージとまとめてマップに設定する。YAMLの解析に失敗した場合はエラーを返す。」
  - 130行の備考: 「業務のメッセージ定義ファイル（YAML）の内容のバイト配列。」
  - 131行の備考: 「メッセージマッピングファイル（YAML）の内容のバイト配列。マッピングが不要な場合は空（長さ0）を指定する。」
  - 131行の論理項目名「メッセージマッピング情報」は変更しない（型の説明ではなく項目名のため）。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_10: 適用済

### 115. [推奨] 粒度: 戻り値の「論理項目名」の列に、型や性質（文字列型、ポインタ）を書いている

- 対象: FW_G_BACKEND_10:135, 139, 143-144、21:112
- 原文:
  > | 戻値 | string | 文字列型 | マップから取得したメッセージIDに対応するメッセージ。 |
- 指摘内容: 論理項目名が「文字列型」「ポインタ」になっている。10:139 は型の列に構造体の説明が入っている。
- 根拠: software-framework-design.md 2.（出力情報の列: 項目名、型、説明）、記述ガイド「論理項目名を記載」
- 修正案: 10:135 は「| 戻値 | string | メッセージ | マップから取得したメッセージIDに対応するメッセージ。 |」、10:139 は「| 戻値 | \*Message | メッセージ構造体（内部メッセージID：InsideMsgId、外部メッセージID：OutsideMsgId、メッセージ：Msg） | ... |」、10:143 は「外部メッセージID」、10:144 は「メッセージ」、21:112 は「| 戻値 | \*ValidErrors | 検証エラー情報（XSD検証のエラーメッセージ一覧） |」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_21: 適用済／FW_G_BACKEND_10: 適用済

### 116. [推奨] 具体性: 10 の GetOutsideMessage の引数名が「ID」だけになっている

- 対象: FW_G_BACKEND_10:141
- 原文:
  > | 引数 | string | ID | メッセージ定義で定義されているID。 |
- 指摘内容: 内部か外部かが分からない（332行では内部メッセージIDを指定するとしている）。
- 根拠: 同文書 325、332行
- 修正案: 「| 引数 | string | 内部メッセージID | メッセージファイルで定義されている内部メッセージID。 |」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_10: 適用済

### 117. [推奨] 整合性: 10 の埋め込み文字に使える型の一覧と verb 表が一致せず、注記番号「※1」が2つの意味で使われている

- 対象: FW_G_BACKEND_10:134, 147-155, 164, 179, 183-193
- 原文:
  > ※1：Sprintfを使用するため下記の型のいずれかでないといけない。
- 指摘内容: 147-155行にはチャネルがなくスライスがある。183-193行の表にはチャネルがありスライスがない。※1 は API 仕様（134行）と設定ファイル（164、179行）で別の内容を指している。
- 根拠: common.md 1.
- 修正案: 147-155行にチャネルを追加し、表にスライス（%v）の行を追加する。設定ファイルの注記は「※2」「※3」に振り直す。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_10: 適用済

### 118. [推奨] 整合性: 11 の利用ライブラリに「github.com/spf13」と書いていて、図・一覧の spf13/cast、spf13/viper と一致しない

- 対象: FW_G_BACKEND_11:56
- 原文:
  > | 2 | github.com/spf13 | 設定ファイルの読み込みを行う。 |
- 指摘内容: github.com/spf13 は組織名でライブラリ名ではない。機能一覧の実現方式は spf13/viper としている。
- 根拠: 同文書 97-98、145-146行、【機能一覧】No.11
- 修正案: 「| 2 | github.com/spf13/viper | 設定ファイルの読み込みを行う。 |」と「| 3 | github.com/spf13/cast | 型変換を行う。 |」に分け、以降の番号を振り直す。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_11: 適用済

### 119. [推奨] 表記ゆれ: 11 の環境変数「ENV」の値の大文字・小文字が揺れていて、値の一覧が FW_G_BACKEND_09 と一致しない

- 対象: FW_G_BACKEND_11:35, 37
- 原文:
  > ローカル実行（環境変数「ENV」が「Local」または「LocalTest」の場合）
- 指摘内容: 35行は local、localTest（小文字始まり）、37行は Local、LocalTest。09:290 にある「stg2-a」が 35行の一覧にない。
- 根拠: 同文書 35行、FW_G_BACKEND_09:290, 292
- 修正案: 37行を「ローカル実行（環境変数「ENV」が「local」または「localTest」の場合）」にし、35行の一覧に「stg2-a」を加える。
- 判定: 修正する
- 修正方針:37行を「ローカル実行（環境変数「ENV」が「local」または「localTest」の場合）」にする修正のみ行う。
- 結果: FW_G_BACKEND_11: 適用済

### 120. [推奨] 表記ゆれ: 11 で「SecretManager」と「Secrets Manager」が混在し、論理名「Hosted URL」「EXTENSION URL」が分かりにくい

- 対象: FW_G_BACKEND_11:185-186
- 原文:
  > | 4 | EXTENSION URL | APPCONFIG_SM_EXTENSION_URL | SecretManagerのエンドポイント。 | - |
- 指摘内容: 16、26行では「Secrets Manager」と書いている。
- 根拠: common.md 1.
- 修正案: 「| 4 | Secrets ManagerプロファイルのURL | APPCONFIG_SM_EXTENSION_URL | AppConfig Lambda Extensionで、Secrets Managerのプロファイルを取得するエンドポイント。 | - |」とし、185行の論理名も「Hosted ConfigurationのURL」にする。
- 判定: 修正する
- 修正方針:「| 4 | Secrets ManagerプロファイルのURL | APPCONFIG_SM_EXTENSION_URL | AppConfig Lambda Extensionで、Secrets Managerのプロファイルを取得するエンドポイント。 | - |」のみ修正する。
- 結果: FW_G_BACKEND_11: 適用済

### 121. [推奨] 具体性: 11 の API の説明がすべて「AppConfigの取得を実装する」で、概要の取得順と合わない

- 対象: FW_G_BACKEND_11:157-175
- 原文:
  > | 1 | GetWithContains | AppConfigの取得を実装する。 | 引数 | string | AppConfigマップのキー | - |
- 指摘内容: 環境変数と設定ファイルから値を取る場合が説明に反映されていない。各 API の違い（型、デフォルト値の有無）も読み取れない。
- 根拠: 同文書 29-33行
- 修正案: 「キーに対応する設定値を、「概要」の取得順（AppConfig、環境変数、設定ファイル）で文字列として取得する。」のように、取得元と型ごとに説明を書き分ける。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_11: 未適用（指摘122で対象のAPI（キー指定の取得）がなくなったため）

### 122. [推奨] 整合性: 11 に機能一覧の実現方式（妥当性検証・Go構造体での管理・Lambdaレイヤー・キャッシュ・取得の契機）が書かれていない

- 対象: FW_G_BACKEND_11:20-39, 150-175, 250-262
- 原文:
  > AppConfigの値は、Reloadメソッドにより再取得できる。
- 指摘内容: 機能一覧には「AWS AppConfig Agent Lambda ExtensionをAWS Lambdaレイヤーとして設定し、配信済み設定の取得・更新確認およびキャッシュ管理を行う」「リクエスト処理の開始時等に…取得する」「型変換・妥当性検証を行ったうえでGo構造体として管理」とある。本書には次の記載がない。
  - Reload を誰がいつ呼ぶのか。
  - Extension の配置と、キャッシュ・更新確認の扱い。
  - 型変換と妥当性検証の方法。API はキーを指定して文字列・数値・真偽値で取り出す形（GetWithContains、GetInt など）だけで、Go 構造体で管理する方法と妥当性検証がない。数値・真偽値に変換できない値は、エラーにならず「キーがない」と同じ扱いになり、設定ミスに気づけない。
- 根拠: 【機能一覧】No.11 実現方式。流用元での記載誤りのため。
- 修正案:
  1. 39行の後に追記する: 「Reloadは、インタセプタ（【FW_G_BACKEND_01 オンラインAP実行制御】のHandle、AsyncHandle、SimpleHandle）がLambdaの呼び出しごとに呼び出す。業務側で呼び出す必要はない。」
  2. プロパティを Go 構造体で管理し、構造体タグで妥当性検証を行う方式にする（「## 機能実現方式」「### 実現方式」に書く）。
     - 業務側は、プロパティを受け取る構造体を定義し、フィールドごとにプロパティのキーと検証ルールを構造体タグで指定する。検証ルールのタグは、【FW_G_BACKEND_05 入力チェック】と同じ validator（github.com/go-playground/validator/v10）のルール名（`required`、`min`、`max`、`oneof` など）と、05 で登録したカスタムバリデータ（`notblank` など）を使う。
     - 本機能は、「概要」の取得順（AppConfig、環境変数、設定ファイル）で値を集め、構造体のフィールドの型に変換して格納し、構造体タグのルールで検証する。型に変換できない値と、検証ルールに違反する値はエラーとする。
     - 例: `` TimeOut int `config:"Y00_HTTPCLIENT_TIME_OUT" validate:"required,min=1,max=60000"` ``（キーを指定するタグ名は viper の mapstructure タグを使う）。
     - 初期化時に検証エラーになった場合は、エラーを返し、Lambda の初期化を失敗させる。
     - Reload 時に検証エラーになった場合も、エラーを返す（前回の値は使わない）。インタセプタはエラーをログに出力し、業務処理を呼び出さずにエラーとして扱う（API はエラー応答を返し、SQS はメッセージを再受信し、それ以外は Lambda のエラーとして終了する）。
     - API 仕様（150-175行）に、構造体へ読み込んで検証する API（「Bind(target any) error」）を追加する。キーを指定して取り出す既存の API（GetWithContains、GetInt など）を残さない。
     - 利用ライブラリに github.com/go-playground/validator/v10 を追加する。
  3. 「## その他」に、【FW_G_BACKEND_01】の「Lambda Web Adapterの設定」と同じ形で「### AppConfig Lambda Extensionの設定」の表を追加する。
     - | 1 | Extensionの配置 | zipの場合はLambda Layerとして追加する。Dockerイメージの場合はイメージに配置する。 |
     - | 2 | 取得先URL | APPCONFIG_HOSTED_EXTENSION_URL、APPCONFIG_SM_EXTENSION_URL に、Extension（localhost:2772）のURLを設定する。 |
     - | 3 | キャッシュ・更新確認 | Extensionが行う。確認間隔は AWS_APPCONFIG_EXTENSION_POLL_INTERVAL_SECONDS（既定45秒）。 |
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_11: 適用済（修正案の例の `config` タグは誤りのため、mapstructure タグにした）

### 123. [推奨] 論理: 11 の使用例のプロパティキーが命名基準に従っておらず、戻り値の型も合わない

- 対象: FW_G_BACKEND_11:215, 239, 244
- 原文:
  > item1, ok := s.cfg.GetWithContains("check.item1")
- 指摘内容: キー "check.item1" はプロパティキーID（プロパティカテゴリID + "_" + キー名）の書式ではない。244行は string を *entity.Sample として返している。215行の fmt は使われていない。
- 根拠: 名称付与基準.md「7. プロパティ・API ID」プロパティキーID
- 修正案: キーを「"A01_CHECK_ITEM1"」のような書式にし、244行を item1 を使って entity.Sample を作り返す処理にし、import から "fmt" を削除する。
- 判定: 修正する
- 修正方針:案通り。ただし、指摘122の変更も含めて修正する。
- 結果: FW_G_BACKEND_11: 適用済

### 124. [推奨] 表記ゆれ: 11 の概要に「キー対応する」という脱字がある

- 対象: FW_G_BACKEND_11:7
- 原文:
  > キー対応するパラメータ値を取得する機能を提供する。
- 指摘内容: 助詞「に」が抜けている。
- 根拠: 体裁チェック.md「明らかな誤字脱字がないこと」
- 修正案: 「キーに対応するパラメータ値を取得する機能を提供する。」
- 判定: 修正する
- 修正方針:案通り。ただし、指摘122の変更があるので不要になると思われる。
- 結果: FW_G_BACKEND_11: 適用済

### 125. [推奨] 具体性: 11 のテンプレート生成日時の「ツール」が何か分からない

- 対象: FW_G_BACKEND_11:184
- 原文:
  > 最後にツールを実行して、テンプレートを作成した日時が自動で反映される。
- 指摘内容: ツール名と、テンプレートが何を指すのかが書かれていない（183行のハッシュ値も同様）。
- 根拠: common.md 2.（主体が不明な文）
- 修正案: 「最後に＜ツール名＞を実行して、＜テンプレート名＞を作成した日時が自動で反映される。」にする（未確定の場合は【TODO】と理由を書く）。
- 判定: 修正する
- 修正方針:Y00_CONFIG_GENERATE_TIMEの行を削除してナンバーなど体裁を整えて。
- 結果: FW_G_BACKEND_11: 適用済

### 126. [重要] 整合性: 12 の概要が、機能一覧の概要・実現方式（処理種別、実行依頼ID、受付結果の返却）と一致せず、依頼先を「バッチAP」としている

- 対象: FW_G_BACKEND_12:7
- 原文:
  > ディレードの際、オンラインAP（同期処理部分）から、バッチAP（非同期処理部分）へジョブの実行依頼する機能を提供する。
- 指摘内容: 機能一覧では「処理種別、処理に必要なパラメータ及び実行依頼IDをAmazon SQSへ送信する」「送信成功後に、実行依頼IDを含む受付結果を呼び出し元へ返却する」としている。本書には実行依頼IDの扱いと、受付結果の返却を誰が行うかが書かれていない。依頼先も 02 のディレード処理APではなく「バッチAP」と書いている。「実行依頼する」は助詞「を」が抜けている（FW_G_COMMON_09:7 も同文）。
- 根拠: 【機能一覧】No.12、【処理方式設計書】3.2 ディレード（モバイルアプリ）3.2.1 受付、FW_G_BACKEND_02
- 修正案: 7行を「オンラインAPから非同期処理（ディレード処理AP）の実行を依頼するため、業務APが指定したメッセージ（処理種別、処理に必要なパラメータ及び実行依頼IDを含む）をAmazon SQSへ送信する機能を提供する。送信は【FW_G_BACKEND_08 トランザクション管理】と連携し、DBトランザクションのコミット直前に行う。実行依頼IDの払い出し、受付結果の返却、処理状態・結果の記録は業務側が行う。」にする。API 仕様（SendTo* の戻り値は error のみ）は変更しない。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_12: 適用済

### 127. [推奨] 整合性: 12 の図でライブラリ（service/sqs）をデータストア（キュー）として描いていて、利用ライブラリにもない

- 対象: FW_G_BACKEND_12:64-65, 114
- 原文:
  > Queue[("github.com/aws/aws-sdk-go-v2/service/sqs")]:::struct
- 指摘内容: 「Simple Queue Service」サブグラフのデータストアがライブラリ名になっている。コンポーネント一覧 No.13 にあるが、利用ライブラリの表にはない。
- 根拠: go_md/FW_G_COMMON_09:54（「（Queue）」を送信先のキューとして記載）
- 修正案: 「Queue[("キュー（Amazon SQS）")]:::struct」にする。github.com/aws/aws-sdk-go-v2/service/sqs は OSS サブグラフと利用ライブラリの表に移す。
- 判定: 修正しない
- 修正方針:
- 結果: 未適用（判定: 修正しない）

### 128. [推奨] 具体性: 12 の各 API が Delayed と DelayedTemplate のどちらに属するのか、API 仕様から読み取れない

- 対象: FW_G_BACKEND_12:121-142
- 原文:
  > ディレード処理実行依頼機能のAPI仕様を以下に示す。
- 指摘内容: 158行では業務は DelayedTemplate だけを使い、Delayed は直接呼ばないとしているが、表がどちらのインタフェースか区別していない。
- 根拠: 同文書 103、115、158行
- 修正案: 「#### DelayedTemplate（業務ロジックが使用する）」（SendToStandardQueue、SendToFIFOQueue、SendToFIFOQueueWithDedupId）と「#### Delayed（トランザクション管理が使用する）」（GetSqsClient、GetDelaySeconds、SendMessageSDK）に分ける。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_12: 適用済

### 129. [推奨] 構造: 12 にシステム基盤とのインタフェース（キューの構築、送信権限）が書かれていない

- 対象: FW_G_BACKEND_12:196-200
- 原文:
  > その他の本サービスに係る特記すべき事項を以下に示す。
- 指摘内容: 「その他」が「なし。」になっているが、送信先のキュー（標準キュー）をシステム基盤で構築すること、Lambda の実行ロールに送信の権限が必要なことが書かれていない。本機能は、送信前にキュー名からキューのURLを取得（GetQueueUrl）してから送信するため、両方の権限が必要である。
- 根拠: software-framework-design.md「5.1 システム基盤とのインタフェース」、FW_G_BACKEND_02:227-230
- 修正案: 200行の「なし。」を、次の内容に置き換える。
  ```text
  ### システム基盤とのインタフェース

  送信先のキュー（標準キュー）は、システム基盤で構築すること。Lambdaの実行ロールには、送信先のキューに対する sqs:GetQueueUrl と sqs:SendMessage の権限を付与すること。
  ```
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_12: 適用済

### 130. [推奨] 表記ゆれ: 12 で送信の時点が「コミット時」となっていて、FW_G_BACKEND_08 の「コミットの直前」と一致しない

- 対象: FW_G_BACKEND_12:158, 202
- 原文:
  > `SendToStandardQueue` は、メッセージをJSONに変換してトランザクションに追加する。実際の送信は、コミット時に行われる。
- 指摘内容: 08 ではコミットの直前に送信するとしている。158行の「トランザクションがコミット時の送信」は助詞の誤りでもある。
- 根拠: FW_G_BACKEND_08:243, 299
- 修正案: 「実際の送信は、コミットの直前に行われる。」にし、158行を「トランザクションのコミット直前の送信」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_12: 適用済

### 131. [重要] リンク: 13 から FW_G_BACKEND_27 へのリンク先のファイル名が誤っており、記載内容も 27 と矛盾する

- 対象: FW_G_BACKEND_13:186
- 原文:
  > - 分散トレースの全体方針（X-Ray SDKの利用など）は、[FW_G_BACKEND_27 分散トレーシング](./_FW_G_BACKEND_27_分散トレーシング_ソフトウェアフレームワーク機能設計書.md)を参照すること。
- 指摘内容: リンク先の先頭に「_」が付いており、そのファイルは実在しない（リンク切れ）。また 27 は OpenTelemetry Go SDK と ADOT Collector を使う方式で、X-Ray SDK は使っていない。
- 根拠: フォルダ内のファイル名「FW_G_BACKEND_27_分散トレーシング_…md」、FW_G_BACKEND_27:18, 33-40
- 修正案: 「- 分散トレースの全体方針（OpenTelemetry Go SDKとADOT Collectorの利用など）は、【[FW_G_BACKEND_27 分散トレーシング](./FW_G_BACKEND_27_分散トレーシング_ソフトウェアフレームワーク機能設計書.md)】を参照すること。」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_13: 適用済

### 132. [推奨] 論理: 13 のコンポーネント図と一覧が本文の呼び出し関係と一致しない

- 対象: FW_G_BACKEND_13:80, 106, 107, 190
- 原文:
  > Svc -.-> Acc
- 指摘内容: 図では Service が RDBAccessor を使っているが、本文（190行）では GetDB を呼ぶのは TransactionManager で、Service は `*sql.Tx` を受け取るだけ。TransactionManager は図にない。一覧の No.8 apconfig と No.9 Logger も図にない。
- 根拠: 同文書 190, 239行、common.md 1.（図と一覧の名称一致）
- 修正案: 図に「TM("TransactionManager（FW_G_BACKEND_08）")」を追加して「TM --> Acc」とし、「Svc -.-> Acc」は削除する。apconfig と Logger のノードも追加する。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_13: 適用済

### 133. [推奨] 体裁: 13 の一覧の No と API の No が通番になっていない

- 対象: FW_G_BACKEND_13:99, 105, 122
- 原文:
  > | 2-2 | Repository（業務） |
- 指摘内容: No に「2-2」「7-2」が使われている。並び順も図の依存の順（Service→Repository→sqlc）と合わない。
- 根拠: 体裁チェック.md「項番に抜けがないこと」「章節項番号が通番」
- 修正案: 1〜11 の通番に振り直す（Repository を 2、sqlc 生成コードを 3、…）。API の「2-2 GetReadDB」は 3、Close を 4 にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_13: 適用済

### 134. [推奨] 表記ゆれ: 13 の接続プールの呼び方と、アイドル接続数のプロパティ名が揺れている

- 対象: FW_G_BACKEND_13:12, 151, 154, 156, 158, 161, 171
- 原文:
  > - データベースとのコネクションのプールを提供する（`*sql.DB`）。
- 指摘内容: 「コネクションのプール」(12)、「コネクションプール」(154)、「接続プール」(156 ほか) が混在している。プロパティ名は「アイドル最大接続数」(151) だが、本文では「アイドル接続数」(158, 161, 171)。
- 根拠: common.md 1.
- 修正案: 「接続プール」に統一する（12行は「- データベースとの接続プールを提供する（`*sql.DB`）。」、154の見出しは「### 接続プール」）。158・161・171行は「アイドル最大接続数」にする。
- 判定: 修正する
- 修正方針:「コネクションプール」で統一する。
- 結果: FW_G_BACKEND_13: 適用済

### 135. [推奨] 整合性: 13 の判定関数が使う pgconn が利用ライブラリの表になく、pgx の書き方が文書間で揃っていない

- 対象: FW_G_BACKEND_13:34-38, 134、FW_G_BACKEND_08:25-27, 154-156
- 原文:
  > | 1 | github.com/jackc/pgx/v5/stdlib | PostgreSQLのドライバ。database/sqlのドライバとして登録して利用する。 |
- 指摘内容: 13 の判定関数は `github.com/jackc/pgx/v5/pgconn` の PgError を使っているが、利用ライブラリの表は stdlib パッケージだけを書いている。stdlib も pgconn も同じモジュール `github.com/jackc/pgx/v5` のパッケージである。08 は、利用ライブラリとコンポーネント一覧で `github.com/jackc/pgx/v5` と `github.com/jackc/pgx/v5/stdlib` を別の行にしており、13 とも書き方が異なる。
- 根拠: software-framework-design.md「2.1 利用ライブラリに不足のライブラリを追記」、common.md 1.（ライブラリ名・パッケージパスを文書間で一致させる）
- 修正案: pgx はモジュール `github.com/jackc/pgx/v5` の1行にまとめ、使うパッケージは説明に書く。
  - 13:36（利用ライブラリ No.1）: 「| 1 | github.com/jackc/pgx/v5 | PostgreSQLのドライバ。stdlibパッケージをdatabase/sqlのドライバとして登録して利用する。判定関数では、pgconnパッケージのPgErrorからSQLSTATEを参照する。 |」にする。
  - 08:25（利用ライブラリ No.3）: 「| 3 | github.com/jackc/pgx/v5 | PostgreSQLのドライバ。stdlibパッケージをdatabase/sqlのドライバとして使用し、Aurora（PostgreSQL）に接続する。 |」にし、08:27（No.5 `github.com/jackc/pgx/v5/stdlib`）の行を削除する。
  - 08:154（コンポーネント一覧 No.20）: 08:25 と同じ説明にし、08:156（No.22 `github.com/jackc/pgx/v5/stdlib`）の行を削除する。
  - 08 の図は指摘84で直す。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_08: 適用済／FW_G_BACKEND_13: 適用済

### 136. [推奨] 整合性: 13 で実行環境を「コンテナ」と書いている（Lambda 前提の記述と合わない）

- 対象: FW_G_BACKEND_13:213
- 原文:
  > 他のコンテナのAPから接続を利用できなくなる場合がある。
- 指摘内容: 172行では接続の保持単位を「Lambda の実行環境」と書いている。
- 根拠: 同文書 172行
- 修正案: 「他のLambda実行環境のAPから接続を利用できなくなる場合がある。」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_13: 適用済

### 137. [推奨] 具体性: 13 の利用例に本機能の代表的な API（NewRDBAccessor、GetDB、GetReadDB）の使い方がない

- 対象: FW_G_BACKEND_13:232-250
- 原文:
  > // (1) Repositoryを作成する（DBへの接続は、トランザクションの開始時にTransactionManagerが行う）
- 指摘内容: 初期化の例が Repository の生成だけで、RDBAccessor をどこで生成・取得し TransactionManager に渡すかが書かれていない。
- 根拠: software-framework-design.md「4. 利用例に代表的なAPIの利用方法」
- 修正案: RDBAccessor を生成または取得し（例: `ac.Get…()`）、TransactionManager の生成に渡す例と、ExecuteReadOnlyTransaction の例を追加する。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_13: 適用済（ApplicationContextでのRDBAccessorの生成とTransactionManagerへの受け渡し、GetRDBAccessorでの取得の例を追加した。名前は参考実装のDynamoDB版（NewTransactionManager、GetDynamoDBAccessor）にならった）

### 138. [重要] 論理: 14 の実現方式にある「排他オプション」が API 仕様の引数にない

- 対象: FW_G_BACKEND_14:136, 175-183, 260-342
- 原文:
  > 更新系の関数（Upload系、UploadFile系、UploadFromReader系、Copy、CopyAcrossBuckets）は、省略可能な排他オプションを受け取る。
- 指摘内容: API 仕様の Upload 系・Copy 系に排他オプションの引数（型、ETag の指定、新規作成のみの指定）がない。Copy の備考も「既にコピー先にファイルが存在する場合は上書きする。」としか書いておらず、排他時の動きと合わない。
- 根拠: 同文書 136-148行と 175-342行
- 修正案: 対象の各関数に「| 引数 | ...ConditionOption（可変長、省略可） | 排他オプション | 省略時は排他しない。IfMatch（ETag）またはIfNoneMatchを指定する。 |」の行を追加し、オプションの型定義を追記する。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_14: 適用済（排他オプションの型を ConditionOption（関数オプション）とし、WithIfMatch・WithIfNoneMatch で生成する形に決めた）

### 139. [重要] 整合性: 14 の補償トランザクション系と RetOutput 系の引数の型が、元の関数と合わない

- 対象: FW_G_BACKEND_14:279, 284, 292, 297, 305, 310, 318, 323
- 原文:
  > | 26<br><a id="api_UploadFileCompensatingTransaction"></a> | UploadFileCompensatingTransaction | API仕様は[UploadFile](#api_UploadFile)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 引数 | \[\]byte | コンテント | - |
- 指摘内容: UploadFile 系（279・284行）は「[]byte コンテント」だが正しくは「string アップロードしたいファイルのパス」（275行、561行）。UploadFromReader 系（292・297行）は「[]byte」だが正しくは io.Reader（288行、570行）。UploadString 系・UploadStringWithOwnerFullControl 系（305・310・318・323行）は「[]byte」だが正しくは string（301・314行、550・555行）。
- 根拠: 同文書 275, 288, 301, 314行、FW_G_BACKEND_08:180, 184, 188, 192
- 修正案: 279・284行は「| 引数 | string | アップロードしたいファイルのパス | - |」、292・297行は「| 引数 | io.Reader | アップロードしたいデータが含まれるReader | - |」、305・310・318・323行は「| 引数 | string | コンテント | - |」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_14: 適用済

### 140. [重要] 論理: 14 で UploadWithOwnerFullControlRetOutput が No.37 と No.39 に重複して載っている

- 対象: FW_G_BACKEND_14:329-333, 338-342
- 原文:
  > | 39 | UploadWithOwnerFullControlRetOutput | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットに\[\]byte形式でアップロードする。 | 引数 | string | バケット名 | - |
- 指摘内容: No.37（表示は「UploadWithOwnerFullControl<br>RetOutput」）と No.39 は同じ関数で、2つの説明も異なる。
- 根拠: 同文書 329-342行
- 修正案: No.39 の5行を削除する（または No.37 と同じ説明に統一したうえで片方を削除する）。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_14: 適用済

### 141. [推奨] 整合性: 14 の補償トランザクション系の関数が属するインタフェース（TransactionalS3Accessor）が書かれていない

- 対象: FW_G_BACKEND_14:118-130, 269, 282, 295, 308, 321, 334, 529
- 原文:
  > 補償トランザクション用のアップロードはtransaction.TransactionalS3Accessorを利用する。
- 指摘内容: API 仕様では CompensatingTransaction 系が S3Accessor の関数と区別なく並んでいる。08 ではこれらは TransactionalS3Accessor の API。TransactionalS3Accessor は 14 のコンポーネント図にも一覧にもない。
- 根拠: FW_G_BACKEND_08:139, 170-197
- 修正案: API 仕様を「S3Accessor」と「TransactionalS3Accessor（【FW_G_BACKEND_08 トランザクション管理】）」に分ける。一覧に「| 12 | TransactionalS3Accessor | 補償トランザクション付きアップロードのインタフェース（transactionパッケージ）。 |」を追加する。
- 判定: 修正する
- 修正方針:公開されている関数はすべて書く。ただし、業務利用可能なものとFW内のみで利用するものは分けて記載。
- 結果: FW_G_BACKEND_14: 適用済（利用者の指示で、参考実装にある公開関数を追加した。マルチパートアップロードの個別操作とSelectObjectContentは業務利用可能、NewS3Accessor・NewTransactionalS3Accessor・StartTransaction・EndTransaction・DeleteCompensatingTransactionはソフトウェアフレームワーク内のみ）

### 142. [推奨] 論理: 14 の参照先「システム基盤とのインタフェース」に、ライフサイクルポリシー（保持期間・過去バージョン）の記述がない

- 対象: FW_G_BACKEND_14:167, 687
- 原文:
  > 未完了のマルチパートアップロードを自動で削除するためのライフサイクルポリシーは、システム基盤側でS3バケットに設定すること。
- 指摘内容: 167行は保持期間を超えたオブジェクトと過去バージョンを削除するライフサイクルポリシーについてこの節を参照させているが、節には未完了のマルチパートアップロードのことしか書かれていない。
- 根拠: 同文書 167行
- 修正案: 「未完了のマルチパートアップロード、保持期間を超えたオブジェクト、および過去バージョンを自動で削除するためのライフサイクルポリシーは、システム基盤側でS3バケットに設定すること。」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_14: 適用済

### 143. [推奨] 表記ゆれ: 14 で単位、分割アップロード、戻値、フォルダ、S3 の書き方が揺れている

- 対象: FW_G_BACKEND_14:209-233（5MiB）と 260-337（5MB）、144, 145、148、248、378
- 原文:
  > | 18 | List | 指定されたprefixに合致するオブジェクトのリストを\[\]types.Object形式で取得する。 | 戻り値 | \[\]types.Object | ファイル一覧取得結果のスライス | - |
- 指摘内容: 5MiB と 5MB、「分割アップロード」と「マルチパートアップロード」、「戻り値」と「戻値」、「ディレクトリ単位」と「フォルダ」、「AWS S3」と「Amazon S3」（9行）が揺れている。
- 根拠: common.md 1.
- 修正案: 248行は「| 戻値 |」、144・145行は「マルチパートアップロード」、アップロードの記述は「5MiB以上」に揃え、148行は「フォルダ単位のS3操作」、378行は「クラウド環境ではAmazon S3を利用するため」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_14: 適用済

### 144. [推奨] 具体性: 14 で実行主体と前提が曖昧な記述がある

- 対象: FW_G_BACKEND_14:145, 146, 259
- 原文:
  > 単一のアップロードでは、ETagを再取得してリトライする。
- 指摘内容: 145行はリトライするのが本機能か呼び出し元か分からない（143行は「呼び出し元が確認する」）。146行の「参考実装では」が何を指すか分からない。259行の「pに確保されている領域」の p が引数名として定義されていない。
- 根拠: common.md 2.（主語の省略、曖昧な表現）
- 修正案: 145行は「単一のアップロードでは、呼び出し元がETagを再取得してリトライする。」（本機能が行うならその旨）、146行は「コピーは、本機能では単一のCopyObjectで行うため、」、259行は「offsetから開始して、引数のbyteスライスに確保されている領域分だけデータをダウンロードするが、」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_14: 適用済

### 145. [推奨] 具体性: 14 の戻り値の型 DownloadAllVersionsToDirectoryOutput の項目が定義されていない

- 対象: FW_G_BACKEND_14:216, 473
- 原文:
  > ts.log.Debug("%3d: filepath: %s, versionId: %s, lastModified: %v", i+1, output.FilePath, output.VersionId, output.LastModified)
- 指摘内容: DownloadAllVersionsToDirectory の戻り値の型 DownloadAllVersionsToDirectoryOutput は本機能（s3パッケージ）が定義する構造体だが、項目の定義がない。利用例では FilePath、VersionId、LastModified を参照している。
- 根拠: common.md 3.（コード例の名称が本文の定義と一致）。流用元での記載誤りのため。
- 修正案: API 仕様の後に、次の表を追加する。
  ```text
  #### DownloadAllVersionsToDirectoryOutput

  DownloadAllVersionsToDirectoryで返却する、ダウンロードしたファイルの情報の構造体。

  | 項目名 | 型 | 説明 |
  | --- | --- | --- |
  | FilePath | string | 保存したファイルのパス |
  | Key | string | オブジェクトのキー |
  | VersionId | string | バージョンID |
  | LastModified | time.Time | 最終更新日時 |
  | Size | int64 | サイズ（バイト） |
  | IsLatest | bool | 最新のバージョンかどうか |
  | ETag | string | ETag |
  ```
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_14: 適用済

### 146. [重要] 整合性: 15 の H1 の機能名とファイル名が一致しない

- 対象: FW_G_BACKEND_15:1（ファイル名「FW_G_BACKEND_15_ユーザ管理・認証・認可_…」）
- 原文:
  > # ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_15：ユーザ管理/認証/認可）
- 指摘内容: H1 と機能一覧は「ユーザ管理/認証/認可」、ファイル名は「ユーザ管理・認証・認可」。用語集の正式表記は「認証・認可」。
- 根拠: common.md 3.（H1 の識別子とファイル名の一致）、【機能一覧】No.15、glossary.md「認証・認可」
- 修正案: 用語集に合わせて機能一覧と H1 を「ユーザ管理・認証・認可」にする（H1 は「# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_15：ユーザ管理・認証・認可）」）。または機能一覧の名称に合わせてファイル名を変える（判定で決める）。
- 判定: 修正しない
- 修正方針:
- 結果: 未適用（判定: 修正しない）

### 147. [推奨] 整合性: 15 の概要と責任範囲が、機能一覧の「概要」「実現方式」と合わない

- 対象: FW_G_BACKEND_15:7, 13, 20, 115, 128, 134
- 原文:
  > - 認可：ビジネスロジックで行う。本機能は、認可の判定を行わない。
- 指摘内容: 機能一覧には「アカウント管理、APIへのアクセス認可ならびに業務データに対するアクセス権限制御」「アクセストークンの検証及びスコープに基づくAPIへのアクセス制御」があるが、本書は管理者向け操作と認可を対象外とし、トークンは「アクセストークン（またはIDトークン）」と未確定。概要も機能一覧の「概要」から始まっていない。
- 根拠: 【機能一覧】No.15、software-framework-design.md「1.1 概要は一覧の概要をもとに書く」
- 修正案: 概要の冒頭を「Amazon Cognitoによるユーザ認証およびアカウント管理、APIへのアクセス認可ならびに業務データに対するアクセス権限制御を行う機能を提供する。」とし、本機能が受け持つ範囲（中継）と、業務および Java 版が受け持つ範囲を明記する。トークンの種類は機能一覧に合わせるか、機能一覧を直す。
- 判定: 修正する
- 修正方針:この機能で認可（「APIへのアクセス認可ならびに業務データに対するアクセス権限制御」）は行わない。業務側で行う。また、この機能はユーザ向けの機能であるためわざわざ「Cognitoのユーザの作成などの管理者向けの操作は、本機能の対象外とし、Java版で行う。」の記載は不要。ただし、ユーザ自身によるユーザ登録機能は必要なので不足があれば追記すること。
- 結果: FW_G_BACKEND_15: 適用済

### 148. [推奨] リンク: 15 の参照先 FW_G_BACKEND_01 に Cognito オーサライザーの記述がない

- 対象: FW_G_BACKEND_15:27
- 原文:
  > - API Gatewayで、Cognitoユーザープールオーサライザーを設定できること（[FW_G_BACKEND_01 オンラインAP実行制御（API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)を参照）。
- 指摘内容: FW_G_BACKEND_01 の全文に「Cognito」「オーサライザー」が出てこない。
- 根拠: FW_G_BACKEND_01（該当記述なし）
- 修正案: 01 に Cognito オーサライザーの設定の記述を追加する。または参照を外し、設定は「システム基盤とのインタフェース」（233行）で基盤グループと連携して行う旨にする。
- 判定: 修正する
- 修正方針:参照を外す方で。
- 結果: FW_G_BACKEND_15: 適用済

### 149. [推奨] 整合性: 15 のコンポーネントの名称と種別が、ライブラリ表や他の記述と合わない

- 対象: FW_G_BACKEND_15:64, 104, 105
- 原文:
  > | 5 | aws-sdk-go-v2 | Cognitoの操作を行う。 |
- 指摘内容: 一覧の名称がライブラリ表の「github.com/aws/aws-sdk-go-v2/service/cognitoidentityprovider」と一致しない。Logger は一覧ではインタフェースだが、図では `:::struct`。
- 根拠: 同文書 38, 104行、common.md 1.（パッケージパスの一致）
- 修正案: 「| 5 | github.com/aws/aws-sdk-go-v2/service/cognitoidentityprovider | Cognitoの操作を行う。 |」とし、図は「Log("Logger"):::iface」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_15: 適用済

### 150. [推奨] 具体性: 15 の CognitoProxy の生成・取得方法と例外が書かれていない

- 対象: FW_G_BACKEND_15:148-165, 185
- 原文:
  > CognitoProxyは、AWS SDK for Go v2 の `cognitoidentityprovider.Client` の操作を、同名のメソッドで中継する。引数と戻り値は、SDKの型をそのまま用いる。
- 指摘内容: コンストラクタや ApplicationContext からの取得方法、事前条件、例外がない。利用例の `s.cognito` をどこで設定するかも分からない。
- 根拠: software-framework-design.md 2.（事前条件〜例外）
- 修正案: 「#### NewCognitoProxy」（引数: apconfig.Config、logging.Logger／戻値: CognitoProxy、error）と取得方法（例: `ac.GetCognitoProxy()`）を追加する。例外は「Cognitoから返されたエラー（AWS SDKのエラー）をそのまま返す」と書く。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_15: 適用済

### 151. [推奨] 整合性: AWS SDK 共通の HTTP クライアント（sdkhttpclient）とそのプロパティ Y00_HTTPCLIENTCONFIG_DIALERTIMEOUT が、どの文書にも定義されていない

- 対象: FW_G_BACKEND_16:251、FW_G_BACKEND_01:144-176, 213-219、FW_G_BACKEND_02:141-145、FW_G_BACKEND_03:151-154、FW_G_BACKEND_04:53-56、FW_G_BACKEND_12:107、FW_G_BACKEND_14:127
- 原文:
  > 接続タイムアウトは、HTTPクライアントの設定（Y00_HTTPCLIENTCONFIG_DIALERTIMEOUT）で設定する。
- 指摘内容: 16 が参照する Y00_HTTPCLIENTCONFIG_DIALERTIMEOUT は、【FW_G_BACKEND_17 HTTPクライアント】の設定ではなく、AWS SDK の各クライアント（SQS、S3、Cognito、SES 等）が共通で使う HTTP クライアント（sdkhttpclient）の接続タイムアウトである。sdkhttpclient は 12・14 のコンポーネント一覧に「タイムアウトやリトライ設定を行う」とあるが、どの文書にもプロパティの定義がない。また、sdkhttpclient はリトライの設定を行わない（リトライは AWS SDK 自身の設定。【FW_G_BACKEND_07 リトライ制御】）。
- 根拠: 流用元での記載誤りのため。
- 修正案: sdkhttpclient とそのプロパティを 01 に書き、他の文書は 01 を参照する。
  - 01 のコンポーネント一覧（144〜176行）に「| ＜番号＞ | sdkhttpclient | AWS SDK の各クライアントが共通で使う HTTP クライアント。接続タイムアウト等の HTTP 通信の設定を行う。 |」を追加する（図にも追加する）。
  - 01 のプロパティ（213〜219行）に「| 2 | AWS SDK 接続タイムアウト | Y00_HTTPCLIENTCONFIG_DIALERTIMEOUT | AWS SDK の各クライアントが共通で使う HTTP クライアントの、接続確立のタイムアウト（ミリ秒）。初回にクライアントを作成したときの値を、Lambda の実行環境内で共通に使う。 | 2000 |」を追加する。
  - 02・03・04 のプロパティの「なし。」を「AWS SDK 共通の設定は、【FW_G_BACKEND_01 オンラインAP実行制御】の「プロパティ」を参照。」にする。
  - 16:251 を「接続タイムアウトは、AWS SDK 共通の HTTP クライアントの設定（Y00_HTTPCLIENTCONFIG_DIALERTIMEOUT。【FW_G_BACKEND_01 オンラインAP実行制御】の「プロパティ」を参照）で設定する。」にする。
  - 12:107、14:127 の sdkhttpclient の説明を「AWS SDK の各クライアントが共通で使う HTTP クライアント（【FW_G_BACKEND_01 オンラインAP実行制御】を参照）。」にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_04: 適用済／FW_G_BACKEND_01: 適用済／FW_G_BACKEND_02: 適用済／FW_G_BACKEND_03: 適用済／FW_G_BACKEND_12: 適用済／FW_G_BACKEND_14: 適用済／FW_G_BACKEND_16: 適用済

### 152. [重要] 構造: 16 にコンポーネント（構成図と一覧）の節がない

- 対象: FW_G_BACKEND_16:21-50
- 原文:
  > ## 機能実現方式
- 指摘内容: 利用例は `pkg/mail` パッケージと `s.mailClient` を使っているが、パッケージ構成、実装の構造体、依存先（logging、apconfig）が分からない。
- 根拠: 雛形「### コンポーネント構成」、software-framework-design.md「2.2 コンポーネント構成」
- 修正案: 「### コンポーネント構成」を追加し、Mermaid の図と一覧（ビジネスロジック／MailClient／実装の構造体／sesv2／cockroachdb/errors）を書く。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_16: 適用済

### 153. [重要] 論理: 16 の MailClient の API 表に、error の戻値と context の引数がない

- 対象: FW_G_BACKEND_16:203-216, 277, 304
- 原文:
  > 各メソッドは、引数に context.Context を受け取る。
- 指摘内容: 表の出力は messageID と results だけだが、利用例は `messageID, err := s.mailClient.SendMail(ctx, input)` のように error を受け取っている。
- 根拠: 同文書 277, 304行、software-framework-design.md 2.
- 修正案: MailClient の表（6列）の5つのメソッドそれぞれに、既存の I の行の前に ctx の行を、既存の O の行の後に err の行を追加する。メソッド名とメソッド概要の列は、各メソッドの既存の行と同じにする（引数は ctx、input の順、戻り値は既存の値、err の順）。SendMail の例:
  - 「| SendMail | 1件のメールを送信する | I | コンテキスト | ctx | context.Context |」
  - 「| SendMail | 1件のメールを送信する | O | エラーオブジェクト | err | error |」
  - SendInlineTemplatedMail、SendBulkInlineTemplatedMail【非推奨】、SendTemplatedMail【非推奨】、SendBulkTemplatedMail【非推奨】も同じ形で追加する。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_16: 適用済

### 154. [推奨] 構造: 16 の SendTemplatedMail の処理ロジックがない

- 対象: FW_G_BACKEND_16:218-236
- 原文:
  > SendBulkTemplatedMailでは、送信の前に保存済テンプレートを作成し、送信後に（成功・失敗にかかわらず）削除する。
- 指摘内容: SendMail、SendInlineTemplatedMail、Bulk 系（非推奨の SendBulkInlineTemplatedMail・SendBulkTemplatedMail を含む）の処理ロジックはあるが、同じく非推奨の SendTemplatedMail（API 一覧 No.4）だけ処理ロジックの節がない。流れ自体は「メールテンプレート」の保存済テンプレートを使った処理の流れ（76〜81行）に書かれている。
- 根拠: 同文書 41, 76-81, 230-236行
- 修正案: 230行の「#### 処理ロジック（SendBulkInlineTemplatedMail、SendBulkTemplatedMail）」の前に、「#### 処理ロジック（SendTemplatedMail）」を追加し、本文を「「[メールテンプレート](#メールテンプレート)」の、保存済テンプレートを使ったメール送信処理の流れを参照。」とする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_16: 適用済

### 155. [推奨] 構造: 16 のプロパティの見出しレベルが誤っている（H2 の下に利用例の H3 が入っている）

- 対象: FW_G_BACKEND_16:243, 253
- 原文:
  > ## プロパティ
- 指摘内容: プロパティは「機能詳細」の下の H3 にするべき。現状は利用例（H3）がプロパティ（H2）の下に入っている。
- 根拠: 雛形「### プロパティ／環境変数」「## 利用例」
- 修正案: 243行を「### プロパティ」、253行を「## 利用例」にし、その下の H4 を H3 にする。
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_16: 適用済

### 156. [推奨] 論理: 16 の SendBulkTemplatedMail の説明が「作成し」と「指定し」で揺れている

- 対象: FW_G_BACKEND_16:213, 214
- 原文:
  > 保存済テンプレートを指定し、複数件のメールを一括送信する
- 指摘内容: API 一覧（42行）と処理ロジック（236行）は「保存済テンプレートを作成し」と書いている。
- 根拠: 同文書 42, 236行
- 修正案: 「保存済テンプレートを作成し、複数件のメールを一括送信する」
- 判定: 修正する
- 修正方針:案通り
- 結果: FW_G_BACKEND_16: 適用済

### 157. [推奨] 論理: 16 の非推奨の注記（※1）が非推奨の理由になっていない

- 対象: FW_G_BACKEND_16:40, 42, 44, 69
- 原文:
  > | 3 | 一括メール送信（インラインテンプレート）<br>【非推奨】（※1） |
- 指摘内容: ※1 は分割送信と宛先の上限の説明で、非推奨の理由ではない。69行には「インラインテンプレートを優先して使用する」とあり、インラインの一括送信を非推奨とする理由が読み取れない。
- 根拠: 同文書 44, 69行
- 修正案: No.3（SendBulkInlineTemplatedMail）の【非推奨】を外し、一括送信に時間がかかることを示す ※2 を名前の欄に並べる。
  - API 一覧（16:40）: 「一括メール送信（インラインテンプレート）<br>【非推奨】（※1）」を「一括メール送信（インラインテンプレート）（※1）（※2）」にし、同じ行の説明の欄の末尾の「（※2）」は削除する。
  - API 仕様の表（16:209・210）: 「SendBulkInlineTemplatedMail【非推奨】」を「SendBulkInlineTemplatedMail」にする。
  - No.4・No.5 の【非推奨】と ※3、No.5 の説明の欄の「（※2）」、※1・※2 の文面は変更しない。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_16: 適用済

### 158. [推奨] 論理: 16 のテンプレートの最大サイズの記述が食い違っている

- 対象: FW_G_BACKEND_16:95, 115
- 原文:
  > - テンプレートの最大サイズは500KBである（SESのクォータ）。
- 指摘内容: 95行ではインラインテンプレートは最大1MB、保存済テンプレートは最大500KBとしている。
- 根拠: 同文書 95行
- 修正案: 「- 保存済テンプレートの最大サイズは500KB、インラインテンプレートを使う場合の入力は最大1MBである（SESのクォータ）。」
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_16: 適用済

### 159. [推奨] 具体性: 16 のエラーに入力チェックのエラーとエラーの種類が書かれていない

- 対象: FW_G_BACKEND_16:138-140, 158, 174, 238-241
- 原文:
  > - テンプレートデータのJSON変換に失敗した場合は、システムエラーとする。
- 指摘内容: HTML と TEXT が両方とも未指定の場合（140・158・174行で「エラーとする」）と宛先が51件以上の場合に何のエラーを返すかが「エラー」の節にない。「システムエラー」の型（SystemError、メッセージID）と SES エラーの扱いも書かれていない。
- 根拠: software-framework-design.md 3.（例外の種類、発生条件、扱い）
- 修正案: 例外の表（発生条件／返すエラー／扱い）を追加し、入力チェックのエラー（HTML・TEXT とも未指定、宛先の上限超過）、JSON 変換の失敗（SystemError）、SES のエラー（そのまま返す）を書く。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_16: 適用済

### 160. [推奨] 整合性: 16 で設定セット名の受け渡しに、プロパティ管理にない「SSMパラメータストア」を挙げている

- 対象: FW_G_BACKEND_16:322, 274
- 原文:
  > システム基盤で作成した設定セット名は、本機能のAPIの入力として渡す必要があるため、SSMパラメータストア等で業務APが受け取れるようにすること。
- 指摘内容: FW_G_BACKEND_11 のプロパティの管理先は設定ファイル、AppConfig、Secrets Manager、環境変数で、SSM はない。
- 根拠: FW_G_BACKEND_11:22-27
- 修正案: 「…ため、【FW_G_BACKEND_11 プロパティ管理】（AppConfigまたは環境変数）で業務APが受け取れるようにすること。」とする。利用例の値「setting_from_ssm」も直す。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_16: 適用済

### 161. [推奨] 整合性: 16 に機能一覧の実現方式にある前提（Cognito で完結する場合は実装しない）が書かれていない

- 対象: FW_G_BACKEND_16:7-19
- 原文:
  > 本システムでは、クラウドのメール送信サービスとしてAmazon SESを利用する。開発者には実装技術を隠蔽し、メール送信のための汎用的なAPIを提供する。
- 指摘内容: 機能一覧の実現方式に「認証メールの送信がAmazon Cognitoの標準機能で完結する場合は、本機能を実装しない」とある。
- 根拠: 【機能一覧】No.16
- 修正案: 前提条件に「- 認証メール（Cognitoの検証コード等）の送信は、Amazon Cognitoの標準機能で行い、本機能の対象外とする。」を追加する。
- 判定: 修正しない
- 修正方針:
- 結果: 未適用（判定: 修正しない）

### 162. [重要] 構造: 17 のコンストラクタ NewHttpClient が API 仕様にない

- 対象: FW_G_BACKEND_17:108-135, 405, 766, 779
- 原文:
  > - NewHttpClient は、http.Client の Transport を otelhttp でラップして生成する。
- 指摘内容: 本文と利用例で `httpclient.NewHttpClient(apconf, logw)` を使っているが、API の表に引数と戻値がない。
- 根拠: software-framework-design.md 2.
- 修正案: 表に「| 0 | NewHttpClient | HTTPクライアントを生成する。 | 引数 | apconfig.Config | 設定値 | - |」「… | 引数 | logging.Logger | ロガー | - |」「… | 戻値 | HttpClient | HTTPクライアント | - |」を追加する（番号は振り直す）。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_17: 適用済

### 163. [重要] リンク: 17 の参照先の章番号「2.1」が存在しない

- 対象: FW_G_BACKEND_17:202
- 原文:
  > 設定は、2.1記載のSetPropertyで行う。
- 指摘内容: 文書に章番号がなく、2.1 の節もない。SetProperty は「API仕様」の表にある。
- 根拠: common.md 3.（参照が実在し、指す内容が正しいこと）
- 修正案: 「設定は、「[API仕様](#api仕様)」のSetPropertyで行う。」
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_17: 適用済

### 164. [重要] 整合性: 17 の「ID_PROXY_URL」という設定項目がない

- 対象: FW_G_BACKEND_17:334
- 原文:
  > （URL,ID_PROXY_URLの文字列フォーマットNGの場合はリトライ対象とはならない。）
- 指摘内容: 設定項目は「PROXY_URL」（210行）。
- 根拠: 同文書 210行
- 修正案: 「（URL、PROXY_URLの文字列フォーマットが不正な場合は、リトライ対象とならない。）」
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_17: 適用済

### 165. [重要] 論理: 17 の Get と Post の error の発生条件が、Do の説明や利用例と矛盾する

- 対象: FW_G_BACKEND_17:115, 122, 126, 723-730
- 原文:
  > | 1 | Get | HTTP GETリクエストを送信。 | 戻値 | error | 通信エラー（net/http Doメソッド結果） | NewRequestが失敗した場合。 ※2<br>ステータスコードNGの場合は、この戻り値はnilとなる。<br>ステータスコードNGを含めたエラー情報が必要な場合は、ResponseData参照。 |
- 指摘内容: Get と Post の error は「NewRequestが失敗した場合」とだけ書かれているが、Do は「最後の試行で通信エラーが発生した場合」と書いている。利用例（723-730行）も Post の err でタイムアウトを判定している。
- 根拠: 同文書 126, 743行
- 修正案: Get と Post の備考を「NewRequestが失敗した場合、または最後の試行で通信エラー（タイムアウトを含む）が発生した場合。<br>ステータスコードNGの場合は、この戻り値はnilとなる。…」にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_17: 適用済

### 166. [重要] 論理: 17 の利用例の「リクエスト失敗時は3回リトライ」が、更新系の既定値と矛盾する

- 対象: FW_G_BACKEND_17:470-471, 519-520
- 原文:
  > (プロパティ未設定：リクエスト失敗した場合は、3回リトライを行う。)
- 指摘内容: Post の既定値（DefaultRetryPolicyForWrite）では、リトライするのは接続確立の失敗と 429 だけで、応答前のタイムアウトと 5xx はリトライしない。GET の記述（471行）も「失敗した場合」と広く書きすぎている。
- 根拠: 同文書 173, 327-332行
- 修正案: POST は「(プロパティ未設定：接続確立の失敗と429の場合に、最大3回リトライを行う。)」、GET は「(プロパティ未設定：リトライ対象（「リトライ対象リスト（既定値）」）の場合に、最大3回リトライを行う。)」にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_17: 適用済

### 167. [推奨] 整合性: 17 の型の欄が「http」と表示される（正しくは http.Header）

- 対象: FW_G_BACKEND_17:119, 153
- 原文:
  > | 2 | Post | HTTP POSTリクエストを送信。 | 引数 | [http](https://pkg.go.dev/net/http/#Header) | リクエストヘッダー | - |
- 指摘内容: リンクの表示文字列が「http」のため、型が正しく読めない。111行は「http.Header」と書いている。
- 根拠: 同文書 111行
- 修正案: 119行は「| 引数 | [http.Header](https://pkg.go.dev/net/http#Header) |」、153行は「| ResponseHeader | [http.Header](https://pkg.go.dev/net/http#Header) |」にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_17: 適用済

### 168. [推奨] 論理: 17 の利用例のコードがコンパイルできず、インタフェースとも合わない

- 対象: FW_G_BACKEND_17:654-656, 704, 713, 720
- 原文:
  > func (s *SampleService) Execute(request events.APIGatewayProxyRequest) (events.APIGatewayProxyResponse, error) {
- 指摘内容: 654-656行は構造体リテラルに `{}` がない。704・713行の「SampelService」は誤字。720行はレシーバが `*SampleService`（インタフェース型）で、シグネチャも 705行の `Execute() (*entity.Sample, error)` と一致しない。
- 根拠: common.md 3.
- 修正案: 720行は「func (s *sampleService) Execute() (*entity.Sample, error) {」、704・713行は「SampleService」、654行は「responseJson := struct {」〜「}{}」にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_17: 適用済

### 169. [推奨] 表記ゆれ: 17 に誤字がある（クエスト、意識する必要ない）

- 対象: FW_G_BACKEND_17:137, 419
- 原文:
  > "SetupBasicAuth"を呼び出すことにより、クエスト実行時にBasic認証を得ることができる。
- 指摘内容: 「クエスト」は「リクエスト」の誤り。137行の「意識する必要ない」は「意識する必要はない」の誤り。
- 根拠: 体裁チェック.md「明らかな誤字脱字がないこと」
- 修正案: 「SetupBasicAuthを呼び出すと、リクエスト実行時にBasic認証の情報（Authorizationヘッダー）が付与される。」とし、137行は「意識する必要はない」にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_17: 適用済

### 170. [推奨] 具体性: 17 に作業メモが残っている

- 対象: FW_G_BACKEND_17:30
- 原文:
  > コンポーネントの相関図を以下に示す。 構造体が公開されている状態
- 指摘内容: 「構造体が公開されている状態」は説明文になっていない。
- 根拠: common.md 5.
- 修正案: 「コンポーネントの相関図を以下に示す。」
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_17: 適用済

### 171. [推奨] 整合性: 17 の一覧の NetHttp がコンポーネント図にない

- 対象: FW_G_BACKEND_17:95, 38-61
- 原文:
  > | 4 | NetHttp | HTTP通信を行うインターフェイス。NetHttpImplがhttp.Clientを保持し、リクエストを送信する。 |
- 指摘内容: 図の httpclient の中に NetHttp と NetHttpImpl がない。
- 根拠: common.md 1.（図と一覧の名称の一致）
- 修正案: 図に「NetHttp("NetHttp"):::iface」を追加し、「HttpClientImpl --- NetHttp」とする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_17: 適用済

### 172. [推奨] 表記ゆれ: 17 の「設定項目」の表と「プロパティ名」の表で列名が異なる

- 対象: FW_G_BACKEND_17:207, 214
- 原文:
  > 設定方法
- 指摘内容: 「設定項目」の表（207行）と「プロパティ名」の表（214行）で列名が異なる。
- 根拠: common.md 1.
- 修正案: 214行を「| 設定項目 | 型 | 説明 | デフォルト |」にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_17: 適用済

### 173. [推奨] 論理: 17 の想定最大レスポンス時間の計算が、既定のタイムアウト値と合わない

- 対象: FW_G_BACKEND_17:227-232
- 原文:
  > ＝5500ms
- 指摘内容: 1回の応答を 500ms と仮定して計算している。既定の TIME_OUT は 5000ms、RETRY_MAX_ELAPSED_TIME は 10000ms で、最大値の算定条件として成り立たない。
- 根拠: 同文書 209, 218行
- 修正案: 前提（1回の応答 500ms の場合）を明記し、最大値は「RETRY_MAX_ELAPSED_TIME（10000ms）＋最後の試行の TIME_OUT（5000ms）」で決まることを書く。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_17: 適用済

### 174. [推奨] 整合性: 17 の概要と利用ライブラリが、機能一覧の概要・実現方式と合わない

- 対象: FW_G_BACKEND_17:7, 21-24
- 原文:
  > 外部サービスへHTTPリクエストを送信するための機能を提供する。
- 指摘内容: 機能一覧の概要には「外部システムごとに規定された認証・認可方式に従ったリクエストの送信も含む。」がある。実現方式は「Go標準のHTTPクライアント機能を利用」だが、net/http が利用ライブラリの表にない。
- 根拠: 【機能一覧】No.17
- 修正案: 概要に「外部システムごとに規定された認証・認可方式（本書ではBasic認証）に従ったリクエストの送信も含む。」を追加し、表に「| 0 | net/http | Go標準のHTTPクライアント。 |」を追加する。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_17: 適用済

### 175. [推奨] 体裁: 17 に表の空欄、使われていない注記、曖昧な分岐条件がある

- 対象: FW_G_BACKEND_17:210, 137-139, 309
- 原文:
  > Res -- "StatusCode 200,..." --> OK
- 指摘内容: 210行の PROXY_URL のデフォルトの欄が空欄。137-139行の ※1 は表のどこからも参照されておらず、※2・※3 は何を補足するか分からない。309行の正常終了の条件が「200,...」で、どのステータスコードが正常終了か分からない。
- 根拠: 体裁チェック.md（空白セルには「－」）、common.md 2.
- 修正案: 210行の空欄は「-」にする。※1〜※3 は参照元を直す（使わない注記は削除する）。309行は「"リトライ対象外（ステータスコードを問わず）"」など、実際の分岐の条件にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_17: 適用済

### 176. [参考] 整合性: 17 の実装の構造体名が公開名になっている

- 対象: FW_G_BACKEND_17:41, 94
- 原文:
  > | 3 | HttpClientImpl | HTTPクライアントの構造体。 |
- 指摘内容: 名称付与基準（Go）のレイヤ別の規則では Impl の構造体は非公開（camelCase＋Impl）。13 の rdbAccessorImpl、15 の cognitoProxyImpl も非公開で、17 だけ公開名。
- 根拠: 名称付与基準.md「名称付与基準（物理名: Go）」3.2〜3.6
- 修正案: 名称付与基準どおり「httpClientImpl」にする（41行の図のノード名と 94行の一覧の名称を両方直す）。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_17: 適用済

### 177. [推奨] 整合性: 18 の概要の対象機能が機能一覧と一致しない

- 対象: FW_G_BACKEND_18:7-15
- 原文:
  > - 汎用的な文字列操作（空文字判定、トリム、前後の文字の除去など）
- 指摘内容: 機能一覧にある「パディング、サプレス」が書かれていない。逆に一覧にない「縮退対象文字変換」が追加されている。一覧では文字種判定もユーティリティとして挙げているが、本書は API を提供しないとしている。
- 根拠: 【機能一覧】No.18 概要
- 修正案: パディングとサプレスの扱い（提供するか、strings を直接使うか）を明記する。縮退対象文字変換と文字種判定は、機能一覧の更新も含めて揃える。
- 判定: 修正する
- 修正方針: パディングとサプレスはstringsを直接使う旨の記載、縮退対象文字変換は現状のまま。
- 結果: FW_G_BACKEND_18: 適用済

### 178. [推奨] 論理: 18 の第3・第4水準の漢字とサロゲートペアの関係の書き方が不正確

- 対象: FW_G_BACKEND_18:12, 77-78, 106
- 原文:
  > そのため、JISの第3水準、第4水準の漢字（サロゲートペアで表される文字）も、1文字として数えられる。
- 指摘内容: 第3・第4水準の漢字のうち BMP の外にあるのは一部だけ。サロゲートペアは UTF-16 の概念で、Go の文字列（UTF-8）には存在しない。Go ではコードポイント（rune）単位で数えるため、サロゲートペアの記載は不要。
- 根拠: 【機能一覧】No.18（Unicode対応）
- 修正案: サロゲートペアの記載を削除する。
  - 18:12: 「サロゲートペアを考慮した文字列長取得」を「文字列長（コードポイント数）の取得」にする。
  - 18:77・78（GetCodePointLength の関数説明）: 「サロゲートペアを考慮した文字列長（コードポイント数）を取得する。」を「文字列長（コードポイント数）を取得する。」にする。
  - 18:106: 「そのため、JISの第3水準、第4水準の漢字（サロゲートペアで表される文字）も、1文字として数えられる。」を「そのため、JISの第3水準、第4水準の漢字も、1文字として数えられる。」にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_18: 適用済

### 179. [取り下げ] 18 の単独の半角濁点の変換結果（「確認できなかった項目」に移動）

- 対象: FW_G_BACKEND_18:135, 174
- 指摘内容: ライブラリ（golang.org/x/text/width）を実際に動かさないと根拠を示せないため、指摘から取り下げ、「確認できなかった項目」に移した。番号は他の指摘の参照がずれないよう欠番として残す。サマリの件数には含めない。
- 判定: 対象外
- 修正方針:
- 結果: 未適用（取り下げ）

### 180. [推奨] 粒度: 18 の API ごとの入力・出力の表の列が雛形と異なる

- 対象: FW_G_BACKEND_18:94, 100, 122, 128, 151, 157, 203, 209
- 原文:
  > | チェック文字列 | str | string | カウント対象文字列を指定する。 |
- 指摘内容: 雛形の入力の列は「項目名、型、必須、説明・制約」だが、本書は「論理項目名、物理項目名、データ型、備考」で「必須」の列がない。
- 根拠: software-framework-design.md 2.
- 修正案: 入力は「| 項目名 | 型 | 必須 | 説明・制約 |」（例:「| str（チェック文字列） | string | 要 | カウント対象文字列を指定する。 |」）、出力は「| 項目名 | 型 | 説明 |」にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_18: 適用済

### 181. [推奨] 表記ゆれ: 18 で「全角・半角変換」と「全角半角変換」、面区点の書き方が揺れている

- 対象: FW_G_BACKEND_18:10, 65, 259、234
- 原文:
  > ※「∥」はJIS X 0213の「1-2-52」で定義されるため
- 指摘内容: 「全角・半角変換」と「全角半角変換」が混在している。面区点を同じ文中で「1-2-52」と「01-02-52」の両方で書いている（表は「01-01-34」の形式）。
- 根拠: common.md 1.
- 修正案: 「全角・半角変換」に統一する。234行は「※「∥」はJIS X 0213の「01-02-52」で定義されるため」にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_18: 適用済

### 182. [重要] 論理: 19 の「引用符付き出力」の実現方法が書かれていない

- 対象: FW_G_BACKEND_19:44（関連: 45, 207）
- 原文:
  > ・引用符付き出力：すべてのフィールドをダブルクォーテーションで囲む。
- 指摘内容: 本機能は「コンポーネント: なし」（26行）で、API 仕様は「`csv.Writer`のAPI仕様に準ずる」（32行）。しかし `csv.Writer` の設定は Comma と UseCRLF だけで、すべてのフィールドを囲む設定はない。FW が API を提供するのか、業務側で実装するのかが抜けている。
- 根拠: 同文書 26・32行、https://pkg.go.dev/encoding/csv の Writer 型
- 修正案: 処理方式設計書に引用符の付け方の指定がないため、引用符付き出力は提供せず、`encoding/csv` の標準の囲み方だけとする。
  - 19:44（囲い文字（出力））: 「本機能での値」を「`encoding/csv`の既定に従い、区切り文字、改行、ダブルクォーテーションを含むフィールドのみ囲む。」にする（「次の2つの出力方法を使い分ける。」と「・引用符付き出力：…」を削除する）。
  - 19:45（改行コード（出力））: 「本機能での値」を「LF（\n）とする。CRLF（\r\n）が必要な場合は、`w.UseCRLF = true`を指定する。」にする。
  - 19:207: 2文目の「[引用符付き出力](#設定項目)（すべてのフィールドを囲む出力）は、CRLFとする。」を削除する。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_19: 適用済

### 183. [推奨] 具体性: 19 で改行の除去と文字コード変換を誰が行うかが不明

- 対象: FW_G_BACKEND_19:47（関連: 46）
- 原文:
  > | 文字コード（読み込み） | （設定項目なし） | UTF-8以外のフィールドは、Shift_JISとみなしてUTF-8に変換する。 |
- 指摘内容: 「（設定項目なし）」のため `encoding/csv` が自動で行うように読めるが、`encoding/csv` は文字コード変換も改行除去もせず、使用例では業務側の normalizeField が行っている（155〜165行）。
- 根拠: 同文書 155〜165行、26行
- 修正案: 「| 文字コード（読み込み） | （設定項目なし） | UTF-8以外のフィールドは、Shift_JISとみなしてUTF-8に変換する。`encoding/csv`は変換しないため、業務側で`golang.org/x/text`を使用して変換する（「使用例」の`normalizeField`を参照）。 |」。46行も「業務側で取り除く」と明記する。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_19: 適用済

### 184. [推奨] 具体性: 19 の「行単位のプロセッサ」が定義されておらず、改行を扱えない理由が csv.Reader の仕様と合わない

- 対象: FW_G_BACKEND_19:53（関連: 58）
- 原文:
  > 1行ずつ読み込む場合（行単位のプロセッサ）は、次の設定とする。
- 指摘内容: 「行単位のプロセッサ」が何を指すかが定義されていない。`csv.Reader.Read` は1レコードを読む関数で引用符内の改行も扱えるため、58行の「改行を含むデータは扱えない」は入力を行で分割してから渡す方式の場合にしか成り立たない。
- 根拠: 同文書 26行、https://pkg.go.dev/encoding/csv
- 修正案:
  - 19:53 を「入力を1行ずつ分割して（例: `bufio.Scanner`）、行ごとに`csv.Reader`で読み込む場合（行単位のプロセッサ）は、次の設定とする。」にする。
  - 19:58 の前に、次の文を追加する。「`csv.Reader.Read`は1レコードずつ読み込む関数であり、引用符で囲まれたフィールドの中の改行は、フィールドの一部として扱う（レコードの区切りにはならない）。改行を含むデータを扱えないのは、入力を行ごとに分割してから`csv.Reader`に渡す場合だけである。」
  - 19:58 の最後の文「改行を含むデータが入る可能性がある場合は、全行を読み込む方式（`ReadAll`）を使用する。」を削除する。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_19: 適用済

### 185. [推奨] 論理: 19 の使用例のインポートに strings がない

- 対象: FW_G_BACKEND_19:73（関連: 93）
- 原文:
  > // (1) インポート
- 指摘内容: 93行で `strings.NewReader` を使っているが、(1) のインポートは "encoding/csv" だけ。
- 根拠: 同文書 74〜76行、93行
- 修正案: インポートを `import (` `"encoding/csv"` `"strings"` `)` にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_19: 適用済

### 186. [推奨] 整合性: 19 の概要に、機能一覧にない「出力（書き込み）」が入っている

- 対象: FW_G_BACKEND_19:7
- 原文:
  > CSVデータに対し、読み込み（パース）および出力（書き込み）を行う機構を提供する。
- 指摘内容: 機能一覧の概要は「CSVデータの構文解析を行い、各レコードの項目を取得する機能」で、実現方式も読み込みだけ。
- 根拠: 【機能一覧】No.19
- 修正案: 機能一覧の概要・実現方式に「CSVデータの出力」を追記する（または本文から出力の記述を削除する）。
- 判定: 修正不要
- 修正方針:
- 結果: 未適用（判定: 修正不要）

### 187. [重要] 論理: 20 の概要の「独自のラッパーを持たず」が、WriteNDJSON の提供と矛盾する

- 対象: FW_G_BACKEND_20:7（関連: 29, 37〜51, 107）
- 原文:
  > 本機能は独自のラッパーを持たず、標準ライブラリ `encoding/json` を各機能から直接利用する。
- 指摘内容: 29行に「本機能は、NDJSON形式での出力を提供する」とあり、独自 API WriteNDJSON（パッケージ pkg/json）を定義している。
- 根拠: 同文書 29, 43, 107行
- 修正案: 「JSONの変換は、標準ライブラリ `encoding/json` を業務側から直接利用する。本機能は、NDJSON形式での出力（WriteNDJSON）だけを独自のAPIとして提供する。」
- 判定: 修正する
- 修正方針: 「JSONの変換は、標準ライブラリ `encoding/json` を業務側から直接利用する。本機能は標準ライブラリで提供されない機能を独自のAPIとして提供する。」
- 結果: FW_G_BACKEND_20: 適用済

### 188. [推奨] 具体性: 20 の型 LineSeparator・T と定数名が定義されていない

- 対象: FW_G_BACKEND_20:46（関連: 45, 115）
- 原文:
  > | 引数 | lineSeparator LineSeparator：改行コード（LF、CR、CRLF のいずれか） |
- 指摘内容: LineSeparator の型定義と定数の物理名がない。使用例では `json.CRLF` を使っているが本文に定義がない。`data []T` の型パラメータ（`[T any]`）もシグネチャに書かれていない。
- 根拠: 同文書 115行、software-framework-design.md 2.
- 修正案: 「| 引数 | lineSeparator LineSeparator：改行コード。定数 `json.LF`（\n）、`json.CR`（\r）、`json.CRLF`（\r\n）のいずれか |」とし、関数名を「WriteNDJSON[T any]」と書く。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_20: 適用済

### 189. [参考] 表記ゆれ: 20 で英字の前後の半角スペースが揃っていない

- 対象: FW_G_BACKEND_20:31（関連: 39, 49）
- 原文:
  > `json.Marshal`、`json.Unmarshal`（データと JSON の相互変換）
- 指摘内容: 「JSONの変換」（7, 19行）と「データと JSON の」（31行）で、スペースの有無が混在している。
- 根拠: common.md 1.
- 修正案: 「`json.Marshal`、`json.Unmarshal`（データとJSONの相互変換）」。39・49行も「JSONに変換」にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_20: 適用済

### 190. [重要] 整合性: 21 の「パースは対象外」が機能一覧の概要・実現方式と食い違う

- 対象: FW_G_BACKEND_21:9（関連: 23〜26）
- 原文:
  > XMLの読み書き（パース、出力）は本機能の対象外とする。業務側で、標準ライブラリ（encoding/xml）を直接利用する。
- 指摘内容: 機能一覧の概要は「XMLデータの構文解析およびXSDスキーマに基づく妥当性検証」、実現方式は「Go標準のXML処理機能を利用し、XMLデータの解析及びGo構造体との相互変換を行う」で、パースも範囲に入っている。実現方式の encoding/xml が利用ライブラリにない。
- 根拠: 【機能一覧】No.21、software-framework-design.md「2.1 利用ライブラリに実現方式のライブラリを含める」
- 修正案: 「XMLの読み書き（パース、出力）は、本機能では独自のAPIを提供せず、業務側で標準ライブラリ（encoding/xml）を直接利用する。」とし、利用ライブラリに「| 3 | encoding/xml | Go標準ライブラリ。XMLの読み書きに使用する（業務側で直接利用）。 |」を追加する。機能一覧の記述と合わせる。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_21: 適用済

### 191. [重要] リンク: 21 の章番号「4.1」が存在せず、アンカーも GitHub 固有の形になっている

- 対象: FW_G_BACKEND_21:15
- 原文:
  > - ビルド環境が整っていること。詳細は[4.1 ビルド環境](#user-content-ビルド環境)を参照されたい。
- 指摘内容: 見出しに章番号はなく、「ビルド環境」は「## その他」の下（293行）にある。アンカーは34行の `(#api仕様)` と形式が違う。同一文書内の参照を囲む「」もない。
- 根拠: 同文書 293, 34行、common.md 5.（章番号と見出し名の一致）、体裁チェック.md 35行
- 修正案: 「- ビルド環境が整っていること。詳細は「[ビルド環境](#ビルド環境)」を参照されたい。」
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_21: 適用済

### 192. [重要] 論理: 21 で libxml2 に必要なのはクロスコンパイルではなく cgo

- 対象: FW_G_BACKEND_21:300
- 原文:
  > libxml2-develを使用するためにはクロスコンパイルが必要。
- 指摘内容: 続く条件（gcc、CGO_ENABLED=1）は cgo の要件で、クロスコンパイルとは別の事柄。
- 根拠: 同文書 301〜302行
- 修正案: 「go-xsd-validateはcgoでlibxml2を呼び出すため、cgoを有効にしてビルドする必要がある。」
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_21: 適用済

### 193. [推奨] 論理: 21 のコンポーネントの名前と使い方が、命名規約・使用例と合わない

- 対象: FW_G_BACKEND_21:98（関連: 55〜56, 97, 265）
- 原文:
  > | 3 | XsdvalidateImpl | Xsdvalidateの実装。go-xsd-validateを呼び出す。 |
- 指摘内容: 非公開の構造体名は camelCase＋"Impl" と決まっている。インタフェース Xsdvalidate のメソッドがどこにも書かれていない。使用例はパッケージ関数 `xmlvalidate.ValidXml` を直接呼んでおり、インタフェースを経由していない。
- 根拠: 名称付与基準.md「名称付与基準（物理名: Go）」No.5/9/13
- 修正案: 「| 3 | xsdvalidateImpl | Xsdvalidateの実装。go-xsd-validateを呼び出す。 |」（図の56行も同様）。Xsdvalidate のメソッドと、パッケージ関数 ValidXml との関係を API 一覧に書く。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_21: 適用済

### 194. [推奨] 表記ゆれ: 旧機能名（XMLパーサ・スキーマチェック、JWT情報取得）が残っている

- 対象: FW_G_BACKEND_21:106、23:79, 87
- 原文:
  > XMLパーサ・スキーマチェックのAPI仕様を以下に示す。
- 指摘内容: 機能名は「XMLユーティリティ」「JWTユーティリティ」。FW_G_COMMON の機能名が残っている。
- 根拠: 【機能一覧】No.21・No.23、各文書 1行
- 修正案: 21:106 は「XMLユーティリティのAPI仕様を以下に示す。」、23:87 は「JWTユーティリティのAPI仕様を以下に示す。」、23:79 は「JWTユーティリティのパッケージ。」にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_21: 適用済／FW_G_BACKEND_23: 適用済

### 195. [推奨] 論理: 21 で ValidErrors が nil なのに「結果を返却」と書いている

- 対象: FW_G_BACKEND_21:120
- 原文:
  > | 2 | xmlフォーマット外のデータ | nil | ErrXmlParse | XMLファイルのパースエラー | 結果を返却。 |
- 指摘内容: ValidErrors は nil なので返す「結果」がなく、業務側がどう扱うかが読み取れない。
- 根拠: 同文書 120行の ValidErrors 列
- 修正案: 「| 2 | XMLフォーマット外のデータ | nil | ErrXmlParse | XMLファイルのパースエラー | エラーを返却（入力データ不正として業務側で扱う）。 |」
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_21: 適用済

### 196. [推奨] 具体性: 21 の ErrSystem の発生条件が曖昧で、戻値の説明にも入っていない

- 対象: FW_G_BACKEND_21:122（関連: 113, 143〜146）
- 原文:
  > | 4 | その他（環境問題）等エラー | nil | ErrSystem | システムエラー |
- 指摘内容: 「等」が曖昧で、どの処理が失敗したときに発生するかが分からない。113行の error の説明にも、143〜146行の実現方式にも ErrSystem が出てこない。
- 根拠: common.md 2.（曖昧語「等」）、software-framework-design.md 3.
- 修正案: 「| 4 | 上記以外のエラー（libxml2の初期化（Init）の失敗など） | nil | ErrSystem | システムエラー |」。113行にも「上記以外のエラーが発生した場合（ErrSystem）。」を追記する。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_21: 適用済（初期化（Init）の失敗を ErrSystem として扱う方針を処理ロジックに追加し、パースエラー・検証エラー以外の libxml2 のエラーも ErrSystem の発生条件に含めた）

### 197. [推奨] 表記ゆれ: 21 で「xml」「xsd」「GO」と小文字・大文字が揺れている

- 対象: FW_G_BACKEND_21:218（関連: 119, 120, 121, 302）
- 原文:
  > 上記の場合、nicknameがXSDで定義されているにもかかわらず、xmlに設定されていない為、以下結果を返す。
- 指摘内容: 本文の他の箇所では「XML」「XSD」「Go」と書いている。
- 根拠: common.md 1.（大文字・小文字）
- 修正案: 「上記の場合、nicknameがXSDで定義されているにもかかわらず、XMLに設定されていないため、以下の結果を返す。」。119〜121行も「XSD」「XML」に、302行は「・Goの環境変数 CGO_ENABLEDが"1"に設定されていること。」にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_21: 適用済

### 198. [推奨] 論理: 21 の使用例のコードが関数シグネチャや本文と合わない

- 対象: FW_G_BACKEND_21:244（関連: 255, 262, 265, 269〜278）
- 原文:
  > func (s *SampleService) Execute(request events.APIGatewayProxyRequest) (events.APIGatewayProxyResponse, error) {
- 指摘内容: 戻り値が構造体型なのに `return nil, err` を返している。`res` を使っておらず（コンパイルエラー）、`events` を import していない。本文は ErrXmlValid の場合「結果リストを返却」（121行）としているが、使用例は ValidErrors を使わずにエラーだけ返している。
- 根拠: 同文書 121行、common.md 3.
- 修正案: 戻り値を `error` にし、ErrXmlValid の分岐で `res.Messages` を業務エラーに詰める処理を示す。import は使用するパッケージに合わせる。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_21: 適用済

### 199. [推奨] 整合性: 22 で機能一覧の「汎用的」「HMAC-SHA256」に触れていない

- 対象: FW_G_BACKEND_22:7（関連: 9, 137）
- 原文:
  > 統計分析用データ（ログ）をS3に収集するにあたり、個人識別子等の個人を特定する情報をログ出力時にマスキングするために、文字列をハッシュ化する機能を提供する。
- 指摘内容: 機能一覧の概要は「汎用的なユーティリティ機能」、実現方式は「必要に応じてHMAC-SHA256にも対応する」。本書はログマスキング専用の仕様で、HMAC-SHA256 への対応・非対応も書かれていない。
- 根拠: 【機能一覧】No.22
- 修正案: 概要の末尾に「本機能は、HMAC-SHA256には対応しない（【TODO】対応要否を確定する。理由: 機能一覧で「必要に応じて」とされているため）。」を追記する。または機能一覧を本書の仕様に合わせる。
- 判定: 修正しない
- 修正方針: 必要に応じて実装する
- 結果: FW_G_BACKEND_22: 未適用（判定: 修正しない。修正方針: 必要に応じて実装する）

### 200. [推奨] 具体性: 22 でソルトの16進数文字列が大文字か小文字かが書かれていない

- 対象: FW_G_BACKEND_22:123（関連: 141）
- 原文:
  > 1. ソルトを生成する。システム年月（yyyyMM）をSHA-256でハッシュ化し、16進数文字列とする。
- 指摘内容: 最終値は「16進数文字列（小文字）」（125行）と書いているが、ソルトは書かれていない。大文字か小文字かでハッシュ値が変わる。
- 根拠: 同文書 125行
- 修正案: 「1. ソルトを生成する。システム年月（yyyyMM）をSHA-256でハッシュ化し、16進数文字列（小文字）とする。」（141行も同様）
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 201. [推奨] 論理: 22 の使用例の名称・型が一致しない

- 対象: FW_G_BACKEND_22:199（関連: 155, 167, 187, 192, 209）
- 原文:
  > func (s *sampleImpl) Execute() (*entity.Sample, error) {
- 指摘内容: 構造体は sampleService だがレシーバは sampleImpl。初期化で呼ぶのは NewSample（155行）だが定義は New（192行）。New の戻り値型 Sample が未定義。フィールドは hs（188行）だが 167行は s.hash を使っている。戻り値型は *entity.Sample だが hashed（string）を返している。注釈番号が (1)、(2) のあと再び (1) から始まる。
- 根拠: common.md 3.、名称付与基準.md 物理名: Go No.9
- 修正案: 構造体を sampleServiceImpl、コンストラクタを `NewSampleService(hs hash.Hash) SampleService`、レシーバを `(s *sampleServiceImpl)` に揃え、167行は `s.hs.GetHash(personalId)`、戻り値は `(string, error)` にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 202. [推奨] 整合性: 22 の log.Info の第1引数がメッセージIDになっていない

- 対象: FW_G_BACKEND_22:168
- 原文:
  > log.Info("処理開始", hashedId)
- 指摘内容: ロギング機能の Info は第1引数にメッセージIDを渡す仕様。
- 根拠: FW_G_BACKEND_09:190-191, 479（`s.log.Info("i.fraw.0001", "埋め込み文字列")`）
- 修正案: `s.log.Info("i.xxxx.0001", hashedId)`
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 203. [重要] 論理: 23 の使用例の jwt.GetClaimItem が API 仕様に定義されていない

- 対象: FW_G_BACKEND_23:153（関連: 146, 155）
- 原文:
  > iss := jwt.GetClaimItem(claims, "iss")
- 指摘内容: API 仕様（91〜98行）にあるのは GetClaimsFromJwtUnverified と GetClaimsFromJwtUnverifiedIdtoken だけ。Execute の戻り値は `(*entity.Sample, error)` なのに `return iss` で1つしか返していない。
- 根拠: 同文書 91〜98行、common.md 3.
- 修正案: GetClaimItem を API 仕様に追加する。または `iss, _ := claims["iss"].(string)` に置き換え、戻り値をシグネチャに合わせる。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 204. [重要] 論理: 23 で Base64URL の方式の根拠に RFC 7159（JSON の仕様）を挙げている

- 対象: FW_G_BACKEND_23:170
- 原文:
  > 本ライブラリではJson用の方式（RFC 7159）を利用する。
- 指摘内容: RFC 7159 は JSON の仕様で、Base64URL を定めたものではない。JWT の Base64URL は RFC 7515 で定義されている（パディングなし、RFC 4648 5章）。「Json」も「JSON」の表記ゆれ。
- 根拠: RFC 7515 2章（Base64url Encoding）、RFC 7159
- 修正案: 「本ライブラリでは、JWTの仕様（RFC 7515）が定めるパディングなしのBase64URL方式（RFC 4648 5章）を利用する。」
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 205. [推奨] 整合性: 23 で署名検証を行う場所が機能一覧・FW_G_BACKEND_15 と違う

- 対象: FW_G_BACKEND_23:11
- 原文:
  > （一例として、Lambda Authorizer内で実施する等。）
- 指摘内容: 機能一覧の実現方式は「Amazon API GatewayのAmazon Cognitoオーソライザーで検証されたJWT」、FW_G_BACKEND_15 も「API GatewayのCognitoユーザープールオーサライザーで、トークンを検証する」としている。
- 根拠: 【機能一覧】No.23、FW_G_BACKEND_15:19, 122
- 修正案: 「（API GatewayのCognitoユーザプールオーサライザーで検証する。【FW_G_BACKEND_15 ユーザ管理・認証・認可】を参照。）」（表記は用語候補 U35 の判定に合わせる）
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 206. [推奨] 論理: 23 の GetClaimsFromJwtUnverifiedIdtoken のエラー条件が引数と合わず、エラー時の挙動も書かれていない

- 対象: FW_G_BACKEND_23:98（関連: 104）
- 原文:
  > | 2 | GetClaimsFromJwtUnverifiedIdtoken | JWT文字列からClaimを返却する（トークンの種別は問わない）。 | 戻値 | error | エラーオブジェクト | Authorizationヘッダが空の場合。<br>ParseUnverifiedの実行が失敗した場合。 ※1 |
- 指摘内容: 引数は文字列なので「Authorizationヘッダが空」は当てはまらない。エラー時の挙動の表（104〜111行）も GetClaimsFromJwtUnverified の分しかない。
- 根拠: 同文書 96, 104行
- 修正案: 備考を「引数のJWT文字列が空の場合。<br>ParseUnverifiedの実行が失敗した場合。 ※1」にし、GetClaimsFromJwtUnverifiedIdtoken 用のエラー時の挙動の表を追加する。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 207. [推奨] 表記ゆれ: 23 の Go の型表記「Map」と「null」

- 対象: FW_G_BACKEND_23:94, 97, 108
- 原文:
  > jwt.MapClaims（Map\[string\]any）
- 指摘内容: Go の組み込み型は小文字の `map`。108行の「null」は Go では `nil`（同じ行のエラーメッセージも「parameter is nil」）。
- 根拠: Go 言語仕様（map 型、nil）、同文書 108行
- 修正案: 「jwt.MapClaims（map\[string\]any）」、108行は「引数がnilである。」にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 208. [推奨] 表記ゆれ: 23 で「ヘッダ」と「ヘッダー」、「Claim」と「クレーム」が混在している

- 対象: FW_G_BACKEND_23:93（関連: 95, 96, 98, 109, 115, 170, 176, 178）
- 原文:
  > HTTPリクエストヘッダからAuthorizationヘッダのJWTを取得しClaimを返却する。
- 指摘内容: 同じ行の中でも「ヘッダー」と「ヘッダ」が混在している。本文の他の箇所（7, 94, 111, 177行）では「クレーム」と書いている。
- 根拠: common.md 1.（長音、同じ概念を複数の語で書かない）
- 修正案: 「HTTPリクエストヘッダーからAuthorizationヘッダーのJWTを取得し、クレームを返却する。」（ヘッダ／ヘッダーは用語候補 U27 の判定に合わせる。96〜98行の「Claim」も「クレーム」にする）
- 判定: 修正する
- 修正方針: 用語集v1.1の内容通り
- 結果: 適用済

### 209. [推奨] 論理: 23 で関数を「構造体」として図示している

- 対象: FW_G_BACKEND_23:41（関連: 53）
- 原文:
  > Fn["GetClaimsFromJwtUnverified<br>GetClaimsFromJwtUnverifiedIdtoken"]:::struct
- 指摘内容: 関数に構造体のスタイル（凡例「構造体」）を付けている。
- 根拠: 同文書 53行の凡例
- 修正案: 関数（GetClaimsFromJwtUnverified など）は図から外し、コンポーネント一覧 No.2 の jwt パッケージを構造体のノード（`jwt（パッケージ）`:::struct）として表す。凡例は変更しない。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 210. [重要] 論理: 24 で明治の開始日を1873年としているため、明治の和暦年を誤って計算する

- 対象: FW_G_BACKEND_24:171（関連: 16, 159）
- 原文:
  > 和暦の年は、西暦年から元号の開始年を引き、1を加えた値とする（元年は1）。
- 指摘内容: eras.csv で明治の開始日を1873-01-01（グレゴリオ暦の採用日）としている。この式では1873年が「明治元年」になるが、正しくは明治6年（明治元年は1868年）。和暦→西暦（176行）も同じ式なので、明治の年がすべて5年ずれる。
- 根拠: 同文書 159行（`1,明治,M,1873-01-01`）、171行
- 修正案: eras.csv に元年の西暦年の列（例: `gannen`。明治1868、大正1912、昭和1926、平成1989、令和2019）を追加する。171行は「和暦の年は、西暦年から元号の元年の西暦年（eras.csvの`gannen`）を引き、1を加えた値とする（元年は1）。明治の`since`（1873-01-01）は変換対象の下限を示す。」にする。
- 判定: 修正する
- 修正方針: 案通り。グレゴリオ暦の採用日以前は変換できない旨の記載も追加。
- 結果: 適用済

### 211. [重要] リンク: 24 の参照先の「元号一覧」が存在しない

- 対象: FW_G_BACKEND_24:46
- 原文:
  > 元号ごとに定められた1桁の数字（元号一覧を参照）
- 指摘内容: 文書内に「元号一覧」という見出しはない。該当する内容は「### 元号の定義」（144行）にある。同一文書内の参照を囲む「」もない。
- 根拠: 同文書 144行、体裁チェック.md 35行
- 修正案: 「元号ごとに定められた1桁の数字（「[元号の定義](#元号の定義)」を参照）」
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 212. [推奨] 表記ゆれ: 24 で「年号コード」と「元号コード」が混在している

- 対象: FW_G_BACKEND_24:150（関連: 年号: 17, 36, 37, 40, 41, 44, 46, 129, 130, 133, 134, 172／元号: 114, 176）
- 原文:
  > | 元号コード | 年号コード含む和暦文字列で使用する1桁の数字 | 5 |
- 指摘内容: 同じものを「年号コード」と「元号コード」の2通りで書いている。
- 根拠: common.md 1.
- 修正案: 「元号コード」に統一する（例:「| 元号コード | 元号コードを含む和暦文字列で使用する1桁の数字 | 5 |」）。
- 判定: 修正する
- 修正方針: 用語集v1.1通り
- 結果: 適用済

### 213. [推奨] 具体性: 24 の API 仕様の表に引数・戻値の行が足りない

- 対象: FW_G_BACKEND_24:129（関連: 130, 131, 132〜135）
- 原文:
  > | 2 | ToEraCodeDateYMDStr | 西暦の日付を年号コード含む和暦文字列（7桁）に変換する。 | 戻値 | string, error | 年号コード含む和暦文字列 | 例：2025-02-21 → 5070221 |
- 指摘内容: No.2・No.3 の引数（time.Time）の行、No.4 の戻値の行が欠けている。No.5〜8 は引数と戻値を「引数／戻値」の1行にまとめており形式が違う。error の説明もない。
- 根拠: software-framework-design.md 2.、同文書 35〜42行
- 修正案: API 一覧のシグネチャに合わせ、関数ごとに引数と戻値を別の行に分けて書く（例: No.2 に「| 2 | ToEraCodeDateYMDStr | … | 引数 | time.Time | 西暦日付 | - |」を追加する）。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済（指摘2の形式（APIごとの入力情報・出力情報）で、全APIの引数と戻り値を記載した）

### 214. [推奨] 整合性: 24 の利用ライブラリの cockroachdb/errors がコンポーネント図・一覧にない

- 対象: FW_G_BACKEND_24:27（関連: 77〜81, 110〜117）
- 原文:
  > | 3 | github.com/cockroachdb/errors | エラーオブジェクトの生成に使用する。 |
- 指摘内容: 21・23 では利用ライブラリをコンポーネント図と一覧の両方に載せているが、本書は載せていない。
- 根拠: FW_G_BACKEND_21:63, 99、23:48, 81
- 修正案: コンポーネント図に OSS のサブグラフとして `github.com/cockroachdb/errors` を追加し、一覧に「| 7 | github.com/cockroachdb/errors | エラーオブジェクトの生成に使用する。 |」を追加する。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 215. [推奨] 具体性: 24 の和暦→西暦で入力の「元年」を受け付けるかが書かれていない

- 対象: FW_G_BACKEND_24:132（関連: 176）
- 原文:
  > | 5 | ToGregorianDate | 和暦文字列を西暦の日付に変換する。 | 引数／戻値 | string／time.Time, error | 和暦文字列／西暦日付 | 形式は「元号名＋年＋月＋日」。 |
- 指摘内容: 出力では元年を「元年」と書く（128, 172行）が、入力の「令和元年…」と「令和1年…」のどちらを受け付けるかが書かれていない。
- 根拠: 同文書 128, 172行
- 修正案: 備考を「形式は「元号名＋年＋月＋日」。元年は「元年」と「1年」のどちらも受け付ける。」にする。
- 判定: 修正する
- 修正方針: 案通り。
- 結果: 適用済

### 216. [推奨] 整合性: 25 で機能一覧の実現方式「Go標準のUUID生成機能」と利用ライブラリが異なる

- 対象: FW_G_BACKEND_25:27
- 原文:
  > UUID（バージョン4・バージョン7）を生成する。バージョン7の生成には v1.6.0 以降を利用する。
- 指摘内容: 機能一覧は「Go標準のUUID生成機能を利用し」としているが、本書は OSS の github.com/google/uuid を使っている（Go 標準に UUID 生成機能はない）。
- 根拠: 【機能一覧】No.25
- 修正案: 機能一覧の実現方式を「github.com/google/uuid を利用し、用途に応じてUUIDv4又はUUIDv7を発行する。」に修正する（本書は変更しない）。
- 判定: 修正しない
- 修正方針: 機能一覧は別途修正
- 結果: 未適用（判定: 修正しない。機能一覧は別途修正）

### 217. [推奨] 表記ゆれ: 25 の GetUuid の関数説明が行ごとに違い、GetUuidV7 には引数の行がない

- 対象: FW_G_BACKEND_25:110（関連: 111-113）
- 原文:
  > | 2 | GetUuid | UUIDを取得する。 | 引数 | - | - | - |
- 指摘内容: 同じ関数の行なのに、説明が「UUIDを取得する。」と「UUID（バージョン4）を取得する。」に分かれている。GetUuidV7 には「引数 -」の行がない。
- 根拠: 同文書 111, 112行
- 修正案: 「| 2 | GetUuid | UUID（バージョン4）を取得する。 | 引数 | - | - | - |」とし、「| 3 | GetUuidV7 | UUID（バージョン7）を取得する。 | 引数 | - | - | - |」を追加する。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済（指摘2の形式（APIごとの入力情報・出力情報）で、全APIの引数と戻り値を記載した）

### 218. [推奨] 表記ゆれ: 25 で「テストUUID」と「テスト用UUID」が混在している

- 対象: FW_G_BACKEND_25:129
- 原文:
  > | 1 | テストUUID | Y00_TEST_UUID |
- 指摘内容: 本文（111、121行）は「テスト用UUID」。26 も「テスト用時刻」と書いている。
- 根拠: 同文書 121行
- 修正案: 「| 1 | テスト用UUID | Y00_TEST_UUID |」
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 219. [推奨] 整合性: 26 に機能一覧の「必要に応じてタイムゾーンを変換する」が反映されていない

- 対象: FW_G_BACKEND_26:13
- 原文:
  > - 時刻は、実行環境のロケーション（TZ環境変数）に従って扱う。
- 指摘内容: 機能一覧はタイムゾーン変換を実現方式に含めているが、本書には変換する手段（API、または time パッケージの In の利用方針）がない。
- 根拠: 【機能一覧】No.26
- 修正案: 「- 別のタイムゾーンの時刻が必要な場合は、業務側で GetNowSystemTime の戻り値に time.Time.In(time.LoadLocation(…)) を適用して変換する。」を追加する。または機能一覧から「必要に応じてタイムゾーンを変換する」を削除する。
- 判定: 修正する
- 修正方針: 案通り。業務側で変換する旨の追加。
- 結果: 適用済

### 220. [推奨] 表記ゆれ: 26 で「AppConfig」と「apconfig」が混在している

- 対象: FW_G_BACKEND_26:130
- 原文:
  > Resetでテスト用時刻を設定すると、AppConfigからのテスト用時刻の取得は行われなくなる。
- 指摘内容: 図（60行）、コンポーネント一覧（102行）、API（116行）は apconfig（プロパティ管理）。AppConfig は AWS AppConfig と紛らわしい。
- 根拠: 同文書 60, 102, 116行、FW_G_BACKEND_11:37
- 修正案: 「Resetでテスト用時刻を設定すると、apconfig（プロパティ管理）からのテスト用時刻の取得は行われなくなる。」
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 221. [推奨] 論理: 26 のテストでの時刻固定の例が、業務ロジックに渡した Date に効かない

- 対象: FW_G_BACKEND_26:157（関連: 158-159）
- 原文:
  > date := date.NewDate()
- 指摘内容: テスト用時刻は Date の構造体ごとに保持する（101行）ため、新しく NewDate した Date に Reset しても業務ロジックの Date には反映されない。変数名がパッケージ名 date を隠すことも誤読の原因になる。参照資料にある注意（各ロジックで NewDate しない）も本書にない。
- 根拠: 同文書 101, 146行、FW_G_COMMON_22（WARNING）
- 修正案: 「dt := ac.GetDate() // 業務ロジックに渡したものと同じDate」「dt.Reset("2026/01/01 00:00:00")」「now := dt.GetNowSystemTime()」とし、「テスト用時刻はDateの構造体ごとに保持するため、DateはApplicationContextから取得したものを利用すること。」を追加する。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 222. [推奨] 粒度: 26 の API 一覧の ResetFromConfig に引数の型がない

- 対象: FW_G_BACKEND_26:33
- 原文:
  > Date.ResetFromConfig(getWithContainsFunc)
- 指摘内容: 他の行は型付きのシグネチャで書いているが、この行には型がない。
- 根拠: 同文書 116行（func(key string) (string, bool)）
- 修正案: 「Date.ResetFromConfig(getWithContainsFunc func(key string) (string, bool))」
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 223. [重要] 論理: 27 のログへの TraceID 出力をロギングと互いに参照しあい、どちらにも定義がない

- 対象: FW_G_BACKEND_27:98（関連: FW_G_BACKEND_09:324, 340）
- 原文:
  > ログ出力には、TraceIDを含める。そのため、ロギングでは本機能が生成するTraceIDを出力できるようにする。
- 指摘内容: FW_G_BACKEND_09 のログフォーマットに TraceID の項目はなく、「FW_G_BACKEND_27 を参照」とだけ書いている。本書もロギング側に任せており、ログ項目名と取得方法がどちらにも書かれていない。機能一覧の「トレース ID によりアプリケーションログと関連付ける」を実現する方法がない。
- 根拠: FW_G_BACKEND_09:324, 340、【機能一覧】No.27
- 修正案: 「ログ出力には、TraceIDを含める。ロギング（【FW_G_BACKEND_09 ロギング】）は、contextのスパン情報（trace.SpanContextFromContext(ctx).TraceID()）からTraceIDを取得し、運用ログの項目「TraceID」に出力する。」に置き換え、09 のログフォーマットに項目を追加する。項目名が未確定の場合は【TODO】と理由を書く。
- 判定: 修正する
- 修正方針: 案通り「TraceID」で。
- 結果: FW_G_BACKEND_27: 適用済／FW_G_BACKEND_09: 適用済

### 224. [推奨] 具体性: 27 の TracerProvider の初期化主体と、Lambda 終了時の送信（フラッシュ）が書かれていない

- 対象: FW_G_BACKEND_27:90
- 原文:
  > OpenTelemetry SDKは、スパンをバッチ処理し、OTLP（gRPC）でLambda Extensionとして動作するADOT Collectorへ送信する。
- 指摘内容: API 一覧では「独自のAPIを提供しない」としているが、TracerProvider、otlptracegrpc エクスポーター、X-Ray 伝搬の設定を誰がどこで生成するかが書かれていない。Lambda で必要な呼出し終了時の ForceFlush の扱いもない。
- 根拠: 同文書 33-38, 44行
- 修正案: 27 に次の文を追加する。
  「TracerProvider（BatchSpanProcessor、otlptracegrpcエクスポーター、go.opentelemetry.io/contrib/propagators/aws/xray のプロパゲーター）は、component.ApplicationContext が初期化時に生成し、グローバルに設定する。プロパゲーターは、X-Amzn-Trace-Id 形式のトレースヘッダーを扱うもので、X-Ray SDK は使わない。Lambdaの各呼出しの終了時にForceFlushを呼び出し、Lambdaの実行環境が止まる前にスパンを送信する。」
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 225. [推奨] 表記ゆれ: 27 の同じ文の中で「TraceID」と「トレースID」が混在している

- 対象: FW_G_BACKEND_27:98
- 原文:
  > これにより、トレースIDによりアプリケーションログと関連付けて追跡できる。
- 指摘内容: 本書は 11行で識別子を TraceID と定義している。
- 根拠: 同文書 11-13行
- 修正案: 「これにより、TraceIDによりアプリケーションログと関連付けて追跡できる。」
- 判定: 修正する
- 修正方針: 案通り。ただし、前の文も含めて日本語に違和感があるので合わせて修正。
- 結果: 適用済

### 226. [推奨] 表記ゆれ: 27 の「ドライバー」と、13 の「ドライバ」が異なる

- 対象: FW_G_BACKEND_27:40（関連: 79, 82）
- 原文:
  > database/sql用のPostgreSQLドライバー（ドライバー名：pgx）
- 指摘内容: 同じ pgx を、FW_G_BACKEND_13 では「ドライバ」と書いている。
- 根拠: FW_G_BACKEND_13:36, 170
- 修正案: 表記を一方に統一する（用語候補 U26 の判定に合わせる。長音なしなら「database/sql用のPostgreSQLドライバ（ドライバ名：pgx）」）。
- 判定: 修正する
- 修正方針: 用語集v1.1に合わせる
- 結果: 適用済

### 227. [重要] 整合性: 28 に機能一覧の概要・実現方式（API 再送、実行依頼ID／業務上の冪等性キー）が反映されていない

- 対象: FW_G_BACKEND_28:7
- 原文:
  > SQS、EventBridgeで起動するLambdaの重複実行を制御する機能を提供する。
- 指摘内容: 機能一覧の概要は「Amazon SQSによる再配信やAPIの再送」を対象とし、実現方式は「実行依頼ID又は業務上の冪等性キー」を使うとしている。本書は API の再送を扱わず、キーは SQS のメッセージIDと EventBridge の実行IDだけ。FW_G_BACKEND_01 のコンポーネント一覧にも idempotency が載っている。
- 根拠: 【機能一覧】No.28、FW_G_BACKEND_01:165
- 修正案: 28 の「前提条件」または「機能概要」に、次の文を追加する。
  「API（API Gateway）からの要求の冪等性は、本機能が自動で行わない。業務側が、業務上の冪等性キーを指定して `ProcessIdempotency` を呼び出すことで実現する。重複時の応答（完了済みの場合は結果を返さない `nil, nil`、処理中の場合は `DuplicationCheckError`）の扱いは、業務側で決める。」
  - 機能一覧（No.28）の概要と実現方式は、本書の範囲（SQS、EventBridge、業務が呼び出す API）に合わせて修正する（機能一覧の修正は本レビューの対象外。指摘37と合わせて判断する）。
- 判定: 修正する
- 修正方針: 案通り。機能一覧は修正しない。
- 結果: 適用済

### 228. [重要] リンク: 28 で存在しない見出し「重複実行制御」の「キー情報」を参照している

- 対象: FW_G_BACKEND_28:125
- 原文:
  > 先頭の要素は起動元の種別（「重複実行制御」の「キー情報」を参照）。
- 指摘内容: 文書内に「重複実行制御」「キー情報」という見出しはない。キー情報の規則は「重複チェックテーブルへの登録条件」の※1にある。
- 根拠: 同文書 199, 207-215行
- 修正案: 「先頭の要素は起動元の種別（「重複チェックテーブルへの登録条件」の※1を参照）。」
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 229. [重要] 整合性: 28 の使用例の ExecuteTransaction の引数がトランザクション管理の定義と異なる

- 対象: FW_G_BACKEND_28:345（関連: 382）
- 原文:
  > ExecuteTransaction(func() (any, error) {
- 指摘内容: FW_G_BACKEND_08 の ExecuteTransaction の引数は domain.ServiceFunc（`func(ctx context.Context, tx *sql.Tx) (any, error)`）で、業務処理は tx を使って SQL を発行する。使用例は引数なしの関数を渡している。
- 根拠: FW_G_BACKEND_08:205, 214, 449
- 修正案: 「ExecuteTransaction(func(ctx context.Context, tx *sql.Tx) (any, error) {」とし、業務処理の呼び出しを「return c.service.Execute(ctx, tx, event.Time.String())」とする。382-383行も同様にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 230. [重要] 整合性: 28 の使用例の DB 登録方法（dbTemplate.CreateOneWithTransaction／トランザクションアイテム）が RDB の設計と異なる

- 対象: FW_G_BACKEND_28:365（関連: 364, 366）
- 原文:
  > // DBへの登録は、トランザクションアイテムとして追加する（コミット時に実行される）
- 指摘内容: 08 と 13 では `*sql.Tx` を Repository に渡し、sqlc 生成コードで SQL をその場で実行する。dbTemplate と CreateOneWithTransaction はどちらの文書の API にもない（DynamoDB 版の名残）。
- 根拠: FW_G_BACKEND_13:252-291（`s.repository.CreateUser(ctx, tx, userID)`）、FW_G_BACKEND_08:205, 214
- 修正案: コメントを「// DBへの登録は、トランザクションの *sql.Tx をRepositoryに渡して行う」とし、コードを `func (s *sampleServiceImpl) Execute(ctx context.Context, tx *sql.Tx, time string) (any, error) {` ／ `if err := s.repository.CreateUser(ctx, tx, time); err != nil {` の形に置き換える。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 231. [重要] 論理: 28 の処理中有効期限の説明が誤っている（「現在時刻を加算せず」）

- 対象: FW_G_BACKEND_28:235（関連: 295）
- 原文:
  > 残り処理時間が取得できない（デッドラインがない）、または0未満の場合は、警告（W_FRAW_0022）を出力し、現在時刻を加算せず登録する。
- 指摘内容: 処理中有効期限は「現在時刻＋残り処理時間」で計算するため、加算しないのは「残り処理時間」。295行の W_FRAW_0022 は「0未満」の場合だけで、「取得できない」場合を含んでいない。
- 根拠: 同文書 235行の前段、295行
- 修正案: 「…警告（W_FRAW_0022）を出力し、残り処理時間を加算せず、現在時刻を処理中有効期限として登録する。」。295行は「Lambda関数の残り処理時間が取得できない、または0未満である。」にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 232. [推奨] 具体性: 28 で既存レコードの取得（SELECT）に失敗した場合の扱いが本文にない

- 対象: FW_G_BACKEND_28:197（関連: 299）
- 原文:
  > 行が返らなかった場合は、重複とみなし、SELECTで既存レコードのステータス（COMPLETE、INPROGRESS）を取得して「[重複時の扱い](#重複時の扱い)」に従う。
- 指摘内容: エラー一覧には E_FRAW_0009（取得処理の失敗）があるが、本文には発生条件と扱いが書かれていない。
- 根拠: 同文書 299行
- 修正案: 「SELECTに失敗した場合（接続が切れた、タイムアウトしたなど）は、システムエラー（SystemError、E_FRAW_0009）を呼出元に返し、ビジネスロジックは実行しない。」を追加する。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 233. [推奨] 表記ゆれ: 28 で「べき等性」と「冪等」が混在している

- 対象: FW_G_BACKEND_28:136（関連: 309, 316）
- 原文:
  > | 1 | べき等性有効期限（秒） | Y00_IDEMPOTENCY_EXPIRES_AFTER_SECONDS |
- 指摘内容: 同じ文書内で混在している。機能一覧（冪等性キー）と 03（冪等キー）は「冪等」。
- 根拠: 同文書 309, 316行、【機能一覧】No.28
- 修正案: 「| 1 | 冪等性有効期限（秒） | Y00_IDEMPOTENCY_EXPIRES_AFTER_SECONDS |」
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 234. [推奨] 表記ゆれ: 28 の可変長引数の型に全角の「…」を使っている

- 対象: FW_G_BACKEND_28:125
- 原文:
  > | 引数 | …string | ID情報 |
- 指摘内容: Go の可変長引数は `...string` と書く。
- 根拠: 同文書 348行
- 修正案: 「| 引数 | ...string | ID情報 |」
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 235. [重要] 具体性: 29 の使用例で使う生成関数・型が API 仕様に定義されていない

- 対象: FW_G_BACKEND_29:255（関連: 311, 390, 443, 471）
- 原文:
  > dbTestUtil := integrationtest.NewAuroraTestUtil(t, configMap)
- 指摘内容: NewAuroraTestUtil、NewErrorResponsesImpl、NewS3TestUtil、NewSQSTestUtil、SqsMessageInput（フィールド Message、MessageGroupId）が API 仕様にない。引数（S3 だけ logger がある）も定義されていない。
- 根拠: 同文書 97-179行（API仕様）
- 修正案: API 仕様に「#### テスト支援の生成関数のAPI仕様」を追加し、NewAuroraTestUtil（\*testing.T、apconfig.Config）、NewS3TestUtil（\*testing.T、logging.Logger、apconfig.Config）、NewSQSTestUtil（\*testing.T、apconfig.Config）、NewErrorResponsesImpl（メッセージソース）の引数と戻値、SqsMessageInput の構造体定義を書く。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 236. [重要] 整合性: 29 の AssertObjectList の使用例の引数が API 仕様と一致しない

- 対象: FW_G_BACKEND_29:407（関連: 372, 384）
- 原文:
  > s3TestUtil.AssertObjectList(t, tt.args.bucketName, tt.args.expectedObjectsList)
- 指摘内容: API 仕様の引数は (\*testing.T, バケット名 string, prefix string, 期待値データのパス string) の4つ。使用例は3つで、3つ目は []string。
- 根拠: 同文書 157-161行
- 修正案: 「s3TestUtil.AssertObjectList(t, tt.args.bucketName, tt.args.prefix, tt.args.expectedFilesPath)」とし、args の `expectedObjectsList []string` を `expectedFilesPath string` に変え、値は「"../../testdata/integrationtest/s3/expecteddata/test"」とする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 237. [重要] 整合性: 29 の WarnErrorResponse の説明が集約例外ハンドリングと矛盾している

- 対象: FW_G_BACKEND_29:138（関連: 139, 140）
- 原文:
  > | 3 | WarnErrorResponse | 個別の業務の設計範囲外のエラーではあるが、ユーザの画面操作によりシステムの正常ルートへの復帰が可能。 | 引数 |
- 指摘内容: FW_G_BACKEND_06 では「個別の業務の設計範囲外のエラー」は OtherError で、応答は UnexpectedErrorResponse。WarnErrorResponse は不正なURL（NoRouteError）と未対応のHTTPメソッド（NoMethodError）に使う。
- 根拠: FW_G_BACKEND_06:31-32, 161, 171
- 修正案: 3行とも関数説明を「不正なURL（NoRouteError）および未対応のHTTPメソッド（NoMethodError）の警告エラーのレスポンスを作成する。」にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 238. [重要] 整合性: 29 のローカル環境（Floci、固定アクセスキー、SQS_LOCAL_ENDPOINT）の設定が他の機能と異なる

- 対象: FW_G_BACKEND_29:187（関連: 188-191）
- 原文:
  > | 1 | Flociのエンドポイント | LOCAL_ENDPOINT | ローカル環境（Floci）のエンドポイント。
- 指摘内容: FW_G_BACKEND_14 はローカル環境に AWS Emulator を使い「固定のアクセスキーは使用しない」としており、プロパティ名にも Y00_ が付いている（Y00_S3_LOCAL_ENDPOINT など）。SQS も 12 では Y00_SQS_LOCAL_ENDPOINT。本書の Floci、ACCESS_KEY_ID／SECRET_ACCESS_KEY／TOKEN、SQS_LOCAL_ENDPOINT はどれも一致しない。
- 根拠: FW_G_BACKEND_14:350-353, 362, 368、12:150、02:154
- 修正案: ローカル環境の名称を「AWS Emulator」に統一し、キーは 14・12 と同じ Y00_*_LOCAL_ENDPOINT と認証情報ファイル方式に合わせる（SQS は「| 5 | SQSのエンドポイント | Y00_SQS_LOCAL_ENDPOINT |」）。Floci を使い続ける場合は差異の理由を書く。
- 判定: 修正する
- 修正方針:AWS Emulatorで統一。プロパティも併せて修正。
- 結果: 適用済

### 239. [推奨] 整合性: 29 の利用ライブラリ・コンポーネント一覧が図や機能一覧と一致しない

- 対象: FW_G_BACKEND_29:23（関連: 24, 53, 55, 86-93）
- 原文:
  > | 1 | github.com/gin-contrib | Ginウェブフレームワークの機能を拡張するためのミドルウェア。 |
- 指摘内容: 図には github.com/gin-gonic/gin と github.com/cockroachdb/errors があるが、表は github.com/gin-gonic で cockroachdb/errors がない。コンポーネント一覧に本機能の integrationtest がない。機能一覧の実現方式「Go標準のテスト機能及びHTTPテスト支援機能」（testing、net/http/httptest）が利用ライブラリにない。
- 根拠: 同文書 48-57行、【機能一覧】No.29、FW_G_BACKEND_01:32-33
- 修正案: 利用ライブラリを github.com/gin-contrib/cors、github.com/gin-gonic/gin、github.com/cockroachdb/errors、testing、net/http/httptest に揃え、コンポーネント一覧に「| 2 | integrationtest | 処理結合テストの支援機能（Aurora、S3、SQS、エラーレスポンス）。 |」を追加する。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 240. [推奨] 論理: 29 の ScanAuroraTable と AssertAuroraSpecificColumns の説明が引数と一致しない

- 対象: FW_G_BACKEND_29:113（関連: 112, 114, 118-121）
- 原文:
  > | 3 | ScanAuroraTable | 期待値データのファイル名を検証対象のテーブル名とし、Aurora内の該当テーブルのデータを取得する。 | 引数 | string | テーブル名 |
- 指摘内容: ScanAuroraTable は説明では「期待値データのファイル名」からテーブル名を得るとしているが、引数はテーブル名そのもの。AssertAuroraSpecificColumns は説明が「特定のカラムのデータが一致するか」だが、引数は検証から除外するカラム（120行）。
- 根拠: 同文書 113, 118-121行
- 修正案: ScanAuroraTable の3行の説明を「指定したテーブル名のAurora内のデータを取得する。」、AssertAuroraSpecificColumns（118-121行）を「リクエスト処理後のDB内のデータのうち、指定したカラムを除いたデータが期待値データと一致するかを確認する。」にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 241. [推奨] 具体性: 29 のエラーレスポンス生成の関数説明がエラーの説明になっている

- 対象: FW_G_BACKEND_29:132（関連: 133-140）
- 原文:
  > | 1 | ValidationErrorResponse | 入力チェックのエラー。ユーザの再入力の再処理要求により業務再実行可能。 | 引数 |
- 指摘内容: No.1〜3 の関数説明はエラーの種類を説明しているだけで、関数が何を作るか（No.4、5 のような「レスポンスを作成する」）が書かれていない。
- 根拠: 同文書 141, 144行
- 修正案: 「入力エラー（ValidationError）のレスポンスを作成する。」、No.2 は「業務エラー（BusinessErrors）のレスポンスを作成する。」にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 242. [推奨] 整合性: 29 の使用例のコードに未定義の名前がある

- 対象: FW_G_BACKEND_29:336（関連: 390 `logger`、443・471、298・356・429 未使用の apconfig の import）
- 原文:
  > httpHandler.ServeHTTP(rec, tt.args.req)
- 指摘内容: テストケースの構造体に args フィールドがない。package service_test から integrationtest の関数・型を接頭辞なしで呼んでいる。
- 根拠: 同文書 321-325, 424行
- 修正案: テストケースの構造体に「req *http.Request」を追加し、「httpHandler.ServeHTTP(rec, tt.req)」とする。「integrationtest.NewSQSTestUtil(t, configMap)」「[]integrationtest.SqsMessageInput」とする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 243. [推奨] 表記ゆれ: 29 で「処理テスト」「処理結合テスト」、「期待値データ」「正解データ」、「prefix」「プレフィックス」「接頭辞」が混在している

- 対象: FW_G_BACKEND_29:154（関連: 152-156、157、159、167、169、176-178）
- 原文:
  > | string | バケットの接頭辞 |
- 指摘内容: 同じ概念を複数の語で書いている。
- 根拠: 同文書 7, 13行（処理結合テスト）、116行（期待値データ）
- 修正案: 「処理結合テスト」「期待値データ」「プレフィックス」に統一する（例:「| string | バケットのプレフィックス |」）。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 244. [重要] 整合性: 30 の使用例の ApplicationContext のメソッド名（GetConfig）が他の文書と異なる

- 対象: FW_G_BACKEND_30:208（関連: 225）
- 原文:
  > kp := filecrypto.NewPropertyKeyProvider(ac.GetConfig(), "Y00_FILE_CRYPTO_KEY_PARTNER_A")
- 指摘内容: 他の文書では apconfig.Config を取得するメソッドは ac.GetApConfig()。
- 根拠: FW_G_BACKEND_01:317、03:233、11:200
- 修正案: 「kp := filecrypto.NewPropertyKeyProvider(ac.GetApConfig(), "Y00_FILE_CRYPTO_KEY_PARTNER_A")」とし、225行も「ac.GetApConfig()」にする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 245. [推奨] 整合性: 30 の概要・実現方式の範囲が機能一覧（外部連携ファイル、AES-256/CBC）と異なる

- 対象: FW_G_BACKEND_30:7（関連: 27）
- 原文:
  > ファイルを暗号化し、暗号化したファイルを復号する共通機能を提供する。
- 指摘内容: 機能一覧は「外部システムとの連携ファイル」の暗号化・復号を「AES-256/CBC方式」で行うとしている。本書は AES-256/GCM も提供し、連携ファイルという対象も書いていない。
- 根拠: 【機能一覧】No.30
- 修正案: 概要を「外部システムとの連携ファイルについて、送信時の暗号化および受信時の復号を行う共通機能を提供する。」とする。機能一覧の実現方式に「AES-256/GCM」を追加する（または本書から GCM を削除する）。
- 判定: 修正しない
- 修正方針:
- 結果: 未適用（判定: 修正しない）

### 246. [推奨] 論理: 30 の復号のエラー条件に鍵の取得失敗がなく、Base64 のデコード失敗はどちらにもない

- 対象: FW_G_BACKEND_30:156（関連: 153）
- 原文:
  > | 暗号文の長さ不正、パディング不正、またはGCMの認証タグ不一致の場合は、エラーを返す。認証に失敗した場合は、平文を出力しない。 |
- 指摘内容: 復号の処理（171、187行）でも鍵を取得し長さを確認しているのに、戻値の説明にそのエラーがない。プロパティは Base64 でエンコードした値（198行）だが、デコード失敗の扱いは Encrypt にも Decrypt にもない。
- 根拠: 同文書 171, 187, 198行
- 修正案: Decrypt の行を「| 鍵の取得に失敗した場合（未設定、Base64のデコード失敗を含む）、鍵の長さが32バイトでない場合、暗号文の長さ不正、パディング不正、またはGCMの認証タグ不一致の場合は、エラーを返す。認証に失敗した場合は、平文を出力しない。 |」とし、Encrypt（153行）も「鍵の取得に失敗した場合（未設定、Base64のデコード失敗を含む）、または…」とする。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 247. [推奨] 表記ゆれ: 30 で「暗号化方式」「暗号方式」「形式」が混在している

- 対象: FW_G_BACKEND_30:9（関連: 22, 47, 48）
- 原文:
  > 暗号化方式は、業務側が形式ごとのコンストラクタを呼び出して明示的に選択する。
- 指摘内容: 表（24行）と本文（17、21行）は「暗号方式」と書いている。
- 根拠: 同文書 17, 21, 24行
- 修正案: 「暗号方式は、業務側が暗号方式ごとのコンストラクタを呼び出して明示的に選択する。」
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 248. [推奨] 構造: 30 で Secrets Manager と AppConfig の連携があるのに「システム基盤とのインタフェース」がない

- 対象: FW_G_BACKEND_30:237（関連: 200）
- 原文:
  > - 暗号化・復号の対象となるファイルの取得・送信は、本機能の対象外とする。
- 指摘内容: 鍵を Secrets Manager で管理し、AppConfig の設定プロファイルから取得する（200行）ため、シークレットの作成、プロファイルの設定、IAM 権限はシステム基盤に依頼する事項。
- 根拠: 雛形 188-194行、FW_G_BACKEND_11:260
- 修正案: 上記の行の後に「### システム基盤とのインタフェース」「- 鍵（Y00_FILE_CRYPTO_KEY_*）を格納するSecrets Managerのシークレット、AppConfigの設定プロファイル、Lambdaの実行ロールへの取得権限は、システム基盤で設定すること。」を追加する。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

### 249. [推奨] 整合性: 01 の利用ライブラリに、使っていない aws-lambda-go が載っている

- 対象: FW_G_BACKEND_01:29（関連: 113, 158, 168）
- 原文:
  > | 1 | github.com/aws/aws-lambda-go | AWSのLambda機能を使用する。 |
- 指摘内容: 01 は AWS Lambda Web Adapter（LWA）が API Gateway のイベントを HTTP リクエストに変換し、Gin の HTTP サーバ（net/http）で受ける方式で、使用例にも `lambda.Start` や `events.` の型が出てこない。aws-lambda-go の用途が文書から読み取れない。LWA を通らない 02〜04 が `lambda.Start` で aws-lambda-go を使うのとは事情が異なる。158行の LWA が付与するヘッダ（x-amzn-request-context・x-amzn-lambda-context）を aws-lambda-go の型に変換する用途であれば、その旨が書かれていない。
- 根拠: 同文書 34, 123, 133-134, 274-290行（LWA と net/http の待ち受け）、【機能一覧】No.1 実現方式、FW_G_BACKEND_02:168, 190
- 修正案:
  - 29行（利用ライブラリ）、113行（図の `OSS1["github.com/aws/aws-lambda-go"]` とその接続）、168行（コンポーネント一覧 No.19）から aws-lambda-go を削除し、番号を振り直す。
  - 158行と207行に、ヘッダーの JSON を FW 独自の構造体に読み込むことを書く（型は `encoding/json` で読む）。
  - 注: 2つ目は設計書に記載のない提案（01 には読み方の指定がない）。判定で採否を決める。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_01: 適用済

### 250. [推奨] 整合性: 使わない見込みの FW_G_BACKEND_04（フロー処理AP実行制御（Step Functions））の内容が、他の設計書に残っている

- 対象: FW_G_BACKEND_01:155、FW_G_BACKEND_03:175（確認: FW_G_BACKEND_06:181）
- 原文:
  > - 処理を複数のLambdaに分ける場合は、[FW_G_BACKEND_04 フロー処理AP実行制御（Step Functions）](./FW_G_BACKEND_04_フロー処理AP実行制御（Step%20Functions）_ソフトウェアフレームワーク機能設計書.md)を利用する。その場合の再開と補償は、フロー処理の設計に従う。
- 指摘内容: FW_G_BACKEND_04 は現状使わない見込みだが、次の箇所に 04 を前提とした記述が残っている。
  - 01:155: SimpleLambdaHandler の説明に「フロー処理AP実行制御（Step Functions）…で使用。」とある。
  - 03:175: 処理を複数の Lambda に分ける場合は FW_G_BACKEND_04 を利用する、としている（上の原文）。
  - 06:181 の SimpleLambdaHandler の応答 `{"duplication_check": true}` は、04:69-70 で Step Functions の分岐に使う値として書かれている。
- 根拠: 指摘37の修正方針（FW_G_BACKEND_04 は現状使わない予定）、FW_G_BACKEND_04:69-70、FW_G_BACKEND_28:245, 350
- 修正案:
  - 01:155: 「フロー処理AP実行制御（Step Functions）、ストリーム処理AP実行制御（Streams）で使用。」を「※バッチAP実行制御（EventBridge）で使用。」にする（ストリームの削除は指摘24と合わせて行う）。
  - 03:175: 「処理を複数のLambdaに分ける場合は、FW_G_BACKEND_04 …を利用する。…」の行を削除する。
  - 06:181: 変更しない。
  - 基本設計の【機能一覧】No.4（FW_G_BACKEND_04）は本レビューの対象外。04 を使わない扱いは、機能一覧の側で決める。
- 判定: 修正する
- 修正方針: 案通り
- 結果: FW_G_BACKEND_01: 適用済／FW_G_BACKEND_03: 適用済／FW_G_BACKEND_06: 未適用（修正案で06:181は変更しない）

### 251. [推奨] 整合性: 使わない FIFO キューの記述が、29 のテスト支援に残っている

- 対象: FW_G_BACKEND_29:176-179, 457, 463
- 原文:
  > | 1 | AssertMessages | 指定したキューからメッセージを受信し、メッセージ本文とメッセージグループID（FIFOキューのみ）が正解データと一致するかを検証する。 | 引数 | \*testing.T | テスト時の設定を保持する構造体のポインタ |
- 指摘内容: 12 と 02 から FIFO キュー（SendToFIFOQueue 等、メッセージグループ）の記述は削除されているが、29 の AssertMessages の説明と使用例に、FIFO キュー用のメッセージグループIDが残っている。
- 根拠: FW_G_BACKEND_12 API仕様（SendToStandardQueue のみ）、FW_G_BACKEND_02
- 修正案:
  - 176〜179行（AssertMessages の4行）の関数説明を「指定したキューからメッセージを受信し、メッセージ本文が期待値データと一致するかを検証する。」にする。
  - 178行の論理項目名「メッセージ本文とメッセージグループIDの正解データ」を「メッセージ本文の期待値データ」にする。
  - 使用例の 457、463行の「MessageGroupId: "",」を削除する。あわせて、SqsMessageInput の定義からも MessageGroupId を削除する（指摘235で追加する構造体の定義を含む）。
- 判定: 修正する
- 修正方針: 案通り
- 結果: 適用済

## 用語候補

同じものを指す可能性がある語や、用語集に登録すべき語を並べる。判定は利用者が行う。

### U1. 利用例 / 使用例

- 出現: FW_G_BACKEND_01〜30 の「## 使用例」、05:356「### 利用例の補足」、雛形「## 利用例」
- 理由: 雛形の見出しと揺れており、05 の文書内でも揺れている（指摘1）。
- 正式表記: 利用例
- 使わない表記: 使用例
- 区分: 文書用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U2. 戻り値 / 戻値

- 出現: FW_G_BACKEND_20:47、21:112〜113、22:117, 119、23:94〜98、24:128〜135（戻値）、14:248、15:150（戻り値）
- 理由: 同じものを指す語の組（指摘143）。
- 正式表記: 戻り値
- 使わない表記: 戻値
- 区分: 文書用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U3. ビジネスロジック / 業務ロジック

- 出現: FW_G_BACKEND_08:37-38, 135、09:75-76、13:50, 51, 97、14:39、17:34, 258、19:48, 170、21:46, 48, 96、22:56, 58, 103、23:32, 34, 78、24:62, 64, 112、25:47、26:44、28:44、29:38、30:61
- 理由: 図の subgraph 名（業務ロジック）と、ノード・一覧・本文（ビジネスロジック）で揺れている。
- 正式表記: ビジネスロジック
- 使わない表記: 業務ロジック、業務処理
- 区分: 技術用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U4. Amazon API Gateway / API Gateway、APIGateway

- 出現: FW_G_BACKEND_01:1, 7, 122, 153 ほか、03:90、04:51
- 理由: 機能一覧は「Amazon API Gateway」、設計書は「API Gateway」「APIGateway」で揺れている（指摘21、48）。
- 正式表記: Amazon API Gateway（初出以降は API Gateway を許容するかを決める）
- 使わない表記: APIGateway
- 区分: 製品名
- 判定: 登録する（初出以降は API Gateway を許容）
- 結果: 適用済（glossary.md 1.1。用語集のレビューで「API Gateway｜APIGateway」として登録）

### U5. Amazon SQS / SQSサービス、Simple Queue Service

- 出現: FW_G_BACKEND_02:1, 7 ほか、03:90、08:23, 240、12:64, 114
- 理由: 機能一覧と設計書で表記が異なる。
- 正式表記: Amazon SQS（以降 SQS）
- 使わない表記: SQSサービス、Simple Queue Service
- 区分: 製品名
- 判定: 登録する
- 結果: 未適用（用語集のレビューで除外。glossary.md 1.1 に登録なし）

### U6. Amazon EventBridge Scheduler / Event Bridge、イベントブリッジ

- 出現: FW_G_BACKEND_03:1, 7, 111、04:65
- 理由: 機能一覧は「Amazon EventBridge Scheduler」。設計書は「EventBridge」「Event Bridge」が混在する（COMMON 版は「イベントブリッジ」）。
- 正式表記: Amazon EventBridge Scheduler（サービス全体を指す場合は EventBridge）
- 使わない表記: Event Bridge、イベントブリッジ
- 区分: 製品名
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1。用語集のレビューで「EventBridge｜Event Bridge、イベントブリッジ」として登録）

### U7. トリガー / トリガ

- 出現: FW_G_BACKEND_01:153, 154、03:111（トリガ）、02:80, 94 ほか、03:293, 296（トリガー）
- 理由: 文書内でも文書間でも揺れている（指摘47）。用語集の「サーバ」「エディタ」に合わせるなら「トリガ」。
- 正式表記: トリガ
- 使わない表記: トリガー
- 区分: 技術用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U8. AWS Step Functions / Step Functions

- 出現: FW_G_BACKEND_04:1, 7 ほか
- 理由: 機能一覧と設計書で表記が異なる。
- 正式表記: AWS Step Functions
- 使わない表記:
- 区分: 製品名
- 判定: 登録する
- 結果: 未適用（用語集のレビューで除外。glossary.md 1.1 に登録なし）

### U9. AWS Lambda Web Adapter / Lambda Web Adapter

- 出現: FW_G_BACKEND_01:14, 34, 123, 338, 340
- 理由: 同じ文書内で「AWS Lambda Web Adapter」「Lambda Web Adapter」「LWA」が混在する。
- 正式表記: AWS Lambda Web Adapter（略称 LWA）
- 使わない表記: Lambda Web Adapter
- 区分: 製品名
- 判定: 登録する
- 結果: 未適用（用語集のレビューで除外。glossary.md 1.1 に登録なし）

### U10. Gin / GIN、Ginウェブフレームワーク

- 出現: FW_G_BACKEND_01:32, 33, 159, 219（GINデバッグモード）、05:121、29:23, 89
- 理由: 「Gin」「Ginフレームワーク」「GIN」「Ginウェブフレームワーク」が混在する。
- 正式表記: Gin
- 使わない表記: GIN、Ginウェブフレームワーク
- 区分: 製品名
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1。用語集のレビューで「Gin｜GIN」として登録）

### U11. Webフレームワーク / ウェブフレームワーク、WEBフレームワーク

- 出現: FW_G_BACKEND_01:33、05:42, 110、29:23
- 理由: 3つの表記が混在する（指摘57）。
- 正式表記: Webフレームワーク
- 使わない表記: ウェブフレームワーク、WEBフレームワーク
- 区分: 技術用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1。用語集のレビューで「Web｜ウェブ、WEB」として登録）

### U12. インタセプタ / インターセプタ

- 出現: FW_G_BACKEND_01:152, 221、02:147、03:156、06:167
- 理由: 対象文書では「インタセプタ」で統一されている。「インタフェース」と同じ長音の方針で登録すれば揺れを防げる。
- 正式表記: インタセプタ
- 使わない表記: インターセプタ
- 区分: 技術用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U13. シグネチャ / シグニチャ

- 出現: FW_G_BACKEND_01:192、02:97、03:92
- 理由: 雛形は「シグネチャ」（指摘9）。
- 正式表記: シグネチャ
- 使わない表記: シグニチャ
- 区分: 技術用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U14. SQSメッセージIDテーブル / キューメッセージIDテーブル、メッセージIDテーブル

- 出現: FW_G_BACKEND_02:12, 24, 122, 234、08:138, 142, 236, 243, 382, 385, 389
- 理由: 同じテーブルを 02 と 08 で別の名前で呼んでいる（指摘13）。
- 正式表記: キューメッセージIDテーブル
- 使わない表記: SQSメッセージIDテーブル、メッセージIDテーブル
- 区分: テーブル名
- 判定: 登録する
- 結果: 未適用（一度登録したが、用語集のレビューで削除。glossary.md 1.1 に登録なし）

### U15. 警告エラー / その他エラー

- 出現: FW_G_BACKEND_06:19, 31, 144（警告エラー）、419, 450, 471（その他エラー）
- 理由: OtherError の呼び方が同じ文書内で揺れている（指摘66）。
- 正式表記: その他エラー
- 使わない表記: 警告エラー
- 区分: 技術用語
- 判定: 登録しない
- 結果: 未適用（判定: 登録しない）

### U16. 伝播 / 伝搬

- 出現: FW_G_BACKEND_06:174、08:217
- 理由: 文書間で揺れている（指摘69）。
- 正式表記: 伝播
- 使わない表記: 伝搬
- 区分: 技術用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U17. ソフトウェアフレームワーク / SWFW

- 出現: FW_G_BACKEND_03:120, 146、27:45
- 理由: 略語が説明なしで本文に使われている（指摘18）。用語集の「ソフトウェアフレームワーク」の使わない表記として登録するかを決める。
- 正式表記: ソフトウェアフレームワーク
- 使わない表記: SWFW（本文中）
- 区分: 業務用語
- 判定: 登録する
- 結果: 未適用（用語集のレビューで除外。glossary.md 1.1 は「ソフトウェアフレームワーク」（1.0 から登録済み）のみで、使わない表記「SWFW」は登録なし）

### U18. Amazon Aurora PostgreSQL / Aurora（PostgreSQL）、Aurora

- 出現: FW_G_BACKEND_02:234、08:25, 277、13:7, 25、27:79、28:9, 21、29:197、機能一覧 No.8, 13
- 理由: 同じ DB の製品名が揺れている。
- 正式表記: Amazon Aurora PostgreSQL（初出以降は Aurora PostgreSQLを許容）
- 使わない表記: Aurora（PostgreSQL）
- 区分: 製品名
- 判定: 登録する
- 結果: 未適用（用語集のレビューで除外。glossary.md 1.1 に登録なし）

### U19. デッドレターキュー（DLQ）

- 出現: FW_G_BACKEND_02:135, 229
- 理由: 略語と正式名称を登録する候補。
- 正式表記: デッドレターキュー（DLQ）
- 使わない表記:
- 区分: 技術用語
- 判定: 登録しない
- 結果: 未適用（判定: 登録しない）

### U20. AWS Emulator / Floci

- 出現: FW_G_BACKEND_02:154、14:350-378、29:187-190
- 理由: ローカルのエミュレータの製品名が文書ごとに異なり、正式名称も不明（指摘238）。
- 正式表記: AWS Emulator（正式名称を確認のうえ登録）
- 使わない表記: Floci（別の製品であれば別に登録する）
- 区分: 製品名
- 判定: 登録しない
- 結果: 未適用（判定: 登録しない）

### U21. 縮退対象文字

- 出現: FW_G_BACKEND_05:167, 218, 220, 222、18:13, 83, 195-234, 307
- 理由: 複数の文書で使う業務上の定義語。
- 正式表記: 縮退対象文字
- 使わない表記:
- 区分: 業務用語
- 判定: 登録しない
- 結果: 未適用（判定: 登録しない）

### U22. 重複実行制御 / 重複制御、重複チェック

- 出現: FW_G_BACKEND_03:162, 168（重複制御）, 295（重複チェック）、04:63
- 理由: 機能名（重複実行制御）と処理名（重複チェック）、略した「重複制御」が混在している。
- 正式表記: 重複実行制御（機能名）、重複チェック（処理名）
- 使わない表記: 重複制御
- 区分: 機能名
- 判定: 登録しない
- 結果: 未適用（判定: 登録しない）

### U23. 冪等性 / べき等性

- 出現: FW_G_BACKEND_28:136, 309, 316、03:164, 166、機能一覧 No.28
- 理由: 28 の文書内で揺れている（指摘233）。
- 正式表記: 冪等性
- 使わない表記: べき等性
- 区分: 技術用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U24. リトライ / 再試行

- 出現: FW_G_BACKEND_07:38, 40, 72、機能一覧 No.7
- 理由: 文書内で同じ概念に2つの語を使っている（指摘74）。
- 正式表記: リトライ
- 使わない表記: 再試行
- 区分: 技術用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U25. フィルタ / フィルター

- 出現: FW_G_BACKEND_09:354, 379
- 理由: 長音が揺れている（指摘107）。用語集の「サーバ」「エディタ」と同じ方針の候補。
- 正式表記: フィルタ
- 使わない表記: フィルター
- 区分: 技術用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U26. ドライバ / ドライバー

- 出現: FW_G_BACKEND_13:36, 37, 66, 67, 104, 120, 157, 170（ドライバ）、27:40, 79, 82（ドライバー）
- 理由: 文書間で揺れている（指摘226）。用語集の「サーバ」「エディタ」と同じ方針の候補。
- 正式表記: ドライバ
- 使わない表記: ドライバー
- 区分: 技術用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U27. ヘッダ / ヘッダー

- 出現: FW_G_BACKEND_15:123, 124, 211（ヘッダ）、17:111, 153, 197, 409, 568, 599（ヘッダー）、19:48, 62, 148, 193, 206、23:93 ほか（両方）
- 理由: 文書内でも文書間でも揺れている（指摘208）。
- 正式表記: ヘッダ
- 使わない表記: ヘッダー
- 区分: 技術用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U28. クレーム / Claim

- 出現: FW_G_BACKEND_23:7, 93〜98, 111, 177
- 理由: 同一文書内で揺れている（指摘208）。
- 正式表記: クレーム
- 使わない表記: Claim
- 区分: 技術用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U29. 元号コード / 年号コード

- 出現: FW_G_BACKEND_24:17, 36, 37, 40, 41, 44, 46, 114, 129, 130, 133, 134, 150, 172, 176
- 理由: 同一文書内で揺れている（指摘212）。
- 正式表記: 元号コード
- 使わない表記: 年号コード
- 区分: 業務用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U30. 検証 / バリデーション

- 出現: FW_G_BACKEND_21:7, 35, 112, 121, 143〜145
- 理由: XSD 検証について両方の語を使っている。
- 正式表記: 検証
- 使わない表記: バリデーション（型名 ValidErrors の説明を除く）
- 区分: 技術用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U31. ハッシュ値 / ハッシュコード

- 出現: FW_G_BACKEND_22:9
- 理由: 同じものを指す語の組。
- 正式表記: ハッシュ値
- 使わない表記: ハッシュコード
- 区分: 技術用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U32. kenpoapp-fw-go / appbase（SWFW のリポジトリ名・モジュールパス）

- 出現: FW_G_BACKEND_01:252, 299-303（appbase）、02:165、20:107、21:239、22:180、23:142 ほか多数（kenpoapp-fw-go）、名称付与基準.md「6. 被参照系リポジトリ規約」（appbase）
- 理由: 名称付与基準は SWFW（Go）のリポジトリ名を appbase とし、設計書の多くは kenpoapp-fw-go を使っている（指摘7、22）。
- 正式表記: 【TODO】kenpoapp-fw-go と appbase のどちらにするかを確定する
- 使わない表記:
- 区分: システム名
- 判定: 登録しない
- 結果: 未適用（判定: 登録しない）

### U33. NDJSON / Shift_JIS / libxml2 / go-xsd-validate / golang-jwt

- 出現: FW_G_BACKEND_19:22, 47、20:29, 37〜49、21:26, 297〜300、23:22, 121
- 理由: 製品名・形式名として使われていて、用語集に未登録。
- 正式表記: NDJSON、Shift_JIS、libxml2、go-xsd-validate、golang-jwt
- 使わない表記:
- 区分: 技術用語／製品名
- 判定: 登録しない
- 結果: 未適用（判定: 登録しない）

### U34. ユーザプール / ユーザープール

- 出現: FW_G_BACKEND_15:7, 11, 26, 53, 163, 173, 175（ユーザプール）、15:19, 27, 51, 122（ユーザープール）
- 理由: 同じ文書内で揺れている（指摘4）。登録済みの「ユーザ｜ユーザー」の派生語として登録するとよい。
- 正式表記: ユーザプール
- 使わない表記: ユーザープール
- 区分: 製品用語（Amazon Cognito）
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U35. オーソライザー / オーサライザー、Lambda Authorizer

- 出現: FW_G_BACKEND_15:19, 27, 51, 113, 122, 125, 128, 223, 233（オーサライザー）、23:11（Lambda Authorizer）、機能一覧 No.15, 23（オーソライザー）
- 理由: 同じ API Gateway Authorizer を設計書と機能一覧で別の表記で書いている（指摘205）。
- 正式表記: オーソライザー
- 使わない表記: オーサライザー
- 区分: 技術用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U36. システム基盤G / 基盤グループ、システム基盤開発者

- 出現: FW_G_BACKEND_15:26, 163, 232-234（基盤グループ）、27:24, 59, 120、30:236（システム基盤G）、13:299-303、16:16, 318（システム基盤開発者）
- 理由: 同じ組織（担当）を文書ごとに別の語で書いている。用語集の「システム基盤」に組織を指す語がない。
- 正式表記: 基盤グループ（組織）、基盤グループ開発者（担当者）
- 使わない表記: システム基盤G
- 区分: 業務用語（組織名）
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1。用語集のレビューで「基盤グループ｜システム基盤G」「AP基盤グループ」として登録）

### U37. 接続プール / コネクションプール

- 出現: FW_G_BACKEND_13:12, 154, 156-162, 171、機能一覧 No.13「コネクションプール」
- 理由: 同じ文書内と機能一覧で揺れている（指摘134）。
- 正式表記: コネクションプール
- 使わない表記: コネクションのプール、接続プール
- 区分: 技術用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U38. マルチパートアップロード / 分割アップロード

- 出現: FW_G_BACKEND_14:144, 145（分割アップロード）、14:209-354, 687（マルチパートアップロード）
- 理由: 同じ文書内で揺れている（指摘143）。
- 正式表記: マルチパートアップロード
- 使わない表記: 分割アップロード
- 区分: 技術用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U39. Amazon S3 / AWS S3

- 出現: FW_G_BACKEND_14:9（Amazon S3）、14:378（AWS S3）
- 理由: 製品名が揺れている（指摘143）。
- 正式表記: Amazon S3
- 使わない表記: AWS S3
- 区分: 製品名
- 判定: 登録する
- 結果: 未適用（用語集のレビューで除外。glossary.md 1.1 に登録なし）

### U40. Amazon RDS Proxy / RDS Proxy

- 出現: FW_G_BACKEND_13:7, 25, 72, 73, 168、機能一覧 No.13
- 理由: 正式な製品名と略称が混在している。初出の正式名称の規則を決めるために登録する。
- 正式表記: Amazon RDS Proxy
- 使わない表記:
- 区分: 製品名
- 判定: 登録する
- 結果: 未適用（用語集のレビューで除外。glossary.md 1.1 に登録なし）

### U41. Amazon SES / SES API v2

- 出現: FW_G_BACKEND_16:9, 29, 54, 106, 201
- 理由: API の版の表記が揺れている（SES V2 API、SES V2 クライアント、SES API V2）。
- 正式表記: Amazon SES、SES API v2
- 使わない表記: SES V2 API
- 区分: 製品名
- 判定: 登録する
- 結果: 未適用（用語集のレビューで除外。glossary.md 1.1 に登録なし）

### U42. ADOT Collector / OpenTelemetry Go SDK / Lambda Extension

- 出現: FW_G_BACKEND_13:38, 74, 105, 185, 303、27:18, 24, 33, 35, 64, 90, 120
- 理由: 複数の文書で使う製品名。「OpenTelemetry SDK」と「OpenTelemetry Go SDK」の揺れがある（27:18、27:90）。
- 正式表記: ADOT Collector、OpenTelemetry Go SDK、Lambda Extension
- 使わない表記: OpenTelemetry SDK（Go SDK を指す場合）
- 区分: 製品名
- 判定: 登録する
- 結果: 未適用（用語集のレビューで除外。glossary.md 1.1 に登録なし）

### U43. AWS SDK for Go v2 / aws-sdk-go-v2、AWS SDK

- 出現: FW_G_BACKEND_07:12, 14, 36, 40、12:23、14:27、15:9, 105, 150、16:54、機能一覧 No.14・16
- 理由: 製品名とモジュール名が混在している。
- 正式表記: AWS SDK for Go v2（文中）、github.com/aws/aws-sdk-go-v2（ライブラリ表）
- 使わない表記: aws-sdk-go-v2（パスを省略した形）
- 区分: 製品名
- 判定: 登録する
- 結果: 未適用（用語集のレビューで除外。glossary.md 1.1 に登録なし）

### U44. RDBAccessor / Accessor

- 出現: FW_G_BACKEND_08:64, 143, 214、13:57, 100, 113, 117
- 理由: 同じインタフェースを文書ごとに別の名前で書いている（指摘14）。
- 正式表記: RDBAccessor（要決定）
- 使わない表記: Accessor
- 区分: 機能名（型名）
- 判定: 登録しない
- 結果: 未適用（判定: 登録しない）

### U45. 保存済みテンプレート / 保存済テンプレート

- 出現: FW_G_BACKEND_16:41, 42, 48, 66, 69, 76, 94, 95, 211, 236
- 理由: 送り仮名の規則（「済」と「済み」）を決めるために登録する。
- 正式表記: 保存済みテンプレート（要判断）
- 使わない表記: 保存済テンプレート
- 区分: 技術用語
- 判定: 登録しない
- 結果: 未適用（判定: 登録しない）

### U46. 業務開発者 / 業務実装者

- 出現: FW_G_BACKEND_14:152, 165（業務開発者）、16:44（業務実装者）
- 理由: 同じ立場の人を別の語で書いている。
- 正式表記: 業務開発者
- 使わない表記: 業務実装者
- 区分: 業務用語
- 判定: 登録しない
- 結果: 未適用（判定: 登録しない）

### U47. メッセージ定義ファイル / メッセージファイル

- 出現: FW_G_BACKEND_10:16, 38, 164, 304、機能一覧 No.10、名称付与基準 No.37
- 理由: 機能一覧と名称付与基準は「メッセージ定義ファイル」、本書は「メッセージファイル」と書いている。
- 正式表記: メッセージ定義ファイル
- 使わない表記: メッセージファイル
- 区分: 技術用語
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1）

### U48. メッセージマッピングファイル / メッセージIDマッピングファイル

- 出現: FW_G_BACKEND_10:32, 40, 165, 174, 312、名称付与基準 No.38
- 理由: 名称付与基準と本書で名称が異なる。
- 正式表記: メッセージマッピングファイル
- 使わない表記: メッセージIDマッピングファイル
- 区分: 技術用語
- 判定: 登録する
- 結果: 未適用（一度登録したが、用語集のレビューで削除。glossary.md 1.1 に登録なし）

### U49. 内部メッセージID / 外部メッセージID

- 出現: FW_G_BACKEND_09:300, 310（内部MsgID、外部MsgID）、10:32, 137, 165
- 理由: メッセージ管理とロギングで使う重要な名称（JSON のキー名「内部MsgID」は別扱い）。
- 正式表記: 内部メッセージID、外部メッセージID
- 使わない表記:
- 区分: ID
- 判定: 登録しない
- 結果: 未適用（判定: 登録しない）

### U50. AWS Secrets Manager / SecretManager

- 出現: FW_G_BACKEND_11:16, 26, 186、機能一覧 No.11
- 理由: 製品名が揺れている（SecretManager は誤記。指摘120）。
- 正式表記: Secrets Manager（初出は AWS Secrets Manager）
- 使わない表記: SecretManager
- 区分: 製品名
- 判定: 登録する
- 結果: 適用済（glossary.md 1.1。用語集のレビューで「Secrets Manager｜SecretManager」として登録）

### U51. AWS AppConfig Agent Lambda Extension / AppConfig Lambda Extension

- 出現: FW_G_BACKEND_11:25, 26, 27, 260、機能一覧 No.11
- 理由: 機能一覧と本書で製品名が異なる。
- 正式表記: AWS AppConfig Agent Lambda Extension
- 使わない表記: AppConfig Lambda Extension
- 区分: 製品名
- 判定: 登録する
- 結果: 未適用（用語集のレビューで除外。glossary.md 1.1 に登録なし）

### U52. その他の登録候補（ディレード処理AP、補償トランザクション、監視ログ・業務ログ・監査ログ、Amazon CloudWatch Logs、処理結合テスト、期待値データ、プレフィックス、TraceID、暗号方式）

- 出現: FW_G_BACKEND_12:7、02（ディレード処理AP）、08:199, 240, 248-250, 521（補償トランザクション）、09:13-19, 159, 298, 369（監視ログ等／運用ログ、業務監査ログ）、09:149, 354, 643（CloudWatch Logs）、29:7, 13, 152-156（処理結合テスト／処理テスト）、29:116-178（期待値データ／正解データ）、29:154-169（プレフィックス／prefix、接頭辞）、27:11, 98、09:340（TraceID／トレースID）、30:9-48（暗号方式／暗号化方式）
- 理由: 文書内で揺れている語、または複数文書で使う中心的な語。必要なものだけ個別に登録する。
- 正式表記: 処理結合テスト、期待値データ、プレフィックス、TraceID、暗号方式
- 使わない表記: 処理テスト、正解データ、prefix・接頭辞、トレースID、暗号化方式
- 区分: 業務用語／技術用語
- 判定: 登録する
- 結果: 一部適用済（glossary.md 1.1 に「処理結合テスト」「期待値データ」「プレフィックス」「暗号方式」を登録。「TraceID｜トレースID」は用語集のレビューで除外）

---

## 適用結果

- 適用日時: 2026-12-10 09:56:38（FW_G_BACKEND_04 の分のみ。指摘1・2・3・5・6・8・21・35・37・38・39・40・41・42・45・48・63・151 の FW_G_BACKEND_04 の分を対象とした）
- 適用日時: 2026-12-10 10:16:27（FW_G_BACKEND_21 の分のみ。指摘1・2・3・16・19・115・190〜198 の FW_G_BACKEND_21 の分を対象とした。あわせて、指摘の対象外だった「バリデーション」3か所を、用語集 1.1 に従い「検証」に直した）
- 適用日時: 2026-12-10 10:41:05（FW_G_BACKEND_22 の分のみ。指摘1・2・3・5・200・201・202 の FW_G_BACKEND_22 の分を対象とした。指摘10は「修正不要」、指摘199は「修正しない」のため対象外。あわせて、指摘の対象外だった次の箇所を直した。用語集 1.1 に従い「ハッシュ値（ハッシュコード）」を「ハッシュ値」、使用例のコメント「業務処理」を「ビジネスロジック」にした。コンポーネント一覧 No.1 の説明を FW_G_BACKEND_21 に合わせた。また、指摘6の対象の一覧に漏れていた「本サービス」を「本機能」にした）
- 適用日時: 2026-12-10 10:52:51（FW_G_BACKEND_23 の分のみ。指摘1・2・17・194・203〜209 の FW_G_BACKEND_23 の分を対象とした。指摘2は対象の一覧に FW_G_BACKEND_23 がないが、利用者の指示で適用した（API仕様を API ごとの H4・H5 に分け、実現方式の「JWTの取得とパース」は処理ロジックに移した）。指摘203は、GetClaimItem を追加せず `claims["iss"].(string)` に置き換える案を採った。指摘206のエラー時の挙動の表は、参考実装のエラー条件に合わせて書いた。あわせて、指摘の対象外だった次の箇所を直した。用語集 1.1 に従い「戻値」を「戻り値」、使用例のコメント「業務処理」を「ビジネスロジック」にした。コンポーネント一覧 No.1 の説明を FW_G_BACKEND_21 に合わせた。指摘6の対象の一覧に漏れていた「本サービス」を「本機能」にした）
- 適用日時: 2026-12-10 11:06:52（FW_G_BACKEND_24 の分のみ。指摘1・2・3・210〜215 の FW_G_BACKEND_24 の分を対象とした。指摘213は、指摘2でAPI仕様をAPIごとのH4・H5に分けたため、表に行を足す代わりに各APIの入力情報・出力情報で引数と戻り値を記載した。指摘210の修正方針の「グレゴリオ暦の採用日以前は変換できない旨」は、前提条件、元号の定義、各APIの例外に記載した。あわせて、指摘の対象外だった次の箇所を直した。用語集 1.1 に従い「戻値」を「戻り値」にし、「年号コード」を「元号コード」に統一した（指摘212の対象外の箇所を含む）。コンポーネント一覧 No.1 の説明を FW_G_BACKEND_21 に合わせた。指摘6の対象の一覧に漏れていた「本サービス」を「本機能」にした）
- 適用日時: 2026-12-10 11:20:34（FW_G_BACKEND_25 の分のみ。指摘1・2・3・6・20・217・218 の FW_G_BACKEND_25 の分を対象とした。指摘20は対象の一覧に 25 などが漏れていたため、利用者の指示で対象に追加して適用した。指摘216は「修正しない」のため対象外。指摘217は、指摘2でAPI仕様をAPIごとのH4・H5に分けたため、各APIの入力情報・出力情報で記載した。あわせて、指摘の対象外だった次の箇所を直した。利用例のコメント「業務処理」を「ビジネスロジックの実行」にした（用語集 1.1）。コンポーネント一覧 No.1 の説明を FW_G_BACKEND_21 に合わせた）
- 適用日時: 2026-12-10 11:39:47（FW_G_BACKEND_26 の分のみ。指摘1・2・3・5・6・20・219〜222 の FW_G_BACKEND_26 の分を対象とした。元の「テスト用時刻の動作」は実現方式の下の H4 にした。あわせて、指摘の対象外だった次の箇所を直した。コンポーネント一覧 No.1 の説明を FW_G_BACKEND_21 に合わせた）
- 適用日時: 2026-12-10 11:51:11（FW_G_BACKEND_27 の分のみ。指摘1・18・20・223〜226 の FW_G_BACKEND_27 の分を対象とした。指摘2は対象に 27 がなく、27 は独自のAPIを提供しないため対象外。指摘223の FW_G_BACKEND_09 の分（ログフォーマットへの項目の追加）は未実施。あわせて、指摘の対象外だった次の箇所を直した。用語集 1.1 に従い「ヘッダー」を「ヘッダ」、「伝搬」を「伝播」、「システム基盤G」を「基盤グループ」、利用例の「業務処理」を「ビジネスロジック」にした。「利用するDBテーブル」の「なし。」は、雛形に従い本文を空欄にした）
- 適用日時: 2026-12-10 11:58:59（FW_G_BACKEND_28 の分のみ。指摘1・2・3・5・6・11・20・66・227〜234 の FW_G_BACKEND_28 の分を対象とした。指摘37は「修正しない」のため対象外。指摘66は 28:247 の分を適用し、利用者の指示でログのレベルの書き方（「情報」「警告」「エラー」→「INFO」「WARN」「ERROR」）も 28 に適用した。FW_G_BACKEND_06 の分は未実施。あわせて、指摘の対象外だった次の箇所を直した。用語集 1.1 に従い「業務処理」を、Controller を指す箇所は「コントローラ」、それ以外は「ビジネスロジック」にした。「再試行」を「リトライ」、「当機能」を「本機能」にした。コンポーネント一覧 No.1 の説明を FW_G_BACKEND_21 に合わせた）
- 適用日時: 2026-12-10 13:06:38（FW_G_BACKEND_29 の分のみ。指摘1・2・6・20・57・235〜243・251 の FW_G_BACKEND_29 の分を対象とした。指摘235の生成関数の戻り値の型（S3TestUtil、SqsTestUtil、api.ErrorResponses）と、テスト支援が失敗時にtestifyでテストを失敗させる扱いは、参考実装に合わせて書いた。AuroraTestUtil は参考実装にないため、他の生成関数にならった名前とした。エラーレスポンス生成の5つのメソッドは、引数以外が共通のため1つのH4にまとめた。あわせて、指摘の対象外だった次の箇所を直した。コンポーネント一覧 No.1 の説明を FW_G_BACKEND_21 に合わせた。図に標準ライブラリ（testing、net/http/httptest）を追加した（指摘239で利用ライブラリに追加したため）。「利用するDBテーブル」は雛形に従い本文を空欄にした）
- 適用日時: 2026-12-10 13:26:44（FW_G_BACKEND_30 の分のみ。指摘1・2・3・5・6・20・244・246〜248 の FW_G_BACKEND_30 の分を対象とした。指摘245は「修正しない」のため対象外。元の「暗号化・復号の処理」は実現方式の下の H4 にし、Encrypt・Decryptの処理ロジックから参照する形にした。指摘247は、関連箇所（前提条件、API一覧）の暗号方式を指す「形式」も「暗号方式」「方式」にした（暗号文の形式を指す箇所は残した）。あわせて、指摘の対象外だった次の箇所を直した。用語集 1.1 に従い「システム基盤G」を「基盤グループ」にした。コンポーネント一覧 No.1 の説明を FW_G_BACKEND_21 に合わせた。「利用するDBテーブル」の「なし。」は雛形に従い本文を空欄にした）
- 適用日時: 2026-12-10 14:00:49（FW_G_BACKEND_01〜03、05〜20 の分。ブランチ feature/apinfra/design-FW_G_BACKEND_bulkcorrect で適用した。FW_G_BACKEND_04 と 21〜30 は、それぞれのブランチで適用済みのため対象外。各指摘の結果欄に文書ごとの結果を書いた。あわせて、指摘の対象外だった次の箇所を直した。用語集 1.1 の「使わない表記」を正式表記にした（Controller を指す「業務処理」は「コントローラ」にした）。コンポーネント一覧 No.1 の説明を FW_G_BACKEND_21 に合わせた。「利用するDBテーブル」は、使わない場合は雛形に従い本文を空欄にした。各文書の日本語を見直した）
- 適用日時: 2026-12-10 14:21:12（FW_G_BACKEND_01〜03、05〜20 の追加修正。利用者の指示で次を直した。09・17 の運用ログのキーをcamelCaseに統一した（指摘106）。11 の構造体タグを mapstructure にした（指摘122）。12・14 のローカル実行時のみ使うプロパティの取得元を「設定ファイル」にした（11 のとおりローカル実行ではAppConfigを使わないため）。14 に参考実装の公開関数を追加した（指摘141）。20 にコンポーネント図と一覧を追加した）
- 適用日時: 2026-12-10 15:07:56（指摘91・102・137・138 の残りを適用した。09：MaskForStruct・MaskForMap のAPI仕様と所要時間の単位（ナノ秒）。13：RDBAccessor の生成・取得の利用例。14：排他オプションの型（ConditionOption）と生成関数）
- 適用日時: 2026-12-10 15:44:11（指摘21の残り。feature/design-FW_G_BACKEND_base で 01〜03 のファイル名を変更し（4ed0e5b）、12ブランチにマージした。リンクと本文の機能名は bulkcorrect（f4f41ab）、04（74cad61）、28（5233653）で揃えた）
- 用語集への登録: 今回は対象外
- 用語集への登録日時: 2026-12-07 13:26:20（用語候補のみ。glossary.md を 1.1 に改版）
- 用語候補の結果の更新: 2026-12-10（用語集のレビューを経て main にマージされた glossary.md 1.1 に合わせて、各用語候補の「結果」欄を最終結果に直した）

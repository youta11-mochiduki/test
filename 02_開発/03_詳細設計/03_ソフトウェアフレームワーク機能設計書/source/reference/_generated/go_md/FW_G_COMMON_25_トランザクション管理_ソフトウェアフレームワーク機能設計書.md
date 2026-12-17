# ソフトウェアフレームワーク機能設計書（FW_G_COMMON_25：トランザクション管理）

## 機能概要

### 概要

DBトランザクションの整合性を確保する機能を提供する。

### 前提条件

前提条件を以下に示す。

なし。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 2 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### コンポーネント

#### コンポーネント図

コンポーネントの相関図を以下に示す。

![](images/transaction_component.png)

transaction（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | ビジネスロジック。 |
| 2 | TransactionalDBTemplate | トランザクション管理用のDBアクセス制御のテンプレートのインターフェイス。 |
| 3 | TransactionalDBAccessor | トランザクション管理用のDBアクセス制御のインターフェイス。 |
| 4 | DelayedTemplate | トランザクション管理用のディレード送信機能のテンプレートのインターフェイス。 |
| 5 | TransactionalDelayedAccessor | トランザクション管理用のディレード送信機能のインターフェイス。 |
| 6 | MassageManager | トランザクション管理用のSQSメッセージIDテーブルのCRUDのインターフェイス。 |
| 7 | TransactionalS3Accessor | トランザクション管理用のオブジェクトストレージ制御のインターフェイス。 |
| 8 | Transaction | トランザクション管理のインターフェイス。 |
| 9 | TransactionManager | トランザクション管理のサービス実行のインターフェイス。 |
| 10 | QueueMessageId | SQSメッセージIDテーブルのリポジトリのインターフェイス。 |
| 11 | Accessor | DBアクセス制御のインターフェイス。 |
| 12 | S3Accessor | オブジェクトストレージ制御のインターフェイス。 |
| 13 | Logger | ロギングのインターフェイス。 |
| 14 | MessageSource | メッセージ管理のインターフェイス。 |
| 15 | appConfigConfig | リソースや環境設定の設定をする。 |
| 16 | Delayed | ソフトウェアフレームワーク機能の「ディレード送信」機能のインターフェイス。 |
| 17 | domain | 実行する業務処理を定義する。 |
| 18 | Uuid | uuidを取得する。 |
| 19 | commoncontext | コンテキストの取得や設定をする。 |
| 20 | input | DynamoDBの入力情報を管理する。 |
| 21 | tables | DynamoDBのテーブル情報を管理する。 |
| 22 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 23 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

## 機能詳細

### API仕様

#### DynamoDBトランザクションのAPI仕様

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | CreateOneWithTransaction | 1レコードを登録する処理を実装するためのインターフェイス（トランザクション）。 | 引数 | tables.DynamoDBTableName | 対象テーブル名 | - |
| 1 | CreateOneWithTransaction | 1レコードを登録する処理を実装するためのインターフェイス（トランザクション）。 | 引数 | any | 作成対象のデータ | - |
| 1 | CreateOneWithTransaction | 1レコードを登録する処理を実装するためのインターフェイス（トランザクション）。 | 戻値 | error | エラーオブジェクト | エラーの場合システムエラーとしてハンドリングすること。 |
| 2 | UpdateOneWithTransaction | 対象テーブルの1レコードをプライマリキーを指定して更新する。 | 引数 | tables.DynamoDBTableName | 対象テーブル名 | - |
| 2 | UpdateOneWithTransaction | 対象テーブルの1レコードをプライマリキーを指定して更新する。 | 引数 | queryinput.UpdateInput | プライマリキーの完全一致による1件更新用インプット構造体 | - |
| 2 | UpdateOneWithTransaction | 対象テーブルの1レコードをプライマリキーを指定して更新する。 | 戻値 | error | エラーオブジェクト | エラーの場合システムエラーとしてハンドリングすること。 |
| 3 | DeleteOneWithTransaction | 対象テーブルの1レコードをプライマリキーを指定して削除する。 | 引数 | tables.DynamoDBTableName | 対象テーブル名 | - |
| 3 | DeleteOneWithTransaction | 対象テーブルの1レコードをプライマリキーを指定して削除する。 | 引数 | queryinput.DeleteInput | プライマリキーの完全一致による削除用インプット構造体 | - |
| 3 | DeleteOneWithTransaction | 対象テーブルの1レコードをプライマリキーを指定して削除する。 | 戻値 | error | エラーオブジェクト | エラーの場合システムエラーとしてハンドリングすること。 |

#### SQSトランザクションのAPI仕様

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | SendToStandardQueue | 標準キューへのディレード送信処理を行う。 | 引数 | string | キュー名 | - |
| 1 | SendToStandardQueue | 標準キューへのディレード送信処理を行う。 | 引数 | any | メッセージ | - |
| 1 | SendToStandardQueue | 標準キューへのディレード送信処理を行う。 | 戻値 | error | エラーオブジェクト | エラーの場合システムエラーとしてハンドリングすること。 |
| 2 | SendToFIFOQueue | FIFOキューへのディレード送信処理を行う。 | 引数 | string | キュー名 | - |
| 2 | SendToFIFOQueue | FIFOキューへのディレード送信処理を行う。 | 引数 | any | メッセージ | - |
| 2 | SendToFIFOQueue | FIFOキューへのディレード送信処理を行う。 | 引数 | string | メッセージグループID | - |
| 2 | SendToFIFOQueue | FIFOキューへのディレード送信処理を行う。 | 戻値 | error | エラーオブジェクト | エラーの場合システムエラーとしてハンドリングすること。 |
| 3 | SendToFIFOQueueWithDedupId | FIFOキューへのディレード送信処理を行う（メッセージ重複排除IDをランダムに追加する）。 | 引数 | string | キュー名 | - |
| 3 | SendToFIFOQueueWithDedupId | FIFOキューへのディレード送信処理を行う（メッセージ重複排除IDをランダムに追加する）。 | 引数 | any | メッセージ | - |
| 3 | SendToFIFOQueueWithDedupId | FIFOキューへのディレード送信処理を行う（メッセージ重複排除IDをランダムに追加する）。 | 引数 | string | メッセージグループID | - |
| 3 | SendToFIFOQueueWithDedupId | FIFOキューへのディレード送信処理を行う（メッセージ重複排除IDをランダムに追加する）。 | 戻値 | error | エラーオブジェクト | エラーの場合システムエラーとしてハンドリングすること。 |

#### S3トランザクションのAPI仕様

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | UploadCompensatingTransaction | 指定されたS3バケットのパスに\[\]byte形式でデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | S3バケット名 | - |
| 1 | UploadCompensatingTransaction | 指定されたS3バケットのパスに\[\]byte形式でデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | ファイル名を含むアップロード先のパス | - |
| 1 | UploadCompensatingTransaction | 指定されたS3バケットのパスに\[\]byte形式でデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | \[\]byte | コンテント | - |
| 1 | UploadCompensatingTransaction | 指定されたS3バケットのパスに\[\]byte形式でデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 戻値 | error | エラーオブジェクト | エラーの場合システムエラーとしてハンドリングすること。 |
| 2 | UploadFileCompensatingTransaction | 指定されたS3バケットのパスにファイルをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | S3バケット名 | - |
| 2 | UploadFileCompensatingTransaction | 指定されたS3バケットのパスにファイルをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | ファイル名を含むアップロード先のパス | - |
| 2 | UploadFileCompensatingTransaction | 指定されたS3バケットのパスにファイルをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | アップロードするファイルのパス | - |
| 2 | UploadFileCompensatingTransaction | 指定されたS3バケットのパスにファイルをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 戻値 | error | エラーオブジェクト | エラーの場合システムエラーとしてハンドリングすること。 |
| 3 | UploadFromReaderCompensatingTransaction | 指定されたS3バケットのパスにリーダーからデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | S3バケット名 | - |
| 3 | UploadFromReaderCompensatingTransaction | 指定されたS3バケットのパスにリーダーからデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | ファイル名を含むアップロード先のパス | - |
| 3 | UploadFromReaderCompensatingTransaction | 指定されたS3バケットのパスにリーダーからデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | io.Reader | アップロードしたいデータが含まれるReader | - |
| 3 | UploadFromReaderCompensatingTransaction | 指定されたS3バケットのパスにリーダーからデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 戻値 | error | エラーオブジェクト | エラーの場合システムエラーとしてハンドリングすること。 |
| 4 | UploadStringCompensatingTransaction | 指定されたS3バケットのパスに文字列データをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | S3バケット名 | - |
| 4 | UploadStringCompensatingTransaction | 指定されたS3バケットのパスに文字列データをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | ファイル名を含むアップロード先のパス | - |
| 4 | UploadStringCompensatingTransaction | 指定されたS3バケットのパスに文字列データをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | コンテント | - |
| 4 | UploadStringCompensatingTransaction | 指定されたS3バケットのパスに文字列データをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 戻値 | error | エラーオブジェクト | エラーの場合システムエラーとしてハンドリングすること。 |
| 5 | UploadStringWithOwnerFullControlCompensatingTransaction | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットにstring形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | S3バケット名 | - |
| 5 | UploadStringWithOwnerFullControlCompensatingTransaction | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットにstring形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | ファイル名を含むアップロード先のパス | - |
| 5 | UploadStringWithOwnerFullControlCompensatingTransaction | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットにstring形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | コンテント | - |
| 5 | UploadStringWithOwnerFullControlCompensatingTransaction | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットにstring形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 戻値 | error | エラーオブジェクト | エラーの場合システムエラーとしてハンドリングすること。 |
| 6 | UploadWithOwnerFullControlCompensatingTransaction | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットに\[\]byte形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | S3バケット名 | - |
| 6 | UploadWithOwnerFullControlCompensatingTransaction | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットに\[\]byte形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | ファイル名を含むアップロード先のパス | - |
| 6 | UploadWithOwnerFullControlCompensatingTransaction | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットに\[\]byte形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | \[\]byte | コンテント | - |
| 6 | UploadWithOwnerFullControlCompensatingTransaction | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットに\[\]byte形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 戻値 | error | エラーオブジェクト | エラーの場合システムエラーとしてハンドリングすること。 |

#### トランザクション管理のAPI仕様

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | ExecuteTransaction | トランザクションを開始し、業務処理を呼び出す。業務処理終了後トランザクションをコミットする。 | 引数 | domain.ServiceFunc | 業務処理 | - |
| 1 | ExecuteTransaction | トランザクションを開始し、業務処理を呼び出す。業務処理終了後トランザクションをコミットする。 | 戻値 | any | 業務処理結果 | - |
| 1 | ExecuteTransaction | トランザクションを開始し、業務処理を呼び出す。業務処理終了後トランザクションをコミットする。 | 戻値 | error | エラーオブジェクト | - |

#### トランザクションエラー判定のAPI仕様

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | IsTransactionConditionalCheckFailed | トランザクション処理で発生したエラーの原因が条件不成立（ConditionalCheckFailed）であるかどうかを判定する。 | 引数 | error | エラーオブジェクト | - |
| 1 | IsTransactionConditionalCheckFailed | トランザクション処理で発生したエラーの原因が条件不成立（ConditionalCheckFailed）であるかどうかを判定する。 | 戻り値 | bool | エラー原因の判定結果 | - |
| 2 | IsTransactionConflict | 発生したエラーの原因がトランザクションの競合（TransactionConflict）であるかどうかを判定する。 | 引数 | error | エラーオブジェクト | - |
| 2 | IsTransactionConflict | 発生したエラーの原因がトランザクションの競合（TransactionConflict）であるかどうかを判定する。 | 戻り値 | bool | エラー原因の判定結果 | - |
| 3 | IsTransactionConflictOrTransactionConditionalCheckFailed | 発生したエラーの原因がトランザクションの競合（TransactionConflict）または条件不成立（ConditionalCheckFailed）であるかどうか判定する。 | 引数 | error | エラーオブジェクト | - |
| 3 | IsTransactionConflictOrTransactionConditionalCheckFailed | 発生したエラーの原因がトランザクションの競合（TransactionConflict）または条件不成立（ConditionalCheckFailed）であるかどうか判定する。 | 戻り値 | bool | エラー原因の判定結果 |  |

### プロパティ

本機能で使用するプロパティを以下に示す。

| No | キー（論理名） | キー（物理名） | 概要 | デフォルト値 |
| --- | --- | --- | --- | --- |
| 1 | 削除時間（TTL） | Y00_DYNAMODBCONFIG_TTLDURATION | メッセージの削除時間（時間）。 | 96 |

### トランザクション

ソフトウェアフレームワーク機能の「トランザクション」機能は、プロデューサとコンシューマが協調して実現している。  
DynamoDBとSQSは同時にコミットできないため、SQSにメッセージが送信され、DynamoDBのコミットに失敗した場合、メッセージが存在するがDynamoDBのデータが存在しない状態となる。そのまま処理した場合、データ不整合となるためコンシューマ側でメッセージを処理しないようにする必要がある。  
具体的なロジックは以下となる。  
プロデューサ側は、メモリにメッセージを蓄積し、ビジネスロジック終了後にソフトウェアフレームワークのハンドラにてメモリに蓄積したメッセージを送信する。  
メッセージの送信後、DynamoDBにメタ情報を登録する。  
コンシューマ側は、受信したメッセージのメタ情報を元にプロデューサ側でDynamoDBに登録したデータを検索し、比較、検証する。  
検証によりメッセージの送信とDynamoDBのデータ登録の正常性を確認する。  
これによりトランザクションの正当性を担保する。  
また、S3に対しては業務処理内でアップロードしたデータを削除する補償トランザクションの機能を提供する。  
補償トランザクションは、業務処理が異常終了した場合、もしくはトランザクションのコミット処理でエラーが発生した場合に実行される。  
削除したいデータは、業務ごとに異なるため、補償トランザクションでの削除対象となるデータのアップロードを補償トランザクション用の関数を用いて登録する。

#### プロデューサのシーケンス

プロデューサのシーケンス図を以下に示す。

![](images/sqs_prd_sequence.png)

| 項番 | 操作 | 説明 |
| --- | --- | --- |
| （1） | トランザクション追加（DB） | DynamoDBへ登録するデータをメモリに蓄積する。トランザクションアイテムの上限は `DynamoDBに登録するデータ数` `+` `SQSのキューに送信するメッセージの数` が100件以内であること。 |
| （2） | トランザクション追加（SQS） | SQSのキューに送信するメッセージをメモリに蓄積する。トランザクションアイテムの上限は `DynamoDBに登録するデータ数` `+` `SQSのキューに送信するメッセージの数` が100件以内であること。 |
| （3） | データ登録（S3） | S3にデータを登録し、登録したデータを補償トランザクションアイテムに蓄積する。 |
| （4） | メッセージ送信 | メモリに蓄積されたメッセージをキューに送信する。メッセージの送信は業務処理が正常終了した場合に送信される。<br>DynamoDBの結果整合性の観点から数秒遅延させる必要があるため遅延時間を設定する。※1<br>メッセージ送信時に設定した遅延時間分、コンシューマへの配信に遅延がある。 |
| （5） | トランザクション追加（DB） | （4）で送信したメッセージに紐づくメッセージID、削除時間をメタ情報としてDynamoDBのSQSメッセージIDテーブルに登録するため、DynamoDBのトランザクションに追加する。 |
| （6） | データ登録（SDK） | メモリに蓄積されたトランザクションアイテムをDynamoDBに登録する。データの登録は業務処理が正常終了かつキューへのメッセージ送信が正常終了している場合に実行される。 |
| （7） | トランザクション追加（DB） | （4）で送信したメッセージに紐づくメッセージID、削除時間、（6）のデータ登録に失敗しロールバックしたことのメッセージステータスをDynamoDBのSQSメッセージIDテーブルに登録するため、DynamoDBのトランザクションに追加する。 |
| （8） | データ登録（SDK） | メモリに蓄積されたトランザクションアイテムをDynamoDBに登録する。データの登録は業務処理が正常終了かつ、キューへのメッセージ送信が正常終了しているかつ、DynamoDBのデータ登録が異常終了している場合に実行される。 |
| （9） | データ削除（SDK） | メモリに蓄積された補償トランザクションアイテムを元にS3のデータを削除する。データの削除は業務処理が異常終了、もしくはトランザクションのコミット処理でエラーが発生した場合に実行される。 |

※1：遅延時間のAppConfig設定イメージを以下に示す。

| No | キー（論理名） | キー（物理名） | 概要 | デフォルト値 |
| --- | --- | --- | --- | --- |
| 1 | メッセージ遅延時間 | Y00_SQSCONFIG_DELAYSECONDS | メッセージの配信遅延時間。 | 3 |

#### コンシューマのシーケンス

コンシューマのシーケンス図を以下に示す。

![](images/sqs_cs_sequence.png)

| 項番 | 操作 | 説明 |
| --- | --- | --- |
| （1） | メッセージ受信 | SQSを監視するLambdaから実行される。 |
| （2） | メッセージID取得 | プロデューサ側でSQSメッセージIDテーブルに登録されたメッセージIDを取得する。 |
| （3） | エラー処理 | 以下の場合に発生する。<br>・ （2）でメッセージIDを取得できなかった場合。※1<br>・ （2）で取得したメッセージIDと紐づくメッセージのメッセージステータスが完了の場合。※2<br>・ （2）で取得したメッセージIDと紐づくメッセージのメッセージステータスがロールバックの場合。※3 |
| （4） | 業務処理呼出 | 業務処理を呼び出す。 |
| （5） | トランザクションアイテム追加（SQS） | SQSのキューに送信するメッセージをメモリに蓄積する。トランザクションアイテムの上限は `DynamoDBに登録するデータ数` `+` `SQSのキューに送信するメッセージの数` `+` `メッセージジステータス（1件）` が100件以内であること。 |
| （6） | トランザクションアイテム追加（DB） | DynamoDBの更新を行うデータをメモリに蓄積する。トランザクションアイテムの上限は `DynamoDBに登録するデータ数` `+` `SQSのキューに送信するメッセージの数` `+` `メッセージステータス（1件）` が100件以内であること。 |
| （7） | データ登録（S3） | S3にデータを登録し、登録したデータを補償トランザクションアイテムに蓄積する。 |
| （8） | トランザクションアイテム追加（メッセージステータス） | SQSメッセージIDテーブルに登録するメッセージステータスをトランザクションアイテムに追加する。メッセージステータスは標準キュー、FIFOキューいずれの場合も登録する。登録したデータは（3）で処理済みのデータを再度受信していないかを確認するために用いられる。 |
| （9） | データ登録（SDK） | 業務処理が正常終了した場合トランザクションアイテムに蓄積されたデータをDynamoDBに登録する。 |
| （10） | データ削除（SDK） | メモリに蓄積された補償トランザクションアイテムを元にS3のデータを削除する。データの削除は業務処理が異常終了、もしくはトランザクションのコミット処理でエラーが発生した場合に実行される。 |

※1：メッセージIDが取得できなかった場合、エラーと見なすが、メッセージが複数件受信されることを考慮し、後続のメッセージの処理を継続する。  
※2：メッセージが処理されていた場合は成功として返すため正常終了する。  
※3：メッセージステータスがロールバックの場合、プロデューサ側でDynamoDBのトランザクションに失敗しているため、メッセージの処理ができない状態であることから、正常終了として返しメッセージを破棄する。

#### SQSメッセージIDテーブルのCRUD

SQSメッセージIDテーブルの状態遷移を以下に示す。

| 操作 | 説明 |
| --- | --- |
| Create | キューへのメッセージ送信後にDynamoDBへのトランザクションにて「キュー名_メッセージID」、「削除時間（TTL）」及び「メッセージステータス」を登録する。 |
| Read | コンシューマにて受信したメッセージのキュー名、メッセージIDに紐づくデータが登録されているかを確認する。 |
| Update | コンシューマの業務処理終了後に「メッセージステータス」を登録する。登録したデータは業務処理呼出の前にテーブルにデータが登録されていないかを確認するために用いられる。 |
| Delete | 削除時間（TTL）の期限が切れたデータは自動で削除される。削除時間（TTL）は現在時刻からAppConfigに設定された時間後で設定される。<br>デフォルト値は4日（96時間）後。 |

AppConfig設定イメージを以下に示す。

| No | キー（論理名） | キー（物理名） | 概要 | デフォルト値 |
| --- | --- | --- | --- | --- |
| 1 | 削除時間（TTL） | Y00_DYNAMODBCONFIG_TTLDURATION | メッセージの削除時間。 | 96 |

## 使用例

使用例を以下に示す。

- コントローラ

```golang
// インポート（1）
import (
    "gitlab.ere.cicd.local/architecture-team/example.git/internal/app/service"
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/logging"
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/transaction"

)

type ExampleServiceInput struct {
    exampleId string
}

func New(log logging.Logger,
    transactionManager transaction.TransactionManager,
    service service.SampleService) SampleController {
    return &sampleControllerImpl{log: log, transactionManager: transactionManager, service: service}
}

type sampleControllerImpl struct {
    log                logging.Logger
    transactionManager transaction.TransactionManager
    service            service.SampleService
}

// 関数呼び出し（2）
func (c *sampleControllerImpl) Example(input any) (any, error) {
    // omitted
    serviceInput, ok := input.(ExampleServiceInput)
    if !ok {
        // omitted
    }

    // トランザクションの実行（3）
    return c.transactionManager.ExecuteTransaction(func() (any, error) {
        return c.service.Example(serviceInput.exampleId)
    })
}
```

- （1） インポートするパッケージ。
- （2） 関数呼び出し。
- （3） トランザクションの実行。<br>ExecuteTransaction関数を呼び出し、業務処理を実行する。<br>業務処理が正常終了した場合、トランザクションをコミットする。<br>業務処理が異常終了した場合、トランザクションをロールバックする。

- ビジネスロジック

```golang
// インポート（1）
import (
    "gitlab.ere.cicd.local/architecture-team/apigw-lambda-template.git/internal/pkg/transaction"
)

type sampleService struct {
    exampleId string
}

func New(log logging.Logger,
    transactionManager transaction.TransactionManager,
    service service.SampleService) SampleController {
    return &sampleControllerImpl{log: log, transactionManager: transactionManager, service: service}
}

type sampleServiceImpl struct {
    log                logging.Logger
    transactionManager transaction.TransactionManager
    service            service.SampleService
    transactionManagerDBTemplate      transaction.TransactionalDBTemplate
    transactionManagerDelayedTemplate delayed.DelayedTemplate
    transactionManagerS3Accessor      transaction.TransactionalS3Accessor
}

// 関数呼び出し（2）
func (s *sampleServiceImpl) Execute(input any) (any, error) {
    // omitted
    
    // トランザクションアイテム追加（DB）（3）
    e := s.transactionManagerDBTemplate.CreateOneWithTransaction(tableName, data) 
    if e != nil {
        // omitted
    }

    // トランザクションアイテム追加（SQS）（4）
    e = s.transactionManagerDelayedTemplate.SendToStandardQueue(queueName, message)
    if e != nil {
        // omitted
    }

    // データ登録（補償トランザクション）（5）
    e = s.transactionManagerS3Accessor.UploadCompensatingTransaction(bucketName, keyPath, content)
    if e != nil {
        // omitted
    }

    // omitted

    return ok, nil
}
```

- （1） インポートするパッケージ。
- （2） 関数呼び出し。
- （3） トランザクションアイテム追加（DB）。
- （4） トランザクションアイテム追加（SQS）。
- （5） データ登録（補償トランザクション）。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

### インターフェイスの変更に伴う影響について

本サービスはプロデューサとコンシューマで協調し処理を実現している。  
そのため、インターフェイスに変更があった際にプロデューサ側とコンシューマ側でバージョンが異なる場合、異常終了する可能性がある。

### トランザクションの制約について

SQSに送信したメッセージとDynamoDBに登録したデータの整合性の観点から、SQSに送信したメッセージのメッセージIDをDynamoDBのトランザクション機能を用いて登録する。  
そのためDynamoDBのトランザクション機能での制約に加えて、システム特有の制約が存在する。  
制約を以下に示す。

- 「DBに登録するデータ件数」 + 「キューに送信するメッセージ件数」 ≦ 100

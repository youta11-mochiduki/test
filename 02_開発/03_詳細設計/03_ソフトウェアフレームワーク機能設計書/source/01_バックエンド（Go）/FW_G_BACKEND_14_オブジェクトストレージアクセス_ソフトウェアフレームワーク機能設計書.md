# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_14：オブジェクトストレージアクセス）

## 機能概要

### 概要

オブジェクトストレージへアクセスし、ファイルの取得、登録、コピー、削除、オブジェクトの存在確認等の操作を行うAPIを提供する。

本システムでは、オブジェクトストレージとしてAmazon S3を利用する。

本機能は、APの実行環境のファイルシステムと、ネットワーク上のオブジェクトストレージの間で、ファイル操作を行う機能を提供する。

### 前提条件

なし。

### API一覧

本機能が提供するAPIの一覧を以下に示す。業務で利用できるAPIは、S3Accessorの各APIと、TransactionalS3Accessorの補償トランザクション付きのアップロードである。「[ソフトウェアフレームワーク内で利用するAPI](#ソフトウェアフレームワーク内で利用するapi)」に示すAPI（アクセサの生成、トランザクションの制御、アップロード結果を返すアップロード）は、ソフトウェアフレームワーク内でのみ利用する。

#### ファイルのコピー

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| ファイルのコピー | S3Accessor.Copy(string, string, string, ...ConditionOption) error | 同一S3バケット上でファイルをコピーする。詳細は「[S3Accessor.Copy](#s3accessorcopy)」を参照。 |
| バケット間のファイルのコピー | S3Accessor.CopyAcrossBuckets(string, string, string, string, ...ConditionOption) error | バケットをまたいでファイルをコピーする。詳細は「[S3Accessor.CopyAcrossBuckets](#s3accessorcopyacrossbuckets)」を参照。 |
| フォルダのコピー | S3Accessor.CopyFolder(string, string, string, bool) error | 同一S3バケット上でフォルダをコピーする。詳細は「[S3Accessor.CopyFolder](#s3accessorcopyfolder)」を参照。 |
| バケット間のフォルダのコピー | S3Accessor.CopyFolderAcrossBuckets(string, string, string, string, bool) error | バケットをまたいでフォルダをコピーする。詳細は「[S3Accessor.CopyFolderAcrossBuckets](#s3accessorcopyfolderacrossbuckets)」を参照。 |

#### ファイルの削除

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| ファイルの削除 | S3Accessor.Delete(string, string) error | S3バケット上のファイルを削除する。詳細は「[S3Accessor.Delete](#s3accessordelete)」を参照。 |
| 全バージョンの削除 | S3Accessor.DeleteAllVersions(string, string) error | S3バケット上のファイルを、過去バージョンを含めてすべて削除する。詳細は「[S3Accessor.DeleteAllVersions](#s3accessordeleteallversions)」を参照。 |
| バージョンを指定した削除 | S3Accessor.DeleteByVersionId(string, string, string) error | S3バケット上の、指定されたバージョン情報を持つファイルを削除する。詳細は「[S3Accessor.DeleteByVersionId](#s3accessordeletebyversionid)」を参照。 |
| フォルダの削除 | S3Accessor.DeleteFolder(string, string, bool) error | S3バケット上のフォルダに含まれるファイルを削除する。詳細は「[S3Accessor.DeleteFolder](#s3accessordeletefolder)」を参照。 |

#### ファイルのダウンロード

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| \[\]byte形式のダウンロード | S3Accessor.Download(string, string) (\[\]byte, error) | \[\]byte形式でデータをダウンロードする。詳細は「[S3Accessor.Download](#s3accessordownload)」を参照。 |
| 全バージョンのダウンロード | S3Accessor.DownloadAllVersionsToDirectory(string, string, string) (\[\]DownloadAllVersionsToDirectoryOutput, error) | 指定されたファイルの全バージョンをダウンロードし、指定されたディレクトリに保存する。詳細は「[S3Accessor.DownloadAllVersionsToDirectory](#s3accessordownloadallversionstodirectory)」を参照。 |
| ReadCloser形式のダウンロード | S3Accessor.DownloadAsReader(string, string) (io.ReadCloser, error) | ReadCloser形式でデータをダウンロードする。詳細は「[S3Accessor.DownloadAsReader](#s3accessordownloadasreader)」を参照。 |
| string形式のダウンロード | S3Accessor.DownloadAsString(string, string) (string, error) | string形式でデータをダウンロードする。詳細は「[S3Accessor.DownloadAsString](#s3accessordownloadasstring)」を参照。 |
| ファイル形式のダウンロード | S3Accessor.DownloadToFile(string, string, string) error | ファイル形式でデータをダウンロードする。詳細は「[S3Accessor.DownloadToFile](#s3accessordownloadtofile)」を参照。 |
| Writerへのダウンロード | S3Accessor.DownloadToWriter(string, string, io.WriterAt) error | 渡されたWriterにデータをダウンロードする。詳細は「[S3Accessor.DownloadToWriter](#s3accessordownloadtowriter)」を参照。 |
| バイト範囲の取得 | S3Accessor.ReadAt(string, string, \[\]byte, int64) (int, error) | 指定したバイト範囲のデータを取得する。詳細は「[S3Accessor.ReadAt](#s3accessorreadat)」を参照。 |

#### オブジェクトの情報取得・存在確認

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 存在確認 | S3Accessor.Exists(string, string) (bool, error) | 指定されたオブジェクトが存在するかどうかを確認する。詳細は「[S3Accessor.Exists](#s3accessorexists)」を参照。 |
| メタデータの取得 | S3Accessor.GetMetadata(string, string) (\*s3.HeadObjectOutput, error) | 指定されたオブジェクトのメタデータを取得する。詳細は「[S3Accessor.GetMetadata](#s3accessorgetmetadata)」を参照。 |
| サイズの取得 | S3Accessor.GetSize(string, string) (int64, error) | 指定されたオブジェクトのサイズを取得する。詳細は「[S3Accessor.GetSize](#s3accessorgetsize)」を参照。 |
| オブジェクトのリストの取得 | S3Accessor.List(string, string) (\[\]types.Object, error) | 指定されたプレフィックスに合致するオブジェクトのリストを取得する。詳細は「[S3Accessor.List](#s3accessorlist)」を参照。 |
| キーのリストの取得 | S3Accessor.ListKeys(string, string) (\[\]string, error) | 指定されたプレフィックスに合致するオブジェクトのキーのリストを取得する。詳細は「[S3Accessor.ListKeys](#s3accessorlistkeys)」を参照。 |

#### ファイルのアップロード

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| \[\]byte形式のアップロード | S3Accessor.Upload(string, string, \[\]byte, ...ConditionOption) error | \[\]byte形式でデータをアップロードする。詳細は「[アップロード（S3Accessor）](#アップロードs3accessor)」を参照。 |
| ファイルのアップロード | S3Accessor.UploadFile(string, string, string, ...ConditionOption) error | ファイルをアップロードする。詳細は「[アップロード（S3Accessor）](#アップロードs3accessor)」を参照。 |
| Readerからのアップロード | S3Accessor.UploadFromReader(string, string, io.Reader, ...ConditionOption) error | Readerの内容をアップロードする。詳細は「[アップロード（S3Accessor）](#アップロードs3accessor)」を参照。 |
| 文字列のアップロード | S3Accessor.UploadString(string, string, string, ...ConditionOption) error | 文字列データをアップロードする。詳細は「[アップロード（S3Accessor）](#アップロードs3accessor)」を参照。 |
| ACL付きの文字列のアップロード | S3Accessor.UploadStringWithOwnerFullControl(string, string, string, ...ConditionOption) error | 「FULL_CONTROL」のACLオプション付きで、string形式でアップロードする。詳細は「[アップロード（S3Accessor）](#アップロードs3accessor)」を参照。 |
| ACL付きの\[\]byte形式のアップロード | S3Accessor.UploadWithOwnerFullControl(string, string, \[\]byte, ...ConditionOption) error | 「FULL_CONTROL」のACLオプション付きで、\[\]byte形式でアップロードする。詳細は「[アップロード（S3Accessor）](#アップロードs3accessor)」を参照。 |

#### マルチパートアップロードの個別操作・オブジェクトの内容の抽出

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| マルチパートアップロードの開始 | S3Accessor.CreateMultipartUpload(string, string) (\*MultipartUploadPartInfo, error) | マルチパートアップロードを開始し、アップロード情報を返す。詳細は「[マルチパートアップロードの個別操作（S3Accessor）](#マルチパートアップロードの個別操作s3accessor)」を参照。 |
| パートのアップロード | S3Accessor.UploadPart(int32, \*MultipartUploadPartInfo, io.ReadSeeker) (\*s3.UploadPartOutput, error) | マルチパートアップロードの1つのパートをアップロードする。詳細は「[マルチパートアップロードの個別操作（S3Accessor）](#マルチパートアップロードの個別操作s3accessor)」を参照。 |
| マルチパートアップロードの完了 | S3Accessor.CompleteMultipartUpload(\*MultipartUploadPartInfo) (\*s3.CompleteMultipartUploadOutput, error) | アップロードしたパートを結合し、マルチパートアップロードを完了する。詳細は「[マルチパートアップロードの個別操作（S3Accessor）](#マルチパートアップロードの個別操作s3accessor)」を参照。 |
| マルチパートアップロードの中止 | S3Accessor.AbortMultipartUpload(\*MultipartUploadPartInfo) (\*s3.AbortMultipartUploadOutput, error) | マルチパートアップロードを中止する。詳細は「[マルチパートアップロードの個別操作（S3Accessor）](#マルチパートアップロードの個別操作s3accessor)」を参照。 |
| オブジェクトの内容の抽出 | S3Accessor.SelectObjectContent(string, string, string, string, int, int) (\*s3.SelectObjectContentOutput, error) | SQL式でオブジェクトの内容を抽出する（S3 Select）。詳細は「[S3Accessor.SelectObjectContent](#s3accessorselectobjectcontent)」を参照。 |

#### 補償トランザクション付きのアップロード

TransactionalS3Accessor（transactionパッケージ）のAPIである（【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】を参照）。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| \[\]byte形式のアップロード（補償トランザクション） | TransactionalS3Accessor.UploadCompensatingTransaction(string, string, \[\]byte, ...ConditionOption) error | Uploadと同じ処理でアップロードし、エラー時に補償トランザクションでアップロードしたデータを削除する。詳細は「[補償トランザクション付きのアップロード（TransactionalS3Accessor）](#補償トランザクション付きのアップロードtransactionals3accessor)」を参照。 |
| ファイルのアップロード（補償トランザクション） | TransactionalS3Accessor.UploadFileCompensatingTransaction(string, string, string, ...ConditionOption) error | UploadFileと同じ処理でアップロードし、エラー時に補償トランザクションでアップロードしたデータを削除する。詳細は「[補償トランザクション付きのアップロード（TransactionalS3Accessor）](#補償トランザクション付きのアップロードtransactionals3accessor)」を参照。 |
| Readerからのアップロード（補償トランザクション） | TransactionalS3Accessor.UploadFromReaderCompensatingTransaction(string, string, io.Reader, ...ConditionOption) error | UploadFromReaderと同じ処理でアップロードし、エラー時に補償トランザクションでアップロードしたデータを削除する。詳細は「[補償トランザクション付きのアップロード（TransactionalS3Accessor）](#補償トランザクション付きのアップロードtransactionals3accessor)」を参照。 |
| 文字列のアップロード（補償トランザクション） | TransactionalS3Accessor.UploadStringCompensatingTransaction(string, string, string, ...ConditionOption) error | UploadStringと同じ処理でアップロードし、エラー時に補償トランザクションでアップロードしたデータを削除する。詳細は「[補償トランザクション付きのアップロード（TransactionalS3Accessor）](#補償トランザクション付きのアップロードtransactionals3accessor)」を参照。 |
| ACL付きの文字列のアップロード（補償トランザクション） | TransactionalS3Accessor.UploadStringWithOwnerFullControlCompensatingTransaction(string, string, string, ...ConditionOption) error | UploadStringWithOwnerFullControlと同じ処理でアップロードし、エラー時に補償トランザクションでアップロードしたデータを削除する。詳細は「[補償トランザクション付きのアップロード（TransactionalS3Accessor）](#補償トランザクション付きのアップロードtransactionals3accessor)」を参照。 |
| ACL付きの\[\]byte形式のアップロード（補償トランザクション） | TransactionalS3Accessor.UploadWithOwnerFullControlCompensatingTransaction(string, string, \[\]byte, ...ConditionOption) error | UploadWithOwnerFullControlと同じ処理でアップロードし、エラー時に補償トランザクションでアップロードしたデータを削除する。詳細は「[補償トランザクション付きのアップロード（TransactionalS3Accessor）](#補償トランザクション付きのアップロードtransactionals3accessor)」を参照。 |

#### 排他オプションの生成

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| ETagの一致を条件とする排他オプションの生成 | WithIfMatch(etag string) ConditionOption | 既存オブジェクトのETagが一致する場合のみ更新する排他オプションを生成する。詳細は「[WithIfMatch／WithIfNoneMatch](#withifmatchwithifnonematch)」を参照。 |
| 新規作成のみとする排他オプションの生成 | WithIfNoneMatch() ConditionOption | オブジェクトが存在しない場合のみ作成する排他オプションを生成する。詳細は「[WithIfMatch／WithIfNoneMatch](#withifmatchwithifnonematch)」を参照。 |

#### ソフトウェアフレームワーク内で利用するAPI

ApplicationContext、トランザクション管理、補償トランザクション付きのアップロードから呼び出すAPIである。業務からは呼び出さないこと。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| S3アクセサの生成 | NewS3Accessor(logging.Logger, apconfig.Config) (S3Accessor, error) | S3Accessorを生成する。詳細は「[NewS3Accessor](#news3accessor)」を参照。 |
| S3トランザクションアクセサの生成 | NewTransactionalS3Accessor(apconfig.Config, logging.Logger) (TransactionalS3Accessor, error) | TransactionalS3Accessorを生成する。詳細は「[NewTransactionalS3Accessor](#newtransactionals3accessor)」を参照。 |
| トランザクションの開始 | TransactionalS3Accessor.StartTransaction(Transaction) | 補償トランザクションの登録先となるトランザクションを設定する。詳細は「[トランザクションの開始・終了（TransactionalS3Accessor）](#トランザクションの開始終了transactionals3accessor)」を参照。 |
| トランザクションの終了 | TransactionalS3Accessor.EndTransaction() | 設定したトランザクションを解除する。詳細は「[トランザクションの開始・終了（TransactionalS3Accessor）](#トランザクションの開始終了transactionals3accessor)」を参照。 |
| 補償トランザクションの実行 | TransactionalS3Accessor.DeleteCompensatingTransaction() error | トランザクションに登録したファイルを、バージョンを指定して削除する。詳細は「[TransactionalS3Accessor.DeleteCompensatingTransaction](#transactionals3accessordeletecompensatingtransaction)」を参照。 |
| \[\]byte形式のアップロード（結果を返す） | S3Accessor.UploadRetOutput(string, string, \[\]byte, ...ConditionOption) (\*manager.UploadOutput, error) | Uploadと同じ処理でアップロードし、アップロード結果を返す。詳細は「[アップロード結果を返すアップロード（S3Accessor）](#アップロード結果を返すアップロードs3accessor)」を参照。 |
| ファイルのアップロード（結果を返す） | S3Accessor.UploadFileRetOutput(string, string, string, ...ConditionOption) (\*manager.UploadOutput, error) | UploadFileと同じ処理でアップロードし、アップロード結果を返す。詳細は「[アップロード結果を返すアップロード（S3Accessor）](#アップロード結果を返すアップロードs3accessor)」を参照。 |
| Readerからのアップロード（結果を返す） | S3Accessor.UploadFromReaderRetOutput(string, string, io.Reader, ...ConditionOption) (\*manager.UploadOutput, error) | UploadFromReaderと同じ処理でアップロードし、アップロード結果を返す。詳細は「[アップロード結果を返すアップロード（S3Accessor）](#アップロード結果を返すアップロードs3accessor)」を参照。 |
| 文字列のアップロード（結果を返す） | S3Accessor.UploadStringRetOutput(string, string, string, ...ConditionOption) (\*manager.UploadOutput, error) | UploadStringと同じ処理でアップロードし、アップロード結果を返す。詳細は「[アップロード結果を返すアップロード（S3Accessor）](#アップロード結果を返すアップロードs3accessor)」を参照。 |
| ACL付きの文字列のアップロード（結果を返す） | S3Accessor.UploadStringWithOwnerFullControlRetOutput(string, string, string, ...ConditionOption) (\*manager.UploadOutput, error) | UploadStringWithOwnerFullControlと同じ処理でアップロードし、アップロード結果を返す。詳細は「[アップロード結果を返すアップロード（S3Accessor）](#アップロード結果を返すアップロードs3accessor)」を参照。 |
| ACL付きの\[\]byte形式のアップロード（結果を返す） | S3Accessor.UploadWithOwnerFullControlRetOutput(string, string, \[\]byte, ...ConditionOption) (\*manager.UploadOutput, error) | UploadWithOwnerFullControlと同じ処理でアップロードし、アップロード結果を返す。詳細は「[アップロード結果を返すアップロード（S3Accessor）](#アップロード結果を返すアップロードs3accessor)」を参照。 |

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 2 | go.opentelemetry.io/contrib/instrumentation/github.com/aws/aws-sdk-go-v2/otelaws | AWS SDKの呼び出しをOpenTelemetryで計装する（【[FW_G_BACKEND_27 分散トレーシング](./FW_G_BACKEND_27_分散トレーシング_ソフトウェアフレームワーク機能設計書.md)】の方式）。 |
| 3 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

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

        subgraph S3["s3"]
            direction TB
            DefS3["defaultS3Accessor"]:::struct
            S3If["S3Accessor"]:::iface
        end

        subgraph OTHERS["本機能以外のソフトウェアフレームワーク機能群"]
            direction TB
            subgraph TRX["transaction"]
                direction TB
                TS3["TransactionalS3Accessor"]:::iface
            end
            subgraph APC["apconfig"]
                direction TB
                AppCfg["appConfigConfig"]:::struct
            end
            CC["commoncontext"]:::struct
            subgraph LOG["logging"]
                direction TB
                Logger["Logger"]:::iface
            end
            subgraph MSG["message"]
                direction TB
                MsgSrc["MessageSource"]:::iface
            end
            HTTP["sdkhttpclient"]:::struct
            TRX ~~~ APC
            APC ~~~ CC
            CC ~~~ LOG
            LOG ~~~ MSG
            MSG ~~~ HTTP
        end

        S3 ~~~ OTHERS
    end

    subgraph OSS["OSS"]
        direction TB
        AWS["github.com/aws/aws-sdk-go-v2"]:::struct
        OTELAWS["go.opentelemetry.io/contrib/instrumentation/github.com/aws/aws-sdk-go-v2/otelaws"]:::struct
        CRErr["github.com/cockroachdb/errors"]:::struct
    end

    subgraph LEG["凡例"]
        direction TB
        LStruct["構造体"]:::struct
        LIface["インタフェース"]:::iface
    end

    Biz --- S3
    Biz --- TS3
    OTHERS --- S3
    S3 --- AWS
    S3 --- OTELAWS
    S3 --- CRErr

    classDef struct fill:#ffffff,stroke:#000000
    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    style S3 fill:#cce5ff,stroke:#000000
    style FW fill:#ffffff,stroke:#000000
    style OTHERS fill:#ffffff,stroke:#000000
    style TRX fill:#ffffff,stroke:#000000
    style APC fill:#ffffff,stroke:#000000
    style LOG fill:#ffffff,stroke:#000000
    style MSG fill:#ffffff,stroke:#000000
    style BL fill:#ffffff,stroke:#000000
    style OSS fill:#ffffff,stroke:#000000
    style LEG fill:#ffffff,stroke:#000000
```

s3（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | defaultS3Accessor | オブジェクトストレージアクセスの構造体。 |
| 3 | S3Accessor | オブジェクトストレージアクセスのインタフェース。 |
| 4 | appConfigConfig | リソースや環境の設定を行う。 |
| 5 | commoncontext | コンテキストの取得や設定を行う。 |
| 6 | Logger | ロギングのインタフェース。 |
| 7 | MessageSource | メッセージ管理のインタフェース。 |
| 8 | sdkhttpclient | AWS SDKの各クライアントが共通で使うHTTPクライアント（【[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)】を参照）。 |
| 9 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 10 | go.opentelemetry.io/contrib/instrumentation/github.com/aws/aws-sdk-go-v2/otelaws | AWS SDKの呼び出しをOpenTelemetryで計装する（【[FW_G_BACKEND_27 分散トレーシング](./FW_G_BACKEND_27_分散トレーシング_ソフトウェアフレームワーク機能設計書.md)】の方式）。 |
| 11 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 12 | TransactionalS3Accessor | 補償トランザクション付きアップロードのインタフェース（transactionパッケージ）。 |

### 実現方式

本機能の実現方式を以下に示す。

#### 排他制御（更新系の操作）

更新系の関数（Upload系、UploadFile系、UploadFromReader系、Copy、CopyAcrossBuckets）は、省略可能な排他オプションを受け取る。

排他オプションは、s3パッケージの型 `ConditionOption` で指定する。可変長引数（`...ConditionOption`）として受け取り、次の関数で生成する。

| 関数 | 指定する条件 |
| --- | --- |
| `s3.WithIfMatch(etag string) ConditionOption` | 既存オブジェクトのETagが一致する場合のみ更新する。 |
| `s3.WithIfNoneMatch() ConditionOption` | オブジェクトが存在しない場合のみ作成する。 |

`ConditionOption` は、条件を設定する関数の型（`type ConditionOption func(*conditionOptions)`）とする。複数指定した場合は、後に指定したものを優先する。

- 排他オプションを省略した場合は、排他を行わない。後から書き込んだ内容で上書きする（最終書き込み優先）。既存の呼び出しは、従来どおり動作する。
- 排他オプションは、次のいずれかを指定する。
  - 既存オブジェクトのETagの指定：取得したETagと一致する場合のみ更新する。アップロードでは「If-Match」、コピーではコピー元に対する「x-amz-copy-source-if-match」を用いる。
  - 新規作成のみの指定：オブジェクトが存在しない場合のみ作成する（「If-None-Match」を用いる）。
- ETagはGetMetadataで取得する。
- 条件を満たさない場合（412 Precondition Failed）は、オブジェクトは作成・更新されず、エラーを返す。本機能は、この状態を判定する関数を提供しない。呼び出し元が必要に応じて、返されたエラーの内容を確認する。
- マルチパートアップロードの場合、条件は最終的なオブジェクトを作成するCompleteMultipartUploadに適用される。
- 条件付きの操作が同時に競合した場合（409 ConditionalRequestConflict）、単一のアップロードでは、呼び出し元がETagを再取得してリトライする。マルチパートアップロードでは、CreateMultipartUploadからやり直し、全パートを再アップロードする。
- コピーは、本機能では単一のCopyObjectで行うため、コピーできるのは5GB以下のオブジェクトに限られる。
- 排他でエラーが発生した場合、S3上のファイルには更新が反映されていない。呼び出し元の処理で、どのような処理を行うかを検討すること。
- フォルダ単位のS3操作は、ETagの比較による作業遅延が大きくなるため、排他オプションの対象外とする。フォルダのコピーやアップロードを実装する場合は、重複アップロードが発生しない仕組みを、運用対処または業務仕様として別途検討すること。

#### フォルダの指定

フォルダを指定する引数（CopyFolder、DeleteFolderなど）は、末尾のスラッシュの有無にかかわらず、ソフトウェアフレームワーク側で末尾にスラッシュを付与して扱う。業務開発者は、末尾のスラッシュを意識して指定する必要はない。

バケット直下を指定する場合は、空文字（""）を指定する。

#### 異なるリージョンへのアクセス

本機能で利用するS3クライアントは、生成後にリージョンを変更できない。また、本機能はDIにより単一のインスタンスを利用するため、標準利用のリージョン以外へのアクセスは提供できない。

標準利用のリージョン以外へのアクセスが必要な場合は、AP基盤グループへ相談すること。

#### ファイルの削除（クリーンアップ）の責務

- 本機能はファイルを自動で削除しない。不要になったファイルは、ビジネスロジックでDelete、DeleteFolder、DeleteAllVersionsなどのAPIを呼び出して削除する。
- どのファイルをいつ削除するか（保持期間）は、業務の要件に従い、システムに合致する値を業務開発者が設定する。保持期間を過ぎたファイルを定期的に削除する処理（バッチ処理など）は、ビジネスロジックで実装する。
- バージョニングが有効なバケットでは、Deleteは最新バージョンを削除マーカーとして設定する論理削除であり、過去バージョンは残る。過去バージョンも含めて削除する場合は、DeleteAllVersionsまたはDeleteByVersionIdを使用する。過去バージョンを削除しないと、保管料金が継続して発生する。
- 削除されなかったファイルが蓄積されて費用が増えることを防ぐため、保持期間を超えたオブジェクトや過去バージョンを削除するライフサイクルポリシーを、システム基盤側でS3バケットに設定すること（「[システム基盤とのインタフェース](#システム基盤とのインタフェース)」を参照）。

#### 補償トランザクションによるデータの削除

補償トランザクション付きのアップロードは、エラー時に補償トランザクションで、アップロードしたデータを削除する。補償トランザクション用のアップロードはバージョン情報を用い、アップロードしたバージョンのデータを削除する。そのため、バージョニングが有効なバケットでのみ利用できる。

補償トランザクション付きのアップロードには、transaction.TransactionalS3Accessorを利用する（【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】を参照）。

#### 製造・テスト支援機能

製造・単体テスト時は、開発端末でのローカル動作確認やテスト実行を容易にするため、AWS Emulatorを利用してS3へのアクセスをローカルで代替する。

ローカルエンドポイントURL（Y00_S3_LOCAL_ENDPOINT）が設定されている場合は、ローカル実行とみなし、次の設定をコードで行う。環境変数は変更しない。

- 接続先：ローカルエンドポイントURLを設定する。
- パススタイル：パススタイルでアクセスする。
- 認証情報：ローカル認証情報ファイルパス（Y00_S3_LOCAL_CREDENTIALS_FILE）のファイルを読み込み、その認証情報を使用する。固定のアクセスキーは使用しない。
- CA証明書：ローカルCA証明書パス（Y00_S3_LOCAL_CA_BUNDLE）の証明書を使用する。
- リージョン：ローカルリージョン（Y00_S3_LOCAL_REGION）を使用する。

実行端末に本物のAWSの認証情報が環境変数として設定されている場合でも、ローカル実行時はコードで指定した認証情報を使用する。環境変数は書き換えない。

AWS Emulatorは、起動のたびに認証情報と証明書を生成し直す。そのため、認証情報と証明書は、アプリケーションの起動時に読み込む。

AWS Emulatorの準備（起動や初期バケットの作成など）は、開発者およびテスト環境の準備者が行うこと。

クラウド環境ではAmazon S3を利用するため、ローカルエンドポイントURLなどのローカル用の設定を記述しないこと。

## 機能詳細

### API仕様

オブジェクトストレージアクセスのAPI仕様を以下に示す。

各APIは、必須の引数（バケット名、ファイルパス等）が空の場合、S3へアクセスせずに引数チェックエラーを返す。

#### S3Accessor.Copy

同一S3バケット上でファイルをコピーする。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| バケット名 | string | 要 | 操作対象のバケット名。 |
| S3上でのコピー元ファイルパス | string | 要 | コピー元のファイルパス。 |
| S3上でのコピー先ファイルパス | string | 要 | コピー先のファイルパス。 |
| 排他オプション | ...ConditionOption（可変長） | 不要 | 省略時は排他しない。既存オブジェクトのETagの指定、または新規作成のみの指定のいずれかを指定する（「[排他制御（更新系の操作）](#排他制御更新系の操作)」を参照）。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | コピーに失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. 同一バケットをコピー元とコピー先に指定して、CopyAcrossBucketsを呼び出す。

##### 例外

CopyAcrossBucketsと同じ（「[S3Accessor.CopyAcrossBuckets](#s3accessorcopyacrossbuckets)」を参照）。

#### S3Accessor.CopyAcrossBuckets

バケットをまたいでファイルをコピーする。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| コピー元バケット名 | string | 要 | コピー元のバケット名。 |
| S3上でのコピー元ファイルパス | string | 要 | コピー元のファイルパス。 |
| コピー先バケット名 | string | 要 | コピー先のバケット名。 |
| S3上でのコピー先ファイルパス | string | 要 | コピー先のファイルパス。 |
| 排他オプション | ...ConditionOption（可変長） | 不要 | 省略時は排他しない。既存オブジェクトのETagの指定、または新規作成のみの指定のいずれかを指定する（「[排他制御（更新系の操作）](#排他制御更新系の操作)」を参照）。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | コピーに失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. 排他オプションが指定された場合は、条件（コピー元に対するx-amz-copy-source-if-match、またはIf-None-Match）を設定する。
2. 単一のCopyObjectでコピーする。排他オプションを省略した場合、コピー先にファイルが既に存在するときは上書きする。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | 必須の引数が空 | 引数チェックエラー |
| 2 | 排他の条件を満たさない（412 Precondition Failed） | S3から返されたエラー |
| 3 | 条件付きの操作が競合した（409 ConditionalRequestConflict） | S3から返されたエラー |
| 4 | S3へのリクエストに失敗した | S3から返されたエラー |

#### S3Accessor.CopyFolder

同一S3バケット上でフォルダをコピーする。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| バケット名 | string | 要 | 操作対象のバケット名。 |
| コピーしたいフォルダのパス | string | 要 | バケット直下の場合は空文字（""）を指定する。 |
| コピー先パス | string | 要 | バケット直下の場合は空文字（""）を指定する。 |
| 直下すべてのファイルとフォルダをコピーするかどうか | bool | 要 | true：直下すべてのファイルとフォルダをコピーする。<br>false：直下のファイルのみコピーする。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | コピーに失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. 同一バケットをコピー元とコピー先に指定して、CopyFolderAcrossBucketsを呼び出す。

##### 例外

CopyFolderAcrossBucketsと同じ（「[S3Accessor.CopyFolderAcrossBuckets](#s3accessorcopyfolderacrossbuckets)」を参照）。

#### S3Accessor.CopyFolderAcrossBuckets

バケットをまたいでフォルダをコピーする。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| コピー元バケット名 | string | 要 | コピー元のバケット名。 |
| コピーしたいフォルダのパス | string | 要 | バケット直下の場合は空文字（""）を指定する。 |
| コピー先バケット名 | string | 要 | コピー先のバケット名。 |
| コピー先パス | string | 要 | バケット直下の場合は空文字（""）を指定する。 |
| 直下すべてのファイルとフォルダをコピーするかどうか | bool | 要 | true：直下すべてのファイルとフォルダをコピーする。<br>false：直下のファイルのみコピーする。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | コピーに失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. フォルダのパスの末尾にスラッシュを付与する（「[フォルダの指定](#フォルダの指定)」を参照）。
2. コピー元とコピー先が同じ場合は、何もせずに終了する。
3. Listで、コピー元フォルダのオブジェクトの一覧を取得する。
4. 取得したオブジェクトのうち、直下すべてを対象とする場合はすべてのオブジェクトを、直下のファイルのみを対象とする場合はフォルダ直下のファイルを、CopyAcrossBucketsでコピーする。空のフォルダは、コピー先に空のオブジェクトをアップロードして作成する。
5. 既にコピー先にファイルが存在する場合は上書きする。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | バケット名が空 | 引数チェックエラー |
| 2 | オブジェクトの一覧の取得、またはコピーに失敗した | S3から返されたエラー。エラーが発生した時点で処理を終了するため、一部のファイルがコピーされたまま残る可能性がある。 |

#### S3Accessor.Delete

S3バケット上のファイルを削除する。バージョニングが有効なバケットでは、最新バージョンを削除マーカーとして設定する論理削除となる。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| バケット名 | string | 要 | 操作対象のバケット名。 |
| 削除したいファイルのファイルパス | string | 要 | 削除するファイルのパス。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | 削除に失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. DeleteObjectで、指定されたファイルを削除する。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | 必須の引数が空 | 引数チェックエラー |
| 2 | S3へのリクエストに失敗した | S3から返されたエラー |

#### S3Accessor.DeleteAllVersions

S3バケット上のファイルを、過去バージョンを含めてすべて削除する。本関数で削除した後は、バージョニングが有効なバケットであっても、削除したファイルの過去バージョンを復元できない。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| バケット名 | string | 要 | 操作対象のバケット名。 |
| 削除したいファイルのファイルパス | string | 要 | 削除するファイルのパス。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | 削除に失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. 指定されたファイルの全バージョンの情報を取得する。
2. 最大取得数（Y00_S3_MAX_KEY_NUM）ごとに分けて、全バージョンを削除する。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | 必須の引数が空 | 引数チェックエラー |
| 2 | 指定されたオブジェクトが存在しない | エラーオブジェクト |
| 3 | 削除に失敗した | エラーオブジェクト。エラーが発生した時点で処理を終了するため、一部のバージョンが削除されずに残る可能性がある。 |

#### S3Accessor.DeleteByVersionId

S3バケット上の、指定されたバージョン情報を持つファイルを削除する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| バケット名 | string | 要 | 操作対象のバケット名。 |
| 削除したいファイルのファイルパス | string | 要 | 削除するファイルのパス。 |
| 削除したいファイルのバージョン情報 | string | 要 | 削除するバージョンのバージョンID。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | 削除に失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. DeleteObjectで、指定されたバージョンのファイルを削除する。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | 必須の引数が空 | 引数チェックエラー |
| 2 | S3へのリクエストに失敗した | S3から返されたエラー |

#### S3Accessor.DeleteFolder

S3バケット上のフォルダに含まれるすべてのファイルおよびフォルダ、またはそのフォルダ直下のファイルのみを削除する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| バケット名 | string | 要 | 操作対象のバケット名。 |
| 削除したいフォルダのパス | string | 要 | バケット直下の場合は空文字（""）を指定する。 |
| 直下すべてのファイルとフォルダを削除するかどうか | bool | 要 | true：直下すべてのファイルとフォルダを削除する。<br>false：直下のファイルのみ削除する。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | 削除に失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. フォルダのパスの末尾にスラッシュを付与する（「[フォルダの指定](#フォルダの指定)」を参照）。
2. Listで、フォルダのオブジェクトの一覧を取得する。
3. 取得したオブジェクトのうち、直下すべてを対象とする場合はすべてのオブジェクトを、直下のファイルのみを対象とする場合はフォルダ直下のファイルを、Deleteで削除する。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | バケット名が空 | 引数チェックエラー |
| 2 | オブジェクトの一覧の取得、または削除に失敗した | S3から返されたエラー。エラーが発生した時点で処理を終了するため、一部のファイルが削除されずに残る可能性がある。 |

#### S3Accessor.Download

指定されたS3バケットから、\[\]byte形式でデータをダウンロードする。一定サイズ（デフォルト5MiB）を超える場合は、透過的にマルチパートダウンロードを行う。

ダウンロードしたデータをオンメモリで処理するため、サイズが大きいファイルには推奨しない。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| バケット名 | string | 要 | 操作対象のバケット名。 |
| ダウンロードしたいファイルのパス | string | 要 | ダウンロードするファイルのパス。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| コンテント | \[\]byte | ダウンロードしたデータ。 |
| エラーオブジェクト | error | ダウンロードに失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. GetSizeで、ファイルのサイズを取得する。
2. 取得したサイズのバッファを確保し、DownloadToWriterでダウンロードする。
3. ダウンロードしたデータを返す。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | 必須の引数が空 | 引数チェックエラー |
| 2 | サイズの取得、またはダウンロードに失敗した | S3から返されたエラー |

#### S3Accessor.DownloadAllVersionsToDirectory

指定されたファイルについて全バージョンをダウンロードし、指定されたディレクトリに保存する。

出力ファイル名は、ダウンロード対象のファイル名に最終変更日時を付与したものとなる。最終変更日時が複数のバージョンで重複する場合は、末尾に連番を付与する。

##### 事前条件

- 保存先のディレクトリが存在すること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| バケット名 | string | 要 | 操作対象のバケット名。 |
| ダウンロードしたいファイルのパス | string | 要 | ダウンロードするファイルのパス。 |
| 保存先のディレクトリパス | string | 要 | ダウンロードしたファイルを保存するディレクトリ。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| ダウンロードしたファイル情報のスライス | \[\]DownloadAllVersionsToDirectoryOutput | ダウンロードしたファイルごとの情報（「[DownloadAllVersionsToDirectoryOutput](#downloadallversionstodirectoryoutput)」を参照）。保存先のディレクトリおよびファイルは、呼び出し元で使用後に削除すること。本関数内では削除しない。 |
| エラーオブジェクト | error | ダウンロードに失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. 指定されたファイルの全バージョンの情報を取得する。
2. バージョンごとに、出力ファイル名（ファイル名＋最終変更日時。重複する場合は末尾に連番を付与）を決め、保存先のディレクトリにダウンロードする。
3. ダウンロードしたファイルの情報のスライスを返す。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | 必須の引数が空 | 引数チェックエラー |
| 2 | 保存先のディレクトリが存在しない | エラーオブジェクト |
| 3 | バージョンの情報の取得、またはダウンロードに失敗した | S3から返されたエラー |

#### S3Accessor.DownloadAsReader

S3上のファイルを、ReadCloser形式でダウンロードする。一定サイズ（デフォルト5MiB）を超える場合は、透過的にマルチパートダウンロードを行う。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| バケット名 | string | 要 | 操作対象のバケット名。 |
| ダウンロードしたいファイルのパス | string | 要 | ダウンロードするファイルのパス。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| コンテントのReadCloser | io.ReadCloser | ダウンロードしたデータのReadCloser。利用終了後に、呼び出し元でクローズすること。 |
| エラーオブジェクト | error | ダウンロードに失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. 指定されたファイルをダウンロードし、ReadCloserとして返す。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | 必須の引数が空 | 引数チェックエラー |
| 2 | S3へのリクエストに失敗した | S3から返されたエラー |

#### S3Accessor.DownloadAsString

指定されたS3バケットから、string形式でデータをダウンロードする。一定サイズ（デフォルト5MiB）を超える場合は、透過的にマルチパートダウンロードを行う。

ダウンロードしたデータをオンメモリで処理するため、サイズが大きいファイルには推奨しない。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| バケット名 | string | 要 | 操作対象のバケット名。 |
| ダウンロードしたいファイルのパス | string | 要 | ダウンロードするファイルのパス。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| コンテント | string | ダウンロードしたデータ。 |
| エラーオブジェクト | error | ダウンロードに失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. Downloadでデータをダウンロードし、stringに変換して返す。

##### 例外

Downloadと同じ（「[S3Accessor.Download](#s3accessordownload)」を参照）。

#### S3Accessor.DownloadToFile

指定されたS3バケットから、ファイル形式でデータをダウンロードする。一定サイズ（デフォルト5MiB）を超える場合は、透過的にマルチパートダウンロードを行う。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| バケット名 | string | 要 | 操作対象のバケット名。 |
| ダウンロードしたいファイルのパス | string | 要 | ダウンロードするファイルのパス。 |
| 保存先のファイルパス | string | 要 | ディレクトリ名ではなく、ファイル名を指定する。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | ダウンロードに失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. 保存先のファイルを作成する。
2. 作成したファイルに、指定されたファイルをダウンロードする。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | 必須の引数が空 | 引数チェックエラー |
| 2 | 保存先のファイルの作成に失敗した | エラーオブジェクト |
| 3 | ダウンロードに失敗した | S3から返されたエラー |

#### S3Accessor.DownloadToWriter

指定されたS3バケットから、渡されたWriterにデータをダウンロードする。一定サイズ（デフォルト5MiB）を超える場合は、透過的にマルチパートダウンロードを行う。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| バケット名 | string | 要 | 操作対象のバケット名。 |
| ダウンロードしたいファイルのパス | string | 要 | ダウンロードするファイルのパス。 |
| ダウンロード先のWriter | io.WriterAt | 要 | ダウンロードしたデータを書き込むWriter。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | ダウンロードに失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. 指定されたファイルをダウンロードし、Writerに書き込む。パートサイズ（Y00_S3_DOWNLOAD_PART_SIZE_MIB）と並列数（Y00_S3_DOWNLOAD_CONCURRENCY）は、プロパティの値を使用する。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | 必須の引数が空 | 引数チェックエラー |
| 2 | ダウンロードに失敗した | S3から返されたエラー |

#### S3Accessor.ReadAt

S3から、指定したバイト範囲のデータを取得する。本関数では、マルチパートダウンロードを行わない。

ダウンロードしたデータをオンメモリで処理するため、サイズが大きいファイルには推奨しない。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| バケット名 | string | 要 | 操作対象のバケット名。 |
| ダウンロードしたいファイルのパス | string | 要 | ダウンロードするファイルのパス。 |
| 読み込みたい領域分を確保したbyteスライス | \[\]byte | 要 | 取得したデータを格納する。スライスの長さ分のデータを取得する。 |
| オフセット | int64 | 要 | 取得を開始する位置。0以上の値を指定する。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 取得したバイト数 | int | 引数のbyteスライスに格納したバイト数。 |
| エラーオブジェクト | error | 取得に失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. オフセットから、引数のbyteスライスに確保されている領域分のバイト範囲を指定して、データを取得する。
2. 取得したデータを引数のbyteスライスに格納し、格納したバイト数を返す。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | 必須の引数が空、またはオフセットが負数 | 引数チェックエラー |
| 2 | オフセットが対象のファイルのサイズより大きい | InvalidRangeエラー |
| 3 | オフセットから開始して引数のbyteスライスに確保されている領域分だけデータをダウンロードする際に、ファイルの終端を超過した（ファイルの終端を超過するダウンロード要求） | unexpected EOFエラー |

#### S3Accessor.Exists

S3上に、指定されたオブジェクトが存在するかどうかを確認する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| バケット名 | string | 要 | 操作対象のバケット名。 |
| 存在チェックしたいオブジェクトのパス | string | 要 | 存在を確認するオブジェクトのパス。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 存在チェックの結果 | bool | 存在する場合はtrue、存在しない場合またはエラーが発生した場合はfalse。 |
| エラーオブジェクト | error | 確認に失敗した場合のエラー。成功した場合（存在しない場合を含む）はnil。 |

##### 処理ロジック

1. GetMetadataで、オブジェクトのメタデータを取得する。
2. 取得できた場合はtrueを返す。オブジェクトが存在しない（NotFound）場合は、falseとnilを返す。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | メタデータの取得に、オブジェクトが存在しない以外の理由で失敗した | S3から返されたエラー（存在チェックの結果はfalse） |

#### S3Accessor.GetMetadata

指定されたオブジェクトのメタデータを取得する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| バケット名 | string | 要 | 操作対象のバケット名。 |
| メタデータを取得したいオブジェクトのパス | string | 要 | メタデータを取得するオブジェクトのパス。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| メタデータ取得結果 | \*s3.HeadObjectOutput | オブジェクトのメタデータ（ETag、サイズ等）。 |
| エラーオブジェクト | error | 取得に失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. HeadObjectで、オブジェクトのメタデータを取得して返す。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | 必須の引数が空 | 引数チェックエラー |
| 2 | S3へのリクエストに失敗した（オブジェクトが存在しない場合を含む） | S3から返されたエラー |

#### S3Accessor.GetSize

指定されたS3上のオブジェクトのサイズを取得する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| バケット名 | string | 要 | 操作対象のバケット名。 |
| ファイルサイズを取得したいオブジェクトのパス | string | 要 | サイズを取得するオブジェクトのパス。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| ファイルサイズ（バイト） | int64 | オブジェクトのサイズ。 |
| エラーオブジェクト | error | 取得に失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. GetMetadataでメタデータを取得し、オブジェクトのサイズを返す。

##### 例外

GetMetadataと同じ（「[S3Accessor.GetMetadata](#s3accessorgetmetadata)」を参照）。

#### S3Accessor.List

指定されたプレフィックスに合致するオブジェクトのリストを、\[\]types.Object形式で取得する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| バケット名 | string | 要 | 操作対象のバケット名。 |
| 取得対象の条件となるオブジェクトキーのプレフィックス | string | 要 | 条件なし（バケット内すべて）とする場合は、空文字（""）を指定する。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| ファイル一覧取得結果のスライス | \[\]types.Object | プレフィックスに合致するオブジェクトのリスト。 |
| エラーオブジェクト | error | 取得に失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. 最大取得数（Y00_S3_MAX_KEY_NUM）ずつ、プレフィックスに合致するオブジェクトを取得する。
2. すべてのオブジェクトを取得するまで繰り返し、取得したリストを返す。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | バケット名が空 | 引数チェックエラー |
| 2 | S3へのリクエストに失敗した | S3から返されたエラー |

#### S3Accessor.ListKeys

指定されたプレフィックスに合致するオブジェクトのリストを、\[\]string形式で取得する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| バケット名 | string | 要 | 操作対象のバケット名。 |
| 取得対象の条件となるオブジェクトキーのプレフィックス | string | 要 | 条件なし（バケット内すべて）とする場合は、空文字（""）を指定する。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| ファイル名のリスト | \[\]string | プレフィックスに合致するオブジェクトのキーのリスト。 |
| エラーオブジェクト | error | 取得に失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. Listでオブジェクトのリストを取得し、各オブジェクトのキーのリストを返す。

##### 例外

Listと同じ（「[S3Accessor.List](#s3accessorlist)」を参照）。

#### アップロード（S3Accessor）

S3Accessorのアップロードの各メソッドは、指定されたS3バケットのパスにデータをアップロードする。データサイズが5MiB以上の場合は、自動的にマルチパートアップロードを行う。各メソッドの仕様を以下に示す。

##### 事前条件

なし。

##### 入力情報

各メソッドは次の引数を受け取る。

| メソッド | 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- | --- |
| 共通 | バケット名 | string | 要 | アップロード先のバケット名。 |
| 共通 | ファイル名を含めたアップロード先のパス | string | 要 | アップロード先のパス。 |
| Upload | コンテント | \[\]byte | 要 | アップロードするデータ。 |
| UploadFile | アップロードしたいファイルのパス | string | 要 | アップロードするファイルのパス。 |
| UploadFromReader | アップロードしたいデータが含まれるReader | io.Reader | 要 | アップロードするデータのReader。引数のReaderは、呼び出し元でクローズすること。 |
| UploadString | コンテント | string | 要 | アップロードする文字列データ。 |
| UploadStringWithOwnerFullControl | コンテント | string | 要 | アップロードする文字列データ。「FULL_CONTROL」のACLオプション付きでアップロードする。 |
| UploadWithOwnerFullControl | コンテント | \[\]byte | 要 | アップロードするデータ。「FULL_CONTROL」のACLオプション付きでアップロードする。 |
| 共通 | 排他オプション | ...ConditionOption（可変長） | 不要 | 省略時は排他しない。既存オブジェクトのETagの指定、または新規作成のみの指定のいずれかを指定する（「[排他制御（更新系の操作）](#排他制御更新系の操作)」を参照）。 |

##### 出力情報

各メソッド共通。

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | アップロードに失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. UploadFileはファイルを開き、Upload・UploadStringはデータをReaderに変換して、アップロードするデータを準備する。
2. 排他オプションが指定された場合は、条件（If-MatchまたはIf-None-Match）を設定する。
3. アップロードする。UploadStringWithOwnerFullControlとUploadWithOwnerFullControlは、「FULL_CONTROL」のACLオプションを付けてアップロードする。データサイズがパートサイズ（Y00_S3_UPLOAD_PART_SIZE_MIB）以上の場合は、マルチパートアップロードを行う。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | 必須の引数が空 | 引数チェックエラー |
| 2 | アップロードするファイルを開けない（UploadFile） | エラーオブジェクト |
| 3 | 排他の条件を満たさない（412 Precondition Failed） | S3から返されたエラー |
| 4 | 条件付きの操作が競合した（409 ConditionalRequestConflict） | S3から返されたエラー |
| 5 | S3へのリクエストに失敗した | S3から返されたエラー |

#### 補償トランザクション付きのアップロード（TransactionalS3Accessor）

TransactionalS3Accessorのアップロードの各メソッドは、対応するS3Accessorのアップロードと同じ処理でアップロードし、エラー時に補償トランザクションで、アップロードしたデータを削除する（【[FW_G_BACKEND_08 トランザクション管理](./FW_G_BACKEND_08_トランザクション管理_ソフトウェアフレームワーク機能設計書.md)】を参照）。

##### 事前条件

- アップロード先のバケットで、バージョニングが有効であること。
- TransactionManagerのトランザクション内（ExecuteTransactionに渡すビジネスロジックの中）で呼び出すこと。

##### 入力情報

各メソッドの引数は、対応するS3Accessorのメソッドと同じ（「[アップロード（S3Accessor）](#アップロードs3accessor)」を参照）。

| メソッド | 対応するS3Accessorのメソッド | コンテントの型 |
| --- | --- | --- |
| UploadCompensatingTransaction | Upload | \[\]byte |
| UploadFileCompensatingTransaction | UploadFile | string（アップロードしたいファイルのパス） |
| UploadFromReaderCompensatingTransaction | UploadFromReader | io.Reader（アップロードしたいデータが含まれるReader） |
| UploadStringCompensatingTransaction | UploadString | string |
| UploadStringWithOwnerFullControlCompensatingTransaction | UploadStringWithOwnerFullControl | string |
| UploadWithOwnerFullControlCompensatingTransaction | UploadWithOwnerFullControl | \[\]byte |

##### 出力情報

各メソッド共通。

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | アップロードに失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. 対応するアップロード結果を返すアップロード（RetOutput系）を呼び出して、アップロードする。
2. アップロード結果のバージョンIDを、補償トランザクションの対象としてトランザクションに登録する。
3. トランザクションがエラーで終了した場合は、登録したバージョンのデータを削除する。

##### 例外

| No | 発生条件 | 返すエラー |
| --- | --- | --- |
| 1 | アップロードに失敗した | 対応するアップロードのエラー。システムエラーとしてハンドリングすること。 |

#### アップロード結果を返すアップロード（S3Accessor）

S3Accessorのアップロード結果を返す各メソッド（RetOutput系）は、対応するアップロードと同じ処理でアップロードし、アップロード結果を返す。補償トランザクション付きのアップロードから呼び出すことを想定しているため、業務からは呼び出さないこと。

##### 事前条件

なし。

##### 入力情報

各メソッドの引数は、対応するメソッドと同じ（「[アップロード（S3Accessor）](#アップロードs3accessor)」を参照）。

| メソッド | 対応するメソッド | 呼び出し元の補償トランザクション付きのアップロード |
| --- | --- | --- |
| UploadRetOutput | Upload | UploadCompensatingTransaction |
| UploadFileRetOutput | UploadFile | UploadFileCompensatingTransaction |
| UploadFromReaderRetOutput | UploadFromReader | UploadFromReaderCompensatingTransaction |
| UploadStringRetOutput | UploadString | UploadStringCompensatingTransaction |
| UploadStringWithOwnerFullControlRetOutput | UploadStringWithOwnerFullControl | UploadStringWithOwnerFullControlCompensatingTransaction |
| UploadWithOwnerFullControlRetOutput | UploadWithOwnerFullControl | UploadWithOwnerFullControlCompensatingTransaction |

##### 出力情報

各メソッド共通。

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| アップロード結果 | \*manager.UploadOutput | アップロードの結果（バージョンID等）。 |
| エラーオブジェクト | error | アップロードに失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. 対応するメソッドと同じ処理でアップロードし、アップロード結果を返す。

##### 例外

対応するメソッドと同じ（「[アップロード（S3Accessor）](#アップロードs3accessor)」を参照）。

#### マルチパートアップロードの個別操作（S3Accessor）

マルチパートアップロードの開始、パートのアップロード、完了、中止を個別に行う。通常のアップロードでは、5MiB以上のデータは透過的にマルチパートアップロードで送信されるため、これらのメソッドを使う必要はない。パートの分割を業務側で制御する場合に使用する。

##### 事前条件

- UploadPart、CompleteMultipartUpload、AbortMultipartUploadは、CreateMultipartUploadで取得したアップロード情報を指定すること。

##### 入力情報

| メソッド | 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- | --- |
| CreateMultipartUpload | バケット名 | string | 要 | アップロード先のバケット名。 |
| CreateMultipartUpload | キー | string | 要 | アップロード先のオブジェクトのキー。 |
| UploadPart | パート番号 | int32 | 要 | アップロードするパートの番号。 |
| UploadPart | アップロード情報 | \*MultipartUploadPartInfo | 要 | CreateMultipartUploadで取得したアップロード情報。 |
| UploadPart | データ | io.ReadSeeker | 要 | アップロードするパートのデータ。 |
| CompleteMultipartUpload | アップロード情報 | \*MultipartUploadPartInfo | 要 | CreateMultipartUploadで取得したアップロード情報。 |
| AbortMultipartUpload | アップロード情報 | \*MultipartUploadPartInfo | 要 | CreateMultipartUploadで取得したアップロード情報。 |

MultipartUploadPartInfoの定義を以下に示す。

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| BucketName | string | バケット名 |
| KeyPath | string | オブジェクトのキー |
| UploadId | string | マルチパートアップロードのID |
| PartsETags | \[\]types.CompletedPart | アップロード済みのパートの情報 |

##### 出力情報

| メソッド | 項目名 | 型 | 説明 |
| --- | --- | --- | --- |
| CreateMultipartUpload | アップロード情報 | \*MultipartUploadPartInfo | 開始したマルチパートアップロードの情報。 |
| UploadPart | パートのアップロード結果 | \*s3.UploadPartOutput | AWS SDKの結果。 |
| CompleteMultipartUpload | 完了の結果 | \*s3.CompleteMultipartUploadOutput | AWS SDKの結果。 |
| AbortMultipartUpload | 中止の結果 | \*s3.AbortMultipartUploadOutput | AWS SDKの結果。 |
| 各メソッド共通 | エラーオブジェクト | error | 失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. CreateMultipartUploadで、マルチパートアップロードを開始し、アップロード情報を返す。
2. UploadPartで、パートをアップロードし、アップロード情報にパートの情報を追加する。
3. CompleteMultipartUploadで、アップロードしたパートを結合して完了する。途中で中止する場合は、AbortMultipartUploadを呼び出す。

##### 例外

- AWS SDKの呼び出しに失敗した場合はエラーを返す。

#### S3Accessor.SelectObjectContent

SQL式でオブジェクトの内容を抽出する（S3 Select）。対象のオブジェクトはヘッダ行のないCSVとし、結果はすべての値をクオート文字で囲んだCSVで返す。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| バケット名 | string | 要 | 対象のバケット名。 |
| キー | string | 要 | 対象のオブジェクトのキー。 |
| SQL式 | string | 要 | 抽出に使用するSQL式。 |
| クオート文字 | string | 要 | 結果のCSVの値を囲むクオート文字。 |
| 開始バイト | int | 要 | 抽出の対象とする範囲の開始位置（バイト）。0以上とする。 |
| 終了バイト | int | 要 | 抽出の対象とする範囲の終了位置（バイト）。開始バイト以上とする。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 抽出結果 | \*s3.SelectObjectContentOutput | AWS SDKの結果。 |
| エラーオブジェクト | error | 失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. 引数を確認する。バケット名、キー、SQL式、クオート文字のいずれかが空の場合、または範囲が不正な場合はエラーを返す。
2. 指定した範囲を対象に、SQL式でオブジェクトの内容を抽出して返す。

##### 例外

- バケット名、キー、SQL式、クオート文字のいずれかが空の場合はエラーを返す。
- 開始バイト・終了バイトが0未満の場合、または終了バイトが開始バイトより小さい場合はエラーを返す。
- AWS SDKの呼び出しに失敗した場合はエラーを返す。

#### NewS3Accessor

S3Accessorを生成する。ソフトウェアフレームワーク内（TransactionalS3Accessorの生成、テスト支援）で使用する。業務からは呼び出さないこと。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| logger | logging.Logger | 要 | ロガー。 |
| config | apconfig.Config | 要 | 設定値。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| S3アクセサ | S3Accessor | S3にアクセスするインタフェース。 |
| エラーオブジェクト | error | 生成に失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. 設定値を基にS3のクライアントを生成し、S3Accessorとして返す。

##### 例外

- S3のクライアントの生成に失敗した場合はエラーを返す。

#### NewTransactionalS3Accessor

TransactionalS3Accessorを生成する。ApplicationContextが初期化時に使用する。業務からは呼び出さないこと。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| cfg | apconfig.Config | 要 | 設定値。 |
| log | logging.Logger | 要 | ロガー。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| S3トランザクションアクセサ | TransactionalS3Accessor | 補償トランザクション付きでS3にアクセスするインタフェース。 |
| エラーオブジェクト | error | 生成に失敗した場合のエラー。成功した場合はnil。 |

##### 処理ロジック

1. NewS3AccessorでS3Accessorを生成し、それを保持したTransactionalS3Accessorを返す。

##### 例外

- S3Accessorの生成に失敗した場合はエラーを返す。

#### トランザクションの開始・終了（TransactionalS3Accessor）

補償トランザクションの登録先となるトランザクションを設定・解除する。トランザクション管理（TransactionManager）がトランザクションの開始時と終了時に呼び出す。業務からは呼び出さないこと。

##### 事前条件

なし。

##### 入力情報

| メソッド | 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- | --- |
| StartTransaction | トランザクション | Transaction | 要 | 補償トランザクションの登録先となるトランザクション。 |
| EndTransaction | なし | - | - | - |

##### 出力情報

なし。

##### 処理ロジック

1. StartTransactionで、引数のトランザクションを保持する。
2. EndTransactionで、保持したトランザクションを解除する。

##### 例外

なし。

#### TransactionalS3Accessor.DeleteCompensatingTransaction

トランザクションに登録したファイルを、バージョンを指定して削除する（補償トランザクション）。トランザクション管理がロールバック時に呼び出す。業務からは呼び出さないこと。

##### 事前条件

- StartTransactionでトランザクションを設定していること。

##### 入力情報

なし。

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | 削除に失敗した場合のエラー。成功した場合、または登録したファイルがない場合はnil。 |

##### 処理ロジック

1. トランザクションに登録したファイルの情報（バケット名、キー、バージョンID）を取得する。登録がない場合は何もしない。
2. 登録した各ファイルを、DeleteByVersionIdで削除する。

##### 例外

- 削除に失敗した場合は、ERRORレベルのログ（E_FRAW_0010）を出力し、エラーを返す。残りのファイルは削除しない。

#### WithIfMatch／WithIfNoneMatch

更新系の関数に渡す排他オプションを生成する（「[排他制御（更新系の操作）](#排他制御更新系の操作)」を参照）。

##### 事前条件

- WithIfMatchに渡すETagは、GetMetadataで取得していること。

##### 入力情報

| 関数 | 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- | --- |
| WithIfMatch | etag | string | 要 | 既存オブジェクトのETag。 |
| WithIfNoneMatch | なし | - | - | - |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 排他オプション | ConditionOption | 更新系の関数に渡す排他オプション。 |

##### 処理ロジック

1. WithIfMatchは、ETagの一致を条件とする排他オプションを返す。アップロードでは「If-Match」、コピーではコピー元に対する「x-amz-copy-source-if-match」を設定する。
2. WithIfNoneMatchは、オブジェクトが存在しないことを条件とする排他オプションを返す。アップロードでは「If-None-Match」を設定する。

##### 例外

なし。条件を満たさない場合のエラーは、排他オプションを渡した更新系の関数が返す。

#### DownloadAllVersionsToDirectoryOutput

DownloadAllVersionsToDirectoryで返す、ダウンロードしたファイルの情報の構造体。

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| FilePath | string | 保存したファイルのパス |
| Key | string | オブジェクトのキー |
| VersionId | string | バージョンID |
| LastModified | time.Time | 最終更新日時 |
| Size | int64 | サイズ（バイト） |
| IsLatest | bool | 最新のバージョンかどうか |
| ETag | string | ETag |

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| Y00_S3_LOCAL_ENDPOINT（ローカルエンドポイントURL） | 不要 | ローカルで使用するS3のエンドポイントURL（例：AWS Emulatorの`https://127.0.0.1:9297`）。設定されている場合はローカル実行とみなし、接続先、パススタイルでのアクセス、認証情報、CA証明書、リージョンをローカル用に設定する。 | - | 取得元：設定ファイル（ローカル実行時のみ使用） |
| Y00_S3_LOCAL_CREDENTIALS_FILE（ローカル認証情報ファイルパス） | 不要 | ローカル実行時に認証情報を読み込むファイルのパス（AWS Emulatorが起動時に生成する`emulator_credentials`）。ローカルエンドポイントURLが設定されている場合のみ使用する。 | ローカルエンドポイントURLのポートから導出する`~/.aws/emulator/<ポート>/emulator_credentials` | 取得元：設定ファイル（ローカル実行時のみ使用） |
| Y00_S3_LOCAL_CA_BUNDLE（ローカルCA証明書パス） | 不要 | ローカル実行時にHTTPSで接続するためのCA証明書のパス（AWS Emulatorが生成する`ca.pem`）。ローカルエンドポイントURLが設定されている場合のみ使用する。 | ローカルエンドポイントURLのポートから導出する`~/.aws/emulator/<ポート>/ca.pem` | 取得元：設定ファイル（ローカル実行時のみ使用） |
| Y00_S3_LOCAL_REGION（ローカルリージョン） | 不要 | ローカル実行時に使用するリージョン。ローカルエンドポイントURLが設定されている場合のみ使用する。 | ap-northeast-1 | 取得元：設定ファイル（ローカル実行時のみ使用） |
| Y00_S3_UPLOAD_PART_SIZE_MIB（マルチパートアップロードパートサイズ） | 不要 | マルチパートアップロードで使用するパートサイズ（MiB）。最小5MiBのため、5以上の値を指定すること。 | 5 | 取得元：AppConfig |
| Y00_S3_DOWNLOAD_PART_SIZE_MIB（マルチパートダウンロードパートサイズ） | 不要 | マルチパートダウンロードで使用するパートサイズ（MiB）。最小5MiBのため、5以上の値を指定すること。 | 5 | 取得元：AppConfig |
| Y00_S3_UPLOAD_CONCURRENCY（アップロード並列数） | 不要 | アップロード時の並列数。 | 5 | 取得元：AppConfig |
| Y00_S3_DOWNLOAD_CONCURRENCY（ダウンロード並列数） | 不要 | ダウンロード時の並列数。 | 5 | 取得元：AppConfig |
| Y00_S3_MAX_KEY_NUM（最大取得数） | 不要 | ListやCopy関数でS3から一度に取得できる数。最大1000。 | 1000 | 取得元：AppConfig |

## 利用例

本機能の利用例を以下に示す。

### 初期化処理

ApplicationContextのGetS3Accessor関数を呼び出してS3Accessorを取得し、ビジネスロジックに渡す。

```golang
package main

import (
    // 省略...

    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/component"
)

// 業務の初期化処理
func initBiz(ac component.ApplicationContext, r *gin.Engine) {

    // 省略...

    // サービスの作成
    // ApplicationContextのGetS3Accessor関数を呼び出してS3Accessorを取得し、コンポーネントにDIする
    todoService := service.New(ac.GetLogger(), ac.GetApConfig(), todoRepository, asyncMessageRepository, ac.GetS3Accessor())

    // 省略...
}
```

### ダウンロード

\[\]byte、string、ファイル、Readerの各形式でダウンロードする例と、バイト範囲の取得、全バージョンのダウンロードの例を示す。

```golang
    // バケット名
    var bucketName string = "bucket-name"
    // S3バケットからダウンロードしたいファイルのパス
    var keyPath string = "dir/samplefile.txt"

    // []byteでダウンロード
    data, err := ts.s3Accessor.Download(bucketName, keyPath)
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }

    // stringでダウンロード
    str, err := ts.s3Accessor.DownloadAsString(bucketName, keyPath)
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }

    // fileでダウンロード
    // 出力先ファイルの作成
    filepath := filepath.Join(os.TempDir(), fmt.Sprintf("sample-api-go_%s.tmp", ts.uuid.GetUuid()))
    // ダウンロード
    err = ts.s3Accessor.DownloadToFile(bucketName, keyPath, filepath)
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }
    // 省略...任意の処理
    // 不要ファイルの削除
    err = os.Remove(filepath)
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }

    // Readerでダウンロード
    reader, err := ts.s3Accessor.DownloadAsReader(bucketName, keyPath)
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }
    // 省略...任意の処理
    // Reader終了処理
    err = reader.Close()
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }

    // 一部だけダウンロード
    // offsetを12として、36バイトダウンロードする例
    readAtData := make([]byte, 36)
    _, err = ts.s3Accessor.ReadAt(bucketName, keyPath, readAtData, 12)
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }

    // 全バージョンダウンロード
    tmpPath, err := os.MkdirTemp("", "sample-api-go")
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }
    downloadAllVersionsToDirectoryOutput, err := ts.s3Accessor.DownloadAllVersionsToDirectory(bucketName, keyPath, tmpPath)
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }
    for i, output := range downloadAllVersionsToDirectoryOutput {
        ts.log.Debug("%3d: filepath: %s, versionId: %s, lastModified: %v", i+1, output.FilePath, output.VersionId, output.LastModified)
    }

    // 省略...
```

### アップロード

\[\]byte、string、ファイル、Readerの各形式でアップロードする例を示す。

```golang
    // アップロードデータ
    var json []byte
    // アップロードファイルパス
    var filepath string

    // 省略...

    // []byteでアップロード
    err = ts.s3Accessor.Upload(bucketName, fmt.Sprintf("sample-api-go/%s.json", todo.Id), json)
    if err != nil {
        return customerrors.NewSystemError(err, message.E_EX_9001)
    }
    // stringでアップロード
    err = ts.s3Accessor.UploadString(bucketName, fmt.Sprintf("sample-api-go/%s_string.json", todo.Id), string(json))
    if err != nil {
        return customerrors.NewSystemError(err, message.E_EX_9001)
    }
    // string（FullACL）でアップロード
    err = ts.s3Accessor.UploadStringWithOwnerFullControl(bucketName, fmt.Sprintf("sample-api-go/%s_string_fullacl.json", todo.Id), string(json))
    if err != nil {
        return customerrors.NewSystemError(err, message.E_EX_9001)
    }

    // fileでアップロード
    err = ts.s3Accessor.UploadFile(bucketName, fmt.Sprintf("sample-api-go/%s_file.json", todo.Id), filepath)
    if err != nil {
        return customerrors.NewSystemError(err, message.E_EX_9001)
    }
    // Readerでアップロード
    reader, err := os.Open(filepath)
    if err != nil {
        return customerrors.NewSystemError(err, message.E_EX_9001)
    }
    err = ts.s3Accessor.UploadFromReader(bucketName, fmt.Sprintf("sample-api-go/%s_reader.json", todo.Id), reader)
    if err != nil {
        return customerrors.NewSystemError(err, message.E_EX_9001)
    }
    err = reader.Close()
    if err != nil {
        return customerrors.NewSystemError(err, message.E_EX_9001)
    }

    // 省略...
```

### アップロード（補償トランザクション）

エラー時に補償トランザクションで、アップロードしたデータを削除する。補償トランザクション用のアップロードはバージョン情報を用い、アップロードしたバージョンのデータを削除する。そのため、バージョニングが有効なバケットでのみ利用できる。

補償トランザクション用のアップロードには、transaction.TransactionalS3Accessorを利用する。

```golang
    type sampleServiceImpl struct {
        // 省略...
        s3Accessor transaction.TransactionalS3Accessor
    }

    // アップロードデータ
    var json []byte
    // アップロードファイルパス
    var filepath string

    // 省略...

    // []byteでアップロード
    err = ts.s3Accessor.UploadCompensatingTransaction(bucketName, fmt.Sprintf("sample-api-go/%s.json", todo.Id), json)
    if err != nil {
        return customerrors.NewSystemError(err, message.E_EX_9001)
    }
    // stringでアップロード
    err = ts.s3Accessor.UploadStringCompensatingTransaction(bucketName, fmt.Sprintf("sample-api-go/%s_string.json", todo.Id), string(json))
    if err != nil {
        return customerrors.NewSystemError(err, message.E_EX_9001)
    }
    // string（FullACL）でアップロード
    err = ts.s3Accessor.UploadStringWithOwnerFullControlCompensatingTransaction(bucketName, fmt.Sprintf("sample-api-go/%s_string_fullacl.json", todo.Id), string(json))
    if err != nil {
        return customerrors.NewSystemError(err, message.E_EX_9001)
    }

    // fileでアップロード
    err = ts.s3Accessor.UploadFileCompensatingTransaction(bucketName, fmt.Sprintf("sample-api-go/%s_file.json", todo.Id), filepath)
    if err != nil {
        return customerrors.NewSystemError(err, message.E_EX_9001)
    }
    // Readerでアップロード
    reader, err := os.Open(filepath)
    if err != nil {
        return customerrors.NewSystemError(err, message.E_EX_9001)
    }
    err = ts.s3Accessor.UploadFromReaderCompensatingTransaction(bucketName, fmt.Sprintf("sample-api-go/%s_reader.json", todo.Id), reader)
    if err != nil {
        return customerrors.NewSystemError(err, message.E_EX_9001)
    }
    err = reader.Close()
    if err != nil {
        return customerrors.NewSystemError(err, message.E_EX_9001)
    }

    // 省略...
```

### 情報取得、存在チェック

オブジェクトの一覧の取得、存在チェック、ファイルサイズの取得の例を示す。

```golang
    // 省略...

    // バケット名
    var bucketName string = "bucket-name"
    // 操作対象ファイルパス
    var keyPath string = "dir/samplefile.txt"

    // オブジェクト一覧取得
    // sample-api-goをプレフィックスとして、オブジェクト名の一覧を取得する
    list, err := ts.s3Accessor.ListKeys(bucketName, "sample-api-go")
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }

    // 存在チェック
    exists, err := ts.s3Accessor.Exists(bucketName, keyPath)
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }
    if !exists {
        // 存在しない場合、業務エラー
        return nil, customerrors.NewBusinessError(message.W_EX_8002, todoId)
    }

    // ファイルサイズ取得
    size, err := ts.s3Accessor.GetSize(bucketName, keyPath)
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }

    // 省略...
```

### コピー

同一バケット内と異なるバケット間で、ファイルとフォルダをコピーする例を示す。

```golang
    // バケット名
    var bucketName string = "bucket-name"
    var bucketName2 string = "bucket-name2"
    // コピー元ファイルパス
    var keyPath string = "dir/samplefile.txt"

    // ファイルコピー（同一バケット内）
    err = ts.s3Accessor.Copy(bucketName, keyPath, keyPath+".copy")
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }

    // フォルダコピー（同一バケット内）
    // sample-api-goフォルダの配下のファイルとフォルダすべてを対象として、sample-api-go-2フォルダにコピー
    err = ts.s3Accessor.CopyFolder(bucketName, "sample-api-go", "sample-api-go-2", true)
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }

    // ファイルコピー（異なるバケット間）
    err = ts.s3Accessor.CopyAcrossBuckets(bucketName, keyPath, bucketName2, "ap-kiban/appbase/"+keyPath+".copy")
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }

    // フォルダコピー（異なるバケット間）
    err = ts.s3Accessor.CopyFolderAcrossBuckets(bucketName, "sample-api-go", bucketName2, "ap-kiban/appbase/sample-api-go", true)
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }
```

### 削除

ファイル、全バージョン、フォルダを削除する例を示す。

```golang
    // バケット名
    var bucketName string = "bucket-name"
    // 削除対象ファイルパス
    var keyPath string = "dir/samplefile.txt"

    // ファイル削除
    err = ts.s3Accessor.Delete(bucketName, keyPath)
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }

    // 全バージョン削除
    err = ts.s3Accessor.DeleteAllVersions(bucketName, keyPath)
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }

    // フォルダ削除
    // sample-api-go-2フォルダおよび中に含まれるすべてのファイルとフォルダを削除する。
    err = ts.s3Accessor.DeleteFolder(bucketName, "sample-api-go-2", true)
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }
```

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

未完了のマルチパートアップロード、保持期間を超えたオブジェクト、および過去バージョンを自動で削除するためのライフサイクルポリシーは、システム基盤側でS3バケットに設定すること。

### 利用するDBテーブル

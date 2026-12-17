# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_14：オブジェクトストレージアクセス）

## 機能概要

### 概要

本機能は、APサーバが実行されているコンテナ内のファイルシステムと、ネットワーク上に存在するオブジェクトストレージ間での、ファイル操作機能を提供する。

オブジェクトストレージとしてはAmazon S3（以降S3と呼称）を利用することを想定している。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 一覧取得 | [ObjectStorageAccessor.list(String bucket, String prefix)メソッド](#objectstorageaccessor.liststring-bucket-string-prefixメソッド) | 指定されたオブジェクトキーに前方一致するオブジェクトの一覧を取得する |
| 存在確認 | [ObjectStorageAccessor.exists(String bucket, String key)メソッド](#objectstorageaccessor.existsstring-bucket-string-keyメソッド) | 指定されたオブジェクトが存在するかどうかを取得する。 |
| ファイルダウンロード | [ObjectStorageAccessor.downloadFile(String bucket, String key, String downloadFilePath)メソッド](#objectstorageaccessor.downloadfilestring-bucket-string-key-string-downloadfilepathメソッド) | 指定されたオブジェクトをダウンロードする。 |
| ディレクトリダウンロード | [ObjectStorageAccessor.downloadDirectory(String bucket, String prefix, String downloadDirectoryPath)メソッド](#objectstorageaccessor.downloaddirectorystring-bucket-string-prefix-string-downloaddirectorypathメソッド) | 指定されたディレクトリをダウンロードする。 |
| ファイルアップロード | [ObjectStorageAccessor.uploadFile(String bucket, String key, String uploadFilePath)メソッド](#objectstorageaccessor.uploadfilestring-bucket-string-key-string-uploadfilepathメソッド) | 指定されたオブジェクトをアップロードする。 |
| ディレクトリアップロード | [ObjectStorageAccessor.uploadDirectory(String bucket, String prefix, String uploadDirectoryPath)メソッド](#objectstorageaccessor.uploaddirectorystring-bucket-string-prefix-string-uploaddirectorypathメソッド) | 指定されたディレクトリをアップロードする。 |
| ファイル削除（復元可） | [ObjectStorageAccessor.deleteFile(String bucket, String key)メソッド](#objectstorageaccessor.deletefilestring-bucket-string-keyメソッド) | 指定されたオブジェクトを削除する。バージョニングによる復元が可能。 |
| ファイル削除（復元不可） | [ObjectStorageAccessor.deleteFileAllVersions(String bucket, String key)メソッド](#objectstorageaccessor.deletefileallversionsstring-bucket-string-keyメソッド) | 指定されたオブジェクトを完全に削除する。バージョニングによる復元は行えない。 |
| ディレクトリ削除 | [ObjectStorageAccessor.deleteDirectory(String bucket, String prefix)メソッド](#objectstorageaccessor.deletedirectorystring-bucket-string-prefixメソッド) | 指定されたディレクトリを削除する。 |
| ファイルコピー | [ObjectStorageAccessor.copyFile(String bucket, String sourceKey, String destinationKey)メソッド](#objectstorageaccessor.copyfilestring-bucket-string-sourcekey-string-destinationkeyメソッド) | S3間でのオブジェクトコピーを行う。 |
| 別バケットへのファイルコピー | [ObjectStorageAccessor.copyFile(String sourceBucket, String sourceKey, String destinationBucket, String destinationKey)メソッド](#objectstorageaccessor.copyfilestring-sourcebucket-string-sourcekey-string-destinationbucket-string-destinationkeyメソッド) | 異なるバケットに対して、S3間でのオブジェクトコピーを行う。 |
| ディレクトリコピー | [ObjectStorageAccessor.copyDirectory(String bucket, String sourcePrefix, String destinationPrefix)メソッド](#objectstorageaccessor.copydirectorystring-bucket-string-sourceprefix-string-destinationprefixメソッド) | S3間でのディレクトリトコピーを行う。 |
| 別バケットへのディレクトリコピー | [ObjectStorageAccessor.copyDirectory(String sourceBucket, String sourcePrefix, String destinationBucket, String destinationPrefix)メソッド](#objectstorageaccessor.copydirectorystring-sourcebucket-string-sourceprefix-string-destinationbucket-string-destinationprefixメソッド) | 異なるバケットに対して、S3間でのディレクトリコピーを行う。 |
| メタデータ取得 | [ObjectStorageAccessor.getMetaData(String bucket, String key)メソッド](#objectstorageaccessor.getmetadatastring-bucket-string-keyメソッド) | 指定されたオブジェクトのメタデータを取得する。 |
| ファイルサイズ取得 | [ObjectStorageAccessor.getFileSize(String bucket, String key)メソッド](#objectstorageaccessor.getfilesizestring-bucket-string-keyメソッド) | 指定されたオブジェクトのファイルサイズを取得する。 |
| タグ情報取得 | [ObjectStorageAccessor.getTags(String bucket, String key)メソッド](#objectstorageaccessor.gettagsstring-bucket-string-keyメソッド) | 指定されたオブジェクトのタグ情報を取得する。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| software.amazon.awssdk<br>:s3 | S3と連携するためのライブラリ。オブジェクトストレージの操作を容易にする。<br>AWS SDKのライブラリはバージョン2を利用する。 |
| software.amazon.awssdk<br>:s3-transfer-manager | S3と連携する際の高レベルなAPIのライブラリ。大容量ファイルのアップロードやダウンロードを簡素化する。 |
| ファイルアクセス機能 | 製造・単体テスト環境でのダミー機能であるMinIOを利用する際、マウント先のディレクトリ準備に利用する。 |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

```mermaid
flowchart LR

    classDef lib fill:#D9D9D9,stroke:#000000,color:#000000
    classDef impl fill:#FFC000,stroke:#000000,color:#000000
    classDef biz fill:#A9D18E,stroke:#000000,color:#000000


    subgraph MAIN[" "]
        direction LR
        subgraph gyomu["業務プロジェクト"]
            ServiceImpl["(ServiceImpl)"]:::biz
        end
        subgraph awssdk["software.amazon.awssdk.*.S3"]
            MPC["MultipartS3AsyncClient"]:::lib
            GTM["GenericS3TransferManager"]:::lib
            S3AC["S3AsyncClient"]:::lib
            STM["S3TransferManager"]:::lib
        end
        subgraph fw["ソフトウェアフレームワーク"]
            OSA["ObjectStorageAccessor"]:::impl
        end
        S3[("S3")]

        ServiceImpl --> OSA
        OSA --> MPC
        OSA --> GTM
        MPC --> S3AC
        GTM --> STM
        MPC --> S3
        GTM --> S3
    end

    subgraph LEGEND["凡例"]
        direction LR
        L1["ソフトウェアフレームワーク（ライブラリ利用）"]:::lib
        L2["ソフトウェアフレームワーク（実装）"]:::impl
        L3["業務コンポーネント（実装）"]:::biz
    end

    MAIN ~~~ LEGEND
    classDef invisible fill:transparent,stroke:transparent,color:transparent;
    class MAIN invisible

```

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| 業務PJ | ServiceImpl | 業務PJで実装するサービスクラス |
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.objectstorage | ObjectStorageAccessor | S3操作を行うインタフェース |
| software.amazon.awssdk<br>.services.s3 | S3AsyncClient | S3との非同期処理を行うSDKクライアントのインタフェース |
| software.amazon.awssdk<br>.services.s3.internal.multipart | MultipartS3AsyncClient | S3とのマルチパート接続を行うSDKクライアントの実装クラス |
| software.amazon.awssdk<br>.transfer.s3 | S3TransferManager | S3のディレクトリ操作を行う高次なSDKクライアントのインタフェース |
| software.amazon.awssdk<br>.transfer.s3 | GenericS3TransferManager | S3のディレクトリ操作を行うクラスに、実処理が定義されたクラスに処理を移譲する。 |

### 実現方式

本機能は、Amazonが提供するAWS SDKのライブラリを利用し、開発者が利用しやすいようにラッピングすることで機能提供を行う。\
AWS SDKについての概要は [AWS SDK S3のユーザーガイド](https://docs.aws.amazon.com/ja_jp/sdk-for-java/latest/developer-guide/java_s3_code_examples.html)を参照すること。

#### 認証

AWSへの認証には、ECSタスクロール又はLambda実行ロールを利用する。また、アクセス権限は必要な範囲に限定する。

#### S3とのファイル操作

オブジェクトストレージへのファイルアップロードやファイルダウンロードを行う際、オンメモリで作業を行うとメモリを圧迫してしまうため、ファイルのやりとりはファイルシステムを介して操作を行う。そのため、インプット情報にはファイルシステムのファイルパスとオブジェクトストレージ上のファイルパスを利用する。

なお、APサーバのコンテナ内のファイル操作は、並列実行による問題を防止するために処理ごとに一時フォルダを作成してファイル操作を行うが、一時フォルダの削除タイミングは呼び出し元の機能で責任を持つ。\
本機能では一時フォルダを含む各種フォルダの削除タイミングなどは考慮しない。

ファイルシステムのファイル操作については、「FW_J_COMMON_16_ファイルアクセス」のソフトウェアフレームワーク機能設計書を参照すること。

#### プロパティ管理

本機能では、標準利用するS3へのアクセスについて呼び出し側が意識しなくてもよいよう、「FW_J_BACKEND_11 プロパティ管理」の機能を利用して実装する。

#### 大容量ファイルのファイル連携

S3への1回のPUT処理において、アップロード可能な1オブジェクトのサイズは5GBが上限であるため、大容量ファイルをアップロードする場合は、マルチパートでの分割アップロードを行う。

ファイルのアップロードやダウンロードを行う際には、連携するファイルサイズなどを問わず、透過的にマルチパートとできるようAWS SDKのS3AsyncClientを利用する。

ディレクトリ単位でのダウンロードとアップロードについては、高次機能として提供されているS3TransferManagerを利用してマルチパート機能を実現する。

なお、マルチパートによるアップロード処理が失敗した場合、未完了のマルチパートアップロードが残る可能性があるため、ライフサイクルポリシーの設定を行い、自動で削除されるよう設定する。

#### 楽観排他

同じファイルを同時に更新するとき、S3上でコピー操作中にコピー元オブジェクトが更新されたときにエラーとするため、S3のETagを用いた楽観排他を行う。\
楽観排他にてエラーが発生した場合、S3上のファイルは更新が反映されていない状態となる。呼び出し元の処理にてどのような処理を行うべきか検討すること。

なお、ディレクトリ単位でのS3操作はETagの比較による作業遅延が大きくなるため、楽観排他は行わない。**ディレクトリのコピー／アップロードを実装する場合は、運用対処、業務仕様として、重複アップロードが発生しない仕組みを別に検討すること。**

ソフトウェアフレームワークの機能として提供する楽観排他の適用範囲について、以下の図にて示す。

```mermaid
sequenceDiagram
    participant Service
    participant OSA as オブジェクト<br>ストレージ<br>アクセス
    participant S3

    Note over Service,S3: 楽観排他対応範囲外
    activate Service
    Service->>OSA: バージョン取得
    activate OSA
    OSA->>S3: バージョン取得
    activate S3
    S3-->>OSA: 応答
    deactivate S3
    OSA-->>Service: 応答
    deactivate OSA
    Service->>OSA: ファイルアップロード
    activate OSA
    rect rgb(255, 230, 230)
    Note over OSA,S3: 楽観排他対応範囲
    OSA->>S3: Etag取得
    activate S3
    S3-->>OSA: 応答
    deactivate S3
    OSA->>S3: ファイルアップロード
    activate S3
    S3-->>OSA: 応答
    deactivate S3
    end
    OSA-->>Service: 応答
    deactivate OSA
    deactivate Service
```

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### オブジェクトストレージアクセス

##### ObjectStorageAccessor.getMetaData(String bucket, String key)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| バケット名 | bucket | String | \- |
| キー | key | String | \- |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| S3オブジェクトのメタデータ | headObjectResponse | HeadObjectResponse | \- |

###### 処理ロジック

1. 存在確認\
    指定されたオブジェクトが存在するかを確認するため、自クラスの存在確認（[ObjectStorageAccessor.exists(String bucket, String key)メソッド](#objectstorageaccessor.existsstring-bucket-string-keyメソッド)）を呼び出す。

2. メタデータ取得\
    S3のヘッダオブジェクトを取得する。

3. メタデータの返却\
    取得したヘッダオブジェクトを返却する。

###### 例外

- SystemException

  - S3操作によりエラーが発生したとき

  - 予期せぬエラーが発生したとき

##### ObjectStorageAccessor.exists(String bucket, String key)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| バケット名 | bucket | String | \- |
| キー | key | String | \- |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| チェック結果 | isExists | boolean | \- |

###### 処理ロジック

1. リストの取得\
    指定されたキーをprefixとして利用し、S3オブジェクトのリストを取得する。

    その際、該当するキー1件が取得できればよいため、ListObjectsV2Request.builder()にmaxKeys(1)の指定を行い、取得データの不要な増大を避ける。

2. キーの存在判定\
    リストの取得件数が0件の場合、戻り値をfalseとする。

    取得したS3オブジェクトのキーが、引数のkeyと一致した場合は戻り値をtrue、一致しない場合はfalseとする。

3. 存在確認結果の返却\
    前項で設定した戻り値を返却する。

###### 例外

- SystemException

  - S3操作によりエラーが発生したとき

  - 予期せぬエラーが発生したとき

##### ObjectStorageAccessor.list(String bucket, String prefix)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| バケット名 | bucket | String | \- |
| キー | prefix | String | \- |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| S3オブジェクトリスト | list | List\<S3Object\> | \- |

###### 処理ロジック

1. リストの取得\
    prefixと前方一致するキーのリストを取得する。

    その際、1000件以上のS3オブジェクトを一括で取得するため、Paginatorを利用する。

2. リストの返却\
    取得したS3オブジェクトのリストを返却する。

###### 例外

- SystemException

  - S3操作によりエラーが発生したとき

  - 予期せぬエラーが発生したとき

##### ObjectStorageAccessor.getFileSize(String bucket, String key)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| バケット名 | bucket | String | \- |
| キー | key | String | \- |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| ファイルサイズ（KiB） | fileSize | long | 端数は切り上げ |

###### 処理ロジック

1. メタデータ取得\
    S3のヘッダオブジェクトを取得する。

2. ファイルサイズをKiBへ変換\
    contentLengthを取得し、KiBで除算する。

3. 計算結果を返却する。

###### 例外

- SystemException

  - S3操作によりエラーが発生したとき

  - 予期せぬエラーが発生したとき

##### ObjectStorageAccessor.downloadFile(String bucket, String key, String downloadFilePath)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| バケット名 | bucket | String | \- |
| キー | key | String | \- |
| ダウンロードファイルパス | downloadFilePath | String | \- |

###### 出力情報

なし。

###### 処理ロジック

1. ファイルダウンロード\
    指定したダウンロードファイルパスに、指定されたキーのファイルをダウンロードする。

###### 例外

- SystemException

  - S3操作によりエラーが発生したとき

  - 予期せぬエラーが発生したとき

##### ObjectStorageAccessor.downloadDirectory(String bucket, String prefix, String downloadDirectoryPath)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| バケット名 | bucket | String | \- |
| プレフィックス | prefix | String | \- |
| ダウンロードディレクトリパス | downloadDirectoryPath | String | \- |

###### 出力情報

なし。

###### 処理ロジック

1. ディレクトリダウンロード\
    ダウンロードディレクトリパスに、指定されたプレフィックスのディレクトリをダウンロードする。

2. エラーの検知\
    スレッド内でエラーが発生しているかをチェックする。

3. 監視ログの出力とエラーのスロー\
    エラーがある場合は、監視ログを出力しエラーをスローする。

###### 例外

- SystemException

  - S3操作によりエラーが発生したとき

  - 予期せぬエラーが発生したとき

##### ObjectStorageAccessor.uploadFile(String bucket, String key, String uploadFilePath)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| バケット名 | bucket | String | \- |
| キー | key | String | \- |
| アップロードファイルパス | uploadFilePath | String | \- |

###### 出力情報

なし。

###### 処理ロジック

1. メタデータの取得\
    楽観排他に利用するETag取得のため、自クラスのメタデータ取得（[ObjectStorageAccessor.getMetaData(String bucket, String key)メソッド](#objectstorageaccessor.getmetadatastring-bucket-string-keyメソッド)）を呼び出す。

2. アップロードリクエストの作成\
    メタデータが取得できた場合は、アップロードリクエストのETagに取得結果を設定する。また、連携先システム（PMH共通）のS3バケットにACL設定がされていることを考慮し、フルコントロールのACLを付与する。

3. ファイルアップロード\
    アップロードファイルパスを指定されたキーにアップロードする。

###### 例外

- SystemException

  - S3操作によりエラーが発生したとき

  - 予期せぬエラーが発生したとき

##### ObjectStorageAccessor.uploadDirectory(String bucket, String prefix, String uploadDirectoryPath)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| バケット名 | bucket | String | \- |
| プレフィックス | prefix | String | \- |
| ディレクトリアップロードパス | uploadDirectoryPath | String | \- |

###### 出力情報

なし。

###### 処理ロジック

1. ディレクトリアップロード

    指定されたプレフィックスに、アップロードディレクトリパスのディレクトリをアップロードする。また、連携先システム（PMH共通）のS3バケットにACL設定がされていることを考慮し、アップロード時、フルコントロールのACLを付与する。

2. エラーの検知

    スレッド内でエラーが発生しているかをチェックする。

3. 監視ログの出力とエラーのスロー

    エラーがある場合は、監視ログを出力しエラーをスローする。

###### 例外

- SystemException

  - S3操作によりエラーが発生したとき

  - 予期せぬエラーが発生したとき

##### ObjectStorageAccessor.deleteFile(String bucket, String key)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| バケット名 | bucket | String | \- |
| キー | key | String | \- |

###### 出力情報

なし。

###### 処理ロジック

1. S3オブジェクトの削除

    指定されたキーを削除する。

###### 例外

- SystemException

  - S3操作によりエラーが発生したとき

  - 予期せぬエラーが発生したとき

##### ObjectStorageAccessor.deleteFileAllVersions(String bucket, String key)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| バケット名 | bucket | String | \- |
| キー | key | String | \- |

###### 出力情報

なし。

###### 処理ロジック

1. バージョン情報の取得

    指定されたキーのバージョンファイルをすべて取得する。

2. バージョン情報の取得確認

    取得結果が0件の場合は処理を終了する。

3. バージョンファイルの削除

    取得したバージョンファイルを削除する。

4. エラーの検知

    スレッド内でエラーが発生しているかをチェックする。

5. 監視ログの出力とエラーのスロー

    エラーがある場合は、監視ログを出力しエラーをスローする。

###### 例外

- SystemException

  - S3操作によりエラーが発生したとき

  - 予期せぬエラーが発生したとき

##### ObjectStorageAccessor.deleteDirectory(String bucket, String prefix)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| バケット名 | bucket | String | \- |
| プレフィックス | prefix | String | \- |

###### 出力情報

なし。

###### 処理ロジック

1. プレフィックスのチェック

    末尾がスラッシュで終了していない場合は、ディレクトリではないものと判断し処理を終了する。

2. 削除対象の取得

    削除対象のS3オブジェクトをリストで取得する。

3. ディレクトリ削除

    非同期でS3オブジェクトを削除し、エラーが発生した場合はエラーリストとして保持する。

4. エラーの検知

    非同期処理終了後、エラーリストを確認してエラーの発生をチェックする。

5. 監視ログの出力とエラーのスロー

    エラーがある場合は、監視ログを出力しエラーをスローする。

###### 例外

- IllegalArgumentException

  - プレフィックスの末尾にスラッシュが指定されていないとき

- SystemException

  - S3操作によりエラーが発生したとき

  - 予期せぬエラーが発生したとき

##### ObjectStorageAccessor.copyFile(String bucket, String sourceKey, String destinationKey)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| コピー元バケット名 | bucket | String | \- |
| コピー元キー | sourceKey | String | \- |
| コピー先キー | destinationKey | String | \- |

###### 出力情報

なし。

###### 処理ロジック

1. ファイルコピー\
    コピー先バケットにコピー元バケットを指定し、別バケットへのファイルコピー（[ObjectStorageAccessor.copyFile(String sourceBucket, String sourceKey, String destinationBucket, String destinationKey)メソッド](#objectstorageaccessor.copyfilestring-sourcebucket-string-sourcekey-string-destinationbucket-string-destinationkeyメソッド)）を呼び出す。

###### 例外

- SystemException

  - S3操作によりエラーが発生したとき

  - 予期せぬエラーが発生したとき

##### ObjectStorageAccessor.copyFile(String sourceBucket, String sourceKey, String destinationBucket, String destinationKey)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| コピー元バケット名 | sourceBucket | String | \- |
| コピー元キー | sourceKey | String | \- |
| コピー先バケット名 | destinationBucket | String | \- |
| コピー先キー | destinationKey | String | \- |

###### 出力情報

なし。

###### 処理ロジック

1. コピー元ファイルのメタデータを取得

    楽観排他に利用するETag取得のため、メタデータを取得する。

2. コピーリクエストの作成

    メタデータが取得できた場合は、コピーリクエストのETagに取得結果を設定する。また、連携先システム（PMH共通）のS3バケットにACL設定がされていることを考慮し、フルコントロールのACLを付与する。

3. ファイルコピー

    コピー元のS3オブジェクトをコピー先にコピーする。

###### 例外

- SystemException

  - S3操作によりエラーが発生したとき

  - 予期せぬエラーが発生したとき

##### ObjectStorageAccessor.copyDirectory(String bucket, String sourcePrefix, String destinationPrefix)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| コピー元バケット名 | bucket | String | \- |
| コピー元プレフィックス | sourcePrefix | String | \- |
| コピー先プレフィックス | destinationPrefix | String | \- |

###### 出力情報

なし。

###### 処理ロジック

1. ディレクトリコピー

    コピー先バケットにコピー元バケットを指定し、別バケットへのディレクトリコピー（[ObjectStorageAccessor.copyDirectory(String sourceBucket, String sourcePrefix, String destinationBucket, String destinationPrefix)メソッド](#objectstorageaccessor.copydirectorystring-sourcebucket-string-sourceprefix-string-destinationbucket-string-destinationprefixメソッド)）を呼び出す。また、連携先システム（PMH共通）のS3バケットにACL設定がされていることを考慮し、コピー先オブジェクトにフルコントロールのACLを付与する。

###### 例外

- IllegalArgumentException

  - コピー元プレフィックスの末尾にスラッシュが指定されていないとき

  - コピー先プレフィックスの末尾にスラッシュが指定されていないとき

- SystemException

  - S3操作によりエラーが発生したとき

  - 予期せぬエラーが発生したとき

##### ObjectStorageAccessor.copyDirectory(String sourceBucket, String sourcePrefix, String destinationBucket, String destinationPrefix)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| コピー元バケット名 | sourceBucket | String | \- |
| コピー元プレフィックス | sourcePrefix | String | \- |
| コピー先バケット名 | destinationBucket | String | \- |
| コピー先プレフィックス | destinationPrefix | String | \- |

###### 出力情報

なし。

###### 処理ロジック

1. プレフィックスのチェック

    コピー元プレフィックスとコピー先プレフィックスの末尾がスラッシュで終了していない場合は、ディレクトリではないものと判断し処理を終了する。

2. コピー対象の取得

    コピー元のS3オブジェクトをリストで取得する。

3. ディレクトリコピー

    非同期でS3オブジェクトをコピーし、エラーが発生した場合はエラーリストとして保持する。また、連携先システム（PMH共通）のS3バケットにACL設定がされていることを考慮し、コピー先オブジェクトにフルコントロールのACLを付与する。

4. エラーの検知

    非同期処理終了後、エラーリストを確認してエラーの発生をチェックする。

5. 監視ログの出力とエラーのスロー

    エラーがある場合は、監視ログを出力しエラーをスローする。

###### 例外

- IllegalArgumentException

  - コピー元キーの末尾にスラッシュが指定されていないとき

  - コピー先キーの末尾にスラッシュが指定されていないとき

- SystemException

  - S3操作によりエラーが発生したとき

  - 予期せぬエラーが発生したとき

##### ObjectStorageAccessor.getTags(String bucket, String key)メソッド

###### 事前条件

なし。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| バケット名 | bucket | String | \- |
| キー | key | String | \- |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| タグ情報リスト | tagList | List\<Tag\> | 存在しないキーが指定された場合は、空のリストを返却する。 |

###### 処理ロジック

1. 存在確認

    取得対象のパスが存在するかを確認するため、自クラスの存在確認（[ObjectStorageAccessor.exists(String bucket, String key)メソッド](#objectstorageaccessor.existsstring-bucket-string-keyメソッド)）を呼び出す。

    パスが存在しない場合は、空のリストを返却する。

2. タグ情報リスト取得

    S3オブジェクトのタグ情報リストを取得する。

3. タグ情報リストの返却

    取得したタグ情報リストを返却する。

###### 例外

- SystemException

  - S3操作によりエラーが発生したとき

  - 予期せぬエラーが発生したとき

### プロパティ／環境変数

本機能で使用するプロパティについては設定ファイル（application.yml）に設定する。

設定項目を以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト設定値 | 備考 |
| --- | --- | --- | --- | --- |
| kenpoapp.object-storage-access.multipart | - | - | - | S3のマルチパート処理に課する設定 |
| kenpoapp.object-storage-access.multipart.minimal-part-size | - | 数値（MiB） | 8 | マルチパートアップロードの最小パートサイズ（MiB） |
| kenpoapp.object-storage-access.multipart.threshold-in-bytes | - | 数値（MiB） | 8 | マルチパートアップロードの閾値（MiB）。これより大きいファイルサイズの場合に、マルチパートアップロードを使用する。 |
| kenpoapp.object-storage-access.multipart.api-call-buffer-size | - | 数値（MiB） | 32 | マルチパートアップロードの最大パートサイズ（MiB）。デフォルトではminimal-part-sizeの4倍の値が想定されている。 |
| kenpoapp.object-storage-access.s3 | - | - | - | S3のマルチパート処理以外に課する設定 |
| kenpoapp.object-storage-access.s3.connection-timeout | - | S3Clientの接続タイムアウト値（ミリ秒） | 5000 | S3サーバに接続するまでの待機上限時間（ミリ秒） |
| kenpoapp.object-storage.s3local | - | | - | ローカル環境のサーバ設定 |
| kenpoapp.object-storage.s3local.enabled | | true | 設定なし | S3フェイクサーバの有効化設定。<br>設定されたサーバタイプでJavaのConfig設定を行う。<br>開発時の負担軽減を目的とした機能であるため、本番設定では必ず設定を削除すること。 |

接続先のS3サーバは動作環境によって変わるため、プロファイルで接続先を定義する。

製造・単体テスト時はプロファイル名をlocalとして、application-local.ymlを定義する。

```yaml
spring:
  profiles:
    active: local #製造・単体テスト環境を示すlocalをプロファイルに指定
kenpoapp:
  object-storage:
    s3local:
      enabled: true #MinIOを有効化
      minio: #他のプロパティについては規定値が設定されているため、必要に応じて設定すること。
        bucket-names: sample-bucket-xx, sample-bucket-yy #バケット名はカンマ区切りで指定する。
  file: #MinIOがマウントする一時ディレクトリを作成するためにファイルアクセスの設定を記載する。
    baseDir: ${java.io.tmpdir}/kenpoapp_work
    delete:
      cron: 0 * * * * *
```

クラウド環境（各種テスト環境、本番環境）の場合、接続情報や性能評価に関わる設定はSystems Manager パラメータストアに情報を設定し、「FW_J_BACKEND_11 プロパティ管理」機能を使って読み込むよう定義する。\
詳細は「FW_J_BACKEND_11 プロパティ管理」を参照すること。

### 異なるリージョンへのアクセス

本機能の実現に利用するAWS SDKのS3クライアントは、イミュータブルであることから生成後のリージョンの変更が行えない。また、本機能はDIの機能を用いてひとつのインスタンスを利用するため、標準利用のリージョン以外へのアクセスを提供できない。

**そのため、標準利用のリージョン以外へのアクセスが必要な場合は、AP基盤へ相談すること。**

## 利用例

### オブジェクトストレージアクセス

本機能の利用例を以下に示す。

```java
@RequiredArgsConstructor
@Service
public class SampleS3AccessorServiceImpl implements SampleS3AccessorService {

    // コンストラクタインジェクションによるDI
    private final ObjectStorageAccessor objectStorageAccessor;
    private final FileAccess fileAccess;

    // バケット名（参考）
    private static final String BUCKET_NAME = "sample-bucket-name";

    // メタデータの取得
    @Override
    public HeadObjectResponse getMetaData() {
        return objectStorageAccessor.getMetaData(BUCKET_NAME, "sample/metadata-file.txt");
    }

    // 存在確認
    @Override
    public boolean exists() {
        return objectStorageAccessor.exists(BUCKET_NAME, "sample/metadata-file.txt");
    }

    // 一覧取得
    @Override
    public List<S3Object> list() {
        return objectStorageAccessor.list(BUCKET_NAME, "sample/");
    }

    // ファイルダウンロード
    @Override
    public void downloadFile() {
        Path tmpDirectoryPath = fileAccess.createTempDirectory();
        objectStorageAccessor.downloadFile(BUCKET_NAME
            , "sample/sample-download.txt"                                 // S3上のパス
            , tmpDirectoryPath.resolve("sample-download.txt").toString()); // ローカルパス
    }

    // ディレクトリダウンロード
    @Override
    public void downloadDirectory() {
        // S3上には、sample/directory/sub-directory/file.txt が存在するものとし、
        // {一時ディレクトリ}/sub-directory というディレクトリ構成でダウンロードされる。
        Path tmpDirectoryPath = fileAccess.createTempDirectory();
        objectStorageAccessor.downloadDirectory(BUCKET_NAME
            , "sample/directory"             // S3上のパス
            , tmpDirectoryPath.toString());  // ローカルパス
    }

    // ファイルアップロード
    @Override
    public void uploadFile(String uploadFilePath) {
        // 楽観排他を有効にするため、S3のパスにはファイル名までのフルパスを指定すること。
        objectStorageAccessor.uploadFile(BUCKET_NAME
            , "sample/uploadFile.txt" // S3上のパス
            , uploadFilePath);        // ローカルパス
    }

    // ディレクトリアップロード
    @Override
    public void uploadDirectory() {
        // ローカルには /tmp/upload-sample/sub-directory/test.txt が存在するものとし、
        // S3上には sample/upload-sample/sub-directory/test.txt がアップロードされる。
        objectStorageAccessor.uploadDirectory(BUCKET_NAME
            , "sample/upload-sample/" // S3上のパス
            , "/tmp/upload-sample");  // ローカルパス
    }

    // ファイル削除
    @Override
    public void deleteFile() {
        objectStorageAccessor.deleteFile(BUCKET_NAME, "sample/delete-target.txt");
    }

    // ファイル完全削除
    @Override
    public void deleteFileAllVersions() {
        objectStorageAccessor.deleteFileAllVersions(BUCKET_NAME, "sample/delete-target.txt");
    }

    // ディレクトリ削除
    @Override
    public void deleteDirectory() {
        // 削除対象はディレクトリである必要がある。末尾にスラッシュを指定する必要があるため注意。
        objectStorageAccessor.deleteDirectory(BUCKET_NAME, "sample/delete-target/");
    }

    // ファイルコピー
    @Override
    public void copyFile() {
        objectStorageAccessor.copyFile(BUCKET_NAME
            , "sample/source/file.txt"        // S3上のコピー元パス
            , "sample/destination/file.txt"); // S3上のコピー先パス
    }

    // ディレクトリコピー
    @Override
    public void copyDirectory() {
        // コピー元、コピー先はディレクトリである必要がある。末尾にスラッシュを指定する必要があるため注意。
        String destBucketName = "sample-destination-bucket-name";
        objectStorageAccessor.copyDirectory(BUCKET_NAME
            , "sample/files/"                    // S3上のコピー元パス
            , destBucketName, "sample/files/");  // S3上のコピー先パス
    }

    // タグ情報の取得
    @Override
    public List<Tag> getTags() {
        return objectStorageAccessor.getTags(BUCKET_NAME, "sample/tag-file.txt");
    }
}
```

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

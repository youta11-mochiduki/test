# ソフトウェアフレームワーク機能設計書（FW_G_COMMON_15：オブジェクトストレージアクセス）

## 機能概要

### 概要

オブジェクトストレージへアクセスし、ファイルの取得、登録、コピー、削除、オブジェクトの存在確認等の操作を行うAPIを提供する。

### 前提条件

前提条件を以下に示す。

なし。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 2 | github.com/aws/aws-xray-sdk-go | AWS X-Rayを使用する。 |
| 3 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

### コンポーネント

#### コンポーネント図

コンポーネントの相関図を以下に示す。

![](images/s3_component_v2.png)  
s3（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | ビジネスロジック。<br>ビジネスロジックの構造体。ビジネスロジックの関数、フィールドを使用するため、ビジネスロジック毎に実装する。 |
| 2 | defaultS3Accessor | オブジェクトストレージアクセスの構造体。 |
| 3 | S3Accessor | オブジェクトストレージアクセスのインターフェイス。 |
| 4 | appConfigConfig | リソースや環境設定の設定をする。 |
| 5 | commoncontext | コンテキストの取得や設定をする。 |
| 6 | Logger | ロギングのインターフェイス。 |
| 7 | MessageSource | メッセージ管理のインターフェイス。 |
| 8 | sdkhttpclient | タイムアウトやリトライ設定を行う。 |
| 9 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 10 | github.com/aws/aws-xray-sdk-go | AWS X-Rayを使用する。 |
| 11 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |

## 機能詳細

### API仕様

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Copy | 同一S3バケット上でファイルをコピーする。 | 引数 | string | バケット名 | - |
| 1 | Copy | 同一S3バケット上でファイルをコピーする。 | 引数 | string | S3上でのコピー元ファイルパス | - |
| 1 | Copy | 同一S3バケット上でファイルをコピーする。 | 引数 | string | S3上でのコピー先ファイルパス | - |
| 1 | Copy | 同一S3バケット上でファイルをコピーする。 | 戻値 | error | エラーオブジェクト | 既にコピー先にファイルが存在する場合は上書きする。 |
| 2 | CopyAcrossBuckets | バケットをまたいでファイルをコピーする。 | 引数 | string | コピー元バケット名 | - |
| 2 | CopyAcrossBuckets | バケットをまたいでファイルをコピーする。 | 引数 | string | S3上でのコピー元ファイルパス | - |
| 2 | CopyAcrossBuckets | バケットをまたいでファイルをコピーする。 | 引数 | string | コピー先バケット名 | - |
| 2 | CopyAcrossBuckets | バケットをまたいでファイルをコピーする。 | 引数 | string | S3上でのコピー先ファイルパス | - |
| 2 | CopyAcrossBuckets | バケットをまたいでファイルをコピーする。 | 戻値 | error | エラーオブジェクト | 既にコピー先にファイルが存在する場合は上書きする。 |
| 3 | CopyFolder | 同一S3バケット上でフォルダをコピーする。 | 引数 | string | バケット名 | - |
| 3 | CopyFolder | 同一S3バケット上でフォルダをコピーする。 | 引数 | string | コピーしたいフォルダのパス | バケット直下の場合：""。 |
| 3 | CopyFolder | 同一S3バケット上でフォルダをコピーする。 | 引数 | string | コピー先パス | バケット直下の場合：""。 |
| 3 | CopyFolder | 同一S3バケット上でフォルダをコピーする。 | 引数 | bool | 直下全てのファイルとフォルダをコピーするかどうか | ・true：直下すべてのファイルとフォルダをコピーする。<br>・false：直下のファイルのみコピーする。 |
| 3 | CopyFolder | 同一S3バケット上でフォルダをコピーする。 | 戻値 | error | エラーオブジェクト | ・既にコピー先にファイルが存在する場合は上書きする。<br>・コピー途中でエラーが発生した場合、エラーが発生した時点で処理が終了するため、一部コピーがされたファイルが残る可能性がある。 |
| 4 | CopyFolderAcrossBuckets | バケットをまたいでフォルダをコピーする。 | 引数 | string | コピー元バケット名 | - |
| 4 | CopyFolderAcrossBuckets | バケットをまたいでフォルダをコピーする。 | 引数 | string | コピーしたいフォルダのパス | - |
| 4 | CopyFolderAcrossBuckets | バケットをまたいでフォルダをコピーする。 | 引数 | string | コピー先バケット名 | - |
| 4 | CopyFolderAcrossBuckets | バケットをまたいでフォルダをコピーする。 | 引数 | string | コピー先パス | - |
| 4 | CopyFolderAcrossBuckets | バケットをまたいでフォルダをコピーする。 | 引数 | bool | 直下全てのファイルとフォルダをコピーするかどうか。 | ・true：直下すべてのファイルとフォルダをコピーする。<br>・false：直下のファイルのみコピーする。 |
| 4 | CopyFolderAcrossBuckets | バケットをまたいでフォルダをコピーする。 | 戻値 | error | エラーオブジェクト | ・既にコピー先にファイルが存在する場合は上書きする。<br>・コピー途中でエラーが発生した場合、エラーが発生した時点で処理が終了するため、一部コピーがされたファイルが残る可能性がある。 |
| 5 | Delete | S3バケット上のファイルを削除する。本関数は、バージョニングが有効なバケットでは最新バージョンを削除マーカーとして設定する論理削除となる。 | 引数 | string | バケット名 | - |
| 5 | Delete | S3バケット上のファイルを削除する。本関数は、バージョニングが有効なバケットでは最新バージョンを削除マーカーとして設定する論理削除となる。 | 引数 | string | 削除したいファイルのファイルパス | - |
| 5 | Delete | S3バケット上のファイルを削除する。本関数は、バージョニングが有効なバケットでは最新バージョンを削除マーカーとして設定する論理削除となる。 | 戻値 | error | エラーオブジェクト | - |
| 6 | DeleteAllVersions | S3バケット上のファイルを過去バージョン含めて全て削除する。本関数で削除した後は、バージョニングが有効なバケットであっても削除したファイルの過去バージョンを復元することはできない。 | 引数 | string | バケット名 | - |
| 6 | DeleteAllVersions | S3バケット上のファイルを過去バージョン含めて全て削除する。本関数で削除した後は、バージョニングが有効なバケットであっても削除したファイルの過去バージョンを復元することはできない。 | 引数 | string | 削除したいファイルのファイルパス | - |
| 6 | DeleteAllVersions | S3バケット上のファイルを過去バージョン含めて全て削除する。本関数で削除した後は、バージョニングが有効なバケットであっても削除したファイルの過去バージョンを復元することはできない。 | 戻値 | error | エラーオブジェクト | ・指定されたオブジェクトが存在しない場合、エラーを返却する。<br>・削除途中でエラーが発生した場合、エラーが発生した時点で処理を終了しエラーを返却するため、一部削除されないバージョンが残る可能性がある。 |
| 7 | DeleteByVersionId | S3バケット上の指定されたバージョン情報を持つファイルを削除する。 | 引数 | string | バケット名 | - |
| 7 | DeleteByVersionId | S3バケット上の指定されたバージョン情報を持つファイルを削除する。 | 引数 | string | 削除したいファイルのファイルパス | - |
| 7 | DeleteByVersionId | S3バケット上の指定されたバージョン情報を持つファイルを削除する。 | 引数 | string | 削除したいファイルのバージョン情報 | - |
| 7 | DeleteByVersionId | S3バケット上の指定されたバージョン情報を持つファイルを削除する。 | 戻値 | error | エラーオブジェクト | - |
| 8 | DeleteFolder | S3バケット上のフォルダに含まれる全てのファイルおよびフォルダ、またはそのフォルダ直下のファイルのみを削除する。 | 引数 | string | バケット名 | - |
| 8 | DeleteFolder | S3バケット上のフォルダに含まれる全てのファイルおよびフォルダ、またはそのフォルダ直下のファイルのみを削除する。 | 引数 | string | 削除したいフォルダのパス | 直下の場合：""。 |
| 8 | DeleteFolder | S3バケット上のフォルダに含まれる全てのファイルおよびフォルダ、またはそのフォルダ直下のファイルのみを削除する。 | 引数 | bool | 直下すべてのファイルとフォルダを削除するかどうか | ・true：直下すべてのファイルとフォルダを削除する。<br>・false：直下のファイルのみ削除する。 |
| 8 | DeleteFolder | S3バケット上のフォルダに含まれる全てのファイルおよびフォルダ、またはそのフォルダ直下のファイルのみを削除する。 | 戻値 | error | エラーオブジェクト | 削除途中でエラーが発生した場合、エラーが発生した時点で処理が終了するため、一部削除されないファイルが残る可能性がある。 |
| 9 | Download | 指定されたS3バケットから\[\]byte形式でデータをダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。 | 引数 | string | バケット名 | - |
| 9 | Download | 指定されたS3バケットから\[\]byte形式でデータをダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。 | 引数 | string | ダウンロードしたいファイルのパス | - |
| 9 | Download | 指定されたS3バケットから\[\]byte形式でデータをダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。 | 戻値 | \[\]byte | コンテント | ダウンロードしたデータをオンメモリで処理するため、サイズが大きいファイルに対しては推奨されない。 |
| 9 | Download | 指定されたS3バケットから\[\]byte形式でデータをダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。 | 戻値 | error | エラーオブジェクト | - |
| 10 | DownloadAllVersionsToDirectory | 指定されたファイルについて、全てのバージョンをダウンロードし、指定されたディレクトリに保存する。<br>※出力ファイル名はダウンロード対象ファイル名に最終変更日時を付与したものとなる。また、最終変更日時が複数バージョンで重複する場合は、末尾に連番を付与する。 | 引数 | string | バケット名 | - |
| 10 | DownloadAllVersionsToDirectory | 指定されたファイルについて、全てのバージョンをダウンロードし、指定されたディレクトリに保存する。<br>※出力ファイル名はダウンロード対象ファイル名に最終変更日時を付与したものとなる。また、最終変更日時が複数バージョンで重複する場合は、末尾に連番を付与する。 | 引数 | string | ダウンロードしたいファイルのパス | - |
| 10 | DownloadAllVersionsToDirectory | 指定されたファイルについて、全てのバージョンをダウンロードし、指定されたディレクトリに保存する。<br>※出力ファイル名はダウンロード対象ファイル名に最終変更日時を付与したものとなる。また、最終変更日時が複数バージョンで重複する場合は、末尾に連番を付与する。 | 引数 | string | 保存先のディレクトリパス | - |
| 10 | DownloadAllVersionsToDirectory | 指定されたファイルについて、全てのバージョンをダウンロードし、指定されたディレクトリに保存する。<br>※出力ファイル名はダウンロード対象ファイル名に最終変更日時を付与したものとなる。また、最終変更日時が複数バージョンで重複する場合は、末尾に連番を付与する。 | 戻値 | \[\]DownloadAllVersionsToDirectoryOutput | ダウンロードしたファイル情報のスライス | 保存先ディレクトリおよびファイルは、呼び出し元で使用後削除すること。本関数内での削除は行わない。 |
| 10 | DownloadAllVersionsToDirectory | 指定されたファイルについて、全てのバージョンをダウンロードし、指定されたディレクトリに保存する。<br>※出力ファイル名はダウンロード対象ファイル名に最終変更日時を付与したものとなる。また、最終変更日時が複数バージョンで重複する場合は、末尾に連番を付与する。 | 戻値 | error | エラーオブジェクト | - |
| 11 | DownloadAsReader | S3上のファイルをReadCloser形式でダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。 | 引数 | string | バケット名 | - |
| 11 | DownloadAsReader | S3上のファイルをReadCloser形式でダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。 | 引数 | string | ダウンロードしたいファイルのパス | - |
| 11 | DownloadAsReader | S3上のファイルをReadCloser形式でダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。 | 戻値 | io.ReadCloser | コンテントのReadCloser | 返却したリーダーは利用終了後にクローズ処理を行うこと。 |
| 11 | DownloadAsReader | S3上のファイルをReadCloser形式でダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。 | 戻値 | error | エラーオブジェクト | - |
| 12 | DownloadAsString | 指定されたS3バケットからstring形式でデータをダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。<br>※ダウンロードしたデータをオンメモリで処理するため、サイズが大きいファイルに対しては推奨されない。 | 引数 | string | バケット名 | - |
| 12 | DownloadAsString | 指定されたS3バケットからstring形式でデータをダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。<br>※ダウンロードしたデータをオンメモリで処理するため、サイズが大きいファイルに対しては推奨されない。 | 引数 | string | ダウンロードしたいファイルのパス | - |
| 12 | DownloadAsString | 指定されたS3バケットからstring形式でデータをダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。<br>※ダウンロードしたデータをオンメモリで処理するため、サイズが大きいファイルに対しては推奨されない。 | 戻値 | string | コンテント | - |
| 12 | DownloadAsString | 指定されたS3バケットからstring形式でデータをダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。<br>※ダウンロードしたデータをオンメモリで処理するため、サイズが大きいファイルに対しては推奨されない。 | 戻値 | error | エラーオブジェクト | - |
| 13 | DownloadToFile | 指定されたS3バケットからファイル形式でデータをダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。 | 引数 | string | バケット名 | - |
| 13 | DownloadToFile | 指定されたS3バケットからファイル形式でデータをダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。 | 引数 | string | ダウンロードしたいファイルのパス | - |
| 13 | DownloadToFile | 指定されたS3バケットからファイル形式でデータをダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。 | 引数 | string | 保存先のファイルパス | ディレクトリ名ではなく、ファイル名を指定する。 |
| 13 | DownloadToFile | 指定されたS3バケットからファイル形式でデータをダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。 | 戻値 | error | エラーオブジェクト | - |
| 14 | DownloadToWriter | 指定されたS3バケットから渡されたWriterにデータをダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。 | 引数 | string | バケット名 | - |
| 14 | DownloadToWriter | 指定されたS3バケットから渡されたWriterにデータをダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。 | 引数 | string | ダウンロードしたいファイルのパス | - |
| 14 | DownloadToWriter | 指定されたS3バケットから渡されたWriterにデータをダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。 | 引数 | io.WriterAt | ダウンロード先のWriter | - |
| 14 | DownloadToWriter | 指定されたS3バケットから渡されたWriterにデータをダウンロードする。一定サイズ（デフォルト5MiB）を越える場合は透過的にマルチパートダウンロードを行う。 | 戻値 | error | エラーオブジェクト | - |
| 15 | Exists | S3上に指定されたオブジェクトが存在するかチェックする。 | 引数 | string | バケット名 | - |
| 15 | Exists | S3上に指定されたオブジェクトが存在するかチェックする。 | 引数 | string | 存在チェックしたいオブジェクトのパス | - |
| 15 | Exists | S3上に指定されたオブジェクトが存在するかチェックする。 | 戻値 | bool | 存在チェックしたオブジェクトの結果 | 存在する場合はtrue、しない場合またはエラーが発生した場合はfalse。 |
| 15 | Exists | S3上に指定されたオブジェクトが存在するかチェックする。 | 戻値 | error | エラーオブジェクト | - |
| 16 | GetMetadata | 指定されたオブジェクトのメタデータを取得する。 | 引数 | string | バケット名 | - |
| 16 | GetMetadata | 指定されたオブジェクトのメタデータを取得する。 | 引数 | string | メタデータを取得したいオブジェクトのパス | - |
| 16 | GetMetadata | 指定されたオブジェクトのメタデータを取得する。 | 戻値 | \*s3.HeadObjectOutput | メタデータ取得結果 | - |
| 16 | GetMetadata | 指定されたオブジェクトのメタデータを取得する。 | 戻値 | error | エラーオブジェクト | - |
| 17 | GetSize | 指定されたS3上のオブジェクトのサイズを取得する。 | 引数 | string | バケット名 | - |
| 17 | GetSize | 指定されたS3上のオブジェクトのサイズを取得する。 | 引数 | string | ファイルサイズを取得したいオブジェクトのパス | - |
| 17 | GetSize | 指定されたS3上のオブジェクトのサイズを取得する。 | 戻値 | int64 | ファイルサイズ（Byte） | - |
| 17 | GetSize | 指定されたS3上のオブジェクトのサイズを取得する。 | 戻値 | error | エラーオブジェクト | - |
| 18 | List | 指定されたprefixに合致するオブジェクトのリストを\[\]types.Object形式で取得する。 | 引数 | string | バケット名 | - |
| 18 | List | 指定されたprefixに合致するオブジェクトのリストを\[\]types.Object形式で取得する。 | 引数 | string | 取得対象の条件となるオブジェクトキーのprefix | 条件なし（バケット内全て）とする場合、空文字（""）とすること。 |
| 18 | List | 指定されたprefixに合致するオブジェクトのリストを\[\]types.Object形式で取得する。 | 戻り値 | \[\]types.Object | ファイル一覧取得結果のスライス | - |
| 18 | List | 指定されたprefixに合致するオブジェクトのリストを\[\]types.Object形式で取得する。 | 戻値 | error | エラーオブジェクト | - |
| 19 | ListKeys | 指定されたprefixに合致するオブジェクトのリストを\[\]string形式で取得する。 | 引数 | string | バケット名 | - |
| 19 | ListKeys | 指定されたprefixに合致するオブジェクトのリストを\[\]string形式で取得する。 | 引数 | string | 取得対象の条件となるオブジェクトキーのprefix | 条件なし（バケット内全て）とする場合、空文字（""）とすること。 |
| 19 | ListKeys | 指定されたprefixに合致するオブジェクトのリストを\[\]string形式で取得する。 | 戻値 | \[\]string | ファイル名のリスト | - |
| 19 | ListKeys | 指定されたprefixに合致するオブジェクトのリストを\[\]string形式で取得する。 | 戻値 | error | エラーオブジェクト | - |
| 20 | ReadAt | S3から指定したバイト範囲で対象を取得する。この関数ではマルチパートダウンロードを行わない。<br>※ダウンロードしたデータをオンメモリで処理するため、サイズが大きいファイルに対しては推奨されない。 | 引数 | string | バケット名 | - |
| 20 | ReadAt | S3から指定したバイト範囲で対象を取得する。この関数ではマルチパートダウンロードを行わない。<br>※ダウンロードしたデータをオンメモリで処理するため、サイズが大きいファイルに対しては推奨されない。 | 引数 | string | ダウンロードしたいファイルのパス | - |
| 20 | ReadAt | S3から指定したバイト範囲で対象を取得する。この関数ではマルチパートダウンロードを行わない。<br>※ダウンロードしたデータをオンメモリで処理するため、サイズが大きいファイルに対しては推奨されない。 | 引数 | \[\]byte | 読み込みたい領域分を確保したbyteスライス | - |
| 20 | ReadAt | S3から指定したバイト範囲で対象を取得する。この関数ではマルチパートダウンロードを行わない。<br>※ダウンロードしたデータをオンメモリで処理するため、サイズが大きいファイルに対しては推奨されない。 | 引数 | int64 | オフセット | - |
| 20 | ReadAt | S3から指定したバイト範囲で対象を取得する。この関数ではマルチパートダウンロードを行わない。<br>※ダウンロードしたデータをオンメモリで処理するため、サイズが大きいファイルに対しては推奨されない。 | 戻値 | int | 取得したバイト数 | - |
| 20 | ReadAt | S3から指定したバイト範囲で対象を取得する。この関数ではマルチパートダウンロードを行わない。<br>※ダウンロードしたデータをオンメモリで処理するため、サイズが大きいファイルに対しては推奨されない。 | 戻値 | error | エラーオブジェクト | ・offsetが対象bodyのサイズより大きい場合：InvalidRangeエラーを返却する。<br>・offsetのサイズが負数の場合、引数チェックエラーを返却する。<br>・offsetから開始してpに確保されている領域分だけデータをダウンロードするが、その際にファイルの終端を超過した場合（ファイルの終端を超過するダウンロード要求）はunexpected EOFエラーを返却する。 |
| 21<br><a id="api_Upload"></a> | Upload | 指定されたS3バケットのパスに\[\]byte形式でデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | バケット名 | - |
| 21<br><a id="api_Upload"></a> | Upload | 指定されたS3バケットのパスに\[\]byte形式でデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | アップロードファイル名を含むアップロード先のパス | - |
| 21<br><a id="api_Upload"></a> | Upload | 指定されたS3バケットのパスに\[\]byte形式でデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | \[\]byte | コンテント | - |
| 21<br><a id="api_Upload"></a> | Upload | 指定されたS3バケットのパスに\[\]byte形式でデータをアップロードする。処理データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 戻値 | error | エラーオブジェクト | - |
| 22 | UploadRetOutput | API仕様は[Upload](#api_Upload)を参照。本関数は補償トランザクション用の関数である[UploadCompensatingTransaction](#api_UploadCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 引数 | string | バケット名 | - |
| 22 | UploadRetOutput | API仕様は[Upload](#api_Upload)を参照。本関数は補償トランザクション用の関数である[UploadCompensatingTransaction](#api_UploadCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 引数 | string | アップロードファイル名を含むアップロード先のパス | - |
| 22 | UploadRetOutput | API仕様は[Upload](#api_Upload)を参照。本関数は補償トランザクション用の関数である[UploadCompensatingTransaction](#api_UploadCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 引数 | \[\]byte | コンテント | - |
| 22 | UploadRetOutput | API仕様は[Upload](#api_Upload)を参照。本関数は補償トランザクション用の関数である[UploadCompensatingTransaction](#api_UploadCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 戻値 | \*manager.UploadOutput | アップロード結果 | - |
| 22 | UploadRetOutput | API仕様は[Upload](#api_Upload)を参照。本関数は補償トランザクション用の関数である[UploadCompensatingTransaction](#api_UploadCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 戻値 | error | エラーオブジェクト | - |
| 23<br><a id="api_UploadCompensatingTransaction"></a> | UploadCompensatingTransaction | API仕様は[Upload](#api_Upload)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 引数 | string | バケット名 | - |
| 23<br><a id="api_UploadCompensatingTransaction"></a> | UploadCompensatingTransaction | API仕様は[Upload](#api_Upload)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 引数 | string | アップロードファイル名を含むアップロード先のパス | - |
| 23<br><a id="api_UploadCompensatingTransaction"></a> | UploadCompensatingTransaction | API仕様は[Upload](#api_Upload)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 引数 | \[\]byte | コンテント | - |
| 23<br><a id="api_UploadCompensatingTransaction"></a> | UploadCompensatingTransaction | API仕様は[Upload](#api_Upload)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 戻値 | error | エラーオブジェクト | - |
| 24<br><a id="api_UploadFile"></a> | UploadFile | 指定されたS3バケットのパスにファイルをアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | バケット名 | - |
| 24<br><a id="api_UploadFile"></a> | UploadFile | 指定されたS3バケットのパスにファイルをアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | ファイル名を含めたアップロード先のパス | - |
| 24<br><a id="api_UploadFile"></a> | UploadFile | 指定されたS3バケットのパスにファイルをアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | アップロードしたいファイルのパス | - |
| 24<br><a id="api_UploadFile"></a> | UploadFile | 指定されたS3バケットのパスにファイルをアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 戻値 | error | エラーオブジェクト | - |
| 25 | UploadFileRetOutput | API仕様は[UploadFile](#api_UploadFile)を参照。本関数は補償トランザクション用の関数である[UploadFileCompensatingTransaction](#api_UploadFileCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 引数 | string | バケット名 | - |
| 25 | UploadFileRetOutput | API仕様は[UploadFile](#api_UploadFile)を参照。本関数は補償トランザクション用の関数である[UploadFileCompensatingTransaction](#api_UploadFileCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 引数 | string | アップロードファイル名を含むアップロード先のパス | - |
| 25 | UploadFileRetOutput | API仕様は[UploadFile](#api_UploadFile)を参照。本関数は補償トランザクション用の関数である[UploadFileCompensatingTransaction](#api_UploadFileCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 引数 | \[\]byte | コンテント | - |
| 25 | UploadFileRetOutput | API仕様は[UploadFile](#api_UploadFile)を参照。本関数は補償トランザクション用の関数である[UploadFileCompensatingTransaction](#api_UploadFileCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 戻値 | \*manager.UploadOutput | アップロード結果 | - |
| 25 | UploadFileRetOutput | API仕様は[UploadFile](#api_UploadFile)を参照。本関数は補償トランザクション用の関数である[UploadFileCompensatingTransaction](#api_UploadFileCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 戻値 | error | エラーオブジェクト | - |
| 26<br><a id="api_UploadFileCompensatingTransaction"></a> | UploadFileCompensatingTransaction | API仕様は[UploadFile](#api_UploadFile)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 引数 | string | バケット名 | - |
| 26<br><a id="api_UploadFileCompensatingTransaction"></a> | UploadFileCompensatingTransaction | API仕様は[UploadFile](#api_UploadFile)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 引数 | string | アップロードファイル名を含むアップロード先のパス | - |
| 26<br><a id="api_UploadFileCompensatingTransaction"></a> | UploadFileCompensatingTransaction | API仕様は[UploadFile](#api_UploadFile)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 引数 | \[\]byte | コンテント | - |
| 26<br><a id="api_UploadFileCompensatingTransaction"></a> | UploadFileCompensatingTransaction | API仕様は[UploadFile](#api_UploadFile)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 戻値 | error | エラーオブジェクト | - |
| 27<br><a id="api_UploadFromReader"></a> | UploadFromReader | 指定されたReaderの内容をS3へアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。<br>※引数のReaderは呼び出し元でクローズする必要がある。 | 引数 | string | バケット名 | - |
| 27<br><a id="api_UploadFromReader"></a> | UploadFromReader | 指定されたReaderの内容をS3へアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。<br>※引数のReaderは呼び出し元でクローズする必要がある。 | 引数 | string | ファイル名を含めたアップロード先のパス | - |
| 27<br><a id="api_UploadFromReader"></a> | UploadFromReader | 指定されたReaderの内容をS3へアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。<br>※引数のReaderは呼び出し元でクローズする必要がある。 | 引数 | io.Reader | アップロードしたいデータが含まれるReader | - |
| 27<br><a id="api_UploadFromReader"></a> | UploadFromReader | 指定されたReaderの内容をS3へアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。<br>※引数のReaderは呼び出し元でクローズする必要がある。 | 戻値 | error | エラーオブジェクト | - |
| 28 | UploadFromReaderRetOutput | API仕様は[UploadFromReader](#api_UploadFromReader)を参照。本関数は補償トランザクション用の関数である[UploadFromReaderCompensatingTransaction](#api_UploadFromReaderCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 引数 | string | バケット名 | - |
| 28 | UploadFromReaderRetOutput | API仕様は[UploadFromReader](#api_UploadFromReader)を参照。本関数は補償トランザクション用の関数である[UploadFromReaderCompensatingTransaction](#api_UploadFromReaderCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 引数 | string | アップロードファイル名を含むアップロード先のパス | - |
| 28 | UploadFromReaderRetOutput | API仕様は[UploadFromReader](#api_UploadFromReader)を参照。本関数は補償トランザクション用の関数である[UploadFromReaderCompensatingTransaction](#api_UploadFromReaderCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 引数 | \[\]byte | コンテント | - |
| 28 | UploadFromReaderRetOutput | API仕様は[UploadFromReader](#api_UploadFromReader)を参照。本関数は補償トランザクション用の関数である[UploadFromReaderCompensatingTransaction](#api_UploadFromReaderCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 戻値 | \*manager.UploadOutput | アップロード結果 | - |
| 28 | UploadFromReaderRetOutput | API仕様は[UploadFromReader](#api_UploadFromReader)を参照。本関数は補償トランザクション用の関数である[UploadFromReaderCompensatingTransaction](#api_UploadFromReaderCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 戻値 | error | エラーオブジェクト | - |
| 29<br><a id="api_UploadFromReaderCompensatingTransaction"></a> | UploadFromReader<br>CompensatingTransaction | API仕様は[UploadFromReader](#api_UploadFromReader)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 引数 | string | バケット名 | - |
| 29<br><a id="api_UploadFromReaderCompensatingTransaction"></a> | UploadFromReader<br>CompensatingTransaction | API仕様は[UploadFromReader](#api_UploadFromReader)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 引数 | string | アップロードファイル名を含むアップロード先のパス | - |
| 29<br><a id="api_UploadFromReaderCompensatingTransaction"></a> | UploadFromReader<br>CompensatingTransaction | API仕様は[UploadFromReader](#api_UploadFromReader)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 引数 | \[\]byte | コンテント | - |
| 29<br><a id="api_UploadFromReaderCompensatingTransaction"></a> | UploadFromReader<br>CompensatingTransaction | API仕様は[UploadFromReader](#api_UploadFromReader)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 戻値 | error | エラーオブジェクト | - |
| 30<br><a id="api_UploadString"></a> | UploadString | 指定されたS3バケットのパスに文字列データをアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | バケット名 | - |
| 30<br><a id="api_UploadString"></a> | UploadString | 指定されたS3バケットのパスに文字列データをアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | ファイル名を含めたアップロード先のパス | - |
| 30<br><a id="api_UploadString"></a> | UploadString | 指定されたS3バケットのパスに文字列データをアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | コンテント | - |
| 30<br><a id="api_UploadString"></a> | UploadString | 指定されたS3バケットのパスに文字列データをアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 戻値 | error | エラーオブジェクト | - |
| 31 | UploadStringRetOutput | API仕様は[UploadString](#api_UploadString)を参照。本関数は補償トランザクション用の関数である[UploadStringCompensatingTransaction](#api_UploadStringCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 引数 | string | バケット名 | - |
| 31 | UploadStringRetOutput | API仕様は[UploadString](#api_UploadString)を参照。本関数は補償トランザクション用の関数である[UploadStringCompensatingTransaction](#api_UploadStringCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 引数 | string | アップロードファイル名を含むアップロード先のパス | - |
| 31 | UploadStringRetOutput | API仕様は[UploadString](#api_UploadString)を参照。本関数は補償トランザクション用の関数である[UploadStringCompensatingTransaction](#api_UploadStringCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 引数 | \[\]byte | コンテント | - |
| 31 | UploadStringRetOutput | API仕様は[UploadString](#api_UploadString)を参照。本関数は補償トランザクション用の関数である[UploadStringCompensatingTransaction](#api_UploadStringCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 戻値 | \*manager.UploadOutput | アップロード結果 | - |
| 31 | UploadStringRetOutput | API仕様は[UploadString](#api_UploadString)を参照。本関数は補償トランザクション用の関数である[UploadStringCompensatingTransaction](#api_UploadStringCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 戻値 | error | エラーオブジェクト | - |
| 32<br><a id="api_UploadStringCompensatingTransaction"></a> | UploadString<br>CompensatingTransaction | API仕様は[UploadString](#api_UploadString)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 引数 | string | バケット名 | - |
| 32<br><a id="api_UploadStringCompensatingTransaction"></a> | UploadString<br>CompensatingTransaction | API仕様は[UploadString](#api_UploadString)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 引数 | string | アップロードファイル名を含むアップロード先のパス | - |
| 32<br><a id="api_UploadStringCompensatingTransaction"></a> | UploadString<br>CompensatingTransaction | API仕様は[UploadString](#api_UploadString)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 引数 | \[\]byte | コンテント | - |
| 32<br><a id="api_UploadStringCompensatingTransaction"></a> | UploadString<br>CompensatingTransaction | API仕様は[UploadString](#api_UploadString)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 戻値 | error | エラーオブジェクト | - |
| 33<br><a id="api_UploadStringWithOwnerFullControl"></a> | UploadStringWithOwnerFullControl | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットにstring形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | バケット名 | - |
| 33<br><a id="api_UploadStringWithOwnerFullControl"></a> | UploadStringWithOwnerFullControl | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットにstring形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | ファイル名を含めたアップロード先のパス | - |
| 33<br><a id="api_UploadStringWithOwnerFullControl"></a> | UploadStringWithOwnerFullControl | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットにstring形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 引数 | string | コンテント | - |
| 33<br><a id="api_UploadStringWithOwnerFullControl"></a> | UploadStringWithOwnerFullControl | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットにstring形式でアップロードする。データサイズが5MB以上の場合は自動的にマルチパートアップロードを行う。 | 戻値 | error | エラーオブジェクト | - |
| 34 | UploadStringWithOwnerFullControl<br>RetOutput | API仕様は[UploadStringWithOwnerFullControl](#api_UploadStringWithOwnerFullControl)を参照。本関数は補償トランザクション用の関数である[UploadStringWithOwnerFullControlCompensatingTransaction](#api_UploadStringWithOwnerFullControlCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 引数 | string | バケット名 | - |
| 34 | UploadStringWithOwnerFullControl<br>RetOutput | API仕様は[UploadStringWithOwnerFullControl](#api_UploadStringWithOwnerFullControl)を参照。本関数は補償トランザクション用の関数である[UploadStringWithOwnerFullControlCompensatingTransaction](#api_UploadStringWithOwnerFullControlCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 引数 | string | アップロードファイル名を含むアップロード先のパス | - |
| 34 | UploadStringWithOwnerFullControl<br>RetOutput | API仕様は[UploadStringWithOwnerFullControl](#api_UploadStringWithOwnerFullControl)を参照。本関数は補償トランザクション用の関数である[UploadStringWithOwnerFullControlCompensatingTransaction](#api_UploadStringWithOwnerFullControlCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 引数 | \[\]byte | コンテント | - |
| 34 | UploadStringWithOwnerFullControl<br>RetOutput | API仕様は[UploadStringWithOwnerFullControl](#api_UploadStringWithOwnerFullControl)を参照。本関数は補償トランザクション用の関数である[UploadStringWithOwnerFullControlCompensatingTransaction](#api_UploadStringWithOwnerFullControlCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 戻値 | \*manager.UploadOutput | アップロード結果 | - |
| 34 | UploadStringWithOwnerFullControl<br>RetOutput | API仕様は[UploadStringWithOwnerFullControl](#api_UploadStringWithOwnerFullControl)を参照。本関数は補償トランザクション用の関数である[UploadStringWithOwnerFullControlCompensatingTransaction](#api_UploadStringWithOwnerFullControlCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 戻値 | error | エラーオブジェクト | - |
| 35<br><a id="api_UploadStringWithOwnerFullControlCompensatingTransaction"></a> | UploadStringWithOwnerFullControl<br>CompensatingTransaction | API仕様は[UploadStringWithOwnerFullControl](#api_UploadStringWithOwnerFullControl)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 引数 | string | バケット名 | - |
| 35<br><a id="api_UploadStringWithOwnerFullControlCompensatingTransaction"></a> | UploadStringWithOwnerFullControl<br>CompensatingTransaction | API仕様は[UploadStringWithOwnerFullControl](#api_UploadStringWithOwnerFullControl)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 引数 | string | アップロードファイル名を含むアップロード先のパス | - |
| 35<br><a id="api_UploadStringWithOwnerFullControlCompensatingTransaction"></a> | UploadStringWithOwnerFullControl<br>CompensatingTransaction | API仕様は[UploadStringWithOwnerFullControl](#api_UploadStringWithOwnerFullControl)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 引数 | \[\]byte | コンテント | - |
| 35<br><a id="api_UploadStringWithOwnerFullControlCompensatingTransaction"></a> | UploadStringWithOwnerFullControl<br>CompensatingTransaction | API仕様は[UploadStringWithOwnerFullControl](#api_UploadStringWithOwnerFullControl)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 戻値 | error | エラーオブジェクト | - |
| 36<br><a id="api_UploadWithOwnerFullControl"></a> | UploadWithOwnerFullControl | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットに\[\]byte形式でアップロードする。 | 引数 | string | バケット名 | - |
| 36<br><a id="api_UploadWithOwnerFullControl"></a> | UploadWithOwnerFullControl | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットに\[\]byte形式でアップロードする。 | 引数 | string | ファイル名を含めたアップロード先のパス | - |
| 36<br><a id="api_UploadWithOwnerFullControl"></a> | UploadWithOwnerFullControl | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットに\[\]byte形式でアップロードする。 | 引数 | \[\]byte | コンテント | - |
| 36<br><a id="api_UploadWithOwnerFullControl"></a> | UploadWithOwnerFullControl | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットに\[\]byte形式でアップロードする。 | 戻値 | error | エラーオブジェクト | - |
| 37 | UploadWithOwnerFullControl<br>RetOutput | API仕様は[UploadWithOwnerFullControl](#api_UploadWithOwnerFullControl)を参照。本関数は補償トランザクション用の関数である[UploadWithOwnerFullControlCompensatingTransaction](#api_UploadWithOwnerFullControlCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 引数 | string | バケット名 | - |
| 37 | UploadWithOwnerFullControl<br>RetOutput | API仕様は[UploadWithOwnerFullControl](#api_UploadWithOwnerFullControl)を参照。本関数は補償トランザクション用の関数である[UploadWithOwnerFullControlCompensatingTransaction](#api_UploadWithOwnerFullControlCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 引数 | string | アップロードファイル名を含むアップロード先のパス | - |
| 37 | UploadWithOwnerFullControl<br>RetOutput | API仕様は[UploadWithOwnerFullControl](#api_UploadWithOwnerFullControl)を参照。本関数は補償トランザクション用の関数である[UploadWithOwnerFullControlCompensatingTransaction](#api_UploadWithOwnerFullControlCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 引数 | \[\]byte | コンテント | - |
| 37 | UploadWithOwnerFullControl<br>RetOutput | API仕様は[UploadWithOwnerFullControl](#api_UploadWithOwnerFullControl)を参照。本関数は補償トランザクション用の関数である[UploadWithOwnerFullControlCompensatingTransaction](#api_UploadWithOwnerFullControlCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 戻値 | \*manager.UploadOutput | アップロード結果 | - |
| 37 | UploadWithOwnerFullControl<br>RetOutput | API仕様は[UploadWithOwnerFullControl](#api_UploadWithOwnerFullControl)を参照。本関数は補償トランザクション用の関数である[UploadWithOwnerFullControlCompensatingTransaction](#api_UploadWithOwnerFullControlCompensatingTransaction)から呼び出されることを想定しているため、業務APIからの呼び出しは推奨されない。 | 戻値 | error | エラーオブジェクト | - |
| 38<br><a id="api_UploadWithOwnerFullControlCompensatingTransaction"></a> | UploadWithOwnerFullControl<br>CompensatingTransaction | API仕様は[UploadWithOwnerFullControl](#api_UploadWithOwnerFullControl)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 引数 | string | バケット名 | - |
| 38<br><a id="api_UploadWithOwnerFullControlCompensatingTransaction"></a> | UploadWithOwnerFullControl<br>CompensatingTransaction | API仕様は[UploadWithOwnerFullControl](#api_UploadWithOwnerFullControl)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 引数 | string | アップロードファイル名を含むアップロード先のパス | - |
| 38<br><a id="api_UploadWithOwnerFullControlCompensatingTransaction"></a> | UploadWithOwnerFullControl<br>CompensatingTransaction | API仕様は[UploadWithOwnerFullControl](#api_UploadWithOwnerFullControl)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 引数 | \[\]byte | コンテント | - |
| 38<br><a id="api_UploadWithOwnerFullControlCompensatingTransaction"></a> | UploadWithOwnerFullControl<br>CompensatingTransaction | API仕様は[UploadWithOwnerFullControl](#api_UploadWithOwnerFullControl)を参照。エラー時に補償トランザクションによりアップロードしたデータを削除する。 | 戻値 | error | エラーオブジェクト | - |
| 39 | UploadWithOwnerFullControlRetOutput | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットに\[\]byte形式でアップロードする。 | 引数 | string | バケット名 | - |
| 39 | UploadWithOwnerFullControlRetOutput | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットに\[\]byte形式でアップロードする。 | 引数 | string | アップロードファイル名を含むアップロード先のパス | - |
| 39 | UploadWithOwnerFullControlRetOutput | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットに\[\]byte形式でアップロードする。 | 引数 | \[\]byte | コンテント | - |
| 39 | UploadWithOwnerFullControlRetOutput | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットに\[\]byte形式でアップロードする。 | 戻値 | \*manager.UploadOutput | アップロード結果 | - |
| 39 | UploadWithOwnerFullControlRetOutput | 「FULL_CONTROL」のACLオプション付きで指定されたS3バケットに\[\]byte形式でアップロードする。 | 戻値 | error | エラーオブジェクト | - |

### プロパティ

本機能で使用するプロパティを以下に示す。

| No | キー（論理名） | キー（物理名） | 概要 | デフォルト値 |
| --- | --- | --- | --- | --- |
| 1 | ローカルエンドポイントURL | Y00_S3_LOCAL_ENDPOINT | ローカルで使用するS3のエンドポイントURL。ローカルエンドポイントURLが設定されている場合、各種設定をローカル用にする。 | - |
| 2 | S3ローカルアクセスキー | Y00_S3_LOCAL_ACCESS_KEY | ローカルで使用するS3のアクセスキー。ローカルエンドポイントURLが設定されている場合のみ使用される。 | minioadmin |
| 3 | S3ローカルシークレットアクセスキー | Y00_S3_LOCAL_SECRET_KEY | ローカルで使用するS3のシークレットアクセスキー。ローカルエンドポイントURLが設定されている場合のみ使用される。 | minioadmin |
| 4 | マルチパートアップロードパートサイズ | Y00_S3_UPLOAD_PART_SIZE_MIB | マルチパートアップロードで使用するパートサイズ（MiB）。最小5MiBのため5以上の値を指定すること。 | 5 |
| 5 | マルチパートダウンロードパートサイズ | Y00_S3_DOWNLOAD_PART_SIZE_MIB | マルチパートダウンロードで使用するパートサイズ（MiB）。最小5MiBのため5以上の値を指定すること。 | 5 |
| 6 | アップロード並列数 | Y00_S3_UPLOAD_CONCURRENCY | アップロード時の並列数。 | 5 |
| 7 | ダウンロード並列数 | Y00_S3_DOWNLOAD_CONCURRENCY | ダウンロード時の並列数。 | 5 |
| 8 | 最大取得数 | Y00_S3_MAX_KEY_NUM | ListやCopy関数でS3から一度に取得できる数。最大1000。 | 1000 |

## 使用例

- 本サービスの使用例を以下に示す。

初期化処理

```golang
package main

import (
    // 省略...
    
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/component"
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

ダウンロード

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

アップロード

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

アップロード（補償トランザクション）。  
エラー時に補償トランザクションでアップロードしたデータを削除する。補償トランザクション用のアップロードはバージョン情報を用い、アップロードしたバージョンのデータを削除する。そのためバージョニングが有効なバケットでのみ利用可能。  
補償トランザクション用のアップロードはtransaction.TransactionalS3Accessorを利用する。

```golang
    type sampleServiceImpl struct {
        // 省略...
        s3Accessor    transaction.TransactionalS3Accessor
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

情報取得、存在チェック

```golang
    // 省略...

    // バケット名
    var bucketName string = "bucket-name"
    // 操作対象ファイルパス
    var keyPath string = "dir/samplefile.txt"
    
    // オブジェクト一覧取得
    // sample-api-goをprefixとして、オブジェクト名の一覧を取得する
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

コピー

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
    // sample-api-goフォルダの配下のファイルとフォルダ全てを対象として、sample-api-go-2フォルダにコピー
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

削除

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
    // sample-api-go-2フォルダおよび中に含まれる全てのファイルとフォルダを削除する。
    err = ts.s3Accessor.DeleteFolder(bucketName, "sample-api-go-2", true)
    if err != nil {
        return nil, customerrors.NewSystemError(err, message.E_EX_9001)
    }
```

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

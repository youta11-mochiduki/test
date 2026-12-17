# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_16：ファイルアクセス）

## 機能概要

### 概要

APサーバを配置した環境における、ファイルアクセス機能を提供する。

本システムでは、OSファイルシステムのアクセスは、コンテナ上のエフェメラルストレージでのみ利用する。本システムでは、EFSのようなNFSサービスを利用しないため、後続の処理へそのまま引き継ぐことはできない。本システムでは、ファイルの永続化するには、オブジェクトストレージに保存することとしている。

このため、APにおけるローカルファイルステムの操作は、あくまで、オブジェクトストレージに保存するまでの一時的にファイル編集・加工を行うためのI/O性能のよいストレージ領域として使用する。

本機能では、一時ファイル領域を対象とした、OSファイルシステムでのファイルおよびディレクトリ操作を行う。

本システムのようなWeb、バッチシステムにおいては、複数のリクエストを同時に受け付けた場合、ディレクトリ名やファイル名の競合発生のリスクがある。

また、ファイルダウンロード処理等は当該処理内でファイル削除を実施できないことや、開発者が残存するファイル削除処理の実装を漏らした場合、APサーバのディスク領域の枯渇によるシステム障害発生の恐れがある。このことから、以下の機能を実装・提供する。

- 定期的に自動削除される一意な名称の一時ディレクトリの作成

- 定期的に自動削除される一時ファイルの作成

- 作業ディレクトリにある一時ディレクトリおよび一時ファイルの定期削除

### API一覧

ファイルシステムでのファイル操作に関しては、Java標準のファイル操作APIを利用する。

詳細は[Java標準の公式ページのファイルAPIのパッケージの説明](https://docs.oracle.com/javase/jp/25/docs/api/java.base/java/nio/file/package-summary.html)を参照のこと。

一時ファイルの作成、削除をサポートする、本機能独自のAPIを以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 期限付き一時ディレクトリ作成 | FileAccess.createTempDirectory ()メソッド | 一時ディレクトリを作成する。<br>このメソッドにより作成されたディレクトリは一定期間が経過後、自動で一括削除される。 |
| 期限付き一時ファイル作成 | DefaultFileAccess.createFilePath(String prefix, String suffx)メソッド | 一時ファイルを作成する。<br>このメソッドにより作成されたファイルは一定期間経過後、自動で削除される。 |
| ディレクトリ削除 | DefaultFileAccess.deleteDirectoryRecursively (Path path)メソッド | 指定ディレクトリ内のファイルも含め再帰的に削除を行う。<br>「期限付き一時ディレクトリ作成」の自動削除に頼らず、指定されたディレクトリを明示的に削除したい場合に使用する。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework:spring-context | Spring Frameworkのアプリケーションコンテキストの機能を提供するライブラリであり、@Scheduledアノテーションを通じて、定期的なタスク実行や非同期処理のスケジューリングができる。 |
| java.nio.file | ファイル/ディレクトリ操作を提供するJavaの標準ライブラリ。 |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

- コンポーネント図

![](images/FW_J_COMMON_16/image1.png)

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| jp.or.kkh.yysk.fw.common.file | FileAccess | 一時ディレクトリやファイル操作を提供するインタフェース。 |
| jp.or.kkh.yysk.fw.common.file | DefaultFileAccess | 一時ディレクトリやファイル操作を提供する実装クラス。 |
| java.nio.file | Files | ファイルやディレクトリを操作するクラス。 |
| java.nio.file | Path | ファイルやディレクトリの場所を表すインタフェース。 |

### 実現方式

本機能は、Javaの標準機能であるファイルAPIパッケージを利用し、一時ディレクトリの作成、削除に関するAPIとしてFileAccessインタフェースの提供を行う。

詳細は[Java標準の公式ページのファイルAPIのパッケージの説明](https://docs.oracle.com/javase/jp/25/docs/api/java.base/java/nio/file/package-summary.html)を参照。

#### 作業ディレクトリの作成

本機能で作成する一時ディレクトリおよび一時ファイルは、設定ファイルで定義したベースディレクトリおよび一時ファイル格納ディレクトリ配下に作成していく。

アプリケーション起動時にディレクトリが存在しない場合は、@PostContructによって各ディレクトリを作成する。

なお、一時ファイル格納ディレクトリはシステムプロパティ「java.io.tmpdir」配下に作成する。

#### 一時ディレクトリ作成

Java標準機能であるjava.nio.file.Files#createTempDirectoryを利用し、ベースディレクトリ配下にディレクトリを作成する。

ディレクトリの接頭辞には、現在日付を「yyyyMMddHHmm_」の形式で自動設定し、定期削除時にディレクトリの作成日の識別に使用する。この機能は一時ディレクトリの作成先や接頭辞を指定する必要があるため、内部実装を隠蔽したFileAccess.createTempDirectory ()メソッドを提供する。

現在日付の取得に関しては、「ソフトウェアフレームワーク機能設計書_FW_J_COMMON_10_システム日時取得」を参照すること。

ディレクトリの保存期間や削除処理のスケジュールのパラメータを設定できるようにして、開発者が利用しやすいようにする。

#### 一時ディレクトリの定期削除

呼び出し元スレッドの終了タイミングで、削除できない一時ディレクトリを削除する機能を提供する。FileAccess.deleteTempDirectory()メソッドとして、Springの@Scheduledで定期的に処理を実行する処理として定義することで実現する。以下の通り、一時ディレクトリ作成機能で付与された接頭辞に基づき、削除対象を識別して削除を実行する。

- スケジュール起動

  - 設定ファイル(application.yml)に定義したcron式のスケジュールで自動起動する。

- 削除対象のディレクトリ一覧を取得

  - 一時ベースディレクトリ内のディレクトリのうち、SWFWで指定した分数を経過したディレクトリを一覧取得する。

- ディレクトリ削除

ディレクトリ削除を実行する。削除対象が階層構造の場合、再帰的に削除処理を行う。一時ディレクトリの取得または削除に失敗した場合は、WARNログを出力する。

#### ディレクトリの再帰的な削除

ディレクトリやファイルの削除は、Java標準機能であるjava.nio.file.Files#deleteを利用する。ただし、この機能でディレクトリを指定すると、ディレクトリが空でない（ファイルまたはディレクトリが格納されている）場合には、例外が発生する。そこで、FileAccess.deleteDirectoryRecursivelyメソッドを実装し、以下の通りディレクトリを一括で削除するため、再帰的に処理を実行することで、下層に存在するファイルまたはディレクトリから先に削除する。

このメソッドは、一時ディレクトリの定期削除処理だけでなく、業務APで明示的にディレクトリ一括削除する場合にも使用できるためAPI公開もする。

- 削除対象がディレクトリかの判定

  - 削除対象がディレクトリの場合、格納されているオブジェクトを全て取り出し、再帰的に自身を呼び出す。何も格納されていないディレクトリまたはファイルの場合、それが最下層となるため、優先して削除される対象となる。

- ディレクトリまたはファイルを削除

  - 削除対象のディレクトリまたはファイルを削除する。

#### 一時ファイル作成

Java標準機能であるjava.nio.file.Files#createTempFileを利用し、一時ファイル格納ディレクトリ配下にファイルを作成する。

#### 一時ファイルの定期削除

ファイル作成後に一定時間経過したファイルの削除機能を提供する。Springの@Scheduledで定期的に実行し、ファイルの最終更新日時とOSの現在日時を比較することで一定時間経過したファイルの削除を行う。

一時ファイルの定期削除は、一時ファイル作成時に「ソフトウェアフレームワーク機能設計書_FW_J_COMMON_10_システム日時取得」を利用したファイル名の一意性担保を実現していないため、テスト時刻を用いてのテストは行うことができないことに注意すること。

## 機能詳細

### API仕様

#### 通常のディレクトリ・ファイル操作

Javaの標準機能であるファイルAPI（java.nio.fileパッケージ）を利用する。

詳細は[Java標準の公式ページのファイルAPIのパッケージの説明](https://docs.oracle.com/javase/jp/25/docs/api/java.base/java/nio/file/package-summary.html)を参照のこと。

#### 一時ディレクトリ作成・削除

本機能が提供するAPIの仕様を以下に示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| createTempDirectory | 一時ディレクトリを作成する | I | - | - | - |
| createTempDirectory | 一時ディレクトリを作成する | O | 一時ディレクトリパス | tempDirectoryPath | Path |
| createTempFile | 一時ファイルを作成する | I | プレフィックス | prefix | String |
| createTempFile | 一時ファイルを作成する | I | サフィックス | suffix | String |
| createTempFile | 一時ファイルを作成する | O | 一時ファイルパス | tempFilePath | Path |
| deleteDirectoryRecursively | ディレクトリを削除する | I | 削除パス | path | Path |
| deleteDirectoryRecursively | ディレクトリを削除する | O | - | - | - |

##### FileAccessインタフェース

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| createTempDirectory | 一定期間が経過後、自動で一括削除される保存期限付きの一時ディレクトリを作成する | I | - | - | - |
| createTempDirectory | 一定期間が経過後、自動で一括削除される保存期限付きの一時ディレクトリを作成する | O | 一時ディレクトリパス | tempDirectoryPath | Path |
| deleteDirectoryRecursively | createTempDirectoryの自動削除機能に頼らず、明示的にディレクトリを削除する | I | 削除対象ディレクトリ | path | Path |
| deleteDirectoryRecursively | createTempDirectoryの自動削除機能に頼らず、明示的にディレクトリを削除する | O | - | - | - |

###### FileAccess.createTempDirectory ()メソッド

####### 事前条件

なし

####### 入力情報

なし

####### 出力情報

| 論理項目名           | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 一時ディレクトリパス | \-         | Path     |      |

####### 処理ロジック

- 現在日付から一時ディレクトリの接頭辞を作成

  - 現在日付をyyyyMMddHHmm形式で取得し、アンダースコアを末尾に付与して接頭辞とする。

- 一時ディレクトリを作成

<!-- -->

- Files#createTempDirectoryメソッドを利用し、設定ファイルに記載した一時ベースディレクトリ配下に、接頭辞を付与したランダムな名称の一時ディレクトリを作成する。作成したディレクトリのPathオブジェクトを返却する。

####### 例外

- SystemException

  - 一時ディレクトリの作成に失敗する場合

###### DefaultFileAccess.createFilePath(String prefix, String suffx)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名     | 物理項目名 | データ型 | 備考       |
| --- | --- | --- | --- |
| プレフィックス | prefix     | String   | Nullを許容 |
| サフィックス   | suffix     | String   | Nullを許容 |

####### 出力情報

| 論理項目名       | 物理項目名   | データ型 | 備考 |
| --- | --- | --- | --- |
| 一時ファイルパス | tempFilePath | Path     |      |

####### 処理ロジック

- 一時ファイルの作成

  - 一時ファイル格納用ディレクトリにファイルが作成されるよう、入力情報の引数を指定してFiles.createTempFileを呼び出す。

####### 例外

- SystemException

  - 一時ファイル作成に失敗する場合

<span id="_Ref192522272" class="anchor"></span>

###### DefaultFileAccess.deleteDirectoryRecursively (Path path)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名               | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 削除対象ディレクトリパス | path       | Path     |      |

####### 出力情報

なし

####### 処理ロジック

- 引数がディレクトリかどうか判別

  - 引数がディレクトリの場合、格納されているオブジェクトをすべて取得して再帰的に自身を呼び出す。

- 削除を実行

  - 再帰処理がすべて完了した後、削除処理を実行する。

####### 例外

- IOException

  - ディレクトリまたはファイルの削除に失敗する場合

### プロパティ／環境変数

本機能で使用するプロパティについては、設定ファイル(application.yml)に設定する。設定項目を以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| yysk.file.baseDir | 〇 | ベースディレクトリ | - |  |
| yysk.file.delete.cron | ○ | ベースディレクトリ内の一時ディレクトリ削除処理のスケジュール間隔 | - | cron形式で指定 |
| yysk.file.expirationMinutes | - | ベースディレクトリ内の一時ディレクトリの作成日時から保存する分数 | 30 | 正の整数で指定 |
| yysk.file.tempFileDirName | - | 一時ファイル格納ディレクトリ名 | temp_file_dir |  |
| yysk.file.<br>tempFileDeleteCycleSeconds |  | 一時ファイル格納ディレクトリ内の一時ファイル削除周期（秒） | 300 | 正の整数で指定 |
| yysk.file.<br>tempFileExpirationMinutes |  | 一時ファイル格納ディレクトリ内の一時ファイルの作成日時から保存する秒数 | 600 | 正の整数で指定 |

以下に設定例を示す。（10分毎に、作成から30分以上たったディレクトリを削除する例）

yysk:

file:

baseDir: \${java.io.tmpdir}/yysk_work

expirationMinutes: 30

delete:

cron: “\* \*/10 \* \* \* \*”

### セキュアコーディングの注意事項（ディレクトリトラバーサル）

ユーザーからの入力値をもとにしたファイルパスの指定がある場合、ファイルパスの入力に際し相対パスを利用している場合、動作環境によっては想定外のファイルの情報を取得してしまう他、システム内部への不正アクセスに繋がる危険性が考えられる。

通常、このような指定を避け固定のディレクトリを指定するファイル名にディレクトリがふくまれないようにする、ディレクトリへのアクセス文字列（「..」）の入力を不可とする入力チェックを実施するなど、ディレクトリトラバーサルへのセキュアコーディング対策を考慮すること。

## 利用例

本機能の利用例を以下に示す。

### pom.xml

本機能を利用するためには、以下の依存関係の設定が必要である。

\<dependencies\>

\<dependency\>

\<groupId\>jp.or.kkh.yysk\</groupId\>

\<artifactId\>yysk-fw-common\</artifactId\>

\</dependency\>

\</dependencies\>

### ファイル操作

@RequiredArgsConstructor

public class Sample {

// FileAccessをDI（コンストラクタインジェクション）

private final FileAccess fileAccess;

public void sample() throws IOException {

// 一時ディレクトリ作成（一定期間後に自動で削除される）

Path tempDirPath = fileAccess.createTempDirectory(); // 一時ディレクトリ作成

// java.nio等の標準APIで一時ディレクトリにファイルを作成

Path tempFile = Files.createFile(tempDirPath.resolve("sampleFile.txt"));

// ファイルに書き込み

// omitted

// java.nio等の標準APIで一時ディレクトリ配下に、ディレクトリを作成

Path newDirectoryPath = tempDirPath.resolve(“newDirectory”);

Files.createDirectory(newDirectoryPath);

// 自動削除に頼らず即時にディレクトリ配下を削除したい場合のみ以下を呼び出す

fileAccess.deleteDirectoryRecursively(tempDirPath);

// 一時ファイル作成

// 作成したファイルにデータを流して利用すること

// ファイル名にはランダム文字列が含まれているためリネームして利用すること

Path path = fileAccess.createTempFile(null, ".tmp");

try (BufferedOutputStream bos = new BufferedOutputStream(

new FileOutputStream(tempFilePath.toFile()))){

// ommited 一時ファイルに必要な情報を流すこと

}

}

}

## その他

### システム基盤とのインタフェース

通常のファイル操作については、Java標準のファイル操作APIを利用する。Javaの場合、標準的な一時ファイル領域はデフォルトではJavaのシステムプロパティjava.io.tmpdirプロパティの値に基づく。

Linuxの場合は、一般的に/tmpディレクトリになる。APが利用するディスク領域として、システム基盤開発者に認識してもらうこと。

### 利用するDBテーブル

なし。

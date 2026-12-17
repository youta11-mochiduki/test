# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_35：GoogleDriveアクセス）

## 機能概要

### 概要

オンラインおよびバッチアプリケーションからGoogle Driveに認証・接続する機能を提供する。

本システムでは、国民向けのダッシュボード機能として、BIツールにTableau Publicを利用することを想定しており、データソースとしてサポートされているGoogle Driveへのファイル操作を本機能により実現する。

なお、アプリケーションからGoogle Driveへの認証には、Workload Identityを利用する。Workload Identityを利用することで、サービスアカウントキー(IDとパスワード)ではなくトークンを用いてGoogle Driveに認証を行うことができる。これにより、アプリケーション側でIDやパスワードを保持する必要がなくなり、セキュリティが強化される。

詳細はGoogle公式ドキュメントの[Workload Identity連携](https://cloud.google.com/iam/docs/workload-identity-federation?hl=ja)を参照のこと。

### API一覧

Google DriveへのアクセスにはGoogle Drive APIを利用する。

Javaでの実装には[Google API Clientライブラリ](https://developers.google.com/api-client-library/java?hl=ja)を利用するため[Google Drive API v3のJavadoc](https://googleapis.dev/java/google-api-services-drive/latest/index.html)と[Google Drive API Client Library for JavaのGitHub](https://github.com/googleapis/google-api-java-client-services/tree/main/clients/google-api-services-drive/v3)を参照すること。

また、アクセス機能を実装するコンポーネントにアノテーションを付与しておくことでGoogle Driveアクセス時の外部通信ログ(処理開始・終了の処理時間など)の出力を行うため、以下のAPIを提供する。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| Google Driveアクセス | @GoogleDriveAccess | Google Driveへの認証・リソースを行うコンポーネントに付与するアノテーション。付与されたコンポーネントのメソッドは外部通信に伴うログ出力を行う。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

なお、ログ出力に関するライブラリは「ソフトウェアフレームワーク機能設計書_FW_J_COMMON_06_ロギング」を参照すること。

| ライブラリ名 | 説明 |
| --- | --- |
| com.google.api-client:google-api-client | Google APIクライアントライブラリのコア部分。Google APIを利用するための基本的な機能を提供する。 |
| com.google.oauth-client:google-oauth-client | Google APIへの認証認可のためのライブラリ。トークンの取得と管理を行う。 |
| com.google.apis:google-api-services-drive | Google Drive APIのクライアントライブラリ。Google Driveのリソースにアクセスするための機能を提供する。 |
| com.google.cloud:libraries-bom | GCPのAPIをバージョン管理するライブラリ。 |

### コンポーネント構成

google-api-client、google-oauth-clientおよびgoogle-api-services-driveの仕様に準ずる。

![](images/FW_J_COMMON_35/image1.png)

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| com.google.api.services.drive | Drive | Google Driveにアクセスするためのクラス |
| jp.or.kkh.yysk.fw.common.aspect | GoogleDriveAccessLogAspect | Google Driveアクセスログを出力するAspectクラス |
| jp.or.kkh.yysk.fw.common.google | GoogleDriveAccess | Google Driveにアクセスするメソッドの付与するアノテーション |
| jp.or.kkh.yysk.fw.common.google.config | DriveConfig | 本機能のコンフィグクラス |
| jp.or.kkh.yysk.fw.common.google.config | DriveConfigurationProperties | 設定ファイルの読み込みクラス |
| jp.or.kkh.yysk.fw.common.google.config | DriveAwsSecurityCredentialsSupplier | WIF認証で利用するAWS認証情報を供給するクラス |
| com.google.auth.oauth2 | AwsSecurityCredentialsSupplier | AWS認証情報を取得するためのインタフェース |

### 実現方式

#### リソースアクセス

Googleが提供するWorkload Identityを利用し、Google Driveへの認証を行う。

これにより、サービスアカウントキー(IDとパスワード)ではなくトークンを用いてGoogle Driveに認証し、AWSアカウントからWorkload Identity Pool経由でサービスアカウントの権限を利用することができる。

認証設定の完了後、アプリ内でWorkload Identity連携を用いてGoogle Cloud Security Token Serviceトークンを取得し、Google Drive APIを利用してGoogle Driveへのリソースアクセスを実現する。

なお、AWSクレデンシャル（WIF認証で取得した、一時的なセッショントークンを含む認証情報）については、取得後一定時間でローテーションするため、認証情報の有効期限切れが発生する。本機能では、Driveオブジェクトが認証情報を必要とした時にAWSクレデンシャルの再取得を行うDriveAwsSecurityCredentialsSupplierを実装することで、認証情報の有効期限切れを解消する。

本機能について、カスタムでのAPI提供は行わない。

詳細は、認証については[Workload Identity連携](https://cloud.google.com/iam/docs/workload-identity-federation-with-other-clouds?hl=ja)、リソースアクセスについては[Google Drive API](https://developers.google.com/drive/api/reference/rest/v3?hl=ja)を参照すること。Java アプリケーションでの実装にあたっては[Google API Clientライブラリ](https://developers.google.com/api-client-library/java?hl=ja)を利用するため、[Google Drive API v3のJavadoc](https://googleapis.dev/java/google-api-services-drive/latest/index.html)と[Google Drive API Client Library for JavaのGitHub](https://github.com/googleapis/google-api-java-client-services/tree/main/clients/google-api-services-drive/v3)を参照すること。

#### ログ出力

Google Driveアクセスアノテーションをカスタムで作成し、Google Drive認証およびリソースアクセスを行うメソッドを明示できるようにする。加えて、Google Driveアクセスアノテーションが付与されたメソッドに対し処理の開始・終了、処理時間についての情報ログを出力するAOPの処理を実装する。

AOPに関しては「ソフトウェアフレームワーク機能設計書_FW_J_COMMON_02_AOP」、ログに関しては「ソフトウェアフレームワーク機能設計書_FW_J_COMMON06_ロギング」をそれぞれ参照すること。

## 機能詳細

### API仕様

Google Driveのリソースアクセスは、Google Drive APIの仕様に準ずる。[Google Drive API v3のJavadoc](https://googleapis.dev/java/google-api-services-drive/latest/index.html)と[Google Drive API Client Library for JavaのGitHub](https://github.com/googleapis/google-api-java-client-services/tree/main/clients/google-api-services-drive/v3)を参照すること。

以降では、本機能が独自に提供するAPIの仕様を以下に示す。

### アクセスログ出力

##### @GoogleDriveAccess

SWFWより提供するアノテーションである。メソッドに付与することで、メソッド実行前後でログ出力を行う。開始ログにはGoogle Driveアクセスを開始するメッセージ、終了ログにはGoogle Driveアクセスを終了するメッセージと処理時間（ms単位）を記録する。

### プロパティ／環境変数

Googleドライブにアクセスする場合は、Workload Identity認証の設定情報（jsonファイル形式のWIF設定ファイル）が必要である。本設定はGoogleのプロジェクト情報等の環境依存値を含むため、SSMパラメータストアに「yysk.google.drive.wif-auth-json」プロパティをjson文字列として管理し、AP起動時にcom.google.api.services.drive.Driveオブジェクトに設定する。

本設定は、認証情報は含まないため、SSMパラメータストアのSecureString型での管理は不要で、String型のデータとして管理する。

なお、SSMパラメータストアが存在しないような、ローカル環境でも動作確認を容易にするため、当該jsonファイルを開発端末等のローカルファイルシステムに配置し、application.ymlにファイルパスを記述することも可能とする。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| yysk.google.drive.wif-auth-json | -<br>※ | WIF認証の設定情報 | - | SSMパラメータストアのString型のデータとして管理 |
| yysk.google.drive.wif-config-path | -<br>※ | ローカル環境での動作確認用のWIF設定ファイルパス | - | ローカル環境での動作確認向けの設定で通常は設定しない |
| yysk.google.drive.enable | ○ | true/false<br>GoogleDriveアクセスを行う場合はtrue | - | - |

※yysk.google.drive.wif-auth-jsonまたはyysk.google.drive.wif-config-pathのいずれかの指定が必須。

application.ymlの設定例を以下に示す。

WIF設定ファイルの配置先は、application-（プロファイル）.ymlで環境に応じて設定を切り変えるようにする。

application.yml

```
yysk:
  google:
    drive:
      enable: true
```

application-local.yml

```
yysk:
  google:
    drive:
      wif-config-path: C:\work\credentials.json
```

### 使用制限に関する注意事項

Google Drive APIは無制限に利用できるわけではなく、60秒あたり12,000リクエストという制限が設けられている。そのため、リクエストに失敗した場合に備えて再試行する処理の実装を検討すること。

詳細は、[Google Workspaceの公式Docs](https://developers.google.com/workspace/drive/api/guides/limits?hl=ja)を参照すること。

## 利用例

### pom.xml

本機能を利用するには、以下の設定が必要である。

\<dependencies\>

\<dependency\>

\<groupId\>jp.or.kkh.yysk\</groupId\>

\<artifactId\>yysk-fw-common\</artifactId\>

\</dependency\>

\</dependencies\>

### Google Driveアクセスの利用

本システムでは、Workload Identity連携用のサービスアカウントがもつ個別ドライブではなく、共有ドライブを利用することを前提としている。そのため利用例についても、共有ドライブに対する操作を前提として記述する。

- Repositoryインタフェースの実装例

public interface AnalysisDataRepository {

List\<File\> listFiles(String driveFolderId);

File uploadFile(String localFilePath, String mimeType, String driveFolderId);

}

- Repositoryクラスの実装例

// omitted

import com.google.api.services.drive.Drive;

import com.google.api.services.drive.model.File;

import com.google.api.services.drive.model.FileList;

@Repository

@Slf4j

@RequiredArgsConstructor

public class AnalysisDataRepositoryImpl implements AnalysisDataRepository {

private final ApplicationLogger appLogger = LoggerFactory.getApplicationLogger(log);

private final Drive drive; // SWFWが用意したGoogle Driveアクセス用オブジェクトをDI

// Google Drive のファイルを一覧取得するメソッド

@GoogleDriveAccess // アクセス開始・終了ログ出力用アノテーション

public List\<File\> listFiles(String driveFolderId) {

try {

// リクエストを作成

// set○○は、共有ドライブにアクセスするために必要な設定

Drive.Files.List request = drive.files().list()

.setSupportsAllDrives(true)

.setIncludeItemsFromAllDrives(true)

.setCorpora("drive")

.setDriveId(driveFolderId);

FileList fileList = request.execute();

appLogger.info(MessageIds.I_A01_0001, request.buildHttpRequest().getUrl()); // URLをログ出力

return fileList.getFiles();

} catch (IOException e) {

// SystemExceptionにラップするなど、適切に処理する

throw new SystemException(e, "メッセージID");

}

}

// 次ページへ続く

// 前ページ続き

// Google Drive にファイルをアップロードするメソッド

@GoogleDriveAccess // アクセス開始・終了ログ出力用アノテーション

public File uploadFile(String localFilePath, String mimeType, String driveFolderId) {

try {

Path filePath = Path.of(localFilePath);

FileContent mediaContent = new FileContent(mimeType, filePath.toFile());

File fileMetadata = new File();

fileMetadata.setName(filePath.getFileName().toString());

if (StringUtils.hasText(driveFolderId)) {

fileMetadata.setParents(Collections.singletonList(driveFolderId));

} else {

// driveFolderIdを指定しない場合、ルートディレクトリにアップロードされるが、

// 本システムでは、共有ドライブ利用のためdriveFolderIdなしは例外とする

}

Drive.Files.Create request = drive.files().create(fileMetadata, mediaContent)

.setSupportsAllDrives(true); // 共有ドライブ利用のための設定

appLogger.info(MessageIds.I_A01_0001, request.buildHttpRequest().getUrl()); // URLを出力

return request.execute();

} catch (IOException e) {

// SystemExceptionにラップするなど、適切に処理する

throw new SystemException(e, "メッセージID");

}

}

}

## その他

### システム基盤とのインタフェース

Googleが提供するWorkload Identityを利用し、Google Driveへの認証を行うため、

システム基盤開発者と協力しWorkload Identity連携の認証設定を行う必要がある。

Workload Identity Poolとサービスアカウントを用意し、サービスアカウントにはアクセス先のGCPリソースに対する最低限の権限（ファイルの参照・作成・更新）を付与する。

その後、Workload Identity Poolが信頼する外部Identity Providerを、AWSアカウントごとに登録し、Workload Identity Poolとサービスアカウントを連携させる。

Google Cloud ConsoleからWIF設定ファイルをダウンロードし、Java アプリケーションにて読み込み、Driveオブジェクトを生成することでAccess Tokenの取得とGoogle Driveアクセスが可能となる。

### 利用するDBテーブル

なし。

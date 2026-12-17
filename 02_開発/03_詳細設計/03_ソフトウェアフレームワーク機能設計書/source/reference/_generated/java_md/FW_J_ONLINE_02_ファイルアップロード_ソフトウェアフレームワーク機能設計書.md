# ソフトウェアフレームワーク機能設計書（FW_J_ONLINE_02：ファイルアップロード）

## 機能概要

### 概要

本機能では、クライアントからのファイルアップロードリクエストを受信し、後続のビジネスロジックがアップロードされたファイルにアクセスできる機能を提供する。

本機能を使用することにより、multipart/form-dataによるファイルアップロードに対応したエンドポイントを作成することが可能となる。

### API一覧

Spring MVCの仕組みを利用するため、本機能の独自のAPIは提供しない。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot:spring-boot-starter-webmvc | Spring Bootを使用してWebアプリケーションを開発するためのスターターパッケージ |

### コンポーネント構成

Spring MVCのコンポーネント構成に準ずる。

### 実現方式

multipart/form-dataによるファイルアップロードに対応するため、Spring MVCが提供するMultipartFileを利用する。

また、アップロードされたファイルが空でないことや、許容サイズ内であることを確認する為、「FW_J_COMMON_09 入力チェック（サーバ）」し、バリデーションを行う。

MultipartFileの利用方法については、[利用例](#利用例)を参照されたい。

## 機能詳細

### API仕様

なし

### プロパティ／環境変数

Spring BootのMultipart関連の代表的な設定を以下に示す。

他の設定値については[Spring Boot公式ドキュメント](https://docs.spring.io/spring-boot/appendix/application-properties/index.html#application-properties.web.spring.servlet.multipart.file-size-threshold)を参照されたい。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| spring.servlet.multipart.file-size-threshold | - | データサイズ※1<br>（例）1MB | 0B | ディスクにファイルを書き込むしきい値。※2<br>SpringBootのプロパティのデフォルト値は0Bであるが、本機能では、Tomcat自体のデフォルト値と合わせ、1MBを設定することを推奨する。 |
| spring.servlet.multipart.max-file-size | - | データサイズ※1<br>（例）1MB | 1MB | 最大ファイルサイズ |
| spring.servlet.multipart.max-request-size | - | データサイズ※1（例）10MB | 10MB | 最大リクエストサイズ |

※1 [org.springframework.util.unit.DataSizeクラス](https://docs.spring.io/spring-framework/docs/current/javadoc-api/org/springframework/util/unit/DataSize.html)により指定可能なデータサイズ形式

※2 spring.servlet.multipart.file-size-thresholdのサイズを超えるファイルをアップロードする場合、アプリケーションサーバー既定の一時ディレクトリに一時ファイルが保存され処理終了時に通常、自動でファイル削除される。

なお、Spring BootによるTomcat同梱サーバ起動時、通常一時保存先のディレクトリは「\${java.io.tmpdir}/tomcat.\<ランダムな識別子\>」となるが、spring.servlet.multipart.locationプロパティを設定しディレクトリを変更する場合には、他の一時ファイル領域のディレクトリと競合が発生しないようディレクトリ設計に注意すること。

## 利用例

MultipartFileを利用したファイルアップロード用のエンドポイントを作成するための利用例を以下に示す。

RestControllerのハンドラメソッドの引数にJava Beanを使用する場合と、Java Beanを使用せず、メソッドパラメータに指定する場合の例について示す。

- Java Beanを使用する場合

  - フォームの作成

MultipartFileをメンバに持つフォームを作成する。

@Data

public class MultiPartFileRequest {

@NotNull

private MultipartFile testFile;

@NotNull

private String testString;

}

また、以下のように、MultipartFileやStringなど複数のパートを受け取り、フォームにバインドすることが可能である。

※「FW_J_COMMON_09 入力チェック（サーバ）」を参照し、適切なバリデーションアノテーションを付与すること

@RestController

@RequestMapping("/file/upload")

@Slf4j

public class FileUploadController {

@PostMapping("/multipart-file")

public ResponseEntity\<Object\> upload(@Validated MultiPartFileRequest request) {

MultipartFile file = request.getTestFile();

try {

log.info("testFile:{}", new String(file.getBytes(), StandardCharsets.UTF_8));

log.info("testString:{}", request.getTestString());

} catch (IOException e) {

throw new RuntimeException(e);

}

return ResponseEntity.ok().build();

}

}

Controllerの作成

- メソッドパラメータに指定する場合

  - Controllerの作成

MultipartFileをメソッドパラメータにもつメソッドを作成する。

@RestController

@RequestMapping("/file/upload")

@Slf4j

public class FileUploadController {

@PostMapping("/multipart")

public ResponseEntity\<Object\> upload(@NotNull MultipartFile testFile, @NotNull String testString) {

try {

log.info("file:{}", new String(testFile.getBytes(), StandardCharsets.UTF_8));

log.info("name:{}", testString);

} catch (IOException e) {

throw new RuntimeException(e);

}

return ResponseEntity.ok().build();

}

}

また、以下のように、MultipartFileやStringなど複数のパートを受け取ることが可能である。

※「FW_J_COMMON_09 入力チェック（サーバ）」を参照し、適切なバリデーションアノテーションを付与すること

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

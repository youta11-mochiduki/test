# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_25：ZIPユーティリティ）

## 機能概要

### 概要

ダウンロードファイルのZIP圧縮および解凍を行うユーティリティを提供する。

### API一覧

実現にはJavaの標準クラスであるZipInputStream、ZipOutputStreamクラスを利用するため、独自のAPI提供は行わない。

詳細は[ZipInputStream](https://docs.oracle.com/javase/jp/21/docs/api/java.base/java/util/zip/ZipInputStream.html)および[ZipOutputStream](https://docs.oracle.com/javase/jp/21/docs/api/java.base/java/util/zip/ZipOutputStream.html)のJavadocを参照すること。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| Java標準機能<br>java.util.zip.ZipInputStream | ZIP形式のファイルの入力ストリームを提供するJavaの標準ライブラリ。 |
| Java標準機能<br>java.util.zip.ZipOutputStream | ZIP形式のファイルの出力ストリームを提供するJavaの標準ライブラリ。 |

### コンポーネント構成

ZipInputStream、ZipOutputStreamの仕様に準ずる。

### 実現方式

なし。

## 機能詳細

### API仕様

ZipInputStream、ZipOutputStreamのAPI仕様に準ずる。

### プロパティ／環境変数

なし。

## 利用例

本機能の利用例を以下に示す。

ZIPの解凍・圧縮を行う際は、OutOfMemoryの発生を防ぐためにオンメモリでの作業は行わず、ファイルストレージを利用する。

### ZIP解凍

以下のように実装することで、ZIPファイルを指定のディレクトリに解凍できる。

【ZIP解凍ロジックの実装】

```
@Component
public class ZipComponent {

    public void unzipFile(String zipFilePath, String destDir) throws IOException {
        Path destDirPath = Path.of(destDir);
        this.createDirectory(destDirPath);
        try (InputStream fis = Files.newInputStream(Path.of(zipFilePath));
            ZipInputStream zis = new ZipInputStream(fis)) {
            ZipEntry zipEntry = null;
            while ((zipEntry = zis.getNextEntry()) != null) {  //ZIPファイルの中身を1つずつ確認する
                Path newFilePath = getNewFilePath(destDirPath, zipEntry);
                if (zipEntry.isDirectory()) { //ディレクトリならフォルダ作成
                    this.createDirectory(newFilePath);
                } else {  //ファイルならフォルダに書き出す
                    Path parentDir = newFilePath.getParent();
                    this.createDirectory(parentDir);
                    try (OutputStream fos = Files.newOutputStream(newFilePath)) {
                        zis.transferTo(fos);
                    }
                }
            }
            // ZIPを読み終わったらZIPエントリを閉じる
            // 閉じることで、ZIPストリームが正しく処理されることが保証される
            zis.closeEntry();
        }
    }

    // ZIPの中身に対応したPathオブジェクトの作成
    private Path getNewFilePath(Path destinationDir, ZipEntry zipEntry) throws IOException {
        String entryName = zipEntry.getName();
        if (entryName.equals("/")) {
            return destinationDir;
        }
        Path destFilePath = destinationDir.resolve(entryName).normalize();
        if (!isCorrectPath(destFilePath, destinationDir)) {
            // omitted：対象ディレクトリ外にフォルダが作られたらエラー
        }
        return destFilePath;
    }

    // pathがdestinationDir以下にあるかどうかをチェック
    private boolean isCorrectPath(Path path, Path destinationDir) {
        return path.startsWith(destinationDir);
    }

    //ディレクトリを作成する
    private void createDirectory(Path path) throws IOException {
        if (Files.notExists(path)) {
            try {
                Files.createDirectories(path);
            } catch (IOException e) {
                // omitted
                throw e;
            }
        }
    }
}
```

【呼び出し側の実装】

```
@RequiredArgsConstructor
public class ZipCall {

    private final ZipComponent zipComponent;
    private final FileAccess fileAccess;

    public void zipCall(Path sourceDirPath) {
        Path destDirPath = fileAccess.createTempDirectory(); // 一時ディレクトリを作成
        String zipFilePathStr = sourceDirPath.toString(); // ZIPファイルパス文字列を取得
        String destDirStr = destDirPath.toString(); // 解凍先パス文字列を取得
        try {
            // 第一引数にZIPファイルパス文字列、第二引数に解凍先パス文字列を指定
            zipComponent.unzipFile(zipFilePathStr, destDirStr);
        } catch (IOException e) {
            // 例外が発生した場合、SystemExceptionをthrowする
            throw new SystemException(e, "メッセージID");
        }
    }
}
```

なお、一時ディレクトリ作成用クラス（FileAccessクラス）の利用方法については、「ソフトウェアフレームワーク機能設計書_FW_J_COMMON_16_ファイルアクセス」を参照すること。

### ZIP圧縮

以下のように実装することで、指定のディレクトリにZIP圧縮できる。

【ZIP圧縮ロジックの実装】

```
@Component
public class ZipComponent {
    public void zipDirectory(String sourceDir, String zipFilePath) throws IOException {
        Path sourceDirPath = Path.of(sourceDir);
        try (OutputStream fos = Files.newOutputStream(Path.of(zipFilePath));
            ZipOutputStream zos = new ZipOutputStream(fos);
            Stream<Path> paths = Files.walk(sourceDirPath)) {
            try {
                paths.forEach(path -> {
                    // sourceDirPathから圧縮対象ファイルまでの差分パスを取得し、zipEntryに入れる
                    // 圧縮対象が空フォルダの場合、末尾にスラッシュ”/”を付与する
                    ZipEntry zipEntry = new ZipEntry(sourceDirPath.relativize(path).toString()
                        + (Files.isDirectory(path) ? "/" : ""));
                    try {
                        zos.putNextEntry(zipEntry);
                        if (!Files.isDirectory(path)) {
                            Files.copy(path, zos);
                        }
                        zos.closeEntry();
                    } catch (IOException e) {
                        throw new UncheckedIOException(e);
                    }
                });
            } catch (UncheckedIOException e) {
                // omitted
                throw e.getCause();
            }
        }
    }
}
```

【呼び出し側の実装】

```
@RequiredArgsConstructor
public class ZipCall {

    private final ZipComponent zipComponent;
    private final FileAccess fileAccess;

    public void zip(Path sourceDirPath) {
        Path zipDirPath = fileAccess.createTempDirectory(); // 一時ディレクトリを作成
        String sourceDirPathStr = sourceDirPath.toString(); // 圧縮対象フォルダ文字列を取得
        String zipFilePathStr = zipDirPath.toString() + "\\test.zip"; // 圧縮後パス文字列を取得
        try {
            // 第一引数に圧縮対象フォルダ、第二引数に圧縮後のファイルパスを指定
            zipComponent.zipDirectory(sourceDirPathStr, zipFilePathStr);
        } catch (IOException e) {
            // 例外が発生した場合、SystemExceptionをthrowする
            throw new SystemException(e, "メッセージID");
        }
    }
}
```

なお、一時ディレクトリ作成用クラス（FileAccessクラス）の利用方法については、「ソフトウェアフレームワーク機能設計書_FW_J_COMMON_16_ファイルアクセス」を参照すること。

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

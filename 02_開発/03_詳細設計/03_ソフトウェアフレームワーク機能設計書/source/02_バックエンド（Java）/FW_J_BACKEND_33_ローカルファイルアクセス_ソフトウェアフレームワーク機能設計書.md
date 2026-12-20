# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_33：ローカルファイルアクセス）

## 機能概要

### 概要

本機能は、処理の途中で使用するコンテナ内の一時ファイル及び一時ディレクトリについて、作成、読み書き及び削除を行う共通機能を提供する。

一時ディレクトリは専用領域（既定値：`/tmp/kenpoapp/work`）に、一時ファイルはファイル用の専用領域（既定値：`/tmp/temp_file_dir`）に作成する。処理が終了し不要になったものは、その時点で削除する。ダウンロード後まで保持するものや転送中のものは、呼び出し元が削除を指示するまで保持する。

異常終了などにより削除されずに残ったものは、`@Scheduled`により定期的に削除する。

読み書きには、Java標準の`java.nio.file`（Files、Path）を利用する。本機能は、一時ファイルの作成、管理及び削除を提供する。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 一時ファイル作成 | [LocalFileAccess.createTempFile(String prefix, String suffix)メソッド](#localfileaccess.createtempfilestring-prefix-string-suffixメソッド) | 一時ファイルの専用領域に一時ファイルを作成し、そのパスを返却する。 |
| 一時ディレクトリ作成 | [LocalFileAccess.createTempDirectory()メソッド](#localfileaccess.createtempdirectoryメソッド) | 一時ディレクトリの専用領域に一時ディレクトリを作成し、そのパスを返却する。 |
| 削除 | [LocalFileAccess.delete(Path path)メソッド](#localfileaccess.deletepath-pathメソッド) | 使用を終えた一時ファイル又は一時ディレクトリを削除する。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| java.nio.file（Java標準） | 一時ファイル・一時ディレクトリの作成、一覧取得、削除を行う（Files、Path）。 |
| org.springframework.scheduling（Spring Framework） | `@Scheduled`により定期削除を実行する。`@EnableScheduling`は本機能の設定クラスで指定する。 |
| FW_J_BACKEND_09 ロギング | 削除の失敗や使用中のまま長時間経過した一時ファイルを、監視ログとして出力する。 |
| FW_J_BACKEND_11 プロパティ管理 | 専用領域のパス、定期削除の設定値を取得する。 |
| FW_J_BACKEND_26 システム時刻取得 | 一時ディレクトリ名の作成日時、及び定期削除の期限判定の現在時刻を取得する（SystemDate）。 |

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
        subgraph fw["ソフトウェアフレームワーク"]
            LFA["LocalFileAccess"]:::impl
            LFI["DefaultLocalFileAccess"]:::impl
            REG["TempFileRegistry"]:::impl
            LFC["LocalFileAccessConfig"]:::impl
            LFP["LocalFileProperties"]:::impl
            SD["SystemDate（FW_J_BACKEND_26）"]:::impl
        end
        subgraph jnf["java.nio.file"]
            FILES["Files / Path"]:::lib
        end
        subgraph spring["Spring Framework"]
            SCH["@Scheduled"]:::lib
        end
        TMP[("一時ディレクトリ用<br>（/tmp/kenpoapp/work）")]:::lib
        TMPF[("一時ファイル用<br>（/tmp/temp_file_dir）")]:::lib

        ServiceImpl --> LFA
        LFA --> LFI
        LFI --> REG
        LFI --> FILES
        LFI --> SD
        SCH --> LFI
        LFC --> LFI
        LFP --> LFI
        FILES --> TMP
        FILES --> TMPF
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
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.localfile | LocalFileAccess | 一時ファイル及び一時ディレクトリの作成、削除を行うインタフェース。 |
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.localfile | DefaultLocalFileAccess | LocalFileAccessの実装。作成したパスの登録、削除時の検証と削除、`@Scheduled`による定期削除を行う。 |
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.localfile | TempFileRegistry | 作成した一時ファイル及び一時ディレクトリの状態（使用中、削除保留）と作成日時を管理する。Springのsingleton Beanとして登録する。 |
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.localfile | LocalFileAccessConfig | `DefaultLocalFileAccess`をBeanとして登録し、`LocalFileProperties`を有効にする。`@EnableScheduling`を指定する。 |
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.localfile | LocalFileProperties | `kenpoapp.local-file` 配下の設定値を保持する（@ConfigurationProperties）。 |
| java.nio.file | Files、Path | ファイル及びディレクトリの作成、一覧取得、削除を行うJava標準のAPI。 |
| org.springframework.scheduling.annotation | @Scheduled | 指定した間隔でメソッドを定期実行する。 |
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.systemdate | SystemDate | 現在時刻を取得する（FW_J_BACKEND_26）。 |

### 実現方式

#### 作成先の専用領域

- 一時ディレクトリは、`kenpoapp.local-file.base-dir`（既定値：`/tmp/kenpoapp/work`）の配下に作成する。
- 一時ファイルは、`java.io.tmpdir`の直下に作成する`kenpoapp.local-file.temp-file-dir-name`（既定値：`temp_file_dir`）の配下に作成する。既定値の場合は、`/tmp/temp_file_dir`となる。
- 2つの専用領域は、アプリケーションの起動時（`@PostConstruct`）に作成する。作成できない場合、又は同名のファイルが存在する場合は、アプリケーションの起動に失敗する。
- 作成するファイル名及びディレクトリ名は、以下の規則とする。
  - 一時ディレクトリ：`yyyyMMddHHmm_<乱数>`。先頭の作成日時は、定期削除が期限を判定するために用いる。
  - 一時ファイル：`<prefix><乱数><suffix>`（Java標準のFiles.createTempFileの規則）。
- prefix及びsuffixに、パス区切り文字（`/`、`\`）及び`..`を含めることはできない。

#### 状態管理

`TempFileRegistry`は、Springのsingleton Beanとして`DefaultLocalFileAccess`に注入する。

- 保持先：JVMのメモリ上のみとし、DBやファイルには保存しない。そのため、アプリケーションを再起動すると登録情報は失われる。再起動より前に作成されたものは登録情報が存在しないため、「未登録」として扱う。
- 構造：`ConcurrentHashMap<Path, Entry>`で保持する。キーは正規化した絶対パスとする。値の`Entry`は、状態（`IN_USE`又は`DELETE_PENDING`）と作成日時（`Instant`）を持つ不変のレコードとする。「未登録」は、マップに存在しないことを指す。
- 操作：次の操作を提供する。
  - 登録：作成したパスを、状態「使用中」として追加する。
  - 状態変更：削除に失敗したパスを、状態「削除保留」に変更する。
  - 解除：削除に成功したパスを、マップから除く。
  - 参照：パスの状態及び作成日時を返却する。定期削除は、参照により各パスの状態を判定する。
- 排他：業務処理のスレッドと`@Scheduled`のスレッドから同時にアクセスされるため、スレッドセーフな`ConcurrentHashMap`を用いる。

作成した一時ファイル及び一時ディレクトリの状態は、以下のとおりとする。

| 状態 | 説明 | 定期削除の対象 |
| --- | --- | --- |
| 使用中（IN_USE） | 作成後、処理中、ダウンロード待ち又は転送中のもの。呼び出し元が`delete`を呼ぶまで保持する。 | 対象外（保持する）。ただし、作成から`in-use-warn-threshold`を超えた場合は、監視ログ（WARN）を出力する。 |
| 削除保留（DELETE_PENDING） | `delete`の実行時に削除に失敗したもの。 | 対象（再度削除を試みる）。 |
| 未登録（UNREGISTERED） | 登録がないもの。異常終了などにより残存したもの、及び前回の起動より前に作成されたもの。 | 期限を超えたものを対象とする（判定方法は「定期削除の処理」を参照）。 |

```mermaid
stateDiagram-v2
    [*] --> IN_USE : 作成
    IN_USE --> [*] : delete 成功
    IN_USE --> DELETE_PENDING : delete 失敗
    DELETE_PENDING --> [*] : 定期削除 成功
    [*] --> UNREGISTERED : 異常終了等で残存
    UNREGISTERED --> [*] : 定期削除 期限超過
    state "使用中" as IN_USE
    state "削除保留" as DELETE_PENDING
    state "未登録" as UNREGISTERED
```

- 本機能は、1コンテナ1プロセスでの利用を前提とする。同一の専用領域を複数のプロセスで共有する場合、登録情報が共有されないため、他のプロセスが使用中のものを定期削除しうる。

#### 削除の安全策

- `delete`は、指定されたパスが一時ディレクトリ又は一時ファイルの専用領域の配下であることを検証する。専用領域の外のパス、又は専用領域そのものを指定した場合は、IllegalArgumentExceptionをスローする。
- 再帰的な削除の際、シンボリックリンクは辿らない。リンク自体のみを削除する。
- 定期削除は、各専用領域の直下のものだけを対象とする。
- 削除に失敗した場合は、状態を削除保留としたうえで、IOExceptionを呼び出し元へ送出する。削除保留のものは、次回の定期削除で再試行する。

#### 処理の全体像

一時ファイルの作成と削除の流れを以下に示す。

```mermaid
sequenceDiagram
    participant Biz as 業務処理（ServiceImpl）
    participant LFA as LocalFileAccess
    participant REG as TempFileRegistry
    participant FS as 専用領域

    rect rgb(230, 240, 255)
    Note over Biz,FS: 作成と使用
    Biz->>LFA: createTempFile（prefix、suffix）
    LFA->>FS: 一時ファイルを作成（temp-file-dir）
    LFA->>REG: 状態を使用中として登録
    LFA-->>Biz: 一時ファイルのパス
    Biz->>FS: 読み書きを行う（java.nio.file）
    end

    rect rgb(230, 255, 230)
    Note over Biz,FS: 削除
    Biz->>LFA: delete（パス）
    LFA->>LFA: 専用領域の配下であることを検証
    alt 削除に成功
        LFA->>FS: 再帰的に削除（リンクは辿らない）
        LFA->>REG: 登録を解除
        LFA-->>Biz: 完了
    else 削除に失敗
        LFA->>REG: 状態を削除保留に変更
        LFA-->>Biz: IOExceptionを送出
    end
    end
```

#### 定期削除の処理

定期削除は、`DefaultLocalFileAccess`の`@Scheduled`メソッドとして、一時ディレクトリと一時ファイルの専用領域ごとに実行する。既存の実装の方式を流用する。

| 対象 | 実行タイミング | 期限の判定 |
| --- | --- | --- |
| 一時ディレクトリ（base-dir直下） | `kenpoapp.local-file.delete.cron`で指定するcron式 | ディレクトリ名の作成日時（`yyyyMMddHHmm`）から`expiration-minutes`を超えたもの。名前が作成日時の形式に一致するもののみを対象とする。 |
| 一時ファイル（temp-file-dir直下） | `kenpoapp.local-file.temp-file-delete-cycle-seconds`の周期（前回の開始からの周期） | 最終更新日時から`temp-file-expiration-seconds`を超えたもの |

いずれも、次の順序で処理する。

1. 状態が削除保留のものを、再度削除する。
2. 状態が未登録のもののうち、期限を超えたものを削除する。
3. 状態が使用中のものは削除しない。作成から`in-use-warn-threshold`を超えたものについて、監視ログ（WARN）を出力する。

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### 一時ファイル及び一時ディレクトリの作成

##### LocalFileAccess.createTempFile(String prefix, String suffix)メソッド

###### 事前条件

- 専用領域が作成可能であること。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 接頭辞 | prefix | String | ファイル名の接頭辞。パス区切り文字及び`..`は指定できない。 |
| 接尾辞 | suffix | String | 拡張子等の接尾辞。省略する場合は空文字とする。 |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 一時ファイルのパス | path | Path | 作成された空の一時ファイルの絶対パス。 |

###### 処理ロジック

1. 入力チェック\
    prefix及びsuffixに、パス区切り文字及び`..`が含まれないことを確認する。違反した場合は、IllegalArgumentExceptionをスローする。

2. 一時ファイルの作成\
    `Files.createTempFile`により、一時ファイル用の専用領域（temp-file-dir）の配下に、`<prefix><乱数><suffix>`の名前で作成する。

3. 登録\
    作成したパスを、状態「使用中」としてTempFileRegistryに登録する。

4. 返却\
    作成したパスを返却する。

###### 例外

- IllegalArgumentException

  - 接頭辞又は接尾辞の入力チェックに違反したとき

- SystemException

  - 一時ファイルの作成に失敗したとき

  - 予期せぬエラーが発生したとき

##### LocalFileAccess.createTempDirectory()メソッド

###### 事前条件

- 起動時に一時ディレクトリの専用領域が作成されていること。

###### 入力情報

なし。

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 一時ディレクトリのパス | path | Path | 作成された空の一時ディレクトリの絶対パス。 |

###### 処理ロジック

1. 一時ディレクトリの作成\
    現在時刻（SystemDate）を用いて、一時ディレクトリの専用領域（base-dir）の配下に、`Files.createTempDirectory`により`yyyyMMddHHmm_<乱数>`の名前で作成する。

2. 登録\
    作成したパスを、状態「使用中」としてTempFileRegistryに登録する。

3. 返却\
    作成したパスを返却する。

###### 例外

- SystemException

  - 一時ディレクトリの作成に失敗したとき

  - 予期せぬエラーが発生したとき

#### 一時ファイル及び一時ディレクトリの削除

##### LocalFileAccess.delete(Path path)メソッド

###### 事前条件

なし。指定されたパスが存在しない場合も正常終了する。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 削除対象のパス | path | Path | 専用領域の配下のパスであること。 |

###### 出力情報

なし。

###### 処理ロジック

1. 入力チェック\
    パスを絶対パスに正規化し、一時ディレクトリ又は一時ファイルの専用領域の配下であること、かつ専用領域そのものではないことを確認する。違反した場合は、IllegalArgumentExceptionをスローする。

2. 存在確認\
    パスが存在しない場合は、登録を解除して正常終了する。

3. 削除\
    ディレクトリの場合は配下を再帰的に削除する。シンボリックリンクは辿らず（`LinkOption.NOFOLLOW_LINKS`）、リンク自体を削除する。

4. 結果の反映\
    削除に成功した場合は、登録を解除する。削除に失敗した場合は、状態を「削除保留」とし、IOExceptionを呼び出し元へ送出する。削除保留のものは、定期削除で再試行する。

###### 例外

- IllegalArgumentException

  - 専用領域の外のパス、又は専用領域そのものを指定したとき

- IOException

  - 削除に失敗したとき

##### 定期削除（内部処理）

###### 事前条件

- `@Scheduled`により実行されること。実行タイミングは「定期削除の処理」の表に従う。
- `LocalFileAccessConfig`で`@EnableScheduling`が指定されていること。

###### 入力情報

なし。

###### 出力情報

なし。

###### 処理ロジック

「定期削除の処理」の1から3の順に処理する。

###### 例外

外部へ例外はスローしない。個々の削除に失敗した場合は、監視ログ（WARN）を出力して次回の周期で再試行する。

## プロパティ／環境変数

本機能で使用するプロパティについて、「FW_J_BACKEND_11 プロパティ管理」の機能を利用し、Spring Bootのプロパティにより設定する。

設定項目を以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| kenpoapp.local-file.base-dir | - | ディレクトリパス | /tmp/kenpoapp/work | 一時ディレクトリの専用領域。FW_J_BACKEND_31のJVM出力先とは別のディレクトリとすること。 |
| kenpoapp.local-file.temp-file-dir-name | - | ディレクトリ名 | temp_file_dir | 一時ファイルの専用領域。`java.io.tmpdir`の直下に作成する。 |
| kenpoapp.local-file.expiration-minutes | - | 整数（分） | 30 | 一時ディレクトリを定期削除の対象とするまでの、作成日時からの経過時間。 |
| kenpoapp.local-file.temp-file-expiration-seconds | - | 整数（秒） | 600 | 一時ファイルを定期削除の対象とするまでの、最終更新日時からの経過時間。 |
| kenpoapp.local-file.delete.cron | 必須 | cron式 | なし | 一時ディレクトリの定期削除の実行タイミング。 |
| kenpoapp.local-file.temp-file-delete-cycle-seconds | - | 整数（秒） | 300 | 一時ファイルの定期削除の実行周期（前回の開始からの周期）。 |
| kenpoapp.local-file.in-use-warn-threshold | - | Duration（例：PT2H） | PT2H | 使用中のまま経過した一時ファイル及び一時ディレクトリに対して、監視ログ（WARN）を出力するまでの経過時間。 |

application.ymlの設定例を以下に示す。

```yaml
kenpoapp:
  local-file:
    base-dir: /tmp/kenpoapp/work
    temp-file-dir-name: temp_file_dir
    expiration-minutes: 30
    temp-file-expiration-seconds: 600
    delete:
      cron: "0 0 * * * *"
    temp-file-delete-cycle-seconds: 300
    in-use-warn-threshold: PT2H
```

## 利用例

### 処理の終了時に削除する例

一時ディレクトリを作成し、処理の終了時に、成否にかかわらず削除する例を以下に示す。

```java
@Service
public class BatchService {

    private final LocalFileAccess localFileAccess;

    public BatchService(LocalFileAccess localFileAccess) {
        this.localFileAccess = localFileAccess;
    }

    public void execute() throws IOException {
        Path workDir = localFileAccess.createTempDirectory();
        try {
            Path result = workDir.resolve("result.csv");
            Files.writeString(result, "id,name\n1,sample\n", StandardCharsets.UTF_8);
            // result を後続処理に渡す
        } finally {
            localFileAccess.delete(workDir);
        }
    }
}
```

### ダウンロード後に削除する例

ダウンロードしたファイルを、呼び出し元が利用するまで保持する例を以下に示す。ダウンロードに失敗した場合は、その場で削除する。

```java
@Service
public class DownloadService {

    private final LocalFileAccess localFileAccess;
    private final ObjectStorageAccessor objectStorageAccessor;

    public DownloadService(LocalFileAccess localFileAccess, ObjectStorageAccessor objectStorageAccessor) {
        this.localFileAccess = localFileAccess;
        this.objectStorageAccessor = objectStorageAccessor;
    }

    public Path prepareDownload(String bucket, String key) throws IOException {
        Path file = localFileAccess.createTempFile("download-", ".csv");
        try {
            objectStorageAccessor.downloadFile(bucket, key, file.toString());
            return file; // 保持する。呼び出し元がダウンロード完了後に delete する。
        } catch (RuntimeException e) {
            try {
                localFileAccess.delete(file);
            } catch (IOException suppressed) {
                e.addSuppressed(suppressed); // 削除保留となり、定期削除で再試行する。
            }
            throw e;
        }
    }

    public void completeDownload(Path file) throws IOException {
        localFileAccess.delete(file);
    }
}
```

## その他

### システム基盤とのインタフェース

#### コンテナのストレージ

- 専用領域は、ECS（AWS Fargate）のエフェメラルストレージ（既定20GiB）上に作成される。大容量のファイルを扱う場合は、ストレージの容量を運用設計で確認する。
- 大容量のファイルは、全体をメモリに読み込まず、ストリームで逐次処理する。

#### 起動時の要件

- 専用領域は起動時に作成する。作成できない場合、又は同名のファイルが存在する場合は、アプリケーションの起動に失敗する。
- 定期削除を利用するため、`@EnableScheduling`は本機能の設定クラス（`LocalFileAccessConfig`）で指定する。アプリケーション側での指定は不要である。

### 注意事項

- 一時ファイル及び一時ディレクトリは、呼び出し元が`delete`を呼び出すことで削除する。`delete`の呼び出し漏れは、使用中の一時ファイルとして監視ログ（WARN）に出力される。`delete`が失敗した場合は`IOException`が送出されるため、呼び出し元で必ず扱うこと。
- 本機能は、処理の正常終了時にのみ削除するものではない。異常終了時は、定期削除により残存ファイルを削除する。
- 一時ディレクトリの専用領域（base-dir）及び一時ファイルの専用領域（temp-file-dir）の直下に、本機能以外が作成したものを置かないこと。一時ファイルの専用領域は`java.io.tmpdir`配下であり、他のライブラリが同じ領域を使う場合は、定期削除の対象となりうる。

### 利用するDBテーブル

なし。

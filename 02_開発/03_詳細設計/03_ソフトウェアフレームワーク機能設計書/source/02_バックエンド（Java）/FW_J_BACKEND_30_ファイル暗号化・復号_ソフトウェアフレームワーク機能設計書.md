# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_30：ファイル暗号化・復号）

## 機能概要

### 概要

本機能は、外部システムとの連携ファイルについて、送信時の暗号化および受信時の復号を行う共通機能を提供する。

暗号化方式は、AES-256/CBCおよびAES-256/GCMとし、Java標準の暗号API（javax.crypto.Cipher）を利用する。利用する方式は、業務側が方式ごとの実装（後述）を選択して明示する。暗号文から方式を自動判定しない。鍵は利用先ごとに異なるものを使用し、業務側が利用先IDを明示して指定する。IV又はNonceの付与方法、パディング、暗号化ファイルの構成等の詳細は、連携先と合意した仕様に従う。

本機能は、以下の処理を提供する。

- ファイル暗号化：平文ファイルを暗号化し、暗号化ファイルを出力する。
- ファイル復号：暗号化ファイルを復号し、平文ファイルを出力する。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| ファイル暗号化 | [FileCipher.encrypt(String keyId, Path plainFilePath, Path encryptedFilePath)メソッド](#filecipher.encryptstring-keyid-path-plainfilepath-path-encryptedfilepathメソッド) | 利用先IDに対応する鍵で平文ファイルを暗号化し、暗号化ファイルを出力する。方式は利用する実装（AES-256/CBC又はAES-256/GCM）により決まる。 |
| ファイル復号 | [FileCipher.decrypt(String keyId, Path encryptedFilePath, Path plainFilePath)メソッド](#filecipher.decryptstring-keyid-path-encryptedfilepath-path-plainfilepathメソッド) | 利用先IDに対応する鍵で暗号化ファイルを復号し、平文ファイルを出力する。方式は利用する実装（AES-256/CBC又はAES-256/GCM）により決まる。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| javax.crypto（Java標準） | 暗号化・復号（Cipher、CipherInputStream、CipherOutputStream）および鍵仕様（SecretKeySpec、IvParameterSpec、GCMParameterSpec）を提供する。 |
| java.security（Java標準） | 初期化ベクトル（IV）の生成に利用するSecureRandomを提供する。 |
| java.util.Base64（Java標準） | 設定された鍵文字列のBase64デコードを行う。 |
| org.springframework.boot:spring-boot-starter-validation | 設定値（鍵・バッファサイズ）の妥当性検証を行う。 |
| FW_J_BACKEND_11 プロパティ管理 | 連携用AES鍵の取得元として利用する。 |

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
            FC["FileCipher<br/>（CbcFileCipher）"]:::impl
            GFC["FileCipher<br/>（GcmFileCipher）"]:::impl
            KP["AesKeyProvider<br/>（DefaultAesKeyProvider）"]:::impl
            FCP["FileCryptoProperties"]:::impl
        end
        subgraph jca["javax.crypto"]
            CIPHER["Cipher"]:::lib
            CSTREAM["CipherOutputStream / CipherInputStream"]:::lib
        end
        subgraph pm["FW_J_BACKEND_11 プロパティ管理"]
            CP["@ConfigurationProperties"]:::lib
        end
        CFG[("SSMパラメータストア<br/>Secrets Manager")]:::lib

        ServiceImpl --> FC
        FC --> KP
        FC --> CIPHER
        FC --> CSTREAM
        ServiceImpl --> GFC
        GFC --> KP
        GFC --> CIPHER
        GFC --> CSTREAM
        KP --> FCP
        FCP --> CP
        CP --> CFG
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
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.crypto | FileCipher | 平文ファイルと暗号化ファイルの相互変換を行うインタフェース |
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.crypto | CbcFileCipher | FileCipherの実装。AES-256/CBCによる暗号化・復号を行う |
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.crypto | GcmFileCipher | FileCipherの実装。AES-256/GCMによる暗号化・復号を行う |
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.crypto | AesKeyProvider | 利用先ごとの連携用AES鍵を取得・復元するインタフェース |
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.crypto | DefaultAesKeyProvider | プロパティの値をBase64デコードし、SecretKeyに復元する実装 |
| jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.crypto | FileCryptoProperties | `kenpoapp.file-crypto` 配下の設定値を保持する（@ConfigurationProperties） |
| javax.crypto | Cipher | Java標準の暗号化・復号処理 |
| javax.crypto | CipherOutputStream / CipherInputStream | 入出力ストリームを暗号化・復号するJava標準のクラス |

### 実現方式

#### 暗号方式

| 項目 | AES-256/CBC（CbcFileCipher） | AES-256/GCM（GcmFileCipher） |
| --- | --- | --- |
| 暗号アルゴリズム | AES | AES |
| 鍵長 | 256ビット（32バイト） | 256ビット（32バイト） |
| 動作モード | CBC（Cipher Block Chaining） | GCM（Galois/Counter Mode） |
| パディング | PKCS5Padding | なし（NoPadding） |
| 変換文字列 | AES/CBC/PKCS5Padding | AES/GCM/NoPadding |
| 初期化ベクトル（IV）／Nonce | IV：16バイト | Nonce：12バイト |
| 認証タグ | なし | 128ビット（16バイト） |
| 完全性の確認 | なし | あり（復号時に認証タグを検証する） |
| 暗号化ファイルの構成 | 先頭16バイトにIVを配置し、続けて暗号文を配置する。 | 先頭12バイトにNonceを配置し、続けて暗号文を配置する。末尾に認証タグ（16バイト）を配置する。 |

- IVおよびNonceは、暗号化のたびにSecureRandomで生成する。
- AES-256/GCMでは、同一の鍵でNonceを再利用しない。Nonceをランダムに生成する場合、同一鍵での暗号化回数は2の32乗回以下とする（NIST SP 800-38Dの推奨）。
- 業務側は、暗号化と復号で同じ方式の実装を選択すること。

※IVもしくはNonceの付与方法、パディング、暗号化ファイルの構成は、連携先と合意した仕様に合わせること。合意内容が本方式と異なる場合は、本方式を見直す。

#### 鍵の管理と取得

- AES鍵は「FW_J_BACKEND_11 プロパティ管理」で管理する。鍵は利用先ごとに異なるものを使用し、Amazon SSMパラメータストア（SecureString）又はAWS Secrets Managerに利用先ごとに保管する。Spring Cloud for AWSを通じて `kenpoapp.file-crypto.keys.<利用先ID>` として参照する。
- 鍵値は、Base64エンコードされた文字列（デコード後32バイト）とする。
- 利用先ごとに鍵を分けることで、1つの鍵が漏えいした場合の影響を当該利用先に限定する。また、利用先ごとに鍵の切替・失効を独立して行える。
- 起動時に、設定された全利用先の鍵を検証する（Base64として正しいこと、デコード後32バイトであること）。検証に失敗した場合は、起動を失敗させる。
- 鍵の取得・復元（AesKeyProvider）は、暗号化・復号処理（FileCipher）から分離する。これにより、鍵の保管先や取得方法を変更しても暗号処理には影響しない。
- 鍵値および平文データは、監視ログ・業務ログ・例外メッセージに出力しない。

#### 処理方式

- AES-256/CBCは、CipherOutputStream／CipherInputStreamにより、バッファ単位（既定8192バイト）で逐次処理する。ファイル全体をメモリに展開しないため、大容量ファイルでもメモリを圧迫しない。
- AES-256/GCMは、大容量ファイルには向かない。暗号化はCipherOutputStreamにより逐次処理する。復号は、暗号文の全体をメモリに保持し、認証タグを検証した後にのみ平文をファイルへ書き出す（Go版と同じ方式）。大容量ファイルを扱う場合は、AES-256/CBCを選択し、完全性の確認は別途行うこと。
- AES-256/GCMの復号で、認証前に平文を書き出さない理由は以下のとおり。
  - GCMの認証タグはファイル末尾にあり、暗号文の全体を読み込まないと真正性を確定できない。
  - 認証前に平文を書き出すと、改ざんされた可能性のある未認証の平文がディスク上に残る。
  - 平文ファイルの削除は、プロセスの停止や障害で実行されない可能性がある。削除に依存すると、平文の残存リスクを排除できない。
  - 認証失敗時に平文ファイルを作成しないことで、平文の残存リスクを発生させない。
- 出力ファイルは、処理が正常に完了した場合にのみ残す。途中で失敗した場合は、出力途中のファイルを削除し、不完全なファイルを後続処理へ渡さない。
- 処理に使用する一時ファイルは、「FW_J_BACKEND_33 ローカルファイルアクセス」で作成・削除する。

#### 改ざん検知と復号結果の検証

AES-256/CBCは、暗号文の改ざんを検知しない。改ざん検知が必要な場合は、AES-256/GCMを選択する。AES-256/CBCを利用する場合は、連携先と合意のうえ、「FW_J_BACKEND_22 ハッシュユーティリティ」で算出したハッシュ値等を併用する。

AES-256/CBCでは、誤った鍵で復号した場合でも、パディングの形式が偶然一致すると例外とならないことがある。復号結果の正しさを確認する方法（ハッシュ値の照合、ファイル形式の検証等）は、連携先と合意すること。AES-256/GCMでは、鍵が一致しない場合は認証タグの不一致として検出される。

#### 暗号化・復号の流れ

暗号化および復号の処理シーケンスを以下に示す。

```mermaid
sequenceDiagram
    participant Service as 業務サービス
    participant FC as FileCipher
    participant KP as AesKeyProvider
    participant FS as ファイルシステム

    rect rgb(230, 240, 255)
    Note over Service,FS: 暗号化（encrypt）
    Service->>FC: 暗号化（利用先ID、平文ファイルパス、暗号化ファイルパス）
    FC->>KP: 利用先IDの鍵の取得
    KP-->>FC: SecretKey
    FC->>FC: IV又はNonceを生成（CBC：16バイト、GCM：12バイト）
    FC->>FS: IV又はNonceを書き込み（先頭）
    FC->>FS: 平文を読み込み、暗号化して書き込み（GCMは末尾に認証タグを付与）
    FC-->>Service: 完了
    end

    rect rgb(230, 255, 230)
    Note over Service,FS: 復号（decrypt）
    Service->>FC: 復号（利用先ID、暗号化ファイルパス、平文ファイルパス）
    FC->>KP: 利用先IDの鍵の取得
    KP-->>FC: SecretKey
    FC->>FS: 先頭のIV又はNonceを読み込み
    FC->>FS: 暗号文を読み込み、復号して書き込み（GCMは認証タグを検証）
    FC-->>Service: 完了
    end
```

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### ファイル暗号化・復号

##### FileCipher.encrypt(String keyId, Path plainFilePath, Path encryptedFilePath)メソッド

###### 事前条件

- 平文ファイルが存在し、読み取り可能であること。
- 暗号化ファイルの出力先ディレクトリが存在すること。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 利用先ID | keyId | String | 暗号化に使用する鍵の利用先ID。プロパティ `kenpoapp.file-crypto.keys.<利用先ID>` に対応する。 |
| 平文ファイルパス | plainFilePath | Path | 暗号化する元ファイル |
| 暗号化ファイルパス | encryptedFilePath | Path | 暗号化結果の出力先。既存のファイルは上書きする。 |

###### 出力情報

なし。

###### 処理ロジック

1. 入力チェック\
    平文ファイルが存在し通常ファイルであること、暗号化ファイルの出力先ディレクトリが存在すること、利用先IDに対応する鍵が設定されていることを確認する。違反した場合は、IllegalArgumentExceptionをスローする。

2. 鍵の取得\
    利用先IDを指定して、AesKeyProviderの鍵取得（[AesKeyProvider.getSecretKey(String keyId)メソッド](#aeskeyprovider.getsecretkeystring-keyidメソッド)）を呼び出す。

3. IV又はNonceの生成\
    SecureRandomにより、方式に応じた長さのIV又はNonceを生成する（AES-256/CBCは16バイト、AES-256/GCMは12バイト）。

4. IV又はNonceの書き込み\
    暗号化ファイルの先頭にIV又はNonceを書き込む。

5. 暗号化と書き込み\
    Cipherを方式の変換文字列（AES/CBC/PKCS5Padding又はAES/GCM/NoPadding）かつENCRYPT_MODEで初期化し、CipherOutputStreamを通して平文をバッファ単位で書き込む。AES-256/GCMの場合は、認証タグ長を128ビットとしてGCMParameterSpecを指定する。

6. 完了処理\
    ストリームをクローズして出力を確定する。AES-256/GCMの場合は、クローズ時に認証タグが暗号化ファイルの末尾に書き込まれる。途中で失敗した場合は、暗号化ファイルを削除する。

###### 例外

- IllegalArgumentException

  - 入力チェックに違反したとき

- SystemException

  - 鍵の取得、暗号処理又は入出力でエラーが発生したとき

  - 予期せぬエラーが発生したとき

##### FileCipher.decrypt(String keyId, Path encryptedFilePath, Path plainFilePath)メソッド

###### 事前条件

- 暗号化ファイルが存在し、読み取り可能であること。
- 復号に用いる鍵が、暗号化時の鍵と同一であること。
- 復号に用いる方式が、暗号化時の方式と同一であること。
- 平文ファイルの出力先ディレクトリが存在すること。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 利用先ID | keyId | String | 復号に使用する鍵の利用先ID。暗号化時と同じ利用先IDを指定する。プロパティ `kenpoapp.file-crypto.keys.<利用先ID>` に対応する。 |
| 暗号化ファイルパス | encryptedFilePath | Path | 復号する元ファイル |
| 平文ファイルパス | plainFilePath | Path | 復号結果の出力先。既存のファイルは上書きする。 |

###### 出力情報

なし。

###### 処理ロジック

1. 入力チェック\
    暗号化ファイルが存在し通常ファイルであること、ファイルサイズが方式に応じた最小長以上であること（AES-256/CBCは16バイト（IV分）、AES-256/GCMは28バイト（Nonce 12バイト＋認証タグ16バイト））、平文ファイルの出力先ディレクトリが存在すること、利用先IDに対応する鍵が設定されていることを確認する。違反した場合は、IllegalArgumentExceptionをスローする。

2. 鍵の取得\
    利用先IDを指定して、AesKeyProviderの鍵取得（[AesKeyProvider.getSecretKey(String keyId)メソッド](#aeskeyprovider.getsecretkeystring-keyidメソッド)）を呼び出す。

3. IV又はNonceの読み込み\
    暗号化ファイルの先頭から、方式に応じた長さ（AES-256/CBCは16バイト、AES-256/GCMは12バイト）をIV又はNonceとして読み込む。

4. 復号と書き込み\
    Cipherを方式の変換文字列かつDECRYPT_MODEで初期化する。AES-256/GCMの場合は、認証タグ長を128ビットとしてGCMParameterSpecを指定する。\
    AES-256/GCMの場合は、残りの暗号文（末尾の認証タグを含む）の全体をメモリに読み込み、doFinalで認証タグを検証しながら復号する。認証に失敗した場合は例外をスローし、平文を出力しない。認証に成功した場合にのみ、復号した平文を平文ファイルへ書き込む。\
    AES-256/CBCの場合は、CipherInputStreamを通して残りの暗号文をバッファ単位で読み込み、平文ファイルへ書き込む。

5. 完了処理\
    AES-256/GCMの場合は、認証に成功した後にのみ平文ファイルを作成する。書き込み中にエラーが発生した場合は、平文ファイルを削除する。平文を後続処理へ渡さない。\
    AES-256/CBCの場合は、ストリームをクローズして出力を確定する。途中で失敗した場合（パディング不正等）は、平文ファイルを削除する。平文を後続処理へ渡さない。

###### 例外

- IllegalArgumentException

  - 入力チェックに違反したとき

- SystemException

  - 復号に失敗したとき（鍵の不一致、パディング不正、AES-256/GCMの認証タグ不一致等）

  - 鍵の取得、又は入出力でエラーが発生したとき

  - 予期せぬエラーが発生したとき

#### 鍵の取得

##### AesKeyProvider.getSecretKey(String keyId)メソッド

###### 事前条件

- 利用先IDに対応するプロパティ `kenpoapp.file-crypto.keys.<利用先ID>` が設定されていること（起動時に全利用先の鍵を検証済みであること）。

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 利用先ID | keyId | String | 鍵を取得する利用先ID。 |

###### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 連携用AES鍵 | secretKey | SecretKey | アルゴリズムは「AES」。 |

###### 処理ロジック

1. 設定値の取得\
    FileCryptoPropertiesから、利用先IDに対応するBase64エンコードされた鍵文字列を取得する。利用先IDに対応する設定がない場合は、IllegalArgumentExceptionをスローする。

2. 鍵のデコード\
    Base64デコードを行い、鍵のバイト配列を取得する。

3. 鍵長の検証\
    鍵のバイト長が32バイト（256ビット）であることを確認する。

4. 鍵の復元\
    SecretKeySpec（アルゴリズム「AES」）を生成して返却する。鍵のバイト配列は、ログに出力しない。

###### 例外

- IllegalArgumentException

  - 利用先IDに対応する鍵が設定されていないとき

- SystemException

  - 鍵の設定値がBase64として不正なとき、又は鍵長が256ビットでないとき

## プロパティ／環境変数

本機能で使用するプロパティについて、「FW_J_BACKEND_11 プロパティ管理」の機能を利用し、Spring Bootのプロパティにより設定する。

設定項目を以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| kenpoapp.file-crypto.keys.<利用先ID> | ○ | Base64エンコードされたAES-256鍵（デコード後32バイト） | なし | 利用先ごとの連携用AES鍵。`<利用先ID>`は利用先を識別する名称とし、利用先ごとに設定する。SecureString（SSMパラメータストア）又はSecrets Managerで管理し、環境ごとの値を設定する。設定ファイルに鍵値を直接記述しないこと。 |
| kenpoapp.file-crypto.buffer-size | - | 数値（バイト）。1024以上。 | 8192 | 暗号化・復号時の読み書きバッファサイズ。 |

application.ymlの設定例を以下に示す。鍵値は、SSMパラメータストア又はSecrets Managerから取得する。

```yaml
kenpoapp:
  file-crypto:
    keys:
      partner-a: # 鍵値はSSMパラメータストア（SecureString）又はSecrets Managerから取得する。ファイルには記述しない。
      partner-b: # 同上。利用先ごとに異なる鍵を設定する。
    buffer-size: 8192
```

## 利用例

一時ファイルを「FW_J_BACKEND_33 ローカルファイルアクセス」で作成し、処理終了時に削除する例を以下に示す。

```java
@Service
public class ExternalFileService {

    private final FileCipher fileCipher;
    private final LocalFileAccess localFileAccess;

    public ExternalFileService(FileCipher fileCipher, LocalFileAccess localFileAccess) {
        this.fileCipher = fileCipher;
        this.localFileAccess = localFileAccess;
    }

    public void sendFile(Path plainFile) {
        Path encryptedFile = localFileAccess.createTempFile("send-", ".enc");
        try {
            // 利用先ID（partner-a）の鍵で暗号化する
            fileCipher.encrypt("partner-a", plainFile, encryptedFile);
            // 暗号化ファイルを連携先へ送信する（例：FW_J_BACKEND_14 のファイルアップロード）
        } finally {
            localFileAccess.delete(encryptedFile);
        }
    }
}
```

## その他

### システム基盤とのインタフェース

#### 鍵の登録と参照権限

- 鍵は、SSMパラメータストア（SecureString）又はSecrets Managerに登録する。鍵の登録・更新は、基盤担当又は運用担当が行う。
- アプリケーションの実行ロール（ECSタスクロール）に、利用先ごとの鍵パラメータの読み取り権限（`ssm:GetParameter`等）と、KMSの復号権限（`kms:Decrypt`）を付与する。Secrets Managerを利用する場合は、`secretsmanager:GetSecretValue`を付与する。

#### 鍵のローテーション

鍵を更新する場合は、連携先と合意した手順に従い、新旧の鍵の切替時期を定める。鍵は利用先ごとに独立して切り替える。鍵の切替は、プロパティの変更とアプリケーションの再起動により行う。

### 利用するDBテーブル

なし。

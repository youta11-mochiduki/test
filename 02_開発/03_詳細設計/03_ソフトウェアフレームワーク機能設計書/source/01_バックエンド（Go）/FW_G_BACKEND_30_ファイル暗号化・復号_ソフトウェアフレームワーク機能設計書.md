# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_30：ファイル暗号化・復号）

## 機能概要

### 概要

ファイルの暗号化と、暗号化したファイルの復号を行う機能を提供する。

暗号方式は、業務側が暗号方式ごとのコンストラクタを呼び出して明示的に選択する。本機能は暗号文から暗号方式を自動判定しない。

暗号化・復号に使用する鍵の取得は、暗号化・復号の処理から分離する。鍵は【[FW_G_BACKEND_11 プロパティ管理](./FW_G_BACKEND_11_プロパティ管理_ソフトウェアフレームワーク機能設計書.md)】から取得する。業務側は鍵ごとに鍵提供機能を生成し、それを渡して暗号化・復号のインタフェースを生成する。

### 前提条件

前提条件を以下に示す。

- 提供する暗号方式は以下の表のとおりとする。
- 暗号文に形式を示す情報（形式番号等）は含めない。
- 鍵は32バイト（AES-256）とし、暗号化したファイルを復号する側と共有する。
- 暗号文の形式は復号する側と合意しておくこと。
- 暗号化と復号では同じ暗号方式を選択すること。
- 暗号方式を追加する場合は、新たなコンストラクタを追加する。既存の暗号方式の暗号化・復号の処理は変更しない。

| 暗号方式 | コンストラクタ | 暗号文の形式 | 完全性の確認 | 備考 |
| --- | --- | --- | --- | --- |
| AES-256/CBC | NewCBCFileCrypto | IV（16バイト）＋PKCS#7パディングを付与した暗号文 | なし | ブロック単位で処理する。 |
| AES-256/GCM | NewGCMFileCrypto | Nonce（12バイト）＋暗号文＋認証タグ（16バイト） | あり（復号時に認証タグを検証する） | 全体をメモリに保持して処理する。大容量ファイルには向かない。 |

NOTE: CBCモードは暗号文の改ざんを検知できない。完全性の確認が必要な場合は、AES-256/GCMを選択する。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| CBC方式のファイル暗号化・復号機能の生成 | NewCBCFileCrypto(keyProvider KeyProvider) FileCrypto | AES-256/CBC方式のファイル暗号化・復号のインタフェースを生成する。詳細は「[NewCBCFileCrypto](#newcbcfilecrypto)」を参照。 |
| GCM方式のファイル暗号化・復号機能の生成 | NewGCMFileCrypto(keyProvider KeyProvider) FileCrypto | AES-256/GCM方式のファイル暗号化・復号のインタフェースを生成する。詳細は「[NewGCMFileCrypto](#newgcmfilecrypto)」を参照。 |
| 暗号化 | FileCrypto.Encrypt(plain io.Reader, out io.Writer) error | 平文を暗号化して出力する。詳細は「[FileCrypto.Encrypt](#filecryptoencrypt)」を参照。 |
| 復号 | FileCrypto.Decrypt(in io.Reader, plain io.Writer) error | 暗号文を復号して出力する。詳細は「[FileCrypto.Decrypt](#filecryptodecrypt)」を参照。 |
| 鍵提供機能の生成（プロパティ管理） | NewPropertyKeyProvider(config apconfig.Config, keyName string) KeyProvider | プロパティ管理から鍵を取得する鍵提供機能を生成する。詳細は「[NewPropertyKeyProvider](#newpropertykeyprovider)」を参照。 |

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | crypto/aes | Go標準ライブラリ。AESのブロック暗号を生成する。 |
| 2 | crypto/cipher | Go標準ライブラリ。CBCモードおよびGCMモードの暗号化・復号を行う。 |
| 3 | crypto/rand | Go標準ライブラリ。IVおよびNonceを生成する。 |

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
        subgraph FC["filecrypto"]
            direction TB
            FileCryptoIf["FileCrypto"]:::iface
            CbcImpl["cbcFileCrypto"]:::struct
            GcmImpl["gcmFileCrypto"]:::struct
            KeyProviderIf["KeyProvider"]:::iface
            PropKeyProvider["propertyKeyProvider"]:::struct
        end
    end

    subgraph OTHERS["本機能以外のソフトウェアフレームワーク機能群"]
        direction TB
        AppCfg["apconfig"]:::struct
    end

    subgraph STD["標準ライブラリ"]
        direction TB
        AesPkg["crypto/aes"]:::struct
        CipherPkg["crypto/cipher"]:::struct
        RandPkg["crypto/rand"]:::struct
    end

    subgraph LEG["凡例"]
        direction TB
        LIface["インタフェース"]:::iface
        LStruct["構造体"]:::struct
    end

    Biz --- FileCryptoIf
    FileCryptoIf --- CbcImpl
    FileCryptoIf --- GcmImpl
    CbcImpl --- KeyProviderIf
    GcmImpl --- KeyProviderIf
    KeyProviderIf --- PropKeyProvider
    PropKeyProvider --- AppCfg
    CbcImpl --- AesPkg
    GcmImpl --- AesPkg
    CbcImpl --- CipherPkg
    GcmImpl --- CipherPkg
    CbcImpl --- RandPkg
    GcmImpl --- RandPkg

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    style FC fill:#cce5ff,stroke:#000000
    style FW fill:#ffffff,stroke:#000000
    style BL fill:#ffffff,stroke:#000000
    style OTHERS fill:#ffffff,stroke:#000000
    style STD fill:#ffffff,stroke:#000000
    style LEG fill:#ffffff,stroke:#000000
```

filecrypto（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | FileCrypto | ファイル暗号化・復号のインタフェース。 |
| 3 | cbcFileCrypto | FileCryptoを実装する構造体。AES-256/CBCによる暗号化・復号を行う。 |
| 4 | gcmFileCrypto | FileCryptoを実装する構造体。AES-256/GCMによる暗号化・復号を行う。 |
| 5 | KeyProvider | 暗号化・復号に使用する鍵を提供するインタフェース。 |
| 6 | propertyKeyProvider | KeyProviderを実装する構造体。プロパティ管理から鍵を取得する。 |
| 7 | apconfig | 鍵の設定値（Y00_FILE_CRYPTO_KEY_*）を取得する（【[FW_G_BACKEND_11 プロパティ管理](./FW_G_BACKEND_11_プロパティ管理_ソフトウェアフレームワーク機能設計書.md)】を参照）。 |
| 8 | crypto/aes、crypto/cipher、crypto/rand | Go標準ライブラリ。AESブロック暗号、CBCモード、GCMモード、IVおよびNonceの生成に使用する。 |

### 実現方式

#### AES-256/CBCの暗号化

1. KeyProviderから鍵を取得し、鍵の長さが32バイトであることを確認する。
2. crypto/randを用いて16バイトのIVを生成し、出力先へ書き込む。
3. 平文をPKCS#7でパディングしながら、AES-256/CBCで暗号化して出力先へ書き込む。

#### AES-256/CBCの復号

1. KeyProviderから鍵を取得し、鍵の長さが32バイトであることを確認する。
2. 暗号文の先頭16バイトをIVとして読み込む。
3. 残りの暗号文をAES-256/CBCで復号し、PKCS#7のパディングを除去して出力先へ書き込む。
4. 暗号文の長さがブロック長（16バイト）の倍数でない場合、またはパディングが不正な場合は、エラーを返す。

ファイル全体をメモリに展開せず、ブロック単位で入出力を行う。

#### AES-256/GCMの暗号化

1. KeyProviderから鍵を取得し、鍵の長さが32バイトであることを確認する。
2. 平文の全体を読み込む。
3. crypto/randを用いて12バイトのNonceを生成し、AES-256/GCMで暗号化する。認証タグ（16バイト）は暗号文の末尾に付与される。
4. Nonce、暗号文、認証タグの順に出力先へ書き込む。

#### AES-256/GCMの復号

1. KeyProviderから鍵を取得し、鍵の長さが32バイトであることを確認する。
2. 暗号文の全体を読み込む。長さがNonce（12バイト）と認証タグ（16バイト）の合計未満の場合は、エラーを返す。
3. 先頭12バイトをNonceとして、AES-256/GCMで復号と認証タグの検証を行う。
4. 認証タグが一致しない場合はエラーを返し、平文を出力しない。

## 機能詳細

### API仕様

ファイル暗号化・復号のAPI仕様を以下に示す。

#### NewCBCFileCrypto

AES-256/CBC方式のファイル暗号化・復号のインタフェースを生成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| keyProvider | KeyProvider | 要 | 鍵提供機能。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| ファイル暗号化・復号機能 | FileCrypto | AES-256/CBC方式で暗号化・復号を行うインタフェース。 |

##### 処理ロジック

1. 引数の鍵提供機能を保持したcbcFileCryptoを生成し、FileCryptoとして返す。

##### 例外

なし。

#### NewGCMFileCrypto

AES-256/GCM方式のファイル暗号化・復号のインタフェースを生成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| keyProvider | KeyProvider | 要 | 鍵提供機能。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| ファイル暗号化・復号機能 | FileCrypto | AES-256/GCM方式で暗号化・復号を行うインタフェース。 |

##### 処理ロジック

1. 引数の鍵提供機能を保持したgcmFileCryptoを生成し、FileCryptoとして返す。

##### 例外

なし。

#### FileCrypto.Encrypt

平文を暗号化して出力する。

##### 事前条件

- NewCBCFileCryptoまたはNewGCMFileCryptoでFileCryptoを生成していること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| plain | io.Reader | 要 | 平文。 |
| out | io.Writer | 要 | 暗号文の出力先。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | 「例外」を参照。正常の場合はnil。 |

##### 処理ロジック

1. 生成時の暗号方式に応じて、「[AES-256/CBCの暗号化](#aes-256cbcの暗号化)」または「[AES-256/GCMの暗号化](#aes-256gcmの暗号化)」の手順で暗号化する。

##### 例外

- 鍵の取得に失敗した場合（未設定、Base64のデコード失敗を含む）、または鍵の長さが32バイトでない場合は、エラーを返す。

#### FileCrypto.Decrypt

暗号文を復号して出力する。

##### 事前条件

- 暗号化時と同じ暗号方式のコンストラクタでFileCryptoを生成していること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| in | io.Reader | 要 | 暗号文。 |
| plain | io.Writer | 要 | 平文の出力先。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | 「例外」を参照。正常の場合はnil。 |

##### 処理ロジック

1. 生成時の暗号方式に応じて、「[AES-256/CBCの復号](#aes-256cbcの復号)」または「[AES-256/GCMの復号](#aes-256gcmの復号)」の手順で復号する。

##### 例外

- 鍵の取得に失敗した場合（未設定、Base64のデコード失敗を含む）、鍵の長さが32バイトでない場合、暗号文の長さ不正、パディング不正、またはGCMの認証タグ不一致の場合は、エラーを返す。認証に失敗した場合は平文を出力しない。

#### NewPropertyKeyProvider

プロパティ管理から鍵を取得する鍵提供機能を生成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| config | apconfig.Config | 要 | 設定値。 |
| keyName | string | 要 | 鍵の設定キー。利用先ごとの設定キー（Y00_FILE_CRYPTO_KEY_*）を指定する。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| 鍵提供機能 | KeyProvider | 暗号化・復号に使用する鍵を提供するインタフェース。 |

##### 処理ロジック

1. 設定値と鍵の設定キーを保持したpropertyKeyProviderを生成し、KeyProviderとして返す。鍵は、暗号化・復号の実行時に設定値から取得する。

##### 例外

なし。

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| Y00_FILE_CRYPTO_KEY_*（暗号化用AES鍵） | 要 | 復号する側と共有するAES-256の鍵。Base64でエンコードした32バイトの値を設定する。`*`の部分には利用先を識別する名称を指定する。 | 未設定（未設定の場合はエラーとする） | 取得元：AppConfig（値はSecrets Managerで管理） |

鍵の値は秘密情報として扱い、AWS Secrets Managerで管理する。Secrets ManagerのシークレットをAWS AppConfigの設定プロファイルの取得元に設定し、プロパティ管理機能を通じて取得する。

## 利用例

本機能の利用例を以下に示す。

暗号化・復号のインタフェースは、利用する鍵と暗号方式ごとに処理の中で生成する。

### ファイルの暗号化

```golang
// (1) 利用する鍵の鍵提供機能を生成する
kp := filecrypto.NewPropertyKeyProvider(ac.GetApConfig(), "Y00_FILE_CRYPTO_KEY_PARTNER_A")

// (2) 利用する暗号方式を明示して、暗号化・復号のインタフェースを生成する
fc := filecrypto.NewCBCFileCrypto(kp)

// (3) 平文ファイルを暗号化して出力する
err := fc.Encrypt(plainFile, encryptedFile)
```

- （1） 利用先ごとに鍵の設定キーを指定する。
- （2） 暗号方式はコンストラクタで明示的に選択する。暗号化と復号で同じコンストラクタを使用する。
- （3） 暗号化したファイルは利用先へ送信する。

### 別の鍵・別の暗号方式でのファイルの復号

別の鍵・別の暗号方式でファイルを処理する場合は、鍵提供機能とFileCryptoを改めて生成する。

```golang
// (1) 別の鍵・別の暗号方式で受信ファイルを復号する
kp2 := filecrypto.NewPropertyKeyProvider(ac.GetApConfig(), "Y00_FILE_CRYPTO_KEY_PARTNER_B")
fc2 := filecrypto.NewGCMFileCrypto(kp2)
err = fc2.Decrypt(receivedFile, plainFile2)
```

- （1） 復号時は暗号化時と同じ鍵と暗号方式を使用する。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

- 鍵の生成、利用先との鍵の受け渡し、鍵のローテーションは、基盤グループの設計および業務の運用設計で定める。
- 暗号化・復号の対象となるファイルの取得・送信は、本機能の対象外とする。

### システム基盤とのインタフェース

- 鍵（Y00_FILE_CRYPTO_KEY_*）を格納するSecrets Managerのシークレット、AppConfigの設定プロファイル、Lambdaの実行ロールへの取得権限は、システム基盤で設定すること。

### 利用するDBテーブル

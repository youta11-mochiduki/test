# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_22：ハッシュユーティリティ）

## 機能概要

### 概要

指定されたデータに対してハッシュ値を生成する。ハッシュ値の生成には、Go標準パッケージを利用する。

- 秘密鍵を用いずにハッシュ値を生成する場合は、SHA-256を用いる。
- 秘密鍵を用いてハッシュ値を生成する場合は、HMAC-SHA256を用いる。

本書では、Go標準パッケージによる生成方法と利用例を示す。

本機能は、フレームワークのAPIとしては提供しない。業務側が、Go標準パッケージを直接利用する。

### 前提条件

なし。

### API一覧

本機能は、独自のAPIを提供しない。Go標準パッケージの crypto/sha256、crypto/hmac、encoding/hex を直接利用する。APIの詳細は <https://pkg.go.dev/crypto/sha256>、<https://pkg.go.dev/crypto/hmac>、<https://pkg.go.dev/encoding/hex> を参照すること。

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | crypto/sha256 | Go標準パッケージ。SHA-256のハッシュ値を生成する。 |
| 2 | crypto/hmac | Go標準パッケージ。HMAC-SHA256のハッシュ値を生成する。 |
| 3 | encoding/hex | Go標準パッケージ。ハッシュ値を16進数文字列に変換する。 |

### ハッシュ値の仕様

- SHA-256のハッシュ値は、crypto/sha256 で生成する。
- HMAC-SHA256のハッシュ値は、crypto/hmac と crypto/sha256 で生成する。鍵には、秘密鍵をバイト列として用いる。
- 入力文字列は、UTF-8のバイト列として扱う。
- 出力は、ハッシュ値（SHA-256は32バイト、HMAC-SHA256も32バイト）を、encoding/hex で小文字の16進数文字列（64文字）に変換したものとする。

## 機能詳細

### API仕様

本機能は、独自のAPIを提供しない。

### プロパティ／環境変数

なし。

## 利用例

### SHA-256

```golang
import (
    "crypto/sha256"
    "encoding/hex"
)

// (1) 入力文字列のSHA-256を計算する
sum := sha256.Sum256([]byte(data))
// (2) 小文字の16進数文字列に変換する
hashed := hex.EncodeToString(sum[:])
```

- （1） data のSHA-256を計算する。
- （2） 計算結果を小文字の16進数文字列に変換する。

### SHA-256（ソルトを付与する場合）

```golang
import (
    "crypto/sha256"
    "encoding/hex"
)

// (1) SHA-256の計算を開始する
h := sha256.New()
// (2) ソルトと入力文字列を続けて書き込む
h.Write([]byte(salt))
h.Write([]byte(data))
// (3) 小文字の16進数文字列に変換する
hashed := hex.EncodeToString(h.Sum(nil))
```

- （1） SHA-256のハッシュ値を計算するオブジェクトを生成する。
- （2） salt（ソルトとする文字列）と data をこの順で書き込む。salt と data を連結した値のSHA-256を計算することと同じである。
- （3） 計算結果を小文字の16進数文字列に変換する。

### HMAC-SHA256

```golang
import (
    "crypto/hmac"
    "crypto/sha256"
    "encoding/hex"
)

// (1) 秘密鍵を鍵として、入力文字列のHMAC-SHA256を計算する
mac := hmac.New(sha256.New, []byte(secretKey))
mac.Write([]byte(data))
// (2) 小文字の16進数文字列に変換する
hashed := hex.EncodeToString(mac.Sum(nil))
```

- （1） secretKey（プロパティから取得した秘密鍵）を鍵として、data のHMAC-SHA256を計算する。
- （2） 計算結果を小文字の16進数文字列に変換する。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

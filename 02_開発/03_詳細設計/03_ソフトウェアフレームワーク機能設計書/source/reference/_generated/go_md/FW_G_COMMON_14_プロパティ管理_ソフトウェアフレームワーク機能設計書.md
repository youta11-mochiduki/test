# ソフトウェアフレームワーク機能設計書（FW_G_COMMON_14：プロパティ管理）

## 機能概要

### 概要

パラメータの設定変更をしやすくするよう、パラメータを設定ファイルに切り出し、キー対応するパラメータ値を取得する機能を提供する。 環境依存値をAPから切り出し外部管理する。

### 前提条件

前提条件を以下に示す。

なし。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 2 | github.com/spf13 | 設定ファイルの読み込みを行う。 |
| 3 | gopkg.in/yaml.v3 | YAMLをエンコードおよびデコードする。 |

### コンポーネント

#### コンポーネント図

コンポーネントの相関図を以下に示す。

![](images/property_component.png)  
apconfig（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | ビジネスロジック。<br>ビジネスロジックの構造体。ビジネスロジックの関数、フィールドを使用するため、ビジネスロジック毎に実装する。 |
| 2 | Config | プロパティ管理のインターフェイス。 |
| 3 | appConfigConfig | プロパティ管理の構造体。 |
| 4 | Logger | ロギングのインターフェイス。 |
| 5 | env | 環境変数管理のパッケージ。 |
| 6 | message | メッセージ管理のパッケージ。 |
| 7 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 8 | github.com/spf13/cast | 型変換を行う。 |
| 9 | github.com/spf13/viper | 設定ファイルの読み込みを行う。 |
| 10 | gopkg.in/yaml.v3 | YAMLをエンコードおよびデコードする。 |

## 機能詳細

### API仕様

プロパティ管理のAPI仕様を以下に示す。

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | GetWithContains | AppConfigの取得を実装する。 | 引数 | string | AppConfigマップのキー | - |
| 1 | GetWithContains | AppConfigの取得を実装する。 | 戻値 | string | AppConfigの値 | - |
| 1 | GetWithContains | AppConfigの取得を実装する。 | 戻値 | bool | マップに存在するかどうかのbool値 | - |
| 2 | Get | AppConfigの取得を実装する（AppConfigマップに存在しない場合、デフォルトのAppConfigの値を取得する）。 | 引数 | string | AppConfigマップのキー | - |
| 2 | Get | AppConfigの取得を実装する（AppConfigマップに存在しない場合、デフォルトのAppConfigの値を取得する）。 | 引数 | string | デフォルトAppConfigの値 | - |
| 2 | Get | AppConfigの取得を実装する（AppConfigマップに存在しない場合、デフォルトのAppConfigの値を取得する）。 | 戻値 | string | 処理後のAppConfigの値 | - |
| 3 | GetIntWithContains | AppConfigの取得を実装する。 | 引数 | string | AppConfigマップのキー | - |
| 3 | GetIntWithContains | AppConfigの取得を実装する。 | 戻値 | int | 処理後のAppConfigの値 | - |
| 3 | GetIntWithContains | AppConfigの取得を実装する。 | 戻値 | bool | マップに存在するかどうかのbool値 | - |
| 4 | GetInt | AppConfigの取得を実装する（AppConfigマップに存在しない場合、デフォルトのAppConfigの値を取得する）。 | 引数 | string | AppConfigマップのキー | - |
| 4 | GetInt | AppConfigの取得を実装する（AppConfigマップに存在しない場合、デフォルトのAppConfigの値を取得する）。 | 引数 | int | デフォルトAppConfigの値 | - |
| 4 | GetInt | AppConfigの取得を実装する（AppConfigマップに存在しない場合、デフォルトのAppConfigの値を取得する）。 | 戻値 | int | 処理後のAppConfigの値 | - |
| 5 | GetBoolWithContains | AppConfigの取得を実装する。 | 引数 | string | AppConfigマップのキー | - |
| 5 | GetBoolWithContains | AppConfigの取得を実装する。 | 戻値 | bool | 処理後のAppConfigの値 | - |
| 5 | GetBoolWithContains | AppConfigの取得を実装する。 | 戻値 | bool | マップに存在するかどうかのbool値 | - |
| 6 | GetBool | AppConfigの取得を実装する（AppConfigマップに存在しない場合、デフォルトのAppConfigの値を取得する）。 | 引数 | string | AppConfigマップのキー | - |
| 6 | GetBool | AppConfigの取得を実装する（AppConfigマップに存在しない場合、デフォルトのAppConfigの値を取得する）。 | 引数 | bool | デフォルトAppConfigの値 | - |
| 6 | GetBool | AppConfigの取得を実装する（AppConfigマップに存在しない場合、デフォルトのAppConfigの値を取得する）。 | 戻値 | bool | 処理後のAppConfigの値 | - |
| 7 | Reload | AppConfigのリロード処理を実装する。 | 戻値 | error | エラーオブジェクト | - |

### プロパティ

本機能で使用するプロパティを以下に示す。

| No | キー（論理名） | キー（物理名） | 概要 | デフォルト値 |
| --- | --- | --- | --- | --- |
| 1 | ハッシュ値 | Y00_CONFIG_HASH | キー、値のペアをキーの昇順に並べた場合のハッシュ値が自動で設定される。プログラムで読み込んだ際にログに出力され、この値とログのハッシュ値の一致をもって反映の確認ができる。 | - |
| 2 | テンプレート生成日時 | Y00_CONFIG_GENERATE_TIME | 最後にツールを実行して、テンプレートを作成した日時が自動で反映される。 | - |
| 3 | Hosted URL | APPCONFIG_HOSTED_EXTENSION_URL | Hosted Configurationのエンドポイント。 | - |
| 4 | EXTENSION URL | APPCONFIG_SM_EXTENSION_URL | SecretManagerのエンドポイント。 | - |

## 使用例

- 本サービスの使用例を以下に示す。

初期化処理

```golang
// ビジネスロジックの初期化処理
func initBiz(ac component.ApplicationContext, r *gin.Engine) {
    // omitted

    // ビジネスロジックの作成 （1）
    sampleService := service.New(ac.GetApConfig())

    // omitted
}
```

- （1） ビジネスロジック初期化時に、componentからプロパティ管理機能を取得し、ビジネスロジック側で利用できる状態にする。

ビジネスロジック

```golang
package service

// インポート（1）
import (
    "fmt"
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/apconfig"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// ビジネスロジック構造体の定義
type sampleService struct {
    cfg     apconfig.Config
}

// 初期化処理（2）
func New(cfg apconfig.Config) SampleService {
    return &sampleService{cfg: cfg}
}

// 業務処理（3）
func (s *sampleService)Execute() (*entity.Sample, error) {

    // omitted

    // プロパティ値の取得（4）
    item1, err := s.cfg.GetWithContains("check.item1")
    if err != nil {
        // omitted
    }

    return item1, nil
    
}
```

- （1） インポートするパッケージ。
- （2） 初期化時に呼び出す関数。
- （3） ビジネスロジックの実行処理。
- （4） プロパティ値を取得する。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

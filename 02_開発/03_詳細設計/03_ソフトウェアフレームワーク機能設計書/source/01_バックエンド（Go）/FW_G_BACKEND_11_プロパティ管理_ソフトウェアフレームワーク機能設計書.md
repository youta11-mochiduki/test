# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_11：プロパティ管理）

## 機能概要

### 概要

パラメータの設定変更をしやすくするよう、パラメータを設定ファイルに切り出し、キー対応するパラメータ値を取得する機能を提供する。 環境依存値をAPから切り出し外部管理する。

プロパティ管理の主な目的は以下のとおりである。

- 設定値の一元管理
  - プロパティを一元管理することにより、保守性や可視性を向上する。
- 変更の容易性
  - アプリケーションの改修やビルドを実施せずに、設定値を変更できる。
- セキュリティ
  - DB認証情報等の機密度の高い情報はSecrets Managerで管理し、ソース管理ツールへの反映や、権限のないユーザからの参照を防止する。シークレット名、シークレットキーの名称は、システム基盤開発者と連携して決定する。
- 環境ごとのプロパティの切り替え
  - 開発・保守・本番等の環境ごとに、プロパティを切り替えられるようにする。

プロパティの用途や性質に応じて、管理先を以下のように使い分ける。

| プロパティ管理方法 | 用途 |
| --- | --- |
| 設定ファイル（viper） | 変更頻度の低いプロパティ。アプリケーションごとの固定値。外部依存のない値や、環境に依存しないデフォルト値。環境ごとの設定ファイル（configs/＜環境名＞/config.yaml）で管理する。 |
| AppConfig（Hosted Configuration） | 変更頻度の高いプロパティ。環境ごとに異なる値。AppConfig Lambda Extensionを経由して取得する。 |
| AppConfig（Secrets Managerのプロファイル） | セキュリティ要件の高い値（DB認証情報等）。Secrets Managerに格納された値を、AppConfig Lambda Extensionを経由して取得する。APからSecrets Managerを直接呼び出さない。 |
| 環境変数（OS環境変数） | 起動に必要な値（動作環境を示す「ENV」、AppConfig Lambda Extensionの取得先URL等）。Lambdaの環境変数として設定する。設定ファイルより優先される。 |

設定値は、キーごとに次の順で取得する。

1. AppConfig（Hosted ConfigurationおよびSecrets Managerのプロファイル）に、キーがあればその値を使う。
2. AppConfigにキーがなければ、環境変数から取得する。
3. 環境変数にキーがなければ、設定ファイルから取得する。

動作環境は、環境変数「ENV」で指定する（local、localTest、dev、stg、prd など）。設定ファイルは、環境名ごとのディレクトリ（configs/＜環境名＞/）から読み込む。

ローカル実行（環境変数「ENV」が「Local」または「LocalTest」の場合）では、AppConfigを使用せず、設定ファイル（viper）のみを読み込む。

AppConfigの値は、Reloadメソッドにより再取得できる。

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

```mermaid
flowchart TB
    subgraph BL["業務ロジック"]
        Biz["ビジネスロジック"]:::struct
    end

    subgraph FW["ソフトウェアフレームワーク機能"]
        subgraph APC["apconfig"]
            direction TB
            Config("Config"):::iface
            AppConfigConfig["appConfigConfig"]:::struct

            %% 見えない線で縦に並べる
            Config ~~~ AppConfigConfig
        end

        subgraph LOGG["logging"]
            Logger("Logger"):::iface
        end

        subgraph ENVP["env"]
            EnvBlank[" "]:::blank
        end

        subgraph MSGP["message"]
            MsgBlank[" "]:::blank
        end
    end

    subgraph OSS["OSS"]
        direction TB
        Errors["github.com/cockroachdb/errors"]:::struct
        Cast["github.com/spf13/cast"]:::struct
        Viper["github.com/spf13/viper"]:::struct
        Yaml["gopkg.in/yaml.v3"]:::struct

        %% 見えない線で縦に並べる
        Errors ~~~ Cast
        Cast ~~~ Viper
        Viper ~~~ Yaml
    end

    subgraph LEGEND["凡例"]
        LegendSt["構造体"]:::struct
        LegendIf("インターフェイス"):::iface

        %% 見えない線で縦に並べる
        LegendSt ~~~ LegendIf
    end

    Biz --- APC
    APC --- Errors
    APC --- Cast
    APC --- Viper
    APC --- Yaml
    APC --- MSGP
    APC --- LOGG
    APC --- ENVP

    classDef iface fill:#ffffff,stroke:#000000,stroke-dasharray:4 3
    classDef struct fill:#ffffff,stroke:#000000
    classDef blank fill:#ffffff,stroke:#ffffff
    style APC fill:#cce5ff,stroke:#000000
```  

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

    // (1) ビジネスロジックの作成
    sampleService := service.New(ac.GetApConfig())

    // omitted
}
```

- （1） ビジネスロジック初期化時に、componentからプロパティ管理機能を取得し、ビジネスロジック側で利用できる状態にする。

ビジネスロジック

```golang
package service

// (1) インポート
import (
    "fmt"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/apconfig"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// ビジネスロジック構造体の定義
type sampleService struct {
    cfg     apconfig.Config
}

// (2) 初期化処理
func New(cfg apconfig.Config) SampleService {
    return &sampleService{cfg: cfg}
}

// (3) 業務処理
func (s *sampleService)Execute() (*entity.Sample, error) {

    // omitted

    // (4) プロパティ値の取得
    item1, ok := s.cfg.GetWithContains("check.item1")
    if !ok {
        // プロパティが存在しない場合の処理（omitted）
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

### システム基盤とのインタフェース

AppConfig（Lambda Extension）と、Secrets Managerに格納された値の取得に必要な権限は、システム基盤側でLambdaの実行ロールに付与すること。

### 利用するDBテーブル

なし。

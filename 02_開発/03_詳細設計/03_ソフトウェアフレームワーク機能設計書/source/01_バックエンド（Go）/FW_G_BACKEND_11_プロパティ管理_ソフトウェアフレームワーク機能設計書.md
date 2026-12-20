# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_11：プロパティ管理）

## 機能概要

### 概要

パラメータを変更しやすくするため、パラメータを設定ファイル等に切り出し、キーに対応するパラメータ値を取得する機能を提供する。環境依存値をAPから切り出し、外部で管理する。取得した値は、型変換と妥当性検証を行ったうえで、業務側で定義したGoの構造体として管理する（「[実現方式](#実現方式)」を参照）。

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

動作環境は、環境変数「ENV」で指定する（local、localTest、dev、stg、prdなど）。設定ファイルは、環境名ごとのディレクトリ（configs/＜環境名＞/）から読み込む。

ローカル実行（環境変数「ENV」が「local」または「localTest」の場合）では、AppConfigを使用せず、設定ファイル（viper）のみを読み込む。

AppConfigの値は、Reloadメソッドにより再取得できる。

Reloadは、インタセプタ（【[FW_G_BACKEND_01 オンラインAP実行制御（Amazon API Gateway）](./FW_G_BACKEND_01_オンラインAP実行制御（Amazon%20API%20Gateway）_ソフトウェアフレームワーク機能設計書.md)】のHandle、AsyncHandle、SimpleHandle）がLambdaの呼び出しごとに呼び出す。業務側で呼び出す必要はない。

### 前提条件

なし。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 構造体への読み込み | Config.Bind(target any) error | プロパティを構造体に読み込み、構造体タグのルールで検証する。詳細は「[Config.Bind](#configbind)」を参照。 |
| 再読み込み | Config.Reload() error | AppConfigの値を再取得する。詳細は「[Config.Reload](#configreload)」を参照。 |

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 2 | github.com/spf13/viper | 設定ファイルの読み込みを行う。 |
| 3 | github.com/spf13/cast | 型変換を行う。 |
| 4 | gopkg.in/yaml.v3 | YAMLをエンコードおよびデコードする。 |
| 5 | github.com/go-playground/validator/v10 | 構造体タグのルールで、プロパティの値を検証する。 |

### コンポーネント構成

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
        Validator["github.com/go-playground/validator/v10"]:::struct

        %% 見えない線で縦に並べる
        Errors ~~~ Cast
        Cast ~~~ Viper
        Viper ~~~ Yaml
        Yaml ~~~ Validator
    end

    subgraph LEGEND["凡例"]
        LegendSt["構造体"]:::struct
        LegendIf("インタフェース"):::iface

        %% 見えない線で縦に並べる
        LegendSt ~~~ LegendIf
    end

    Biz --- APC
    APC --- Errors
    APC --- Cast
    APC --- Viper
    APC --- Yaml
    APC --- Validator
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
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | Config | プロパティ管理のインタフェース。 |
| 3 | appConfigConfig | プロパティ管理の構造体。 |
| 4 | Logger | ロギングのインタフェース。 |
| 5 | env | 環境変数管理のパッケージ。 |
| 6 | message | メッセージ管理のパッケージ。 |
| 7 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 8 | github.com/spf13/cast | 型変換を行う。 |
| 9 | github.com/spf13/viper | 設定ファイルの読み込みを行う。 |
| 10 | gopkg.in/yaml.v3 | YAMLをエンコードおよびデコードする。 |
| 11 | github.com/go-playground/validator/v10 | 構造体タグのルールで、プロパティの値を検証する。 |

### 実現方式

本機能は、プロパティをGoの構造体で管理し、構造体タグで妥当性を検証する。

#### 構造体の定義

業務側は、プロパティを受け取る構造体を定義し、フィールドごとにプロパティのキーと検証ルールを構造体タグで指定する。

- 検証ルールのタグには、【[FW_G_BACKEND_05 入力チェック](./FW_G_BACKEND_05_入力チェック_ソフトウェアフレームワーク機能設計書.md)】と同じvalidator（github.com/go-playground/validator/v10）のルール名（`required`、`min`、`max`、`oneof`など）と、05で登録したカスタムバリデータ（`notblank`など）を使う。
- キーはmapstructureタグで指定する（viperが構造体へのデコードで使用するタグ）。

構造体タグの例を以下に示す。

```golang
TimeOut int `mapstructure:"Y00_HTTPCLIENT_TIME_OUT" validate:"required,min=1,max=60000"`
```

#### 値の読み込みと検証

本機能は、「[概要](#概要)」の取得順（AppConfig、環境変数、設定ファイル）で値を集め、構造体のフィールドの型に変換して格納し、構造体タグのルールで検証する。型に変換できない値と、検証ルールに違反する値はエラーとする。

- 初期化時に検証エラーになった場合は、エラーを返し、Lambdaの初期化を失敗させる。
- Reload時に検証エラーになった場合も、エラーを返す（前回の値は使わない）。インタセプタはエラーをログに出力し、コントローラを呼び出さずにエラーとして扱う（APIはエラー応答を返し、SQSはメッセージを再受信し、それ以外はLambdaのエラーとして終了する）。

## 機能詳細

### API仕様

プロパティ管理のAPI仕様を以下に示す。

#### Config.Bind

プロパティを構造体に読み込み、構造体タグのルールで検証する。

##### 事前条件

- プロパティを受け取る構造体を定義し、フィールドの構造体タグにキーと検証ルールを指定していること（「[構造体の定義](#構造体の定義)」を参照）。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| 読み込み先の構造体 | any | 要 | プロパティを格納する構造体のポインタ。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | 型に変換できない値、または検証ルールに違反する値がある場合に返す。 |

##### 処理ロジック

1. 構造体タグで指定されたキーごとに、「[概要](#概要)」の取得順（AppConfig、環境変数、設定ファイル）で値を取得する。
2. 取得した値を、構造体のフィールドの型に変換して格納する。
3. 構造体タグの検証ルールで、格納した値を検証する。

##### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| error | 構造体のフィールドの型に変換できない値がある場合。 | エラーを返す。 |
| error | 検証ルールに違反する値がある場合。 | エラーを返す。 |

#### Config.Reload

AppConfigの値を再取得する。インタセプタがLambdaの呼び出しごとに呼び出す。

##### 事前条件

なし。

##### 入力情報

なし。

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーオブジェクト | error | AppConfigの値の再取得、または再取得した値の検証に失敗した場合に返す。 |

##### 処理ロジック

1. AppConfig（Hosted ConfigurationおよびSecrets Managerのプロファイル）の値を、AppConfig Lambda Extensionから再取得する。
2. 再取得した値を、構造体タグのルールで検証する。

##### 例外

| 例外クラス | 発生条件 | 扱い・補足 |
| --- | --- | --- |
| error | AppConfigの値の再取得に失敗した場合。 | エラーを返す。 |
| error | 再取得した値が型に変換できない場合、または検証ルールに違反する場合。 | 前回の値は使わずに、エラーを返す。インタセプタはエラーをログに出力し、コントローラを呼び出さずにエラーとして扱う。 |

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| Y00_CONFIG_HASH（ハッシュ値） | 不要 | キーと値のペアをキーの昇順に並べたときのハッシュ値。自動で設定される。プログラムで読み込んだときにログに出力され、この値とログのハッシュ値が一致することで反映を確認できる。 | - | 取得元：AppConfig |
| APPCONFIG_HOSTED_EXTENSION_URL（Hosted URL） | 要（ローカル実行時は不要） | Hosted Configurationのエンドポイント。 | - | 取得元：環境変数 |
| APPCONFIG_SM_EXTENSION_URL（Secrets ManagerプロファイルのURL） | 要（ローカル実行時は不要） | AppConfig Lambda Extensionで、Secrets Managerのプロファイルを取得するエンドポイント。 | - | 取得元：環境変数 |

## 利用例

本機能の利用例を以下に示す。

### 初期化処理

```golang
// ビジネスロジックの初期化処理
func initBiz(ac component.ApplicationContext, r *gin.Engine) {
    // omitted

    // (1) ビジネスロジックの作成
    sampleService := service.New(ac.GetApConfig())

    // omitted
}
```

- （1） ビジネスロジックの初期化時に、ApplicationContextからプロパティ管理機能を取得し、ビジネスロジックで利用できるようにする。

### ビジネスロジックでの利用

```golang
package service

// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/apconfig"
)

// (2) プロパティを受け取る構造体の定義
type SampleConfig struct {
    CheckItem1 string `mapstructure:"A01_CHECK_ITEM1" validate:"required"`
}

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// ビジネスロジック構造体の定義
type sampleService struct {
    cfg apconfig.Config
}

// (3) 初期化処理
func New(cfg apconfig.Config) SampleService {
    return &sampleService{cfg: cfg}
}

// (4) ビジネスロジックの実行
func (s *sampleService) Execute() (*entity.Sample, error) {
    // omitted

    // (5) プロパティを構造体に読み込み、検証する
    var sc SampleConfig
    if err := s.cfg.Bind(&sc); err != nil {
        return nil, err
    }

    return &entity.Sample{Item1: sc.CheckItem1}, nil
}
```

- （1） 本機能のパッケージをインポートする。
- （2） プロパティを受け取る構造体を定義する。構造体タグで、プロパティのキー（プロパティキーIDの書式）と検証ルールを指定する。
- （3） 初期化処理を行う。受け取ったプロパティ管理機能をフィールドに設定する。
- （4） ビジネスロジックを実行する。
- （5） プロパティを構造体に読み込む。型に変換できない値や、検証ルールに違反する値がある場合は、エラーが返る。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### AppConfig Lambda Extensionの設定

AppConfigの値は、AWS AppConfig Agent Lambda Extension（以下、AppConfig Lambda Extension）を経由して取得する。AppConfig Lambda Extensionに関する設定を以下に示す。

| No | 設定項目 | 内容 |
| --- | --- | --- |
| 1 | Extensionの配置 | zipの場合はLambda Layerとして追加する。Dockerイメージの場合はイメージに配置する。 |
| 2 | 取得先URL | APPCONFIG_HOSTED_EXTENSION_URL、APPCONFIG_SM_EXTENSION_URLに、Extension（localhost:2772）のURLを設定する。 |
| 3 | キャッシュ・更新確認 | Extensionが行う。確認間隔はAWS_APPCONFIG_EXTENSION_POLL_INTERVAL_SECONDS（既定45秒）。 |

### システム基盤とのインタフェース

AppConfig（Lambda Extension）と、Secrets Managerに格納された値の取得に必要な権限は、システム基盤側でLambdaの実行ロールに付与すること。

### 利用するDBテーブル

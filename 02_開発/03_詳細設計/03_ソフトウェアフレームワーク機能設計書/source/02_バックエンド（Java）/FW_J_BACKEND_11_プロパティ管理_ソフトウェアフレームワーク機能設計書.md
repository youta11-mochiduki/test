# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_11：プロパティ管理）

## 機能概要

### 概要

本機能では、アプリケーションで利用される設定値（プロパティ）の管理およびキーに対応するプロパティを取得する機能を提供する。

プロパティ管理の主な目的として、以下の点が挙げられる。

- 設定値の一元管理

  - プロパティを一元管理することにより、保守性や可視性を向上する。

- 変更の容易性

  - アプリケーションの改修やビルドを実施せずに設定値の変更が可能となる。

- セキュリティ

  - クラウドサービスのパラメータストア（セキュアストリング）および、DBの認証情報等に関してはシークレットマネージャで機密度の高い情報を管理することにより、Git等のソース管理ツールへの情報の反映を防ぎ、また、権限の無いユーザからの参照を防止することが可能となる。

- 環境ごとのプロパティの切り替え

  - OS環境変数やJVMの起動引数にプロファイルを指定することにより、開発・保守・本番等の環境によって動的にプロパティの切り替えが可能となる。

本システムでは、プロパティの用途や性質に応じて、設定ファイル（application.yml）、クラウドサービスのパラメータストア（Systems Managerパラメータストア等）、またOSの環境変数を用いてプロパティを管理する。以下に、それぞれの使い分けの方針を示す。

| プロパティ管理方法 | 用途 |
| --- | --- |
| 設定ファイル（application.yml または application.properties） | 変更頻度の低いプロパティ<br>アプリケーションごとの固定値<br>外部依存のない値や環境依存しないデフォルト値 |
| パラメータストア（String） | 変更頻度の高いプロパティ（稼働中の動的変更が不要なもの）<br>セキュリティ要件が低い値<br>環境ごとに異なる値 |
| パラメータストア<br>（SecureString） | 変更頻度の高いプロパティ<br>セキュリティ要件が高い値（パスワード等）<br>環境ごとに異なる値 |
| シークレットマネージャ | 変更頻度の高いプロパティ<br>セキュリティ要件の高い値（DB認証情報等）<br>環境ごとに異なる値 |
| AWS AppConfig | 稼働中に動的変更が必要な設定値（機能の有効・無効切替、業務上の閾値等）<br>※採用は詳細設計で判断 |
| 環境変数（OS環境変数） | アプリケーション起動に必要な設定値<br>ECSタスクやAWS Batchへの入力パラメータの受け渡し<br>設定ファイルのパラメータを上書きしたい場合にも使用する |

### API一覧

Spring Bootおよび、Spring Cloud for AWSの機能を使用するため、独自のAPIの提供は行わない。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot: spring-boot-starter | Spring Bootの基本的なコア機能を提供するためのスターターパッケージ |
| io.awspring.cloud:<br>spring-cloud-aws-dependencies | Spring Cloud for AWSの依存関係を提供するパッケージ |
| io.awspring.cloud:<br>spring-cloud-aws-starter-parameter-store | Spring Cloud for AWSプロジェクトの一部であり、AWS Systems Manager Parameter Storeとの統合を簡単に実現するためのスターターパッケージ |
| io.awspring.cloud:<br>spring-cloud-aws-starter-secrets-manager | Spring Cloud for AWSプロジェクトの一部であり、AWS Secrets Managerとの統合を簡単に実現するためのスターターパッケージ |
| org.springframework.boot: spring-boot-starter-validation | Bean Validationによる設定値の妥当性検証 |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

```mermaid
flowchart LR
    classDef ms fill:#DEEBF7,stroke:#000000,color:#000000
    classDef cfg fill:#FFFFFF,stroke:#000000,stroke-dasharray:5 5,color:#000000

    subgraph BIZ["業務プロジェクト"]
        BL["ビジネスロジック"]
        APP["application.yml"]:::cfg
        APPDEV["application-dev.yml"]:::cfg
        APPPRD["application-prd.yml"]:::cfg
    end

    subgraph SPRING["Spring Framework"]
        PM["プロパティ管理機能<br/>(org.springframework.core.env)"]:::ms
    end

    subgraph SCA["Spring Cloud for AWS"]
        SSMINT["SSMパラメータストア統合機能<br/>(io.awspring.cloud.parameterstore等)"]:::ms
        SMINT["Secrets Manager統合機能<br/>(io.awspring.cloud.secretsmanager等)"]:::ms
    end

    ENV["OS環境変数、<br/>システムプロパティ等"]:::cfg

    subgraph AWSGRP["AWS"]
        SSM["Systems Manager<br/>パラメータストア"]:::ms
        SECM["Secrets Manager"]:::ms
    end

    BL --> PM
    PM --> SSMINT
    PM --> SMINT
    SSMINT --> SSM
    SMINT --> SECM

    APP -.- PM
    APPDEV -.- PM 
    APPPRD -.- PM
    PM -.- ENV
```

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| org.springframework.core.env | プロパティ管理機能 | Spring Frameworkが提供しているプロパティ機能 |
| io.awspring.cloud.parameterstore等 | SSMパラメータストア統合機能 | Spring Cloud for AWSが提供している AWS Systems Manager Parameter Storeのパラメータをプロパティとして扱うと統合機能 |
| io.awspring.cloud.secretsmanager等 | SecretsManager統合機能 | Spring Cloud for AWSが提供している AWS Secrets Managerのシークレットをプロパティとして扱うと統合機能 |

### 実現方式

本システムでは、Spring Bootのプロパティ管理機能を利用して開発を行う。

Spring Bootのプロパティ管理機能では、プロパティ管理の方法として設定ファイル（application.yml）があるが、APを再ビルドしなくても外部からシステムプロパティ、OS環境変数等で、環境依存のプロパティの値を変更できるようにする。

また、OS環境変数だけでは、環境依存パラメータの数が多くなると、管理が煩雑になるため、Systems Manager Parameter Store（SSMパラメータストア）でプロパティを管理する。

RDS AuroraのDB認証情報については、SecretsManagerのシークレットを使用し管理する。

Spring Cloud for AWSの機能を用いることで、Systems Manager Parameter Store、SecretsManagerで管理する値を、Spring Bootのプロパティとして透過的に扱えるように統合できる。

設定ファイルは、YAML形式（application.yml）を基本とし、プロパティ形式（application.properties）も利用できる。同一ディレクトリに両方が存在する場合、Spring Bootの仕様によりapplication.propertiesが優先されるため、併用しないことを原則とする。

稼働中に動的変更が必要な設定値については、AWS AppConfigの利用を検討する。AppConfigを採用する場合は、再デプロイや再起動を伴わずに設定値を反映できる。設定値の取得方式（AppConfig Agent経由またはSDK経由）、反映・ロールバック方法については詳細設計で決定する。

※AppConfigを利用する場合はAP基盤チームに相談すること。

## 機能詳細

### API仕様

なし。

### Spring Bootのプロパティ管理機能

#### プロパティの指定方法

基本的にはapplication.ymlで、YAML形式でプロパティを記述する。\
なお、用途に応じて、テスト用プロパティやプロファイルの設定など、以下の方法を利用することも可能である。\
主に、環境に応じてプロパティを変更する場合には、OS環境変数やコマンドライン引数を利用する。\
ただし、プロパティ数が多くなると管理が煩雑となるため、後述のAWS Systems ManagerのParameter Storeを使用してプロパティを設定する。

| 指定方法 | 説明 |
| --- | --- |
| Developer tool用のプロパティファイル | Spring Boot Developer tools用のプロパティファイル(~/.spring-boot-devtools.properties)に「設定名=値」の形式で指定する。（Spring Boot Developer toolsを適用している場合のみ） |
| @SpringBootTest | @SpringBootTestのproperties属性に「設定名=値」の形式で指定する。テストケース内で設定値を指定したい場合に利用。（ただし、後述の@TestPropertySourceのproperties属性に同じ設定値があると、@TestPropertySourceの値が有効となる。） |
| @TestPropertySource | @TestPropertySource（テスト用のプロパティファイル or アノテーションの属性値）に「設定名=値」の形式で指定する。テストケース内で設定値を指定したい場合に利用。 |
| コマンドライン引数 | コマンドライン引数に「--設定名=値」の形式で指定する。 |
| JVMのシステムプロパティ | JVMの起動引数に「-D設定名=値」の形式で指定する。 |
| OSの環境変数 | OSの環境変数に「設定名=値」の形式で指定する。 |
| Spring Boot専用のプロパティファイル | Spring Boot専用のファイル（application.yml）に「設定名: 値」の形式、または（application.properties）に「設定名=値」の形式で指定する。 |
| @PropertySource | @PropertySourceに指定した任意のプロパティファイルに「設定名=値」の形式で指定する。 |

#### プロパティの取得方法

Spring Bootアプリケーションでは、以下のいずれかの方法で外部設定値を取得することができる。

| No | 取得方法 |
| --- | --- |
| 1 | Spring Frameworkが提供している@Valueを使用する |
| 2 | Spring Bootが提供している「Type-safe Configuration Properties（@ConfigurationProperties）」の仕組みを使用する |

取得した設定値は、Spring Bootのバインド機能によりフィールドの型（int、boolean、Duration、List等）へ変換する。型変換に失敗した場合、または@Validatedと制約アノテーション（@NotBlank、@Min等）に違反した場合は、起動時に例外を発生させ、不正な設定値のまま動作しないようにする。なお、@Valueは型変換のみを行い、妥当性検証は行わない。

#### 環境ごとのプロパティの切り替え

利用するフェーズや環境を想定し、以下のプロファイルを基に切り替えを可能とする。\
環境ごとのプロパティファイルは、以下の形式で定義する。

- application-\<プロファイル名\>.yml（.properties形式も可）

    | プロファイル名 | 利用するフェーズ | 想定するAP動作環境 |
    | --- | --- | --- |
    | local | 製造（ローカルでのAP動作確認） | 開発端末 |
    | ut | 単体テスト | 開発端末、CIサーバ |
    | it | 処理テスト等の結合テスト | 開発端末、CIサーバ |
    | dev | 機能テスト、業務テスト等の結合テスト | 開発環境（クラウド） |
    | mnt | 保守 | 保守環境（クラウド） |
    | stg | システムテスト、外部接続試験等 | 接続検証環境（クラウド） |
    | prd | システムテスト、本番運用等用 | 本番環境（クラウド） |

#### Spring Cloud for AWSのParameter Store統合機能の利用

Spring Cloud for AWSを使用し、AWS Systems Manager Parameter Storeとの統合を実現する。\
Spring Cloud for AWSを使用することで、application.ymlの場合と同様に、透過的にSpring Bootのプロパティとして取得が可能となる為、プロパティの保管場所を意識せずに使用できる。\
詳細は、[Spring Cloud for AWSのドキュメント](https://docs.awspring.io/spring-cloud-aws/docs/4.0.0/reference/html/index.html#spring-cloud-aws-parameter-store)を参照のこと。\
AWS Parameter Storeのプロパティの指定方法については、[AWS Systems Manager Parameter Storeの開発者ドキュメント](https://docs.aws.amazon.com/ja_jp/systems-manager/latest/userguide/systems-manager-parameter-store.html)を参照のこと。

なお、外部システムのAPI接続時の認証情報など、高度なセキュリティを求められるプロパティについては、AWS Systems Manager Parameter StoreのSecureStringを使用する。

AWS Systems Manager Parameter Store における String と SecureString の主な違いを以下に示す。

| Type | 暗号化 | 表示 | 取得 | 用途 |
| --- | --- | --- | --- | --- |
| String | 平文で保存 | AWS Management Console上で平文として表示される | 平文のまま取得可能 | アプリケーションの設定値、環境変数、非機密のAPIエンドポイントなど |
| SecureString | AWS KMS (Key Management Service)で暗号化して保存 | AWS Management Console上で暗号化された状態として表示される | 取得時に復号化が必要（AWS SDKやCLIを使用する場合、自動的に復号化される） | データベース接続情報、APIキー、OAuthトークン、暗号化キーなど |

#### Spring Cloud for AWSのSecrets Manager統合機能の利用

Spring Cloud for AWSを使用し、AWS Secrets Managerとの統合を実現する。\
Systems Manager Parameter Store統合機能と同様に、RDS AuroraのDB認証情報等、 Secrets Managerで管理されるシークレットの値を、透過的にSpring Bootのプロパティとして取得が可能となる為、プロパティの保管場所を意識せずに使用できる。\
詳細は、[Spring Cloud for AWSのドキュメント](https://docs.awspring.io/spring-cloud-aws/docs/4.0.0/reference/html/index.html#spring-cloud-aws-secrets-manager)を参照のこと。\
Secrets Managerの利用方法については、[AWS Secrets Managerの開発者ドキュメント](https://docs.aws.amazon.com/ja_jp/secretsmanager/latest/userguide/intro.html)を参照のこと。

### プロパティ／環境変数

本機能で使用するプロパティについては、[3.1.1](#spring-bootのプロパティ管理機能) [Spring Bootのプロパティ管理機能](#spring-bootのプロパティ管理機能)に記載した通り、設定ファイル（application.yml）で指定することができ、OS環境変数、コマンド引数等で環境に応じて設定を上書きすることもできる。

詳細は [Spring Bootのアプリケーションプロパティのドキュメント](https://docs.spring.io/spring-boot/appendix/application-properties/index.html)および[Spring Cloud for AWSのプロパティのドキュメント](https://docs.awspring.io/spring-cloud-aws/docs/4.0.0/reference/html/appendix.html)、[Spring Cloud for AWSのパラメータストア統合機能のドキュメント](https://docs.awspring.io/spring-cloud-aws/docs/4.0.0/reference/html/index.html#spring-cloud-aws-parameter-store)および[Secrets Manager統合機能のドキュメント](https://docs.awspring.io/spring-cloud-aws/docs/4.0.0/reference/html/index.html#spring-cloud-aws-secrets-manager)を参照のこと。

※Spring Cloud for AWSのトップページがver3.0.0のリンクのままで、最新のver3.3.0に追いついていない。ver3.0.0からver3.3.0で仕様が変わっているため注意すること。\
上記はver3.3.0のリンクにしている。

ここでは、本機能を利用する際に基本となる設定に関して記載する。

#### アクティブプロファイルの設定

環境ごとのプロパティの切替機能を利用する場合には、「spring.profiles.active」プロパティを指定する。デフォルトのプロパティはapplication.ymlに設定するが、下記のように、javaのコマンド引数（「--」または「-D」オプション）で指定することで上書きできる。\
なお、クラウド環境での動作時には、後述の「[5.1](#システム基盤とのインタフェース)[システム基盤とのインタフェース](#システム基盤とのインタフェース)」で記載するように、ECSのタスク定義でOS環境変数を上書きする。

application.ymlの設定

```yaml
spring:
  profiles:
    active: <プロファイル名>
```

コマンドでのプロファイルの指定例

```
java -jar spring-boot-application-1.0.0.jar --spring.profiles.active=＜プロファイル名＞
```

#### Spring Cloud for AWSのParameter Store統合機能の設定

AWS SSMパラメータストアとの統合において、取得するパラメータストアのパスについて、spring.config.importプロパティで設定を行うことができる。

詳細は、[Spring Cloud for AWSのドキュメント](https://docs.awspring.io/spring-cloud-aws/docs/4.0.0/reference/html/index.html#spring-cloud-aws-parameter-store)を参照のこと。

application.ymlの設定

```yaml
spring:
  config:
    import: aws-parameterstore:/config/application/;/config/${spring.application.name}/
```

設定時の注意事項として、以下がある。

- 指定するパスは、最後に「/」（スラッシュ）で終わらせる。

  - 例えば、「/config/application/spring.datasource.url」というパラメータがSSMパラメータストア上にあったときに、「spring.config.import」のパスを「/config/application」と指定すると「**<u>.</u>**spring.datasource.url」といった、頭に「.」（ピリオドがつく）プロパティ名として処理されてしまい、うまくSpring Bootのプロパティにマッピングされないといった問題が発生する。

  - これは、「prefix」（プロパティに指定したプレフィックスを付与できる）のオプション指定に対応する内部実装として、SSMパラメータストアのパラメータ名から指定したパス（この例だと「/config/application」）を削除した後、残ったパス（この例だと「/spring.datasource.url」）にある「/」を「.」に変える(この例だと「.spring.datasource.url」)ためである。「/config/application**<u>/</u>**」と最後に「/」を付けて指定することで、問題なく動作する。

  - 取得されているプロパティに誤りがないか、デバッグログを出力して確認したい場合、「logging.level.io.awspring.cloud.parameterstore」（環境変数の場合LOGGING_LEVEL_IO_AWSPRING_CLOUD_PARAMETERSTORE）プロパティを「DEBUG」にするとよい。

#### Spring Cloud for AWSのSecrets Manager統合機能の設定

AWS Secrets Managerとの統合において、取得するシークレットについて、SSMパラメータストアの場合と同様に、spring.config.importプロパティで設定を行うことができる。\
詳細は、[Spring Cloud for AWSのドキュメント](https://docs.awspring.io/spring-cloud-aws/docs/4.0.0/reference/html/index.html#spring-cloud-aws-secrets-manager)を参照のこと。

application.ymlの設定

```yaml
spring:
  config:
    import:
    - aws-secretsmanager:kenpoapp/db_secrets?prefix=spring.datasource.
    - aws-secretsmanager:kenpoapp/db_secrets?prefix=kenpoapp.datasource.replication.read.
    - aws-secretsmanager:kenpoapp/db_secrets?prefix=kenpoapp.datasource.replication.write.
```

設定時の注意事項として、以下がある。

- prefixの指定をして、Spring Bootのプロパティ名に合わせる設定をする。

  - Secrets Managerのシークレットから読み込む設定は、デフォルトだと、シークレットのJSON文字列内のシークレットキー（例：username、password）がそのままSpring Bootのプロパティにマッピングされてしまう

  - このため、「?prefix=」を付けることで、頭にそのままプレフィックスを文字列連結することで対応する。

  - 例えば、prefix=「spring.datasource.」（prefixの最後に「.」をつける）で定義すると、「spring.datasource.username」、「spring.datasource.password」プロパティにマッピングされる。

  - 取得されているプロパティに誤りがないか、デバッグログを出力して確認したい場合、「logging.level.io.awspring.cloud.secretsmanager」（環境変数の場合LOGGING_LEVEL_IO_AWSPRING_CLOUD_SECRETSMANAGER）プロパティを「DEBUG」にするとよい。

#### SSMパラメータストアやSecretsManagerに接続できない環境に配慮した設定切替

上記の設定例ではパラメータストアのパスやシークレットが存在しない場合、AP起動時に失敗する。開発端末での製造やCI環境での動作確認などSSMパラメータストアやSecrets Managerのシークレットが存在しない場合でもエラーにならないよう、以下のいずれかの方法を組み合わせて環境に応じた設定の切替を行うようにする。

1. [Spring Cloud for AWSのプロパティ](https://docs.awspring.io/spring-cloud-aws/docs/4.0.0/reference/html/appendix.html)である「spring.cloud.aws.parameterstore.enabled」プロパティ（デフォルトtrue）および「spring.cloud.aws.secretsmanager.enabled」を「false」にする

    - 対象環境での動作時に、javaコマンド時の-Dオプション、OS環境変数（「SPRING_CLOUD_AWS_PARAMETERSTORE_ENABLED」および、「SPRING_CLOUD_AWS_SECRETSMANAGER_ENABLED」）で上書きするとよい。

2. 上記の設定を対象application-（プロファイル）.yml側に設定する。

    ```yaml
    spring:
      config:
        import:
        - optional:aws-parameterstore:/config/application;/config/${spring.application.name}
        - optional:aws-secretsmanager:/secrets/database-secrets?prefix=spring.datasource.
        - optional:aws-secretsmanager:/secrets/database-secrets?prefix=kenpoapp.datasource.replication.read.
        - optional:aws-secretsmanager:/secrets/database-secrets?prefix=kenpoapp.datasource.replication.write.
    ```

## 利用例

### pom.xmlの設定

本機能の利用のために必要な記載例を以下に示す。

```xml
<!-- kenpoapp-common -->
<dependency>
    <groupId>jp.or.kyoukaikenpo.kenpoapp</groupId>
    <artifactId>kenpoapp-common</artifactId>
</dependency>

<!-- Spring Cloud for AWS Parameter Store Integration-->
<dependency>
    <groupId>io.awspring.cloud</groupId>
    <artifactId>spring-cloud-aws-starter-parameter-store</artifactId>
</dependency>

<!-- Spring Cloud for AWS Secrets Manager Integration-->
<dependency>
    <groupId>io.awspring.cloud</groupId>
    <artifactId>spring-cloud-aws-starter-secrets-manager</artifactId>
</dependency>
```

### プロパティ管理機能の利用例

プロパティ管理機能の利用例を以下に示す。

#### @Valueの利用例

- application.ymlの設定

    ```yaml
    # omitted
    # ローカルの設定
    local:
      property: "local value test"
    # Parameter Storeのパラメータの設定
    spring:
      config:
        import: aws-parameterstore:/config/demo-app/
    # omitted
    ```

- AWS Parameter Store パラメータの例

    ```
    aws ssm put-parameter \
    --name "/config/demo-app/parameter-store-property" \
    --value "value from parameter store" \
    --type String \
    --region ap-northeast-1
    ```

- プロパティの取得

    ```java
    // omitted
    @RestController
    public class DemoRestController {
        @Value("${local.property}")
        private String localProperty;

        @Value("${parameter-store-property:default value}")
        private String parameterStoreProperty;

        public String getAppProperties() {
            return String.format("Local property: %s\nParameter Store property: %s",
                    localProperty, parameterStoreProperty);
        }
    }
    // omitted
    ```

#### プロパティBean定義の利用例

- application.ymlの設定

    ```yaml
    # omitted
    # ローカルの設定
    app:
      local:
        property: "local value"
    # Parameter Storeのパラメータの設定
    spring:
      config:
        import: "aws-parameterstore:/config/demo-app/"
    # omitted
    ```

- AWS Parameter Store パラメータの例

    ```
    aws ssm put-parameter \
    --name "/config/demo-app/app/exsystem/userid" \
    --value "userid" \
    --type String

    aws ssm put-parameter \
    --name "/config/demo-app/app/exsystem/username" \
    --value "username" \
    --type String

    aws ssm put-parameter \
    --name "/config/demo-app/app/exsystem/password" \
    --value "usrpass" \
    --type SecureString
    ```

- プロパティBeanの定義

    ```java
    // omitted
    @Component
    @ConfigurationProperties(prefix = "app")
    @Validated
    @Data
    public class AppProperties {
        @Valid
        private Local local;

        @Valid
        private Exsystem exsystem;

        @Data
        public static class Local {
            @NotBlank
            private String property;
        }

        @Data
        public static class Exsystem {
            @NotBlank
            private String userid;
            @NotBlank
            private String username;
            @NotBlank
            private String password;
        }
    }
    // omitted
    ```

- プロパティの取得

    ```java
    // omitted
    @RestController
    @RequiredArgsConstructor
    public class DemoRestController {
        private final AppProperties appProperties;

        public String getAppProperties() {
            return String.format("Local property: %s\nParameter Store property: %s, %s, %s",
                    appProperties.getLocal().getProperty(),
                    appProperties.getExsystem().getUserid(),
                    appProperties.getExsystem().getUsername(),
                    appProperties.getExsystem().getPassword());
        }
    }
    // omitted
    ```

なお、AWS Secrets Managerの例については、プログラムからの取得は同様に可能なため、省略する。\
「FW_J_BACKEND_13 DBアクセス制御（RDB）」で利用しているため、当該ソフトウェアフレームワーク機能設計書を参照のこと。

## その他

### システム基盤とのインタフェース

#### ECSのタスク定義のOS環境変数

環境ごとのプロファイルの切り替えはOS環境変数でも指定できる。

コンテナ（ECS）上でのアプリケーション実行の場合は、通常、ECSのタスク定義の中でOS環境変数「SPRING_PROFILES_ACTIVE」を設定する。

#### ECSのタスクロールのIAMポリシー

ECSのタスクロールに対して、以下のアクセス権限の付与が必要である。

- Systems Manager Parameter Storeに対する、「ssm:GetParametersByPath」権限

- Secrets Managerに対する、「secretsmanager:GetSecretValue」権限

#### Systems Manager Parameter Store

頻繁に変更する環境依存パラメータを全てOS環境変数で実施すると、ECSタスク定義のIaC（CloudFormation)の管理が煩雑となる。\
このため、通常、業務APやソフトウェアフレームワーク機能が利用する環境依存のプロパティは、AWS Systems ManagerのParameter Storeを使用してプロパティを設定する。\
業務開発者やソフトウェアフレームワーク機能開発者、Parameter Storeを取りまとめて、IaC（CloudFormation）化する等して、システム基盤開発者と連携すること。

#### Secrets Manager

本システムでは、RDS AuroraのDB認証情報をSecrets Managerで管理する。シークレット名、シークレットキーの名称について、システム基盤開発者と連携すること。

### 利用するDBテーブル

なし。

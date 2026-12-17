# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_01：オンラインAP実行制御（ALB／ECS））

## 機能概要

### 概要

画面APまたは外部システム等からのWeb API処理要求を、ALB（Application Load Balancer）経由で受信し、ECS上で稼働するアプリケーションにおいて、該当のビジネスロジックを実行し、処理結果の応答データを返却する一連の制御機能を提供する。

本システムのオンラインリアルタイム処理方式において、WebブラウザAPとしては、SPA（Single Page Application）による実装方式を採用する。このため、画面AP、外部システムともに、サーバAPとの通信方式は、JSON形式の電文によるREST API通信[^1]といったHTTP(S)によるWeb APIを利用する。

REST APIでは、データベース等で管理している情報の中からクライアントに提供すべき情報を「Resource」として抽出し、抽出した「Resource」に対するCRUD操作をWeb APIとしてクライアントに提供する。以下に、REST APIの概念図を示す。

```mermaid
flowchart LR

    CLIENT["クライアント"]
    subgraph SERVICE["RESTful Web Service"]
        subgraph APSERVER["Web/APサーバ"]
            API(["REST API<br>(POST,GET,PUT)"])
            RESOURCE(["Resource"])
        end
        subgraph DBSERVER["DBサーバ"]
            DB[(" ")]
        end
    end

    CLIENT <-->|"JSON"| API
    API -.- RESOURCE
    RESOURCE <-->|"JDBC"| DB

    style SERVICE fill:#FFFFFF,stroke:#FF0000,stroke-dasharray:5 5
```

### API一覧

オンライン処理で実装すべき一連の処理の流れは以下の通りで共通しており、共通的な処理をソフトウェアフレームワーク側で実装し、業務個別の処理だけに注力し実装可能なAPIを提供する。

1. ソフトウェアフレームワークが、クライアントから指定されたURLに対応する各業務APのオンライン処理のコンポーネント（Controller）を実行する。

2. クライアントから受け取ったリクエストデータ（JSON）をResourceオブジェクトに変換し、業務APが実装する入力チェック処理を実施する。

3. 入力チェック結果に問題がなければ、各業務APのオンライン処理のビジネスロジック（Service）を実行する。

4. ビジネスロジックの処理結果（Model:ドメインオプジェクト）をもとに、レスポンスデータ用のResourceオブジェクトを作成し返却するとソフトウェアフレームワーク側でレスポンスデータを送信する。

5. 何らかのエラーが発生した場合には共通のエラー処理を実施後、業務APが実装するエラーレスポンスデータを送信する。

一般的に、APの保守性向上の観点として画面とビジネスロジックの実装を分離する目的から、MVC（Model-View-Controller）のアーキテクチャパターンに基づき実装される。本システムでは、MVCフレームワークを実装するSpring MVCの以下の標準機能を利用しこれを実現し、本システム独自のAPIは提供しない。

| No | API概要 | 説明 |
| --- | --- | --- |
| 1 | URLマッピング | 指定されたURLに対応するControllerのハンドラメソッドをマッピング定義する。 |
| 2 | リクエストデータのバインド | リクエストデータ（JSON等）をResourceオブジェクトに変換し、Controllerのメソッドへ引き渡す。 |
| 3 | 入力チェック呼び出し | 変換されたResourceオブジェクトに格納された値に対して「FW_J_BACKEND_05 入力チェック」機能により入力チェックを実行する。 |
| 4 | レスポンスデータ返却 | サーバ処理結果に基づくResourceオブジェクトをJSONに変換し、レスポンスデータとして送信する。<br>何らかのエラーが発生した場合には、「FW_J_BACKEND_06 集約例外ハンドリング」と連携しエラーレスポンスデータを送信する。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot:spring-boot-starter-webmvc | Spring Bootアプリケーションで Web アプリケーション、RESTful Webサービスを迅速に構築するためのスターターパッケージ |

### コンポーネント構成

本項では、Spring MVCから提供されている機能を踏まえ、本機能で業務開発者が利用するAPIに関連するコンポーネントの構成要素について説明する。

DispatcherServlet等、Spring MVCの内部実装に関するコンポーネントを含めた説明は、後述の「[2.3](#実現方式)[実現方式](#実現方式)」を参考のこと。

```mermaid
flowchart TB
    subgraph APP["Application Layer"]
        direction LR
        CTRL("1. Controller") ~~~ RES("2. Resource") 
        VAL("3. Validator（optional）") ~~~ HLP("4. Helper（optional）")
    end
    subgraph INFRA["Infrastructure Layer"]
        direction LR
        REPIMPL("RepositoryImpl")
        ORM("O/R Mapper")
    end
    subgraph DOMAIN["Domain Layer"]
        direction LR
        SVC("Service（interface）") ~~~ SVCIMPL("ServiceImpl") ~~~ DOBJ("DomainObject") ~~~ REPO("Repository（interface）")
    end
    APP -->|depends| DOMAIN
    INFRA -->|depends| DOMAIN
    style APP fill:#B4C7E7,stroke:#8FAADC
    style INFRA fill:#F8CBAD,stroke:#F4B183
    style DOMAIN fill:#C6E0B4,stroke:#A9D08E
    classDef appNode fill:#4472C4,stroke:#2F5597,color:#FFFFFF
    classDef infraNode fill:#ED7D31,stroke:#C55A11,color:#FFFFFF
    classDef domainNode fill:#70AD47,stroke:#548235,color:#FFFFFF
    class CTRL,RES,VAL,HLP appNode
    class REPIMPL,ORM infraNode
    class SVC,SVCIMPL,DOBJ,REPO domainNode
```

アプリケーション層（Application Layer）の各コンポーネントの説明を以下に示す。

| No | コンポーネント | 説明 |
| --- | --- | --- |
| 1 | Controllerクラス | REST APIを提供するクラス。<br>ControllerクラスはResource単位に作成し、Resource毎のREST APIのエンドポイント（URI）の指定を行う。Resourceに対するCRUD処理は、Domain層のServiceに委譲する事で実現する。 |
| 2 | Resourceクラス | REST APIの入出力となるJSON等を表現するJava Bean。<br>このクラスは、Bean Validationのアノテーションの指定や、JSONのフォーマットを制御するためのアノテーションの指定を行う。 |
| 3 | Validatorクラス（Optional） | 入力値の相関チェックを実装するクラス。<br>入力の相関チェックが不要な場合は、本クラスを作成する必要はないため、オプション扱いとする。 |
| 4 | Helperクラス（Optional） | Controllerで行う処理を補助するための処理を実装するクラス。<br>本クラスは、Controllerの処理をシンプルに保つことを目的として作成するクラスである。具体的には、Resourceオブジェクトとドメインオブジェクト（DomainObject）のモデル変換処理などを行うメソッドを実装する。モデル変換が単純な値のコピーのみで済む場合は、Helperクラスは作成せずに、BeanマッピングにはMapStructというライブラリを使用すればよいため、オプション扱いとする。 |

ドメイン層（Domain Layer）およびインフラストラクチャ層（Infrastructure Layer）で実装するモジュールは、本機能に依存しないため、本書での説明は割愛する。

### 実現方式

#### Spring MVCによる実現方式

本機能では、Spring MVCの標準機能により実現する。

Spring MVCにより実現する部分と、業務開発者が実装すべき処理の関係性について以下に示す。

```mermaid
flowchart LR
    CLIENT["クライアント"]
    subgraph SPRING["Spring MVC"]
        VALI("Validator")
        DS("Dispatcher Servlet")
        HMC("HttpMessageConverter")
    end
    subgraph IMPL["実装範囲"]
        subgraph APPL["Application Layer"]
            CTRL("Controller")
            BEAN("＜Java Bean＞<br>Resource")
        end
        subgraph DOMAIN["Domain Layer"]
            SVC("Service")
        end
        subgraph INFRA["Infrastructure Layer"]
            REPO("Repository")
        end
    end

    CLIENT <-->|"1."| DS
    DS <-->|"2."| HMC
    HMC <--> BEAN
    DS <-->|"3."| VALI
    DS <-->|"4."| CTRL
    CTRL <-->|"5."| SVC
    SVC <-->|"6."| REPO

    style IMPL fill:#FFFFFF,stroke:#FF0000,stroke-dasharray:5 5
    style SPRING fill:#D9D9D9,stroke:#A6A6A6
    style APPL fill:#B4C7E7,stroke:#8FAADC
    style DOMAIN fill:#C6E0B4,stroke:#A9D08E
    style INFRA fill:#F8CBAD,stroke:#F4B183
```

| No | 実装 | 実施内容 |
| --- | --- | --- |
| 1 | ソフトウエア<br>フレームワーク<br>（Spring MVC） | DispatcherServlet等は、クライアントからのリクエストを受け取り、呼び出すREST API（Controllerのハンドラメソッド）を決定する。<br/>また、DispatcherServlet等は、JSON形式の電文をレスポンスBODYに設定し、クライアントへレスポンスする。 |
| 2 | ソフトウエア<br>フレームワーク<br>（Spring MVC） | HttpMessageConverterを使用して、リクエストBODYに指定されているJSON形式等の電文をResourceオブジェクトに変換する。<br>また、HttpMessageConverterを使用して、Serviceから返却されたResourceオブジェクトをJSON形式の電文に変換する。 |
| 3 | ソフトウエア<br>フレームワーク<br>（Spring MVC） | Spring MVCは、Validatorを使用して、Resourceオブジェクトに格納された値に対して入力チェックを行う。 |
| 4 | ソフトウエア<br>フレームワーク<br>（Spring MVC） | Spring MVCは、Controllerを呼び出す。 |
| 5 | 業務AP | Controllerは、Serviceのメソッドを呼び出し、Entity等のDomainObjectに対するビジネスロジックを実行する。 |
| 6 | 業務AP | Serviceのメソッドは、Repositoryのメソッドを呼び出し、DBアクセス等、Domain Objectに対するCRUD処理を行う。 |

#### 集約例外ハンドリング

本機能を使用する場合、システム内で発生したエラーは、「FW_J_BACKEND_06 集約例外ハンドリング」機能にて、エラーの種類に対応する例外に応じて、業務開発者が実装した、適切なステータスコード、エラーメッセージを設定し、クライアントにエラーレスポンスを返却する機能を提供する。\
詳細は「FW_J_BACKEND_06 集約例外ハンドリング」を参照のこと。

#### ログ出力

本ソフトウェアフレームワークを使用する場合、「FW_J_BACKEND_09 ロギング」と連携し、OnlineLogAspectクラスで、Controllerのメソッド開始・終了やServiceのメソッド開始・終了時に、処理実行や処理時間等をログ出力する。また、「FW_J_BACKEND_06 集約例外ハンドリング」と連携し、エラー発生時にはエラーの種類に応じたログ出力を実施する。\
詳細は、「FW_J_BACKEND_06 集約例外ハンドリング」、「FW_J_BACKEND_09 ロギング」を参照のこと。

#### OnlineLogAspectクラス

SpringフレームワークのAOP機能を利用して、業務トレースログや集約例外ハンドリング処理時のエラーログ等を出力する機能を提供するオンライン処理用のLogAspectクラス。\
OnlineLogAspectクラスは、以下のログを出力する。

- 操作ログ、業務トレースログ
  - Controller、RestControllerクラスのメソッド開始、正常終了時に、ログイン済みユーザID、クラス・メソッド情報、オンライン処理時間等の情報ログを、INFOレベルで出力する。例外発生時には、エラー情報を含めた終了ログをWARNレベル（スタックトレースなし）で出力する。
  - Serviceクラスのメソッド開始、正常終了時に、ログイン済みユーザID、クラス・メソッド情報等の処理実行の証跡に係る情報ログをINFOレベルで出力する。例外発生時には、エラー情報を含めた終了ログをWARNレベル（スタックトレースなし）で出力する。
- エラーログ（業務エラーログ、システムエラーログ）
  - 集約例外ハンドリング処理として、HandlerExeptionResolverCompositeクラスのresolveExceptionメソッド実行前に、例外の種類に応じて業務エラーログ、システムエラーログをWARN、ERRORレベル（スタックトレースあり）で出力する。
- 性能ログ
  - 主にDBアクセスの性能ログ向けに、Repositoryクラス（MyBatisの@Mapper、@Repositoryアノテーションが付与されたクラス）のメソッド開始、終了の旨と処理時間をTRACEレベルで出力する。ログ出力がパフォーマンスに影響するため、開発、テスト時、必要な時のみ出力する。

Spring Framework の AOP機能の詳細は [Spring Framework のAOPについてのドキュメント](https://docs.spring.io/spring-framework/reference/core/aop.html) を参照。

## 機能詳細

### API仕様

なし。

### プロパティ／環境変数

本機能で使用するプロパティについては設定ファイル（application.yml）に設定する。\
詳細は [Spring Framework のアプリケーションプロパティ設定一覧についてのドキュメント](https://docs.spring.io/spring-boot/appendix/application-properties/index.html)を参照。

設定するプロパティの例として、[spring.jackson.property-naming-strategy](https://spring.pleiades.io/spring-boot/appendix/application-properties/#application-properties.json.spring.jackson.property-naming-strategy)がある。画面や外部インタフェース要件に応じて、Resourceクラスのプロパティ名から、JSONの電文項目のキャメルケース、スネークケースで自動変換するといった命名の戦略を選択する。

また、Spring Boot3.2、Java21から、[仮想スレッドの対応](https://github.com/spring-projects/spring-boot/wiki/Spring-Boot-3.2-Release-Notes#support-for-virtual-threads)がされている。本システムのアプリケーションではSpring Bootのプロパティ「spring.threads.virtual.enabled」を「true」に設定することで、仮想スレッドによる動作を有効化することができる。これにより、スループットを大幅な改善が期待できる。詳細は、[Spring Bootのドキュメント](https://docs.spring.io/spring-boot/docs/current/reference/html/features.html#features.spring-application.virtual-threads)を参照のこと。有効化する場合は、対象となる処理や依存ライブラリの動作を事前に検証したうえで適用すること。

以下の表に、プロパティを示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| spring.jackson.property-naming-strategy | - | LOWER_CAMEL_CASE<br>KEBAB_CASE<br>SNAKE_CASE | LOWER_CAMEL_CASE | プロパティの命名規則。本システムでは、Web API以外にも、SQS、StepFunctions等、JSON形式でのシステム内外でのサービス連携が多い。未設定のままでは、ある1サービスの都合で設定されたことが後々の誤動作につながるリスクを加味し、明示的に設定することを推奨する。 |
| spring.threads.virtual.enabled | - | true/false<br>※通常、true | false | - |

なお、主にDBアクセスの性能ログ向けに、Repositoryクラス（MyBatisの@Mapper、@Repositoryアノテーションが付与されたクラス）のメソッド開始、終了の旨と処理時間をTRACEレベルで出力するには、以下のプロパティを設定する。ログ出力がパフォーマンスに影響するため、開発、テスト時、必要な時のみ出力する。環境変数やSSMパラメータストア等を使用すると一時的に出力する設定がしやすい。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| logging.level.jp.or.kyoukaikenpo.kenpoapp.fw.web.aspect.OnlineLogAspect | \- | ログレベル | \- | TRACEに設定することで、 DBアクセス等の性能ログが出力 |

## 利用例

### REST API（JSON形式）でのRestControllerの実装

@RestControllerアノテーションを付与しRestControllerクラスを定義する。

以下に、「[1.2](#api一覧)[API一覧](#api一覧)」の各API概要について配慮した一般的な実装例を示す。

- URLマッピング

  - クラスへの@ReqestMappingアノテーションでは、RestController内のハンドラメソッド共通のAPIのURLパスを指定する。

  - 各ハンドラメソッドでの@GetMappingや@PostMappingアノテーションでは、上差分となる処理毎のURLパスを指定する。

- リクエストデータのバインド

  - リクエストデータに対応するResourceクラス（またはEntityクラス）を定義し、ハンドラメソッドの引数に定義し、@RequestBodyアノテーションを付与することで、リクエストデータをバインドすることができる。

- 入力チェック呼び出し

  - リクエストデータに対応するResourceクラス（またはEntityクラス）を定義する。必要に応じて、「FW_J_BACKEND_05 入力チェック」を利用し、入力チェックルールをアノテーション等で定義する。

  - ハンドラメソッドの引数に定義したResourceクラス等に対して、@Validatedアノテーションを付与する。

  - 入力エラー時はソフトウェアフレームワークの例外がスローされ「FW_J_BACKEND_06 集約例外ハンドリング」機能で対応される。

- レスポンスデータ返却

  - レスポンスデータに対応するResourceクラス（またはEntityクラス）を定義し、ResponseEntity\<T\>（Tはレスポンスデータに対応するResourceクラス）を使用して適切なHTTPステータスコードとレスポンスを返す。

#### RestControllerクラスの例

```Java
@RequiredArgsConstructor
@RestController // (1)
@RequestMapping("/api") // (2)
public class UserRestController {

    private final UserService userService;

    @PostMapping("/users") // (3)
    public ResponseEntity<User> createUser(@RequestBody @Validated UserRequest request) { // (4)
        // ビジネスロジックの実行
        User createdUser = userService.create(request);

        // ビジネスロジックの処理結果をレスポンスデータとして返却
        return ResponseEntity.ok(createdUser);
    }
}
```

1) @RestControllerを付与する。
2) @RequestMapingを利用して、Controller共通のURLマッピングを設定する。
3) @PostMapping等を利用して、ハンドラメソッド個別のURLマッピングを設定する。
4) @RequestBodyアノテーションでリクエストデータを指定し、入力チェック処理がある場合には、@Validatedアノテーションを付与する。

#### Resourceクラス（またはEntityクラス）の例

```Java
// リクエストに対応するResourceクラスの例
@Data
public class UserRequest {

    //適切な単項目入力チェックのバリデーションアノテーションを付与
    @NotBlank
    private String name;
}

// レスポンスに対応するEntityクラスの例
@Data
public class User implements Serializable {

    private static final long serialVersionUID = 1L;

    private Long id;
    private String name;
}
```

#### リクエスト、レスポンスのJSON例

リクエスト

```json
{
  "name":"xxx"
}
```

レスポンス

```json
{
  "id":"001",
  "name":"xxx"
}
```

## その他

### システム基盤とのインタフェース

| No | 連携先 | 説明 |
| --- | --- | --- |
| 1 | ALB（Application Load Balancer） | ALBからのヘルスチェックには、定常監視用のAPIを利用する。 |

### 利用するDBテーブル

なし。

[^1]: RESTとは「Representational State Transfer」の略であり、クライアントとサーバ間でデータをやり取りするアプリケーションを構築するためのアーキテクチャスタイルの一つである。RESTのアーキテクチャスタイルには、いくつか重要な原則があり、これらの原則に従っているもの（システムなど）をRESTfulと表現するが、本システムでは、厳密なRESTfulなWebサービスを扱うとは限らない。ここでは、JSON形式でのHTTP通信といった広義の「REST API」として説明する。

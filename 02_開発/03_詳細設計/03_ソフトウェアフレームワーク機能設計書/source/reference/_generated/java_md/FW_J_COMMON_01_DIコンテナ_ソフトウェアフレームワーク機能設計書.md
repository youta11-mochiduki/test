# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_01：DIコンテナ）

## 機能概要

### 概要

DI（依存性の注入）により、コンポーネントの依存関係を疎結合にすることで、開発効率性や単体テストの容易性、保守性を高める機能を提供する。

### DIコンテナとは

DIコンテナは、インスタンスの生成を管理することで、ソースコードからインスタンスの依存関係を分離する。DIコンテナを経由してインスタンスを管理することで、以下のメリットがある。

- インスタンスのスコープ制御が出来る。

  - シングルトン（※）で管理するかリクエストごとのスコープにするかなど

- インスタンスのライフサイクルをイベント制御できる。

  - 生成時や破棄時のイベント処理など

- AOPと組み合わせることで、インスタンス外部から共通的な機能を組み込むことができる。

- オブジェクト同士が疎結合になるため、テストがしやすくなる。

（※）DIコンテナ上で、ただ一つのオブジェクトが生成・管理され、各クラスは同一のオブジェクトを利用すること。

### API一覧

Spring Framework の DI コンテナ機能を直接利用する方針のため、独自の API提供は行わない。

詳細は [Spring Framework のコンテナ構成についてのドキュメント](https://docs.spring.io/spring-framework/reference/core/beans/java.html)を参照。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| Java標準機能<br>および<br>Spring Framework | DIを実現するためのフレームワーク。DIコンテナを経由してインスタンスを生成・管理する。 |

### コンポーネント構成

Java標準機能およびSpring FrameworkのAPI仕様に準ずる。

### 実現方式

なし。

## 機能詳細

### API仕様

Java標準機能およびSpring FrameworkのAPI仕様に準ずる。

### プロパティ／環境変数

なし。

## 利用例

### 事前準備

#### @SpringBootApplication

@SpringBootApplicationアノテーションをメインクラスに付与することで、そのクラスのパッケージをベースパッケージとし、配下のパッケージのBean定義を検索する。

これは、下記アノテーションの機能を組み合わせた動きである。

- @Configuration

Bean定義を行うクラスであることを示すアノテーション。@Beanをつけたメソッドをこのクラス内に定義することで、DIコンテナにBean登録できる。クラス宣言の前に記述し、Bean設定クラスには常にこれを付与する。

- @ComponentScan

指定されたクラスをベースパッケージとし、配下のパッケージの@Configuration、@Service、@Repository、@Controller、@RestController、@Component、@NameなどがつくクラスをDIコンテナに登録する。

@SpringBootApplication実行からの一連の流れがわかるような利用例を以下に記載する。利用例は、コマンドラインから呼び出しを行うバッチ処理としている。

- BatchApplicatoin.java

起動クラス。本サンプルソースでは、引数を元にジョブを呼び出している。

| @SpringBootApplication<br>@RequiredArgsConstructor<br>public class BatchApplication implements CommandLineRunner{<br>private final JobOperator jobOperator;<br>private final ApplicationContext applicationContext;<br>public static void main(String[] args){<br>SpringApplication.run(BatchApplication.class, args);<br>}<br>@Override<br>public void run(String... args) throws Exception{<br>String jobname = args[0];<br>Job job = applicationContext.getBean(jobname, Job.class);<br>jobOperator.start(job, new JobParametersBuilder().addLong("run.id", 1L).toJobParameters());<br>}<br>} |
| --- |

- MyJobConfig.java

ジョブに関するクラス。クラスに@Configurationを指定することでメソッドに@Beanを付与してDIコンテナへのBean登録を行い、BatchAppliationクラスから参照されるようにしている。

| @Configuration<br>@RequiredArgsConstructor<br>public class MyJobConfig {<br>private final JobRepository jobRepository;<br>private final MyJobTasklet myJobTasklet;<br>@Bean<br>Job myJob(){<br>return JobBuilder("myJob", jobRepository)<br>.start(myStep())<br>.build();<br>}<br>@Bean<br>Step myStep(){<br>return StepbBuilder("myStep")<br>.start(myJobTasklet)<br>.build();<br>}<br>} |
| --- |

- MyTasklet.java

バッチの実処理を記載するクラス。クラスに@Componentを指定することで、BatchApplicationクラスから参照されるようにしている。

| @Component<br>public class MyTasklet implements Tasklet{<br>@Override<br>public RepeatStatus execute(StepContribution contribution, ChunkContext chunkContext) throws Exception{<br>System.out.println("Job Process Execute");<br>return RepeatStatus.FINISHED;<br>}<br>} |
| --- |

### Bean定義

#### @RestController

Spring MVCのコントローラクラスに付与し、Rest APIを実装する場合に利用する。

RestControllerは、主に以下の役割を担う。

- APIサーバとしてのエンドポイントの提供

- ドメイン層のServiceの呼出（主処理を実行する）

| @RequiredArgsConstructor<br>@RestController<br>@RequestMapping("findProduct")<br>public class FindProductController {<br>private final FindProductService findProductService;<br>@GetMapping("/{id}")<br>public String getProductById(@PathVariable long id) {<br>return findProductService.find(id);<br>}<br>} |
| --- |

#### @Controller

Spring MVCのコントローラクラスに付与し、Web画面用リクエストを実装する場合に利用する。

本システムはSPA方式での開発を行うため、利用しない。

Controllerは、主に以下の役割を担う。

- 画面遷移の制御

- ドメイン層のServiceの呼出（主処理を実行する）

| @RequiredArgsConstructor<br>@Controller<br>@RequestMapping("findProduct")<br>public class FindProductController {<br>private final FindProductService findProductService;<br>@GetMapping(value = "list")<br>public String list(Model model) {<br>Collection&lt;Product&gt; products = findProductService.findAll();<br>model.addAttribute("products", products);<br>return "product/list";<br>}<br>} |
| --- |

#### @Service

サービス層のクラス（ビジネスロジック等）に付与する。

Serviceは業務処理を提供する。

| @RequiredArgsConstructor<br>@Service<br>public class FindProductServiceImpl implements FindProductService {<br>private final FindProductRepository findProductRepository;<br>@Override<br>public String find(long id) {<br>return findProductRepository.find(id);<br>}<br>@Override<br>public Collection&lt;Product&gt; findAll() {<br>Collection&lt;Product&gt; products = findProductRepository.findAll();<br>if (products == null) {<br>// エラー処理<br>// ・・・<br>}<br>return products;<br>}<br>} |
| --- |

#### @Repository

インフラストラクチャ層のクラス（データの永続化やREST APIアクセス等を行うクラス）に付与する。

リポジトリを作成する場合には、必ずインタフェースを定義した上で実装する。

| @Repository<br>public class FindProductRepositoryImpl implements FindProductRepository {<br>private String product;<br>private Collection&lt;Product&gt; products;<br>@Override<br>public String find(long id) {<br>return product;<br>}<br>@Override<br>public Collection&lt;Product&gt; findAll() {<br>return products;<br>}<br>} |
| --- |

#### @BeanおよびConfiguration

@Configrationをクラスに付与することで、クラス内の@BeanをつけたメソッドをDIコンテナにBean登録できる。

利用例については、[4.1.1](#springbootapplication)[@SpringBootApplication](#springbootapplication)を参照すること。

#### 注意事項

@Controller、@RestController、@Service、@Repository、@Component等については、Spring Frameworkがインスタンス管理するため、自分でnewして使用してはならない。

### DI（依存性の注入）

#### コンストラクタインジェクション

コンストラクタを定義することで、引数に渡されるフィールドにSpring Frameworkが管理するBeanのインスタンスを注入することができる。

後述の通り、Spring Frameworkでフィールドインジェクションの利用は推奨されておらず、不変のインスタンスを定義するには、コンストラクタインジェクションでの定義が推奨される。コンストラクタの定義にあたっては、クラス変数をfinalで定義し、Lombokの@RequiredArgsConstructorを組み合わせることで、Lombokがコンストラクタを自動生成してくれるので、自分で定義する必要はない。

【利用推奨：コンストラクタインジェクションの例】

クラスに@RequiredArgsConstructorを付与し、クラス変数はfinalで宣言する。

| @RequiredArgsConstructor<br>@Service<br>public class SampleService {<br>private final SampleRepository sampleRepository;<br>public void testDi() {<br>System.out.println("called " + sampleRepository.getClass().getName());<br>}<br>} |
| --- |

LombokおよびRequiredArgsConstructorの詳細は「FW_J_COMMON_03_ボイラープレート排除」を参照すること。

#### セッターインジェクション（@AutoWired）

＠Beanもしくは@ComponentScanで読み込まれたオブジェクトを利用したいときに、注入されるフィールドのsetterメソッドに付与する。

セッターインジェクションは、オブジェクトのインスタンス化の後に、依存性を変更または追加する際に利用する。

| @Component<br>public class ComponentB {<br>private ComponentA a;<br>@Autowired<br>public void setComponentA(ComponentA a) {<br>this.a = a;<br>}<br>} |
| --- |

#### フィールドインジェクション（@AutoWired）

＠Beanもしくは@ComponentScanで読み込まれたオブジェクトを利用したいときに、注入されるフィールドに付与する。

しかしながら、Spring Frameworkでは@Autowiredによるフィールドインジェクションの利用は推奨されていないため、前述のコンストラクタインジェクションまたはセッターインジェクションを利用する。

【**アンチパターン**：フィールドインジェクションの例】

| @Service<br>public class SampleService {<br>@Autowired<br>private SampleRepository sampleRepository;<br>public void testDi() {<br>System.out.println("called " + sampleRepository.getClass().getName());<br>}<br>} |
| --- |

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

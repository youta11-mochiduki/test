# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_02：AOP）

## 機能概要

### 概要

AOP（アスペクト指向プログラミング）を使ったトランザクション境界の管理やビジネスロジック開始・終了のログ出力といったシステム横断的に適用する機能を提供する共通的な基盤を提供する。

### AOPに対する技術的解説

#### AOPとは

AOPとは、Aspect Oriented Programming(アスペクト指向プログラミング）の略である。

![](images/FW_J_COMMON_02/image1.png)

共通処理を抜き出し、定められたルールに基づき横断的(Aspect)に呼び出すことで、本来プログラムが持つべき本質的機能と、ログ出力のような予備的機能を分離する。

AOPで設定する共通処理は、特定の業務に依存しない非機能要件対策を実現する機能（横断的関心事）を実装する。本来その処理がなくても、業務的に問題がないものを対象とし、業務の一部やメインのビジネス共通処理をAOPとして実装してはいけない。

※本来の実現すべきビジネス処理がソースコードからトレースしづらくなり、保守性が著しく低下するため。

#### AOPに関する概念

##### AOP は何を解決するのか?

アスペクト指向プログラミング(AOP) はcross-cutting concerns のモジュール化を有効とする。

##### Cross-Cutting Concerns とは

アプリケーションでよく利用される一般的な機能を指す。

例 ）

- ロギングとトレーシング

- トランザクション管理

- セキュリティ

- キャッシング

- エラーハンドリング

- パフォーマンス モニタリング

##### Cross-Cutting Concerns をモジュール化無しで実装した場合

cross-cutting concerns をモジュール化しないと下記の問題が発生する。

- コードのもつれ

  - 関心事の結合

- コードの散乱

  - 同じ関心事がモジュール全体に広がる

　【コードのもつれ】　

| public class RewardNetworkImpl implements RewardNetwork {<br>public RewardConfirmation rewardAccountFor(Dining dining) {<br>if (!hasPermission(SecurityContext.getPrincipal()) {<br>}<br>Account a = accountRepository.findByCreditCard(…<br>Restaurant r = restaurantRepository.findByMerchantNumber(…<br>MonetaryAmount amt = r.calculateBenefitFor(account, dining);<br>…<br>}<br>} |
| --- |

　【コードの散乱】　

| public class JpaAccountManager implements AccountManager {<br>public Account getAccountForEditing(Long id) {<br>if (!hasPermission(SecurityContext.getPrincipal()) {<br>throw new AccessDeniedException();<br>}<br>… |
| --- |

　

| public List&lt;DiningSummary&gt; findDinings(String merchantNumber,DateInterval interval) {<br>if (!hasPermission(SecurityContext.getPrincipal()) {<br>throw new AccessDeniedException();<br>}<br>… |
| --- |

##### モジュール化による変化

モジュール化を行わずにシステムが発展すると、ログ出力やトランザクション処理などの予備的機能がプログラムの随所に散らばり、プログラムが本来解消したい本質的な機能以外のプログラムが増大する。

![](images/FW_J_COMMON_02/image2.png)

横断的に記載されていた処理をモジュール化することで、「コードのもつれ」「コードの散乱」を解消することができる。

![](images/FW_J_COMMON_02/image3.png)

#### AOP利用時によく使われる用語集

具体的な利用方法は [4](#利用例)[利用例](#利用例) を参照すること。

| 用語 | 説明 |
| --- | --- |
| Join Point | メソッドの呼び出しや例外の発生などのプログラム実行ポイント。 |
| Pointcut | Join Pointを定義するための表現。特定のメソッド名やアノテーションを持つメソッドを指定するなど、ルールを定義することが可能。 |
| Advice | 選択されたJoin Point で実行されるコード。 |
| Aspect | pointcut とadvice をカプセル化したモジュール。 |

### API一覧

Spring Framework の AOP機能を直接利用する方針のため、独自の API提供は行わない。

詳細は [Spring Framework のAOPについてのドキュメント](https://docs.spring.io/spring-framework/reference/core/aop.html) を参照。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot:spring-boot-starter-aspectj | AOPを実現するためのライブラリ。 |
| org.aspectj:aspectjweaver | Spring FrameworkのAOP機能を実現する基盤技術を提供するライブラリ。 |

### コンポーネント構成

Spring AOPのAPI仕様に準ずる。

### 実現方式

#### @Aspectアノテーションの有効化

Spring Bootの場合は、デフォルトではCGLibを使ったSpring AOPの機能がAutoConfigurationされる。

@AspectJサポート機能を有効にするため、AspectJのライブラリをクラスパスへ追加することでAutoConfigurationする。

上記対応により、クラスに@Aspectを付与するだけで対象クラスが自動的にSpring に検出され、Spring AOPの構成として使用できるようになる。

詳細は[SpringのAspectJのサポートについてのドキュメント](https://docs.spring.io/spring-framework/reference/core/aop/ataspectj/at-aspectj.html)、および[Spring BootのAOPについてのドキュメント](https://docs.spring.io/spring-boot/reference/features/aop.html)を参照。

## 機能詳細

### API仕様

Spring AOPのAPI仕様に準ずる。

### プロパティ／環境変数

なし。

### 新規にアスペクトを作成する際の注意点

原則、ソフトウェアフレームワーク側で使用する機能である。

各々が自由に部品を作成すると部品の管理が煩雑になるため、業務開発者が独自のアスペクトを作成する場合は、AP基盤チームに相談すること。

## 利用例

### Aspectの実装

@Aspectアノテーションを付与することでAOPのクラスとして認識される。

なお、SpringのDIコンテナへの登録を行うため、@Componentの指定または@Bean等でのBean定義を忘れないこと。

| @Aspect<br>@Component<br>public class PropertyChangeTracker {<br>private Logger logger = Logger.getLogger(getClass());<br>@Before("execution(void set*(*))”)<br>public void trackChange() {<br>logger.info(“Property about to change…”);<br>}<br>} |
| --- |

### Pointcutの定義

#### 定義例

Pointcutの定義内容により、AOPの処理を組み込む対象を指定することができる。

以下の例では、@within式を使って、@RestControlerアノテーションが指定されたクラスのすべてのメソッドをAOPの対象とすることができる。

```
@Around("@within(org.springframework.stereotype.RestController)")
```

#### Pointcut式の作成

Pointcut式の定義方法の詳細は、[Spring AOPのガイドブック](https://spring.pleiades.io/spring-framework/reference/core/aop/ataspectj/pointcuts.html)を参照すること。

前述の@within式以外にも、例えば、executionを使うことで、クラスや指示子の後のカッコ内の表現によってどのメソッドを対象とするかを表現する。

式を記述する際には、任意の文字列を表す「\*」などの正規表現を使用することが可能である。

（executionの例）

```
execution(* rewards.restaurant.*Service.find*(..))
```

パラメータ

メソッド

クラス

パッケージ

戻り値

指示子

#### 式の例（execution）-　メソッド

| 記載例 | 対象となるメソッド |
| --- | --- |
| execution(void send*(String)) | 戻り値：void<br>メソッド：sendから始まっている<br>引数：Stringの引数が一つ |
| execution(*send(*)) | メソッド：sendで終わっている<br>引数： 任意の引数が一つ |
| execution(*send(int,..)) | メソッド：sendで終わっている<br>引数： 一つ目の引数がint、二つ目以降の引数は任意(※)<br>”..”が指定された場合、引数が0個または一つ以上の引数（型を問わない）があるメソッドを対象とする。 |
| execution(<br>void example.MessageServiceImpl.*(..)) | 戻り値：void<br>パッケージ：example<br>クラス：MessageServiceImpl<br>メソッドおよび引数：すべて |
| execution(<br>void example.MessageService+.send(*)) | 戻り値：void<br>パッケージ：example. MessageService<br>クラス：example. MessageServiceおよびexample. MessageServiceを継承したサブクラス<br>メソッド：send |

#### 式の例（execution）-　タイプ

パッケージ、クラス、メソッド名を総称してタイプと表現する。

| 記載例 | 対象となるメソッド |
| --- | --- |
| execution(* rewards.*.restaurant.*.*(..)) | パッケージ：rewardsとrestaurantの間に一つのディレクトリがある<br>クラス：restaurant配下の任意のクラス<br>メソッド：任意 |
| execution(* rewards..restaurant.*.*(..)) | パッケージ：rewardsとrestaurantの間に複数のディレクトリがある<br>クラス：restaurant配下の任意のクラス<br>メソッド：任意 |
| execution(*..restaurant.*.*(..)) | パッケージ：任意のディレクトリは以下にあるrestaurant<br>クラス：restaurant配下の任意のクラス<br>メソッド：任意 |

### Adviceの実装

AdviceはPointcutの定義で示された対象(ターゲット)に実際に組み込む処理である。@Aspectを付与したクラス内のメソッドに、各アノテーションを付与することでAdviceとして実行できる。

以降にAdviceに付与するアノテーションを記述する。

#### @Before

ターゲットの処理の前に実行される。Advice内で例外がthrowされた場合、ターゲットは呼び出されない。

- 例

```
すべてのsetterメソッドの呼び出しを追跡
```

| @Aspect<br>public class PropertyChangeTracker {<br>private Logger logger = Logger.getLogger(getClass());<br>@Before(“execution(void set*(*))”)<br>public void trackChange() {<br>logger.info(“Property about to change…”);<br>}<br>} |
| --- |

#### @AfterReturning

ターゲットの処理が正常終了した場合のみ実行される。returningパラメータにターゲットの戻り値が格納され、Adviceで使用可能になる。

- 例

```
Serviceパッケージの中で、Rewardオブジェクトを返す全ての操作を監査
```

```
@AfterReturning(value=“execution(* service..*.*(..))”,
                returning=“reward”)
public void audit(JoinPoint jp, Reward reward) {
  auditService.logEvent(jp.getSignature() +
   “ returns the following reward object :”+ reward.toString() );
}
```

#### @AfterThrowing

ターゲットの処理中に、例外が発生した場合にのみ実行される。throwingパラメータにターゲットからthrowされた例外が格納され、Adviceで使用可能になる。

@AfterThrowingで例外を検知しても、ターゲットで発生した例外は停止しない。また、Advice内で別の例外が発生する可能性はある。

- 例

```
Repositoryパッケージの中の操作がDataAccessExceptionをthrowすれば起動
```

```
@AfterThrowing(value=“execution(* *..Repository.*(..))”, throwing=“e”)
public void report(JoinPoint jp, DataAccessException e) {
  mailService.emailFailure(“Exception in repository”, jp, e);
  throw new RewardsException(e);
}
```

#### @After

ターゲットの処理結果にかかわらず、必ず実行される。

- 例

```
全てのアップデートメソッドの呼び出しを追跡
```

| @Aspect<br>public class PropertyChangeTracker {<br>private Logger logger = Logger.getLogger(getClass());<br>@After(“execution(void update*(..))”)<br>public void trackUpdate() {<br>logger.info(“An update has been attempted …”);<br>} |
| --- |

#### @Around

ターゲットの処理が呼ばれたときに実行されるが、前処理と後処理を自由に記述できる。Adviceの引数にProceedingJoinPointオブジェクトを指定し、そのオブジェクトがproceed()メソッドを実行することでターゲットの処理を実行する。すなわち、その前後に任意の処理を記述することが可能となる。

- 例

```
キャッシュ可能なサービスによって返されたキャッシュ値
```

| @Around(“execution(@example.Cacheable * rewards.service..*.*(..))”)<br>public Object cache(ProceedingJoinPoint point) throws Throwable {<br>Object value = cacheStore.get(cacheKey(point));<br>value = point.proceed();<br>cacheStore.put(cacheKey(point), value);<br>}<br>return value;<br>} |
| --- |

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

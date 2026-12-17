# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_08：トランザクション管理）

## 機能概要

### 概要

RDBのトランザクションの整合性を確保する機能を提供する。

### API一覧

業務開発者の実装負担を軽減するよう、Spring Frameworkのトランザクション管理機能を利用し自動でトランザクション管理する。独自のAPI提供は行わない。\
詳細は[Spring Frameworkのトランザクション管理のドキュメント](https://docs.spring.io/spring-framework/reference/data-access/transaction.html)を参照すること。

- オンライン処理のトランザクション管理
  - 原則、「1オンライン処理を1トランザクション」として設計することから、宣言的にトランザクションを定義するAPIを利用する。
  - Spring-Txのアノテーション（@Transactional）を使用し、該当のオンライン処理のビジネスロジックのコンポーネント（通常、Service）に付与することで、Spring Framework の AOP機能の仕組みによりトランザクション管理される。
  - この場合、オンライン処理の実行に成功するとコミット、エラーが発生するとロールバックが、自動で実施される。

- ジョブのトランザクション管理
  - ディレードの非同期側処理や純バッチにおいて、原則、「1ジョブを1トランザクション」として設計することから、ジョブの実行管理を考慮したトランザクション管理を行う必要がある。
  - 「FW_J_BACKEND_03 バッチAP実行制御（EventBridge Scheduler）」を実現するSpring Batch のトランザクション管理機能を利用することで、自動でトランザクション管理される。
  - 通常は、ジョブの処理内容を手続き的に自由に記述する処理モデルである「タスクレット」モデルによる「1ジョブに1ステップ」での実装を想定しており、この方式であればジョブ単位でトランザクション管理が行われる。
  - なお、ジョブ再実行の際、エラー発生した地点から再開始（リスタート）するための、より複雑な実装方式として、ファイルやDBや一定件数のデータごとにまとめて入力/加工/出力する処理モデルとして「チャンク」モデルがあるが、この場合は、一定件数（チャンクサイズ）単位で中間コミットし、自動トランザクション管理される。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| Spring Framework<br>（spring-tx） | Spring Frameworkの標準機能を用いて、トランザクション管理を実現する。 |
| Spring Batch | バッチのジョブ管理に応じたトランザクション管理を実現する。 |

### コンポーネント構成

Spring Framework、Spring BatchのAPI仕様に準ずる。

### 実現方式

なし

## 機能詳細

### API仕様

#### オンライン処理のトランザクション管理

##### @Transactionalアノテーション

クラスやメソッドに@Transactionalのアノテーションを付与することでトランザクションを管理する方法である。トランザクションの開始、コミット、ロールバックを自動で行う。トランザクションの制御コードがソースコード内に入りこむことがないため、この管理方法が推奨されている。\
デフォルトでは、非検査例外（RuntimeException及びそのサブクラス）が発生した場合はロールバックされるが、検査例外（Exception及びそのサブクラスでRuntimeExceptionのサブクラスではないもの）が発生した場合はロールバックされずコミットされる。\
なお、「FW_J_BACKEND_06 集約例外ハンドリング」では、業務開発者が利用する業務エラー、システムエラーのための例外は、非検査例外で定義するため、業務開発者が考慮する必要はない。

##### @Transactionalアノテーションで指定可能なプロパティ

Transactionalアノテーションで指定可能なプロパティを下表に示す。

詳細は、[Spring Frameworkのドキュメント](https://docs.spring.io/spring-framework/reference/data-access/transaction/declarative/annotations.html#transaction-declarative-attransactional-settings)を参照のこと。

| プロパティ | 型 | 定義 |
| --- | --- | --- |
| value | String | 1つのアプリケーションで複数のトランザクションマネージャを利用する場合に、トランザクションマネージャのBean名を指定する。<br>Spring Bootの自動構成で1つのTransactionManagerのみが存在する場合は指定不要。 |
| propagation | Enum: Propagation | どのような場合にトランザクションを開始するか等のトランザクション伝搬の属性を指定する。 |
| isolation | Enum: Isolation | トランザクションの分離レベルを指定する。デフォルトはDEFAULTレベル。 |
| readOnly | boolean | 読み取り専用かどうかを指定する。デフォルトはfalse。 |
| timeout | int<br>(in seconds granularity) | そのトランザクションがタイムアウトする時間を指定する(秒指定)。デフォルトは利用しているトランザクション管理システムのタイムアウトを利用する。 |
| rollbackFor | Class&lt;? extends Throwable&gt;[] | 検査例外が発生した際もロールバックしたい場合に指定する。 |
| rollbackForClassName | String[] | rollbackForと同じ、違いは例外クラス名また例外クラス名の配列を指定する。 |
| noRollbackFor | Class&lt;? extends Throwable&gt;[] | ロールバックしたくない場合に指定する。 |
| noRollbackForClassName | String[] | noRollbackForと同じ、違いは例外クラス名また例外クラス名の配列を指定する。 |

上記のプロパティについて、代表的な設定方法を示す。

##### value

```Java
// 利用したいトランザクションマネージャの名前を指定する
@Transactional("order")
```

##### propagation

```Java
// トランザクションが開始されていなければ新規に開始し、すでに開始されていればそのトランザクションをそのまま利用する
@Transactional(propagation=Propagation.REQUIRED)
```

###### propagationのその他の設定値

| プロパティ | 定義 |
| --- | --- |
| MANDATORY | トランザクションが開始されていなければ例外を発生させる。 |
| NESTED | トランザクションが存在する場合はネストしたトランザクションを開始し、他のPROPAGATION_REQUIREDのように振る舞う。 |
| NEVER | トランザクションが開始されていれば例外を発生させる。 |
| NOT_SUPPORTED | トランザクションが存在する場合は中断し、トランザクションを利用しない。 |
| REQUIRED | トランザクションが開始されていなければ新規に開始し、すでに開始されていればそのトランザクションをそのまま利用する。 |
| REQUIRES_NEW | 常に新しいトランザクションを開始する。トランザクションが存在する場合は中断して新しいトランザクションを開始する。 |
| SUPPORTS | トランザクションが開始されていればそれを利用。開始されていなければトランザクションを利用しない。 |

##### isolation

```Java
// ダーティーリード・ファジーリードは発生しないが、ファントムリードは発生する可能性がある
@Transactional(isolation=Isolation.REPEATABLE_READ)
```

###### isolationのその他の設定値

下表のDEFAULT行からSERIALIABLE行に向かうほど、分離レベルが高くなる。

| プロパティ | 定義 |
| --- | --- |
| DEFAULT | 利用するデータストアのデフォルト分離レベルを利用する。 |
| READ_UNCOMMITTED | ダーティーリード・ファジーリード・ファントムリードが発生する可能性がある。 |
| READ_COMMITTED | ダーティーリードは発生しないが、ファジーリード・ファントムリードは発生する可能性がある。 |
| REPEATABLE_READ | ダーティーリード・ファジーリードは発生しないが、ファントムリードは発生する可能性がある。 |
| SERIALIZABLE | ダーティーリード・ファジーリード・ファントムリードは発生する可能性がない。 |

##### readOnly

```Java
// 読み取り専用トランザクション
@Transactional(readOnly = true)
```

readOnly=trueを設定した場合は、自動でリードレプリカのDBへ接続を行う。\
詳細はFW_J_BACKEND_13_DBアクセス制御(RDB)を参照すること。

##### timeout

```Java
// 10秒でタイムアウト
@Transactional(timeout = 10)
```

##### rollbackFor

本プロパティは原則使用しない。検査例外が発生した場合も、本プロパティを指定せず、例外を非検査例外（RuntimeException）として扱うこと。\
本機能の方針では、業務エラー・システムエラーの例外は全て非検査例外で定義するため（「FW_J_BACKEND_06 集約例外ハンドリング」参照）、本プロパティは不要である。ロールバック規則を個々のメソッドに指定すると、規則が分散し挙動の把握が困難になる。\
検査例外を捕捉した場合は、非検査例外でラップして再スローする。非検査例外が発生すると、デフォルト設定で自動的にロールバックされる。

```Java
try {
    // 検査例外が発生する処理
} catch (IOException e) {
    // 非検査例外でラップして再スローすると、デフォルト設定でロールバックされる
    throw new SystemException(e); // 非検査例外（FW_J_BACKEND_06参照）
}
```

```Java
// 全ての例外が発生した場合、ロールバックさせる（原則使用しない）
@Transactional(rollbackFor=Exception.class)
```

##### rollbackForClassName

rollbackForと同様に原則使用しない。例外クラス名は文字列で指定するため、クラス名に誤りがあってもコンパイル時に検出されない。

```Java
// 全ての例外が発生した場合、ロールバックさせる（原則使用しない）
@Transactional(rollbackForClassName={"Exception"})
```

#### ジョブのトランザクション管理

「FW_J_BACKEND_03 バッチAP実行制御（EventBridge Scheduler）」を実現するSpring Batchのトランザクション管理機能を利用する。詳細は、「FW_J_BACKEND_03 バッチAP実行制御（EventBridge Scheduler）」のソフトウェアフレームワーク機能設計書を参照のこと。

「タスクレット」モデルの場合は、Job、Step、Tasklet等を定義すれば、「Step」の単位に自動でトランザクション管理される。通常、Stepに対してTaskletを実装するので、ジョブを実装するTaskletごとにトランザクションが分かれる。\
「チャンクモデル」の場合には、指定したChunkサイズごとにトランザクションが分割され中間コミットされる。

##### （参考）プログラミングによるマニュアルトランザクション

メソッド内でトランザクションの開始終了を手動で管理する方法である。\
ソースコード内にトランザクションの制御コードが入り込むため、可読性が下がり、制御誤りによるバグの原因になるため原則使用しない。ソフトウェアフレームワーク開発者が機能開発に必要な場合のみ使用する。

```Java
// プログラミングベースのイメージ
transactionManager.begin();
transactionManager.commit();
transactionManager.rollback();
```

### プロパティ／環境変数

本機能で使用するプロパティについては設定ファイル（application.yml）に設定する。\
Spring Bootを利用している場合、TransactionManagerが自動コンフィギュレーションされるが、デフォルトの設定ではコミットフェーズでエラーが発生した場合にロールバックが行われず、ごく稀に意図せずコミットされてしまう恐れがある。意図せぬコミットを防止するための設定項目を以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| spring.transaction.rollback-on-commit-failure | 〇 | true/false<br>※上記からtrueを設定する。 | false | コミットフェーズでエラー時にロールバックを行う。 |

## 利用例

### @Transactionalアノテーションの付与

@Transactionalアノテーションは、クラス、メソッドに付与する方法があり、いずれもpublicメソッドのみに適用される。public以外のメソッドにも付与できてコンパイルも通るが、実行時エラーにもならないので注意が必要である。\
クラスに付与する場合とメソッドに付与する場合の動きの違いについて後述する。\
以下のように、クラスにTransactionalアノテーションを付与することで、そのクラス内の全てのメソッドにトランザクション制御をかけることができる。

```Java
@Transactional
public class DefaultFooService implements FooService {

    @Transactional(readOnly = true)
    public Foo getFoo(String fooName) {
        // do something
    }

    public void updateFoo(Foo foo) {
        // do something
    }
}
```

クラスに対して記述した設定はメソッドで記述された設定で上書きされることに注意する必要がある。

上記の場合、getFooメソッドは@Transactional(readOnly = true)が適用される。（クラスに付与されている@Transactional(readOnly = true)の設定が上書きされる）

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

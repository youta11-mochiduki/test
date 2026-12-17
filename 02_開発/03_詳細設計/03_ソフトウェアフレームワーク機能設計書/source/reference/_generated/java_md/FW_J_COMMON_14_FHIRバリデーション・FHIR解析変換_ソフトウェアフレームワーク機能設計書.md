# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_14：FHIRバリデーション・FHIR解析変換）

## 機能概要

### 概要

FHIRの仕様に基づくデータの入力チェック（FHIRバリデーション）、データの解析、FHIR形式への変換といった機能を提供する。

### FHIRについて

[FHIR（Fast Healthcare Interoperability Resources）](https://hl7.org/fhir/R4/index.html)は、HL7が策定する医療情報のデータ連携を標準化するための国際規格である。

本システムでは、予診票や接種記録等の医療の文書情報をFHIR形式で規定する。

FHIRでは、FHIRリソースの標準仕様に対するデータ項目や、制約等のバリデーションルールが「プロファイル」に定義されている。

また、例えば国によって異なる医療情報のルールを差分定義できるようにするため、HL7 FHIRが規定するプロファイル（「ベースプロファイル」）を継承し差分定義することができる。差分定義されたものをdiff形式、親のプロファイルも全部含む定義がsnapshot形式と呼ばれる。

現在、日本版のFHIRは、ベースプロファイルをもとに「[日本医療情報学会FHIR日本実装検討WGのIGポータル](https://std.jpfhir.jp/)」にて、各文書情報のプロファイルを定義している。

予診票や接種記録等の医療の文書情報も同サイトから提供されることが想定される。

日本版のFHIRは、「ベースプロファイル」を継承し、各文書で共通の定義となる「JPCore」のプロファイルを定義し、その上に各文書の「文書情報プロファイル」が定義されるという３階層構造になっている。

このため、同ポータルサイトでは、各文書で共通の定義となるJPCoreやターミノロジーのプロファイルに関しても実装ガイドおよびnpmパッケージが提供されている。

なお、HL7 FHIRのモデルの最新バージョンはRelease5（R5）モデルだが、日本版は１つ古いバージョンのR4(v4.0.1)モデルを使っているので、注意が必要である。

### FHIRデータを取り扱うために必要な機能

業務APで当該医療情報を対して以下の実装を支援する機能を、ソフトウェアフレームワークで提供する必要がある。

- FHIRバリデーション

  - 該当の文書情報プロファイルに従って定義されたFHIRデータかを検証する。

  - プロファイルは、実装ガイド（IG: Implementation Guide）の一部として、[npmパッケージ形式](https://hl7.org/fhir/packages.html)のファイルで提供される。npmパッケージの形式のプロファイル情報を読みとり、プロファイル通りにデータが定義されているかを検証する。

- FHIRデータの解析

  - 通常、FHIRデータはJSONのフォーマットで記述されている。

  - 受領したFHIR形式のJSON文字列データ（またはストリームデータ）をパースし、FHIRのデータモデルに従って特定のデータ項目を抽出する。

- FHIRデータ変換

  - 本システムは、マイナポータルや自治体、医療機関の一部の端末からの入力等、外部システムから受領した非FHIR形式のデータをFHIR形式のデータに変換する処理が想定されている。

  - 非FHIR形式のデータを、FHIRのデータモデルにマッピングして、FHIR形式のJSON文字列データ（またはストリームデータ）として出力する。

### FHIRを扱うためのツール

FHIRの「F」はFast(to design and implement)の略であり、REST、JSON等、標準技術を採用することで既存ツールを使ってすぐに開発できるというのが、FHIRの特徴である。

代表的なOSSのツールが、HL7の[wiki(confluence)サイト](https://confluence.hl7.org/display/FHIR/Open+Source+Implementations)にも記載されている。

特にメジャーなツールは、以下の２つであり、本機能を理解する前提となるため紹介する。

- [HAPI FHIR](https://hapifhir.io/hapi-fhir/docs/)

  - Javaで作成されたOSSのFHIRを扱うライブラリである。

  - ミドルウェアとして「FHIRリポジトリサーバ」の機能も提供されているが、ベースの機能としてFHIRの解析、フォーマット（FHIR変換）、バリデーションのJavaのAPIが提供されており、これらの機能を使って、FHIR準拠のアプリケーションの開発が可能である。

  - HAPIのFHIRバリデーションは、技術的な問題（詳細は、「[2.3](#実現方式)[実現方式](#実現方式)」を参照のこと）があることが分かっており、本システムでは、FHIRの解析、フォーマットの機能の利用をスコープとしている。

- [HL7公式バリデータ](https://confluence.hl7.org/display/FHIR/Using+the+FHIR+Validator)

  - HL7公式のFHIRバリデーションツールである。日本医療情報学会FHIR日本実装検討WG（FHIRの有識者会）がプロファイルを策定する際にも使用されている。

  - このため、事実上、同WGのメンバーが規定するプロファイルが想定通りにFHIRバリデーションできるかといった、開発業者側でのFHIRバリデーションの実装時の相互運用の基準にもなっている。

  - 公式バリデータの利用方法はJavaコマンドによるプロセス実行方式のため、毎回、バリデーションの実行がJVMプロセス起動から始まるため数十秒近く処理にかかる。このため、APでのFHIRバリデーションの実装にはそのまま使えない。

  - 前述のHAPIのFHIRバリデーションの問題から、公式バリデータと同じ挙動を示すFHIRバリデーションの実装提供する必要がある。

  - 公式バリデータはAPI公開されてはいないが、公式バリデータの元になっている[HL7 FHIR Core Artifact（「コアライブラリ」とも呼ぶ）](https://github.com/hapifhir/org.hl7.fhir.core)のクラスを直接呼ぶラッパーを実装することで、APと同一プロセスの呼び出しが可能であり、前述の性能面での問題を解消する実装ができることがすでに検証できている。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

- FHIRバリデーション

FHIRバリデーションは、HL7公式バリデータの元になっている[HL7 FHIR Core Artifact（コアライブラリ）](https://github.com/hapifhir/org.hl7.fhir.core)をもとに実現するため実装技術を隠蔽した独自の汎用APIを提供する。

| 表.API一覧 | 表.API一覧 | 表.API一覧 |
| --- | --- | --- |
| API名（論理） | API名（物理） | 説明 |
| FHIRバリデータ初期化 | FhirCoreValidator(String[] args)コンストラクタ | FHIR Validatorの実行オプションを指定し、バリデータのインスタンスを生成する。 |
| FHIRバリデーション実行 | FhirCoreValidator.validate(String json)メソッド | Json形式のFHIRデータをFHIRバリデーションする。 |
| FHIRバリデーション実行 | FhirCoreValidator.validate(FhirFormat format, InputStream inputStream)メソッド | 指定のデータ形式のFHIRデータをFHIRバリデーションする。 |
| <del>初期化タスク実行</del><br>【削除予定】 | <del>ParallelInitializationManager.executeInitializationTask(String taskName, Runnable task)メソッド</del> | 初期化タスクを並列処理で実行する |
| <del>初期化処理同期処理</del><br>【削除予定】 | <del>ParallelInitializationSynchronizerコンストラクタ</del> | 並列実行される初期化プロセスを同期する。 |

- FHIRデータの解析・変換

FHIRデータの解析、変換については、HAPI FHIRの標準機能を利用するため、独自のAPIを実装しない。

APIの詳細は、[HAPI FHIRの公式ドキュメント](https://hapifhir.io/hapi-fhir/docs/model/parsers.html)を参照すること。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

HAPI FHIRのライブラリの詳細については[公式ドキュメント](https://hapifhir.io/hapi-fhir/docs/)を参考すること。

| ライブラリ名 | 説明 |
| --- | --- |
| HL7 FHIR Core Artifact（org.hl7.fhir） | HL7公式バリデータを含む、FHIRの仕様のためのユーティリティ機能を提供するライブラリ。コアライブラリとも呼ばれる。 |
| HAPI FHIR<br>ca.uhn.fhir | Javaで作成されたOSSのFHIRを扱うライブラリである。提供するライブラリ。本システムでは、標準機能であるFHIRデータの解析・変換機能を利用する。 |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

なお、HAPIのコンポーネント構成についてはHAPIの仕様に準ずる。

- コンポーネント図

  【並列初期化に関するコンポーネントを図より削除予定】

  ![](images/FW_J_COMMON_14/image1.png)

<!-- -->

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| jp.or.kkh.yysk.fw.common.fhirvalidation.validator | FhirCoreValidator | バリデーションエンジンの設定と初期化を行い、バリデーションを実行する |
| jp.or.kkh.yysk.fw.common.fhirvalidation.validator | FreezedSimpleWorkerContext | キャッシュ化や特定メソッドの利用を禁止し、性能改善する |
| jp.or.kkh.yysk.fw.common.fhirvalidation.validator | ValidationResult | バリデーションの結果と、メッセージのリストを保持する |
| <del>jp.or.kkh.yysk.fw.common.fhirvalidation.initilaization</del><br>【削除予定】 | ParallelInitializationManager | 初期化タスクを並列に実行する |
| <del>jp.or.kkh.yysk.fw.common.fhirvalidation.initilaization</del><br>【削除予定】 | ParallelInitializationSynchronizer | 初期化タスクの実行時に各種データを取得しログとして出力する |
| org.hl7.fhir.validation.cli.services | StandAloneValidatorFetcherUtils | 本番環境等でのNW閉域状態では外部から、仮想的なURI<br><a href="http://hl7.org/fhir/mappingspaces.json">http://hl7.org/fhir/mappingspaces.json</a>（※)を取得できないことから、マッピングURIのリスト（mappingUris）をフェッチャーに追加する。なお、mappingUrisがパッケージスコープであることから、FHIRのパッケージと同じパッケージで定義している。 |
| HAPI | - | FHIRデータの解析、変換を行うライブラリ。FHIRバリデーション機能も具備するが本機能では使用しない。 |

（※）実際にjsonファイルが存在するURLではなく、仮想的なURI。

### 実現方式

#### FHIRCoreValidator

HAPIによるFHIRバリデーションは、過去のFHIRを用いた医療系システムでの開発実績において、機能面や性能面で、技術的な問題が存在していることが分かっている。

- 機能面（FHIRプロファイルの相互運用性）の問題

  - 過去のFHIRを用いた医療系システムでの開発途中で、策定したある文書プロファイルに対して、HL7公式バリデータだとできるFHIRバリデーションのチェックが一部できず問題になったことがあった。

  - 原因の１つとして、日本医療情報学会FHIR日本実装検討WGが策定したときに確認に使用している公式バリデータのバージョン（コアライブラリのバージョンと同義）と、HAPIが依存するコアライブラリのバージョンに差異があり、HAPIが依存するコアライブラリのバージョンが古かったため、不具合が解消されていないかったことが挙げられた。

  - HAPIは、HL7 FHIR Core Artifacts（コアライブラリ）の特定のバージョンに依存しているが、依存するコアライブラリのバージョン、日本医療情報学会FHIR日本実装検討WG（FHIRの有識者会）がプロファイルを策定する際にも使用している「HL7公式バリデータ」のバージョンと異なる。

  - HAPIが依存するコアライブラリのバージョンは、HAPIのバージョンアップをしても中長期で固定化されている傾向があり、コアライブラリのバージョンも上がるとは限らない。このため、HAPIのコアライブラリのバージョンアップ対応を待たないと、ある文書プロファイルに対するFHIRバリデーションのルールが一部実現できないというケースが発生した。

- 機能面（マルチスレッド化での動作）の問題

  - 過去のFHIRを用いた医療系システムでの開発途中でHAPIのバージョンアップをしたところ、HAPIによるFHIRバリデーションに関して、複数リクエストを同時処理する（つまり、マルチスレッドでの処理）ケースで、同じFHIRデータに対して異なる結果が返却されるといった誤動作の問題発生したことがあった。

- 性能面での問題

  - 本システムも同様であるが、過去FHIRを利用した医療系システムでも、医療機関の運用に影響しないよう、レスポンスタイム要件が厳しかった。

  - FHIRバリデーションが、プロファイルの記載ルールをもとに、データをチェックするため、一般的に処理時間がかかることが分かっているため、オンラインリアルタイムでの処理を実現するには、できるだけ処理時間を削減するための工夫が必要となり、暖気運転などの十分な性能対策を実施していた。それでも、性能要件を満たせないといった事象に陥った。

  - 現状のHAPIのFHIRバリデーション機能内部実装を解析したところ、FHIRのR5モデルのデータモデルを基本とした実装となっており、以前のバージョンでも動作するよう下位互換性を担保した機能となっている。

  - 日本の医療情報のようにFHIRのR4モデルを採用している場合は、下位互換性の担保はメリットではあるが、HAPIを使用したバリデーション処理では、プロファイルの定義情報を扱う際にR4からR5のデータモデルへの変換・コピーの処理が都度実行されることが確認されている。このため、複雑、大きなサイズでのプロファイルや、検証対象のFHIRデータを扱った場合に、この変換・コピー処理の回数が多くなりボトルネックとして許容できないことがある。

上記の機能面の問題の解決策として、「HL7公式バリデータ」を使う案があるが、公式バリデータの利用方法はJavaコマンドによるプロセス実行方式のため、毎回、バリデーションの実行がJVMプロセス起動から始まるため数十秒近く処理にかかる。このため、公式バリデータの場合でも特有の性能面での課題があり、APでのFHIRバリデーションの実装にはそのまま使えない。

性能面での課題を解決するため、公式バリデータはAPI公開されてはいないが、公式バリデータの元になっているHL7 FHIR Core Artifact（「コアライブラリ」とも呼ぶ）のクラスを直接呼ぶラッパーを実装することで、APと同一プロセスの呼び出しが可能であり、前述のHAPIの性能面での問題も解消する実装ができることがすでに検証できている。

FhirCoreValidatorクラスは、この課題に対応した、HL7 FHIR Core Artifactのバリデーション機能を呼び出すためのラッパークラスである。

なお、FhirCoreValidatorは、複数リクエストを同時処理できるように、スレッドセーフな設計とする。

コアライブラリ自体は公開されるAPIではなくライブラリ側の仕様として保証されるものではないため、FhrCoreValidatorクラスが内部保持するオブジェクトのスレッドセーフ性に配慮し（例えば、コアバリデータのValidationEngineクラスはスレッドセーフじゃないため、メソッド呼び出しごとに毎回newしてローカル変数で扱う等）実装する。

#### ~~並列初期化マネージャ【廃止】~~

【並列初期化時の削除予定】

初期化を並列処理することで発生するバグ

（<https://github.com/hapifhir/org.hl7.fhir.core/issues/1641>）があり、FHIRのコアライブラリのバージョンを6.3.27以降に上げること解消されることが想定されるが、FHIRバリデーション仕様の互換性が担保できない恐れがあるため、並列初期化は廃止予定。

~~複数の文書のプロファイルに関して初期化処理自体に時間がかかり、APが起動せず、ロードバランサ（ELB）、コンテナオートスケーラ（ECS）からのコンテナへのヘルスチェックに失敗し、コンテナがドレインされ再起動することを繰り返し、いつまでもAPが起動しないといった事象が発生しうる。~~

~~このため、初期化処理をマルチスレッドで並列実行するため補助機能も提供する。~~

##### ~~ParallelInitializationManagerクラス~~

~~ParallelInitializationManagerクラスは初期化タスクの並列実行を管理することを目的としている。application.ymlで設定されたスレッド数に基づきスレッドプール数を決定し、executorを初期化する。タスク実行時はexecutorにタスクを追加して追跡することができる。また、実行タスクの統計的な情報を取得するメソッドも提供している。~~

1.  ~~スレッドプール作成~~

    - ~~AP起動時、スレッドプール（Executor）を、設定した並列数（yysk.fhir.biz.parallel.init-countプロパティ）の分、スレッド数で作成する。~~

2.  ~~並列初期化実行~~

    - ~~業務APのBean定義で指定されたFHIRプロファイルの初期化処理のタスクを、スレッドプールにあるスレッドを使用して非同期で並列実行する~~

3.  ~~シャットダウン~~

    - ~~AP終了時、Executorをシャットダウンし、リソースを開放する。~~

##### ~~ParallelInitializationSynchronizerクラス~~

~~ParallelInitializationSynchronizerクラスは並列実行が必要なコンポーネントの初期化プロセスを同期する。前述のParallelInitializationManagerクラスによって管理される全ての初期化タスクが完了するまで待機し、統計的な情報をログとして出力する役割を持つ。~~

1.  ~~初期化処理の並列実行完了の待機~~

    - ~~並列実行されるすべての初期化タスクが完了するまで待機する。~~

      - ~~ParallelInitializationManager.waitCompleted()メソッドを実行~~

      - ~~設定したタイムアウト値（yysk.fhir.biz.parallel.init-timeoutプロパティ）を超えると、未完了のタスクがあっても、2へ進む。~~

2.  ~~初期化処理の終了~~

    - ~~設定したタイムアウト値~~~~初期化処理の終了し、各種統計情報※をログ出力する~~

~~※経過時間、タスク数、平均経過時間、失敗したタスク数、未完了のタスク数、最短タスク、最長タスク~~

- ~~初期化に成功した場合は、引き続き、APの初期化処理を進める。~~

- ~~失敗したタスクがあった場合には、IllegalStateExceptionがスローされ、APの起動を中断し、エラー終了する。~~

#### FHIRを扱うためのAPのシステム構成

HAPIと、FHIRCoreValidtorを使ったアプリケーションは、Javaの仕組み上、１つにできないため、注意が必要である。

FHIRデータの解析・変換については業務アプリケーション内から直接HAPIライブラリのメソッドを呼び出す形となる。

HAPIは、HL7 FHIR Core Artifacts（コアライブラリ）の特定のバージョンに依存しているが、FHIRバリデーションに使用するコアライブラリバージョン、つまり、日本医療情報学会FHIR日本実装検討WGが策定したときに確認に使用している公式バリデータのバージョンと異なる。

このため、データの解析・変換処理を実現するAPと、FHIRバリデーションを実現するAPを１つのAPにしてしまうと、Javaの実装上の問題からコアライブラリの複数バージョンの共存ができないため、1つのアプリにすることができない。

このため、HAPIを使ってータの解析・変換処理する業務APと、コアライブラリを使ってFHIRバリデーションを実現する業務APは別のサーバーで起動し、

FHIRバリデーションチェックをWebサービス化し、REST APIによるリクエスト呼び出しで利用できるシステム構成とする。

FHIRバリデーションを利用する業務APは、HTTPクライアントから呼び出しを実行し、FHIRデータのバリデーションチェック結果に基づくメッセージを返却する。

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### FHIRバリデーション

##### FhirCoreValidatorクラス

FHIRのバリデーションは、コアライブラリを用いたFhirCoreValidatorクラスを利用する。

なお、FhirCoreValidatorクラスは、スレッドセーフで動作する。

FhirCoreValidatorクラスで提供するメソッドの一覧を以下に示す。\
また、メソッドの詳細について本項以降で示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| コンストラクタ | FHIR Validatorの実行オプションを指定し、バリデータのインスタンスを生成する | I | バリデータのコマンドオプション | args | String[] |
| コンストラクタ | FHIR Validatorの実行オプションを指定し、バリデータのインスタンスを生成する | O | FhirCoreValidator | - | - |
| validate | JSON形式のFHIRデータ文字列をバリデーションする | I | 検証対象の文字列 | json | String |
| validate | JSON形式のFHIRデータ文字列をバリデーションする | O | 検証結果 | - | ValidationResult |
| validate | 指定の形式のFHIRデータをバリデーションする | I | 検証対象のデータ形式（JSON、XML） | format | FhirFormat |
| validate | 指定の形式のFHIRデータをバリデーションする | I | 検証対象データ | inputStream | InputStream |
| validate | 指定の形式のFHIRデータをバリデーションする | O | 検証結果 | - | ValidationResult |

###### FhirCoreValidator(String\[\] args)コンストラクタ

####### 事前条件

FHIRのプロファイルのnpmパッケージの配備が必要となるため、「[3.3.1](#fhirのプロファイルのパッケージの扱い) [FHIRのプロファイルのパッケージの扱い](#fhirのプロファイルのパッケージの扱い)」を参照のこと。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| バリデータのコマンドオプション | args | String\[\] | 指定可能なオプションについては後述 |

バリデータのオプションは、HL7 公式バリデータのコマンドオプションとして指定できるものを文字列配列で列挙する。オプションの詳細は、「[HL7公式バリデータのドキュメント](https://confluence.hl7.org/spaces/FHIR/pages/35718580/Using+the+FHIR+Validator)」を参照のこと。

以下に、代表的なオプションを示す。

| 表.代表的なオプション（1/2） | 表.代表的なオプション（1/2） | 表.代表的なオプション（1/2） | 表.代表的なオプション（1/2） |
| --- | --- | --- | --- |
| オプション | 設定値 | デフォルト値 | 備考 |
| version | FHIRの仕様のバージョン | 4.0.1 | 日本はR4なので、「4.0.1」 |
| language | バリデータがメッセージ等で使用する言語 | 英語 + 指定されたロケール | 日本は”ja” |
| want-invariants-in-messages | メッセージに不変条件のFHIRパスを含める | - | - |
| no-extensible-binding-warnings | バリデータが拡張バインディングの一部ではないコードに遭遇すると、コードを確認するよう提案する警告を追加する | - | - |
| display-issues-are-warnings | バリデータが、表示値がコードシステムで定義された表示と一致しないコーディングまたは CodeableConceptに遭遇した場合、エラーとして扱う | - | - |
| level | バリデーションメッセージのレベルを指定<br>・hints…全てのhint、warning、errorを報告<br>・warnings…warning、errorのみを報告<br>・errors…errorのみを報告 | hints | ソースコード |
| tx | デフォルトとは別のターミノロジサーバを指定。<br>使用しない場合は「n/a」を指定。 | tx.fhir.org | 本システムでは通常「n/a」 |

| 表.代表的なオプション（2/2） | 表.代表的なオプション（2/2） | 表.代表的なオプション（2/2） | 表.代表的なオプション（2/2） |
| --- | --- | --- | --- |
| オプション | 設定値 | デフォルト値 | 備考 |
| ig<br>※複数指定可能 | 参照する実装ガイドを指定 | - | 拡張プロファイルのnpmパッケージ等を指定 |
| questionnaire | 質問とその回答に使われるFHIRのリソース「QuetionnaireResponse」のバリデーションに対する固有のオプションとして、「QuetionnaireResponse」が参照する元の「Questionarie」の質問の定義にあっているかをチェックする。<br>・none…チェックしない<br>・check…questionnaireの定義がある場合にチェックする（なくても正常終了）<br>・required…questionnaireの定義を必ずチェックする<br>（ない場合はエラー） | check | - |

####### 出力情報

| 論理項目名        | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| FhirCoreValidator | \-         | \-       | \-   |

####### 処理ロジック

なし。

####### 例外

なし。

###### FhirCoreValidator.validate(String json)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考                 |
| --- | --- | --- | --- |
| FHIRデータ | json       | String   | Json形式のFHIRデータ |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| バリデーション結果 | - | ValidationResult | jp.or.kkh.yysk.fw.common.fhirvalidation.validator.ValidationResult<br>以下のfield値を持つ<br>・バリデーション結果(T/F)<br>・バリデータの返すメッセージのリスト |

####### 処理ロジック

- FHIRデータをバイトデータに変換。Json形式を指定し、③validateメソッドを呼び出す。

  - 後続処理は③を参照

####### 例外

なし。

###### FhirCoreValidator.validate(FhirFormat format, InputStream inputStream)メソッド

####### 事前条件

なし。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| フォーマット | format | FhirFormat | org.hl7.fhir.r5.elementmodel.<br>Manager.FhirFormat |
| FHIRデータ | inputStream | InputStream |  |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| バリデーション結果 | - | ValidationResult | Jp.or.kkh.yysk.fw.common.fhirvalidation.<br>validator.ValidationResult<br>以下のfield値を持つ<br>・バリデーション結果(T/F)<br>・バリデータの返すメッセージのリスト |

####### 処理ロジック

- InstanceValidatorの生成

- バリデーション処理を呼び出し、結果をメッセージのリストとして取得

- メッセージリストからvalidationResultを生成し返却

  - IssueServerityがERROR、またはFATALのメッセージが含まれる場合はバリデーションエラーとして、バリデーション結果をfalseとする。

※IssueServerityはFATAL, ERROR, WARNING, INFORMATIONの4種がある。

####### 例外

- IllegalStateException

  - コアバリデータで例外が発生した場合。

##### ParallelInitializationManagerクラス

複数の文書のプロファイルに関して初期化処理自体に時間がかかる場合に、業務開発者は、ParallelInitializationManagerクラスで提供する以下のメソッドを利用することでタスクの並列実行を管理し初期化処理を実行することができる。

ParallelInitializationManagerクラスで提供するメソッドの一覧を以下に示す。

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| executeInitializationTask | 初期化タスクを実行するメソッド | I | タスク名 | taskName | String |
| executeInitializationTask | 初期化タスクを実行するメソッド | I | 実行するタスク | task | Runnable |
| executeInitializationTask | 初期化タスクを実行するメソッド | O | - | - | - |

###### ParallelInitializationManager.executeInitializationTask(String taskName, Runnable task)メソッド

####### 事前条件

- 当該クラスのインスタンスの初期化がされてスレッドプールが生成されていること。

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| タスク名   | taskName   | String   | \-   |
| 実行タスク | task       | Runnable | \-   |

####### 出力情報

なし。

####### 処理ロジック

- 入力で指定された実行タスクを、スレッドプールにあるスレッドで非同期実行する。

####### 例外

IllegalStateException

- 当該インスタンスが初期化されていない、またはシャットダウンされている場合。

##### ParallelInitializationSynchronizerクラス

ParallelInitializationManagerで並列実行される初期化プロセスを同期するためのクラスである。

業務開発者は、当該クラスのSpringのBean定義をすることで、初期化処理の並列が同期処理される。

###### コンストラクタ

####### 事前条件

なし。

####### 入力情報

| 論理項目名         | 物理項目名            | データ型                      | 備考 |
| --- | --- | --- | --- |
| 並列初期化実行管理 | initializationManager | ParallelInitializationManager | \-   |

####### 出力情報

なし。

####### 処理ロジック

なし。

####### 例外

なし

#### HAPIによるデータ解析・変換

FHIRデータの解析、変換のAPIについては、HAPIのIParserインタフェースを使用する。APIの詳細は、[HAPI FHIRの公式ドキュメント](https://hapifhir.io/hapi-fhir/docs/model/parsers.html)を参照すること。

なお、FhirContextは[Javadoc](https://hapifhir.io/hapi-fhir/apidocs/hapi-fhir-base/ca/uhn/fhir/context/FhirContext.html)にスレッドセーフであるが、IParserは[Javadoc](https://hapifhir.io/hapi-fhir/apidocs/hapi-fhir-base/ca/uhn/fhir/parser/IParser.html)にスレッドセーフでないとの記載があるので、注意すること。SpringのBean定義では、シングルトンインスタンスとして管理してはいけない。FhirContextはBean管理しておき、呼び出す時にFhirContextから毎回新しいParserインタタンスを作成するか、スレッドローカル等でスレッド毎にインスタンス管理するようにする。

### プロパティ／環境変数

【並列初期化のプロパティは削除予定】

~~本機能で使用するプロパティについてはプロパティ（application.ymlやSSMパラメータストア）に設定する。設定項目を以下に示す。~~

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| ~~yysk.fhir.biz.parallel.init-count~~ | ~~〇~~ | ~~初期化処理並列数~~ | ~~-~~ | ~~-~~ |
| ~~yysk.fhir.biz.parallel.init-timeout~~ | ~~〇~~ | ~~初期化処理並列実行のタイムアウト(ミリ秒)~~ | ~~-~~ | ~~-~~ |

~~application.ymlでの設定例を以下に示す。~~

```
yysk:
  fhir:
    biz:
      parallel:
        init-count: 3
        init-timeout: 60000
```

### 注意事項

#### FHIRのプロファイルのパッケージの扱い

- HL7 FHIRベースプロファイルの扱い

- FHIRバリデーションを実行する際、デフォルトでは、APの初回起動時のみ、インターネット上から必要なHL7 FHIRのベースプロファイルのnpmパッケージ（tgzファイル）をダウンロードする処理が実行される。

- npmパッケージは、[FHIRのドキュメント](https://confluence.hl7.org/display/FHIR/FHIR+Package+Cache)に記載のとおり、以下の指定のキャッシュフォルダに格納されるため、2回目以降、ダウンロード処理は発生しない。

  - Windows: c:\users\\username\>\\fhir\packages

  - Unix/Linux: /~/.fhir/packages

<!-- -->

- 本番環境等での閉域NW上での動作では、パッケージをダウンロードできないことから、以下の設定をしておく。

  - インターネット接続環境で取得したnpmパッケージを、動作するコンテナ環境のフォルダにコピーする処理をDockerfileに記載しておき、ダウンロード処理が発生しなくても動作できるようにする。

  - [FHIRのドキュメント](https://confluence.hl7.org/display/FHIR/Using+fhir-settings.json)に記載の通り、以下の設定をfhir-settings.jsonを記載し、~/.fhirフォルダにコピーする処理をDockerfileに記載しておく

- ベースプロファイル以外のプロファイルの扱い

  - ベースプロファイル以外のJPCoreやターミノロジー、各文書情報のプロファイルのnpmパッケージも、APからの相対ファイルパスで取得可能な場所に配置する必要がある。

  - クラウド・コンテナ環境では、あらかじめ、動作するコンテナ環境のフォルダにコピーする処理をDockerfileに記載しておく。

```
{
"prohibitNetworkAccess" : true,
"packageManagement" : {
"ignoreDefaultServers" : true,
"servers": \[\]
}
}
```

fhir-settings.jsonの設定

<span class="mark">WORKDIR /home/\$USERNAME/</span>

<span class="mark">\# FHIRベースプロファイルのnpmパッケージ（この例はtar.gz化してまとめておいたもの）を解凍して、~/.fhir/packageに配置</span>

<span class="mark">ADD ./fhir-package-cache.tar.gz .</span>

<span class="mark">\# APのコピー</span>

<span class="mark">COPY target/\*.jar app.jar</span>

<span class="mark">\# ベースプロファイル以外のnpmパッケージを、AP内指定のフォルダ（この例ではpackageフォルダ）にコピー</span>

<span class="mark">COPY target/package ./package</span>

<span class="mark">\# fhir-settions.jsonを、~/.fhirにコピー</span>

<span class="mark">COPY fhir-settings.json .fhir</span>

<span class="mark">・・・</span>

Dockerfileの記載例

#### FHIRバリデーション等の性能への配慮

- FHIRのバリデーションやデータ解析変換を行う際、性能面で気を付ける必要がある。特にFHIRバリデーションは、プロファイルや対象データが大きいと処理時間がかかり、レスポンスタイムの要件を遵守する工夫が重要であることが分かっている。

- 例えば、スレッドセーフ性が保証されているインスタンス（コンテキストやバリデータ）に関してはSpring FrameworkのBean定義を使ってAP起動時にインスタンス化してインスタンス再利用する工夫をする。また、初回実行時だけは、実装内部でキャッシュが作成されない状態だと処理時間が長くなるので、アプリケーション起動と同時に、FHIRのテストデータを使用してバリデータを空回し実行し、暖気処理をさせておくといった工夫が必要である。

- @PostConstruct等で暖気運転を実施すると、アプリケーション起動までに時間がかかる場合がある。結果的に、コンテナ起動に時間がかかりコンテナの終了と再起動を繰り返す恐れがある。このような場合には、ヘルスチェック可能にした後の、アプリケーション起動直後（例えば、ApplicationReadyEvent発生時）で、暖気運転を行うようにする。なお、暖気運転後にアクセス可能にする場合には、独自のヘルスチェックインジケータを実装する等する。

- 

## 利用例

本機能の利用例を以下に示す。

### FHIRバリデーション

#### pom.xml

本機能を利用するためには、以下の依存関係の設定が必要である。

「[2.3.3](#fhirを扱うためのapのシステム構成) [FHIRを扱うためのAPのシステム構成](#fhirを扱うためのapのシステム構成)」で述べた通り、HAPIを使ったデータ解析、変換を行うAPと、FHIRCoreValidatorによるFHIRバリデーションを行うAPは共存しないようにする。

\<dependencies\>

\<dependency\>

\<groupId\>jp.or.kkh.yysk\</groupId\>

\<artifactId\>yysk-fw-common\</artifactId\>

\</dependency\>

\<dependency\>

\<groupId\>ca.uhn.hapi.fhir\</groupId\>

\<artifactId\>org.hl7.fhir.validation\</artifactId\>

\</dependency\>

\</dependencies\>

#### FHIRバリデーション機能利用例

- FHIRCoreValidatorの基本的な使用例

<span class="mark">// バリデーションガイドの手順と同じ、公式バリデータのコマンドオプションを指定</span>

<span class="mark">// 通常、</span>diff<span class="mark">形式のプロファイルの</span>npm<span class="mark">パッケージを指定する</span>

**<span class="mark">final String\[\] QRESPONSE_OPTIONS = {</span>**

<span class="mark"> **"-version", "4.0.1", //**</span>

**<span class="mark">"-language", "ja", //</span>**

**<span class="mark">"-locale", "ja-JP", //</span>**

**<span class="mark">"-want-invariants-in-messages", //</span>**

**<span class="mark">"-no-extensible-binding-warnings", //</span>**

**<span class="mark">"-display-issues-are-warnings", //</span>**

**<span class="mark">"-level", "hints", //</span>**

**<span class="mark">"-best-practice", "ignore", //</span>**

**<span class="mark">"-tx", "n/a", //</span>**

**<span class="mark">"-ig", "【Questionnaireリソース】", "-questionnaire", "required"//</span>**

**<span class="mark">"-ig", "【プロファイル】" //</span>**

**}**

<span class="mark">// FhirCoreValidatorの</span>作成

**<span class="mark">FhirCoreValidator validator = new FhirCoreValidator(QRESPONSE_OPTIONS);</span>**

<span class="mark">// 対象のFHIRデータ(json形式の文字列)を指定して、バリデーション実行</span>

**<span class="mark">List\<ValidationMessage\> messages =</span>　<span class="mark">validator.validate(fhirString);</span>**

<span class="mark">//以降、バリデーション結果メッセージを処理</span>

<span class="mark">・・・</span>

FHIRのバリデーションやデータ解析変換を行う際、初回実行時のみ、処理性能が著しく落ちるため、Spring Boot AP上では、Bean定義や、@PostConstructでの初期化処理をうまく利用して、AP起動に、FhirCoreValidatorのインスタンスを作成しておき、同時に空回し実行し、暖気処理をさせておく必要がある。

- Bean定義でのFhirCoreValidatorの定義の例

**@Configuration**

**@EnableConfigurationProperties({QResponseProfileVersionsProperties.class})**

**@RequiredArgsConstructor**

**public class FhirConfig {**

// パッケージファイル群の格納ディレクトリ

**private static final String *LOCATION_PACKAGE* = "./package/";**

// jp-core.r4パッケージの格納ディレクトリ

**private static final String *PACKAGE_NAME_JP_CORE* = "JpCore/";**

// jp-core.r4 パッケージファイル名

**private static final String *FILE_NAME_JP_CORE_R4* = "jp-core.r4-1.1.2-url.tgz";**

// jpfhir-terminology.r4 パッケージの格納ディレクトリ

**private static final String *PACKAGE_NAME_TERMINOLOGY* = "Terminology/";**

// jpfhir-terminology.r4 パッケージファイル名

**private static final String *FILE_NAME_JPFHIR_TERMINOLOGY_R4* =**

**"jpfhir-terminology.r4-1.2.5-url.tgz";**

// 対象のQuestionnaireResponseプロファイルのパッケージ

**private static final String *PACKAGE_NAME_QRESPONSE* = "QResponse/";**

・・・

~~/\*\*~~

~~\*~~ ~~バリデータの~~~~並列初期化マネージャ（初期化高速化のための設定）~~【削除予定】

~~\*/~~

**~~@Bean~~**

**~~ParallelInitializationManager parallelInitializationManager() {~~**

**~~return new ParallelInitializationManager();~~**

**~~}~~**

**~~@Bean~~**

**~~ParallelInitializationSynchronizer parallelInitializationSynchronizer(~~**

**~~final ParallelInitializationManager initializationManager) {~~**

**~~return new ParallelInitializationSynchronizer(initializationManager);~~**

**~~}~~**

/\*\*

\* プロファイルを参照するFHIRバリデータを生成する

\*/

**@Bean("qResponseFhirValidators")**

**Map\<String, FhirCoreValidator\> qResponseFhirValidators(final QResponseSupportedProfileVersionsProperties qResponseProfileVersions) {**

**Map\<String, FhirCoreValidator\> mapFhirValidator = new ConcurrentHashMap\<\>();**

**for (QResponseSupportedProfileVersion profileVersion : qResponseProfileVersions.getProfiles()) {**

【並列初期化を使ったBean定義例を修正予定】

<u>// 並列初期化マネージャを利用して複数バージョンのプロファイルを並列初期化</u>

**<u>parallelInitializationManager().executeInitializationTask(</u>**

**<u>"QResponseSupportedProfile:" + profileVersion.getVersion(), () -\> {</u>**

// 複数バージョンを考慮した、FhirCoreValidatorの生成

**FhirCoreValidator validator = new FhirCoreValidator(getOptionsForQResponse(FhirConfig.*PACKAGE_NAME_QRESPONSE*, profileVersion.getPackageName()));**

**mapFhirValidator.put(profileVersion.getVersion(), validator);**

**~~});~~**

**}**

**return Collections.*unmodifiableMap*(mapFhirValidator);**

**}**

/\*\*

\* QResponseプロファイルを使用したバリデータ向けのコマンドオプションを返却する

\*

\* @param packageName パッケージ名

\* @param profilePackageName パッケージファイル名

\* @return 公式バリデータのコマンドオプション

\*/

**private String\[\] getOptionsForQResponse(String packageName, String profilePackageName) {**

**return new String\[\] {**

**"-version", "4.0.1", //**

**"-language", "ja", //**

**"-want-invariants-in-messages", //**

**"-no-extensible-binding-warnings", //**

**"-display-issues-are-warnings", //**

**"-level", "hints", //**

**"-tx", "n/a", //**

**"-ig", 【Questionnaireリソース】, "-questionnaire", "required" //**

**"-ig", *LOCATION_PACKAGE* + *PACKAGE_NAME_JP_CORE* + *FILE_NAME_JP_CORE_R4*, //**

**"-ig",**

***LOCATION_PACKAGE* + *PACKAGE_NAME_TERMINOLOGY* + *FILE_NAME_JPFHIR_TERMINOLOGY_R4*, //**

**"-ig", *LOCATION_PACKAGE* + packageName + profilePackageName //**

**};**

**}**

}

**@Slf4j**

**@Service**

**@RequiredArgsConstructor**

**public class FhirValidationServiceImpl implements FhirValidationService {**

// FHIRCoreValidatorをDI（ここでは複数プロファイル分、持てるようにしている）

**private final Map\<String, FhirCoreValidator\> qResponseFhirValidators;**

【暖気処理をApplicationReadyEvent時に修正予定】

~~// 初期化処理用のダミーデータ~~

**~~@Value("classpath:file/QResponse-Example-01.json")~~**

**~~private Resource initQResponseDataResource;~~**

~~/\*\*~~

~~\* FHIRバリデーションの初回実行には時間がかかるため、AP起動時にダミーデータでバリデーションの初回実行をしておく~~

~~\*/~~

**~~@PostConstruct~~**

**~~public void init() throws IOException {~~**

**~~initValidator(qResponseFhirValidators, initQResponseDataResource);~~**

**~~・・・~~**

**~~}~~**

**@Override**

**public FhirValidationResult validateQResponse(String fhirString, String profileVersion) {**

//　該当の文書プロファイルに対応したFhirCoreValidatorを取得し、実行

**FhirCoreValidator qResponseValidator = qResponseFhirValidators.get(profileVersion);**

**return doValidate(qResponseValidator, fhirString);**

**}**

**・・・**

ビジネスロジック中でのFhirCoreValidatorの実行処理の例

【暖気処理をApplicationReadyEvent時に修正予定】

~~// 初期化処理~~

**~~private void initValidator(Map\<String, FhirCoreValidator\> validators,~~**

**~~Resource initQResponseDataResource) throws IOException {~~**

**~~String fhirQResponseString = Files.*readString*(initQResponseDataResource.getFile().toPath());~~**

~~// ダミーデータであらかじめFHIRバリデーションを実行~~

**~~for (Map.Entry\<String, FhirCoreValidator\> entry : validators.entrySet()) {~~**

**~~entry.getValue().validate(fhirQResponseString);~~**

**~~}~~**

**~~}~~**

// FHIRバリデーションの本処理

**private FhirValidationResult doValidate(FhirCoreValidator validator, String fhirString) {**

// FHIRCoreValidatorを実行し、FHIRバリデーションを実行

**ValidationResult validationResult = validator.validate(fhirString);**

// バリデーション結果が正常の場合

**if (validationResult.isSuccessful()) {**

***log*.info("ドキュメントは有効です");**

**return FhirValidationResult.*builder*().result(FhirValidationResult.*OK*).build();**

**}**

**・・・**

// バリデーション結果がエラーの場合

***log*.warn("ドキュメントに不備があります");**

// 検証結果の出力

**List\<String\> messages = new ArrayList\<\>();**

// バリデーションエラーメッセージの取得

**validationResult.getMessages().forEach(validationMessage -\> {**

**String messsage = String.*format*("\[%s\]:\[%s\] %s", validationMessage.getLevel(),**

**validationMessage.getLocation(), validationMessage.getMessage());**

***log*.warn(messsage);**

**messages.add(messsage);**

**});**

**return FhirValidationResult.*builder*()**

**.result(FhirValidationResult.*NG*)**

**.details(messages).build();**

**}**

**}**

- ApplicationReadyEventでの暖気処理の実施例

@Slf4j

@Component

@RequiredArgsConstructor

**public** **class** FhirWarmStartApplicationListener {

// FHIRCoreValidatorをDI（ここでは複数プロファイル分、持てるようにしている）

**private final Map\<String, FhirCoreValidator\> qResponseFhirValidators;**

// 初期化処理用のダミーデータ

**@Value("classpath:file/QResponse-Example-01.json")**

**private Resource initQResponseDataResource;**

// 暖気運転完了を示すフラグ

//（複数スレッド間で更新結果をが共有されるためここではvolatile指定）

**private** **volatile** **boolean** isInitialized = **false**;

/\*\*

\* 暖気運転完了フラグの取得

\*/

**public** **boolean** isInitialized() {

**return** isInitialized;

}

/\*\*

\* ApplicationReadyEventでの暖気運転の実行

\*/

@EventListener(ApplicationReadyEvent.**class**)

**public** **void** onApplicationEvent(ApplicationReadyEvent event) **throws** IOException {

**try** {

// JP-CLINS用<u>Validator</u>初回実行

initValidator(qResponseFhirValidators s, qResponseFhirValidators);

} **catch** (IOException e) {

// エラーログの出力等

**throw** e;

}

}<u>;</u>

**private void initValidator(Map\<String, FhirCoreValidator\> validators,**

**Resource initQResponseDataResource) throws IOException {**

**String fhirQResponseString = Files.*readString*(initQResponseDataResource.getFile().toPath());**

// ダミーデータであらかじめFHIRバリデーションを実行

**for (Map.Entry\<String, FhirCoreValidator\> entry : validators.entrySet()) {**

**entry.getValue().validate(fhirQResponseString);**

**}**

**}**

@Component

@RequiredArgsConstructor

**public** **class** FhirValidationHealthIndicator **implements** HealthIndicator {

**private** **final** FhirWarmStartApplicationListener fhirWarmStartApplicationListener;

@Override

**public** Health health() {

// ここでFHIRバリデーションの状態をチェックするロジックを実装します

**boolean** fhirValidationIsUp = checkFhirValidationStatus();

**if** (fhirValidationIsUp) {

**return** Health.*up*().withDetail("FHIR Validation", "Available").build();

} **else** {

**return** Health.*down*().withDetail("FHIR Validation", "Unavailable").<u>build</u>();

}

}

**private** **boolean** checkFhirValidationStatus() {

// 暖気運転完了しているか確認する

**return** fhirWarmStartApplicationListener.isInitialized();

}

}

FHIRバリデーションが完了したかをチェックするHealthCheckIndicatorの実装例

### FHIRデータ解析

利用例を以下に示す。

「[3.1.2](#hapiによるデータ解析変換) [HAPIによるデータ解析・変換](#hapiによるデータ解析変換)」のとおり、IParserはスレッドセーフでないため、注意すること。

#### pom.xml

本機能を利用するためには、以下の依存関係の設定が必要である。

「[2.3.3](#fhirを扱うためのapのシステム構成) [FHIRを扱うためのAPのシステム構成](#fhirを扱うためのapのシステム構成)」で述べた通り、HAPIを使ったデータ解析、変換を行うAPと、FHIRCoreValidatorによるFHIRバリデーションを行うAPは共存しないようにする。

\<dependencies\>

\<dependency\>

\<groupId\>ca.uhn.hapi.fhir \</groupId\>

\<artifactId\>hapi-fhir-structures-r4 \</artifactId\>

\</dependency\>

\</dependencies\>

#### FHIRデータ解析機能利用例

// FHIRContext

**FhirContext ctx = FhirContext.forR4();**

// パーサを作成し、パースする

**IParser parser = ctx.newJsonParser();**

**QuestionnaireResponse qResponse = parser.parseResource(QuestionnaireResponse.class, jsonString);**

// QuestionnaireResponseリソースを解析

**String id = qResponse,getIdPart();**

**String status = qResponse.getStatus.toCode();**

**List\<QuestionnaireResponseItemComponent\> items = qResponse.getItem();**

**…**

// 必要に応じてDTOなどに値を格納

**…**

FHIRデータ解析機能の基本的な使用例

### FHIRデータ出力（FHIR変換）

利用例を以下に示す。

「[3.1.2](#hapiによるデータ解析変換) [HAPIによるデータ解析・変換](#hapiによるデータ解析変換)」のとおり、IParserはスレッドセーフでないため、注意すること。

#### pom.xml

本機能を利用するためには、以下の依存関係の設定が必要である。

「[2.3.3](#fhirを扱うためのapのシステム構成) [FHIRを扱うためのAPのシステム構成](#fhirを扱うためのapのシステム構成)」で述べた通り、HAPIを使ったデータ解析、変換を行うAPと、FHIRCoreValidatorによるFHIRバリデーションを行うAPは共存しないようにする。

\<dependencies\>

\<dependency\>

\<groupId\>ca.uhn.hapi.fhir \</groupId\>

\<artifactId\>hapi-fhir-structures-r4 \</artifactId\>

\</dependency\>

\</dependencies\>

#### FHIRデータ出力(FHIR変換)機能利用例

// FHIR形式に変換対象の入力データを疑似したデータクラス

**static record ItemData(**

**　　　　String linkId,** // linkId

**　　　　String text,** // 質問文

**　　　　String answer,** // 回答内容

**　　　　・・・**

**) {}**

**static record PrescriptionData(**

**　　　　String id,** // id

**　　　　String status,** // ステータス

**　　　　List\<ItemData\> item,** // item

**　　　　・・・**

**) {}**

**public static void main(String\[\] args) {**

// FHIR形式に変換対象の入力データ

**ItemData itemData = new ItemData(**

**"1_1",**

**"性別",**

**"男性",**

**...**

**);**

**PrescriptionData input = new PrescriptionData(**

**"sampleQResponse",**

**"completed",**

**itemData,**

**...);\**

// HAPIのQuestionnaireResponseに変換

**※プロファイル定義に合わせて業務側で実装**

**QuestionnaireResponse qresponse = convert(input);**

**…**

**　　　**// FHIRContext

**FhirContext ctx = FhirContext.*forR4*();**

// パーサを作成

**IParser parser = ctx.newJsonParser();**

// QuestionnaireResponseオブジェクトをJSONにシリアライズ

// setPrettyPrint(true)で改行等含む文字列に変換

**String serialized = parser.setPrettyPrint(true).encodeResourceToString(qresponse);　**

***logger*.info("実行結果:\n{}", serialized);**

**…**

**}**

FHIRデータ出力(FHIR変換)機能の基本的な使用例

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

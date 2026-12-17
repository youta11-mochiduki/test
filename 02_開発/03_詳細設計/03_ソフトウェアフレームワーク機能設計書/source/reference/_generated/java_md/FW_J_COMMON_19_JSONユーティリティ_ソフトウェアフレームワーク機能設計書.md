# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_19：JSONユーティリティ）

## 機能概要

### 概要

JSONの読込・出力およびNDJSON形式での出力を行う共通機能を提供する。

### API一覧

JSONの読込および出力に関しては、Jacksonが提供するObjectMapperやアノテーションを利用する。詳細は[Jacksonの公式リポジトリのドキュメント](https://github.com/FasterXML/jackson-docs)を参照。

本機能では、NDJSON形式でも出力可能するAPIを提供する。以下に、提供するAPIの一覧を示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| NDJSON出力 | [writeValue(OutputStream out, List\<T\> data, LineSeparator lineSeparator)メソッド](#writevalueoutputstream-out-listt-data-lineseparator-lineseparatorメソッド) | List\<T\>を引数として受け取り、NDJSON形式に変換してOutputStreamに出力する。 |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| tools.jackson.core:jackson-databind | Jacksonが提供する、JSON読込および出力の共通機能を提供するライブラリ。 |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

- コンポーネント図

![](images/FW_J_COMMON_19/image1.png)

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| tools.jackson.databind | ObjectMapper | JSONの読込・出力を行うクラス |
| jp.or.kkh.yysk.fw.common.util | NDJsonObjectMapper | NDJSONの出力を行うクラス |

なおJacksonの提供クラスについては[Jackson Coreのjavadoc](https://javadoc.io/doc/tools.jackson.core/jackson-core/latest/index.html) および [Jackson-databindのjavadoc](https://javadoc.io/doc/tools.jackson.core/jackson-databind/latest/index.html)を参照。

### 実現方式

本機能は、Jacksonの提供するライブラリを利用し、機能提供を行う。

#### NDJSON出力

NDJSON変換対象のDTOを受け取り、データごとに改行文字で区切りを入れ、NDJSON形式の文字列に出力する。

## 機能詳細

### API仕様

基本となるJSON操作、アノテーションに関しては、JacksonCoreおよびJackson-databindのAPI仕様に準ずる。詳細は、[Jacksonの公式リポジトリのドキュメント](https://github.com/FasterXML/jackson-docs)、[Jackson Coreのjavadoc](https://javadoc.io/doc/tools.jackson.core/jackson-core/latest/index.html) および [Jackson-databindのjavadoc](https://javadoc.io/doc/tools.jackson.core/jackson-databind/latest/index.html)を参照のこと。

以降では、本機能が独自に提供するAPIの仕様を以下に示す。

#### NDJSON出力

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| writeValue | データをNDJSONに変換する | I | 出力オブジェクト | out | OutputStream |
| writeValue | データをNDJSONに変換する | I | 変換対象データ | data | List&lt;T&gt; |
| writeValue | データをNDJSONに変換する | I | 改行コード | LineSeparator | enum(LineSeparator) |
| writeValue | データをNDJSONに変換する | O | - | - | - |

※引数のOutputStreamオブジェクトは本機能ではクローズしないため、呼び出し側がtry-with-resourcesなどを活用し明示的にクローズすること。

###### writeValue(OutputStream out, List\<T\> data, LineSeparator lineSeparator)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 出力オブジェクト | out | OutputStream | NDJSONに変換したデータはこのオブジェクトに出力する。 |
| 変換対象データ | data | List&lt;T&gt; |  |
| 改行コード | LineSeparator | enum(LineSeparator) | ・LF<br>・CR<br>・CRLF |

####### 出力情報

なし

※dataを変換して生成されたNDJSONデータは、入力引数outに出力される。

####### 処理ロジック

######## データをNDJSONへ変換

第二引数(List\<T\> data)のデータを1行ずつ取り出し、ObjectMapperオブジェクトにより書き出す。行間の区切り文字は、第三引数（lineSeparator）で指定の改行コード文字を設定し、連結して単一の文字列オブジェクトにする

######## OutputStreamオブジェクトへNDJSONデータ出力

第一引数(OutputStream out)にNDJSONデータを書き出す。

####### 例外

- SystemException

<!-- -->

- JSONの生成に失敗またはOutpuStreamへの書き出しに失敗する場合

### プロパティ／環境変数

JSONに関する共通設定はapplication.ymlに記述する。

設定可能なプロパティの詳細は[Spring Bootのプロパティの公式ドキュメント](https://spring.pleiades.io/spring-boot/appendix/application-properties/#appendix.application-properties.json)のspring.jackson.\*のプロパティを参照のこと。

設定ファイル（application.yml）で指定するプロパティの一例を以下に示す。

なお、処理目的に応じて個別に設定を追加または変更する場合、ObjectMapperオブジェクトに個別で設定を行うこと。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| spring.jackson.date-format | - | ・yyyy/MM/dd HH:mm:ss<br>・yyyy-MM-dd<br>など | yyyy-MM-dd HH:mm:ss |  |
| spring.jackson.locale | - | ・ja_JP<br>・en_US<br>・fr_FR<br>・de_DE<br>など | JVMのロケールに依存 |  |
| spring.jackson.time-zone | - | ・UTC<br>・Asia/Tokyo<br>・America/New_York<br>・Europe/Paris | JVMのタイムゾーンに依存 | 本システムでは、クラウド・コンテナ動作時に日本時間での表示に配慮し、OS環境変数「TZ」タイムゾーン指定をするため、通常プロパティ設定する必要はない。デフォルト値について注意する。 |
| spring.jackson.property-naming-strategy | - | LOWER_CAMEL_CASE<br>KEBAB_CASE<br>SNAKE_CASE | LOWER_CAMEL_CASE | プロパティの命名規則。本システムでは、Web API、SQS、StepFunctions等、JSON形式でのシステム内外でのサービス連携が多い。未設定のままでは、ある1サービスの都合で設定されたことが後々の誤動作につながるリスクを加味し、明示的に設定することを推奨する。 |

application.ymlの設定例を以下に示す。

```
spring:
  jackson:
    property-naming-strategy: LOWER_CAMEL_CASE
    date-format: yyyy-MM-dd
    locale: ja_JP
    time-zone: Asia/Tokyo
```

## 利用例

本機能の利用例を以下に示す。

### pom.xml

本機能を利用するには、以下の設定が必要である。

```
<dependencies>
    <dependency>
        <groupId>jp.or.kkh.yysk</groupId>
        <artifactId>yysk-fw-common</artifactId>
    </dependency>
</dependencies>
```

### JSONの読込・出力

Jacksonを利用したJSONの読込・出力の例を以下に示す。

【DTOクラス】

```
@Data
@AllArgsConstructor
public class User {

    private String name;
    private int age;
}
```

【RestControllerクラス】

RestControllerでDTOオブジェクトをやり取りすると自動でシリアライズ/デシリアライズされる。

```
@RestController
@RequestMapping("/users")
@RequiredArgsConstructor
public class SampleController {

    private final DefaultUserService defaultUserService;

    @PostMapping("/create")
    // リクエスト内のJSONを自動でデシリアライズ
    public User createUser(@RequestBody User user) {
        // omitted
        return user;
    }

    @GetMapping("/{id}")
    public User getUser(@PathVariable int id) {
        // DTOを返却すると自動でJSONにシリアライズ
        return defaultUserService.getUserById(id);
    }
}
```

ObjectMapperクラスを利用して、JSONシリアライズ/デシリアライズも可能。

```
import tools.jackson.core.JacksonException;
import tools.jackson.databind.ObjectMapper;

@Component
@RequiredArgsConstructor
public class Sample {

    private final ObjectMapper objectMapper;

    public void test01(User user) throws JacksonException {
        // omitted
        // DTOオブジェクトをシリアライズ
        String json = objectMapper.writeValueAsString(user);
    }

    public void test02(String json) throws JacksonException {
        // omitted
        // DTOオブジェクトへデシリアライズ
        User user = objectMapper.readValue(json, User.class);
    }
}
```

### JSON変換のカスタム設定

ObjectMapperは、通常Spring BootによりBean定義されるため、処理目的に応じてJSON変換の設定を変更したい場合、カスタム設定クラスを作成してObjectMapperに個別設定を行うこと。Helperクラスの実装例を以下に示す。

※設定可能なプロパティの詳細は[Spring Bootのプロパティの公式ドキュメント](https://spring.pleiades.io/spring-boot/appendix/application-properties/#appendix.application-properties.json)を参照。

【JavaConfigクラス】

```
import tools.jackson.databind.ObjectMapper;
import tools.jackson.databind.json.JsonMapper;

@Configuration
public class ObjectMapperCustomConfiguration {

    // Bean名: customObjectMapper
    @Bean
    ObjectMapper customObjectMapper() {

        // Jacksonの個別設定を行う
        return JsonMapper.builder()
            .defaultDateFormat(new SimpleDateFormat("yyyy/MM/dd HH:mm:ss"))
            .defaultLocale(Locale.JAPAN)
            .defaultTimeZone(TimeZone.getTimeZone("Asia/Tokyo"))
            .build();
    }
}
```

【Serviceクラス】

カスタム設定したObjectMapperオブジェクトをDIして使用されるようにする。

```
import tools.jackson.core.JacksonException;
import tools.jackson.databind.ObjectMapper;

@Service
@RequiredArgsConstructor
public class SampleService {

    @Qualifier("customObjectMapper")  // JavaConfigで定義したBean名を指定してDI
    private final ObjectMapper objectMapper;

    // Helperクラスで作成されたObjectMapperでシリアライズ
    public String convertSampleDtoToJson(SampleDto sample) throws JacksonException {
        return objectMapper.writeValueAsString(sample);
    }

    // Helperクラスで作成されたObjectMapperでデシリアライズ
    public SampleDto convertJsonToSampleDto(String json) throws JacksonException {
        return objectMapper.readValue(json, SampleDto.class);
    }
}
```

【Controllerクラス】

```
import tools.jackson.core.JacksonException;

@RestController
@RequestMapping("/sample")
@RequiredArgsConstructor
public class SampleController {

    private final SampleService sampleService;

    @PostMapping("/toJson")
    public String convertSampleToJson(@RequestBody SampleDto sample)
        throws JacksonException {
        String json = sampleService. convertSampleDtoToJson (sample);
        // omitted
        return json;
    }

    @GetMapping("/fromJson")
    public SampleDto convertJsonToSample(@RequestBody String json)
        throws JacksonException {
        SampleDto sample = sampleService.convertJsonToSampleDto(json);
        // omitted
        return sample;
    }
}
```

### NDJSON出力

NDJSON形式の出力例を以下に示す。

【JavaConfigクラス】

```
import tools.jackson.databind.ObjectMapper;

@Configuration
public class ObjectMapperCustomConfiguration {

    // 例ではデフォルトObjectMapperをDIしているが
    // カスタム設定したObjectMapperをDIする場合はBean名を指定すること
    @Bean
    NDJsonObjectMapper ndJsonObjectMapper(ObjectMapper objectMapper) {
       return new NDJsonObjectMapper(objectMapper);
    }
}
```

【Javaロジック】

```
import tools.jackson.core.JacksonException;

@Component
@RequiredArgsConstructor
public class Sample {

    private final NDJsonObjectMapper ndObjectMapper;
    private final DefaultSampleService defaultSampleService;

    public void execute(@RequestBody SampleDto sample)
        throws JacksonException, IOException {
        List<SampleDto> listData = defaultSampleService.getSamples();
        // omitted
        // OutputStreamオブジェクトは本機能ではクローズしない
        // 呼び出し側がtry-with-resources等でクローズする
        try (ByteArrayOutputStream outputStream = new ByteArrayOutputStream()) {
            // DTOリストをNDJSONへ変換
            ndObjectMapper.writeValue(outputStream, listData, LineSeparator.CRLF);
            // omitted
        }
    }
}
```

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

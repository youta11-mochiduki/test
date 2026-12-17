# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_10：メッセージ管理）

## 機能概要

### 概要

画面やログに使用するエラーコード体系の管理、および対応するメッセージの管理を一元化し、設定変更を容易にするため、設定ファイルに切り出して管理する。本機能は、メッセージID（エラーコード）に対応するメッセージを取得する仕組みを提供する。

#### メッセージID

メッセージIDとは、メッセージを取得する際にキーとなるIDのことである。\
エラーのメッセージIDはエラーコードの役割も持っている。ログ出力などアプリケーション全体で管理され、ログの運用監視、障害解析にも利用される。\
同一のメッセージを使用したい場合は同一のIDを使用するようにし、別IDで同一のメッセージを登録してはならない。

メッセージIDの付与ルールについては、「名称付与基準」を参照し、システム全体では複数のAPが動作するが、異なるメッセージに対して同一のメッセージIDが割り当てられ競合しないよう一意性を保証したIDを割り振るよう構成すること。

#### メッセージIDのマッピング

また、本システムでは、連携システムのメッセージIDのコード体系と本システムのコード体系が異なる場合がある。その際、連携システム側のコード体系に適合したメッセージIDを連携システムに返却する必要がある。

本機能では、内部メッセージID（本システム内で使用するメッセージID）を外部メッセージID（連携システムで使用するメッセージID）に変換する処理を提供する。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| メッセージ取得 | SpringフレームワークのMessageSourceのAPI | SpringフレームワークのMessageSourceのAPIを利用してメッセージを取得する |
| 外部メッセージID取得 | [MessageMapping.getExternalMessageId(String internalMessageId) メソッド](#messagemappinggetexternalmessageidstring-internalmessageidメソッド) | 内部メッセージIDに紐づく外部メッセージIDを取得する |

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework:spring-context | Spring Frameworkのアプリケーションコンテキストの機能を提供するライブラリであり、MessageSourceを通じてアプリケーションが使用するメッセージの管理ができる |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

```mermaid
flowchart LR
    subgraph gyomu["業務プロジェクト"]
        SERVICE["(Service)"]
        MSG-P["messages.properties"]
        MSGMAP-P["message-id-mapping.properties"]
    end

    subgraph fw["ソフトウェアフレームワーク"]
        subgraph MESSAGE["Message"]
            MSGMAP["MessageMapping"]
        end
        MSG-FW-P["messages-fw.properties"]
    end

    subgraph spring["Spring Framework"]
        SOURCE["Message Source"]
    end

    SERVICE --> MESSAGE
    MSGMAP --> SOURCE
    MSG-P -.- SOURCE
    MSGMAP-P -.- SOURCE
    MSG-FW-P -.- SOURCE

    classDef msBox fill:#DEEBF7,stroke:#000000
    class MESSAGE msBox
```

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.message | MessageMapping | 外部メッセージIDを取得するクラス |

### 実現方式

本機能ではSpring Frameworkのメッセージ管理機能を利用する。

#### Spring Frameworkのメッセージ管理機能について

本機能はSpring FrameworkのMessageSourceを使用する。\
MessageSourceの実装はSpringフレームワークのResourceBundleMessageSourceを利用して実現する。

なお、アプリケーションは起動時にメッセージファイルを読み込みMessageSourceとしてオンメモリでキャッシュしているため、運用時メッセージ取得処理の性能面でも効果がある。

静的なメッセージだけではなく、メッセージのプレースホルダを呼び出し元から受け取り、プレースホルダを埋め込む動的なメッセージを生成することも可能である。メッセージのフォーマットはjava.text.MessageFormatを使用する際の記法に従う。

メッセージの取得をする場合、Localeを指定するが、デフォルトのLocaleを設定すること。

```mermaid
flowchart LR
    subgraph BL["業務ロジック"]
        SVC["(Service)"]
    end
    subgraph MP["メッセージ取得部品"]
        subgraph MS["MessageSource"]
            GET["メッセージ取得機能"]
            CACHE[("キャッシュ")]
        end
    end
    MF["メッセージファイル"]
    MMF["メッセージマッピングファイル"]

    SVC <--> GET
    GET <--> CACHE
    MF -.- MS
    MMF -.- MS

    classDef msBox fill:#DEEBF7,stroke:#000000
    class MS msBox
```

#### 外部メッセージIDのマッピング

内部メッセージから外部メッセージIDを取得する機能は、本システム独自の仕様のため、Spring Frameworkの標準機能（MessageSource）だけでは実現できないため、独自のAPI （MessageMapping）を提供する。

外部メッセージID取得メソッド（MessageMapping.getExternalMessageId）では、内部メッセージIDをもとに外部メッセージIDを取得するようなAPIとする。\
内部メッセージIDと外部メッセージIDのマッピングを、MessageSourceが扱うメッセージプロパティの仕組みの中で実現するには、メッセージマッピングファイルは、「（内部メッセージID）=（外部メッセージID）」といった形式で、内部メッセージIDから外部メッセージIDへの対応関係を示すプロパティを定義する必要がある。\
一方で、実際のメッセージを定義するメッセージファイルでは、「（内部メッセージID）=（メッセージ文字列）」といったキーと値の対応関係を定義する。\
MessageSourceで扱うメッセージはキーを一意とする必要があるが、メッセージファイルとメッセージマッピングファイルのどちらも内部メッセージIDとなってしまい、キーが競合してしまう。

そこで、メッセージマッピングファイルでは、キーのプレフィックスとして「mapping.」を付与し、「mapping.（内部メッセージID）=（外部メッセージID）」の形式とする。

外部メッセージID取得メソッド（MessageMapping.getExternalMessageId）では、内部メッセージIDを引数として受け取ると、「mapping.」を付与したキーによりMessageSourceから値を取得し外部メッセージIDを取得するようにする。

#### メッセージプロパティファイルの作成

アプリケーションはクラスパス配下に拡張子を”.properties”としたメッセージプロパティファイルを作成する。\
メッセージプロパティファイルを作成する際は、以下の点に留意すること。

- ファイルの文字コードはUTF-8にすること

- MessageSourceの初期化時のデフォルト文字コードはUTF-8を設定すること

- 本システムでは多言語対応を行わないため、ファイル名に、アンダーバー（\_）+ロケール（ja、enなど）を使用しないこと。

- メッセージの出力先（画面、ログ、外部システムへの連携先など）の環境を考慮すること。出力先で正しく表示・連携できない文字（機種依存文字など）は使用しないこと。

本機能が参照する設定として、以下のメッセージプロパティファイルを作成する。

| ファイル名 | 管理する内容 | 備考 |
| --- | --- | --- |
| messages.properties | 業務固有のメッセージ | 業務AP側で作成 |
| messages-fw.properties | ソフトウェアフレームワーク機能に関連するメッセージ | 業務AP側での作成不要 |
| message-id-mapping.properties | 内部メッセージIDと外部メッセージIDのマッピング | 必要に応じて業務AP側で作成 |

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### MessageSourceクラス

Spring Framework のメッセージ管理機能（MessageSource）を直接利用する方針のため、独自の API提供は行わない。\
APIの詳細は [Spring Framework のMessageSourceについてのドキュメント](https://docs.spring.io/spring-framework/docs/current/javadoc-api/org/springframework/context/MessageSource.html)を参照。

#### MessageMappingクラス

本クラスは内部メッセージIDから外部メッセージIDを取得する機能を提供する。\
MessageMappingクラスで提供するメソッドの詳細について本項以降で示す。

##### MessageMapping.getExternalMessageId(String internalMessageId)メソッド

###### 事前条件

クラスパス配下に下記のファイルが存在すること。

- message-id-mapping.properties

###### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 内部メッセージID | internalMessageId | String | 内部メッセージIDを指定する |

###### 出力情報

| 論理項目名 | データ型 | 備考 |
| --- | --- | --- |
| 外部メッセージID | String | 内部メッセージIDに紐づく外部メッセージIDを返却する |

###### 処理ロジック

1. MessageSourceの取得

    アプリケーションが起動する際に、message-id-mapping.propertiesをResourceBundleMessageSourceに読み込む。

2. 外部メッセージIDの返却

    内部メッセージIDにプレフィックス「mapping.」を付加したキー値を利用し、内部メッセージIDに紐づく外部メッセージIDをResourceBundleMessageSourceから取得して呼び出し元に返却する。

###### 例外

| 例外 | 備考 |
| --- | --- |
| NoSuchMessageException | MessageSourceに内部メッセージIDに紐づく外部メッセージIDが存在しない場合にスローされる |

### プロパティ／環境変数

本機能で使用するプロパティについては設定ファイル（application.yml）に設定できる。

詳細は [Spring Framework のアプリケーションプロパティ一覧についてのドキュメント](https://docs.spring.io/spring-boot/appendix/application-properties/index.html#application-properties.core.spring.messages.basename)を参照。

メッセージプロパティファイルに関連する設定項目を以下に示す。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| spring.messages.basename | 〇 | ・メッセージプロパティファイル名 | | - |

application.ymlの設定例を以下に示す。

```yaml
spring:
  messages:
    basename: messages,messages-fw,message-id-mapping
```

※メッセージファイルを分割する場合は、spring.messages.basenameにファイル名を追記する。\
　例: `basename: messages,messages-fw,message-id-mapping,messages-A,messages-B,message-id-mapping-A,,message-id-mapping-B`\
　異なるファイルで同一のメッセージIDを定義しないよう注意すること。

#### message-id-mapping.properties

外部メッセージマッピングプロパティファイルに関連する設定項目を以下に示す。

| プロパティファイル名称 | キー | 値 | 備考 |
| --- | --- | --- | --- |
| message-id-mapping.properties | ・内部メッセージID | 外部メッセージID | 内部メッセージIDにはプレフィックスとして「mapping.」を付与すること |

message-id-mapping.propertiesの設定例を以下に示す。

```properties
mapping.internal_id_i0001= external_id_info_0001
mapping.internal_id_w0001= external_id_warn_0001
mapping.internal_id_e0001= external_id_error_0001
```

※メッセージIDの定義は各業務APに合わせて定義すること。

※message-id-mapping.propertiesがSpringフレームワークにより自動で読み込まれるようにするため、application.ymlの設定例は「[3.2](#プロパティ環境変数)[プロパティ／環境変数](#プロパティ環境変数)」を参照のこと。

※外部メッセージIDを取得するAPIは「[3.1.2](#messagemappinggetexternalmessageidstring-internalmessageidメソッド)[外部メッセージ取得API（MessageMapping）](#messagemappinggetexternalmessageidstring-internalmessageidメソッド)」を参照のこと。外部メッセージIDを取得する利用例は「[4.4](#外部メッセージidの取得)[外部メッセージIDの取得](#外部メッセージidの取得)」を参照のこと。

### メッセージIDの定数定義

メンテナンス性を考慮し、メッセージIDの文字列に対して、定数定義をしておくことを推奨する。

```java
public class MessageIds {
    private MessageIds() {}

    public static final String I_EX_0001 = "i.ex.0001";
    public static final String I_EX_0002 = "i.ex.0002";
    public static final String I_EX_0003 = "i.ex.0003";
    public static final String I_EX_0004 = "i.ex.0004";
    public static final String W_EX_5001 = "w.ex.5001";
    public static final String W_EX_5002 = "w.ex.5002";
    public static final String W_EX_8001 = "w.ex.8001";
    public static final String W_EX_8002 = "w.ex.8002";
    public static final String W_EX_8003 = "w.ex.8003";
    public static final String W_EX_8004 = "w.ex.8004";
    public static final String W_EX_8005 = "w.ex.8005";
    public static final String E_EX_9001 = "e.ex.9001";
}
```

## 利用例

### messages.propertiesの作成

messages.propertiesの例を以下に示す。

```properties
# 入力チェック対象フィールド名の定義の例
#「フォームのプロパティ名=表示するフィールド名」でJavaのフィールド名ではなく日本語名を定義
userId=ユーザーID
password=パスワード
numOfNights=泊数
minPrice=宿泊料金（最低）
maxPrice=宿泊料金（最大）
…
# JavaBeanValidation標準のバリデーションルールでのエラーメッセージの例
jakarta.validation.constraints.NotBlank.message={0}は必須入力項目です。
…
# 本機能で提供する独自の単項目チェックルールでのエラーメッセージの例
…
jp.or.kyoukaikenpo.kenpoapp.fw.web.validation.FileRequired.message=ファイル{0}は必須です。
jp.or.kyoukaikenpo.kenpoapp.fw.common.validation.ZipCode.message={0}は郵便番号が不正です。
jp.or.kyoukaikenpo.kenpoapp.fw.common.validation.Number.message={0}は半角数字で入力してください。
jp.or.kyoukaikenpo.kenpoapp.fw.common.validation.MaxStringLength.message={0}は{value}文字以下で入力してください。
# 相関項目チェックに関する入力エラー
w.A01.2001={0}と{1}の値が一致しません。
…
# 情報メッセージ、業務エラー、システムエラー時のメッセージの例
i.A01.0001=ツアーの予約（予約番号:{0}）が完了しました。
w.A01.5001=入力エラーが発生しました。
w.B01.8001=ホテル情報[id={0}]の登録に失敗しました。
e.comn.9001=システムエラーが発生しました。
…
```

### メッセージの取得

本システムの場合、集約例外ハンドリングやロギングといったソフトウェアフレームワーク機能を利用することで、業務開発者が直接メッセージを取得するケースは少ない。しかし、例えば、集約例外ハンドリングに対するエラーレスポンス作成時に本機能を利用してメッセージ取得する処理を実装することがある。詳細は、「FW_J_BACKEND_06 集約例外ハンドリング」を参照すること。ここでは、メッセージIDからメッセージを取得する一番簡単な利用例を以下に示す。

#### メッセージIDよりメッセージを取得する例

```java
package jp.or.kyoukaikenpo.kenpoapp.app.api.common;

import java.util.Locale;
import lombok.RequiredArgsConstructor;
import org.springframework.context.MessageSource;

@RequiredArgsConstructor
public class SampleComponent {

    // MessageSourceをDI
    private final MessageSource messageSource;

    public String execute() {
        //メッセージID i.ex.0001(この例では別途定数定義)のメッセージ取得
        String message = getMessageById(MessageIds.I_EX_0001);
        return message;
    }

    /**
     * メッセージIDよりメッセージ文言を取得する.
     *
     * @param messageId メッセージID
     * @return メッセージ
     */
    private String getMessageById(String messageId) {
        return messageSource.getMessage(messageId, null, Locale.getDefault());
    }
}
```

#### メッセージID、メッセージのプレースホルダを渡す例

```java
package jp.or.kyoukaikenpo.kenpoapp.app.api.common;

import java.util.Locale;
import lombok.RequiredArgsConstructor;
import org.springframework.context.MessageSource;

@RequiredArgsConstructor
public class SampleComponent {

    // MessageSourceをDI
    private final MessageSource messageSource;

    public String execute() {
        //メッセージID i.ex.0002(この例では別途定数定義)のメッセージ取得
        String message = getMessageByIdWithArgs(MessageIds.I_EX_0002, "aaa", "bbb");
        return message;
    }

    /**
     * メッセージID、プレースホルダよりメッセージ文言を取得する.
     *
     * @param messageId メッセージID
     * @return メッセージ
     */
    private String getMessageByIdWithArgs(String messageId, Object... args) {
        return messageSource.getMessage(messageId, args, Locale.getDefault());
    }
}
```

### message-id-mapping.propertiesの作成

```properties
# 「“mapping.” + 内部メッセージID」=「外部メッセージID」の形式で指定
mapping.i.A01.0001=I_XXX_0001
mapping.w.A01.5001=E_XXX_0001
mapping.e.comn.9001=F_XXX_0001
```

message-id-mapping.propertiesの例を以下に示す。

### 外部メッセージIDの取得

MessageMappingインタフェースを使った外部メッセージIDの取得の例を以下に示す。

```java
package jp.or.kyoukaikenpo.kenpoapp.app.api.common;

import jp.or.kyoukaikenpo.kenpoapp.fw.common.message.MessageMapping;
import lombok.RequiredArgsConstructor;

@RequiredArgsConstructor
public class SampleComponent {

    // MessageMappingをDI
    private final MessageMapping messageMapping;

    /**
     * 外部メッセージIDを取得する.
     *
     * @return 外部メッセージID
     */
    private String execute() {
        String messageId = MessageIds.W_EX_0001;
        //内部メッセージID w.ex.0001に対して、message-id-mapping.propertiesに
        //定義した外部メッセージIDを返却
        String externalMessageId = messageMapping.getExternalMessageId(messageId);
        return externalMessageId;
    }
}
```

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

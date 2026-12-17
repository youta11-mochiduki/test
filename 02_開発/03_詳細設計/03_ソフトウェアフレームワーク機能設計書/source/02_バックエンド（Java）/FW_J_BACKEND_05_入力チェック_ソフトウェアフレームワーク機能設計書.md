# ソフトウェアフレームワーク機能設計書（FW_J_BACKEND_05：入力チェック）

## 機能概要

### 概要

ユーザーが画面入力した値や外部システムから受信したWeb APIの電文、ファイル等に含まれる値の妥当性について検証する機能を提供する。

#### 入力チェックの分類

入力チェックは、単項目チェック、相関項目チェックに分類される。\
本機能では、それぞれのチェックに対応したAPIを提供する。

| 分類 | 説明 | 例 |
| --- | --- | --- |
| 単項目チェック | 単一のフィールドで完結するチェック | ・必須チェック<br>・桁数チェック |
| 相関項目チェック | 複数のフィールドを比較するチェック | ・開始日と終了日のチェック<br>・条件付き必須チェック |

なお、DB照会を伴う業務条件の判定は、入力チェックでは行わず、原則として業務サービスで行う。

#### 入力エラーメッセージ表示

オンライン処理の場合、「FW_J_BACKEND_06 集約例外ハンドリング」機能と連携し、入力エラー内容を、Web APIのレスポンスとして返却する。画面がある場合には、「FW_S_WEBFRONT_11 集約例外ハンドリング（フロントエンド）」機能と連携し、業務APが実装する画面上にエラーメッセージを表示する。\
また、バッチ処理の場合は、「FW_J_BACKEND_06 集約例外ハンドリング」と連携し、入力エラー内容をエラーログとして出力する。\
詳細は、各機能の設計書を参照のこと。

#### 縮退対象文字

国税庁のJIS縮退マップに掲載されているJIS X 0213 1区・2区の非漢字のうち、TERASOLUNA Server Frameworkが提供するコードポイントと異なる文字を抽出し、縮退対象文字として定義する。

### API一覧

#### 単項目チェック

ライブラリの標準機能（Java Bean Validation）の仕組みを利用して、電文、ファイル等に対応するJavaのBeanクラス（ResourceクラスやDTOクラス等）のフィールドに、Javaのアノテーションを付与し宣言的なルールとして記載することでバリデーションを実行できるAPIを提供する。\
単項目チェックのAPI一覧を以下に示す。

※日付チェックに関しては、入力値をSpring Framework標準の@DateTimeFormatによりパースする方針のため、実装しない。詳細は、[Spring Framework標準の@DateTimeFormatのJavadoc](https://spring.pleiades.io/spring-framework/docs/current/javadoc-api/org/springframework/format/annotation/DateTimeFormat.html)を参照のこと。

| API名（論理） | API名（物理）　アノテーション | チェック内容 |
| --- | --- | --- |
| 必須（入力） | @NotBlank | 文字列型にて必須であること<br>※半角スペースのみやブランクを許容しない |
| 必須（入力） | @NotNull | 文字列型以外の場合に利用する |
| 必須（選択） | @NotNull | 選択項目が1つ以上選択されていること |
| 必須（ファイル） | @FileRequired | ファイルが1つ以上選択されていること |
| 固定文字列長 | @FixedStringLength | 入力文字列が指定の文字列長であること |
| 最大文字列長 | @MaxStringLength | 入力文字列が指定の文字列長以内であること |
| 最小文字列長 | @MinStringLength | 入力文字列が指定の文字列長以上であること |
| 空ファイル | @FileNotEmpty | 添付ファイルの容量が0バイトより大きい値であること |
| ファイルサイズ | @MaxFileSize | 添付ファイルの容量が指定の値以下であること |
| 拡張子 | @FileExtension | 添付ファイルの拡張子が指定された拡張子であること |
| メールアドレス | @KenpoAppEmail | |
| 郵便番号 | @ZipCode | 「xxx-xxxx」形式であること |
| 日付（実日付） | 日付型への変換を行う | ※1 |
| 日付（実日付） | @DateString | 日付形式の文字列が入力されていること |
| 数値 | 数値型への変換を行う | ※1 |
| 最大値 | @Max | 指定した最大値より大きな値が入力されて<br>いないこと |
| 最小値 | @Min | 指定した最小値より小さな値が入力されて<br>いないこと |
| 範囲内 | @Range | 指定した範囲内の値が入力されていること |
| 半角英字 | @HalfWidthAlphabet | 入力文字列が半角英字であること |
| 半角数字 | @Number | 入力文字列が半角数字であること |
| 半角英数字 | @HalfWidthAlphabetNumber | 入力文字列が半角英数字であること |
| 半角英数記号 | @HalfWidthAlphabetNumberSymbol | 入力文字列が半角英数記号であること |
| 半角カナ | @HalfWidthKana | 入力文字列が半角カナ文字であること |
| 全角カナ | @FullWidthKana | 入力文字列が全角カナ文字であること |
| 正規表現 | @Pattern | 指定した正規表現でチェックができること |
| 全角文字列<br>（記号を除く） | @FullWidthNoSymbol | 入力文字列が全角文字列（記号除く）であること<br>※長音記号、々、〆は許可 |
| 全角 | @FullWidth | 入力文字列が全角（文字列または記号）であること |
| 印字可能ASCII | @PrintableASCII | 印字可能なASCII文字であること |
| 使用可能文字 | @KenpoAppCharacterSet | 本システムで取り扱う文字列・記号であること |
| 使用可能文字（縮退対象文字を含む） | ※2 | 本システムで取り扱う文字列・記号であること<br>（縮退対象文字を含む） |

※1 JSONパラメータの数値型または日付型への変換はJacksonにより自動で行われるため、明示的な変換処理の実装は不要。\
※2 @KenpoAppCharacterSetWithVariantsは、既存の@KenpoAppCharacterSetと同等の文字集合に加え、縮退対象文字を許容する。既存処理への影響を避けるため、@KenpoAppCharacterSetの定義は変更しない。なお、本アノテーションでは文字変換は行わない。JIS X 0213内文字への変換が必要な場合は、「FW_J_BACKEND_18 文字列ユーティリティ」のJapaneseStringUtils.toJisX0213NoVariants(String)を利用する。

#### 相関項目チェック

ライブラリの標準機能（Spring Validator）が提供するAPIを利用する。\
詳細は「[3.1](#api仕様)[API仕様](#api仕様)」を参照すること。

## プログラム概要

### 利用ライブラリ

本機能ではBean Validationを利用した入力チェックを行う基盤を提供する。\
標準的なvalidation機能については、Springの標準機能とHibernate Validatorで提供する。また、カスタム単項目チェックの実装はライブラリを拡張して使用する。\
相関項目チェックではSpring Validatorを使用する。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot:spring-boot-starter-validation | Bean Validationを実現するためのライブラリ。 |
| jakarta.validation:jakarta.validation-api | Bean Validation のインタフェース、アノテーションを提供するライブラリ。 |
| org.hibernate.validator:hibernate-validator | Javaの Bean Validation 仕様の実装であり、Javaオブジェクトのバリデーションを行うためのライブラリ。 |
| org.terasoluna.gfw:terasoluna-gfw-codepoints | TERASOLUNAが提供するコードポイント集合のライブラリ。 |

### コンポーネント構成

```mermaid
flowchart LR
    subgraph MAIN[" "]
        direction LR
        subgraph BIZ["業務ロジック"]
            RES["（Resourceクラス）"]:::biz
        end
        subgraph FW["ソフトウェアフレームワーク機能"]
            subgraph NEW["新規で実装するAPI"]
                COMMON["jp.or.kyoukaikenpo.kenpoapp.fw<br>.common.validation"]:::newApi
                WEB["jp.or.kyoukaikenpo.kenpoapp.fw<br>.web.validation"]:::newApi
            end
            subgraph LIB["外部から提供されているライブラリ"]
                JAK["jakarta.validation"]:::lib
                HV["org.hibernate.validator"]:::lib
                CP["org.terasoluna.gfw.codepoints"]:::lib
            end
        end
        RES --> COMMON
        RES --> WEB
        RES --> JAK
        RES --> HV
        COMMON --> JAK
        COMMON --> HV
        COMMON --> CP
        WEB --> JAK
        BIZ ~~~ FW
    end
    subgraph LEG["凡例"]
        direction LR
        L1["新規で実装するAPI"]:::newApi
        L2["外部から提供されているライブラリ"]:::lib
        L3["ソフトウェアフレームワーク（実装）"]:::impl
        L4["業務コンポーネント（実装）"]:::biz
    end
    MAIN ~~~ LEG

    classDef biz fill:#A9D18E,stroke:#000000,color:#000000
    classDef impl fill:#FFC000,stroke:#000000,color:#000000
    classDef newApi fill:#FFC000,stroke:#C00000,stroke-width:2px,stroke-dasharray:6 3,color:#000000
    classDef lib fill:#FFFFFF,stroke:#002060,stroke-width:2px,stroke-dasharray:6 3,color:#000000
    style NEW fill:none,stroke:#C00000,stroke-width:2px,stroke-dasharray:6 3
    style LIB fill:none,stroke:#002060,stroke-width:2px,stroke-dasharray:6 3

    classDef invisible fill:transparent,stroke:transparent,color:transparent;
    class MAIN invisible
```

| コンポーネント | 説明 |
| --- | --- |
| jakarta.validation | Bean Validation のインタフェース、アノテーションを提供するライブラリ。 |
| org.hibernate.validator | Javaの Bean Validation 仕様の実装であり、Javaオブジェクトのバリデーションを行うためのライブラリ。 |
| org.terasoluna.gfw.codepoints | TERASOLUNAが提供するコードポイント集合のライブラリ。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.common.validation | 本プロジェクトで独自に実装・拡張した入力チェックのライブラリ。オンライン・バッチの両方から利用するチェックを実装。 |
| jp.or.kyoukaikenpo.kenpoapp.fw.web.validation | 本プロジェクトで独自に実装・拡張した入力チェックのライブラリ。ファイルアップロード関連のチェックを実装。 |

### 実現方式

#### 標準機能で提供されている単項目チェック

特に記載すべき事項なし。

#### カスタム単項目チェック

カスタムで実現するバリデーションは、実現方式が2パターン存在する。

##### バリデーションロジックをコーディングして実装

アノテーション定義をアノテーションインターフェース、バリデーションロジックをバリデータクラスとして作成する。\
以下のアノテーションが対象となる。

- @DateString
- @FixedStringLength
- @MaxStringLength
- @MinStringLength
- @FileNotEmpty
- @MaxFileSize
- @FileExtension
- @FileRequired

##### 既存アノテーションを拡張して実装

アノテーションインターフェースのみを作成し、@Patternを拡張して実装する。\
正規表現でチェックを実装するものが対象となる。

- @KenpoAppEmail
- @ZipCode
- @HalfWidthAlphabet
- @Number
- @HalfWidthAlphabetNumber
- @HalfWidthAlphabetNumberSymbol
- @HalfWidthKana
- @FullWidthKana
- @PrintableASCII

    このうち、@KenpoAppEmailは、Eメールアドレスの形式をチェックするルールであるが、Bean Validationでも提供される類似のルール@Emailがある。後述する「[3.3利用を避ける標準機能のチェックルール](#利用を避ける標準機能のチェックルール)」で記載の通り、@Emailは、厳密にRFC2822に準拠していることをチェックするものではないことが知られている一方、実際には利用されているEメールアドレスは、RFC2822に準拠しないものも利用されている現状があることから、本システムでは、以下の正規表現にマッチするかをチェックする。このルールは、「FW_S_WEBFRONT_05 入力チェック」機能による、クライアント側のルールと同様にしている。

    ```
    ^((\[\\w\\-+\]+(?:\\.\[\\w\\-+\]+)\*)@((?:\[\\w-\]+\\.)\*\\w\[\\w-\]{0,})\\.(\[a-z\]{2,}(?:\\.\[a-z\]{2})?))?\$
    ```

    なお、前述の半角英数、半角英数記号、半角カナ、全角カナ、印刷可能ASCIIといった文字種をチェックする実現方式は、クライアントとチェック内容を合わせやすくするため、「FW_S_WEBFRONT_05 入力チェック」での実現が可能な正規表現（@Pattern）を使うこととした。全角、使用可能文字チェックについては、クライアント側でのコードポイントの管理実装が煩雑となることや、比較的入力可能な範囲が広くIMEの特性から入力誤りが少ないことなどから、ユーザビリティに大きく影響しないため、CodePointsを使ったサーバ側のみチェック機能を提供する。

- @FullWidthNoSymbol

    全角、使用可能文字チェックルールは、「FW_J_BACKEND_18 文字列ユーティリティ」の機能（[TERASOLUNA Server Frameworkの文字列処理機能](https://terasolunaorg.github.io/guideline/5.2.1.RELEASE/ja/ArchitectureInDetail/GeneralFuncDetail/StringProcessing.html#stringprocessinghowtousecodepoints)）を利用し独自のCodePointsクラスを定義し、TERASOLUNAのライブラリで標準提供されるCodePointsを組み合わせて文字集合を規定し、@ConsistOfを利用した文字集合のチェックを行う。

    全角文字列（記号を除く）の範囲として、以下を対象とする。

    | 対象文字集合 | CodePointsの実現方法 | 定義クラス |
    | --- | --- | --- |
    | 改行文字<br>（0x000A、0x000D） | TERASOLUNAの文字集合クラスを利用 | CRLFクラス |
    | 全角英数字<br>（JIS X 0208 3区） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0208_LatinLettersクラス |
    | 全角ひらがな<br>（JIS X 0208 4区） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0208_Hiraganaクラス |
    | 全角カタカナ<br>（JIS X 0208 5区） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0208_Katakanaクラス |
    | 全角ギリシャ文字<br>（JIS X 0208 6区） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0208_GreekLettersクラス |
    | 全角キリル文字<br>（JIS X 0208 7区） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0208_CyrillicLettersクラス |
    | JIS第1水準～<br>第4水準漢字（※1） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0213_Kanji.classクラス |
    | JIS X 0213追加非漢字の全角文字（※2） | 本システムでのカスタム文字集合クラスを実装 | JIS_X_0213_AdditionalFullWidthChrクラス |
    | 長音<br>（0x30FC「ー」） | 本システムでのカスタム文字集合クラスを実装 | CustomFullWidthChrクラス |
    | 繰り返し<br>（0x3005「々」） | 本システムでのカスタム文字集合クラスを実装 | CustomFullWidthChrクラス |
    | 締め<br>（0x3006「〆」） | 本システムでのカスタム文字集合クラスを実装 | CustomFullWidthChrクラス |
    | 特殊なカタカナ<br>（「ㇰ」「ヹ」など）<br>（※3） | 本システムでのカスタム文字集合クラスを実装 | CustomFullWidthChrクラス |

    （※1）JIS第1水準漢字（JIS X 0208 16～47区）、第2水準漢字（JIS X 0208 48～84区)、第3水準漢字（JIS X 0213 1面14～15、47区、84～94区）、第4水準漢字（JIS X 0213 2面)を指す。\
    （※2）1面4区（特殊ひらがな）、5区（特殊カタカナ）、6～7区（各種記号）のJIS X 0213追加非漢字を指す。なお、4区、5区の合成文字（例：「か゚」（「か」に半濁点）は、「U+30AB」「U+309A2」コードポイントをもとに定義されるので、）それぞれのコードポイントを許容するように実装\
    （※3）CustomFullWidthChrクラスは、全角文字列（記号を除く）チェック用に、既存のCodePointクラスを利用してしまうと、記号の文字が混在するため、以下の記号以外の文字を個別に定義している。

    ```
    - 0x3005「々」(01-01-25)
    - 0x3006「〆」(01-01-26)
    - 0x30fc 「ー」(01-01-28)
    - 0x31f0 「ㇰ」(01-06-78)
    - 0x31f1 「ㇱ」(01-06-79)
    - 0x31f2 「ㇲ」(01-06-80)
    - 0x31f3 「ㇳ」(01-06-81)
    - 0x31f4 「ㇴ」(01-06-82)
    - 0x31f5 「ㇵ」(01-06-83)
    - 0x31f6 「ㇶ」(01-06-84)
    - 0x31f7 「ㇷ」(01-06-85)
    - 0x31f8 「ㇸ」(01-06-86)
    - 0x31f9 「ㇹ」(01-06-87)
    - 0x31F7, 0x309A 「ㇷ゚」(01-06-88) ※合成文字
    - 0x31fa 「ㇺ」(01-06-89)
    - 0x31fb 「ㇻ」(01-06-90)
    - 0x31fc 「ㇼ」(01-06-91)
    - 0x31fd 「ㇽ」(01-06-92)
    - 0x31fe 「ㇾ」(01-06-93)
    - 0x31ff 「ㇿ」(01-06-94)
    - 0x30f7 「ヷ」(01-07-82)
    - 0x30f8 「ヸ」(01-07-83)
    - 0x30f9 「ヹ」(01-07-84)
    - 0x30fa 「ヺ」(01-07-85)
    ```

- @FullWidth

    全角（文字列または記号）の範囲として以下を対象とする。

    | 対象文字集合 | CodePointsの実現方法 | 定義クラス |
    | --- | --- | --- |
    | 改行文字<br>（0x000A、0x000D） | TERASOLUNAの文字集合クラスを利用 | CRLFクラス |
    | 全角特殊文字<br>（JIS X 0208 1-2区） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0208_SpecialCharsクラス |
    | 全角英数字<br>（JIS X 0208 3区） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0208_LatinLettersクラス |
    | 全角ひらがな<br>（JIS X 0208 4区） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0208_Hiraganaクラス |
    | 全角カタカナ<br>（JIS X 0208 5区） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0208_Katakanaクラス |
    | 全角ギリシャ文字<br>（JIS X 0208 6区） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0208_GreekLettersクラス |
    | 全角キリル文字<br>（JIS X 0208 7区） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0208_CyrillicLettersクラス |
    | 罫線素片<br>（JIS X 0208 8区） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0208_BoxDrawingCharsクラス |
    | JIS第1水準～<br>第4水準漢字（※1） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0213_Kanji.classクラス |
    | JIS X 0213追加非漢字の全角文字（※2） | 本システムでのカスタム文字集合クラスを実装 | JIS_X_0213_AdditionalFullWidthChrクラス |
    | JIS X 0213追加非漢字の記号（※3） | 本システムでのカスタム文字集合クラスを実装 | JIS_X_0213_AdditionalSymbolクラス |
    | JIS X 0213追加非漢字のその他文字（※4） | 本システムでのカスタム文字集合クラスを実装 | JIS_X_0213_AdditionalChrクラス |

    （※1）JIS第1水準漢字（JIS X 0208 16～47区）、第2水準漢字（JIS X 0208 48～84区)、第3水準漢字（JIS X 0213 1面14～15、47区、84～94区）、第4水準漢字（JIS X 0213 2面)を指す。\
    （※2）1面4区（特殊ひらがな）、5区（特殊カタカナ）、6～7区（各種文字、特殊カタカナ等）のJIS X 0213追加非漢字を指す。なお、合成文字（例：「か゚」（「か」に半濁点）は、「U+30AB」「U+309A2」コードポイントをもとに定義されるので、）が含まれるケースがあり、それぞれのコードポイントを許容するように実装する。\
    （※3）1面2～3区（各種記号）、8区（各種記号）、12～13区（各種数字記号）のJIS X 0213追加非漢字を指す。\
    （※4）1面9～11区（西欧系各種文字・記号）のJIS X 0213追加非漢字を指す。

- @KenpoAppCharacterSet

    本システムで取り扱う文字集合として、以下を対象とする。

    | 対象文字集合 | CodePointsの実現方法 | 定義クラス |
    | --- | --- | --- |
    | ASCII制御文字<br>(0x0000-0x001F、0x007F) | TERASOLUNAの文字集合クラスを利用 | ASCIIControlCharsクラス |
    | ASCII印字可能文字<br>(0x0020-0x007E) | TERASOLUNAの文字集合クラスを利用 | ASCIIPrintableCharsクラス |
    | 改行文字<br>(0x000A、0x000D) | TERASOLUNAの文字集合クラスを利用 | CRLFクラス |
    | 半角カタカナ<br>（JIS X 0201 カタカナ） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0201_Katakanaクラス |
    | 半角英数字<br>（JIS X 0201 Latin文字） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0201_LatinLettersクラス |
    | 全角特殊文字<br>（JIS X 0208 1-2区） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0208_SpecialCharsクラス |
    | 全角英数字<br>（JIS X 0208 3区） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0208_LatinLettersクラス |
    | 全角ひらがな<br>（JIS X 0208 4区） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0208_Hiraganaクラス |
    | 全角カタカナ<br>（JIS X 0208 5区） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0208_Katakanaクラス |
    | 全角ギリシャ文字<br>（JIS X 0208 6区） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0208_GreekLettersクラス |
    | 全角キリル文字<br>（JIS X 0208 7区） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0208_CyrillicLettersクラス |
    | 罫線素片<br>（JIS X 0208 8区） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0208_BoxDrawingCharsクラス |
    | JIS第1水準～<br>第4水準漢字（※1） | TERASOLUNAの文字集合クラスを利用 | JIS_X_0213_Kanji.classクラス |
    | JIS X 0213追加非漢字の全角文字（※2） | 本システムでのカスタム文字集合クラスを実装 | JIS_X_0213_AdditionalFullWidthChrクラス |
    | JIS X 0213追加非漢字の記号（※3） | 本システムでのカスタム文字集合クラスを実装 | JIS_X_0213_AdditionalSymbolクラス |
    | JIS X 0213追加非漢字のその他文字（※4） | 本システムでのカスタム文字集合クラスを実装 | JIS_X_0213_AdditionalChrクラス |

    （※1）JIS第1水準漢字（JIS X 0208 16～47区）、第2水準漢字（JIS X 0208 48～84区)、第3水準漢字（JIS X 0213 1面14～15、47区、84～94区）、第4水準漢字（JIS X 0213 2面)を指す。\
    （※2）1面4区（特殊ひらがな）、5区（特殊カタカナ）、6～7区（各種文字、特殊カタカナ等）のJIS X 0213追加非漢字を指す。なお、合成文字（例：「か゚」（「か」に半濁点）は、「U+30AB」「U+309A2」コードポイントをもとに定義されるので、）が含まれるケースがあり、それぞれのコードポイントを許容するように実装する。\
    （※3）1面2～3区（各種記号）、8区（各種記号）、12～13区（各種数字記号）のJIS X 0213追加非漢字を指す。\
    （※4）1面9～11区（西欧系各種文字・記号）のJIS X 0213追加非漢字を指す。

- @KenpoAppCharacterSetWithVariants

    本システムで取り扱う文字集合として、以下を対象とする。

    | 対象文字集合 | CodePointsの実現方法 | 定義クラス |
    | --- | --- | --- |
    | @KenpoAppCharacterSetと同等の文字集合 | @KenpoAppCharacterSetの<br>定義に準ずる | @KenpoAppCharacterSetの定義に準ずる |
    | 縮退対象文字（※1） | 本システムでのカスタム文字集合クラスを実装 | JIS_X_0213_AdditionalVariants<br>クラス |

    （※1）JIS_X_0213_AdditionalVariantsクラスは、縮退対象文字として以下を定義する。

    ```
    - 0x2015「―」（01-01-29）
    - 0xFF3C「＼」（01-01-32）
    - 0xFF5E「～」（01-01-33）
    - 0x2225「∥」（01-01-34）
    - 0xFF0D「－」（01-01-61）
    - 0xFFE0「￠」（01-01-81）
    - 0xFFE1「￡」（01-01-82）
    - 0xFFE2「￢」（01-02-44）
    ```

#### 相関項目チェック

なし。

## 機能詳細

### API仕様

以下に、単項目チェックおよび相関項目チェックで使用するAPIの仕様を記載する。\
一部のルールは、ライブラリの標準機能をそのまま利用する。標準機能の詳細については、[Bean Validationのドキュメント](https://docs.spring.io/spring-framework/reference/core/validation/beanvalidation.html)、[Hibernate Validatorの公式ドキュメント](https://hibernate.org/validator/documentation/)を参照のこと。

#### 単項目チェック

| ルール | アノテーション | チェック内容 | 標準機能利用 |
| --- | --- | --- | --- |
| 必須（入力） | @NotBlank<br>(jakarta.validation.constraints.NotBlank) | | Bean Validation |
| 必須（入力） | @NotNull<br>(jakarta.validation.constraints.NotNull) | nullでないこと<br>（文字列以外） | Bean Validation |
| 必須（選択） | @NotNull<br>(jakarta.validation.constraints.NotNull) | nullでないこと | Bean Validation |
| 必須（ファイル） | @FileRequired | ファイルが1つ以上選択されていること | カスタム |
| 固定文字列長 | @FixedStringLength | 指定の文字列長であること<br>※サロゲートペア対応 | カスタム |
| 最大文字列長 | @MaxStringLength | 指定の文字列長以内であること<br>※サロゲートペア対応 | カスタム |
| 最小文字列長 | @MinStringLength | 指定の文字列長以上であること<br>※サロゲートペア対応 | カスタム |
| 空ファイル | @FileNotEmpty | 添付ファイルの容量が0バイトより大きいこと | カスタム |
| ファイルサイズ | @MaxFileSize | 添付ファイルの容量が指定の値以下であること（MiB単位で指定） | カスタム |
| 拡張子 | @FileExtension | 添付ファイルの拡張子が指定されたものであること<br>※配列形式で指定：{extension1, extension2, …} | カスタム |
| メールアドレス | @KenpoAppEmail | メールアドレスの形式として正しく、全角文字が含まれないこと | カスタム |
| 郵便番号 | @ZipCode | 郵便番号形式（ハイフンあり）であること | カスタム |
| 日付（実日付）<br>※文字列の場合 | @DateString | 日付形式が正しく、かつ存在する日付であること<br>形式：uuuu-MM-dd | カスタム |
| 最大値 | @Max<br>(jakarta.validation.constraints.Max) | 指定の値以下であること | Bean Validation |
| 最小値 | @Min<br>(jakarta.validation.constraints.Min) | 指定の値以上であること | Bean Validation |
| 範囲内 | @Range<br>(org.hibernate.validator.constraints.Range) | 指定の値の範囲内であること | Hibernate Validator |
| 半角英字 | @HalfWidthAlphabet | 半角英字のみであること | カスタム |
| 半角数字 | @Number | 半角数字のみであること | カスタム |
| 半角英数字 | @HalfWidthAlphabetNumber | 半角英数字のみであること | カスタム |
| 半角英数記号 | @HalfWidthAlphabetNumberSymbol | 半角英数記号のみであること | カスタム |
| 半角カナ | @HalfWidthKana | 半角カナのみであること | カスタム |
| 全角カナ | @FullWidthKana | 全角カナのみであること | カスタム |
| 正規表現 | @Pattern<br>(jakarta.validation.constraints.Pattern) | 正規表現で示した値であること | Bean Validation |
| 全角文字列 | @FullWidthNoSymbol | 全角文字列（記号除く）のみであること<br>※長音記号、「々」「〆」は許可 | カスタム |
| 全角 | @FullWidth | 全角（文字列または記号）であること | カスタム |
| 印字可能ASCII | @PrintableASCII | 印字可能なASCII文字であること | カスタム |
| 使用可能文字 | @KenpoAppCharacterSet | 本システムで取り扱う文字列のみであること | カスタム |
| 使用可能文字（縮退対象文字を含む） | @KenpoAppCharacterSetWithVariants | 本システムで取り扱う文字列・記号のみであること（縮退対象文字を含む） | カスタム |

#### 相関項目チェック

Springの標準機能が提供するorg.springframework.validation.Validatorインタフェースを利用する。オンラインAPについては、[TERASOLUNA Server Frameworkのガイドライン](https://terasolunaorg.github.io/guideline/current/ja/ArchitectureInDetail/WebApplicationDetail/Validation.html#spring-validator)を参照のこと。なお、バッチAPの場合は、org.springframework.validation.Validator をラップしてorg.springframework.batch.item.validator.SpringValidatorを利用することができる。詳細は[TERASOLUNA Batch Frameworkのガイドライン](https://terasoluna-batch.github.io/guideline/current/ja/Ch06_InputValidation.html#Ch06_InputValidation)を参照のこと。

### プロパティ/環境変数

なし。

### メッセージ定義

入力エラーのメッセージはメッセージプロパティファイルに定義する。\
メッセージの定義方法は、「FW_J_BACKEND_10 メッセージ管理」機能に基づき、messages.propertiesに記載する。詳細は「FW_J_BACKEND_10 メッセージ管理」のソフトウェアフレームワーク機能設計書を参照すること。

メッセージキーの解決はSpringのルールに準拠し、項目ごとにメッセージをカスタマイズするなど柔軟に設定できる。ルールの詳細は、[DefaultMessageCodeResolverの公式ドキュメント](https://docs.spring.io/spring-framework/docs/current/javadoc-api/org/springframework/validation/DefaultMessageCodesResolver.html)を参照のこと。メッセージにはアノテーションの属性名を指定することで値を埋め込むことができる。

カスタムアノテーションのメッセージキーを以下に示す。メッセージキーはパッケージ(common or web)により異なる。

- commonの場合： jp.or.kyoukaikenpo.kenpoapp.fw.common.validation.XXX.message
  - 例) メールアドレス： jp.or.kyoukaikenpo.kenpoapp.fw.common.validation.KenpoAppEmail.message
- webの場合： jp.or.kyoukaikenpo.kenpoapp.fw.web.validation.XXX.message
  - 例) 空ファイル：jp.or.kyoukaikenpo.kenpoapp.fw.web.validation.FileNotEmpty.message

| 入力チェック | メッセージキー | 利用可能なプレースホルダ |
| --- | --- | --- |
| 固定文字列長 | FixedStringLength | {0}: フィールド名<br>{value}: 文字列長 |
| 最大文字列長 | MaxStringLength | {0}: フィールド名<br>{value}: 文字列長 |
| 最小文字列長 | MinStringLength | {0}: フィールド名<br>{value}: 文字列長 |
| メールアドレス | KenpoAppEmail | {0}: フィールド名 |
| 郵便番号 | ZipCode | {0}: フィールド名 |
| 日付（実日付） | DateString | {0}: フィールド名 |
| 半角英字 | HalfWidthAlphabet | {0}: フィールド名 |
| 半角数字 | Number | {0}: フィールド名 |
| 半角英数字 | HalfWidthAlphabetNumber | {0}: フィールド名 |
| 半角英数記号 | HalfWidthAlphabetNumberSymbol | {0}: フィールド名 |
| 半角カナ | HalfWidthKana | {0}: フィールド名 |
| 全角カナ | FullWidthKana | {0}: フィールド名 |
| 全角文字列 | FullWidthSymbol | {0}: フィールド名 |
| 全角 | FullWidth | {0}: フィールド名 |
| 使用可能文字 | KenpoAppCharacterSet | {0}: フィールド名 |
| 使用可能文字<br>（縮退対象文字を含む） | KenpoAppCharacterSetWithVariants | {0}: フィールド名 |
| 印字可能ASCII | PrintableASCII | {0}: フィールド名 |
| 必須（ファイル） | FileRequired | {0}: フィールド名 |
| 空ファイル | FileNotEmpty | {0}: フィールド名 |
| ファイルサイズ | MaxFileSize | {0}: フィールド名<br>{value}: ファイルサイズ(MiB) |
| 拡張子 | FileExtension | {0}: フィールド名<br>{value}: 許可する拡張子 |

エラーメッセージの定義方法は、[TERASOLUNA Server Frameworkの開発ガイドライン](https://terasolunaorg.github.io/guideline/current/ja/ArchitectureInDetail/WebApplicationDetail/Validation.html#validation-message-def)も併せて参照するとよい。利用例（[4.4](#エラーハンドリング-1)[エラーメッセージの定義](#エラーハンドリング-1)）も参照すること。

### 利用を避ける標準機能のチェックルール

以下に標準機能として提供されるアノテーションのうち、利用を推奨しないものを列挙する。

| アノテーション | チェック内容 | 利用を推奨しない理由 |
| --- | --- | --- |
| @Size | 文字列の長さが範囲内であること | 本システムが扱う文字集合にはサロゲートペアが含まれており、@Sizeはサロゲートペアに対応した長さチェックができないため。 |
| @Future | 未来日であること | どの時点を基準日とするかは業務ロジックに依存する可能性があるため。 |
| @FutureOrPresent | 現在または未来日であること | どの時点を基準日とするかは業務ロジックに依存する可能性があるため。 |
| @Past | 過去日であること | どの時点を基準日とするかは業務ロジックに依存する可能性があるため。 |
| @PastOrPresent | 現在または過去日であること | どの時点を基準日とするかは業務ロジックに依存する可能性があるため。 |
| @Email | Eメールアドレスとして適切であること | 厳密にRFC2822に準拠していることチェックするものではなく、また、実際にはRFC2822に準拠しないEメールアドレスが利用されている現状がある。また、本システムでは、クライアントの入力チェックルールとチェック内容を合わせた実装を用意するため使用しないことした。 |
| @URL | URLとして妥当であること | java.net.URLを利用した実装であり、そちらでサポートしていないプロトコルは検証できないため。 |

## 利用例

### pom.xml

利用するライブラリの依存関係をpom.xmlに追加する必要がある。

```xml
<dependencies>
    <!-- カスタムライブラリ -->
    <dependency>
        <groupId>jp.or.kyoukaikenpo.kenpoapp</groupId>
        <artifactId>kenpoapp-fw-common</artifactId>
    </dependency>
    <dependency>
        <groupId>jp.or.kyoukaikenpo.kenpoapp</groupId>
        <artifactId>kenpoapp-fw-web</artifactId>
    </dependency>
</dependencies>
```

### オンラインAP

#### 単項目チェック

##### ライブラリで提供されている単項目チェック

利用例を以下に示す。

【Resourceクラス】

```Java
@Data
public class JobRequestResource implements Serializable {

    // omitted

    @NotBlank
    private String filePath;
}
```

【Controllerクラス】

```Java
@RestController
@RequestMapping("/job-request")
public class JobRequestController {

    // omitted

    @PostMapping
    public String create(
            @RequestBody @Validated JobRequestResource resource) {
        // omitted
    }
}
```

##### 本システムで提供するカスタム単項目チェック

以下にカスタム単項目チェックの利用例を示す。

###### 属性不要のアノテーション

属性不要とするアノテーションは、フィールドにアノテーションを付与するだけで利用可能となる。

【Resourceクラス】

```Java
@Data
public class JobRequestResource implements Serializable {

    // omitted

    @ZipCode
    private String zipCode;

    @NotNull
    @FileNotEmpty
    private MultipartFile attachment;
}
```

【Controllerクラス】

```Java
@RestController
@RequestMapping("/job-request")
public class JobRequestController {

    // omitted

    @PostMapping
    public String create(
            @RequestBody @Validated JobRequestResource resource) {
        // omitted
    }
}
```

###### 属性を必要とするアノテーション

カスタムアノテーションのうち、以下は属性を必要とする。

- @FileExtension
- @MaxFileSize
- @FixedStringLength
- @MaxStringLength
- @MinStringLength

以下にその利用例を示す。

【Resourceクラス】

```Java
@Data
public class JobRequestResource implements Serializable {

    // omitted

    @FixedStringLength(8)
    private String userId;

    @MaxStringLength(200)
    @MinStringLength(100)
    private String description;

    @FileExtension({"pdf", "xlsx"}) // 複数指定が可能
    @MaxFileSize(10) // MiB単位で指定
    private MultipartFile attachment;
}
```

【Controllerクラス】

```Java
@RestController
@RequestMapping("/job-request")
public class JobRequestController {

    // omitted

    @PostMapping
    public String create(
            @RequestBody @Validated JobRequestResource resource) {
        // omitted
    }
}
```

##### ネストしたクラスの単項目チェック

Resourceクラス内に別のResourceクラスをネストさせる場合、@Validを付与することで再帰的にバリデーションをすることができる。利用例を以下に示す。

【Resourceクラス】

```Java
@Data
public class JobRequestResource implements Serializable {

    // omitted

    @NotBlank
    private String filePath;

    @Valid
    private JobRequestDetails details;
}
```

##### バリデーションのグループ化

新規登録時はid項目のチェックは行わないが、更新時はid項目のチェックを行うといったように扱うResourceクラスは同じでもリクエストによって異なる入力チェックを行いたいケースがある。このような場合は、バリデーションのグループ化を行うことで実現できる。利用例を以下に示す。

【Resourceクラス】

```Java
@Data
public class JobRequestResource implements Serializable {

    // omitted

    public static interface Create {}

    public static interface Restart {}

    @NotBlank(groups = Restart.class)
    private String jobExecutionId;

    @NotBlank(groups = Create.class)
    private String filePath;

    @NotBlank
    @Size(min = 2, max = 2)
    private String receiptType;
}
```

【Controllerクラス】

```Java
@RestController
@RequestMapping("/job-request")
public class JobRequestController {

    // omitted

    @PostMapping
    public String create(
            @RequestBody @Validated({ Create.class, Default.class })
            JobRequestResource resource) {
        // omitted
    }

    @PostMapping("/restart")
    public String restart(
            @RequestBody @Validated({ Restart.class, Default.class })
            JobRequestResource resource) {
        // omitted
    }
}
```

#### 相関項目チェック

Spring Validator形式（org.springframework.validation.Validatorインタフェース実装）を利用した相関項目チェックの例を以下に示す。\
Bean Validation形式の相関チェックを実装する必要がある場合はAP基盤チームに相談すること。

【Validatorクラス】

```Java
@Component
public class FromAndToDateValidator implements Validator {

    @Override
    public boolean supports(Class<?> clazz) {
        return JobRequestResource.class.isAssignableFrom(clazz);
    }

    @Override
    public void validate(Object target, Errors errors) {
        if (errors.hasFieldErrors("fromDate")
                || errors.hasFieldErrors("toDate")) {
            return;
        }

        JobRequestResource resource = (JobRequestResource) target;
        ZonedDateTime fromDate = resource.getFromDate();
        ZonedDateTime toDate = resource.getToDate();

        if (fromDate == null || toDate == null) {
            return;
        }

        if (!toDate.isAfter(fromDate)) {
            errors.rejectValue("toDate",
                    MessageIds.W_EX_5003, // メッセージID
                    "終了日は開始日よりも未来日である必要があります"); // デフォルトメッセージ指定可
        }
    }
}
```

【Controllerクラス】

```Java
@RestController
@RequestMapping("/job-request")
@RequiredArgsConstructor
public class JobRequestController {

    // omitted

    private final FromAndToDateValidator fromAndToDateValidator;

    @InitBinder
    public void initBinder(WebDataBinder binder) {
        binder.addValidators(fromAndToDateValidator);
    }

    @PostMapping
    public String create(
            @RequestBody @Validated JobRequestResource resource) {
        // omitted
    }
}
```

#### URLのパスパラメータの入力チェック

前述のリクエストボディに対する入力チェックだけなく、URLのパスパラメータやクエリパラメータに対する入力チェックが可能である。\
以下では、パスパラメータに対する入力チェックの実装例を示す。

【RestControllerクラス】

```Java
@RestController
@RequestMapping("/api/v1/todos")
@RequiredArgsConstructor
public class TodoRestController {

    // omitted

    // URL: /api/v1/todos/{todoId}でパスパラメータtodoIdの入力チェックの例
    @GetMapping("{todoId}")
    @ResponseStatus(HttpStatus.OK)
    // パスパラメータに単項目チェックルールを付与
    public TodoResource getTodo(@PathVariable @HalfWidthAlphabetNumber String todoId) {
        Todo todo = todoService.findOne(todoId);
        return todoMapper.modelToResource(todo);
    }

    // omitted
}
```

なお、「FW_J_BACKEND_06 集約例外ハンドリング」機能により、パスパラメータに対する日本語のラベル名を指定しておくことで、エラーメッセージメッセージ内の{0}のプレースホルダをラベル名で置き換える。未指定の場合は、フィールド名（この例ではtodoIdという物理名）で表示される。

【messages.properties】

```properties
#フィールドのラベル名
todoId=Todo ID
# omitted

#バリデーションエラーメッセージ
com.example.fw.common.validation.HalfWidthAlphabetNumber.message={0}は半角英数字で入力してください。
# omitted
```

#### エラーハンドリング

RestController（Web APIの場合）では、業務側で固有のエラー処理をする必要がない場合は「FW_J_BACKEND_06 集約例外ハンドリング」機能で、@RestControllerAdvice等を使ってエラー時の応答の返却等のハンドリングを行うため、ErrorResponseCreatorインタフェースを実装し、業務AP共通でエラー時の応答を作成する処理を実装する。実装方法の詳細は、「FW_J_BACKEND_06 集約例外ハンドリング」機能のソフトウェアフレームワーク設計書を参照すること。

通常不要だが、特定の「機能」で業務個別のハンドリングする場合は、RestController内で@ExceptionHandlerを付与したメソッドを定義することで対応できる。以下に例を示す。

【RestControllerクラス】

```Java
@RestController
@RequestMapping("/job-request")
public class JobRequestController {

    // omitted

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<Object> handleMethodArgumentNotValid() {
        //入力チェックエラー時の処理
    }

    @ExceptionHandler(BindException.class)
    public ResponseEntity<Object> handleBindException() {
        //入力チェックエラー時の処理
    }

    @PostMapping
    public String create(
            @RequestBody @Validated JobRequestResource resource) {
        // omitted
    }
}
```

Controller（画面をサーバレンダリングするケース等）を使用する場合に、特定のリクエストハンドラメソッド内でハンドリングする場合は、BindingResult（またはErrors）オブジェクトを引数にとることで、入力チェックエラー時に例外がスローされなくなり、hasErrorsメソッドを使って入力チェックエラーかどうか判定できる。以下に例を示す。

【Controllerクラス】

```Java
@Controller
@RequestMapping("/job-request")
public class JobRequestController {

    // omitted

    @PostMapping
    public String create(
            @RequestBody @Validated JobRequestResource resource,
            BindingResult bindingResult) {
        if (bindingResult.hasErrors()) {
            //入力チェックエラー時の処理
            // omitted
        }
        // omitted
    }
}
```

### バッチAP

#### 単項目チェック

【Configクラス】

バッチの場合は、org.springframework.batch.item.validator.SpringValidatorを使えるようにBeanを定義する。以下に利用例を示す。

```Java
import org.springframework.batch.item.validator.SpringValidator;
// omitted

@Configuration
public class BatchConfig {

    // omitted

    @Bean
    public SpringValidator<?> validator(org.springframework.validation.Validator beanValidator) {
        SpringValidator<?> validator = new SpringValidator<>();
        validator.setValidator(beanValidator);
        return validator;
    }
}
```

【Recordクラス（DTOクラス）】

オンラインと同様に、ファイルレイアウトに対応するDTOであるRecordクラスに対してBean Validationのアノテーションを付与し入力チェックする。\
なお、エラーメッセージに出力するなどの目的で、ItemReaderで読み込まれたデータが何件目のデータなのかを取得したい場合は、RecordクラスにItemCountAwareインタフェースを実装する。Taskletからは、org.springframework.batch.item.validator.Validatorをインジェクションして利用する。

実装例は、[TERASOLUNA Batch Frameworkのドキュメント](https://terasoluna-batch.github.io/guideline/current/ja/Ch06_InputValidation.html#Ch06_InputValidation_HowToUse_defRules)を参照のこと。

```Java
@Data
// omitted
public class SampleRecord implements ItemCountAware {

    private int count;

    @NotBlank
    private String sampleId;

    // omitted

    // 現在何行目かをItemReaderでセットする
    @Override
    public void setItemCount(int count) {
        this.count = count;
    }
}
```

【Taskletクラス】

ソフトウェアフレームワーク機能では、何行目で失敗したか検知できないためValidationExceptionをキャッチし、Recordクラスが実装するItemCountAware#getItemCount()メソッドを呼び出してエラー発生した行番号を取得してWARNログを出力して障害解析しやすい状態にしておきリスローする。

```Java
@Component
@RequiredArgsConstructor
public class SampleTasklet implements Tasklet {

    // omitted

    @Qualifier("sampleReader")
    private final SingleItemPeekableItemReader<SampleRecord> reader;

    private final Validator<SampleRecord> validator;

    @Override
    public RepeatStatus execute(StepContribution contribution,
            ChunkContext chunkContext) throws Exception {
        // omitted

        ExecutionContext executionContext =
                stepExecution.getExecutionContext();
        reader.open(executionContext);

        while (reader.peek() != null) {
            SampleRecord item = reader.read();
            try {
                validator.validate(item);
            } catch (ValidationException e) {
                // レコードの何行目でエラーが発生したかログ出力しリスロー
                appLogger.warn(MessageIds.W_EX_2001, e, inputFileName, item.getCount());
                throw e;
            }
            // omitted
        }
    }
}
```

※ItemProcessorの場合も上記Taskletの例と同様、ValidatorをDIしてvalidateメソッドを呼び出せばよい。

#### 相関項目チェック

オンラインと同様の実装方法で、Springの標準機能が提供するorg.springframework.validation.Validatorインタフェースを利用する。\
ただし、バッチAPの場合は、単項目チェックと同様、org.springframework.validation.Validator をラップしてorg.springframework.batch.item.validator.SpringValidatorを利用する。

詳細は[TERASOLUNA Batch Frameworkのガイドライン](https://terasoluna-batch.github.io/guideline/current/ja/Ch06_InputValidation.html#Ch06_InputValidation)を参照のこと。

【Validator】

```Java
import org.springframework.validation.Validator;

@Component
public class TodoRecordCustomValidator implements Validator {

    @Override
    public boolean supports(Class<?> clazz) {
        return TodoRecord.class.isAssignableFrom(clazz);
    }

    @Override
    public void validate(Object target, Errors errors) {
        TodoRecord todoRecord = (TodoRecord) target;
        // 相関項目チェックを実装
    }
}
```

【Configクラス】

```Java
import org.springframework.batch.item.validator.SpringValidator;
// omitted

@Configuration
public class BatchConfig {

    // omitted

    // 相関項目入力チェックを行う場合、Validatorごとに個別のBean定義が必要
    @Bean
    SpringValidator<?> sampleRecordSpringValidator(Validator sampleRecordCustomValidator) {
        SpringValidator<?> springValidator = new SpringValidator<>();
        springValidator.setValidator(sampleRecordCustomValidator);
        return springValidator;
    }
}
```

#### ジョブパラメータの妥当性検証

ジョブパラメータチェックには、org.springframework.batch.core.JobParametersValidatorインタフェースを利用する。TERASOLUNAが提供するDefaultJobParametersValidatorクラスを利用するか、JobParametersValidatorインタフェースを独自に実装することでチェックが可能である。JobParametersValidatorについては[SpringのJobParametersValidatorのリファレンス](https://spring.pleiades.io/spring-batch/docs/current/api/org/springframework/batch/core/JobParametersValidator.html)および[TERASOLUNA Batch Framework開発ガイドライン – ジョブパラメータの妥当性検証](https://terasoluna-batch.github.io/guideline/current/ja/Ch04_JobParameter.html#Ch04_JobParameter_HowToUse_ParamsValidation)を参照すること。\
独自実装時には、チェック条件を満たさない場合にJobParametersInvalidExceptionがスローするように実装すること。

【JobParametersValidator実装クラス】

JobParametersInvalidExceptionコンストラクタの引数に指定したメッセージが、ログに出力される。

```Java
public class SampleJobParametersValidator implements JobParametersValidator {

    // omitted

    @Override
    public void validate(JobParameters parameters) {
        int fromNum = 0;
        int toNum = 0;
        Map<String, JobParameter> params = parameters.getParameters();
        try {
            // チェック対象のジョブパラメータを取得
            fromNum = Integer.parseInt(params.get("fromNum").getValue().toString());
            toNum = Integer.parseInt(params.get("toNum").getValue().toString());
        } catch (NumberFormatException e) {
            throw new JobParametersInvalidException("パラメータが数値ではありません。");
        }
        if (fromNum > toNum) {
            throw new JobParametersInvalidException("パラメータの大小関係が不正です。");
        }
    }
}
```

#### エラーハンドリング

バッチの入力チェックにおいて、チェックNGとなった場合、javax.validation.ValidationExceptionが自動でスローされる。\
しかし、入力ファイルの何行目でエラーになったかをログ出力するためには、ソフトウェアフレームワーク側では検知できないため、ValidationExceptionを一度キャッチし、Recordクラスからエラー発生した行番号を取得してログ出力した後にリスローする。

詳細は、「FW_J_BACKEND_06 集約例外ハンドリング」機能のソフトウェアフレームワーク機能設計書を参照すること。

```Java
@StepScope
@Component
@Slf4j
@RequiredArgsConstructor
public class Job001Tasklet implements Tasklet {

    private static final ApplicationLogger appLogger = LoggerFactory.getApplicationLogger(log);

    private final FlatFileItemReader<TodoRecord> todoListFileReader;

    // 単項目チェック用のValidator
    private final Validator<TodoRecord> validator;

    // 相関項目チェック用のValidator
    private final Validator<TodoRecord> todoRecordSpringValidator;

    // omitted

    @Override
    public RepeatStatus execute(StepContribution contribution, ChunkContext chunkContext) throws Exception {
        // omitted

        TodoRecord item;
        try {
            todoListFileReader.open(executionContext);
            while ((item = todoListFileReader.read()) != null) {
                try {
                    validator.validate(item); // 単項目チェック
                    todoRecordSpringValidator.validate(item); // 相関項目チェック
                } catch (ValidationException e) {
                    // レコードの何行目でエラーが発生したかログを出力しリスロー
                    appLogger.warn(MessageIds.W_EX_2001, e, inputFileName, item.getCount());
                    throw e;
                }
                // omitted
            }
        } finally {
            todoListFileReader.close();
        }
        return RepeatStatus.FINISHED;
    }
}
```

### エラーメッセージの定義

Bean Validationのアノテーションごとにエラーメッセージを設定する例を以下に示す。

【メッセージ定義ファイル】（messages.properties）

```properties
# 入力チェック対象フィールド名の定義の例
# 「フォームのプロパティ名=表示するフィールド名」でJavaのフィールド名ではなく日本語名を定義
userId=ユーザーID
password=パスワード
numOfNights=泊数
minPrice=宿泊料金（最低）
maxPrice=宿泊料金（最大）
# omitted

# 型変換エラー（typeMismatch）での共通のメッセージの例（REST API(JSON形式)では使用しない）
typeMismatch={0}は不正な値です。
typeMismatch.int={0}は数値を入力してください。
typeMismatch.java.lang.Integer={0}は数値を入力してください。
typeMismatch.java.time.LocalDate={0}はyyyy-MM-dd形式で入力してください。
# omitted

# バリデーションルール(アノテーション)でのエラーメッセージの例
# 「アノテーションのFQCN.message=メッセージ」の形式で記載
jakarta.validation.constraints.NotBlank.message={0}は必須入力項目です。
# 「アノテーション名」での定義も可能
# バッチAPの場合はFQDN形式での指定が不可のため、こちらの書き方にする必要あり。
# またバッチAPでのプレースホルダーは必ず数字({0},{1}など)で定義する。
NotBlank={0}は必須入力です。
# 本機能で提供するバリデーションルールでのエラーメッセージの例
jp.or.kyoukaikenpo.kenpoapp.fw.web.validation.FileRequired.message=ファイル{0}は必須です。
jp.or.kyoukaikenpo.kenpoapp.fw.common.validation.ZipCode.message={0}は郵便番号が不正です。
jp.or.kyoukaikenpo.kenpoapp.fw.common.validation.Number.message={0}は半角数字で入力してください。
jp.or.kyoukaikenpo.kenpoapp.fw.common.validation.MaxStringLength.message={0}は{value}文字以下で入力してください。
# omitted
```

## その他

### システム基盤とのインタフェース

なし

### 利用するDBテーブル

なし

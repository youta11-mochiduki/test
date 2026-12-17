# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_27：日付ユーティリティ）

## 機能概要

### 概要

日付の西暦⇔和暦変換を行うユーティリティを提供する。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 西暦→和暦変換 | DateUtils.toJapaneseDateStr(String gregorianDateStr, String gregorianDateFormat, String japaneseDateFormat)メソッド | 指定の形式の西暦文字列から指定の形式の和暦文字列へ変換する。 |
| 西暦→和暦変換 | DateUtils.toJapaneseDateStr(LocalDate gregorianDate, String japaneseDateFormat)メソッド | 日付オブジェクトを指定の形式の和暦文字列へ変換する。 |
| 西暦→和暦変換 | DateUtils.toJapaneseDateStr(LocalDate gregorianDate, String japaneseDateFormat)メソッド | 日付オブジェクトをデフォルトの形式（“Gy年M月d日”）の和暦文字列へ変換する。 |
| 西暦→和暦変換 | DateUtils.toEraCodeDateYMDStr(LocalDategregorianDate)メソッド | 日付オブジェクトを年号コード含む和暦文字列7文字へ変換する(※) |
| 西暦→和暦変換 | DateUtils.toEraCodeDateYMStr(LocalDate gregorianDate)メソッド | 日付オブジェクトを年号コード含む和暦文字列5文字へ変換する(※) |
| 和暦→西暦変換 | DateUtils.toGregorianDateStr(String japaneseDateStr, String japaneseDateFormat, String gregorianDateFormat)メソッド | 指定の形式の和暦日付文字列から指定の形式の西暦文字列へ変換する。 |
| 和暦→西暦変換 | DateUtils.toGregorianDate(String japaneseDateStr, String japaneseDateFormatメソッド) | APでそのまま日付として扱えるよう、指定の形式の和暦日付文字列から日付オブジェクトへ変換する。 |
| 和暦→西暦変換 | DateUtils.toGregorianDate(String japaneseDateStr, String japaneseDateFormatメソッド) | APでそのまま日付として扱えるよう、デフォルトの形式（“Gy年M月d日”）の和暦日付文字列から日付オブジェクトへ変換する。 |
| 和暦→西暦変換 | DateUtils.toGregorianDateFromEraCodeYMDStr(String japaneseDateStr)メソッド | 年号コード含む和暦文字列7文字を日付オブジェクトへ変換する(※) |
| 和暦→西暦変換 | DateUtils.toGregorianDateFromEraCodeYMStr (String japaneseDateStr)メソッド | 年号コード含む和暦文字列5文字を日付オブジェクトへ変換する(※) |

※年号コード含む和暦文字列とは、以下で構成される文字列を指す。

- 年号コード（1桁）：「1：明治」「2：大正」「3：昭和」「4：平成」「5：令和」

- 年（2桁）：年号コードに対する年

- 月（2桁）

- 日（2桁）：年号コード含む和暦文字列が5文字の場合は省略される

例）7文字の場合

令和7年1月1日→5070101

例）5文字の場合

令和7年1月→50701

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| Java標準機能<br>java.time.chrono | デフォルトのISO歴以外の暦体系の汎用ライブラリ。和暦などを取り扱う。 |
| Java標準機能<br>java.time.LocalDate | ISO歴を取り扱うJavaの標準クラス。 |
| Java標準機能<br>java.time.format.DateTimeFormatter | 文字列から日付のパースや日付のフォーマットを行うクラス。 |
| Spring Framework<br>org.springframework.format.annotation.DateTimeFormat | 日付または時刻のフィールドをフォーマットするSpring Frameworkの標準クラス。 |

### コンポーネント構成

本機能を構成する主要コンポーネントとその関連を以下に示す。

- コンポーネント図

![](images/FW_J_COMMON_27/image1.png)

- コンポーネント一覧

| パッケージ | コンポーネント | 説明 |
| --- | --- | --- |
| java.time.chrono | JapaneseChronology | 和暦を扱うためのクラス。 |
| java.time | LocalDate | 年、月、日を表す日付オブジェクト。 |
| java.time.format | DateTimeFormatter | 文字列から日付のパースや日付のフォーマットを行うクラス。 |
| jp.or.kkh.yysk.fw.common.util | DateUtils | 西暦⇔和暦変換を行うクラス。 |

### 実現方式

本機能は、Javaの日付操作APIを利用して機能提供を行う。

#### 西暦→和暦変換

Java標準機能であるjava.time.format.DateTimeFormatter#formatメソッドを利用する。

変換元が西暦の日付文字列の場合はjava.time.format.DateTimeFormatter#parseメソッドを利用し、いったんLocalDateを取得する。

DateTimeFormatterオブジェクトに日付形式とJapaneseChronologyオブジェクトを指定し、formatメソッドを実行することで、LocalDateから和暦日付文字列への変換を実現する。

詳細は[Java標準の公式ページのDateTimeFormatterの説明](https://docs.oracle.com/javase/jp/25/docs/api/java.base/java/time/format/DateTimeFormatter.html)を参照のこと。

#### 和暦→西暦変換

Java標準機能であるjava.time.format.DateTimeFormatter#parseメソッドを利用する。DateTimeFormatterオブジェクトに日付形式とJapaneseChronologyオブジェクトを指定し、parseメソッドを実行することで、和暦文字列から日付オブジェクトへの変換を実現する。変換先が西暦の日付文字列の場合は、java.time.format.DateTimeFormatter#formatメソッドを利用する。

詳細は[Java標準の公式ページのDateTimeFormatterの説明](https://docs.oracle.com/javase/jp/25/docs/api/java.base/java/time/format/DateTimeFormatter.html)を参照のこと。

## 機能詳細

### API仕様

本機能が提供するAPIの仕様を以下に示す。

#### 西暦→和暦変換

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| toJapaneseDateStr | 西暦文字列を和暦文字列に変換する | I | 西暦文字列 | gregorianDateStr | String |
| toJapaneseDateStr | 西暦文字列を和暦文字列に変換する | I | 西暦フォーマット | gregorianDateFormat | String |
| toJapaneseDateStr | 西暦文字列を和暦文字列に変換する | I | 和暦フォーマット | japaneseDateFormat | String |
| toJapaneseDateStr | 西暦文字列を和暦文字列に変換する | O | 和暦文字列 | japaneseDateStr | String |
| toJapaneseDateStr | 日付オブジェクトを和暦文字列に変換する | I | 日付オブジェクト | gregorianDate | LocalDate |
| toJapaneseDateStr | 日付オブジェクトを和暦文字列に変換する | I | 和暦フォーマット | japaneseDateFormat | String |
| toJapaneseDateStr | 日付オブジェクトを和暦文字列に変換する | O | 和暦文字列 | japaneseDateStr | String |

###### DateUtils.toJapaneseDateStr(String gregorianDateStr, String gregorianDateFormat, String japaneseDateFormat)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 西暦文字列 | gregorianDateStr | String |  |
| 西暦フォーマット | gregorianDateFormat | String | 指定した西暦文字列の形式<br>yyyy-MM-ddなど |
| 和暦フォーマット | japaneseDateFormat | String | 出力する和暦文字列の形式<br>Gy年MM月dd日など |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 和暦文字列 | \-         | String   |      |

####### 処理ロジック

######## 引数のNullチェック

各引数のNullチェックを行う。

######## LocalDateオブジェクトへ変換

LocalDate#parse(CharSequence text, DateTimeFormatter formatter)を用いてLocalDateオブジェクトを取得する。第1引数にはgregorianDateStr、第2引数にはgregorianDateFormatより生成したDateTimeFormatterオブジェクトを指定する。

######## 和暦文字列へ変換

取得したLocalDateオブジェクトにてformat(DateTimeFormatter formatter)メソッドを実行し、和暦文字列を取得して返却する。引数には、japaneseDateFormatを利用して生成したDateTimeFormatterオブジェクトを指定する。

####### 例外

- IllegalArgumentException

  - 引数にnullが含まれる場合

- SystemException

  - 和暦文字列への変換に失敗する場合

###### DateUtils.toJapaneseDateStr(LocalDate gregorianDate, String japaneseDateFormat)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 日付オブジェクト | gregorianDate | LocalDate |  |
| 和暦フォーマット | japaneseDateFormat | String | 省略可<br>出力する和暦文字列の形式<br>Gy年MM月dd日など |

なお、第2引数を省略した場合、japaneseDateFormatのデフォルト値が以下となる、オーバロードメソッドが使用される。

“Gy年M月d日”

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 和暦文字列 | \-         | String   |      |

####### 処理ロジック

######## 引数のNullチェック

各引数のNullチェックを行う。

######## 和暦文字列へ変換

第1引数のLocalDateオブジェクトにてformat(DateTimeFormatter formatter)メソッドを実行し、和暦文字列を取得して返却する。引数には、japaneseDateFormatを利用して生成したDateTimeFormatterオブジェクトを指定する。

####### 例外

- IllegalArgumentException

  - 引数にnullが含まれる場合

- SystemException

  - 和暦文字列への変換に失敗する場合

###### DateUtils.toEraCodeDateYMDStr(LocalDategregorianDate)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名       | 物理項目名    | データ型  | 備考 |
| --- | --- | --- | --- |
| 日付オブジェクト | gregorianDate | LocalDate |      |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 年号コード含む和暦文字列7桁 | \- | String | 形式については、[API一覧](#api一覧)の表下部にある説明を参照 |

####### 処理ロジック

######## 引数のNullチェック

各引数のNullチェックを行う。

######## 年号コード含む和暦文字列7桁へ変換

第1引数のLocalDateオブジェクトにてformat(DateTimeFormatter formatter)メソッドを実行し、和暦文字列を取得して返却する。引数には、年号コードに対応するDateTimeFormatterオブジェクトを生成し、指定する。

####### 例外

- IllegalArgumentException

  - 引数にnullが含まれる場合

- SystemException

  - 和暦文字列への変換に失敗する場合

###### DateUtils.toEraCodeDateYMStr(LocalDate gregorianDate)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名       | 物理項目名    | データ型  | 備考 |
| --- | --- | --- | --- |
| 日付オブジェクト | gregorianDate | LocalDate |      |

####### 出力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 年号コード含む和暦文字列5桁 | \- | String | 形式については、[API一覧](#api一覧)の表下部にある説明を参照 |

####### 処理ロジック

######## 引数のNullチェック

各引数のNullチェックを行う。

######## 年号コード含む和暦文字列7桁へ変換

第1引数のLocalDateオブジェクトにてformat(DateTimeFormatter formatter)メソッドを実行し、和暦文字列を取得して返却する。引数には、年号コードに対応するDateTimeFormatterオブジェクトを生成し、指定する。

####### 例外

- IllegalArgumentException

  - 引数にnullが含まれる場合

- SystemException

  - 和暦文字列への変換に失敗する場合

#### 和暦→西暦変換

| メソッド名 | メソッド概要 | I/O | 論理項目名 | 物理項目名 | データ型 |
| --- | --- | --- | --- | --- | --- |
| toGregorianDateStr | 和暦文字列を西暦文字列に変換する | I | 和暦文字列 | japaneseDateStr | String |
| toGregorianDateStr | 和暦文字列を西暦文字列に変換する | I | 和暦フォーマット | japaneseDateFormat | String |
| toGregorianDateStr | 和暦文字列を西暦文字列に変換する | I | 西暦フォーマット | gregorianDateFormat | String |
| toGregorianDateStr | 和暦文字列を西暦文字列に変換する | O | 西暦文字列 | gregorianDateStr- | String |
| toGregorianDate | 和暦文字列を西暦オブジェクトに変換する | I | 和暦文字列 | japaneseDateStr | String |
| toGregorianDate | 和暦文字列を西暦オブジェクトに変換する | I | 和暦フォーマット | japaneseDateFormat | String |
| toGregorianDate | 和暦文字列を西暦オブジェクトに変換する | O | 日付オブジェクト | gregorianDate | LocalDate |

###### DateUtils.toGregorianDateStr(String japaneseDateStr, String japaneseDateFormat, String gregorianDateFormat)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 和暦文字列 | japaneseDateStr | String |  |
| 和暦フォーマット | japaneseDateFormat | String | 指定の和暦文字列のフォーマットを指定<br>Gy年MM月dd日など |
| 西暦フォーマット | gregorianDateFormat | String | 出力する西暦日付の形式<br>yyyy-MM-ddなど |

####### 出力情報

| 論理項目名     | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 西暦日付文字列 | \-         | String   |      |

####### 処理ロジック

######## 引数のNullチェック

各引数のNullチェックを行う。

######## LocalDateオブジェクトへ変換

LocalDate#fromオブジェクトにより、和暦文字列からLocalDateオブジェクトを取得する。

######## 西暦文字列へ変換

取得したLocalDateオブジェクトにてformat(DateTimeFormatter formatter)メソッドを実行し、西暦文字列を取得して返却する。引数には、gregorianDateFormatを利用して生成したDateTimeFormatterオブジェクトを指定する。

####### 例外

- IllegalArgumentException

  - 引数にnullが含まれる場合

- SystemException

  - LocalDate型への変換に失敗する場合

###### DateUtils.toGregorianDate(String japaneseDateStr, String japaneseDateFormatメソッド)

####### 事前条件

なし

####### 入力情報

| 論理項目名       | 物理項目名         | データ型 | 備考     |
| --- | --- | --- | --- |
| 和暦文字列       | japaneseDateStr    | String   |          |
| 和暦フォーマット | japaneseDateFormat | String   | 省略可。 |

なお、第2引数を省略した場合、japaneseDateFormatのデフォルト値が以下となる、オーバロードメソッドが使用される。

“Gy年M月d日”

####### 出力情報

| 論理項目名       | 物理項目名 | データ型  | 備考 |
| --- | --- | --- | --- |
| 日付オブジェクト | \-         | LocalDate |      |

####### 処理ロジック

######## 引数のNullチェック

各引数のNullチェックを行う。

######## LocalDateオブジェクトへ変換

japaneseDateFormatを用いてDateTimeFormatterオブジェクトを生成し、LocalDate#fromオブジェクトにて和暦文字列からLocalDateオブジェクトを取得して返却する。

####### 例外

- IllegalArgumentException

  - 引数にnullが含まれる場合

- SystemException

  - LocalDate型への変換に失敗する場合

###### DateUtils.toGregorianDateFromEraCodeYMDStr(String japaneseDateStr)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 年号コード含む和暦文字列7桁 | japaneseDateStr | String | 形式については、[API一覧](#api一覧)の表下部にある説明を参照 |

####### 出力情報

| 論理項目名       | 物理項目名 | データ型  | 備考 |
| --- | --- | --- | --- |
| 日付オブジェクト | \-         | LocalDate |      |

####### 処理ロジック

######## 引数のNullチェック

各引数のNullチェックを行う。

######## LocalDateオブジェクトへ変換

年号コードに対応したDateTimeFormatterオブジェクトを生成し、LocalDate#fromオブジェクトにて和暦文字列からLocalDateオブジェクトを取得して返却する。

####### 例外

- IllegalArgumentException

  - 引数にnullが含まれる場合

- SystemException

  - LocalDate型への変換に失敗する場合

###### DateUtils.toGregorianDateFromEraCodeYMStr (String japaneseDateStr)メソッド

####### 事前条件

なし

####### 入力情報

| 論理項目名 | 物理項目名 | データ型 | 備考 |
| --- | --- | --- | --- |
| 年号コード含む和暦文字列5桁 | japaneseDateStr | String | 形式については、[API一覧](#api一覧)の表下部にある説明を参照 |

####### 出力情報

| 論理項目名       | 物理項目名 | データ型  | 備考 |
| --- | --- | --- | --- |
| 日付オブジェクト | \-         | LocalDate |      |

####### 処理ロジック

######## 引数のNullチェック

各引数のNullチェックを行う。

######## 引数に日付を付与

LocalDate#fromメソッドに対応するため、末尾に”01”を付与する。

######## LocalDateオブジェクトへ変換

年号コードに対応したDateTimeFormatterオブジェクトを生成し、LocalDate#fromメソッドにて和暦文字列からLocalDateオブジェクトを取得して返却する。

####### 例外

- IllegalArgumentException

  - 引数にnullが含まれる場合

- SystemException

  - LocalDate型への変換に失敗する場合

### プロパティ／環境変数

なし

### 新元号変更対応に関する注意

本機能ではJava Date and Time APIを利用しているため、和暦の元号変更にあわせて以下いずれかの対応が必要になる。

1)  Date and Time APIを新元号対応が正式にリリースされたバージョンへ変更

2)  jdk.calendar.japanese.supplemental.era システムプロパティに、新元号名称と新元号開始年月日を指定

jdk.calendar.japanese.supplemental.eraには、name（元号名称）、abbr（略語）、since（改元日を表すエポックミリ秒）の3つのパラメーターで、追加の1つの新元号が設定できる。（[LocalGregorianCaledarクラス](https://github.com/openjdk/jdk/blob/master/src/java.base/share/classes/sun/util/calendar/LocalGregorianCalendar.java)の実装を参照のこと）

※現在は設定不要だが、令和の設定例（2019年5月1日が改元日）

-Djdk.calendar.japanese.supplemental.era="name=令和,abbr=R,since=1556668800000"

新元号に変更になるタイミングでは、Javaのバージョンアップでの対応は不可である。そこで、Javaのバージョンアップで新元号対応ができるようになるまで、暫定的にシステムプロパティでの対応を実施すること。

## 利用例

### pom.xml

本機能を利用するためには、以下の依存関係の設定が必要である。

```
<dependencies>
    <dependency>
        <groupId>jp.or.kkh.yysk</groupId>
        <artifactId>yysk-fw-common</artifactId>
    </dependency>
</dependencies>
```

### 西暦→和暦変換

```
public class Sample {
    public void sample() {
        String date = "2025-2-21";
        LocalDate ld = LocalDate.of(2025, 2, 21);
        // result: 令和7年2月21日
        String jpDate1 = DateUtils.toJapaneseDateStr(date, "yyyy-M-d", "Gy年M月d日");
        // result: R7.2.21
        String jpDate2 = DateUtils.toJapaneseDateStr(ld, "GGGGGy.M.d");
        // result: 令和7年2月21日
        String jpDate3 = DateUtils.toJapaneseDateStr(ld); // 第2引数を省略した場合はGy年M月d日
        // result 5070221
        String jpDate4 = DateUtils.toEraCodeDateYMDStr(ld);
    }
}
```

### 和暦→西暦変換

```
public class Sample {
    public void sample() {
        String jpDate = "令和7年2月21日";
        String jpDate2 = "R7.2.21";
        String jpDate3 = "5070221";
        // result: 2025-2-21
        String ggDate = DateUtils.toGregorianDateStr(jpDate, "Gy年M月d日", "yyyy-MM-dd");
        LocalDate ggDate1 = DateUtils.toGregorianDate(jpDate); // 第2引数を省略した場合はGy年M月d日
        LocalDate ggDate2 = DateUtils.toGregorianDate(jpDate2, "GGGGGy.M.d");
        LocalDate ggDate3 = DateUtils.toGregorianDateFromEraCodeYMDStr(jpDate3);
    }
}
```

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

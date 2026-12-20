# ソフトウェアフレームワーク機能設計書（FW_G_BACKEND_29：テスト支援）

## 機能概要

### 概要

処理結合テスト用の支援機能を提供する。

### 前提条件

前提条件を以下に示す。

- 処理結合テスト用のパッケージのため、処理結合テストでのみ使用すること。

### API一覧

本機能が提供するAPIの一覧を以下に示す。

#### テスト支援の生成

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| Aurora向けテスト支援の生成 | NewAuroraTestUtil(t \*testing.T, config apconfig.Config) AuroraTestUtil | Aurora向けテスト支援を生成する。詳細は「[NewAuroraTestUtil](#newauroratestutil)」を参照。 |
| S3向けテスト支援の生成 | NewS3TestUtil(t \*testing.T, logger logging.Logger, config apconfig.Config) S3TestUtil | S3向けテスト支援を生成する。詳細は「[NewS3TestUtil](#news3testutil)」を参照。 |
| SQS向けテスト支援の生成 | NewSQSTestUtil(t \*testing.T, config apconfig.Config) SqsTestUtil | SQS向けテスト支援を生成する。詳細は「[NewSQSTestUtil](#newsqstestutil)」を参照。 |
| ErrorResponsesImplの生成 | NewErrorResponsesImpl(msg custommessage.MessageSource) api.ErrorResponses | ErrorResponsesImplを生成する。詳細は「[NewErrorResponsesImpl](#newerrorresponsesimpl)」を参照。 |

#### Aurora向けテスト支援

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| テーブルの作成 | AuroraTestUtil.CreateAuroraTable | テスト用のAuroraテーブルを作成する。詳細は「[AuroraTestUtil.CreateAuroraTable](#auroratestutilcreateauroratable)」を参照。 |
| テストデータの格納 | AuroraTestUtil.InitAuroraTable | テストデータをテスト用のAuroraテーブルに格納する。詳細は「[AuroraTestUtil.InitAuroraTable](#auroratestutilinitauroratable)」を参照。 |
| テーブルのデータの取得 | AuroraTestUtil.ScanAuroraTable | 指定したテーブル名のAurora内のデータを取得する。詳細は「[AuroraTestUtil.ScanAuroraTable](#auroratestutilscanauroratable)」を参照。 |
| テーブルのデータの検証 | AuroraTestUtil.AssertAurora | DB内のデータが期待値データと一致するかを確認する。詳細は「[AuroraTestUtil.AssertAurora](#auroratestutilassertaurora)」を参照。 |
| 除外カラムを指定したデータの検証 | AuroraTestUtil.AssertAuroraSpecificColumns | 指定したカラムを除いたデータが期待値データと一致するかを確認する。詳細は「[AuroraTestUtil.AssertAuroraSpecificColumns](#auroratestutilassertauroraspecificcolumns)」を参照。 |
| テーブルの削除 | AuroraTestUtil.DeleteAuroraTable | テスト用のAuroraテーブルを削除する。詳細は「[AuroraTestUtil.DeleteAuroraTable](#auroratestutildeleteauroratable)」を参照。 |
| テーブル名の取得 | GetTableNameFromFilePath | ファイルパスからテーブル名を取得する。詳細は「[GetTableNameFromFilePath](#gettablenamefromfilepath)」を参照。 |

#### エラーレスポンス生成

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| 入力エラーのレスポンス作成 | ErrorResponsesImpl.ValidationErrorResponse | 入力エラーのレスポンスを作成する。詳細は「[エラーレスポンスの作成](#エラーレスポンスの作成)」を参照。 |
| 業務エラーのレスポンス作成 | ErrorResponsesImpl.BusinessErrorResponse | 業務エラーのレスポンスを作成する。詳細は「[エラーレスポンスの作成](#エラーレスポンスの作成)」を参照。 |
| 警告エラーのレスポンス作成 | ErrorResponsesImpl.WarnErrorResponse | 不正なURL・未対応のHTTPメソッドの警告エラーのレスポンスを作成する。詳細は「[エラーレスポンスの作成](#エラーレスポンスの作成)」を参照。 |
| システムエラーのレスポンス作成 | ErrorResponsesImpl.SystemErrorResponse | システムエラーのレスポンスを作成する。詳細は「[エラーレスポンスの作成](#エラーレスポンスの作成)」を参照。 |
| 想定外のエラーのレスポンス作成 | ErrorResponsesImpl.UnexpectedErrorResponse | 想定外のエラーのレスポンスを作成する。詳細は「[エラーレスポンスの作成](#エラーレスポンスの作成)」を参照。 |

#### S3向けテスト支援

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| バケットの初期化 | S3TestUtil.InitBucket | S3バケットの状態をローカルディレクトリの構成で初期化する。詳細は「[S3TestUtil.InitBucket](#s3testutilinitbucket)」を参照。 |
| オブジェクト構成の検証 | S3TestUtil.AssertObjectList | バケット内の構成が期待値データと一致するかを検証する。詳細は「[S3TestUtil.AssertObjectList](#s3testutilassertobjectlist)」を参照。 |
| オブジェクトの中身の検証 | S3TestUtil.AssertObject | オブジェクトの中身が期待するファイルと一致するかを検証する。詳細は「[S3TestUtil.AssertObject](#s3testutilassertobject)」を参照。 |
| オブジェクトの削除 | S3TestUtil.DeleteObjects | 特定プレフィックス配下のオブジェクトを削除する。詳細は「[S3TestUtil.DeleteObjects](#s3testutildeleteobjects)」を参照。 |

#### SQS向けテスト支援

| API名（論理） | API名（物理） | 説明 |
| --- | --- | --- |
| メッセージの検証 | SqsTestUtil.AssertMessages | キューのメッセージ本文が期待値データと一致するかを検証する。詳細は「[SqsTestUtil.AssertMessages](#sqstestutilassertmessages)」を参照。 |

## 機能実現方式

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/gin-contrib/cors | GinでCORSを扱うためのミドルウェア。 |
| 2 | github.com/gin-gonic/gin | GoのWebフレームワーク。 |
| 3 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 4 | github.com/stretchr/testify | テストのアサーションに使用する。 |
| 5 | github.com/aws/aws-lambda-go | Lambdaのイベントを扱う。 |
| 6 | github.com/aws/aws-sdk-go-v2 | AWSのサービス（S3、SQS）にアクセスする。 |
| 7 | testing | Go標準ライブラリ。テストの実行に使用する。 |
| 8 | net/http/httptest | Go標準ライブラリ。HTTPのテストに使用する。 |

### コンポーネント構成

#### コンポーネント図

コンポーネントの相関図を以下に示す。

```mermaid
flowchart BT
    subgraph LEFT[" "]
        subgraph BL["業務ロジック"]
            Biz["ビジネスロジック"]:::struct
        end

        subgraph LEGEND["凡例"]
            LegendSt["構造体"]:::struct
        end
    end

    subgraph FW["ソフトウェアフレームワーク機能"]
        IT["integrationtest"]:::target
    end

    subgraph OSS["OSS"]
        OSS1["github.com/gin-contrib/cors"]:::struct
        OSS2["github.com/cockroachdb/errors"]:::struct
        OSS3["github.com/stretchr/testify"]:::struct
        OSS4["github.com/gin-gonic/gin"]:::struct
        OSS5["github.com/aws/aws-sdk-go-v2"]:::struct
        OSS6["github.com/aws/aws-lambda-go"]:::struct

        OSS1 ~~~ OSS2
        OSS2 ~~~ OSS3
        OSS3 ~~~ OSS4
        OSS4 ~~~ OSS5
        OSS5 ~~~ OSS6
    end

    subgraph STD["標準ライブラリ"]
        STD1["testing"]:::struct
        STD2["net/http/httptest"]:::struct

        STD1 ~~~ STD2
    end

    Biz --- IT
    OSS1 --- IT
    OSS2 --- IT
    OSS3 --- IT
    OSS4 --- IT
    OSS5 --- IT
    OSS6 --- IT
    STD1 --- IT
    STD2 --- IT

    classDef struct fill:#ffffff,stroke:#000000
    classDef target fill:#cce5ff,stroke:#000000
```

integrationtest（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | 業務の処理を行う構造体。業務ごとに実装する。 |
| 2 | integrationtest | 処理結合テストの支援機能（Aurora、S3、SQS、エラーレスポンス）。 |
| 3 | github.com/gin-contrib/cors | GinでCORSを扱うためのミドルウェア。 |
| 4 | github.com/gin-gonic/gin | GoのWebフレームワーク。 |
| 5 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 6 | github.com/stretchr/testify | テストのアサーションに使用する。 |
| 7 | github.com/aws/aws-lambda-go | Lambdaのイベントを扱う。 |
| 8 | github.com/aws/aws-sdk-go-v2 | AWSのサービス（S3、SQS）にアクセスする。 |
| 9 | testing | Go標準ライブラリ。テストの実行に使用する。 |
| 10 | net/http/httptest | Go標準ライブラリ。HTTPのテストに使用する。 |

### 実現方式

各テスト支援は、引数の\*testing.Tを使用して検証する。処理に失敗した場合、または検証結果が一致しない場合は、testifyのassert・requireによりテストを失敗させる（各APIの「例外」はこの扱いを指す）。

ローカル環境では、AWS Emulatorを利用してS3とSQSへのアクセスを代替する（「[プロパティ／環境変数](#プロパティ環境変数)」を参照）。

## 機能詳細

### API仕様

テスト支援機能のAPI仕様を以下に示す。

#### NewAuroraTestUtil

Aurora向けテスト支援を生成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| t | \*testing.T | 要 | テスト時の設定を保持する構造体のポインタ。 |
| config | apconfig.Config | 要 | 設定値。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| Aurora向けテスト支援 | AuroraTestUtil | Aurora向けテスト支援のインタフェース。 |

##### 処理ロジック

1. 設定値を基にAuroraへの接続を準備し、AuroraTestUtilを生成して返す。

##### 例外

- 接続の準備に失敗した場合はテストを失敗させる。

#### NewS3TestUtil

S3向けテスト支援を生成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| t | \*testing.T | 要 | テスト時の設定を保持する構造体のポインタ。 |
| logger | logging.Logger | 要 | ロガー。 |
| config | apconfig.Config | 要 | 設定値。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| S3向けテスト支援 | S3TestUtil | S3向けテスト支援のインタフェース。 |

##### 処理ロジック

1. 設定値を基にS3への接続を準備し、S3TestUtilを生成して返す。

##### 例外

- 接続の準備に失敗した場合はテストを失敗させる。

#### NewSQSTestUtil

SQS向けテスト支援を生成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| t | \*testing.T | 要 | テスト時の設定を保持する構造体のポインタ。 |
| config | apconfig.Config | 要 | 設定値。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| SQS向けテスト支援 | SqsTestUtil | SQS向けテスト支援のインタフェース。 |

##### 処理ロジック

1. 設定値を基にSQSへの接続を準備し、SqsTestUtilを生成して返す。

##### 例外

- 接続の準備に失敗した場合はテストを失敗させる。

#### NewErrorResponsesImpl

ErrorResponsesImplを生成する。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| msg | custommessage.MessageSource | 要 | メッセージソース。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| エラーレスポンス生成 | api.ErrorResponses | エラーレスポンスを作成するインタフェース。 |

##### 処理ロジック

1. メッセージソースを保持したErrorResponsesImplを生成し、api.ErrorResponsesとして返す。

##### 例外

なし。

#### AuroraTestUtil.CreateAuroraTable

テストで使用するテーブルの定義（DDL）を受け取り、テスト用のAuroraテーブルを作成する。

##### 事前条件

- NewAuroraTestUtilでAuroraTestUtilを生成していること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| t | \*testing.T | 要 | テスト時の設定を保持する構造体のポインタ。 |
| テーブル作成用のDDL | string | 要 | CREATE TABLE文。 |

##### 出力情報

なし。

##### 処理ロジック

1. DDLを実行し、テスト用のAuroraテーブルを作成する。

##### 例外

- DDLの実行に失敗した場合はテストを失敗させる。

#### AuroraTestUtil.InitAuroraTable

JSON形式のテストデータをファイルから読み出し、テスト用のAuroraテーブルに格納する。

##### 事前条件

- CreateAuroraTableでテーブルを作成していること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| t | \*testing.T | 要 | テスト時の設定を保持する構造体のポインタ。 |
| テストデータのファイルのパス | string | 要 | テストデータが記述されているファイルのパス。 |
| テストデータを格納する構造体 | any | 要 | テストデータのキー値をメンバとして持つ構造体の配列またはスライス。【具体例】new(\[\]testpackage.TestStruct) |

##### 出力情報

なし。

##### 処理ロジック

1. ファイルからテストデータを読み出し、引数の構造体に格納する。
2. 格納したデータをテスト用のAuroraテーブルに登録する。テーブル名は「[GetTableNameFromFilePath](#gettablenamefromfilepath)」でファイルパスから取得する。

##### 例外

- ファイルの読み出し、またはデータの登録に失敗した場合はテストを失敗させる。

#### AuroraTestUtil.ScanAuroraTable

指定したテーブル名のAurora内のデータを取得する。

##### 事前条件

- NewAuroraTestUtilでAuroraTestUtilを生成していること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| t | \*testing.T | 要 | テスト時の設定を保持する構造体のポインタ。 |
| テーブル名 | string | 要 | 取得対象のテーブル名。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| Aurora内のデータ | \[\]map\[string\]any | 1行を1つのmapで表す。 |

##### 処理ロジック

1. 指定したテーブルの全行を取得し、1行を1つのmapにして返す。

##### 例外

- データの取得に失敗した場合はテストを失敗させる。

#### AuroraTestUtil.AssertAurora

リクエスト処理後のDB内のデータが期待値データと一致するかを確認する。

##### 事前条件

- NewAuroraTestUtilでAuroraTestUtilを生成していること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| t | \*testing.T | 要 | テスト時の設定を保持する構造体のポインタ。 |
| 期待値データのパス | string | 要 | 期待値データが格納されたパス。ファイル名がテーブル名となる。 |

##### 出力情報

なし。

##### 処理ロジック

1. 期待値データのファイル名からテーブル名を取得し、ScanAuroraTableでテーブルのデータを取得する。
2. 取得したデータと期待値データを比較する。

##### 例外

- データが一致しない場合はテストを失敗させる。

#### AuroraTestUtil.AssertAuroraSpecificColumns

リクエスト処理後のDB内のデータのうち、指定したカラムを除いたデータが期待値データと一致するかを確認する。

##### 事前条件

- NewAuroraTestUtilでAuroraTestUtilを生成していること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| t | \*testing.T | 要 | テスト時の設定を保持する構造体のポインタ。 |
| 期待値データのパス | string | 要 | 期待値データが格納されたパス。 |
| 除外カラム | \[\]string | 不要 | 検証から除外したいカラム名。nilの場合はカラムの除外を実施しない。 |

##### 出力情報

なし。

##### 処理ロジック

1. 期待値データのファイル名からテーブル名を取得し、ScanAuroraTableでテーブルのデータを取得する。
2. 除外カラムを除いて、取得したデータと期待値データを比較する。

##### 例外

- データが一致しない場合はテストを失敗させる。

#### AuroraTestUtil.DeleteAuroraTable

テストデータが記述されているファイル名からテーブル名を取得し、該当テーブルをテスト用のAurora環境から削除する。

##### 事前条件

- NewAuroraTestUtilでAuroraTestUtilを生成していること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| t | \*testing.T | 要 | テスト時の設定を保持する構造体のポインタ。 |
| テストデータのファイルのパス | string | 要 | テストデータが記述されているファイルのパス。 |

##### 出力情報

なし。

##### 処理ロジック

1. ファイル名からテーブル名を取得し、該当テーブルを削除する。

##### 例外

- テーブルの削除に失敗した場合はテストを失敗させる。

#### GetTableNameFromFilePath

ファイルパスからテーブル名を取得して返す。

テーブル名はファイル名から拡張子を除いたものとする。テストコードで検証データのファイルパスとテーブル名の両方を指定しなくて済むように、ファイルパスからテーブル名を取得する仕様としている。業務開発者のテストコード作成の作業量を減らすためである。

##### 事前条件

なし。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| ファイルのパス | string | 要 | ファイルが格納されているパス。 |

##### 出力情報

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| テーブル名 | string | ファイル名から拡張子を除いたもの。 |

##### 処理ロジック

1. ファイルパスからファイル名を取り出し、拡張子を除いて返す。

##### 例外

なし。

#### エラーレスポンスの作成

ErrorResponsesImplのメソッドは、エラーの種類に応じたレスポンスを作成する。各メソッドの仕様を以下に示す。

##### 事前条件

- NewErrorResponsesImplでErrorResponsesImplを生成していること。

##### 入力情報

| メソッド | 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- | --- |
| ValidationErrorResponse | 入力エラー構造体 | \*customerrors.ValidationError | 要 | 入力エラー（ValidationError）のレスポンスを作成する。 |
| BusinessErrorResponse | 業務エラーの構造体 | \*customerrors.BusinessErrors | 要 | 業務エラー（BusinessErrors）のレスポンスを作成する。 |
| WarnErrorResponse | エラー情報 | error | 要 | 不正なURL（NoRouteError）および未対応のHTTPメソッド（NoMethodError）の警告エラーのレスポンスを作成する。 |
| SystemErrorResponse | システムエラー構造体 | \*customerrors.SystemError | 要 | システムエラーのレスポンスを作成する（ビジネスロジックチェック時）。 |
| UnexpectedErrorResponse | エラー情報 | error | 要 | システムエラーのレスポンスを作成する（想定外のエラー）。 |

##### 出力情報

各メソッド共通。

| 項目名 | 型 | 説明 |
| --- | --- | --- |
| HTTPステータスコード | int | エラーの種類に応じたHTTPステータスコード。 |
| レスポンスデータ | any | エラーの種類に応じたレスポンスデータ。 |

##### 処理ロジック

1. 引数のエラーとメッセージソースから、エラーの種類に応じたHTTPステータスコードとレスポンスデータを作成して返す。

##### 例外

なし。

#### S3TestUtil.InitBucket

処理結合テストで使用するS3バケットの状態を、initDirPathで指定されたローカルディレクトリ内の構成で初期化する。

##### 事前条件

- バケット内にファイルが存在しない状態で利用すること。バケット内のファイル削除は実施しないため、必要に応じて、DeleteObjectsで事前にバケット内のファイルを削除しておくこと。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| t | \*testing.T | 要 | テスト時の設定を保持する構造体のポインタ。 |
| バケット名 | string | 要 | 初期化するバケット名。 |
| バケットのプレフィックス | string | 要 | 初期化するオブジェクトキーのプレフィックス。 |
| initDirPath | string | 要 | 期待するS3バケットの初期状態を表すローカルディレクトリのパス。 |

##### 出力情報

なし。

##### 処理ロジック

1. ローカルディレクトリ内のファイルを、プレフィックス配下に同じ構成でアップロードする。

##### 例外

- アップロードに失敗した場合はテストを失敗させる。

#### S3TestUtil.AssertObjectList

S3の対象バケット内の特定プレフィックス配下の状態（ディレクトリ構成やファイル構成）が、期待値データのパス（expectedFilesPath）で指定されたディレクトリ内の構成と一致するかを検証する。ファイルの中身まで一致するかは検証しない。

##### 事前条件

- NewS3TestUtilでS3TestUtilを生成していること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| t | \*testing.T | 要 | テスト時の設定を保持する構造体のポインタ。 |
| バケット名 | string | 要 | 検証対象のバケット名。 |
| プレフィックス | string | 要 | 検証対象の条件となるオブジェクトキーのプレフィックス。バケット内のすべてを対象とする場合は空文字（""）を指定すること。 |
| expectedFilesPath | string | 要 | 期待値データのパス。 |

##### 出力情報

なし。

##### 処理ロジック

1. プレフィックス配下のオブジェクトの一覧を取得し、期待値データのディレクトリ内の構成と比較する。

##### 例外

- 構成が一致しない場合はテストを失敗させる。

#### S3TestUtil.AssertObject

S3から取得したオブジェクトの中身が期待するファイルの中身と一致するかを検証する。

##### 事前条件

- NewS3TestUtilでS3TestUtilを生成していること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| t | \*testing.T | 要 | テスト時の設定を保持する構造体のポインタ。 |
| バケット名 | string | 要 | 検証対象のバケット名。 |
| 対象オブジェクトのパス | string | 要 | 検証対象のオブジェクトのパス。 |
| 期待するファイルのパス | string | 要 | 期待する中身を記述したファイルのパス。 |

##### 出力情報

なし。

##### 処理ロジック

1. オブジェクトを取得し、期待するファイルの中身と比較する。

##### 例外

- 中身が一致しない場合はテストを失敗させる。

#### S3TestUtil.DeleteObjects

S3の対象バケット内の特定プレフィックス配下のオブジェクトをすべて削除する。

##### 事前条件

- NewS3TestUtilでS3TestUtilを生成していること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| t | \*testing.T | 要 | テスト時の設定を保持する構造体のポインタ。 |
| バケット名 | string | 要 | 削除対象のバケット名。 |
| プレフィックス | string | 要 | 削除対象の条件となるオブジェクトキーのプレフィックス。バケット内のすべてを対象とする場合は空文字（""）を指定すること。 |

##### 出力情報

なし。

##### 処理ロジック

1. プレフィックス配下のオブジェクトをすべて削除する。

##### 例外

- 削除に失敗した場合はテストを失敗させる。

#### SqsTestUtil.AssertMessages

指定したキューからメッセージを受信し、メッセージ本文が期待値データと一致するかを検証する。

##### 事前条件

- NewSQSTestUtilでSqsTestUtilを生成していること。

##### 入力情報

| 項目名 | 型 | 必須 | 説明・制約 |
| --- | --- | --- | --- |
| t | \*testing.T | 要 | テスト時の設定を保持する構造体のポインタ。 |
| キュー名 | string | 要 | メッセージ検証を行いたいキュー名。 |
| 期待値データ | \[\]SqsMessageInput | 要 | メッセージ本文の期待値データ。 |

SqsMessageInputの定義を以下に示す。

```golang
// SQSキューのメッセージを扱うためのインプット構造体
type SqsMessageInput struct {
    // メッセージ本文
    Message string
}
```

##### 出力情報

なし。

##### 処理ロジック

1. 指定したキューからメッセージを受信し、メッセージ本文を期待値データと比較する。

##### 例外

- メッセージ本文が一致しない場合はテストを失敗させる。

### プロパティ／環境変数

本機能で使用するプロパティを以下に示す。ローカル環境（AWS Emulator）での実行時にだけ使用する。

| プロパティ名称 | 必須 | 設定値 | デフォルト値 | 備考 |
| --- | --- | --- | --- | --- |
| Y00_S3_LOCAL_ENDPOINT（S3のローカルエンドポイントURL） | 不要 | ローカル環境（AWS Emulator）のS3のエンドポイントURL。設定されている場合はローカル実行とみなす。 | 未設定 | 取得元：設定ファイル（ローカル実行時のみ使用）。【[FW_G_BACKEND_14 オブジェクトストレージアクセス](./FW_G_BACKEND_14_オブジェクトストレージアクセス_ソフトウェアフレームワーク機能設計書.md)】と共通。 |
| Y00_S3_LOCAL_CREDENTIALS_FILE（ローカル認証情報ファイルパス） | 不要 | AWS Emulatorが起動時に生成する認証情報ファイルのパス。固定のアクセスキーは使用しない。 | 【FW_G_BACKEND_14】を参照 | 取得元：設定ファイル（ローカル実行時のみ使用）。【FW_G_BACKEND_14】と共通。 |
| Y00_S3_LOCAL_CA_BUNDLE（ローカルCA証明書パス） | 不要 | AWS Emulatorが生成するCA証明書のパス。 | 【FW_G_BACKEND_14】を参照 | 取得元：設定ファイル（ローカル実行時のみ使用）。【FW_G_BACKEND_14】と共通。 |
| Y00_S3_LOCAL_REGION（ローカルリージョン） | 不要 | ローカル実行時に使用するリージョン。 | ap-northeast-1 | 取得元：設定ファイル（ローカル実行時のみ使用）。【FW_G_BACKEND_14】と共通。 |
| Y00_SQS_LOCAL_ENDPOINT（SQSのローカルエンドポイント） | 不要 | ローカル環境（AWS Emulator）のSQSのエンドポイントURL。 | 未設定 | 取得元：設定ファイル（ローカル実行時のみ使用）。【[FW_G_BACKEND_12 ディレード処理実行依頼](./FW_G_BACKEND_12_ディレード処理実行依頼_ソフトウェアフレームワーク機能設計書.md)】と共通。 |

## 利用例

本機能の利用例を以下に示す。

### Aurora（PostgreSQL）のテスト

```golang

package service_test

// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/integrationtest"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/apconfig"
)

// (2) テスト関数
func TestExecute(t *testing.T) {
    testInit()

    var testConfigMap = map[string]string{
        // omitted
    }
    configMap := apconfig.NewTestConfig(testConfigMap)

    // テスト用のテーブル構造体の定義
    type IntegrationTestTable struct {
        Key1 string `json:"key1"`
        Key2 string `json:"key2"`
    }
    
    type fields struct {
        config apconfig.Config
    }
    type args struct {
        expectedDataPath string
        initDataPath string
        testDataPath string
        s any
        tableDefinition string
    }
    tests := []struct {
        name   string
        fields fields
        args   args
    }{
        {
            name: "test01",
            args: args{
                expectedDataPath: "../../testdata/integrationtest/aurora/expecteddata/integration_test_table.json",
                initDataPath: "../../testdata/integrationtest/aurora/initdata/integration_test_table.json",
                testDataPath: "../../testdata/integrationtest/aurora/expecteddata/integration_test_table.json",
                s:            new([]IntegrationTestTable),
                tableDefinition: `CREATE TABLE IF NOT EXISTS integration_test_table (
                    key1 VARCHAR(255) PRIMARY KEY,
                    key2 VARCHAR(255)
                )`,
            },
        // omitted
        }
    }
    // (3) AuroraTestUtilの生成
    dbTestUtil := integrationtest.NewAuroraTestUtil(t, configMap)
    
    for _, tt := range tests {
        t.Run(tt.name, func(t *testing.T) {
            
            // (4) テスト用Auroraテーブルの作成
            dbTestUtil.CreateAuroraTable(t, tt.args.tableDefinition)

            // テスト後の後処理
            t.Cleanup(func() {
                // (5) テスト後のAuroraテーブルの削除
                dbTestUtil.DeleteAuroraTable(t, tt.args.testDataPath)
            })

            // (6) テストデータをAuroraテーブルに格納
            dbTestUtil.InitAuroraTable(t, tt.args.initDataPath, tt.args.s)

            // テスト処理を実施

            // (7) リクエスト処理後のDB内のデータが期待値データと一致するかを確認
            dbTestUtil.AssertAurora(t, tt.args.expectedDataPath)          
        })
    }
}
```

- （1） インポートするパッケージ。
- （2） テスト関数。
- （3） AuroraTestUtilを生成する。
- （4） テスト用のテーブルを作成する。
- （5） テスト後にテーブルを削除する。
- （6） テスト用のテーブルにデータを格納する。
- （7） テーブル内のデータが期待値データと一致することを確認する。

### エラーレスポンスの生成

```golang

package service_test

// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/integrationtest"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/apconfig"
    "net/http"
    "net/http/httptest"
)

var (
    httpHandler http.Handler
)

// (2) 初期化処理
func testInit() {
    // omitted

    errorResponse := integrationtest.NewErrorResponsesImpl(messageSource)
    httpHandler = ac.GetAPILambdaHandler().Handle(ac.GetAPILambdaHandler().GetDefaultGinEngine(errorResponse, nil), errorResponse)

    // omitted
}

// (3) テスト関数
func TestExecute(t *testing.T) {
    testInit()

    tests := []struct {
        name string
        req *http.Request
        expectedStatus int
        // omitted
    }{
        {
            name: "test01",
            expectedStatus: http.StatusBadRequest,
            // omitted
        }
    }
    for _, tt := range tests {
        t.Run(tt.name, func(t *testing.T) {
            // テスト処理を実施
            rec := httptest.NewRecorder()
            httpHandler.ServeHTTP(rec, tt.req)
            assert.Equal(t, tt.expectedStatus, rec.Code)
        })
    }
}
```

- （1） インポートするパッケージ。
- （2） テストの初期化処理。NewErrorResponsesImplでエラーレスポンスを作成する構造体を生成し、APIのHTTPハンドラを作成する。
- （3） テスト関数。HTTPハンドラにリクエストを渡し、ステータスコードを検証する。

### S3のテスト

```golang

package service_test

// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/integrationtest"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/apconfig"
)

// (2) テスト関数
func TestExecute(t *testing.T) {
    testInit()

    var testConfigMap = map[string]string{
        // omitted
    }
    configMap := apconfig.NewTestConfig(testConfigMap)

    type args struct {
        bucketName        string
        prefix            string
        initDirPath       string
        expectedFilesPath string
    }
    tests := []struct {
        name   string
        args   args
    }{
        {
            name: "test01",
            args: args{
                bucketName:        "bucket-integrationtest-initbucket",
                prefix:            "test",
                initDirPath:       "../../testdata/integrationtest/s3/initdata/test",
                expectedFilesPath: "../../testdata/integrationtest/s3/expecteddata/test",
                },
        },
        // omitted
    }
    // (3) S3TestUtilの生成
    s3TestUtil := integrationtest.NewS3TestUtil(t, logger, configMap)
    
    for _, tt := range tests {
        t.Run(tt.name, func(t *testing.T) {
            
            // (4) バケットの初期化
            s3TestUtil.InitBucket(t , tt.args.bucketName, tt.args.prefix, tt.args.initDirPath)

            // テスト後の後処理
            t.Cleanup(func() {
                // (5) テスト後のオブジェクトの削除
                s3TestUtil.DeleteObjects(t, tt.args.bucketName, tt.args.prefix)
            })

            // テスト処理を実施

            // (6) リクエスト処理後のオブジェクトが期待値データと一致するかを確認
            s3TestUtil.AssertObjectList(t, tt.args.bucketName, tt.args.prefix, tt.args.expectedFilesPath)         
        })
    }
}
```

- （1） インポートするパッケージ。
- （2） テスト関数。
- （3） S3TestUtilを生成する。
- （4） バケットを初期化する。
- （5） テスト後にオブジェクトを削除する。
- （6） バケット内のオブジェクトの構成が期待値データと一致することを確認する。

### SQSのテスト

```golang

package service_test

// (1) インポート
import (
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/integrationtest"
    "gitlab.dev.kenpoapp.local/architecture-team/kenpoapp-fw-go.git/pkg/apconfig"
)

// (2) テスト関数
func TestExecute(t *testing.T) {
    testInit()

    var testConfigMap = map[string]string{
        // omitted
    }
    configMap := apconfig.NewTestConfig(testConfigMap)

    type args struct {
        queueName        string
        initMessages     []integrationtest.SqsMessageInput
        expectedMessages []integrationtest.SqsMessageInput
    }
    tests := []struct {
        name   string
        args   args
    }{
        {
            name: "test01",
            args: args{
                queueName: "test-standard-queue1",
                initMessages: []integrationtest.SqsMessageInput{
                    {
                        Message:        "test-standard-queue-1",
                    },
                },
                expectedMessages: []integrationtest.SqsMessageInput{
                    {
                        Message:        "test-standard-queue-1",
                    },
                },
            },
        },
        // omitted
    }
    // (3) SqsTestUtilの生成
    sqsTestUtilImpl := integrationtest.NewSQSTestUtil(t, configMap)
    
    for _, tt := range tests {
        t.Run(tt.name, func(t *testing.T) {
            
            // テスト処理を実施
            // キューにメッセージを送信

            // (4) メッセージが一致するかを確認
            sqsTestUtilImpl.AssertMessages(t, tt.args.queueName, tt.args.expectedMessages)
        })
    }
}
```

- （1） インポートするパッケージ。
- （2） テスト関数。
- （3） SqsTestUtilを生成する。
- （4） キューのメッセージを検証する。

## その他

その他の本機能に係る特記すべき事項を以下に示す。

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

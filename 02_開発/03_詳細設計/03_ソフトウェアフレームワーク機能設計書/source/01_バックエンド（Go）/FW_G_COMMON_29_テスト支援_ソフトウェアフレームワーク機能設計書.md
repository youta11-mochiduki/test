# ソフトウェアフレームワーク機能設計書（FW_G_COMMON_29：テスト支援）

## 機能概要

### 概要

処理結合テスト用の支援機能を提供する。

### 前提条件

前提条件を以下に示す。

処理結合テスト用のパッケージのため、処理結合テストでのみ使用すること。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ名 | 説明 |
| --- | --- | --- |
| 1 | github.com/gin-contrib | Ginウェブフレームワークの機能を拡張するためのミドルウェア。 |
| 2 | github.com/gin-gonic | Webアプリケーション構築のためのウェブフレームワーク。 |
| 3 | github.com/stretchr/testify | ユニットテストのアサーションライブラリ。 |
| 4 | github.com/aws/aws-lambda-go | AWSのLambda機能を使用する。 |
| 5 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |

### コンポーネント

#### コンポーネント図

コンポーネントの相関図を以下に示す。

![](images/integrationtest_test.png)

integrationtest（着色部）：本機能

#### コンポーネント一覧

コンポーネント一覧を以下に示す。

**コンポーネント一覧**

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | ビジネスロジック。<br>ビジネスロジックの構造体。ビジネスロジックの関数、フィールドを使用するため、ビジネスロジック毎に実装する。 |
| 2 | github.com/gin-contrib | Ginウェブフレームワークの機能を拡張するためのミドルウェア。 |
| 3 | github.com/gin-gonic | Webアプリケーション構築のためのウェブフレームワーク。 |
| 4 | github.com/stretchr/testify | ユニットテストのアサーションライブラリ。 |
| 5 | github.com/aws/aws-lambda-go | AWSのLambda機能を使用する。 |
| 6 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |

## 機能詳細

### API仕様

テスト支援機能のAPI仕様を以下に示す。

#### DynamoDB向けテスト支援のAPI仕様

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | CreateDynamoDBTable | テストで使用するDynamoDBのテーブル定義を受け取り、テスト用のDynamoDBテーブルを作成する。 | 引数 | \*testing.T | テスト時の設定を保持する構造体のポインタ | - |
| 1 | CreateDynamoDBTable | テストで使用するDynamoDBのテーブル定義を受け取り、テスト用のDynamoDBテーブルを作成する。 | 引数 | \*dynamodb.CreateTableInput | テーブル定義 | - |
| 1 | CreateDynamoDBTable | テストで使用するDynamoDBのテーブル定義を受け取り、テスト用のDynamoDBテーブルを作成する。 | 戻値 | - | - | - |
| 2 | InitDynamoDBTable | JSON形式のテストデータをファイルから読み出し、テスト用のDynamoDBテーブルに格納する。 | 引数 | \*testing.T | テスト時の設定を保持する構造体のポインタ | - |
| 2 | InitDynamoDBTable | JSON形式のテストデータをファイルから読み出し、テスト用のDynamoDBテーブルに格納する。 | 引数 | string | テストデータが記述されているファイルのパス | - |
| 2 | InitDynamoDBTable | JSON形式のテストデータをファイルから読み出し、テスト用のDynamoDBテーブルに格納する。 | 引数 | any | テストデータを格納するためにテストデータのキー値をメンバとして持つ構造体の配列かスライス【具体例】new(\[\]testpackage.TestStruct) | - |
| 2 | InitDynamoDBTable | JSON形式のテストデータをファイルから読み出し、テスト用のDynamoDBテーブルに格納する。 | 戻値 | - | - | - |
| 3 | ScanDynamoDBTable | 期待値データのファイル名を検証対象のテーブル名とし、DynamoDB内の該当テーブルのデータを取得する。 | 引数 | \*testing.T | テスト時の設定を保持する構造体のポインタ | - |
| 3 | ScanDynamoDBTable | 期待値データのファイル名を検証対象のテーブル名とし、DynamoDB内の該当テーブルのデータを取得する。 | 引数 | string | テーブル名 | - |
| 3 | ScanDynamoDBTable | 期待値データのファイル名を検証対象のテーブル名とし、DynamoDB内の該当テーブルのデータを取得する。 | 戻値 | \[\]map\[string\]any | Dynamodb内のデータ | - |
| 4 | AssertDynamoDB | リクエスト処理後のDB内のデータが期待値データと一致するかを確認する。 | 引数 | \*testing.T | テスト時の設定を保持する構造体のポインタ | - |
| 4 | AssertDynamoDB | リクエスト処理後のDB内のデータが期待値データと一致するかを確認する。 | 引数 | string | 期待値データが格納されたパステーブル定義 | - |
| 4 | AssertDynamoDB | リクエスト処理後のDB内のデータが期待値データと一致するかを確認する。 | 戻値 | - | - | - |
| 5 | AssertDynamoDBSpecificAttributes | リクエスト処理後のDB内の特定の属性のデータが期待値データと一致するかを確認する。 | 引数 | \*testing.T | テスト時の設定を保持する構造体のポインタ | - |
| 5 | AssertDynamoDBSpecificAttributes | リクエスト処理後のDB内の特定の属性のデータが期待値データと一致するかを確認する。 | 引数 | string | 期待値データが格納されたパス | - |
| 5 | AssertDynamoDBSpecificAttributes | リクエスト処理後のDB内の特定の属性のデータが期待値データと一致するかを確認する。 | 引数 | \[\]string | 検証から除外したい属性名（nilの場合は属性の除外を実施しない） | - |
| 5 | AssertDynamoDBSpecificAttributes | リクエスト処理後のDB内の特定の属性のデータが期待値データと一致するかを確認する。 | 戻値 | - | - | - |
| 6 | DeleteDynamoDBTable | テストデータが記述されているファイル名からテーブル名を取得し、該当テーブルをテスト用のDynamoDB環境から削除する。 | 引数 | \*testing.T | テスト時の設定を保持する構造体のポインタ | - |
| 6 | DeleteDynamoDBTable | テストデータが記述されているファイル名からテーブル名を取得し、該当テーブルをテスト用のDynamoDB環境から削除する。 | 引数 | string | テストデータが記述されているファイルのパス | - |
| 6 | DeleteDynamoDBTable | テストデータが記述されているファイル名からテーブル名を取得し、該当テーブルをテスト用のDynamoDB環境から削除する。 | 戻値 | - | - | - |
| 7 | GetTableNameFromFilePath | ファイルパスからテーブル名を取得し返却する。<br>テーブル名はファイル名から拡張子を除いたものとする。<br>本部品では業務開発者のテストコード作成時の作業量を減らすため、このような仕様（検証データのファイルパスと検証対象のテーブル名を両方テストコードで指定するのではなく、ファイルパスを指定すればテーブル名は自動で取得できる）としている。 | 引数 | string | ファイルが格納されているパス | - |
| 7 | GetTableNameFromFilePath | ファイルパスからテーブル名を取得し返却する。<br>テーブル名はファイル名から拡張子を除いたものとする。<br>本部品では業務開発者のテストコード作成時の作業量を減らすため、このような仕様（検証データのファイルパスと検証対象のテーブル名を両方テストコードで指定するのではなく、ファイルパスを指定すればテーブル名は自動で取得できる）としている。 | 戻値 | string | テーブル名 | - |

#### エラーレスポンス生成のAPI仕様

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | ValidationErrorResponse | 入力チェックのエラー。ユーザの再入力の再処理要求により業務再実行可能。 | 引数 | \*customerrors.ValidationError | 入力エラー構造体 | - |
| 1 | ValidationErrorResponse | 入力チェックのエラー。ユーザの再入力の再処理要求により業務再実行可能。 | 戻値 | int | HTTPステータスコード | - |
| 1 | ValidationErrorResponse | 入力チェックのエラー。ユーザの再入力の再処理要求により業務再実行可能。 | 戻値 | any | レスポンスデータ | - |
| 2 | BusinessErrorResponse | ビジネスロジックチェック（入力チェックではチェックできない、DBの外部のデータと突き合わせる必要があるチェック）のエラー。エラー発生後はユーザの画面操作によりシステムの正常ルートへの復帰が可能。 | 引数 | \*customerrors.BusinessErrors | 業務エラーの構造体 | - |
| 2 | BusinessErrorResponse | ビジネスロジックチェック（入力チェックではチェックできない、DBの外部のデータと突き合わせる必要があるチェック）のエラー。エラー発生後はユーザの画面操作によりシステムの正常ルートへの復帰が可能。 | 戻値 | int | HTTPステータスコード | - |
| 2 | BusinessErrorResponse | ビジネスロジックチェック（入力チェックではチェックできない、DBの外部のデータと突き合わせる必要があるチェック）のエラー。エラー発生後はユーザの画面操作によりシステムの正常ルートへの復帰が可能。 | 戻値 | any | レスポンスデータ | - |
| 3 | WarnErrorResponse | 個別の業務の設計範囲外のエラーではあるが、ユーザの画面操作によりシステムの正常ルートへの復帰が可能。 | 引数 | error | エラー情報 | - |
| 3 | WarnErrorResponse | 個別の業務の設計範囲外のエラーではあるが、ユーザの画面操作によりシステムの正常ルートへの復帰が可能。 | 戻値 | int | HTTPステータスコード | - |
| 3 | WarnErrorResponse | 個別の業務の設計範囲外のエラーではあるが、ユーザの画面操作によりシステムの正常ルートへの復帰が可能。 | 戻値 | any | レスポンスデータ | - |
| 4 | SystemErrorResponse | システムエラーのレスポンスを作成する（ビジネスロジックチェック時）。 | 引数 | \*customerrors.SystemError | システムエラー構造体 | - |
| 4 | SystemErrorResponse | システムエラーのレスポンスを作成する（ビジネスロジックチェック時）。 | 戻値 | int | HTTPステータスコード | - |
| 4 | SystemErrorResponse | システムエラーのレスポンスを作成する（ビジネスロジックチェック時）。 | 戻値 | any | レスポンスデータ | - |
| 5 | UnexpectedErrorResponse | システムエラーのレスポンスを作成する（想定外のエラー）。 | 引数 | error | エラー情報 | - |
| 5 | UnexpectedErrorResponse | システムエラーのレスポンスを作成する（想定外のエラー）。 | 戻値 | int | HTTPステータスコード | - |
| 5 | UnexpectedErrorResponse | システムエラーのレスポンスを作成する（想定外のエラー）。 | 戻値 | any | レスポンスデータ | - |

#### S3向けテスト支援のAPI仕様

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | InitBucket | 処理テストで使用するS3バケットの状態をinitDirPathで指定されたローカルディレクトリ内の構成で初期化する。<br>※バケット内のファイル削除は実施しないため、この関数を利用するときはバケット内にファイルが存在しない状態で利用すること（必要に応じてDeleteObjects関数を用いて事前にバケット内のファイルを削除しておくこと）。 | 引数 | \*testing.T | テスト時の設定を保持する構造体のポインタ | - |
| 1 | InitBucket | 処理テストで使用するS3バケットの状態をinitDirPathで指定されたローカルディレクトリ内の構成で初期化する。<br>※バケット内のファイル削除は実施しないため、この関数を利用するときはバケット内にファイルが存在しない状態で利用すること（必要に応じてDeleteObjects関数を用いて事前にバケット内のファイルを削除しておくこと）。 | 引数 | string | バケット名 | - |
| 1 | InitBucket | 処理テストで使用するS3バケットの状態をinitDirPathで指定されたローカルディレクトリ内の構成で初期化する。<br>※バケット内のファイル削除は実施しないため、この関数を利用するときはバケット内にファイルが存在しない状態で利用すること（必要に応じてDeleteObjects関数を用いて事前にバケット内のファイルを削除しておくこと）。 | 引数 | string | バケットの接頭辞 | - |
| 1 | InitBucket | 処理テストで使用するS3バケットの状態をinitDirPathで指定されたローカルディレクトリ内の構成で初期化する。<br>※バケット内のファイル削除は実施しないため、この関数を利用するときはバケット内にファイルが存在しない状態で利用すること（必要に応じてDeleteObjects関数を用いて事前にバケット内のファイルを削除しておくこと）。 | 引数 | string | 期待するS3バケットの初期状態を表すローカルディレクトリのパス | - |
| 1 | InitBucket | 処理テストで使用するS3バケットの状態をinitDirPathで指定されたローカルディレクトリ内の構成で初期化する。<br>※バケット内のファイル削除は実施しないため、この関数を利用するときはバケット内にファイルが存在しない状態で利用すること（必要に応じてDeleteObjects関数を用いて事前にバケット内のファイルを削除しておくこと）。 | 戻値 | - | - | - |
| 2 | AssertObjectList | S3の対象バケット内の特定プレフィックス配下の状態（ディレクトリ構成やファイル構成）が期待値データのパス（expectedFilesPath）で指定されたディレクトリ内の構成と一致するかを検証する。※ファイルの中身まで一致するかは検証しない。 | 引数 | \*testing.T | テスト時の設定を保持する構造体のポインタ | - |
| 2 | AssertObjectList | S3の対象バケット内の特定プレフィックス配下の状態（ディレクトリ構成やファイル構成）が期待値データのパス（expectedFilesPath）で指定されたディレクトリ内の構成と一致するかを検証する。※ファイルの中身まで一致するかは検証しない。 | 引数 | string | バケット名 | - |
| 2 | AssertObjectList | S3の対象バケット内の特定プレフィックス配下の状態（ディレクトリ構成やファイル構成）が期待値データのパス（expectedFilesPath）で指定されたディレクトリ内の構成と一致するかを検証する。※ファイルの中身まで一致するかは検証しない。 | 引数 | string | 検証対象の条件となるオブジェクトキーのprefix<br>条件なし（バケット内全て）とする場合空文字（""）とすること | - |
| 2 | AssertObjectList | S3の対象バケット内の特定プレフィックス配下の状態（ディレクトリ構成やファイル構成）が期待値データのパス（expectedFilesPath）で指定されたディレクトリ内の構成と一致するかを検証する。※ファイルの中身まで一致するかは検証しない。 | 引数 | string | 期待値データのパス | - |
| 2 | AssertObjectList | S3の対象バケット内の特定プレフィックス配下の状態（ディレクトリ構成やファイル構成）が期待値データのパス（expectedFilesPath）で指定されたディレクトリ内の構成と一致するかを検証する。※ファイルの中身まで一致するかは検証しない。 | 戻値 | - | - | - |
| 3 | AssertObject | S3から取得したオブジェクトの中身が期待するファイルの中身と一致するかを検証する。 | 引数 | \*testing.T | テスト時の設定を保持する構造体のポインタ | - |
| 3 | AssertObject | S3から取得したオブジェクトの中身が期待するファイルの中身と一致するかを検証する。 | 引数 | string | バケット名 | - |
| 3 | AssertObject | S3から取得したオブジェクトの中身が期待するファイルの中身と一致するかを検証する。 | 引数 | string | 対象オブジェクトのパス | - |
| 3 | AssertObject | S3から取得したオブジェクトの中身が期待するファイルの中身と一致するかを検証する。 | 引数 | string | 期待するファイルのパス | - |
| 3 | AssertObject | S3から取得したオブジェクトの中身が期待するファイルの中身と一致するかを検証する。 | 戻値 | - | - | - |
| 4 | DeleteObjects | S3の対象バケット内の特定プレフィックス配下のオブジェクトをすべて削除する。 | 引数 | \*testing.T | テスト時の設定を保持する構造体のポインタ | - |
| 4 | DeleteObjects | S3の対象バケット内の特定プレフィックス配下のオブジェクトをすべて削除する。 | 引数 | string | バケット名 | - |
| 4 | DeleteObjects | S3の対象バケット内の特定プレフィックス配下のオブジェクトをすべて削除する。 | 引数 | string | 検証対象の条件となるオブジェクトキーのprefix<br>条件なし（バケット内全て）とする場合空文字（""）とすること | - |
| 4 | DeleteObjects | S3の対象バケット内の特定プレフィックス配下のオブジェクトをすべて削除する。 | 戻値 | - | - | - |

#### SQS向けテスト支援のAPI仕様

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | AssertMessages | 指定したキューからメッセージを受信し、メッセージ本文とメッセージグループID（FIFOキューのみ）が正解データと一致するかを検証する。 | 引数 | \*testing.T | テスト時の設定を保持する構造体のポインタ | - |
| 1 | AssertMessages | 指定したキューからメッセージを受信し、メッセージ本文とメッセージグループID（FIFOキューのみ）が正解データと一致するかを検証する。 | 引数 | string | メッセージ検証を行いたいキュー名 | - |
| 1 | AssertMessages | 指定したキューからメッセージを受信し、メッセージ本文とメッセージグループID（FIFOキューのみ）が正解データと一致するかを検証する。 | 引数 | \[\]SqsMessageInput | メッセージ本文とメッセージグループIDの正解データ | - |
| 1 | AssertMessages | 指定したキューからメッセージを受信し、メッセージ本文とメッセージグループID（FIFOキューのみ）が正解データと一致するかを検証する。 | 戻値 | - | - | - |

### プロパティ

本機能で使用するプロパティを以下に示す。

| No | キー（論理名） | キー（物理名） | 概要 | デフォルト値 |
| --- | --- | --- | --- | --- |
| 1 | DynamoDB Localのエンドポイント | LOCAL_ENDPOINT | DynamoDB Localのエンドポイント。環境変数に設定されている場合、そのエンドポイントを使用する。 | ""（空文字） |
| 2 | DynamoDB Localのアクセスキー | ACCESS_KEY_ID | DynamoDB Localのアクセスキー。環境変数に設定されている場合、そのアクセスキーを使用する。 | ""（空文字） |
| 3 | DynamoDB Localのシークレットアクセスキー | SECRET_ACCESS_KEY | DynamoDB Localのシークレットアクセスキー。環境変数に設定されている場合、そのシークレットアクセスキーを使用する。 | ""（空文字） |
| 4 | DynamoDB Localのトークン | TOKEN | DynamoDB Localのトークン。環境変数に設定されている場合、そのトークンを使用する。 | ""（空文字） |
| 5 | SQSのエンドポイント | SQS_LOCAL_ENDPOINT | SQSのエンドポイント。環境変数に設定されている場合、そのエンドポイントを使用する。 | ""（空文字） |

## 使用例

テスト実行の支援を行うための使用例を以下に示す。

DynamoDBテスト使用例

```golang

package service_test

// インポート（1）
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/integrationtest"
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/apconfig"
    "github.com/aws/aws-sdk-go-v2/service/dynamodb"
)

// 関数呼び出し（2）
func TestExecute(t *testing.T) {
    testInit()

    var testConfigMap = map[string]string{
        // omitted
    }
    configMap := apconfig.NewTestConfig(testConfigMap)

    // テスト用のテーブル構造体の定義
    type IntegrationTestTable struct {
        Key1 string `dynamodbav:"key1" json:"key1"`
        Key2 string `dynamodbav:"key2" json:"key2"`
    }
    
    type fields struct {
        dynamoDBClient *dynamodb.Client
        config         apconfig.Config
    }
    type args struct {
        expectedDataPath string
        initDataPath string
        testDataPath string
        s any
        tableDefinition *dynamodb.CreateTableInput
    }
    tests := []struct {
        name   string
        fields fields
        args   args
    }{
        {
            name: "test01",
            args: args{
                expectedDataPath: "../../testdata/integrationtest/dynamodb/expecteddata/TestTable.json",
                initDataPath: "../../testdata/integrationtest/dynamodb/initdata/IntegrationTestTable.json",
                testDataPath: "../../testdata/integrationtest/dynamodb/expecteddata/TestTable.json",
                s:            new([]IntegrationTestTable),
                tableDefinition: &dynamodb.CreateTableInput{
                    AttributeDefinitions: []types.AttributeDefinition{
                        {
                            AttributeName: aws.String("key1"),
                            AttributeType: types.ScalarAttributeTypeS,
                        },
                    },
                    KeySchema: []types.KeySchemaElement{
                        {
                            AttributeName: aws.String("key1"),
                            KeyType:       types.KeyTypeHash,
                        },
                    },
                    TableName: aws.String("CreateDynamoDBTestTable"),
                },
            },
        // omitted
        }
    }
    // DynamoDBの初期化 （3）
    dbTestUtil := integrationtest.NewDynamoDBTestUtil(t, configMap)
    
    for _, tt := range tests {
        t.Run(tt.name, func(t *testing.T) {
            
            // テスト用DynamoDBテーブルの作成 （4）
            dbTestUtil.CreateDynamoDBTable(t, tt.args.tableDefinition)

            // テスト後の後処理
            t.Cleanup(func() {
                // テスト後のDynamoDBテーブルの削除 （5）
                dbTestUtil.DeleteDynamoDBTable(t, tt.args.testDataPath)
            })

            // テストデータをDynamoDBテーブルに格納 （6）
            dbTestUtil.InitDynamoDBTable(t, tt.args.initDataPath, tt.args.s)

            // テスト処理を実施

            // リクエスト処理後のDB内のデータが期待値データと一致するかを確認 （7）
            dbTestUtil.AssertDynamoDB(t, tt.args.expectedDataPath)          
        })
    }
}
```

- （1） インポートするパッケージ。
- （2） テスト関数実行。
- （3） DynamoDBの初期化処理。
- （4） テスト用のテーブルを作成。
- （5） テスト後の後処理。
- （6） テスト用のテーブルにデータを格納。
- （7） テーブル内のデータと期待値のデータが一致していることを確認。

エラーレスポンス生成テスト使用例

```golang

package service_test

// インポート（1）
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/integrationtest"
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/apconfig"
    "github.com/aws/aws-sdk-go-v2/service/dynamodb"
)

var (
    lambdaHandler handler.APITriggeredLambdaHandlerFunc
)

// 初期化処理（2）
func testInit() {
    // omitted

    errorResponse := integrationtest.NewErrorResponsesImpl(messageSource)
    ginLambda := ginadapter.New(ac.GetAPILambdaHandler().GetDefaultGinEngine(errorResponse, nil))
    lambdaHandler = ac.GetAPILambdaHandler().Handle(ginLambda, errorResponse)

    // omitted
}

// 関数呼び出し（3）
func TestExecute(t *testing.T) {
    testInit()

    tests := []struct {
        name string
        err error
        // omitted
    }{
        {
            name: "test01",
            err: customerrors.NewValidationError("validation error"),
            // omitted
        }
    }
    for _, tt := range tests {
        t.Run(tt.name, func(t *testing.T) {
            // テスト処理を実施
            _, err := lambdaHandler(context.Background(), tt.args.req)
            if err != nil {
                assert.Equal(t, tt.err, err)
            }
        })
    }
}
```

- （1） インポートするパッケージ。
- （2） テスト初期化処理。NewErrorResponsesImplを呼び出し、エラーレスポンス生成のための構造体を作成。APIのLambdaハンドラを作成。
- （3） テスト関数実行。

S3テスト使用例

```golang

package service_test

// インポート（1）
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/integrationtest"
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/apconfig"
)

// 関数呼び出し（2）
func TestExecute(t *testing.T) {
    testInit()

    var testConfigMap = map[string]string{
        // omitted
    }
    configMap := apconfig.NewTestConfig(testConfigMap)

    type args struct {
        bucketName          string
        prefix              string
        initDirPath         string
        expectedObjectsList []string
    }
    tests := []struct {
        name   string
        args   args
    }{
        {
            name: "test01",
            args: args{
                bucketName:          "bucket-integrationtest-initbucket",
                prefix:              "test",
                initDirPath:         "../../testdata/integrationtest/s3/initdata/test",
                expectedObjectsList: []string{"test1.txt"},
                },
        },
        // omitted
    }
    // S3の初期化 （3）
    s3TestUtil := integrationtest.NewS3TestUtil(t, logger, configMap)
    
    for _, tt := range tests {
        t.Run(tt.name, func(t *testing.T) {
            
            // バケット初期化 （4）
            s3TestUtil.InitBucket(t , tt.args.bucketName, tt.args.prefix, tt.args.initDirPath)

            // テスト後の後処理
            t.Cleanup(func() {
                // テスト後のオブジェクトの削除 （5）
                s3TestUtil.DeleteObjects(t, tt.args.bucketName, tt.args.prefix)
            })

            // テスト処理を実施

            // リクエスト処理後のオブジェクトが期待値データと一致するかを確認 （6）
            s3TestUtil.AssertObjectList(t, tt.args.bucketName, tt.args.expectedObjectsList)         
        })
    }
}
```

- （1） インポートするパッケージ。
- （2） テスト関数実行。
- （3） テスト用のS3アクセサの初期化処理。
- （4） オブジェクトを作成。
- （5） テスト後の後処理。
- （6） バケット内のオブジェクトと期待値のデータが一致していることを確認。

SQSテスト使用例

```golang

package service_test

// インポート（1）
import (
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/integrationtest"
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/apconfig"
)

// 関数呼び出し（2）
func TestExecute(t *testing.T) {
    testInit()

    var testConfigMap = map[string]string{
        // omitted
    }
    configMap := apconfig.NewTestConfig(testConfigMap)

    type args struct {
        queueName        string
        initMessages     []SqsMessageInput
        expectedMessages []SqsMessageInput
    }
    tests := []struct {
        name   string
        args   args
    }{
        {
            name: "test01",
            args: args{
                queueName: "test-standard-queue1",
                initMessages: []SqsMessageInput{
                    {
                        Message:        "test-standard-queue-1",
                        MessageGroupId: "",
                    },
                },
                expectedMessages: []SqsMessageInput{
                    {
                        Message:        "test-standard-queue-1",
                        MessageGroupId: "",
                    },
                },
            },
        },
        // omitted
    }
    // SQSの初期化 （3）
    sqsTestUtilImpl := NewSQSTestUtil(t, configMap)
    
    for _, tt := range tests {
        t.Run(tt.name, func(t *testing.T) {
            
            // テスト処理を実施
            // キューにメッセージを送信

            // メッセージが一致するかを確認 （4）
            sqsTestUtilImpl.AssertMessages(t, tt.args.queueName, tt.args.expectedMessages)
        })
    }
}
```

- （1） インポートするパッケージ。
- （2） テスト関数実行。
- （3） テスト用のSQSアクセサの初期化処理。
- （4） メッセージの検証。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

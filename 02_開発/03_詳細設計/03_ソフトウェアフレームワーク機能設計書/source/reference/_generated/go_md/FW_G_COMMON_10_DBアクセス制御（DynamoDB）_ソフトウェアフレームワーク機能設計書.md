# ソフトウェアフレームワーク機能設計書（FW_G_COMMON_10：DBアクセス制御（DynamoDB））

## 機能概要

### 概要

APからKVS（DynamoDB）の接続情報等、物理的な位置情報を隠蔽し、APがDBへアクセスできる機構を提供する。

### 前提条件

前提条件を以下に示す。

なし。

### 利用ライブラリ

利用ライブラリを以下に示す。

**利用ライブラリ**

| No | ライブラリ | 説明 |
| --- | --- | --- |
| 1 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 2 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 3 | github.com/aws/aws-xray-sdk-go | AWS X-Rayを使用する。 |

### コンポーネント

#### コンポーネント図

コンポーネントの相関図を以下に示す。

![](images/dynamodb_component.png)  
db（着色部）：本機能

| No | コンポーネント名 | 説明 |
| --- | --- | --- |
| 1 | ビジネスロジック | ビジネスロジック。<br>ビジネスロジックの構造体。ビジネスロジックの関数、フィールドを使用するため、ビジネスロジック毎に実装する。 |
| 2 | Accessor | DBアクセス（DynamoDB）制御のインターフェイス。 |
| 3 | DynamoDBAccessor | DBアクセス（DynamoDB）制御の構造体。 |
| 4 | commoncontext | コンテキストの取得や設定をする。 |
| 5 | appConfigConfig | リソースや環境設定の設定をする。 |
| 6 | Logger | ロギングのインターフェイス。 |
| 7 | github.com/aws/aws-sdk-go-v2 | AWSのサービスを使用する。 |
| 8 | github.com/aws/aws-xray-sdk-go | AWS X-Rayを使用する。 |
| 9 | github.com/cockroachdb/errors | エラーにデバッグ情報やスタック情報を追加する。 |
| 10 | table | DynamoDBのテーブル情報を管理する。 |
| 11 | input | DynamoDBの入力情報を管理する。 |
| 12 | sdkhttpclient | タイムアウトやリトライ設定を行う。 |

## 機能詳細

### API仕様

DBアクセス制御（DynamoDB）のAPI仕様を以下に示す。

| No | 関数名 | 関数説明 | 引数/戻値 | 型 | 論理項目名 | 備考 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | GetItemSdk | GetItemを呼び出す。 | 引数 | \*dynamodb.GetItemInput | GetItemの入力 | - |
| 1 | GetItemSdk | GetItemを呼び出す。 | 戻値 | \*dynamodb.GetItemOutput | GetItemの出力 | - |
| 1 | GetItemSdk | GetItemを呼び出す。 | 戻値 | error | エラーオブジェクト | - |
| 2 | UpdateItemSdk | UpdateItemを呼び出す。 | 引数 | \*dynamodb.UpdateItemInput | UpdateItemの入力 | - |
| 2 | UpdateItemSdk | UpdateItemを呼び出す。 | 戻値 | \*dynamodb.UpdateItemOutput | UpdateItemの出力 | - |
| 2 | UpdateItemSdk | UpdateItemを呼び出す。 | 戻値 | error | エラーオブジェクト | - |
| 3 | PutItemSdk | PutItemを呼び出す。 | 引数 | \*dynamodb.PutItemInput | PutItemの入力 | - |
| 3 | PutItemSdk | PutItemを呼び出す。 | 戻値 | \*dynamodb.PutItemOutput | PutItemの入力 | - |
| 3 | PutItemSdk | PutItemを呼び出す。 | 戻値 | error | エラーオブジェクト | - |
| 4 | QuerySdk | Queryを呼び出す。 | 引数 | \*dynamodb.QueryInput | Queryの入力 | - |
| 4 | QuerySdk | Queryを呼び出す。 | 戻値 | \*dynamodb.QueryOutput | Queryの出力 | - |
| 4 | QuerySdk | Queryを呼び出す。 | 戻値 | error | エラーオブジェクト | - |
| 5 | QueryPagesSdk | QueryPagesを呼び出す。 | 引数 | \*dynamodb.QueryInput | Queryの入力 | - |
| 5 | QueryPagesSdk | QueryPagesを呼び出す。 | 引数 | func(\*dynamodb.QueryOutput) bool | Queryの出力 | - |
| 5 | QueryPagesSdk | QueryPagesを呼び出す。 | 戻値 | error | エラーオブジェクト | - |
| 6 | DeleteItemSdk | DeleteItemを呼び出す。 | 引数 | DeleteItemInput | DeleteItemの入力 | - |
| 6 | DeleteItemSdk | DeleteItemを呼び出す。 | 戻値 | \*dynamodb.DeleteItemOutput | DeleteItemの出力 | - |
| 6 | DeleteItemSdk | DeleteItemを呼び出す。 | 戻値 | error | エラーオブジェクト | - |
| 7 | BatchGetItemSdk | BatchGetItemを呼び出す。 | 引数 | \*dynamodb.BatchGetItemInput | BatchGetItemの入力 | - |
| 7 | BatchGetItemSdk | BatchGetItemを呼び出す。 | 戻値 | \*dynamodb.BatchGetItemOutput | BatchGetItemの出力 | - |
| 7 | BatchGetItemSdk | BatchGetItemを呼び出す。 | 戻値 | error | エラーオブジェクト | - |
| 8 | BatchWriteItemSdk | BatchWriteItemを呼び出す。 | 引数 | \*dynamodb.BatchWriteItemInput | BatchWriteItemの入力 | - |
| 8 | BatchWriteItemSdk | BatchWriteItemを呼び出す。 | 戻値 | \*dynamodb.BatchWriteItemOutput | BatchWriteItemの入力 | - |
| 8 | BatchWriteItemSdk | BatchWriteItemを呼び出す。 | 戻値 | error | エラーオブジェクト | - |

※dynamodbの引数、エラーオブジェクトについては以下を参照されたい。  
<https://docs.aws.amazon.com/sdk-for-go/api/service/dynamodb>

## 使用例

### 本サービス使用例

使用例を以下に示す。

初期化処理

```golang
// 業務の初期化処理
func initBiz(ac component.ApplicationContext, r *gin.Engine) {
    // omitted

    // ビジネスロジックの作成 （1）
    sampleService := service.New(ac.GetDynamoDBAccessor())

    // omitted
}
```

- （1） ビジネスロジック初期化時に、componentから必要な機能を取得し、ビジネスロジック側で利用できる状態にする。

ビジネスロジック

```golang
package service

// インポート （1）
import (
    "fmt"
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/db"
    "gitlab.ere.cicd.local/architecture-team/appbase.git/pkg/logging"
    "github.com/aws/aws-sdk-go-v2/service/dynamodb"
)

type SampleService interface {
    Execute() (*entity.Sample, error)
}

// ビジネスロジック構造体の定義
type sampleService struct {
    db      db.Accessor
}

// 初期化処理 （2）
func New(db.Accessor) SampleService {
    return &sampleService{
        db:     db.Accessor,
    }
}

// 業務処理 （3）
func (s *sampleService)Execute() (*entity.Sample, error) {

    // ommited

    input := &dynamodb.PutItemInput{
        // omitted
    }

    // DynamoDBに追加 （4）
    _, err := s.db.PutItemSdk(input)

    // ommited
}
```

- （1） インポートするパッケージ。
- （2） ビジネスロジック構造体の初期化処理。
- （3） ビジネスロジックの実行処理。
- （4） DynamoDBに追加。

## その他

その他の本サービスに係る特記すべき事項を以下に示す。

なし。

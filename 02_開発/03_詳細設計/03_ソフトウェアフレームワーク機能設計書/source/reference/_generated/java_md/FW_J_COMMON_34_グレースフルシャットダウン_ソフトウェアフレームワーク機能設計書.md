# ソフトウェアフレームワーク機能設計書（FW_J_COMMON_34：グレースフルシャットダウン）

## 機能概要

### 概要

グレースフルシャットダウン（Graceful Shutdown）とは、アプリケーションを安全かつ適切に終了させるプロセスのことである。データの損失や破損を防ぎ、システムの整合性を維持することを目的としている。

本システムでは、オンラインAPのスケールインや運用によるAPのシャットダウン時に、実行中のオンライン処理が安全に停止するよう終了させる機構（グレースフルシャットダウン）を提供する。

これにより、オンライン処理の場合、アプリケーションの終了時に進行中のリクエストを適切に処理し、新しいリクエストを拒否しつつ、既存の処理を完了させることができる。

### API一覧

Spring Bootの、組み込みTomcatをグレースフルシャットダウンする機能を利用するため、独自のAPIは、なし。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.boot: spring-boot-stater-webmvc | Spring Bootアプリケーションで Web アプリケーション、RESTful Webサービスを迅速に構築、Spring Bootの基本的な機能を提供するためのスターターパッケージ |

### コンポーネント構成

なし。

### 実現方式

Spring Bootでは、組み込みTomcatをグレースフルシャットダウンすることができる。

graceful shutdown機能について、詳細は Springフレームワークの[Graceful Shutdown](https://docs.spring.io/spring-boot/reference/web/graceful-shutdown.html)についてのドキュメントを参照。

## 機能詳細

### API仕様

なし。

### プロパティ／環境変数

本機能で使用するプロパティについては、以下のプロパティを設定ファイル（application.yml）に設定する。

- application.yml

| No | プロファイル名 | 設定値 | デフォルト値 | 説明 |
| --- | --- | --- | --- | --- |
| 1 | server.shutdown | graceful | graceful | グレースフルシャットダウンを有効にする |
| 2 | spring. lifecycle.timeout-per-shutdown-phase | （例）20s | 30s | シャットダウンまでの猶予期間 |

※猶予期間はアプリケーションの特性に合わせて、1リクエストに掛かる最大時間を考慮して設定すること

## 利用例

- application.ymlでのグレースフルシャットダウンの設定例

server:

shutdown: graceful

spring:

lifecycle:

timeout-per-shutdown-phase: 20s

## その他

### システム基盤とのインタフェース

ECSとSpring Bootが連携してグレースフルシャットダウンを実現するためには、複数のレイヤーで適切な設定が必要となる。

- ECSのタスク定義

graceful shutdownの流れは以下の通りとなる。

1.  ECSがSIGTERMシグナルをコンテナに送信

2.  アプリケーションがSIGTERMシグナルを検知すると、graceful shutdownを開始

3.  タイムアウトが経過すると、ECSがSIGKILLシグナルをコンテナに送信

4.  アプリケーションが強制的にシャットダウンする

graceful shutdownを正常に終了するには、③のSIGKILLシグナルを送信する前に、アプリケーションが適切に終了している必要がある。

そのため、stopTimeout（コンテナが停止信号を受け取ってから強制終了されるまでの時間）の時間を適切に設定すること。

※Spring Bootのシャットダウンタイムアウトよりも長く設定すること。（Spring Bootのシャットダウンプロセスに十分な時間を与える）

ECSではFargate 起動タイプを使用するタスクの場合、停止タイムアウト値（stopTimeout）のデフォルトは30秒であり、最大120秒が設定可能である。

そのため、1リクエストの処理が最大120秒を超える場合は、グレースフルシャットダウンがタイムアウトにより強制終了される事項に留意すること。

```
{
"containerDefinitions": \[
{
"name": "xxx-spring-boot-app",
"image": "xxx-spring-boot-image:latest",
"stopTimeout": 120,
...
}
\],
...
}
```

タスク定義の設定例を以下に示す。

- Dockerfile

ENTRYPOINT \["java", "-D…（省略）…", "-jar", "/app.jar"\]

Dockerfileで、SIGTERMシグナルを適切に処理するようにエントリーポイントを設定する。これにより、Javaプロセス（Spring Bootアプリケーション）がPID 1となり、ECSから送られたSIGTERMを直接受け取ることができる。

なお、「FW_J_COMMON_32 GCログ等転送」機能を利用する場合のように、JavaAPを、シェルスクリプトを経由して実行すると、そのままだと、シェルスクリプトがエントリプロセスになり、Javaのプロセスが子プロセスになるため、SIGTERMが伝わらず、安全にJava APをシャットダウンできない。

親プロセスであるシェルスクリプトが子プロセスを正常にシャットダウンする責任があるため、この場合は、記事「[ECSのアプリケーションを正常にシャットダウンする方法](https://aws.amazon.com/jp/blogs/news/graceful-shutdowns-with-ecs/)」の通り、execコマンドを利用しJavaをシェルと同一プロセス（PID 1）として実行するか、親プロセス側のシェルスクリプトがSIGTERMシグナルを待ち受けJavaの子プロセスにもSIGTERMを投げるように実装する必要がある。

### 利用するDBテーブル

なし。

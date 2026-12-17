# ソフトウェアフレームワーク機能設計書（FW_J_ONLINE_11：ページネーション（検索結果分割））

## 機能概要

### 概要

本機能は、検索条件に一致するデータをページ分割する機能を提供する。

### API一覧

本システムでは、Spring Data から提供されている[ページネーションのAPI](https://docs.spring.io/spring-data/commons/reference/api/java/org/springframework/data/domain/Pageable.html)を参照することで実現することとし、本システム独自のAPIは提供しない。

## 機能実現方式

### 利用ライブラリ

本機能が利用する主なライブラリを以下に示す。

| ライブラリ名 | 説明 |
| --- | --- |
| org.springframework.data<br>/spring-data-commons | Springフレームワークの基本コンポーネントを使用することで、データストアに依存しない汎用的なページネーション機能を実装できるパッケージ |

### コンポーネント構成

なし。

### 実現方式

#### Spring Dataによる実現方式

本機能では、Spring Dataより提供されているページ検索用の機能により実現する。

Spring Dataより提供されているページ検索用の機能について以下に示す。

| No | 説明 |
| --- | --- |
| \(1\) | リクエストパラメータよりページ検索に必要な情報(検索対象のページ位置、取得件数、ソート条件)を抽出し、抽出した情報を org.springframework.data.domain.Pageable のオブジェクトとしてControllerの引数に引き渡す。 |
| \(2\) | ページ情報(合計件数、該当ページのデータ、検索対象のページ位置、取得件数、ソート条件)を保持する。この機能は、 org.springframework.data.domain.Page インタフェースとして提供されている。 |
| \(3\) | データベースアクセスとしてSpring Data JPAを使用する場合は、RepositoryのQueryメソッドの引数に Pageable オブジェクトを指定することで、該当ページの情報が Page オブジェクトとして返却される。 |

ページ検索用のリクエストパラメータについて、Spring Dataより提供されているページ検索用のリクエストパラメータは以下の3つとなる。

| No | パラメータ | 説明 |
| --- | --- | --- |
| (1) | page | 検索対象のページ位置を指定するためのリクエストパラメータ。<br>値には、0以上の数値を指定する。<br>デフォルトの設定では、ページ位置の値は 0 から開始する。そのため、1ページ目のデータを取得する場合は 0 を、2ページ目のデータを取得する場合は 1 を指定する必要がある。 |
| (2) | size | 取得する件数を指定するためのリクエストパラメータ。<br>値には、1以上の数値を指定する。 |
| (3) | sort | ソート条件を指定するためのパラメータ(複数指定可能)。<br>値には、{ソート項目名(,ソート順)} の形式で指定する。<br>ソート順には、ASC 又は DESC のどちらかの値を指定し、省略した場合は ASC が適用される。 |

#### ページネーションの処理フロー

Spring Dataより提供されているページネーション機能を利用した際の処理フローは、以下の通り。

| No | 処理 | 説明 |
| --- | --- | --- |
| (1) | リクエスト | 検索条件と共に、リクエストパラメータとして検索対象のページ位置(page)と取得件数(size)を指定してリクエストを送信する。 |
| (2) | Springフレームワーク | Spring DataのPageableHandlerMethodArgumentResolver で、リクエストパラメータに指定されている検索対象のページ位置(page)と取得件数(size)を取得し、 Pageable オブジェクトを生成する。<br>生成された Pageable オブジェクトは、Controllerのハンドラメソッドの引数に設定される。 |
| (3) | Controller | Controllerは、引数で受け取った Pageable オブジェクトを、Serviceのメソッドに引き渡す。 |
| (4) | Service | Serviceは、引数で受け取った Pageable オブジェクトを、 RepositoryのQueryメソッドに引き渡す。 |
| (5) | Repository | Repositoryは、検索条件に一致するデータの合計件数(totalElements)と、引数で受け取った Pageable オブジェクトに指定されているページ位置(page)と取得件数(size)の範囲に存在するデータを、データベースより取得する。取得した合計件数(totalElements)、取得データ(content)、引数で受け取った Pageable オブジェクトより Page オブジェクトを作成し、Service及びControllerへ返却する |
| (6) | Controller | Controllerは、返却された Page オブジェクトをJSONデータへ変換して呼出元に返却する。（または、Modelオブジェクトに格納して指定先（画面）に遷移する） |

## 機能詳細

### API仕様

Spring Data から提供されているページネーションのAPIを参照のこと。

- [org.springframework.data.web.PageableDefault](https://spring.pleiades.io/spring-data/commons/docs/current/api/org/springframework/data/web/PageableDefault.html)

- [org.springframework.data.domain.Pageable](https://spring.pleiades.io/spring-data/commons/docs/current/api/org/springframework/data/domain/Pageable.html)

- [org.springframework.data.domain.Page](https://spring.pleiades.io/spring-data/commons/docs/current/api/org/springframework/data/domain/Page.html)

- [org.springframework.data.domain.PageImpl](https://spring.pleiades.io/spring-data/commons/docs/current/api/org/springframework/data/domain/PageImpl.html)

### プロパティ／環境変数

本機能で使用するプロパティについては設定ファイル（application.yml）に設定する。

詳細は [Spring Framework のアプリケーションプロパティ設定一覧についてのドキュメント](https://docs.spring.io/spring-boot/appendix/application-properties/index.html#appendix.application-properties.data)を参照。

spring:

data:

web:

pageable:

default-page-size: 10 \# デフォルトのページサイズ

max-page-size: 100 \# 最大ページサイズ

page-parameter: page \# ページパラメータ名

size-parameter: size \# サイズパラメータ名

one-indexed-parameters: true \# ページ番号を1から開始

sort:

sort-parameter: sort \# ソートパラメータ名

設定例：

## 利用例

### アプリケーション層

#### Controller

ページ検索に必要な情報(検索対象のページ位置、取得件数、ソート条件) を保持するPageableオブジェクトを、Controllerの引数として受け取り、Serviceのメソッドに引き渡す。

@RestController

@RequestMapping("/api/users")

public class UserController {

private final UserService userService;

// 基本的なページネーション

@GetMapping

public ResponseEntity\<Page\<UserDTO\>\> getUsers(

@PageableDefault(size = 20, sort = "id", direction = Sort.Direction.DESC)

Pageable pageable) {

return ResponseEntity.ok(userService.findAll(pageable));

}

// 検索条件付きページネーション

@GetMapping("/search")

public ResponseEntity\<Page\<UserDTO\>\> searchUsers(

@RequestParam String name,

@PageableDefault(size = 20) Pageable pageable) {

return ResponseEntity.ok(userService.search(name, pageable));

}

}

※ページ検索に必要な情報(検索対象のページ位置、取得件数、ソート条件)がリクエストパラメータに指定されていない場合は、@PageableDefaultでデフォルト値を設定して適用される。

### ドメイン層

#### Service

Pageableオブジェクトを、Serviceのメソッドの引数として受け取り、Repositoryのメソッドに引き渡す、Repositoryインタフェースに実装したQueryメソッドを呼び出す。

@Service

@Transactional(readOnly = true)

public class UserService {

private final UserRepository userRepository;

public Page\<UserDTO\> findAll(Pageable pageable) {

return userRepository.findAll(pageable)

.map(this::convertToDto);

}

public Page\<UserDTO\> search(String name, Pageable pageable) {

return userRepository.findByNameContaining(name, pageable)

.map(this::convertToDto);

}

}

※必要に応じて、検索結果が0件の場合の処理を実装する。

### インフラ層

#### Repository

本システムは、MyBatisを利用してインフラ層を実装する。MyBatis3を使用してデータベースにアクセスする場合は、Controllerから受け取ったPageableオブジェクトより、必要な情報を抜き出してRepositoryに引き渡す。実装方法は以下に示す。

なお、検索条件に一致するデータ件数が多くなる可能性がある場合は、MyBatis3標準方式（方法１）のページネーション検索ではなく、SQL絞り込み方式（方法２）の採用した方がよいため、本システムでは、通常、方法2の実装手順を推奨する。[TERASOLUNA Server Framework開発ガイドライン](https://terasolunaorg.github.io/guideline/current/ja/ArchitectureInDetail/DataAccessDetail/DataAccessMyBatis3.html#dataaccessmybatis3howtousefindpageusingmybatisfunction)をあわせて参照するとよい。

##### 方法１：MyBatis3のorg.apache.ibatis.session.RowBoundsクラスを使用する

Service側でPageableオブジェクトをMyBatis3が取得範囲を指定するため用意されているクラスorg.apache.ibatis.session.RowBoundsに変換して、Repositoryに引き渡す。

import org.apache.ibatis.session.RowBounds;

public interface UserRepository {

List\<User\> findPageByCriteria(UserSearch search,

RowBounds rowBounds);

}

Repository

- Service

@Transactional

@Service

public class UserServiceImpl implements UserService {

@Inject

UserRepository userRepository;

@Transactional(readOnly = true)

@Override

public Page\<User\> searchUsers(UserSearch search, Pageable pageable) {

long total = userRepository.countBySearch(search);

List\<User\> Users;

RowBounds rowBounds = new RowBounds((int) pageable.getOffset(),

pageable.getPageSize());

Users = userRepository.findUsersBySearch(search, rowBounds);

return new PageImpl\<\>(Users, pageable, total);

}

}

##### 方法２：SQL絞り込み方式

SQL絞り込み方式は、データベースから提供されている範囲検索の仕組みを使用する。

###### RepositoryでQueryメソッド引数のPageableオブジェクトに@Paramアノテーションを指定する。

###### SQLマッピングファイルで@Paramアノテーションで指定したバインド変数を使って検索範囲を指定する。

public interface UserRepository {

List\<User\> findUsersBySearch(

@Param("search") UserSearch search,

@Param("pageable") Pageable pageable);

}

Repository

\<?xml version="1.0" encoding="UTF-8"?\>

\<!DOCTYPE mapper PUBLIC "-//mybatis.org//DTD Mapper 3.0//EN"

"http://mybatis.org/dtd/mybatis-3-mapper.dtd"\>

\<mapper namespace="com.example.domain.repository.user.UserRepository"\>

\<select id="findUsersBySearch" resultType="User"\>

SELECT

user_id,

user_name

FROM

user_master

WHERE

user_name LIKE \#{search.name}

ORDER BY

user_id

LIMIT

\#{pageable.pageSize}

OFFSET

\#{pageable.offset}

\</select\>

\</mapper\>

SQLマッピングファイル

## その他

### システム基盤とのインタフェース

なし。

### 利用するDBテーブル

なし。

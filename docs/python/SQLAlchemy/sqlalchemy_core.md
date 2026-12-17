# SQLAlchemy Core

!!! abstract "overview"

    读书笔记: SQLAlchemy
    笔记中有些写法是按照 SQLAlchemy1.0版本(书中采用的版本)，截止2026年06月02日，SQLAlchemy 已经更新到 2.1 版本，部分差异我会在笔记中注明并以新版本用法为准

## 一.前言

### 1. 介绍

如同我们在Python中常使用的像 `pymysql`, `psycopg2`数据库驱动类似, SQLAlchemy 的目的是为了简化数据库操作的工具，相比而言，SQLAlchemy 位于更高一层，它**可以结合不同的数据驱动，根据不同数据库的语法规则自动构建并执行相应的 SQL 语句**，从而让开发者无论使用何种类型的数据库，都可以用一种统一的方式进行操作。

选择SqlAlchemy的几个理由：

- SQLAlchemy使用常见的语句和类型确保SQL语句为每种数据库和供应商正确、高效的构建出来
- 数据在提交到数据库之前得到 “净化” 并正确进行转移，避免SQL注入攻击
- ...

SQLAlchemy提供两种主要的使用模式——SQL表达式语言（Core）和 ORM：

- SQL表达式语言是对标准SQL语言的简单抽象，允许我们以Python的方式使用常见的SQL语句和表达式，它关注的是**实际的数据库模式**
- ORM（Object-Relational Mapping）即对象关系映射，它关注的是**实际世界的业务模型**，并利用工作单元模式来维护对象状态

关于两种方案的选择，通俗来讲：Core主要是用Python的方式写SQL，适合数据操作密集型的任务如复杂查询、批量数据处理、数据分析；ORM更适合以业务主体为中心，例如你维护一个项目管理系统，需要在Python中建立对应的模型类，这时候可以用ORM进行对象关系映射实现数据库操作

Core 与 ORM各有其侧重点，可以根据项目工程的场景需求选择合适的技术，可以结合使用。

### 2. 连接数据库

使用SQLAlchemy连接数据库需要先创建一个数据库引擎并且在其中提供相应的连接字符串（特殊格式的字符串），包含以下信息：

- 数据库类型（Postgres、MySQL 等）
- 各数据库类型默认之外的方言（Psycopg2、PyMySQL可选的认证细节（用户名和密码）
- 数据库位置（数据库服务器的文件或主机名）
- 数据库服务器端口（可选）
- 数据库名（可选）

为 sqlite 创建数据库引擎

```python
from sqlalchemy import create_engine

# 连接当前目录下的cookies.db数据库文件，若不存在会自动创建
engine1 = create_engine("sqlite:///cookies.db")
# 连接在内存中的sqlite数据库（只存在程序运行期间）
engine2 = create_engine("sqlite:///:memory:")
# 连接指定位置（/home/cookiemonster/cookies.db）的cookies.db数据库文件
engine3 = create_engine("sqlite:////home/cookiemonster/cookies.db")
```

为本地的PostgreSQL数据库创建引擎

```python
# 首先需要安装数据库驱动	uv pip install psycopg2
engine_psql = create_engine(
    "postgresql+psycopg2://leon:686951@localhost:5432/leon"
)
```

为远程主机上的MySQL数据库创建引擎

```python
# 安装驱动： uv pip install pymysql
engine_mysql_remote = create_engine(
    "mysql+pymysql://leonsong:686951@124.220.195.11:3306/Test"
)
```

编写方法测试其连通性：

```python
from sqlalchemy import text, Engine

def test_connect(engine):
    try:
        with engine.connect() as conn:
            result = conn.execute(text("select 1"))
            if result.scalar() == 1:
                print("connect successfully.")
    except Exception as e:
        print(e)
```

`create_engine()` 方法还有一些可选的关键字参数：

| kwargs          | type | default         | description                          |
| --------------- | ---- | --------------- | ------------------------------------ |
| echo            | bool | False           | 记录引擎处理的操作                   |
| encoding        | str  | utf-8           | 指定字符串编码方式                   |
| isolation_level | str  | `READCOMMITTED` | 指定隔离级别                         |
| pool_recycle    | int  | -1              | 定期回收数据库连接或让数据库连接超时 |

`isolation_level` 在​ InnoDB 数据库中默认值为`PREPEATABLEREAD`

## 二. 模式和类型

为了访问数据库底层，SQLALchemy需要根据以下几种方法来代表数据库中的表：

- 使用用户定义的Table对象
- 使用代表数据表的声明式类
- 从数据库中推断

SQLAlchemy Core 则是采用第一种方法，Table对象中包含着带有列和属性的一系列数据，这些数据与一个元数据容器相关联，下面介绍SQLAlchemy Core的模式定义

### 2.1 类型

在 SQLAlchemy 中有四种类型可用：

- 通用类型
- SQL 标准类型
- 厂商自定义类型
- 用户定义类型

#### 2.1.1 通用类型

通用类型是从各数据库所支持的SQL类型中抽象出来的，这些类型在`sqlalchemy.type`中可用， 为了方便，也可以从 `sqlalchemy` 中直接导入

通用类型解决了不同数据库中数据类型实现不一致的问题。以布尔值为例，在 SQLite 中通常使用 `Integer` 类型的 `0 / 1` 表示布尔值，而在 PostgreSQL 中则提供了原生的 `Boolean` 类型。

使用 SQLAlchemy 的通用类型后，我们在 Python 代码中只需要操作 `True / False`，SQLAlchemy 会根据不同数据库方言自动将其转换为对应的数据库类型，从而屏蔽底层数据库之间的类型差异。

_表：SQLAlchemy中的通用类型以及其对应关系：_

| SQLAlchemy 类型 | Python 类型        | SQL 类型                       |
| --------------- | ------------------ | ------------------------------ |
| BigInteger      | int                | BIGINT                         |
| Boolean         | bool               | BOOLEAN 或 SMALLINT            |
| Date            | datetime.date      | DATE，SQLite 中为 STRING       |
| DateTime        | datetime.datetime  | DATETIME，SQLite 中为 STRING   |
| Enum            | str                | ENUM 或 VARCHAR                |
| Float           | float 或 Decimal   | FLOAT 或 REAL                  |
| Integer         | int                | INTEGER                        |
| Interval        | datetime.timedelta | INTERVAL 或 DATE（从纪元开始） |
| LargeBinary     | bytes              | BLOB 或 BYTEA                  |
| Numeric         | decimal.Decimal    | NUMERIC 或 DECIMAL             |
| Unicode         | str                | UNICODE 或 VARCHAR             |
| Text            | str                | CLOB 或 TEXT                   |
| Time            | datetime.time      | TIME                           |

#### 2.1.2 SQL标准类型

SQL标准类型是按照SQL规范中定义或广泛认可的规范名称定义的，作用于SQL规范层, 可以从 `sqlalchemy.types` 导入或者直接从 `sqlalchemy` 中导入， 为了与通用类型区分，这些类型采用全大写字母

:o: 相同的SQL标准类型在数据库底层的实现方式可能不同，例如 `BOOLEAN`

#### 2.1.3 厂商自定义类型

当需要使用某些数据库的专有能力时，如利用 PostgreSQL 的 JSONB 优化索引， 需要使用厂商自定义类型，可以从 `sqlalchemy.dialects.postgresql`中导入:

```
from sqlalchemy.dialects.postgresql import JSONB
```

厂商自定义类型与SQL标准类型相同，均采用全大写字母进行区分

_表：常见的厂商自定义类型：_

| 数据库厂商      | 厂商自定义类型   | 说明                                           |
| --------------- | ---------------- | ---------------------------------------------- |
| PostgreSQL      | JSONB            | 二进制 JSON 类型，适合高效存储和查询 JSON 数据 |
| PostgreSQL      | ARRAY            | 数组类型，可以在一个字段中存储数组             |
| PostgreSQL      | UUID             | 原生 UUID 类型，常用于主键或唯一标识           |
| PostgreSQL      | INET             | IP 地址类型                                    |
| PostgreSQL      | CIDR             | 网络地址段类型                                 |
| PostgreSQL      | TSVECTOR         | 全文搜索向量类型                               |
| PostgreSQL      | HSTORE           | 键值对存储类型                                 |
| PostgreSQL      | MACADDR          | MAC 地址类型                                   |
| PostgreSQL      | MONEY            | 货币类型                                       |
| MySQL / MariaDB | TINYINT          | 很小的整数类型，常用于状态值或布尔值           |
| MySQL / MariaDB | MEDIUMINT        | 中等范围整数类型                               |
| MySQL / MariaDB | TINYTEXT         | 小文本类型                                     |
| MySQL / MariaDB | MEDIUMTEXT       | 中等大小文本类型                               |
| MySQL / MariaDB | LONGTEXT         | 超大文本类型                                   |
| MySQL / MariaDB | TINYBLOB         | 小二进制对象类型                               |
| MySQL / MariaDB | MEDIUMBLOB       | 中等大小二进制对象类型                         |
| MySQL / MariaDB | LONGBLOB         | 超大二进制对象类型                             |
| MySQL / MariaDB | ENUM             | 枚举类型，只允许取预设值之一                   |
| MySQL / MariaDB | SET              | 集合类型，可以从预设值中选择多个               |
| SQL Server      | UNIQUEIDENTIFIER | GUID / UUID 类型                               |
| SQL Server      | BIT              | 位类型，常用于表示布尔值                       |
| SQL Server      | MONEY            | 货币类型                                       |
| SQL Server      | SMALLMONEY       | 小范围货币类型                                 |
| SQL Server      | DATETIME2        | 高精度日期时间类型                             |
| SQL Server      | DATETIMEOFFSET   | 带时区偏移的日期时间类型                       |
| SQL Server      | IMAGE            | 二进制大对象类型，旧类型                       |
| SQL Server      | XML              | XML 数据类型                                   |

#### 2.1.4 用户自定义类型

用户自定义类型属于拓展侧面，当以上类型无法满足开发需求时，可以自定义新类型，它允许开发者自定义一套从Python程序 -> 数据库层面的转换逻辑，例如我们需要在Python中操作列表， 但写入数据时存储JSON（虽然SQL标准类型已经定义了JSON类型），我们就可以自定义一个 `My_JSON` 类型

> [!NOTE]
> 这几种类型作用于不同的层面，他们不是完全割裂的，而是起到互相补充的作用

### 2.2 元数据

元数据（Meta data）存储着数据库的结构，可以看作是一种 Table 对象目录，其中存储了我们定义的 Table 对象以及这些表的列、主键、约束等结构信息，可以从 `sqlalchemy` 中导入并实例化。

```python
from sqlalchemy import MetaData

metadata = Matedata()
```

### 2.3 表

在 SQLAlchemy 中使用 Table 构造函数来创建表对象，并且在构造函数中需要接收：表名、元数据、列对象 作为参数， 也可以通过一些关键字参数添加相应的特性。

列对象通过 Column 的构造函数创建，可以在参数中指定列名，类型，约束、默认值、是否唯一，在更新时更改字段值等塑造列的行为。

```python
from sqlalchemy import MetaData, Table, Column

metadata = Metadata()

cookies = Table(
    "cookies",
    metadata,
    Column("cookie_id", Integer, primary_key=True),
    Column("cookie_name", String(50), index=True),
    Column("cookie_recipe_url", String(255)),
    Column("cookie_sku", String(55)),
    Column("quantity", Integer()),
    Column("unit_cost", Numeric(12, 2)),
)
```

有些类型中可以指定类型参数，如在 `String()` 中指定长度，在 `Numeric()` 中指定长度和精度, 其他大部分类型没有主要参数。

创建一个具有更多列选项的表：

```python
users = Table(
    "users",
    metadata,
    # 声明主键
    Column("user_id", Integer(), primary_key=True),
    # 非空且唯一
    Column("username", String(15), nullable=False, unique=True),
    Column("email_address", String(255), nullable=False),
    Column("phone", String(20), nullable=False),
    Column("password", String(25), nullable=False),
    # 设置默认值
    Column("created_on", DateTime(), default=datetime.now),
    # 更新时更改值
    Column(
        "updated_on",
        DateTime(),
        default=datetime.now,
        onupdate=datetime.now
    ),
)
```

> [!NOTE]
> 设置默认值和更新值时使用的是 `datetime.now` 而不是 `datetime.now()`, 因为 `default` 和 `onupdate` 字段实际应该接收一个函数， 等到执行插入操作时或更新操作时调用这个函数，而不是直接赋值。

### 2.4 键和约束

键和约束用来确保我们的数据字啊存储到数据库之前满足某些要求，可以在基本的 SQLAlchemy 模块中找到代表键和约束的对象，其中三个常见的对象导入如下：

```python
from sqlalchemy import (
    PrimaryKeyConstraint,
    UniqueConstraint,
    CheckConstraint
)
```

主键是最常见的键类型， 它是数据库表中每个记录的唯一标识符，用于确保两个相关数据之间的正确性，我们可以在声明列时指定 `primary_key = True` 来指定主键， 也可以在多个列中声明来定义复合主键

本质上，键会被视为一个元组，其中标记为键的列将按照它们在表中定义的顺序出现。主键也可以在表构造函数的列之后定义，这种方式称为显式声明

```python
PrimaryKeyConstraint("user_id", name="user_pk"),
```

也可以以逗号分隔添加多个列名声明复合键:

```python
PrimaryKeyConstraint("user_id", "username",name="user_pk")
```

显示声明唯一性约束来确保字段值的唯一性：

```python
UniqueConstraint("username", name="uix_username")
```

检查约束用于确保列数据和一组由用户定义的标准相匹配，例如确保 `unit_cost` 的值始终大于 `0.00` ：

```python
CheckConstraint(
    "unit_cost > 0.00",
    name="unit_cost_positive"
)
```

索引用来加快字段值的查找速度，我们可以在创建表是声明一个索引、复合索引或者函数索引，显式声明索引：

```python
from sqlalchemy import Index

...
	Index("ix_cookies_cookie_name", 'cookie_name')
    # 创建多个列的索引
    Index('ix_cookies_cookie_name', 'cookie_name', "_name")
...
```

> [!NOTE]
> 索引命名规范
> `ix_tableName_​columnName`

建表语句：

```python
"""
创建表
"""

from datetime import datetime
from sqlalchemy import (
    create_engine,
    MetaData,
    Table,
    Column,
    Integer,
    Numeric,
    String,
    DateTime,
    ForeignKey,
    Boolean,
)


def main():

    metadata = MetaData()

    cookies = Table(
        "cookies",
        metadata,
        Column("cookie_id", Integer, primary_key=True),
        Column("cookie_name", String(50), index=True),
        Column("cookie_recipe_url", String(255)),
        Column("cookie_sku", String(55)),
        Column("quantity", Integer()),
        Column("unit_cost", Numeric(12, 2)),
    )

    users = Table(
        "users",
        metadata,
        Column("user_id", Integer(), primary_key=True),
        Column("username", String(15), nullable=False, unique=True),
        Column("email_address", String(255), nullable=False),
        Column("phone", String(20), nullable=False),
        Column("password", String(25), nullable=False),
        Column("created_on", DateTime(), default=datetime.now),
        Column("updated_on", DateTime(), default=datetime.now, onupdate=datetime.now),
    )

    orders = Table(
        "orders",
        metadata,
        Column("order_id", Integer(), primary_key=True),
        Column("user_id", ForeignKey("users.user_id")),
        Column("shiped", Boolean(), default=False),
    )

    line_items = Table(
        "line_items",
        metadata,
        Column(
            "line_item_id",
            Integer(),
            primary_key=True,
        ),
        Column("order_id", ForeignKey("orders.order_id")),
        Column("cookie_id", ForeignKey("cookies.cookie_id")),
        Column("quantity", Integer()),
        Column("extend_cost", Numeric(12, 2)),
    )

    engine = create_engine("sqlite:///:memory:", echo=True)
    metadata.create_all(engine)


if __name__ == "__main__":
    main()

```

## 三. 处理数据

### 3.1插入语句

插入操作的主要逻辑是：SQLAlchemy 根据用户提供的数据选择相应的编译库从而生成对应的插入语句，通过数据库连接发送给数据库并执行，最后返回执行结果

SQLAlchemy中插入语句主要有两种写法，一种是作为 Table 对象的实例方法， 一种作为独立函数，后者更为常用

现在向 cookies 表中插入一条数据：

```
cookie_name="chocolate chip"
cookie_recipe_url="https://some.aweso.me/cookie/recipe.html"
cookie_sku="CC01"
quantity="12"
unit_cost="0.50"
```

首先创建数据库连接，绑定引擎：

```python
from sqlalchemy import Connection

conn = Connect(engine)
```

生成插入语句：

```python
# 以作为 Table 对象实例方法的形式：
ins = cookies.insert().values(
    cookie_name="chocolate chip",
    cookie_recipe_url="https://some.aweso.me/cookie/recipe.html",
    cookie_sku="CC01",
    quantity="12",
    unit_cost="0.50"
)

# 作为独立函数的形式
from sqlalchemy import insert
ins = insert(cookies).values(
    cookie_name="chocolate chip",
    cookie_recipe_url="https://some.aweso.me/cookie/recipe.html",
    cookie_sku="CC01",
    quantity="12",
    unit_cost="0.50"
)

# 打印编译后的 SQL 语句
print(str(ins))
# 查看详细参数
print(ins.complie().params)
```

`ins.complie()` 返回一个 `SQLComplie` 对象，该对象允许我们访问 `params` 属性查询插入语句的实际参数

通过连接发送给数据库执行：

```python
result = conn.execute(ins)
print(result)
```

也可以通过传入数据列表的方式**批量插入数据**：

```python
inventory_list = [
    {
        "cookie_name": "peanut butter",
        "cookie_recipe_url": "http://some.aweso.me/cookie/peanut.html",
        "cookie_sku": "PB01",
        "quantity": "24",
        "unit_cost": "0.25",
    },
    {
        "cookie_name": "oatmeal raisin",
        "cookie_recipe_url": "http://some.okay.me/cookie/raisin.html",
        "cookie_sku": "EWW01",
        "quantity": "100",
        "unit_cost": "1.00",
    },
]

ins2 = insert(cookies)

logger.info(ins2.compile())
logger.info(json.dumps(ins2.compile().params, indent=4))

result2 = conn.execute(ins2, inventory_list)
logger.info(f"{result2.rowcount} 行受到影响")

```

> [!IMPORTANT]
> 需要注意，插入数据中的字典必须拥有与数据表字段名相同的键，批量插入数据时，SQLAlchemy 会根据第一个字典编译插入语句。

### 3.2查询语句

#### 3.2.1 CursorResult

查询操作依赖 select 函数进行， 需要从 sqlalchemy.sql 导入， 与 insert 函数类似，select 既可以作为独立函数执行， 也可以作为 Table 对象的实例方法执行，下面以查询 cookies 表中的所有数据为例：

```python
from sqlalchemy import Connect
from sqlalchemy.sql import select


conn = Connect(engine)

s = select(cookies)
result = conn.execute(s)	# CursorResult Object
data = result_proxy.fetchall()
print(data)
print(type(data))

"""
[
(1, 'chocolate chip', 'https://some.aweso.me/cookie/recipe.html', 'CC01', 12, Decimal('0.50')),
(2, 'peanut butter', 'http://some.aweso.me/cookie/peanut.html', 'PB01', 24, Decimal('0.25')),
(3, 'oatmeal raisin', 'http://some.okay.me/cookie/raisin.html', 'EWW01', 100, Decimal('1.00'))
]

<class 'list'>
"""
```

通过`excute` 方法执行查询操作后会返回一个 `CursorResult` 对象（在老版本中返回的是 `ResultProxy` 对象），它并不是查询操作的最终结果，而是一个数据库查询结果的包装对象，你需要通过它来操作查询数据，并且它是可遍历的，例如刚才用 `fetchall()` 方法取出查询结果的全部数据， 以下是 `ResultProxy` 对象的一些常用 API：

- first()： 若有记录，返回第一个记录并关CursorResult资源
- fetchone(): 返回一行，并保持光标为打开状态直到资源耗尽
- scalar(): 返回查询结果的第一列的第一个值，数据为空时返回 None

```python
# first()
data = result3.first()
print(data)
print(type(data))

"""
(1, 'chocolate chip', 'https://some.aweso.me/cookie/recipe.html', 'CC01', 12, Decimal('0.50'))
<class 'sqlalchemy.engine.row.Row'>
"""
```

```python
# fetchone()
data1 = result3.fetchone()
print(data1)

data2 = result3.fetchone()
print(data2)

data3 = result3.fetchone()
print(data3)

data4 = result3.fetchone()
print(data4)


"""
(1, 'chocolate chip', 'https://some.aweso.me/cookie/recipe.html', 'CC01', 12, Decimal('0.50'))
(2, 'peanut butter', 'http://some.aweso.me/cookie/peanut.html', 'PB01', 24, Decimal('0.25'))
(3, 'oatmeal raisin', 'http://some.okay.me/cookie/raisin.html', 'EWW01', 100, Decimal('1.00'))
None
"""
```

> [!NOTE]
>
> fetchone() 与 first() 的区别是： first() 只取第一个值就关闭连接，而 fetchone() 是先取一行，后面可能会继续取，游标会随着数据取出向后移动，直到数据为空时关闭游标资源, 返回 None
>
> 实际开发中，尽量避免使用 fetchone() 方法，因为有可能让数据库连接始终保持打开

```python
# scalar()

data = result3.scalar()
print(data)

"""
1
"""
```

#### 3.2.2 控制查询列数

在 `select()` 函数中传入需要查询的列对象，即可控制查询结果中返回的列。列对象可以通过 `表对象.c.列名` 的方式获取（c 即 columns属性的缩写）：

```python
try:
    s = select(cookies.columns.cookie_id, cookies.c.unit_cost)
    result = conn.execute(s)
    data = result.fetchall()
    print(data)
except Exception as e:
    print(str(e))


"""
[(1,), (3,), (2,)]
[(1, Decimal('0.50')), (2, Decimal('0.25')), (3, Decimal('1.00'))]
"""
```

#### 3.2.3 排序

我们可以使用 `order_by()` 实现按照某些字段升序排列

```python
try:
    s = select(cookies.columns.cookie_id, cookies.c.unit_cost).order_by(
        cookies.c.unit_cost
    )
    result = conn.execute(s)
    data = result.fetchall()

    for d in data:
        print(d)
except Exception as e:
    print(str(e))

"""
(2, Decimal('0.25'))
(1, Decimal('0.50'))
(3, Decimal('1.00'))
"""
```

也可以使用 `desc()` 实现按照某些字段倒序排列, 但是它需要从 `sqlalchemy` 中导入：

```python
from sqlalchemy import desc
try:
    s = select(cookies.c.unit_cost).order_by(desc(cookies.c.unit_cost))
    print(s)
    result = conn.execute(s)
    data = result.fetchall()

    for d in data:
        print(d)
except Exception as e:
    print(str(e))


"""
(Decimal('1.00'),)
(Decimal('0.50'),)
(Decimal('0.25'),)
"""
```

#### 3.2.4 限制结果数量

我们虽然可以通过 `CursorResult` 对象的一些实例方法控制数据的数量，但是在查询运行时依然会访问数据库中的所有结果，因此，我们可以通过 `limit()` 函数限制查询的结果，提高查询效率, 下面查询库存最少的两种 cookie:

```python
try:
    s = (
        select(cookies.c.cookie_name, cookies.c.quantity)
        .order_by(cookies.c.quantity)
        .limit(2)
    )
    result = conn.execute(s)

    data = result.fetchall()

    for d in data:
        print(d)
except Exception as e:
    pass

"""
('chocolate chip', 12)
('peanut butter', 24)
"""
```

#### 3.2.5 内置SQL函数和标签

SQLAlchemy 可以利用后端数据库中的 SQL 函数，例如 `SUM()` , `COUNT()` , 使用它们需要导入 `sqlalchemy.sql.func` 模块，这些函数被包装在操作的列上, 下面统计所有 cookie 的数量：

```python
try:
    from sqlalchemy.sql import func

    s = select(func.sum(cookies.c.quantity))
    result = conn.execute(s)
    sum = result.scalar()
    print(sum)
except Exception as e:
    print(str(e))

"""
136
"""
```

我们可以通过 `CursorResult.keys()` 方法查看返回结果的列名：

```python
print(result.keys())

"""
RMKeyView(['sum_1'])
"""
```

可以看到，当我们执行 SQL 函数时， SQLALchemy会自动帮我们生成列名，当时当我们使用多个 SQL 函数时，SQLAlchemy 会按照 `fun_num` 的形式避免列名重复，但是我们更希望见名知意，所以我们可以使用 `label()` 函数为 SQL 函数操作自定义列名, 下面我们增加一个统计 cookie 种类的查询：

```python
try:
    from sqlalchemy.sql import func

    s = select(
        func.sum(cookies.c.quantity).label("sum_cookies"),
        func.count(cookies.c.cookie_name).label("count_cookies"),
    )

    result = conn.execute(s)
    print(result.keys())
    sum = result.first()
    print(sum)
except Exception as e:
    print(str(e))

"""
RMKeyView(['sum_cookies', 'count_cookies'])
(136, 3)
"""
```

不难看出 `label()` 函数起到 SQL 语句中 `as` 的作用

#### 3.2.6 条件查询

跟在 SQL 中相同，SQLAlchemy 用 `where()` 方法实现条件查询，并且支持链式调用，z这里我们先使用 Python 中的运算符来实现条件查询，例如查询 `cookie_id < 2` 的行：

```python
try:
    s = (
        select(cookies)
        .where(cookies.c.cookie_id < 2)

    )
    data = conn.execute(s).fetchall()
    print(data)
except Exception as e:
    print(str(e))

```

通过链式调用添加多个查询条件：

```python
try:
    s = (
        select(cookies)
        .where(cookies.c.cookie_id < 3)
        .where(cookies.c.quantity <= 10)

    )
    data = conn.execute(s).fetchall()
    print(data)
except Exception as e:
    print(str(e))

```

支持的运算符：

```python
==
!=
>
>=
<
<=
```

> [!NOTE]
> 利用 `==` 或 `!=` 与 None 比较时，它们会被重载为 `is None` 和 `is not None`

#### 3.2.7 通过列对象的实例方法构造查询条件

除了利用运算符实现条件查询，也可通过利用列对象的实例方法构造查询语句，一些常用查询方法，这些方法也存在相反的版本，基本按照 `not<Method>` 的形式：

| Method                 | Description                             |
| ---------------------- | --------------------------------------- |
| between(cleft, cright) | 查找在cleft 和 cright 之间的列          |
| concat(column_two)     | 连接列                                  |
| distinct()             | 查找列的唯一值                          |
| in\_([list])           | 查找列在列表中的位置                    |
| is\_(None)             | 查找列 None 的位置                      |
| contains(string)       | 查找包含 string 的列                    |
| endswith(string)       | 查找以 string 结尾的列                  |
| like(string)           | 查找与 string 匹配的列                  |
| startswith(string)     | 查找以 string 开头的列                  |
| ilike(string)          | 查找与 string 匹配的列 （不区分大小写） |
|                        |                                         |

#### 3.2.8 连接词

SQLAlchemy 也支持使用 SQL 布尔运算符 AND、OR 和 NOT，在 Python 中用位运算符 `&` `|` `~` 表示，但是使用时要特别注意优先级问题，比如 `&` 的优先级比 `<` 高，为了代码的可读性与功能性，更推荐使用 SQLAlchemy 中的连接词（`and_()`, `or_()`, `not_()`）来链接多个子句, 它们需要从 `sqlalchemy` 中导入，下面实现查询 `id < 3`且 `cookie_name = "peanut buttrt"` 的行：

```python
# 使用位运算符
try:
    s = select(cookies).where(
        (cookies.c.cookie_id < 3) & (cookies.c.cookie_name == "peanut butter")
    )
    result = conn.execute(s).first()
    print(result)
except Exception as e:
    print(str(e))

# 使用连接词
from sqlalchemy import and_

try:
    s = select(cookies).where(
        and_(
            cookies.c.cookie_id < 3,
            cookies.c.cookie_name == "peanut butter"
        )
    )
    result = conn.execute(s)
    data = result.fetchall()
    for item in data:
        print(item)
except Exception as e:
    print(str(e))
```

### 3.3 更新数据

与插入语句的用法相似，SQLAlchemy 通过 update 方法更新数据，该方法需要从 sqlalchemy 中导入，通常我们需要与 where 语句一起执行更新操作， 否则就是更新该表的全部数据，下面以更新 `chocolate chip` 的数量为例， 在原有的基础上加 120：

```python
from sqlalchemy import update

try:

    def getChoQuantity():
        s = select(cookies.c.quantity).where(cookies.c.cookie_name == "chocolate chip")
        return conn.execute(s).scalar()

    quantity_before = getChoQuantity()
    print(f"更新前 chocolate quantity: {quantity_before}")

    # 更新语句
    u = (
        update(cookies)
        .where(cookies.c.cookie_name == "chocolate chip")
        .values(quantity=cookies.c.quantity + 120)
    )
    result = conn.execute(u)
    row_count = result.rowcount
    print(f"{row_count} 行收到影响")

    quantity_after = getChoQuantity()
    print(f"更新后 chocolate quantity: {quantity_after}")
except Exception as e:
    print(str(e))

```

### 3.4 删除数据

SQLAlchemy 中使用 delete 方法创建删除语句，与 insert 方法和 update 方法不同，delete 方法不接收值参数，只接收一个可选的 where 子句用于指定删除范围，如果省略 where 子句，代表删除数据表中的所有行，下面利用 delete 方法删除 `cookie_name` 中包含 `"cholo"` 字符串的行：

```python
from sqlalchemy import delete

try:
    print("删除前")
    s = select(cookies).where(cookies.c.cookie_name.like("%chocolate%"))
    print(conn.execute(s).first())

    # 删除
    d = delete(cookies).where(cookies.c.cookie_name.like("%chocolate%"))
    row_count = conn.execute(d).rowcount
    print(f"{row_count} 行受影响")

    print("删除后")
    s = select(cookies).where(cookies.c.cookie_name.like("%chocolate%"))
    print(conn.execute(s).first())
except Exception as e:
    print(str(e))

```

### 3.5 连接

上述已经全面介绍了 利用 SQLAlchemy Core 进行增删改查的全部内容，目前的数据库结构如下图所示：

![数据表关系](./images/SQLAlchemy Case.png)

进入连接章节之前，希望你重新梳理一下 SQL 中多表查询以及连接的知识，这对下面的学习很有帮助：

现在对其他表补充一些数据：

```python
# 插入消费者信息
customer_list = [
    {
        "username": "cookiemon",
        "email_address": "mon@cookie.com",
        "phone": "111-111-1111",
        "password": "password",
    },
    {
        "username": "cakeeater",
        "email_address": "cakeeater@cake.com",
        "phone": "222-222-2222",
        "password": "password",
    },
    {
        "username": "pieguy",
        "email_address": "guy@pie.com",
        "phone": "333-333-3333",
        "password": "password",
    },
]

ins = users.insert()
result = conn.execute(ins, customer_list)
print(f"{result.rowcount} 行受到影响")


ins = insert(orders).values(user_id=1, order_id=1)
result = conn.execute(ins)


ins = insert(line_items)
order_items = [
    {"order_id": 1, "cookie_id": 1, "quantity": 2, "extended_cost": 1.00},
    {"order_id": 1, "cookie_id": 3, "quantity": 12, "extended_cost": 3.00},
]
result = conn.execute(ins, order_items)

ins = insert(orders).values(user_id=2, order_id=2)
result = conn.execute(ins)

ins = insert(line_items)
order_items = [
    {"order_id": 2, "cookie_id": 1, "quantity": 24, "extended_cost": 12.00},
    {"order_id": 2, "cookie_id": 4, "quantity": 6, "extended_cost": 6.00},
]
result = conn.execute(ins, order_items)
```

### 3.6 别名

给定一个员工表，结构如下：

```python
employee_table = Table(
    "employee",
    metadata,
    Column("id", Integer, primary_key=True),
    Column("manager", None, ForeignKey("employee.id")),
    Column("name", String(255)),
)
```

现在我们希望查询每位员工及其对应的上级，在 SQL 中：

```sql
select
	employee.name, employee.manager
from
	employee, employee as m
where
	employee.manager == m.id;

# 或使用连接
select
	e.name, e.manager
from employee as e
join employee as m
	on e.manager == m.id;
```

在 SQLAlchemy 中，则使用 alias() 方法实现：

```python
manager = employee_table.alias("mgr")

s = (
    select(
        employee_table.c.name.label("employee_name"),
        manager.c.name.label("manager_name")
    )
    .where(employee_table.c.manager == manager.c.id)
)
```

你也可以不给 alias() 方法提供任何参数，SQLAlchemy 会自动为你选择别名

### 3.7 分组

当我们想统计每个用户的下单数量情况，此时需要用到聚合函数，然后根据用户进行分组，在 SQL 中实现：

```sql
select
    users.username, users.user_id, count(orders.order_id)
from users
join orders
on users.user_id = orders.user_id
group by users.username;
```

SQLAlchemy 也提供了 group_by() 方法实现该功能，你需要传入分组字段作为参数：

```python
s = (
    select(users.c.username, func.count(orders.c.order_id))
    .join(orders)
    .group_by(users.c.username)
)
```

### 3.8 链式调用(chaining)

链式调用有助于清晰的表达操作逻辑，例如我们定义一个用户信息查询的方法，默认只查询 user_id 和 user_name 两个字段， 同时添加一个参数 `details: bool = False` 控制是否查询详细信息：

```python
def getUserInfo(details = False):
    """ 默认查询所有用户的 user_id & username"""
    columns = [users.c.user_id, users.c.username]

    if (details):
        columns.extend([users.c.phone, users.c.email_address])

    s = select(*columns)
    results = conn.execute(s)
    for row in results:
        print(row)

getUserInfo()
print("----------------------------------------")
getUserInfo(details=True)
```

首先定义最小查询范围， 后续根据用户参数进行补充，最后再拼接查询语句:

```
(1, 'cookiemon')
(2, 'cakeeater')
(3, 'pieguy')
----------------------------------------
(1, 'cookiemon', '111-111-1111', 'mon@cookie.com')
(2, 'cakeeater', '222-222-2222', 'cakeeater@cake.com')
(3, 'pieguy', '333-333-3333', 'guy@pie.com')
```

### 3.9 原始查询

除了使用 SQLAlchemy 提供的操作数据的接口之外， 我们也可以像使用底层 DBAPI 一样直接执行 SQL 语句，你需要从 sqlalchemy 中导入 text (这是 SQLalchemy2.x 的要求， 在 SQLAlchemy1.x 版本中可以直接传入字符串)：

```python
from sqlalchemy import text
result = conn.execute(text("select * from cookies;")).fetchall()
```

## 四. 异常处理与事务

### 4.1 异常处理

SQLAlchemy 中的异常类位于 `sqlalchemy.exc` 下，其中最常见的异常类型是 **_AttributeError_** 和 **_IntegrityError_**, 当试图访问表中或查询结果中不存在的列时会触发 **_AttributeError_**， 如果某些操作违反了表约束或列约束，会触发 **_IntegrityError_** 。

> [!NOTE]
>
> SQLAlchemy对不同的数据库中不同类型错误的封装可能不同，例如违反表或列的约束，在 SQLite 数据库中封装为 **_IntegrityError_**, 但在 MySQL中封装为 **_OperationalError_**
>
> 官方文档：
>
> SQLAlchemy 会把底层 DBAPI 的异常包装成对应的 SQLAlchemy 异常；但不同 DBAPI 对同一种数据库错误不保证抛同一种异常

先保留原始建表逻辑，只插入一条数据：

```python
# 插入数据
ins = insert(users).values(
    username="cookiemon",
    email_address="mon@cookie.com",
    phone="111-111-1111",
    password="password",
)
result = conn.execute(ins)
logger.info(f"受影响的行: {result.rowcount}")
```

触发 **_AttributeError_** , 只查询 username，访问结果中的 password:

```python
s = select(users.c.username)

try:
    result = conn.execute(s).fetchall()
    for row in result:
        print(row.username)
        print(row.password)
except Exception as e:
    logger.error(type(e))
    logger.error(str(e))

""" output
<class 'AttributeError'>
Could not locate column in row for column 'password'
"""
```

再插入一个 username = "cookimon" 的用户， 违反 username 的 unique 约束， 触发 **_IntegrityError_** :

```python
ins = insert(users).values(
    username="cookiemon",
    email_address="mon@cookie.com",
    phone="111-111-1111",
    password="password",
)

try:
    result = conn.execute(ins)
    logger.info(f"受影响的行: {result.rowcount}")
except IntegrityError as e:
    logger.error(e.orig)

""" output
UNIQUE constraint failed: users.username
"""
```

> [!NOTE]
> try-catch 中的代码越少越好，只用它来捕获特定类型并且已知可能发生的错误， 防止它吞并其他意料之外的错误

### 4.2 事务

事务可以理解为承载了多个数据库操作的包，以前章节我们几乎都是通过单个语句操作举例，但再实际生产环境中，一次数据库操作往往包含多个 SQL 语句，例如用户下单定购了一些饼干，我们需要添加订单记录，并更新库存余量，如果订单记录添加成功后，发现库存表不存在或者因为其他原因执行失败，此时就会造成数据库中各个表之间的数据不统一。

事务就是用来管理这一组操作，开始之前，事务会先记录当前的数据库状态，当这组操作中某一步失败时，它会捕获错误并恢复执行前的数据库状态，如果所有操作都成功，那么它将会提交事务并更新数据库状态。

下面我们复用第三章的表结构进行事务的学习，需要注意的是，我们要为 cookies 表中的 quantity 列添加 CheckConstraint， 库存数量需要大于等于0, 然后插入一些基本信息：

```python
# -*- coding: utf-8 -*-
# @Author: LeonSong
# @Date:   2026-06-08 14:03
# @Last Modified by:   LeonSong
# @Last Modified time: 2026-06-08 15:54

"""
事务
"""

from datetime import datetime
from loguru import logger
from sqlalchemy import (
    create_engine,
    MetaData,
    Table,
    Connection,
    Column,
    Integer,
    Numeric,
    String,
    DateTime,
    ForeignKey,
    Boolean,
    select,
    insert,
    desc,
    update,
    CheckConstraint,
)

from sqlalchemy.exc import IntegrityError

metadata = MetaData()

cookies = Table(
    "cookies",
    metadata,
    Column("cookie_id", Integer, primary_key=True),
    Column("cookie_name", String(50), index=True),
    Column("cookie_recipe_url", String(255)),
    Column("cookie_sku", String(55)),
    Column("quantity", Integer()),
    Column("unit_cost", Numeric(12, 2)),
    CheckConstraint("quantity >= 0", name="quantity_positive"),
)

users = Table(
    "users",
    metadata,
    Column("user_id", Integer(), primary_key=True),
    Column("username", String(15), nullable=False, unique=True),
    Column("email_address", String(255), nullable=False),
    Column("phone", String(20), nullable=False),
    Column("password", String(25), nullable=False),
    Column("created_on", DateTime(), default=datetime.now),
    Column("updated_on", DateTime(), default=datetime.now, onupdate=datetime.now),
)

orders = Table(
    "orders",
    metadata,
    Column("order_id", Integer(), primary_key=True),
    Column("user_id", ForeignKey("users.user_id")),
    Column("shiped", Boolean(), default=False),
)

line_items = Table(
    "line_items",
    metadata,
    Column(
        "line_item_id",
        Integer(),
        primary_key=True,
    ),
    Column("order_id", ForeignKey("orders.order_id")),
    Column("cookie_id", ForeignKey("cookies.cookie_id")),
    Column("quantity", Integer()),
    Column("extended_cost", Numeric(12, 2)),
)


# ------------------------  创建数据库引擎 & 建表  ------------------------
engine = create_engine("sqlite:///:memory:", echo=False)
metadata.create_all(engine)


# ------------------------  创建连接  ------------------------
connection = Connection(engine)

# 插入用户
ins = insert(users).values(
    username="cookiemon",
    email_address="mon@cookie.com",
    phone="111-111-1111",
    password="password",
)
result = connection.execute(ins)

# 插入 cookie 信息
ins = cookies.insert()
inventory_list = [
    {
        "cookie_name": "chocolate chip",
        "cookie_recipe_url": "http://some.aweso.me/cookie/recipe.html",
        "cookie_sku": "CC01",
        "quantity": "12",
    },
    {
        "unit_cost": "0.50",
        "cookie_name": "dark chocolate chip",
        "cookie_recipe_url": "http://some.aweso.me/cookie/recipe_dark.html",
        "cookie_sku": "CC02",
        "quantity": "1",
        "unit_cost": "0.75",
    },
]
result = connection.execute(ins, inventory_list)


# 添加第一个订单
ins = insert(orders).values(user_id=1, order_id="1")
result = connection.execute(ins)

ins = insert(line_items)
order_items = [{"order_id": 1, "cookie_id": 1, "quantity": 9, "extended_cost": 4.50}]
result = connection.execute(ins, order_items)

# 添加第二个订单
ins = insert(orders).values(user_id=1, order_id="2")
result = connection.execute(ins)

ins = insert(line_items)
order_items = [
    {"order_id": 2, "cookie_id": 1, "quantity": 4, "extended_cost": 1.50},
    {"order_id": 2, "cookie_id": 2, "quantity": 1, "extended_cost": 4.50},
]
result = connection.execute(ins, order_items)

```

需要注意的是刚才插入了一个用户以及两个订单，order_id 并不是唯一的， 一个订单可能购买了多种饼干，在 orders 中就会存在多个相同 order_id 的记录

下面实现一个 `ship_it(order_id)` 方法，根据 order_id 实现发货，并及时更新库存:

```python
def ship_it(order_id: int):
    """发货并更新库存
    Args:
        order_id (int): 订单ID
    """
    s = select(line_items.c.cookie_id, line_items.c.quantity).where(
        line_items.c.order_id == order_id
    )
    cookies_to_ship = connection.execute(s)	# return CursorResult

    # 更新库存
    for cookie in cookies_to_ship:
        u = (
            update(cookies)
            .where(cookies.c.cookie_id == cookie.cookie_id)
            .values(quantity=cookies.c.quantity - cookie.quantity)
        )
        connection.execute(u)

    # 更新发货记录
    u = update(orders).where(orders.c.order_id == order_id).values(shipped=True)
    print(f"Shipped order ID: {order_id}")

ship_it(1)
ship_it(2)
```

`cookie_id` 为1的 cookie 一共插入了 12 个，订单 1 购买了 9 个， 订单 2 购买了4个，库存中的数量无法满足这两个订单的需求，并且在 Exception 章节，违反表或列中的约束时会触发 **_IntegrityError_**，不出意外：

```
Traceback (most recent call last):
  File "/home/leon/_codespace/pythonnn/sqlalchemy_learn/.venv/lib/python3.12/site-packages/sqlalchemy/engine/base.py", line 1964, in _exec_single_context
    self.dialect.do_execute(
  File "/home/leon/_codespace/pythonnn/sqlalchemy_learn/.venv/lib/python3.12/site-packages/sqlalchemy/engine/default.py", line 747, in do_execute
    cursor.execute(statement, parameters)
sqlite3.IntegrityError: CHECK constraint failed: quantity_positive
```

但即使没有足够的库存，orders 表的中 shipped 字段仍然会更新，这违反了我们的业务逻辑，下面借助事务来实现，SQLAlchemy 中，通常使用 `connection_obj.begin()` 方法开启一个事务，该方法返回一个事务对象，如果遇到异常，使用 `connection_obj.rollback()` 进行事务回滚。

```python
def ship_it_with_transaction(order_id):
    try:
        s = select(line_items.c.cookie_id, line_items.c.quantity).where(
            line_items.c.order_id == order_id
        )
        # 开启事务
        transaction = connection.begin()
        cookies_to_ship = connection.execute(s).fetchall()
        for cookie in cookies_to_ship:
            u = (
                update(cookies)
                .where(cookies.c.cookie_id == cookie.cookie_id)
                .values(quantity=cookies.c.quantity - cookie.quantity)
            )
            connection.execute(u)

        u = update(orders).where(orders.c.order_id == order_id).values(shipped=True)
        connection.execute(u)
        logger.info(f"Shipped Order ID: {order_id}")
        # 提交事务
        transaction.commit()
    except OperationalError as e:
        # 回滚
        transaction.rollback()
        logger.error(str(e))
        logger.error(f"订单 {order_id} 发货失败")
```

## 五. 反射

反射是 SQLAlchemy 的一种工程逆向的能力，在上述流程中，实现的是从代码到数据库，而反射是由数据库到代码，它实现从已经存在的数据库中读取表结构信息，自动生成对应的 Table 对象

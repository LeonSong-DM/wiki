---
title: Models
---

!!! abstract "Overview"

    Pydantic 主要通过声明模型来完成数据结构（Schema）的定义，所谓模型，即继承了 `pydantic.BaseModel` 的 Python 类。

    Pydantic 模型与 Python 的 `dataclass` 非常相似，但在数据校验、序列化和 JSON 结构生成方面有着细微且重要的差异。

## Basic Model Usage

Pydantic Model 在声明时严重依赖 Python 的类型系统, 简单声明一个模型类:

```python
class User(BaseModel):
    username: str
    age: int

    model_config = ConfigDict(str_max_length=10)
```

该 `User` 模型的 `username` 字段只允许接收 `str` 类型， `age` 字段只允许接收 `int` 类型，其中 `model_config` 是模型级配置字段，该模型类的每个字段都需要遵循 `model_config` 中定义的规则。

定义的模型类也可以实例化，但需要使用关键字参数，因为它没有自己的 `__init__()` 方法，一般情况下也不对其实现该方法，你也可以像普通类那样获取实例化对象的值：

```python
user = User(username="leon", age=18)

assert user.username == "leon"
assert user.age == 18
```

所有的解析以及数据校验的工作会在模型初始化的时候完成，如果没有抛出 `ValidationError` ，则实例化对象符合规范。Pydantic 也支持将实例化对象序列化为 Python 原生的数据结构：

```python
assert user.model_dump() == {"username": "leon", "age": 10}
```

也存在一些情况，Pydantic 默认会帮你自动转换某些类型的值，例如给 `User.age` 赋布尔值：

```python
user = User(username="leon", age=False)
print(user.age) # 0
print(type(user.age)) # int
```

这样并不会触发 `ValidationError` ，是因为 Pydantic 在解析时把布尔值转换成了 0 或 1， 可以在 `ConfigDict` 中开启严格模式。

```python
class User(BaseModel):
    username: str
    age: int

    model_config = ConfigDict(str_max_length=10, strict=False)
```

也可以利用 `pydantic.Field` 实现对字段的精细限制，例如限制字符串长度以及数值范围：

```python
from pydantic import Field

class User(BaseModel):
    username: str = Field(min_length=3, max_length=16)
    age: int = Field(ge=0, le=100)
```

## Data Conversion

自动进行强制数据转换是 Pydantic 的刻意决定，这由 `ConfigDict` 中的 `strict: bool` 字段控制，在一些情况下它会造成数据精度的丢失：

```python
class Model(BaseModel):
    a: int
    b: float
    c: str

    model_config = ConfigDict(strict=False)

print(Model(a=3.000, b="2.72", c=b"binary data").model_dump())
# {'a': 3, 'b': 2.72, 'c': 'binary data'}
```

Pydantic 倡导数据转换的主要原因是在使用集合抽象类型时，会降低数据检验的性能， 使用具体的容器类型可以避免不必要的检查：

```python
class Model(BaseModel):
    items: list # but not Sequence

print(Model(items=(1, 2, 3, 4)))
```

## Extra Data

如果在实例化是提供了不属于模型定义字段的数据，Pydantic 提供了几种处理方式，默认会忽略这些额外数据：

```python
from pydantic import BaseModel, Field


class User(BaseModel):
    username: str = Field(min_length=3, max_length=16)
    age: int = Field(ge=0, le=100)


user = User(username="leon", age=10, address="school_address")
print(user.model_dump())

# {'username': 'leon', 'age': 10}
```

处理方式由 `ModelConfig` 中的 `extra` 字段控制，有

- `ignore` : 默认选项， 忽略额外数据。
- `forbid` ：禁止传入额外数据，会抛出 `ValidationError` 异常。
- `allow` ：允许传入额外数据，并存入 `Models.__pydantic_extra__` 中。

## Nested Models

Pydantic 也支持嵌套复杂的模型结构：

```python
class Students(BaseModel):
    name: str


class Classes(BaseModel):
    studens: list[Students]


classes = Classes(studens=[Students(name="1"), Students(name="2")])
print(classes.model_dump())
# {'studens': [{'name': '1'}, {'name': '2'}]}
```

也可以自引用， 前提是你需要延迟类型注解的加载。

```python
from __future__ import annotations

from pydantic import BaseModel


class User(BaseModel):
    username: str
    created_by: User | None = None

user = User(username="hello")
print(user.model_dump())
# {'username': 'hello', 'created_by': None}
```

## Rebuilding model schema

Pydantic 提供了一种前向引用机制，可以解决类型注解循环嵌套的问题：

```python
from pydantic import BaseModel, PydanticUserError


class Foo(BaseModel):
    x: "Bar" # 前项引用，告诉 Pydantic 还未定义，延后解析


try:
    Foo.model_json_schema() # 此时 Bar 还未定义
except PydanticUserError as e:
	"""
	`Foo` is not fully defined; you should define `Bar`, then call `Foo.model_rebuild()`.
    """
    print(e)


class Bar(BaseModel):
    pass

Foo.model_rebuild() # 重新解析 Foo 的类型注解

print(Foo.model_json_schema())

```

## Validating Data

Pydantic 提供了三种数据验证模式，分别是 Python、JSON 和 strings。

其中 Python Mode 在以下场景使用：- 实例化模型类时，必须以关键字参数实例化。- `model_validate()` ： 数据可以以字典或者实例化对象提供，也可以验证普通的 Python 对象。

```python
from datetime import datetime

from pydantic import BaseModel, ValidationError


class User(BaseModel):
    id: int
    name: str = "Jhone Doe"
    signup_ts: datetime | None = None


m = User.model_validate({"id": 123, "name": "James"})
print(m)
# id=123 name='James' signup_ts=None

try:
    m = User.model_validate('{"id":123, "name":123}')
except ValidationError as e:
    print(e)


m = User.model_validate({"id": 123, "name": "James"})
print(m)
```

JSON 和字符串模式可通过专用方法使用：- `model_validate_json()` ： 将数据作为JSON字符串或字节对象验证，如果传入的数据是一个有效的 JSON 载体，数据验证通常更快。- `model_validare_strings()` : 处理所有输入值都是字符串形式，但这些字符串实际上代表 `int` , `float` , `datetime` 等类型的 Python 字典。

```python
m = User.model_validate_strings(
    {"id": "123", "name": "James", "signup_ts": "2024-04-01T12:00:00"}, strict=True
)
print(m)

try:
    m = User.model_validate_strings(
        {"id": "123", "name": "James", "signup_ts": "2024-04-01"}, strict=True
    )
except ValidationError as e:
    print(e)
```

### Create models without validation

Pydantic 提供了 `model_construct()` 方法可以在实例化模型时不进行数据验证，适用与一下场景：

- 在处理已知有效的复杂数据时（出于性能考虑）
- 当验证函数是非幂等时
- 当验证函数具有您不希望被触发的副作用时。

```python
from pydantic import BaseModel


class User(BaseModel):
    username: str
    age: int


user = User.model_construct(username=123, age="hello")
print(user)
# username=123 age='hello'
```

!!! warning

    在你不确定数据是否合法时，请慎用该方法

### Defining custome `__init__()`

Pydantic 允许你自定义模型的 `__init__` 方法， 但最终都要提交到 `BaseModel.__ini__()` 中。

```python
class User(BaseModel):
    username: str
    age: int

    def __init__(self, username: str, age: int) -> None:
        super().__init__(username=username, age=age)  # Pydantic Model 在这里初始化完成
        print(self.username)

```

这并不是官方推荐的做法，如果你想在初始化后做一些额外的功能，可以通过 `model_post_init()` 方法实现：

```python
class User(BaseModel):
    username: str
    age: int

    def model_post_init(self, context: Any) -> None:
        print("User init!")


user = User(username="leon", age=12)
print(user)

# User init!
# username='leon' age=12
```

## Arbitrary class instances

在使用 `model_validate()` 时，Pydantic 还可以通过获取对象中的属性对任意对象进行验证，不再单单只依赖 JSON 和字典，例如从 SQLALchemy ORM 实例中提取并验证数据，使用此特性需在 ConfigDict 中声明 `from_attributes=True` ：

```python
from pydantic import BaseModel, ConfigDict
from sqlalchemy import Integer, String
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column


class User(DeclarativeBase):
    username: Mapped[str] = mapped_column(String())
    age: Mapped[int] = mapped_column(Integer())


class UserRes(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    username: str
    age: int


user = User(username="leon", age=18)
print(user)

user_res = UserRes.model_validate(user)
print(user_res)
```

### Nested attributes

如果从其他类实例的属性中验证且存在类嵌套时，需要在在所有层级都声明 `ConfigDict(from_attributes=True)`

```python
from pydantic import BaseModel, ConfigDict


class PetCls:
    def __init__(self, *, name: str) -> None:
        self.name = name


class PersonCls:
    def __init__(self, *, name: str, pets: list[PetCls]) -> None:
        self.name = name
        self.pets = pets


class Pet(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    name: str


class Person(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    name: str
    pets: list[Pet]


bones = PetCls(name="Bones")
orion = PetCls(name="Orion")
anna = PersonCls(name="Anna", pets=[bones, orion])
anna_model = Person.model_validate(anna)
print(anna_model) # name='Anna' pets=[Pet(name='Bones'), Pet(name='Orion')]

```

## Model Copy

使用 `model_copy` 进行实例拷贝，默认为浅拷贝，设置 `deep=True` 可以进行深拷贝。可以给 `update` 参数传入一个指定的字典更新。

```python
from pydantic import BaseModel


class BarModel(BaseModel):
    whatever: int


class FooBarModel(BaseModel):
    banana: float
    foo: str
    bar: BarModel


m = FooBarModel(banana=3.14, foo="hello", bar={"whatever": 3})
# banana=3.14 foo='hello' bar=BarModel(whatever=3)

m_copyed = m.model_copy(update={"bar": {"whatever": 1}})
print(m_copyed)

print(id(m.banana) == id(m_copyed.banana)) # True

m_copyed_deep = m.model_copy(update={"bar": {"whatever": 1}}, deep=True)
print(m_copyed_deep)
print(id(m.banana) == id(m_copyed_deep.banana))  # float 是不可变类型
# True
print(id(m.bar) == id(m_copyed_deep.bar))  # 创建新的对象引用
# False
```

### model_fields

> @classmethod，返回 Pydantic 模型的字段与其详细字段信息 `FieldInfo` 的映射

```python
class Student(BaseModel):
    name: str
    age: int
    score: float

print(Student.model_fields)
# {'name': FieldInfo(annotation=str, required=True), 'age': FieldInfo(annotation=int, required=True), 'score': FieldInfo(annotation=float, required=True)}
```

### model_computed_fields

> @classmethod 返回计算字段与其详细信息 `ComputedFieldInfo` 的映射

### model_construct

> @classmethod 创建一个模型类的新合法实例

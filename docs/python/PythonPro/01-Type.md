# Type

## TypedDict

`TypedDict` 是一种特殊的数据结构，**用于给字典添加类型检查机制**，在运行时它实际上还是字典类型。

```python

from typing import TypedDict

class User(TypedDict):
    name: str
    phone_number: str


user: User = {"name": "leon", "phone_number": "17321100008"}
print(user)
print(type(user))

# {'name': 'leon', 'phone_number': '17321100008'}
# <class 'dict'>
```

如果没有按定义照规则提供字段信息，只会引发类型检查错误，在运行时不会抛出异常：

![图片](assets/Pasted-image-20260816163306.png)

另一种定义形式，使用字面量 dict 作为第二个参数：

```python
UserInfo = TypedDict("UserInfo", {"username": str, "address": str, "age": int})

user_info: UserInfo = {"username": "leon", "address": "995", "age": 19}
print(user_info)

# {'username': 'leon', 'address': '995', 'age': 19}
```

使用 `NotRequired` 可以将单个键设为非必须的：

```python
from typing import NotRequired

class User(TypedDict):
    name: str
    phone_number: NotRequired[str]

# or
User = TypedDict("User", {
	"name":str,
	"phone_number":NotRequired[str]
})

user_empty_phone_number: User = {"name": "leon"}
print(user_empty_phone_number)

# {'name': 'leon'}
```

指定 total = False 将所有键都设为非必须的：

```python
class User(TypedDict, total=False):
    name: str
    phone_number: str

# or
User = TypedDict("User", {
	"name":str,
	"phone_number":str
}, total=False)

user_empty: User = {}
print(user_empty)

# {}
```

同样的，可以使用 `Required` 或 `total=True` 将单个键设为必要的或将所有键设为必要的：

```python
from typing import Required

class User(TypedDict):
    name: str
    phone_number: Required[str]


class User(TypedDict, total=True):
    name: str
    phone_number: str

```

!!! warning

    TypedDict 不能继承自非 TypedDict 类型，除了 `Generic`

标记为 `Required` 的字段会出现在特殊属性 `__optional_keys__` 字段中，标记为 `NotRequired` 的键会出现在特殊属性 `__required_keys__` 中：

```python
class Student(TypedDict):
    name: Required[str]
    stu_number: Required[str]
    email_address: NotRequired[str]

print(Student.__required_keys__)
print(Student.__optional_keys__)

# frozenset({'name', 'stu_number'})
# frozenset({'email_address'})
# frozenset({'email_address'})
```

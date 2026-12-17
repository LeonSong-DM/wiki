# Dunder Methods

```python
对象创建
↓
__new__
__init__

对象展示
↓
__repr__
__str__

容器协议
↓
__len__
__getitem__
__setitem__
__contains__

迭代协议
↓
__iter__
__next__

比较协议
↓
__eq__
__lt__
__le__

算术协议
↓
__add__
__sub__
__mul__

上下文管理
↓
__enter__
__exit__

可调用对象
↓
__call__

属性访问
↓
__getattr__
__getattribute__
__setattr__

描述符
↓
__get__
__set__
__delete__

异步协议
↓
__aiter__
__anext__
__aenter__
__aexit__
```

## 对象创建

对象实例化不是简单调用内部实现的 `__init__` 方法，其只是对已经创建好的实例进行初始化，实例创建真正依赖的是 `__new__` 方法。

```python
class User:
    def __new__(cls, *args, **kwargs):
        print("__new__")
        return super().__new__(cls)

    def __init__(self, name: str) -> None:
        print("__init__")
        self.name = name

# __new()__ 负责创建对象实例
# __init()__ 负责初始化对象状态

user = User("leon")

# output
# __new__
# __init__
```

## 对象展示

对象展示设计两个 dunder method，他们各有侧重：

- `__repr()__`： 偏向于调试，返回的字段值尽可能保证是一个合法的 Python 表达式。
- `__str()__`：偏向于向用户友好展示。

```python
class User:
    def __init__(self, name: str) -> None:
        self.name = name

    # __repr()__会被 repr(obj) 使用
    def __repr__(self) -> str:
        """official string representation，强调信息充分，无歧义"""
        return f"User(username={self.name!r})"  # 返回值应该尽可能保证是一个合法的Python表达式

    # __str()__ 会被 str(obj) 和 print(obj) 使用
    def __str__(self) -> str:
        return f"User(name={self.name})"


# __repr()__ 偏向于调试
# __str()__ 偏向于向用户用好展示

user = User("leon")
print(repr(user))
print(user)
```

> [!NOTE]
> !r 表示使用其 `repr()` 表示形式
>
> ```
> name = "leon"
> print(name) # name
> print(repr(name)) # 'name'
> print(f"{name!r}") # 'name'
> ```

## 容器协议

- `len()` 由其内部的 `__len()__` 实现
- `obj[index]` 由其内部的 `__getitem()__` 实现
- `obj[index]=value` 由其内部的 `__setitem()__` 实现
- `in` 由其内部的 `__contains()__` 实现

```python
class Students:
    def __init__(self, names: list) -> None:
        self.names = names

    # 必须返回一个大于等于 0 的整数
    def __len__(self):
        return len(self.names)

    # dict 的取值也依赖 __getitem()__
    def __getitem__(self, index: int | slice):
        return self.names[index]

    def __setitem__(self, index, value):
        self.names[index] = value

    def __contains__(self, item):
        return item in self.names

    def __iter__(self):
        return iter(self.names)


students = Students(names=["leon", "cindy"])
print(len(students))

# 如果类中没有定义 __bool()__, 会根据 __len()__ 的返回值判断真假
if students:
    print("some students")

print(students[1])
print(students[1:2])

students[0] = "leonsong"
print(students[0])

print("leonsong" in students)

for stu in students:
    print(stu)
```

## 迭代协议

for 遍历的流程：

```
for item in obj:
	item

obj 必须是可迭代对象，且其 `__iter()__` 方法应该返回一个合法的迭代器
```

内部实现了 `__iter()__` 方法的对象是可迭代对象（Iterable），可以被 `for` 循环遍历。

```python
from collections.abc import Iterable, Iterator


class Nums:
    def __init__(self, data: list) -> None:
        self.data = data

    def __iter__(self):
        return self


nums = Nums(data=[1, 2, 3, 4, 5])

print(isinstance(nums, Iterable)) # True
print(isinstance(nums, Iterator)) # False
```

迭代器内部同时实现了 `__iter()__` 和 `__next()__` 方法，迭代器可以被 `next()` 调用访问内部元素，并且要求在元素耗尽时，在 `__next()__` 中引发 `StopIteration` 异常。

## 比较协议

# collections 容器数据类型

## Content

该模块实现了一些专门化的容器，提供了对 Python 内建容器 dict, list, set, tuple 的补充:

## ChainMap

ChainMap 是把多个映射按照优先级（顺序）串起来，提供一个统一的、可更新的动态视图。

```python
from collections import ChainMap

from rich import print

defaults = {"host": "localhost", "port": 8000, "debug": True}

env = {"port": 9000}

user_config = {"host": "0.0.0.0"}

# 普通做法
config = defaults.copy()
config.update(env)
config.update(user_config)

print(config) # {'host': '0.0.0.0', 'port': 9000, 'debug': True}

# ChainMap 做法
config = ChainMap(user_config, env, defaults)

print(config)
# ChainMap({'host': '0.0.0.0'}, {'port': 9000}, {'host': 'localhost', 'port': 8000, 'debug': True})

print(config["host"]) # 0.0.0.0
```

ChainMap 的优先级是按照提供 mapping 的顺序为准，依次递减:

```python
dict1 = {"name": "Leon", "age": 19}
dict2 = {"name": "LeonSong", "age": 20}

cm = ChainMap(dict1, dict2)  # 优先级按照参数顺序优先级递减
print(cm) # ChainMap({'name': 'Leon', 'age': 19}, {'name': 'LeonSong', 'age': 20})
print(cm["name"]) # Leon
```

所有的 mapping 都会存储在 `ChainMap.maps: list[dict]` 属性中：

```python
print(cm.maps) # [{'name': 'Leon', 'age': 19}, {'name': 'LeonSong', 'age': 20}]
```

也可以直接操作 `ChainMap` 对象，但是只会作用于链首：

```python
cm["name"] = "Cindy"
print(cm) # ChainMap({'age': 19, 'name': 'Cindy'}, {'name': 'LeonSong', 'age': 20})

del cm["name"]
print(cm) # ChainMap({'age': 19}, {'name': 'LeonSong', 'age': 20})
```

通过 `ChainMap.new_child()` 可以新增一层，该层具有最高优先级，它返回一个新的 `ChainMap` 对象：

```python
base = ChainMap({"name": "leon"}, {"age": "19"})

child = base.new_child({"name": "leonsong", "age": "20"})
print(child)
print(base)
print(child["name"])
```

通过 `ChainMap.parent` 可以删除当前层，返回一个新的 `ChainMap` 对象：

```python
print(child)
print(child.parents)
print(type(child.parents))

# ChainMap({'name': 'leonsong', 'age': '20'}, {'name': 'leon'}, {'age': '19'})
# ChainMap({'name': 'leon'}, {'age': '19'})
# <class 'collections.ChainMap'>
```

## namedtuple

`namedtuple` 是一个工厂函数，它返回的是一个类，该类是 `tuple` 的子类，它的实例化对象既可以通过索引访问，也可以通过字段名访问，它仍继承了 `tuple` 的不可变性。

```python
from collections import namedtuple

User = namedtuple("User", ["name", "age", "major"])
user = User(name="leon", age=20, major="Science")

print(user) # User(name='leonsong', age=20, major='Science')
print(type(user)) # <class '__main__.User'>

print(user.name) # leonsong
print(user[0]) # leonsong
```

`nametuple` 函数签名：

```python
(function) def namedtuple(
    typename: str,
    field_names: str | Iterable[str],
    *,
    rename: bool = False,
    module: str | None = None,
    defaults: Iterable[Any] | None = None
) -> type[tuple[Any, ...]]
```

- typename: 创建 `tuple` 子类的类名
- field_name: 属性命名，应该符合 Python 变量的命名标准
- defaults: 字段默认值，从右向左匹配

```python
User = namedtuple("User", ["name", "age"], defaults=["leonsong", 18])

user = User("leon", 18)
user_default = User()
print(user)
print(user_default)

# User(name='leon', age=18)
# User(name='leonsong', age=18)
```

查看字段元组：

```python
# 获取属性元组
print(user._fields)

# ('name', 'age')
```

查看字段默认值信息：

```python
# 获取默认字段信息
print(user._field_defaults)

# {'age': 18}
```

将 `namedtyple` 对象转为字典：

```python
# 转为字典
user_dict = user._asdict()
print(user_dict)

# {'name': 'leon', 'age': 18}
```

创建一个新的对象并修改：

```python
new_user = user._replace(name="cindy")
print(user)
print(new_user)

# User(name='leon', age=18)
# User(name='cindy', age=18)
```

从序列数据创建 `namedtuple` 对象，但不是不可替代的：

```python
data = ["leon", 19]
user = User._make(data)
# user = User(*data)
print(user)

# User(name='leon', age=19)
```

## deque

deque 是一个双端队列（Double-ended Queue），可以在两端进行高效的插入与删除以及其它相关操作。

```python
class deque(
	 iterable: Iterable[_T@deque], # 队列数据
	 maxlen: int | None = None # 最大长度
)
```

当容量已满还继续添加元素时，并不会引发任何错误，它会自动移除在添加方向相反一端的元素，常用方法：

- (method) def append(x: int) -> None
- (method) def appendleft(x: int) -> None
- (method) def pop() -> None
- (method) def popleft() -> None
- (method) def pop() -> int
- (method) def popleft() -> int
- (method) def remove(value) -> None, raise ValueError if value not exist
- (method) def reverse() -> None
- (method) def rotate(n:int) -> None
    - 向右轮转 n 步， 如果 n 为负数， 则向左轮转
    - if len(deque) != 0, rotate(1) -> deque.appendleft(deque.pop())
    - rotate(-1) -> deque.append(deque.popleft())

## Counter

Couter 是一个计数器对象，它接收一个可迭代对象，并将里面的项存储为字典的键，项的计数存储为字典的值，并且项的计数允许为负值。

```python
from collections import Counter

c = Counter(["Hello", "World", "Hello", "Hello"])
print(c) # Counter({'Hello': 3, 'World': 1})
```

类介绍：

```python
class Counter(...): ...

class Counter(
	 iterable: None = None,
	 /,
	 **kwargs: int
): ...

Create a new, empty Counter object. And if given, count elements from an input iterable. Or, initialize the count from another mapping of elements to their counts.

>>> c = Counter() # a new, empty counter
>>> c = Counter('gallahad') # a new counter from an iterable
>>> c = Counter({'a': 4, 'b': 2}) # a new counter from a mapping
>>> c = Counter(a=4, b=2) # a new counter from keyword args
```

查询其中不存在的键不会触发异常，而是返回 0:

```python
print(c["nice"]) # 0
```

通过 `del` 语句删除其中的项：

其它方法：

获取计数器中的所有数据，其返回数据的顺序按照第一次在计数器中出现的顺序为准。

```python
"""
(method) def elements() -> Iterator[str]

Iterator over elements repeating each as many times as its count.

>>> c = Counter('ABCABC')
>>> sorted(c.elements())
['A', 'A', 'B', 'B', 'C', 'C']

Knuth's example for prime factors of 1836: 22 * 33 * 17**1

>>> import math
>>> prime_factors = Counter({2: 2, 3: 3, 17: 1})
>>> math.prod(prime_factors.elements())
1836

Note, if an element's count has been set to zero or is a negative number, elements() will ignore it.
"""
```

获取最常出现的项：

```python
"""
(method) def most_common(n: int | None = None) -> list[tuple[str, int]]

List the n most common elements and their counts from the most common to the least. If n is None, then list all element counts.

>>> Counter('abracadabra').most_common(3)
[('a', 5), ('b', 2), ('r', 2)]
"""
```

取差集，可以传入一个可迭代对象、字典或者一个 `Counter` 对象，并且差集允许计数为负：

```python
"""
(method) def subtract(
 mapping: Mapping[str, int],
 /
) -> None

Like dict.update() but subtracts counts instead of replacing them. Counts can be reduced below zero. Both the inputs and outputs are allowed to contain zero and negative counts.

Source can be an iterable, a dictionary, or another Counter instance.

>>> c = Counter('which')
>>> c.subtract('witch') # subtract elements from another iterable
>>> c.subtract(Counter('watch')) # subtract elements from another counter
>>> c['h'] # 2 in which, minus 1 in witch, minus 1 in watch
0
>>> c['w'] # 1 in which, minus 1 in witch, minus 1 in watch
"""
```

计算总值：

```python
"""
(method) def total() -> int
Sum of the counts
"""
```

Counter 支持的算数运算：

```python
c = Counter(a=3, b=1)
d = Counter(a=1, b=2)
c + d                       # 将两个计数器相加:  c[x] + d[x]
c - d                       # 相减（只保留为正的计数）
c & d                       # 交集:  min(c[x], d[x])
c | d                       # 并集:  max(c[x], d[x])
c == d                      # 相等:  c[x] == d[x]
c <= d                      # 包括:  c[x] <= d[x]
```

## defaultDict

`defaultDict` 是 `dict` 的子类，解决了在访问字典中不存在的键时会引发 `KeyError` 的问题，它会通过指定的 `default_factory` 创建一个默认值。

通过 `dict[key]` 获取值时，会由 `__getitem()__` 进行处理，如果 `key` 不存在，会由 `__missin()__` 根据 `default_factory` 创建默认值。

```python
class defaultdict(
 default_factory: (() -> _VT@defaultdict) | None,
 /
): ...
```

`default_factory` 接收的是一个可调用对象，允许自定义：

```python
def set_default():
    return ["default"]

data = defaultdict(set_default)

print(data["names"])
```

!!! important

    但是如果使用 `dict.get(key)` 方式获取一个不存在值，该方法会直接返回 `None` ，不会创建默认值。

应用在分组场景：

```python
students = [
    ("Python", "Leon"),
    ("Java", "Tom"),
    ("Python", "Jack"),
    ("Java", "Alice"),
]

# 普通实现
data = {}

for k, v in students:
    if k not in data:
        data[k] = []

    data[k].append(v)

print(data)
# {'Python': ['Leon', 'Jack'], 'Java': ['Tom', 'Alice']}

# dataDict 实现
data = defaultdict(list)

for k, v in students:
    data[k].append(v)

print(data)
# defaultdict(<class 'list'>, {'Python': ['Leon', 'Jack'], 'Java': ['Tom', 'Alice']})
```

## OrderedDict

在 Python 3.7 中，内置 `dict` 就已经具有了维护插入顺序的能力，`OrderDict` 作为它的子类，在元素重新排序操作的性能上要由于内置的 `dict` , 这使得它更适用于实现各种 LRU 缓存。

方法介绍：

类似 `deque` 两端的取值操作:

```python
(method) def popitem(last: bool = True) -> tuple[str, str | int]

Remove and return a (key, value) pair from the dictionary.

Pairs are returned in LIFO order if last is true or FIFO order if false.
```

移动项到末尾 / 开头：

```python
(method) def move_to_end(
 key: str,
 last: bool = True
) -> None

Move an existing element to the end (or beginning if last is false).

Raise KeyError if the element does not exist.
```

!!! warning

    - 在比较两个 `OrderedDict` 对象是否相等时，顺序也会作为比较项
    - 更新键值对不会引发顺序的变化。

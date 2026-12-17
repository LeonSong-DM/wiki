# DataClass

dataclass 模块提供了一个装饰器和一些函数，可以自动为类实现一些 `dunder_method`。

![image](assets/Pasted image 20260817203707.png)

生成方法的参数顺序与定义类时的字段顺序相同, 类中定义的字段会被定义为具有类型标注的类变量，但是实例化时并不会检查字段类型，如果在定义字段时声明了默认值，也会体现在 `__init__()` 方法中。

```python
inventory_item = InventoryItem(name=1, unit_price="12", quantity_on_hand="hello")
print(inventory_item)

# output
# InventoryItem(name=1, unit_price='12', quantity_on_hand='hello')
```

## 形参列表

### init: bool

将生成 `__init__` 方法用于实例化对象。

### repr: bool

生成 `__repr__` 方法，按照在类中声明的字段排序。

### eq: bool = True

生成 `__eq__` 方法，将类当作由其字段组成的元组那样按顺序进行比较，要比较的两个实例必须是相同类型。

- order: bool = False
  生成 `__lt()__` , `__le()__` , `__gt()__` , `__ge()__` 方法，将类当作由其字段组成的元组那样按照顺序比较，要比较的两个实例必须是相同类型。如果 `order=True` 但 `eq=False` ，会引发 `ValueError`。

````python
	try:

    @dataclass(eq=False, order=True)
    class InventoryItem:
        name: str
        unit_price: float
        quantity_on_hand: int = 0

        def total_cost(self) -> float:
            return self.unit_price * self.quantity_on_hand
	except ValueError as e:
	    print(type(e), e)

	```
````

### frozen

`bool: default = False`

将实例化对象设为只读，不允许修改其字段值，否则触发 `FrozenInstanceError` 。如果 `frozen=True` 并且还定义了 `__setattr()__` 或 `__delattr()__` 方法，会触发 `TypeError` 。

```python
try:
    @dataclass(frozen=True)
    class InventoryItem:
        name: str
        unit_price: float
        quantity_on_hand: int = 0

        def total_cost(self) -> float:
            return self.unit_price * self.quantity_on_hand

        def __setattr__(self, name: str, value: Any) -> None:
            pass
except Exception as e:
    print(type(e), str(e))

# output
# <class 'TypeEArror'> Cannot overwrite attribute __setattr__ in class InventoryItem

inventory_item = InventoryItem(name="leon", unit_price=10.0, quantity_on_hand=10)
inventory_item.name = "song"
# output
# <class 'dataclasses.FrozenInstanceError'> cannot assign to field 'name'
```

### unsafe_hash

...

### match_args: bool = False

`match_args=True` 会生成一个名为 `__match_args__` 的参数元组，其作用是支持**位置式模式匹配**。

```python
@dataclass(match_args=True)
class InventoryItem:
    name: str
    unit_price: float
    quantity_on_hand: int = 0

print(InventoryItem.__match_args__)
# InventoryItem(name=1, unit_price='12', quantity_on_hand='hello')
```

### kw_only: bool = False

若 `kw_only=True` ，则必须以关键字参数实例化。

```python
@dataclass(kw_only=True)
class InventoryItem:
    name: str
    unit_price: float
    quantity_on_hand: int = 0

inventory_item = InventoryItem("leon", 12.0, 12) # NO
inventory_item_ = InventoryItem(name="leon", unit_price=12.0, quantity_on_hand=12) # YES
```

### slots

其作用是减少创建实例时的内存开销以及限制实例对象**只能拥有预先声明的属性**，因为Python 允许在运行时添加或者删除实例的属性：

```python
inventory_item = InventoryItem(name="leon", unit_price=12.0, quantity_on_hand=12)
inventory_item.unit = "box"
print(inventory_item.__dict__)
print(inventory_item.unit)

# output
# {'name': 'leon', 'unit_price': 12.0, 'quantity_on_hand': 12, 'unit': 'box'}
# box
```

如果 `slots=True` ，则会禁用该操作：

```python
@dataclass(slots=True)
class InventoryItem:
    name: str
    unit_price: float
    quantity_on_hand: int = 0

inventory_item = InventoryItem(name="leon", unit_price=12.0, quantity_on_hand=12)

try:
    inventory_item.unit = "box"
except Exception as e:
    print(type(e), str(e))

# output
# <class 'AttributeError'> 'InventoryItem' object has no attribute 'unit'
```

每创建一个对象时需要维护一个 `__dict__` 维护其属性值 ，因此当需要创建大量实例时会产生额外开销，`slots=True` 可以减少内存的占用。

## 类方法

### field

除了在装饰器参数中配置整个类的字段，还可以使用 `dataclasses.field` 配置单个字段

```python
# MISSING 表示用户没有设置该参数，是 dataclasses 内部的哨兵值
dataclasses.field(
	*,
	default=MISSING, # 字段默认值
	default_factory=MISSING, # 用函数动态生成默认值
	init=True, # 是否出现在 __init()__ 方法中
	repr=True, # 是否出现在 __repr()__ 方法中
	hash=None, # 是否参与 __hash()__
	compare=True, # 是否参与 __eq()__, 排序比较
	metadata=None, # 添加额外元数据
	kw_only=MISSING # 是否只能通过关键字参数传入
)
```

> [!NOTE]
> 哨兵值

### fields

`classes.fields(class_or_instance)` 返回一个此数据类或此数据类的实例化对象包含的字段元组，元组的每一项都是 `dataclasses.Field` 对象。

```python
from dataclasses import fields
from rich import print as rprint

inventory_item = InventoryItem(name="leon", unit_price=12.0, quantity_on_hand=12)
rprint(fields(inventory_item))

# output
# (
#     Field(name='name',type=<class 'str'>,default=<dataclasses._MISSING_TYPE object at
# 0x10a0213a0>,default_factory=<dataclasses._MISSING_TYPE object at
# 0x10a0213a0>,init=True,repr=True,hash=None,compare=True,metadata=mappingproxy({}),kw_only=False,_field_type=_FIELD)
# ,
#     Field(name='unit_price',type=<class 'float'>,default=<dataclasses._MISSING_TYPE object at
# 0x10a0213a0>,default_factory=<dataclasses._MISSING_TYPE object at
# 0x10a0213a0>,init=True,repr=True,hash=None,compare=True,metadata=mappingproxy({}),kw_only=False,_field_type=_FIELD)
# ,
#     Field(name='quantity_on_hand',type=<class 'int'>,default=0,default_factory=<dataclasses._MISSING_TYPE object at
# 0x10a0213a0>,init=True,repr=True,hash=None,compare=True,metadata=mappingproxy({}),kw_only=False,_field_type=_FIELD)
# )
```

### asdict

`class.asdict(obj, dict_factory=dict)`

将数据类实例转换为一个字典（使用工厂函数 dict_factory），数据类、字典、列表、元组会被其递归处理，其他对象会通过 `copy.deepcopy()` 拷贝。

```python
@dataclass
class Parent:
    role: str
    name: str


@dataclass
class Students:
    name: str
    courses: list
    parents: list[Parent]


stu = Students(
    name="leon",
    courses=["math", "english"],
    parents=[Parent(role="mom", name="mom"), Parent(role="papa", name="papa")],
)

rprint(asdict(stu))

{
    'name': 'leon',
    'courses': ['math', 'english'],
    'parents': [{'role': 'mom', 'name': 'mom'}, {'role': 'papa', 'name': 'papa'}]
}

stu.parents[0].role = "backed_mom"
rprint(stu)
rprint(stu_dict)

# output
# Students(
#     name='leon',
#     courses=['math', 'english'],
#     parents=[Parent(role='backed_mom', name='mom'), Parent(role='papa', name='papa')]
# )

# {
#     'name': 'leon',
#     'courses': ['math', 'english'],
#     'parents': [{'role': 'mom', 'name': 'mom'}, {'role': 'papa', 'name': 'papa'}]
# }
```

### astuple

`dataclassed.astuple(obj, *, tuple_factory=tuple)`

将数据列的实例化对象转换为由其字段值组成的元组，与 [[#asdict]] 类似：

```python
from dataclasses import astuple

stu_tuple = astuple(stu)
rprint(stu_tuple)

# output
# ('leon', ['math', 'english'], [('backed_mom', 'mom'), ('papa', 'papa')])
```

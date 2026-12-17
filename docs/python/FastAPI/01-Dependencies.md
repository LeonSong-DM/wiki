---
title: Dependencies
---

依赖注入有助于实现业务逻辑共享、数据库连接、及用户鉴权等功能，它可以避免编写大量重复代码，通过依赖注入实现获取客户端的 IP 地址：

```python
def get_request_ip_address(request: Request) -> str:
    client_ip = request.client.host
    return client_ip

@app.get("/")
async def welcome(client_ip: Annotated[str, Depends(get_request_ip_address)]):
    print(client_ip)
    return {"messgae": "Hello World."}
```

与 `Query` 和 `Path` 类型相似， FastAPI 通过 Depends 声明依赖项，它必须接收一个类似函数的可调用对象。

`Request` 对象是 FastAPI 中的特殊对象，FastAPI 可以自动提供，不需要用户传参。

```python
 @app.get("/client-ip")
 async def get_client_ip(request: Request):
     return {"message": request.client.host}
```

对于使用广泛的依赖项，通过类型注解别名实现共享 Annotated 依赖项可以进一步减少重复代码：

```python
 Client_IP_Dep = Annotated[str, Depends(get_request_ip_address)]
 ​
 @app.get("/login")
 async def login(client_ip: Client_IP_Dep):
 return {"message": "successfully", "client_ip": client_ip}
 ​
 @app.get("/users/add")
 async def login(client_ip: Client_IP_Dep):
 return {"message": "successfully", "client_ip": client_ip}
```

## 类作为依赖项

Depends` 接收一个类似函数的可调用对象，在 Python 中， 类的实例化对象也是可调用的，所以可以将 Python 类作为依赖项。

定义一个用户实现分页逻辑的类并定义一些假数据：

```python
 class PaginationParams:
     def __init__(self, skip: int = 0, limit: int = 100) -> None:
         self.skip = skip
         self.limit = limit
 
  fake_items_db = [{"item_name": "Foo"}, {"item_name": "Bar"}, {"item_name": "Baz"}]
```

实现数据获取接口：

```python
 @app.get("/items/")
 async def get_items(commons: Annotated[PaginationParams, Depends(PaginationParams)]):
     items = fake_items_db[commons.skip : commons.skip + commons.limit]
     return items
```

类作为依赖项，可以将一组相关的请求参数和处理逻辑封装成一个可复用的对象，在使用 Annotated 声明依赖项参数时，可以写成：

```python
 @app.get("/items/")
 async def get_items(commons: Annotated[Any, Depends(PaginationParams)]):
     items = fake_items_db[commons.skip : commons.skip + commons.limit]
     return items
```

因为 Annotated 前面的 `PaginationParams` 只是告诉类型检查器这个参数的类型，FastAPI 只从 Depends 中的 `PaginationParams` 读取依赖，但前者是一种好的习惯。

FastAPI 提供了一种快捷方式，可以在声明参数类型的情况下，减少代码重复，上述参数也可以这样声明：

```python
 @app.get("/items/")
 async def get_items(commons: Annotated[PaginationParams, Depends()]):
     items = fake_items_db[commons.skip : commons.skip + commons.limit]
     return items
```

## 子依赖项

FastAPI 支持创建任意深度的子依赖项，下面用模拟用户鉴权始实现用户删除以演示依赖项的嵌套：

删除用户不仅要完成用户验证，也需要判断用户角色，仅管理员用户可删除用户，FastAPI 会按照依赖层级递归调用

```python
 def get_current_user():
     # 模拟 token 解析
     token = "123456"
 ​
     if token == "123456":
         return {"username": "leon", "role": "admin"}
     else:
         raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED)
 ​
 def require_admin(current_user: Annotated[dict, Depends(get_current_user)]):
     if current_user["role"] == "admin":
         return current_user
     else:
         raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED)
 ​
 @app.post("/users/delete")
 async def delete_user(
     user_id: int, admin_user: Annotated[dict, Depends(require_admin)]
 ):
     return {
         "user": admin_user["username"],
         "message": "successfully",
         "deleted_user_id": user_id,
     }
```

dependant 指依赖别人的对象，dependable 指可以被依赖的对象, 在这个例子中， `get_current_user` 是 dependable 对象， `require_admin` 是 dependant 对象， 他们是相对概念，这两个依赖项相对于接口都是 dependant 。

### 子依赖项的缓存

如果一个路径操作中声明了了多个依赖项，它们又同时依赖于某一个子依赖项，FastAPI 在该次操作中只会调用一次该子依赖项并将返回的结果放入缓存供下次使用，如果希望关闭缓存，在每当需要时都重新调用该子依赖项，更改 `Depends()` 的参数：

```python
 async def needy_dependency(fresh_value: Annotated[str, Depends(get_value, use_cache=False)]):
     return {"fresh_value": fresh_value}
```

## 在装饰器中声明依赖

当我们在路径操作中不需要依赖项的返回值或者依赖项本身不返回值时，可以在装饰器中声明 dependencies 参数添加依赖项，它接收一个依赖项列表，例如打印每次客户端请求的 IP 地址可以这样实现：

```python
 def print_client_ip(request: Request):
     print(request.client.host)
 ​
 @app.get("/users/me", dependencies=[Depends(print_client_ip)])
 async def get_current_user_info(user_id: int):
     return {"user_id": user_id}
```

## 全局依赖项

后续我们可以通过对来源 IP 的统计实现安全防护，获取客户端 IP 的依赖非常适合应用在全局，可以在创建应用时声明 dependencies 参数传入依赖列表声明全局依赖项：

```python
 def print_client_ip(request: Request):
     print(request.client.host)
 ​
 app = FastAPI(dependencies=[Depends(print_client_ip)])
```

注意，需要在创建 FastAPI 应用前定义依赖项。

## 使用 yeild 的依赖项

### 迭代器

如果列表元素可以用某种算法用已知量推导出来，就不必一次创建所有的元素，这种边循环边计算的机制，称为生成器（generator），生成器是用时间换空间的典型示例。

生成器对象的大小不会因为生成元素的上限个数而增大, 需要通过内建方法 next() 获取生成器元素，直到最后一个元素抛出 StopIteration 异常。

```python
 list_generator0 = (x * x for x in range(5))
 print(list_generator0)
 ​
 list_generator1 = (x * x for x in range(50000))
 print(sys.getsizeof(list_generator0))
 print(sys.getsizeof(list_generator1))
```

生成器也是可迭代对象，通常是用 for in 逐个获取元素，在遇到 StopIteration 异常时结束循环。

如果一个函数定义中包含 yeild 表达式，那么这个函数就是一个生成器函数，yeild 语句类似 return 会返回一个值，并且记住这个返回的位置，下次迭代时从这个位置继续向下执行，生成器函数并不是生成器，它返回的结果才是生成器

```python
 def fabonacci(n: int):
     i, j = 0, 1
 ​
     for _ in range(n):
         # print(i, end=" ")
         yield i
         i, j = j, i + j
 ​
 fab = fabonacci(10)
 for i in range(10):
     print(next(fab))
```

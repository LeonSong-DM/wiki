---
title: Basic FastAPI

tags:
    - FastAPI
    - Dependency
---

# Basic FastAPI

## Depend

使用用户鉴权来解释或学习依赖注入十分合适，这并不需要你对鉴权的实现有深刻的了解，明白用户请求敏感数据时需要先验明其身份即可。

这是一份及其简易的实现:

```python
user_account = [
    {"username":"fastapi", "password":"123456"}
]

def authentication(username: str, password:str):
    pass
```

!!! warning

    不要应用到生产环境中，如有需求，可以了解密码哈希存储与 JWT 鉴权机制

当收到用户访问敏感数据的请求时，我们需要先通过该方法验证其身份信息（起码要有该账户的帐号与密码），但是工程项目中涉及敏感数据的接口有很多，需要在每个路由中实现一次鉴权方法的调用，鉴权失败重复的抛出异常... 这将造成了很大一部分的重复工作：

```python
@app.get("/orders/{order_id}")
async def get_profile(order_id:int, username: str, password: str):
    if not authentication(username, password):
        raise HTTPException(status_code = status.HTTP_402_NOT_AUTH)

    return {
        "order_id":order_id,
        "data":"xxx"
    }

...
```

依赖注入可以方便的实现以下逻辑：

- 共享业务逻辑（同一段代码逻辑反复复用）
- 共享数据库连接
- 实施安全、认证、角色权限等要求

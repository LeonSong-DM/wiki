---
title: Lifespan
---

所谓声明周期事件（lifespan），就是在 FastAPI 应用启动之前或在其结束之前执行指定的逻辑。

```python
from contextlib import asynccontextmanager

from fastapi import FastAPI

@asynccontextmanager
async def lifespan(app: FastAPI):
    print("service start.")
    yield
    print("service end.")

app = FastAPI(lifespan=lifespan)

if __name__ == "__main__":
    import uvicorn

    uvicorn.run("lifespan-study:app", host="0.0.0.0", port=8000, reload=True)
```

`@asynccontextmanager` 将函数转换为异步上下文管理器，实现在进入 `with` 语句时执行 `yield` 之前的代码，在离开 `with` 语句时执行 `yeild` 之后的代码。

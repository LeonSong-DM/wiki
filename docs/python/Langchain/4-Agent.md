---
title: Agent
---

# Agent

Agent 是一个**循环调用工具直到完成指定任务的模型。**

!!! note

    Agent = Model + Harness

    Harness 在给定的时间为给定任务向模型提供合适的上下文

<img src="assets/langchain-agent.png">

## 一. 创建 Agent

Agent 有两种创建方式，分别是通过模型字符串创建和通过聊天模型对象创建：

```python
# 通过模型字符串（需要在环境变量中指定 API_KEY）

import os

from dotenv import loadenv
from langchain.agents import create_agent


loadenv()

agent = creat_agent(model="openai:gpt-5.6-luna")


# 通过 chat_model

from langchain.chat_models import init_chat_model

BASE_URL = os.getenv("BASE_URL")
API_KEY =  os.getenv("API_KEY)

model = init_chat_model(
	model="openai:gpt-5.6-luna",
	base_url=BASE_URL,
	api_key=API_KEY
)

agemt = create_agent(model=model)
```

常用参数：

方法签名：

```python
(function) def create_agent(
model: str | BaseChatModel,
tools: Sequence[BaseTool | ((...) -> Any) | dict[str, Any]] | None = None,
*,
system_prompt: str | SystemMessage | None = None,
middleware: Sequence[AgentMiddleware[StateT_co@create_agent, ContextT@create_agent, Any]] = (),
response_format: ResponseFormat[ResponseT@create_agent] | type[ResponseT@create_agent] | dict[str, Any] | None = None,
state_schema: type[AgentState[ResponseT@create_agent]] | None = None,
context_schema: type[ContextT@create_agent] | None = None,
checkpointer: Checkpointer = None,
store: BaseStore | None = None,
interrupt_before: list[str] | None = None,
interrupt_after: list[str] | None = None,
debug: bool = False,
name: str | None = None,
cache: BaseCache[Any] | None = None
) -> CompiledStateGraph[AgentState[ResponseT@create_agent], ContextT@create_agent, _InputAgentState, _OutputAgentState[ResponseT@create_agent]]
```

### 1.1 添加系统提示词

### 1.2 结构化输出

## 二. 绑定工具

### 2.1 静态工具绑定

Agent 可以主动进行工具调用，在创建模型时绑定的工具称为静态工具，后续可通过添加中间件的形式实现动态绑定工具。

> LangChain 中内置了很多工具，详情参见： xxx

```python
from langchain.tools import tool


@tool
def get_weather(city: str):
    """Get weather by city name.

    Args:
        city (str): city's name
    """
    return f"{city} 35摄氏度"


agent = create_agent(model=model, tools=[get_weather])

response = agent.invoke({"messages": [HumanMessage("今天上海多少度")]})
print(response["messages"][-1].content)
```

### 2.2 动态工具绑定

动态工具绑定是在 Agent 运行时，控制工具对 Agent 的可见性，

内置工具

## 三. 错误处理机制

Agent 通过 AgentState 对象来保存当前执行所需要的上下文信息，默认只有 `list[BaseMessage]` ，它保存当前 thread 的完整消息历史，

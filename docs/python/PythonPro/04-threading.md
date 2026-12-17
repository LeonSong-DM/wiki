# threading

Python 中存在全局解释器锁（GIL），在一个 Python 进程中，同一时刻只能有一个线程持有 GIL 并执行 Python 字节码。多线程适用于 I/O 密集型任务。

多线程不会阻塞主程序，遇到 I/O 时会自动释放 GIL ：

```python

import threading
import time

from loguru import logger


def download():
    logger.info("download start")
    time.sleep(3)
    logger.info("download end")

thread = threading.Thread(target=download)
thread.start()

# start a thread
logger.info("main threading continue.")
```

## 创建线程对象

```python
threading.Thread(
    target, # function
    args: tuple # 位置参数
    kwargs: dict # 关键字参数
    name: str=None, # 线程名
    daemon=None, # 是否为守护线程
)

# such as
def download(url: str, duration: int):
    logger.info(f"downloading task start, url={url}")
    time.sleep(duration)
    logger.info(f"downloading task end, cost {duration} seconds")


thread = threading.Thread(
    target=download,
    # args=("https://www.baidu.com", 3),
    kwargs={"url": "https://www.google.com", "duration": 3},
    name="download thread",
)

thread.start()

logger.info(thread.name)
```

`run()` 与 `start()`

`run()` 方法相当于普通的函数调用，不会创建独立的执行线程，`start()` 方法会创建一个独立的执行线程，并在该线程上调用 `run()` 方法执行对应的函数。

![image](assets/Pasted image 20260818101834.png)

```python
def download(url: str, duration: int):
    logger.info(f"downloading task start, url={url}")
    time.sleep(duration)
    logger.info(f"downloading task end, cost {duration} seconds")


thread = threading.Thread(
    target=download,
    # args=("https://www.baidu.com", 3),
    kwargs={"url": "https://www.google.com", "duration": 3},
    name="download thread",
)

thread.run() # 此时主程序会被阻塞
```

因为主线程默认不会等待其他线程，可以使用 `threading.Thread.join()` 方法等待一个线程结束，实现阻塞主线程、多个子线程并发执行：

```python
def request(url: str):
    time.sleep(2)


t1 = threading.Thread(target=request, args=("instance A",))
t2 = threading.Thread(target=request, args=("instance B",))
t3 = threading.Thread(target=request, args=("instance C",))

start = time.time()

t1.start()
t2.start()
t3.start()

t1.join()
t2.join()
t3.join()

end = time.time()

logger.info(f"cost {end - start} seconds")

# output
# 2026-08-18 10:33:06.608 | INFO | __main__:<module>:21 - cost 2.0006656646728516 seconds
```

例如我需要等待三个不同的接口返回数据后一起处理，阻塞实现：

```python
import requests

res = {}


def get_todos():
    response = requests.get("https://jsonplaceholder.typicode.com/users/1/todos")
    res["todos"] = response.json()


def get_posts():
    response = requests.get("https://jsonplaceholder.typicode.com/users/1/posts")
    res["posts"] = response.json()


def get_albums():
    response = requests.get("https://jsonplaceholder.typicode.com/users/1/albums")
    res["albums"] = response.json()


start = time.time()

get_todos()
get_posts()
get_albums()

end = time.time()

logger.debug(f"cost {end - start} seconds.")
# 2026-08-18 10:42:05.272 | DEBUG | __main__:<module>:31 - cost 1.1614220142364502 seconds.
```

利用多线程并发：

```python
t1 = threading.Thread(target=get_todos)
t2 = threading.Thread(target=get_posts)
t3 = threading.Thread(target=get_albums)

start = time.time()

t1.start()
t2.start()
t3.start()

t1.join()
t2.join()
t3.join()

end = time.time()

logger.debug(f"cost {end - start} seconds.")
# 2026-08-18 10:58:17.781 | DEBUG | __main__:<module>:17 - cost 0.45084691047668457 seconds.
```

## 正在运行的线程

通过 `threading.current_thread()` 可以获取当前的线程对象，进而我们可以访问线程对象的其他属性：

![image](assets/Pasted image 20260818132159.png)

```python
def task():
    current = threading.current_thread()

    print(f"name: {current.name}")
    print(f"ident: {current.ident}")
    print(f"native_id: {current.native_id}")

    time.sleep(2)


t1 = threading.Thread(target=task, name="worker-1")
t2 = threading.Thread(target=task, name="worker-2")

t1.start()
t2.start()

t1.join()
t2.join()

# output
# name: worker-1
# ident: 123772409464512
# native_id: 637426
# is_alive: True

# name: worker-2
# ident: 123772417857216
# native_id: 637427
# is_alive: True
```

`threading.Thread.is_alive()` 可以判断线程对象是否在运行，线程的声明周期如下图所示：

[image](assets/Pasted image 20260818133811.png)

线程对象创建完成后，其并非是存活状态，只有当线程开始执行时才会发生第一次状态切换，并在目标函数执行完成后恢复。

```python
def collector():
    logger.info("collector thread start.")
    time.sleep(3)


t = threading.Thread(target=collector, name="collect-thread")

logger.info(t.is_alive())

t.start()

while t.is_alive():
    logger.info(f"{t.name} is running.")
    time.sleep(1)

logger.info(f"{t.name} thread end.")
```

## 守护线程

当程序中已经没有存活的非守护线程时，程序就可以退出。主线程不是守护线程，由主线程创建的线程默认继承这个属性。

```python
def task():
    logger.info("task start")
    time.sleep(3)
    logger.info("task end")


t = threading.Thread(target=task)

t.start()

logger.info("main thread end.")

# 2026-08-18 14:05:23.301 | INFO | __main__:task:2 - task start
# 2026-08-18 14:05:23.301 | INFO | __main__:<module>:11 - main thread end.
# 2026-08-18 14:05:26.302 | INFO | __main__:task:4 - task end
```

主线程会先执行结束，但是由于线程 `t` 是非守护进程，所以主线程必须被迫等待线程 `t` 结束后才能退出，这与 `threading.Thread.join()` 方法的作用类似，但原理不同，`join()` 是主线程主动等待目标线程。

如果将线程设为守护线程，主线程执行完成后则会直接退出：

```python
def task():
    logger.info("task start")
    time.sleep(3)
    logger.info("task end")


t = threading.Thread(target=task, daemon=True)

t.start()

logger.info("main thread end.")

# 2026-08-18 14:05:51.699 | INFO | __main__:task:2 - task start
# 2026-08-18 14:05:51.700 | INFO | __main__:<module>:11 - main thread end.
```

> [!NOTE]
> Jupyter Notebook 中会等待是因为其运行进程是 Jupyter Kernel，单元格运行结束并不会终止 kernel 进程。

守护线程适合做依赖主程序存活的任务，如后台状态监控，心跳检查等...，当主程序结束时守护线程也会随之结束，否则主程序会因为存在非守护线程而无法正常退出。

```python
def hear_beat():
    count = 0

    while True:
        logger.info(f"hear beat {count}")
        count += 1
        time.sleep(1)


t = threading.Thread(target=hear_beat, name="hear-beat", daemon=False)

t.start()

time.sleep(5)
logger.info("main thread end")
```

> [!IMPORTANT]
> daemon 属性必须在线程对象启动前设置，否则会触发 `RuntimeError`

## Lock

竞态条件：程序结果依赖于线程执行的先后时序。

在多线程程序中，数据操作不一定是原子的，当多个线程对可变状态变量进行操作时，不应该依赖解释器的执行细节来保证安全。可以使用 `threading.Lock` 为状态变量的操作划分临界区（critical section），线程 A 取到变量时先上锁，防止其他线程篡改，操作完成后释放锁，允许其他线程修改，这样可以保证状态变量操作的原子性：

```python
import threading
import time

count = 0


def increase():
    global count

    for i in range(10_000):
        temp = count

        time.sleep(0) # 让出 CPU
        temp += 1
        count = temp


t1 = threading.Thread(target=increase, name="thead1")
t2 = threading.Thread(target=increase, name="thead1")

t1.start()
t2.start()

t1.join()
t2.join()

print(count) # 不是线程安全的！ 竞态条件（race condition）
```

```python
counter = 0
lock = threading.Lock()

def increase():
    global counter

    for _ in range(10000000):
        lock.acquire()
        # critical section
        counter += 1

        lock.release()

t1 = threading.Thread(target=increase, name="increase-1")
t2 = threading.Thread(target=increase, name="increase-2")

t1.start()
t2.start()

t1.join()
t2.join()

print(counter)
```

更推荐使用 `with` 语句管理上下文，可以**防止进行操作时程序异常退出而导致锁无法释放**：

```python

def increase():
    global counter

    for _ in range(10000000):
        with lock:
	        counter += 1
```

> [!IMPORTANT]
> 锁的临界区应该尽量小，只保护操作共享数据的操作，从而减少线程等待锁的时间开销。

可以通过 `acquire(blocking:bool, timeout:int)` 控制线程的行为，若 `blocking=True` ，线程会一直等待直到拿到锁。

一次上锁操作必须对应一次释放操作，否则会出现死锁：

```python
def increase():
    global counter

    for _ in range(10):
        lock.acquire() # increase-1 上锁
        counter += 1

        print(counter) # 1

        # lock.release()

t1 = threading.Thread(target=increase, name="increase-1")
t2 = threading.Thread(target=increase, name="increase-2")

t1.start()
t2.start()

t1.join()
t2.join()

print(counter)
```

第一轮结束后，线程 `increase-1` 没有释放锁，无论下一轮是 `increase-1` 还是 `increase-2` ，他们都发现锁已经被拿走而持续等待，造成死锁。

## RLock

即使是同一个线程，只要锁已经被占用，再次获取也需要等待。

```python
lock = threading.Lock()


def inner():
    with lock:
        print("inner")


def outer():
    with lock: # outer 先拿到锁
        print("outer")
        inner() # 锁还未释放，inner 只能等待，发生自锁死

outer()
# outer
```

可重入锁 RLock 允许同一进程再次获取同一把锁，但必须满足获取多少次就释放多少次：

```python
lock = threading.RLock()


def inner():
    with lock:
        print("inner")


def outer():
    with lock:
        print("outer")
        inner()

outer()
# outer
# inner
```

RLock 可以理解成内部维护了 `Owner` 和 `Counter` 的 Lock 对象，同一线程对象只有释放到 `Owner==None and Counter==0` 才算释放成功，可以被其他线程获取。它适合用于多个函数之间存在嵌套调用，又需要维护同一份共享数据的情况：

```python
import threading


class Account:
    def __init__(self, balance: int) -> None:
        self.balance = balance
        self.lock = threading.RLock()

    def withdraw(self, amount: int):
        with self.lock:
            if self.balance >= amount:
                self.balance -= amount

    def tansfer(self, amount: int):
        with self.lock:
            self.withdraw(amount)


account = Account(1000)
account.tansfer(800)

print(account.balance)
```

RLock 解决了同一进程重复获取同一把锁的问题，无法解决多个进程获取多把锁时造成的死锁，对于这种情况，保持统一的加锁顺序有助于避免死锁问题的出现。

## Semaphore

信号量（semaphore）可以控制同时执行某个操作的并发数量，它限制的是临界区域，而不是并发数量。

```python
import threading
import time

from loguru import logger

semaphore = threading.Semaphore(3)


def request() -> None:
    with semaphore:
	    # 临界区域的代码最多可以有 3 个线程并发执行
        curr_thread = threading.current_thread()
        logger.info(f"request {curr_thread.name}")
        time.sleep(3)


threads: list[threading.Thread] = []

for i in range(10):
    thread = threading.Thread(target=request, name=f"thread-{i}")
    threads.append(thread)
    thread.start()

for thread in threads:
    thread.join()
```

semaphore 允许 `releasse()` 多余 `acquire()` , `threading.BoundedSemaphore` 可以解决这个问题：

```python
import threading

semaphore = threading.Semaphore(3)

semaphore.release()
semaphore.release() # 允许

bounded_semaphore = threading.BoundedSemaphore(3)
bounded_semaphore.release() # 触发 ValueError

```

## Event

Event 用于不同进程之间的信号通信，可以理解成其内部维护了一个布尔类型的变量，这个变量是控制线程是否继续的开关，你可以通过下面的方法打开、关闭或者等待它被打开。

```python
import threading

from loguru import logger

event = threading.Event()
logger.info(event.is_set())  # False


# event.wait()  # 等待阻塞

event.set()
logger.info(event.is_set())  # True


event.clear()
logger.info(event.is_set())  # False

```

如果线程 A 依赖于 线程 B 的结果，那么 Event 就作为它们通信的介质：

```python
event = threading.Event()
logger.info(event.is_set())  # False


def prepare():
    logger.info("preparing...")
    time.sleep(3)
    logger.info("prepared!")
    event.set()


def worker():
    logger.info("wait preparation...")
    event.wait()
    logger.info("start working...")


t1 = threading.Thread(target=prepare)
t2 = threading.Thread(target=worker)

t1.start()
t2.start()

t1.join()
t2.join()
```

利用 Event 实现优雅的退出：

```python
import threading
import time

from loguru import logger

stop_event = threading.Event()


def collector():
    while not stop_event.wait(timeout=1):
        logger.info("collecting...")

    logger.debug("exited.")


t = threading.Thread(target=collector, daemon=True)
t.start()

time.sleep(5)
stop_event.set()
t.join()

logger.debug("main thread existed")
```

## Barrier

等待多个线程同时到达某个点。

```python
import threading
import time

from loguru import logger

# 需要 3 个线程调用 wait() 后，才会释放所有等待线程
barrier = threading.Barrier(3)


def worker(n: int):
    logger.info(f"{n} - preparing...")
    time.sleep(n)
    barrier.wait() # 有返回值，可以判断完成顺序
    logger.info(f"{n} - working...")


threads: list[threading.Thread] = []

for _ in range(3):
    thread = threading.Thread(target=worker, args=(_,))
    threads.append(thread)
    thread.start()

for thread in threads:
    thread.join()
```

当线程执行到 `barrier.wait()` 时，代表该线程前置工作已经结束，开始等待其他线程，同时 `Barrier.n_waiting` 也会自增 1, 它反映的是当前等待线程的数量，如果 `Barrier.parties == Barrier.n_waiting` , 代表所有线程的前置工作都已完成，开始执行 `barrier.wait()` 之后的逻辑。

## Timer

`threading.Timer` 实现延迟一段时间后，执行一个函数，本质上还是创建了一个新的线程，它也具有 `daemon` 属性。

```python
import threading

from loguru import logger

"""
threading.Timer(
    interval,
    function,
    args=None, # 与 threading.Thread() 类似
    kwargs=None
)
"""


def task():
    logger.info("task executed")


timer = threading.Timer(3, task)
timer.start()


logger.info("main thread continue")

```

线程异常
线程信息
thread-local

## Case

在主线程外实现一个线程，实现每秒采集系统内存使用率，每分钟写入一次 SQLite 数据库，并保证程序可以安全退出。

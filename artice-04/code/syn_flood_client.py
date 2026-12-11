import socket                     # 标准 TCP 建连用 SOCK_STREAM，不用 SOCK_RAW
import time                       # 统计总耗时
import threading                  # 加线程锁，保证多线程下统计计数不丢
from concurrent.futures import ThreadPoolExecutor, as_completed

# ---------- 压测参数 ----------
HOST = "192.168.164.129"        # 129 虚拟机 IP（服务端 8000 端口所在机器）
PORT = 8000                     # 你 ss -lnt 里 LISTEN 的那个端口
TIMEOUT = 2.0                   # connect 超时：队列满、SYN 被丢时，2s 就抛 socket.timeout
                                # 不设的话默认等内核 SYN 重传约 127s 才报错，像卡死
TOTAL = 2000                    # 总共发起多少次连接
WORKERS = 100                   # 并发线程数：瞬时并发越大，越容易把 accept 队列打爆

# 统计字典：ok 成功 / timeout 超时 / refused 拒绝 / other 其他错误
stats = {"ok": 0, "timeout": 0, "refused": 0, "other": 0}
lock = threading.Lock()         # 多线程同时改 stats，加锁避免计数丢失

def one_connect(i):
    """单次建连任务：真 connect()，失败会抛异常，这正是我们要的“报错”"""
    s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)  # 关键：不是 raw socket
    s.settimeout(TIMEOUT)       # 给 connect 设上限，超时抛 socket.timeout
    try:
        s.connect((HOST, PORT)) # 阻塞三次握手；服务端队列满→SYN 被丢→2s 后超时
        with lock:
            stats["ok"] += 1
        return f"[{i}] ok"
    except socket.timeout:
        # 这就是你要的 Connection timed out：
        # 129 服务端 listen queue overflowed / SYNs dropped 时客户端的表现
        with lock:
            stats["timeout"] += 1
        return f"[{i}] TIMEOUT"
    except ConnectionRefusedError:
        # 服务端没监听或内核主动回 RST，和“超时”是两回事
        with lock:
            stats["refused"] += 1
        return f"[{i}] REFUSED"
    except OSError as e:
        # 其他网络层错误（如网络不可达、资源不足等）
        with lock:
            stats["other"] += 1
        return f"[{i}] ERR {e}"
    finally:
        s.close()               # 无论成败都关 socket，避免 fd 耗尽

# ---------- 开始并发压测 ----------
t0 = time.time()

# 线程池：最多 WORKERS 个线程同时跑 one_connect
with ThreadPoolExecutor(max_workers=WORKERS) as ex:
    # 一次性提交 TOTAL 个连接任务
    futs = [ex.submit(one_connect, i) for i in range(TOTAL)]
    # 谁先完成先处理，只打印失败项，成功的不刷屏
    for f in as_completed(futs):
        r = f.result()
        if "TIMEOUT" in r or "REFUSED" in r or "ERR" in r:
            print(r)

# ---------- 汇总 ----------
print(f"elapsed={time.time()-t0:.1f}s stats={stats}")

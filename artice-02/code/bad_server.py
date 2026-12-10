#!/usr/bin/env python3
import socket
import time

server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
server.bind(('0.0.0.0', 8000))
server.listen(128)
print("Bad Server listening on port 8000... 连接不会主动close")
conn_list = []  # 保存连接引用，阻止资源回收

while True:
    conn, addr = server.accept()
    print(f"新连接来自：{addr}")
    try:
        data = conn.recv(1024)
        print(f"收到数据：{data}")
        # 模拟业务处理，不调用conn.close()
        time.sleep(1)
        conn.send(b"HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok")
        # 缺陷：缺少finally close，连接永远不会释放
        conn_list.append(conn)  # 持有引用，GC也无法回收
    except Exception as e:
        print(f"异常：{e}")

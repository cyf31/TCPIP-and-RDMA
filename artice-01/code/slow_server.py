#!/usr/bin/env python3
import socket
import time

server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
# 允许端口复用，防止端口占用报错
server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
server.bind(('0.0.0.0', 8000))
# 两条语句拆分两行，修复SyntaxError
server.listen(5)
print("Slow server listening on port 8000...")

while True:
    conn, addr = server.accept()
    print(f"Connected from {addr}")
    try:
        # 前30秒不读取数据，内核接收缓冲区填满，触发TCP零窗口
        time.sleep(30)
        data = conn.recv(1024)
        print(f"Received: {data}")
        # 返回HTTP响应
        conn.send(b"HTTP/1.1 200 OK\r\nContent-Length: 5\r\n\r\nhello")
    except Exception as e:
        print(f"Connection error: {e}")
    finally:
        conn.close()

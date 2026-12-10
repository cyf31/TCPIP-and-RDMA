#!/usr/bin/env python3
import socket
import time

server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
server.bind(('0.0.0.0', 8000))
server.listen(128)
print("Good Server：正确关闭连接")

while True:
    conn, addr = server.accept()
    try:
        data = conn.recv(1024)
        print(f"收到数据：{data}")
        time.sleep(1)
        conn.send(b"HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok")
    except Exception as e:
        print(f"异常：{e}")
    finally:
        conn.close()  # 强制关闭，CLOSE_WAIT 不堆积
        print("连接已释放")

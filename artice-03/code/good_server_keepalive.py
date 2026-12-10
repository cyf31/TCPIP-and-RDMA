import socket
import time

server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
server.bind(('0.0.0.0', 8000))
server.listen(128)
print("Server listening on port 8000...")

while True:
    conn, addr = server.accept()
    try:
        data = conn.recv(1024)
        time.sleep(0.1)  # 模拟业务处理
        conn.send(b"HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok")
    except Exception as e:
        print(f"异常：{e}")
    finally:
        conn.close()  # 服务端处理完主动close()

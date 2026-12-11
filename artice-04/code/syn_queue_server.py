#!/usr/bin/env python3
import socket
import time

server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
# backlog=10，全连接队列极小
server.bind(('0.0.0.0', 8000))
server.listen(10)
print("Server listen on 0.0.0.0:8000, backlog=10，不执行accept")

while True:
    time.sleep(1)

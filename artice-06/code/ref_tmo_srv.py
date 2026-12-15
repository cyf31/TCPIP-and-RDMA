#!/usr/bin/env python3
# -*- coding: utf-8 -*-
#
# 第 5 篇配套服务端：python3 ref_tmo_srv.py [host] [port]
#   场景 1/3: python3 ref_tmo_srv.py 0.0.0.0 8000
#   场景 2:   python3 ref_tmo_srv.py 127.0.0.1 8000   # 只有本机能连
# 场景 3 要先起服务，再加 iptables DROP 规则。
#
# 粘贴后若报 SyntaxError: invalid character，说明缩进里混进了全角空格：
#   grep -n $'[\u3000]' ref_tmo_srv.py

import sys
import socketserver
from http.server import BaseHTTPRequestHandler


class H(BaseHTTPRequestHandler):
    # 只有三次握手完成后才会走到这里。场景 1/2 里 RST 是内核发的，
    # 这个类一行都不会执行——这就是"refused 不给应用造成负载"的证据。

    def do_GET(self):
        body = b'hello from 129\n'
        self.send_response(200)
        self.send_header('Content-Type', 'text/plain; charset=utf-8')
        self.send_header('Content-Length', str(len(body)))  # 写错 curl 会一直等，像 timed out
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, fmt, *args):
        pass  # 静默，不打印访问日志


def main():
    host = sys.argv[1] if len(sys.argv) > 1 else '0.0.0.0'
    try:
        port = int(sys.argv[2]) if len(sys.argv) > 2 else 8000
    except ValueError:
        sys.stderr.write('bad port: %s\n' % sys.argv[2])
        return 2

    # 让端口在 TIME_WAIT 后能立刻重用，否则重启常报 Errno 98
    socketserver.TCPServer.allow_reuse_address = True

    try:
        srv = socketserver.TCPServer((host, port), H)
    except OSError as e:
        sys.stderr.write('cannot bind %s:%d -> %s\n' % (host, port, e))
        sys.stderr.write('hint: ss -lntp | grep %d\n' % port)
        return 1

    # 场景 2 的判据就在这行：Local Address 是 127.0.0.1 还是 0.0.0.0
    sys.stdout.write('serving on %s:%d\n' % (host, port))
    sys.stdout.flush()  # 后台运行时不 flush，日志里看不到这行

    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        srv.shutdown()
    return 0


if __name__ == '__main__':
    sys.exit(main())

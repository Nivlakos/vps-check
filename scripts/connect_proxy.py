#!/usr/bin/env python3
"""HTTP CONNECT stdio bridge to managed proxy:8088. No credentials or secrets."""
import os, select, socket, sys
host, port = sys.argv[1], int(sys.argv[2])
s = socket.create_connection(('proxy', 8088), timeout=8)
s.sendall(f'CONNECT {host}:{port} HTTP/1.1\r\nHost: {host}:{port}\r\n\r\n'.encode())
f = s.makefile('rb')
status = f.readline()
while f.readline().strip():
    pass
if b' 200 ' not in status:
    raise SystemExit(status.decode(errors='replace'))
s.settimeout(None)
while True:
    for fd in select.select([0, s], [], [])[0]:
        data = os.read(0, 65536) if fd == 0 else s.recv(65536)
        if not data:
            raise SystemExit(0)
        if fd == 0:
            s.sendall(data)
        else:
            os.write(1, data)

#!/usr/bin/env python3
"""Short direct TCP test. Requires explicit server/client args and no package install."""
import socket, sys, time
if len(sys.argv) != 4 or sys.argv[1] not in {'server','send','receive'}:
    raise SystemExit('usage: tcp-bench.py server|send|receive PUBLIC_IP PORT')
mode, addr, port = sys.argv[1], sys.argv[2], int(sys.argv[3])
chunk = bytes(65536)
def measure(conn, sending):
    conn.settimeout(12); count = 0; start = time.monotonic(); deadline = start + 10
    if sending:
        while time.monotonic() < deadline:
            conn.sendall(chunk); count += len(chunk)
        conn.shutdown(socket.SHUT_WR)
        try:
            while conn.recv(65536): pass
        except (socket.timeout, OSError): pass
    else:
        while time.monotonic() < deadline:
            try: data = conn.recv(65536)
            except socket.timeout: break
            if not data: break
            count += len(data)
    elapsed = time.monotonic() - start
    print(f'{count * 8 / elapsed / 1e6:.2f} Mbit/s, {count} bytes, {elapsed:.2f} s', flush=True)
if mode == 'server':
    listener = socket.socket(); listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    listener.bind((addr, port)); listener.listen(2)
    conn, _ = listener.accept(); direction = conn.recv(1); measure(conn, direction == b'S'); conn.close(); listener.close()
else:
    conn = socket.create_connection((addr, port), 5); conn.sendall(b'S' if mode == 'send' else b'R')
    measure(conn, mode == 'send'); conn.close()

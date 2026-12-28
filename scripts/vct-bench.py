import json, socket, sys, time, struct
MODE, IP, PORT = sys.argv[1:4]; PORT=int(PORT)
def cpu():
 p=[int(x) for x in open('/proc/stat').readline().split()[1:9]]
 return sum(p),p[3]+p[4]
def info(s):
 try:return struct.unpack_from('I',s.getsockopt(socket.IPPROTO_TCP,11,104),100)[0]
 except OSError:return None
def result(mode,n,dur,c0,c1,retrans):
 total=c1[0]-c0[0]; idle=c1[1]-c0[1]
 print(json.dumps(dict(mode=mode,bytes=n,seconds=round(dur,3),mbps=round(n*8/dur/1e6,2),cpu_percent=round(100*(total-idle)/max(total,1),2),tcp_retrans=retrans)),flush=True)
if MODE=='server':
 l=socket.socket();l.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1);l.bind((IP,PORT));l.listen(2);l.settimeout(45)
 for i in range(2):
  s,a=l.accept();s.settimeout(15);m=s.recv(1);s.sendall(b'K');t=time.monotonic();n=0;c0=cpu()
  try:
   if m==b'S':
    while time.monotonic()-t<11:
     b=s.recv(262144)
     if not b:break
     n+=len(b)
   else:
    buf=b'x'*262144
    while time.monotonic()-t<10:n+=s.send(buf)
  except (BrokenPipeError,ConnectionResetError,socket.timeout):pass
  result('server_'+m.decode(),n,time.monotonic()-t,c0,cpu(),info(s));s.close()
 l.close()
else:
 for m in ['S','R']:
  s=socket.create_connection((IP,PORT),5);s.settimeout(15);s.sendall(m.encode());assert s.recv(1)==b'K';t=time.monotonic();n=0;c0=cpu()
  try:
   if m=='S':
    buf=b'x'*262144
    while time.monotonic()-t<10:n+=s.send(buf)
   else:
    while time.monotonic()-t<11:
     b=s.recv(262144)
     if not b:break
     n+=len(b)
  except (BrokenPipeError,ConnectionResetError,socket.timeout):pass
  result('client_'+m,n,time.monotonic()-t,c0,cpu(),info(s));s.close()

#!/usr/bin/env python3
import concurrent.futures as cf, json, os, re, shlex, subprocess as sp, sys, time
from pathlib import Path
BASE=Path(__file__).resolve().parents[1];OUT=BASE/'reports'/'comparison-20261228'/'raw';OUT.mkdir(parents=True,exist_ok=True)
SSH=['ssh','-F','/dev/null','-T','-o',f'UserKnownHostsFile={BASE}/known_hosts','-o','GlobalKnownHostsFile=/dev/null','-o','StrictHostKeyChecking=yes','-o','UpdateHostKeys=no','-o','BatchMode=yes','-o','ConnectTimeout=8','-o',f'ProxyCommand=python3 {BASE}/scripts/connect_proxy.py %h %p']
F={'ssh':'100.98.244.0','pub4':'91.217.81.63','pub6':'2a0c:5d00:3001::255:206','dev':'eth0'}
B={'finland':{'ssh':'100.80.194.117','pub4':'2.27.47.99','pub6':'2a01:ecc0:1002:a00::2','dev':'ens3'},'germany':{'ssh':'100.89.19.118','pub4':'144.31.89.80','pub6':'2a01:ecc0:40:1ac4::2','dev':'ens3'},'aeza':{'ssh':'100.86.209.99','pub4':'185.221.196.20','pub6':'2a0b:4140:364a::2','dev':'enp0s3'}}
SCRIPT=(BASE/'scripts'/'vct-remote.sh').read_text();BENCH=(BASE/'scripts'/'vct-bench.py').read_text()
def ssh(h,cmd,stdin=None,timeout=25):
 p=sp.run(SSH+[f"root@{h['ssh']}",cmd],input=stdin,text=True,stdout=sp.PIPE,stderr=sp.PIPE,timeout=timeout)
 if p.returncode:raise RuntimeError(f'{h["ssh"]} exit={p.returncode} {p.stderr.strip()} {p.stdout.strip()}')
 return p.stdout.strip()
def stage(h,op,name,proto,fam,side,local,remote,port,peer='',peerport=None):
 args=[op,name,proto,str(fam),side,local,remote,h['dev'],str(port),peer,str(peerport or port)]
 return ssh(h,'bash -s -- '+' '.join(shlex.quote(x) for x in args),SCRIPT)
def upload(h,remote,local):
 p=sp.run(SSH+[f"root@{h['ssh']}",f"cat > {remote}; chmod 700 {remote}; test -s {remote}"],input=Path(local).read_bytes(),stdout=sp.PIPE,stderr=sp.PIPE,timeout=30)
 if p.returncode:raise RuntimeError(f"upload {h['ssh']} exit={p.returncode} {p.stderr.decode(errors='replace')}")
def both(fn):
 with cf.ThreadPoolExecutor(max_workers=2) as ex:
  fs=[ex.submit(fn,i) for i in [0,1]]
  out=[]
  for f in fs:
   try:out.append(f.result())
   except Exception as e:out.append({'error':str(e)})
  return out
def ping(h,ns,target,n=10):
 return ssh(h,f'ip netns exec {ns} ping -n -c {n} -i 0.3 -W 1 {target}',timeout=15)
def hs(h,side,name,proto,fam,local,remote,port):
 x=stage(h,'status',name,proto,fam,side,local,remote,port)
 return dict(raw=x,epoch=int(x.splitlines()[0].split()[-1]))
def persist(path,data):
 tmp=path.with_suffix('.tmp');tmp.write_text(json.dumps(data,ensure_ascii=False,indent=2));tmp.replace(path)
def trial(site,proto,fam,number,custom_ports=None):
 assert site in B and proto in ('wg','awg') and fam in (4,6) and 1<=number<=99
 if custom_ports is not None:assert len(custom_ports)==2 and all(1024<=p<=65535 for p in custom_ports)
 b=B[site];name=f'vc{number:02d}{proto[0]}{fam}';port=52210+number;ports=custom_ports or [port,port];pub='pub'+str(fam);loc=[F[pub],b[pub]];hosts=[F,b];sides=['F','B'];result={'site':site,'protocol':proto,'ip_version':fam,'name':name,'ports':ports,'start_utc':time.strftime('%FT%TZ',time.gmtime()),'stages':{},'status':'started'};path=OUT/f'{number:02d}-{site}-{proto}-ipv{fam}.json';persist(path,result)
 def call(i,op,peer=''):return stage(hosts[i],op,name,proto,fam,sides[i],loc[i],loc[1-i],ports[i],peer,ports[1-i])
 try:
  if proto=='awg' and site=='aeza':
   ssh(b,f'test ! -e /opt/vct-{name}; systemd-run --unit={name}-binary-clean --on-active=5min /bin/bash -c '+shlex.quote(f'rm -f /opt/vct-{name}/awg /opt/vct-{name}/daemon; rmdir /opt/vct-{name} 2>/dev/null || true'))
   ssh(b,f'mkdir -m 700 /opt/vct-{name}')
   upload(b,f'/opt/vct-{name}/awg',os.environ['VC_AWG_BIN'])
   upload(b,f'/opt/vct-{name}/daemon',os.environ['VC_AWG_DAEMON'])
   result['stages']['binary_stage']=ssh(b,f'findmnt -no OPTIONS /opt; test -x /opt/vct-{name}/awg; test -x /opt/vct-{name}/daemon; ls -l /opt/vct-{name}')
  prep=both(lambda i:call(i,'prepare'));result['stages']['prepare']=prep;persist(path,result)
  if any(isinstance(x,dict) for x in prep):raise RuntimeError('prepare failed')
  keys=[x.splitlines()[-1] for x in prep]
  if not all(re.fullmatch(r'[A-Za-z0-9+/]{43}=',k) for k in keys):raise RuntimeError('invalid public key output')
  act=both(lambda i:call(i,'activate',keys[1-i]));result['stages']['activate']=act;persist(path,result)
  if any(isinstance(x,dict) for x in act):raise RuntimeError('activation failed')
  t=time.monotonic()
  if fam==4 and site in ('aeza','germany'):
   ssh(b,f'systemd-run --unit={name}-capture --collect --property=RuntimeMaxSec=12 /usr/bin/timeout 10 /usr/bin/tcpdump -n -i {b["dev"]} -c 15 udp and port {ports[1]} and host {F["pub4"]}')
  time.sleep(5)
  p1=both(lambda i:ping(hosts[i],name,'10.77.129.'+str(2-i),10));result['stages']['ping_initial']=p1;persist(path,result)
  h1=both(lambda i:hs(hosts[i],sides[i],name,proto,fam,loc[i],loc[1-i],ports[i]));result['stages']['handshake_initial']=h1;persist(path,result)
  if any(isinstance(x,dict) and 'error' in x for x in p1+h1) or any(x['epoch']==0 for x in h1):
   result['stages']['firewall_test_rule']=ssh(b,f'{"ip6tables" if fam==6 else "iptables"} -L INPUT -n -v -x | grep {name} || true')
   if fam==4 and site in ('aeza','germany'):
    time.sleep(2)
    result['stages']['packet_capture']=ssh(b,f'journalctl -u {name}-capture.service -n 25 --no-pager -o cat')
   persist(path,result)
   raise RuntimeError('handshake or ping failed')
  time.sleep(max(0,125-(time.monotonic()-t)))
  p2=both(lambda i:ping(hosts[i],name,'10.77.129.'+str(2-i),10));result['stages']['ping_later']=p2;persist(path,result)
  h2=both(lambda i:hs(hosts[i],sides[i],name,proto,fam,loc[i],loc[1-i],ports[i]));result['stages']['handshake_later']=h2;persist(path,result)
  if any(isinstance(x,dict) and 'error' in x for x in p2+h2):raise RuntimeError('later tunnel check failed')
  result['repeat_handshake']=all(h2[i]['epoch']>h1[i]['epoch'] for i in [0,1]);persist(path,result)
  ssh(b,f'cat > /run/{name}.server.py',BENCH);ssh(F,f'cat > /run/{name}.client.py',BENCH)
  ssh(b,f'python3 -B -m py_compile /run/{name}.server.py')
  ssh(F,f'python3 -B -m py_compile /run/{name}.client.py')
  ssh(b,f'systemd-run --unit={name}-test --collect --property=RuntimeMaxSec=45 /usr/bin/timeout 42 /usr/sbin/ip netns exec {name} /usr/bin/python3 -B /run/{name}.server.py server 10.77.129.2 5309')
  time.sleep(1)
  with cf.ThreadPoolExecutor(max_workers=2) as ex:
   speed_future=ex.submit(ssh,F,f'ip netns exec {name} python3 -B /run/{name}.client.py client 10.77.129.2 5309',None,35)
   ping_future=ex.submit(ssh,F,f'ip netns exec {name} ping -n -c 20 -i 1 -W 1 10.77.129.2',None,27)
   result['stages']['tcp_client']=speed_future.result()
   try:result['stages']['ping_under_load']=ping_future.result()
   except Exception as e:result['stages']['ping_under_load']={'error':str(e)}
  persist(path,result)
  result['stages']['tcp_server']=ssh(b,f'journalctl -u {name}-test.service -n 12 --no-pager -o cat',timeout=10);persist(path,result)
  result['status']='success'
 except Exception as e:
  result['status']='failed';result['error']=str(e)
 finally:
  result['stages']['cleanup']=both(lambda i:call(i,'cleanup'))
  if proto=='awg' and site=='aeza':
   try:ssh(b,f'systemctl stop {name}-binary-clean.timer 2>/dev/null || true; rm -f /opt/vct-{name}/awg /opt/vct-{name}/daemon; rmdir /opt/vct-{name} 2>/dev/null || true')
   except Exception as e:result['stages']['binary_cleanup_error']=str(e)
  result['stages']['integrity']=both(lambda i:ssh(hosts[i],f'ip netns list; ip -{fam} route get {loc[1-i]}; iptables -S INPUT | grep {name} || true; ip6tables -S INPUT | grep {name} || true; test ! -e /run/{name}.key; test ! -e /run/netns/{name}',timeout=15))
  result['end_utc']=time.strftime('%FT%TZ',time.gmtime());persist(path,result)
 print(json.dumps({'site':site,'protocol':proto,'family':fam,'status':result['status'],'error':result.get('error'),'path':str(path)},ensure_ascii=False),flush=True)
 return result
if __name__=='__main__':
 site,proto,fam,num=sys.argv[1:5];extra=[int(x) for x in sys.argv[5:7]] if len(sys.argv)>5 else None;trial(site,proto,int(fam),int(num),extra)

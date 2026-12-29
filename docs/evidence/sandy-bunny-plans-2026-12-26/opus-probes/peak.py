import subprocess,sys,time,os
t=time.time();p=subprocess.Popen(sys.argv[2:],stdout=subprocess.DEVNULL,stderr=subprocess.PIPE,text=True);best=0
def kids(r):
    par={}
    for d in os.listdir('/proc'):
        if d.isdigit():
            try:s=open(f'/proc/{d}/stat').read().rsplit(')',1)[1].split();par[int(d)]=(int(s[1]),int(s[21])*4096)
            except Exception:pass
    tot=0
    for d in par:
        x=d
        while x in par and x!=r:x=par[x][0]
        if x==r:tot+=par[d][1]
    return tot
while p.poll() is None:best=max(best,kids(p.pid));time.sleep(.05)
u=os.times();print(f'{sys.argv[1]:52} {time.time()-t:6.1f} s  peak {best/1e6:6.0f} MB  processor {u.children_user+u.children_system:6.1f} s  exit {p.returncode}',(p.stderr.read()[-300:] if p.returncode else ''))

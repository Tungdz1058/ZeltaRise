"""Nhạc nền tự tổng hợp. python3 music.py <thư mục ra> (cần ffmpeg)."""
import numpy as np, wave, subprocess, sys, os
O=sys.argv[1]; os.makedirs(O,exist_ok=True); R=32000; rng=np.random.default_rng(11)
hz=lambda m:440*2**((m-69)/12)
def lp(x,fc):
    X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/R); return np.fft.irfft(X/(1+(f/fc)**4),len(x))
def put(b,s,x,g=1.):  # cộng vòng để lặp không bị khựng
    i=(int(s*R)+np.arange(len(x)))%len(b); np.add.at(b,i,x*g)
def saw(f,d,det=.004):
    a=np.arange(int(R*d))/R; return sum(2*((a*f*(1+k*det)+rng.random())%1)-1 for k in(-1,0,1))/3
def env(x,at,rl):
    n=len(x); e=np.ones(n); p,q=int(at*R),int(rl*R); e[:p]=np.linspace(0,1,p); e[-q:]*=np.linspace(1,0,q); return x*e
def save(n,b):
    d=int(.23*R); b=b+.28*np.roll(b,d)+.12*np.roll(b,2*d+977); b=np.tanh(b/np.abs(b).max()*1.25)*.72
    w=wave.open(f"/tmp/{n}.wav","wb"); w.setparams((1,2,R,0,"NONE","")); w.writeframes((b*32767).astype("<i2").tobytes()); w.close()
    subprocess.run(["ffmpeg","-y","-loglevel","error","-i",f"/tmp/{n}.wav","-c:a","libvorbis","-q:a","2",f"{O}/{n}.ogg"],check=True)
# yên tĩnh: menu, khu nghỉ (hợp âm thứ chậm, chuông xa)
L=48; b=np.zeros(L*R)
for i,ch in enumerate([(38,50,57,60,65),(34,46,53,57,62),(41,48,53,56,60),(36,48,52,55,58)]*2):
    for m in ch: put(b,i*6,env(lp(saw(hz(m),7),520),1.8,2.4),.24 if m>40 else .34)
for i in range(24):
    a=np.arange(int(R*2.6))/R; m=rng.choice([74,77,81,69,72]); put(b,i*2+rng.choice([0,.5,1]),(np.sin(2*np.pi*hz(m)*a)+.3*np.sin(2*np.pi*hz(m)*2.01*a))*np.exp(-a*2.2),.1)
save("calm",b)
# chiến đấu: 126 nhịp/phút, trống và bass
q=60/126; bars=16; b=np.zeros(int(bars*4*q*R)); a=np.arange(int(R*.3))/R
kick=np.sin(2*np.pi*np.cumsum(45+130*np.exp(-a*38))/R)*np.exp(-a*13); hat=np.diff(rng.standard_normal(1601))*np.exp(-np.arange(1600)/260)
sn=(lp(rng.standard_normal(len(a)),5200)+.5*np.sin(2*np.pi*185*a))*np.exp(-a*19)
root=[38,38,34,36]*4; pat=[0,0,12,0,0,10,0,7]
for k in range(bars):
    t0=k*4*q
    for s in (0,1.5,2,3.25) if k%4!=3 else (0,1.5,2,2.75,3.25): put(b,t0+s*q,kick,.95)
    for s in (1,3): put(b,t0+s*q,sn,.42)
    for s in range(8): put(b,t0+s*q/2,hat,.05+.05*(s%2))
    for s in range(8): put(b,t0+s*q/2,env(lp(saw(hz(root[k]+pat[s]),q/2*.92),700),.004,.05),.55)
    if k>=4:
        for m in (root[k]+24,root[k]+31,root[k]+36): put(b,t0,env(lp(saw(hz(m),4*q),1100),.3,.6),.11)
    if k>=8:
        for s,m in enumerate([62,None,65,62,None,69,67,65]):
            if m: put(b,t0+s*q/2,env(lp(saw(hz(m if root[k]!=36 else m-2),q*.45),2200),.005,.12),.13)
save("battle",b)

"""Bộ tổng hợp âm thanh: dao động, lọc, giọng quái, vang phòng. Không dùng mẫu thu sẵn nào."""
import numpy as np, wave, subprocess, os
from scipy.signal import butter,sosfilt,lfilter,fftconvolve
R=44100; rng=np.random.default_rng(7)
def T(d): return np.arange(int(R*d))/R
def N(n): return rng.standard_normal(n if isinstance(n,int) else len(n))
def lp(x,f,o=2): return sosfilt(butter(o,min(f,R*.45)/(R/2),output='sos'),x)
def hp(x,f,o=2): return sosfilt(butter(o,f/(R/2),'high',output='sos'),x)
def bp(x,a,b,o=2): return sosfilt(butter(o,[a/(R/2),min(b,R*.45)/(R/2)],'band',output='sos'),x)
def ph(f): return 2*np.pi*np.cumsum(f)/R
def sweep(a,f0,f1,k=6.): return np.sin(ph(f1+(f0-f1)*np.exp(-a*k)))
def ex(a,k): return np.exp(-a*k)
def env(a,at,rl):
    d=a[-1]; return np.clip(a/max(at,1e-4),0,1)*np.clip((d-a)/max(rl,1e-4),0,1)
def dist(x,g): return np.tanh(x*g)/np.tanh(g)
def saw(f,a,n=3,det=.006): return sum(2*((a*f*(1+k*det)+rng.random())%1)-1 for k in np.linspace(-1,1,n))/n
def mix(*xs):
    n=max(len(x) for x in xs); o=np.zeros(n)
    for x in xs: o[:len(x)]+=x
    return o
def at(x,s): return np.concatenate([np.zeros(int(s*R)),x])
def ir(d,bright=3500,dark=900,pre=.012,seed=1):
    r=np.random.default_rng(seed); n=int(d*R); a=np.arange(n)/R; x=r.standard_normal(n); hi=lp(x,bright); lo=lp(x,dark); e=np.exp(-a*6.9/d); y=hi*e**1.8+lo*e*1.4; y[:int(pre*R)]=0
    for t,g in((.013,.7),(.021,.5),(.034,.45),(.051,.35)): y[int(t*R)]+=g*14
    return y/np.sqrt((y**2).sum())
HALL=ir(2.6,2600,700,seed=2); ROOM=ir(.9,4200,1200,seed=3); CAVE=ir(4.6,1800,500,.03,seed=4); METAL=None
def rev(x,k=.3,h=None,tail=None):
    h=ROOM if h is None else h; y=fftconvolve(x,h); y=y[:len(x)+int((tail if tail is not None else len(h)/R)*R)]; o=np.zeros(len(y)); o[:len(x)]=x; return o+y*k*np.abs(x).max()/max(1e-6,np.abs(y).max())
def reson(x,F,B,G):
    """dãy cộng hưởng: mỗi formant là một mảng tần số theo thời gian"""
    o=np.zeros(len(x)); S=512
    for f,b,g in zip(F,B,G):
        f=np.broadcast_to(f,len(x)); z=np.zeros(2); y=np.empty(len(x))
        for i in range(0,len(x),S): r=np.exp(-np.pi*b/R); w=2*np.pi*f[min(i+S//2,len(x)-1)]/R; y[i:i+S],z=lfilter([1-r],[1,-2*r*np.cos(w),r*r],x[i:i+S],zi=z)
        o+=g*y
    return o
def voice(d,f0,F,growl=.5,rough=24,breath=.3,jit=.05,seed=0,shape=None,B=(90,120,170,240),G=(1,.7,.45,.25)):
    """giọng người chết: dây thanh rung không đều, khàn, họng hẹp"""
    global rng
    old=rng; rng=np.random.default_rng(seed+100); a=T(d); n=len(a); f=np.interp(a,np.linspace(0,d,len(f0)),f0); j=lp(N(n),9); f=f*(1+jit*j/np.abs(j).max()*2.2); p=ph(f)%(2*np.pi)/(2*np.pi); g=np.where(p<.6,np.sin(np.pi*p/.6)**2,0); g=np.diff(g,prepend=0)*30; sub=np.where((ph(f/2)%(2*np.pi))<np.pi,1,.45); am=1-growl*.5*(1+np.sin(ph(np.full(n,rough)*(1+.3*lp(N(n),6)*20))))*.9; x=g*sub*am+breath*lp(N(n),5200)*(.35+g.clip(0,1)); Fm=[np.interp(a,np.linspace(0,d,len(q)),q) for q in F]; y=reson(x,Fm,B,G); y=dist(y/np.abs(y).max(),2.6); e=env(a,.06,d*.35) if shape is None else np.interp(a,np.linspace(0,d,len(shape)),shape); rng=old; return y*e
def save(name,x,g=.85,o='.'):
    x=np.asarray(x,float); x=x-x.mean(); x=x/np.abs(x).max()*g; k=min(len(x)//4,400); x[-k:]*=np.linspace(1,0,k); x[:32]*=np.linspace(0,1,32); w=wave.open(f'{o}/{name}.wav','wb'); w.setparams((1,2,R,0,'NONE','')); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()

import numpy as np, subprocess, glob, wave
A='/home/claude/find/fps-asset-kit/sfx/'; O='/home/claude/zf2/snd/'; SR=44100; rng=np.random.default_rng(3)
def rd(f):
    b=subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout; return np.frombuffer(b,'<f4').reshape(-1,2).copy()
def shots(f,k=6):
    x=rd(f); e=np.abs(x).max(1); w=441; m=e[:len(e)//w*w].reshape(-1,w).max(1); th=m.max()*.35; r=[]; i=0
    while i<len(m) and len(r)<k:
        if m[i]>th: r.append(max(0,i*w-200)); i+=int(SR*.35/w)
        i+=1
    return x,r
def fx(x,lo,hi):
    F=np.fft.rfftfreq(len(x),1/SR); X=np.fft.rfft(x,axis=0); g=1/(1+(lo/np.maximum(F,1))**4)/(1+(F/hi)**4); return np.fft.irfft(X*g[:,None],len(x),axis=0)
def ir(T,lp):
    n=int(SR*T); t=np.arange(n)/SR; h=rng.normal(0,1,(n,2))*np.exp(-t*6.9/T)[:,None]; h=fx(h,120,lp); 
    for d,g in ((.011,.7),(.019,.55),(.031,.5),(.047,.35)): h[int(d*SR)]+=g*9
    return h/np.sqrt((h**2).sum(0))
def conv(x,h):
    n=len(x)+len(h); return np.fft.irfft(np.fft.rfft(x,n,axis=0)*np.fft.rfft(h,n,axis=0),n,axis=0)
def wr(n,x,pk=.95):
    x=x/np.abs(x).max()*pk
    with wave.open(O+n+'.wav','wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes())
def build(n,x,s,L,thump,f0,wet,T,drive,crunch):
    y=x[s:s+int(L*SR)].copy(); y/=np.abs(y).max(); t=np.arange(len(y))/SR
    y*=np.where(t<.004,1,np.exp(-(t-.004)*(2.4)))[:,None]
    sub=np.sin(2*np.pi*(f0*t+f0*1.6*.035*(1-np.exp(-t/.035))))*np.exp(-t/.11)*thump
    cr=fx(rng.normal(0,1,(len(y),2)),700,6500)*np.exp(-t/.022)[:,None]*crunch
    z=np.tanh((y*1.1+sub[:,None]+cr)*drive)/np.tanh(drive)
    r=conv(z,ir(T,4200)); r=r/np.abs(r).max()
    o=np.zeros((int((L+T*.8)*SR),2)); o[:len(z)]+=z; m=min(len(o),len(r)); o[:m]+=r[:m]*wet
    o*=np.clip((len(o)-np.arange(len(o)))/(SR*.25),0,1)[:,None]; wr(n,np.tanh(o*1.15))
P=A+'firearm_sfx/Prepared SFX Library/'
got=[]
for f in ('AK-47/C_31P','AK-47/C_29P','AK-47/C_27P'):
    x,r=shots(P+f+'.wav'); print(f,[round(a/SR,2) for a in r]); got+= [(x,a) for a in r[:2]]
for i in range(3): build(f'shot{i}',*got[min(i*2,len(got)-1)],.42,.55,62,.34,.8,2.0,.16)
x,r=shots(P+'Mossberg/N_30P.wav'); y,q=shots(P+'Model 12/K_22P.wav'); print([a/SR for a in r],[a/SR for a in q])
a=x[r[0]:r[0]+int(.9*SR)]; b=y[q[0]:q[0]+int(.9*SR)]; n=min(len(a),len(b)); mix=a[:n]/np.abs(a).max()+.8*b[:n]/np.abs(b).max()
build('shotgun',mix,0,.85,1.25,46,.55,1.5,2.6,.3)
fs=sorted(glob.glob(A+'footsteps/**/*tone*.*',recursive=True)); print(fs[:12])
k=0
for f in fs:
    if k>=8 or not f.lower().endswith(('.wav','.ogg','.mp3')): continue
    s=rd(f); s=s[:int(.5*SR)]; wr(f'step{k}',fx(s,60,5200),.8); k+=1

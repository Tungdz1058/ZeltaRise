## Tiếng súng: cắt nguyên từ bản thu thật (The Free Firearm Sound Library, CC0). Chỉ ghép hai micro cùng loại súng, không pha tiếng tạo bằng máy.
import numpy as np,subprocess,wave
P='/home/claude/find/fps-asset-kit/sfx/firearm_sfx/Prepared SFX Library/'; O='/home/claude/z3/assets/sfx/'; SR=48000
C={}
def rd(f):
    if f not in C: C[f]=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',P+f+'.wav','-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,'<f4').reshape(-1,2).copy()
    return C[f]
def cut(f,t,L):
    x=rd(f); a=int((t-.03)*SR); m=np.abs(x[a:a+int(.09*SR)]).max(1); s=a+int(np.argmax(m>.25*m.max()))-int(.0015*SR); y=x[s:s+int(L*SR)].copy(); y[:48]*=np.linspace(0,1,48)[:,None]; return y
def wr(n,x,g=3.2,pk=.97):   # g: nén nhẹ cho nghe to và dày như khi đứng cạnh, không thêm tiếng khác
    n0=int(.35*len(x)); x[-n0:]*=(np.linspace(1,0,n0)**1.5)[:,None]; x=x/np.abs(x).max(); x=np.tanh(x*g); x=x/np.abs(x).max()*pk
    with wave.open(O+n+'.wav','wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes())
near=[.61,3.25,6.02,9.15]; mid=[.74,5.17,9.11,13.56,17.93]
for i in range(5): wr(f'ak{i}',cut('AK-47/C_28P',near[i%4],1.5)*.75+cut('AK-47/C_34P',mid[i],1.5)*.9,4.5)
for i,(f,a,b) in enumerate((('Mossberg/N_30P',1.70,.43),('Mossberg/N_30P',4.96,3.46),('Model 12/K_22P',.84,.43))): wr(f'sg{i}',cut(f,a,2.2)+cut('Nova/O_21P',b,2.2)*.8,7.0)
# lên đạn bằng bơm: tiếng kéo và đẩy ốp tay trong bản thu Model 12
x=rd('Model 12/K_22P'); f=lambda a,b: x[int(a*SR):int(b*SR)]*np.minimum(1,np.minimum(np.linspace(0,12,int(b*SR)-int(a*SR)),np.linspace(12,0,int(b*SR)-int(a*SR))))[:,None]
a,b=f(3.24,3.46),f(4.17,4.46); y=np.zeros((int(.5*SR),2),'f4'); y[:len(a)]+=a*(.7/np.abs(a).max()); o=int(.17*SR); y[o:o+len(b)]+=b*(1/np.abs(b).max()); wr('pump',y,2.0,.9)
# tiểu liên và súng ngắm: cũng cắt từ bản thu thật ở trên, chỉ đổi cao độ và độ dài cho hợp cỡ đạn
from scipy.signal import butter,sosfilt
def pitch(x,k): i=np.arange(0,len(x)-1,k); j=i.astype(int); return x[j]*(1-(i-j))[:,None]+x[j+1]*(i-j)[:,None]
def hp(x,f): return sosfilt(butter(2,f/(SR/2),'high',output='sos'),x,axis=0)
def lp(x,f): return sosfilt(butter(2,f/(SR/2),'low',output='sos'),x,axis=0)
for i in range(3):
    a=pitch(cut('AK-47/C_34P',mid[i+1],1.5),1.42)[:int(.62*SR)]; b=pitch(cut('AK-47/C_28P',near[i],1.5),1.6)[:len(a)]; wr(f'mp{i}',hp(a+b*.5,190),3.0,.9)
for i in range(3):
    a=pitch(cut('AK-47/C_28P',near[i],2.2),.74); b=pitch(cut('Mossberg/N_30P',[1.70,4.96,1.70][i],2.2),.86); n=min(len(a),len(b),int(2.4*SR)); wr(f'sn{i}',a[:n]*1.0+lp(b[:n],2600)*1.1,6.5)
a,b=pitch(f(3.24,3.46),1.35),pitch(f(4.17,4.46),1.35); y=np.zeros((int(.62*SR),2),'f4'); y[:len(a)]+=a*(.8/np.abs(a).max()); o=int(.30*SR); y[o:o+len(b)]+=b*(1/np.abs(b).max()); wr('bolt',y,2.0,.85)

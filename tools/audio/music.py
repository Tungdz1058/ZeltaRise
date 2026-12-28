"""Nhạc nền kinh dị. Dùng: python3 tools/audio/music.py assets/music (cần ffmpeg). Mọi bài đều lặp khít."""
import sys; from synth import *
O=sys.argv[1]; os.makedirs(O,exist_ok=True); hz=lambda m:440*2**((m-69)/12)
class Tr:
    def __init__(s,sec): s.n=int(sec*R); s.d=sec; s.b=np.zeros((2,s.n)); s.w=np.zeros((2,s.n))   # khô và phần đưa vào vang
    def put(s,t,x,g=1.,pan=0.,send=.4):
        i=(int(t*R)+np.arange(len(x)))%s.n; l,r=np.cos((pan+1)*np.pi/4),np.sin((pan+1)*np.pi/4)
        for c,k in((0,l),(1,r)): np.add.at(s.b[c],i,x*g*k); np.add.at(s.w[c],i,x*g*k*send)
    def out(s,name,wet=.8,h=(ir(5.2,1900,520,.02,seed=8),ir(5.2,1900,520,.02,seed=9)),drive=1.3,g=.8,ref=None):
        o=np.zeros_like(s.b)
        for c in(0,1): k=np.zeros(s.n); q=h[c]; np.add.at(k,np.arange(len(q))%s.n,q); o[c]=s.b[c]+wet*np.fft.irfft(np.fft.rfft(s.w[c])*np.fft.rfft(k),s.n)*2.4   # vang vòng nên lặp không hở
        o=np.array([hp(np.concatenate([x[-R:],x]),26)[R:] for x in o]); m=ref or np.quantile(np.abs(o),.9995); o=np.tanh(o/m*drive)/np.tanh(drive)*g; p=f'/tmp/{name}.wav'; w=wave.open(p,'wb'); w.setparams((2,2,R,0,'NONE','')); w.writeframes((o.T*32767).astype('<i2').tobytes()); w.close(); subprocess.run(['ffmpeg','-y','-loglevel','error','-i',p,'-c:a','libvorbis','-q:a','3',f'{O}/{name}.ogg'],check=True); print(name,round(s.d,1),'s rms',round(float(np.sqrt((o**2).mean())),3)); return m
def drone(f,d,seed=0,bright=260,lfo=.07): a=T(d); x=saw(f,a,5,.004)+.8*np.sin(2*np.pi*f*a)+.5*saw(f*2.003,a,3,.005); y=lp(x,bright); return y*(.7+.3*np.sin(2*np.pi*lfo*a+seed))*env(a,d*.25,d*.3)
def choir(f,d,vow=0,g=1.):
    a=T(d); vb=1+.006*np.sin(2*np.pi*4.7*a+rng.random()*6)*np.clip(a/1.2,0,1); x=sum(2*((np.cumsum(f*(1+k)*vb)/R+rng.random())%1)-1 for k in(-.007,-.002,.004,.009))/4+.10*N(a); F,B=[((620,1000,2500,3300),(110,130,200,260)),((360,760,2400,3200),(90,110,200,260)),((420,1700,2500,3400),(90,140,220,280))][vow]; y=reson(x,F,B,(1,.55,.22,.12)); return y/np.abs(y).max()*env(a,d*.35,d*.4)*g
def strings(f,d,at_=.02,rl=.08,br=2600,trem=0): a=T(d); vb=1+.005*np.sin(2*np.pi*5.8*a); x=sum(2*((np.cumsum(f*(1+k)*vb)/R+rng.random())%1)-1 for k in(-.006,0,.007))/3; y=hp(lp(x,br),180)+.12*bp(N(a),1800,5200); return y*env(a,at_,rl)*(1 if not trem else .55+.45*np.sin(2*np.pi*trem*a))
def bowed(f,d): a=T(d); x=np.sign(np.sin(ph(f*(1+.012*lp(N(a),6)*20))))*(.6+.4*lp(N(a),30)*8); return bp(x,f*1.5,f*9)*env(a,d*.5,d*.4)
def piano(f,d=3.5): a=T(d); return sum(np.sin(2*np.pi*f*k*(1+.0006*k*k)*a+k)*ex(a,1.1+k*.75)/k**1.25 for k in range(1,9))*(1-ex(a,300))+.06*lp(N(a),900)*ex(a,40)
def musicbox(f): a=T(2.2); return (np.sin(2*np.pi*f*a)+.35*np.sin(2*np.pi*f*3.01*a)*ex(a,4)+.2*np.sin(2*np.pi*f*5.9*a)*ex(a,9))*ex(a,2.4)
def taiko(f=58,k=6.,g=1.): a=T(.9); return dist(sweep(a,f*2.4,f,22)*ex(a,k)*1.3+lp(N(a),420)*ex(a,16)*1.1+hp(N(a),1200)*ex(a,90)*.25,1.8)*g
def anvil(): a=T(1.); return sum(np.sin(2*np.pi*f*a+f)*ex(a,k)*g for f,k,g in((417,7,1),(631,9,.8),(1087,12,.6),(1733,18,.45),(2911,26,.3)))+hp(N(a),2500)*ex(a,70)*.7
def snare(): a=T(.4); return dist(bp(N(a),900,6000)*ex(a,15)+sweep(a,260,140,30)*ex(a,18)*.9,2)
def hat(k=60): a=T(.09); return hp(N(a),6500)*ex(a,k)
def braam(f,d): a=T(d); x=sum(saw(f*m,a,5,.008)*q for m,q in((1,1),(1.5,.5),(2,.7),(3,.3))); hi,lo=lp(x,1500),lp(x,360); k=np.interp(a,[0,.1,d*.45,d],[0,1,.4,0]); return dist((lo*(1-k*.6)+hi*k*.7)*env(a,.05,d*.55),3)
def riser(d): a=T(d); return (bp(N(a),700,5200)*.5+np.sin(ph(np.linspace(110,440,len(a))**1.0))*.3)*np.linspace(0,1,len(a))**2.6*env(a,.01,.03)
def whisper(d,s): a=T(d); r=np.random.default_rng(s); sy=np.clip(lp(r.standard_normal(len(a)),5)*30,0,1); return bp(r.standard_normal(len(a)),1400,6200)*sy*env(a,.5,.8)
def wind(tr,g): 
    a=T(tr.d); 
    for c in(0,1): r=np.random.default_rng(20+c); x=r.standard_normal(tr.n); X=np.fft.rfft(x); f=np.fft.rfftfreq(tr.n,1/R); y=np.fft.irfft(X*np.exp(-((np.log(f+1)-np.log(300))/.7)**2),tr.n); y/=np.abs(y).max(); m=.6+.4*np.sin(2*np.pi*a*round(tr.d/16)/tr.d+c*2); tr.b[c]+=y*m*g
# ---------- menu: u ám, đàn piano lạc tông, tiếng thở của nhà máy ----------
def menu():
    t=Tr(80); wind(t,.35)
    for i,(r,ch) in enumerate(((26,(50,53,57)),(26,(50,53,58)),(22,(46,53,57)),(25,(49,52,57)),(26,(50,53,57)),(24,(48,51,56)),(22,(46,50,53)),(25,(49,55,58)))):
        s=i*10; t.put(s,drone(hz(r),13,i,240),.85,0,.25); t.put(s,drone(hz(r+12),13,i+2,320),.35,.2,.3)
        for j,m in enumerate(ch): t.put(s+1,choir(hz(m),10.5,i%2,.30),.7,(j-1)*.6,.9)
        if i%2: t.put(s+4,bowed(hz(74+i%3),6),.10,-.7 if i%4==1 else .7,1.)
    mel=[(0,74),(1.5,77),(3,76),(6,69),(10,74),(11.5,77),(13,80),(16,73),(20,70),(21.5,74),(23,72),(26,65),(30,69),(31.5,73),(33,76),(35,75)]
    for k in(0,40):
        for i,(s,m) in enumerate(mel): t.put(k+s+rng.uniform(0,.05),piano(hz(m)*(1+rng.uniform(-.004,.004)),4.5),.30 if k==0 else .22,.25,1.); (i%4==0) and t.put(k+s,piano(hz(m-24)),.32,-.2,.8)
    for s,g in((8,.5),(27,.4),(48,.55),(69,.45)): t.put(s,anvil()*.6,g*.35,rng.uniform(-.8,.8),1.4)
    for s in(18,38,58,78): t.put(s,taiko(40,3.5),.7,0,1.)
    t.put(33,whisper(5,1),.10,-.8,1.); t.put(64,whisper(6,2),.10,.8,1.); t.out('menu',.9,g=.72)
# ---------- phòng nghỉ: hộp nhạc cũ trên nền trống trải ----------
def calm():
    t=Tr(64); wind(t,.22)
    for i,(r,ch) in enumerate(((33,(57,60,64)),(29,(53,57,60)),(31,(55,58,62)),(28,(52,56,59)))*2):
        s=i*8; t.put(s,drone(hz(r),11,i,300),.55,0,.3); [t.put(s+.5,choir(hz(m),9,1,.25),.5,(j-1)*.5,.9) for j,m in enumerate(ch)]
    tune=[(0,81),(1,84),(2,83),(4,76),(6,79),(8,77),(9,81),(10,79),(12,72),(16,74),(17,77),(18,76),(20,70),(24,71),(25,76),(26,80),(28,79)]
    for k in(0,32):
        for s,m in tune: t.put(k+s+rng.uniform(-.02,.04),musicbox(hz(m)*(1+rng.uniform(-.006,.006))),.17,rng.uniform(-.4,.4),.9)
    for s in(15,37,53): t.put(s,anvil()*.5,.14,rng.uniform(-.9,.9),1.5)
    t.out('calm',.9,g=.62)
# ---------- trận đánh: ba lớp cùng nhịp, game tăng giảm từng lớp theo độ đông của đàn ----------
BPM=108; q=60/BPM; BARS=32; ROOT=[26,26,27,26,26,24,22,25]*4
def lay_a():
    t=Tr(BARS*4*q); wind(t,.18)
    for k in range(BARS):
        s=k*4*q; r=ROOT[k]
        if k%2==0: t.put(s,drone(hz(r),8.6*q,k,230,.2),.75,0,.2); t.put(s,strings(hz(r+36),8*q,2*q,2*q,1800,9),.05,.5,.8); t.put(s,strings(hz(r+37),8*q,2.5*q,2*q,1800,8),.045,-.5,.8)
        for b,g in((0,1.),(.42,.7),(2,.9),(2.42,.6)): t.put(s+b*q,sweep(T(.3),74,36,15)*ex(T(.3),13),.75*g,0,.1)
        for b in range(8): t.put(s+b*q/2,hat(110),.035+.03*(b%2),.4*(-1)**b,.3)
        if k%4==3: t.put(s+3*q,anvil(),.12,.6,1.3)
        if k%8==5: t.put(s,bowed(hz(r+48),7*q),.10,-.6,1.)
    return t
def lay_b():
    t=Tr(BARS*4*q); pat=[0,0,12,0,1,0,12,1]
    for k in range(BARS):
        s=k*4*q; r=ROOT[k]
        for i,p in enumerate(pat): x=dist(lp(saw(hz(r+12+p),T(q/2*.94),3,.01),620)*env(T(q/2*.94),.004,.05),3.2); t.put(s+i*q/2,x,.32,0,.12)
        for b,f,g in((0,58,1.),(.75,58,.6),(1.5,64,.75),(2,58,.95),(2.75,64,.65),(3.5,70,.8)): t.put(s+b*q,taiko(f),.62*g,(f-62)*.04,.45)
        for b in(1,3): t.put(s+b*q,snare(),.30,.1,.5)
        if k%4==3: [t.put(s+(2+i*.25)*q,taiko(60+i*3,8),.35+i*.05,(-1)**i*.5,.5) for i in range(8)]
        for b in(0,2.5): t.put(s+b*q,anvil(),.09,-.5,.6)
        if k%8==0: t.put(s,braam(hz(r+12),5*q),.42,0,.7)
    return t
def lay_c():
    t=Tr(BARS*4*q)
    for k in range(BARS):
        s=k*4*q; r=ROOT[k]; top=[r+48,r+49,r+48,r+54][k%4]
        for i in range(16): m=top+(0,1,0,3,0,1,6,1)[i%8]; t.put(s+i*q/4,strings(hz(m),q/4*.86,.006,.03,4200),.13 if i%4 else .20,.5,.5); t.put(s+i*q/4,strings(hz(m-12),q/4*.86,.006,.03,3000),.10,-.5,.5)
        if k%4==0: t.put(s,braam(hz(r+24),7*q),.42,0,.9); [t.put(s,strings(hz(r+60+j),1.2*q,.004,.5,6000),.10,(j-1)*.7,1.) for j in(0,1,2)]
        if k%4==3: t.put(s+q,riser(3*q),.34,0,.6)
        for b in(0,1,2,3): t.put(s+b*q,taiko(76,11),.28,.6 if b%2 else -.6,.4)
        if k%2==1: [t.put(s,choir(hz(r+36+j),4.2*q,0,.5),.34,(j-3)*.2,.9) for j in(0,1,6)]
    return t
# ---------- Boss ----------
def boss():
    B=92; q=60/B; t=Tr(32*4*q); R0=[21,21,22,21,21,24,22,20]*4; wind(t,.12)
    for k in range(32):
        s=k*4*q; r=R0[k]; big=k>=8
        t.put(s,drone(hz(r+5),5.2*q,k,240,.1),.6,0,.2)
        for b,f,g in((0,46,1.1),(.5,52,.6),(1.5,46,.9),(2.25,52,.6),(2.5,46,.8),(3.25,58,.7)): t.put(s+b*q,taiko(f,4.6),.75*g,0,.55)
        for b in(1,3): t.put(s+b*q,anvil(),.17,.35,.7); t.put(s+b*q,snare(),.26,-.2,.6)
        for i,p in enumerate((0,0,0,1,0,0,6,5)): x=dist(lp(saw(hz(r+17+p),T(q/2*.9),3,.012),760)*env(T(q/2*.9),.004,.05),4); t.put(s+i*q/2,x,.34,0,.15)
        if k%2==0: t.put(s,braam(hz(r+17),6*q),.5,0,.8)
        if big: [t.put(s,choir(hz(r+m),4.6*q,0 if k%4<2 else 1,.6),.42,p,.9) for m,p in((41,-.6),(44,.6),(47,0),(53,.3))]
        if big and k%4>=2: [t.put(s+i*q/4,strings(hz(r+65+(0,1,3,1)[i%4]),q/4*.85,.006,.03,4200),.13,.5*(-1)**i,.5) for i in range(16)]
        if k%8==7: t.put(s+q,riser(3*q),.36,0,.6)
    t.out('boss',.75,drive=1.4,g=.70)
# ---------- tiếng nền ----------
def amb1():
    t=Tr(48); a=T(48); wind(t,.5); f=round(48*49.5)/48; hum=(np.sin(2*np.pi*f*a)+.5*np.sin(2*np.pi*2*f*a)+.25*np.sin(2*np.pi*3*f*a))*(.8+.2*np.sin(2*np.pi*a*6/48)); t.b+=hum*.16
    for s in np.arange(0,48,1.6): t.put(s,lp(N(T(.8)),500)*np.sin(np.pi*T(.8)/.8)**2,.10,-.5,.4)
    for i,s in enumerate((5,13.5,22,31,39.5)): x=sum(np.sin(2*np.pi*f_*T(1.6)*(1+.02*np.sin(2*np.pi*.7*T(1.6))))*ex(T(1.6),1.8+j) for j,f_ in enumerate((93+i*11,151+i*9,263))); t.put(s,x,.10,rng.uniform(-.9,.9),1.6)
    t.out('amb1',1.,drive=.8,g=.5)
def amb2():
    t=Tr(48); wind(t,.42)
    for s in np.sort(rng.random(70)*48): fr=rng.uniform(500,1500); d=.05; t.put(s,np.sin(ph(np.linspace(fr,fr*1.9,int(R*d))))*ex(T(d),55)[:int(R*d)],rng.uniform(.04,.14),rng.uniform(-1,1),1.2)
    for s in np.sort(rng.random(26)*48): fr=rng.uniform(80,170); d=.13; t.put(s,np.sin(ph(np.linspace(fr,fr*2.2,int(R*d))))*ex(T(d),22)[:int(R*d)],rng.uniform(.10,.24),rng.uniform(-.8,.8),.6)
    a=T(48)
    for c,(f,g) in enumerate(((3900,.010),(4350,.008))): t.b[c]+=np.sin(2*np.pi*f*a)*np.clip(np.sin(2*np.pi*a*round(48*17)/48),0,1)*np.clip(np.sin(2*np.pi*a*(4+c)/48),0,1)*g*3
    for i,s in enumerate((7,19,30,42)): t.put(s,voice(.7,[70,58],([300,260],[620,540],[1700,1600]),.95,24,.2,.05,80+i),.12,(-1)**i*.8,1.3)
    t.out('amb2',1.,drive=.8,g=.5)
if __name__=='__main__' and len(sys.argv)>2: boss()
elif __name__=='__main__':
    menu(); calm(); A,B_,C=lay_a(),lay_b(),lay_c(); A.out('battle_a',.75,g=.62); B_.out('battle_b',.6,drive=1.6,g=.72); C.out('battle_c',.7,drive=1.5,g=.66); boss(); amb1(); amb2()

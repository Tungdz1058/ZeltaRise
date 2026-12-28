import numpy as np, wave, sys, os
O=sys.argv[1]; os.makedirs(O,exist_ok=True); R=22050; rng=np.random.default_rng(3)
def t(d): return np.arange(int(R*d))/R
def lp(x,k): return np.convolve(x,np.ones(k)/k,"same")
def sv(n,x,g=.8):
    x=x/np.abs(x).max()*g; e=min(len(x),100); x[-e:]*=np.linspace(1,0,e)
    w=wave.open(f"{O}/{n}.wav","wb"); w.setparams((1,2,R,0,"NONE","")); w.writeframes((x*32767).astype("<i2").tobytes()); w.close()
N=lambda a:rng.standard_normal(len(a))
def sw(a,f0,f1): return np.sin(2*np.pi*np.cumsum(np.linspace(f0,f1,len(a)))/R)
a=t(.22); sv("shot",lp(N(a),2)*np.exp(-a*32)+.9*sw(a,190,45)*np.exp(-a*22),.7)
a=t(.09); sv("hit",lp(N(a),6)*np.exp(-a*55)+.5*sw(a,240,90)*np.exp(-a*45),.6)
a=t(.3); sv("kill",lp(N(a),12)*np.exp(-a*16)+.6*sw(a,150,40)*np.exp(-a*12),.7)
a=t(.25); x=np.zeros(len(a)); 
for p in (0,.14): i=int(p*R); m=len(a)-i; x[i:]+=N(a)[:m]*np.exp(-a[:m]*90)+.4*np.sin(2*np.pi*1500*a[:m])*np.exp(-a[:m]*70)
sv("reload",x,.4)
a=t(.05); sv("empty",np.sin(2*np.pi*1800*a)*np.exp(-a*110),.35)
a=t(.28); sv("roll",lp(N(a),9)*np.sin(np.pi*a/.28)**2,.35)
a=t(.35); sv("hurt",sw(a,330,120)*np.exp(-a*9)+.5*lp(N(a),4)*np.exp(-a*20),.6)
a=t(.9); sv("down",sw(a,300,60)*np.exp(-a*3)+.4*sw(a,150,30)*np.exp(-a*3),.6)
def notes(f,d,k=9):
    x=np.zeros(int(R*(d*len(f)+.4)))
    for i,q in enumerate(f):
        a=t(.4); s=int(R*d*i); x[s:s+len(a)]+=(np.sin(2*np.pi*q*a)+.3*np.sin(4*np.pi*q*a))*np.exp(-a*k)
    return x
sv("pickup",notes([660,990],.07,14),.4); sv("revive",notes([440,554,659,880],.09),.5)
sv("round",notes([110,110,165],.22,5),.6); sv("clear",notes([392,494,587,784],.13,6),.5); sv("lose",notes([220,196,165,110],.25,4),.6)
for i in range(3):
    a=t(.8); f=rng.uniform(65,95); v=np.sign(np.sin(2*np.pi*(f*a+3*np.sin(2*np.pi*rng.uniform(2,4)*a))))
    sv(f"groan{i}",lp(v+.4*N(a),14)*np.sin(np.pi*a/.8),.5)
# 0.2: kỹ năng và thiết bị
a=t(.7); sv("boom",lp(N(a),16)*np.exp(-a*6)*1.4+sw(a,120,28)*np.exp(-a*5),.85)
a=t(.35); sv("barrier",lp(N(a),4)*np.exp(-a*25)+.7*sw(a,420,160)*np.exp(-a*14)+.3*np.sin(2*np.pi*900*a)*np.exp(-a*18),.6)
a=t(.25); sv("clang",(np.sin(2*np.pi*620*a)+.6*np.sin(2*np.pi*1410*a))*np.exp(-a*26)+.4*N(a)*np.exp(-a*80),.45)
a=t(.4); sv("zap",np.sign(np.sin(2*np.pi*(90*a)))*lp(N(a),2)*np.exp(-a*9)+.4*sw(a,1800,300)*np.exp(-a*12),.5)
a=t(.16); sv("beep",np.sin(2*np.pi*1250*a)*np.minimum(1,(.16-a)*30),.35)
a=t(.9); sv("rage",np.tanh(3*sw(a,70,190))*np.minimum(1,a*8)*np.exp(-a*1.8)+.4*lp(N(a),8)*np.exp(-a*3),.6)
a=t(.5); sv("dash",lp(N(a),5)*np.sin(np.pi*a/.5)**2+.3*sw(a,300,900)*np.sin(np.pi*a/.5),.45)
sv("ready",notes([784,1175],.06,16),.3); sv("reflex",notes([1319,1760],.05,18),.35)
a=t(.6); sv("fuse",sw(a,300,1100)*(np.sin(2*np.pi*14*a)>0)*.7+.3*lp(N(a),3),.4)
# 0.3: máy phát điện, Phoenix Core
a=t(1.3); x=notes([523,659,784,1047,1319],.1,5); y=np.zeros(max(len(a),len(x))); y[:len(x)]+=x; y[:len(a)]+=.7*sw(a,140,620)*np.sin(np.pi*a/1.3); sv("phoenix",y,.6)
a=t(.5); sv("alarm",np.sign(np.sin(2*np.pi*np.where(a<.25,740,560)*a))*.5*np.minimum(1,(.5-a)*12),.28)
a=t(.13); sv("repair",(np.sin(2*np.pi*980*a)+.5*np.sin(2*np.pi*2300*a))*np.exp(-a*40)+.3*N(a)*np.exp(-a*90),.3)
a=t(1.4); sv("sweep",sw(a,80,1500)*np.exp(-a*1.5)*.8+lp(N(a),6)*np.exp(-a*3)*1.2,.7)
a=t(1.5); sv("genlost",sw(a,420,24)*np.exp(-a*1.2)+lp(N(a),20)*np.exp(-a*2.5)*1.3,.7)
sv("saved",notes([880,1109],.05,20),.2)
# 0.4: Boss, xưởng, lựu đạn
a=t(1.5); f=np.linspace(95,58,len(a))+12*np.sin(2*np.pi*7*a); sv("roar",np.tanh(3*np.sin(2*np.pi*np.cumsum(f)/R)+1.5*lp(N(a),10))*np.minimum(1,a*9)*np.exp(-a*1.3),.8)
a=t(.7); sv("slam",sw(a,95,22)*np.exp(-a*5)+lp(N(a),24)*np.exp(-a*7)*1.5,.85)
a=t(1.0); sv("break",lp(N(a),3)*np.exp(-a*9)+.8*sum(np.sin(2*np.pi*q*a) for q in(410,877,1330))*np.exp(-a*7)+sw(a,160,40)*np.exp(-a*5),.75)
a=t(.9); sv("rush",lp(N(a),8)*np.minimum(1,a*3)*np.exp(-a*.8)+.6*sw(a,60,130),.5)
a=t(.12); sv("tink",(np.sin(2*np.pi*2100*a)+.6*np.sin(2*np.pi*3300*a))*np.exp(-a*45),.28)
sv("buy",notes([1175,1568],.06,14),.35); sv("vote",notes([740],.05,16),.3); sv("upgrade",notes([523,659,784,1047],.08,8),.45)
a=t(.3); sv("throw",lp(N(a),6)*np.sin(np.pi*a/.3)**2,.3)
# 0.5: thang máy, bật nguồn
a=t(2.2); sv("lift",lp(N(a),30)*np.minimum(1,a*3)*np.exp(-a*.5)*1.2+.5*sw(a,48,74)*np.minimum(1,a*4)+.35*np.sin(2*np.pi*880*a)*np.exp(-a*7),.5)
a=t(.8); sv("power",sw(a,60,240)*np.exp(-a*2)*.7+.5*np.sign(np.sin(2*np.pi*100*a))*np.exp(-a*5)+N(a)*np.exp(-a*60),.5)
# 0.6: còi, axit, máy dập, giọng MC, báo sai
a=t(2.4); sv("siren",np.tanh(2.2*np.sin(2*np.pi*np.cumsum(520+230*np.sin(2*np.pi*.85*a-1.5))/R))*np.minimum(1,a*6)*np.minimum(1,(2.4-a)*2),.5)
a=t(.35); sv("spit",lp(N(a),7)*np.exp(-a*14)+.6*sw(a,520,130)*np.exp(-a*12),.5)
a=t(.6); sv("stamp",sw(a,130,30)*np.exp(-a*9)+lp(N(a),5)*np.exp(-a*26)+.4*np.sin(2*np.pi*310*a)*np.exp(-a*11),.75)
a=t(.05); sv("blip",np.sign(np.sin(2*np.pi*250*a))*np.exp(-a*40)*.6+np.sin(2*np.pi*500*a)*np.exp(-a*50),.32)
a=t(.4); sv("wrong",np.sign(np.sin(2*np.pi*np.where(a<.16,185,139)*a))*.6*np.minimum(1,(.4-a)*9),.35)
# 0.9: tiếng ba khẩu súng mới, bẫy gai, lên đạn
a=t(.42); sv("shotgun",lp(N(a),4)*np.exp(-a*13)*1.3+1.1*sw(a,130,32)*np.exp(-a*11),.85)
a=t(.12); sv("smg",lp(N(a),2)*np.exp(-a*52)+.6*sw(a,260,80)*np.exp(-a*38),.55)
a=t(.6); sv("sniper",lp(N(a),2)*np.exp(-a*20)+.9*sw(a,260,35)*np.exp(-a*12)+.35*lp(N(a),14)*np.exp(-a*6),.85)
a=t(.16); sv("spike",(np.sin(2*np.pi*1900*a)+.6*np.sin(2*np.pi*3100*a))*np.exp(-a*36)+.7*lp(N(a),4)*np.exp(-a*40),.4)
a=t(.16); sv("swap",.8*N(a)*np.exp(-a*120)+.5*np.sin(2*np.pi*900*a)*np.exp(-a*60)+.4*np.roll(N(a)*np.exp(-a*120),int(.08*R)),.35)
# 1.1.1: hơi thở trong bóng tối, lúc Boss xuất hiện
a=t(1.9); e=np.sin(np.pi*np.clip(a/.8,0,1))**2+.8*np.sin(np.pi*np.clip((a-.95)/.95,0,1))**2
sv("breath",(lp(N(a),18)*1.6+.25*sw(a,70,46)*lp(np.abs(N(a)),300)*2)*e,.75)
# 1.2: khí xì, lửa cháy, bùn sủi, nước bắn, ho, nước dâng, tiếng rè của trụ điện, súng phun lửa, tiếng gõ dưới sàn
a=t(1.1); n=N(a); sv("hiss",(n-lp(n,5))*np.minimum(1,a*14)*np.minimum(1,(1.1-a)*2.2),.4)
a=t(1.2); sv("burn",(lp(N(a),20)*2+lp(N(a),4)*(rng.random(len(a))>.996).astype(float)*30)*np.minimum(1,a*9)*np.minimum(1,(1.2-a)*2),.45)
a=t(.6); x=np.zeros(len(a))
for i,f in enumerate((180,240,150,290,210,330)): s=int(i*.085*R); m=a[:len(a)-s]; x[s:]+=np.sin(2*np.pi*(f+900*m)*m)*np.exp(-m*34)
sv("bubble",x,.45)
a=t(.5); sv("splash",lp(N(a),3)*np.exp(-a*9)+.8*lp(N(a),16)*np.exp(-a*6)+.4*sw(a,160,60)*np.exp(-a*12),.6)
a=t(.42); e=np.exp(-a*20)+.8*np.where(a>.17,np.exp(-(a-.17)*22),0); sv("cough",(lp(N(a),7)*1.2+.5*np.sign(np.sin(2*np.pi*140*a)))*e,.4)
a=t(2.2); sv("wave",lp(N(a),26)*np.sin(np.pi*a/2.2)**1.5+.35*lp(N(a),6)*np.sin(np.pi*a/2.2)**3,.6)
a=t(1.1); sv("hum",(np.sin(2*np.pi*110*a)+.5*np.sign(np.sin(2*np.pi*55*a))*.6+.4*np.sin(2*np.pi*331*a))*(.7+.3*np.sin(2*np.pi*9*a))*np.sin(np.pi*a/1.1)**.6,.4)
a=t(.2); sv("flame",lp(N(a),7)*np.sin(np.pi*a/.2)**.7+.3*lp(N(a),30)*2*np.sin(np.pi*a/.2),.45)
a=t(.5); sv("knock",(sw(a,210,90)+.5*np.sin(2*np.pi*620*a))*np.exp(-a*17)+.4*lp(N(a),10)*np.exp(-a*40),.8)

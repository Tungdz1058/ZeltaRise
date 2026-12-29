"""Tiếng động của game. Dùng: python3 tools/audio/sfx.py assets/sfx"""
import sys; from synth import *
O=sys.argv[1]; os.makedirs(O,exist_ok=True); REAL=set('shot shotgun smg sniper reload empty hurt down cough siren alarm roar rage screech snarl gurgle groan3 groan4 groan5 breath fuse boom slam clang splash drip burn kill hit far0 far1 far2 far3 far4 far5'.split())   # các tiếng này lấy từ bản thu thật, xem real.py
S=lambda n,x,g=.8:n in REAL or save(n,x,g,O)
def crack(d,k,f=9000): a=T(d); return hp(N(a),900)*ex(a,k)
def thump(d,f0,f1,k,s=14): a=T(d); return sweep(a,f0,f1,s)*ex(a,k)
def gun(cr,bo,f0,f1,kb,tail,k,g=2.2,low=0.): x=mix(crack(.10,cr)*1.0,lp(N(T(.22)),2400)*ex(T(.22),bo)*.9,thump(.35,f0,f1,kb)*1.3,low*lp(N(T(.6)),420)*ex(T(.6),7)*2.2); x=dist(x/np.abs(x).max(),g); return rev(x,k,HALL,tail)
# súng: nặng, có tiếng vang của nhà xưởng
S('shot',gun(70,26,210,46,19,.7,.42),.72); S('shotgun',mix(gun(34,13,150,34,10,1.2,.60,3.2,1.),at(mix(crack(.05,90)*.18,thump(.07,900,500,60)*.16),.34),at(mix(crack(.05,90)*.2,thump(.07,700,300,60)*.16),.46)),.92); S('smg',gun(95,44,260,80,34,.4,.32,2.),.6); S('sniper',mix(gun(26,14,230,30,9,1.9,.75,3.4,1.2)),.95)
a=T(.24); S('flame',(lp(N(a),900)*1.6+bp(N(a),900,3600)*.5)*np.sin(np.pi*a/.24)**.6,.5)
def tick(f,k=90,d=.05): a=T(d); return (np.sin(2*np.pi*f*a)+.6*np.sin(2*np.pi*f*2.76*a)+.4*np.sin(2*np.pi*f*5.4*a))*ex(a,k)+.5*hp(N(a),2500)*ex(a,k*1.6)
S('reload',rev(mix(tick(900,60)*.8,at(tick(420,40,.09),.13),at(mix(tick(1500,80),thump(.05,300,150,60)),.27),at(tick(1100,70)*1.1,.36)),.22),.5); S('empty',tick(1700,120),.35); S('swap',rev(mix(tick(700,60),at(tick(1200,80)*.8,.09)),.2),.4)
S('tick',tick(1300,190,.03),.4)
# trúng đạn, xé thịt
def flesh(d,k,f=1600): a=T(d); return lp(N(a),f)*ex(a,k)*(1+.8*lp(N(a),60)*8)+.7*sweep(a,170,55,20)*ex(a,k*.9)
S('hit',mix(flesh(.13,38),at(bp(N(T(.08)),1200,3400)*ex(T(.08),50)*.4,.01)),.62)
x=mix(flesh(.4,11,1300)*1.2,at(flesh(.22,18,2200)*.7,.05)); a=T(.3)
for i in range(7): x=mix(x,at(sweep(T(.05),rng.uniform(300,900),rng.uniform(120,260),40)*ex(T(.05),50)*.5,.05+rng.random()*.25))
S('kill',rev(x,.22),.75)
a=T(.3); S('roll',lp(N(a),900)*np.sin(np.pi*a/.3)**2*(1+.6*np.sin(2*np.pi*13*a)),.4)
S('hurt',mix(voice(.42,[190,240,150],([650,720,560],[1150,1200,1000],[2500,2500,2400]),.2,30,.35,.03,3),flesh(.15,30)*.6),.7)
S('down',rev(mix(voice(1.1,[170,150,80],([600,520,400],[1050,950,800],[2400,2300,2200]),.35,26,.5,.05,4),at(thump(.5,120,34,8),.55),at(flesh(.3,16),.55)),.35,HALL,.8),.75)
# giọng quái: sáu giọng chung và giọng riêng từng loại
VO=[([78,92,70],([520,640,460],[950,1120,860],[2300,2500,2200])),([64,58,74,60],([430,520,620,440],[800,900,1100,820],[2100,2200,2300,2100])),([105,120,88],([700,760,560],[1200,1300,980],[2600,2700,2400])),([58,66,52],([360,480,400],[700,980,760],[2000,2200,2000])),([92,84,110,76],([560,700,650,480],[1000,1250,1100,900],[2400,2500,2500,2300])),([70,100,64],([480,740,430],[1500,1250,900],[2500,2600,2200]))]
for i,(f,F) in enumerate(VO): S(f'groan{i}',rev(voice(1.15+.12*(i%3),f,F,.75,21+i*3,.55,.09,10+i),.30,HALL,.7),.6)
S('screech',rev(mix(voice(.75,[260,620,540,300],([800,1100,1000,700],[1700,2200,2000,1500],[3000,3500,3400,2800]),.55,46,.7,.08,30),hp(N(T(.75)),2600)*env(T(.75),.04,.5)*.10),.4,HALL,1.),.62)
S('snarl',rev(voice(.6,[70,130,85],([420,820,600],[1300,1700,1200],[2600,2900,2500]),.9,38,.8,.12,31),.25),.65)
x=voice(.9,[60,72,50],([320,420,300],[640,760,600],[1900,2000,1800]),.85,15,.6,.14,32); 
for i in range(16): x=mix(x,at(sweep(T(.06),rng.uniform(160,340),rng.uniform(360,700),-12+0*i if False else 20)*ex(T(.06),42)*.35,rng.random()*.8))
S('gurgle',rev(x,.25),.6)
a=T(.7); c=np.zeros(len(a))
for i in range(26): s=int((i/26*.55+rng.random()*.02)*R); m=T(.02); c[s:s+len(m)]+=(np.sin(2*np.pi*rng.uniform(1800,3400)*m)*ex(m,260)+hp(N(m),3000)*ex(m,300))*rng.uniform(.4,1)
S('chitter',rev(mix(c,voice(.6,[210,260,190],([900,1200,800],[2200,2600,2100],[3600,3700,3500]),.8,60,.9,.1,33)*.35),.3),.5)
S('slime',mix(*[at(sweep(T(.11),rng.uniform(90,200),rng.uniform(260,520),-0+18)*ex(T(.11),24)*rng.uniform(.4,1),rng.random()*.5) for _ in range(12)],lp(N(T(.6)),700)*env(T(.6),.1,.4)*.5),.5)
# Boss
def big(d,f,F,s,g=.9): v=voice(d,f,F,g,17,.6,.10,s,G=(1,.8,.5,.3)); v2=voice(d,[q*.5 for q in f],F,g,11,.4,.12,s+1); return rev(dist(mix(v,v2*1.1,lp(N(T(d)),180)*env(T(d),.1,d*.6)*1.2),1.8),.5,HALL,1.8)
S('roar',big(2.1,[52,88,74,48,40],([380,820,760,520,360],[900,1500,1300,1000,800],[2200,2700,2500,2300,2000]),40),.95); S('rage',big(1.1,[70,120,90],([500,900,600],[1100,1700,1200],[2400,2800,2400]),44),.85)
S('breath',rev(mix(lp(bp(N(T(1.0)),180,900),900)*np.sin(np.pi*T(1.0)/1.0)**2*1.2,at(bp(N(T(1.1)),120,620)*np.sin(np.pi*T(1.1)/1.1)**2*1.5,1.0),at(voice(1.,[44,40,36],([300,280,260],[620,600,580],[1800,1800,1700]),.9,14,.5,.1,46)*.5,1.0)),.4,HALL,1.),.8)
S('slam',rev(dist(mix(thump(.9,170,50,6,11)*1.1,lp(N(T(.7)),1100)*ex(T(.7),8)*2.2,crack(.1,40)*.4,at(lp(N(T(.6)),1500)*ex(T(.6),7)*.35*(1+lp(N(T(.6)),30)*6),.08)),1.8),.45,HALL,1.4),.95)
S('boom',rev(dist(mix(thump(1.3,170,44,4.2,9)*1.0,lp(N(T(1.2)),1500)*ex(T(1.2),4.5)*2.6,bp(N(T(.7)),300,2400)*ex(T(.7),7)*1.2,crack(.2,22)*.7,at(lp(N(T(.9)),2600)*ex(T(.9),5)*.4*(1+lp(N(T(.9)),24)*7),.1)),2.4),.5,HALL,1.8),.95)
def metal(f,d,k,m=(1,1.51,2.27,2.83,3.9,5.1),g=(1,.7,.6,.5,.35,.3)): a=T(d); return sum(q*np.sin(2*np.pi*f*r*a+rng.random()*6)*ex(a,k*(1+i*.35)) for i,(r,q) in enumerate(zip(m,g)))
S('clang',rev(mix(metal(330,.6,9),crack(.05,80)*.6,thump(.2,160,60,18)*.5),.4,HALL,.9),.55); S('tink',mix(metal(1900,.14,40)*.7,crack(.03,120)*.5),.32); S('spike',rev(mix(metal(1100,.3,18),flesh(.15,30)*.6),.2),.45); S('stamp',rev(mix(thump(.7,150,28,8)*1.6,metal(210,.7,8)*.6,crack(.12,35)*.6),.45,HALL,1.1),.9)
S('break',rev(mix(metal(270,.9,5)*.7,lp(N(T(.8)),3200)*ex(T(.8),7),thump(.6,140,36,8),*[at(metal(rng.uniform(600,2000),.2,22)*.25,rng.random()*.5) for _ in range(9)]),.4,HALL,1.),.85)
S('barrier',rev(mix(metal(180,.5,9)*.8,thump(.3,200,60,12),at(metal(260,.4,11)*.6,.09)),.3),.65)
a=T(.45); S('zap',rev((np.sign(np.sin(2*np.pi*(100*a)))*hp(N(a),700)*(lp(N(a),90)*9>.0)+.5*np.sign(np.sin(2*np.pi*100*a))*.5)*ex(a,7),.25),.55); a=T(1.1); S('power',rev(mix(crack(.06,60),sweep(a,240,50,-0+1.5)*ex(a,1.5)*.6,np.sign(np.sin(2*np.pi*50*a))*lp(N(a)*.1+1,900)*env(a,.25,.4)*.25,metal(120,.7,6)*.5),.4,HALL,.9),.65); a=T(1.3); S('hum',(np.sin(2*np.pi*50*a)+.6*np.sin(2*np.pi*100*a)+.4*np.sign(np.sin(2*np.pi*100*a))*(.5+.5*lp(N(a),30)*8))*np.sin(np.pi*a/1.3)**.6,.42)
# máy móc, thang máy, còi
a=T(2.6); S('lift',rev(mix(lp(N(a),260)*env(a,.4,1.2)*1.8,(np.sin(2*np.pi*46*a)+.5*np.sin(2*np.pi*92.6*a))*env(a,.5,1.),*[at(metal(rng.uniform(150,320),.5,7)*.35,t) for t in(.05,.9,1.55,2.2)],bp(N(a),700,1500)*env(a,.6,1.2)*(.5+.5*np.sin(2*np.pi*3.1*a))*.25),.4,HALL,.8),.6)
a=T(3.2); f=330+190*np.clip(np.sin(2*np.pi*.32*a-.9)+.4,0,1.2); S('siren',rev(dist(np.sin(ph(f))+.5*np.sin(ph(f*1.007))+.3*np.sin(ph(f*2)),2.2)*env(a,.5,.9),.7,CAVE,2.),.6)
a=T(.62); S('alarm',rev(dist(np.sign(np.sin(2*np.pi*np.where(a%.31<.16,466,370)*a)),1)*env(a,.01,.05)*.6,.5,HALL,.7),.34); S('beep',np.sin(2*np.pi*880*T(.12))*env(T(.12),.004,.05),.3); a=T(.45); S('wrong',rev(dist(np.sin(2*np.pi*98*a)+np.sin(2*np.pi*104*a),4)*env(a,.01,.15),.2),.4)
a=T(.7); S('fuse',mix(bp(N(a),1500,5000)*np.linspace(.3,1,len(a))**2,voice(.7,[90,160,320],([400,700,900],[900,1400,1800],[2300,2700,3000]),.7,34,.5,.1,50)*.8),.55)
a=T(1.5); S('sweep',rev(mix(sweep(a,1200,60,2.)*ex(a,1.8)*.5,lp(N(a),1800)*ex(a,2.6)),.4,HALL,1.),.7); a=T(1.8); S('genlost',rev(mix(np.sin(ph(90*ex(a,1.3)+18))*ex(a,1.),lp(N(a),420)*ex(a,2.)*1.4,at(metal(90,1.2,3)*.8,.3)),.5,HALL,1.4),.8)
S('repair',mix(metal(760,.16,28)*.8,crack(.03,130)*.6),.34); a=T(.35); S('throw',bp(N(a),300,1600)*np.sin(np.pi*a/.35)**2.4,.35); a=T(1.); S('rush',rev(mix(lp(N(a),380)*np.minimum(1,a*3)*1.6,*[at(thump(.2,90,34,14)*.9,t) for t in(.0,.24,.46,.66,.84)]),.3,HALL,.6),.75)
# khu vực 2
a=T(1.2); S('hiss',bp(N(a),2200,9000)*env(a,.05,.6),.42); a=T(1.4); c=(rng.random(len(a))>.9992)*rng.uniform(.4,1,len(a)); S('burn',mix(lp(N(a),240)*1.7*env(a,.1,.5),lp(np.convolve(c,ex(T(.006),700),'same'),5200)*2.2*env(a,.05,.4)),.55)
S('bubble',rev(mix(*[at(np.sin(ph(np.linspace(f,f*2.3,int(R*.1))))*ex(T(.1),30)[:int(R*.1)]*g,t) for f,t,g in((120,0,1),(170,.1,.7),(95,.19,1),(210,.27,.6),(140,.36,.9),(110,.5,.8))]),.35),.5); S('splash',rev(mix(lp(N(T(.6)),2600)*ex(T(.6),7),at(lp(N(T(.6)),900)*ex(T(.6),6),.05),thump(.25,140,50,14)*.6),.35,HALL,.6),.62)
S('cough',mix(voice(.2,[180,130],([650,520],[1150,1000],[2500,2400]),.5,30,1.2,.05,60),at(voice(.24,[150,110],([600,480],[1100,950],[2400,2300]),.5,30,1.3,.05,61)*.8,.22)),.45); a=T(2.6); S('wave',rev(mix(lp(N(a),300)*np.sin(np.pi*a/2.6)**1.5*1.6,bp(N(a),500,2600)*np.sin(np.pi*a/2.6)**3*.4),.4,HALL,.8),.7); S('knock',rev(mix(thump(.4,130,58,14)*1.2,metal(140,.6,9)*.6,crack(.03,90)*.2),.8,CAVE,2.2),.85); S('spit',mix(flesh(.3,14,2600),voice(.3,[90,60],([500,300],[1000,700],[2300,2000]),.7,28,.8,.1,62)*.7),.55)
# giao diện và phần thưởng: tối, ngắn, không vui tươi
def bell(f,d,k,g=1.): return metal(f,d,k,(1,2.0,2.76,5.4),(1,.4,.35,.12))*g
S('blip',(np.sin(2*np.pi*170*T(.045))+.4*np.sign(np.sin(2*np.pi*170*T(.045))))*ex(T(.045),60),.3); S('pickup',rev(mix(tick(520,50)*.8,at(bell(392,.4,9)*.5,.03)),.25),.4); S('buy',rev(mix(tick(880,60),at(tick(1180,60),.07),at(bell(294,.5,7)*.5,.07)),.25),.42); S('vote',tick(620,70),.35); S('upgrade',rev(mix(bell(147,1.1,3),at(bell(220,1.,3.4)*.8,.12),at(bell(294,1.,3.6)*.7,.24),crack(.04,90)*.3),.5,HALL,1.),.55); S('saved',rev(bell(440,.4,9),.4,HALL,.5),.22); S('ready',rev(mix(bell(330,.4,9),at(bell(494,.4,9)*.7,.06)),.25),.32); S('reflex',rev(mix(bell(660,.3,12),at(bell(880,.3,12),.05)),.2),.34); S('revive',rev(mix(bell(196,1.2,3),at(bell(247,1.2,3)*.8,.14),at(bell(294,1.2,3)*.8,.28),at(voice(.9,[120,150,130],([500,650,560],[1000,1200,1100],[2400,2500,2400]),.1,20,1.2,.02,63)*.25,.1)),.5,HALL,1.),.55)
a=T(.55); S('dash',rev(mix(bp(N(a),300,2400)*np.sin(np.pi*a/.55)**2,thump(.2,110,50,16)*.6),.2),.5)
a=T(2.2); S('phoenix',rev(mix(np.sin(ph(np.linspace(55,220,len(a))))*env(a,.8,.8)*.7,lp(N(a),900)*env(a,1.,.7)*.8,*[at(bell(f,1.4,2.4)*.7,t) for f,t in((147,.5),(220,.7),(294,.9),(440,1.1))]),.7,CAVE,1.6),.7)
def horn(f,d,g=5.): a=T(d); x=sum(saw(f*m,a,5,.008)*q for m,q in((1,1),(2,.7),(3,.35))); y=np.zeros(len(a)); S_=2048; z=None; fc=np.interp(a,[0,.12,d*.5,d],[180,1500,900,200]); 
def braam(f,d): 
    a=T(d); x=sum(saw(f*m,a,5,.008)*q for m,q in((1,1),(1.5,.5),(2,.7),(3,.3))); hi=lp(x,1700); lo=lp(x,420); k=np.interp(a,[0,.08,d*.45,d],[0,1,.45,0]); return dist((lo*(1-k*.6)+hi*k*.7)*env(a,.03,d*.6),3.)
S('round',rev(mix(braam(36.7*1.0,1.9),thump(.9,90,26,4)*1.1,metal(73,1.4,3)*.35),.7,CAVE,2.2),.85); S('clear',rev(mix(bell(147,2.,1.9),at(bell(175,2.,1.9)*.8,.22),at(bell(220,2.,1.9)*.8,.44),lp(saw(73.4,T(2.4),5),500)*env(T(2.4),.8,1.2)*.35),.8,CAVE,2.),.6); S('lose',rev(mix(braam(34.6,2.6)*.8,at(bell(139,2.,1.6)*.7,.2),at(bell(131,2.,1.6)*.7,.9)),.8,CAVE,2.4),.8)
# tim đập, tiếng xa trong nhà xưởng, trong đầm
S('heart',dist(mix(thump(.22,120,58,15),at(thump(.25,104,50,14)*.75,.24)),3.),.9)
def far(x,f=900): return rev(lp(x,f),1.6,CAVE,3.2)
S('far0',far(mix(metal(96,2.,1.6)*1.,at(metal(143,1.4,2)*.5,.35))),.6); a=T(2.2); fm=np.interp(a,[0,.6,1.3,2.2],[210,330,260,180])*(1+.04*lp(N(a),12)*14); S('far1',far(dist(np.sin(ph(fm))*lp(np.abs(N(a)),40)*2,3)*env(a,.5,1.),1600),.45); S('far2',far(voice(1.9,[180,420,390,200],([700,950,900,600],[1300,1700,1600,1200],[2600,3000,2900,2500]),.35,30,.5,.05,70),1200),.42); S('far3',far(mix(*[at(metal(rng.uniform(300,520),.35,12)*rng.uniform(.4,1),t) for t in np.sort(rng.random(9)*1.4)]),1500),.45); S('far4',far(voice(2.2,[62,70,55,50],VO[1][1],.8,18,.6,.1,71),700),.5); S('drip',rev(np.sin(ph(np.linspace(900,1700,int(R*.05))))*ex(T(.05),60)[:int(R*.05)],1.1,CAVE,1.6),.4); S('far5',far(mix(*[at(thump(.3,110,60,12)*g,t) for t,g in((0,1),(.45,.9),(.9,1),(1.35,.8))]),600),.6)

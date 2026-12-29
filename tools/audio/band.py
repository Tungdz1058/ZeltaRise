"""Nhạc viết mới, chơi bằng nhạc cụ thu thật (đều CC0: Karoryfer guitar và bass, Virtuosity Drums, VSCO 2 CE).
Dùng: python3 tools/audio/band.py <thư mục nhạc cụ> <thư mục ra>"""
import sys,os,subprocess,wave,glob,re,functools,numpy as np
from scipy.signal import butter,sosfilt,fftconvolve
import soundfile as sf
R=44100; SRC,O=sys.argv[1],sys.argv[2]; os.makedirs(O,exist_ok=True); rng=np.random.default_rng(3)
GT=SRC+'/karoryfer.black-and-green-guitars/Samples/green/'; BS=SRC+'/karoryfer.black-and-blue-basses/Samples/darkblack/reg/'; DR=SRC+'/virtuosity_drums/Samples/'; VS=SRC+'/VSCO-2-CE/'
hz=lambda m:440*2**((m-69)/12); NM=dict(c=0,db=1,d=2,eb=3,e=4,f=5,gb=6,g=7,ab=8,a=9,bb=10,b=11)
def flt(x,f,t,o=2): return sosfilt(butter(o,np.array(f)/(R/2),t,output='sos'),x)
lp=lambda x,f:flt(x,f,'low'); hp=lambda x,f:flt(x,f,'high')
@functools.lru_cache(400)
def rd(p,th=.02):
    x,r=sf.read(p,dtype='float64',always_2d=True); x=x.mean(1)
    if r!=R: n=int(len(x)*R/r); x=np.interp(np.arange(n)*r/R,np.arange(len(x)),x)
    i=np.argmax(np.abs(x)>th*np.abs(x).max()); return x[max(0,i-60):]
def bank(pat,rx,shift):
    d={}
    for p in sorted(glob.glob(pat)):
        m=re.search(rx,os.path.basename(p)); 
        if m: n=m.group(1).lower().replace('d#','eb').replace('a#','bb').replace('f#','gb').replace('c#','db').replace('g#','ab'); d.setdefault(NM[n]+12*int(m.group(2))+shift,[]).append(p)
    return d
G={v:bank(GT+f'ord/twang_*_{v}_rr*.wav',r'twang_([a-g]b?)(\d)_',0) for v in('p','mf','f')}; GS=bank(GT+'stac/staccato_*_rr*.wav',r'staccato_([a-g]b?)(\d)_',0)
B=bank(BS+'*_f_rr*.wav',r'darkblack_([a-g]b?)(\d)_',0)
C={k:bank(VS+f'Strings/Cello Section/{k}/{k}_*{v}*.wav',r'_([A-G]#?)(\d)_',24) for k,v in(('susvib','v3'),('trem','v2'),('spic','v2'))}; V=bank(VS+'Strings/Violin Section/Trem/*v2*.wav',r'_([A-G]#?)(\d)_',24)
def note(bk,m,d,rel=.12,at=.0):
    k=min(bk,key=lambda q:(abs(q-m),q)); x=rd(bk[k][rng.integers(len(bk[k]))]); r=2**((m-k)/12); n=min(int((d+rel)*R),int(len(x)/r)-2); y=np.interp(np.arange(n)*r,np.arange(len(x)),x); e=np.ones(n); q=int(rel*R)
    if n>q: e[-q:]=np.linspace(1,0,q)**1.5
    if at: a=min(n,int(at*R)); e[:a]*=np.linspace(0,1,a)**1.3
    return y*e/(np.abs(x[:R]).max()+1e-9)
def ir(d,br,dk,s): r=np.random.default_rng(s); n=int(d*R); t=np.arange(n)/R; h=r.standard_normal(n)*np.exp(-t*6.9/d); h=hp(lp(h,br),dk); h[:int(.02*R)]*=.1; return h/np.sqrt((h**2).sum())
class Tr:
    def __init__(s,sec): s.n=int(round(sec*R)); s.b=np.zeros((2,s.n)); s.w=np.zeros((2,s.n))
    def put(s,t,x,g=1.,pan=0.,send=.3):
        i=(int(round(t*R))+np.arange(len(x)))%s.n
        for c,k in((0,np.cos((pan+1)*np.pi/4)),(1,np.sin((pan+1)*np.pi/4))): np.add.at(s.b[c],i,x*g*k); np.add.at(s.w[c],i,x*g*k*send)
    def wet(s,wet=.8,d=3.2,br=3200,dk=220):
        o=s.b.copy()
        for c in(0,1): h=ir(d,br,dk,7+c); k=np.zeros(s.n); np.add.at(k,np.arange(len(h))%s.n,h); o[c]+=wet*np.fft.irfft(np.fft.rfft(s.w[c])*np.fft.rfft(k),s.n)
        return o
def amp(x,g):   # ampli méo tiếng và thùng loa
    y=np.tanh(hp(x,110)*g); y=np.tanh(y*1.6+.12)-.119; y=hp(lp(lp(y,4600),5200),85); return y+flt(y,[1500,2800],'band')*.5-flt(y,[380,650],'band')*.35
Q=.27                                   # một nốt móc đơn, nhịp 6/8
BAR=6*Q; ROOT=[37,37,33,33,42,42,32,32]; # Đô thăng thứ, La, Fa thăng thứ, Sol thăng
CH=[(49,56,61,64),(49,56,61,63),(45,57,61,64),(45,57,59,64),(42,54,61,69),(42,54,57,61),(44,56,60,63),(44,56,57,60)]
def pick(k): r,a,b,c=CH[k%8]; return [r,b,a,c,a,b] if k%2==0 else [r,a,b,a,c,b]
def beds(N):
    a,b,c=Tr(N*BAR),Tr(N*BAR),Tr(N*BAR)
    for k in range(N):
        t=k*BAR; r=ROOT[k%8]; late=k>=N//2
        for i,m in enumerate(pick(k)):
            h=rng.normal(0,.004); y=lp(note(G['mf' if i%3==0 else 'p'],m,Q*3.2,.5),3800); a.put(t+i*Q+h,y,(.42 if i%3==0 else .30),-.25,.55); a.put(t+i*Q+Q*1.5,lp(y,1800),.10,.55,.9)
        if k>=16 and k%2==0: a.put(t,lp(note(G['mf'],CH[k%8][3]+12-(0 if k%4 else 2),BAR*1.6,1.),3200),.30,.35,1.2)
        if k%2==0: a.put(t,note(C['susvib'],r+(0 if r>=36 else 12),BAR*2,1.2,.7),.20,.2,.7); a.put(t,note(B,r,BAR*1.9,.4,.01),.42,0,.1)
        kick=lp(rd(VS+'Percussion/BDrumNewhit_v5_rr1_Sum.wav'),700); kick=kick/np.abs(kick).max(); a.put(t,kick[:int(1.6*R)],.62,0,.35); a.put(t+Q*1.05,kick[:int(1.2*R)],.34,0,.3)
        # lớp 2: trống, bass đánh từng nốt, cello giật
        K,S=[sum(nmz(rd(f'{DR}{mic}/{d}/{mic}_{d}_{w}.flac'))*g for mic,g in(('kickmic' if d=='kick' else 'snaremic',.9),('room',.55),('oh',.4)) for nmz in [cutn]) for d,w in(('kick',kickname),('snare',snname))]
        for p,g in((0,1.),(2,.55 if k%2 else 0),(4.,.5),(5,.6 if k%4==3 else 0)): g and b.put(t+p*Q,K,.85*g,0,.10)
        b.put(t+3*Q,S,.72,.08,.28)
        if k%8==7:
            for j in range(6): L=cutn(rd(f'{DR}room/{"htom" if j<3 else "ltom"}/room_{"htom" if j<3 else "ltom"}_center_vl{12+j%4}.flac')); b.put(t+3*Q+j*Q/2,L,.40+.05*j,-.4+.16*j,.3)
        for i in range(6): b.put(t+i*Q,np.tanh(lp(note(B,r+(12 if i==5 and k%2 else 0),Q*.92,.05),1500)*2.2),.34,0,.06); b.put(t+i*Q,note(C['spic'],r+12+(12 if i==3 else 0),Q*.9,.15),.30 if i%3 else .44,.35,.4)
        if k%8==0: b.put(t,cutn(rd(DR+'oh/crash/oh_crash_crash_vl2_rr1.flac'),4.),.30,-.3,.4)
    # lớp 3: hai cây guitar méo tiếng đánh dồn, vĩ cầm run, cồng
    for side,pan in((0,-.8),(1,.8)):
        x=np.zeros(c.n+R*3)
        for k in range(N):
            r=ROOT[k%8]+12
            for i in range(12):
                for m in(r,r+7,r+12)+((r+15,) if (k%8 in(0,1,4,5) and i%6==0) else ()):
                    if m<40: m+=12
                    y=note(G['f'],m,Q*.5 if i%6 else Q*1.0,.05); j=int((k*BAR+i*Q/2+rng.uniform(0,.007)+side*.006)*R); x[j:j+len(y)]+=y*(1. if i%6==0 else .62)
        y=amp(x,5.); y[:len(x)-c.n]+=y[c.n:]; c.put(0,y[:c.n],.40,pan,.16)
        # câu guitar ngân cao, nửa sau
        x=np.zeros(c.n+R*3)
    for k in range(N):
        t=k*BAR; top=CH[k%8][3]+12
        for m,p in((top,.45),(top-(5 if k%2 else 4),-.45)): c.put(t,note(V,m,BAR,.3,.15),.24,p,.6)
        c.put(t,note(C['trem'],ROOT[k%8]+12,BAR,.3,.1),.34,.3,.4)
        if k%4==0: g=rd(VS+'VSCO 1 Percussion/varMetal/Gong/gong_hit_f.wav'); g=g/np.abs(g).max(); c.put(t,g[:int(5*R)]*np.linspace(1,0,min(len(g),int(5*R))),.22,0,.4)
        if k%2==0: c.put(t,cutn(rd(DR+f'oh/crash/oh_crash_crash_vl3_rr{1+k//2%4}.flac'),3.),.26,.4,.3)
    return a,b,c
def cutn(x,d=1.4): n=min(len(x),int(d*R)); y=x[:n].copy(); q=n//3; y[-q:]*=np.linspace(1,0,q); return y/np.abs(y).max()
kickname="snon_vl4_rr2"; snname="center_vl14"
def wr(o,p,g=.9): 
    w=wave.open(p,'wb'); w.setparams((2,2,R,0,'NONE','')); w.writeframes((np.clip(o*g,-1,1).T*32767).astype('<i2').tobytes()); w.close()
def master(o,d=1.25,m=None):
    o=o+np.array([hp(x,1400) for x in o])*.45
    m=m or np.quantile(np.abs(o),.9992); return np.tanh(o/m*d)/np.tanh(d)
# ---------- Đầm Lầy Độc: chậm, nặng, trống gỗ và đàn trầm, quãng bán cung khó chịu ----------
SQ=60/76/4; SB=16*SQ; SR=[38,38,39,38,44,43,39,37]            # Rê, Mi giáng, La giáng: màu Phrygian
UP=bank(VS+'Keys/Upright Nr1/UR1_*_mf_*.wav',r'UR1_([A-G]#?)(\d)_',12); CB=bank(VS+'Strings/Solo Contrabass/SusVib/*v3*.wav',r'_([A-G]#?)(\d)_',12); CT=bank(VS+'Strings/Solo Contrabass/Trem/*v2*.wav',r'_([A-G]#?)(\d)_',12)
def warp(x,s,dep=.006): n=len(x); t=np.arange(n)/R; p=np.cumsum(1+dep*np.sin(2*np.pi*.9*t+s)+dep*.5*np.sin(2*np.pi*2.7*t+s*2)); return np.interp(np.clip(p-p[0],0,n-1),np.arange(n),x)   # đàn ngâm nước, cao độ chao đảo
def slide(bk,m0,m1,d): x=note(bk,m0,d*1.2,.5,.6); n=int(d*R); r=2**(np.interp(np.linspace(0,1,n),[0,.35,.8,1],[0,0,m1-m0,m1-m0])/12); return np.interp(np.clip(np.cumsum(r),0,len(x)-1),np.arange(len(x)),x)*np.minimum(1,np.linspace(6,0,n))
def swamp(N):
    a,b,c=Tr(N*SB),Tr(N*SB),Tr(N*SB); slit=lambda k,v:cutn(rd(VS+f'VSCO 1 Percussion/varWood/log_drum/slitdrum{k}_{v}_{rng.integers(1,4)}.wav'),1.); tim=lambda i,v:cutn(rd(VS+f'Percussion/Timpani/Timpani{i}_Hit_v{v}_rr{rng.integers(1,3)}_Sum.wav'),2.4); bd=cutn(lp(rd(VS+'Percussion/BDrumNewhit_v6_rr1_Sum.wav'),900),1.8)
    for k in range(N):
        t=k*SB; r=SR[k%8]
        a.put(t,note(CB,r,SB,.9,.5),.36,0,.4); a.put(t,note(CT,r-12 if r>=40 else r,SB,.6,.4),.26,-.2,.5)
        for p,m in(((0,74),(3,75),(8,69)),((2,74),(6,80)),((0,75),(3,74),(10,70)),((4,68),(7,69)))[k%4]: a.put(t+p*SQ,lp(warp(note(UP,m,2.6,1.4),k+p),3000),.34,.3 if p%4 else -.2,1.1); a.put(t+(p+3)*SQ,lp(warp(note(UP,m-12,2.,1.),k),1100),.12,-.6,1.2)
        if k%2: a.put(t+4*SQ,slide(C['susvib'],r+24,r+25 if k%4==1 else r+22,SB*.7),.20,.6 if k%4==1 else -.6,.9)
        a.put(t,bd,.55,0,.5)
        for p,q,v,g in((0,0,'ff',.8),(3,2,'mp',.5),(4,1,'mp',.4),(6,0,'ff',.7),(7,3,'mp',.35),(10,2,'ff',.6),(11,3,'mp',.4),(12,0,'mp',.5),(14,1,'ff',.6),(15,3,'mp',.35)): b.put(t+p*SQ+rng.normal(0,.004),slit(q,v),g*.75,(-.6,.5,-.2,.7)[q],.5)
        for p,i,v,g in((0,1,4 if False else 3,.9),(6,1,3,.6),(8,2,4,.8),(14,3,4,.5)): b.put(t+p*SQ,tim(i,v),g*.8,-.15,.4)
        for p in(0,3,6,8,11,14): b.put(t+p*SQ,np.tanh(lp(note(B,r+(1 if p==14 else 0),SQ*2.4,.08),1200)*3),.36,0,.08)
        b.put(t+8*SQ,cutn(rd(f'{DR}room/ltom/room_ltom_center_vl14.flac')),.5,.2,.4)
        if k%4==3: g=rd(VS+'Percussion/Timpani/Rolls/Timpani2_Roll_v5_rr1_Sum.wav'); g=cutn(g,8*SQ+.3); b.put(t+8*SQ,g*np.linspace(.15,1,len(g))**1.5,.6,0,.4)
        for m,p in((r+36,-.6),(r+37,.6),(r+42,.1)): c.put(t,note(V,m,SB,.4,.3),.20,p,.7)
        K=cutn(rd(f'{DR}kickmic/kick/kickmic_kick_snon_vl4_rr{1+k%4}.flac')); S=cutn(rd(f'{DR}room/snare/room_snare_center_vl15.flac'))
        for p in(0,1,3,6,7,8,9,11,14): c.put(t+p*SQ,K,.55,0,.08)
        for p in(4,12): c.put(t+p*SQ,S,.62,.05,.4)
        for p in range(0,16,4): c.put(t+p*SQ,cutn(rd(DR+f'oh/crash/oh_crash_crash_vl{3 if p==0 else 1}_rr{1+p//4}.flac'),2.),.24 if p==0 else .14,.45,.3)
    for side,pan in((0,-.85),(1,.85)):
        x=np.zeros(c.n+R*4)
        for k in range(N):
            r=SR[k%8]
            for p,d,o in((0,3,0),(3,3,0),(6,2,1),(8,3,0),(11,3,0),(14,2,-1)):
                for m in(r+2-2,r+7,r+12): y=note(G['f'],m+o,d*SQ*.96,.05); j=int((k*SB+p*SQ+rng.uniform(0,.008)+side*.007)*R); x[j:j+len(y)]+=y
        y=amp(x,8.); y[:len(x)-c.n]+=y[c.n:]; c.put(0,y[:c.n],.42,pan,.14)
    return a,b,c
def loops(t,x,g,pan,o=1.2):                                   # nối vòng một bản thu dài, hai đầu chồng mờ
    n=int(o*R); y=x/np.sqrt((x**2).mean())*g; y=y.copy(); y[:n]*=np.linspace(0,1,n)**.5; y[-n:]*=np.linspace(1,0,n)**.5; sec=t.n/R; m=max(1,int(np.ceil(sec/((len(y)-n)/R)))); [t.put(i*sec/m,y[:int((sec/m+o)*R)] if len(y)>=int((sec/m+o)*R) else y,1.,pan*(-1)**i,.4) for i in range(m)]
E_=lambda k:rd(sorted(glob.glob(SRC+'/esc/audio/'+k+'-*'))[0]); CS=SRC+'/cc/sound/CC-Sounds/'
def drips(t,times,g): [t.put(s,cutn(E_('2-139748'),3.)*g,1.,rng.uniform(-.8,.8),1.6) for s in times]
def amb1(sec=48):
    t=Tr(sec); loops(t,rd(CS+'environment/ambient/underground.ogg'),.05,.4); loops(t,hp(rd(CS+'environment/ambient/indoors.ogg'),90),.022,-.5); drips(t,(5.,18.5,29.,41.),.05)
    for s,k,g in((11.,.55,.07),(33.,.45,.08)): x=rd(CS+'smash_fail/metal/smash_fail_metal_3.ogg'); n=int(len(x)/k); t.put(s,lp(np.interp(np.arange(n)*k,np.arange(len(x)),x),1200)/np.abs(x).max()*g,1.,.7 if s<20 else -.7,2.)
    return t.wet(1.,4.5,2200)
def amb2(sec=48):
    t=Tr(sec); loops(t,E_('5-210540'),.018,.5,.6); loops(t,lp(E_('4-99193'),4000),.032,-.4,.6); loops(t,rd(CS+'environment/ambient/underground.ogg'),.03,.2); u=hp(E_('4-154793'),150); [t.put(s,cutn(u,4.)*g,1.,p,.9) for s,g,p in((6.,.10,.7),(24.,.08,-.7),(37.,.09,.3))]; drips(t,(2.,9.5,14.,21.,30.,34.5,43.),.09); return t.wet(1.,4.5,2600)
def menu(N=16):
    t=Tr(N*2.4*2); b=2.4*2; pr=[(37,(49,56,61,64)),(33,(45,57,61,64)),(42,(54,57,61,66)),(32,(44,56,60,63)),(37,(49,56,61,64)),(38,(50,57,62,66)),(33,(45,52,57,61)),(32,(44,51,56,60))]
    mel=[[(0,76),(3,73)],[(0,76),(2,78),(3,76)],[(1,73),(3,69)],[(0,72),(2,75)],[(0,76),(3,80)],[(0,78),(2,74),(3,73)],[(1,76),(3,73)],[(0,72),(2,68)]]
    for k in range(N):
        s=k*b; r,ch=pr[k%8]; u=b/8
        t.put(s,note(CB,r,b,1.2,.9),.34,0,.5); t.put(s,note(C['susvib'],ch[1],b,1.2,1.),.13,-.4,.9); t.put(s,note(C['susvib'],ch[2] if ch[2]<62 else ch[2]-12,b,1.2,1.2),.10,.4,.9)
        for i,j in enumerate((0,1,2,3,2,1,2,1) if k%2 else (0,2,1,3,1,2,1,2)): t.put(s+i*u+rng.normal(0,.008),lp(note(G['p'],ch[j],u*3,.7),2800),.24 if i%4==0 else .16,-.3,.7)
        for p,m in mel[k%8]:
            if k>=2: t.put(s+p*b/4,lp(warp(note(UP,m,3.4,1.6),k+p,.003),3600),.36,.25,1.); k>=8 and t.put(s+p*b/4,lp(note(UP,m-12,3.,1.4),2000),.16,.1,1.)
        if k%4==0: t.put(s,cutn(lp(rd(VS+'Percussion/BDrumNewhit_v5_rr1_Sum.wav'),500),2.),.5,0,.8)
        if k%8==6: t.put(s,note(V,85,b,2.,2.),.07,.6,1.2)
    return t.wet(1.,5.,3000)
def calm(N=12):
    b=5.2; t=Tr(N*b); pr=[(33,(57,60,64),[(0,72),(2,71)]),(41,(53,57,60),[(1,69),(3,72)]),(36,(55,60,64),[(0,67),(2.5,64)]),(40,(52,56,59),[(0,68),(3,71)]),(33,(57,60,64),[(0,76),(2,72)]),(38,(53,57,62),[(1,74),(3,69)])]
    for k in range(N):
        s=k*b; r,ch,ml=pr[k%6]; t.put(s,note(C['susvib'],r+12 if r<38 else r,b,1.6,1.4),.16,-.3,.8); [t.put(s+.12*i+rng.uniform(0,.03),lp(note(UP,m,b*.9,1.),1500),.20,-.15,.6) for i,m in enumerate(ch)]
        for p,m in ml: t.put(s+p*b/4,lp(note(UP,m,3.,1.4),2600),.28,.2,.9)
        if k%2: [t.put(s+b/2+i*b/8,lp(note(G['p'],m,1.6,.7),2400),.16,.4,.8) for i,m in enumerate(ch)]
    return t.wet(1.,4.2,2600)
def boss(N=24):
    b=60/126*4; q=b/16; rt=[37,37,38,37,33,33,44,43]; t=Tr(N*b); K=[cutn(rd(f'{DR}kickmic/kick/kickmic_kick_snon_vl4_rr{i}.flac')) for i in(1,2,3,4)]; S=[cutn(rd(f'{DR}room/snare/room_snare_center_vl{i}.flac')) for i in(14,15,16)]; bd=cutn(lp(rd(VS+'Percussion/BDrumNewhit_v7_rr1_Sum.wav'),900),1.6)
    for k in range(N):
        s=k*b; r=rt[k%8]; big=k>=8
        for p in((0,3,6,8,10,11,14) if k%2 else (0,1,3,6,8,9,11,14)): t.put(s+p*q,K[p%4],.55,0,.08)
        for p in(4,12): t.put(s+p*q,S[(k+p)%3],.60,.05,.35)
        t.put(s,bd,.5,0,.4); k%4==3 and [t.put(s+(8+j)*q,cutn(rd(f'{DR}room/{"htom" if j<4 else "ltom"}/room_{"htom" if j<4 else "ltom"}_center_vl{12+j%4}.flac')),.42+.03*j,-.5+.14*j,.3) for j in range(8)]
        for p in range(0,16,4): t.put(s+p*q,cutn(rd(DR+f'oh/crash/oh_crash_crash_vl{3 if p==0 and k%2==0 else 1}_rr{1+p//4}.flac'),2.),.26 if p==0 and k%2==0 else .11,.4,.3)
        for i in range(16): t.put(s+i*q,note(C['spic'],r+12+(0,0,12,0,1,0,12,0,0,0,13,0,1,0,6,0)[i],q*.9,.12),.34 if i%4==0 else .24,.4,.35); i%2==0 and t.put(s+i*q,np.tanh(lp(note(B,r,q*1.8,.05),1300)*2.6),.34,0,.05)
        if big:
            for m,p in((r+48,-.5),(r+(49 if k%2 else 55),.5)): t.put(s,note(V,m,b,.3,.2),.22,p,.6)
        if k%8==0: g=rd(VS+'VSCO 1 Percussion/varMetal/Gong/gong_hit_ff.wav'); t.put(s,cutn(g,5.),.35,0,.4)
        if k%8==7: t.put(s,cutn(rd(VS+'Percussion/Timpani/Rolls/Timpani2_Roll_v5_rr1_Sum.wav'),b+.3)*np.linspace(.1,1,int((b+.3)*R))[:len(cutn(rd(VS+'Percussion/Timpani/Rolls/Timpani2_Roll_v5_rr1_Sum.wav'),b+.3))],.6,0,.4)
    for side,pan in((0,-.85),(1,.85)):
        x=np.zeros(t.n+R*3)
        for k in range(N):
            r=rt[k%8]+(12 if rt[k%8]<38 else 0)
            for p,d in(((0,2),(2,1),(3,3),(6,2),(8,2),(10,1),(11,3),(14,2)) if k%4!=3 else ((0,4),(4,4),(8,1),(9,1),(10,1),(11,1),(12,4))):
                for m in((r,r+7,r+12) if d>1 else (r,)): m=m if m>39 else m+12; y=note(G['f'],m+(1 if p==14 else 0),d*q*.95,.04); j=int((k*b+p*q+rng.uniform(0,.006)+side*.006)*R); x[j:j+len(y)]+=y
        y=amp(x,7.); y[:len(x)-t.n]+=y[t.n:]; t.put(0,y[:t.n],.36,pan,.12)
    return t.wet(.6,2.2,3000)
def stems(A,B_,C_): r=lambda x:np.sqrt((x**2).mean()); return A/r(A)*.10,B_/r(B_)*.13,C_/r(C_)*.12
def ogg(o,name,target,drive=1.2):
    """ghi file và in mức âm lượng dùng trong sfx.gd để bài nào cũng to đều"""
    o=o+np.array([hp(np.r_[x[-R:],x],1400)[R:] for x in o])*.45; o=np.array([hp(np.r_[x[-R:],x],28)[R:] for x in o]); y=master0(o,drive)*.9; wr(y,'/tmp/t.wav',1.); subprocess.run(['ffmpeg','-y','-loglevel','error','-i','/tmp/t.wav','-c:a','libvorbis','-q:a','4',f'{O}/{name}.ogg'],check=True); print(f'"{name}": {20*np.log10(target/np.sqrt((y**2).mean())):.1f},',round(y.shape[1]/R,1),'giây')
def master0(o,d): m=np.quantile(np.abs(o),.9992); return np.tanh(o/m*d)/np.tanh(d)
if __name__=='__main__':
    a,b,c=beds(32); ogg(a.wet(.9,3.8),'factory_a',.072); ogg(b.wet(.7,2.2),'factory_b',.088,1.5); ogg(c.wet(.7,2.8),'factory_c',.082,1.5)
    a,b,c=swamp(16); ogg(a.wet(1.,4.8,2600),'swamp_a',.066); ogg(b.wet(.8,3.),'swamp_b',.088,1.5); ogg(c.wet(.7,3.),'swamp_c',.082,1.5)
    ogg(menu(),'menu',.085); ogg(calm(),'calm',.062); ogg(boss(),'boss',.135,1.6); ogg(amb1(),'amb1',.028,.8); ogg(amb2(),'amb2',.030,.8)

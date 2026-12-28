"""Sàn, tường, thùng, container, vết bẩn, máu, lửa, nổ, đèn"""
from kit import *
def sn(h,w,s,seed,oc=3):
    """nhiễu lặp khít hai chiều"""
    r=np.random.default_rng(seed); o=np.zeros((h,w),np.float32); a=1.
    for i in range(oc):
        n=max(2,round(w/s*2**i)); m=max(2,round(h/s*2**i)); g=r.random((m,n)).astype(np.float32); g=np.pad(g,2,mode='wrap'); k=cv2.resize(g,((n+4)*w//n,(m+4)*h//m),interpolation=cv2.INTER_CUBIC); x,y=2*w//n,2*h//m; o+=a*k[y:y+h,x:x+w]; a*=.55
    return (o-o.mean())/o.std()
def rgb(c): return np.dstack([c,np.full(c.shape[:2],255,np.uint8)]).astype(np.uint8)
def floor_tex(name,ramp_,seed,T=96,moss=None,rust=False,plate=False):
    S=768; r=np.array(ramp_,float); rd=random.Random(seed); v=np.full((S,S),2.6); n=sn(S,S,130,seed); n2=sn(S,S,22,seed+1); n3=sn(S,S,5,seed+2,2)
    for ty in range(0,S,T):
        for tx in range(0,S,T): v[ty:ty+T,tx:tx+T]+=rd.uniform(-.35,.35)
    B=np.tile(B8,(S//8,S//8)); v+=n*.42+n2*.26+n3*.20+B*.55
    if plate:  # tấm thép: gân chống trượt
        y,x=np.mgrid[0:S,0:S]; g=((x+y)%16<2)&((x//8+y//8)%2==0)|((x-y)%16<2)&((x//8+y//8)%2==1); v[g]+=.9; v[np.roll(g,1,0)&~g]-=.7
    for o,d in((0,-2.6),(1,-1.6),(2,.9)): v[o::T]+=d; v[:,o::T]+=d
    i=np.clip(np.floor(v),0,6).astype(int); c=r[i]
    for _ in range(20):  # nứt, lặp mép
        x,y=rd.uniform(0,S),rd.uniform(0,S); a=rd.random()*6.28
        for br in range(rd.randint(1,3)):
            X,Y,A=x,y,a+rd.uniform(-1,1)
            for k in range(rd.randint(30,110)):
                A+=rd.uniform(-.5,.5); X+=math.cos(A); Y+=math.sin(A); p,q=int(X)%S,int(Y)%S; c[q,p]=r[0]*.7; c[(q+1)%S,p]=c[(q+1)%S,p]*.5+r[5]*.5
                if rd.random()<.04: x,y=X,Y
    st=(n>1.35)|(n2+n*.6>2.5); c[st]=c[st]*np.array([.62,.60,.62]) # vết dầu, ẩm
    if rust: m=(sn(S,S,60,seed+5)+n3*.3>1.5); q=np.array(Q['rust'],float)[np.clip(i-1,0,6)]; c[m]=c[m]*.45+q[m]*.45
    if moss is not None: m=(sn(S,S,70,seed+6)+sn(S,S,7,seed+7,2)*.45>1.15); q=np.array(Q['moss'],float)[np.clip(i,0,5)]; c[m]=c[m]*.25+q[m]*moss; e=m&~np.roll(m,-1,0); c[e]*=.55
    for _ in range(900): x,y=rd.randrange(S),rd.randrange(S); z=rd.choice([1,1,1,2,3]); c[y:y+z,x:x+z]=r[rd.choice([4,5])]; c[(y+z)%S,x:x+z]=r[0]
    save(name,rgb(np.clip(c,0,255)))
CON=rp('0c0d12','15171d','20232b','2c3039','3a3f49','4c525c','626872'); CON2=rp('0c0f0c','151a15','202820','2d372c','3c4839','4e5c48','65745a'); CON3=rp('100e0f','1a1718','272223','363031','463e3e','5a5150','726866')
WL=rp('0a0b10','13151b','1d2028','292d37','383d48','4d535f','6b727e'); WL2=rp('090c0a','111712','1b241c','273328','364636','4a5c47','667a5e')
def wall(name,r,moss,seed):
    N,W,H,TP=16,48,108,30; r=np.array(r,float); Z=N*W; n=sn(H,Z,40,seed); n2=sn(H,Z,9,seed+1); n3=sn(H,Z,3,seed+2,2); v=2.7+n*.35+n2*.3+n3*.2+np.tile(B8,(14,Z//8+1))[:H,:Z]*.5; y,x=np.mgrid[0:H,0:Z]; rd=random.Random(seed)
    fr=y>=TP; row=(y-TP)//13; off=(row%2)*18; bx=(x+off)%36; by=(y-TP)%13; v[fr&((bx<1)|(by<1))]-=2.0; v[fr&(((bx>=1)&(bx<2))|((by>=1)&(by<2)))]+=.8; k=((x+off)//36*7+row*13)%5; v[fr]+=(k[fr]-2)*.14
    v[~fr]=1.5+n[~fr]*.3+n2[~fr]*.3+n3[~fr]*.2; v[(y>=TP-4)&(y<TP)]=4.6; v[y==TP-1]=5.4; v[y==TP]=0.2; v[(y>TP)&(y<TP+4)]-=1.2; v[y>H-15]-=(y[y>H-15]-(H-15))*.12; g=np.clip((y-TP)/(H-TP),0,1); v[fr]-=g[fr]*.5
    c=r[np.clip(np.floor(v),0,6).astype(int)]
    m=fr&(n*.7+n2*.5>1.25); c[m]=c[m]*.55; e=m&~np.roll(m,1,0); c[e]=r[0]  # vữa bong
    def rect(x0,y0,x1,y1,pal,sh=0): 
        for Y in range(y0,y1): t=(Y-y0)/max(1,y1-y0-1); c[Y,x0:x1]=np.array(pal[int(np.clip(5-t*4+sh,0,6))],float)
        c[y0:y1,x0]=pal[5]; c[y0:y1,x1-1]=pal[1]; c[y1-1,x0:x1]=pal[0]; c[y0-1,x0:x1]=(4,4,6); c[y1:y1+2,x0:x1]*=.4
    # ống dọc và ngang chạy suốt để khớp giữa các ô
    for Y,h,pal in((40,7,Q['steel']),(50,4,Q['rust'])): rect(0,Y,Z,Y+h,pal); [rect(X,Y-2,X+6,Y+h+2,pal,1) for X in range(20,Z,96)]
    O=np.zeros((H,Z),bool)
    for i in range(N):
        X=i*W
        if i in(3,): rect(X+8,62,X+40,86,Q['steel'],-1); [c.__setitem__((slice(66+j*4,68+j*4),slice(X+11,X+37)),(5,5,8)) for j in range(5)]
        if i in(6,): rect(X+12,58,X+36,92,Q['black'],1); c[63:70,X+16:X+32]=(150,30,24); O[63:70,X+16:X+32]=True; [c.__setitem__((slice(76+j*5,78+j*5),slice(X+17,X+31)),Q['steel'][4]) for j in range(3)]
        if i in(9,): # tờ thông báo rách
            c[60:88,X+10:X+30]=np.array((188,176,142))*.7; c[62:66,X+12:X+28]=(120,24,20); [c.__setitem__((69+j*4,slice(X+12,X+26-j%2*4)),(60,54,48)) for j in range(4)]; c[82:88,X+22:X+30]=r[1]
        if i in(12,): rect(X+20,30,X+30,106,Q['steel']); rect(X+18,60,X+32,66,Q['rust'],1)
        if i in(1,5,10,14):  # máu bắn và chảy
            bx,by=X+rd.randint(14,34),rd.randint(60,76)
            for _ in range(130): a=rd.random()*6.28; q=abs(rd.gauss(0,11)); p,z=int(bx+math.cos(a)*q),int(by+math.sin(a)*q*.8); s=rd.choice([1,1,2,3]); c[max(TP+2,z):min(H,z+s),p%Z:p%Z+s]=np.array(BL[rd.choice([1,2,2])])
            for _ in range(7): p=(bx+rd.randint(-12,12))%Z; L=rd.randint(8,30); c[by:min(H,by+L),p]=BL[2]
        if i in(2,8,13): p=X+rd.randint(8,40); [c.__setitem__((slice(44,44+rd.randint(26,60)),(p+j)%Z),np.array(Q['rust'][2],float)*.8) for j in range(3)]
    if moss:
        m=(sn(H,Z,26,seed+9)+(y-TP)*.012+n2*.3>1.1)&(y>8); q=np.array(Q['moss'],float)[np.clip(np.floor(v),0,5).astype(int)]; c[m]=c[m]*.2+q[m]*.8
        for _ in range(150): p=rd.randrange(Z); L=rd.randint(8,46); s=rd.randint(TP-6,TP+8); [c.__setitem__((Y,(p+int(math.sin(Y*.3+p)*1.2))%Z),np.array(Q['moss'][3+(Y+p)%3],float)) for Y in range(s,min(H,s+L))]
    a=rgb(np.clip(c,0,255)); save(name,a,O)
    # mặt trên tường: tối, lặp khít
    S=192; r_=r*.62; v=2.0+sn(S,S,50,seed+20)*.4+sn(S,S,8,seed+21)*.35+np.tile(B8,(24,24))*.6; c=r_[np.clip(np.floor(v),0,6).astype(int)]
    if moss: m=sn(S,S,40,seed+22)+sn(S,S,6,seed+23)*.4>.8; q=np.array(Q['moss'],float)*.6; c[m]=q[np.clip(np.floor(v),0,5).astype(int)][m]
    save(name+'_top',rgb(np.clip(c,0,255)))
def crate2(k,wood='brown'):
    f=F(48,96,60+k); r=Q[wood]; f.poly([(1,30),(47,30),(47,48),(1,48)],r,'cloth',1,grad=.2,flat=.12); [f.line((1,y),(46,y),r[1]) for y in(36,42)]
    f.poly([(1,49),(47,49),(47,94),(1,94)],r,'cloth',2,grad=.5); [f.line((2,y),(46,y),r[0]) for y in range(57,92,9)]; [f.line((2,y+1),(46,y+1),r[4]) for y in range(57,92,9)]
    for x in(1,40): f.poly([(x,49),(x+7,49),(x+7,94),(x,94)],r,'cloth',3+x,flat=.15); f.dots(Q['steel'][5],[(x+3,53),(x+3,90)])
    if k%2==0: f.limb([(9,90),(39,54)],[3,3],r,'cloth',8)
    else: q=f.a&(f.X>10)&(f.X<38)&(f.Y>62)&(f.Y<82); f.c[q&((f.X.astype(int)+f.Y.astype(int))%3==0)]=r[1]; f.line((12,64),(36,64),BL[2]); f.line((12,80),(36,80),BL[2])
    if k==1: f.wound(30,60,9,7,9,f.a); f.drip(22,62,26,14,f.a,3)
    if k==2: f.poly([(8,31),(30,28),(34,38),(12,44)],Q['olive'],'cloth',12)
    return f.done()
def stump():
    f=F(54,100,66); r=Q['leather']; m=blob(f,[(27,78,20,16),(16,88,14,9),(40,89,13,8),(27,62,14,14)],r,'cloth',1); [tent(f,P,4,1.2,r,5+i,tex='cloth') for i,P in enumerate(([(18,58),(12,36),(20,22),(12,8)],[(33,56),(44,40),(40,30),(49,20)],[(26,54),(28,40),(24,34)]))]; weeds(f,f.a,26,3); [boil(f,x,y,q,np.array([hx('1e3008')]+PG+[hx('ffffec')],float),True) for x,y,q in((20,74,3),(26,80,2.2),(36,72,2.4))]; return f.done()
def machine(sw):
    f=F(54,112,68); S=Q['steel'] if not sw else Q['moss']; f.poly([(3,14),(51,14),(51,110),(3,110)],S,'flat',1,grad=.6); f.poly([(3,8),(51,8),(51,16),(3,16)],S,'flat',2,flat=.3); f.poly([(9,22),(45,22),(45,46),(9,46)],Q['black'],'flat',3)
    for i in range(5): y=26+i*4; L=[20,31,14,26,18][i]; f.line((12,y),(12+L,y),(110,235,150) if i%2 else (240,170,70)); f.e[y,12:12+L+1]=True
    f.poly([(9,52),(45,52),(45,62),(9,62)],S,'flat',4,flat=-.2); [f.dots([(255,70,50),(255,200,80),(110,240,150)][i],[(13+i*9+a,56+b) for a in(0,1,2) for b in(0,1,2)],True) for i in range(3)]; [f.line((10,y),(44,y),S[0]) for y in range(70,104,5)]; [f.line((10,y+1),(44,y+1),S[4]) for y in range(70,104,5)]; patch(f,f.a&(f.Y>60),1.3,Q['rust'],7,8,.2); [f.limb([(46,96),(52,102),(48,110)],[2,2,2],Q['black'],'flat',8)]
    if sw: weeds(f,f.a,22,5); g=np.hypot(f.X-27,f.Y-84)<11; f.c[g]=(16,30,18); boil(f,27,84,8,np.array([hx('1e3008')]+PG+[hx('ffffec')],float),True)
    else: f.wound(30,88,8,9,9,f.a)
    return f.done()
def cont(r,label,seed,blood=True):
    c=container(192,78,90,[tuple(int(v) for v in x) for x in r],seed,label); f=F(192,168,seed); f.c=c.c.astype(float); f.a[:]=True
    n=f.noise(26,20,3)+f.noise(4,4,4)*.4; q=(n>1.5)&(f.Y<90); f.c[q]*=.55; blood and (f.wound(60+seed*24,122,20,16,6,f.a&(f.Y>92)),f.drip(48+seed*24,126,34,26,f.a,7)); f.c[(f.Y>158)]*=.6; q=(f.Y>88)&(f.Y<92); f.c[q]=np.array(r[0])*.5
    return f.done()
def decal(k):
    f=F(160,112,300+k); rd=random.Random(k); c=np.zeros((112,160,4),np.uint8); y,x=np.mgrid[0:112,0:160]; n=f.noise(16,14,1); n2=f.noise(4,4,2)
    def put(m,col,a): c[m]=np.array([*[int(v) for v in col],a])
    if k<4:  # vũng máu
        d=np.hypot((x-80)/(46-k*4),(y-56)/(28-k*2))+n*.16+n2*.03; put(d<1,BL[1],225); put(d<.9,(70,10,14),235); put(d<.55,(46,6,12),240); put((d<.8)&(n2>1.5),(150,30,28),240)
        for _ in range(70): a=rd.random()*6.28; q=rd.uniform(.9,1.6); p,z=int(80+math.cos(a)*46*q),int(56+math.sin(a)*28*q); s=rd.choice([1,2,2,3]); c[max(0,z):z+s,max(0,p):p+s]=(*[int(v) for v in BL[2]],220)
        if k==1: [put((np.hypot(x-20-i*2.4,(y-56-math.sin(i*.4)*6)/1.)<7+rd.uniform(-2,1)),(70,10,14),190) for i in range(34)]
        if k==2: # dấu tay lết
            for i in range(5): X=18+i*9; put((np.abs(x-X)<4)&(np.abs(y-40)<5),BL[2],200); [put((np.abs(x-X-j*2+3)<1)&(y>26)&(y<36),BL[2],190) for j in range(4)]
    elif k<6:  # xương, mảnh vụn
        if k==4: put(np.hypot((x-80)/40,(y-60)/22)+n*.2<.9,(50,8,12),200)
        for _ in range(8 if k==4 else 0): X,Y=rd.randint(50,110),rd.randint(40,78); a=rd.random()*3.1; f.limb([(X,Y),(X+math.cos(a)*14,Y+math.sin(a)*8)],[2.,2.],Q['bone'],'skin',rd.randint(0,9))
        if k==4: blob(f,[(82,48,8,8),(85,54,5,5)],Q['bone'],'skin',3); f.dots(OUT,[(79+a,47+b) for a in(0,1,2,6,7,8) for b in(0,1,2)])
        for _ in range(26 if k==5 else 0): X,Y=rd.randint(20,140),rd.randint(20,92); s=rd.randint(2,8); f.poly([(X,Y),(X+s,Y-s*.5),(X+s*1.4,Y+s*.5),(X+s*.4,Y+s*.8)],Q[rd.choice(['steel','black','rust','leather'])],'flat',s)
    elif k==6:  # nước đọng
        d=np.hypot((x-80)/62,(y-56)/32)+n*.18; put(d<1,(18,24,32),190); put((d<.92),(26,34,46),180); put((d<.86)&(n2+n*.6>1.2),(86,104,128),170); put((d<1)&(d>.94),(8,10,14),220)
    elif k==7:  # dây cáp
        for i in range(3): P=[(6,30+i*20)]+[(30+j*26,56+rd.randint(-28,28)) for j in range(4)]+[(154,40+i*14)]; tent(f,P,2.2,2.2,Q['black'] if i else Q['rust'],i,tex='flat',n=70)
    elif k==8:  # giấy, tờ rơi
        for i in range(9): X,Y,a=rd.randint(24,136),rd.randint(20,92),rd.random()*3; f.poly([(X+math.cos(a+t)*q,Y+math.sin(a+t)*q*.7) for t,q in((.6,9),(2.5,9),(3.7,9),(5.7,9))],Q['white'],'flat',i,mul=.62); f.line((X-3,Y),(X+3,Y),(60,50,46))
    elif k==9:  # rêu
        m=(np.hypot((x-80)/70,(y-56)/46)+n*.3+n2*.2<.75); g=Q['moss']; i=np.clip(np.floor(3+n2+n*.4),1,5).astype(int); c[m]=np.dstack([g[i],np.full(i.shape,235)]).astype(np.uint8)[m]
    elif k==10:  # nấm phát sáng
        for i in range(11): X,Y=rd.randint(30,130),rd.randint(30,90); h=rd.randint(5,13); f.limb([(X,Y),(X+1,Y-h)],[1.8,1.4],Q['fung'],'cloth',i); m=blob(f,[(X+1,Y-h,h*.6+2,h*.4+1)],Q['cap'],'skin',i+20,cut=f.Y<Y-h+3); f.dots(PG[3],[(X,Y-h-1),(X+2,Y-h)],True)
    elif k==11:  # cỏ sậy
        for i in range(34): X=rd.randint(20,140); Y=rd.randint(60,104); h=rd.randint(14,44); f.line((X,Y),(X+rd.randint(-6,6),Y-h),Q['moss'][rd.choice([2,3,4,5])])
    if f.a.any(): o=f.done(); a,_=trim(o,160,112); q=a[...,3]>0; c[q]=a[q]; e=trim(o,160,112)[1]; return c,e
    return c,None
def splat(k):
    c=np.zeros((90,90,4),np.uint8); y,x=np.mgrid[0:90,0:90]; f=F(90,90,k+50); n=f.noise(9,9,1); n2=f.noise(3,3,2); rd=random.Random(k+3); a0=rd.random()*6.28; d=np.hypot((x-45)/rd.uniform(15,24),(y-48)/rd.uniform(10,16))+n*.22+n2*.06
    for t,cc,al in((1.,BL[1],225),(.86,(84,11,16),235),(.5,(56,7,12),240)): c[d<t]=(*[int(v) for v in cc],al)
    c[(d<.8)&(n2>1.4)]=(150,28,26,240)
    for _ in range(60): a=rd.gauss(a0,.7) if rd.random()<.7 else rd.random()*6.28; q=rd.uniform(14,42); p,z=int(45+math.cos(a)*q),int(48+math.sin(a)*q*.7); s=rd.choice([1,2,2,3,4]); c[max(0,z):z+max(1,s-1),max(0,p):p+s]=(*[int(v) for v in BL[2]],225)
    if k>=6: g=F(90,90,k); [blob(g,[(rd.randint(26,64),rd.randint(36,60),rd.uniform(3,6),rd.uniform(2,4))],Q['raw'],'skin',i) for i in range(4)]; g.limb([(30,52),(42,46)],[1.8,1.8],Q['bone'],'skin',9); a,_=trim(g.done(),90,90); q=a[...,3]>0; c[q]=a[q]
    return c
def fire(k,n=8,w=66,h=96):
    t=k/n; c=np.zeros((h,w,4),np.uint8); y,x=np.mgrid[0:h,0:w].astype(np.float32); r=np.random.default_rng(5); T=[r.random(6)*6.28 for _ in range(4)]; u=(h-6-y)/(h-10)
    wob=sum(np.sin(u*(4+i*3)-t*6.283*(1+i%2)+T[0][i])*(2.6-i*.5) for i in range(3)); X=(x-w/2+wob*u*1.6)
    f1=np.sin(u*9-t*12.566+x*.32+T[1][0])*.10+np.sin(u*15-t*12.566-x*.5)*.07; R_=(w*.40)*np.sqrt(np.clip(1-u,0,1))*(1-.35*np.exp(-(u/.10)**2)*0); d=np.abs(X)/np.maximum(R_*(1.05-u*.55),1e-3)+f1*2+u*.35
    B=np.tile(B8,(h//8+1,w//8+1))[:h,:w]*.12
    for lv,col,a in((1.,hx('8a1a0a'),200),(.86,hx('d8480e'),235),(.66,hx('fb9a22'),250),(.42,hx('ffe07a'),255),(.22,hx('fffbe0'),255)): m=(d+B<lv)&(u>-.02)&(u<1); c[m]=(*col,a)
    rd=random.Random(3)
    for i in range(9): q=(t+rd.random())%1; p,z=int(w/2+rd.gauss(0,w*.2)+math.sin(q*6+i)*4),int((h-20)*(1-q)); c[max(0,z):z+2,max(0,min(w-2,p)):p+1]=(255,190,80,255)
    return c
def boomf(k,n=10,S=240):
    t=k/(n-1); y,x=np.mgrid[0:S,0:S].astype(np.float32); f=F(S,S,9); nn=f.noise(26,26,1)*.5+f.noise(10,10,2)*.35+f.noise(4,4,3)*.15; X,Y=x-S/2,(y-S/2)*1.12; Y2=Y+t*16; d=np.hypot(X,Y2)/(S*.46*(.34+.66*(1-(1-t)**3))); c=np.zeros((S,S,4),np.uint8); v=d+nn*(.16+.22*t); heat=1.25-t*1.25
    cut=.96-max(0,t-.55)*1.5; m=v<cut; core=(1-v)*1.6*heat+nn*.2; P=[(26,20,24,int(205*(1-t*.6))),(58,40,38,int(225*(1-t*.5))),(142,34,14,245),(228,92,20,255),(255,178,52,255),(255,238,150,255),(255,255,236,255)]; i=np.clip(np.floor(core*5.2+B8[y.astype(int)%8,x.astype(int)%8]*.8+.9),0,6).astype(int); c[m]=np.array(P,np.uint8)[i][m]
    if t>.5: q=nn>1.6-t*1.4; c[q&m,3]=0
    rd=random.Random(8)
    for _ in range(70): a=rd.random()*6.28; q=S*.48*rd.uniform(.5,1.05)*(1-(1-t)**2); p,z=int(S/2+math.cos(a)*q),int(S/2+math.sin(a)*q*.9+t*t*20); s=rd.choice([1,2,3]); 
    for _ in range(80):
        a=rd.random()*6.28; q=S*.49*rd.uniform(.4,1.)*(1-(1-t)**2); p,z=int(S/2+math.cos(a)*q),int(S/2+math.sin(a)*q*.9); s=rd.choice([1,2,3])
        if t<.85 and 0<=p<S-3 and 0<=z<S-3: c[z:z+s,p:p+s]=(255,rd.randint(120,230),60,255)
    return c
def flashf(k,g):
    w,h=132,72; c=np.zeros((h,w,4),np.uint8); y,x=np.mgrid[0:h,0:w].astype(np.float32); L,Wd=((62,12),(74,24),(46,10),(100,13),(40,12))[g]; a=np.arctan2(y-h/2,x-8); r=np.hypot(x-8,(y-h/2)); sp=np.abs(np.sin(a*(5+g%2)+k*1.7))**1.5; lim=L*np.exp(-(a/(.10+Wd*.012))**2)+L*.40*np.exp(-((np.abs(a)-.62)/.12)**2)+L*.24*sp*(np.abs(a)<1.4)+7
    for t,col in((1.,(214,84,24)),(.74,(255,166,52)),(.5,(255,232,140)),(.28,(255,255,240))): m=(r<lim*t)&(x>5); c[m]=(*col,255)
    return c
def puff(k):
    S=60; f=F(S,S,k+70); n=f.noise(8,8,1)*.18+f.noise(3,3,2)*.08; d=np.hypot(f.X-30,f.Y-30)/24+n; c=np.zeros((S,S,4),np.uint8); v=1-d+((30-f.X)+(30-f.Y))/90
    for t,g,a in((0,120,70),(.18,150,105),(.36,185,130),(.55,220,150)): c[(d<1)&(v>t-.0001)]=(g,g,g,a)
    return c
def blur_light():
    S=512; y,x=np.mgrid[0:S,0:S]; d=np.hypot(x-S/2+.5,y-S/2+.5)/(S/2); v=np.clip(1-d,0,1); v=v**1.7*.85+np.clip(1-d*2.4,0,1)**2*.35; v=np.clip(v,0,1); B=np.tile(B8,(64,64))*.012; o=(np.clip(v+B*(v>0.01),0,1)*255).astype(np.uint8); Image.fromarray(np.dstack([np.full((S,S),255,np.uint8)]*3+[o])).resize((256,256),Image.LANCZOS).save(f'{OUTD}/light.png')
    x0=60; a=np.arctan2(y-S/2,x-x0+.5); r=np.hypot(x-x0,y-S/2)/(S-x0-6); hal=.40; e=np.clip((hal-np.abs(a))/.13,0,1); e=e*e*(3-2*e); f=np.clip(1-r,0,1)**1.05*(1-np.exp(-r*14)*.4); core=np.exp(-(a/.17)**2)*.45; ring=np.exp(-((np.abs(a)-.27)/.03)**2)*.10; v=e*f*(.62+core+ring); v[x<x0]=0; v=np.maximum(v,np.clip(1-r*9,0,1)**1.5*.7); o=(np.clip(v,0,1)*255).astype(np.uint8); Image.fromarray(np.dstack([np.full((S,S),255,np.uint8)]*3+[o])).save(f'{OUTD}/cone.png'); S=(72,30); y,x=np.mgrid[0:S[1],0:S[0]]; d=np.hypot((x-35.5)/36,(y-14.5)/15); v=np.clip(1-d,0,1)**.8*1.25; B=np.tile(B8,(4,9))[:S[1],:S[0]]*.10; a=np.clip(np.floor((np.clip(v,0,.75)+B*(v>0))*8+.5)/8,0,.72)*(d<1); Image.fromarray(np.dstack([np.full((S[1],S[0]),4,np.uint8)]*3+[(a*255).astype(np.uint8)])).save(f'{HD}/shadow.png'); print('lights')
def beltf():
    c=np.zeros((96,192,4),np.uint8); f=F(192,96,12); f.poly([(0,0),(192,0),(192,96),(0,96)],Q['black'],'flat',1,flat=.1,line=False); f.poly([(-4,0),(196,0),(196,9),(-4,9)],Q['steel'],'flat',2); f.poly([(-4,87),(196,87),(196,96),(-4,96)],Q['steel'],'flat',3,flat=-.3)
    for x in range(0,192,24): f.c[9:87,x]=(4,4,6); f.c[9:87,x+1]=Q['black'][5]; f.c[9:87,x+2]=Q['black'][4]
    for x in range(12,192,48):
        for j in range(3): f.line((x+j,34),(x+12+j,48),np.array(Q['yellow'][3])*.75); f.line((x+12+j,48),(x+j,62),np.array(Q['yellow'][3])*.75)
    n=(f.noise(20,14,5)+f.noise(4,4,6)*.4>1.5)&(f.Y>10)&(f.Y<86); f.c[n]=np.array(BL[1]); c[...,:3]=np.clip(f.c,0,255); c[...,3]=255; save('belt',c)
def raw(name,L,cols):
    h,w=L[0].shape[:2]; O=np.zeros((-(-len(L)//cols)*h,cols*w,4),np.uint8)
    for i,s in enumerate(L): O[i//cols*h:i//cols*h+h,i%cols*w:i%cols*w+w]=s
    save(name,O)
def deco48():
    """lưới thoát nước, sọc cảnh báo, nứt lớn"""
    L=[]
    c=np.zeros((48,48,3),np.uint8); c[:]=CON[2]; grate(c,1,1,46,46,[tuple(int(v) for v in CON[i]) for i in(0,1,2,3,5)]); L.append(rgb(c))
    o=np.zeros((48,48,4),np.uint8); y,x=np.mgrid[0:48,0:48]; n=sn(48,48,9,4); st=((x+y)//12)%2==0; m=(y>8)&(y<40)&(n<.9); o[m&st]=(168,122,34,230); o[m&~st]=(20,19,22,220); L.append(o)
    raw('deco',L,2)
if __name__=='__main__':
    floor_tex('floor',CON,11,rust=True); floor_tex('floor_plate',CON3,21,plate=True,rust=True); floor_tex('floor2',CON2,31,moss=.7); floor_tex('floor2_plate',CON2,41,moss=.45,plate=True)
    wall('wall',WL,False,51); wall('wall2',WL2,True,61)
    sheet('crates',[crate2(0),crate2(1),crate2(2,'leather'),stump(),machine(0),machine(1)],6,60,114,off=[(6,17),(6,17),(6,17),(3,13),(3,2),(3,2)])
    sheet('barrels',[barrel2('red',1),barrel2('teal',2),barrel2('rust',3,True),barrel2('moss',4),barrel2('steel',5)],5,54,78,off=[(3,5)]*5)
    A=[cont(R['rust'],'MD-07',1),cont(R['cteal'],'ETER-3',2),cont(R['cgrey'],'MD-19',3),cont(R['rust'],'MD-11',4,False),cont(R['cteal'],'ETER-9',5,False),cont(R['cgrey'],'MD-52',6,False)]; sheet('containers',A,3,192,168)
    D=[decal(k) for k in range(12)]; raw('decals',[d[0] for d in D],6); E=np.zeros((224,960,4),np.uint8)
    for i,(c,e) in enumerate(D):
        if e is not None and e.any(): g=c.copy(); g[~e]=0; E[i//6*112:i//6*112+112,i%6*160:i%6*160+160]=g
    Image.fromarray(E).save(f'{HD}/decals_e.png')
    raw('blood',[splat(k) for k in range(8)],8); raw('fire',[fire(k) for k in range(8)],8); raw('boom',[boomf(k) for k in range(10)],5); raw('flash',[flashf(k,g) for g in range(5) for k in range(3)],3); raw('puff',[puff(k) for k in range(4)],4); beltf(); deco48(); blur_light()

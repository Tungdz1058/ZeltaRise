"""Chân dung 204x204: đúng một điểm vẽ một điểm ảnh ở màn 1080p"""
from kit import *
Z=204
def long_(r,n=13): i=np.linspace(0,len(r)-1,n); a=np.floor(i).astype(int); b=np.minimum(a+1,len(r)-1); return r[a]*(1-(i-a))[:,None]+r[b]*(i-a)[:,None]
def sculpt(f,B,r,soft=3.,k=0,flat=0.,rough=.25,cut=None,line=True,depth=1.,mul=1.,spec=0.,grain=None):
    """nặn khối mềm từ nhiều elip (x,y,rx,ry,góc,cao): dùng cho mặt, tóc, vải"""
    if grain is None: grain=rough>=.6
    if grain: rough*=.35
    H=np.full((f.h,f.w),0.); M=np.zeros((f.h,f.w),bool)
    for b in B:
        x,y,rx,ry=b[:4]; a=b[4] if len(b)>4 else 0; h=b[5] if len(b)>5 else min(rx,ry); c,s=math.cos(a),math.sin(a); dx,dy=f.X-x,f.Y-y; u=(dx*c+dy*s)/rx; v=(-dx*s+dy*c)/ry; q=1-u*u-v*v
        if h>=0: M|=(q>0)&(len(b)<7); H=np.maximum(H,np.where(q>0,np.sqrt(np.maximum(q,0))*h,0)+0) if len(b)<7 else H+np.where(q>0,q*q,0)*h
        else: H+=np.where(q>0,q*q,0)*h
    if cut is not None: M&=cut
    H=H*depth+f.noise(5,5,k+300)*rough+f.noise(2,2,k+301)*rough*.5; G=cv2.GaussianBlur(H.astype(np.float32),(0,0),soft); gx=np.gradient(G,axis=1); gy=np.gradient(G,axis=0); n=np.sqrt(gx**2+gy**2+1); v=(-gx*LV[0]-gy*LV[1]+LV[2])/n+flat
    R_=long_(r,9)*mul; Bd=np.tile(B8,(f.h//8+1,f.w//8+1))[:f.h,:f.w]; tx=f.noise(1.8,9,k+77)*.55+f.noise(1,2.6,k+78)*.35 if grain else f.noise(1.5,1.5,k+79)*.16; i=np.clip(np.floor(.9+v*6.9+Bd*.45+tx),0,8).astype(int)
    if line: o=np.zeros_like(M); [o.__ior__(np.roll(M,d,(0,1))) for d in((0,1),(0,-1),(1,0),(-1,0))]; o&=~M; f.c[o]=np.array(r[0])*.4; f.a|=o
    f.c[M]=R_[i][M]; f.a|=M; f.e&=~M
    if spec: q=M&(v>.985-spec); f.c[q]=np.minimum(255,f.c[q]*1.12+10)
    return M
def curve(f,P,w,col,only=None,taper=True):
    t=np.linspace(0,1,40); N=len(P)-1; P=np.array(P,float); b=sum(math.comb(N,i)*((1-t)**(N-i)*t**i)[:,None]*P[i] for i in range(N+1)); d=np.full((f.h,f.w),9.)
    for i in range(39):
        p,q=b[i],b[i+1]; e=q-p; L=max(1e-6,e@e); u=np.clip(((f.X-p[0])*e[0]+(f.Y-p[1])*e[1])/L,0,1); ww=w*(math.sin(math.pi*(i+.5)/39)**.5 if taper else 1); d=np.minimum(d,np.hypot(f.X-p[0]-u*e[0],f.Y-p[1]-u*e[1])/max(.4,ww))
    m=d<1
    if only is not None: m&=only
    f.c[m]=np.array(col); f.a|=m; return m
def tint(f,m,col,k): f.c[m]=f.c[m]*(1-k)+np.array(col,float)*k
def eyeball(f,x,y,w,h,iris,op=1.,look=(0,0),sd=1,lash=(20,12,14),r=None,tired=0):
    """mắt người: lòng trắng, mống, mí trên, mí dưới"""
    hh=h*op; u=(f.X-x)/w; up=y-hh*(1-u*u)**1. if False else y-hh*np.clip(1-u*u,0,1); dn=y+hh*.72*np.clip(1-u*u,0,1); m=(np.abs(u)<1)&(f.Y>up)&(f.Y<dn); f.c[m]=(206,196,188); q=m&(f.Y<up+2.4); f.c[q]=(128,112,112); q=m&(np.abs(u)>.72); f.c[q]=(178,150,142)
    ix,iy=x+look[0],y+look[1]-hh*.10; d=np.hypot(f.X-ix,f.Y-iy); R_=h*.86; q=m&(d<R_); f.c[q]=np.array(iris)*.55; q=m&(d<R_*.84); f.c[q]=iris; q=m&(d<R_*.84)&(f.Y>iy+1); f.c[q]=np.minimum(255,np.array(iris)*1.45); q=m&(d<R_*.42); f.c[q]=(8,6,10); q=m&(np.hypot(f.X-ix+2.2,f.Y-iy+2.2)<1.5); f.c[q]=(255,255,250)
    curve(f,[(x-w-1,y+1),(x-w*.4,y-hh*1.75),(x+w*.4,y-hh*1.75),(x+w+1,y+1)],1.7,lash); curve(f,[(x-w,y+1),(x,y+hh*1.55),(x+w,y+1)],.8,np.array(r[2]))
    curve(f,[(x-w*.9,y-hh-2.5),(x,y-hh-6),(x+w*.9,y-hh-2)],.9,np.array(r[2])*.9)
    if tired: curve(f,[(x-w*.8,y+hh+3),(x,y+hh+6.5),(x+w*.8,y+hh+3)],1.1,np.array(r[2])*1.05)
def brow(f,x,y,w,ang,col,th=3.2): ang=-ang; c,s=math.cos(ang),math.sin(ang); curve(f,[(x-w*c,y-w*s),(x,y-3.4),(x+w*c,y+w*s)],th,col)
def bg(f,cols,seed):
    n=noise(Z,Z,60,seed,4); d=np.hypot(f.X-78,f.Y-74)/130; r=long_(np.array(cols,float),9); Bd=np.tile(B8,(26,26))[:Z,:Z]; i=np.clip(np.floor(6.4-d*6+n*.7+Bd*.9),0,8).astype(int); f.c[:]=r[i]; f.a[:]=True
def face(who,mood):
    f=F(Z,Z,700+WHOS.index(who)*7); X=102; Q['fsk']=rp('241014','4c2628','7c4636','ac6c50','d2946e','ecba92','fcdcba'); Q['fdk']=rp('140a0c','2c181a','4c2c26','6e4434','906048','b28464','d4ac8a')
    if who=='Fort':
        bg(f,[(10,8,10),(30,20,16),(66,40,22),(104,64,32)],3); r=Q['fdk']; o=Q['orange']
        sculpt(f,[(X,206,92,48,0,40),(X-62,196,38,34,0,26),(X+62,196,38,34,0,26)],o,2.4,1,rough=.7); cl=f.Y>156
        for d in(-46,38): q=cl&(np.abs(f.X-X-d-(f.Y-160)*.05*np.sign(d))<8)&(f.c[...,0]>f.c[...,2]+30); f.c[q]=long_(np.array(R['hivis'],float),9)[np.clip(np.floor(f.c[q].max(-1)/255*8),2,8).astype(int)]
        sculpt(f,[(X,160,26,30,0,14)],r,3,2,flat=-.16); f.poly([(X-30,160),(X-14,154),(X,178),(X-10,192)],o,'cloth',4); f.poly([(X+30,160),(X+14,154),(X,178),(X+10,192)],o,'cloth',5)
        m=sculpt(f,[(X,92,43,50,0,34),(X,122,35,34,0,30),(X,140,20,16,0,24),(X-24,104,14,10,.3,5,1),(X+24,104,14,10,-.3,5,1),(X,82,30,7,0,4,1),(X,106,8,20,0,9,1),(X,115,14,8,0,7,1),(X-19,93,13,8,0,-7),(X+19,93,13,8,0,-7),(X,130,17,7,0,4,1),(X,148,13,8,0,4,1)],r,2.6,3)
        [sculpt(f,[(X+sd*45,102,8,15,0,8),(X+sd*46,102,4,9,0,-4)],r,1.4,6,flat=-.1) for sd in(-1,1)]
        n=f.noise(1.2,1.2,8); b=m&(((f.X-X)/40)**2+((f.Y-112)/44)**2>.62)&(f.Y>112)|m&(np.abs(f.X-X)<20)&(np.abs(f.Y-124-((f.X-X)/20)**2*3)<2.2); tint(f,b&(n>-.2),(18,12,14),.55)
        lk=(0,0); ey=95; op=(1.,.86,.8)[mood]; [eyeball(f,X+sd*19,ey,11,6.8,(96,58,30),op,(0,(0,1.4,0)[mood]),sd,r=r,tired=1) for sd in(-1,1)]; [brow(f,X+sd*19,81-(0,0,3)[mood],13,sd*(.0,-.30,-.06)[mood],(20,12,14),3.4) for sd in(-1,1)]
        if mood==0: curve(f,[(X-15,131),(X-4,135),(X+8,134),(X+17,128)],1.5,(34,14,16)); curve(f,[(X-8,139),(X,141),(X+9,138)],1.2,r[4])
        if mood==1: curve(f,[(X-14,136),(X,129),(X+14,136)],1.6,(34,14,16)); curve(f,[(X-8,141),(X,139),(X+8,141)],1.2,r[4]); [curve(f,[(X+a-7,75),(X+a,72),(X+a+7,75)],1,r[2]) for a in(0,)]
        if mood==2: mouth(f,X,132,20,9,True)
        wh=Q['white']; h=sculpt(f,[(X,52,52,42,0,44),(X,34,44,26,0,40)],wh,2.4,9,rough=.35,cut=f.Y<70); [curve(f,[(X+a,12),(X+a*1.25,40),(X+a*1.3,68)],2.0,wh[3],h) for a in(-20,20)]; [curve(f,[(X+a+3,12),(X+a*1.25+3,40),(X+a*1.3+3,68)],1.4,wh[6],h) for a in(-20,20)]; sculpt(f,[(X,71,60,8.5,0,10)],wh,1.4,10,rough=.2); q=(f.Y>76)&(f.Y<90)&(np.abs(f.X-X)<44); f.c[q]*=np.clip(.45+(f.Y[q]-76)/22,0,1)[:,None]
        f.poly([(X-15,36),(X+15,36),(X+15,62),(X-15,62)],Q['black'],'flat',11); d=np.hypot(f.X-X,(f.Y-49)*1.1); q=d<11; f.c[q]=(255,214,120); q=d<8; f.c[q]=(255,246,206); q=d<4; f.c[q]=(255,255,250); q=(d>=11)&(d<13); f.c[q]=Q['steel'][5]; f.wound(X-36,40,9,6,12,h); [curve(f,[(X-40+i*5,46),(X-38+i*5,58)],1,wh[2],h) for i in range(3)]; grime(f,m,4)
    if who=='Kenza':
        bg(f,[(6,8,12),(12,26,32),(22,52,58),(38,84,86)],4); r=Q['fsk']; t=Q['teal']
        sculpt(f,[(X,210,82,46,0,36),(X-54,200,34,32,0,24),(X+54,200,34,32,0,24)],t,2.2,1,rough=.7); f.poly([(X-34,170),(X-12,156),(X-4,204),(X-26,204)],t,'cloth',2,flat=.15); f.poly([(X+34,170),(X+12,156),(X+4,204),(X+26,204)],t,'cloth',3,flat=-.1); [f.limb([(X+sd*40,168),(X+sd*34,206)],[5,5],Q['olive'],'cloth',4) for sd in(-1,1)]
        sculpt(f,[(X,158,19,30,0,12)],r,3,5,flat=-.2)
        m=sculpt(f,[(X,90,38,46,0,32),(X,118,29,34,0,28),(X,142,14,12,0,20),(X-23,108,10,10,.3,4,1),(X+23,108,10,10,-.3,4,1),(X,106,5.5,20,0,9,1),(X,116,8,6,0,5,1),(X-17,95,12,7,0,-6),(X+17,95,12,7,0,-6),(X,131,13,5,0,3,1),(X,148,9,6,0,3,1),(X-26,124,8,16,.3,-4),(X+26,124,8,16,-.3,-4)],r,2.4,6)
        [sculpt(f,[(X+sd*39,102,6.5,13,0,7),(X+sd*40,102,3,8,0,-3)],r,1.2,7,flat=-.08) for sd in(-1,1)]
        op=(.80,.72,.95)[mood]; [eyeball(f,X+sd*17,97,10.5,6,(58,120,150),op,((1.6,0),(0,0),(0,0))[mood],sd,r=r,tired=1) for sd in(-1,1)]; [brow(f,X+sd*17,85+(0,0,1)[mood],12,sd*(.0 if sd<0 and mood==0 else (.10,.0,.42)[mood]),(18,16,30),2.6) for sd in(-1,1)]
        if mood==0: curve(f,[(X-11,133),(X,136),(X+13,129)],1.3,(74,30,32))
        if mood==1: curve(f,[(X-11,134),(X,133),(X+11,134)],1.3,(74,30,32))
        if mood==2: mouth(f,X,134,14,9,False)
        hr=Q['black']*np.array([1.,1.05,1.5]); hair(f,hr,X,60,'spike'); st=Q['leather']; f.poly([(X-46,52),(X+46,52),(X+45,66),(X-45,66)],st,'leather',9)
        for sd in(-1,1): 
            c_=(X+sd*20,57); sculpt(f,[(c_[0],c_[1],19,14,0,12)],Q['steel'],1.4,10); d=((f.X-c_[0])/14)**2+((f.Y-c_[1])/9.6)**2; q=d<1; g=R['glass']; f.c[q]=np.array([hx('0a3040'),hx('125a74'),hx('2690ac'),hx('66cad8'),hx('d2f8f8')],float)[np.clip(np.floor(3.2-(f.Y-c_[1])*.16-(f.X-c_[0])*.06),0,4).astype(int)][q]; q=q&(np.abs((f.X-c_[0])+(f.Y-c_[1])*1.2+5)<2.2); f.c[q]=(230,252,252)
        curve(f,[(X+22,118),(X+30,122),(X+34,130)],1.2,(140,40,36)); grime(f,m,2)
    if who=='Bucker':
        bg(f,[(12,6,8),(34,12,16),(70,24,26),(112,44,36)],5); r=Q['fsk']; t=Q['red']
        sculpt(f,[(X,212,98,52,0,42),(X-66,200,40,38,0,30),(X+66,200,40,38,0,30)],t,2.4,1,rough=.8); f.poly([(X-26,164),(X+26,164),(X+8,206),(X-10,206)],Q['white'],'cloth',2,flat=-.1); sculpt(f,[(X,160,30,30,0,16)],r,3,3,flat=-.2,cut=f.Y<178); f.limb([(X-66,166),(X+30,206)],[8,8],Q['leather'],'leather',4); [f.limb([(X-54+i*15,167+i*6.6),(X-58+i*15,178+i*6.6)],[3,3],Q['yellow'],'flat',5) for i in range(6)]
        m=sculpt(f,[(X,92,44,48,0,34),(X,122,38,34,0,31),(X,146,24,14,0,24),(X-26,106,13,10,.3,6,1),(X+26,106,13,10,-.3,6,1),(X,84,32,7,0,5,1),(X,107,8,20,0,11,1),(X,117,12,8,0,8,1),(X-19,95,13,8,0,-7),(X+19,95,13,8,0,-7)],r,2.5,6); [sculpt(f,[(X+sd*45,104,8,14,0,8),(X+sd*46,104,4,8,0,-4)],r,1.3,7,flat=-.1) for sd in(-1,1)]
        op=(.74,.56,.9)[mood]; [eyeball(f,X+sd*19,97,11,6.4,(110,88,52),op,(0,(0,1.8,0)[mood]),sd,r=r,tired=1) for sd in(-1,1)]; br=Q['brown']; [brow(f,X+sd*19,85,14,sd*(.08,-.16,.30)[mood],br[1],4.4) for sd in(-1,1)]
        n=f.noise(1.6,7,20); bz=m&(((f.X-X)/33)**2+((f.Y-104)/30)**2>1)&(f.Y>104)|((np.hypot((f.X-X)/40,(f.Y-140)/30)<1)&(f.Y>122)); bm=sculpt(f,[(X,146,38,30,0,26),(X-34,126,12,24,.1,14),(X+34,126,12,24,-.1,14),(X,126,25,9,0,16),(X-10,160,18,18,.2,20),(X+10,162,18,18,-.2,20)],br,1.4,21,rough=1.6,line=False,flat=-.08); [curve(f,[(X+a,130+abs(a)*.1),(X+a*1.05+math.sin(a)*3,150),(X+a*.8+math.cos(a)*4,172-abs(a)*.5)],.8,br[4 if i%3 else 1],bm) for i,a in enumerate(range(-36,37,4))]
        strands(f,bm,br,420,8,lambda a,b:1.57+(a-X)*-.012,(8,20))
        if mood==2: mouth(f,X,136,18,9,True)
        else: curve(f,[(X-14,137+(mood==1)*2),(X,135),(X+14,137+(mood==1)*2)],2,(40,14,14)); curve(f,[(X-9,141),(X,143),(X+9,141)],1.8,r[2])
        curve(f,[(X-32,74),(X-26,90),(X-27,112)],1.5,(156,52,44)); curve(f,[(X-30,74),(X-24,90),(X-25,112)],.8,r[5]); hair(f,br,X,54,'messy'); q=sculpt(f,[(X,68,50,11,0,16)],Q['white'],1.6,24,rough=.8,cut=(f.Y>58)&(f.Y<80)); f.wound(X+20,68,11,6,25,q); f.poly([(X-48,66),(X-66,82),(X-74,112),(X-64,110),(X-50,82)],Q['white'],'cloth',26); f.poly([(X-48,70),(X-60,92),(X-58,126),(X-50,120),(X-46,80)],Q['white'],'cloth',27); grime(f,m,6)
    if who=='Renna':
        bg(f,[(6,10,10),(14,30,20),(30,58,34),(58,92,50)],6); r=Q['fsk']; t=Q['yellow']; H=rp('0a2018','123a28','1c5c3c','2c8252','4aa66c','78c88c','aee6b2')
        sculpt(f,[(X-52,92,15,34,.25,14),(X-64,128,14,36,.1,13),(X-62,160,10,24,-.15,10)],H,1.6,1,rough=1.4); [curve(f,[(X-50+a,70),(X-64+a,120),(X-60+a*.6,176)],.8,H[5 if a%2 else 1],f.a&(f.X<X-38)) for a in range(-8,10,3)]
        sculpt(f,[(X,212,76,46,0,34),(X-50,202,32,30,0,22),(X+50,202,32,30,0,22)],t,2.2,2,rough=.7); f.poly([(X-24,190),(X+26,190),(X+24,206),(X-22,206)],Q['leather'],'cloth',3)
        sculpt(f,[(X,156,16,28,0,11)],r,3,4,flat=-.18); sculpt(f,[(X,176,36,15,0,14),(X-18,170,18,12,.4,12),(X+20,170,18,12,-.4,12),(X+26,190,10,20,-.2,9)],Q['red'],1.6,5,rough=1.)
        m=sculpt(f,[(X,92,37,44,0,32),(X,118,29,32,0,28),(X,142,12,11,0,19),(X-22,110,11,9,.3,4,1),(X+22,110,11,9,-.3,4,1),(X,110,5,13,0,6,1),(X,117,7,5,0,4,1),(X-17,97,12,8,0,-5),(X+17,97,12,8,0,-5),(X,133,11,5,0,3,1)],r,2.5,6); sculpt(f,[(X+38,104,6,12,0,6),(X+39,104,3,7,0,-3)],r,1.2,7,flat=-.08)
        op=(1.,.82,1.18)[mood]; [eyeball(f,X+sd*17,98,11.4,7.6,(70,140,84),op,(0,(0,1.2,0)[mood]),sd,r=r) for sd in(-1,1)]; [curve(f,[(X+sd*27,95),(X+sd*31,91)],1.1,(20,12,14)) for sd in(-1,1)]; [brow(f,X+sd*17,84-(0,0,3)[mood],11,sd*(-.04,-.30,-.16)[mood],H[1],2.) for sd in(-1,1)]
        lip=(176,72,70)
        if mood==0: mouth(f,X+1,133,12,6,True)
        if mood==1: curve(f,[(X-9,136),(X,133),(X+9,136)],2.2,lip); curve(f,[(X-10,135),(X,134),(X+10,135)],.9,(84,24,30))
        if mood==2: q=((f.X-X)/7)**2+((f.Y-135)/8)**2; f.c[q<1.5]=lip; f.c[q<1]=(40,8,14)
        rd=random.Random(4); [tint(f,np.hypot(f.X-X-rd.choice([-1,1])*rd.randint(8,26),f.Y-rd.randint(106,116))<1.1,(150,76,52),.6) for _ in range(16)]
        hair(f,H,X,58,'girl'); q=np.hypot(f.X-X+42,f.Y-68)<8; sculpt(f,[(X-43,66,8,8,0,7)],Q['yellow'],1,30); f.poly([(X+16,118),(X+30,114),(X+32,121),(X+18,125)],W_:=Q['white'],'cloth',31); f.line((X+21,117),(X+22,124),Q["white"][2]); f.line((X+27,115),(X+28,122),Q["white"][2]); grime(f,m,2)
    if who=='Mister V':
        n=noise(Z,Z,8,3); fold=np.sin(f.X*.22+np.sin(f.X*.05)*2); r=long_(np.array(Q['red'],float),9)*.8; f.c[:]=r[np.clip(np.floor(3.2+fold*2.2-f.Y*.006+np.tile(B8,(26,26))[:Z,:Z]*.9),0,8).astype(int)]; f.a[:]=True; f.c*=np.clip(1.15-np.hypot(f.X-X,f.Y-90)/190,.3,1)[...,None]
        rr=rp('24060c','520e18','8c1622','bc2430','dc3e3e','f06a5a','ffa890'); sculpt(f,[(X,212,88,50,0,40),(X-58,200,36,34,0,26),(X+58,200,36,34,0,26)],rr,2.2,1,rough=.4); f.poly([(X-24,158),(X+24,158),(X,206)],Q['white'],'cloth',2); [f.poly([(X+sd*22,156),(X+sd*50,176),(X+sd*32,184),(X+sd*36,194),(X+sd*3,206)],rr,'cloth',3+sd,flat=.12) for sd in(-1,1)]; [f.poly([(X,168),(X+sd*20,158),(X+sd*21,180)],Q['black'],'cloth',6+sd) for sd in(-1,1)]; sculpt(f,[(X,169,6,6,0,6)],Q['black'],1,8)
        W_=rp('4a3c40','7c6a68','aa9a90','d2c4b4','ece2d2','faf4e8','ffffff'); sculpt(f,[(X,60,48,42,0,34)],Q['black'],1.4,9,rough=.5); m=sculpt(f,[(X,92,44,52,0,34),(X,120,37,34,0,32),(X,144,18,14,0,24),(X-27,104,15,12,.3,7,1),(X+27,104,15,12,-.3,7,1),(X,106,6,18,0,10,1),(X,78,30,8,0,5,1)],W_,2.6,10,rough=.15,spec=.02)
        gd=(214,166,62); curve(f,[(X-43,70),(X-50,104),(X-34,142),(X,158),(X+34,142),(X+50,104),(X+43,70)],1.6,gd,taper=False)
        for sd in(-1,1):
            x=X+sd*19
            if mood==1: curve(f,[(x-12,97),(x,82),(x+12,97)],3.2,(14,6,10)); curve(f,[(x-12,99),(x,86),(x+12,99)],1.1,(150,20,30))
            else:
                a=-sd*(.0 if mood==0 else .45); u=(f.X-x)*math.cos(a)+(f.Y-93)*math.sin(a); v=-(f.X-x)*math.sin(a)+(f.Y-93)*math.cos(a); q=(u/13)**2+(v/(9 if v is None else 9))**2; h=(q<1)&(v>(-9 if mood==0 else -4)); f.c[(q<1.45)&(v>(-11 if mood==0 else -6))]=(150,20,30); f.c[h]=(12,5,9); q=h&(np.hypot(u,v-1)<4.4); f.c[q]=(255,170,40) if mood==0 else (255,70,40); q=h&(np.hypot(u,v-1)<2.2); f.c[q]=(255,240,190)
            curve(f,[(x-12,76+(0,2,0)[mood]-(sd*-6 if mood==2 else 0)),(x,72),(x+12,76+(sd*-6 if mood==2 else 0))],1.8,(150,20,30))
        ms=curve(f,[(X-37,108),(X-26,146),(X+26,146),(X+37,108)],11,(24,6,10)); u=np.abs(f.X-X); 
        up=lambda x:np.interp(x,[-37,-30,-18,0,18,30,37],[108,120,128,131,128,120,108]); dn=lambda x:np.interp(x,[-37,-30,-18,0,18,30,37],[110,131,143,147,143,131,110]); q=(u<37)&(f.Y>up(f.X-X))&(f.Y<dn(f.X-X)); f.c[q]=(242,234,214); t=q&(np.abs(((f.X-X)/7.4)%1-.5)>.42); f.c[t]=(60,30,30); mid=(up(f.X-X)+dn(f.X-X))/2; t=q&(np.abs(f.Y-mid)<.9); f.c[t]=(60,30,30); t=q&(f.Y>mid+4); f.c[t]=(204,188,164); e=~q&(u<39)&(f.Y>up(f.X-X)-2.6)&(f.Y<dn(f.X-X)+2.6); f.c[e]=(168,22,30)
        d=np.abs(f.X-X-31)/5+np.abs(f.Y-112)/9; f.c[d<1]=gd; f.c[d<.5]=(255,226,140); curve(f,[(X-12,60),(X-20,74),(X-14,86)],.8,(120,104,100)); curve(f,[(X-20,74),(X-28,78)],.7,(120,104,100)); hair(f,Q['black'],X,46,'slick')
        if mood==0: gl=Q['white']; f.limb([(X+82,206),(X+80,170)],[13,12],gl,'cloth',20); f.limb([(X+76,168),(X+75,140),(X+76,122)],[5,4.6,4.2],gl,'cloth',21); [f.limb([(X+84+i*6,168+i*2),(X+80+i*6,160+i*3),(X+76+i*5,172+i*2)],[4.6,4.4,4],gl,'cloth',22+i) for i in range(3)]
        q=(f.Y>184)&(f.X>X+38)&(f.X<X+56)&(f.Y<200); sculpt(f,[(X+46,192,8,7,0,6)],Q['yellow'],1,30)
    # viền sáng ngược và tối góc
    d=np.hypot(f.X-X,f.Y-96)/150; f.c*=np.clip(1.22-d*.55,.35,1.06)[...,None]; f.c[::3]*=.94; o=Cv(Z,Z); o.c=np.clip(f.c,0,255).astype(np.uint8); o.a[:]=True; return o
def mouth(f,x,y,w,h,smile):
    u=(f.X-x)/w; s=np.clip(1-u*u,0,1); up=y-h*.35*s-(u*u*5 if smile else -u*u*2); dn=y+h*s-(u*u*5 if smile else -u*u*2); m=(np.abs(u)<1)&(f.Y>up)&(f.Y<dn); e=(np.abs(u)<1.04)&(f.Y>up-2)&(f.Y<dn+2)&~m; tint(f,e,(120,40,40),.7); f.c[m]=(38,8,14); t=m&(f.Y<up+h*.5); f.c[t]=(226,216,200); q=t&(np.abs(((f.X-x)/4.6)%1-.5)>.43); f.c[q]=(150,130,120); q=m&(f.Y>dn-h*.32); f.c[q]=(150,58,58)
def hair(f,r,X,y,kind):
    rd=random.Random(5)
    if kind=='spike':
        sculpt(f,[(X,y-8,45,32,0,30),(X-38,y+16,10,24,.1,10),(X+38,y+14,10,20,-.1,10)],r,1.6,40,rough=1.4,cut=(f.Y<y+2)|(np.abs(f.X-X)>31))
        strands(f,(np.abs(f.c-0).sum(-1)>=0)&(((f.X-X)/45)**2+((f.Y-y+8)/32)**2<1)&(f.Y<y+2),r,170,3,lambda a,b:math.atan2(b-y-26,a-X)+3.14*0)
        for i in range(17): a=-3.05+i*2.95/16; L=rd.uniform(16,32); b=(X+math.cos(a)*36,y-10+math.sin(a)*24); a2=a-.2+rd.uniform(-.15,.25); f.poly([(b[0]-math.sin(a)*8,b[1]+math.cos(a)*8),(b[0]+math.sin(a)*8,b[1]-math.cos(a)*8),(b[0]+math.cos(a2)*L,b[1]+math.sin(a2)*L)],r,'cloth',50+i,grad=.7)
        for i,(x,l) in enumerate(((-24,22),(-8,16),(10,19),(26,24))): f.poly([(X+x-9,y+4),(X+x+9,y+4),(X+x+4,y+4+l)],r,'cloth',70+i,grad=.6)
    if kind=='messy':
        sculpt(f,[(X,y-6,48,36,0,32),(X-42,y+20,9,26,.1,10),(X+42,y+20,9,26,-.1,10)],r,1.6,40,rough=1.8,cut=(f.Y<y+8)|(np.abs(f.X-X)>36))
        strands(f,(((f.X-X)/48)**2+((f.Y-y+6)/36)**2<1)&(f.Y<y+8),r,240,4,lambda a,b:math.atan2(b-y-30,a-X)+.3)
        for i in range(22): a=-3.1+i*3.05/21; L=rd.uniform(8,20); b=(X+math.cos(a)*42,y-4+math.sin(a)*30); a2=a+rd.uniform(-.5,.5); f.poly([(b[0]-math.sin(a)*7,b[1]+math.cos(a)*7),(b[0]+math.sin(a)*7,b[1]-math.cos(a)*7),(b[0]+math.cos(a2)*L,b[1]+math.sin(a2)*L)],r,'cloth',50+i,grad=.7)
    if kind=='girl':
        m=sculpt(f,[(X,y-6,45,34,0,32),(X-36,y+26,9,34,.05,10),(X+37,y+26,8,32,-.05,10)],r,1.6,40,rough=1.0,cut=(f.Y<y+10)|(np.abs(f.X-X)>30)); [curve(f,[(X+a*.3,y-38),(X+a*.9,y-20),(X+a,y+6)],.9,r[5 if i%2 else 1],m) for i,a in enumerate(range(-42,43,6))]
        strands(f,m,r,260,6,lambda a,b:math.atan2(b-y+44,(a-X)*1.)*1.0,(10,30))
        for i,(x0,x1,l) in enumerate(((-30,-34,34),(-16,-26,30),(-2,-10,26),(12,4,24),(24,18,28),(34,32,32))): f.poly([(X+x0-9,y-4),(X+x0+9,y-6),(X+x1+2,y+l)],r,'cloth',60+i,grad=.8); f.line((X+x0,y-2),(X+x1+2,y+l-4),r[5])
    if kind=='slick':
        m=sculpt(f,[(X,y-2,45,28,0,30),(X-40,y+20,7,22,.1,8),(X+40,y+20,7,22,-.1,8)],r,1.4,40,rough=.5,cut=(f.Y<y+14-np.abs(f.X-X-6)*.10)|(np.abs(f.X-X)>38)); [curve(f,[(X-34+a*.6,y+14),(X-6+a,y-22),(X+30+a*.4,y-10)],.8,r[5 if a%2 else 4],m) for a in range(-9,16,4)]
def strands(f,m,r,n,k,fn,L=(10,26)):
    rd=random.Random(k); ys,xs=np.nonzero(m)
    for i in range(n):
        j=rd.randrange(len(xs)); x,y=float(xs[j]),float(ys[j]); c=np.array(r[rd.choice([1,1,2,4,5,5,6])])
        for t in range(rd.randint(*L)):
            X_,Y_=int(round(x)),int(round(y))
            if not(0<=X_<f.w and 0<=Y_<f.h and m[Y_,X_]): break
            f.c[Y_,X_]=f.c[Y_,X_]*.35+c*.65; a=fn(x,y)+rd.uniform(-.25,.25); x+=math.cos(a); y+=math.sin(a)
def grime(f,m,n):
    q=m&(f.noise(14,14,90)+f.noise(2.4,2.4,91)*.35>1.5); tint(f,q,(40,28,26),.30); rd=random.Random(n)
    for _ in range(n*5): 
        x,y=rd.randint(64,140),rd.randint(80,150); q=(np.hypot(f.X-x,f.Y-y)<rd.choice([.8,1.2,1.8]))&m; tint(f,q,BL[2],.7)
WHOS=['Fort','Kenza','Bucker','Renna','Mister V']
if __name__=='__main__':
    with Pool(2) as p: S=p.starmap(face,[(w,m) for w in WHOS for m in range(3)])
    from tiles import raw
    raw('faces',[np.dstack([s.c,np.full((Z,Z),255,np.uint8)]) for s in S],3)

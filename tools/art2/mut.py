from fig2 import *
Q.update(drown=rp('121a18','22322c','3a5046','56705e','7a9478','a2b896','ccd8b6'), rotg=rp('181a10','2e3218','4a5024','6c7434','929a4e','b8bd78','dcdcae'), flesh=rp('22080e','44121a','6e2228','96403a','b8644e','d48e6c','eebc98'), raw=rp('1c0408','3c0a10','62141a','8a2424','b03c34','cc6450','e89a7c'), pus=rp('2a2c08','4e5410','7a8418','a8b428','ccd64a','e6ec84','fafccc'), fung=rp('1c1420','36263a','584052','80606a','a88884','ccb09c','ecd8be'), cap=rp('200c14','441620','70242c','9c3c36','c4604a','e09068','f6c49a'), slime=rp('0c1c14','183424','28563a','3e7c4c','62a45e','96c876','d2ecA4'.lower()), mud=rp('100c0a','1e1612','32251a','4a3826','665038','866c4e','a88e6c'), moss=rp('0c160c','182812','28421a','3e6026','5c8236','82a44e','aec678'), coal=rp('0a0708','140e10','20171a','302428','46363a','604c4c','80686a'), burn=rp('200606','440c0a','74160e','a62a14','d24c1e','ee7e34','fcb868'), iron=rp('0c0c12','181a22','282c36','3c424e','565e6a','7a828c','aab0b4'), tube=rp('08202a','0e3a4a','166076','2a8ea2','56bcc6','94e0e0','dafaf4'), bone=rp('2a2020','4c3e36','7a6650','a08a6a','c4ae88','ded0ac','f6eed6'), claw=rp('0c0a0c','1a1618','2c2628','443a3a','64564e','8a7a68','b8a88c'))
B8=np.array([[0,32,8,40,2,34,10,42],[48,16,56,24,50,18,58,26],[12,44,4,36,14,46,6,38],[60,28,52,20,62,30,54,22],[3,35,11,43,1,33,9,41],[51,19,59,27,49,17,57,25],[15,47,7,39,13,45,5,37],[63,31,55,23,61,29,53,21]])/64-.5
EM=[hx('6a1008'),hx('b8300c'),hx('f06a18'),hx('ffb040'),hx('fff0b0')]; PG=[hx('3e5a10'),hx('7a9a18'),hx('b8dc30'),hx('e8fc7c'),hx('ffffd8')]
def blob(f,B,r,tex='skin',k=0,flat=0.,mul=1.,line=True,crease=1.7,cut=None,depth=1.,rough=.75):
    """khối cơ/thịt: mỗi phần tử (x,y,rx,ry,góc). Chỗ hai khối gặp nhau tự thành rãnh"""
    H=np.full((f.h,f.w),-1.); A=np.full((f.h,f.w),-1)
    for i,b in enumerate(B):
        x,y,rx=b[:3]; ry=b[3] if len(b)>3 else rx; a=b[4] if len(b)>4 else 0; c,s=math.cos(a),math.sin(a); dx,dy=f.X-x,f.Y-y; u=(dx*c+dy*s)/rx; v=(-dx*s+dy*c)/ry; q=1-u*u-v*v; h=np.where(q>0,np.sqrt(np.maximum(q,0))*min(rx,ry)*depth+(b[5] if len(b)>5 else 0),-1); m=h>H; H[m]=h[m]; A[m]=i
    m=A>=0
    if cut is not None: m&=cut
    G=np.where(m,H+f.noise(6,6,k+400)*rough+f.noise(2.6,2.6,k+401)*rough*.38,0); G=cv2.GaussianBlur(G.astype(np.float32),(0,0),.9); gx=np.gradient(G,axis=1); gy=np.gradient(G,axis=0); n=np.sqrt(gx**2+gy**2+1); v=(-gx*LV[0]-gy*LV[1]*.9+LV[2])/n-.16+flat
    if crease: e=m&(((np.roll(A,-1,1)!=A)&(np.roll(m,-1,1)))|((np.roll(A,-1,0)!=A)&np.roll(m,-1,0))); v[e]-=crease*.45
    return f.paint(m,v,r,tex,k,line,mul)
def tent(f,P,w0,w1,r,k=0,mul=1.,suck=False,tex='skin',n=26,line=True):
    t=np.linspace(0,1,n); P=np.array(P,float); N=len(P)-1; b=sum(math.comb(N,i)*((1-t)**(N-i)*t**i)[:,None]*P[i] for i in range(N+1)); m=f.limb(b,list(w0+(w1-w0)*t),r,tex,k,mul=mul,line=line)
    if suck: 
        for i in range(3,n-3,3): f.dots(r[6]*mul,[b[i]]); f.dots(r[1]*mul,[b[i]+[1,1]])
    return b
def boil(f,x,y,R_,r=None,em=False,k=0):
    r=Q['pus'] if r is None else r; d=np.hypot(f.X-x,f.Y-y); q=(d<R_+1.2)&f.a; f.c[q]=f.c[q]*.45+np.array(BL[2])*.55; m=d<R_; u=((f.X-x)*LV[0]+(f.Y-y)*LV[1])/R_; f.c[m]=r[np.clip(np.floor(3.6+u*3.2),1,6).astype(int)][m]; f.a|=m; f.e[m]=em; f.dots(r[6],[(x-R_*.4,y-R_*.45)],em); o=(d>=R_)&(d<R_+1)&~f.a; f.c[o]=OUT; f.a|=o
def eye(f,x,y,R_,look=(0,0),iris=(150,40,30),lid=None,blood=True):
    d=np.hypot(f.X-x,(f.Y-y)*1.15); q=d<R_+1.3; f.c[q]=(OUT if lid is None else lid); f.a|=q; m=d<R_; u=((f.X-x)+(f.Y-y))/R_; W=np.array([hx('6e5a4a'),hx('a89478'),hx('d8cca8'),hx('f4ecd0')],float); f.c[m]=W[np.clip(np.floor(2.7-u*1.2),0,3).astype(int)][m]
    if blood and R_>2.5:
        for a in np.linspace(0,6.28,int(R_*1.6),False): f.line((x+math.cos(a)*R_*.95,y+math.sin(a)*R_*.8),(x+math.cos(a+.25)*R_*.62,y+math.sin(a+.25)*R_*.52),(176,60,48),m)
    ix,iy=x+look[0]*R_*.35,y+look[1]*R_*.35; di=np.hypot(f.X-ix,f.Y-iy); q=(di<R_*.56)&m; f.c[q]=iris; q=(di<R_*.56)&(di>R_*.42)&m; f.c[q]=np.array(iris)*.55; q=(di<R_*.27)&m; f.c[q]=(6,4,6); f.e|=m; f.dots((255,255,250),[(ix-R_*.2,iy-R_*.25)],True)
def maw(f,x,y,a,L,W_,k=0,teeth=9,tongue=False,gum=None):
    """miệng xẻ: elip dài L rộng W_, răng hai hàm"""
    c,s=math.cos(a),math.sin(a); u=(f.X-x)*c+(f.Y-y)*s; v=-(f.X-x)*s+(f.Y-y)*c; q=(u/L)**2+(v/W_)**2; g=(q<1.5+f.noise(3,3,k)*.12)&f.a; rr=Q['raw'] if gum is None else gum; f.c[g]=rr[np.clip(np.floor(3.4-v/W_*1.3+f.noise(2,2,k+1)*.5),1,6).astype(int)][g]; m=q<1; f.c[m]=(18,3,6); f.a|=m; f.e[m]=False; i=m&(q>.55); f.c[i]=BL[1]
    if tongue: t=(np.abs(v-math.copysign(W_*.2,1))<W_*.42)&(np.abs(u)<L*.62)&m; f.c[t]=Q['raw'][4]; t&=np.abs(v-W_*.2)<1; f.c[t]=Q['raw'][2]
    for sd in(-1,1):
        for i in range(teeth):
            uu=(-1+2*(i+.5)/teeth)*L*.9; vv=sd*W_*math.sqrt(max(0,1-(uu/L)**2)); ln=W_*(.62+.35*((i*37+k)%5)/5); X0=x+uu*c-vv*s; Y0=y+uu*s+vv*c; X1=x+uu*c-(vv-sd*ln)*s; Y1=y+uu*s+(vv-sd*ln)*c; tw=max(.7,L/teeth*.52); p=[(X0-c*tw,Y0-s*tw),(X0+c*tw,Y0+s*tw),(X1,Y1)]; tm=np.zeros((f.h,f.w),np.uint8); cv2.fillPoly(tm,[np.round(np.array(p)*8).astype(np.int32)],1,cv2.LINE_8,3); tm=tm>0; f.c[tm]=Q['bone'][4 if (i+k)%3 else 5]; e=tm&~np.roll(tm,-1,1); f.c[e]=Q['bone'][2]; f.a|=tm
def veins(f,m,n,col,k=0,L=26,em=False):
    rd=random.Random(k); ys,xs=np.nonzero(m)
    for _ in range(n):
        i=rd.randrange(len(xs)); x,y=float(xs[i]),float(ys[i]); a=rd.random()*6.28
        for j in range(rd.randint(L//2,L)):
            a+=rd.uniform(-.5,.5); x+=math.cos(a); y+=math.sin(a); X,Y=int(x),int(y)
            if not(0<=X<f.w and 0<=Y<f.h and m[Y,X]): break
            f.c[Y,X]=col; f.e[Y,X]=em
def pits(f,m,cx,cy,R_,n,k=0,em=None):
    rd=random.Random(k)
    for _ in range(n):
        a=rd.random()*6.28; q=R_*math.sqrt(rd.random()); x,y=int(cx+math.cos(a)*q),int(cy+math.sin(a)*q*.85); s=rd.choice([1,1,2])
        if 1<x<f.w-4 and 1<y<f.h-4 and m[y,x]: f.c[y-1:y+s+1,x-1:x+s+1]=np.minimum(255,f.c[y-1:y+s+1,x-1:x+s+1]*1.12); f.c[y:y+s,x:x+s]=(16,8,8) if em is None else em; f.e[y:y+s,x:x+s]=em is not None
def embers(f,m,k,th=.10,sc=9):
    n=np.abs(f.noise(sc,sc,k)+.5*f.noise(sc/2.4,sc/2.4,k+1)); 
    for t,i in((th*2.3,0),(th*1.5,1),(th,2),(th*.5,3),(th*.2,4)): q=m&(n<t); f.c[q]=EM[i]; f.e[q]=i>=1
def drool(f,x,y,L,col=(176,214,120)): f.line((x,y),(x+.6,y+L),col); f.dots((230,250,190),[(x,y+L)])
def weeds(f,m,n,k,r=None):
    rd=random.Random(k); r=Q['moss'] if r is None else r; ys,xs=np.nonzero(m)
    for _ in range(n):
        i=rd.randrange(len(xs)); x,y=xs[i],ys[i]; L=rd.randint(3,13); w=0
        for j in range(L): w+=rd.uniform(-.35,.35); f.dots(r[2+(i+j//3)%4],[(x+w,y+j)])
def patch(f,m,th,r,k,sc=5,lv=0): q=m&(f.noise(sc,sc,k)+.4*f.noise(1.6,1.6,k+1)>th); f.c[q]=r[np.clip(np.floor(lumf(f.c)/255*6.5+lv+f.noise(1,1,k+2)*.4),0,6).astype(int)][q]; return q
def spike(f,x,y,a,L,w,r=None,k=0): r=Q['bone'] if r is None else r; f.poly([(x-math.sin(a)*w,y+math.cos(a)*w),(x+math.sin(a)*w,y-math.cos(a)*w),(x+math.cos(a)*L,y+math.sin(a)*L)],r,'flat',k,grad=.5)
def arm(f,s,e,h,w,r,k,mul=1.,fl=6.,claw=True,big=1.,n=4):
    f.off(*s); m=f.limb([s,e,h],[w,w*.8,w*.62],r,'skin',k,mul=mul); s,e,h=[np.array(v,float) for v in(s,e,h)]; blob(f,[((s*.45+e*.55)[0],(s*.45+e*.55)[1],w*.95,np.hypot(*(e-s))*.34,math.atan2(*(e-s)[::-1])+math.pi/2)],r,'skin',k+1,mul=mul,line=False); a=math.atan2(*(h-e)[::-1]); blob(f,[(h[0]+math.cos(a)*w*.5,h[1]+math.sin(a)*w*.5,w*.85*big,w*.75*big,a)],r,'skin',k+2,mul=mul)
    for i in range(n):
        o=(i-(n-1)/2)*.34; b=h+np.array([math.cos(a+o),math.sin(a+o)])*w*1.0*big; m1=b+np.array([math.cos(a+o*.8),math.sin(a+o*.8)])*fl*.5; e1=m1+np.array([math.cos(a+o*.5+.35),math.sin(a+o*.5+.35)])*fl*.5; f.limb([b,m1,e1],[max(1.1,w*.26),max(1,w*.22),max(.8,w*.16)],r,'skin',k+3,mul=mul)
        if claw: spike(f,e1[0],e1[1],a+o*.5+.5,fl*.5,max(.9,w*.18),Q['claw'],k)
    return m
# ---------- biến dị khu vực 1: dùng chung thân zombie ----------
def mutA(st,f,hip,shd,hd,r,ph,k):  # cánh tay thứ ba, bướu lưng
    if st=='back':
        s=math.sin(ph)*2; b=shd+np.array([-9,-4]); arm(f,b,b+[-8,-15+s],b+[6,-27+s],3.4,r,80,.86,8)
        m=blob(f,[(shd[0]-8,shd[1]+5,8,10,.3),(shd[0]-13,shd[1]+13,6,7),(shd[0]-5,shd[1]-2,6,5)],Q['flesh'],'skin',84); veins(f,m,5,BL[1],k); pits(f,m,shd[0]-12,shd[1]+10,5,9,k)
    if st=='front': [boil(f,shd[0]+a,shd[1]+b,c_) for a,b,c_ in((-9,-1,2.2),(-13,3,1.6),(-6,-5,1.5))]
def mutB(st,f,hip,shd,hd,r,ph,k):  # nửa đầu là khối u đầy mắt
    if st=='head':
        zhead(f,hd[0],hd[1],r,'bald',50+k,1.5); m=blob(f,[(hd[0]-5,hd[1]-8,8,7),(hd[0]-10,hd[1]-1,6,7),(hd[0]+2,hd[1]-12,6,5),(hd[0]-8,hd[1]-13,5.5,5)],Q['flesh'],'skin',86); veins(f,m,6,BL[1],k); [eye(f,round(hd[0]+a),round(hd[1]+b),c_,l) for a,b,c_,l in((-6,-9,2.9,(1,0)),(1,-12,2.0,(1,.4)),(-11,-1,2.2,(.3,1)),(-10,-14,1.7,(-1,-1)))]; return True
    if st=='front': tent(f,[(hd[0]-10,hd[1]+2),(shd[0]-14,shd[1]+4),(shd[0]-12,shd[1]+14)],2.4,1,Q['flesh'],88); tent(f,[(hd[0]-7,hd[1]+4),(shd[0]-6,shd[1]+6),(shd[0]-8,shd[1]+20)],2,.9,Q['raw'],89)
def mutC(st,f,hip,shd,hd,r,ph,k):  # lồng ngực há thành miệng
    if st=='body': maw(f,(shd[0]+hip[0])/2+2,shd[1]+15,1.45,13,6.2+math.sin(ph),k,8,True); drool(f,shd[0]-2,shd[1]+27,9,BL[3])
def armblade(f,s,e,L,r,k):  # cẳng tay mọc thành lưỡi xương
    f.limb([s,e],[4.4,3.6],r,'skin',k); f.poly([(e[0]-3,e[1]-3),(e[0]+3,e[1]-4),(e[0]+L*.62,e[1]+L*.42),(e[0]+L,e[1]+L*.95),(e[0]+L*.40,e[1]+L*.62)],Q['bone'],'skin',k+1,grad=.6); f.line((e[0]+1,e[1]),(e[0]+L*.8,e[1]+L*.70),Q['bone'][2]); f.wound(e[0],e[1],3.4,3.2,k+2,f.a)
# ---------- đầm lầy ----------
def bog(ph=0.,k=1):
    """Kẻ Chết Trôi: xác ngâm nước trương phồng, rêu bám, khuôn mặt thứ hai mọc ở vai"""
    def mu(st,f,hip,shd,hd,r,ph,k):
        if st=='back': b=shd+np.array([-10,4]); tent(f,[b,b+[-18,-6],b+[-16,14],b+[-26,20+math.sin(ph)*4]],4,1,Q['drown'],90,.8,True)
        if st=='body':
            m=blob(f,[(hip[0]+4,hip[1]-9,13,12),(shd[0]-3,shd[1]+10,11,9,.3),(hip[0]-4,hip[1]-3,8,7)],r,'skin',91); f.wound(hip[0]+8,hip[1]-9,4.5,5.5,92,m); pits(f,m,hip[0]-2,hip[1]-9,8,22,k); tent(f,[(hip[0]+8,hip[1]-6),(hip[0]+16,hip[1]-2),(hip[0]+9,hip[1]+8),(hip[0]+15,hip[1]+16)],2.1,1.1,Q['raw'],93); veins(f,m,5,Q['drown'][1],k)
        if st=='front':
            blob(f,[(shd[0]-10,shd[1]+4,10,9)],r,'skin',94); zhead(f,shd[0]-11,shd[1]-5,Q['zgrey'],'plain',95,1.8+.5*math.sin(ph+2)); weeds(f,f.a&(f.Y<shd[1]+16)&(f.Y>hd[1]-10),10,k+7); weeds(f,f.a&(f.Y>hip[1]-6),8,k+9)
    z=zombie2('hair',ph,k,'drown','moss','mud',mut=mu,size=(134,126),ox=14,reach=1); return z
def crawler(ph=0.):
    """Kẻ Bò: bốn chi dài ngoẵng, sống lưng lòi ra, đầu nứt đôi thành hàm dọc"""
    f=F(176,118,41); r=Q['rotg']; g=109; s=math.sin(ph); c=math.cos(ph)
    def lg(x,y,kx,ky,fx,fy,w,mu,k): f.off(x,y); f.limb([(x,y),(kx,ky)],[w,w*.6],r,'skin',k,mul=mu); f.limb([(kx,ky),(fx,fy)],[w*.62,w*.4],r,'skin',k+1,mul=mu); a_=math.atan2(ky-y,kx-x); q=blob(f,[(x*.6+kx*.4,y*.6+ky*.4,np.hypot(kx-x,ky-y)*.42,w*1.12,a_),(kx*.72+fx*.28,ky*.72+fy*.28,w*.85,np.hypot(kx-fx,ky-fy)*.3)],r,'skin',k+3,mul=mu,line=False); veins(f,q,2,BL[1],k); f.wound(kx*.5+fx*.5,ky*.5+fy*.5,2,3,k+5,f.a) if mu==1 else None; f.dots(Q['bone'][4]*mu,[(kx,ky-2),(kx+1,ky-2)]); [(f.limb([(fx,fy),(fx+4+i*2.2,fy+4-abs(i-1)*.6)],[1.5,1],r,'skin',k+2,mul=mu),spike(f,fx+4+i*2.2,fy+4-abs(i-1)*.6,.5,4,1,Q['claw'])) for i in range(3)]
    lg(56,62,40-s*5,34,30-s*13,g-5-max(0,-c)*7,6,.66,1); lg(108,56,128+s*5,30,136+s*12,g-5-max(0,c)*7,5.6,.66,5)
    m=blob(f,[(50,60,15,11,.2),(66,56,15,11,-.1),(82,52,16,12,-.15),(98,50,16,13,.1),(108,54,11,12)],r,'skin',9); patch(f,m,.9,Q['raw'],7,8,.2); veins(f,m,10,BL[1],3)
    for i in range(9): x=44+i*7.4; y=50-math.sin(i/8*2.6)*8; blob(f,[(x,y,3.6,3)],Q['bone'],'skin',12+i); spike(f,x,y-1,-1.9,7+3*(i%2),1.8,Q['bone'],i)
    for i in range(5): f.line((74+i*7,52),(70+i*7,64),r[1],m); f.line((75+i*7,52),(71+i*7,64),r[5],m)
    f.wound(62,60,6,4,20,m); pits(f,m,92,52,9,18,4); [boil(f,x,y,q) for x,y,q in((56,52,2.6),(61,49,1.8),(88,44,2.4))]
    lg(48,66,28+s*5,48,20+s*13,g-3-max(0,c)*7,7,1,22); lg(104,62,118-s*5,42,126-s*12,g-3-max(0,-c)*7,6.4,1,26)
    # đầu nứt dọc
    f.limb([(112,52),(128,56)],[8,6.4],r,'skin',30); m=blob(f,[(134,50,11,8,-.35),(134,63,10.5,7.5,.35),(128,57,8,9)],r,'skin',31); maw(f,140,57,.05,11.5,5.4+s*.8,32,7,True); [f.dots((255,214,110),[(x,y),(x+1,y)],True) or f.dots(OUT,[(x-1,y),(x+2,y),(x,y-1),(x+1,y-1)]) for x,y in((134,45),(139,46),(130,44),(134,68))]; f.wound(127,47,3,2.6,34,m); drool(f,147,62,9+s*3); drool(f,143,63,6); weeds(f,f.a&(f.X<110)&(f.Y<70),12,5); return f.done()
def spore(ph=0.,act=0):
    """Kẻ Mang Bào Tử: nấm đội vỡ sọ, túi bào tử chui qua xương sườn"""
    def mu(st,f,hip,shd,hd,r,ph,k):
        C=Q['cap']; S=Q['fung']
        def cap_(x,y,w,h,kk): 
            f.limb([(x,y+h*1.6),(x,y)],[w*.24,w*.3],S,'cloth',kk); m=blob(f,[(x,y,w,h*1.25)],C,'skin',kk+1,cut=f.Y<y+h*.35); f.poly([(x-w*.96,y+h*.2),(x+w*.96,y+h*.2),(x+w*.6,y+h*.62),(x-w*.6,y+h*.62)],S,'cloth',kk+2,flat=-.3); [f.dots(Q['fung'][6],[(x+a*w,y-h*b),(x+a*w+1,y-h*b)]) for a,b in((-.5,.2),(-.1,.75),(.35,.45),(.6,0),(-.7,-.1),(.1,.2))]
        if st=='back': cap_(shd[0]-15,shd[1]-7,8,5,100); cap_(shd[0]-8,shd[1]-17,7,4.4,104); m=blob(f,[(shd[0]-11,shd[1]+6,8,9),(shd[0]-15,shd[1]+14,6,7)],S,'skin',108); pits(f,m,shd[0]-13,shd[1]+10,6,12,2)
        if st=='body':
            m=blob(f,[(shd[0]-1,shd[1]+15,12,12),(hip[0]+4,hip[1]-6,11,9)],S,'skin',110); 
            for x,y,q in((shd[0]+3,shd[1]+13,6.2),(shd[0]-5,shd[1]+20,4.6),(shd[0]+5,shd[1]+24,3.8),(shd[0]-6,shd[1]+10,3.2),(shd[0]-1,shd[1]+29,2.8)): boil(f,x,y,(q+.35*math.sin(ph+x))*(1,1.35,1.2)[act],np.array([hx('1e3008')]+PG+[hx('ffffec')],float),True)
            for i in range(4): y=shd[1]+7+i*6; f.limb([(shd[0]-12,y),(shd[0]-4,y+2.5)],[1.3,.8],Q['bone'],'flat',i); f.limb([(shd[0]+13-i,y-1),(shd[0]+8,y+2.5)],[1.3,.8],Q['bone'],'flat',i)
        if st=='head':
            zhead(f,hd[0],hd[1],r,'plain',50+k,1.7); x,y=hd; cap_(x-1,y-11,13.5,8,114); cap_(x-11,y-4,6,4,118); cap_(x+9,y-9,5.5,3.8,122); f.dots(Q['raw'][3],[(x-5+i,y-5+(i%2)) for i in range(12)]); return True
        if st=='front':
            rd=random.Random(int(ph*3)); [f.dots(PG[rd.choice([2,3,3])],[(shd[0]+rd.gauss(4,20),shd[1]+rd.gauss(-8,20))],True) for _ in range(26)]
    return zombie2('plain',ph,3,'zgrey','leather','mud',mut=mu,size=(140,134),ox=14,reach=0,act=0)
def spitter(ph=0.,act=0):
    """Kẻ Phun Độc: hàm tách ba cánh, bìu cổ phồng đầy độc"""
    def mu(st,f,hip,shd,hd,r,ph,k):
        G_=np.array([hx('1e3008')]+PG+[hx('ffffec')],float)
        if st=='back': [tent(f,[(shd[0]-8,shd[1]+a),(shd[0]-20,shd[1]+a-8),(shd[0]-22,shd[1]+a+6),(shd[0]-14,shd[1]+a+12)],2.6,2,Q['slime'],120+a,.9) for a in(2,12)]; m=blob(f,[(shd[0]-9,shd[1]+7,9,12)],Q['slime'],'skin',126); [boil(f,shd[0]-11+a,shd[1]+b,c_,G_,True) for a,b,c_ in((0,2,2.8),(3,9,2.2),(-3,13,1.9))]
        if st=='head':
            x,y=round(hd[0]),round(hd[1]); q=(9+1.2*math.sin(ph*1.0))*(1,1.4,1.05)[act]; m=blob(f,[(x+1,y+11,q,q*.92),(x-5,y+7,6,6),(x+7,y+9,5,5)],Q['slime'],'skin',130); veins(f,m,5,Q['slime'][1],4); [boil(f,x+a,y+b,c_,G_,True) for a,b,c_ in((2,13,4.2),(-4,12,2.6),(7,9,2.4),(0,7,1.8))]
            m=f.poly([(x-8,y-3),(x-6,y-9),(x-1,y-11),(x+4,y-9),(x+6,y-4),(x+4,y+3),(x-4,y+5),(x-8,y+2)],r,'skin',132,grad=.4); f.wound(x-4,y-8,3,2,133,m)
            for a,L in(((-.95,19),(.05,20),(.95,17)),((-1.35,19),(.05,16),(1.3,17)),((-1.3,20),(.05,22),(1.25,19)))[act]: ex,ey=x+4+math.cos(a)*L,y-1+math.sin(a)*L; f.poly([(x+2-math.sin(a)*4.6,y-1+math.cos(a)*4.6),(x+2+math.sin(a)*4.6,y-1-math.cos(a)*4.6),(ex+math.sin(a)*2,ey-math.cos(a)*2),(ex,ey)],r,'skin',134+int(a*9)); f.line((x+4,y-1),(ex-1,ey),Q['raw'][4]); f.line((x+4,y),(ex-2,ey+1),Q['raw'][2]); [spike(f,x+4+math.cos(a)*L*t,y-1+math.sin(a)*L*t,a+1.3,3.6,.9) for t in(.45,.65,.85)]
            q=np.hypot(f.X-x-5,f.Y-y+1)<4; f.c[q]=(20,4,6); boil(f,x+5,y-1,2.2,G_,True); [f.dots((255,220,120),[(x+a,y+b)],True) or f.dots(OUT,[(x+a-1,y+b),(x+a+1,y+b),(x+a,y+b-1),(x+a,y+b+1)]) for a,b in((-2,-5),(2,-7),(-5,-3))]; drool(f,x+17,y+3,12,PG[2]); drool(f,x+9,y+11,9,PG[1]); return True
        if st=='front': weeds(f,f.a&(f.Y>hip[1]-8),7,3)
    return zombie2('plain',ph,5,'drown','teal','black',mut=mu,size=(140,134),ox=14,reach=0,act=0)
def slimer(ph=0.,act=0):
    """Kẻ Nhầy: nhiều xác người tan vào nhau trong một khối nhầy"""
    f=F(150,130,61); r=Q['slime']; g=121; s=math.sin(ph)*1.6; sk=Q['drown']
    arm(f,(98,60),*(((118,52+s),(132,64+s)),((110,40),(116,20)),((122,54),(142,58)))[act],5,sk,1,.8,9); arm(f,(52,46),(38,28-s),(48,12-s),4.4,sk,6,.8,9); tent(f,[(46,78),(26,74),(24,96),(12,94+s)],5,1.6,r,11,.8,True)
    B=[(74,102+s*.3,38,20),(56,108,26,14),(98,108,24,14),(72,78,31-s*.4,27+s*.5),(60,56,20,20),(86,58,21,20-s*.4),(73,42,17,15)]; m=blob(f,B,r,'skin',12,crease=.5); 
    # thứ nằm bên trong khối nhầy
    def ghost(fn,alpha=.55): 
        c0=f.c.copy(); fn(); d=np.abs(f.c-c0).sum(-1)>0; f.c[d]=f.c[d]*alpha+(r[3]*.6+c0[d]*.4)*(1-alpha)
    def ribs(): [f.limb([(66,68+i*6),(80,71+i*6)],[1.4,1],Q['bone'],'flat',i) for i in range(5)]; f.limb([(73,60),(75,100)],[1.7,1.7],Q['bone'],'flat',7)
    def skull(x,y): blob(f,[(x,y,6.5,6.5),(x+1,y+5,4.4,4.4)],Q['bone'],'skin',8); f.dots(OUT,[(x-3+a,y+b) for a in(0,1,4,5) for b in(0,1,2)]); f.dots(OUT,[(x-2+i*2,y+7) for i in range(4)])
    ghost(ribs,.42); ghost(lambda:skull(100,90),.5); ghost(lambda:f.limb([(48,96),(60,104),(52,112)],[2,1.6,1.6],Q['bone'],'flat',9),.6)
    # các khuôn mặt trồi ra
    for x,y,kk,j in((77,38,1,1.8),(55,60,2,1.2),(98,58,3,1.5)): f.off(x,y); zhead(f,x,y,sk if kk!=2 else Q['zgrey'],'plain',70+kk,j+.4*math.sin(ph+kk)); q=(np.hypot(f.X-x,f.Y-y)<11.5)&(f.noise(3,6,60+kk)+(f.Y-y)*.05>.55)&f.a; f.c[q]=r[np.clip(np.floor(3.8+f.noise(2,3,64)*.8),2,6).astype(int)][q]
    maw(f,80,86,.12,15,(6+s*.7,10,11)[act],5,9,True,r); f.wound(64,82,5,4,80,m)
    rd=random.Random(3)
    for _ in range(22): x,y=rd.randint(44,112),rd.randint(40,112); 
    for x,y,q in((50,84,2.6),(104,76,2.2),(66,102,3),(94,100,1.8),(88,46,2.),(58,44,1.7)): d=np.hypot(f.X-x,f.Y-y); u=(d<q+.8)&(d>=q-.4)&m; f.c[u]=r[5]; f.dots(r[6],[(x-1,y-1)])
    for i in range(18): x=rd.randint(36,116); col=np.nonzero(f.a[:,x])[0]; 
    q=m&(f.Y>104); 
    for i in range(12): x=rd.randint(40,112); f.line((x,rd.randint(50,90)),(x,rd.randint(92,112)),r[5 if i%2 else 2],m)
    arm(f,(50,74),*(((40,90),(54,101-s)),((34,60),(38,38)),((62,92),(84,96)))[act],5,sk,40,1,8); weeds(f,m&(f.Y<70),7,8); return f.done()
def burrow(ph=0.,act=0):
    """Kẻ Vùi Bùn: nửa thân trồi khỏi bùn, không mắt, miệng tròn xoáy răng, tay xẻng"""
    f=F(172,120,71); r=Q['fung']; mu=Q['mud']; s=math.sin(ph)*2; blob(f,[(84,108,76,11),(84,104,50,10)],mu,'skin',1,crease=.4)
    arm(f,(104,62),*(((132,44+s),(146,74+s)),((122,36),(126,14)),((134,58),(158,82)))[act],7,r,2,.76,15,True,1.25,4)
    m=blob(f,[(80,92,24,26),(80,68,22,20),(78,52,17,14),(94,80,10,16,.3),(66,80,10,16,-.3)],r,'skin',8); [f.line((62+a,72+i*8),(100-a,75+i*8),r[1],m) for i in range(5) for a in(0,)]; [f.line((62,73+i*8),(100,76+i*8),r[5],m) for i in range(5)]; pits(f,m,92,88,10,20,2); f.wound(68,84,5,6,12,m); veins(f,m,7,BL[1],5)
    # đầu giun
    f.off(82,40); blob(f,[(80,50,15,12),(84,40,15,14),(88,31,15.5,14.5)],r,'skin',14); x,y=93,29; q=np.hypot((f.X-x)/11.5,(f.Y-y)/12); g=q<1; f.c[g]=Q['raw'][np.clip(np.floor(5.2-q*3+f.noise(2,2,15)*.5),1,6).astype(int)][g]; g=q<.80; f.c[g]=BL[1]; g=q<.55; f.c[g]=(12,2,4)
    for R_,n,L in((.97,13,2.2),(.66,9,1.8)): [spike(f,x+math.cos(a)*11.5*R_,y+math.sin(a)*12*R_,a+math.pi,L+1.4,1.2,Q['bone'],i) for i,a in enumerate(np.linspace(0,6.28,n,False))]
    [tent(f,[(x-8+a*3,y-12+abs(a)),(x-12+a*6,y-22),(x-8+a*8+s,y-26+abs(a)*3)],1.6,.7,Q['raw'],50+a) for a in(-1,0,1,2)]; drool(f,97,41,13); drool(f,91,42,8)
    arm(f,(62,64),*(((34,50-s),(24,84-s)),((40,38),(34,16)),((92,78),(128,92)))[act],8,r,20,1,17,True,1.3,4)
    m=blob(f,[(84,113,72,8),(50,112,20,6),(120,112,22,6),(84,111,30,7)],mu,'skin',30,crease=.4); q=(f.Y>86)&(f.Y<112)&f.a&(f.noise(3,9,31)>.75)&~m; f.c[q]=mu[np.clip(np.floor(3.2+f.noise(1.5,5,32)),1,6).astype(int)][q]; weeds(f,f.a&(f.Y<100),12,9); [f.dots(mu[5],[(30+i*9,108+(i*7)%5)]) for i in range(12)]; return f.done()
def reviver2(ph=0.):
    """Kẻ Tái Sinh: cụt đâu mọc lại đó, thừa tay thừa đầu, da chưa kịp liền"""
    f=F(236,216,81); r=Q['flesh']; d=Q['raw']; g=207; s=math.sin(ph)*3; X=116
    arm(f,(X+30,72),(X+62,56-s),(X+82,88-s),11,r,1,.74,18,True,1.2); arm(f,(X-22,58),(X-52,38+s),(X-42,20+s*.4),8,d,8,.78,14,True,1.1); arm(f,(X+22,56),(X+44,28-s),(X+62,14-s),6.5,d,14,.78,12)
    for sd,x0,kx,fx,mu_ in((1,X+17,X+26,X+24,.76),(-1,X-16,X-25,X-31,1.)):
        blob(f,[(x0,136,18,24,.1*sd),(kx,160,13,18),(fx+2,184,10,17)],r if sd<0 else d,'skin',20+sd,mul=mu_); f.poly([(fx-10,196),(fx+8,195),(fx+20,203),(fx+20,209),(fx-12,209)],r,'skin',24+sd,mul=mu_); [spike(f,fx+16+i*2,205+i,.25,8,2,Q['claw']) for i in(0,1)]
    blob(f,[(X+6,44,15,16)],r,'skin',50)
    m=blob(f,[(X,122,30,22),(X-14,98,20,24,.2),(X+14,98,20,24,-.2),(X-20,72,24,20,-.3),(X+20,72,24,20,.3),(X,62,22,16),(X-32,58,15,14),(X+34,60,15,14),(X-12,110,9,8),(X+4,110,9,8),(X-10,124,9,8),(X+6,125,9,8)],r,'skin',30)
    patch(f,m,1.1,Q['zgrey'],36,14,.1); q=patch(f,m,.7,d,32,11,.1); veins(f,m,18,BL[1],2,34); e=q&~np.roll(q,-1,0); f.c[e]=Q['flesh'][6]
    for i in range(7): f.limb([(X+14,82+i*7),(X+38-i*2,78+i*7)],[2.2,1.5],Q['bone'],'skin',34+i)
    f.wound(X-16,96,9,13,40,m); tent(f,[(X-16,104),(X-6,120),(X-22,130),(X-10,146+s)],3.2,1.4,d,41); tent(f,[(X-19,104),(X-28,116),(X-18,126),(X-26,138-s)],2.6,1.2,d,42); pits(f,m,X+20,66,12,26,3)
    # đang mọc: bàn tay con, răng
    for x,y,a in((X-34,80,2.6),(X-30,92,2.9),(X+40,100,.3),(X-4,140,1.6)): arm(f,(x,y),(x+math.cos(a)*7,y+math.sin(a)*7),(x+math.cos(a+.4)*13,y+math.sin(a+.4)*13),2.6,Q['skin'],44,1,5,False)
    maw(f,X-2,116,-.15,17,6.5+s*.4,3,10,True)
    # đầu chính + đầu mới
    m=blob(f,[(X+12,24,14,14),(X+18,33,9,9),(X+5,30,10,11),(X+12,14,11,7)],r,'skin',51); f.wound(X+6,15,6,4,52,m); maw(f,X+21,36,.12,10,5.5,6,7,True); eye(f,X+12,24,4,(1,.2)); eye(f,X+23,23,3.2,(1,.2)); f.poly([(X+5,19),(X+17,18),(X+16,21),(X+7,22)],r,'skin',53)
    f.limb([(X-28,52),(X-32,42)],[8,7],d,'skin',54); f.off(X-33,36); zhead(f,X-33,34,Q['skin'],'plain',90,2.2); f.wound(X-39,30,3.4,4.4,91,f.a); f.dots(BL[3],[(X-36,44),(X-35,46),(X-31,47)])
    m=arm(f,(X-36,68),(X-62,98+s),(X-52,136+s),15,r,60,1,22,True,1.25); f.wound(X-58,96,5,7,64,m); [boil(f,x,y,q) for x,y,q in((X-46,74,4),(X-52,82,2.8),(X-40,66,2.4),(X+30,54,3.2),(X+36,62,2.2))]; [spike(f,X-60+i*3,88+i*9,2.9,11,2.6,Q['bone'],i) for i in range(4)]; weeds(f,f.a&(f.Y<90),14,4); return f.done()
# ---------- Boss ----------
def warden(ph=0.,open_=0,part=None):
    """The Furnace Warden"""
    f=F(420,350,91); C=Q['coal']; B=Q['burn']; I=Q['iron']; X=206; s=math.sin(ph)*3; g=340
    def plate(P,k,rs=.85): p=f.poly(P,I,'flat',k,grad=.5); patch(f,p,rs,Q['rust'],k+1,11,.4); n=np.abs(f.noise(15,15,k+2)); c_=p&(n<.07); f.c[c_]=(8,6,8); c_=p&(n<.022); f.c[c_]=EM[2]; f.e[c_]=True; hi=p&~np.roll(p,1,0); f.c[hi]=I[6]; return p
    if part in(None,'body'):
        # ống lưng chứa chất lỏng đen
        for i,(x,y,h,w) in enumerate(((X-66,96,92,11),(X-42,84,78,9),(X+40,84,82,9),(X+66,98,96,11),(X-88,120,64,8),(X+90,122,68,8))):
            lean=(x-X)*.16; f.limb([(x,y),(x+lean*.5,y-h*.5),(x+lean,y-h)],[w,w*.95,w*.95],I,'flat',i*3+1,mul=.9); q=(f.a)&(np.abs(f.X-(x+(y-f.Y)/h*lean))<w*.45)&(f.Y>y-h*.82)&(f.Y<y-h*.2); f.c[q]=(8,6,9); q2=q&(f.X<x+(y-f.Y)/h*lean-w*.2); f.c[q2]=(48,40,56); [f.limb([(x+lean*t-w*1.05,y-h*t),(x+lean*t+w*1.05,y-h*t)],[2.4,2.4],Q['rust'],'flat',i+40) for t in(.12,.5,.9)]; tx,ty=x+lean,y-h; q=((f.X-tx)/w)**2+((f.Y-ty)/(w*.42))**2<1; f.c[q]=EM[2]; f.e|=q; f.a|=q; q=((f.X-tx)/w/.6)**2+((f.Y-ty)/(w*.26))**2<1; f.c[q]=EM[4]; [f.dots((12,8,12),[(x-w*.6+j,y-h*.2+k_) for k_ in range(4+(j*5)%9)]) for j in range(0,int(w*1.2),3)]
        tent(f,[(X-70,110),(X-120,86),(X-130,130),(X-96,150)],6,5,I,50,.8,tex='flat'); tent(f,[(X+72,112),(X+124,90),(X+134,136),(X+98,156)],6,5,I,51,.8,tex='flat')
    if part in(None,'legL','legR'):
        # chân
        for sd in((1,-1) if part is None else (1,) if part=='legR' else (-1,)):
            mu_=.8 if sd>0 else 1.; x=X+sd*40; m=blob(f,[(x-sd*3,232,34,38,.12*sd),(x+sd*2,276,25,32),(x+sd*4,308,22,26)],B,'skin',60+sd,mul=mu_); patch(f,m,-.25,C,62+sd,9,-.9); embers(f,m,64+sd,.11,10)
            p=f.poly([(x-25,262),(x+22,258),(x+26,302),(x+sd*4,314),(x-26,304)],I,'flat',66+sd,mul=mu_); patch(f,p,.9,Q['rust'],67+sd,8,.4); f.line((x-24,284),(x+24,281),(6,6,8),p); embers(f,p&(f.noise(30,30,69)>.3),68+sd,.05,12); [boil(f,x+a,b,2.6,I) for a in(-19,17) for b in(268,298)]
            f.poly([(x-28,316),(x+24,314),(x+34,332),(x+34,340),(x-32,340)],I,'flat',70+sd,mul=mu_); [spike(f,x-24+i*15,334,1.2,12,5,Q['claw'],i) for i in range(4)]
    if part in(None,'body'):
        f.limb([(X,112),(X+2,84)],[27,20],B,'skin',110); embers(f,f.a&(f.Y>78)&(f.Y<116)&(np.abs(f.X-X)<28),111,.12,8)
        # thân: than hồng dưới giáp
        m=blob(f,[(X,212,58,30),(X-26,180,38,44,.15),(X+26,180,38,44,-.15),(X-40,134,46,38,-.25),(X+40,134,46,38,.25),(X,122,44,24),(X-74,112,32,30),(X+74,112,32,30),(X,160,30,34)],B,'skin',80); patch(f,m,.1,C,81,13,-.9); embers(f,m,82,.13,13); veins(f,m,14,EM[3],3,40,True)
        # giáp nứt, hòa vào thịt
        if not open_: plate([(X-66,106),(X-34,92),(X-10,98),(X-14,130),(X-22,158),(X-44,164),(X-66,146)],84); plate([(X+66,106),(X+34,92),(X+12,98),(X+15,128),(X+24,158),(X+46,162),(X+68,144)],88); plate([(X-50,196),(X-18,206),(X-22,236),(X-52,232)],92); plate([(X+50,194),(X+20,206),(X+22,238),(X+54,230)],96)
        for x,y in() if open_ else((X-60,112),(X-22,102),(X-58,142),(X-30,156),(X+60,112),(X+22,102),(X+60,140),(X+30,156),(X-46,202),(X+46,202)): boil(f,x,y,3.4,I)
        # lõi lò trong lồng ngực, song sắt là xương sườn
        cx,cy=X,160; z=1.45 if open_ else 1.; q=((f.X-cx)/27/z)**2+((f.Y-cy)/33/z)**2; o=q<1.25; f.c[o]=(10,6,8); f.e[o]=False
        for t,i in((1.,0),(.82,1),(.62,2),(.40,3),(.20,4)): u=q+f.noise(6,6,100)*.05<t; f.c[u]=EM[i]; f.e[u]=True
        if open_: [boil(f,X+a,b,5,np.array([EM[0]]+EM+[EM[4]],float),True) for a,b in((-48,120),(50,118),(-40,192),(44,196),(-52,150),(54,156))]; embers(f,f.a&(f.Y>100)&(f.Y<215)&(q>1.3),83,.16,16)
        for i in range(6) if not open_ else (): y=134+i*10.5; w=25*math.sqrt(max(.05,1-((y-cy)/36)**2)); [f.limb([(cx+sd*(w+6),y-3),(cx+sd*w*.55,y+2),(cx+sd*2.5,y+5)],[3.2,2.7,1.8],Q['claw'] if i%2 else Q['bone'],'skin',104+i) for sd in(-1,1)]
        # đầu chìm trong vai: mặt nạ lò, hai mắt vàng, hàm rách
        m=blob(f,[(X+2,66,24,22),(X+4,82,18,14),(X-12,74,10,14),(X+17,74,10,14)],C,'skin',112); embers(f,m,113,.10,8); p=plate([(X-24,66),(X-22,46),(X-8,36),(X+12,36),(X+26,46),(X+28,66),(X+16,62),(X+4,68),(X-10,62)],114,1.); [spike(f,X+a,40+abs(a)*.12,-1.57+a*.018,15-abs(a)*.2,4.4,I,a+40) for a in(-14,2,18)]
        maw(f,X+3,86,.0,17,9+s*.4,8,8,False,B); q=((f.X-X-3)/13)**2+((f.Y-87)/5.5)**2<1; f.c[q&(f.c.sum(-1)<120)]=EM[1]; f.e|=q&(np.abs(f.c-np.array(EM[1])).sum(-1)<2); [f.poly([(X+a-6,65),(X+a+6,65),(X+a+4,72),(X+a-4,72)],C,'flat',118,flat=-.6) for a in(-9,15)]
        for a in(-9,15): f.dots((255,214,70),[(X+a+i,68+j) for i in range(-3,4) for j in(0,1)],True); f.dots((255,250,200),[(X+a+i,68) for i in(-1,0,1)],True)
    if part in(None,'armL','armR'):
        # tay phải khổng lồ bọc sắt, tay trái là gàu lò
        for sd,sx,ex,hx_,ey,hy,z_ in((1,X+82,X+112,X+104,172,232,.86),(-1,X-86,X-134,X-128,176,250,1.22)):
            if part and (part=='armR')!=(sd>0): continue
            mu_=.86 if sd>0 else 1.; k=130+sd*10; m=blob(f,[(sx,118,34*z_,32*z_),((sx+ex)/2,148,27*z_,34*z_,-.6*sd),(ex,176+s*sd*.4,25*z_,27*z_),((ex+hx_)/2,206+s*sd*.4,27*z_,34*z_,.2*sd)],B,'skin',k,mul=mu_); patch(f,m,.15,C,k+1,11,-.9); embers(f,m,k+2,.13,11)
            plate([(sx-30,112),(sx-18,90),(sx+8,84),(sx+30,96),(sx+34,122),(sx+10,132),(sx-16,130)],k+3,.8); [spike(f,sx+a*sd,90+abs(a)*.3,-1.57+.5*sd+a*.012*sd,22,6,I,a) for a in(-10,6,20)]; ey_=196+s*sd*.4; sd>0 and plate([(ex-27,ey_-16),(ex+24,ey_-20),(ex+26,ey_+20),(ex-8,ey_+28),(ex-28,ey_+18)],k+5,.8); [boil(f,ex+a,ey_+b,3,I) for a,b in((-20,-8),(18,-11),(-20,13),(18,12))]
            m=blob(f,[(hx_,hy+s*sd*.4,29*z_,25*z_),(hx_-12*z_,hy+14*z_,16*z_,15*z_),(hx_+13*z_,hy+14*z_,16*z_,15*z_)],I if sd>0 else C,'flat' if sd>0 else 'skin',k+7,mul=mu_); embers(f,m,k+8,.07 if sd>0 else .16,10)
            for i in range(4): a=1.57+(i-1.5)*.34; b=(hx_+(i-1.5)*13*z_,hy+20*z_); m1=(b[0]+math.cos(a)*15*z_,b[1]+math.sin(a)*15*z_); f.limb([b,m1],[7*z_,6*z_],I if sd>0 else C,'flat',k+10+i,mul=mu_); f.limb([m1,(m1[0]-sd*2,m1[1]+11)],[5.6*z_,4*z_],I if sd>0 else C,'flat',k+14+i,mul=mu_); spike(f,m1[0]-sd*2,m1[1]+11,1.57+.15*sd,14,4,Q['claw'],i); f.dots(EM[3],[(m1[0]+j,m1[1]) for j in(-2,-1,0,1,2)],True)
    if part in(None,'armL'):
        maw(f,X-124,186+s*-.4,1.35,30,11,9,11,False,B); q=((f.X-X+124)**2/110+(f.Y-186)**2/500)<1; q&=(f.c.sum(-1)<70); f.c[q]=EM[2]; f.e|=q
    if part in(None,'body'):
        for x,y,kk,j in((X+70,108,1,2.4),(X-60,222,2,2.),(X+34,250,3,2.4)):
            f.off(x,y); blob(f,[(x-2,y+6,14,12)],C,'skin',160+kk); zhead(f,x,y,C if kk!=2 else Q['burn'],'plain',164+kk,j); embers(f,(np.hypot(f.X-x,f.Y-y-4)<15)&f.a,170+kk,.05,7)
        for x,y,a_ in((X+92,96,-1.0),(X-46,240,2.6),(X+58,256,.6)): e_=(x+math.cos(a_)*15,y+math.sin(a_)*15); arm(f,(x,y),e_,(e_[0]+math.cos(a_-.6)*14,e_[1]+math.sin(a_-.6)*14),4.4,C,176,1,8)
        # dầu đen nhỏ giọt, xác tro dính trên giáp
        for x,y,L in((X-62,150,30),(X-54,160,22),(X+58,150,26),(X-96,128,24),(X+100,130,28)) if open_ else((X-62,150,30),(X-54,160,22),(X+58,150,26),(X-16,132,14),(X+20,134,18),(X-96,128,24),(X+100,130,28)): [f.line((x+i,y),(x+i,y+L-(i*5)%9),(10,7,11)) for i in range(3)]; f.dots((70,58,78),[(x,y+2),(x,y+3),(x,y+7)])
    return f.done()
def mireborn2(ph=0.,core=0,shut=False,arms=True):
    """The Mireborn: bùn, da thịt và những người nó nuốt vào"""
    W_,H_=640,400; f=F(W_,H_,97); r=Q['drown']; mu=Q['mud']; d=Q['raw']; X=320; s=math.sin(ph)*4; g=392
    # xúc tu, ống xanh nuôi Boss
    for i,(x,P) in enumerate(((-150,[(-190,170),(-250,150),(-262,230)]),(150,[(196,166),(262,140),(268,236)]),(-120,[(-150,80),(-214,70),(-226,150)]),(120,[(156,74),(216,60),(236,140)]))):
        b=tent(f,[(X+x*.75,230)]+[(X+a,y+s*(1 if i%2 else -1)) for a,y in P]+[(X+P[-1][0]*1.04,g)],8.5,8.5,Q['tube'],i+1,.9,n=60,tex='flat'); [f.limb([tuple(b[j]-[5,0]),tuple(b[j]+[5,0])],[5.6,5.6],Q['iron'],'flat',i+8) for j in range(8,56,12)]; [f.dots(Q['tube'][6],[(b[j][0]-3,b[j][1]-2),(b[j][0]-2,b[j][1]-2)],True) for j in range(3,57,4)]
    for i,(x,y,ex,ey,w) in enumerate(((-60,110,-118,12,9),(-20,92,-44,-2+6,7),(40,96,74,8,8),(84,120,150,24,9),(108,150,196,70,8),(-104,150,-190,62,9))): b=tent(f,[(X+x,y),(X+(x*1.5+ex*.2),(y+ey)*.55),(X+ex*.72,ey+s+20),(X+ex,ey+s*(1 if i%2 else -1)+8)],w,1.6,r if i%2 else d,20+i,.82,True,n=44)
    # thân: núi thịt
    m=blob(f,[(X,330,190,70),(X-96,300,92,76,.25),(X+100,300,96,76,-.25),(X-60,232,82,84,.2),(X+64,230,84,84,-.2),(X,176,76,70),(X-46,140,48,44,-.3),(X+50,142,48,42,.3),(X+2,118,42,34),(X-128,262,48,52),(X+134,262,48,52),(X-20,280,56,44),(X+40,286,54,42),(X-84,186,34,38),(X+92,190,34,38)],r,'skin',40,crease=2.2)
    a=patch(f,m&(f.Y>236),.0,mu,42,16,-.4); q=patch(f,m,.75,d,46,19,-.2); e=q&~np.roll(q,-2,0); f.c[e]=Q['flesh'][6]; e=q&~np.roll(q,2,0); f.c[e]=BL[0]; veins(f,m,60,BL[1],5,60); veins(f,m,34,Q['drown'][1],6,50); pits(f,m,X-92,206,26,70,7); pits(f,m,X+104,250,24,60,8); pits(f,m,X+30,120,14,26,9)
    # chỗ rách đang tự khâu lại: sợi thịt bắc ngang
    for x,y,a_,L,w in((X-78,262,.5,34,9),(X+96,206,-.7,30,8),(X+20,312,.1,38,8)):
        c,sn=math.cos(a_),math.sin(a_); u=(f.X-x)*c+(f.Y-y)*sn; v=-(f.X-x)*sn+(f.Y-y)*c; q=(u/L)**2+(v/w)**2; h=(q<1.35)&f.a; f.c[h]=d[4]; h=q<1; f.c[h]=(20,3,8); h=(q<1)&(q>.6); f.c[h]=BL[1]; [f.limb([(x+uu*c-(-w*1.1)*sn,y+uu*sn-w*1.1*c),(x+(uu+3)*c-(w*1.1)*sn,y+(uu+3)*sn+w*1.1*c)],[1.3,1.3],Q['flesh'],'flat',60) for uu in np.arange(-L*.8,L*.85,7)]
    # con mắt người giữa thân
    ex,ey=X+2,184; blob(f,[(ex,ey-26,44,17),(ex,ey+27,42,15),(ex-38,ey,14,22),(ex+38,ey,14,22)],Q['flesh'],'skin',70); q=((f.X-ex)/35)**2+((f.Y-ey)/22)**2; h=q<1.12; f.c[h]=(20,4,8); h=q<1; u=((f.X-ex)*.5+(f.Y-ey))/22; W=np.array([hx('6a5648'),hx('a08c70'),hx('cfc09a'),hx('ece2c0'),hx('fbf6de')],float); f.c[h]=W[np.clip(np.floor(3.4-u*1.5+B8[f.Y.astype(int)%8,f.X.astype(int)%8]*.8),0,4).astype(int)][h]; f.e|=h
    rd=random.Random(2)
    for a_ in np.linspace(0,6.28,26,False):
        x,y=ex+math.cos(a_)*34,ey+math.sin(a_)*21
        for j in range(rd.randint(8,17)): x-=math.cos(a_)*1.1+rd.uniform(-.5,.5); y-=math.sin(a_)*.8+rd.uniform(-.5,.5); X_,Y_=int(x),int(y); f.c[Y_,X_]=(190,52,44) if h[Y_,X_] else f.c[Y_,X_]
    ix,iy=ex+5,ey+3; di=np.hypot(f.X-ix,f.Y-iy); an=np.arctan2(f.Y-iy,f.X-ix); q=h&(di<16); ir=np.array([hx('14281e'),hx('28503a'),hx('46805a'),hx('7ab47e'),hx('b6dca0')],float); f.c[q]=ir[np.clip(np.floor(2.4+np.sin(an*17)*1.0+f.noise(1.5,1.5,72)*.7-(di>13.5)*2),0,4).astype(int)][q]; q=h&(di<7); f.c[q]=(5,4,8); q=h&(np.hypot(f.X-ix+6,f.Y-iy+7)<3.2); f.c[q]=(255,255,250); f.dots((255,255,250),[(ix+5,iy+6),(ix+6,iy+6)],True); [f.line((ex-34+i*7,ey-22-7*math.sin(i/9*3.14)),(ex-36+i*7.4,ey-34-8*math.sin(i/9*3.14)),(14,10,10)) for i in range(11)]
    if shut: m2=blob(f,[(ex-14,ey-3,26,20),(ex+14,ey-2,26,20),(ex,ey+8,30,16)],Q['flesh'],'skin',76); veins(f,m2,9,BL[1],9); [f.line((ex-34+i*1.0,ey+5+3*math.sin(i/68*3.14)),(ex-33+i*1.0,ey+5+3*math.sin((i+1)/68*3.14)),(16,6,8)) for i in range(68)]; f.e[(np.abs(f.X-ex)<46)&(np.abs(f.Y-ey)<34)]=False
    # miệng xé ngang bụng
    if core:  # lồng ngực toác ra, lõi có người co quắp bên trong
        cx,cy=X-4,282; n_=f.noise(9,9,300); q=((f.X-cx)/72)**2+((f.Y-cy)/50)**2+n_*.10; h=(q<1.22)&f.a; f.c[h]=d[np.clip(np.floor(4.2+f.noise(3,3,301)*.8-(f.Y-cy)*.02),1,6).astype(int)][h]; h=q<1; f.c[h]=(16,4,8); f.e[h]=False; h=(q<1)&(q>.74); f.c[h]=BL[1]
        for sd in(-1,1):
            for i in range(5): y=cy-34+i*17; f.limb([(cx+sd*74,y-7),(cx+sd*58,y+2),(cx+sd*(44-abs(i-2)*3),y+9)],[4.4,3.6,2],Q['bone'],'skin',302+i)
        g_=((f.X-cx)/37)**2+((f.Y-cy)/38)**2; P=[hx('3a5410'),hx('7a9a1c'),hx('b8d838'),hx('e6f684'),hx('ffffe0')]
        for t_,i in((1.,0),(.90,1),(.68,2),(.40,3)): u=g_+f.noise(7,7,310)*.04<t_; f.c[u]=P[i]; f.e[u]=True
        fg=np.zeros((H_,W_),np.uint8)
        cv2.circle(fg,(int(cx+6),int(cy-17)),8,1,-1); [cv2.polylines(fg,[np.array(P_,np.int32)],False,1,w_) for P_,w_ in(([(cx+1,cy-12),(cx-8,cy-4),(cx-11,cy+8),(cx-6,cy+18)],11),([(cx-6,cy+19),(cx+13,cy+3)],8),([(cx+13,cy+3),(cx+6,cy+24)],6),([(cx+6,cy+25),(cx+13,cy+27)],4),([(cx-6,cy-4),(cx+4,cy+6),(cx+14,cy-4)],4))]
        fg=fg>0; f.c[fg]=(70,34,22); e=fg&~np.roll(fg,1,0); f.c[e]=(150,96,44); e=fg&~np.roll(fg,-1,1); f.c[e]=(34,14,14); f.e[fg]=True; veins(f,(g_<1)&~fg,9,(160,60,30),7,34,True)
        for a_ in np.linspace(0,6.28,9,False): tent(f,[(cx+math.cos(a_)*36,cy+math.sin(a_)*37),(cx+math.cos(a_+.3)*52,cy+math.sin(a_+.3)*42),(cx+math.cos(a_+.1)*66,cy+math.sin(a_+.1)*47)],3,2,d,330+int(a_*5),n=12)
    else: maw(f,X-6,262,.04,62,17+s*.8,3,19,True)
    maw(f,X+118,300,-.5,24,8,5,9); maw(f,X-134,226,.9,17,6,7,7); core or [drool(f,X-50+i*17,278+(i*7)%5,16+(i*11)%19) for i in range(7)]
    # người bị nuốt: đầu và tay thò ra
    for i,(x,y,sk,kd,j) in enumerate(((X-112,176,'zgrey','plain',2.4),(X+74,132,'skin','hair',2.2),(X-150,300,'drown','bald',2),(X+158,232,'zrot','plain',2.4),(X-40,112,'zgrey','bald',2),(X+66,330,'skin','plain',2.2))):
        f.off(x,y); blob(f,[(x-2,y+7,14,11)],Q['flesh'],'skin',80+i); zhead(f,x,y,Q[sk],kd,84+i*3,j+.5*math.sin(ph+i)); q=(np.hypot(f.X-x,(f.Y-y))<13)&(f.noise(3,5,90+i)+(f.Y-y)*.06>.85)&f.a; f.c[q]=mu[np.clip(np.floor(3+f.noise(2,2,91)),1,6).astype(int)][q]
    for x,y,a_,w in((X-96,150,-2.3,4.4),(X+120,180,-.5,4.4),(X-60,322,2.2,4.2),(X+10,340,1.3,4),(X+176,282,-.2,4.6),(X-176,268,2.9,4.6),(X+22,96,-1.2,3.8)): e_=(x+math.cos(a_)*15,y+math.sin(a_)*15); arm(f,(x,y),e_,(e_[0]+math.cos(a_-.5)*14,e_[1]+math.sin(a_-.5)*14+s*.4),w,Q['zgrey'] if int(x)%2 else Q['drown'],110,1,8)
    for x,y,q in((X-70,150,6),(X-58,162,4),(X-80,164,3.4),(X+132,214,6),(X+144,226,4),(X+122,228,3.2),(X+18,226,4),(X-122,330,6),(X-108,338,4),(X+90,346,5)): boil(f,x,y,q,np.array([hx('1e3008')]+PG+[hx('ffffec')],float),True)
    for x,y,a_,L,w in((X-54,104,-2.0,34,8),(X-22,92,-1.75,30,7),(X+30,92,-1.4,34,8),(X+66,106,-1.05,30,8),(X-92,150,-2.6,26,7),(X+112,154,-.5,26,7)): spike(f,x,y,a_,L,w,Q['bone'],int(x))
    # hai cánh tay bùn khổng lồ chống xuống sàn
    for sd in((1,-1) if arms else ()):
        mu_=.88 if sd>0 else 1.; k=130+sd*20; m=blob(f,[(X+sd*170,222,42,40),(X+sd*212,252+s*.4,40,50,-.5*sd),(X+sd*238,300,38,46),(X+sd*244,346,46,34),(X+sd*196,236,24,30)],r,'skin',k,mul=mu_,crease=2.2); patch(f,m,.1,mu,k+1,13,-.4); q=patch(f,m,1.,d,k+3,13,-.1); veins(f,m,14,BL[1],k,44); pits(f,m,X+sd*222,262,14,30,k); weeds(f,m&(f.Y<290),26,k)
        for i in range(5): x=X+sd*(206+i*19); y=362+abs(i-2)*3; f.limb([(x,y-10),(x+sd*2,y+8),(x+sd*5,y+20)],[10,9,6.4],r,'skin',k+6+i,mul=mu_); f.dots(r[6]*mu_,[(x-3,y-5),(x-2,y-5)]); spike(f,x+sd*5,y+20,1.57-.2*sd,16,5.4,Q['claw'],i)
    # vòng kim loại mắc trong thịt
    b=[(X-30+math.cos(t)*9,328+math.sin(t)*6) for t in np.linspace(.3,5.6,14)]; f.limb(b,[2]*14,Q['steel'],'flat',170); f.dots((255,240,200),[(X-36,323),(X-35,323)])
    weeds(f,m if 0 else f.a&(f.Y<210)&(np.hypot(f.X-ex,(f.Y-ey)*1.4)>50),80,9); return f.done()
if __name__=='__main__':
    S=[bog(1),crawler(.8),spore(1),spitter(1.),slimer(1),burrow(1)]; w=sum(s.w for s in S)+10; im=np.zeros((142,w,3),np.uint8)+np.array([172,172,174],np.uint8); X=2
    for s in S: spr(im,s,X,140-s.h); X+=s.w
    k=im[:,:w//2]; Image.fromarray(k).resize((k.shape[1]*4,k.shape[0]*4),0).save('m1.png'); k=im[:,w//2:]; Image.fromarray(k).resize((k.shape[1]*4,k.shape[0]*4),0).save('m2.png')
    A=[zombie2('bald',1,0,'zgreen','shirt','pants',mut=mutA,size=(134,134),ox=14),zombie2('bald',2,1,'zgrey','red','navy',mut=mutB),zombie2('hair',2.6,2,'zrot','pants','brown',mut=mutC,reach=0),reviver2(1)]; im=np.zeros((222,650,3),np.uint8)+np.array([172,172,174],np.uint8); X=2
    for s in A: spr(im,s,X,220-s.h); X+=s.w
    Image.fromarray(im).resize((1950,666),0).save('m3.png'); im=np.zeros((410,1080,3),np.uint8)+np.array([172,172,174],np.uint8); spr(im,warden(1),0,56); spr(im,mireborn2(1),430,6); Image.fromarray(im).resize((2160,820),0).save('m4.png')

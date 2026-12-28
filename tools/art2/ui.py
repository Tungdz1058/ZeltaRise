from game import *
TH={'night':dict(bg=(12,13,22),pn=(20,22,34),ed=(66,74,94),hi=(126,138,158),ac=(240,132,46),ac2=(120,46,28),tx=(226,224,212),dim=(132,136,152),hp=[(74,16,24),(150,28,30),(206,54,40),(250,122,84)],name='A'),
 'blood':dict(bg=(8,6,10),pn=(16,13,18),ed=(74,64,72),hi=(170,154,150),ac=(200,30,34),ac2=(74,8,18),tx=(232,220,206),dim=(134,122,124),hp=[(60,4,12),(120,12,22),(178,24,30),(236,84,64)],name='B'),
 'plague':dict(bg=(14,15,10),pn=(26,26,17),ed=(84,80,48),hi=(160,150,94),ac=(170,206,44),ac2=(58,76,18),tx=(228,222,186),dim=(146,142,106),hp=[(48,58,14),(96,120,24),(150,184,40),(212,240,110)],name='C')}
def rect(c,x,y,w,h,col): c[max(0,y):y+h,max(0,x):x+w]=col
def panel(c,x,y,w,h,t,seed=0,fill=None,hot=False):
    """khung kim loại sờn: viền 2 lớp, đinh tán, vết xước, rỉ"""
    rd=random.Random(seed+x*7+y); rect(c,x,y,w,h,(4,4,8)); e=t['ac'] if hot else t['ed']; rect(c,x+1,y+1,w-2,h-2,e); rect(c,x+1,y+1,w-2,1,t['hi'] if not hot else tuple(min(255,v+50) for v in e)); rect(c,x+1,y+h-2,w-2,1,tuple(v//2 for v in e)); f=fill or t['pn']; rect(c,x+3,y+3,w-6,h-6,(4,4,8)); rect(c,x+4,y+4,w-8,h-8,f)
    n=noise(h-8,w-8,9,rd.randint(0,999),3) if h>14 and w>14 else None
    if n is not None: a=c[y+4:y+h-4,x+4:x+w-4].astype(float); a[n>1.1]*=1.28; a[n<-1.2]*=.72; c[y+4:y+h-4,x+4:x+w-4]=a.clip(0,255)
    for _ in range((w+h)//14):  # sờn mép
        p=rd.randrange(w-4); L=rd.randint(2,9); yy=rd.choice([y+1,y+2,y+h-2,y+h-3]); c[yy,x+2+p:min(x+w-2,x+2+p+L)]=rd.choice([(4,4,8),R['rust'][2],R['rust'][1]])
    if w>40 and h>26:
        for X,Y in((x+5,y+5),(x+w-7,y+5),(x+5,y+h-7),(x+w-7,y+h-7)): rect(c,X,Y,2,2,t['hi']); c[Y+1,X+1]=(4,4,8)
def smear(c,x,y,r,seed,a=1.):
    H,W=c.shape[:2]; Y,X=np.mgrid[0:H,0:W]; n=noise(H,W,r*.5,seed); m=(np.hypot(X-x,Y-y)/r+n*.16)<.8; rd=random.Random(seed)
    for _ in range(7): dx=int(x+rd.uniform(-.7,.7)*r); L=rd.randint(int(r*.6),int(r*2.2)); w=rd.randint(1,2); m[int(y):int(min(H,y+L)),dx:dx+w]=True; m[int(min(H-3,y+L)):int(min(H,y+L+3)),dx-1:dx+w+1]=True
    b=np.array(R['blood'],np.float32); v=c.astype(np.float32); v[m]=v[m]*(1-a)+b[2]*a; e=m&~np.roll(m,1,0); v[e]=v[e]*(1-a)+b[3]*a; e=m&~np.roll(m,-1,0); v[e]=v[e]*(1-a)+b[1]*a; c[:]=v.astype(np.uint8)
TX=[]
def T(c,xy,s,col,size=16,f='vt',sh=(5,4,10),anchor=None): TX.append((xy,s,tuple(col),size,f,sh,anchor))
def finish(c):
    p=Image.fromarray(c).resize((c.shape[1]*2,c.shape[0]*2),0); d=ImageDraw.Draw(p); d.fontmode='1'
    for (x,y),s,col,size,f,sh,an in TX:
        ft=ImageFont.truetype(HERE+'/vt.ttf',size*2)
        if sh is not None: [d.text((x*2+a,y*2+b),s,font=ft,fill=sh,anchor=an) for a in(-2,0,2) for b in(-2,0,2,4)]
        d.text((x*2,y*2),s,font=ft,fill=col,anchor=an)
    TX.clear(); return p
def bar(c,x,y,w,h,k,rmp,t):
    rect(c,x-2,y-2,w+4,h+4,(4,4,8)); rect(c,x-1,y-1,w+2,h+2,t['ed']); rect(c,x,y,w,h,(12,10,16)); n=int(w*k); rect(c,x,y,n,h,rmp[2]); rect(c,x,y,n,2,rmp[3]); rect(c,x,y+h-3,n,3,rmp[1])
    for i in range(10,w,10): rect(c,x+i,y,1,h,(12,10,16))
    rd=random.Random(3)
    for _ in range(w//12): X=x+rd.randrange(max(1,n)); rect(c,X,y+rd.randint(2,h-2),rd.randint(1,4),1,rmp[1])
FACES=np.array(Image.open('/home/claude/zeltarise/assets/img/faces.png').convert('RGB'))
def face(i,st,j=0):
    f=FACES[i*64:(i+1)*64,j*64:(j+1)*64].astype(np.float32)/255; y,x=np.mgrid[0:64,0:64]; b=np.tile(np.array([[0,2],[3,1]])/4-.375,(32,32)); k=np.clip(np.floor((1.18-x/64*.95-y/64*.18)*6+b*1.0)/6,.10,1.12)[...,None]; rim=((x>44)&(lumf(f)>.16))[...,None]*np.array({'night':(.10,.16,.28),'blood':(.30,.02,.04),'plague':(.14,.24,.03)}[st]); o=f*k*np.array([1.05,.95,.92])+rim*.9
    n=noise(64,64,5,i,2)>1.35; o[n]*=.72; g=G[st][0]; return g(np.clip(o,0,1),np.zeros((64,64),bool))
def grade(c,a,st): o=G[st][0]((c.astype(np.float32)/255*1.05).clip(0,1),np.zeros(a.shape,bool)); return o
def spr(c,s,x,y,st=None,k=1,flip=False,mul=1.):
    col=s.c if st is None else grade(np.pad(s.c,((0,s.h%2),(0,s.w%2),(0,0))),np.zeros((s.h+s.h%2,s.w+s.w%2),bool),st)[:s.h,:s.w]; col=np.where(s.e[...,None],s.c,col); a=s.a
    if flip: col,a=col[:,::-1],a[:,::-1]
    if k!=1: col=np.repeat(np.repeat(col,k,0),k,1); a=np.repeat(np.repeat(a,k,0),k,1)
    H,W=c.shape[:2]; h,w=a.shape; x0,y0=max(0,x),max(0,y); x1,y1=min(W,x+w),min(H,y+h); m=a[y0-y:y1-y,x0-x:x1-x]; c[y0:y1,x0:x1][m]=(col[y0-y:y1-y,x0-x:x1-x][m]*mul).clip(0,255)
def icon(k):
    c=Cv(40,32)
    if k in('rifle','smg','shotgun'): g=gunrow(k); paste(c,g,2,9)
    if k=='med': c.poly([(6,9),(33,9),(33,27),(6,27)],R['white'],sh=3); c.poly([(14,5),(25,5),(25,8),(23,8),(23,7),(16,7),(16,8),(14,8)],R['steel'],sh=0); c.poly([(18,12),(21,12),(21,24),(18,24)],R['blood'],sh=0,base=3,line=False); c.poly([(13,16),(26,16),(26,20),(13,20)],R['blood'],sh=0,base=3,line=False); c.line((6,24),(12,27),R['blood'][2]); c.dot(R['blood'][3],(30,12),(31,12),(31,13),(30,15)); c.dot(R['rust'][2],(8,25),(9,25),(8,24))
    if k=='nade':
        y,x=np.mgrid[0:32,0:40]; c.put(((x-19)/7.5)**2+((y-19)/9.)**2<=1,R['olive'],sh=4)
        for i in range(12,28,4): c.line((13,i),(25,i),R['olive'][0],c.a)
        for i in(15,19,23): c.line((i,12),(i,27),R['olive'][0],c.a)
        c.poly([(16,7),(22,7),(22,11),(16,11)],R['steel'],sh=1); c.poly([(22,6),(27,9),(29,18),(27,18),(25,11),(20,8)],R['steel'],sh=1); c.put(np.abs(np.hypot(x-12,y-7)-3)<.8,R['yellow'],sh=0)
    if k=='fire': c.poly([(15,14),(23,14),(25,18),(25,28),(13,28),(13,18)],R['olive'],sh=3); c.poly([(17,9),(21,9),(21,14),(17,14)],R['olive'],sh=1); c.poly([(16,7),(22,7),(22,10),(16,10)],R['tan'],sh=1); c.poly([(17,8),(19,0),(23,4),(22,8)],[hx('a01c10'),hx('e05818'),hx('fcae38'),hx('fff2a8'),hx('fff2a8')],sh=1,em=True); c.poly([(14,20),(24,20),(24,24),(14,24)],R['tan'],sh=0,base=3)
    if k=='mine':
        y,x=np.mgrid[0:32,0:40]; c.put(((x-19)/14.)**2+((y-20)/8.)**2<=1,R['steel'],sh=3); c.put(((x-19)/10.)**2+((y-17)/5.)**2<=1,R['olive'],sh=2); c.put(((x-19)/4.)**2+((y-15)/2.6)**2<=1,R['red'],sh=1,em=True)
        for X in(7,31): c.poly([(X-2,20),(X+2,20),(X+2,24),(X-2,24)],R['yellow'],sh=1)
    if k=='vest': c.poly([(9,6),(14,4),(16,9),(23,9),(25,4),(30,6),(31,14),(30,28),(9,28),(8,14)],R['olive'],sh=3); [c.poly([(X,18),(X+5,18),(X+5,24),(X,24)],R['tan'],sh=1) for X in(10,17,24)]; c.line((9,14),(30,14),R['olive'][0]); c.poly([(18,10),(27,10),(27,13),(18,13)],R['dark'],sh=0); c.dot(R['steel'][4],(20,11),(21,11),(23,11),(24,11))
    if k=='ammo': c.poly([(6,12),(33,12),(33,28),(6,28)],R['olive'],sh=3); c.poly([(6,9),(33,9),(33,13),(6,13)],R['olive'],sh=1,base=3); [c.poly([(X,4),(X+2,4),(X+2,10),(X,10)],R['yellow'],sh=1) for X in(10,14,18,22,26)]; c.poly([(11,17),(27,17),(27,22),(11,22)],R['yellow'],sh=0,base=2); c.dot(INK,(13,19),(15,19),(17,19),(19,19),(21,19),(13,20),(17,20))
    if k=='core':
        y,x=np.mgrid[0:32,0:40]; c.put(np.hypot(x-19,y-16)<=9,[hx('7a1808'),hx('c84414'),hx('f88428'),hx('fcc858'),hx('fff6c8')],sh=4,em=True); [c.put(c.limb(p,[1.6,1.2,1]),R['dark'],sh=1) for p in ([(9,29),(7,16),(14,3)],[(30,29),(32,16),(25,3)],[(19,30),(17,22),(19,18)])]
    return c.outline()
def hud(c,st):
    t=TH[st]; panel(c,10,456,292,74,t,1); rect(c,17,462,64,62,(4,4,8)); c[462:524,18:80]=face(0,st)[:62,:62]; T(c,(90,461),'FORT',t['ac'],16); T(c,(292,461),'96/140',t['tx'],16,anchor='ra'); bar(c,91,480,200,13,.69,t['hp'],t); bar(c,91,500,132,6,.84,[(20,40,70),(36,72,112),(66,118,160),(150,200,220)] if st!='blood' else [(40,38,44),(70,66,72),(120,112,114),(190,180,176)],t); T(c,(230,496),'Thể lực',t['dim'],16)
    smear(c,774,457,14,5)
    for i,(k,ky,n) in enumerate((('med','F','2'),('nade','G','3'),('mine','4','1'))):
        x=314+i*52; panel(c,x,484,48,46,t,i); spr(c,icon(k),x+3,489,st); T(c,(x+6,484),ky,t['ac'],16); T(c,(x+43,512),n,t['tx'],16,anchor='ra')
    panel(c,766,456,184,74,t,2); spr(c,icon('rifle'),776,466,st,2); T(c,(940,466),'24',t['tx'],32,anchor='ra'); T(c,(940,496),'/160',t['dim'],16,anchor='ra'); T(c,(778,510),'Súng trường',t['dim'],16)
    s='TẦNG 1  KHO HÀNG'; T(c,(480,10),s,t['tx'],32,anchor='ma'); T(c,(480,42),'Còn 2 cầu dao chưa bật',t['ac'],16,anchor='ma'); rect(c,360,62,240,1,t['ed']); rect(c,440,61,80,3,t['ac'])
    for i,(n,j,k) in enumerate((('Bucker',2,.42),('Kenza',1,.8),('Renna',3,1.))): y=14+i*32; bar(c,14,y+16,86,5,k,t['hp'],t); T(c,(14,y),n,t['tx'],16)
    T(c,(946,10),'340 PC',R['yellow'][4] if st!='blood' else t['tx'],16,anchor='ra')
def title(c,cx,y,t,size=92,f='dirt',seed=2):
    im=Image.new('L',(960,size*2),0); d=ImageDraw.Draw(im); d.fontmode='1'; ft=ImageFont.truetype(HERE+'/vt.ttf',size); d.text((480,size//4),'ZELTARISE',font=ft,fill=255,anchor='ma'); m=np.array(im)>0; ys=np.nonzero(m.any(1))[0]; xs=np.nonzero(m.any(0))[0]; y0,y1=ys[0],ys[-1]; rd=random.Random(seed); n=noise(*m.shape,7,seed,3); m&=n<2.0
    dr=np.zeros_like(m)
    for _ in range(20):
        X=rd.randint(xs[0]+3,xs[-1]-4); col=np.nonzero(m[:,X])[0]
        if len(col): Y=col[-1]; L=int(abs(rd.gauss(0,1))*size*.24)+4; w=rd.choice([1,2,2,3]); dr[Y:Y+L,X:X+w]=True; dr[Y+L:Y+L+3,X-1:X+w+1]=True
    a=m|dr; h=np.mgrid[0:m.shape[0],0:m.shape[1]][0]; k=(h-y0)/(y1-y0); lv=np.clip(np.round(3.4-k*2.4+n*.32),0,4).astype(int); P=np.array(t,np.uint8); col=P[lv]; hi=m&~np.roll(m,1,0); col[hi]=P[4]; lo=m&~np.roll(np.roll(m,-2,0),-1,1); col[lo]=P[0]; col[dr&~m]=P[1]
    sh=np.zeros_like(a)
    for dx in range(-2,4):
        for dy in range(-2,5): sh|=np.roll(np.roll(a,dy,0),dx,1)
    y=y-y0; r=c[y+y0-4:y+m.shape[0]] if y+m.shape[0]<=c.shape[0] else None; H=m.shape[0]; ox=cx-480
    for M,C in((sh,np.zeros_like(col)+np.array([5,3,8],np.uint8)),(a,col)):
        yy,xx=np.nonzero(M); Y=yy+y; X=xx+ox; ok=(Y>=0)&(Y<c.shape[0])&(X>=0)&(X<c.shape[1]); c[Y[ok],X[ok]]=C[yy[ok],xx[ok]]

# ---------- tranh menu ----------
def zsil(h,seed,face_=True):
    """zombie nhìn chính diện, bóng đen viền sáng"""
    rd=random.Random(seed); w=int(h*.95); c=Cv(w,h); X=w/2; k=h/110.; lean=rd.uniform(-5,5)*k; D=[(6,4,8),(10,6,11),(15,9,15),(24,12,18),(38,16,22)]
    hy=20*k+rd.uniform(0,8)*k; arms=rd.choice(['up','fwd','down','one'])
    for sd in(-1,1): c.put(c.limb([(X+sd*7*k,64*k),(X+sd*(9+rd.uniform(-2,3))*k,86*k),(X+sd*(9+rd.uniform(-2,4))*k,109*k)],[7*k,5.5*k,4.5*k]),D,sh=2)
    m=c.poly([(X-16*k+lean*.5,40*k),(X-8*k+lean,33*k),(X+8*k+lean,33*k),(X+16*k+lean*.5,40*k),(X+12*k,68*k),(X-12*k,68*k)],D,sh=3)
    for i in range(int(-11*k),int(12*k),max(2,int(3*k))): c.line((X+i,68*k),(X+i,(68+rd.uniform(2,10))*k),D[1])
    for sd in(-1,1):
        a=arms if arms!='one' else ('up' if sd<0 else 'down'); s0=(X+sd*15*k+lean*.5,42*k); 
        e,hn={'up':((X+sd*(24+rd.uniform(-4,3))*k,30*k),(X+sd*(20+rd.uniform(-6,6))*k,(6+rd.uniform(0,8))*k)),'fwd':((X+sd*21*k,56*k),(X+sd*(12+rd.uniform(-3,3))*k,(50+rd.uniform(-5,5))*k)),'down':((X+sd*20*k,58*k),(X+sd*(22+rd.uniform(-2,3))*k,76*k))}[a]
        c.put(c.limb([s0,e,hn],[4.6*k,3.6*k,2.7*k]),D,sh=1,base=2 if a!='fwd' else 3); dy=-1 if a=='up' else 1
        for i in(-1,0,1): c.line(hn,(hn[0]+i*3.2*k,hn[1]+dy*(6-abs(i))*k),D[3])
    hx_=X+lean*1.5; y,x=np.mgrid[0:h,0:w]; t=lean*.02; m=((x-hx_)/(8.4*k))**2+((y-hy)/(10.5*k))**2<=1; c.put(m,D,sh=2,base=2); m=c.poly([(hx_-6*k,hy+4*k),(hx_+6*k,hy+4*k),(hx_+4.5*k,hy+(14+rd.uniform(0,4))*k),(hx_-4.5*k,hy+(14+rd.uniform(0,4))*k)],D,sh=1)
    if rd.random()<.55: 
        for _ in range(7): q=rd.uniform(-8,8)*k; c.line((hx_+q,hy-8*k),(hx_+q*1.25,hy+rd.uniform(-2,10)*k),D[0])
    if face_:
        r=max(1,int(round(1.3*k)))
        for sd in(-1,1): ex,ey=int(hx_+sd*3.6*k),int(hy); c.c[ey-r-1:ey+r+2,ex-r-1:ex+r+2]=(3,2,5); c.c[ey:ey+r,ex:ex+r]=(255,214,120); c.e[ey:ey+r,ex:ex+r]=True
        my=int(hy+6*k); mw=int(3.4*k); mh=int((3+rd.uniform(0,3))*k); c.c[my:my+mh,int(hx_)-mw:int(hx_)+mw]=(4,1,4)
        for i in range(-mw,mw,2): c.dot((150,134,104),(int(hx_)+i,my),(int(hx_)+i+1,my+mh-1))
    return c
def rim(c,col,k=1,dirs=((1,0),(-1,0),(0,1)),col2=None):
    a=c.a; m=np.zeros_like(a)
    for dx,dy in dirs: m|=a&~np.roll(np.roll(a,dy*k,0),dx*k,1)
    c.c[m&~c.e]=col; return c
def back(who,h=170):
    """nhân vật nhìn từ sau lưng"""
    k=h/170.; w=int(130*k); c=Cv(w,h); X=w/2; P=lambda *p:[(X+x*k,y*k) for x,y in p]; lw=lambda *a:[v*k for v in a]
    W=dict(fort=25,kenza=19,bucker=23,renna=16)[who]; T=R[{'fort':'orange','kenza':'teal','bucker':'red','renna':'yellow'}[who]]; L=R[{'fort':'navy','kenza':'dark','bucker':'brown','renna':'blue'}[who]]; B=R['dark'] if who!='renna' else R['brown']; sk=R['brownskin' if who=='fort' else 'skin']
    for sd in(-1,1):
        q=dict(fort=13,kenza=10,bucker=12,renna=8)[who]; c.put(c.limb(P((sd*q*.8,94),(sd*(q+2),124),(sd*(q+3),154)),lw(11.5 if who in('fort','bucker') else 9.5,9,7)),L,sh=4); c.line(*P((sd*(q+2)-5,122),(sd*(q+2)+4,124)),L[1]); c.line(*P((sd*(q+2)-6,136),(sd*(q+2)+3,139)),L[1]); c.line(*P((sd*q-6,108),(sd*q+2,104)),L[1]); c.poly(P((sd*(q+3)-8,146),(sd*(q+3)+8,146),(sd*(q+4)+9,168),(sd*(q+4)-9,168)),B,sh=3); c.line(*P((sd*(q+3)-8,150),(sd*(q+3)+7,150)),B[3]); c.line(*P((sd*(q+4)-9,165),(sd*(q+4)+9,165)),B[0])
    m=c.poly(P((-W,54),(-W+7,46),(W-7,46),(W,54),(W-3,76),(W-5,98),(-W+5,98),(-W+3,76)),T,sh=6); c.line(*P((-W+6,78),(-W+14,86)),T[1],m); c.line(*P((W-14,84),(W-7,74)),T[1],m); c.line(*P((0,50),(0,96)),T[1],m); c.line(*P((-6,90),(3,94)),T[1],m)
    for sd in(-1,1):
        g=c.limb(P((sd*(W-1),55),(sd*(W+7),76),(sd*(W-1),92)),lw(8.5,7,5.2)); c.put(g,T if who!='bucker' else T,sh=3); 
        if who=='bucker': c.put(c.limb(P((sd*(W+6),72),(sd*(W-1),92)),lw(7,5)),sk,sh=2)
        c.line(*P((sd*(W+7)-5,70),(sd*(W+7)+4,72)),T[1],g)
    if who=='fort':
        H=R['hivis']
        for x in(-15,15): c.poly(P((x-2,47),(x+2,47),(x+2,97),(x-2,97)),H,sh=1,line=False)
        c.poly(P((-W+3,80),(W-3,80),(W-3,85),(-W+3,85)),H,sh=2,line=False); b=R['olive']; c.poly(P((-15,50),(15,50),(17,80),(-17,80)),b,sh=4); c.poly(P((-15,50),(15,50),(15,60),(-15,60)),b,sh=2,base=3); c.poly(P((-18,42),(18,42),(18,50),(-18,50)),R['tan'],sh=2); [c.line(*P((x,60),(x,68)),R['brown'][3]) for x in(-8,8)]; c.poly(P((-9,66),(9,66),(9,77),(-9,77)),b,sh=2)
    if who=='kenza': b=R['steel']; c.poly(P((-13,50),(13,50),(13,84),(-13,84)),b,sh=4); c.poly(P((-9,54),(9,54),(9,66),(-9,66)),R['dark'],sh=1); [c.dot(R['glass'][3],(int(X+x*k),int(58*k)),(int(X+x*k)+1,int(58*k)),em=True) for x in(-6,-2)]; c.dot(R['pus'][3],(int(X+5*k),int(58*k)),(int(X+5*k),int(62*k)),em=True); c.line(*P((10,50),(12,10)),b[2]); c.line(*P((11,50),(13,10)),b[1]); c.dot(R['red'][4],(int(X+12*k),int(9*k)),(int(X+13*k),int(9*k)),(int(X+12*k),int(8*k)),em=True); c.line(*P((-9,72),(9,72)),b[0]); c.line(*P((-9,76),(9,76)),b[0])
    if who=='bucker': c.put(c.limb(P((-24,34),(20,96)),lw(2.6,2.6)),R['wood'],sh=1); c.poly(P((-38,28),(-20,20),(-15,34),(-30,46)),R['steel'],sh=3); c.line(*P((-38,28),(-30,46)),R['steel'][4]); c.put(c.limb(P((18,48),(-14,94)),lw(3.6,3.6)),R['brown'],sh=2); [c.poly(P((16-i*6-1,50+i*8.6),(16-i*6+3,52+i*8.6),(16-i*6+1,57+i*8.6),(16-i*6-3,55+i*8.6)),R['red'],sh=1) for i in range(6)]
    if who=='renna': c.put(c.limb(P((12,44),(-12,92)),lw(3,3)),R['dark'],sh=1); c.poly(P((-15,44),(15,44),(17,54),(0,60),(-17,54)),R['red'],sh=3); c.poly(P((4,56),(10,56),(13,76),(6,74)),R['red'],sh=2)
    c.poly(P((-W+4,94),(W-4,94),(W-4,101),(-W+4,101)),R['brown'],sh=2,base=1); [c.poly(P((x-5,97),(x+5,97),(x+5,108),(x-5,108)),R['tan'],sh=2) for x in(-W+9,0,W-9)]
    # đầu
    c.put(c.limb(P((0,46),(0,40)),lw(6.5,6.5)),sk,sh=2,base=1); y,x=np.mgrid[0:h,0:w]; E=lambda cx,cy,rx,ry:((x-X-cx*k)/(rx*k))**2+((y-cy*k)/(ry*k))**2<=1
    if who=='fort': c.put(E(0,30,12,13),sk,sh=3,base=1); c.put(E(0,34,11,8),R['dark'],sh=2); m=c.put(E(0,20,16.5,14)&(y<25*k),R['white'],sh=5); c.poly(P((-18,23),(18,23),(18,26),(-18,26)),R['white'],sh=1,base=1); c.line(*P((0,6),(0,23)),R['white'][1],m); c.line(*P((-6,8),(-7,23)),R['white'][3],m); c.poly(P((-5,25),(5,25),(5,29),(-5,29)),R['dark'],sh=0)
    if who=='kenza':
        c.put(E(0,32,11,12),sk,sh=2,base=1); H=R['hairk']; c.put(E(0,25,14,14.5),H,sh=4); rd=random.Random(4)
        for i in range(15): a=-2.95+i*2.75/14; r_=rd.uniform(19,26); c.poly(P((math.cos(a-.17)*12,24+math.sin(a-.17)*12),(math.cos(a+.17)*12,24+math.sin(a+.17)*12),(math.cos(a)*r_,22+math.sin(a)*r_*.92)),H,sh=1,line=False)
        for i in range(-3,4): c.line(*P((i*3.6,14+abs(i)),(i*4,38)),H[1] if i%2 else H[3]); 
        c.poly(P((-14,24),(14,24),(14,28),(-14,28)),R['brown'],sh=1)
    if who=='bucker':
        H=R['hairb']; c.put(E(0,33,12,12),sk,sh=2,base=1); m=c.put(E(0,25,14,15),H,sh=4); [c.line(*P((i*3.4,12+abs(i)),(i*3.8,38)),H[1] if i%2 else H[3],m) for i in range(-3,4)]; c.poly(P((-14.5,20),(14.5,20),(14.5,26),(-14.5,26)),R['white'],sh=2); c.poly(P((2,22),(9,30),(13,44),(9,45),(4,32)),R['white'],sh=2); c.poly(P((0,22),(3,34),(0,46),(-4,45),(-2,32)),R['white'],sh=2,base=3); c.dot(R['blood'][3],(int(X+9*k),int(34*k)),(int(X+10*k),int(36*k)))
    if who=='renna':
        H=R['hairg']; c.put(E(0,33,10.5,11),sk,sh=2,base=1); m=c.put(E(0,24,13.5,15),H,sh=4); [c.line(*P((i*3.2,12+abs(i)),(i*.9,24)),H[1] if i%2 else H[3],m) for i in range(-4,5)]; c.poly(P((-5,18),(5,18),(4,24),(-4,24)),R['yellow'],sh=1); m=c.poly(P((-5,23),(5,23),(9,40),(7,60),(1,74),(-4,58),(-7,40)),H,sh=3); [c.line(*P((i*2.5,26),(i*3+1,56)),H[1] if i%2 else H[3],m) for i in(-1,0,1)]
    return c.outline()
def bossil(h=330):
    c=Cv(420,h); D=[(7,3,7),(13,6,11),(22,9,15),(38,13,18),(60,20,24)]; X=210; k=h/330.
    y,x=np.mgrid[0:h,0:420]; f=lambda *p:[(X+a*k,b*k) for a,b in p]
    for sd in(-1,1): c.put(c.limb(f((sd*46,210),(sd*54,270),(sd*56,328)),[44*k,34*k,30*k]),D,sh=6)
    c.poly(f((-98,96),(-60,58),(0,44),(70,60),(104,100),(84,170),(66,232),(-66,232),(-84,170)),D,sh=14)
    for cx,cy,rx,ry in((-52,70,44,30),(48,66,40,28),(-20,50,30,20)): c.put(((x-X-cx*k)/(rx*k))**2+((y-cy*k)/(ry*k))**2<=1,D,sh=7)
    for bx,by,tx,ty in((-84,60,-116,6),(-60,46,-82,-2),(-34,36,-44,2),(64,46,88,-2),(88,62,122,10)): c.poly(f((bx-9,by+8),(bx+9,by+4),(tx,ty)),[(20,14,16),(34,24,24),(60,46,42),(96,76,62),(140,112,86)],sh=2)
    m=c.put(c.limb(f((-96,100),(-136,170),(-112,250)),[42*k,36*k,42*k]),D,sh=10); m=c.put(c.limb(f((96,104),(130,176),(116,240)),[34*k,28*k,26*k]),D,sh=8)
    for i in range(4): c.poly(f((-140+i*17,278),(-128+i*17,278),(-138+i*18,316-i%2*6)),[(20,14,16),(34,24,24),(60,46,42),(110,86,68),(160,128,98)],sh=2); c.line(*f((104+i*9,258),(106+i*11,286)),D[4]); c.line(*f((105+i*9,258),(107+i*11,286)),D[3])
    for p in(((-80,90),(-60,130)),((-60,130),(-74,180)),((70,84),(60,120)),((-20,60),(-36,96)),((-36,96),(-22,120)),((40,190),(60,220)),((-130,140),(-120,190))): c.line(*f(*p),(70,16,20)); c.line(f(p[0])[0],f(p[1])[0],(70,16,20))
    p=c.poly(f((-44,104),(46,100),(50,176),(-42,182)),[(10,8,12),(20,18,24),(32,30,36),(50,46,50),(84,76,74)],sh=6); [c.poly(f((a-3,b-3),(a+3,b-3),(a+3,b+3),(a-3,b+3)),R['steel'],sh=1) for a,b in((-36,112),(38,108),(42,168),(-34,174))]
    for r,col in((26,'0a0608'),(22,'7a1408'),(18,'c83c10'),(13,'f88024'),(8,'fcc85c'),(4,'fff6d0')): q=np.hypot(x-X-2*k,y-140*k)<=r*k; c.c[q]=hx(col); c.e[q]=r<25
    [c.poly(f((-20+a,116),(-17+a,116),(-17+a,164),(-20+a,164)),D,sh=0,line=False,lit=False) for a in(8,22,36)]
    hy=52; c.put(((x-X-4*k)/(25*k))**2+((y-hy*k)/(29*k))**2<=1,D,sh=6,base=3); c.poly(f((-26,44),(-22,24),(4,16),(30,24),(34,44)),R['dark'],sh=4)
    for sd in(-1,1): q=((x-X-(4+sd*10)*k)/(6.5*k))**2+((y-54*k)/(4.5*k))**2<=1; c.c[q]=(4,2,4); q=((x-X-(4+sd*10)*k)/(3.6*k))**2+((y-54*k)/(2.2*k))**2<=1; c.c[q]=(255,70,30); c.e|=q; q=((x-X-(4+sd*10)*k)/(1.6*k))**2+((y-54*k)/(1.2*k))**2<=1; c.c[q]=(255,220,150)
    q=c.mask(f((-14,66),(22,66),(18,86),(-10,86))); c.c[q]=(6,1,4); [c.poly(f((-13+i*6,66),(-9+i*6,66),(-11+i*6,73)),R['bone'],sh=0,line=False) for i in range(6)]; [c.poly(f((-10+i*6,86),(-6+i*6,86),(-8+i*6,79)),R['bone'],sh=0,line=False) for i in range(5)]
    return c
MC={'night':dict(sky=[(9,8,16),(26,12,22),(66,18,26),(132,32,28),(214,84,40),(252,176,96)],rim=(236,96,48),floor=(150,46,34),cold=(70,96,140)),
 'blood':dict(sky=[(5,3,8),(20,5,12),(62,8,18),(128,16,26),(196,34,34),(240,112,84)],rim=(228,48,44),floor=(150,16,26),cold=(110,104,112)),
 'plague':dict(sky=[(10,12,8),(24,30,12),(52,68,16),(96,124,26),(156,186,48),(220,238,130)],rim=(186,224,62),floor=(92,116,30),cold=(120,108,60))}
def keyart(st,W=960,H=540):
    M=MC[st]; S=np.array(M['sky'],np.float32); y,x=np.mgrid[0:H,0:W].astype(np.float32); B=np.tile(np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16-.5,(H//4+1,W//4+1))[:H,:W]; cx,cy,hz=640,250,366
    n=noise(H,W,120,3,4); d=np.hypot((x-cx)/1.25,(y-cy)); v=np.clip(4.6-d/62+n*.55,0,5); a=np.arctan2(y-cy,x-cx); v+=(np.sin(a*17+n*.8)>.62)*np.clip(1-d/430,0,1)*.7; i=np.clip(np.floor(v+.5+B*.9),0,5).astype(int); c=S[i]
    # khung nhà xưởng, cổng thép mở
    dk=np.array(M['sky'][0],np.float32); m2=np.array(M['sky'][1],np.float32)
    g=(np.abs(x-cx)<236)&(y>18); wall=~g; c[wall]=dk*1.05; t=wall&(((x.astype(int)-8)%46<3)|((y.astype(int)+6)%62<3)); c[t]=dk*.5; t=wall&(noise(H,W,14,8,3)>1.1); c[t]=c[t]*1.35
    for sx in(-1,1):
        X0=cx+sx*236; e=(np.abs(x-X0-sx*7)<9); c[e]=dk*.7; e=(np.abs(x-X0)<2); c[e]=S[4]; e=(np.abs(x-X0-sx*3)<1.5); c[e]=S[2]
        for yy in range(30,hz,40): q=(np.abs(x-X0-sx*8)<4)&(np.abs(y-yy)<2); c[q]=m2*1.6
    q=(y<20)&(np.abs(x-cx)<246); c[q]=dk*.8; q=(np.abs(y-20)<2)&(np.abs(x-cx)<236); c[q]=S[3]
    for xx in range(int(cx-220),int(cx+230),44): q=(np.abs(x-xx)<5)&(y>20)&(y<20+7+5*((xx//44)%2)); c[q]=dk*.7
    for x0,x1,L in((420,540,70),(560,690,46),(700,840,84),(470,800,30)):  # xích, cáp
        X=np.arange(x0,x1); Y=22+L*(1-((X-(x0+x1)/2)/((x1-x0)/2))**2); 
        for a_,b_ in zip(X,Y): c[int(b_):int(b_)+2,a_]=dk*.5
    C=Cv(W,H); C.c=np.clip(c,0,255).astype(np.uint8)
    # sàn
    f=y>=hz; k=(y-hz)/(H-hz+1); refl=np.clip(4.0-np.abs(x-cx)/(70+k*330)*2.2-k*1.7+noise(H,W,30,6,3)*.45,0,5); ii=np.clip(np.floor(refl+.5+B*.9),0,4).astype(int); F=S*.62; F[0]=dk*.9; c2=F[ii]; persp=np.zeros((H,W),bool)
    for q in range(-16,17): X=cx+q*34*(1+k*5.2); persp|=f&(np.abs(x-X)<.5+k)
    for r in range(8): persp|=f&(np.abs(y-hz-(r/8)**1.7*(H-hz))<.7+k); 
    c2[persp]=c2[persp]*.5; C.c[f]=np.clip(c2,0,255)[f].astype(np.uint8)
    b=bossil(338); rim(b,M['rim'],2); rim(b,tuple(min(255,int(v*1.25)) for v in M['rim']),1); 
    b.c=np.where(b.e[...,None],b.c,(b.c*.9).astype(np.uint8)); paste(C,b,cx-210,hz-318)
    hzf=(noise(H,W,60,12,3)*.7+(y-hz+60)/60)>.4; hzf&=(y<hz+10)&(np.abs(x-cx)<234)&(y>hz-120); q=hzf&((x.astype(int)+y.astype(int))%2==0); C.c[q]=(C.c[q]*.45+S[2]*.55).astype(np.uint8)
    rd=random.Random(7); rows=[(9,86,hz+2,.62),(9,104,hz+12,.75),(8,124,hz+26,1.)]
    for r,(n_,h,by,mu) in enumerate(rows):
        for j in range(n_):
            X=cx-222+(j+.5)*444/n_+rd.uniform(-13,13); z=zsil(int(h*rd.uniform(.92,1.08)),r*50+j); z.c=np.where(z.e[...,None],z.c,(z.c*mu+np.array(M['sky'][1])*(1-mu)*.9)).astype(np.uint8); rim(z,tuple(int(v*(.55+.2*r)) for v in M['rim']),1,((1,0),(-1,0),(0,1))); paste(C,z,int(X-z.w/2),int(by-z.h))
    pl=C.c.copy(); pool(pl,560,452,46,31,.28,(60,10)); pool(pl,800,470,30,8,.28); C.c=np.where((np.abs(pl.astype(int)-C.c).sum(-1)>0)[...,None],pl,C.c)
    for who,X,by in(('renna',476,534),('fort',590,540),('bucker',712,540),('kenza',822,534)):
        s=back(who,176); base=s.c.astype(np.float32); yy,xx=np.mgrid[0:s.h,0:s.w]; b2=np.tile(np.array([[0,2],[3,1]])/4-.375,(s.h//2+1,s.w//2+1))[:s.h,:s.w]; cold=np.array(M['cold'],np.float32)/255; k2=np.clip(np.floor((.86-.25*xx/s.w-.12*yy/s.h)*7+b2)/7,.2,1)[...,None]; o=base*(k2*(.40+.62*cold)); 
        s.c=np.where(s.e[...,None],s.c,np.clip(o,0,255)).astype(np.uint8); rim(s,tuple(int(v*.8) for v in M['rim']),2,((1,0),(-1,0),(0,1))); rim(s,tuple(min(255,int(v*1.2)) for v in M['rim']),1,((1,0),(-1,0),(0,1)))
        q=(np.abs(x-X)<(26+(y-by+14)*.8))&(y>by-10)&f; C.c[q]=(C.c[q]*.35).astype(np.uint8); paste(C,s,X-s.w//2,by-s.h)
    # tàn lửa, tối dần về trái
    for _ in range(150): X,Y=rd.randint(300,955),int(abs(rd.gauss(0,1))*150+40); 
    rs=random.Random(5)
    for _ in range(130):
        X,Y=int(rs.gauss(cx,190)),rs.randint(20,520); s=rs.choice([1,1,1,2]); 
        if 2<X<W-3: C.c[Y:Y+s,X:X+s]=S[rs.choice([4,5,5])]
    o=C.c.astype(np.float32); k=np.clip((430-x)/230+B*.12,0,1); k=np.floor(k*6)/6; o=o*(1-k[...,None]*.86); return np.clip(o,0,255).astype(np.uint8)
def button(c,x,y,w,s,t,hot=False,sub=None):
    panel(c,x,y,w,30,t,len(s),fill=t['ac2'] if hot else t['pn'],hot=hot); T(c,(x+16,y+6),s,(255,246,226) if hot else t['tx'],16)
    if hot: c[y+10:y+20,x-10:x-8]=t['ac']; c[y+12:y+18,x-8:x-6]=t['ac']; c[y+14:y+16,x-6:x-4]=t['ac']
    if sub: T(c,(x+w-12,y+6),sub,t['dim'],16,anchor='ra')
TT={'night':[(66,20,16),(130,44,24),(196,84,34),(240,142,56),(255,214,140)],'blood':[(40,4,10),(92,8,18),(150,16,24),(204,40,36),(255,190,160)],'plague':[(34,44,10),(76,98,20),(124,154,34),(176,210,56),(242,255,170)]}
def menu(st):
    t=TH[st]; c=keyart(st); title(c,212,34,TT[st],56); T(c,(46,122),'Đấu trường sinh tồn cho 4 người',t['dim'],16)
    for i,(s,h,q) in enumerate((('Tạo phòng',True,None),('Vào phòng',False,'IP Radmin'),('Chơi một mình',False,None),('Cốt truyện',False,'14/33'),('Cài đặt',False,None),('Thoát',False,None))): button(c,46,152+i*36,232,s,t,h,q)
    panel(c,34,384,258,132,t,9); T(c,(48,392),'PHÒNG CHỜ',t['ac'],16); T(c,(280,392),'3/4',t['tx'],16,anchor='ra')
    for i,(n,j,s,k) in enumerate((('Fort',0,'Chủ phòng',1),('Bucker',2,'Sẵn sàng',1),('Kenza',1,'Đang chọn',0),('Renna',3,'Chờ người',0))):
        x=46+i*60; rect(c,x-1,413,54,54,(4,4,8)); f=face(j,st)[6:58,6:58]; c[414:466,x:x+52]=f if i<3 else (f*.28).astype(np.uint8); rect(c,x,466,52,2,t['ac'] if k else t['ed']); T(c,(x+26,470),n,t['tx'] if i<3 else t['dim'],16,anchor='ma'); 
    T(c,(48,492),'Khu vực 1: Nhà máy',t['dim'],16); T(c,(280,492),'Khó',t['ac'],16,anchor='ra')
    smear(c,286,386,17,12); pass
    return finish(c)
def bigshot(st):
    c=Cv(150,46); D,S,W=R['dark'],R['steel'],R['wood']
    c.poly([(2,18),(26,13),(30,14),(30,25),(14,34),(3,37)],W,sh=4); c.poly([(2,18),(5,17),(6,36),(3,37)],D,sh=1); c.line((9,20),(24,16),W[4]); c.line((8,28),(22,23),W[1]); c.line((10,31),(18,28),W[1])
    c.poly([(29,12),(62,12),(64,15),(64,25),(29,25)],S,sh=4); c.poly([(38,15),(54,15),(54,20),(38,20)],D,sh=1); c.dot(S[4],(33,15),(34,15),(59,15),(60,22)); c.poly([(33,25),(40,25),(35,38),(28,37)],W,sh=3); c.poly([(42,25),(54,25),(52,32),(44,32)],D,sh=0); c.dot((0,0,0),*[(x,y) for x in range(45,52) for y in range(26,31)]); c.line((48,25),(47,30),S[3])
    c.poly([(64,13),(142,13),(142,17),(64,17)],S,sh=1); c.poly([(64,19),(134,19),(134,23),(64,23)],D,sh=1); c.line((66,13),(140,13),S[4]); c.poly([(80,17),(112,17),(112,27),(80,27)],W,sh=4)
    for x in range(84,111,4): c.line((x,18),(x,26),W[1])
    c.poly([(126,11),(130,11),(130,24),(126,24)],S,sh=1); c.poly([(138,10),(140,10),(140,13),(138,13)],R['red'],sh=0); c.poly([(56,8),(70,8),(70,11),(56,11)],D,sh=1); c.dot(R['red'][4],(69,9),em=True)
    rd=random.Random(2)
    for _ in range(26): x,y=rd.randint(30,140),rd.randint(13,24); 
    m=c.a&(noise(46,150,6,4,2)>1.5); c.c[m]=R['rust'][2]; b=c.a&(noise(46,150,9,11,3)>1.55); b[:,:70]=False; c.c[b]=R['blood'][2]
    return c.outline()
def shop(st):
    t=TH[st]; w=World(960,540,8,FL); 
    for i,(x,y,r) in enumerate(((90,120,'cteal'),(860,116,'cred'))): w.add(container(152,r=R[r],seed=i+4,label='MD-1%d'%i),x,y,foot=0)
    w.add(hero('kenza',0),480,90); w.build(); w.light(480,60,(1,.8,.5),420); w.lit((.2,.2,.3)); c=w.final(*G[st]); c=(c*.34).astype(np.uint8)
    panel(c,40,24,880,492,t,3); T(c,(64,34),'KHO TIẾP TẾ',t['tx'],32); T(c,(250,46),'Phòng nghỉ, trước tầng 2',t['dim'],16); T(c,(896,38),'340 PC',R['yellow'][3] if st!='blood' else t['tx'],32,anchor='ra')
    x=60
    for i,s in enumerate(('Mua','Nâng cấp','Chế tạo','Nghiên cứu','Túi đồ')): ww=[84,112,104,120,96][i]; panel(c,x,76,ww,28,t,i,fill=t['ac2'] if i==0 else t['pn'],hot=i==0); T(c,(x+ww//2,81),s,(255,246,226) if i==0 else t['dim'],16,anchor='ma'); x+=ww+6
    it=[('shotgun','Shotgun','220'),('smg','Tiểu liên','180'),('rifle','Súng trường','Đang có'),('med','Medkit','60'),('nade','Lựu đạn','40'),('mine','Mìn','55'),('vest','Áo giáp','120'),('ammo','Đạn','20'),('core','Phoenix Core','Không bán')]
    for i,(k,n,p) in enumerate(it):
        X=60+(i%3)*158; Y=116+(i//3)*130; hot=i==0; off=i in(2,8); panel(c,X,Y,150,122,t,i+20,fill=tuple(int(v*(1.6 if hot else 1)) for v in t['pn']),hot=hot)
        for q in range(0,70,2): c[Y+8+q,X+8+(q//2)%2:X+142:2]=(c[Y+8+q,X+8+(q//2)%2:X+142:2]*.7).astype(np.uint8)
        spr(c,icon(k),X+33,Y+9,st,2,mul=.5 if off else 1.); T(c,(X+75,Y+78),n,t['tx'] if not off else t['dim'],16,anchor='ma'); T(c,(X+75,Y+97),p+(' PC' if p.isdigit() else ''),(R['yellow'][3] if st!='blood' else t['ac']) if p.isdigit() else t['dim'],16,anchor='ma')
    X=544; panel(c,X,116,356,382,t,40); rect(c,X+14,130,328,112,(5,5,9))
    b=np.hypot((np.arange(328)[None]-164)/170,(np.arange(112)[:,None]-56)/62); g=np.clip(np.floor((1-b)*5+np.tile(np.array([[0,2],[3,1]])/4-.375,(56,164))),0,4)[...,None]; c[130:242,X+14:X+342]=np.clip(np.array(t['pn'])*(.35+g*.55),0,255).astype(np.uint8)
    spr(c,bigshot(st),X+26,140,st,2); T(c,(X+18,252),'Shotgun',t['tx'],32); T(c,(X+338,262),'5,2 kg',t['dim'],16,anchor='ra'); T(c,(X+18,286),'Bắn chùm ở tầm gần. Đẩy lùi',t['dim'],16); T(c,(X+18,304),'cả đàn, nhưng nạp từng viên.',t['dim'],16)
    for i,(n,k,q) in enumerate((('Sát thương',.86,.52),('Tốc độ bắn',.30,.70),('Tầm bắn',.34,.76),('Băng đạn',.26,.60))): Y=334+i*22; T(c,(X+18,Y-3),n,t['dim'],16); bar(c,X+118,Y+2,216,8,k,t['hp'],t); rect(c,X+118+int(216*q),Y-1,2,14,t['tx'])
    panel(c,X+14,436,328,46,t,41,fill=t['ac2'],hot=True); T(c,(X+178,443),'Mua   220 PC',(255,246,226),32,anchor='ma')
    smear(c,60,30,22,21); smear(c,884,494,14,9); return finish(c)
def strip(st,W=1920,H=520):
    """nhân vật và quái phóng to 4 lần"""
    k=4; w=World(W//k,H//k,4,FL if st!='plague' else ramp('100f0c','1b1a14','28261c','353225','464232')); by=126
    pool(w.c.c,300,122,26,4); pool(w.c.c,410,126,30,9)
    X=[30,78,128,178,226,266,308,354]; S=[hero('fort',.9),hero('kenza',.5,'smg'),hero('bucker',.7,'shotgun'),hero('renna',1.2),zombie('z1',1,0),zombie('z2',2.2,1),zombie('z3',1,2),bloater(1)]
    for x,s in zip(X,S): w.add(s,x,by,flip=x>210,foot=7)
    w.add(brute(.6),426,by+1,True,foot=16); w.build(); P={'night':((1.15,1.05,.85),(1.2,.25,.2),(.34,.40,.58)),'blood':((1.3,1.25,1.15),(1.5,.12,.14),(.24,.22,.26)),'plague':((1.1,1.05,.62),(.6,1.0,.25),(.36,.38,.26))}[st]
    w.occ[:]=0; w.light(100,130,P[0],260); w.light(420,130,P[1],230); w.light(300,132,[v*.8 for v in P[0]],170); w.lit(P[2],7 if st!='blood' else 5); c=w.final(G[st][0]); return Image.fromarray(c).resize((W,H),0)
if __name__=='__main__':
    for st in sys.argv[1:] or ['night','blood','plague']:
        w=build(st); fx(w); lights(w,st); im=w.final(*G[st]); hud(im,st); finish(im).save(f'o_{st}_game.png'); menu(st).save(f'o_{st}_menu.png'); shop(st).save(f'o_{st}_shop.png'); strip(st).save(f'o_{st}_strip.png')

        N={'night':('A','ĐÊM LẠNH','Nền xanh đen, đèn pin và lửa ấm. Đủ màu, dễ nhìn nhất.'),'blood':('B','MÁU VÀ BÓNG TỐI','Gần như đen trắng, chỉ máu và lửa có màu. Kinh dị nhất.'),'plague':('C','DỊCH BỆNH','Xanh mốc và vàng gỉ, sương độc. Bẩn và ngột ngạt.')}[st]
        t=TH[st]; ps=[Image.open(f'o_{st}_{k}.png') for k in('game','menu','shop','strip')]; caps=['Trong trận','Menu và phòng chờ','Menu phím B','Nhân vật và quái, phóng to']; out=Image.new('RGB',(1920,150+sum(p.height+62 for p in ps)),(6,6,10)); d=ImageDraw.Draw(out); d.fontmode='1'; F=lambda z:ImageFont.truetype(HERE+'/vt.ttf',z)
        d.rectangle((0,0,1920,132),fill=t['pn']); d.rectangle((0,128,1920,133),fill=t['ac']); d.rectangle((36,22,124,110),fill=t['ac']); d.text((80,10),N[0],font=F(96),fill=(10,8,12),anchor='ma'); d.text((156,14),N[1],font=F(64),fill=t['tx']); d.text((158,80),N[2],font=F(32),fill=t['dim']); y=146
        for p,q in zip(ps,caps): d.text((24,y+10),q,font=F(32),fill=t['ac']); out.paste(p,(0,y+54)); y+=p.height+62
        out.save({'A':'ZeltaRise_Phong_cach_A_Dem_lanh.png','B':'ZeltaRise_Phong_cach_B_Mau_va_bong_toi.png','C':'ZeltaRise_Phong_cach_C_Dich_benh.png'}[N[0]])

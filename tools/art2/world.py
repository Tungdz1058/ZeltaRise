from chars import *
from PIL import Image, ImageDraw, ImageFont
def noise(h,w,s,seed,oc=3):
    r=np.random.default_rng(seed); o=np.zeros((h,w),np.float32); a=1;t=0
    for i in range(oc):
        q=max(1.,s/2**i); g=r.random((int(h/q)+3,int(w/q)+3)).astype(np.float32); o+=a*cv2.resize(g,(w,h),interpolation=cv2.INTER_CUBIC); t+=a; a*=.55
    o/=t; return (o-o.mean())/o.std()
FL=ramp('0d0e15','161822','20232e','2b2f3b','393e4a'); FLR=ramp('100d0e','1c1716','2a221e','382e28','4a3e34')
def floor(W,H,seed=1,r=FL,T=48):
    rd=random.Random(seed); i=np.full((H,W),2); n=noise(H,W,26,seed); n2=noise(H,W,7,seed+1,2)
    for ty in range(0,H,T):
        for tx in range(0,W,T):
            if rd.random()<.22: i[ty:ty+T,tx:tx+T]+=rd.choice([-1,1])*(1 if rd.random()<.6 else 0)
    i[n>1.15]+=1; i[n<-.8]-=1; i[(n2>1.7)]+=1; i[(n2<-1.9)]-=1
    i[::T]=0; i[:,::T]=0; i[1::T]+=1; i[:,1::T]+=1; i=np.clip(i,0,3)
    c=np.array(r,np.uint8)[i]
    for _ in range(W*H//9000):  # nứt
        x,y=rd.randrange(W),rd.randrange(H); a=rd.random()*6.28
        for k in range(rd.randint(12,46)):
            a+=rd.uniform(-.55,.55); x+=math.cos(a); y+=math.sin(a)
            if 0<=int(x)<W and 0<=int(y)<H-1: c[int(y),int(x)]=r[0]; c[int(y)+1,int(x)]=r[3] if k%3 else r[2]
            if rd.random()<.05: a+=rd.choice([-1,1])
    for _ in range(W*H//2600): x,y=rd.randrange(W-2),rd.randrange(H-2); c[y,x]=r[4]; c[y+1,x:x+2]=r[0]
    return c
def grate(c,x,y,w=44,h=22,r=FL):
    c[y:y+h,x:x+w]=r[0]; c[y,x:x+w]=r[4]; c[y:y+h,x]=r[4]; c[y+h-1,x:x+w]=(4,4,8)
    for i in range(3,w-2,5): c[y+3:y+h-3,x+i:x+i+2]=(4,4,8); c[y+3:y+h-3,x+i+2]=r[2]
def hazard(c,x0,x1,y,seed=0):
    n=noise(8,x1-x0,6,seed,2)
    for x in range(x0,x1):
        for j in range(8):
            if n[j,x-x0]<.75: c[y+j,x]=(np.array((150,112,34)) if ((x+j)//9)%2 else np.array((18,17,20)))*(.75+.25*(n[j,x-x0]<0))
def pool(c,cx,cy,r,seed,sq=.62,drag=None):
    H,W=c.shape[:2]; y,x=np.mgrid[0:H,0:W]; n=noise(H,W,r*.55,seed,3); d=np.hypot((x-cx),(y-cy)/sq)/r; m=d+n*.13<.85
    if drag: 
        dx,dy=drag; 
        for t in np.linspace(0,1,26): m|=(np.hypot(x-cx-dx*t,(y-cy-dy*t)/sq)+n*3)<r*(.42-.2*t)*(1 if (int(t*26)%3) else .7)
    B=R['blood']; c[m]=B[1]; i=m&~np.roll(np.roll(m,-2,0),-2,1); c[i]=B[0]; e=(d+n*.13<.55); c[e]=(84,9,20); h=m&(noise(H,W,5,seed+9,2)>1.75)&(d<.7); c[h]=B[3]; e=m&~np.roll(m,1,0); c[e]=B[2]
def drips(c,cx,cy,n,sp,seed,ang=None):
    rd=random.Random(seed); H,W=c.shape[:2]
    for _ in range(n):
        a=rd.uniform(0,6.28) if ang is None else rd.gauss(ang,.35); q=abs(rd.gauss(0,sp)); x=int(cx+math.cos(a)*q); y=int(cy+math.sin(a)*q*.65); s=rd.choice([0,0,1,1,2])
        if 2<x<W-3 and 2<y<H-3:
            c[y:y+1+s//2,x:x+1+s]=R['blood'][2]; 
            if s: c[y+1+s//2,x:x+s]=R['blood'][1]
def container(w=152,hf=54,ht=34,r=None,seed=0,label='MD-07'):
    r=r or R['cteal']; c=Cv(w,hf+ht); rd=random.Random(seed); c.a[:]=True; i=np.full((hf+ht,w),2)
    for x in range(w): k=(x-4)%8; i[ht:,x]={0:3,1:2,2:2,3:2,4:1,5:1,6:1,7:3}[k]; i[:ht,x]={0:4,1:3,2:3,3:3,4:2,5:2,6:2,7:4}[k]
    i[ht:ht+3]=3; i[ht]=4; i[ht+3]=0; i[-4:]=1; i[-1]=0; i[-5]=0; i[:2]=4; i[2]=1; i[ht-1]=1
    for x in(0,1,2,w-3,w-2,w-1): i[:,x]=2
    i[:,0]=3; i[:,3]=1; i[:,w-4]=1; i[:,w-1]=1
    c.c=np.array(r,np.uint8)[i]; n=noise(hf+ht,w,17,seed+3); n2=noise(hf+ht,w,5,seed+4,2); ru=n*.8+n2*.35>1.0
    for x in range(w):  # vệt gỉ chảy
        if ru[ht:ht+30,x].any() and rd.random()<.35: y=ht+int(np.nonzero(ru[ht:ht+30,x])[0][-1]); L=rd.randint(4,20); ru[y:min(y+L,hf+ht-2),x]=True
    q=np.array(R['rust'],np.uint8)[np.clip(i,0,4)]; c.c[ru]=(q[ru]*.95).astype(np.uint8); e=ru&~np.roll(ru,1,0); c.c[e]=np.array(R['rust'],np.uint8)[np.clip(i+1,0,4)][e]
    # cửa, chốt
    for x in(w-40,w-24): c.poly([(x,ht+5),(x+2,ht+5),(x+2,hf+ht-7),(x,hf+ht-7)],R['steel'],sh=1); c.poly([(x-3,ht+27),(x+5,ht+27),(x+5,ht+30),(x-3,ht+30)],R['steel'],sh=1)
    im=Image.fromarray(c.c); d=ImageDraw.Draw(im); d.fontmode='1'; d.text((12,ht+12),label,font=ImageFont.truetype(HERE+'/vt.ttf',16),fill=r[4]); d.rectangle((12,ht+30,34,ht+38),outline=r[4]); d.line((15,ht+34,31,ht+34),fill=r[4]); c.c=np.array(im)
    m=n2>.9; c.c[ht+8:ht+42,10:60][m[ht+8:ht+42,10:60]]=np.array(r,np.uint8)[i][ht+8:ht+42,10:60][m[ht+8:ht+42,10:60]]
    return c
def crate(s=30,seed=0):
    r=R['wood']; c=Cv(s+2,s+16); c.poly([(1,1),(s,1),(s,13),(1,13)],r,sh=0,base=3); 
    for y in(4,8): c.line((1,y),(s,y),r[1])
    c.poly([(1,14),(s,14),(s,s+13),(1,s+13)],r,sh=1); 
    for y in range(20,s+12,6): c.line((2,y),(s-1,y),r[0]); c.line((2,y+1),(s-1,y+1),r[3])
    for x in(1,s-4): c.poly([(x,14),(x+3,14),(x+3,s+13),(x,s+13)],r,sh=1,base=3); c.dot(R['dark'][1],(x+1,17),(x+1,s+10))
    a=Cv(s+2,s+16); a.a=c.a.copy(); m=c.limb([(5,s+10),(s-5,17)],[1.6,1.6]); c.put(m,r,sh=1,base=3); rd=random.Random(seed)
    for _ in range(16): x,y=rd.randint(3,s-4),rd.randint(15,s+11); c.line((x,y),(x+rd.randint(1,4),y),r[1])
    return c.outline()
def barrel(r=None,seed=0,sign=True):
    r=r or R['cred']; c=Cv(24,36); y,x=np.mgrid[0:36,0:24]; m=(abs(x-11.5)<=10)&(y>=5)&(y<=30)|(((x-11.5)/10.5)**2+((y-30)/4.)**2<=1); c.a=m.copy(); i=np.select([x<3,x<5,x<9,x<14,x<18],[2,4,3,2,1],0); c.c[m]=np.array(r,np.uint8)[i][m]
    for q in(12,21): c.c[q][m[q]]=np.array(r,np.uint8)[np.clip(i+1,0,4)][q][m[q]]; c.c[q+1][m[q+1]]=np.array(r,np.uint8)[np.clip(i-1,0,4)][q+1][m[q+1]]
    n=noise(36,24,6,seed,2)>.9; n&=m; c.c[n]=np.array(R['rust'],np.uint8)[i][n]; t=((x-11.5)/10.5)**2+((y-5)/4.)**2<=1; c.put(t,r,sh=0,base=3); t=((x-11.5)/8.)**2+((y-5)/2.6)**2<=1; c.c[t]=r[1]; c.dot(R['steel'][3],(15,5),(16,5),(7,6))
    if sign: c.poly([(11,14),(15,20),(7,20)],R['yellow'],sh=0,base=3,line=False,lit=False); c.dot(INK,(11,16),(11,17),(11,19))
    return c.outline()
def firebarrel():
    c=barrel(R['dark'],2,False); 
    for x,y in((6,17),(10,17),(14,17),(8,25),(12,25),(16,25)): c.c[y:y+3,x:x+2]=R['lamp'][1]; c.c[y+1,x]=R['lamp'][3]; c.e[y:y+3,x:x+2]=True
    c.c[4:8,5:21]=R['lamp'][2]; c.c[5:7,8:18]=R['lamp'][4]; c.e[4:8,5:21]=True; return c
def flame(h=34,seed=0):
    c=Cv(30,h+4); rd=random.Random(seed); y,x=np.mgrid[0:h+4,0:30]
    for col,k in((hx('a01c10'),1.),(hx('e05818'),.80),(hx('fcae38'),.56),(hx('fff2a8'),.30)):
        m=np.zeros((h+4,30),bool)
        for bx,bh,bw in((15,1.,8.5),(9,.62,5),(21,.7,5.5)):
            t=np.clip((h+2-y)/(h*bh*k**.7),0,1.2); w=bw*k*np.sqrt(np.clip(1-t,0,1))*(.75+.5*np.sin(t*2.6+.5)); m|=(abs(x-bx-np.sin(t*5+bx+seed)*2.2*t)<=w)&(t<1)
        c.c[m]=col; c.a|=m; c.e|=m
    for _ in range(9): x0,y0=rd.randint(4,26),rd.randint(0,h//2); c.dot(hx('fcae38'),(x0,y0),em=True)
    return c
def flash(seed=0,s=1.):
    c=Cv(44,32); X,Y=4,16
    for k,col in((1.,'d8581c'),(.74,'fcb840'),(.44,'fff8d0')):
        p=[]; rd=random.Random(seed)
        for i in range(11): a=-1.5+3.0*i/10; L=(36 if i==5 else (rd.uniform(14,22) if i%2 else 6))*k*s; p.append((X+math.cos(a)*L,Y+math.sin(a)*L*.75))
        c.poly([(X-1,Y+2*k),(X-1,Y-2*k)]+p,[hx(col)]*5,sh=0,lit=False,line=False,em=True)
    return c
class World:
    def __init__(s,W=960,H=540,seed=1,fl=FL):
        s.W,s.H=W,H; s.c=Cv(W,H); s.c.c=floor(W,H,seed,fl); s.c.a[:]=True; s.gy=np.repeat(np.arange(H)[:,None],W,1).astype(np.int32); s.occ=np.zeros((H,W),np.uint8); s.items=[]; s.L=[]; s.up=np.zeros((H,W),bool)
    def add(s,spr,cx,by,flip=False,foot=5,z=0,occ=None): s.items.append((by,spr,cx,flip,foot,z,occ))
    def build(s):
        for by,sp,cx,fl,foot,z,occ in sorted(s.items,key=lambda q:q[0]):
            if foot:  # bóng chân
                y,x=np.ogrid[0:s.H,0:s.W]; m=((x-cx)/(foot*2.0))**2+((y-by+1)/(foot*.8))**2<=1; m&=~s.up; s.c.c[m]=(s.c.c[m]*.45).astype(np.uint8)
            x0=int(cx-sp.w//2); y0=int(by-sp.h+1-z); paste(s.c,sp,x0,y0,fl); a=sp.a[:,::-1] if fl else sp.a; Y0,X0=max(0,y0),max(0,x0); Y1,X1=min(s.H,y0+sp.h),min(s.W,x0+sp.w)
            if Y1>Y0 and X1>X0: m=a[Y0-y0:Y1-y0,X0-x0:X1-x0]; s.gy[Y0:Y1,X0:X1][m]=min(s.H-1,int(by)-1); s.up[Y0:Y1,X0:X1][m]=True
            if occ: s.occ[max(0,int(by-occ[1])):int(by)-2,max(0,int(cx-occ[0]/2)):int(cx+occ[0]/2)]=1
            elif foot and z==0: cv2.ellipse(s.occ,(int(cx),int(by-3)),(5,3),0,0,360,1,-1)
    def light(s,x,y,col,r,dirn=None,half=None,skip=0,h=26,soft=0): s.L.append((x,y,col,r,dirn,half,skip,h,soft))
    def lit(s,amb,bands=7,dith=.5,seed=0,power=1.):
        H,W=s.H,s.W; out=np.zeros((H,W,3),np.float32)+np.array(amb,np.float32); Y,X=np.mgrid[0:H,0:W].astype(np.float32); B=np.array([[0,2],[3,1]],np.float32)/4-.375; B=np.tile(B,(H//2+1,W//2+1))[:H,:W]
        for lx,ly,col,r,dr,half,skip,h,soft in s.L:
            N=2400; ang=np.arange(N)/N*2*np.pi; dist=np.full(N,1e9,np.float32); alive=np.ones(N,bool); occ=s.occ
            for q in range(skip,int(r)):
                xx=(lx+np.cos(ang)*q).astype(int); yy=(ly+np.sin(ang)*q).astype(int); ok=(xx>=0)&(xx<W)&(yy>=0)&(yy<H)&alive; hit=np.zeros(N,bool); hit[ok]=occ[yy[ok],xx[ok]]>0; dist[hit]=q; alive&=~hit
                if not alive.any(): break
            dx=X-lx; dy=s.gy-ly; d=np.hypot(dx,dy*1.25); a=np.arctan2(dy,dx)%(2*np.pi); k=(a/(2*np.pi)*N).astype(int)%N; real=np.hypot(dx,dy); vis=(real<=dist[k]+np.where(s.up,14,2)); f=np.clip(1-d/r,0,1)**1.25
            if dr is not None: da=abs((a-dr+np.pi)%(2*np.pi)-np.pi); f*=np.clip((half-da)/(half*.35),0,1)**.8; f=np.maximum(f,np.clip(1-d/70,0,1)*.5)
            f=f*vis; f=np.clip(np.floor(f*bands+.5+B*dith*2)/bands,0,1.); out+=f[...,None]*np.array(col,np.float32)*power
        s.l=out; return out
    def final(s,grade,fogc=None,seed=3):
        c=s.c.c.astype(np.float32)/255; o=c*s.l; e=s.c.e; o[e]=np.maximum(o[e],c[e]*1.02); 
        if fogc is not None:
            n=noise(s.H,s.W,90,seed,4); n2=n+np.tile(np.array([[0,2],[3,1]])/4*.35,(s.H//2,s.W//2)); lv=np.clip(np.floor((n2-.35)*2.6),0,3); L=s.l.max(-1); k=(lv*.055*(.35+np.clip(L,0,1.2)))[...,None]; o=o*(1-k)+np.array(fogc)*k*2.0*(~e)[...,None]+o*k*e[...,None]
        return grade(np.clip(o,0,1),e)
def pal_snap(o,n=20): return (np.round(np.clip(o,0,1)*n)/n*255).astype(np.uint8)
# ba bảng màu
def g_night(o,e):
    L=lumf(o)[...,None]; o=L+(o-L)*1.12; o=o+np.clip(.16-L,0,1)*np.array([.02,.03,.12]); return pal_snap(o**.92,26)
def g_blood(o,e):
    L=lumf(o); red=np.clip((o[...,0]-1.25*np.maximum(o[...,1],o[...,2])-.02)*5,0,1)[...,None]; P=np.array([hx(x) for x in('050409','0e0b14','1c1722','312a36','50454f','7c6c70','b09c94','e6d6c2')],np.float32)/255
    q=np.clip(L**.80*8.2+np.tile(np.array([[0,2],[3,1]])/4-.375,(o.shape[0]//2,o.shape[1]//2))*.35,0,7); i=np.round(q).astype(int); g=P[i]; Q=np.array([hx(x) for x in('08030a','1e060e','3e0812','680c16','981620','c82a28','ee5a3c','ffb488')],np.float32)/255
    qr=np.clip(np.round(o[...,0]**.80*8.0),0,7).astype(int); tint=np.clip(L[...,None]*1.2,0,1); m=g*(1-red)+Q[qr]*red; m=m*.86+(L[...,None]+(o-L[...,None])*1.0)*.14; m[e]=(o[e]*.55+m[e]*.45); return (np.clip(m,0,1)*255).astype(np.uint8)
def g_plague(o,e):
    L=lumf(o)[...,None]; o2=L+(o-L)*.80; o2=o2*np.array([1.04,1.03,.74])+np.clip(.30-L,0,1)*np.array([.018,.055,.03]); return pal_snap(o2**.9,24)
def lumf(o): return o@np.array([.3,.59,.11],np.float32)
def text(im,xy,t,col,size=16,f='vt',sh=(5,4,10),anchor=None):
    p=Image.fromarray(im) if isinstance(im,np.ndarray) else im; d=ImageDraw.Draw(p); d.fontmode='1'; ft=ImageFont.truetype(HERE+'/vt.ttf',size)
    if sh is not None:
        for dx,dy in((1,0),(0,1),(1,1),(-1,0),(0,-1)): d.text((xy[0]+dx,xy[1]+dy),t,font=ft,fill=sh,anchor=anchor)
    d.text(xy,t,font=ft,fill=col,anchor=anchor); return p

from ui import *
def rp(*a): return np.array([hx(x) for x in a],float)
Q=dict( # 7 nấc
 zgreen=rp('1b2416','2f3f24','48603a','66804c','88a063','aabd80','c9d6a2'), zgrey=rp('1c1c22','33343a','505254','70726e','92948a','b2b3a2','d0cfba'), zrot=rp('24161a','40282a','5f4038','80604c','a08264','bea482','d8c6a4'), zblue=rp('161c28','263442','3c5060','587080','7a929a','a0b4b2','c4d2c8'),
 shirt=rp('1e1f28','35363f','52525a','737174','96918c','b6afa4','d2cab8'), pants=rp('101218','1c1f29','2b2f3c','3d4350','525966','6b727c','878d92'), brown=rp('160e0e','2a1a18','432a22','60402f','7f5a40','a07a58','bf9c76'), red=rp('1c080c','380f16','5a1820','7e262a','a23c36','c05e4c','d88870'),
 orange=rp('2c100e','571f12','8a3614','bd5418','de7a2a','f2a24c','fccb82'), teal=rp('081a20','0f3238','184e52','266e6e','3f9088','68b4a4','9ad4c2'), yellow=rp('2e1a0c','5a3812','8c5e1a','bd8826','dcae3e','f0cc6a','fae6a4'), navy=rp('0c1020','161e36','232f50','34456c','4c6088','6a80a4','90a4c0'),
 skin=rp('33181c','5e3030','8c5042','b87658','d89a74','eebe98','fbdcbc'), dskin=rp('1a0e10','331c1a','502e26','704434','8f5e46','ae7c5e','cba084'), black=rp('07070b','101117','1b1d25','282b35','383c48','4c515e','666c78'), leather=rp('140c0a','281812','40281c','5c3c28','7a5438','98704e','b89470'), olive=rp('10140c','1f2616','323c22','485632','627248','809064','a2b088'), white=rp('3a3a42','5c5c62','828082','a6a29e','c6c0b4','e0dacb','f6f2e4'), steel=rp('10141a','1f262f','343e4a','4e5b68','6e7c88','94a1a8','bec8ca'), rust=rp('1e0e0c','3c1a12','642c18','8c4420','b0602e','ce8648','e6b078'))
BL=[hx('1e0408'),hx('45090f'),hx('741015'),hx('a11c1c'),hx('c8352b')]; OUT=(8,8,10)
_nc={}
def nz(h,w,sx,sy,seed):
    k=(h,w,sx,sy,seed)
    if k not in _nc:
        r=np.random.default_rng(seed); g=r.random((int(h/sy)+3,int(w/sx)+3)).astype(np.float32); o=cv2.resize(g,(w,h),interpolation=cv2.INTER_NEAREST if min(sx,sy)<=1.5 else cv2.INTER_LINEAR); _nc[k]=(o-o.mean())/o.std()
    return _nc[k]
LV=np.array([-.52,-.50,.69])
class F:
    def __init__(s,w=120,h=122,seed=0): s.w,s.h=w,h; s.c=np.zeros((h,w,3),float); s.a=np.zeros((h,w),bool); s.e=np.zeros((h,w),bool); s.seed=seed; s.Y,s.X=np.mgrid[0:h,0:w].astype(np.float32); s.ox=s.oy=0
    def off(s,x,y): s.ox,s.oy=int(round(x)),int(round(y))
    def noise(s,sx,sy,k): return np.roll(np.roll(nz(s.h,s.w,sx,sy,int(s.seed*31+abs(k))),s.oy,0),s.ox,1)
    def paint(s,m,v,r,tex='skin',k=0,line=True,mul=1.):
        if tex=='skin': t=.55*s.noise(3.2,3.2,k)+.35*s.noise(1,1,k+1); a=.42
        elif tex=='cloth': t=.8*s.noise(1.6,9,k)+.45*s.noise(1,3,k+1)+.3*s.noise(5,6,k+2); a=.55
        elif tex=='leather': t=.6*s.noise(3,3,k)+.4*s.noise(1,1,k+1); a=.36
        else: t=.5*s.noise(4,2,k)+.25*s.noise(1,1,k+1); a=.25
        i=np.clip(np.floor(2.9+v*2.7+t*a+.5),0,6).astype(int)
        if line: o=np.zeros_like(m); [o.__ior__(np.roll(m,d,(0,1))) for d in((0,1),(0,-1),(1,0),(-1,0))]; o&=~m&s.a; s.c[o]=np.array(r[0])*.45+np.array(OUT)*.55
        s.c[m]=(r[i]*mul)[m]; s.a|=m; s.e&=~m; return m
    def limb(s,P,W,r,tex='skin',k=0,flat=0.,cut=None,mul=1.,line=True):
        P=np.array(P,float); best=np.full((s.h,s.w),9.); V=np.zeros((s.h,s.w)); 
        for i in range(len(P)-1):
            p,q=P[i],P[i+1]; d=q-p; L=max(1e-6,d@d); t=np.clip(((s.X-p[0])*d[0]+(s.Y-p[1])*d[1])/L,0,1); rx=s.X-p[0]-t*d[0]; ry=s.Y-p[1]-t*d[1]; w=W[i]+(W[i+1]-W[i])*t; q_=np.hypot(rx,ry)/w; nx=np.clip(rx/w,-1,1); ny=np.clip(ry/w,-1,1); nzv=np.sqrt(np.clip(1-nx**2-ny**2,0,1)); v=nx*LV[0]+ny*LV[1]*.8+nzv*LV[2]-.12; b=q_<best; V[b]=v[b]; best=np.minimum(best,q_)
        m=best<=1
        if cut is not None: m&=cut
        return s.paint(m,V+flat,r,tex,k,line,mul)
    def poly(s,pts,r,tex='cloth',k=0,hem=0,flat=0.,mul=1.,line=True,grad=.25):
        m=np.zeros((s.h,s.w),np.uint8); cv2.fillPoly(m,[np.round(np.array(pts)*8).astype(np.int32)],1,cv2.LINE_8,3); m=m>0
        if hem:
            rs=np.random.default_rng(s.seed*7+k); ys=np.nonzero(m.any(1))[0]
            if len(ys):
                bot=ys[-1]; j=0
                while j<s.w:
                    ww=rs.integers(1,4); L=int(rs.integers(0,hem+1)); x=(j+s.ox)%s.w
                    for z in range(ww):
                        col=np.nonzero(m[:,(x+z)%s.w])[0]
                        if len(col) and col[-1]>bot-hem*2: m[col[-1]-L+1:col[-1]+1,(x+z)%s.w]=False
                    j+=ww
        l=np.where(m.any(1),m.argmax(1),0)[:,None]; rr=np.where(m.any(1),s.w-1-m[:,::-1].argmax(1),1)[:,None]; h=np.maximum((rr-l)/2,1); nx=np.clip((s.X-(l+rr)/2)/h,-1,1)*.92; ys=np.nonzero(m.any(1))[0]; y0,y1=(ys[0],ys[-1]) if len(ys) else (0,1); gy=(s.Y-y0)/max(1,y1-y0); v=nx*LV[0]+np.sqrt(1-nx**2)*LV[2]-.10+(0.4-gy)*grad
        return s.paint(m,v+flat,r,tex,k,line,mul)
    def dots(s,col,pts,em=False):
        for x,y in pts:
            x,y=int(round(x)),int(round(y))
            if 0<=x<s.w and 0<=y<s.h: s.c[y,x]=col; s.a[y,x]=True; s.e[y,x]=em
    def line(s,p,q,col,only=None):
        m=np.zeros((s.h,s.w),np.uint8); cv2.line(m,tuple(int(round(v)) for v in p),tuple(int(round(v)) for v in q),1,1); m=m>0
        if only is not None: m&=only
        s.c[m]=col; s.a|=m; return m
    def shade(s,m,k): s.c[m]*=k
    def wound(s,cx,cy,rx,ry,k,only,flesh=False):
        n=s.noise(2,2,k); d=((s.X-cx)/rx)**2+((s.Y-cy)/ry)**2+n*.28; m=(d<1)&only; s.c[m]=BL[2]; q=m&(s.noise(1,1,k+1)>.5); s.c[q]=BL[3]; q=m&(s.noise(1,1,k+2)>1.1); s.c[q]=BL[4]; q=(d<1.35)&(d>=1)&only; s.c[q]=s.c[q]*.5+np.array(BL[1])*.5; q=m&(d<.35); s.c[q]=BL[1]
    def drip(s,x,y,L,w,only,k=0):
        rs=random.Random(s.seed*13+k)
        for i in range(w):
            l=rs.randint(L//3,L); X=int(round(x+i))
            for j in range(l):
                Y=int(round(y+j)); 
                if 0<=Y<s.h and 0<=X<s.w and only[Y,X]: s.c[Y,X]=BL[3] if (i+j//4)%3 else BL[2]
                if j==l-1 and 0<=Y<s.h and 0<=X<s.w and only[Y,X]: s.c[Y,X]=BL[4]
    def done(s):
        c=Cv(s.w,s.h); c.c=np.clip(s.c,0,255).astype(np.uint8); c.a=s.a.copy(); c.e=s.e.copy(); return c.outline(OUT)
def ik(h,f,l1,l2,bend=1):
    d=np.array(f,float)-h; L=min(np.hypot(*d),l1+l2-.3); u=d/max(1e-6,np.hypot(*d)); a=(l1*l1-l2*l2+L*L)/(2*L); b=math.sqrt(max(0,l1*l1-a*a)); return h+u*a+np.array([u[1],-u[0]])*b*bend,h+u*L
def legs_pose(ph,A,lift,gy,run=0):
    """quỹ đạo bàn chân: chạm đất trượt lùi, nhấc lên đưa tới"""
    o=[]
    for k in(0,math.pi):
        p=(ph+k)%(2*math.pi)
        if p<math.pi: t=p/math.pi; o.append((A*(1-2*t),0.,0.))
        else: t=(p-math.pi)/math.pi; o.append((-A+2*A*(t*t*(3-2*t)),-lift*math.sin(t*math.pi)**.8,-.5*math.sin(t*math.pi)*(1-t)*2))
    return o
def foot(f,x,y,r,kind,k,rot=0.,mul=1.):
    c,s=math.cos(rot),math.sin(rot); R_=lambda a,b:(x+a*c-b*s,y+a*s+b*c)
    if kind=='bare':
        m=f.poly([R_(-2.6,-4),R_(1.8,-4),R_(3.6,-.6),R_(8.6,1.6),R_(9.6,4),R_(-3.8,4),R_(-3.8,1.4)],r,'skin',k,mul=mul,grad=.6)
        for i in(4,6,8): f.dots(r[1]*mul,[R_(i,3)]); f.dots(r[5]*mul,[R_(i+.6,2)])
    else:
        f.poly([R_(-4,-6),R_(3,-6.5),R_(3.4,-1),R_(8,0),R_(10,2.4),R_(10,3.2),R_(-4.4,3.2)],r,'leather',k,mul=mul,grad=.5); f.poly([R_(-4.6,3),R_(10.4,3),R_(10.4,4.4),R_(-4.6,4.4)],Q['black'],'flat',k,mul=mul)
        for i in range(3): f.dots(r[5]*mul,[R_(1.2+i*.9,-4+i*1.6)])
def hand(f,x,y,a,r,k,claw=True,mul=1.,open_=1.):
    """bàn tay: lòng + ngón"""
    f.limb([(x,y),(x+math.cos(a)*3.2,y+math.sin(a)*3.2)],[3.1,2.9],r,'skin',k,mul=mul)
    bx,by=x+math.cos(a)*4.2,y+math.sin(a)*4.2; px_,py=-math.sin(a),math.cos(a)
    for i,(o,L) in enumerate(((-2.3,4.6),(-.7,5.6),(.9,5.4),(2.4,4.4))):
        p=(bx+px_*o,by+py*o); m=(p[0]+math.cos(a+o*.06)*L*.5,p[1]+math.sin(a+o*.06)*L*.5); c_=a+.5*open_; e=(m[0]+math.cos(c_)*L*.5,m[1]+math.sin(c_)*L*.5)
        f.line(p,m,r[4 if i%2 else 3]*mul); f.line(m,e,r[4 if i%2 else 3]*mul); 
        if claw: f.dots(np.array(R['bone'][2])*mul,[(e[0]+math.cos(c_),e[1]+math.sin(c_))])
    t=(x-px_*2.6,y-py*2.6); f.line(t,(t[0]+math.cos(a-.3)*4.4-px_*1.4,t[1]+math.sin(a-.3)*4.4-py*1.4),r[4]*mul)
def zhead(f,x,y,r,kind,k,jaw=1.):
    """đầu cao khoảng 19 pixel, nhìn nghiêng 3/4 về bên phải"""
    x,y=round(x),round(y)
    P=lambda *q:[(x+a,y+b) for a,b in q]; J=round(jaw)
    m0=f.poly(P((-4,4),(4,4),(6,9+J),(4,12+J),(-1,12+J),(-5,8)),r,'skin',k+5,flat=-.18); m=f.poly(P((-8,-4),(-6,-8.5),(-2,-10.6),(3,-10.6),(6.6,-8),(8,-3.5),(8,1),(6.4,5),(3.6,7),(-2.6,7),(-6,4),(-7.8,1)),r,'skin',k,grad=.45,line=False); al=m|m0
    f.shade(al&(f.X<x-4.5)&(f.Y>y+1),.74); f.shade(al&(f.X<x-6),.86)
    # gò má, thái dương
    for a,b in((-3,3),(-2,4),(-1,4),(6,3),(7,2)): f.dots(r[2],[(x+a,y+b)])
    f.dots(r[6],[(x-1,y+2),(x,y+2),(x+1,y+2),(x+4,y-6),(x+3,y-7),(x,y-7),(x+1,y-8)]); f.dots(r[5],[(x+6,y+1),(x-2,y+2)])
    for ex,w in((-3,4),(3,4)):
        for a in range(w):
            for b in range(-3,1): f.dots(OUT if b in(-3,0) or a in(0,w-1) else BL[1],[(x+ex+a,y+b)])
        f.dots((255,236,176),[(x+ex+1,y-2),(x+ex+2,y-2)],True); f.dots((250,170,70),[(x+ex+1,y-1),(x+ex+2,y-1)],True); f.dots(r[1],[(x+ex+i,y-4) for i in range(w)])
    f.dots(OUT,[(x+2,y+2),(x+2,y+3),(x+3,y+3)]); f.dots(r[2],[(x+1,y+1)])
    for a in range(0,6): 
        for b in range(5,8+J+1): f.dots((30,4,8) if b>5 else OUT,[(x+a,y+b)])
    f.dots(BL[2],[(x+a,y+7+J) for a in(1,2,3,4)]); f.dots(R['bone'][3],[(x+a,y+5) for a in(0,1,3,4)]); f.dots(R['bone'][2],[(x+a,y+8+J) for a in(1,3,4)]); f.dots(BL[3],[(x+6,y+6),(x+6,y+7),(x-1,y+7),(x+2,y+10+J),(x+2,y+11+J),(x+4,y+10+J)])
    H=Q['black']
    if kind=='bald': f.wound(x+2,y-8,3.6,2.2,k+9,al); f.wound(x-6,y-3,1.8,2.2,k+12,al)
    if kind=='brain': 
        q=((f.X-x+1)/6.2)**2+((f.Y-y+9)/3.)**2<1; f.paint(q,(-(f.X-x)*.06-(f.Y-y+8)*.12),rp('4a1420','7a2a34','a44a50','c47070','dc9490','eeb4ac','fbd4cc'),'skin',k+3); [f.dots((110,34,44),[(x+a,y+b)]) for a,b in((-4,-9),(-3,-10),(-1,-9),(0,-10),(2,-9),(3,-10),(-2,-8),(1,-8))]; [f.dots(BL[3],[(x+a,y-6),(x+a,y-6+(a%3))]) for a in range(-7,6)]
    if kind=='hair':
        for i in range(19): a=-8+i*.72; L=random.Random(k+i).randint(5,17) if a<-3.5 else random.Random(k+i).randint(1,4); f.line((x+a*.92,y-8.5+abs(a)*.32),(x+a*1.12-.6,y-8+L),H[1+i%3])
        q=((f.X-x+1)/8.2)**2+((f.Y-y+8.4)/3.4)**2<1; f.paint(q,-(f.X-x)*.05-(f.Y-y+8)*.1-.25,H,'cloth',k+4,line=False)
    if kind=='helm':
        c_=Q['yellow']; q=f.poly(P((-9,-4),(-8,-9),(-4,-12.6),(3,-12.6),(7,-9.6),(8.6,-5),(8.6,-4)),c_,'flat',k+3); f.poly(P((-9,-5),(11,-5),(11,-3.4),(-9,-3.4)),c_,'flat',k+4,flat=-.35); f.wound(x-4,y-9,2.6,2.6,k+7,q); f.line((x+1,y-12),(x+2,y-5),c_[2],q); f.dots(c_[6],[(x-1,y-12),(x,y-12),(x-2,y-11)])
    if kind=='gas':
        c_=Q['black']; f.poly(P((-1,3),(8,2),(9,8),(5,12+J),(0,11+J)),c_,'flat',k+3); f.limb([(x+6,y+8+J),(x+9,y+10+J)],[3,3],Q['steel'],'flat',k+5); f.line((x-8,y-1),(x-1,y+5),c_[3]); f.line((x-8,y),(x-1,y+6),c_[1])
    return al
def zombie2(kind='bald',ph=0.,seed=0,sk='zgreen',top='shirt',bot='pants',run=False,female=False,reach=1,extra=None,mut=None,size=(120,122),ox=0,act=0,A=None):
    f=F(size[0],size[1],seed=seed+1); r=Q[sk]; T_=Q[top]; B_=Q[bot]; gy=size[1]-9; A_,li=(14.5,6) if not run else (18,12); th,sh=21.,20.
    A=A or A_; L=legs_pose(ph,A,li,gy); bob=abs(math.sin(ph))*(1.2 if not run else 3); hip=np.array([52.+ox,gy-4-40.3+bob+(2.6 if not run else 3.4)]); lean=(6.5 if not run else 17)+(0,-7,8)[act]; w=1. if not female else .88
    shd=hip+np.array([lean,-30. if not run else -26.]); hd=shd+np.array([4.5 if not run else 8.5,-14.5 if not run else -11.])
    sway=math.sin(ph)*2.2
    J=dict(f=f,hip=hip,shd=shd,hd=hd,r=r,ph=ph,k=seed); mut and mut('back',**J)
    # tay xa
    sf=shd+np.array([9.5*w,2.5]); 
    if run: ef=sf+np.array([11-sway,8]); hf=ef+np.array([12,-1+sway])
    else: ef=sf+np.array([5+sway*.6,12.5]); hf=ef+np.array([5+sway,11.])
    if act==1: ef=sf+np.array([9,-9]); hf=ef+np.array([3,-13])
    if act==2: ef=sf+np.array([13,1]); hf=ef+np.array([13,4])
    f.off(sf[0],sf[1]); m=f.limb([sf,ef,hf],[3.7*w,3.1*w,2.5*w],r,'skin',20,mul=.74); hand(f,hf[0],hf[1],math.atan2(*(hf-ef)[::-1]),r,21,mul=.76); f.limb([sf,sf*.45+ef*.55],[4.9*w,4.6*w],T_,'cloth',22,mul=.74); 
    # chân xa, chân gần
    for i in(1,0):
        fx,fy,ro=L[i]; h0=hip+np.array([4.2 if i else -3.6,0]); an=np.array([h0[0]+fx+(2 if not run else 0),gy-4+fy]); kn,an=ik(h0,an,th,sh,1); mu=.70 if i else 1.; f.off(h0[0],h0[1])
        m=f.limb([kn,an],[4.4*w,2.9*w],r,'skin',30+i,mul=mu); f.off(*an); bare=(seed+i)%2==0; foot(f,an[0],an[1]+.5,r if bare else Q['leather'],'bare' if bare else 'shoe',33+i,ro*.8,mu); f.off(*kn)
        cutd=np.hypot(f.X-h0[0],f.Y-h0[1])<np.hypot(*(kn-h0))+11+f.noise(1.5,99,37+i)*2.2; m=f.limb([h0,kn,kn*.35+an*.65],[7.0*w,5.7*w,4.9*w],B_,'cloth',34+i,mul=mu,cut=cutd)
        k_=kn+np.array([.5,1]); (f.wound(k_[0],k_[1]+(seed%3-1)*4,2.6,3.6,36+i+seed,m) if (seed+i)%3!=2 else None); (seed+i)%3==0 and f.dots(r[4]*mu,[(k_[0]+1,k_[1]-1),(k_[0]+1,k_[1]),(k_[0],k_[1]+2)]); f.dots(np.array(R['bone'][3])*mu,[(k_[0]-1,k_[1])] if seed%3==1 else [])
        f.line((kn[0]-4,kn[1]-5),(kn[0]+1,kn[1]-4),B_[1]*mu,m); f.line((h0[0]-4,h0[1]+7),(h0[0]+3,h0[1]+5),B_[1]*mu,m)
    # thân
    n=(shd-hip)/np.hypot(*(shd-hip)); s_=np.array([-n[1],n[0]]); g=lambda u,v:tuple(hip+n*u+s_*v); f.off(*shd); SW=12.6*w; WW=8.6*w if female else 9.8
    f.limb([shd+np.array([1.5,-1]),hd+np.array([-1,7])],[4.2,3.8],r,'skin',40,flat=-.35)
    f.poly([g(4,-WW),g(4,WW),g(-3,WW),g(-3,-WW)],B_,'cloth',41)
    m=f.poly([g(-6,-WW-1),g(8,-WW+.6),g(24,-SW),g(30,-SW+2.5),g(33,-5),g(29,0),g(33,6),g(30,SW-3),g(23,SW-1),g(8,WW-1),g(-6,WW)],T_,'cloth',42,hem=6)
    for a,b in((g(26,-6),g(12,-4)),(g(20,7),g(6,5)),(g(14,-8),g(3,-6))): f.line(a,b,T_[1],m); f.line((a[0]+1,a[1]),(b[0]+1,b[1]),T_[4],m)
    if female: f.line(g(20,-9),g(18,7),T_[1],m)
    ox,oy=g(27,1); f.wound(ox,oy+3,3.4,3.6,45+seed,m); f.drip(ox-3,oy+4,17,7,m,seed); ox,oy=g(11,-5+seed%3*4); f.wound(ox,oy,3.0,3.4,48+seed,m)
    if seed%2==0: 
        q=((f.X-ox)/3.2)**2+((f.Y-oy)/3.)**2<1; [f.line((ox-3,oy-2+i*2),(ox+3,oy-1+i*2),R['bone'][2+i%2],q) for i in(0,1,2)]
    if extra=='vest':
        H=Q['orange']; v=m&((np.abs((f.X-shd[0])*1.)>3)|(f.Y>shd[1]+16))&(f.Y>shd[1]-1); t=np.clip(np.floor(3.2-(f.X-shd[0])*.11+f.noise(1.6,9,61)*.5),0,6).astype(int); f.c[v]=H[t][v]; 
        for d in(-7,6): q=v&(np.abs(f.X-shd[0]-d)<1.6); f.c[q]=(R['hivis'][3]); q=v&(np.abs(f.X-shd[0]-d-1)<.6); f.c[q]=R['hivis'][2]
        q=v&(np.abs(f.Y-shd[1]-17)<1.6); f.c[q]=R['hivis'][3]; f.wound(ox,oy,3.4,3.6,71,m); f.drip(shd[0]-3,shd[1]+6,16,6,m,seed+3)
    mut and mut('body',**J)
    if not(mut and mut('head',**J)): zhead(f,hd[0],hd[1],r,kind,50+seed,1.+.6*math.sin(ph)+(0,2.2,1.6)[act])
    # tay gần
    sn=shd+np.array([-10.5*w,3.]); 
    if run: en=sn+np.array([3+sway*2,12]); hn=en+np.array([11,5-sway])
    elif reach: en=sn+np.array([10,10]); hn=en+np.array([16,-2.5+sway])
    else: en=sn+np.array([-3-sway*.5,13]); hn=en+np.array([3-sway,12])
    if act==1: en=sn+np.array([4,-10]); hn=en+np.array([1,-14])
    if act==2: en=sn+np.array([14,3]); hn=en+np.array([17,3])
    f.off(*sn); m=f.limb([sn,en,hn],[4.4*w,3.7*w,2.8*w],r,'skin',60); f.wound((en[0]+hn[0])/2,(en[1]+hn[1])/2,2.4,2.,62+seed,m); hand(f,hn[0],hn[1],math.atan2(*(hn-en)[::-1]),r,63); f.dots(BL[3],[(hn[0]+5,hn[1]+5),(hn[0]+5,hn[1]+7)])
    q=sn*.35+en*.65; cu=((f.X-sn[0])*(en-sn)[0]+(f.Y-sn[1])*(en-sn)[1])/max(1,(en-sn)@(en-sn))<.80+f.noise(1.6,1.6,66)*.07; m=f.limb([sn,q+(en-sn)*.2],[5.9*w,5.5*w],T_,'cloth',64,cut=cu); f.line((sn[0]-2,sn[1]+4),(sn[0]+2,sn[1]+8),T_[1],m); f.wound(sn[0]+1,sn[1]+5,1.6,1.8,68+seed,m); mut and mut('front',**J)
    return f.done()
# ---------------- người chơi ----------------
def gun2(kind,fit=0,h=26):
    """fit: 1 băng đạn lớn, 2 tay cầm trước, 4 báng súng bọc đệm"""
    g=F(84,h,5); S,D,Wd=Q['steel'],Q['black'],Q['leather']; b=lambda x0,y0,x1,y1,r,**k: g.poly([(x0,y0),(x1,y0),(x1,y1),(x0,y1)],r,'flat',int(x0+y0),grad=.9,**k)
    if kind=='rifle':
        g.poly([(0,8),(11,7),(11,13),(4,16),(0,16)],D,'flat',1,grad=.9); b(11,7,31,13,D,flat=.1); b(31,7,45,12,Q['olive'],flat=.1); b(45,9,58,10,S); b(57,8,61,11,D); g.poly([(21,13),(26,13),(29,23),(24,24)],S,'flat',2); g.poly([(13,13),(17,13),(15,20),(11,20)],Wd,'flat',3); b(14,2,27,5,D,flat=.2); b(17,5,24,6,S); g.dots((230,60,50),[(27,3)],True); [g.dots(D[0],[(x,10)]) for x in(33,36,39,42)]; g.dots(D[6],[(x,7) for x in range(13,30,2)]); b(48,5,49,9,D); g.dots(S[1],[(20,10),(21,10),(22,10),(23,10)])
    if kind=='shotgun':
        g.poly([(0,9),(13,6),(14,12),(4,17),(0,17)],Wd,'cloth',1,grad=.9); b(13,5,29,12,S); b(29,5,61,7,S,flat=.15); b(29,9,54,11,D,flat=.2); b(35,8,48,14,Wd); [g.dots(Wd[1],[(x,y) for y in range(9,14)]) for x in(37,40,43,46)]; g.poly([(14,12),(18,12),(15,19),(11,19)],Wd,'flat',3); b(17,7,24,9,D); [g.dots(BL[4],[(x,11),(x,12)]) for x in(19,21,23)]; g.dots((240,190,90),[(x,13) for x in(19,21,23)]); g.dots((230,60,50),[(60,4)],True)
    if kind=='smg':
        b(12,7,34,14,D,flat=.15); b(34,8,41,12,S); b(41,7,50,13,D,flat=.25); g.poly([(24,14),(28,14),(28,25),(24,25)],S,'flat',2); g.poly([(14,14),(18,14),(16,21),(12,21)],D,'flat',3); [g.line(p,q,D[3]) for p,q in(((1,8),(12,8)),((1,8),(1,16)),((1,16),(6,14)))]; b(17,4,25,6,D); g.dots(R['glass'][3],[(25,5),(24,5)],True); g.dots(D[6],[(x,7) for x in range(14,32,3)])
    if kind=='sniper':
        g.poly([(0,8),(12,7),(15,13),(6,17),(0,17)],Q['olive'],'cloth',1,grad=.9); b(12,7,36,13,Q['olive'],flat=.1); b(36,8,52,12,Q['olive']); b(50,8,76,10,S,flat=.1); b(75,7,81,11,D,flat=.2); g.poly([(17,13),(21,13),(18,20),(14,20)],D,'flat',3); b(25,13,31,19,D); b(16,1,36,5,D,flat=.25); b(14,0,18,6,D,flat=.4); b(35,0,39,6,D,flat=.4); b(20,5,22,7,S); b(31,5,33,7,S); g.dots(R['glass'][4],[(38,2),(38,3)],True); g.dots(S[6],[(x,8) for x in range(52,74,2)]); g.line((46,12),(42,22),S[3]); g.line((47,12),(50,22),S[2]); g.dots(D[5],[(24,9),(25,10),(26,11)])
    if kind=='flame':
        b(8,8,34,14,S,flat=.05); b(34,8,60,11,S,flat=.2); b(58,6,66,13,Q['black'],flat=.1); g.limb([(16,18),(34,18)],[4,4],Q['red'],'flat',2); b(13,16,15,21,S); b(35,16,37,21,S); g.poly([(9,14),(13,14),(10,22),(6,22)],D,'flat',3); b(40,11,44,17,Q['leather']); g.dots((255,170,60),[(66,8),(67,9),(66,10)],True); g.dots((120,200,255),[(65,12)],True); [g.dots(Q['yellow'][4 if x%4<2 else 1],[(x,11),(x,12)]) for x in range(12,30)]; g.line((0,10),(8,10),Q['black'][3]); g.line((0,11),(8,12),Q['black'][2])
    if fit&1:
        if kind=='rifle': g.poly([(20,13),(27,13),(31,22),(33,29),(27,29),(23,22)],S,'flat',2,flat=.15); [g.line((23+i,16+i*3),(28+i,15+i*3),S[1]) for i in range(4)]
        if kind=='shotgun': b(29,9,60,12,S,flat=.1); b(57,8,61,12,Q['rust']); b(35,8,48,14,Wd); [g.dots(BL[4],[(x,11),(x,12),(x,13)]) for x in(19,21,23,25,27)]; g.dots((240,190,90),[(x,14) for x in(19,21,23,25,27)])
        if kind=='smg': b(22,14,31,27,S,flat=.1); b(23,16,30,18,D); b(23,22,30,24,D); g.dots((230,60,50),[(26,20),(27,20)],True)
    if fit&2:
        x=dict(rifle=38,shotgun=40,smg=36,sniper=33,flame=46)[kind]; y=dict(rifle=12,shotgun=13,smg=12,sniper=12,flame=13)[kind]; g.poly([(x-1,y),(x+5,y),(x+4,y+10),(x-1,y+10)],Q['rust'],'leather',9,grad=.9); [g.line((x-1,y+3+i*3),(x+4,y+3+i*3),Q['rust'][1]) for i in(0,1,2)]
    if fit&4:
        T=Q['yellow']
        if kind=='smg': g.poly([(0,7),(12,7),(12,11),(7,15),(0,18)],D,'flat',11,grad=.9,flat=.15); b(0,7,3,18,T,flat=-.1)
        else: y=dict(rifle=7,shotgun=8,sniper=7,flame=8).get(kind,8); g.poly([(0,y-1),(9,y-2),(9,y+1),(0,y+2)],Q['steel'],'flat',11,flat=.1); b(0,y-1,3,y+11,T,flat=-.1); [g.dots(T[1],[(1,y+1+i*2),(2,y+1+i*2)]) for i in range(5)]
    return g.done()
def hhead(f,x,y,who):
    x,y=round(x),round(y)
    r=Q['dskin' if who=='fort' else 'skin']; P=lambda *q:[(x+a,y+b) for a,b in q]; k=5
    m=f.poly(P((-7,-4),(-5,-9),(3,-10),(7,-6),(7.4,1),(6.6,5),(4,9),(0,9.6),(-3,7.6),(-6,3)),r,'skin',k,grad=.3); f.shade(m&(f.X<x-3)&(f.Y>y+2),.78); f.shade(m&(f.Y>y+6),.86)
    for ex in(-2,3): f.dots(r[1],[(x+ex+i,y-3) for i in range(4 if ex<0 else 3)]); f.dots(R['white'][4],[(x+ex,y-1),(x+ex+1,y-1)]); f.dots((26,20,24),[(x+ex+1,y-1),(x+ex+1,y-2),(x+ex,y-2),(x+ex+2,y-2)]); f.dots(r[2],[(x+ex,y),(x+ex+1,y),(x+ex+2,y)])
    f.dots(r[2],[(x+2,y+1),(x+2,y+3)]); f.dots(r[6],[(x+3,y+1),(x+3,y+2),(x-1,y+2),(x+5,y+2)]); f.dots(r[1],[(x+1,y+3),(x+3,y+3)]); f.dots(r[1],[(x+a,y+6) for a in(0,1,2,3,4)]); f.dots(r[4],[(x+1,y+7),(x+2,y+7),(x+3,y+7)])
    f.poly(P((-6,-3),(-4,-3),(-3.6,1),(-5.4,2)),r,'skin',k+2); f.dots(r[2],[(x-5,y-1)])
    if who=='fort':
        [f.dots(Q['black'][1 if (a+b)%2 else 2],[(x+a,y+b)]) for a in range(-4,6) for b in range(5,10) if m[int(y+b),int(x+a)] and not(b==6 and 0<=a<=4) and not (b==5 and a>1)]
        W_=Q['white']; f.poly(P((-9,-4),(-8.6,-9),(-5,-13),(1,-14.4),(6,-12.4),(8.6,-8),(9,-4)),W_,'flat',k+3,flat=.05); f.poly(P((-9.4,-5),(12,-5),(12,-3.4),(-9.4,-3.4)),W_,'flat',k+4,flat=-.4); f.line((x,y-14),(x+1,y-6),W_[2]); f.line((x-4,y-12),(x-4,y-6),W_[3]); f.poly(P((5,-11),(10,-11),(10,-6),(5,-6)),Q['black'],'flat',k); [f.dots((255,240,180),[(x+a,y+b)],True) for a in(7,8,9) for b in(-10,-9,-8)]; f.dots((255,255,240),[(x+8,y-9)],True); f.dots(Q['steel'][5],[(x-6,y-9),(x-7,y-7)])
    if who=='kenza':
        H=Q['black'].copy(); H[:,2]*=1.25; f.poly(P((-8.4,2),(-8.6,-7),(-5,-11.6),(1,-12.6),(6,-11),(8.4,-7),(7,-5),(2,-6),(-3,-5),(-4,-1),(-5,3)),H,'cloth',k+3); rd=random.Random(3)
        for i in range(17): a=-2.95+i*2.5/16; L=rd.uniform(3,7); p=(x-.5+math.cos(a)*7,y-5+math.sin(a)*6); f.line(p,(p[0]+math.cos(a-.25)*L,p[1]+math.sin(a-.25)*L),H[1+i%4]); 
        f.poly(P((-8,-8),(8,-8),(8,-5),(-8,-5)),Q['leather'],'flat',k+6); 
        for a in(-1,4): f.poly(P((a,-9),(a+4,-9),(a+4,-5),(a,-5)),Q['steel'],'flat',k+7); [f.dots(R['glass'][3 if b<-7 else 2],[(x+a+c_,y+b)],True) for c_ in(1,2,3) for b in(-8,-7,-6)]; f.dots(R['glass'][4],[(x+a+1,y-8)],True)
    if who=='bucker':
        H=Q['brown']; f.poly(P((-8,1),(-8.4,-7),(-5,-11.6),(1,-12.8),(6,-11),(8,-7),(7,-5),(-3,-5),(-5,2)),H,'cloth',k+3); f.poly(P((-5,2),(-3,4),(0,5),(6,4.6),(7,6),(6,10),(2,12),(-2,11),(-5,7)),H,'cloth',k+5); f.dots(Q['skin'][2],[(x+a,y+7) for a in(1,2,3)]); f.poly(P((-9,-8),(8.6,-8),(8.6,-4.6),(-9,-4.6)),Q['white'],'cloth',k+6); f.poly(P((-9,-7),(-13,-3),(-14,3),(-12,3),(-8,-4)),Q['white'],'cloth',k+7); f.wound(x+4,y-6.5,2,1.4,90,f.a&(f.Y<y-4.6)&(f.Y>y-8)); f.line((x-1,y-2),(x-2,y+3),BL[3])
    if who=='renna':
        H=rp('0a2018','123a28','1c5c3c','2c8252','4aa66c','78c88c','aee6b2'); f.poly(P((-8,3),(-9,-6),(-6,-11.4),(0,-13),(6,-11.4),(8.6,-6),(8,-3),(4,-6),(0,-5),(-3,-2),(-4,3)),H,'cloth',k+3); f.poly(P((-8,-9),(-11,-11),(-14,-8),(-15,2),(-13,13),(-10,19),(-10,10),(-9,0)),H,'cloth',k+5); f.dots(R['yellow'][3],[(x-9,y-9),(x-9,y-8),(x-10,y-9),(x-10,y-8)]); [f.line((x+a,y-12+abs(a)*.4),(x+a*1.3,y-6),H[5]) for a in(-3,1,4)]; f.dots(BL[2],[(x+1,y+6),(x+2,y+6),(x+3,y+6)])
def hero2(who,ph=0.,gun='rifle',st=1.,rec=0):
    f=F(134,122,dict(fort=3,kenza=5,bucker=8,renna=11)[who]); W_=dict(fort=1.16,kenza=.96,bucker=1.1,renna=.86)[who]; T_=Q[dict(fort='orange',kenza='teal',bucker='red',renna='yellow')[who]]; B_=Q[dict(fort='navy',kenza='black',bucker='brown',renna='navy')[who]]; r=Q['dskin' if who=='fort' else 'skin']; gy=113
    L=legs_pose(ph,11*st,7*st,gy); hip=np.array([46.,gy-4-40.2+abs(math.sin(ph))*1.6*st]); shd=hip+np.array([4.,-31.]); hd=shd+np.array([3.5,-14.]); w=W_
    gp=shd+np.array([13.-rec,10.]); gx,gy_=gp[0]-15,gp[1]-10
    # sau lưng
    if who=='fort': f.poly([(shd[0]-21,shd[1]+1),(shd[0]-9,shd[1]-2),(shd[0]-9,shd[1]+24),(shd[0]-21,shd[1]+23)],Q['olive'],'cloth',70); f.limb([(shd[0]-20,shd[1]-3),(shd[0]-9,shd[1]-4)],[3.6,3.6],Q['leather'],'cloth',71); f.poly([(shd[0]-20,shd[1]+12),(shd[0]-11,shd[1]+12),(shd[0]-11,shd[1]+20),(shd[0]-20,shd[1]+20)],Q['olive'],'cloth',72)
    if who=='kenza': f.poly([(shd[0]-19,shd[1]+1),(shd[0]-8,shd[1]),(shd[0]-8,shd[1]+22),(shd[0]-19,shd[1]+22)],Q['steel'],'flat',70); f.line((shd[0]-16,shd[1]),(shd[0]-17,shd[1]-22),Q['steel'][3]); f.dots((255,80,60),[(shd[0]-17,shd[1]-23)],True); f.dots((140,255,150),[(shd[0]-17,shd[1]+5),(shd[0]-15,shd[1]+5)],True); f.dots(R['glass'][3],[(shd[0]-17,shd[1]+8),(shd[0]-16,shd[1]+8),(shd[0]-15,shd[1]+8)],True)
    if who=='bucker': f.limb([(shd[0]-19,shd[1]-14),(shd[0]-6,shd[1]+20)],[1.6,1.6],Q['leather'],'flat',70); f.poly([(shd[0]-28,shd[1]-14),(shd[0]-20,shd[1]-21),(shd[0]-14,shd[1]-15),(shd[0]-22,shd[1]-7)],Q['steel'],'flat',71)
    if who=='renna': f.limb([(shd[0]-15,shd[1]-6),(shd[0]-5,shd[1]+22)],[2,2],Q['black'],'flat',70); f.limb([(shd[0]-16,shd[1]-9),(shd[0]-15,shd[1]-6)],[2.6,2.6],Q['leather'],'flat',72)
    # tay xa đỡ súng
    sf=shd+np.array([9*w,3]); hf=np.array([gx+38,gy_+13.]); ef=(sf+hf)/2+np.array([-1,6.]); f.off(*sf); f.limb([sf,ef,hf],[4.6*w,3.9*w,3.2],T_ if who!='bucker' else r,'cloth' if who!='bucker' else 'skin',20,mul=.72)
    for i in(1,0):
        fx,fy,ro=L[i]; h0=hip+np.array([4.4 if i else -3.8,0]); kn,an=ik(h0,np.array([h0[0]+fx+(3.5 if i else -1.5)*(1-st*.5),gy-4+fy]),21,20.4,1); mu=.72 if i else 1.; f.off(*h0); m=f.limb([h0,kn,an+np.array([0,-2])],[7.4*w,6.0*w,4.9*w],B_,'cloth',30+i,mul=mu); [f.line((kn[0]-4+a,kn[1]+b),(kn[0]+2+a,kn[1]+b+1),B_[1]*mu,m) for a,b in((0,-7),(1,5),(0,9))]; f.off(*an); foot(f,an[0],an[1]+.6,Q['leather'] if who in('renna','bucker') else Q['black'],'shoe',34+i,ro*.7,mu)
        if who!='renna': f.off(*kn); f.poly([(kn[0]-3.4,kn[1]-4),(kn[0]+5,kn[1]-4),(kn[0]+5.4,kn[1]+3),(kn[0]+1,kn[1]+5),(kn[0]-3.4,kn[1]+3)],Q['steel'] if who!='bucker' else Q['leather'],'flat',36+i,mul=mu)
        if i==0: q=h0+np.array([1,8]); f.poly([(q[0]-5,q[1]-3),(q[0]+3,q[1]-3),(q[0]+3,q[1]+7),(q[0]-5,q[1]+7)],Q['leather'],'leather',38); f.line((h0[0]-6,h0[1]+12),(h0[0]+6,h0[1]+13),Q['leather'][1],m)
    f.off(*shd); f.limb([shd+np.array([1,0]),hd+np.array([0,6])],[4.6*min(w,1),4.4*min(w,1)],r,'skin',40,flat=-.3); S=12.4*w; V=9.8*w; X,Y=hip; U=shd
    m=f.poly([(X-V,Y+2),(X-V+1,Y-10),(U[0]-S,U[1]+8),(U[0]-S+2,U[1]+1),(U[0]-5,U[1]-3),(U[0]+6,U[1]-3),(U[0]+S-3,U[1]+1),(U[0]+S-1,U[1]+8),(X+V-1,Y-10),(X+V,Y+2)],T_,'cloth',42)
    for a,b in(((U[0]-7,U[1]+16),(X-3,Y-6)),((U[0]+7,U[1]+18),(X+4,Y-4)),((X-8,Y-5),(X-2,Y-2))): f.line(a,b,T_[1],m); f.line((a[0]+1,a[1]),(b[0]+1,b[1]),T_[5],m)
    if who=='fort':
        for d in(-7,5): q=m&(np.abs(f.X-U[0]-d)<1.8); f.c[q]=np.array([R['hivis'][3]]*1)[0]; q=m&(np.abs(f.X-U[0]-d-1.6)<.6); f.c[q]=R['hivis'][1]
        q=m&(np.abs(f.Y-U[1]-20)<1.7); f.c[q]=R['hivis'][3]; q=m&(f.Y==np.round(U[1]+21)); f.c[q]=R['hivis'][1]; f.poly([(U[0]-13,U[1]+2),(U[0]-9,U[1]+1),(U[0]-9,U[1]+8),(U[0]-13,U[1]+8)],Q['black'],'flat',45); f.dots((255,80,60),[(U[0]-11,U[1]+3)],True)
    if who in('kenza','renna','bucker'):
        C=Q[dict(kenza='olive',renna='leather',bucker='leather')[who]]
        if who!='bucker': f.poly([(U[0]-8*w,U[1]+6),(U[0]+9*w,U[1]+6),(U[0]+8*w,U[1]+23),(U[0]-8*w,U[1]+23)],C,'cloth',46); [f.poly([(U[0]+a,U[1]+14),(U[0]+a+4,U[1]+14),(U[0]+a+4,U[1]+21),(U[0]+a,U[1]+21)],C,'cloth',47+a,flat=.2) for a in(-7,-2,3)]; [f.limb([(U[0]+a,U[1]-2),(U[0]+a*1.0,U[1]+7)],[1.6,1.6],C,'cloth',49) for a in(-6,6)]
        else:
            q=f.limb([(U[0]-9,U[1]),(X+8,Y-2)],[2.6,2.6],C,'leather',46); [f.dots(R['yellow'][3],[(U[0]-7+i*2.6,U[1]+3+i*4.4),(U[0]-7+i*2.6,U[1]+4+i*4.4)]) for i in range(6)]; f.poly([(U[0]-3,U[1]-3),(U[0]+6,U[1]-3),(U[0]+3,U[1]+7)],Q['white'],'cloth',48)
    if who=='renna': f.poly([(U[0]-8,U[1]-5),(U[0]+9,U[1]-5),(U[0]+10,U[1]+1),(U[0]+2,U[1]+5),(U[0]-9,U[1]+1)],Q['red'],'cloth',51)
    f.poly([(X-V,Y-2),(X+V,Y-2),(X+V,Y+2),(X-V,Y+2)],Q['leather'],'leather',52); f.poly([(X-1,Y-2),(X+3,Y-2),(X+3,Y+2),(X-1,Y+2)],Q['steel'],'flat',53); [f.poly([(X+a,Y-1),(X+a+5,Y-1),(X+a+5,Y+6),(X+a,Y+6)],Q['olive'],'cloth',54+a,flat=.1) for a in(-V,V-5)]
    if who=='bucker' or who=='fort': f.wound(U[0]+2,U[1]+25,2.4,1.8,59,m)
    f.off(*hd); hhead(f,hd[0],hd[1],who)
    g=gun2(gun); x0,y0=int(gx),int(gy_); G=np.zeros((f.h,f.w),bool); h_,w_=g.a.shape; G[y0:y0+h_,x0:x0+w_]=g.a[:,:f.w-x0]; C_=np.zeros_like(f.c); C_[y0:y0+h_,x0:x0+w_]=g.c[:,:f.w-x0]; E_=np.zeros((f.h,f.w),bool); E_[y0:y0+h_,x0:x0+w_]=g.e[:,:f.w-x0]; f.c[G]=C_[G]; f.a|=G; f.e=(f.e&~G)|E_
    gl=Q['black'] if who!='bucker' else r; f.off(*hf); f.limb([hf+np.array([-2,1]),hf+np.array([2,.5])],[2.9,2.8],gl,'leather',80,flat=.2); [f.dots(gl[1],[(hf[0]+a,hf[1]+2)]) for a in(-2,0,2)]
    sn=shd+np.array([-10.5*w,4]); hn=np.array([gx+15,gy_+17.]); en=np.array([sn[0]+3,sn[1]+17.]); f.off(*sn); at=T_ if who!='bucker' else r; m=f.limb([sn,en,hn],[5.6*w,4.6*w,3.4],at,'cloth' if who!='bucker' else 'skin',60)
    if who=='bucker': f.limb([sn,sn*.4+en*.6],[6.4*w,6.*w],T_,'cloth',61)
    else: [f.line((en[0]-4,en[1]+a),(en[0]+2,en[1]+a+2),at[1],m) for a in(-6,-1,3)]
    if who=='fort': q=m&(np.abs((f.X-sn[0])*(en-sn)[0]+(f.Y-sn[1])*(en-sn)[1]-9*np.hypot(*(en-sn)))<1.8*np.hypot(*(en-sn)))&(f.Y<en[1]); f.c[q]=R['hivis'][3]
    f.limb([hn+np.array([-1,0]),hn+np.array([2,-.5])],[3.1,2.9],gl,'leather',81,flat=.2); [f.dots(gl[1],[(hn[0]+2,hn[1]+a)]) for a in(-1,1)]
    return f.done()

from real import hulk
def big(sp,k=2):
    c=Cv(sp.w*k,sp.h*k); g=lambda a:np.repeat(np.repeat(a,k,0),k,1); c.c,c.a,c.e=g(sp.c),g(sp.a),g(sp.e); return c
def barrel2(r='red',seed=0,fire=False):
    f=F(50,74,seed+40); r=Q[r]; m=(abs(f.X-24)<=20)&(f.Y>=11)&(f.Y<=62)|(((f.X-24)/20.5)**2+((f.Y-62)/7.5)**2<=1); nx=np.clip((f.X-24)/20.5,-1,1); f.paint(m,nx*LV[0]+np.sqrt(1-nx**2)*LV[2]-.1,r,'flat',1)
    for y in(26,45): q=m&(abs(f.Y-y-3*np.sqrt(1-nx**2))<1.2); f.c[q]=np.minimum(255,f.c[q]*1.35); q=m&(abs(f.Y-y-2.4-3*np.sqrt(1-nx**2))<.8); f.c[q]*=.5
    n=f.noise(5,7,9)+f.noise(1.6,12,8)*.6; q=m&(n>1.35); f.c[q]=Q['rust'][np.clip(np.floor(3.3+nx*-2.2+f.noise(1,1,7)*.4),0,6).astype(int)][q]
    t=((f.X-24)/20.5)**2+((f.Y-11)/7.)**2<=1; f.paint(t,np.full(t.shape,.35),r,'flat',2); t=((f.X-24)/17.)**2+((f.Y-11)/5.)**2<=1; f.paint(t,np.full(t.shape,-.45 if not fire else 0),r,'flat',3)
    if fire:
        f.c[t]=(255,226,130); f.e[t]=True
        for x,y in((10,34),(18,36),(26,36),(34,34),(14,52),(24,54),(33,52)): f.dots((255,190,80),[(x+a,y+b) for a in range(4) for b in range(7)],True); f.dots((255,240,190),[(x+a,y+b) for a in(1,2) for b in(2,3,4)],True)
    else: f.poly([(24,31),(32,43),(16,43)],Q['yellow'],'flat',5); f.dots(OUT,[(24,34),(24,35),(24,36),(24,37),(24,38),(24,41)])
    return f.done()
def scene():
    w=World(1920,1080,5,FL) if 0 else None; w=World.__new__(World); w.W,w.H=1920,1080; w.c=Cv(1920,1080); w.c.c=floor(1920,1080,5,FL,96); w.c.a[:]=True; w.gy=np.repeat(np.arange(1080)[:,None],1920,1).astype(np.int32); w.occ=np.zeros((1080,1920),np.uint8); w.items=[]; w.L=[]; w.up=np.zeros((1080,1920),bool); c=w.c.c
    for x,y in((600,240),(690,240),(1280,840)): grate(c,x,y,86,44)
    for o in range(2): hazard(c,420,1540,392+o*8,3); hazard(c,1040,1800,808+o*8,8)
    pool(c,1010,670,86,3,drag=(140,-44)); pool(c,1290,470,56,5); pool(c,640,800,50,8); pool(c,1490,665,62,12,drag=(120,36)); pool(c,300,520,44,15)
    for i,(x,y,n,s) in enumerate([(1120,540,90,120),(1380,600,80,120),(840,720,50,100),(400,600,40,100),(1600,500,50,120)]): drips(c,x,y,n,s,i)
    rd=random.Random(4)
    for _ in range(46): x,y=int(rd.gauss(860,70)),int(rd.gauss(640,28)); c[y:y+2,x:x+3]=R['yellow'][3]; c[y+2,x:x+3]=R['yellow'][1]; c[y,x]=R['yellow'][4]
    for i,(x,y,r,l) in enumerate([(140,208,'cteal','MD-07'),(464,200,'cred','MD-12'),(1400,192,'cgrey','MD-31'),(1728,204,'cred','MD-08'),(120,1044,'cred','MD-22'),(660,1084,'cteal','MD-19'),(1744,1030,'cteal','MD-04')]): w.add(container(304,108,68,R[r],i,l),x,y,foot=0,occ=(304,92))
    for i,(x,y) in enumerate([(1032,196),(1098,210),(416,940),(1524,940),(1200,1044)]): w.add(crate(58,i),x,y,foot=17,occ=(56,28))
    for x,y,r in((1186,184,'red'),(1240,198,'teal'),(860,1000,'red'),(1584,392,'steel')): w.add(barrel2(r,x),x,y,foot=14,occ=(36,16))
    w.add(barrel2('black',3,True),566,906,foot=14); w.add(big(flame(34,2)),566,850,foot=0)
    for k,sd,sk,x,y,fl in(('bald',4,'zgreen',1014,690,0),('hair',7,'zgrey',1486,690,1),('brain',9,'zrot',640,818,0)):
        z=zombie2(k,1.2,sd,sk,('shirt','red','olive')[sd%3]); q=Cv(z.h,z.w); q.c=(np.rot90(z.c,1 if fl else -1)*.8).astype(np.uint8); q.a=np.rot90(z.a,1 if fl else -1).copy(); w.add(q,x,y,foot=0)
    H=[('fort','rifle',744,640,0,.9),('renna','smg',636,470,0,2.4),('kenza','shotgun',560,730,1,4.),('bucker','shotgun',850,792,0,.5)]
    for who,g,x,y,fl,ph in H: w.add(hero2(who,ph,g,.9),x,y,bool(fl),foot=13)
    KS=['bald','hair','brain','helm','gas']; SK=['zgreen','zgrey','zrot','zblue']; TP=['shirt','red','olive','leather','teal','pants','white']; BT=['pants','navy','brown','black']
    P=[(1044,574,0),(1140,672,1),(1214,540,0),(1300,640,0),(1388,524,1),(1440,612,0),(1124,444,0),(1590,560,0),(1674,476,0),(1284,756,1),(950,950,0),(1760,640,0),(1530,780,0),(1700,560,1)]
    for i,(x,y,rn) in enumerate(P): w.add(zombie2(KS[(i*2+i//5)%5] if not rn else('brain','bald')[i%2],i*1.7,i,SK[(i*3)%4],TP[(i*3)%7],BT[i%4],run=bool(rn),female=i%4==1,reach=(i%3>0),extra='vest' if KS[(i*2+i//5)%5]=='helm' and not rn else None),x,y,True,foot=13)
    for i,(k,x,y,rn) in enumerate((('helm',290,648,0),('bald',392,786,1),('hair',250,790,0))): w.add(zombie2(k,i*2+1,30+i,SK[i],TP[i+2],BT[i],run=bool(rn),female=k=='hair',extra='vest' if k=='helm' else None),x,y,False,foot=13)
    w.add(hulk(),1800,850,True,foot=34); w.add(big(flash(3)),828,599,foot=0); w.add(big(flash(5,.7)),932,750,foot=0); w.add(big(flash(6,.62)),480,687,True,foot=0); w.build()
    for (x0,y0,x1,y1) in((890,567,1040,548),(976,718,1130,630),(436,655,316,618)):
        n=int(np.hypot(x1-x0,y1-y0)); 
        for t in range(n):
            if (t//16)%2==0: x=int(x0+(x1-x0)*t/n); y=int(y0+(y1-y0)*t/n); w.c.c[y:y+2,x]=(255,236,170); w.c.e[y:y+2,x]=True
    for i,(x,y,a) in enumerate(((1052,528,-.3),(1144,624,-.2),(300,592,3.4))):
        rd=random.Random(i)
        for _ in range(90): q=abs(rd.gauss(0,30)); b=a+rd.gauss(0,.55); X,Y=int(x+math.cos(b)*q),int(y+math.sin(b)*q); s=rd.choice([1,2,2,4]) if q<28 else rd.choice([1,2]); w.c.c[Y:Y+s,X:X+s]=R['blood'][rd.choice([2,3,3,4])]
    T_=(1.75,1.58,1.18); w.light(752,630,T_,940,-.04,.46,16); w.light(644,462,[v*.85 for v in T_],660,-.35,.40,16); w.light(556,722,[v*.85 for v in T_],600,math.pi+.1,.42,16); w.light(856,782,[v*.8 for v in T_],660,-.12,.42,16)
    fi=(1.4,.66,.2); w.light(566,910,fi,300,skip=20); w.light(890,600,[v*.8 for v in fi],230,skip=6); w.light(1760,260,(1.1,.13,.13),580); w.light(1210,208,(.5,.8,1.1),340); w.light(1776,790,(.9,.14,.12),260,skip=40); w.lit((.26,.30,.45),9); return w.final(G['night'][0],(.24,.30,.42))
if __name__=='__main__':
    im=scene(); TX.clear(); h=np.zeros((540,960,3),np.uint8)+np.array([255,0,255],np.uint8); 
    sm=np.array(Image.fromarray(im).resize((960,540),0)); b0=sm.copy(); hud(sm,'night'); ch=(sm!=b0).any(-1); mm=np.zeros((540,960),bool)
    for x,y,a,b in((10,456,292,74),(314,484,48,46),(366,484,48,46),(418,484,48,46),(766,456,184,74)): mm[y:y+b,x:x+a]=True
    mm|=ch; mm2=np.repeat(np.repeat(mm,2,0),2,1); up2=np.repeat(np.repeat(sm,2,0),2,1); im[mm2]=up2[mm2]; tx=list(TX); TX.clear(); p=Image.fromarray(im); d=ImageDraw.Draw(p); d.fontmode='1'
    for (x,y),s,col,size,f_,sh,an in tx:
        ft=ImageFont.truetype(HERE+'/vt.ttf',size*2); [d.text((x*2+a,y*2+b),s,font=ft,fill=sh,anchor=an) for a in(-2,0,2) for b in(-2,0,2,4)]; d.text((x*2,y*2),s,font=ft,fill=col,anchor=an)
    p.save('n_game.png')
    # bảng nhân vật
    F_=lambda z:ImageFont.truetype(HERE+'/vt.ttf',z); t=TH['night']; bg=np.array([172,172,174],np.uint8); 
    def row(sps,xs,H_,k,W_): a=np.zeros((H_,W_//k,3),np.uint8)+bg; [spr(a,s_,x,H_-s_.h-2) for s_,x in zip(sps,xs)]; return Image.fromarray(a).resize((W_//k*k,H_*k),0)
    Z=[zombie2('bald',i*2*math.pi/8,0) for i in range(8)]; O=[zombie2('hair',1.,1,'zgrey','red','navy',female=True),zombie2('helm',2.4,2,'zgreen','pants','brown',reach=0,extra='vest'),zombie2('brain',.9,3,'zrot','olive','pants',run=True),zombie2('gas',4,4,'zblue','leather','black')]; Hs=[hero2('fort',.8),hero2('kenza',.4,'smg',.6),hero2('bucker',.6,'shotgun',.7),hero2('renna',1.0,'smg')]
    r1=row([Z[1]]+O,[-20,74,168,254,350],122,4,1920); r2=row(Hs,[-14,104,224,346],122,4,1920); r3=row(Z,[-22+i*80 for i in range(8)],122,3,1920)
    out=Image.new('RGB',(1920,96+3*46+r1.height+r2.height+r3.height+1080+60),(8,8,12)); d=ImageDraw.Draw(out); d.fontmode='1'; d.rectangle((0,0,1920,84),fill=t['pn']); d.rectangle((0,82,1920,85),fill=t['ac']); d.text((28,10),'DÁNG NGƯỜI THẬT, PIXEL CHI TIẾT',font=F_(64),fill=t['tx']); y=92
    for cap,r_ in(('Trong trận, đúng cỡ khi chơi ở màn hình Full HD',p),('Quái, phóng to 4 lần',r1),('Bốn nhân vật, phóng to 4 lần',r2),('Bước đi của một con quái, 8 hình',r3)): d.text((24,y+6),cap,font=F_(32),fill=t['ac']); out.paste(r_,(0,y+44)); y+=r_.height+48
    out.crop((0,0,1920,y)).save('ZeltaRise_Dang_nguoi_that_mau.png')
    # hoạt ảnh
    fr=[]; N=16
    for i in range(N):
        ph=-i*2*math.pi/N*1; a=np.zeros((126,640,3),np.uint8)+np.array([44,46,56],np.uint8); a[118:]=(30,31,39); a[118]=(74,78,92)
        S=[zombie2('bald',-ph,0),zombie2('hair',-ph+1,1,'zgrey','red','navy',female=True),zombie2('helm',-ph+2,2,'zgreen','pants','brown',reach=0,extra='vest'),zombie2('brain',-ph*2,3,'zrot','olive','pants',run=True),hero2('fort',-ph*2),hero2('renna',-ph*2+1,'smg')]
        for s_,x in zip(S,(-14,84,180,282,392,520)): spr(a,s_,x,1)
        fr.append(Image.fromarray(a).resize((1920,378),0).quantize(128,dither=0))
    fr[0].save('ZeltaRise_Buoc_di_mau.gif',save_all=True,append_images=fr[1:],duration=80,loop=0)

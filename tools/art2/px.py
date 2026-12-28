HERE=__import__("os").path.dirname(__import__("os").path.abspath(__file__))
import numpy as np, cv2, math, random
def hx(s): return tuple(int(s[i:i+2],16) for i in(0,2,4))
def ramp(*a): return [hx(x) for x in a]
# mỗi dải 5 nấc: tối nhất -> sáng nhất, bóng ngả lạnh, sáng ngả ấm
R=dict(
 orange=ramp('3a1420','78281c','b8481c','e07426','f6ac4c'), hivis=ramp('5a5220','938828','c8bc3c','e8e070','fbf8c0'),
 navy=ramp('0e1020','181c34','262e4c','384668','54668a'), brownskin=ramp('28121a','4c2620','74402c','9c5e3e','c08458'),
 skin=ramp('4a2230','8a4840','c07858','e0a47c','f4cca4'), teal=ramp('0a1e2c','10383f','1c5e5e','2e8a80','62bca4'),
 red=ramp('280a18','541220','8a1e28','b83a34','dc6a50'), yellow=ramp('4a2414','8a4e18','c4842a','e6b244','f8dc80'),
 blue=ramp('10142c','1c2a4c','2e4672','486c98','78a0c0'), brown=ramp('1c1016','38201c','5a3826','805434','a87a4c'),
 dark=ramp('08070d','121119','1e1d28','2e2e3c','464858'), steel=ramp('12141e','242a36','3e4854','626e78','98a4a4'),
 white=ramp('4a4854','807c80','b4aea4','dcd6c4','f8f4e4'), hairk=ramp('0a0814','141226','22203c','363658','585c80'),
 hairb=ramp('1e0e12','3a1c18','603020','8a4c2c','b47444'), hairg=ramp('0a2420','124034','1e6844','34945a','74c078'),
 tan=ramp('2a2018','4a3a28','6e583a','947a52','b89e70'), olive=ramp('12160f','22291a','384228','545e38','7a8250'),
 zg=ramp('141c1c','2a3a2e','4a5e40','6e8454','98a870'), zp=ramp('1c1a26','36363e','5c5e58','868474','b0a88c'), zb=ramp('221618','442c28','6c4c38','947050','b89868'),
 blood=ramp('1c0408','400810','700e16','a01c1c','cc3a2c'), bone=ramp('4a3a38','806a58','b09a78','d4c49c','f0e8c8'),
 rag1=ramp('100e18','201e2c','343244','4c4a5c','68667a'), rag2=ramp('180c0e','321a18','502c24','704234','926048'), rag3=ramp('0c1618','182a2e','284246','3c5c5e','587c78'), rag4=ramp('1c1a16','343026','524c3a','726a52','968c6e'),
 rust=ramp('1c0c0e','3c1a14','66301c','904c26','b87038'), cteal=ramp('0a1820','12303a','1c4a52','2c686c','4a8c88'), cred=ramp('1e0a10','44161a','70261e','984028','bc6640'), cgrey=ramp('12141a','242830','3a4046','545c5e','767e7a'),
 pus=ramp('1e2a0c','3e5a10','74961a','b0d030','ecfc88'), wood=ramp('1a0e10','36201a','5a3a24','80582f','a87e46'), glass=ramp('0c2c44','145c80','2c98b8','70d4e0','d8fcf8'), lamp=ramp('7a3a10','c87820','fcc048','fff0a0','ffffe8'))
class Cv:
    def __init__(s,w,h): s.w,s.h=w,h; s.c=np.zeros((h,w,3),np.uint8); s.a=np.zeros((h,w),bool); s.e=np.zeros((h,w),bool)
    def mask(s,pts):
        m=np.zeros((s.h,s.w),np.uint8); cv2.fillPoly(m,[np.round(np.array(pts)).astype(np.int32)],1); return m>0
    def limb(s,pts,ws):
        """chuỗi khớp có bề dày"""
        m=np.zeros((s.h,s.w),bool); y,x=np.mgrid[0:s.h,0:s.w]
        for (p,q),(a,b) in zip(zip(pts,pts[1:]),zip(ws,ws[1:])):
            p=np.array(p,float);q=np.array(q,float);d=q-p;L=max(1e-6,d@d); t=np.clip(((x-p[0])*d[0]+(y-p[1])*d[1])/L,0,1); m|=np.hypot(x-p[0]-t*d[0],y-p[1]-t*d[1])<=a+(b-a)*t
        return m
    def put(s,m,r,sh=2,line=True,lit=True,base=2,em=False):
        """tô một mảng: sáng từ trên trái, bóng dưới phải, viền tối chỗ đè lên mảng khác"""
        m=m.copy(); S=lambda k,j:np.roll(np.roll(m,j,0),k,1)
        i=np.full(m.shape,base)
        if sh: 
            for k in range(1,sh+1): i[m&~S(-k,-k)]=base-1
            i[m&~S(-1,-1)&~S(-1,0)]=max(0,base-2) if sh>1 else base-1
        if lit: i[m&~S(1,1)&S(-1,-1)&S(-2,-1)]=min(4,base+1)
        if line:
            o=(S(1,0)|S(-1,0)|S(0,1)|S(0,-1))&~m&s.a; s.c[o]=r[0]
        s.c[m]=np.array(r,np.uint8)[np.clip(i,0,4)][m]; s.a|=m; s.e[m]=em; return m
    def poly(s,pts,r,**k): return s.put(s.mask(pts),r,**k)
    def dot(s,c,*p,em=False):
        for x,y in p:
            if 0<=x<s.w and 0<=y<s.h: s.c[y,x]=c; s.a[y,x]=True; s.e[y,x]=em
    def line(s,p,q,c,only=None):
        m=np.zeros((s.h,s.w),np.uint8); cv2.line(m,tuple(map(int,p)),tuple(map(int,q)),1,1); m=m>0
        if only is not None: m&=only
        s.c[m]=c; s.a|=m; return m
    def art(s,x,y,rows,key,em=''):
        for j,r in enumerate(rows):
            for i,ch in enumerate(r):
                if ch not in ' .' and 0<=x+i<s.w and 0<=y+j<s.h: s.c[y+j,x+i]=key[ch]; s.a[y+j,x+i]=True; s.e[y+j,x+i]=ch in em
    def outline(s,col=None,k=.30):
        a=np.pad(s.a,1); c=np.pad(s.c,((1,1),(1,1),(0,0))).astype(float); o=np.zeros_like(a); acc=np.zeros_like(c); n=np.zeros(a.shape)
        for dx,dy in((1,0),(-1,0),(0,1),(0,-1)): t=np.roll(a,(dy,dx),(0,1)); acc+=np.roll(c,(dy,dx),(0,1))*t[...,None]; n+=t; o|=t
        o&=~a; f=acc/np.maximum(n,1)[...,None]*k+np.array([5,4,10])*.6
        if col is not None: f[:]=col
        c[o]=f[o]; s.c=c.astype(np.uint8); s.a=a|o; s.e=np.pad(s.e,1); s.h+=2; s.w+=2; return s
    def rgba(s): return np.dstack([s.c,s.a*255]).astype(np.uint8)
def paste(dst,src,x,y,flip=False,mul=1.):
    """dst: Cv lớn"""
    c,a,e=src.c,src.a,src.e
    if flip: c,a,e=c[:,::-1],a[:,::-1],e[:,::-1]
    h,w=a.shape; x0,y0=max(0,x),max(0,y); x1,y1=min(dst.w,x+w),min(dst.h,y+h)
    if x1<=x0 or y1<=y0: return
    ss=(slice(y0-y,y1-y),slice(x0-x,x1-x)); ds=(slice(y0,y1),slice(x0,x1)); m=a[ss]; dst.c[ds][m]=(c[ss][m]*mul).clip(0,255); dst.a[ds]|=m; dst.e[ds][m]=e[ss][m]

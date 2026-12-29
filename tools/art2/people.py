"""Bảng hình nhân vật chơi được: thân (không tay), tay kèm súng xoay quanh vai, súng rời."""
from kit import *
WHO=['fort','kenza','bucker','renna']; GUN=['rifle','shotgun','smg','sniper','flame']
CW,CH,FX,FY=132,132,60,120      # ô thân: chân ở (FX,FY)
AW,AH,PX,PY=162,96,48,48        # ô tay: trục xoay ở (PX,PY)
WD=dict(fort=1.16,kenza=.96,bucker=1.1,renna=.86)
def cols(who):
    return Q[dict(fort='orange',kenza='teal',bucker='red',renna='yellow')[who]],Q[dict(fort='navy',kenza='black',bucker='brown',renna='navy')[who]],Q['dskin' if who=='fort' else 'skin'],WD[who]
def back(f,who,U):
    B=lambda a:[(U[0]+x,U[1]+y) for x,y in a]
    if who=='fort': f.poly(B([(-21,1),(-9,-2),(-9,24),(-21,23)]),Q['olive'],'cloth',70); f.limb(B([(-20,-3),(-9,-4)]),[3.6,3.6],Q['leather'],'cloth',71); f.poly(B([(-20,12),(-11,12),(-11,20),(-20,20)]),Q['olive'],'cloth',72)
    if who=='kenza': f.poly(B([(-19,1),(-8,0),(-8,22),(-19,22)]),Q['steel'],'flat',70); f.line(B([(-16,0)])[0],B([(-17,-22)])[0],Q['steel'][3]); f.dots((255,80,60),B([(-17,-23),(-17,-22)]),True); f.dots((140,255,150),B([(-17,5),(-15,5)]),True); f.dots(R['glass'][3],B([(-17,8),(-16,8),(-15,8)]),True)
    if who=='bucker': f.limb(B([(-19,-14),(-6,20)]),[1.6,1.6],Q['leather'],'flat',70); f.poly(B([(-28,-14),(-20,-21),(-14,-15),(-22,-7)]),Q['steel'],'flat',71)
    if who=='renna': f.limb(B([(-15,-6),(-5,22)]),[2,2],Q['black'],'flat',70); f.limb(B([(-16,-9),(-15,-6)]),[2.6,2.6],Q['leather'],'flat',72)
def torso(f,who,X,Y,U):
    T_,B_,r,w=cols(who); S=12.4*w; V=9.8*w
    m=f.poly([(X-V,Y+2),(X-V+1,Y-10),(U[0]-S,U[1]+8),(U[0]-S+2,U[1]+1),(U[0]-5,U[1]-3),(U[0]+6,U[1]-3),(U[0]+S-3,U[1]+1),(U[0]+S-1,U[1]+8),(X+V-1,Y-10),(X+V,Y+2)],T_,'cloth',42)
    for a,b in(((U[0]-7,U[1]+16),(X-3,Y-6)),((U[0]+7,U[1]+18),(X+4,Y-4)),((X-8,Y-5),(X-2,Y-2))): f.line(a,b,T_[1],m); f.line((a[0]+1,a[1]),(b[0]+1,b[1]),T_[5],m)
    if who=='fort':
        for d in(-7,5): q=m&(np.abs(f.X-U[0]-d)<1.8); f.c[q]=R['hivis'][3]; q=m&(np.abs(f.X-U[0]-d-1.6)<.6); f.c[q]=R['hivis'][1]
        q=m&(np.abs(f.Y-U[1]-20)<1.7); f.c[q]=R['hivis'][3]; q=m&(f.Y==np.round(U[1]+21)); f.c[q]=R['hivis'][1]; f.poly([(U[0]-13,U[1]+2),(U[0]-9,U[1]+1),(U[0]-9,U[1]+8),(U[0]-13,U[1]+8)],Q['black'],'flat',45); f.dots((255,80,60),[(U[0]-11,U[1]+3)],True)
    else:
        C=Q[dict(kenza='olive',renna='leather',bucker='leather')[who]]
        if who!='bucker': f.poly([(U[0]-8*w,U[1]+6),(U[0]+9*w,U[1]+6),(U[0]+8*w,U[1]+23),(U[0]-8*w,U[1]+23)],C,'cloth',46); [f.poly([(U[0]+a,U[1]+14),(U[0]+a+4,U[1]+14),(U[0]+a+4,U[1]+21),(U[0]+a,U[1]+21)],C,'cloth',47+a,flat=.2) for a in(-7,-2,3)]; [f.limb([(U[0]+a,U[1]-2),(U[0]+a*1.0,U[1]+7)],[1.6,1.6],C,'cloth',49) for a in(-6,6)]
        else:
            f.limb([(U[0]-9,U[1]),(X+8,Y-2)],[2.6,2.6],C,'leather',46); [f.dots(R['yellow'][3],[(U[0]-7+i*2.6,U[1]+3+i*4.4),(U[0]-7+i*2.6,U[1]+4+i*4.4)]) for i in range(6)]; f.poly([(U[0]-3,U[1]-3),(U[0]+6,U[1]-3),(U[0]+3,U[1]+7)],Q['white'],'cloth',48)
    if who=='renna': f.poly([(U[0]-8,U[1]-5),(U[0]+9,U[1]-5),(U[0]+10,U[1]+1),(U[0]+2,U[1]+5),(U[0]-9,U[1]+1)],Q['red'],'cloth',51)
    f.poly([(X-V,Y-2),(X+V,Y-2),(X+V,Y+2),(X-V,Y+2)],Q['leather'],'leather',52); f.poly([(X-1,Y-2),(X+3,Y-2),(X+3,Y+2),(X-1,Y+2)],Q['steel'],'flat',53); [f.poly([(X+a,Y-1),(X+a+5,Y-1),(X+a+5,Y+6),(X+a,Y+6)],Q['olive'],'cloth',54+a,flat=.1) for a in(-V,V-5)]
    if who in('bucker','fort'): f.wound(U[0]+2,U[1]+25,2.4,1.8,59,m)
    return m
def leg(f,who,h0,kn,an,ro,i,mu):
    T_,B_,r,w=cols(who); f.off(*h0); m=f.limb([h0,kn,an+np.array([0,-2])],[7.4*w,6.0*w,4.9*w],B_,'cloth',30+i,mul=mu); [f.line((kn[0]-4+a,kn[1]+b),(kn[0]+2+a,kn[1]+b+1),B_[1]*mu,m) for a,b in((0,-7),(1,5),(0,9))]; f.off(*an); foot(f,an[0],an[1]+.6,Q['leather'] if who in('renna','bucker') else Q['black'],'shoe',34+i,ro,mu)
    if who!='renna': f.off(*kn); f.poly([(kn[0]-3.4,kn[1]-4),(kn[0]+5,kn[1]-4),(kn[0]+5.4,kn[1]+3),(kn[0]+1,kn[1]+5),(kn[0]-3.4,kn[1]+3)],Q['steel'] if who!='bucker' else Q['leather'],'flat',36+i,mul=mu)
    if i==0: q=h0+np.array([1,8]); f.poly([(q[0]-5,q[1]-3),(q[0]+3,q[1]-3),(q[0]+3,q[1]+7),(q[0]-5,q[1]+7)],Q['leather'],'leather',38)
SEED=dict(fort=3,kenza=5,bucker=8,renna=11)
def shoulder(lean=4.,bob=0.): return np.array([FX-10+lean,FY-9-4-40.2+bob-31.+9])
def stand(who,mode,k):
    """mode idle/run"""
    f=F(CW,CH,SEED[who]); T_,B_,r,w=cols(who); gy=FY
    if mode=='idle': ph=k*math.pi/2; L=[(-3.,0,0),(4.,0,0)]; bob=.0; br=(0,.7,1.2,.6)[k]; lean=3.
    else: ph=k*math.pi/4; L=legs_pose(ph,15,10,gy); bob=abs(math.sin(ph))*2.4-1.; br=0; lean=8.
    hip=np.array([FX-6.,gy-4-39.+bob]); shd=hip+np.array([lean,-31.+br]); hd=shd+np.array([3.+lean*.2,-14.]); back(f,who,shd)
    for i in(1,0):
        fx,fy,ro=L[i]; h0=hip+np.array([4.4 if i else -3.8,0]); kn,an=ik(h0,np.array([h0[0]+fx+(2.5 if i else -1)*(mode=='idle'),gy-4+fy]),21,20.4,1); leg(f,who,h0,kn,an,ro*.8,i,.72 if i else 1.)
    f.off(*shd); f.limb([shd+np.array([1,0]),hd+np.array([0,6])],[4.6*min(w,1),4.4*min(w,1)],r,'skin',40,flat=-.3); torso(f,who,hip[0],hip[1],shd); f.off(*hd); hhead(f,hd[0],hd[1],who); return f.done(),shd
# (pha, x, y nhấc cổ chân, góc bàn chân) - một vòng chạy của người thật
KEY=[(0.,17.,-1.,-.28),(.07,12.5,0.,0.),(.17,1.,0.,0.),(.27,-11.,-.6,.18),(.35,-20.,-5.5,.75),(.46,-24.,-14.,1.25),(.58,-15.,-18.,1.15),(.70,2.,-15.,.65),(.82,17.,-9.5,.12),(.92,21.,-4.5,-.22)]
def leg_at(p):
    p%=1.; K=[(a-1,*b) for a,*b in KEY[-2:]]+KEY+[(a+1,*b) for a,*b in KEY[:2]]
    i=max(j for j in range(1,len(K)-2) if K[j][0]<=p); a,b,c,d=(np.array(K[i+j],float) for j in(-1,0,1,2)); t=(p-b[0])/(c[0]-b[0]); h=c[0]-b[0]
    m1=(c-a)/(c[0]-a[0])*h; m2=(d-b)/(d[0]-b[0])*h; q=(2*t**3-3*t*t+1)*b+(t**3-2*t*t+t)*m1+(-2*t**3+3*t*t)*c+(t**3-t*t)*m2; return q[1],min(0.,q[2]),q[3]
def run(who,k,n=12):
    """chạy: người thấp nhất lúc chân trụ gánh, cao nhất lúc hai chân rời đất"""
    p=k/n; f=F(CW,CH,SEED[who]); T_,B_,r,w=cols(who); gy=FY; L=[leg_at(p),leg_at(p+.5)]
    hip=np.array([FX-6.,gy-4-37.6+1.6*math.cos(4*math.pi*(p-.16))]); lean=9.5+.8*math.sin(4*math.pi*p); shd=hip+np.array([lean,-31.]); hd=shd+np.array([5.,-13.6]); back(f,who,shd)
    for i in(1,0):
        fx,fy,ro=L[i]; h0=hip+np.array([3.4 if i else -2.8,0]); kn,an=ik(h0,np.array([h0[0]+fx,gy-4+fy]),21,20.4,1); leg(f,who,h0,kn,an,ro,i,.72 if i else 1.)
    f.off(*shd); f.limb([shd+np.array([1,0]),hd+np.array([0,6])],[4.6*min(w,1),4.4*min(w,1)],r,'skin',40,flat=-.3); torso(f,who,hip[0],hip[1],shd); f.off(*hd); hhead(f,hd[0],hd[1],who); return f.done()
def headspr(who):
    f=F(60,70,SEED[who]); hhead(f,32,36,who); return f
def turn(s,ang):
    M=cv2.getRotationMatrix2D((32,36),-math.degrees(ang),1.); w=lambda a:cv2.warpAffine(a,M,(s.w,s.h),flags=cv2.INTER_NEAREST); return w(s.c.astype(np.float32)),w(s.a.astype(np.uint8))>0,w(s.e.astype(np.uint8))>0
def stamp(f,x,y,c,a,e):
    x0,y0=int(round(x))-32,int(round(y))-36; yy,xx=np.nonzero(a); Y=yy+y0; X=xx+x0; k=(Y>=0)&(Y<f.h)&(X>=0)&(X<f.w); f.c[Y[k],X[k]]=c[yy[k],xx[k]]; f.a[Y[k],X[k]]=True; f.e[Y[k],X[k]]=e[yy[k],xx[k]]
def bent(f,who,C,th,P):
    """thân người cuộn hoặc nằm: P là các điểm khớp quanh tâm, quay góc th"""
    T_,B_,r,w=cols(who); c,s=math.cos(th),math.sin(th); Z={k:np.array([C[0]+x*c-y*s,C[1]+x*s+y*c]) for k,(x,y) in P.items()}; bt=Q['leather'] if who in('renna','bucker') else Q['black']; at=T_ if who!='bucker' else r
    def sh(a,mu): f.limb([Z['a'+a],Z['t'+a]],[4.4,3.4],bt,'leather',34,mul=mu)
    f.limb([Z['s1'],Z['e1'],Z['w1']],[5*w,4.2*w,3.2],at,'cloth',20,mul=.7)
    f.limb([Z['h'],Z['k1'],Z['a1']],[7.2*w,6*w,4.8*w],B_,'cloth',31,mul=.7); sh('1',.7)
    m=f.limb([Z['h'],(Z['h']+Z['s'])/2,Z['s']],[10*w,11*w,11.6*w],T_,'cloth',42)
    ax=Z['s']-Z['h']; L=np.hypot(*ax); u=((f.X-Z['h'][0])*ax[0]+(f.Y-Z['h'][1])*ax[1])/L; q=m&(np.abs(u-1)<2.2); f.c[q]=Q['leather'][2]
    if who=='fort': q=m&(np.abs(u-L*.35)<1.8); f.c[q]=R['hivis'][3]
    elif who!='bucker': q=m&(u>L*.25)&(u<L*.75); f.c[q]=Q['olive' if who=='kenza' else 'leather'][3]*np.where(f.noise(2,3,5)>0,1.,.8)[...,None][q]
    f.limb([Z['s'],Z['n']],[4.4,4.4],r,'skin',40,flat=-.3); stamp(f,Z['n'][0],Z['n'][1],*turn(headspr(who),th+P['rot'][0]))
    f.limb([Z['h'],Z['k0'],Z['a0']],[7.4*w,6*w,4.9*w],B_,'cloth',30); sh('0',1.)
    f.limb([Z['s0'],Z['e0'],Z['w0']],[5.4*w,4.5*w,3.4],at,'cloth',60); f.limb([Z['w0'],Z['w0']+.1],[3.2,3.2],Q['black'] if who!='bucker' else r,'leather',61)
def roll(who,k):
    f=F(CW,CH,SEED[who]); th=k*math.pi/3
    P=dict(h=(-13,8),s=(4,-14),s1=(8,-10),e1=(18,-2),w1=(14,10),s0=(2,-9),e0=(14,2),w0=(8,13),k0=(8,9),a0=(-6,21),t0=(3,25),k1=(12,6),a1=(0,20),t1=(9,22),n=(15,-15),rot=(.95,0)); q=(0,-6,-9,-9,-6,0)[k]
    bent(f,who,(FX+2,FY-29+q),th,P); return f.done()
def down(who,k):
    f=F(CW,CH,SEED[who]); b=k*1.4
    P=dict(h=(-8,4),s=(20,0-b),s1=(22,3),e1=(14,10),w1=(2,9),s0=(19,-4-b),e0=(8,-7-b),w0=(5,-1-b),k0=(-26,-10-k),a0=(-38,6),t0=(-46,3),k1=(-28,6),a1=(-46,8),t1=(-52,3),n=(37,-3-b*.6),rot=(1.35,0)); bent(f,who,(FX+8,FY-13),0.,P); f.wound(FX+14,FY-14,4,3.4,77,f.a); f.drip(FX+12,FY-12,9,5,f.a,3); return f.done()
GX=dict(rifle=(15,38),shotgun=(15,41),smg=(15,36),sniper=(16,44),flame=(9,42)); HOLD=dict(fort=(0,1),kenza=(1,0),bucker=(-1,-3),renna=(2,2))
def gspr(gun,fit=0): return gun2(gun,fit,30 if fit&1 else 26)
def fits(gun): return [0]+[k for k in range(1,8) if not(k&1 and gun in('sniper','flame')) and not(k&4 and gun=='flame')]
def arms(who,gun,fit=0):
    f=F(AW,AH,SEED[who]); T_,B_,r,w=cols(who); U=np.array([PX+2.,PY-6.]); ox,oy=HOLD[who]; at=T_ if who!='bucker' else r; atx='cloth' if who!='bucker' else 'skin'; gl=Q['black'] if who!='bucker' else r
    if gun=='carry':
        sf=U+np.array([8*w,3]); hf=U+np.array([17,-30.]); f.limb([sf,sf+np.array([13,-9]),hf],[4.6*w,4*w,3.2],at,atx,20,mul=.74); f.limb([hf,hf+np.array([1,-3])],[3.1,3],gl,'leather',80,mul=.8)
        sn=U+np.array([-10*w,4]); hn=U+np.array([-6,-30.]); en=sn+np.array([-8,-13]); f.off(*sn); m=f.limb([sn,en,hn],[5.6*w,4.6*w,3.4],at,atx,60); f.limb([hn,hn+np.array([1,-3])],[3.2,3],gl,'leather',81); return f.done()
    gx,gy=U[0]-2+ox,U[1]+oy; a,b=GX[gun]; sf=U+np.array([9*w,3]); hf=np.array([gx+b,gy+13.]); ef=(sf+hf)/2+np.array([-1,6.+(2 if who=='renna' else 0)]); f.limb([sf,ef,hf],[4.6*w,3.9*w,3.2],at,atx,20,mul=.72)
    g=gspr(gun,fit); x0,y0=int(gx),int(gy); h_,w_=g.a.shape; h_=min(h_,f.h-y0); w_=min(w_,f.w-x0); s=(slice(y0,y0+h_),slice(x0,x0+w_)); G=g.a[:h_,:w_]; f.c[s][G]=g.c[:h_,:w_][G]; f.a[s]|=G; f.e[s][G]=g.e[:h_,:w_][G]
    f.off(*hf); f.limb([hf+np.array([-2,1]),hf+np.array([2,.5])],[2.9,2.8],gl,'leather',80,flat=.2); [f.dots(gl[1],[(hf[0]+q,hf[1]+2)]) for q in(-2,0,2)]
    sn=U+np.array([-10.5*w,4]); hn=np.array([gx+a,gy+17.]); en=np.array([sn[0]+(3 if who!='bucker' else -2),sn[1]+(17. if who!='renna' else 19)]); f.off(*sn); m=f.limb([sn,en,hn],[5.6*w,4.6*w,3.4],at,atx,60)
    if who=='bucker': f.limb([sn,sn*.4+en*.6],[6.4*w,6.*w],T_,'cloth',61); f.line((en[0]+3,en[1]-2),(en[0]+8,en[1]+1),BL[2],m)
    else: [f.line((en[0]-4,en[1]+q),(en[0]+2,en[1]+q+2),at[1],m) for q in(-6,-1,3)]
    if who=='fort': n=np.hypot(*(en-sn)); q=m&(np.abs((f.X-sn[0])*(en-sn)[0]+(f.Y-sn[1])*(en-sn)[1]-9*n)<1.8*n)&(f.Y<en[1]); f.c[q]=R['hivis'][3]
    if who=='kenza': f.poly([(sn[0]-4,sn[1]+6),(sn[0]+3,sn[1]+6),(sn[0]+3,sn[1]+12),(sn[0]-4,sn[1]+12)],Q['steel'],'flat',63); f.dots((140,255,190),[(sn[0]-1,sn[1]+8),(sn[0],sn[1]+8)],True)
    f.limb([hn+np.array([-1,0]),hn+np.array([2,-.5])],[3.1,2.9],gl,'leather',81,flat=.2); [f.dots(gl[1],[(hn[0]+2,hn[1]+q)]) for q in(-1,1)]
    return f.done()
def cell(a):
    kind,who,k=a
    if kind=='run': return run(who,k)
    if kind=='idle': return stand(who,kind,k)[0]
    if kind=='roll': return roll(who,k)
    if kind=='down': return down(who,k)
    return None if k is None else arms(who,*k)
if __name__=='__main__':
    J=[(m,w,k) for w in WHO for m,n in(('idle',4),('run',12),('roll',6),('down',2)) for k in range(n)]; A=[('arms',w,(g,ft) if ft==0 or g!='carry' and ft in fits(g) else None) for ft in range(8) for w in WHO for g in GUN+['carry']]
    with Pool(2) as p: S=p.map(cell,J+A,4)
    sheet('players',S[:len(J)],24,CW,CH); sheet('arms',S[len(J):],6,AW,AH)
    sheet('guns',[gun2(g,ft,30 if ft&1 else 26) if ft in fits(g) else None for ft in range(8) for g in GUN],5,90,30,off=[(3,0 if ft&1 else 1) for ft in range(8) for g in GUN])

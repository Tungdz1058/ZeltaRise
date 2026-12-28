"""Kẻ Bọc Giáp, Kẻ Tái Sinh, The Furnace Warden, The Mireborn: dựng từng phần rồi ghép theo tư thế"""
from kit import *
from show import slime
class L_:  # một lớp hình: xoay quanh khớp rồi ghép
    def __init__(s,c): s.c=c.c.astype(np.uint8); s.a=c.a.astype(np.uint8); s.e=c.e.astype(np.uint8)
def warp(l,M,w,h): g=lambda a:cv2.warpAffine(a,M,(w,h),flags=cv2.INTER_NEAREST); return g(l.c),g(l.a)>0,g(l.e)>0
def rot(px,py,ang,dx=0,dy=0,sx=1.,sy=1.): 
    M=cv2.getRotationMatrix2D((px,py),-math.degrees(ang),1.); M[:,2]+=(dx,dy); return M
def layer(o,l,M):
    c,a,e=warp(l,M,o.w,o.h); o.c[a]=c[a]; o.a|=a; o.e=(o.e&~a)|e
def shrink(c,k):
    """thu nhỏ rồi chỉnh lại bậc màu để vẫn là pixel gọn"""
    w,h=round(c.w*k),round(c.h*k); A=cv2.resize(c.a.astype(np.float32),(w,h),interpolation=cv2.INTER_AREA); C=cv2.resize(c.c.astype(np.float32)*c.a[...,None],(w,h),interpolation=cv2.INTER_AREA)/np.maximum(A,1e-3)[...,None]; N=cv2.resize(c.c,(w,h),interpolation=cv2.INTER_NEAREST).astype(np.float32); o=Cv(w,h); o.c=np.clip((C*.65+N*.35)*1.03,0,255).astype(np.uint8); o.a=A>.5; o.e=cv2.resize(c.e.astype(np.float32),(w,h),interpolation=cv2.INTER_AREA)>.45; return o
# ---------- The Furnace Warden ----------
WW,WH=390,324
def wpart(a): p,op,ph=a; return warden(ph,op,p)
def wframe(P,row,fr):
    """P: dict lớp; fr: tư thế"""
    o=Cv(500,420); k=lambda px,py,a,dx=0,dy=0: rot(px,py,a,dx+40,dy+66)
    X=206; q=dict(bob=0,lean=0,aL=0,aR=0,lL=(0,0),lR=(0,0)); q.update(fr); up=(q['lean']*60,q['bob']); b=P['body',row]
    layer(o,P['legR',0],k(X+40,210,q['lR'][0]*.012,q['lR'][0],q['lR'][1])); layer(o,P['armR',0],k(X+82,118,q['aR'],*up)); layer(o,P['legL',0],k(X-40,210,q['lL'][0]*.012,q['lL'][0],q['lL'][1])); layer(o,b,k(X,230,q['lean'],0,q['bob'])); layer(o,P['armL',0],k(X-86,118,q['aL'],*up)); return o
def warden_sheet(p):
    J=[('body',0,1.),('body',1,1.),('legL',0,1.),('legR',0,1.),('armL',0,1.),('armR',0,1.)]; P={(a,b):L_(c) for (a,b,_),c in zip(J,p.map(wpart,J))}
    F_=[]
    for i in range(8):
        t=i*math.pi/4; g=lambda u:(12*math.cos(u),-max(0,math.sin(u))*15); F_.append(dict(bob=-abs(math.sin(t))*5+2,lean=.02*math.sin(t),aL=.10*math.cos(t),aR=.10*math.cos(t),lL=g(t),lR=g(t+math.pi)))
    F_+=[dict(aL=2.15,aR=-2.25,bob=-6),dict(aL=2.15,aR=-2.25,bob=-9,lean=-.03),dict(aL=-.35,aR=.35,bob=16,lean=.05,lL=(-10,0),lR=(12,0)),dict(aL=.55,aR=-.9,lean=.20,bob=8,lL=(-16,0),lR=(18,-6)),dict(aL=.7,aR=-1.05,lean=.24,bob=4,lL=(16,-8),lR=(-18,0)),dict(aL=-.12,aR=.12,lean=.10,bob=22,lL=(-8,0),lR=(8,0))]
    S=[]
    for row in(0,1):
        for fr in F_: c=shrink(wframe(P,row,fr),.80); S.append(c.outline(OUT))
    sheet('brute',S,7,402,336,off=[(1,1)]*len(S))
# ---------- Kẻ Bọc Giáp ----------
def brutek(ph,act,bare=False):
    f=F(246,216,31); r=Q['zrot']; g=205; X=112; I=Q['iron']; U=Q['rust']; s=math.sin(ph); c=math.cos(ph); walk=act==0; lean=(0,-8,16,2)[act]; bob=(abs(s)*3 if walk else (0,-3,8,14)[act]); Y=bob
    def plate(P,k,pal=U,rs=.9): p=f.poly([(X+lean+x,Y+y) for x,y in P],pal,'flat',k,grad=.5); patch(f,p,rs,I,k+1,8,.2); [f.line((X+lean+x,Y),(X+lean+x,Y+216),pal[1],p) for x in range(-60,70,8)]; [f.line((X+lean+x+1,Y),(X+lean+x+1,Y+216),pal[5],p) for x in range(-60,70,8)]; hi=p&~np.roll(p,1,0); f.c[hi]=pal[6]; return p
    # tay xa
    b=(X+34+lean,66+Y); e,h={0:((X+58,92+Y+s*4),(X+70,124+Y-s*5)),1:((X+60,46),(X+62,24)),2:((X+72+lean,70+Y),(X+100+lean,84+Y)),3:((X+52,104+Y),(X+58,140+Y))}[act]; arm(f,b,e,h,12,r,1,.74,15,True,1.2)
    for sd in(1,-1):
        t=ph+(0 if sd>0 else math.pi); dx=14*math.cos(t) if walk else (16*sd if act==2 else 8*sd); dy=-max(0,math.sin(t))*13 if walk else 0; mu=.76 if sd>0 else 1.; x0=X+sd*15+lean*.3; fx=X+sd*8+dx; kx=(x0+fx)/2+7; ky=162+dy*.6+Y*.4
        blob(f,[(x0,138+Y,16,22,.1*sd),(kx,ky,11,15),(fx+1,184+dy,9.5,16)],Q['pants'] if sd<0 else Q['black'],'cloth',20+sd,mul=mu); q=f.poly([(kx-11,ky-11),(kx+10,ky-13),(kx+11,ky+7),(kx-10,ky+9)],U,'flat',24+sd,mul=mu); [boil(f,kx+a,ky+b_,1.6,I) for a,b_ in((-7,-7),(6,-8),(6,3),(-7,5))]; f.poly([(fx-10,194+dy),(fx+8,193+dy),(fx+17,200+dy),(fx+17,206+dy),(fx-11,206+dy)],Q['leather'],'leather',26+sd,mul=mu)
    # thân
    P=[(-2,116,28,24),(-14,92,24,26,.2),(12,92,24,26,-.2),(-20,68,24,20,-.3),(18,68,24,20,.3),(0,56,24,16),(-4,122,24,16)]; m=blob(f,[(X+lean+b_[0],b_[1]+Y,*b_[2:]) for b_ in P],r,'skin',30); veins(f,m,16,BL[1],2,32); patch(f,m,1.2,Q['raw'],31,9,.1)
    # lưng: khối u đỏ rực, chỗ yếu
    bx,by=X-40+lean,84+Y; m2=blob(f,[(bx,by,17,22,.2),(bx+4,by-18,13,12),(bx+2,by+20,12,12)],Q['raw'],'skin',40); [boil(f,bx+a,by+b_,q,np.array([EM[0]]+EM+[EM[4]],float),True) for a,b_,q in((-6,-4,5.2),(-9,10,3.8),(0,-20,3.4),(-1,22,3))]; veins(f,m2,8,BL[4],4,18)
    f.poly([(X-28+lean*.6,130+Y),(X+27+lean*.6,128+Y),(X+27+lean*.5,138+Y),(X-28+lean*.5,140+Y)],Q['leather'],'leather',50); f.poly([(X-6+lean*.6,127+Y),(X+8+lean*.6,127+Y),(X+8+lean*.6,141+Y),(X-6+lean*.6,141+Y)],Q['steel'],'flat',51)
    if not bare:
        p=plate([(-16,60),(34,54),(42,76),(38,112),(26,124),(-12,126),(-20,96)],60); patch(f,p,1.6,Q['raw'],63,8,.4); [boil(f,X+lean+a,b_+Y,2.4,I) for a,b_ in((-12,64),(10,60),(30,60),(36,84),(33,106),(8,119),(-9,120),(-15,92))]
    else: f.wound(X+lean+8,92+Y,18,22,64,m); [f.limb([(X+lean-6,76+i*9+Y),(X+lean+24,79+i*9+Y)],[2.4,1.6],Q['bone'],'skin',65+i) for i in range(4)]
    # đầu
    hx_,hy_=X+20+lean*1.5,40+Y+(6 if act==3 else 0); f.limb([(X+10+lean,60+Y),(hx_-3,hy_+6)],[14,11],r,'skin',70,flat=-.3); m=blob(f,[(hx_,hy_,13,14),(hx_+4,hy_+9,9,8)],r,'skin',71); maw(f,hx_+6,hy_+10,.05,8.5,(4.4,6.5,5.5,3)[act],6,7,False)
    if not bare: p=f.poly([(hx_-13,hy_+2),(hx_-13,hy_-9),(hx_-5,hy_-16),(hx_+7,hy_-15),(hx_+14,hy_-7),(hx_+14,hy_+3),(hx_+2,hy_+5)],I,'flat',72,grad=.5); patch(f,p,.9,U,73,6,.3); f.poly([(hx_-1,hy_-5),(hx_+14,hy_-6),(hx_+14,hy_-1),(hx_-1,hy_)],Q['black'],'flat',74)
    else: f.wound(hx_-4,hy_-9,5,4,75,m)
    [f.dots((255,110,40),[(round(hx_)+a,round(hy_-3)+b_) for b_ in(0,1)],True) for a in(3,4,9,10)]; f.dots((255,230,170),[(round(hx_)+4,round(hy_)-3),(round(hx_)+10,round(hy_)-3)],True)
    # tay búa bê tông
    b=np.array([X-26+lean,66.+Y]); e,h={0:(b+[-8+s*4,32],b+[4+s*9,62]),1:(b+[-12,-24],b+[10,-38]),2:(b+[18,30],b+[62,30]),3:(b+[-4,36],b+[-2,72])}[act]; arm(f,b,e,h,16,r,80,1,8,False,1.,0); 
    if not bare: plate_=[(b[0]-20,b[1]-10),(b[0]-8,b[1]-22),(b[0]+10,b[1]-18),(b[0]+18,b[1]-2),(b[0]+8,b[1]+16),(b[0]-16,b[1]+14)]; p=f.poly(plate_,U,'flat',82,grad=.5); patch(f,p,.9,I,83,7,.2); hi=p&~np.roll(p,1,0); f.c[hi]=U[6]; [boil(f,b[0]+a,b[1]+b_,2,I) for a,b_ in((-13,-6),(4,-13),(10,3),(-9,8))]; [spike(f,b[0]+a,b[1]-18+abs(a)*.4,-1.7+a*.03,13,3.4,I,a) for a in(-10,2)]
    d=(h-e)/np.hypot(*(h-e)); C_=h+d*14; n_=np.array([-d[1],d[0]]); W=Q['white']*.62; W=np.array([W[0]*.8,*W[1:]]); pts=[C_+d*u+n_*v for u,v in((-16,-13),(-12,-19),(9,-20),(18,-10),(17,12),(8,19),(-13,17),(-17,8))]; k=f.poly(pts,W,'skin',90,grad=.7); patch(f,k,1.1,Q['raw'],91,7,.2); [f.line(C_+d*a+n_*b_,C_+d*c_+n_*e_,W[0],k) for a,b_,c_,e_ in((-12,-8,2,2),(2,2,14,-4),(2,2,8,14))]
    for u,v,u2,v2 in((16,-6,28,-10),(17,6,29,9),(4,19,8,29),(2,-20,8,-30),(-8,18,-12,27)): f.limb([C_+d*u+n_*v,C_+d*u2+n_*v2],[1.8,1.2],U,'flat',92)
    f.limb([h-d*4+n_*8,h-d*4-n_*8],[2.4,2.4],Q['steel'],'flat',93); return f.done()
def el(a): row,k=a; return brutek(k*math.pi/4 if k<8 else .7,max(0,k-7),row==1)
# ---------- Kẻ Tái Sinh ----------
def rev(ph,act,wet):
    """act: 0 đi, 1 giơ tay đập, 2 phun, 3 loạng choạng, 4 nằm"""
    if act==4: return revlie(wet)
    f=F(250,226,81); r=Q['slime'] if wet else Q['flesh']; d=Q['raw'] if not wet else Q['drown']; g=217; s=math.sin(ph)*3; X=122+(0,-4,8,-6)[act]; Y=8+(abs(math.sin(ph))*3 if act==0 else (0,-2,4,12)[act]); walk=act==0
    A=dict(far=((X+62,56-s+Y),(X+82,88-s+Y)),near=((X-62,98+s+Y),(X-52,136+s+Y)))
    if act==1: A=dict(far=((X+62,50),(X+72,28)),near=((X-68,58),(X-70,36)))
    if act==2: A=dict(far=((X+58,90+Y),(X+74,118+Y)),near=((X-60,104+Y),(X-76,132+Y)))
    if act==3: A=dict(far=((X+48,100+Y),(X+54,134+Y)),near=((X-50,106+Y),(X-46,146+Y)))
    arm(f,(X+30,72+Y),*A['far'],11,r,1,.74,18,True,1.2); arm(f,(X-22,58+Y),(X-52,38+s+Y),(X-42,20+s*.4+Y),8,d,8,.78,14,True,1.1); arm(f,(X+22,56+Y),(X+44,28-s+Y),(X+62,14-s+Y),6.5,d,14,.78,12)
    for sd,x0,mu_ in((1,X+17,.76),(-1,X-16,1.)):
        t=ph+(0 if sd>0 else math.pi); dx=15*math.cos(t) if walk else 6*sd; dy=-max(0,math.sin(t))*14 if walk else 0; fx=X+sd*22+dx; kx=(x0+fx)/2+sd*4
        blob(f,[(x0,140+Y*.6,18,24,.1*sd),(kx,166+dy*.6,13,18),(fx+2,192+dy,10,17)],r if sd<0 else d,'skin',20+sd,mul=mu_); f.poly([(fx-10,204+dy),(fx+8,203+dy),(fx+20,211+dy),(fx+20,217+dy),(fx-12,217+dy)],r,'skin',24+sd,mul=mu_); [spike(f,fx+16+i*2,213+i+dy,.25,8,2,Q['claw']) for i in(0,1)]
    f.off(X,Y); B=lambda L:[(X+a,b+Y,*c) for a,b,*c in L]
    blob(f,B([(6,44,15,16)]),r,'skin',50); m=blob(f,B([(0,122,30,22),(-14,98,20,24,.2),(14,98,20,24,-.2),(-20,72,24,20,-.3),(20,72,24,20,.3),(0,62,22,16),(-32,58,15,14),(34,60,15,14),(-12,110,9,8),(4,110,9,8),(-10,124,9,8),(6,125,9,8)]),r,'skin',30)
    patch(f,m,1.1,Q['zgrey'] if not wet else Q['moss'],36,14,.1); q=patch(f,m,.7,d,32,11,.1); veins(f,m,18,BL[1] if not wet else Q['slime'][1],2,34); e=q&~np.roll(q,-1,0); f.c[e]=r[6]
    for i in range(7): f.limb([(X+14,82+i*7+Y),(X+38-i*2,78+i*7+Y)],[2.2,1.5],Q['bone'],'skin',34+i)
    f.wound(X-16,96+Y,9,13,40,m); tent(f,[(X-16,104+Y),(X-6,120+Y),(X-22,130+Y),(X-10,146+s+Y)],3.2,1.4,d,41); tent(f,[(X-19,104+Y),(X-28,116+Y),(X-18,126+Y),(X-26,138-s+Y)],2.6,1.2,d,42)
    for x,y,a in((-34,80,2.6),(-30,92,2.9),(40,100,.3),(-4,140,1.6)): x+=X; y+=Y; arm(f,(x,y),(x+math.cos(a)*7,y+math.sin(a)*7),(x+math.cos(a+.4)*13,y+math.sin(a+.4)*13),2.6,Q['skin'],44,1,5,False)
    maw(f,X-2,116+Y,-.15,17,(6.5+s*.4,9,8,5)[act],3,10,True); hy=Y+(8 if act==3 else 0)
    m=blob(f,[(X+a,b+hy,*c) for a,b,*c in((12,24,14,14),(18,33,9,9),(5,30,10,11),(12,14,11,7))],r,'skin',51); f.wound(X+6,15+hy,6,4,52,m); maw(f,X+21,36+hy,.12,(10,11,12,9)[act],(5.5,8,10,4)[act],6,7,True); eye(f,X+12,24+hy,4,(1,.2)); eye(f,X+23,23+hy,3.2,(1,.2)); f.poly([(X+5,19+hy),(X+17,18+hy),(X+16,21+hy),(X+7,22+hy)],r,'skin',53)
    if act==2: q=((f.X-X-21)/9)**2+((f.Y-36-hy)/7)**2<1; f.c[q]=PG[2]; f.e|=q; [f.line((X+30,34+hy+i*2),(X+44+i*3,32+hy+i*3),PG[1+i%3]) for i in range(5)]
    f.limb([(X-28,52+Y),(X-32,42+Y)],[8,7],d,'skin',54); f.off(X-33,36+Y); zhead(f,X-33,34+Y,Q['skin'],'plain',90,2.2); f.wound(X-39,30+Y,3.4,4.4,91,f.a)
    m=arm(f,(X-36,68+Y),*A['near'],15,r,60,1,22,True,1.25); [boil(f,X+x,y+Y,q) for x,y,q in((-46,74,4),(-52,82,2.8),(-40,66,2.4),(30,54,3.2),(36,62,2.2))]
    if wet: rd=random.Random(5); [(lambda x:(lambda col:len(col) and f.line((x,col[-1]),(x,min(f.h-2,col[-1]+rd.randint(3,16))),r[5]))(np.nonzero(f.a[:200,x])[0]))(rd.randint(X-60,X+70)) for _ in range(26)]; weeds(f,f.a&(f.Y<110),14,4)
    else: [spike(f,A['near'][0][0]+2+i*3,A['near'][0][1]-10+i*9,2.9,11,2.6,Q['bone'],i) for i in range(4)]; embers(f,m&(f.noise(20,20,7)>.6),99,.05,8)
    return f.done()
def revlie(wet):
    f=F(250,226,82); r=Q['slime'] if wet else Q['flesh']; d=Q['raw']; X,Y=124,196; blob(f,[(X,Y+16,92,8)],BL and np.array([BL[0],BL[0],BL[1],BL[1],BL[2],BL[2],BL[3]],float),'skin',1); m=blob(f,[(X-52,Y+6,26,14),(X-26,Y-2,30,19),(X+4,Y-6,32,22),(X+34,Y,26,17),(X+58,Y+6,16,12),(X-74,Y+10,18,9)],r,'skin',2); patch(f,m,.6,d,3,9,.1); veins(f,m,16,BL[1],4,30); [f.limb([(X-12+i*8,Y-18),(X-8+i*8,Y+6)],[2.2,1.4],Q['bone'],'skin',5+i) for i in range(5)]; arm(f,(X+40,Y-4),(X+62,Y-22),(X+84,Y+4),8,r,10,1,14); arm(f,(X-20,Y+2),(X-34,Y+16),(X-8,Y+18),9,r,16,1,14); zhead(f,X+72,Y+2,Q['skin'],'plain',20,2.4); maw(f,X+4,Y+2,.1,18,6,5,9,True)
    for x,y,a in((X-30,Y-18,-1.7),(X+22,Y-24,-1.3),(X-56,Y-6,-2.)): e=(x+math.cos(a)*10,y+math.sin(a)*10); arm(f,(x,y),e,(e[0]+math.cos(a+.5)*10,e[1]+math.sin(a+.5)*10),3.4,Q['skin'],30,1,7)
    [boil(f,X+a,Y+b,q) for a,b,q in((-44,-6,4),(-6,-24,3.4),(48,-10,3))]; return f.done()
def rv(a): row,k=a; return rev(k*math.pi/4 if k<8 else .7,max(0,k-7),row==0)
# ---------- The Mireborn ----------
def mir(a):
    k,shut=a; ph=k*math.pi/2; M=mireborn2(ph,0,shut,False); C=Cv(960,540); paste(C,M,480-M.w//2,452-M.h+1+0); 
    keep=C.e.copy(); c0=C.c.copy(); slime(C,0,ph); C.e=keep; new=(np.abs(C.c.astype(int)-c0).sum(-1)>0)&~C.a; al=C.a*255; al[new]=np.clip(90+C.c[new].max(-1)*.9,110,235); C.c[new]=np.clip(C.c[new]*1.25,0,255); C.a|=new; o=Cv(720,456); o.al=al[16:472,120:840]; o.c=C.c[16:472,120:840].copy(); o.a=C.a[16:472,120:840].copy(); o.e=C.e[16:472,120:840].copy(); return o
def eyes_():
    f=F(126,48,99); X,Y=39,24; q=((f.X-X)/37)**2+((f.Y-Y)/22)**2; f.paint(q<1,-(f.X-X)*.008-(f.Y-Y)*.024+.28,rp('4a2c2c','7a5648','a88a6c','d2bc94','ece0be','f8f2da','ffffff'),'flat',1); h=q<1; rd=random.Random(2)
    for a_ in np.linspace(0,6.28,30,False):
        x,y=X+math.cos(a_)*36,Y+math.sin(a_)*21
        for j in range(rd.randint(8,18)): x-=math.cos(a_)*1.1+rd.uniform(-.5,.5); y-=math.sin(a_)*.8+rd.uniform(-.5,.5); f.dots((188,48,40),[(x,y)]) if h[int(y)%48,int(x)%126] else None
    X=102; d=np.hypot(f.X-X,f.Y-Y); an=np.arctan2(f.Y-Y,f.X-X); q=d<16.5; ir=np.array([hx('14281e'),hx('28503a'),hx('46805a'),hx('7ab47e'),hx('b6dca0')],float); f.c[q]=ir[np.clip(np.floor(2.4+np.sin(an*17)*1.0+f.noise(1.5,1.5,72)*.7-(d>13.5)*2),0,4).astype(int)][q]; f.a|=q; f.c[d<7]=(5,4,8); f.c[np.hypot(f.X-X+6,f.Y-Y+7)<3.2]=(255,255,250); o=Cv(126,48); o.c=np.clip(f.c,0,255).astype(np.uint8); o.a=f.a; return o
def hand_():
    f=F(200,190,98); r=Q['drown']; X=100; m=blob(f,[(X-14,34,34,40,.1),(X+4,80,36,44),(X-2,128,44,38),(X-18,58,26,30)],r,'skin',1,crease=2.2); patch(f,m,.1,Q['mud'],2,13,-.4); patch(f,m,1.,Q['raw'],3,11,-.1); veins(f,m,16,BL[1],4,44); pits(f,m,X+8,70,16,34,5); weeds(f,m&(f.Y<110),22,6)
    for i in range(5): x=X-46+i*23; y=146+abs(i-2)*3; f.limb([(x*.7+X*.3,y-14),(x,y+8),(x+(i-2)*2,y+22)],[11,10,7],r,'skin',8+i); f.dots(r[6],[(x-3,y-3),(x-2,y-3)]); spike(f,x+(i-2)*2,y+22,1.57-(i-2)*.1,17,5.6,Q['claw'],i)
    [boil(f,x,y,q,np.array([hx('1e3008')]+PG+[hx('ffffec')],float),True) for x,y,q in((X-20,92,5),(X-10,100,3.4),(X+24,54,4))]; return f.done()
if __name__=='__main__':
    only=sys.argv[1:]
    with Pool(2) as p:
        if not only or 'w' in only: warden_sheet(p)
        if not only or 'e' in only: sheet('elite',p.map(el,[(r,k) for r in(0,1) for k in range(11)]),11,246,216)
        if not only or 'r' in only: sheet('reviver',p.map(rv,[(r,k) for r in(0,1) for k in range(12)]),12,252,228)
        if not only or 'm' in only: sheet('mireborn',p.map(mir,[(k,s) for s in(True,False) for k in range(4)]),4,720,456); sheet('mirehand',[hand_()],1,201,192); sheet('mire_eye',[eyes_()],1,126,48,off=[(1,1)])

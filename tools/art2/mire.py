"""Trận The Mireborn: Boss mất nhầy, khúc tay, rùa, súng pháo, phụ kiện, trụ xoay, van xả, xác xe, kẽm gai"""
from fixt import *
from big import mir,eye,maw,boil,pits
import fixt
def bare(k):
    """Boss đã chảy hết lớp nhầy: thịt sống, mắt mở"""
    M=mireborn2(k*math.pi/2,0,False,False); C=Cv(960,540); paste(C,M,480-M.w//2,453-M.h); o=Cv(720,456); o.c=C.c[16:472,120:840].copy(); o.a=C.a[16:472,120:840].copy(); o.e=C.e[16:472,120:840].copy()
    l=o.c.astype(float); t=np.random.default_rng(5).random((456,720)); h=o.a&~o.e; l[h]=l[h]*np.array([1.12,.92,.84]); w=h&(t>.985)&(l.max(-1)>70); l[w]=np.array([232,196,150]); o.c=l.clip(0,255).astype(np.uint8); return o
def armseg(k):
    f=F(96,96,700+k); r=Q['drown']; m=blob(f,[(46,46,32,30,.3*k),(60,56,26,24),(36,60,24,22),(54,32,22,20)],r,'skin',1+k,crease=2.); patch(f,m,.2,Q['mud'],2+k,12,-.4); patch(f,m,.9,Q['raw'],3+k,10,-.1); veins(f,m,8,BL[1],4+k,30); weeds(f,m,14,6+k); boil(f,38+k*8,40,4-k%2,np.array([hx('1e3008')]+PG+[hx('ffffec')],float),True); return f.done()
def turtle(i):
    """0,1 đang bơi; 2 há miệng phun; 3 lật ngửa làm bè"""
    f=F(174,132,720); X,Y=82,72; sh=Q['mud'] if i<3 else Q['bone']; sk=Q['drown']; s=(3,-3,0,0)[i]
    if i==3:
        blob(f,[(X,Y+22,72,22)],Q['black'],'flat',1); m=blob(f,[(X,Y+8,68,38)],Q['bone'],'skin',2,crease=0,depth=.5); q=((f.X-X)/58)**2+((f.Y-Y-6)/29)**2; e=np.abs(q-1)<.06; f.c[e&m]=Q['bone'][2]
        for a,b,c,d in((X-56,Y+6,X+56,Y+6),(X-24,Y-24,X-24,Y+36),(X+24,Y-24,X+24,Y+36)): f.line((a,b),(c,d),Q['bone'][1],m); f.line((a,b+1),(c,d+1),Q['bone'][5],m)
        [f.wound(X+a,Y+b,7,5,9+k,m) for k,(a,b) in enumerate(((-40,-4),(30,18),(6,-14)))]; patch(f,m&(q>.75),.3,Q['mud'],6,9,-.2); veins(f,m,8,BL[1],7,20)
        for x,y,a in((X-58,Y-10,-2.5),(X+58,Y-10,-.6),(X-60,Y+26,2.7),(X+60,Y+24,.5)): f.limb([(x,y),(x+math.cos(a)*14,y+math.sin(a)*10-4),(x+math.cos(a)*18,y+math.sin(a)*8-13)],[8,6,4],sk,'skin',20); [spike(f,x+math.cos(a)*18+j*3,y+math.sin(a)*8-14,-1.5+j*.3,6,1.8,Q['claw'],j) for j in(-1,0,1)]
        return f.done()
    [f.limb([(X+a,Y+b),(X+a*1.35,Y+b+10+s*c),(X+a*1.5,Y+b+18+s*c)],[11,9,7],sk,'skin',20+c) for a,b,c in((-46,14,1),(44,18,-1),(-30,24,-1),(24,26,1))]
    m=blob(f,[(X-6,Y+2,60,38),(X-6,Y-14,44,30),(X-34,Y+8,28,24),(X+24,Y+8,28,24)],sh,'skin',3,crease=1.2); patch(f,m,.55,Q['moss'],4,11,.1)
    for a,b,w in((-30,-14,15),(-4,-24,17),(22,-12,15),(-14,6,15),(12,10,14),(-42,8,11)): 
        q=((f.X-X-a)/w)**2+((f.Y-Y-b)/(w*.72))**2; e=(np.abs(q-1)<.13)&m; f.c[e]=sh[0]; e=(np.abs(q-.72)<.07)&m&(f.Y<Y+b); f.c[e]=sh[5]
    [spike(f,X-40+j*17,Y-18-abs(2-j)*-5,-1.9+j*.16,17,5,Q['bone'],j) for j in range(5)]; veins(f,m,10,BL[1],5,22); [boil(f,X+a,Y+b,q,G5,True) for a,b,q in((-20,-6,4),(30,2,3),(4,-14,3))]
    f.wound(X-2,Y+20,14,5,8,m,True)
    hx_,hy=X+66,Y+6+s*.5; f.limb([(X+46,Y+10),(hx_-4,hy+2)],[13,12],sk,'skin',30); m=blob(f,[(hx_,hy,17,13),(hx_+9,hy+4,12,9)],sk,'skin',31); maw(f,hx_+9,hy+5,.1,12,(5,4,10)[i],6,6,True); eye(f,hx_+2,hy-6,4.4,(1,.1),(200,40,30)); pits(f,m,hx_-8,hy,8,8,2); f.wound(hx_-8,hy+6,4,4,9,m)
    if i==2: q=((f.X-hx_-14)/8)**2+((f.Y-hy-5)/6)**2<1; f.c[q]=PG[2]; f.e|=q
    q=f.a&(f.Y>Y+36); f.c[q]=f.c[q]*.45+np.array(hx('16382c'))*.55; return f.done()
def relic(i):
    """bệ đá đặt phụ kiện súng: 0 nòng, 1 ống dẫn, 2 kim áp suất, 3 bệ trống"""
    f=O(120,156,740+i); X=60; g=150; r=Q['zgrey']; m=f.poly([(X-46,g-14),(X+46,g-14),(X+50,g),(X-50,g)],r,'skin',1); m|=f.poly([(X-34,g-52),(X+34,g-52),(X+38,g-14),(X-38,g-14)],r,'skin',2); m|=f.poly([(X-42,g-64),(X+42,g-64),(X+40,g-52),(X-40,g-52)],r,'skin',3,flat=.2); patch(f,m,.7,Q['moss'],4,10,.1); [f.line(a,b,r[1],m) for a,b in(((X-20,g-50),(X-8,g-30)),((X-8,g-30),(X-16,g-16)),((X+22,g-60),(X+14,g-40)))]; weeds(f,m,16,5); f.led(X-4,g-36,CY if i<3 else RD,9,5,i<3)
    y=g-66
    if i==0: f.limb([(X-30,y-12),(X+30,y-20)],[12,10],S,'flat',6); f.box(X-34,y-26,X-22,y,Q['rust'],7); f.box(X+22,y-34,X+34,y-8,D,8); [f.box(X-14+j*13,y-28+j*-1,X-8+j*13,y-3-j,Q['red'],9+j) for j in(0,1,2)]; f.dots(S[6],[(X-20+j*4,y-21-j//2) for j in range(9)])
    if i==1: f.limb([(X-28,y-8),(X-28,y-34),(X,y-44),(X+26,y-32),(X+26,y-8)],[8]*5,Q['yellow'],'flat',6); [f.box(X+x-12,y-14,X+x+12,y-6,S,7) for x in(-28,26)]; f.box(X-7,y-56,X+7,y-36,S,9); f.wheel(X,y-52,12,Q['red'],10)
    if i==2: blob(f,[(X,y-28,26,26)],S,'flat',6); q=np.hypot(f.X-X,f.Y-y+28)<20; f.paint(q,np.full(q.shape,.5),W,'flat',7); [f.line((X+math.cos(a)*14,y-28+math.sin(a)*14),(X+math.cos(a)*18,y-28+math.sin(a)*18),D[0]) for a in np.linspace(2.4,7.0,9)]; q=(np.abs(np.hypot(f.X-X,f.Y-y+28)-16)<2.5)&(f.X>X+4)&(f.Y>y-34); f.c[q]=(190,40,30); f.limb([(X,y-28),(X+10,y-40)],[2,1.2],Q['red'],'flat',8); blob(f,[(X,y-28,4,4)],D,'flat',9); f.box(X-10,y-5,X+10,y+2,D,10)
    return f.done()
def cannon(i):
    """bệ súng pháo lửa: 0 còn thiếu, 1 đủ, 2 nát"""
    f=O(222,150,750+i); X=111; g=144; f.paint(((f.X-X)/104)**2+((f.Y-g+20)/20)**2<1,-(f.Y-g+20)*.02,D,'flat',1); f.paint(((f.X-X)/98)**2+((f.Y-g+26)/18)**2<1,-(f.Y-g+26)*.02+.1,S,'flat',2); patch(f,f.a,.8,U,3,11,.1); [f.haz(X+x,X+x+26,g-16,6) for x in(-84,58)]; [f.bolts([(X+math.cos(a)*88,g-26+math.sin(a)*14)]) for a in np.linspace(0,6.283,14,False)]
    f.box(X-44,g-72,X+44,g-28,OL if i<2 else D,4,12,rust=.8); f.box(X-58,g-56,X-44,g-24,D,5,4); f.box(X+44,g-56,X+58,g-24,D,5,4)
    f.screen(X-34,g-64,X-6,g-46,GN if i==1 else RD,3,3,i<2); f.wheel(X+22,g-52,14,Q['yellow'],9); [f.led(X-34+j*11,g-40,[RD,AM,GN][j],7,5,i==1 or (i==0 and j==0)) for j in range(3)]
    if i==2: [spike(f,X-40+j*16,g-82,-1.9+j*.16,14+j*7%12,5,S,j) for j in range(6)]; embers(f,f.a&(f.Y<g-40),14,.07,10); f.limb([(X-70,g-20),(X-92,g-44),(X-66,g-58)],[5,4,3],S,'flat',15); patch(f,f.a,.9,D,16,13,-.8)
    return f.done()
def barrelg(i):
    """nòng pháo nhìn ngang, xoay quanh điểm (48,45)"""
    f=O(240,90,760+i); y=45; f.box(18,y-22,66,y+22,OL,1,4,rust=.9); f.limb([(60,y),(170,y)],[17,14],S,'flat',2); [f.box(x,y-21,x+9,y+21,U,3+x) for x in(70,104,138)]; f.box(166,y-22,204,y+22,D,8); f.box(200,y-26,214,y+26,S,9,rust=1.); f.limb([(30,y-26),(90,y-31),(150,y-24)],[5,5,5],Q['yellow'],'flat',10); f.limb([(30,y+27),(100,y+31),(160,y+24)],[4,4,4],Q['red'],'flat',11); f.led(30,y-10,AM,12,6); f.haz(172,198,y-20,6)
    q=(f.X>205)&(f.X<214)&(np.abs(f.Y-y)<16); f.c[q]=(16,6,4)
    if i==1: f.c[q]=EM[2]; f.e|=q; q&=np.abs(f.Y-y)<8; f.c[q]=EM[4]; embers(f,(f.X>150)&f.a,12,.10,8)
    return f.done()
def rubble(i):
    """mảng tường đổ đè lên trụ xoay: 0 còn nguyên, 1 nứt, 2 nát vụn"""
    f=F(150,186,770); X=75; g=180; r=Q['zgrey']
    if i==2:
        [blob(f,[(X-52+j*17,g-8-(j*7)%9,13,9)],r,'skin',2+j,crease=0) for j in range(7)]; [f.limb([(X-30+j*22,g-10),(X-24+j*20,g-30-j*4)],[2,1.6],Q['rust'],'flat',12+j) for j in range(4)]; return f.done()
    m=f.poly([(X-60,g),(X-64,g-116),(X-44,g-150),(X-12,g-142),(X+8,g-162),(X+44,g-138),(X+62,g-120),(X+60,g)],r,'skin',1,flat=.05); patch(f,m,.9,Q['moss'],3,12,.1)
    [f.line((X-62,y),(X+62,y),r[1],m) for y in range(g-140,g,28)]; [f.line((X-62+((j%2)*20)+k*40,g-140+j*28),(X-62+((j%2)*20)+k*40,g-112+j*28),r[1],m) for j in range(5) for k in range(4)]
    [f.limb([(X-50+j*24,g-138-(j*13)%20),(X-46+j*22,g-166-(j*11)%14)],[2,1.6],Q['rust'],'flat',12+j) for j in range(5)]; f.wound(X+20,g-60,10,16,8,m); f.drip(X+14,g-50,40,10,m,3); weeds(f,m,24,9)
    if i==1:
        for P in([(X-40,g-140),(X-20,g-100),(X-34,g-64),(X-6,g-20)],[(X+30,g-134),(X+12,g-92),(X+40,g-52),(X+22,g-4)],[(X-20,g-100),(X+12,g-92)],[(X-34,g-64),(X+4,g-54),(X+40,g-52)]):
            for a,b in zip(P,P[1:]): [f.line((a[0]+d,a[1]),(b[0]+d,b[1]),(10,8,10) if d<3 else r[5],m) for d in range(4)]
    return f.done()
def shaft(i):
    f=O(174,60,780); y=30; f.limb([(16,y),(158,y)],[9,9],S,'flat',1); patch(f,f.a,.8,U,2,9,.1); [f.box(x,y-15,x+10,y+15,D,3+x) for x in(38,82,126)]
    for cx in(14,160): [f.poly([(cx+math.cos(a-.2)*19,y+math.sin(a-.2)*19),(cx+math.cos(a+.2)*19,y+math.sin(a+.2)*19),(cx+math.cos(a+.3)*11,y+math.sin(a+.3)*11),(cx+math.cos(a-.3)*11,y+math.sin(a-.3)*11)],Q['yellow'],'flat',9) for a in np.linspace(0,6.283,9)[:-1]]; blob(f,[(cx,y,12,12)],Q['yellow'],'flat',10); q=np.hypot(f.X-cx,f.Y-y)<4; f.c[q]=(10,8,8)
    return f.done()
def drain(i):
    """máy xả nước: 0 thiếu trụ xoay, 1 đã lắp, 2 đang chạy"""
    f=O(186,186,790+i); X=93; g=180; f.box(X-72,g-20,X+72,g,D,1,6); f.box(X-64,g-104,X+64,g-20,S,2,14,rust=.9); f.box(X-58,g-96,X-18,g-34,D,3); f.screen(X-52,g-90,X-24,g-66,[RD,AM,GN][i],3,4); [f.led(X-52+j*10,g-56,[RD,AM,GN][i],7,5,j<=i) for j in range(3)]
    [f.limb([(X+sd*52,g-116),(X+sd*52,g-150),(X+sd*80,g-158)],[11,11,10],U,'flat',9) for sd in(-1,1)]; f.haz(X-64,X+64,g-30,8); f.box(X-4,g-94,X+58,g-36,D,12); q=np.hypot(f.X-X-27,f.Y-g+65)<24; f.paint(q,-(f.X-X-27)*.02-(f.Y-g+65)*.02,S,'flat',13); f.c[np.hypot(f.X-X-27,f.Y-g+65)<9]=(8,8,10)
    if i: f.limb([(X+27,g-65),(X+27,g-132)],[7,7],S,'flat',14); f.wheel(X+27,g-134,30,Q['yellow'] if i==1 else GN,15); i==2 and f.led(X+22,g-139,GN,10,10)
    weeds(f,f.a,18,6); return f.done()
def wreck(i):
    """xác xe chắn đường"""
    f=O(222,132,800+i); X=111; g=124; r=(Q['navy'],Q['rust'])[i]; blob(f,[(X,g-4,104,8)],D,'flat',1); [blob(f,[(X+x,g-16,18,18)],D,'flat',2) for x in(-62,62)]; m=f.poly([(X-102,g-20),(X-104,g-52),(X-62,g-60),(X-40,g-96),(X+34,g-98),(X+58,g-62),(X+100,g-54),(X+104,g-18)],r,'flat',3,flat=.05); patch(f,m,.35,U,4,11,.15); patch(f,m,1.1,D,5,14,-.4)
    f.poly([(X-34,g-90),(X-4,g-91),(X-4,g-62),(X-52,g-62)],D,'flat',6); f.poly([(X+4,g-91),(X+30,g-91),(X+48,g-62),(X+4,g-62)],D,'flat',7); [f.line((X-46+j*9,g-62),(X-40+j*9,g-76),Q['white'][4]) for j in range(4)]; [f.box(X+x-12,g-26,X+x+12,g-4,D,8) for x in(-62,62)]; [f.paint(np.hypot(f.X-X-x,f.Y-g+14)<7,np.zeros((f.h,f.w)),S,'flat',9) for x in(-62,62)]; f.led(X+92,g-46,AM,7,6,False); f.box(X-106,g-30,X-92,g-22,S,10); f.wound(X+16,g-50,12,8,11,m); f.drip(X+10,g-44,24,12,m,3); weeds(f,f.a&(f.Y>g-60),26,7); arm(f,(X-20,g-64),(X-14,g-52),(X-4,g-46),4,Q['zgrey'],30,1,8); return f.done()
def barbed(i):
    f=O(102,66,820+i); g=60; [f.limb([(x,g),(x+6,g-46)],[2.6,2.2],Q['leather'],'cloth',x) for x in(12,84)]; [f.limb([(x+12,g),(x-6,g-44)],[2.4,2.],Q['leather'],'cloth',x+1) for x in(12,84)]
    for k in range(3):
        P=[(6+j*3,g-14-k*12+math.sin(j*.7+k*2+i)*6) for j in range(31)]; [f.line(a,b,S[4 if k%2 else 3]) for a,b in zip(P,P[1:])]; [(f.line((x-3,y-3),(x+3,y+3),S[5]),f.line((x-3,y+3),(x+3,y-3),S[2])) for x,y in P[2+k::5]]
    f.poly([(40,g-30),(56,g-34),(52,g-14),(44,g-18)],Q['red'],'cloth',9,hem=3); f.wound(66,g-24,5,4,4,f.a); return f.done()
def coil(i):
    """trụ phát điện: 0 đã nổ đang nạp lại, 1 đầy điện"""
    f=O(114,234,830+i); X=57; g=228; f.box(X-38,g-26,X+38,g,D,1,10); f.haz(X-38,X+38,g-14,8); f.box(X-28,g-84,X+28,g-26,S,2,8,rust=.8); f.screen(X-20,g-76,X+20,g-54,CY if i else RD,3,3); [f.led(X-20+j*12,g-46,CY if i else RD,8,6,i==1 or j==0) for j in range(4)]; f.limb([(X,g-88),(X,g-186)],[9,7],S,'flat',3)
    [f.limb([(X-20+j*1.2,g-98-j*13),(X+20-j*1.2,g-94-j*13)],[5,5],Q['orange'] if i else Q['rust'],'flat',4+j) for j in range(7)]; blob(f,[(X,g-200,17,15)],CY if i else D,'flat',12); f.e|=(((f.X-X)/17)**2+((f.Y-g+200)/15)**2<1)&(i==1)
    if not i: embers(f,f.a&(f.Y<g-84),14,.08,8); [spike(f,X-8+j*8,g-210,-1.9+j*.3,14,3,S,j) for j in range(3)]
    return f.done()
def go(a): n,k=a; return globals()[n](k)
if __name__=='__main__':
    import sys
    L=dict(mireborn_bare=('bare',4,4,720,456),mire_arm=('armseg',4,4,102,102),turtle=('turtle',4,4,180,138),relic=('relic',4,4,126,162),cannon=('cannon',3,3,228,156),cannon_gun=('barrelg',2,2,246,96),rubble=('rubble',3,3,156,192),shaft=('shaft',1,1,180,66),drain=('drain',3,3,192,192),wreck=('wreck',2,2,228,138),barbed=('barbed',2,2,108,72),coil=('coil',2,2,120,240))
    only=sys.argv[1:]
    with Pool(2) as p:
        for n,(fn,k,c,w,h) in L.items():
            if only and n not in only: continue
            S_=p.map(go,[(fn,i) for i in range(k)]); sheet(n,S_,c,w,h,off=[(1,1)]*k if n=='mireborn_bare' else [((w-s.w)//2+1,h-s.h+1) for s in S_])
    if not only or 'items9' in only: sheet('items9',[None if k=='x' else ic(k) for k in ITEMS('fnade','jerry','spore','goo')],16,48,48,center=True)

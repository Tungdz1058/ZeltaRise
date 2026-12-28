"""Bảng hình zombie hai khu vực. 10 cột: 8 bước đi, 1 lấy đà, 1 ra đòn. Hàng 10 tới 12 là dáng khác của zombie thường."""
from kit import *
W_,H_,GY=186,144,130     # ô và hàng chân
PGR=np.array([hx('1e3008')]+PG+[hx('ffffec')],float)
def norm(kind,sk,top,bot,mut,seed,**k): return lambda ph,act:zombie2(kind,ph,seed,sk,top,bot,mut=mut,size=(134,134),ox=12,act=act,**k)
def runner(ph,act):
    def mu(st,f,hip,shd,hd,r,ph,k):
        if st=='body':
            for i in range(4): f.limb([(shd[0]-9,shd[1]+7+i*5),(shd[0]+6,shd[1]+9+i*5)],[1.4,.9],Q['bone'],'flat',i)
            f.wound(shd[0]-2,shd[1]+14,7,8,5,f.a&(f.Y>shd[1]+4))
        if st=='head': zhead(f,hd[0],hd[1],r,'brain',55,2.4+act*.6); maw(f,hd[0]+5,hd[1]+7,.25,8.5,4.2,4,7,False); return True
        if st=='back': [spike(f,shd[0]-12+i*2.6-(i*1.0),shd[1]+16-i*7,-2.4,9,2,Q['bone'],i) for i in range(3)]
    return zombie2('brain',ph,7,'zrot','red','leather',run=True,mut=mu,size=(140,134),ox=16,act=act)
def bloat(ph,act):
    def mu(st,f,hip,shd,hd,r,ph,k):
        sw=1.+.03*math.sin(ph)+(.10,.22,.16)[act]
        if st=='back': m=blob(f,[(shd[0]-10,shd[1]+10,12*sw,14*sw),(shd[0]-15,shd[1]+22,10*sw,11*sw)],Q['zgreen'],'skin',90); [boil(f,shd[0]+a,shd[1]+b,c,PGR,True) for a,b,c in((-17,9,3),(-20,20,2.6),(-14,28,2.2))]
        if st=='body':
            C=(hip[0]+5,hip[1]-13); m=blob(f,[(C[0],C[1],25*sw,23*sw),(C[0]-9,C[1]+7,18*sw,15*sw),(C[0]+8,C[1]+8,17*sw,14*sw),(shd[0],shd[1]+6,16,11)],Q['zgreen'],'skin',91); veins(f,m,12,Q['zgreen'][1],3)
            g=((f.X-C[0]-5)/(13*sw))**2+((f.Y-C[1])/(12*sw))**2+f.noise(4,4,92)*.12
            for t,i in((1.,1),(.74,2),(.46,3),(.2,4)): q=(g<t)&m; f.c[q]=PG[i-1 if act==0 else i]; f.e[q]=t<.9
            for i in range(5): a=i*1.25+.4; f.line((C[0]+5+math.cos(a)*4,C[1]+math.sin(a)*4),(C[0]+5+math.cos(a)*15*sw,C[1]+math.sin(a)*14*sw),Q['zgreen'][0],m)
            [boil(f,C[0]+a,C[1]+b,c,PGR,True) for a,b,c in((-14,-10,3.4),(-17,3,2.6),(17,12,2.8),(-6,17,2.4),(3,-17,2.4))]
        if st=='head': zhead(f,hd[0]-1,hd[1]+4,r,'bald',55,2.); [boil(f,hd[0]+a,hd[1]+b,c,Q['pus']) for a,b,c in((-7,2,2.6),(3,-6,2.),(7,9,2.))]; return True
    return zombie2('bald',ph,9,'zgreen','olive','pants',mut=mu,size=(140,134),ox=16,reach=0,act=act,A=6.5)
def acid(ph,act):
    def mu(st,f,hip,shd,hd,r,ph,k):
        if st=='back': m=blob(f,[(shd[0]-10,shd[1]+6,9,13),(shd[0]-14,shd[1]+15,7,9)],Q['pus'],'skin',90); veins(f,m,5,Q['pus'][1],1); tent(f,[(shd[0]-10,shd[1]+2),(shd[0]-18,shd[1]-16),(hd[0]-12,hd[1]-10),(hd[0]-3,hd[1]+6)],2.4,1.8,Q['raw'],91)
        if st=='body':
            maw(f,(shd[0]+hip[0])/2+2,shd[1]+17,1.45,14,7.,3,8,False); q=(((f.X-(shd[0]+hip[0])/2-2)/5.4)**2+((f.Y-shd[1]-17)/11)**2<1)&(f.c.sum(-1)<90); f.c[q]=PG[2 if act else 1]; f.e|=q; [f.line((shd[0]-3+i*2,shd[1]+28),(shd[0]-4+i*2,shd[1]+36+(i*5)%9),PG[1+i%2],None) for i in range(4)]
        if st=='head':
            x,y=hd; s=1+(0,.35,.1)[act]; m=blob(f,[(x-1,y+11,8*s,8*s),(x+4,y+9,6*s,6*s)],Q['pus'],'skin',93); [boil(f,x+a,y+b,c,PGR,True) for a,b,c in((0,13,3),(5,9,2.4),(-4,9,2))]; zhead(f,x+1,y-1,r,'plain',55,3.4 if act else 2.4)
            for a in range(0,6): f.dots(PG[2+a%2],[(x+1+a,y+6),(x+1+a,y+7),(x+1+a,y+8)],True)
            f.dots(PG[2],[(x+3,y+12+i) for i in range(5)],True); [boil(f,x+a,y+b,c,Q['pus']) for a,b,c in((-6,-6,3),(-2,-10,2.4),(-8,0,2))]; act==2 and [f.dots(PG[3 if i%3 else 4],[(x+8+i,y+5+(i*7)%3-1),(x+8+i,y+6)],True) for i in range(16)]; return True
    return zombie2('plain',ph,4,'zgrey','rust','pants',mut=mu,size=(140,134),ox=14,reach=0,act=0)
def leaper(ph,act): return crawl(ph,act,Q['zblue'],Q['raw'],(255,90,200),False)
def crawl(ph,act,r,raw,ec,weed):
    """bốn chi: chạy, thu mình, chồm"""
    f=F(180,132,41); g=118; s,c=(math.sin(ph),math.cos(ph)) if act==0 else (0,-1); dy=(0,17,-10)[act]; rot=(0,.06,-.10)[act]
    def T(x,y): x0,y0=x-82,y-62; return 84+x0*math.cos(rot)-y0*math.sin(rot),66+x0*math.sin(rot)+y0*math.cos(rot)+dy
    def lg(x,y,kx,ky,fx,fy,w,mu,k):
        x,y=T(x,y); kx,ky=T(kx,ky); 
        if act==2: fx,fy=T(fx+(-26 if x<84 else 24),fy-34 if x>84 else fy-26)
        f.off(x,y); f.limb([(x,y),(kx,ky)],[w,w*.6],r,'skin',k,mul=mu); f.limb([(kx,ky),(fx,fy)],[w*.62,w*.4],r,'skin',k+1,mul=mu); a_=math.atan2(ky-y,kx-x); q=blob(f,[(x*.6+kx*.4,y*.6+ky*.4,np.hypot(kx-x,ky-y)*.42,w*1.12,a_),(kx*.72+fx*.28,ky*.72+fy*.28,w*.85,np.hypot(kx-fx,ky-fy)*.3)],r,'skin',k+3,mul=mu,line=False); veins(f,q,2,BL[1],k); f.dots(Q['bone'][4]*mu,[(kx,ky-2),(kx+1,ky-2)])
        for i in range(3): f.limb([(fx,fy),(fx+4+i*2.2,fy+4-abs(i-1)*.6)],[1.5,1],r,'skin',k+2,mul=mu); spike(f,fx+4+i*2.2,fy+4-abs(i-1)*.6,.5,5 if act else 4,1,Q['claw'])
    lg(56,62,40-s*5,34,30-s*13,g-5-max(0,-c)*7,6,.66,1); lg(108,56,128+s*5,30,136+s*12,g-5-max(0,c)*7*(act==0),5.6,.66,5)
    B=[(50,60,15,11,.2),(66,56,15,11,-.1),(82,52,16,12,-.15),(98,50,16,13,.1),(108,54,11,12,0.)]; m=blob(f,[(*T(x,y),a,b,t+rot) for x,y,a,b,t in B],r,'skin',9); patch(f,m,.9,raw,7,8,.2); veins(f,m,10,BL[1],3)
    for i in range(9): x=44+i*7.4; y=50-math.sin(i/8*2.6)*8; X,Y=T(x,y); blob(f,[(X,Y,3.6,3)],Q['bone'],'skin',12+i); spike(f,X,Y-1,-1.9+rot,7+3*(i%2),1.8,Q['bone'],i)
    for i in range(5): f.line(T(74+i*7,52),T(70+i*7,64),r[1],m); f.line(T(75+i*7,52),T(71+i*7,64),r[5],m)
    f.wound(*T(62,60),6,4,20,m); [boil(f,*T(x,y),q) for x,y,q in((56,52,2.6),(61,49,1.8),(88,44,2.4))]
    lg(48,66,28+s*5,48,20+s*13,g-3-max(0,c)*7*(act==0),7,1,22); lg(104,62,118-s*5,42,126-s*12,g-3-max(0,-c)*7*(act==0),6.4,1,26); j=(5.4+s*.8,7.6,8.4)[act]
    f.limb([T(112,52),T(128,56)],[8,6.4],r,'skin',30); m=blob(f,[(*T(134,50-(j-5)),11,8,-.35),(*T(134,63+(j-5)),10.5,7.5,.35),(*T(128,57),8,9)],r,'skin',31); maw(f,*T(140,57),.05+rot,11.5,j,32,7,True)
    for x,y in((134,45),(139,46),(130,44)): X,Y=T(x,y-(j-5)); X,Y=round(X),round(Y); f.dots(ec,[(X,Y),(X+1,Y)],True); f.dots(OUT,[(X-1,Y),(X+2,Y),(X,Y-1),(X+1,Y-1)])
    f.wound(*T(127,47),3,2.6,34,m); drool(f,*T(147,64),9+s*3); weed and weeds(f,f.a&(f.X<112)&(f.Y<76+dy),14,5); return f.done()
def thief(ph,act):
    def mu(st,f,hip,shd,hd,r,ph,k):
        if st=='back':
            B=lambda a:[(shd[0]+x,shd[1]+y) for x,y in a]; m=f.poly(B([(-30,-6),(-9,-10),(-7,26),(-28,28)]),Q['navy'],'cloth',90); f.poly(B([(-30,-6),(-9,-10),(-9,-1),(-29,3)]),Q['navy'],'cloth',91,flat=.2); f.poly(B([(-28,12),(-14,11),(-13,23),(-27,24)]),Q['navy'],'cloth',92,flat=.1); f.dots(Q['yellow'][4],B([(-20,1),(-20,2),(-19,1),(-19,2)])); [f.limb(B([(-26+i*6,-6),(-24+i*7,-15-i%2*5)]),[1.6,1.6],Q[('steel','rust','leather')[i]],'flat',93+i) for i in range(3)]; f.dots((120,220,255),B([(-24,-15),(-23,-15)]),True)
            b=shd+np.array([-8,2]); s=math.sin(ph)*2; arm(f,b,b+[-12,-14+s],b+[-1,-24+s],3.2,r,97,.86,8)
    return zombie2('hair',ph,13,'zgreen','brown','leather',mut=mu,size=(140,134),ox=18,reach=1,act=act,A=14)
def weaver(ph,act):
    """Kẻ Nhả Tơ: nửa người trên cắm vào thân nhện mọc từ tay người"""
    f=F(180,140,51); g=126; r=Q['fung']; s=math.sin(ph)
    def lg(i,sd,mu):
        x=66+i*17; p=ph+i*2.1+(0 if sd else 1.6); lift=max(0,math.sin(p))*6; sw=math.cos(p)*5; kx=x+(-24,-9,10,26)[i]+sw*.4; fx=x+(-40,-15,17,42)[i]+sw; ky=48+(4,-2,-2,4)[i]-(6 if sd else 0); fy=g-2-lift-(0 if sd==0 else 5)
        f.off(x,74); f.limb([(x,76),(kx,ky)],[5.4,3.4],r,'skin',1+i,mul=mu); f.limb([(kx,ky),((kx+fx)/2+(2 if i>1 else -2),84),(fx,fy)],[3.6,2.8,1.8],r,'skin',5+i,mul=mu); f.dots(Q['bone'][4]*mu,[(kx,ky-1),(kx+1,ky-1)]); [f.line((fx,fy),(fx+(j-1)*2.4+(2 if i>1 else -2),fy+4),r[3]*mu) for j in range(3)]
    for i in range(4): lg(i,1,.62)
    m=blob(f,[(58,70,28,22,-.2),(44,64,18,17),(84,76,20,14)],Q['fung'],'skin',12); patch(f,m,.8,Q['flesh'],13,9,.1); veins(f,m,16,Q['fung'][1],2,30); [boil(f,x,y,q,Q['white']) for x,y,q in((40,58,4.4),(52,53,3.4),(32,68,3.4),(62,58,2.6),(46,70,3))]; tent(f,[(34,76),(24,86),(28,98+s*2),(22,108)],2.6,1.,Q['white'],14)
    for i in range(4): lg(i,0,1.)
    hip=np.array([94.,76.]); shd=np.array([101.+(0,-6,6)[act],48.]); m=blob(f,[(hip[0],hip[1]-4,12,12),(98,62,11,13),(shd[0],shd[1]+3,14,9)],Q['flesh'],'skin',20); [f.line((90,58+i*5),(106,60+i*5),Q['flesh'][1],m) for i in range(4)]; maw(f,99,66,1.4,10,4.6,3,7,False)
    x,y=shd+np.array([4,-15]); f.limb([(shd[0],shd[1]),(x,y+6)],[5,4.4],Q['flesh'],'skin',22); m=blob(f,[(x,y,10,11),(x+2,y+8,7,6)],Q['flesh'],'skin',23)
    for a,b,q in((-2,-4,2.8),(5,-4,2.6),(1,-9,1.9),(6,0,1.8),(-5,1,1.8),(-1,1,1.6)): eye(f,round(x+a),round(y+b),q,(1,.2),(120,30,170),blood=False)
    maw(f,x+4,y+9,.1,6,3+act*1.4,5,6,False); W=Q['white']; [f.line((x+3+i,y+11),(x+2+i*2,y+18+i%2*5),W[5]) for i in range(3)]
    for sd,mu in((1,.75),(0,1.)):
        b=shd+np.array([10 if sd else -9,3.]); e=b+np.array([9,12.] if act==0 else [6,-9.] if act==1 else [13,3.]); h=e+np.array([13,-3.+s*2] if act==0 else [2,-12.] if act==1 else [13,1.]); arm(f,b,e,h,3.8,Q['flesh'],30+sd*8,mu,8)
    if act: f.limb([(x+12,y+12),(x+18,y+12)],[5+act,4],W,'cloth',50); [f.line((x+18,y+8+i*3),(x+30+act*6,y+3+i*5),W[5]) for i in range(4)]
    return f.done()
def scrap(ph,act):
    def mu(st,f,hip,shd,hd,r,ph,k):
        S=Q['steel']; U=Q['rust']
        def pl(P,kk,pal=S): p=f.poly([(shd[0]+x,shd[1]+y) for x,y in P],pal,'flat',kk,grad=.5); patch(f,p,.9,U,kk+1,7,.3); hi=p&~np.roll(p,1,0); f.c[hi]=pal[6]; return p
        if st=='body':
            pl([(-14,-2),(2,-4),(3,16),(-12,18)],90); pl([(2,-3),(15,0),(14,17),(4,17)],92,U); pl([(-12,18),(11,18),(10,31),(-10,31)],94); [boil(f,shd[0]+a,shd[1]+b,1.5,S) for a,b in((-11,2),(-1,1),(12,3),(-9,14),(11,14),(-7,28),(7,28))]; f.line((shd[0]-13,shd[1]+10),(shd[0]+14,shd[1]+22),Q['black'][3]); [f.dots(R['hivis'][3],[(shd[0]-10+i*4,shd[1]+22),(shd[0]-9+i*4,shd[1]+23)]) for i in range(5)]
        if st=='head':
            x,y=hd; zhead(f,x,y,r,'plain',55,1.6); P=lambda q:[(x+a,y+b) for a,b in q]; p=f.poly(P([(-10,-3),(-9,-10),(-3,-14),(5,-13.4),(9,-9),(10.4,-1),(10,5),(3,7),(-6,5)]),S,'flat',96,grad=.6); patch(f,p,.8,U,97,6,.3); f.poly(P([(-3,-5),(9.6,-5),(9.6,-1),(-3,-1)]),Q['black'],'flat',98); f.dots((255,150,50),P([(0,-3),(1,-3),(6,-3),(7,-3)]),True); f.dots((255,230,170),P([(1,-3),(7,-3)]),True); [f.dots(S[1],P([(a,2),(a,3)])) for a in(0,3,6)]; spike(f,x-4,y-13,-1.9,8,2,S); spike(f,x+3,y-13,-1.3,7,2,S); return True
        if st=='front': pl([(-24,-4),(-15,-9),(-4,-6),(-3,6),(-12,10),(-23,7)],99); spike(f,shd[0]-20,shd[1]-6,-2.2,9,2.4,S); spike(f,shd[0]-12,shd[1]-8,-1.7,9,2.4,S)
    return zombie2('plain',ph,15,'zgrey','leather','black',mut=mu,size=(140,134),ox=14,act=act)
def drown(n): 
    a=[('drown','moss','mud'),('zgrey','orange','mud'),('zblue','navy','pants')][n%3]
    def mu(st,f,hip,shd,hd,r,ph,k):
        if st=='back': b=shd+np.array([-10,4]); tent(f,[b,b+[-18,-6],b+[-16,14],b+[-26,20+math.sin(ph)*4]],3.4,1,Q['slime' if n%2 else 'drown'],90,.8,True)
        if st=='body':
            m=blob(f,[(hip[0]+4,hip[1]-9,12-n,11),(shd[0]-3,shd[1]+10,10,9,.3)],r,'skin',91,cut=f.noise(5,5,8+n)>-.1); f.wound(hip[0]+8,hip[1]-9,4.5,5.5,92,m|f.a&(f.Y>shd[1])); pits(f,f.a&(f.Y>shd[1]),hip[0]-2,hip[1]-9,8,20,n); tent(f,[(hip[0]+8,hip[1]-6),(hip[0]+16,hip[1]-2),(hip[0]+9,hip[1]+8),(hip[0]+15,hip[1]+16)],2.1,1.1,Q['raw'],93)
        if st=='front':
            if n%3==0: blob(f,[(shd[0]-10,shd[1]+4,10,9)],r,'skin',94); zhead(f,shd[0]-11,shd[1]-5,Q['zgrey'],'plain',95,1.8+.5*math.sin(ph+2))
            weeds(f,f.a&(f.Y<shd[1]+20)&(f.Y>hd[1]-10),16,k+7); weeds(f,f.a&(f.Y>hip[1]-6),10,k+9)
        if st=='head' and n%3==2: return mutB(st,f,hip,shd,hd,r,ph,k)
    return lambda ph,act:zombie2(('hair','helm','plain')[n%3],ph,n*3+1,*a,mut=mu,size=(140,134),ox=16,act=act,extra='vest' if n%3==1 else None)
R1=[norm('bald','zgreen','shirt','pants',mutA,1),norm('hair','zgrey','red','pants',mutC,2,female=True),norm('brain','zrot','navy','brown',mutB,3),runner,bloat,acid,leaper,thief,weaver,scrap,norm('helm','zgrey','orange','navy',None,6,extra='vest'),norm('gas','zblue','olive','black',mutA,8),norm('brain','zgreen','white','brown',mutC,11)]
R2=[drown(0),drown(1),drown(2),lambda p,a:crawl(p,a,Q['rotg'],Q['raw'],(255,214,110),True),'spore','spit','bur',None,'bare','slime',drown(3),drown(4),drown(5)]
def big3(c,w,dy=0): return c
def cell(a):
    reg,row,col=a; fn=(R1,R2)[reg][row]; act=max(0,col-7); ph=col*math.pi/4 if col<8 else (.6,1.2)[act-1]
    if fn is None: return None
    if isinstance(fn,str):
        s={'spore':spore,'spit':spitter,'bur':burrow,'slime':slimer,'bare':slimer}[fn]
        if fn=='bare': c=bare(ph,act)
        elif fn in('spore','spit'): c=s(ph,act)
        else: c=s(ph if act==0 else ph,act)
        return c
    return fn(ph,act)
def bare(ph,act):
    def mu(st,f,hip,shd,hd,r,ph,k):
        if st=='body': patch(f,f.a&(f.Y>shd[1]-4),.55,Q['slime'],8,7,.6); [f.line((shd[0]-8,shd[1]+8+i*5),(shd[0]+7,shd[1]+10+i*5),r[1],f.a) for i in range(5)]
        if st=='front': patch(f,f.a,1.1,Q['slime'],9,5,1.); rd=random.Random(3); [f.line((x,y),(x,y+rd.randint(4,12)),Q['slime'][5]) for x,y in((shd[0]-10,shd[1]+20),(hd[0]-4,hd[1]+8),(shd[0]+16,shd[1]+18),(hip[0]+2,hip[1]+14))]
    return zombie2('plain',ph,17,'flesh','flesh','flesh',mut=mu,size=(140,134),ox=16,act=act)
if __name__=='__main__':
    only=sys.argv[1:]
    for reg,n in((0,'zombies'),(1,'zombies2')):
        if only and str(reg) not in only: continue
        J=[(reg,r,c) for r in range(13) for c in range(10)]
        with Pool(2) as p: S=p.map(cell,J,3)
        off=[]
        for (g,r,c),s in zip(J,S):
            if s is None: off.append((0,0)); continue
            ys=np.nonzero(s.a.any(1))[0]; h=s.h-2; base={134:125,132:118,140:126,130:121,120:117}.get(h,h-9); off.append((round((W_-(s.w-2))/2),GY-base))
        sheet(n,S,10,W_,H_,off=off)

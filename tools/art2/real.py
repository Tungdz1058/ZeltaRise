from ui import *
AS=ramp('140e14','2a2024','463a3a','6a5a54','948274'); PALE=ramp('1a161e','383038','625450','8e7a6c','bca890'); LEA=ramp('140a0c','2c1814','4a2c20','6c4630','94694a'); EMB=ramp('2a0808','7a1c0c','cc4814','f89030','ffe49a'); DEN=ramp('0c0f18','1a2230','2c3a4c','465a6c','708698'); CON=ramp('16161a','2a2a2e','444446','66645f','8e8a80'); GRN=ramp('10160f','202e1c','384a2a','5a6e3c','8a9a5c')
def tex(c,m,r,s,th,seed,i): n=noise(c.h,c.w,s,seed,2); q=m&(n>th); c.c[q]=r[i]
def folds(c,m,r,L):
    for p,q in L: c.line(p,q,r[0],m); c.line((p[0]-1,p[1]),(q[0]-1,q[1]),r[3],m)
def hatch(c,m,seed,n=60,k=.8):
    rd=random.Random(seed); ys,xs=np.nonzero(m)
    for _ in range(n): i=rd.randrange(len(xs)); x,y=xs[i],ys[i]; L=rd.randint(1,3); q=np.zeros_like(m); q[y,x:x+L]=True; q&=m; c.c[q]=(c.c[q]*k).astype(np.uint8)
def fing(c,x,y,L,r,bone=None,sp=2.2,n=4,ang=1.5,curl=.25):
    for i in range(n):
        a=ang+(i-(n-1)/2)*.22; a2=a+curl*(1 if i<n/2 else -1)*-.6; m=(x+(i-(n-1)/2)*sp+math.cos(a)*L*.5,y+math.sin(a)*L*.5); e=(m[0]+math.cos(a2)*L*.5,m[1]+math.sin(a2)*L*.5); c.put(c.limb([(x+(i-(n-1)/2)*sp,y),m,e],[1.5,1.3,.7]),r,sh=1)
        if bone: c.line(e,(e[0]+math.cos(a2)*3,e[1]+math.sin(a2)*3),bone[3])
def leg(c,x,y,kx,ky,fx,fy,r,w=(9,7.5,5.5),boot=R['dark'],bh=16,seed=0):
    m=c.put(c.limb([(x,y),(kx,ky),(fx,fy)],w),r,sh=4); folds(c,m,r,[((kx-6,ky-4),(kx+2,ky-1)),((kx-5,ky+5),(kx+4,ky+3)),((x-4,y+12),(x+5,y+9)),((fx-4,fy-8),(fx+3,fy-10))]); hatch(c,m,seed,50); tex(c,m,R['blood'],5,1.9,seed+3,1)
    b=c.poly([(fx-6,fy-bh+8),(fx+6,fy-bh+8),(fx+6,fy+4),(fx+10,fy+8),(fx+10,fy+11),(fx-7,fy+11)],boot,sh=3); c.line((fx-7,fy+10),(fx+10,fy+10),boot[0]); [c.line((fx-3,fy-bh+12+i*3),(fx+3,fy-bh+11+i*3),boot[4]) for i in range(3)]; return m
def smith():
    """Thợ Lò: công nhân lò luyện, mặt nạ hàn dính liền vào mặt, da nứt lộ than hồng"""
    c=Cv(120,172); X=58
    leg(c,X+9,94,X+13,124,X+15,152,DEN,seed=2); leg(c,X-9,94,X-14,122,X-17,153,DEN,seed=1)
    # tay phải cầm xích
    m=c.put(c.limb([(X+19,44),(X+29,66),(X+27,90)],[8.5,6.6,5]),AS,sh=3); hatch(c,m,5,40); fing(c,X+27,95,11,AS,None,2.1)
    for k,(x,y) in enumerate([(X+27,96),(X+28,102),(X+27,108),(X+28,114),(X+26,120),(X+27,126),(X+29,131),(X+34,135),(X+40,137),(X+46,138)]): c.put(np.abs(np.hypot((np.mgrid[0:172,0:120][1]-x)*(1.5 if k%2 else 1),(np.mgrid[0:172,0:120][0]-y)*(1 if k%2 else 1.5))-2.6)<1.0,R['steel'],sh=1)
    # thân trần, vai lệch
    m=c.poly([(X-24,46),(X-15,35),(X+12,35),(X+22,42),(X+20,64),(X+15,96),(X-15,96),(X-19,66)],AS,sh=6); hatch(c,m,7,110); folds(c,m,AS,[((X-3,44),(X-2,60)),((X-14,56),(X-4,60)),((X+2,60),(X+13,55))])
    cr=[((X-20,50),(X-13,58)),((X-13,58),(X-15,68)),((X-13,58),(X-5,62)),((X+12,42),(X+8,52)),((X+8,52),(X+14,60)),((X+8,52),(X+2,56))]
    for p,q in cr: d=c.line(p,q,EMB[2],m); c.e|=d; c.line((p[0]+1,p[1]),(q[0]+1,q[1]),EMB[1],m)
    # tạp dề da
    a=c.poly([(X-10,52),(X+10,52),(X+14,70),(X+19,124),(X+8,130),(X-4,126),(X-17,131),(X-15,70)],LEA,sh=5); hatch(c,a,9,150,.75); tex(c,a,LEA,7,1.2,4,1); folds(c,a,LEA,[((X-8,92),(X-11,126)),((X+5,96),(X+8,126)),((X-12,84),(X-2,88))]); tex(c,a,R['blood'],9,1.35,8,1); tex(c,a,R['blood'],9,1.75,8,2)
    [c.line((X-10,52),(X-13,38),LEA[1]),c.line((X+10,52),(X+12,38),LEA[1]),c.line((X-9,52),(X-12,38),LEA[3])]; c.poly([(X-17,88),(X+16,88),(X+16,92),(X-17,92)],R['dark'],sh=1); c.poly([(X-3,87),(X+3,87),(X+3,93),(X-3,93)],R['steel'],sh=1)
    for x,y in((X-6,66),(X+7,74),(X+3,110),(X-9,104)): c.dot(EMB[2],(x,y),(x+1,y),em=True); c.dot(LEA[0],(x-1,y),(x+2,y),(x,y-1),(x+1,y+1))
    # tay trái phồng, bàn tay thành khối xỉ sắt nung
    m=c.put(c.limb([(X-22,48),(X-33,72),(X-31,98)],[10.5,9,8.5]),AS,sh=5); hatch(c,m,11,60)
    for p,q in(((X-28,56),(X-35,68)),((X-35,68),(X-30,78)),((X-30,78),(X-36,90)),((X-30,78),(X-26,84))): d=c.line(p,q,EMB[3],m); c.e|=d; c.line((p[0]+1,p[1]),(q[0]+1,q[1]),EMB[1],m)
    k=c.poly([(X-43,96),(X-34,90),(X-23,94),(X-19,106),(X-23,120),(X-34,125),(X-44,118),(X-47,106)],CON,sh=5); tex(c,k,CON,4,1.1,3,1); q=k&(np.abs(noise(172,120,8,21,2))<.13); c.c[q]=EMB[3]; c.e|=q; q2=k&(np.abs(noise(172,120,8,21,2))<.05); c.c[q2]=EMB[4]
    c.poly([(X-44,117),(X-38,122),(X-45,133)],CON,sh=1); c.poly([(X-33,123),(X-26,121),(X-30,134)],CON,sh=1)
    # đầu: mặt nạ hàn
    c.put(c.limb([(X-1,38),(X+1,28)],[6,5.5]),AS,sh=2,base=1); h=c.put(c.limb([(X+1,20),(X+2,24)],[9,8]),AS,sh=3); c.poly([(X-6,13),(X+10,13),(X+12,20),(X+11,31),(X+6,37),(X-1,37),(X-6,31),(X-7,20)],R['steel'],sh=4); mk=c.mask([(X-6,13),(X+10,13),(X+12,20),(X+11,31),(X+6,37),(X-1,37),(X-6,31),(X-7,20)]); tex(c,mk,R['rust'],5,1.0,6,2); c.poly([(X-4,19),(X+10,19),(X+10,24),(X-4,24)],R['dark'],sh=1); c.poly([(X-2,21),(X+8,21),(X+8,22),(X-2,22)],[EMB[3]]*5,sh=0,line=False,em=True); c.dot(EMB[4],(X+4,21),(X+5,21),(X,21),em=True)
    [c.dot(R['steel'][0],(X+i,31),(X+i,33)) for i in(0,2,4,6)]; tex(c,mk,R['blood'],7,1.7,12,2); c.line((X-7,16),(X-9,34),AS[1])
    return c.outline()
def subject():
    """Vật Thí Nghiệm: gầy trơ xương, ống truyền cắm vào lưng, vòng cổ đánh số"""
    c=Cv(120,172); X=60; TB=ramp('0e2020','1c4444','2c7470','50aa98','a0e6cc')
    for sd,(kx,fx) in((1,(X+12,X+10)),(-1,(X-12,X-19))):
        m=c.put(c.limb([(X+sd*6,92),(kx,122),(fx,154)],[6.4,4.8,3.6]),PALE,sh=3); hatch(c,m,sd+4,40); c.put(c.limb([(kx,120),(kx,124)],[5.0,4.6]),PALE,sh=2,base=2); m2=c.put(c.limb([(X+sd*6,90),(X+sd*9,108)],[8,7]),DEN,sh=3); [c.line((X+sd*9+i,113),(X+sd*9+i+sd,113+abs(i*37)%9),DEN[1]) for i in range(-6,7,2)]; hatch(c,m2,3,40); c.poly([(fx-5,156),(fx+4,155),(fx+10,161),(fx+10,163),(fx-5,163)],PALE,sh=2); [c.dot(PALE[0],(fx+5+i*2,162)) for i in range(3)]; q=c.limb([(fx,144),(fx,147)],[5,5])&c.a; c.put(q,R['white'],sh=1,line=False,base=2)
    # ống phía sau
    for p in([(X+10,40),(X+30,26),(X+40,48),(X+33,84),(X+38,112)],[(X-12,42),(X-30,24),(X-42,42),(X-38,70)]):
        t=np.linspace(0,1,24); q=np.array(p,float); n=len(p)-1; b=sum(math.comb(n,i)*((1-t)**(n-i)*t**i)[:,None]*(q[i]*(1 if i in(0,n) else 1.0)) for i in range(n+1)); b=X+(b-[X,0])*[1.22,1]-[X,0]*np.array([0,0]) if 0 else np.c_[X+(b[:,0]-X)*1.25,b[:,1]-6*np.sin(np.pi*t)]; p=[tuple(v) for v in b]; c.put(c.limb(p,[1.9]*len(p)),TB,sh=1); [c.dot(TB[4],(int(a),int(b)),em=True) for a,b in p[3:-1:5]]
    c.dot(TB[3],(X+38,116),(X+38,119),(X+37,123),(X-38,74),(X-38,78),em=True)
    m=c.put(c.limb([(X+16,46),(X+24,72),(X+30,98)],[5,3.8,2.9]),PALE,sh=2); hatch(c,m,8,30); fing(c,X+31,101,19,PALE,R['bone'],2.0,4,1.45)
    m=c.poly([(X-18,44),(X-9,37),(X+9,37),(X+18,43),(X+15,62),(X+8,80),(X+10,94),(X-10,94),(X-8,80),(X-15,62)],PALE,sh=5); hatch(c,m,10,80)
    for i in range(5): y=54+i*5; w=13-i*1.6; c.line((X-2,y-2),(X-w,y+2),PALE[0],m); c.line((X-2,y-1),(X-w,y+3),PALE[4],m); c.line((X+2,y-2),(X+w,y+2),PALE[0],m); c.line((X+2,y-1),(X+w,y+3),PALE[3],m)
    c.line((X,44),(X,78),PALE[1],m); [c.line((X-13+i,45),(X-3+i,43),PALE[1],m) for i in(0,16)]
    # đường mổ chữ Y khâu chỉ
    for p,q in(((X-11,44),(X,56)),((X+11,44),(X,56)),((X,56),(X+1,90))):
        c.line(p,q,R['blood'][3],m); c.line((p[0]+1,p[1]),(q[0]+1,q[1]),R['blood'][1],m); n_=6
        for t in np.linspace(.1,.95,n_): x=p[0]+(q[0]-p[0])*t; y=p[1]+(q[1]-p[1])*t; c.line((x-2,y-1),(x+3,y+1),R['dark'][1],m)
    m2=c.poly([(X-12,84),(X+12,84),(X+13,98),(X-13,98)],DEN,sh=2); hatch(c,m2,2,30); tex(c,m2,R['blood'],6,1.4,3,2)
    m=c.put(c.limb([(X-17,47),(X-28,68),(X-24,96)],[5.2,4,3]),PALE,sh=2); hatch(c,m,9,30); q=c.limb([(X-26,80),(X-25,88)],[4.6,4.2])&m; c.put(q,R['white'],sh=1,line=False,base=2); tex(c,q,R['blood'],4,.8,3,3); fing(c,X-24,99,21,PALE,R['bone'],2.1,4,1.65)
    # cổ, vòng số, đầu
    c.put(c.limb([(X,40),(X+3,28)],[4.2,4]),PALE,sh=1,base=1); c.poly([(X-7,34),(X+9,33),(X+9,39),(X-7,40)],R['steel'],sh=2); c.poly([(X-1,35),(X+6,35),(X+6,38),(X-1,38)],R['dark'],sh=0); c.dot(R['red'][4],(X,36),(X+2,36),(X+2,37),(X+4,36),(X+5,37),em=True)
    h=c.poly([(X-6,12),(X-1,7),(X+7,7),(X+12,12),(X+12,21),(X+8,31),(X+2,32),(X-3,27),(X-7,20)],PALE,sh=4); hatch(c,h,13,20); [c.line((X-5+i*3,8+abs(i-2)),(X-6+i*2.2,11),PALE[1],h) for i in range(6)]
    [c.poly([(a,15),(a+4,15),(a+4,18),(a,18)],[INK]*5,sh=0,line=False) for a in(X-1,X+6)]; c.dot(TB[4],(X+1,16),(X+2,17),(X+8,16),(X+9,17),em=True); c.dot(TB[2],(X+2,16),(X+9,16),em=True); c.dot(PALE[0],(X+5,20),(X+5,21)); c.poly([(X,24),(X+9,24),(X+7,30),(X+2,30)],[(20,4,8)]*5,sh=0,line=False); [c.dot(R['bone'][3],(X+1+i*2,24),(X+2+i*2,29)) for i in range(4)]; c.line((X+4,30),(X+5,37),R['blood'][2]); c.dot(R['blood'][3],(X+3,31),(X+6,32)); c.poly([(X-4,10),(X+1,8),(X+2,12),(X-3,13)],R['blood'],sh=1); c.dot(R['steel'][3],(X-2,10),(X,9))
    return c.outline()
def hulk():
    """Kẻ Bọc Giáp mới: thân bị bắt vít thép container, tay búa bê tông cốt sắt"""
    c=Cv(230,214); X=112; ST=ramp('140c10','3a1c1a','68302a','94483a','bc7458'); SK=ramp('18121a','362a32','5c4a4c','866e68','b09a8a')
    # tay sau (nhỏ, teo)
    m=c.put(c.limb([(X+38,58),(X+58,84),(X+62,118)],[13,10,8]),SK,sh=5); hatch(c,m,1,60); [c.poly([(X+51+i,88+i*9),(X+70+i,84+i*9),(X+72+i,91+i*9),(X+53+i,95+i*9)],R['steel'],sh=2) for i in range(3)]; fing(c,X+64,124,19,SK,R['bone'],3.6,4,1.4)
    for sd,(kx,fx) in((1,(X+24,X+26)),(-1,(X-22,X-28))):
        m=leg(c,X+sd*17,124,kx,156,fx,190,DEN,(17,13,10),R['dark'],22,sd+5); p=c.poly([(kx-12,146),(kx+11,144),(kx+12,164),(kx-11,167)],ST,sh=4); tex(c,p,R['rust'],5,.9,sd+3,3); [c.dot(R['steel'][4],(kx+a,b)) for a in(-9,8) for b in(149,161)]; c.line((kx-12,155),(kx+12,153),ST[0],p); c.poly([(fx-12,176),(fx+12,174),(fx+13,180),(fx-12,182)],LEA,sh=1)
    m=c.poly([(X-44,62),(X-34,38),(X-8,28),(X+22,32),(X+44,50),(X+42,84),(X+32,128),(X-32,128),(X-40,88)],SK,sh=9); hatch(c,m,4,220); folds(c,m,SK,[((X-30,50),(X-14,60)),((X+20,44),(X+32,58)),((X-34,90),(X-28,112)),((X+28,96),(X+24,118))])
    for q in([(X-28,40),(X-20,54),(X-26,70)],[(X+30,48),(X+24,62),(X+32,76)],[(X-34,84),(X-24,96),(X-28,116)]): [c.line(a,b,R['blood'][2],m) for a,b in zip(q,q[1:])]; [c.line((a[0]+1,a[1]),(b[0]+1,b[1]),SK[0],m) for a,b in zip(q,q[1:])]
    # tấm thép container trên ngực
    P=[(X-24,58),(X+30,52),(X+34,98),(X+26,112),(X-20,114),(X-27,96)]; p=c.poly(P,ST,sh=6); 
    for i in range(-24,34,7): c.line((X+i,52),(X+i,114),ST[0],p); c.line((X+i+1,52),(X+i+1,114),ST[4],p); c.line((X+i+4,52),(X+i+4,114),ST[1],p)
    tex(c,p,R['rust'],8,.95,7,2); tex(c,p,R['rust'],8,1.4,7,3); tex(c,p,R['blood'],11,1.5,9,2)
    for a,b in((X-20,62),(X+2,59),(X+26,57),(X+29,80),(X+30,98),(X+4,109),(X-17,109),(X-23,86)): c.poly([(a-2,b-2),(a+2,b-2),(a+2,b+2),(a-2,b+2)],R['steel'],sh=1); c.dot(R['blood'][2],(a,b+3),(a,b+4),(a+1,b+5)); c.line((a,b+5),(a,b+5+(a*7+b)%7),R['blood'][2])
    im=Image.fromarray(c.c); d=ImageDraw.Draw(im); d.fontmode='1'; d.text((X-12,74),'MD-31',font=ImageFont.truetype(HERE+'/vt.ttf',16),fill=(196,170,150)); t=np.array(im); q=p&(noise(214,230,4,5,2)<.5); c.c[q]=t[q]
    c.poly([(X-34,122),(X+33,120),(X+33,130),(X-34,132)],LEA,sh=2); c.poly([(X-7,119),(X+7,119),(X+7,132),(X-7,132)],R['steel'],sh=3); [c.put(c.limb([(X+x,130),(X+x+1,130+L)],[4.5,3]),DEN,sh=2) for x,L in((-20,16),(18,20))]
    # búa bê tông
    m=c.put(c.limb([(X-42,62),(X-64,92),(X-60,128)],[21,17.5,16]),SK,sh=8); hatch(c,m,6,130); [c.line(a,b,R['blood'][2],m) for a,b in(((X-52,66),(X-66,84)),((X-66,84),(X-58,104)),((X-58,104),(X-66,124)))]; s=c.poly([(X-66,44),(X-44,34),(X-24,44),(X-30,64),(X-56,72),(X-70,60)],ST,sh=5); [c.line((X-66+i*7,34),(X-68+i*7,74),ST[0],s) for i in range(7)]; [c.line((X-65+i*7,34),(X-67+i*7,74),ST[4],s) for i in range(7)]; tex(c,s,R['rust'],6,1.,3,3); [c.dot(R['steel'][4],(a,b),(a+1,b)) for a,b in((X-62,52),(X-46,40),(X-32,50),(X-50,66))]
    k=c.poly([(X-90,126),(X-74,116),(X-46,118),(X-34,130),(X-32,158),(X-42,176),(X-74,180),(X-92,166),(X-96,144)],CON,sh=9); tex(c,k,CON,5,1.,3,1); tex(c,k,CON,3,1.6,5,4); [c.line(a,b,CON[0],k) for a,b in(((X-84,128),(X-74,144)),((X-74,144),(X-80,164)),((X-74,144),(X-58,150)),((X-46,124),(X-52,138)))]; tex(c,k,R['blood'],13,.9,14,1); tex(c,k,R['blood'],13,1.3,14,2)
    for a,b,e,f in((X-94,150,X-110,146),(X-90,168,X-103,178),(X-60,178,X-58,194),(X-76,179,X-82,193),(X-38,170,X-26,180),(X-34,140,X-21,134)): c.put(c.limb([(a,b),(e,f)],[1.7,1.3]),R['rust'],sh=1); 
    [c.line((X-78,112+i*4),(X-44,114+i*4),R['steel'][3] if i%2 else R['steel'][1]) for i in range(3)]
    # đầu lọt giữa vai
    c.put(c.limb([(X+6,46),(X+8,34)],[11,9]),SK,sh=3,base=1); h=c.poly([(X-3,20),(X+2,12),(X+14,11),(X+21,18),(X+21,32),(X+16,45),(X+5,46),(X-2,36)],SK,sh=5); hatch(c,h,3,40); c.poly([(X-4,14),(X+3,9),(X+9,9),(X+9,24),(X-4,26)],ST,sh=2); [c.dot(R['steel'][4],(a,b)) for a,b in((X-1,15),(X+6,12),(X+6,21),(X-1,23))]
    c.poly([(X+11,22),(X+18,22),(X+18,26),(X+11,26)],[INK]*5,sh=0,line=False); c.dot((255,90,40),(X+14,24),(X+15,24),(X+14,23),em=True); c.dot((255,220,150),(X+15,23),em=True); c.line((X+10,20),(X+19,21),SK[0]); c.line((X+3,18),(X+5,18),(255,90,40)); c.e[18,X+3:X+6]=True
    c.poly([(X+3,33),(X+19,33),(X+16,43),(X+6,43)],[(24,4,8)]*5,sh=0,line=False); [c.line((X+4+i*3,33),(X+4+i*3,36),R['bone'][3-i%2]) for i in range(5)]; [c.line((X+6+i*3,41),(X+6+i*3,43),R['bone'][3-i%2]) for i in range(4)]; c.line((X+9,44),(X+9,53),R['blood'][3]); c.line((X+13,43),(X+14,50),R['blood'][2])
    return c.outline()
if __name__=='__main__':
    W,H=480,236; w=World(W,H,6,FL); by=222; pool(w.c.c,68,216,40,3,.35); pool(w.c.c,330,220,60,8,.3); w.add(smith(),72,by,foot=17); w.add(subject(),186,by,foot=14); w.add(hulk(),346,by,foot=26)
    w.build(); w.occ[:]=0; w.light(20,150,(1.15,1.02,.80),330); w.light(470,190,(1.1,.22,.18),240); w.light(250,240,(.55,.60,.75),240); w.light(38,205,(1.0,.42,.10),90); w.lit((.33,.37,.52),9); c=w.final(g_night)
    p=Image.fromarray(c).resize((1920,944),0); out=Image.new('RGB',(1920,1090),(6,6,10)); d=ImageDraw.Draw(out); d.fontmode='1'; F=lambda z:ImageFont.truetype(HERE+'/vt.ttf',z); t=TH['night']; d.rectangle((0,0,1920,84),fill=t['pn']); d.rectangle((0,82,1920,85),fill=t['ac']); d.text((28,10),'QUÁI KIỂU TẢ THỰC, VẼ BẰNG PIXEL',font=F(64),fill=t['tx']); out.paste(p,(0,86))
    for x,a,b in((288,'THỢ LÒ','quái thường mới'),(744,'VẬT THÍ NGHIỆM','quái nhanh mới'),(1384,'KẺ BỌC GIÁP','tinh anh, vẽ lại')): d.text((x,1034),a+': '+b,font=F(32),fill=t['ac'],anchor='ma')
    out.save('ZeltaRise_Quai_ta_thuc_mau.png')

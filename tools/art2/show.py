from mut import *
import sys, subprocess, os
FLP=ramp('100f0c','1b1a14','28261c','353225','464232')
def mk(W_,H_,seed,fl):
    w=World.__new__(World); w.W,w.H=W_,H_; w.c=Cv(W_,H_); w.c.c=floor(W_,H_,seed,fl); w.c.a[:]=True; w.gy=np.repeat(np.arange(H_)[:,None],W_,1).astype(np.int32); w.occ=np.zeros((H_,W_),np.uint8); w.items=[]; w.L=[]; w.up=np.zeros((H_,W_),bool); return w
def row(items,H_,st,seed,wide=640):
    w=mk(wide,H_,seed,FLP if st=='plague' else FL); by=H_-12; rd=random.Random(seed)
    if st=='plague':
        for i in range(5): pool(w.c.c,rd.randint(20,wide-20),by+rd.randint(-6,8),rd.randint(20,40),seed*9+i,.3) if i<2 else None
        y,x=np.mgrid[0:H_,0:wide]; n=noise(H_,wide,30,seed+5,3); q=(n+(y-by+26)/14>1.0); w.c.c[q]=(np.array([[26,34,20]])+np.clip(n[q],-1,2)[:,None]*np.array([5,8,4])).astype(np.uint8); q2=q&~np.roll(q,1,0); w.c.c[q2]=(70,92,48); q3=q&(noise(H_,wide,9,seed+8,2)>1.6); w.c.c[q3]=(74,104,52)
    else: [pool(w.c.c,rd.randint(40,wide-40),by,rd.randint(20,34),seed*9+i,.3) for i in range(3)]
    for s,x,fl,ft in items: w.add(s,x,by,fl,foot=ft)
    w.build(); w.occ[:]=0
    P={'plague':((.78,.80,.66),(.34,.60,.30),(.36,.41,.36)),'night':((.86,.78,.64),(.75,.20,.18),(.34,.38,.52))}[st]
    w.light(int(wide*.2),by-20,P[0],int(wide*.55)); w.light(int(wide*.62),by-30,[v*.9 for v in P[0]],int(wide*.5)); w.light(wide-10,by-60,P[1],int(wide*.42)); w.lit(P[2],9); H2=H_; g,fo=G[st]; return w.final(g if st=='night' else (lambda o,e: pal_snap(np.clip(o*np.array([.98,1.02,.92]),0,1)**.92,26)),None)
def swamp_rows(ph):
    r1=row([(bog(ph,1),72,False,14),(crawler(ph*2),238,False,30),(spore(ph+1),408,False,14),(spitter(ph+2),548,False,14)],150,'plague',3)
    r2=row([(slimer(ph),86,False,34),(burrow(ph),262,False,36),(reviver2(ph),500,False,36)],232,'plague',6); return r1,r2
def r1_row(ph): return row([(zombie2('bald',ph+1,0,'zgreen','shirt','pants',mut=mutA,size=(134,134),ox=14),66,False,14),(zombie2('bald',ph+2,1,'zgrey','red','navy',mut=mutB),182,False,14),(zombie2('hair',ph+2.6,2,'zrot','pants','brown',mut=mutC,reach=0),300,False,14),(hero2('fort',.8),406,True,14),(hulk(),540,False,30)],224,'night',4)
def shade_scene(C,amb,lights):
    H_,W_=C.a.shape; Y,X=np.mgrid[0:H_,0:W_].astype(np.float32); B=np.tile(np.array([[0,2],[3,1]])/4-.375,(H_//2+1,W_//2+1))[:H_,:W_]; L=np.zeros((H_,W_,3))+np.array(amb)
    for x,y,r,col in lights: k=np.clip(1-np.hypot(X-x,(Y-y)*1.15)/r,0,1)**1.2; k=np.floor(k*9+.5+B)/9; L+=k[...,None]*np.array(col)
    o=C.c/255.*L; o[C.e]=np.maximum(o[C.e],C.c[C.e]/255.); return o
def put2(C,s,x,y,flip=False): paste(C,s,int(x-s.w//2),int(y-s.h+1),flip)
def warden_scene(sp,t=0.):
    W_,H_=960,540; C=Cv(W_,H_); C.a[:]=True; cx,hz=560,330; y,x=np.mgrid[0:H_,0:W_].astype(np.float32); B=np.tile(B8,(H_//8+1,W_//8+1))[:H_,:W_]
    wall=np.array(R['steel'],float); n=noise(H_,W_,40,3,4); i=np.clip(np.floor(1.2+n*.5+B*.5),0,3).astype(int); C.c=(wall[i]*.8).astype(np.uint8); q=((x%80<3)|(y%66<3))&(y<hz); C.c[q]=(8,8,12); q=((x%80>=3)&(x%80<4)|(y%66>=3)&(y%66<4))&(y<hz); C.c[q]=(70,76,88)
    # cửa lò
    d=np.maximum(np.abs(x-cx)/200,np.where(y<170,np.hypot((x-cx)/200,(y-170)/150),0)); m=(d<1)&(y<hz)&(y>14); f=noise(H_,W_,50,8,4); v=np.clip(4.3-np.hypot((x-cx)/64,(y-hz+40)/80)+f*.7+.25*math.sin(t),0,4); pal=np.array([hx('2c0a0a'),hx('6e1a0c'),hx('c24010'),hx('f08a28'),hx('ffd470')],float); C.c[m]=pal[np.clip(np.floor(v+B*.9+.3),0,4).astype(int)][m]; C.e|=m; e=(d>=1)&(d<1.09)&(y<hz); C.c[e]=R['steel'][2]; e=(d>=1)&(d<1.012)&(y<hz); C.c[e]=EM[2]; C.e|=e
    for k in range(9): a=math.pi+k*math.pi/8; X_,Y_=int(cx+math.cos(a)*209),int(170+math.sin(a)*157); C.c[max(0,Y_-3):Y_+3,X_-3:X_+3]=R['steel'][4]
    for px_,w_ in((120,26),(300,18),(836,24),(920,16)): [C.c.__setitem__((slice(0,hz),int(px_+j)),np.array(R['rust'][[1,2,3,4,3,2,2,1][min(7,int((j+w_)/(2*w_)*8))]])) for j in range(-w_,w_)]; [C.c.__setitem__((slice(yy,yy+7),slice(px_-w_-3,px_+w_+3)),np.array(R['steel'][3])) for yy in(40,150,270)]
    fl=floor(W_,H_,7,FL,48); C.c[hz:]=fl[hz:]; k=(y-hz)/(H_-hz); q=(y>=hz)&(np.abs(x-cx)<200+k*150)&(noise(H_,W_,24,9,3)*.4+B+1.15-k*1.5>0.15); C.c[q]=(C.c[q]*.5+np.array([120,40,16])*.5*np.clip(1.4-k[q],.4,1)[:,None]).astype(np.uint8); pl=C.c.copy(); pool(pl,330,486,46,5,.32); pool(pl,760,500,36,8,.32); C.c=pl
    L=[(cx,250,520,(1.1,.52,.18)),(cx,470,330,(.8,.36,.14)),(210,480,300,(.85,.86,.95))]; q=((x-cx)/150)**2+((y-478)/22)**2<1; C.c[q]=(C.c[q]*.35).astype(np.uint8); put2(C,sp,cx,492)
    for who,g,xx,yy,ph,fp in(('fort','rifle',214,516,.9,0),('renna','smg',118,482,.5,0),('kenza','smg',322,534,.4,0),('bucker','shotgun',60,534,.7,0)): s=hero2(who,ph,g,.5); q=((x-xx)/24)**2+((y-yy)/6)**2<1; C.c[q]=(C.c[q]*.4).astype(np.uint8); put2(C,s,xx+8,yy)
    o=shade_scene(C,(.30,.28,.36),L); im=(np.clip(o,0,1)*255).astype(np.uint8); rd=random.Random(5)
    for _ in range(170): X_=rd.gauss(cx,230); s0=rd.uniform(14,60); Y_=(rd.uniform(0,540)-t/6.283*rd.choice([1,2])*540)%540; X_+=8*math.sin(t+rd.random()*6); X_,Y_=int(X_),int(Y_); z=rd.choice([1,1,2]); im[Y_:Y_+z,max(0,X_):max(0,X_)+z]=EM[rd.choice([2,3,3,4])]
    return im
SL=np.array([hx(v) for v in('071a12','0e3320','1a5634','2f8048','56ac5c','90d47c','ccf4ac','f6ffe2')],float)
HOLES={0:[],1:[(478,190,60),(392,262,40),(566,286,42),(330,342,34),(640,250,30),(452,330,34),(520,110,24)],2:None}
def slime(C,stage,t):
    '''lớp nhầy trong suốt; stage 0 nguyên, 1 thủng nhiều chỗ, 2 chỉ còn vài mảng'''
    H_,W_=C.a.shape; Y,X=np.mgrid[0:H_,0:W_].astype(np.float32); s=math.sin(t); Ht=np.full((H_,W_),-1.)
    E=[(480,300,262,190),(480,190,170,138),(300,330,128,140),(660,330,128,140),(400,130,72,70),(556,128,76,74),(478,92,62,56),(250,398,100,70),(710,398,100,70),(480,410,300,60),(352,206,86,84),(612,204,86,84)]
    for i,(x,y,rx,ry) in enumerate(E): w=1+.022*math.sin(t+i*1.7); q=1-((X-x)/(rx*w))**2-((Y-y)/(ry*(2-w)))**2; h=np.where(q>0,np.sqrt(np.maximum(q,0))*min(rx,ry)*.72,-1); Ht=np.maximum(Ht,h)
    n=noise(H_,W_,26,40,3); n2=noise(H_,W_,9,41,2); m=(Ht>0)&(Y<470); 
    for i in range(16):  # tua nhầy chảy ở rìa trên và nách
        pass
    hole=np.full((H_,W_),9.)
    if stage==1:
        for x,y,r in HOLES[1]: hole=np.minimum(hole,np.hypot(X-x,Y-y)/r+n2*.10+n*.07)
    if stage==2: keep=np.minimum.reduce([np.hypot((X-x)/a,(Y-y)/b)+n*.12+n2*.08 for x,y,a,b in((258,392,86,62),(706,392,90,64),(330,196,46,40),(640,190,42,36),(480,446,250,26))]); hole=np.where(keep<1,1+(1-keep)*1.2,0)
    m&=hole>1; G=cv2.GaussianBlur(np.where(m,Ht+n*3.2+n2*1.2,0).astype(np.float32),(0,0),1.6); gx=np.gradient(G,axis=1); gy=np.gradient(G,axis=0); z=1/np.sqrt(gx**2+gy**2+1); v=(-gx*LV[0]-gy*LV[1]+LV[2])*z
    B=np.tile(B8,(H_//8+1,W_//8+1))[:H_,:W_]; idx=np.clip(np.floor(1.4+v*3.6+n2*.35+B*.5),0,6).astype(int); thick=np.clip(1-Ht/70,0,1)**1.5; a=np.clip(.34+.50*thick+.05*n+(1.35-hole).clip(0,.35)*.9,.26,.90); a=np.floor(a*8+B*.9+.5)/8
    c=C.c.astype(float); tint=c*np.array([.62,.95,.66])+np.array([4,14,6]); o=tint*(1-a[...,None])+SL[idx]*a[...,None]; C.c[m]=np.clip(o,0,255)[m].astype(np.uint8); C.e[m&(a>.55)]=False
    hi=m&(v>.955)&(n2>.75); C.c[hi]=SL[6].astype(np.uint8); hi=m&(v>.97)&(n2>1.3); C.c[hi]=SL[7].astype(np.uint8)
    ed=m&~(np.roll(m,1,0)&np.roll(m,-1,0)&np.roll(m,1,1)&np.roll(m,-1,1)); C.c[ed]=SL[1].astype(np.uint8); mi=m&~ed; e2=mi&~(np.roll(mi,1,0)&np.roll(mi,1,1)); C.c[e2]=SL[5].astype(np.uint8); e3=mi&(hole<1.10); C.c[e3]=SL[5].astype(np.uint8); e3=mi&(hole<1.045); C.c[e3]=SL[6].astype(np.uint8)
    rd=random.Random(8)
    for i in range(46):  # bọt khí nổi lên
        x=rd.randint(230,730); y0=rd.uniform(90,440); y=int(90+(y0-90-t/6.283*rd.choice([1,1,2])*350)%350); r=rd.choice([2,3,3,4,6]); d=np.hypot(X-x-2*math.sin(t+i),Y-y); q=(d<r+.6)&(d>r-.7)&m; C.c[q]=SL[5].astype(np.uint8); q=(d<=r-.7)&m; C.c[q]=(C.c[q]*.8+SL[4]*.2).astype(np.uint8); X1=int(x-r*.4+2*math.sin(t+i)); Y1=int(y-r*.5); 
        if m[Y1,X1]: C.c[Y1:Y1+max(1,r//3),X1:X1+max(1,r//3)]=SL[7]
    # nhầy chảy thành sợi từ mép lỗ và mép dưới
    for i in range(60):
        x=rd.randint(240,720); col=np.nonzero(m[:-1,x]&~m[1:,x])[0]
        if len(col):
            y=int(col[rd.randrange(len(col))]); L=int(rd.randint(5,26)*(1+.25*math.sin(t+i))); w=rd.choice([1,2,2,3]); 
            for j in range(L): 
                if y+j<468: ww=max(1,w-(j*2//max(1,L))); C.c[y+j,x:x+ww]=SL[4 if j<L*.6 else 5]
            if y+L<466: C.c[y+L:y+L+3,x-1:x+3]=SL[5]; C.c[y+L,x]=SL[7]
    if stage:  # mảnh nhầy văng ra
        for x,y,r in (HOLES[1] if stage==1 else [(330,250,60),(620,280,60),(480,200,70)]):
            for _ in range(16): a_=rd.random()*6.28; q=r*(1+rd.random()*1.1*(.7+.3*math.sin(t+x))); X1,Y1=int(x+math.cos(a_)*q),int(y+math.sin(a_)*q*.9); z_=rd.choice([1,2,2,3,5]); 
            for _ in range(13):
                a_=rd.random()*6.28; q=r*(.9+rd.random()*.9); X1,Y1=int(x+math.cos(a_)*q),int(y+math.sin(a_)*q*.9); z_=rd.choice([2,2,3,4,6]); d=np.hypot(X-X1,(Y-Y1)*1.1); C.c[d<z_+.8]=SL[1]; C.c[d<z_]=SL[4]; C.c[np.hypot(X-X1+z_*.35,Y-Y1+z_*.35)<z_*.4]=SL[6]
def mire_scene(sp,t=0.,stage=0):
    W_,H_=960,540; C=Cv(W_,H_); C.a[:]=True; cx,hz=480,250; y,x=np.mgrid[0:H_,0:W_].astype(np.float32); B=np.tile(B8,(H_//8+1,W_//8+1))[:H_,:W_]; n=noise(H_,W_,70,4,4)
    pal=np.array([hx('05090a'),hx('0b1614'),hx('142822'),hx('224034'),hx('386050'),hx('5c8a6c')],float); v=np.clip(4.2-np.hypot((x-cx)/150,(y-190)/92)+n*.5,0,5); C.c=pal[np.clip(np.floor(v+B*.9+.2),0,5).astype(int)].astype(np.uint8)
    rd=random.Random(4)
    for _ in range(46): X_=rd.randint(0,W_); L=rd.randint(10,80)*(1.5 if abs(X_-cx)>300 else .8); w_=rd.randint(5,16); q=(np.abs(x-X_)<w_*(1-y/L))&(y<L); C.c[q]=(8,13,12); q&=(x<X_-w_*(1-y/L)*.3); C.c[q]=(26,40,34)
    for px_ in(70,890): q=np.abs(x-px_)<22; sh=np.clip(((x-px_+22)/44*7).astype(int),0,6); q&=y<hz+30; C.c[q]=(Q['iron'][sh]*.75)[q].astype(np.uint8); [C.c.__setitem__((slice(yy,yy+8),slice(px_-27,px_+27)),np.array(R['rust'][2])) for yy in(60,170,250)]
    k=(y-hz)/(H_-hz); wv=np.sin((y-hz)*(.9-.5*k)+n*2.2+np.sin(x*.02+t)*1.2+t*2); v=np.clip(2.9-np.abs(x-cx)/(150+k*330)*2+wv*.6-k*.5,0,4); q=y>=hz; C.c[q]=(pal*.9)[np.clip(np.floor(v+B*.8+.2),0,4).astype(int)][q].astype(np.uint8)
    for r_ in(320,350,392): e=np.abs(np.hypot((x-cx)/r_,(y-420)/(r_*.20))-1)<.010; C.c[e&(y>hz)]=(96,140,110)
    put2(C,sp,cx,452); slime(C,stage,t); w_=(y>424+3*np.sin(x*.07+t)+n*3); C.c[w_&~(np.abs(x-cx)<0)]=np.where((np.abs(y-425-3*np.sin(x*.07+t)-n*3)<1.6)[...,None],np.array([150,190,150]),(C.c*.25+pal[2]*.75))[w_].astype(np.uint8); C.e[w_]=False
    p=(y>472)&(np.abs(x-cx)<250+(y-472)*1.2); fl=floor(W_,H_,9,FL,40); C.c[p]=fl[p]; e=p&(y<475); C.c[e]=R['steel'][4]; e=(y>=472)&(y<486)&(np.abs(np.abs(x-cx)-250-(y-472)*1.2)<3); C.c[e]=R['steel'][3]; [C.c.__setitem__((slice(466,474),slice(X_,X_+3)),np.array(R['steel'][3])) for X_ in range(236,730,54)]; hazard(C.c,240,720,476,3); pl=C.c.copy(); pool(pl,420,512,34,6,.3); C.c=pl
    for who,g,xx,yy,fp in(('fort','rifle',330,532,0),('renna','smg',404,526,0),('kenza','smg',560,528,1),('bucker','shotgun',640,534,1)): s=hero2(who,.6,g,.5); q=((x-xx)/24)**2+((y-yy)/6)**2<1; C.c[q]=(C.c[q]*.4).astype(np.uint8); put2(C,s,xx+(8 if not fp else -8),yy,bool(fp))
    o=shade_scene(C,(.42,.50,.46),[(cx,190,430,(.62,.72,.52)),(cx,500,330,(.62,.56,.44))]); fg=np.clip(np.floor((noise(H_,W_,110,12,4)+np.sin(t)*.15+B*.5-.2)*2.2),0,3)*.045*np.clip((y-90)/160,0,1); o=o*(1-fg[...,None])+np.array([.36,.52,.38])*fg[...,None]; return (np.clip(o**.95,0,1)*255).astype(np.uint8)
def warp(s,t,kind):
    """thở: co giãn nhẹ, phần trên đung đưa"""
    h,w=s.a.shape; Y,X=np.mgrid[0:h,0:w].astype(np.float32); u=np.clip(1-Y/h,0,1); 
    if kind=='w': dy=3.2*math.sin(t)*u; dx=1.6*math.sin(t+.8)*u*np.sign(X-w/2)*np.abs((X-w/2)/w*2)
    else: tp=np.clip((150-Y)/150,0,1); dy=3.*math.sin(t)*u; dx=9*np.sin(t+Y*.035+(X>w/2)*2.1)*tp**2+2.*math.sin(t)*u*(X-w/2)/w*2
    xi=np.clip(np.round(X+dx),0,w-1).astype(int); yi=np.clip(np.round(Y+dy),0,h-1).astype(int); c=Cv(w,h); c.c=s.c[yi,xi]; c.a=s.a[yi,xi].copy(); c.e=s.e[yi,xi].copy(); c.a[0]=c.a[:,0]=c.a[:,-1]=False; return c
def cap(p,items,sc,y,col): 
    d=ImageDraw.Draw(p); d.fontmode='1'; ft=ImageFont.truetype(HERE+'/vt.ttf',32)
    for s,x in items: d.text((x*sc,y),s,font=ft,fill=col,anchor='ma')
if __name__=='__main__':
    A=warden(1.); M=mireborn2(1.); M3=mireborn2(1.,1); F_=lambda z:ImageFont.truetype(HERE+'/vt.ttf',z)
    def head(p,s,t): d=ImageDraw.Draw(p); d.fontmode='1'; d.rectangle((0,0,1920,84),fill=t['pn']); d.rectangle((0,82,1920,85),fill=t['ac']); d.text((28,10),s,font=F_(64),fill=t['tx'])
    r1,r2=swamp_rows(1.); r3=r1_row(0); U=lambda a,k:Image.fromarray(a).resize((a.shape[1]*k,a.shape[0]*k),0); p=Image.new('RGB',(1920,86+450+46+696+46+90+672+50),(8,8,10)); tp,tn=TH['plague'],TH['night']; head(p,'QUÁI BIẾN DỊ: KHU VỰC 2, ĐẦM LẦY ĐỘC',tp); y=86; p.paste(U(r1,3),(0,y)); y+=450; cap(p,(('KẺ CHẾT TRÔI',72),('KẺ BÒ',238),('KẺ MANG BÀO TỬ',404),('KẺ PHUN ĐỘC',552)),3,y+6,tp['ac']); y+=46; p.paste(U(r2,3),(0,y)); y+=696; cap(p,(('KẺ NHẦY',86),('KẺ VÙI BÙN',262),('KẺ TÁI SINH',500)),3,y+6,tp['ac']); y+=46; q=Image.new('RGB',(1920,86)); head(q,'KHU VỰC 1: ZOMBIE THƯỜNG CŨNG BIẾN DỊ',tn); p.paste(q,(0,y)); y+=86; p.paste(U(r3,3),(0,y)); y+=672; cap(p,(('BA TAY',66),('ĐẦU KHỐI U',182),('NGỰC MIỆNG',300),('FORT, ĐỂ SO CỠ',404),('KẺ BỌC GIÁP',540)),3,y+6,tn['ac']); p.crop((0,0,1920,y+48)).save('ZeltaRise_Quai_bien_di_mau.png')
    b=Image.new('RGB',(1920,86+1080),(8,8,10)); h1=Image.new('RGB',(1920,86)); head(h1,'BOSS KHU VỰC 1: THE FURNACE WARDEN',tn); b.paste(h1,(0,0)); b.paste(U(warden_scene(A),2),(0,86)); b.save('ZeltaRise_Boss_1_Furnace_Warden_mau.png'); b=Image.new('RGB',(1920,86+3*(1080+50)),(8,8,10)); h2=Image.new('RGB',(1920,86)); head(h2,'BOSS KHU VỰC 2: THE MIREBORN, LỚP NHẦY BỌC NGOÀI',tp); b.paste(h2,(0,0)); d=ImageDraw.Draw(b); d.fontmode='1'; y=86
    for st_,sp_,cp in((0,M,'1. Còn nguyên lớp nhầy: đạn bị nhầy giữ lại, không tới được thân'),(1,M,'2. Bắn thủng lớp nhầy: chỗ nào thủng thì chỗ đó mới ăn đạn'),(2,M3,'3. Lớp nhầy vỡ gần hết, lồng ngực toác ra: lõi lộ, bên trong là một người')): d.text((24,y+8),cp,font=F_(32),fill=tp['ac']); b.paste(U(mire_scene(sp_,1.2,st_),2),(0,y+50)); y+=1130
    b.save('ZeltaRise_Boss_2_Mireborn_mau.png')
    if len(sys.argv)>1:
        os.makedirs('fr',exist_ok=True); [os.remove('fr/'+x) for x in os.listdir('fr')]; n=0; N=16
        def out(a,rep): 
            global n
        fs=[]
        S=[]
        for i in range(N): t=i/N*2*math.pi; a,b_=swamp_rows(t); c=np.zeros((360,640,3),np.uint8); g=np.vstack([a[20:],b_[2:]]); c[:360]=g[:360]; S.append(np.repeat(np.repeat(c,3,0),3,1))
        W2=[np.repeat(np.repeat(warden_scene(warp(A,i/N*2*math.pi,'w'),i/N*2*math.pi),2,0),2,1) for i in range(N)]; M2=[[np.repeat(np.repeat(mire_scene(warp(q_,i/N*2*math.pi,'m'),i/N*2*math.pi,z_),2,0),2,1) for i in range(N)] for z_,q_ in((0,M),(1,M),(2,M3))]
        pr=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','1920x1080','-r','12','-i','-','-c:v','libx264','-crf','18','-preset','medium','-pix_fmt','yuv420p','-movflags','+faststart','ZeltaRise_Quai_va_Boss_chuyen_dong.mp4'],stdin=subprocess.PIPE)
        for q in(S,W2,*M2):
            for _ in range(2): [pr.stdin.write(a.tobytes()) for a in q]
        pr.stdin.close(); pr.wait()

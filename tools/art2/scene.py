"""Bộ dựng tranh cốt truyện 720x405: phông nền, người ở nhiều tư thế, ánh sáng, chỉnh màu"""
from people import *
from fixt import O,GN,CY,RD,AM,S,D,U,L_,W,OL,E5,G5
from faces import curve
SW,SH=int(os.environ.get('SCENE_W',720)),int(os.environ.get('SCENE_H',405))   # tranh ở menu lớn hơn: 960x540
Q.update(brick=rp('100e12','1c1a20','2a272f','3b3741','4f4a54','68626a','857e82'),wood=rp('140b0a','271511','3f2419','5c3724','7c4f33','a07048','c6976a'),conc=rp('101218','1c1f27','2a2e38','3b404b','4f5561','68707a','89918f'),bile=rp('080f0c','101e17','1b3024','2b4835','42654a','638868','92b28c'),night=rp('05060d','0a0d1a','121829','1d263d','2d3a56','455672','6c7f94'),gold=rp('2a1606','573208','8e5a0e','c48a1c','e8b83e','f8dc80','fff6cc'),silver=rp('1a1e26','343b48','56606e','7f8a96','aab4ba','d2d8d6','f6f6f0'),purple=rp('120a1c','22142f','372247','513563','704f82','9677a0','c0a8c0'),hairw=rp('3a3840','5e5c64','85838a','aaa8aa','ccc8c4','e6e2da','faf6ee'),grey=rp('16161c','26272f','3a3c46','52555f','6e727a','90948f','b8bab0'))
BB=np.tile(B8,(SH//8+1,SW//8+1))[:SH,:SW]
def col(r,v): return r[np.clip(np.floor(v),0,6).astype(int)]
class Sc(O):
    def __init__(s,seed=1): super().__init__(SW,SH,seed); s.a[:]=True; s.L=[]; s.amb=(.42,.44,.54); s.c[:]=(6,6,10)
    def area(s,m,r,v): s.c[m]=col(r,v)[m]
    # ---- phông ----
    def sky(s,y1,cols,seed=1,cloud=.7):
        t=np.clip(s.Y/y1,0,1)*(len(cols)-1.01); n=noise(SH,SW,150,seed,5)*cloud*.55; n=cv2.resize(n[::1,:],(SW,SH)); k=np.clip(t+n*.6+BB*.9,0,len(cols)-1); C=np.array([hx(c) for c in cols],float); m=s.Y<y1; s.c[m]=C[np.round(k).astype(int)][m]
    def city(s,base,r,seed,lo,hi,win=None,ruin=.5,w=(22,60),lv=2.):
        rd=random.Random(seed); x=-10; n=s.noise(5,9,seed)
        while x<SW:
            ww=rd.randint(*w); h=rd.randint(lo,hi); y=base-h; m=(s.X>=x)&(s.X<x+ww)&(s.Y>=y)&(s.Y<base)
            if rd.random()<ruin: c=rd.uniform(-.9,.9); m&=s.Y>y+np.abs(s.X-x-ww*rd.random())*abs(c)+s.noise(3,3,seed+x)*3
            v=lv+n*.35+BB*.5+((s.X-x)<ww*.35)*.7-(s.Y-y)/max(h,1)*.8; s.area(m,r,v)
            gx=((s.X-x)//5).astype(int); gy=((s.Y-y)//7).astype(int); wm=m&((s.X-x)%5<2)&((s.Y-y)%7<3)&(s.X>x+4)&(s.X<x+ww-4)&(s.Y>y+8); hsh=((gx*73+gy*151+x*31)%97)/97; s.area(wm,r,np.full((SH,SW),.4)); 
            if win: q=wm&(hsh<win[1]); s.c[q]=win[0]; s.e|=q
            if rd.random()<.4: s.line((x+ww//2,y),(x+ww//2,y-rd.randint(8,26)),r[1])
            x+=ww-rd.randint(0,6)
    def wall(s,y1,r,kind,seed=1,y0=0,x0=0,x1=SW,lv=2.6,dirt=1.):
        m=(s.Y>=y0)&(s.Y<y1)&(s.X>=x0)&(s.X<x1); n=s.noise(60,40,seed)*.35+s.noise(12,10,seed+1)*.25+s.noise(2.4,2.4,seed+2)*.16; v=lv+n+BB*.5; X_,Y_=s.X-x0,s.Y-y0
        def seam(a,p,d=1.7,h=.8): 
            nonlocal v; v=v-(a%p<1)*d+((a%p>=1)&(a%p<2))*h
        if kind=='brick': row=(Y_//13).astype(int); off=(row%2)*17; seam(Y_,13); bx=X_+off; v=v-(bx%34<1)*1.6+((bx%34>=1)&(bx%34<2))*.6+((((bx//34)*7+row*13)%5)-2)*.16
        if kind=='panel': seam(X_,72); seam(Y_,96); bo=(np.abs(X_%72-6)<1.5)&(np.abs(Y_%96-7)<1.5)|(np.abs(X_%72-66)<1.5)&(np.abs(Y_%96-7)<1.5); v=v+bo*1.6
        if kind=='tile': seam(X_,20,1.,.5); seam(Y_,20,1.,.5); v=v+(((X_//20)*5+(Y_//20)*11)%7<1)*-.9
        if kind=='plank': seam(X_,26,1.6,.6); v=v+s.noise(1.6,40,seed+5)*.35+(((X_//26)*7)%5-2)*.14
        if kind=='conc': seam(X_,120,1.2,.5); seam(Y_,140,1.2,.5)
        if kind=='curtain': f_=np.sin(X_*.20+np.sin(X_*.045)*2.2); v=v+f_*1.7-Y_*.002
        s.area(m,r,v); q=m&(s.noise(26,30,seed+7)+s.noise(4,5,seed+8)*.4>1.5/dirt); s.c[q]*=.62
    def ground(s,y0,r,kind='conc',seed=1,lv=2.5,vx=360,x0=0,x1=SW):
        m=(s.Y>=y0)&(s.X>=x0)&(s.X<x1); t=np.clip((s.Y-y0)/(SH-y0),0,1); z=1/(t*.9+.10); n=s.noise(34,5,seed)*.35+s.noise(8,2,seed+1)*.25+s.noise(2,1.2,seed+2)*.16; v=lv+n+BB*.5+t*.5; px=(s.X-vx)*z
        if kind in('tile','plank'):
            p=150 if kind=='tile' else 90; v=v-(np.abs(px%p)<z*1.2)*1.4; 
            if kind=='tile': q=np.floor(z*2.6); v=v-(q!=np.roll(q,1,0))*1.4
            else: v=v+((np.floor(px/p)*7)%5-2)*.14
        if kind=='mud': v=v+s.noise(16,4,seed+4)*.4
        s.area(m,r,v); q=m&(s.noise(50,9,seed+7)+s.noise(6,2,seed+8)*.4>1.5); s.c[q]*=.6
        q=m&(s.Y<y0+3); s.c[q]*=.5
    def water(s,y0,r,seed=1,glow=None,lv=2.):
        m=s.Y>=y0; t=np.clip((s.Y-y0)/(SH-y0),0,1); n=noise(SH,SW,60,seed,3); wv=np.sin((s.Y-y0)*(1.1-.65*t)+n*2.6+np.sin(s.X*.03)*1.2); v=lv+wv*.8+s.noise(16,2,seed+3)*.45+BB*.5
        if glow is not None: v=v+np.exp(-((s.X-glow)/(60+t*120))**2)*1.6
        s.area(m,r,v); q=m&(wv>.86)&(s.noise(12,2,seed+5)>.9); s.c[q]=r[6]
    def rain(s,n=420,c=(150,165,190),a=.4,seed=2):
        rd=random.Random(seed)
        for _ in range(n):
            x,y,L=rd.randint(0,SW),rd.randint(-10,SH),rd.randint(8,22)
            for i in range(L): X_,Y_=x-i//4,y+i; 
            ys=np.arange(max(0,y),min(SH,y+L)); xs=np.clip(x-(ys-y)//4,0,SW-1); s.c[ys,xs]=s.c[ys,xs]*(1-a)+np.array(c)*a
    # ---- đặt hình ----
    def put_(s,c,x,y,flip=False,k=1.,mul=1.,sh=True,z=0,al=None):
        """x: tâm ngang, y: chân"""
        if k!=1: 
            from big import shrink
            if k<1: c=shrink(c,k).outline(OUT)
            else: K=int(round(k)); g=lambda a:np.repeat(np.repeat(a,K,0),K,1); o=Cv(c.w*K,c.h*K); o.c,o.a,o.e=g(c.c),g(c.a),g(c.e); c=o
        C,A,E=c.c,c.a,c.e; ys=np.nonzero(A.any(1))[0]; xs=np.nonzero(A.any(0))[0]; C,A,E=[v[ys[0]:ys[-1]+1,xs[0]:xs[-1]+1] for v in(C,A,E)]
        if flip: C,A,E=C[:,::-1],A[:,::-1],E[:,::-1]
        h,w=A.shape; x0,y0=int(round(x-w/2)),int(round(y-h+1-z))
        if sh: q=((s.X-x)/(w*.52))**2+((s.Y-y)/max(4,w*.09))**2<1; s.c[q]*=.45
        X0,Y0,X1,Y1=max(0,x0),max(0,y0),min(SW,x0+w),min(SH,y0+h)
        if X1<=X0 or Y1<=Y0: return
        a=A[Y0-y0:Y1-y0,X0-x0:X1-x0]; d=s.c[Y0:Y1,X0:X1]; src=C[Y0-y0:Y1-y0,X0-x0:X1-x0].astype(float)*mul
        d[a]=src[a] if al is None else d[a]*(1-al)+src[a]*al; e=s.e[Y0:Y1,X0:X1]; e[a]=E[Y0-y0:Y1-y0,X0-x0:X1-x0][a]
    def pic(s,im,x,y,w=None,h=None,ang=0,em=False):
        im=im.convert('RGBA'); 
        if w: im=im.resize((w,h or round(im.height*w/im.width)),Image.LANCZOS)
        if ang: im=im.rotate(ang,Image.NEAREST,expand=True)
        A=np.array(im); h_,w_=A.shape[:2]; x,y=int(x),int(y); X0,Y0,X1,Y1=max(0,x),max(0,y),min(SW,x+w_),min(SH,y+h_); a=A[Y0-y:Y1-y,X0-x:X1-x]; m=a[...,3]>127; s.c[Y0:Y1,X0:X1][m]=a[...,:3][m]; s.e[Y0:Y1,X0:X1][m]=em
    def txt(s,x,y,t,size,c,anchor='mm',ang=0,em=False,font='pixel'):
        ft=ImageFont.truetype(HERE+('/../../assets/font/pixel.ttf' if font=='pixel' else '/'+font+'.ttf'),size); im=Image.new('L',(SW,SH),0); d=ImageDraw.Draw(im); d.fontmode='1'; d.text((x,y),t,font=ft,fill=255,anchor=anchor); im=im.rotate(ang,Image.NEAREST,center=(x,y)) if ang else im; m=np.array(im)>0; s.c[m]=c; s.e[m]=em; return m
    def beam(s,x,y,x1,y1,w0,w1,c,a=.25):
        if a<=0: return
        d=np.array([x1-x,y1-y],float); L=np.hypot(*d); u=((s.X-x)*d[0]+(s.Y-y)*d[1])/L; v=np.abs(-(s.X-x)*d[1]+(s.Y-y)*d[0])/L; w=w0+(w1-w0)*u/L; m=(u>0)&(u<L)&(v<w); k=a*(1-u/L*.75)*np.clip(1.15-v/w,0,1); k=np.floor(k*14+BB+.5)/14; s.c[m]+=(np.array(c,float)[None]*np.clip(np.nan_to_num(k[m]),0,1)[:,None])
    def fog(s,y0,y1,c,a=.5,seed=3,sz=120):
        n=noise(SH,SW,sz,seed,4); t=np.clip(1-np.abs((s.Y-(y0+y1)/2)/((y1-y0)/2)),0,1); k=np.clip(a*t*(.7+n*.4),0,.9); k=np.floor(k*10+BB*.9+.5)/10; k=np.clip(k,0,1)[...,None]; q=~s.e; s.c[q]=(s.c*(1-k)+np.array(c,float)*k)[q]
    def light(s,x,y,c,r,dirn=None,half=.5,p=1.): s.L.append((x,y,c,r,dirn,half,p))
    def finish(s,name,grade='night',vig=.75,sepia=False,save_=True):
        o=np.zeros((SH,SW,3))+np.array(s.amb)
        for x,y,c,r,dr,half,p in s.L:
            dx,dy=s.X-x,(s.Y-y)*1.12; d=np.hypot(dx,dy); f=np.clip(1-d/r,0,1)**1.35*1.25
            if dr is not None: a=np.abs((np.arctan2(dy,dx)-dr+np.pi)%(2*np.pi)-np.pi); f=f*np.clip((half-a)/(half*.45),0,1)
            f=np.floor(f*11+BB*1.0+.5)/11; o+=np.clip(f,0,2)[...,None]*np.array(c)*p
        c=s.c/255*o
        if name!='dark': g=np.clip(.150/max(.02,lumf(c)[60:-25,40:-40].mean()),1.,1.75); c*=g
        c[s.e]=np.maximum(c[s.e],s.c[s.e]/255*1.05)
        L=lumf(c)[...,None]
        if grade=='night': c=L+(c-L)*1.10+np.clip(.16-L,0,1)*np.array([.02,.03,.10])
        if grade=='plague': c=L+(c-L)*.95; c=c*np.array([.98,1.05,.86])+np.clip(.22-L,0,1)*np.array([.01,.05,.03])
        if grade=='blood': c=L+(c-L)*1.08; c=c*np.array([1.06,.95,.93])+np.clip(.18-L,0,1)*np.array([.06,.01,.02])
        if sepia: L=lumf(c)[...,None]; c=(L*np.array([1.12,.95,.72]))*.55+c*np.array([1.08,.98,.82])*.45
        d=np.hypot((s.X-SW/2)/(SW*.62),(s.Y-SH/2)/(SH*.66)); c*=np.clip(1.18-d**2.2*vig,.12,1.03)[...,None]; c=np.clip(c,0,1)**.93; im=(np.round(c*30)/30*255).astype(np.uint8)
        if save_: Image.fromarray(im).save(os.path.join(HERE,'../../assets/story' if SW==720 else '../../assets/img',name+'.png'))
        return im
# ---------- người ----------
def P_(skin='skin',top='shirt',bot='pants',hair=None,beard=None,hat=None,mask=False,shoe='leather',w=1.,dress=False,coat=False,k=1): return dict(skin=skin,top=top,bot=bot,hair=hair,beard=beard,hat=hat,mask=mask,shoe=shoe,w=w,dress=dress,coat=coat,k=k)
OLD=P_(top='grey',bot='brown',hair='hairw',beard='hairw',w=.94,k=21); GRAN=P_(top='purple',bot='purple',hair='hairw',dress=True,w=.92,k=22); GUARD=P_(top='black',bot='black',hat='helm',mask=True,shoe='black',w=1.12,k=23); THUG=P_(top='leather',bot='black',hair='black',beard='black',coat=True,w=1.1,k=24); RICH=P_(top='white',bot='white',hair='yellow',w=1.,k=25); KID=P_(top='rust',bot='pants',hair='brown',w=.86,k=26); PRIS=P_(top='grey',bot='grey',hair='brown',beard='brown',w=.92,k=27); MAN=P_(top='olive',bot='brown',hair='black',w=1.,k=28); GIRL=P_(top='grey',bot='grey',hair='brown',dress=True,w=.8,k=29); GOLD=P_(top='black',bot='black',hair='black',w=1.05,k=30)
def head_(f,x,y,p,k,back=False):
    r=Q[p['skin']]; x,y=round(x),round(y); G=lambda *q:[(x+a,y+b) for a,b in q]; m=f.poly(G((-7,-4),(-5,-9),(3,-10),(7,-6),(7.4,1),(6.6,5),(4,9),(0,9.6),(-3,7.6),(-6,3)),r if not back else Q[p['hair'] or 'black'],'skin' if not back else 'cloth',k,grad=.3)
    if not back:
        f.shade(m&(f.X<x-3)&(f.Y>y+2),.78)
        if p['mask']: f.poly(G((-7,-1),(7.6,-1),(7,6),(3,10),(-3,9),(-6,4)),Q['black'],'cloth',k+1); f.poly(G((-4,-4),(8,-4),(8,0),(-4,0)),D,'flat',k+2); f.dots((255,70,50),G((1,-2),(2,-2),(6,-2),(5,-2)),True)
        else:
            for ex in(-2,3): f.dots(r[1],[(x+ex+i,y-3) for i in range(3)]); f.dots(Q['white'][4],[(x+ex,y-1),(x+ex+1,y-1)]); f.dots((26,20,24),[(x+ex+1,y-1),(x+ex+1,y-2),(x+ex,y-2)])
            f.dots(r[2],G((2,1),(2,3))); f.dots(r[6],G((3,1),(3,2),(-1,2))); f.dots(r[1],G((0,6),(1,6),(2,6),(3,6)))
        if p['beard']: f.poly(G((-5,3),(-3,4),(0,5),(6,4.6),(7,6),(6,10),(2,13),(-2,11),(-5,7)),Q[p['beard']],'cloth',k+5); f.dots(r[2],G((1,7),(2,7)))
    if p['hair']:
        H=Q[p['hair']]; f.poly(G((-8,2),(-8.6,-6),(-5,-11.6),(1,-12.8),(6,-11),(8,-7),(7,-5),(-1,-6),(-4,-3),(-5,3)),H,'cloth',k+3)
        if p['dress']: blob(f,[(x-8,y-6,4.6,5)],H,'cloth',k+4)
        if p['k']==25: f.poly(G((-8,-6),(-9,8),(-6,12),(-4,2)),H,'cloth',k+6)
    if p['hat']=='helm': f.poly(G((-9,-3),(-8.6,-9),(-4,-13.4),(3,-13.4),(8,-9.4),(9,-3)),Q['black'],'flat',k+3,flat=.1); f.dots(Q['black'][5],G((-1,-12),(0,-12),(1,-12)))
def man(who,pose='stand',ph=0.,A1=None,A2=None,lean=2.,gun=None,look=0.,back=False,hdy=0):
    """who: tên nhân vật hoặc mô tả. A1 tay gần, A2 tay xa: ((khuỷu),(bàn tay)) tính từ vai"""
    hero=isinstance(who,str); p=None if hero else who; f=F(150,136,SEED[who] if hero else p['k']); gy=124; X0=70; w=WD[who] if hero else p['w']; T_,B_,r=(cols(who)[:3]) if hero else (Q[p['top']],Q[p['bot']],Q[p['skin']]); hipy={'stand':43.2,'walk':42.4,'sit':25,'kneel':23,'crouch':27}[pose]; hip=np.array([X0,gy-hipy]); shd=hip+np.array([lean,-31.]); hd=shd+np.array([3.+lean*.2,-14.+hdy]); shoe=Q['leather'] if (hero and who in('renna','bucker')) else Q['black'] if hero else Q[p['shoe']]
    if pose=='stand': LG=[((1,20.5),(-4,39.2)),((6,20.5),(6,39.2))]
    elif pose=='walk': q=legs_pose(ph,13,7,gy); LG=[]; [LG.append((tuple(ik(hip+np.array([o,0]),np.array([hip[0]+o+a,gy-4+b]),21,20.4,1)[0]-hip),(o+a,hipy-4+b))) for o,(a,b,_) in((-3,q[0]),(4,q[1]))]
    elif pose=='sit': LG=[((18,1.),(19,20.6)),((21,0.),(24,20.6))]
    elif pose=='kneel': LG=[((3,17),(-17,18.6)),((19,-1),(20,18.6))]
    else: LG=[((17,2),(6,22.6)),((21,1),(12,22.6))]
    if hero: globals()['back'](f,who,shd) if pose!='sit' or who!='bucker' else None
    A1=A1 or {'stand':((-2,15),(2,29)),'walk':((-2+6*math.sin(ph),14),(4+12*math.sin(ph),27)),'sit':((3,15),(17,21)),'kneel':((3,15),(14,24)),'crouch':((6,14),(18,20))}[pose]; A2=A2 or {'stand':((3,15),(6,29)),'walk':((2-6*math.sin(ph),14),(8-12*math.sin(ph),27)),'sit':((6,15),(20,20)),'kneel':((8,14),(20,22)),'crouch':((8,14),(20,18))}[pose]
    at=T_ if who!='bucker' else r; atx='cloth' if who!='bucker' else 'skin'; hc=(Q['black'] if hero and who!='bucker' else r) if not(p and p['mask']) else Q['black']
    def arm_(sd,A,k,mu): b=shd+np.array([sd,3.5]); f.off(*b); f.limb([b,b+A[0],b+A[1]],[5.4*w,4.5*w,3.3],at,atx,k,mul=mu); e=b+np.array(A[1]); d=np.array(A[1],float)-A[0]; d/=max(1,np.hypot(*d)); f.limb([e,e+d*4],[3.1,2.7],hc,'skin',k+1,mul=mu); who=='bucker' and f.limb([b,b*.5+(b+A[0])*.5],[6.*w,5.6*w],T_,'cloth',k+2,mul=mu)
    arm_(8.5*w,A2,20,.72)
    for i in(1,0):
        kn,an=[hip+np.array(v,float) for v in LG[i]]; h0=hip+np.array([4.2 if i else -3.6,0]); mu=.74 if i else 1.
        if hero: leg(f,who,h0,kn,an,0. if not(pose=='kneel' and i==0) else 1.3,i,mu)
        else: f.limb([h0,kn,an+np.array([0,-2])],[7.*w,5.8*w,4.7*w],B_,'cloth',30+i,mul=mu); foot(f,an[0],an[1]+.6,shoe,'shoe',34+i,0. if not(pose=='kneel' and i==0) else 1.3,mu)
    f.off(*shd); f.limb([shd+np.array([1,0]),hd+np.array([0,6])],[4.4*min(w,1)]*2,r,'skin',40,flat=-.3)
    if hero: torso(f,who,hip[0],hip[1],shd)
    else:
        S_=12.*w; V=9.6*w; X,Y=hip; Ux,Uy=shd; m=f.poly([(X-V,Y+3),(X-V+1,Y-10),(Ux-S_,Uy+8),(Ux-S_+2,Uy+1),(Ux-5,Uy-3),(Ux+6,Uy-3),(Ux+S_-3,Uy+1),(Ux+S_-1,Uy+8),(X+V-1,Y-10),(X+V,Y+3)],T_,'cloth',42); [f.line((Ux+a,Uy+b),(X+c,Y+d),T_[1],m) for a,b,c,d in((-7,16,-3,-6),(7,18,4,-4))]
        if p['dress'] and pose in('stand','walk'): f.poly([(X-V,Y-4),(X+V,Y-4),(X+V+6,gy-8),(X-V-6,gy-8)],B_,'cloth',43,hem=2)
        if p['coat']: f.poly([(X-V-1,Y-4),(X+V+1,Y-4),(X+V+3,Y+17),(X-V-3,Y+17)],T_,'cloth',44); f.line((Ux+3,Uy),(X+3,Y+16),T_[1])
        if p['k']==25: f.poly([(Ux-3,Uy-3),(Ux+6,Uy-3),(Ux+2,Uy+9)],Q['navy'],'cloth',45); f.dots(Q['gold'][5],[(Ux+7,Uy+1),(Ux+8,Uy+1),(Ux+7,Uy+2)],True)
        if p['mask']: f.poly([(Ux-9*w,Uy+4),(Ux+10*w,Uy+4),(Ux+9*w,Uy+24),(Ux-9*w,Uy+24)],Q['black'],'cloth',46,flat=.25); [f.box if 0 else f.poly([(Ux+a,Uy+13),(Ux+a+5,Uy+13),(Ux+a+5,Uy+21),(Ux+a,Uy+21)],Q['black'],'cloth',47,flat=.5) for a in(-7,0)]; f.poly([(X-V,Y-2),(X+V,Y-2),(X+V,Y+2),(X-V,Y+2)],Q['steel'],'flat',48,flat=-.3)
    f.off(*hd); hhead(f,hd[0],hd[1],who) if hero and not back else head_(f,hd[0],hd[1],p or dict(skin='skin',hair={'fort':'white','kenza':'black','bucker':'brown','renna':'moss'}[who],beard=None,hat=None,mask=False,dress=False,k=1),50,back)
    if gun: g=gspr(gun); o=F(150,136,1); x0,y0=int(shd[0]-4),int(shd[1]+8); h_,w_=g.a.shape; w_=min(w_,150-x0); G=g.a[:h_,:w_]; f.c[y0:y0+h_,x0:x0+w_][G]=g.c[:h_,:w_][G]; f.a[y0:y0+h_,x0:x0+w_]|=G; A1=((2,16),(14,14))
    arm_(-10*w,A1,60,1.); return f.done()
def lie(who): return down(who,0)
FACE=None
def tvface(mood):
    global FACE
    if FACE is None: FACE=Image.open(HD+'/faces.png').convert('RGB')
    return FACE.crop((mood*204,816,mood*204+204,1020))
def tv(s,x,y,w,h,mood=None,k=2.2):
    """màn hình treo tường. mood None là tắt"""
    s.box(x-9,y-9,x+w+9,y+h+9,Q['steel'],3,6,flat=-.2,rust=1.); s.box(x-3,y-3,x+w+3,y+h+3,D,4,flat=-.5)
    if mood is None: m=(s.X>=x)&(s.X<x+w)&(s.Y>=y)&(s.Y<y+h); s.c[m]=(10,12,17); q=m&(np.abs((s.X-x)-(s.Y-y)*1.2-w*.3)<9); s.c[q]=(18,22,30); return
    f=np.array(tvface(mood).resize((h,h),Image.LANCZOS)).astype(float); wall=np.zeros((h,w,3)); xs=np.arange(w); f_=np.sin(xs*.2+np.sin(xs*.05)*2); wall[:]=col(Q['red'],2.2+f_*1.4)[None]*.85; x0=(w-h)//2; wall[:,x0:x0+h]=f; wall[::3]*=.78; wall*=np.random.default_rng(3).normal(1,.05,(h,w,1)); s.c[y:y+h,x:x+w]=np.clip(wall*1.12,0,255); s.e[y:y+h,x:x+w]=True; s.light(x+w/2,y+h/2,(1.1,.28,.26),w*k)

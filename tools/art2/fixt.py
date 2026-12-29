"""Đồ dùng được trong tầng, máy phát điện, thuyền, ổ, đồ nhặt, biểu tượng"""
from kit import *
G5=np.array([hx('1e3008')]+PG+[hx('ffffec')],float); E5=np.array([EM[0]]+EM+[hx('ffffff')],float); CY=np.array([hx('04202c'),hx('0a4258'),hx('167890'),hx('38b4c8'),hx('86e6ec'),hx('d4fcfa'),hx('ffffff')],float); GN=np.array([hx('062014'),hx('0e4028'),hx('1c7a48'),hx('3cbc72'),hx('86f0a8'),hx('d4ffe0'),hx('ffffff')],float); RD=np.array([hx('200406'),hx('4c0a0c'),hx('901414'),hx('d43020'),hx('ff7048'),hx('ffc4a0'),hx('ffffff')],float); AM=np.array([hx('2a1404'),hx('5e3008'),hx('a8620c'),hx('eaa420'),hx('ffd860'),hx('fff4b8'),hx('ffffff')],float)
S,D,U,L_,W=Q['steel'],Q['black'],Q['rust'],Q['leather'],Q['white']; OL=Q['olive']
class O(F):
    def box(s,x0,y0,x1,y1,r,k=0,top=0,flat=0.,tex='flat',rust=0.):
        if top: s.poly([(x0,y0-top),(x1,y0-top),(x1,y0),(x0,y0)],r,tex,k+90,flat=flat+.32,grad=.1)
        m=s.poly([(x0,y0),(x1,y0),(x1,y1),(x0,y1)],r,tex,k,flat=flat,grad=.5); q=m&(s.Y<y0+1); s.c[q]=r[5]
        if rust: patch(s,m,rust,U if r is not U else S,k+3,9,.2)
        return m
    def led(s,x,y,r,w=3,h=3,on=True): q=(s.X>=x)&(s.X<x+w)&(s.Y>=y)&(s.Y<y+h); s.c[q]=r[4 if on else 1]; s.a|=q; s.e[q]=on; o=(s.X>=x-1)&(s.X<x+w+1)&(s.Y>=y-1)&(s.Y<y+h+1)&~q; s.c[o]=(6,6,9); s.a|=o; on and s.dots(r[6],[(x+w//3,y+h//3)],True)
    def screen(s,x0,y0,x1,y1,r,rows=4,seed=1,on=True):
        s.box(x0-2,y0-2,x1+2,y1+2,D,7); q=(s.X>=x0)&(s.X<x1)&(s.Y>=y0)&(s.Y<y1); s.c[q]=r[0]; rd=random.Random(seed)
        if on:
            s.e|=q; h=(y1-y0)/rows
            for i in range(rows): L=rd.uniform(.3,.9)*(x1-x0-4); t=(s.X>=x0+2)&(s.X<x0+2+L)&(np.abs(s.Y-(y0+h*(i+.5)))<1); s.c[t]=r[4 if i%2 else 3]
            t=q&(s.Y.astype(int)%3==0); s.c[t]*=.72
    def bolts(s,P,r=S): [s.dots(r[6],[(x,y)]) or s.dots(r[1],[(x+1,y+1),(x+1,y),(x,y+1)]) for x,y in P]
    def haz(s,x0,x1,y,h=6): q=(s.X>=x0)&(s.X<x1)&(s.Y>=y)&(s.Y<y+h); t=((s.X+s.Y)//5)%2==0; s.c[q&t]=(196,144,40); s.c[q&~t]=(20,18,22); s.a|=q
    def wheel(s,cx,cy,R_,r,k=0):
        P=[(cx+math.cos(a)*R_,cy+math.sin(a)*R_) for a in np.linspace(0,6.283,25)]; s.limb([(cx-R_,cy),(cx+R_,cy)],[2,2],r,'flat',k); s.limb([(cx,cy-R_),(cx,cy+R_)],[2,2],r,'flat',k+1); s.limb([(cx-R_*.7,cy-R_*.7),(cx+R_*.7,cy+R_*.7)],[1.6,1.6],r,'flat',k+2); s.limb(P,[3.2]*25,r,'flat',k+3); blob(s,[(cx,cy,5,5)],S,'flat',k+4)
def new(k,w=144,h=252): return O(w,h,400+k)
def fx1(i):
    f=new(i); X=72; g=246
    if i in(0,1):  # cầu dao
        on=i==1; f.box(X-6,g-26,X+6,g,D,1); f.box(X-20,g-92,X+20,g-20,S,2,6,rust=1.1); f.box(X-14,g-86,X+14,g-34,D,3); [f.box(X-9+j*13,g-80,X-4+j*13,g-68,U,4+j) for j in(0,1)]; y=g-46 if not on else g-78; f.limb([(X,g-60),(X,y)],[2.6,2.6],S,'flat',6); f.limb([(X-10,y),(X+10,y)],[4.2,4.2],Q['red'] if not on else GN,'flat',7); f.led(X-17,g-30,RD if not on else GN,5,5); f.led(X+12,g-30,GN,5,5,on); f.haz(X-20,X+20,g-26,5); f.limb([(X+16,g-22),(X+26,g-10),(X+22,g)],[2,2,2],D,'flat',9)
    if i in(2,3):  # cột điện
        f.box(X-13,g-12,X+13,g,S,1,5,rust=1.)
        if i==2:
            f.limb([(X,g-6),(X,g-236)],[6.4,5],L_,'cloth',2); [f.limb([(X-w,y),(X+w,y)],[3.4,3.4],L_,'cloth',3+j) for j,(w,y) in enumerate(((36,g-206),(24,g-182)))]; [ (f.limb([(X+x,y-5),(X+x,y-15)],[3,2.4],W,'flat',9), f.led(X+x-1,y-18,CY,3,3)) for x,y in((-32,g-206),(-18,g-206),(18,g-206),(32,g-206),(-20,g-182),(20,g-182))]; f.box(X-12,g-152,X+12,g-116,S,14,4,rust=1.); f.led(X-6,g-146,CY,12,7); f.bolts([(X-10,g-122),(X+8,g-122)]); [f.box(X-9,y,X+9,y+7,S,15) for y in(g-100,g-60)]; f.haz(X-8,X+8,g-90,9); tent(f,[(X+10,g-130),(X+26,g-90),(X+14,g-40),(X+16,g-6)],2,2,D,16,tex='flat')
        else:
            f.limb([(X,g-6),(X+2,g-92),(X-6,g-120)],[6.4,5.6,3],L_,'cloth',2); [spike(f,X-8+j*5,g-112,-1.9+j*.25,16-j*2,2.6,L_,j) for j in range(4)]; f.limb([(X-52,g-6),(X-6,g-16)],[5,4],L_,'cloth',3); f.limb([(X+18,g-4),(X+54,g-20)],[4,3.4],L_,'cloth',4); tent(f,[(X-4,g-100),(X+30,g-90),(X+22,g-30),(X+44,g-4)],2,2,D,5,tex='flat'); embers(f,f.a&(f.Y<g-90),6,.12,6)
    if i in(4,5):  # hộp điện
        on=i==5; f.box(X-34,g-108,X+34,g-4,Q['moss'],1,8,rust=1.1); f.box(X-34,g-4,X+34,g,D,2); f.screen(X-24,g-98,X+24,g-70,GN if on else RD,4,3,on); [f.led(X-22+j*12,g-58,AM if on else RD,7,6,on or j==0) for j in range(4)]; f.poly([(X-2,g-46),(X+8,g-46),(X+2,g-34),(X+10,g-34),(X-6,g-14),(X-1,g-28),(X-9,g-28)],Q['yellow'],'flat',4); f.e|=on&(f.Y>g-47)&(f.Y<g-13)&(np.abs(f.X-X)<10)&(f.c[...,2]<130)&(f.c[...,0]>180); f.haz(X-34,X+34,g-10,5); f.wound(X+22,g-40,8,8,5,f.a); f.drip(X+16,g-38,24,9,f.a,2)
    if i==6:  # cần gạt cần cẩu
        f.box(X-24,g-36,X+24,g,S,1,10,rust=1.1); f.haz(X-24,X+24,g-14,7); f.box(X-9,g-46,X+9,g-37,D,2); f.limb([(X,g-42),(X+13,g-92)],[3.4,3],S,'flat',3); blob(f,[(X+14,g-96,8,8)],Q['red'],'flat',4); f.dots((255,220,200),[(X+11,g-100),(X+12,g-100),(X+11,g-99)]); f.led(X-20,g-30,AM,6,5)
    if i==7:  # bàn chế tạo
        f.box(X-66,g-46,X+66,g-36,L_,1,20,tex='cloth'); [f.box(x,g-36,x+9,g,L_,2,tex='cloth') for x in(X-62,X+53)]; f.box(X-52,g-14,X+52,g-8,L_,3,tex='cloth'); f.box(X-46,g-30,X-20,g-9,OL,4,4); f.box(X-14,g-28,X+18,g-9,D,5,4); f.box(X-58,g-80,X-30,g-60,W,6,5); f.box(X-46,g-77,X-42,g-63,Q['red'],7); f.box(X-51,g-72,X-37,g-68,Q['red'],7); [f.limb([(X-18+j*9,g-62),(X-18+j*9,g-80-j%2*6)],[3.4,3.],[GN,OL,AM][j],'flat',8+j) for j in range(3)]; f.limb([(X+16,g-58),(X+44,g-66)],[3,3],S,'flat',12); f.box(X+38,g-74,X+50,g-58,S,13); f.limb([(X+54,g-60),(X+56,g-96),(X+38,g-106)],[2,2,2],S,'flat',14); f.poly([(X+28,g-104),(X+46,g-110),(X+44,g-98),(X+30,g-94)],Q['red'],'flat',15); f.led(X+32,g-96,AM,9,4); f.wound(X-8,g-54,12,4,16,f.a)
    if i==8:  # bàn nâng cấp
        f.box(X-66,g-44,X+66,g-34,S,1,20,rust=1.1); [f.box(x,g-34,x+8,g,S,2) for x in(X-62,X+54)]; f.box(X-50,g-34,X+6,g-6,S,3,rust=1.2); [f.box(X-46,y,X+2,y+9,D,4+y) for y in(g-30,g-18)]; f.screen(X-48,g-112,X+14,g-66,CY,6,4); f.box(X-24,g-64,X-10,g-58,D,8); f.box(X-46,g-58,X+10,g-50,D,9); [f.dots(S[5],[(X-42+j*5,g-55),(X-41+j*5,g-55)]) for j in range(10)]; f.box(X+24,g-92,X+60,g-58,OL,10,5,rust=1.); f.screen(X+30,g-86,X+44,g-72,GN,3,6); f.led(X+50,g-86,RD,5,5); f.led(X+50,g-76,AM,5,5); f.limb([(X+30,g-96),(X+26,g-124)],[1.4,1],S,'flat',11); f.led(X+25,g-126,RD,3,3)
    if i==9:  # bàn ráp máy
        f.box(X-66,g-52,X+66,g,S,1,20,rust=1.0); f.box(X-60,g-44,X-10,g-8,D,2); [f.box(X-56,y,X-14,y+8,S,3+y) for y in(g-40,g-28,g-16)]; f.haz(X-4,X+62,g-18,8); f.box(X-50,g-108,X-4,g-66,S,5,6,rust=1.); f.screen(X-42,g-100,X-14,g-78,CY,4,8); f.box(X+14,g-86,X+52,g-68,OL,6,4); f.limb([(X+46,g-70),(X+50,g-116),(X+28,g-128),(X+20,g-104)],[4,3.6,3.2,2.4],Q['yellow'],'flat',7); blob(f,[(X+50,g-116,6,6),(X+28,g-128,5,5)],S,'flat',8); f.led(X+18,g-104,AM,4,5); f.led(X+58,g-60,GN,5,5)
    if i==10:  # nút bấm
        f.box(X-12,g-46,X+12,g,S,1,rust=1.1); f.box(X-16,g-8,X+16,g,D,2); f.box(X-26,g-76,X+26,g-46,Q['yellow'],3,10); f.haz(X-26,X+26,g-54,8); blob(f,[(X,g-82,16,9)],RD,'flat',4,flat=.1); f.e|=(((f.X-X)/16)**2+((f.Y-g+82)/9)**2<1)
    if i==11:  # màn hình mã
        f.box(X-9,g-52,X+9,g,S,1,rust=1.1); f.box(X-22,g-8,X+22,g,D,2,4); f.box(X-42,g-112,X+42,g-52,S,3,8,rust=1.1); f.screen(X-34,g-104,X+34,g-62,GN,3,5); [f.box(X-26+j*15,g-92,X-16+j*15,g-74,GN,9+j) for j in range(4)]; f.e|=(np.abs(f.Y-g+83)<9)&(np.abs(f.X-X)<34)
    if i==12:  # bàn phím số
        f.box(X-6,g-24,X+6,g,D,1); f.box(X-26,g-92,X+26,g-22,S,2,6,rust=1.1); f.screen(X-18,g-86,X+18,g-74,AM,1,3); [f.box(X-17+a*13,g-66+b*11,X-8+a*13,g-58+b*11,W,4+a+b*3,flat=-.1) for a in range(3) for b in range(4)]; f.led(X+18,g-30,RD,4,4)
    if i in(13,14):  # trạm điện
        on=i==14; f.box(X-40,g-130,X+40,g,S,1,12,rust=1.05); [ (f.limb([(X+x,g-142),(X+x,g-166)],[4,3],W,'flat',2), [f.limb([(X+x-6,y),(X+x+6,y)],[2.6,2.6],W,'flat',3) for y in(g-148,g-156)], f.led(X+x-2,g-172,CY,4,4,on)) for x in(-26,26)]; f.box(X-32,g-120,X+32,g-86,D,4); [f.box(X-28+j*15,g-116,X-19+j*15,g-90,[RD,CY,AM,GN][j],5+j,flat=0 if on else -.7) for j in range(4)]; f.e|=on&(np.abs(f.Y-g+103)<13)&(np.abs(f.X-X)<32)&(f.c.max(-1)>120); f.box(X-32,g-76,X+32,g-26,D,10); f.poly([(X+4,g-74),(X+16,g-74),(X+4,g-54),(X+16,g-54),(X-12,g-28),(X-3,g-48),(X-14,g-48)],AM if on else S,'flat',11,flat=.2 if on else -.6); f.e|=on&(f.Y>g-75)&(f.Y<g-27)&(np.abs(f.X-X)<17)&(f.c[...,0]>190); f.led(X+30,g-20,GN if on else RD,6,6); f.haz(X-40,X+40,g-8,6)
    if i in(15,16):  # lồng
        f.box(X-46,g-108,X+46,g-100,S,1,8,rust=1.); f.box(X-46,g-8,X+46,g,S,2); [f.box(x,g-100,x+7,g-8,S,3,rust=1.) for x in(X-46,X+39)]
        if i==15: q=(np.abs(f.X-X)<39)&(f.Y>g-100)&(f.Y<g-8); f.c[q]=(10,14,20); f.a|=q; blob(f,[(X,g-34,18,16)],CY,'flat',4); f.e|=(np.hypot((f.X-X)/18,(f.Y-g+34)/16)<1); [f.limb([(X-34+j*11,g-100),(X-34+j*11,g-8)],[2.2,2.2],S,'flat',5+j) for j in range(7)]; f.limb([(X-39,g-56),(X+39,g-56)],[2.6,2.6],S,'flat',13); f.box(X-9,g-66,X+9,g-46,Q['yellow'],14); f.led(X-3,g-60,RD,6,5)
        else: [f.limb([(X+46,y),(X+66,y+6)],[2.2,2.2],S,'flat',4) for y in(g-94,g-56,g-16)]; f.limb([(X+66,g-90),(X+66,g-8)],[2.4,2.4],S,'flat',5)
    if i in(17,18):  # cần giữ
        f.box(X-22,g-34,X+22,g,S,1,8,rust=1.1); f.haz(X-22,X+22,g-12,6); f.box(X-8,g-44,X+8,g-35,D,2); a=(X,g-104) if i==17 else (X+36,g-72); f.limb([(X,g-40),a],[3.4,2.8],S,'flat',3); r=CY if i==17 else GN; blob(f,[(a[0],a[1],8,9)],r,'flat',4); f.e|=np.hypot(f.X-a[0],(f.Y-a[1]))<7; f.led(X-17,g-28,r,6,5)
    if i in(19,20):  # van
        r=Q['red'] if i==19 else RD; f.limb([(X,g-4),(X,g-80)],[8,8],S,'flat',1); [f.box(X-14,y,X+14,y+8,U,2+y) for y in(g-10,g-44)]; f.limb([(X-30,g-20),(X,g-20)],[6,6],S,'flat',3); f.wheel(X,g-100,26,r,4)
        if i==20: q=np.abs(np.hypot(f.X-X,f.Y-g+100)-26)<3; f.e|=q; f.led(X-3,g-60,RD,7,6); embers(f,f.a&(f.Y>g-76)&(f.Y<g-40),8,.1,6)
    return f.done()
def fx2(i):
    f=new(40+i); X=72; g=246; M=Q['moss']
    if i in(0,1,2):  # tủ bình lọc
        f.box(X-36,g-112,X+36,g-4,S,1,10,rust=.9); f.box(X-36,g-4,X+36,g,D,2); f.limb([(X-42,g-100),(X-42,g-6)],[4,4],U,'flat',3)
        if i==0: f.box(X-30,g-104,X-1,g-10,S,4,rust=1.2); f.box(X+1,g-104,X+30,g-10,S,5,rust=1.2); [f.box(X+x,g-70,X+x+4,g-48,D,6) for x in(-8,4)]; f.led(X-22,g-98,GN,14,6); f.poly([(X+16,g-98),(X+25,g-82),(X+7,g-82)],Q['yellow'],'flat',7)
        else:
            f.box(X-28,g-102,X+28,g-12,D,4,flat=-.4); [f.box(X-28,y,X+28,y+4,S,5+y) for y in(g-72,g-40)]; f.poly([(X-36,g-104),(X-58,g-96),(X-58,g-4),(X-36,g-10)],S,'flat',8,mul=.8)
            if i==1: f.box(X-11,g-66,X+11,g-41,CY,9,5); f.e|=(np.abs(f.X-X)<11)&(f.Y>g-70)&(f.Y<g-41); f.box(X-13,g-72,X+13,g-67,S,10); f.led(X+16,g-98,RD,9,6)
        weeds(f,f.a,14,4)
    if i in(3,4): r=Q['yellow'] if i==3 else GN; f.box(X-14,g-46,X+14,g,S,1,6,rust=1.); f.wheel(X,g-66,22,r,2); f.limb([(X+16,g-82),(X+30,g-90)],[3,4],D,'flat',7); f.led(X-4,g-30,AM if i==3 else GN,8,6)
    if i in(5,6):  # máy lọc khí
        on=i==6; f.box(X-52,g-128,X+52,g,S,1,14,rust=1.); [f.limb([(X+x,g-140),(X+x,g-176)],[9,9],S,'flat',2) for x in(-26,26)]; [f.box(X+x-12,g-182,X+x+12,g-174,U,3) for x in(-26,26)]; f.box(X-34,g-118,X+34,g-64,D,4); q=np.hypot(f.X-X-22,f.Y-g+36)<16; f.paint(q,-(f.X-X-22)*.03-(f.Y-g+36)*.03,D,'flat',5); [f.line((X+22,g-36),(X+22+math.cos(a)*13,g-36+math.sin(a)*13),(GN[4] if on else S[3])) for a in np.linspace(0,6.28,7)[:-1]]; on and f.led(X+19,g-39,GN,7,7); f.screen(X-42,g-52,X-6,g-26,GN if on else RD,3,2); [f.led(X-42+j*10,g-18,GN if on else RD,6,5,on or j<1) for j in range(4)]; weeds(f,f.a,16,5)
    if i in(7,8): r=Q['yellow'] if i==7 else S; f.box(X-9,g-52,X+9,g,S,1,rust=1.); f.box(X-20,g-10,X+20,g,D,2,4); f.wheel(X,g-78,32,r,3); i==7 and f.led(X-4,g-82,AM,8,8); weeds(f,f.a,10,3)
    if i in(9,10,11):  # trụ điện lọc khí
        f.box(X-22,g-18,X+22,g,M,1,8,rust=1.); f.limb([(X,g-14),(X,g-190)],[10,7],S,'flat',2); [f.limb([(X-13,y),(X+13,y)],[3.4,3.4],W,'flat',3+j) for j,y in enumerate(range(g-176,g-70,16))]; f.box(X-24,g-96,X+24,g-50,M,20,6,rust=1.); r=[AM,GN,RD][i-9]
        if i<11: f.screen(X-17,g-88,X+17,g-72,r,2,4); [f.led(X-16+j*12,g-64,r,8,6) for j in range(3)]; blob(f,[(X,g-206,13,16)],r,'flat',21); f.e|=(((f.X-X)/13)**2+((f.Y-g+206)/16)**2<1); f.box(X-14,g-196,X+14,g-188,D,22)
        else: f.box(X-17,g-88,X+17,g-60,D,21,flat=-.5); [f.line((X-12+j*8,g-88),(X-8+j*7,g-66),RD[3]) for j in range(4)]; blob(f,[(X,g-202,12,12)],D,'flat',22); [spike(f,X-8+j*8,g-208,-1.8+j*.3,12,3,D,j) for j in range(3)]; tent(f,[(X+10,g-90),(X+44,g-90),(X+30,g-30),(X+40,g-4)],2.2,2.2,D,23,tex='flat')
        weeds(f,f.a,14,6)
    return f.done()
def genr(i):
    f=O(150,180,460+i); X=75; g=174; f.box(X-62,g-14,X+62,g,D,1); [f.box(x,g-8,x+20,g+2,D,2) for x in(X-58,X+38)]; f.box(X-60,g-98,X+60,g-14,S,3,16,rust=1.0); f.box(X-36,g-146,X+36,g-112,S,4,10,rust=1.); r=[S,CY,RD][i]; f.screen(X-22,g-140,X+22,g-120,r if i else CY,3,3,i>0); f.box(X-52,g-90,X-6,g-50,D,5); [f.box(X-50,y,X-8,y+4,S,6+y) for y in range(g-88,g-52,8)]; f.box(X+4,g-90,X+52,g-50,D,7); f.screen(X+8,g-86,X+34,g-68,GN if i<2 else RD,3,7,i>0); [f.led(X+39,g-86+j*10,[RD,AM,GN][j],7,6,(i==1) or (i==2 and j==0)) for j in range(3)]; f.haz(X-60,X+60,g-34,12); [f.limb([(X+sd*44,g-114),(X+sd*44,g-150)],[7,7],U,'flat',11) for sd in(-1,1)]; [f.box(X+sd*44-10,g-156,X+sd*44+10,g-148,S,12) for sd in(-1,1)]; f.bolts([(X-56,g-94),(X+54,g-94),(X-56,g-42),(X+54,g-42)])
    q=np.hypot(f.X-X,f.Y-g+60)<0
    if i==1: [f.line((X-50+j*2,g-46),(X-50+j*2,g-40),CY[4]) for j in range(0,50,3)]; f.e[(f.Y>g-47)&(f.Y<g-39)&(f.X<X)&(f.c[...,2]>200)]=True
    if i==2: patch(f,f.a,.9,D,13,14,-.8); embers(f,f.a,14,.05,12); f.wound(X+20,g-120,14,10,15,f.a); [spike(f,X-20+j*12,g-100,-1.5+j*.2,16,4,S,j) for j in range(3)]
    return f.done()
def boat(i):
    """sà lan chở máy bơm: đủ chỗ cho bốn người, vòi hút cuộn ở mũi"""
    W,H=384,264; f=O(W,H,470+i); X,Y=192,150; r=L_ if i<2 else D; el=lambda a,b,dy=0:((f.X-X)/a)**2+((f.Y-Y-dy)/b)**2
    f.paint(el(184,94,8)<1,-(f.Y-Y)*.006-.25,D,'flat',1); f.paint(el(182,90)<1,-(f.Y-Y)*.006+.15,S if i<2 else D,'flat',2); patch(f,f.a,.9,U,3,12,.1); q=el(168,78,-4)<1; f.paint(q,np.full(q.shape,-.35),r,'cloth',4)
    for j in range(-7,8): f.line((X-168,Y-4+j*11),(X+168,Y-4+j*11),r[1],q)
    rd=random.Random(4); [f.line((x:=rd.randint(30,350),Y+rd.randint(-7,6)*11+1),(x,Y+rd.randint(-7,6)*11),r[1],q) for _ in range(20)]
    for a in np.linspace(0,6.283,26,False): x,y=X+math.cos(a)*175,Y+math.sin(a)*84; f.box(x-2,y-11,x+2,y,S if i<2 else D,5)      # lan can thấp
    for sd in(-1,1): P=[(X+math.cos(a)*175,Y+math.sin(a)*84-10) for a in np.linspace(.25 if sd>0 else math.pi+.25,(math.pi if sd>0 else 2*math.pi)-.25,20)]; [f.line(p,q_,Q['yellow'][3]) for p,q_ in zip(P,P[1:])]
    f.haz(X-150,X-116,Y+30,8); f.haz(X+116,X+150,Y+30,8)
    f.box(X-34,Y-58,X+34,Y+10,S if i<2 else D,8,14,rust=.8); f.box(X-46,Y-14,X-34,Y+8,U,9,4); f.box(X+34,Y-14,X+46,Y+8,U,10,4); f.screen(X-24,Y-52,X+4,Y-30,CY,3,3,i<2); f.wheel(X+18,Y-22,12,Q['red'],9); [f.led(X-22+k*9,Y-22,(GN,AM,RD)[k],5,5,i<2) for k in range(3)]; f.limb([(X+22,Y-60),(X+22,Y-112)],[2.6,2.2],S,'flat',14); f.box(X+10,Y-122,X+40,Y-110,Q['yellow'],15); i<2 and f.led(X+22,Y-119,AM,20,6)
    for k in range(4): q=np.abs(np.hypot((f.X-X-112)/1.5,f.Y-Y-6)-(20-k*4.6))<1.9; f.paint(q,-(f.X-X-112)*.01-(f.Y-Y-6)*.03,OL,'flat',20+k)     # vòi hút cuộn tròn
    f.limb([(X+46,Y-3),(X+66,Y-10),(X+82,Y+2)],[4,4,4],OL,'flat',26); f.box(X-126,Y-26,X-104,Y+2,Q['red'],16,5); f.box(X-102,Y-18,X-84,Y+4,OL,17,5); f.poly([(X-140,Y+10),(X-112,Y+2),(X-104,Y+16),(X-130,Y+24)],OL,'cloth',18); weeds(f,f.a&(f.Y>Y+60),30,3)
    if i>=1: [ (f.paint(((f.X-X-a)/w)**2+((f.Y-Y-b)/h)**2+f.noise(5,5,20)*.12<1,np.full((f.h,f.w),-.7),D,'flat',21), f.line((X+a-w,Y+b-3),(X+a+w,Y+b+4),r[4])) for a,b,w,h in((-130,36,20,11),(134,-34,18,9),(10,54,24,10),(-60,-50,15,8))]
    return f.done()
def eyeprop(i):
    f=O(72,84,515); X=36; g=78; [tent(f,[(X+a*.4,g-18),(X+a,g-14),(X+a*1.7,g-1)],4,1.4,Q['raw'],j) for j,a in enumerate((-16,-6,8,17))]; f.limb([(X,g-6),(X-2,g-24),(X+1,g-36)],[7,5.4,6],Q['flesh'],'skin',3); m=blob(f,[(X+1,g-46,17,16)],Q['slime'],'skin',5); eye(f,X+2,g-46,12.5-i*1.5,(.25-i*.5,.2),(196,220,60)); veins(f,m,8,BL[2],2,14); [boil(f,X+a,g+b,q,G5,True) for a,b,q in((-13,-36,3.2),(15,-34,2.6))]; return f.done()
def nestf(i):
    f=O(216,180,480+i); X=108; g=168
    if i==2: m=blob(f,[(X,g-12,84,20),(X-20,g-26,44,18),(X+34,g-24,36,15)],Q['coal'],'skin',1); embers(f,m,3,.10,9); [spike(f,X-40+j*20,g-34,-1.8+j*.12,20+j%2*10,4,Q['bone'],j) for j in range(5)]; return f.done()
    r=Q['flesh'] if i==0 else Q['burn']; [tent(f,[(X+sd*50,g-24),(X+sd*80,g-46),(X+sd*88,g-10),(X+sd*104,g-4)],9,2.4,Q['raw'],20+sd,suck=True) for sd in(-1,1)]; [tent(f,[(X+a,g-80),(X+a*1.6,g-120),(X+a*1.2+8,g-146),(X+a*2.1,g-156)],6,1.6,Q['raw'],24+j) for j,a in enumerate((-34,-8,20,40))]
    m=blob(f,[(X,g-34,74,42),(X-34,g-52,42,40),(X+34,g-50,44,42),(X,g-78,42,38),(X-54,g-22,36,24),(X+56,g-22,36,24)],r,'skin',1); veins(f,m,34,BL[1],2,44); patch(f,m,1.1,Q['raw'],3,12,.1); maw(f,X+2,g-36,.05,30,12+i*3,5,11,True)
    for x,y,q in((-34,-66,12),(8,-92,10),(40,-62,13),(-60,-32,8),(62,-26,8),(-8,-64,7),(24,-114,6)): boil(f,X+x,g+y,q+i,G5 if i==0 else E5,True); f.paint(np.hypot(f.X-X-x-1,f.Y-g-y-2)<q*.38,np.full((f.h,f.w),-.4),Q['drown'],'skin',9)
    if i==1: embers(f,m,7,.12,12)
    for x,y in((X-20,g-24),(X+46,g-14)): arm(f,(x,y),(x+8,y+8),(x+20,y+4),4,Q['zgrey'],30,1,8)
    return f.done()
def small(k):
    f=O(96,108,500+k); X=48; g=102; 
    if k=='oil': pass
    return f
def oil(): c=barrel2('red',3); return c
def pod(i):
    f=O(72,96,510); X=36; g=90; [tent(f,[(X,g-16),(X+a,g-20),(X+a*1.6,g-2)],3.4,1.4,Q['raw'],j) for j,a in enumerate((-14,-5,8,16))]; m=blob(f,[(X,g-34,18+i,24+i*2),(X-8,g-24,12,14),(X+9,g-24,12,14)],Q['fung'],'skin',5); veins(f,m,8,Q['fung'][1],2); boil(f,X+1,g-36,12+i*2,G5,True); [boil(f,X+a,g+b,q,G5,True) for a,b,q in((-12,-26,3.4),(13,-22,3),(-5,-58,3))]; tent(f,[(X,g-56),(X-4,g-72),(X+8,g-76)],3,1.2,Q['raw'],9); return f.done()
def chest():
    f=O(108,90,520); X=54; g=84; f.box(X-44,g-34,X+44,g,OL,1); f.poly([(X-44,g-34),(X+44,g-34),(X+40,g-62),(X-40,g-62)],OL,'flat',2,flat=.15); [f.box(X+x-4,g-62,X+x+4,g,S,3) for x in(-32,32)]; f.box(X-9,g-42,X+9,g-22,Q['yellow'],4); f.led(X-3,g-36,AM,6,6); f.haz(X-20,X+20,g-12,6); patch(f,f.a,1.3,U,6,8,.1); f.wound(X-18,g-46,8,6,7,f.a); return f.done()
def safe():
    f=O(108,114,521); X=54; g=106; [f.box(X+x,g-6,X+x+12,g+4,D,1) for x in(-34,22)]; f.box(X-40,g-80,X+40,g-4,Q['navy'],2,12,rust=1.3); f.box(X-31,g-71,X+31,g-13,Q['navy'],3,flat=.15); f.wheel(X-4,g-42,15,S,4); f.screen(X+16,g-64,X+28,g-52,CY,1,3); f.led(X+18,g-44,RD,8,5); f.bolts([(X-27,g-67),(X+26,g-17),(X-27,g-17)]); [f.box(X-42,y,X-36,y+12,S,9+y) for y in(g-66,g-30)]; return f.done()
def dev(i):
    f=O(84,84,530+i); X=42; g=76
    if i in(0,1): f.box(X-28,g-14,X+28,g,S,1,6,rust=1.2); [spike(f,X-24+j*9,g-14,-1.57+(j-2.5)*.08,16 if i==0 else 28,3.4,S,j) for j in range(6)]; f.box(X-20,g-9,X+20,g-3,CY if i==0 else RD,3); f.e|=(f.Y>g-10)&(f.Y<g-2)&(np.abs(f.X-X)<20)
    if i==2: f.box(X-15,g-46,X+15,g,D,1,6); f.screen(X-9,g-38,X+9,g-22,AM,3,2); f.limb([(X,g-50),(X,g-72)],[2.2,1.8],S,'flat',2); blob(f,[(X,g-74,6,6)],RD,'flat',3); f.e|=np.hypot(f.X-X,f.Y-g+74)<5; [f.line((X+sd*19,g-40+j*8),(X+sd*25,g-42+j*10),Q['yellow'][4]) for sd in(-1,1) for j in range(3)]
    if i==3: f.box(X-19,g-20,X+19,g,S,1,8); f.limb([(X,g-24),(X,g-40)],[4,4],S,'flat',2); blob(f,[(X,g-50,13,13)],CY,'flat',3); f.e|=np.hypot(f.X-X,f.Y-g+50)<12; [f.limb([(X+sd*17,g-26),(X+sd*20,g-56)],[2,1.6],S,'flat',5) for sd in(-1,1)]
    if i in(4,5): f.box(X-32,g-12,X+32,g,S,1,5,rust=1.); [spike(f,X-28+j*9.5,g-12,-1.57+(j-3)*.06,18 if i==4 else 40,3.4,S,j) for j in range(7)]; i==5 and [f.wound(X-20+j*14,g-40,3,9,9+j,f.a) for j in range(4)]
    if i==6: blob(f,[(X,g-7,27,8)],S,'flat',1); blob(f,[(X,g-13,16,7)],D,'flat',2); f.haz(X-20,X+20,g-7,4); f.led(X-3,g-20,RD,6,4)
    return f.done()
# ---------- biểu tượng 48x48 ----------
def ic(k):
    f=O(48,48,600+abs(hash_(k))%90); X=24
    B=f.box; 
    if k=='ammo': B(5,16,43,42,OL,1,8); f.haz(5,43,36,4); [ (f.limb([(11+j*8,30),(11+j*8,14)],[3,3],Q['yellow'],'flat',2+j), spike(f,11+j*8,15,-1.57,9,2.8,U,j)) for j in range(4)]
    if k=='med': B(4,15,44,43,W,1,5); f.limb([(16,10),(32,10)],[2.4,2.4],D,'flat',2); f.limb([(16,10),(16,14)],[2.2,2.2],D,'flat',3); f.limb([(32,10),(32,14)],[2.2,2.2],D,'flat',3); B(20,19,28,39,Q['red'],4,flat=.1); B(14,25,34,33,Q['red'],5,flat=.1); f.wound(38,38,5,4,6,f.a)
    if k=='core': m=blob(f,[(24,24,16,18)],Q['iron'],'flat',1); d=np.hypot((f.X-24)/11,(f.Y-24)/13); [f.c.__setitem__(d+f.noise(4,4,5)*.05<t,EM[i]) for t,i in((1.,0),(.85,1),(.68,2),(.45,3),(.22,4))]; f.e|=d<1; [f.limb([(24+sd*16,10),(24+sd*19,24),(24+sd*16,38)],[2.4,3,2.4],S,'flat',7) for sd in(-1,1)]; [spike(f,24+a,8,-1.57+a*.05,8,2.4,E5,a) for a in(-7,0,7)]
    if k in('nade','fnade','bignade'): r=OL if k!='fnade' else Q['red']; blob(f,[(23,30,13 if k!='bignade' else 15,15)],r,'flat',1); [f.line((23+a,17),(23+a,43),r[1],f.a) for a in(-6,0,6)]; [f.line((9,y),(38,y),r[1],f.a) for y in(24,31,38)]; B(18,8,29,17,S,2); f.limb([(28,9),(38,14),(39,26)],[2,2,1.6],S,'flat',3); f.limb([(15,8),(11,8),(9,12)],[1.6]*3,Q['yellow'],'flat',4); k=='fnade' and (f.poly([(23,20),(30,32),(23,40),(16,32)],E5,'flat',5,flat=.3),)
    if k in('vest','suit','gasvest'): r={'vest':Q['navy'],'suit':Q['yellow'],'gasvest':OL}[k]; f.poly([(9,6),(18,5),(20,11),(28,11),(30,5),(39,6),(42,18),(37,20),(38,43),(10,43),(11,20),(6,18)],r,'cloth',1); [f.box(12+j*9,26,19+j*9,37,r,2+j,flat=.2) for j in range(3)]; f.line((24,12),(24,25),r[1]); k!='vest' and (blob(f,[(24,17,7,6)],D,'flat',6),f.led(20,15,GN,3,3),f.led(26,15,GN,3,3))
    if k=='gear': [f.poly([(24+math.cos(a-.16)*20,24+math.sin(a-.16)*20),(24+math.cos(a+.16)*20,24+math.sin(a+.16)*20),(24+math.cos(a+.24)*12,24+math.sin(a+.24)*12),(24+math.cos(a-.24)*12,24+math.sin(a-.24)*12)],S,'flat',1) for a in np.linspace(0,6.283,9)[:-1]]; blob(f,[(24,24,15,15)],S,'flat',2); q=np.hypot(f.X-24,f.Y-24)<6; f.c[q]=CY[3]; f.e|=q; f.c[np.hypot(f.X-24,f.Y-24)<3]=CY[5]
    if k=='filter': B(13,12,35,42,CY,1); f.e|=(f.X>13)&(f.X<35)&(f.Y>14)&(f.Y<40); [B(10,y,38,y+6,S,2+y) for y in(7,24,39)]; f.limb([(18,5),(30,5)],[2,2],S,'flat',5)
    if k=='jerry': B(9,12,39,44,Q['red'],1,4); f.line((11,16),(36,42),Q['red'][1]); f.line((36,16),(11,42),Q['red'][1]); B(28,4,36,10,D,2); f.limb([(12,7),(24,7)],[2,2],Q['red'],'flat',3); f.poly([(24,19),(31,30),(24,38),(17,30)],Q['yellow'],'flat',4)
    if k=='lamp': B(11,38,37,45,S,1); B(14,14,34,38,GN,2); f.e|=(f.X>14)&(f.X<34)&(f.Y>14)&(f.Y<38); B(11,8,37,14,S,3); f.limb([(16,8),(18,2),(30,2),(32,8)],[1.6]*4,S,'flat',4); [f.limb([(x,14),(x,38)],[1.4,1.4],S,'flat',5) for x in(14,24,34)]
    if k=='card': f.poly([(5,12),(43,8),(45,34),(7,40)],GN,'flat',1); f.poly([(9,17),(20,16),(21,30),(10,31)],Q['yellow'],'flat',2); [f.line((25,y),(39,y-2),GN[1]) for y in(19,25)]; f.line((25,32),(35,31),RD[4])
    if k=='scrap': f.poly([(4,30),(22,20),(32,34),(14,44)],U,'flat',1); f.limb([(16,34),(40,14)],[4,4],S,'flat',2); f.poly([(26,6),(42,8),(40,20),(28,18)],S,'flat',3); blob(f,[(34,36,8,7)],U,'flat',4); f.c[np.hypot(f.X-34,f.Y-36)<3]=(8,8,10)
    if k=='chip': [ (B(3,y,45,y+2,Q['yellow'],1)) for y in(14,21,28,35)]; [B(x,3,x+2,45,Q['yellow'],2) for x in(14,21,28,35)]; B(9,9,39,39,GN,3,flat=-.5); B(16,16,32,32,D,4); f.led(21,21,CY,6,6)
    if k=='chem': f.poly([(19,5),(29,5),(29,18),(42,40),(38,45),(10,45),(6,40),(19,18)],S,'flat',1,flat=.3); f.poly([(17,25),(31,25),(39,40),(36,43),(12,43),(9,40)],G5,'flat',2); f.e|=(f.Y>25)&(f.c[...,2]<130)&(f.c[...,1]>140); [f.dots(PG[4],[(x,y),(x+1,y)],True) for x,y in((18,36),(26,31),(30,39))]; B(17,3,31,8,U,3)
    if k=='spore': m=blob(f,[(24,30,16,14)],Q['fung'],'skin',1); veins(f,m,5,Q['fung'][1],2); boil(f,24,29,8,G5,True); tent(f,[(24,17),(20,8),(30,5)],3,1.4,Q['fung'],4); [boil(f,x,y,3,G5,True) for x,y in((12,36),(37,34))]
    if k in('doc','print'): r=W if k=='doc' else Q['navy']; f.poly([(9,6),(36,4),(40,42),(12,45)],r,'flat',1); [f.line((15,y),(33 if j%2 else 28,y-1),r[1] if k=='doc' else CY[4]) for j,y in enumerate(range(13,38,5))]; k=='doc' and f.wound(33,36,5,5,3,f.a); k=='print' and B(18,16,31,28,CY,3,flat=-.4)
    if k=='sample': B(17,10,31,42,Q['navy'],1); B(19,14,29,40,np.array([hx('200a30'),hx('3e1460'),hx('7028a0'),hx('a850d8'),hx('d494f8'),hx('f4d8ff'),hx('ffffff')],float),2); f.e|=(f.X>18)&(f.X<30)&(f.Y>13)&(f.Y<41); B(14,5,34,11,S,3)
    if k=='goo': m=blob(f,[(24,30,18,13),(16,34,11,9),(32,34,11,9),(24,20,9,9)],Q['slime'],'skin',1); [f.dots(Q['slime'][6],[(x,y),(x+1,y),(x,y+1)]) for x,y in((18,22),(12,31),(30,28))]; [f.line((x,40),(x,45),Q['slime'][5]) for x in(14,24,33)]
    if k in('amr','amsg','amsmg','amsn'): n,h,r={'amr':(4,26,Q['yellow']),'amsg':(4,22,Q['red']),'amsmg':(5,16,Q['yellow']),'amsn':(2,36,Q['yellow'])}[k]; w=36/n; [ (f.limb([(6+w*(j+.5),44),(6+w*(j+.5),44-h)],[min(4.6,w*.42)]*2,r,'flat',j+1), spike(f,6+w*(j+.5),44-h,-1.57,9,min(4.4,w*.4),U,j) if k!='amsg' else None, B(6+w*(j+.5)-4,40,6+w*(j+.5)+4,45,Q['yellow'],9+j)) for j in range(n)]
    if k=='spikes': B(4,34,44,44,S,1,4); [spike(f,8+j*8,33,-1.57+(j-2)*.08,24,3.4,S,j) for j in range(5)]; f.wound(16,20,3,6,8,f.a)
    if k=='mine': blob(f,[(24,34,20,9)],S,'flat',1); blob(f,[(24,26,13,7)],D,'flat',2); f.haz(9,39,33,4); f.led(21,17,RD,7,5)
    if k in('pack1','pack2','pack3'): r={'pack1':L_,'pack2':Q['navy'],'pack3':OL}[k]; f.limb([(14,12),(24,3),(34,12)],[2.4]*3,r,'cloth',1); B(8,12,40,44,r,2,4,tex='cloth'); B(12,26,36,41,r,3,3,flat=.15,tex='cloth'); f.dots(Q['yellow'][4],[(23,24),(24,24),(23,25),(24,25)]); [f.box(x,10,x+4,24,D,5) for x in(13,31)]
    if k=='flame' or k=='gflame': c=gun2('flame'); return iconize(c)
    if k in('rifle','shotgun','smg','sniper'): return iconize(gun2(k))
    if k=='heal': B(19,6,29,42,GN,1); B(6,19,42,29,GN,2); f.e|=f.a; [f.dots((255,255,220),[(x,y)],True) for x,y in((9,9),(39,38),(38,8))]
    if k=='pc': blob(f,[(24,24,19,19)],Q['yellow'],'flat',1); f.paint((np.hypot(f.X-24,f.Y-24)<14)&(np.hypot(f.X-24,f.Y-24)>12),np.full((48,48),-.6),Q['yellow'],'flat',2); f.limb([(20,34),(20,15)],[2.6,2.6],L_,'flat',3); f.limb([(20,15),(28,16),(29,22),(20,25)],[2.6]*4,L_,'flat',4)
    if k=='tf': B(4,14,44,42,Q['navy'],1,5,flat=.2); f.limb([(16,12),(18,6),(30,6),(32,12)],[2]*4,S,'flat',2); f.line((5,27),(43,27),Q['navy'][1]); B(19,23,29,33,S,3); f.led(22,26,CY,4,4)
    if k=='shield': f.poly([(24,3),(43,9),(41,28),(24,46),(7,28),(5,9)],S,'flat',1,flat=.1); f.poly([(24,9),(37,13),(35,26),(24,38),(13,26),(11,13)],Q['orange'],'flat',2); B(21,12,27,34,W,3); B(14,17,34,23,W,4)
    if k=='snare': return shrinkc(dev(0),.5)
    if k=='decoy': return shrinkc(dev(2),.56)
    if k=='gen': B(3,14,45,42,Q['yellow'],1,5); B(8,20,26,37,D,2); [f.line((10,y),(24,y),S[2]) for y in(23,27,31,34)]; B(30,19,40,28,S,3); f.led(32,21,GN,6,5); f.limb([(12,13),(12,7),(36,7),(36,13)],[2]*4,S,'flat',2); [B(x,42,x+7,46,D,4) for x in(7,33)]
    if k=='bolt': f.poly([(28,2),(10,27),(21,27),(15,46),(39,18),(27,18),(36,2)],CY,'flat',1,flat=.3); f.e|=f.a
    if k=='rage': f.poly([(24,2),(33,16),(42,14),(40,34),(30,46),(16,46),(7,32),(11,18),(17,22)],Q['red'],'flat',1,flat=.1); f.poly([(24,16),(32,30),(28,42),(19,42),(15,31)],E5,'flat',2,flat=.2); f.e|=(np.abs(f.c-np.array(EM[3])).sum(-1)<80)
    if k=='boot': f.poly([(18,6),(34,6),(34,26),(45,32),(45,42),(18,42)],Q['yellow'],'leather',1); B(17,40,46,45,D,2); [f.line((2+j*2,14+j*9),(13,14+j*9),W[5]) for j in range(3)]
    if k=='pulse': return shrinkc(dev(3),.56)
    return f.done()
def hash_(s): return sum(ord(c)*(i+3) for i,c in enumerate(s))
def shrinkc(c,k):
    from big import shrink
    return shrink(c,k).outline(OUT)
def iconize(c):
    ys=np.nonzero(c.a.any(1))[0]; xs=np.nonzero(c.a.any(0))[0]; y0,y1,x0,x1=ys[0],ys[-1]+1,xs[0],xs[-1]+1; o=Cv(x1-x0,y1-y0); o.c=c.c[y0:y1,x0:x1].copy(); o.a=c.a[y0:y1,x0:x1].copy(); o.e=c.e[y0:y1,x0:x1].copy(); k=min(1.,46/o.w); return shrinkc(o,k) if k<1 else o
ITEMS=lambda nade,five,chem,goo:['ammo','med','core',nade,'vest',five,'card','scrap','chip',chem,'x','doc','x','print','sample',goo]
def run(a): fn,arg=a; return globals()[fn](*arg)
if __name__=='__main__':
    with Pool(2) as p:
        sheet('fixtures',p.map(fx1,range(21)),7,144,252); sheet('fixtures2',p.map(fx2,range(12)),6,144,252); sheet('generator',p.map(genr,range(3)),3,150,180); sheet('boat',p.map(boat,range(3)),3,384,264); sheet('nest',p.map(nestf,range(3)),3,216,180)
    sheet('oil',[oil()],1,54,78,off=[(3,5)]); sheet('pod',[pod(0),pod(1)],2,72,96); sheet('eye',[eyeprop(0),eyeprop(1)],2,72,84); sheet('chest',[chest()],1,108,90); sheet('safe',[safe()],1,108,114); sheet('devices',[dev(i) for i in range(7)],7,84,84)
    from tiles import raw
    def icons(name,L,cols=99): sheet(name,[None if k=='x' else ic(k) for k in L],min(cols,len(L)),48,48,center=True)
    icons('items',ITEMS('nade','gear','chem','x')); icons('items6',ITEMS('fnade','filter','spore','goo')); icons('items7',ITEMS('fnade','jerry','spore','goo')); icons('items8',ITEMS('fnade','lamp','spore','goo'))
    icons('bag',['scrap','chip','chem','amr','amsg','amsmg','amsn','med','nade','spikes','mine','vest','pack1','pack2','suit','spore','goo','jerry','fnade'])
    icons('shop',['med','vest','nade','rifle','gen','heal','pc','tf','fnade']); icons('skills',['shield','snare','decoy','bolt','rage','boot'])

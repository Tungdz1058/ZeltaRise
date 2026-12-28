"""Thang máy, cửa lớn, cửa lò, máy dập, cửa sập, cổng laser"""
from fixt import *
from tiles import raw,sn
def C2(w,h,k): return O(w,h,800+k)
def out(f,w,h): return trim(f.done(),w,h)
def lift(k):
    f=C2(192,144,k); r=S if k==0 else Q['moss'] if k==1 else Q['rust']; f.box(0,0,192,144,D,1,flat=-.3)
    if k!=1:
        for i in range(3): f.box(8,12+i*42,184,48+i*42,S,2+i,flat=-.35,rust=1.1); y,x=np.mgrid[0:144,0:192]; g=(((x+y)%14<2)&((x//7+y//7)%2==0)|((x-y)%14<2)&((x//7+y//7)%2==1))&(f.Y>14+i*42)&(f.Y<46+i*42)&(f.X>10)&(f.X<182); f.c[g]=np.minimum(255,f.c[g]*1.35)
        f.haz(0,192,0,10); f.haz(0,192,134,10); f.bolts([(x,y) for x in(12,178) for y in(18,42,60,84,102,126)])
    else:
        for i in range(4): f.box(5,4+i*35,187,33+i*35,S,2+i,flat=-.45,rust=.9); patch(f,(f.Y>5+i*35)&(f.Y<32+i*35)&(f.X>6)&(f.X<186),.7,Q['moss'],9+i,12,0)
        weeds(f,f.a,30,3)
    f.wound(118,86,26,14,8,f.a); f.wound(96,96,12,7,9,f.a); return f
def shut():
    f=C2(96,144,5); [f.box(0,y,96,y+22,S,1+y,flat=-.1,rust=1.) for y in range(0,144,24)]; f.haz(86,96,0,144); return f
def dframe():
    f=C2(252,150,6); M=Q['moss']; f.box(0,0,252,150,M,1,rust=.8); f.box(18,20,234,150,D,2,flat=-.9); f.bolts([(x,y) for x in(8,241) for y in range(12,146,22)]); f.haz(18,234,10,8); f.poly([(18,20),(18,150),(0,150),(0,20)],M,'flat',3,flat=-.1); weeds(f,f.a&((f.Y<24)|(f.X<18)|(f.X>234)),60,4); q=(f.X>18)&(f.X<234)&(f.Y>20); f.c[q]=(6,9,8); return f
def dleaf():
    f=C2(108,120,7); f.box(0,0,108,120,S,1,flat=-.12,rust=.7); [f.box(8,y,96,y+28,S,2+y,flat=-.35,rust=1.) for y in(8,46,84)]; f.haz(98,108,0,120); f.bolts([(3,y) for y in range(6,118,18)]); f.wound(60,64,16,12,5,f.a); f.drip(50,68,40,18,f.a,3); patch(f,f.a&(f.Y>60),1.,Q['moss'],8,10,.1); [f.line((30+i*9,54),(36+i*9,34),(20,14,14)) for i in range(4)]; return f
def furn(k):
    f=C2(342,276,8+k); X=171; f.box(0,0,342,276,S,1,flat=-.15,rust=.6); f.poly([(0,0),(342,0),(310,32),(32,32)],S,'flat',2,flat=.25); q=(np.abs(f.X-X)<137)&(f.Y>38); f.c[q]=(10,5,6); f.bolts([(x,y) for x in(14,326) for y in range(18,270,24)]+[(x,14) for x in range(42,310,28)]); patch(f,f.a&~q,.9,D,3,18,-.8)
    if k==0:
        d=np.hypot((f.X-X)/146,(f.Y-244)/206)+f.noise(18,18,4)*.10+f.noise(5,5,5)*.05; P=[(255,236,150),(252,170,60),(226,96,26),(150,40,16),(76,18,12),(30,10,10)]
        for i in range(5,-1,-1): m=q&(d<.24+i*.17); f.c[m]=P[i]; f.e[m]=i<4
        f.poly([(34,38),(70,58),(48,118),(66,180),(34,276)],S,'flat',6,flat=-.3); f.poly([(308,38),(278,80),(262,134),(308,168)],S,'flat',7,flat=-.3); [spike(f,66+i*24,40,1.5,20+i%2*12,6,D,i) for i in range(9)]; [embers(f,(np.abs(f.X-X)>120)&(np.abs(f.X-X)<150)&(f.Y>60),9,.05,9)]
    else:
        [f.box(X-136 if s<0 else X+4,39,X-4 if s<0 else X+136,276,S,8+s,flat=-.4,rust=.8) for s in(-1,1)]; [f.box((X-118 if s<0 else X+20),y,(X-20 if s<0 else X+118),y+92,D,11+s,flat=-.1) for s in(-1,1) for y in(56,170)]
        q2=(np.abs(f.X-X)<4)&(f.Y>39); f.c[q2]=(255,110,40); f.e|=q2; q3=(np.abs(f.X-X)<1.6)&(f.Y>39); f.c[q3]=(255,226,150); embers(f,(np.abs(f.X-X)<54)&(f.Y>39)&~q2,13,.05,10); f.wound(X+70,220,28,20,14,f.a); f.drip(X+54,226,40,30,f.a,4)
    return f
def press(w,big):
    f=C2(w,90,20+w); r=S if not big else Q['red']; f.box(0,12,w,78,r,1,12,rust=.9); f.box(w*.12,24,w*.88,52,D,2,flat=.1); f.haz(int(w*.12),int(w*.88),34,8); f.bolts([(x,y) for x in(6,w-8) for y in(20,66)]); [f.poly([(x,78),(x+10,78),(x+5,89)],S,'flat',3) for x in range(2,w-8,12)]; f.wound(w*.6,70,w*.25,8,4,f.a); return f
def piston(): f=C2(36,96,30); f.box(0,0,36,96,S,1); [f.line((0,y),(36,y),S[1]) for y in range(0,96,24)]; return f
def gate(): f=C2(192,96,31); f.box(0,0,192,96,S,1,flat=-.15,rust=.7); [f.box(0,y,192,y+14,S,2+y,flat=-.25,rust=1.) for y in range(4,80,18)]; f.haz(0,192,82,12); patch(f,f.a,1.1,Q['moss'],5,12,0.); return f
def post(): f=C2(54,96,32); f.box(3,60,51,96,S,1,8,rust=1.); [f.box(9+i*15,46,17+i*15,54,D,2+i) for i in range(3)]; return f
def shield(k):
    f=C2(36,78,40+k); f.box(1,4,35,76,S,1,3,rust=.9+k*-.5); f.box(1,26,35,38,Q['orange'],2,flat=-.05); f.box(5,44,31,70,S,3,flat=-.25); f.bolts([(4,8),(30,8),(4,72),(30,72)]); k and (f.wound(18,54,10,9,5,f.a),[f.line((8+i*6,14),(4+i*7,30),(10,8,10)) for i in range(4)]); return f
if __name__=='__main__':
    def sv(n,L,w,h,cols=9): sheet(n,[x.done() for x in L],min(cols,len(L)),w,h)
    sv('lift',[lift(0),lift(1)],192,144); sv('shutter',[shut()],96,144); sv('door_frame',[dframe()],252,150); sv('door_leaf',[dleaf()],108,120); sv('furnace',[furn(0),furn(1)],342,276); sv('press',[press(90,False)],90,90); sv('press_big',[press(186,True)],186,90); sv('piston',[piston()],36,96); sv('gate',[gate()],192,96); sv('laser',[post()],54,96); sv('shield',[shield(0),shield(1)],36,78)

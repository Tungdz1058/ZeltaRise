from PIL import Image
import random, os, sys
OUT=sys.argv[1]; os.makedirs(OUT,exist_ok=True)
def C(h): return tuple(int(h[i:i+2],16) for i in (0,2,4))+(255,)
OL=C("15131c")
class S:
    def __init__(s,w,h): s.im=Image.new("RGBA",(w,h)); s.w,s.h=w,h
    def r(s,x,y,w,h,c):
        for j in range(y,y+h):
            for i in range(x,x+w):
                if 0<=i<s.w and 0<=j<s.h: s.im.putpixel((i,j),C(c))
    def outline(s):
        a=s.im.copy()
        for y in range(s.h):
            for x in range(s.w):
                if a.getpixel((x,y))[3]==0 and any(0<=x+dx<s.w and 0<=y+dy<s.h and a.getpixel((x+dx,y+dy))[3] for dx,dy in((1,0),(-1,0),(0,1),(0,-1))):
                    s.im.putpixel((x,y),OL)
        return s
FW,FH=24,28
CH=[ # skin, skinShade, hair, top, topShade, trim, pants, wide
 dict(n="fort",skin="8a5a3c",sh="6d432c",top="d9762b",ts="a9551d",trim="f2e06b",pants="3b4152",wide=1),
 dict(n="kenza",skin="e8b98f",sh="c4906a",top="2f8f8a",ts="1f6664",trim="9fe8d8",pants="33313f",wide=0),
 dict(n="bucker",skin="dca47c",sh="b57c58",top="a8323a",ts="7a2230",trim="d8d2c4",pants="4a3b34",wide=0),
 dict(n="renna",skin="f0c4a0",sh="cc9878",top="e6c23a",ts="b38f26",trim="fff4c4",pants="3d4a66",wide=0)]
def head(s,c,x,y):
    n=c["n"]
    s.r(x,y+2,10,7,c["skin"]); s.r(x+1,y+1,8,9,c["skin"]); s.r(x,y+7,2,2,c["sh"]); s.r(x+1,y+9,8,1,c["sh"])
    s.r(x+5,y+5,1,2,"1b1822"); s.r(x+8,y+5,1,2,"1b1822")
    if n=="fort":   # mũ cứu hộ có đèn
        s.r(x,y,10,4,"e9e4d6"); s.r(x+1,y-1,8,1,"fffbee"); s.r(x-1,y+3,12,1,"b9b2a0"); s.r(x+7,y+0,3,2,"ffe88a")
    if n=="kenza":
        s.r(x-1,y,11,3,"25212f"); s.r(x-1,y+3,2,4,"25212f"); s.r(x+1,y-1,3,1,"25212f"); s.r(x+6,y-2,2,2,"25212f"); s.r(x+3,y+2,7,2,"c98f3a"); s.r(x+5,y+2,2,2,"8fe6ff"); s.r(x+8,y+2,2,2,"8fe6ff")
    if n=="bucker":
        s.r(x-1,y,11,3,"8c5a2b"); s.r(x-1,y+3,2,3,"8c5a2b"); s.r(x+8,y-1,2,1,"8c5a2b"); s.r(x+2,y+8,7,2,"8c5a2b"); s.r(x+5,y+8,2,1,c["sh"]); s.r(x,y+3,10,1,"d8d2c4")
    if n=="renna":
        s.r(x-1,y,11,3,"3f9a5a"); s.r(x-1,y+3,3,2,"3f9a5a"); s.r(x-3,y+2,3,3,"57bd74"); s.r(x-4,y+4,3,5,"57bd74"); s.r(x+4,y-1,4,1,"57bd74")
def person(c,bob,l,arm=0):
    s=S(FW,FH); w=11 if c["wide"] else 8; bx=12-w//2; by=15+bob
    lx=bx+1; rx=bx+w-4
    s.r(lx+l[0],21,3,5-l[1],c["pants"]); s.r(rx+l[2],21,3,5-l[3],c["pants"])
    s.r(lx+l[0],25-l[1],4,1,"241f28"); s.r(rx+l[2],25-l[3],4,1,"241f28")
    s.r(bx,by,w,7,c["top"]); s.r(bx,by+5,w,2,c["ts"]); s.r(bx,by,2,7,c["ts"])
    if c["wide"]: s.r(bx,by+3,w,1,c["trim"]); s.r(bx+w-4,by,1,6,c["trim"])
    else: s.r(bx+w-3,by,1,5,c["trim"])
    s.r(bx-1,by+1+arm,2,4,c["skin"]); s.r(bx+w-1,by+1-arm,2,4,c["skin"])
    head(s,c,7,5+bob); return s.outline().im
def ball(c,k):
    s=S(FW,FH); s.r(6,14,12,10,c["top"]); s.r(7,13,10,12,c["top"]); s.r(6,20,12,3,c["pants"]); s.r(13,14,5,5,c["skin"]); s.r(7,14,4,3,c["ts"])
    im=s.im.crop((4,11,20,27)).rotate(-90*k); o=S(FW,FH); o.im.paste(im,(4,11)); return o.outline().im
def downed(c):
    im=person(c,0,(0,0,0,0)).rotate(90,expand=True).crop((0,0,28,24)); o=Image.new("RGBA",(FW,FH)); im=im.crop((3,0,27,24)); o.paste(im,(0,6)); return o
sheet=Image.new("RGBA",(FW*11,FH*4))
RUN=[(1,0,-1,2),(0,1,0,0),(-1,2,1,0),(0,0,0,1)]
for r,c in enumerate(CH):
    f=[person(c,0,(0,0,0,0)),person(c,1,(0,0,0,0))]+[person(c,-(i%2),RUN[i],1 if i<2 else -1) for i in range(4)]+[ball(c,i) for i in range(4)]+[downed(c)]
    for i,x in enumerate(f): sheet.paste(x,(i*FW,r*FH))
sheet.save(OUT+"/players.png")
# zombies
Z=[("7f9a62","5f7748","5b5470","433e56"),("8aa58a","66806a","6e4a3e","4f342d"),("9a9a5c","737340","46606a","33474f")]
def zom(p,bob,l,mode):
    sk,ss,t,ts=p; s=S(FW,FH); bx=8; by=15+bob; lean=2 if mode==2 else (-1 if mode==1 else 0)
    s.r(9+l[0],21,3,5-l[1],"3a3640"); s.r(13+l[2],21,3,5-l[3],"3a3640")
    s.r(bx,by,8,7,t); s.r(bx,by+5,8,2,ts); s.r(bx+3,by+2,2,3,"7d2430"); s.r(bx+6,by+6,2,1,sk)
    ay=by+1 if mode==0 else by-3 if mode==1 else by+1; al=6 if mode!=2 else 8
    s.r(bx+6,ay,al,2,sk); s.r(bx+5,ay+3,al-1,2,ss); 
    hx=7+lean; hy=5+bob
    s.r(hx,hy+2,10,7,sk); s.r(hx+1,hy+1,8,9,sk); s.r(hx,hy+7,3,2,ss); s.r(hx+1,hy+1,4,2,"3d3a34"); s.r(hx,hy+2,2,3,"3d3a34")
    s.r(hx+5,hy+4,2,2,"ffd84a" if mode==0 else "ff5a3a"); s.r(hx+8,hy+4,2,2,"ffd84a" if mode==0 else "ff5a3a")
    s.r(hx+5,hy+8,4,1 if mode==0 else 2,"4a1a22"); s.r(hx+2,hy+5,2,2,"7d2430"); return s.outline().im
zs=Image.new("RGBA",(FW*6,FH*3))
for r,p in enumerate(Z):
    f=[zom(p,-(i%2),RUN[i],0) for i in range(4)]+[zom(p,1,(0,0,0,0),1),zom(p,0,(1,0,-1,1),2)]
    for i,x in enumerate(f): zs.paste(x,(i*FW,r*FH))
# hàng 3: zombie nhanh (gầy, chồm tới), hàng 4: zombie nổ (bụng phình, phát sáng)
def fast(bob,l,mode):
    s=S(FW,FH); sk,ss="b98a7a","8f6358"; by=14+bob; ln=3 if mode==2 else 0
    s.r(7+l[0],20,2,6-l[1],"4a2f33"); s.r(12+l[2],20,2,6-l[3],"4a2f33"); s.r(7+l[0],25-l[1],4,1,ss); s.r(12+l[2],25-l[3],4,1,ss)
    s.r(6,by+1,8,6,"7a2f38"); s.r(9,by-1,6,5,"7a2f38"); s.r(6,by+5,7,2,"562028"); s.r(8,by+2,4,1,sk); s.r(8,by+4,4,1,sk)
    s.r(13,by+2,6+ln,2,sk); s.r(18+ln,by+1,2,1,"e8dcc4"); s.r(18+ln,by+4,2,1,"e8dcc4"); s.r(12,by+4,6,1,ss)
    hx=11+ln//2; hy=7+bob; s.r(hx,hy,8,7,sk); s.r(hx+1,hy-1,6,9,sk); s.r(hx,hy+5,3,2,ss); s.r(hx-1,hy-1,3,3,"3a2226")
    s.r(hx+3,hy+2,2,2,"ff4a3a"); s.r(hx+6,hy+2,2,2,"ff4a3a"); s.r(hx+3,hy+5,5,2 if mode else 1,"2a0f14"); s.r(hx+4,hy+5,1,1,"e8dcc4"); s.r(hx+6,hy+5,1,1,"e8dcc4"); return s.outline().im
def boom(bob,l,mode):
    s=S(FW,FH); g="d8f25a" if mode else "a8c83c"; h="f6ffb0" if mode else "d8f25a"; w=1 if mode else 0; by=11+bob
    s.r(7+l[0],22,4,4-l[1],"3d4a36"); s.r(13+l[2],22,4,4-l[3],"3d4a36")
    s.r(4-w,by+2,16+2*w,9,"6f8f54"); s.r(5-w,by,14+2*w,13,"6f8f54"); s.r(5,by+10,14,3,"52703f")
    s.r(8,by+3,9,7,g); s.r(9,by+2,7,9,g); s.r(11,by+4,3,3,h); s.r(14,by+7,2,2,h); s.r(3-w,by+3,2,6,"52703f"); s.r(19+w,by+3,3,3,"6f8f54")
    s.r(8,by-7,8,7,"7fa060"); s.r(9,by-8,6,8,"7fa060"); s.r(8,by-2,3,2,"52703f"); s.r(11,by-5,2,2,"ffd84a"); s.r(14,by-5,2,2,"ffd84a"); s.r(11,by-2,5,1,"2f3a22"); return s.outline().im
big=Image.new("RGBA",(FW*6,FH*5)); big.paste(zs,(0,0))
for r,fn in ((3,fast),(4,boom)):
    f=[fn(-(i%2),RUN[i],0) for i in range(4)]+[fn(1,(0,0,0,0),1),fn(0,(1,0,-1,1),2)]
    for i,x in enumerate(f): big.paste(x,(i*FW,r*FH))
big.save(OUT+"/zombies.png")
# biểu tượng kỹ năng 18x18: khiên, bẫy kẹp, mồi âm thanh, bẫy xung, cuồng nộ, chạy nhanh
def ic(k):
    s=S(18,18)
    if k==0: s.r(3,3,12,8,"c8ced8"); s.r(4,11,10,2,"c8ced8"); s.r(6,13,6,2,"98a2b0"); s.r(8,15,2,1,"98a2b0"); s.r(8,4,2,9,"f08a3c"); s.r(4,6,10,2,"f08a3c")
    if k==1: s.r(3,11,12,3,"98a2b0"); [s.r(3+i*3,7,2,4,"c8ced8") for i in range(4)]; s.r(7,12,4,2,"3fc1b8")
    if k==2: s.r(6,6,6,9,"4d5566"); s.r(7,8,4,4,"3fc1b8"); s.r(8,3,2,3,"98a2b0"); s.r(3,6,1,6,"f0cf4a"); s.r(14,6,1,6,"f0cf4a"); s.r(1,4,1,10,"f0cf4a"); s.r(16,4,1,10,"f0cf4a")
    if k==3: s.r(10,2,3,5,"8fe6ff"); s.r(7,6,5,3,"8fe6ff"); s.r(8,8,4,3,"e8fbff"); s.r(6,10,4,3,"8fe6ff"); s.r(5,12,3,4,"8fe6ff")
    if k==4: s.r(6,8,7,7,"e04a52"); s.r(5,10,9,4,"e04a52"); s.r(8,4,3,5,"e04a52"); s.r(12,6,2,4,"e04a52"); s.r(8,10,3,5,"ffb454"); s.r(9,12,2,3,"fff0b0")
    if k==5: s.r(7,4,4,7,"f0cf4a"); s.r(7,10,8,4,"f0cf4a"); s.r(7,14,9,1,"b38f26"); s.r(2,5,4,1,"fff4c4"); s.r(1,8,5,1,"fff4c4"); s.r(3,11,3,1,"fff4c4")
    return s.outline().im
a=Image.new("RGBA",(18*6,18))
for k in range(6): a.paste(ic(k),(k*18,0))
a.save(OUT+"/skills.png")
# thiết bị trên sàn 20x20: kẹp chờ, kẹp sập, mồi, xung
def dev(k):
    s=S(20,20)
    if k<2:
        s.r(3,13,14,4,"59626f"); s.r(5,14,10,2,"3fc1b8" if k==0 else "e04a52")
        for i in range(5): s.r(3+i*3,10 if k==0 else 6,2,3 if k==0 else 7,"c8ced8")
    if k==2: s.r(6,6,8,12,"4d5566"); s.r(6,6,8,2,"7c879c"); s.r(7,9,6,5,"232a33"); s.r(8,10,4,3,"f0cf4a"); s.r(9,2,1,4,"98a2b0"); s.r(8,1,3,2,"e04a52"); s.r(5,17,10,2,"353b48")
    if k==3: s.r(5,12,10,6,"4d5566"); s.r(5,12,10,1,"7c879c"); s.r(8,5,4,7,"59626f"); s.r(7,3,6,4,"8fe6ff"); s.r(8,4,2,1,"ffffff"); s.r(6,15,3,1,"8fe6ff")
    return s.outline().im
a=Image.new("RGBA",(80,20))
for k in range(4): a.paste(dev(k),(k*20,0))
a.save(OUT+"/devices.png")

# tiles 16x16: sàn 0-5, rồi tường
random.seed(7)
def floor(k):
    s=S(16,16); b="4a4d55"; s.r(0,0,16,16,b)
    for _ in range(16): s.r(random.randrange(16),random.randrange(16),1,1,random.choice(["454850","50535c","42454d"]))
    s.r(0,15,16,1,"3f424a"); s.r(15,0,1,16,"3f424a")
    if k==1:
        x,y=3,2
        for _ in range(12): s.r(x,y,1,1,"34363e"); x+=random.choice([0,1,1]); y+=random.choice([0,1,1])
    if k==2: s.r(4,5,8,6,"3a3c43"); s.r(3,7,10,3,"3a3c43"); s.r(6,6,3,1,"5a5f73")
    if k==3:
        s.r(1,1,13,13,"30333b")
        for i in range(2,14,3): s.r(i,2,1,11,"5e636f")
    if k==4:
        for y in range(16):
            for x in range(16):
                if 4<=y<12: s.r(x,y,1,1,"c29a35" if (x+y)//4%2 else "2f2d31")
    if k==5:
        for _ in range(9): s.r(random.randrange(14),random.randrange(14),2,1,random.choice(["5b6e4a","4c5f40"]))
    return s.im
t=Image.new("RGBA",(16*6,16))
for k in range(6): t.paste(floor(k),(k*16,0))
t.save(OUT+"/floor.png")
def wall(face):
    s=S(16,28); s.r(0,0,16,28 if not face else 16,"5a6068"); s.r(0,0,16,1,"7b838d"); s.r(0,0,16,28 if not face else 16,"5a6068")
    for _ in range(14): s.r(random.randrange(16),random.randrange(16),1,1,"525860")
    if face:
        s.r(0,14,16,2,"87909b"); s.r(0,16,16,12,"3f4249")
        for y in range(16,28,4):
            s.r(0,y+3,16,1,"2e3036")
            for x in range(0 if (y//4)%2 else 4,16,8): s.r(x,y,1,3,"2e3036")
        s.r(0,16,16,1,"24262b")
    return s.im
def crate():
    s=S(16,28); s.r(1,6,14,9,"a8763e"); s.r(1,6,14,1,"c99654"); s.r(3,8,10,5,"8f6232"); s.r(1,15,14,12,"7d5229"); s.r(1,15,14,2,"94662f"); s.r(1,25,14,2,"94662f"); s.r(1,15,2,12,"94662f"); s.r(13,15,2,12,"94662f")
    for i in range(8): s.r(4+i,17+i,2,1,"94662f")
    return s.outline().im
def barrel(c,d,l):
    s=S(16,28); s.r(3,9,10,17,c); s.r(4,8,8,19,c); s.r(4,8,8,4,l); s.r(5,9,6,2,d); s.r(3,15,10,1,d); s.r(3,21,10,1,d); s.r(4,12,2,14,l); s.r(11,12,2,14,d); return s.outline().im
def machine():
    s=S(16,28); s.r(1,4,14,22,"3f5a60"); s.r(1,4,14,8,"5b7d84"); s.r(1,4,14,1,"86a9ae"); s.r(3,14,10,6,"22333a"); s.r(4,15,3,1,"7dffa8"); s.r(4,17,5,1,"ffcf5a"); s.r(10,15,2,3,"ff5a4a"); s.r(3,22,10,2,"2f454a"); return s.outline().im
w=[wall(0),wall(1),crate(),barrel("a83a2e","7c2822","d0614a"),barrel("3e6a8a","2b4b63","6a9ab8"),machine()]
a=Image.new("RGBA",(16*len(w),28))
for i,x in enumerate(w): a.paste(x,(i*16,0))
a.save(OUT+"/props.png")
def cont(c,d,l):
    s=S(64,44); s.r(1,1,62,24,c); s.r(1,1,62,1,l); s.r(1,25,62,18,d)
    for x in range(4,62,5): s.r(x,3,1,20,d); s.r(x,27,2,15,c)
    s.r(1,25,62,1,l); s.r(20,30,24,8,d); s.r(23,32,18,1,l); s.r(23,35,12,1,l); return s.outline().im
a=Image.new("RGBA",(128,44)); a.paste(cont("a4552f","78391f","d28352"),(0,0)); a.paste(cont("35707a","234d56","66a7b0"),(64,0)); a.save(OUT+"/containers.png")
# vật phẩm: đạn, medkit
a=Image.new("RGBA",(28,14))
s=S(14,14); s.r(2,4,10,8,"5d6b3c"); s.r(2,4,10,2,"7f9152"); 
for x in (4,7,10): s.r(x-1,7,1,4,"f0c04a")
a.paste(s.outline().im,(0,0))
s=S(14,14); s.r(1,4,12,8,"efe9dc"); s.r(4,2,6,2,"b9b2a0"); s.r(6,5,2,6,"d8323a"); s.r(4,7,6,2,"d8323a"); a.paste(s.outline().im,(14,0))
b=Image.new("RGBA",(42,14)); b.paste(a,(0,0))  # ô thứ 3: Phoenix Core
s=S(14,14); s.r(6,1,2,2,"ffe88a"); s.r(4,3,6,8,"f0702c"); s.r(3,5,8,4,"f0702c"); s.r(5,4,4,6,"ffb03c"); s.r(6,5,2,4,"fff3c0"); s.r(5,11,4,1,"a83a1e"); s.r(1,4,1,3,"ffb03c"); s.r(12,4,1,3,"ffb03c"); s.r(2,7,1,2,"f0702c"); s.r(11,7,1,2,"f0702c")
b.paste(s.outline().im,(28,0)); b.save(OUT+"/items.png")
# máy phát điện 40x46: tắt, chạy, hỏng
def gen(k):
    s=S(40,46); m,d,l=("56646c","3b464d","74858e") if k<2 else ("5a5254","3a3436","766c6e")
    s.r(3,16,34,26,m); s.r(3,16,34,2,l); s.r(3,38,34,4,d); s.r(5,42,6,2,"24282e"); s.r(29,42,6,2,"24282e")
    s.r(7,5,26,12,l); s.r(9,3,22,14,l); s.r(9,3,22,2,"93a5ae" if k<2 else "8b8082"); s.r(13,7,14,8,"22282e")
    g=["3a4a4e","6ff2d0","5c2a22"][k]; h=["455a5e","d8fff4","c2502c"][k]
    s.r(14,8,12,6,g); s.r(17,9,6,4,h)
    s.r(6,20,12,12,"24282e"); [s.r(7,21+i*3,10,1,l) for i in range(4)]
    s.r(21,20,13,9,"22282e"); s.r(22,21,11,2,["30383e","7dffa8","e5484d"][k]); s.r(22,24,7,2,["30383e","ffcf5a","30383e"][k]); s.r(31,25,2,3,["4a2a2c","7dffa8","ff5a4a"][k])
    for i in range(0,34): s.r(3+i,34,1,3,"c29a35" if (i//4)%2 else "2f2d31")
    s.r(1,22,2,12,d); s.r(37,22,2,12,d)
    if k==2: s.r(10,10,5,1,"1b1518"); s.r(14,11,1,5,"1b1518"); s.r(24,30,8,1,"1b1518"); s.r(30,18,2,6,"1b1518"); s.r(4,17,4,3,"1b1518")
    return s.outline().im
g=Image.new("RGBA",(120,46)); [g.paste(gen(k),(k*40,0)) for k in range(3)]; g.save(OUT+"/generator.png")
# ánh sáng tròn, bóng, vết máu, tâm ngắm
import numpy as np
n=256; yy,xx=np.mgrid[0:n,0:n]; d=np.hypot(xx-n/2+.5,yy-n/2+.5)/(n/2); v=np.clip(1-d,0,1)**1.4
Image.fromarray(np.dstack([np.full((n,n,3),255,np.uint8),(v*255).astype(np.uint8)])).save(OUT+"/light.png")
s=Image.new("RGBA",(14,6))
for y in range(6):
    for x in range(14):
        if ((x-6.5)/7)**2+((y-2.5)/3)**2<=1: s.putpixel((x,y),(0,0,0,90))
s.save(OUT+"/shadow.png")
a=Image.new("RGBA",(96,24))
for k in range(4):
    for _ in range(9):
        q=random.uniform(0,6.28); rr=random.uniform(0,8); x=int(12+rr*np.cos(q)); y=int(12+rr*.7*np.sin(q)); z=random.choice([1,2,2,3])
        for j in range(z):
            for i in range(z): a.putpixel((k*24+min(23,x+i),min(23,y+j)),C(random.choice(["5e1a24","6f202a","4c141d"])))
a.save(OUT+"/blood.png")
s=S(17,17)
for r in ((8,1,1,4),(8,12,1,4),(1,8,4,1),(12,8,4,1),(8,8,1,1)): s.r(*r,"fff4d0")
s.outline().im.resize((34,34),0).save(OUT+"/crosshair.png")
# icon
im=sheet.crop((FW*0,0,FW,FH)); z=zs.crop((FW*4,0,FW*5,FH)).transpose(0); ic=Image.new("RGBA",(48,48),C("20303a")); ic.paste(z,(24,14),z); ic.paste(im,(2,16),im); ic.resize((256,256),0).save(OUT+"/icon.png")
# 0.4: Boss Mutated Brute, khung 80x72, 8 cột: đi x4, giơ tay, đập, lao, choáng; 2 hàng: còn giáp, lộ lõi
BW,BH=80,72
def brute(open_,bob,l,mode):
    s=S(BW,BH); sk,ss,sl="8c6a63","6a4c4a","a8857b"; pl,pd,ph="6f7780","4a5058","98a1aa"
    cx=40; by=24+bob
    if mode=="dazed": by+=5
    s.r(cx-15+l[0],54,11,14-l[1],ss); s.r(cx+4+l[2],54,11,14-l[3],ss); s.r(cx-16+l[0],66-l[1],13,3,"3a2b2c"); s.r(cx+4+l[2],66-l[3],13,3,"3a2b2c")
    s.r(cx-20,by+4,40,26,sk); s.r(cx-22,by+8,44,16,sk); s.r(cx-17,by+28,34,6,"3d3a44"); s.r(cx-20,by+4,40,3,sl); s.r(cx-20,by+22,40,6,ss)
    for i in (0,1,2): s.r(cx-8+i*6,by+25,4,2,ss)
    # tay: thường buông, giơ lên, đập xuống, chĩa tới
    def arm(x,y,h,fx=0):
        s.r(x,y,12,h,sk); s.r(x,y,3,h,ss if x<cx else sl); s.r(x-2+fx,y+h-4,16,12,sk); s.r(x-2+fx,y+h+4,16,4,ss); [s.r(x-1+fx+i*4,y+h+6,2,3,"d8ccb4") for i in range(4)]
    if mode=="up": 
        for x in (cx-31,cx+19): s.r(x,by-14,12,24,sk); s.r(x-2,by-22,16,12,sk); s.r(x-2,by-22,16,3,sl); s.r(x-2,by-12,16,2,ss)
    elif mode=="slam": arm(cx-28,by+10,26,2); arm(cx+16,by+10,26,-2)
    elif mode=="charge": s.r(cx+14,by+8,17,11,sk); s.r(cx+29,by+5,9,16,sk); s.r(cx+14,by+16,22,3,ss); arm(cx-31,by+6,16,-3)
    else: arm(cx-32,by+6+(2 if l[0]>0 else 0),20); arm(cx+20,by+6+(2 if l[2]>0 else 0),20)
    # đầu nhỏ, lệch
    hx=cx-6+(8 if mode=="charge" else 0); hy=by-9+(4 if mode in("dazed","charge") else 0)
    s.r(hx,hy,14,13,sk); s.r(hx+1,hy-1,12,2,sl); s.r(hx,hy+10,14,3,ss); s.r(hx+4,hy+9,9,3,"2a1216"); [s.r(hx+5+i*3,hy+9,1,2,"e8dcc4") for i in range(3)]
    e="5a4a4a" if mode=="dazed" else "ff5a3a"; s.r(hx+6,hy+4,3,2,e); s.r(hx+11,hy+4,2,2,e)
    if not open_:   # giáp bê tông và thép hàn vào người
        s.r(cx-17,by+7,34,17,pl); s.r(cx-17,by+7,34,2,ph); s.r(cx-17,by+21,34,3,pd); s.r(cx-1,by+7,2,17,pd); [s.r(x,by+10,2,2,ph) for x in (cx-14,cx-5,cx+4,cx+12)]
        s.r(cx-13,by+15,10,3,"c29a35"); s.r(cx-10,by+15,3,3,"2f2d31"); s.r(cx-25,by+1,14,9,pl); s.r(cx-25,by+1,14,2,ph); s.r(cx+11,by+1,14,9,pl); s.r(cx+11,by+1,14,2,ph); s.r(hx-1,hy-3,16,5,pl); s.r(hx-1,hy-3,16,1,ph)
        for x,h in ((cx-23,7),(cx-17,5),(cx+15,6),(cx+21,8)): s.r(x,by+1-h,2,h,"8a5a3a")
    else:           # lõi phát sáng
        s.r(cx-9,by+8,18,15,"4a1a22"); s.r(cx-7,by+9,14,13,"c8501e"); s.r(cx-5,by+11,10,9,"ffb03c"); s.r(cx-2,by+13,5,5,"fff3c0")
        for a,b,w,h in ((cx-16,by+11,7,1),(cx+9,by+13,8,1),(cx-13,by+19,4,1),(cx+9,by+20,5,1),(cx-1,by+3,1,5)): s.r(a,b,w,h,"ff7a3c")
    return s.outline().im
W4=[(2,0,-2,3),(0,1,0,0),(-2,3,2,0),(0,0,0,1)]
sheet=Image.new("RGBA",(BW*8,BH*2))
for r in (0,1):
    f=[brute(r,-(i%2),W4[i],"walk") for i in range(4)]+[brute(r,0,(0,0,0,0),"up"),brute(r,3,(0,0,0,0),"slam"),brute(r,1,(3,0,-3,2),"charge"),brute(r,0,(0,0,0,0),"dazed")]
    for i,x in enumerate(f): sheet.paste(x,(i*BW,r*BH))
sheet.save(OUT+"/brute.png")
# biểu tượng xưởng 16x16: medkit, giáp, lựu đạn, súng, máy phát, cứu thương, PC, TF
def shop(k):
    s=S(16,16)
    if k==0: s.r(2,5,12,8,"efe9dc"); s.r(5,3,6,2,"b9b2a0"); s.r(7,6,2,6,"d8323a"); s.r(5,8,6,2,"d8323a")
    if k==1: s.r(3,3,10,9,"5f7f9a"); s.r(5,12,6,2,"5f7f9a"); s.r(6,3,4,2,"15131c"); s.r(3,3,3,9,"7fa3c0"); s.r(5,8,6,1,"3e5a72")
    if k==2: s.r(4,6,8,8,"5d7a3c"); s.r(5,5,6,10,"5d7a3c"); s.r(5,6,2,6,"7f9f52"); s.r(6,3,4,2,"98a2b0"); s.r(10,2,3,1,"f0c04a"); s.r(12,3,1,3,"f0c04a")
    if k==3: s.r(1,6,14,3,"7c879c"); s.r(1,8,6,2,"6b4a33"); s.r(8,9,3,4,"4d5566"); s.r(12,5,2,1,"e04a52"); s.r(4,9,2,3,"6b4a33")
    if k==4: s.r(3,5,10,9,"74858e"); s.r(5,3,6,3,"93a5ae"); s.r(6,6,4,4,"6ff2d0"); s.r(4,11,8,1,"c29a35")
    if k==5: s.r(7,3,2,10,"7bd88f"); s.r(3,7,10,2,"7bd88f"); s.r(12,2,2,1,"fff4c4"); s.r(2,12,2,1,"fff4c4")
    if k==6: s.r(4,3,8,10,"f0c04a"); s.r(3,5,10,6,"f0c04a"); s.r(6,5,4,1,"8a6420"); s.r(6,5,1,6,"8a6420"); s.r(9,5,1,3,"8a6420"); s.r(6,8,4,1,"8a6420")
    if k==7: s.r(2,5,12,8,"6fb7e8"); s.r(2,5,12,2,"a5dcff"); s.r(6,8,4,3,"2b5f86"); s.r(6,3,4,2,"4d88b0")
    return s.outline().im
a=Image.new("RGBA",(128,16)); [a.paste(shop(k),(k*16,0)) for k in range(8)]; a.save(OUT+"/shop.png")
# 0.5: đồ dùng được, khung 32x72: cầu dao tắt/bật, cột có điện/hỏng, hộp điện nghỉ/mở, cần kéo, bàn chế tạo, bàn nâng cấp
def fixt(k):
    s=S(32,72); b=70
    if k<2:
        s.r(9,b-32,14,30,"59626f"); s.r(9,b-32,14,2,"87909b"); s.r(11,b-28,10,18,"22282e"); s.r(9,b-6,14,4,"3b414b")
        c="ff7a4a" if k==0 else "7bd88f"; s.r(12,b-9,8,2,c)
        if k==0: s.r(15,b-20,2,9,"98a2b0"); s.r(13,b-13,6,4,"e04a52")
        else: s.r(15,b-26,2,9,"98a2b0"); s.r(13,b-28,6,4,"7bd88f")
    if k in(2,3):
        w="8a6038" if k==2 else "5b4836"; h="a8784a" if k==2 else "6e5a46"; top=b-66 if k==2 else b-46
        s.r(14,top,5,b-top-2,w); s.r(14,top,2,b-top-2,h); s.r(11,b-6,11,4,"59626f"); s.r(11,b-6,11,1,"87909b")
        if k==2:
            s.r(4,b-60,25,3,w); s.r(4,b-60,25,1,h); s.r(7,b-50,19,3,w)
            for x in(5,11,20,26): s.r(x,b-64,2,4,"cfe9f2")
            s.r(13,b-44,7,9,"4d5566"); s.r(14,b-42,5,2,"8fe6ff"); s.r(12,b-30,9,5,"c29a35"); s.r(15,b-29,3,3,"2f2d31")
        else: s.r(12,top-2,3,4,w); s.r(17,top-1,2,3,h); s.r(3,b-8,8,3,h); s.r(22,b-11,7,3,w); s.r(15,b-34,3,8,"2a211c")
    if k in(4,5):
        s.r(5,b-36,22,34,"4f6a5a"); s.r(5,b-36,22,3,"7fa08c"); s.r(5,b-6,22,4,"33463b"); s.r(8,b-30,16,12,"1c2420")
        c="ffcf5a" if k==5 else "4a5046"; s.r(10,b-22,12,2,"3f4a44"); s.r(15,b-28,2,7,c); s.r(18,b-28,4,3,"7dffa8" if k==5 else "39443d")
        s.r(9,b-15,3,3,"e04a52" if k==4 else "ffcf5a"); s.r(14,b-15,3,3,c); s.r(19,b-15,3,3,c); s.r(12,b-10,8,2,"c29a35")
    if k==6:
        s.r(7,b-16,18,14,"6a6f78"); s.r(7,b-16,18,2,"98a1aa"); s.r(7,b-5,18,3,"4a5058"); s.r(9,b-11,14,3,"c29a35"); s.r(12,b-11,3,3,"2f2d31"); s.r(18,b-11,3,3,"2f2d31")
        s.r(15,b-32,3,17,"98a2b0"); s.r(13,b-37,7,7,"e04a52"); s.r(14,b-36,2,2,"ff9a94")
    if k==7:
        s.r(1,b-20,30,8,"a8763e"); s.r(1,b-20,30,2,"c99654"); s.r(2,b-12,3,10,"7d5229"); s.r(27,b-12,3,10,"7d5229"); s.r(5,b-6,22,2,"7d5229")
        s.r(5,b-26,9,6,"efe9dc"); s.r(8,b-25,2,4,"d8323a"); s.r(7,b-24,4,2,"d8323a"); s.r(17,b-25,5,5,"5d7a3c"); s.r(18,b-27,2,2,"98a2b0"); s.r(24,b-28,2,8,"98a2b0"); s.r(23,b-29,5,3,"6a6f78")
    if k==8:
        s.r(1,b-20,30,8,"59626f"); s.r(1,b-20,30,2,"98a1aa"); s.r(2,b-12,3,10,"3b414b"); s.r(27,b-12,3,10,"3b414b")
        s.r(5,b-38,20,17,"22282e"); s.r(6,b-37,18,13,"2b5f86"); s.r(8,b-34,8,1,"a5dcff"); s.r(8,b-31,12,1,"6fb7e8"); s.r(8,b-28,5,1,"6fb7e8"); s.r(18,b-35,3,3,"7bd88f"); s.r(13,b-21,4,2,"22282e")
    return s.outline().im
a=Image.new("RGBA",(32*9,72)); [a.paste(fixt(k),(k*32,0)) for k in range(9)]; a.save(OUT+"/fixtures.png")
# băng chuyền 32x32 (2 ô ngang để trượt vòng, 2 hàng: mép trên, mép dưới)
s=S(32,32); s.r(0,0,32,32,"33363e")
for x in range(0,32,8): s.r(x,3,1,26,"26282f"); s.r(x+1,3,1,26,"3e424b")
for x in (0,16):
    for i in range(5): s.r(x+4+i,11+i,3,1,"8a7a4a"); s.r(x+4+i,20-i,3,1,"8a7a4a")
s.r(0,0,32,3,"6a6f78"); s.r(0,0,32,1,"98a1aa"); s.r(0,29,32,3,"4a5058")
s.im.save(OUT+"/belt.png")
# chùm sáng đèn pin, chĩa sang phải từ mép trái
yy,xx=np.mgrid[0:256,0:256]; dx=xx+.5; dy=yy-127.5; r=np.hypot(dx,dy)/256; an=np.abs(np.arctan2(dy,dx)); v=np.clip(1-r,0,1)**.9*np.clip(1-(an/.5)**2,0,1)*np.clip(dx/14,0,1)
Image.fromarray(np.dstack([np.full((256,256,3),255,np.uint8),(v*255).astype(np.uint8)])).save(OUT+"/cone.png")
# 0.6: thêm hàng zombie phun axit (5) và Kẻ vồ (6) vào zombies.png
def spitter(bob,l,mode):
    s=S(FW,FH); sk,ss="8fa86a","68804a"; by=13+bob
    s.r(8+l[0],21,3,5-l[1],"3a4030"); s.r(13+l[2],21,3,5-l[3],"3a4030"); s.r(7,by,9,8,"4f5a3a"); s.r(7,by+6,9,2,"3a4429"); s.r(9,by+1,5,5,"a8e83c"); s.r(10,by+2,2,2,"f0ffb0")
    s.r(14,by+1,5,2,sk); s.r(5,by+2,3,5,ss)
    hx=8+(2 if mode==2 else -1 if mode==1 else 0); hy=2+bob; s.r(hx,hy+1,9,9,sk); s.r(hx+1,hy,7,11,sk); s.r(hx,hy+7,3,3,ss); w=5 if mode else 3
    s.r(hx+4,hy+6,5,w,"26380f"); s.r(hx+5,hy+7,4,w-1,"a8e83c"); s.r(hx+4,hy+2,2,2,"d8f25a"); s.r(hx+7,hy+2,2,2,"d8f25a"); s.r(hx+1,hy+1,2,2,"a8e83c")
    if mode==1: s.r(hx+2,hy+9,7,4,"a8e83c")
    if mode==2: s.r(hx+9,hy+6,5,3,"d8f25a")
    return s.outline().im
def leaper(bob,l,mode):
    s=S(FW,FH); sk,ss="6d6f9a","4a4c72"
    if mode==2: # đang bay, dang tay
        s.r(3,13,13,6,sk); s.r(3,17,10,2,ss); s.r(0,15,5,2,ss); s.r(1,18,5,2,ss); s.r(15,9,7,2,sk); s.r(16,18,6,2,sk); s.r(21,8,2,4,"e8dcc4"); s.r(21,17,2,4,"e8dcc4"); hx,hy=13,10
    else:
        d=3 if mode==1 else 0; s.r(5+l[0],20,3,6-l[1],ss); s.r(14+l[2],20,3,6-l[3],ss); s.r(4,14+d+bob,13,6,sk); s.r(4,18+d+bob,13,2,ss); [s.r(5+i*3,13+d+bob,1,2,"c8c4dc") for i in range(4)]
        s.r(16,19+d//2,3,5,sk); s.r(17,24,4,2,"e8dcc4"); hx,hy=13,9+d+bob
    s.r(hx,hy,8,7,sk); s.r(hx+1,hy-1,6,9,sk); s.r(hx+3,hy+2,2,2,"ff4ad0"); s.r(hx+6,hy+2,2,2,"ff4ad0"); s.r(hx+2,hy+5,6,3 if mode else 2,"2a0f24"); [s.r(hx+3+i*2,hy+5,1,1,"e8dcc4") for i in range(3)]
    return s.outline().im
z7=Image.new("RGBA",(FW*6,FH*7)); z7.paste(big,(0,0))
for r,fn in ((5,spitter),(6,leaper)):
    f=[fn(-(i%2),RUN[i],0) for i in range(4)]+[fn(1,(0,0,0,0),1),fn(0,(1,0,-1,1),2)]
    for i,x in enumerate(f): z7.paste(x,(i*FW,r*FH))
z7.save(OUT+"/zombies.png")
# Kẻ bọc thép 56x64, 7 khung: đi x4, giơ búa, lao, choáng
def elite(bob,l,mode):
    s=S(56,64); sk,ss="7f8a62","5b6446"; m,d,h="6a737e","454c55","9aa5b0"; by=29+bob+(3 if mode=="daze" else 0)
    s.r(18+l[0],49,8,13-l[1],"3a3640"); s.r(30+l[2],49,8,13-l[3],"3a3640"); s.r(17+l[0],59-l[1],10,3,d); s.r(30+l[2],59-l[3],10,3,d)
    s.r(15,by,26,21,sk); s.r(15,by+15,26,6,ss); s.r(12,by+3,6,12,ss)
    s.r(15,by+3,5,9,"7d2430"); s.r(16,by+4,2,5,"c0313c")      # lưng hở
    s.r(24,by-2,19,22,m); s.r(24,by-2,19,3,h); s.r(24,by+17,19,3,d); s.r(33,by-2,2,22,d); [s.r(x,y,2,2,h) for x in(26,39) for y in(by+3,by+13)]; s.r(26,by+8,15,3,"c29a35"); s.r(29,by+8,3,3,"2f2d31"); s.r(35,by+8,3,3,"2f2d31")
    hx=24+(5 if mode=="rush" else 0); hy=by-13+(3 if mode in("rush","daze") else 0); s.r(hx,hy,14,13,sk); s.r(hx+3,hy-2,13,12,m); s.r(hx+3,hy-2,13,2,h); s.r(hx+8,hy+3,8,2,"ff5a3a" if mode!="daze" else "4a3a3a"); s.r(hx+6,hy+9,9,3,d)
    if mode=="up": s.r(38,by-16,6,18,sk); s.r(33,by-26,17,11,d); s.r(33,by-26,17,3,h); s.r(9,by-8,6,12,ss)
    elif mode=="rush": s.r(40,by-4,9,26,m); s.r(47,by-6,4,30,h); s.r(40,by+18,9,4,d); s.r(9,by+4,6,12,ss)
    else: s.r(41,by+3,6,14,sk); s.r(39,by+15,12,9,d); s.r(39,by+15,12,2,h); s.r(9,by+4,6,13,ss)
    if mode=="daze": [s.r(hx+x,hy-7+y,2,2,"ffe88a") for x,y in((0,0),(8,-3),(15,1))]
    return s.outline().im
W5=[(1,0,-2,3),(0,1,0,0),(-2,3,1,0),(0,0,0,1)]
f=[elite(-(i%2),W5[i],"walk") for i in range(4)]+[elite(0,(0,)*4,"up"),elite(1,(3,0,-3,2),"rush"),elite(0,(0,)*4,"daze")]
a=Image.new("RGBA",(56*7,64)); [a.paste(x,(i*56,0)) for i,x in enumerate(f)]; a.save(OUT+"/elite.png")
# vật phẩm thêm: lựu đạn, áo giáp, linh kiện, thẻ
b=Image.new("RGBA",(98,14)); b.paste(Image.open(OUT+"/items.png"),(0,0))
s=S(14,14); s.r(4,5,7,7,"5d7a3c"); s.r(5,4,5,9,"5d7a3c"); s.r(5,5,2,5,"7f9f52"); s.r(6,2,3,2,"98a2b0"); s.r(9,1,3,1,"f0c04a"); b.paste(s.outline().im,(42,0))
s=S(14,14); s.r(3,2,8,8,"5f7f9a"); s.r(4,10,6,2,"5f7f9a"); s.r(6,2,2,2,"15131c"); s.r(3,2,2,8,"7fa3c0"); s.r(5,7,5,1,"3e5a72"); b.paste(s.outline().im,(56,0))
s=S(14,14); s.r(4,2,6,10,"98a2b0"); s.r(2,4,10,6,"98a2b0"); s.r(3,3,2,2,"98a2b0"); s.r(9,3,2,2,"98a2b0"); s.r(3,9,2,2,"98a2b0"); s.r(9,9,2,2,"98a2b0"); s.r(5,5,4,4,"22282e"); s.r(6,6,2,2,"7be0ff"); s.r(4,2,6,1,"c8ced8"); b.paste(s.outline().im,(70,0))
s=S(14,14); s.r(1,3,12,8,"4ec46a"); s.r(1,3,12,2,"8dff9f"); s.r(2,6,4,3,"f0c04a"); s.r(8,6,4,1,"1f5a2e"); s.r(8,8,3,1,"1f5a2e"); b.paste(s.outline().im,(84,0)); b.save(OUT+"/items.png")
# đồ dùng thêm: bàn máy, nút dập, màn hình mã, bàn phím cổng, trạm điện tắt/bật
def fixt2(k):
    s=S(32,72); b=70
    if k==0:
        s.r(1,b-22,30,10,"59626f"); s.r(1,b-22,30,2,"98a1aa"); s.r(2,b-12,28,10,"3b414b"); s.r(5,b-9,8,5,"22282e"); s.r(17,b-9,10,2,"c29a35"); s.r(9,b-36,14,14,"454c55"); s.r(11,b-34,10,10,"22282e"); s.r(14,b-31,4,4,"7be0ff"); s.r(24,b-30,3,8,"98a2b0"); s.r(23,b-33,5,4,"e04a52")
    if k==1:
        s.r(10,b-18,12,16,"59626f"); s.r(10,b-18,12,2,"98a1aa"); s.r(7,b-26,18,9,"c29a35"); s.r(7,b-26,18,2,"f0c04a"); s.r(11,b-31,10,6,"d8323a"); s.r(12,b-31,8,2,"ff8a80"); s.r(8,b-4,16,3,"3b414b")
    if k==2:
        s.r(4,b-40,24,20,"3f4a44"); s.r(4,b-40,24,2,"7fa08c"); s.r(6,b-37,20,14,"0f2416"); [s.r(8+i*4,b-32,3,5,"8dff9f") for i in range(4)]; s.r(8,b-26,12,1,"4ec46a"); s.r(13,b-20,6,14,"33463b"); s.r(8,b-6,16,4,"3f4a44")
    if k==3:
        s.r(8,b-34,16,26,"59626f"); s.r(8,b-34,16,2,"98a1aa"); s.r(10,b-31,12,5,"0f2416"); s.r(11,b-30,7,2,"ffcf5a"); [s.r(10+x*4,b-24+y*4,3,3,"c8ced8") for x in range(3) for y in range(3)]; s.r(13,b-8,6,6,"3b414b")
    if k>=4:
        c="ffcf5a" if k==5 else "4a5046"; s.r(3,b-46,26,44,"4a5a6a"); s.r(3,b-46,26,3,"8aa0b4"); s.r(3,b-6,26,4,"2f3a46"); s.r(6,b-41,20,14,"1c2228"); s.r(8,b-38,3,8,"ff5a5a"); s.r(12,b-38,3,8,"5ab4ff"); s.r(16,b-38,3,8,"ffd84a"); s.r(20,b-38,3,8,"7bd88f")
        s.r(8,b-23,16,14,"2f3a46"); s.r(14,b-22,5,5,c); s.r(12,b-18,5,3,c); s.r(13,b-15,4,4,c); s.r(5,b-52,4,6,"cfe9f2"); s.r(23,b-52,4,6,"cfe9f2"); s.r(25,b-24,2,2,"7dffa8" if k==5 else "e04a52")
    return s.outline().im
a=Image.new("RGBA",(32*15,72)); a.paste(Image.open(OUT+"/fixtures.png"),(0,0)); [a.paste(fixt2(k),((9+k)*32,0)) for k in range(6)]; a.save(OUT+"/fixtures.png")
# Maestro Velvet 48x48, 4 khung: nói (ngậm), nói (mở), cười, cau mày
def velvet(k):
    s=S(48,48); bg="1d1430"; s.r(0,0,48,48,bg)
    for y in range(0,48,2): s.r(0,y,48,1,"241a3a")
    for i,x in enumerate((2,8,38,44)): s.r(x,0,3,48,"4a1f3f"); s.r(x,0,1,48,"6a2c55")     # rèm sân khấu
    s.r(8,40,32,8,"5a2a78"); s.r(6,43,36,5,"5a2a78"); s.r(8,40,32,1,"8a4ab0"); s.r(6,43,3,5,"3f1c56"); s.r(20,37,9,11,"efe6da"); s.r(22,40,5,3,"d8323a"); s.r(19,40,3,4,"d8323a"); s.r(27,40,3,4,"d8323a"); s.r(24,43,1,5,"b9ac9c")
    s.r(12,41,3,7,"c9a23a"); s.r(34,41,3,7,"c9a23a")
    sk,ss,sl="e9d3c4","c4a294","f8eae0"
    s.r(14,18,20,18,sk); s.r(16,36,16,3,sk); s.r(14,30,4,6,ss); s.r(16,37,15,2,ss); s.r(13,22,2,7,ss); s.r(33,22,2,7,sk); s.r(28,28,5,4,sl)
    s.r(12,14,3,14,"2a1a24"); s.r(33,14,3,12,"2a1a24"); s.r(12,26,2,5,"2a1a24")
    s.r(8,13,32,3,"15101c"); s.r(13,1,22,13,"241a30"); s.r(13,1,22,2,"3d2c50"); s.r(13,10,22,3,"b03a78"); s.r(29,3,3,8,"3d2c50"); s.r(30,6,2,6,"5fe3f0"); s.r(31,2,1,5,"5fe3f0")
    # nửa mặt nạ vàng bên trái
    s.r(14,18,11,10,"d9b04a"); s.r(14,18,11,1,"f6dc8a"); s.r(14,27,9,2,"a87c26"); s.r(12,17,3,4,"d9b04a"); s.r(16,21,7,4,"15101c"); s.r(19,22,2,2,"ff4a6a" if k!=2 else "ffb0c0"); s.r(16,19,1,1,"fff3c0"); s.r(21,26,1,1,"a87c26")
    # mắt phải, lông mày
    if k==2: s.r(27,23,6,1,"2a1a24"); s.r(27,22,1,1,"2a1a24"); s.r(32,22,1,1,"2a1a24"); s.r(27,19,6,1,"2a1a24")
    else: s.r(27,21,6,4,"ffffff"); s.r(29,21,3,4,"6a3aa0"); s.r(30,22,1,2,"15101c"); s.r(27,20,6,1,"2a1a24")
    if k==3: s.r(26,18,3,1,"2a1a24"); s.r(28,19,5,1,"2a1a24"); s.r(27,21,6,1,sk)
    elif k!=2: s.r(27,17,6,1,"2a1a24"); s.r(32,18,1,1,"2a1a24")
    s.r(24,24,2,5,ss); s.r(25,28,2,1,ss)
    # ria và miệng
    s.r(18,30,5,1,"2a1a24"); s.r(26,30,5,1,"2a1a24"); s.r(17,29,1,1,"2a1a24"); s.r(31,29,1,1,"2a1a24"); s.r(16,28,1,1,"2a1a24"); s.r(32,28,1,1,"2a1a24")
    if k==0: s.r(20,33,9,1,"7a2a3a"); s.r(29,32,1,1,"7a2a3a")
    if k==1: s.r(20,32,9,4,"4a1220"); s.r(21,32,7,1,"ffffff"); s.r(22,35,5,1,"c84a5a")
    if k==2: s.r(18,31,13,4,"4a1220"); s.r(19,31,11,2,"ffffff"); s.r(20,35,9,1,"4a1220"); s.r(22,34,5,1,"c84a5a")
    if k==3: s.r(20,34,9,1,"7a2a3a"); s.r(19,35,1,1,"7a2a3a"); s.r(29,35,1,1,"7a2a3a")
    # micro vàng
    s.r(36,30,7,7,"6a6f78"); s.r(37,29,5,9,"6a6f78"); s.r(37,30,2,3,"c8ced8"); s.r(36,34,7,1,"d9b04a"); s.r(38,38,4,10,"2a2430"); s.r(35,41,9,5,sk); s.r(35,43,9,1,ss)
    return s.im
a=Image.new("RGBA",(192,48)); [a.paste(velvet(k),(k*48,0)) for k in range(4)]; a.save(OUT+"/velvet.png")
# 0.7: hàng zombie tha đồ (7) và Kẻ nhả tơ (8); đồ dùng: lồng khóa/mở, cần gạt tự do/đang giữ, van nghỉ/sáng
def thief(bob,l,mode):
    s=S(FW,FH); sk,ss="9aaa7c","6f8058"; by=14+bob
    s.r(8+l[0],21,3,5-l[1],"4a3a2a"); s.r(13+l[2],21,3,5-l[3],"4a3a2a"); s.r(8,by,8,8,"7a5a34"); s.r(8,by+5,8,2,"5a4024"); s.r(5,by-2,4,8,"3f5f7a"); s.r(5,by-2,4,1,"6f9fc0"); s.r(4,by+1,2,4,ss); s.r(14,by+1,4,2,sk)
    hx,hy=9,4+bob; s.r(hx,hy+1,8,8,sk); s.r(hx+1,hy,6,10,sk); s.r(hx,hy,8,3,"3a2a1c"); s.r(hx-2,hy+1,2,3,"3a2a1c"); s.r(hx+4,hy+4,2,2,"ffffff"); s.r(hx+7,hy+4,1,2,"ffffff"); s.r(hx+5,hy+7,3,1,"5a2030")
    return s.outline().im
def webber(bob,l,mode):
    s=S(FW,FH); sk,ss="b8b0c4","857c96"; by=13+bob
    for i,(x,d) in enumerate(((3,0),(6,1),(15,1),(18,0))): s.r(x+l[i%4]//2,18+d,2,8-d-(l[1] if i%2 else 0),ss)
    s.r(5,by+2,14,7,sk); s.r(4,by+4,16,4,sk); s.r(5,by+7,14,2,ss); s.r(9,by+3,6,3,"e8e4f0")
    hx=9+(2 if mode==2 else 0); hy=3+bob; s.r(hx,hy+2,9,8,sk); s.r(hx+1,hy+1,7,10,sk); [s.r(hx+x,hy+y,2,2,"c04aff") for x,y in((3,3),(6,3),(4,6),(7,6))]
    if mode: s.r(hx+6,hy+8,5,4,"f2eefc"); s.r(hx+7,hy+9,3,2,"ffffff")
    return s.outline().im
z9=Image.new("RGBA",(FW*6,FH*9)); z9.paste(z7,(0,0))
for r,fn in ((7,thief),(8,webber)):
    f=[fn(-(i%2),RUN[i],0) for i in range(4)]+[fn(1,(0,0,0,0),1),fn(0,(1,0,-1,1),2)]
    for i,x in enumerate(f): z9.paste(x,(i*FW,r*FH))
z9.save(OUT+"/zombies.png")
def fixt3(k):
    s=S(32,72); b=70
    if k<2:
        s.r(2,b-8,28,6,"3b414b"); s.r(2,b-8,28,1,"6a737e"); s.r(2,b-38,28,3,"59626f"); s.r(2,b-38,28,1,"98a1aa")
        if k==0: s.r(11,b-24,10,14,"22282e"); s.r(13,b-22,6,10,"7be0ff"); s.r(14,b-21,2,8,"e6fbff"); [s.r(x,b-36,2,29,"87909b") for x in range(3,30,5)]; s.r(13,b-20,7,6,"c29a35"); s.r(15,b-18,3,2,"2f2d31")
        else: [s.r(x,b-36,2,29,"87909b") for x in (3,28)]; s.r(0,b-34,3,24,"59626f"); s.r(29,b-34,3,24,"59626f")
    if k in(2,3):
        s.r(8,b-14,16,12,"59626f"); s.r(8,b-14,16,2,"98a1aa"); s.r(11,b-9,10,3,"c29a35"); s.r(14,b-17,4,4,"2f2d31")
        if k==2: s.r(15,b-34,3,18,"98a2b0"); s.r(13,b-38,7,6,"7be0ff"); s.r(14,b-37,2,2,"e6fbff")
        else: s.r(17,b-22,3,6,"98a2b0"); s.r(20,b-25,3,5,"98a2b0"); s.r(22,b-29,7,6,"7dffa8"); s.r(23,b-28,2,2,"e6ffee")
    if k>=4:
        c,h=("d8323a","ff8a80") if k==5 else ("8a4a42","b06a5e"); s.r(13,b-30,6,28,"6a737e"); s.r(13,b-30,2,28,"9aa5b0"); s.r(9,b-6,14,4,"454c55"); s.r(10,b-14,12,4,"454c55")
        s.r(6,b-46,20,18,c); s.r(4,b-42,24,10,c); s.r(6,b-46,20,2,h); s.r(11,b-42,10,10,"15131c"); s.r(14,b-46,4,18,c); s.r(4,b-39,24,4,c); s.r(14,b-39,4,4,"f0c04a")
    return s.outline().im
a=Image.new("RGBA",(32*21,72)); a.paste(Image.open(OUT+"/fixtures.png"),(0,0)); [a.paste(fixt3(k),((15+k)*32,0)) for k in range(6)]; a.save(OUT+"/fixtures.png")
# 0.9: bốn khẩu súng 30x9, gốc xoay tại (4,4)
def gun(k):
    s=S(30,9)
    if k==0: s.r(1,3,5,3,"6b4a33"); s.r(5,2,9,3,"4d5566"); s.r(5,2,9,1,"7c879c"); s.r(14,3,6,1,"7c879c"); s.r(9,5,2,3,"353b48"); s.r(5,5,2,2,"6b4a33")
    if k==1: s.r(1,3,5,3,"8a4f2e"); s.r(5,2,4,3,"59626f"); s.r(9,2,12,1,"98a2b0"); s.r(9,3,12,1,"59626f"); s.r(12,4,5,2,"8a4f2e"); s.r(12,4,5,1,"b5713f"); s.r(5,5,2,2,"6b4a33")
    if k==2: s.r(2,3,3,1,"59626f"); s.r(5,2,8,3,"2f7d78"); s.r(5,2,8,1,"5fc4bc"); s.r(13,3,4,1,"98a2b0"); s.r(9,5,2,3,"232a33"); s.r(6,5,2,2,"232a33"); s.r(12,5,1,2,"232a33")
    if k==3: s.r(1,3,6,3,"4f5d3a"); s.r(6,3,9,2,"66784a"); s.r(15,3,12,1,"7c879c"); s.r(27,2,1,3,"7c879c"); s.r(7,1,7,1,"353b48"); s.r(13,1,1,1,"7be0ff"); s.r(8,2,1,1,"353b48"); s.r(12,2,1,1,"353b48"); s.r(9,5,2,2,"353b48"); s.r(6,5,2,2,"4f5d3a")
    return s.outline().im
a=Image.new("RGBA",(120,9)); [a.paste(gun(k),(k*30,0)) for k in range(4)]; a.save(OUT+"/guns.png")
# biểu tượng túi đồ 16x16: 3 nguyên liệu, 4 loại đạn, Medkit, lựu đạn, bẫy gai, mìn, giáp nặng, balo, tạ
def bagi(k):
    s=S(16,16)
    if k==0: s.r(2,8,7,5,"8d7a6c"); s.r(3,7,5,1,"b09a88"); s.r(8,4,5,6,"98a2b0"); s.r(8,4,5,1,"c8ced8"); s.r(10,6,1,2,"4d5566"); s.r(4,10,2,1,"a4552f"); s.r(9,11,5,2,"6e5a4c")
    if k==1: s.r(3,4,10,9,"2f7d4a"); s.r(3,4,10,1,"5fc47e"); s.r(6,6,4,4,"232a33"); s.r(7,7,2,1,"7be0ff"); [s.r(x,2,1,2,"f0c04a") for x in (4,7,10)]; [s.r(x,13,1,2,"f0c04a") for x in (5,8,11)]; s.r(4,11,3,1,"f0c04a")
    if k==2: s.r(6,2,4,3,"c8ced8"); s.r(5,2,6,1,"efe9dc"); s.r(6,5,4,2,"8fb8c8"); s.r(4,7,8,6,"a8e83c"); s.r(5,6,6,1,"8fb8c8"); s.r(3,9,10,4,"a8e83c"); s.r(5,8,2,2,"e4ffa0"); s.r(9,10,2,2,"6fa81e")
    if 3<=k<=6:
        c,d,n,w,h={3:("f0c04a","a97f22",4,2,8),4:("d8424a","8f242c",3,3,8),5:("6fd0c8","2f7d78",5,1,6),6:("c8ced8","66784a",2,3,11)}[k]
        for i in range(n):
            x=int(8-(n*(w+1)-1)/2)+i*(w+1); s.r(x,14-h,w,h,c); s.r(x,12,w,2,d); s.r(x,14-h,1,h-2,"fff4c4")
    if k==7: s.r(2,5,12,8,"efe9dc"); s.r(5,3,6,2,"b9b2a0"); s.r(7,6,2,6,"d8323a"); s.r(5,8,6,2,"d8323a")
    if k==8: s.r(4,6,8,8,"5d7a3c"); s.r(5,5,6,10,"5d7a3c"); s.r(5,6,2,6,"7f9f52"); s.r(6,3,4,2,"98a2b0"); s.r(10,2,3,1,"f0c04a"); s.r(12,3,1,3,"f0c04a")
    if k==9:
        s.r(2,11,12,3,"59626f"); s.r(2,11,12,1,"7c879c")
        for x in (3,7,11): s.r(x,6,2,5,"c8ced8"); s.r(x,4,1,2,"efe9dc")
    if k==10: s.r(3,8,10,5,"4d5566"); s.r(2,10,12,3,"4d5566"); s.r(3,8,10,1,"7c879c"); s.r(6,5,4,3,"353b48"); s.r(7,5,2,2,"e04a52"); s.r(4,11,8,1,"f0c04a")
    if k==11: s.r(2,3,12,9,"4a5260"); s.r(5,12,6,2,"4a5260"); s.r(6,3,4,2,"15131c"); s.r(2,3,3,9,"8d97a6"); s.r(5,6,6,1,"d9762b"); s.r(5,9,6,1,"8d97a6"); s.r(1,3,2,4,"8d97a6"); s.r(13,3,2,4,"59626f")
    if k==12: s.r(4,4,8,10,"8a5a33"); s.r(4,4,8,2,"b57c48"); s.r(5,9,6,4,"6b4327"); s.r(7,9,2,1,"f0c04a"); s.r(6,2,4,2,"6b4327"); s.r(2,7,2,6,"6b4327"); s.r(12,7,2,6,"6b4327")
    if k==13: s.r(3,7,10,7,"59626f"); s.r(4,6,8,1,"7c879c"); s.r(3,7,2,7,"7c879c"); s.r(6,3,4,1,"98a2b0"); s.r(5,4,1,2,"98a2b0"); s.r(10,4,1,2,"98a2b0"); s.r(7,9,2,3,"efe9dc")
    return s.outline().im
a=Image.new("RGBA",(16*14,16)); [a.paste(bagi(k),(k*16,0)) for k in range(14)]; a.save(OUT+"/bag.png")
# vật phẩm thêm: 3 đống nguyên liệu; ô thứ 11 để trống cho thùng đồ
b=Image.new("RGBA",(154,14)); b.paste(Image.open(OUT+"/items.png"),(0,0))
s=S(14,14); s.r(1,7,6,5,"8d7a6c"); s.r(2,6,4,1,"b09a88"); s.r(6,3,5,6,"98a2b0"); s.r(6,3,5,1,"c8ced8"); s.r(8,5,1,2,"4d5566"); s.r(7,9,5,3,"6e5a4c"); s.r(3,9,2,1,"a4552f"); b.paste(s.outline().im,(98,0))
s=S(14,14); s.r(2,3,10,8,"2f7d4a"); s.r(2,3,10,1,"5fc47e"); s.r(5,5,4,4,"232a33"); s.r(6,6,2,1,"7be0ff"); [s.r(x,1,1,2,"f0c04a") for x in (3,6,9)]; [s.r(x,11,1,2,"f0c04a") for x in (4,7,10)]; b.paste(s.outline().im,(112,0))
s=S(14,14); s.r(5,1,4,3,"c8ced8"); s.r(5,4,4,2,"8fb8c8"); s.r(3,6,8,6,"a8e83c"); s.r(2,8,10,4,"a8e83c"); s.r(4,7,2,2,"e4ffa0"); s.r(8,9,2,2,"6fa81e"); b.paste(s.outline().im,(126,0)); b.save(OUT+"/items.png")
# thùng đồ 26x22
s=S(26,22); s.r(2,6,22,14,"4f5d3a"); s.r(2,6,22,5,"66784a"); s.r(2,6,22,1,"8a9e66"); s.r(2,11,22,1,"353f27"); s.r(4,6,3,14,"3d4a2c"); s.r(19,6,3,14,"3d4a2c"); s.r(11,9,4,5,"f0c04a"); s.r(12,11,2,2,"8a6420"); s.r(4,18,18,1,"3d4a2c"); s.outline().im.save(OUT+"/chest.png")
# thiết bị thêm: bẫy gai chờ/đâm, mìn
def dev2(k):
    s=S(20,20)
    if k<2:
        s.r(1,14,18,4,"59626f"); s.r(1,14,18,1,"7c879c"); s.r(2,16,16,1,"353b48")
        for x in (2,6,10,14): s.r(x,12 if k==0 else 6,2,2 if k==0 else 8,"c8ced8"); s.r(x,11 if k==0 else 4,1,1 if k==0 else 2,"efe9dc")
        if k: s.r(2,6,2,2,"a8323a"); s.r(10,6,2,2,"a8323a")
    else: s.r(4,13,12,4,"4d5566"); s.r(3,15,14,3,"4d5566"); s.r(4,13,12,1,"7c879c"); s.r(8,10,4,3,"353b48"); s.r(9,10,2,2,"e04a52"); s.r(5,16,10,1,"f0c04a")
    return s.outline().im
a=Image.new("RGBA",(140,20)); a.paste(Image.open(OUT+"/devices.png"),(0,0)); [a.paste(dev2(k),((4+k)*20,0)) for k in range(3)]; a.save(OUT+"/devices.png")
# 0.9.1: hàng Kẻ mặc giáp vụn (9): zombie khoác tôn, đội mũ hàn
def plated(bob,l,mode):
    s=S(FW,FH); sk,ss="8d9a78","667256"; by=13+bob
    s.r(7+l[0],21,4,5-l[1],"3b3f4a"); s.r(13+l[2],21,4,5-l[3],"3b3f4a"); s.r(7+l[0],22,4,2,"7c879c"); s.r(13+l[2],22,4,2,"7c879c")
    s.r(5,by,13,9,"59626f"); s.r(5,by,13,2,"98a2b0"); s.r(6,by+3,5,5,"7c879c"); s.r(12,by+4,5,4,"6e5a4c"); s.r(12,by+4,5,1,"a4552f"); s.r(8,by+5,1,1,"353b48"); s.r(15,by+6,1,1,"353b48"); s.r(5,by+8,13,1,"353b48")
    ax=2 if mode==2 else -2 if mode==1 else 0
    s.r(16+ax,by+1,6,3,"7c879c"); s.r(21+ax,by+1,2,3,sk); s.r(3,by+2,3,6,"7c879c"); s.r(3,by+7,3,2,ss)
    hx=8+(2 if mode==2 else -1 if mode==1 else 0); hy=2+bob; s.r(hx,hy+3,10,8,sk); s.r(hx,hy+9,8,2,ss); s.r(hx-1,hy,11,6,"59626f"); s.r(hx-1,hy,11,2,"98a2b0"); s.r(hx+3,hy+3,7,2,"15131c"); s.r(hx+5,hy+3,2,1,"ffb03c"); s.r(hx+8,hy+3,1,1,"ffb03c"); s.r(hx-1,hy+6,2,4,"59626f"); s.r(hx+5,hy+8,4,2 if mode else 1,"3a1420")
    return s.outline().im
z10=Image.new("RGBA",(FW*6,FH*10)); z10.paste(z9,(0,0))
for i,x in enumerate([plated(-(i%2),RUN[i],0) for i in range(4)]+[plated(1,(0,0,0,0),1),plated(0,(1,0,-1,1),2)]): z10.paste(x,(i*FW,9*FH))
z10.save(OUT+"/zombies.png")
# 1.0: tài liệu, bản vẽ, mẫu vật (khung 11, 13, 14 của items.png; 12 để trống cho két) và két khóa
b=Image.new("RGBA",(210,14)); b.paste(Image.open(OUT+"/items.png"),(0,0))
s=S(14,14); s.r(2,2,9,10,"d8c79a"); s.r(3,1,9,10,"f4ead0"); s.r(4,3,6,1,"8a7a5a"); s.r(4,5,7,1,"8a7a5a"); s.r(4,7,5,1,"8a7a5a"); s.r(8,8,3,2,"c0313c"); b.paste(s.outline().im,(154,0))
s=S(14,14); s.r(1,2,12,9,"2d62a8"); s.r(1,2,12,1,"6fa8e8"); s.r(1,2,1,9,"6fa8e8"); s.r(3,5,7,1,"dff0ff"); s.r(3,5,1,3,"dff0ff"); s.r(6,7,4,1,"dff0ff"); s.r(9,5,1,3,"dff0ff"); s.r(11,2,2,9,"1f4a82"); s.r(11,2,1,9,"9cc8f4"); b.paste(s.outline().im,(182,0))
s=S(14,14); s.r(5,1,4,2,"98a2b0"); s.r(4,3,6,9,"c9a6e8"); s.r(5,4,4,7,"8d3fc0"); s.r(5,3,4,2,"e8dcf4"); s.r(6,6,2,2,"ffd0ff"); s.r(4,3,1,8,"f0e4fa"); b.paste(s.outline().im,(196,0)); b.save(OUT+"/items.png")
s=S(24,26); s.r(2,3,20,19,"4d5566"); s.r(2,3,20,2,"7c879c"); s.r(2,3,2,19,"667085"); s.r(4,6,16,14,"39404e"); s.r(5,7,14,12,"59626f"); s.r(9,10,6,6,"232a33"); s.r(10,11,4,4,"98a2b0"); s.r(11,9,2,8,"c8ced8"); s.r(8,12,8,2,"c8ced8"); s.r(17,9,1,3,"7be0ff"); s.r(17,14,1,3,"f0c04a"); s.r(3,22,4,2,"232a33"); s.r(17,22,4,2,"232a33"); s.outline().im.save(OUT+"/safe.png")

# Hình của khu vực 2, Đầm Lầy Độc. Chạy sau art.py. Dùng: python3 tools/swamp.py assets/img
from PIL import Image
import random, sys
OUT=sys.argv[1]
def C(h): return tuple(int(h[i:i+2],16) for i in (0,2,4))+(255,)
OL=C("15131c")
class S:
    def __init__(s,w,h): s.im=Image.new("RGBA",(w,h)); s.w,s.h=w,h
    def r(s,x,y,w,h,c):
        for j in range(y,y+h):
            for i in range(x,x+w):
                if 0<=i<s.w and 0<=j<s.h: s.im.putpixel((i,j),C(c))
    def e(s,cx,cy,rx,ry,c):   # hình bầu dục
        for j in range(int(cy-ry),int(cy+ry)+1):
            for i in range(int(cx-rx),int(cx+rx)+1):
                if ((i-cx)/max(rx,.1))**2+((j-cy)/max(ry,.1))**2<=1 and 0<=i<s.w and 0<=j<s.h: s.im.putpixel((i,j),C(c))
    def outline(s):
        a=s.im.copy()
        for y in range(s.h):
            for x in range(s.w):
                if a.getpixel((x,y))[3]==0 and any(0<=x+dx<s.w and 0<=y+dy<s.h and a.getpixel((x+dx,y+dy))[3] for dx,dy in((1,0),(-1,0),(0,1),(0,-1))): s.im.putpixel((x,y),OL)
        return s
FW,FH=24,28; RUN=[(1,0,-1,2),(0,1,0,0),(-1,2,1,0),(0,0,0,1)]
# ---------- Zombie đầm lầy: da sũng nước, bùn ngập tới gối, rong rêu bám trên người ----------
Z=[dict(sk="6f8f7a",ss="4c6a5a",top="4a4438",ts="363128",wet="8fb09a",kind=0),dict(sk="8c9a6e",ss="65734c",top="c0892e",ts="8c6120",wet="aebb8c",kind=1),dict(sk="6a8690",ss="4a626c",top="3c5248",ts="2b3c35",wet="92adb6",kind=2)]
def swamp(p,bob,l,mode):
    s=S(FW,FH); sk,ss=p["sk"],p["ss"]; bx=7; by=14+bob; lean=2 if mode==2 else -1 if mode==1 else 0
    for x,dx,up in ((8,l[0],l[1]),(13,l[2],l[3])):   # chân, bùn bám
        s.r(x+dx,21,4,5-up,"4a4a3c"); s.r(x+dx,23-up//2,4,3,"33291d"); s.r(x+dx-(1 if up==0 else 0),25-up,5,1,"241c14")
    s.r(bx,by,10,8,p["top"]); s.r(bx,by+6,10,2,p["ts"]); s.r(bx,by,2,8,p["ts"])
    if p["kind"]==0: s.r(bx+4,by+2,4,4,sk); s.r(bx+5,by+3,2,1,"7d2430"); s.r(bx+4,by+5,3,1,"c9c2a4"); s.r(bx+4,by+3,1,1,"c9c2a4")   # lộ xương sườn
    if p["kind"]==1: s.r(bx+4,by,2,8,"e8c65a"); s.r(bx,by+4,10,1,"e8e0c0")                                                            # áo công nhân có vạch phản quang
    if p["kind"]==2: s.r(bx+1,by,2,7,"6a8a5a"); s.r(bx+7,by+1,2,6,"6a8a5a"); s.r(bx+3,by+6,5,2,"55704a")                              # yếm lội nước
    ay=by+1 if mode==0 else by-3 if mode==1 else by+1; al=6 if mode!=2 else 8
    s.r(bx+7,ay,al,2,sk); s.r(bx+6+al,ay,2,3,p["wet"]); s.r(bx+6,ay+3,al-1,2,ss); s.r(bx+8,ay+2,1,2,"4f7a3a"); s.r(bx+11,ay+2,1,1,"4f7a3a")
    hx=7+lean; hy=4+bob; s.r(hx,hy+2,10,8,sk); s.r(hx+1,hy+1,8,10,sk); s.r(hx,hy+8,3,2,ss); s.r(hx+1,hy+2,3,1,p["wet"])
    if p["kind"]!=1:   # rong rủ trên đầu
        s.r(hx,hy,9,3,"3f6a35"); s.r(hx-1,hy+2,2,6,"3f6a35"); s.r(hx+3,hy,2,1,"6a9a4a"); s.r(hx,hy+7,1,3,"6a9a4a"); s.r(hx+6,hy+2,1,2,"3f6a35")
    else: s.r(hx-1,hy,11,3,"d8b23a"); s.r(hx-1,hy,11,1,"f0d468"); s.r(hx+8,hy+2,4,1,"b08a24"); s.r(hx+2,hy+1,2,2,"6a5418")                 # mũ bảo hộ
    c="c8f25a" if mode==0 else "ff6a3a"; s.r(hx+5,hy+4,2,2,c); s.r(hx+8,hy+4,2,2,c); s.r(hx+4,hy+8,5,1 if mode==0 else 2,"2a1a1a"); s.r(hx+5,hy+9 if mode==0 else hy+10,1,2,"5a7a3a"); s.r(hx+2,hy+5,2,2,"7d2430")
    return s.outline().im
def runner(bob,l,mode):   # nhanh: gầy, sống lưng gai, chạy bốn chi
    s=S(FW,FH); sk,ss="7fae9c","527a6c"; by=14+bob; ln=3 if mode==2 else 0
    s.r(5+l[0],20,2,6-l[1],ss); s.r(9+l[2],20,2,6-l[3],sk); s.r(4+l[0],25-l[1],4,1,"241c14"); s.r(9+l[2],25-l[3],4,1,"241c14")
    s.r(3,by+2,11,5,sk); s.r(8,by,6,6,sk); s.r(3,by+6,9,1,ss); [s.r(4+i*3,by+(0 if i<2 else -1),1,2,"d8e0c8") for i in range(4)]; s.r(5,by+4,5,1,ss); s.r(6,by+3,1,3,ss)
    s.r(13,by+4,2+ln,5-ln,ss); s.r(15+ln,by+7-ln*2,5,2,sk); s.r(19+ln,by+7-ln*2,2,1,"e8dcc4"); s.r(19+ln,by+9-ln*2,2,1,"e8dcc4"); s.r(4,by+7,2,3,"3f6a35")
    hx=12+ln//2; hy=7+bob; s.r(hx,hy,9,7,sk); s.r(hx+1,hy-1,7,9,sk); s.r(hx,hy+5,3,2,ss); s.r(hx-2,hy-1,4,2,"3f6a35"); s.r(hx-3,hy,2,5,"3f6a35")
    s.r(hx+4,hy+2,2,2,"ff5a3a"); s.r(hx+7,hy+2,2,2,"ff5a3a"); s.r(hx+3,hy+5,6,2 if mode else 1,"1a1014"); [s.r(hx+4+i*2,hy+5,1,1,"e8e0cc") for i in range(3)]; return s.outline().im
def spore(bob,l,mode):   # Kẻ Mang Bào Tử: nấm mọc phủ người, bụng là túi khí
    s=S(FW,FH); g="e6ff7a" if mode else "9adf4a"; h="ffffd0" if mode else "d8ff8a"; w=1 if mode else 0; by=12+bob
    s.r(7+l[0],22,4,4-l[1],"3a3c2c"); s.r(13+l[2],22,4,4-l[3],"3a3c2c"); s.r(6+l[0],25-l[1],5,1,"241c14"); s.r(13+l[2],25-l[3],5,1,"241c14")
    s.e(12,by+5,8+w,6+w,"5d7050"); s.e(12,by+9,7+w,3,"46583c"); s.e(12.5,by+5,5+w,4+w,g); s.e(11,by+4,2,1.6,h); s.r(15,by+7,2,2,h); s.r(9,by+7,1,1,"5fae2a"); s.r(14,by+3,1,1,"5fae2a")
    for x,y,r in ((4,by-1,3),(20,by,2),(5,by+4,2)): s.e(x,y,r,1.6,"b0623a"); s.r(x-1,y-1,1,1,"f0c49a"); s.r(x,y+1,1,2,"d8c8a8")                       # mũ nấm
    s.r(8,by-8,8,8,"74875e"); s.r(9,by-9,6,9,"74875e"); s.r(8,by-3,3,2,"566846"); s.e(11.5,by-9,5.5,2.4,"c0703f"); s.r(8,by-10,2,1,"f0c49a"); s.r(13,by-10,1,1,"f0c49a"); s.r(6,by-8,12,1,"8a4a28")
    s.r(11,by-5,2,2,"ffd84a"); s.r(14,by-5,2,2,"ffd84a"); s.r(11,by-2,5,1 if not mode else 2,"2f2a1a"); return s.outline().im
def spitter(bob,l,mode):  # Kẻ Phun Độc: cổ phình, ống dẫn cắm vào lưng
    s=S(FW,FH); sk,ss="a3a05e","7a7742"; by=13+bob
    s.r(8+l[0],21,3,5-l[1],"3f3c2a"); s.r(13+l[2],21,3,5-l[3],"3f3c2a"); s.r(7+l[0],25-l[1],4,1,"241c14"); s.r(13+l[2],25-l[3],4,1,"241c14")
    s.r(7,by,9,8,"6a5a34"); s.r(7,by+6,9,2,"4e4226"); s.r(4,by-3,4,10,"59626f"); s.r(4,by-3,4,1,"98a2b0"); s.r(5,by-1,2,6,"9adf4a"); s.r(7,by-2,3,1,"98a2b0"); s.r(14,by+1,5,2,sk); s.r(10,by+3,4,2,"4e4226")
    hx=8+(2 if mode==2 else -1 if mode==1 else 0); hy=2+bob; s.r(hx,hy+1,9,9,sk); s.r(hx+1,hy,7,10,sk); s.r(hx,hy+7,2,3,ss); s.r(hx+1,hy,3,2,"3f6a35")
    s.e(hx+5,hy+(12 if mode!=1 else 11),4+(1 if mode==1 else 0),3+(1.5 if mode==1 else 0),"9adf4a"); s.r(hx+3,hy+11,2,1,"e4ffa0"); w=5 if mode==2 else 2
    s.r(hx+4,hy+6,5,w,"2a2410"); s.r(hx+4,hy+2,2,2,"ff8a3a"); s.r(hx+7,hy+2,2,2,"ff8a3a")
    if mode==2: s.r(hx+8,hy+6,6,4,"c8ff6a"); s.r(hx+12,hy+7,3,2,"e4ffa0")
    return s.outline().im
def lurker(bob,l,mode):  # Kẻ Vùi Bùn: nửa người trên trồi khỏi vũng bùn, hai tay dài
    s=S(FW,FH); m,d,h="5a4630","3d2f20","8a6e4a"; up=0 if mode==0 else 3 if mode==1 else 0
    s.e(12,24,10,3,d); s.e(12,23.5,8,2,m); s.r(4,23,3,1,h); s.r(16,24,3,1,h); by=12+bob-up
    s.r(7,by,10,24-by,m); s.r(7,by,2,24-by,d); s.r(14,by+2,1,6,h); s.r(9,by+4,2,6,d)
    if mode==1: s.r(2,by-6,3,12,m); s.r(19,by-6,3,12,m); s.r(1,by-9,5,4,h); s.r(18,by-9,5,4,h)
    elif mode==2: s.r(15,by+5,8,3,m); s.r(21,by+3,3,6,h); s.r(2,by+4,5,3,m); s.r(1,by+6,3,4,h)
    else: s.r(3,by+3,4,3,m); s.r(2,by+5,3,7,m); s.r(1,by+11,4,2,h); s.r(17,by+3,3,3,m); s.r(19,by+5,3,7,m); s.r(19,by+11,4,2,h)
    s.r(7,by-8,10,9,m); s.r(8,by-9,8,10,m); s.r(7,by-3,2,3,d); s.r(9,by-9,3,1,h); s.r(8,by-10,2,3,"3f6a35"); s.r(14,by-9,1,4,"3f6a35"); s.r(11,by-5,2,2,"ffd84a"); s.r(14,by-5,2,2,"ffd84a"); s.r(10,by-2,6,2 if mode else 1,"1a120c"); s.r(11,by-2,1,1,"e8dcc4"); s.r(14,by-2,1,1,"e8dcc4"); return s.outline().im
def goo(bob,l,mode,bare):  # Kẻ Nhầy: người bọc trong khối nhầy; bị đốt thì còn trơ xương cháy sém
    s=S(FW,FH); by=12+bob; lx=1 if mode==2 else 0
    if bare:
        sk,ss="8a5a4a","5e3a32"; s.r(8+l[0],20,3,6-l[1],ss); s.r(13+l[2],20,3,6-l[3],ss); s.r(7,by,10,9,sk); s.r(7,by+7,10,2,ss); s.r(9,by+2,6,1,"2a1a1a"); s.r(9,by+4,6,1,"2a1a1a"); s.r(16+lx,by+1,5,2,sk); s.r(4,by+1,3,6,ss)
        hx=8+lx; hy=3+bob; s.r(hx,hy,9,9,sk); s.r(hx,hy+7,3,2,ss); s.r(hx+1,hy,3,2,"2a1a1a"); s.r(hx+4,hy+3,2,2,"ffd84a"); s.r(hx+7,hy+3,2,2,"ffd84a"); s.r(hx+4,hy+6,5,2 if mode else 1,"1a0c0c"); s.r(6,by+8,2,3,"6fcf9a"); s.r(15,by+8,1,4,"6fcf9a"); return s.outline().im
    g,d,h="5fc48a","3a8a5e","b0f0c4"; w=[0,1,0,-1][RUN.index(l)] if l in RUN else (2 if mode==2 else -1)
    s.e(12,18,9+w*.6,8,g); s.e(12,24,10+w*.6,2.5,d); s.e(12,11+bob,6.5,7,g); s.e(16+lx*2,17,5+lx,3,g); s.e(6,18,3,4,d)
    s.r(9,by+1,7,8,"3f6a52"); s.r(10,by-6,7,7,"4a7a60"); s.r(10,by+3,5,1,"2c4a3a"); s.r(10,by+5,5,1,"2c4a3a"); s.r(10,20,2,4,"3f6a52"); s.r(14,20,2,4,"3f6a52")
    s.r(13,by-4,2,2,"f0ff9a"); s.r(16,by-4,2,2,"f0ff9a"); s.r(12,by-1,5,1 if not mode else 3,"17301f")
    for x,y,a in ((7,7+bob,3),(6,14,2),(18,14,1),(14,5+bob,2),(9,23,3)): s.r(x,y,a,1,h)
    s.r(4,21+(l[0]%2),1,4,g); s.r(20,20+(l[2]%2),1,5,g); return s.outline().im
sheet=Image.new("RGBA",(FW*6,FH*10))
def six(fn): return [fn(-(i%2),RUN[i],0) for i in range(4)]+[fn(1,(0,0,0,0),1),fn(0,(1,0,-1,1),2)]
rows={0:lambda *a:swamp(Z[0],*a),1:lambda *a:swamp(Z[1],*a),2:lambda *a:swamp(Z[2],*a),3:runner,4:spore,5:spitter,6:lurker,8:lambda *a:goo(*a,True),9:lambda *a:goo(*a,False)}
for r,fn in rows.items():
    for i,x in enumerate(six(fn)): sheet.paste(x,(i*FW,r*FH))
sheet.save(OUT+"/zombies2.png")
# ---------- Kẻ Tái Sinh 64x64: đi x4, giơ tay, phun, choáng, nằm; hàng 1 còn nhầy, hàng 2 bị đốt ----------
def reviver(bob,l,mode,burnt):
    s=S(64,64); sk,ss,sl=("7a8a5a","55643e","a8b87c") if not burnt else ("8a5240","5e342a","c0704a"); g,gh="5fc48a","b0f0c4"
    if mode=="lie":
        s.e(32,54,25,7,"3d2f20" if not burnt else "2a1a16"); s.e(32,52,21,6,sk); s.r(14,46,26,9,sk); s.r(14,52,26,3,ss); s.e(47,49,7,6,sk); s.r(48,47,3,2,"2a1a1a"); s.r(8,51,8,4,ss); s.r(24,47,10,1,"7d2430"); s.r(28,45,1,5,"7d2430")
        if not burnt: s.e(26,45,6,3,g); s.e(40,47,5,3,g); s.r(24,43,4,1,gh); s.r(20,55,2,4,g); s.r(42,54,2,5,g)
        return s.outline().im
    by=22+bob+(4 if mode=="daze" else 0); cx=32
    s.r(cx-13+l[0],46,10,14-l[1],ss); s.r(cx+3+l[2],46,10,14-l[3],ss); s.r(cx-15+l[0],58-l[1],13,3,"33291d"); s.r(cx+3+l[2],58-l[3],13,3,"33291d")
    s.r(cx-15,by+2,30,24,sk); s.r(cx-17,by+6,34,14,sk); s.r(cx-15,by+2,30,3,sl); s.r(cx-15,by+20,30,6,ss)
    # nhiều cánh tay mọc lộn xộn, vết khâu
    def arm(x,y,h,c=sk): s.r(x,y,8,h,c); s.r(x-2,y+h-3,12,8,c); s.r(x-2,y+h+3,12,2,ss); [s.r(x-1+i*4,y+h+5,2,2,"e8dcc4") for i in range(3)]
    if mode=="up": s.r(cx-25,by-16,9,22,sk); s.r(cx-28,by-24,14,10,sk); s.r(cx-28,by-24,14,2,sl); s.r(cx+16,by-16,9,22,sk); s.r(cx+14,by-24,14,10,sk); s.r(cx+14,by-24,14,2,sl)
    elif mode=="spray": arm(cx-26,by+6,14,ss); s.r(cx+13,by+10,14,7,sk); s.r(cx+25,by+7,6,12,sk)
    else: arm(cx-27,by+6+(2 if l[0]>0 else 0),16); arm(cx+19,by+6+(2 if l[2]>0 else 0),16)
    s.r(cx-20,by-3,5,9,ss); s.r(cx-22,by-7,5,6,sk); s.r(cx+10,by-8,4,11,ss); s.r(cx+9,by-12,6,5,sk)                      # hai cánh tay thừa trên vai
    for x,y,w,h in ((cx-8,by+6,1,12),(cx-10,by+8,5,1),(cx-10,by+12,5,1),(cx-10,by+16,5,1),(cx+5,by+14,9,1),(cx+7,by+12,1,5),(cx+11,by+12,1,5)): s.r(x,y,w,h,"3a1c20")
    hx=cx-7+(5 if mode=="spray" else 0); hy=by-11+(3 if mode=="daze" else 0); s.r(hx,hy,15,14,sk); s.r(hx+1,hy-1,13,2,sl); s.r(hx,hy+10,15,4,ss); s.r(hx+4,hy+9,10,5 if mode in("up","spray") else 3,"1a1014"); [s.r(hx+5+i*3,hy+9,1,2,"e8dcc4") for i in range(3)]
    e="4a3a2a" if mode=="daze" else "ffd84a"; s.r(hx+4,hy+4,2,2,e); s.r(hx+8,hy+3,3,3,e); s.r(hx+12,hy+5,2,2,e)       # ba con mắt
    if not burnt:   # lớp nhầy phủ vai, ngực, chảy xuống
        s.e(cx-9,by+3,9,4,g); s.e(cx+9,by+4,8,4,g); s.e(cx,by+16,9,4,g); s.r(cx-13,by+1,6,1,gh); s.r(cx+6,by+2,5,1,gh); s.r(cx-4,by+14,5,1,gh); s.r(hx+1,hy-2,8,4,g); s.r(hx+2,hy-2,3,1,gh)
        for x,h in ((cx-16,8),(cx-11,5),(cx+2,6),(cx+13,9)): s.r(x,by+6,2,h+(l[0]%2),g)
        if mode=="spray": s.r(hx+13,hy+9,7,5,g); s.r(hx+18,hy+10,3,2,gh)
    else: [s.r(x,y,w,1,"ffb04a") for x,y,w in ((cx-12,by+9,4),(cx+2,by+7,6),(cx-5,by+19,5),(cx+9,by+18,4))]
    if mode=="daze": [s.r(hx+x,hy-7+y,2,2,"ffe88a") for x,y in((0,0),(8,-3),(15,1))]
    return s.outline().im
W5=[(1,0,-2,3),(0,1,0,0),(-2,3,1,0),(0,0,0,1)]; O=(0,)*4
a=Image.new("RGBA",(64*8,128))
for r in (0,1):
    for i,x in enumerate([reviver(-(i%2),W5[i],"walk",r) for i in range(4)]+[reviver(0,O,"up",r),reviver(0,(2,0,-2,1),"spray",r),reviver(0,O,"daze",r),reviver(0,O,"lie",r)]): a.paste(x,(i*64,r*64))
a.save(OUT+"/reviver.png")
# ---------- Sàn và vật cản ----------
random.seed(21)
def floor(k):
    s=S(16,16); s.r(0,0,16,16,"4c5148")
    for _ in range(20): s.r(random.randrange(16),random.randrange(16),1,1,random.choice(["454a41","555b4f","414a3a"]))
    s.r(0,15,16,1,"3a3f37"); s.r(15,0,1,16,"3a3f37"); s.r(7,0,1,15,"444940")
    if k==1:
        x,y=2,3
        for _ in range(12): s.r(x,y,1,1,"2c302a"); x+=random.choice([0,1,1]); y+=random.choice([0,1,1])
        s.r(3,10,3,2,"4f6a3a")
    if k==2: s.e(8,8,6,4,"33402f"); s.e(7,7,4,2,"4d6a48"); s.r(6,6,2,1,"8fb07a")
    if k==3:
        s.r(1,1,13,13,"23281f"); [s.r(i,2,1,11,"5a5a44") for i in range(2,14,3)]; s.r(1,1,13,1,"6a6a50")
    if k==4: [s.r(x,y,1,1,"b0a038" if (x+y)//4%2 else "2f2d31") for y in range(4,12) for x in range(16)]
    if k==5:
        for _ in range(8): x,y=random.randrange(14),random.randrange(13); s.r(x,y,2,1,"5b7a42"); s.r(x+1,y-1,1,2,"6f9450")
    return s.im
t=Image.new("RGBA",(96,16)); [t.paste(floor(k),(k*16,0)) for k in range(6)]; t.save(OUT+"/floor2.png")
def wall(face):
    s=S(16,28); s.r(0,0,16,28,"4f5a52"); s.r(0,0,16,1,"73806f"); 
    for _ in range(16): s.r(random.randrange(16),random.randrange(16),1,1,"465048")
    [s.r(random.randrange(14),random.randrange(2,12),2,1,"5b7a42") for _ in range(4)]
    if face:
        s.r(0,14,16,2,"7d8a76"); s.r(0,16,16,12,"39403a")
        for y in range(16,28,4):
            s.r(0,y+3,16,1,"292e29"); [s.r(x,y,1,3,"292e29") for x in range(0 if (y//4)%2 else 4,16,8)]
        s.r(0,16,16,1,"20241f"); s.r(3,16,2,7,"4f6f3a"); s.r(4,22,1,3,"4f6f3a"); s.r(11,16,1,5,"4f6f3a"); s.r(8,24,1,4,"6f9f3a")
    return s.im
def stump():
    s=S(16,28); s.r(3,14,10,12,"5a4632"); s.r(1,23,14,4,"4a3826"); s.r(3,14,2,11,"745a3e"); s.r(7,16,1,9,"3f3020"); s.r(10,17,1,8,"3f3020"); s.e(8,13,5,2.4,"8a6e4a"); s.e(8,13,3,1.2,"6a5236"); s.r(4,4,2,10,"5a4632"); s.r(2,3,3,2,"5a4632"); s.r(3,1,1,3,"5a4632"); s.r(11,9,2,5,"5a4632"); s.r(12,20,3,2,"5b7a42"); s.r(2,22,4,1,"5b7a42"); return s.outline().im
def barrel(c,d,l,m): 
    s=S(16,28); s.r(3,9,10,17,c); s.r(4,8,8,19,c); s.r(4,8,8,4,l); s.r(5,9,6,2,d); s.r(3,15,10,1,d); s.r(3,21,10,1,d); s.r(4,12,2,14,l); s.r(11,12,2,14,d); s.r(6,17,4,3,m); return s.outline().im
def pump():
    s=S(16,28); s.r(1,8,14,18,"4a5a52"); s.r(1,8,14,2,"7a8f82"); s.e(8,15,5,4.5,"23302a"); s.e(8,15,3,2.6,"9adf4a"); s.r(7,14,1,1,"e4ffa0"); s.r(2,2,3,8,"6a7a72"); s.r(11,4,3,6,"6a7a72"); s.r(2,2,12,2,"8a9a90"); s.r(3,22,10,2,"2f3a34"); s.r(12,20,2,6,"a4552f"); return s.outline().im
w=[wall(0),wall(1),stump(),barrel("5a6a3a","3f4c28","7a8c52","2a3018"),barrel("4a5a6a","33414e","70879a","20262c"),pump()]
a=Image.new("RGBA",(96,28)); [a.paste(x,(i*16,0)) for i,x in enumerate(w)]; a.save(OUT+"/props2.png")
# thùng dầu, túi bào tử, ổ (sống, đang cháy, đã rụi), thuyền
s=S(18,26); s.r(3,5,12,18,"c0402c"); s.r(4,4,10,20,"c0402c"); s.r(4,4,10,4,"e8704a"); s.r(6,5,6,2,"4a1a14"); s.r(3,11,12,1,"7a2418"); s.r(3,18,12,1,"7a2418"); s.r(4,8,2,14,"e8704a"); s.r(13,8,2,14,"7a2418"); s.r(8,12,3,5,"ffd24a"); s.r(9,11,1,2,"ffd24a"); s.r(9,14,1,2,"fff3c0"); s.outline().im.save(OUT+"/oil.png")
a=Image.new("RGBA",(40,24))
for k in range(2):
    s=S(20,24); s.r(8,14,4,8,"6a4a34"); s.r(5,20,10,2,"4f3626"); s.e(10,10,6+k,7,"8fbf4a"); s.e(9,8,3,3,"d8ff8a"); s.r(12,13,2,2,"5f8f2a"); s.r(5,11,1,4,"5f8f2a"); s.r(10,2,1,2,"b0623a"); a.paste(s.outline().im,(k*20,0))
a.save(OUT+"/pod.png")
def nest(k):
    s=S(56,48); c,d,h=[("7a4a52","54303a","b07078"),("a8503a","6e2c24","ffb04a"),("2f2826","1f1a19","4a403c")][k]
    if k==2: s.e(28,38,24,7,d); s.e(28,35,17,7,c); s.r(16,30,3,7,h); s.r(36,28,2,8,h); s.r(26,26,3,8,d); [s.r(x,y,2,1,"ff7a3a") for x,y in ((20,36),(33,38),(27,33))]; return s.outline().im
    s.e(28,37,25,8,d); s.e(28,28,20,16,c); s.e(28,24,14,11,h if k else "8f5a62"); s.e(28,26,12,10,c)
    for x,y,r in ((17,25,5),(38,27,6),(27,16,5),(28,34,5)): s.e(x,y,r,r*.9,d); s.e(x,y,r-2,(r-2)*.9,"9adf4a" if k==0 else "ffe07a"); s.r(int(x)-1,int(y)-2,1,1,"f0ffc0")
    for x,y,l in ((6,36,8),(12,41,9),(44,38,9),(36,42,8)): s.r(x,y,l,2,"8a5a4a"); s.r(x+l//2,y+2,2,3,"8a5a4a")
    for x,h2 in ((15,7),(23,9),(33,8),(41,6)): s.r(x,37,2,h2-3,"5fc48a")
    return s.outline().im
a=Image.new("RGBA",(168,48)); [a.paste(nest(k),(k*56,0)) for k in range(3)]; a.save(OUT+"/nest.png")
def boat(k):
    s=S(80,48); c,d,h=[("8a6038","5f4024","b5834e"),("8a6038","5f4024","b5834e"),("4a3a30","2f2420","5f4c40")][k]
    s.e(40,26,37,17,d); s.e(40,23,37,16,c); s.e(40,23,33,12.5,"6a4828" if k<2 else "2f2420"); [s.r(10+i*8,13 if 1<i<6 else 16,1,20 if 1<i<6 else 14,d) for i in range(8)]
    s.r(20,14,3,18,h); s.r(56,14,3,18,h); s.r(34,12,12,20,c); s.r(34,12,12,2,h); s.r(36,16,8,8,"2f3a34"); s.r(38,18,4,3,"8dffcf" if k<2 else "4a5046"); s.r(39,2,2,11,"98a2b0"); s.r(36,0,8,4,"ffcf5a" if k==1 else "8a7a4a")
    s.r(5,24,6,2,h); s.r(69,24,6,2,h); s.r(26,18,6,6,"c0402c"); s.r(26,18,6,2,"e8704a"); s.r(49,20,5,8,"59626f"); s.r(49,20,5,1,"98a2b0")
    if k==1: s.r(14,20,7,5,"15131c"); s.r(60,18,6,4,"15131c"); s.r(30,29,6,3,"15131c")
    return s.outline().im
a=Image.new("RGBA",(240,48)); [a.paste(boat(k),(k*80,0)) for k in range(3)]; a.save(OUT+"/boat.png")
# ---------- Đồ dùng được, khung 32x72 ----------
def fix(k):
    s=S(32,72); b=70
    if k<3:   # tủ bình lọc: đóng, đang có sự cố, trống
        s.r(5,b-36,22,34,"5a6a62"); s.r(5,b-36,22,3,"8aa094"); s.r(5,b-6,22,4,"39463f"); s.r(8,b-31,16,20,"1c2420" if k else "46564e")
        if k==0: s.r(15,b-31,2,20,"39463f"); s.r(12,b-22,2,5,"98a2b0"); s.r(18,b-22,2,5,"98a2b0"); s.r(9,b-29,14,3,"8dffcf")
        if k==1: s.r(12,b-28,8,16,"8fd8e8"); s.r(12,b-28,8,3,"59626f"); s.r(12,b-15,8,3,"59626f"); s.r(14,b-24,2,7,"e8fbff"); s.r(9,b-34,3,2,"ff5a4a")
        if k==2: s.r(10,b-14,12,2,"39463f"); s.r(12,b-24,1,6,"39463f"); s.r(19,b-26,1,6,"39463f")
        s.r(3,b-10,3,6,"5b7a42"); s.r(24,b-38,3,5,"5b7a42")
    if k in (3,4):   # tay quay cửa
        s.r(9,b-26,14,24,"59626f"); s.r(9,b-26,14,2,"98a1aa"); s.r(9,b-5,14,3,"3b414b"); s.e(16,b-17,7,7,"c29a35" if k==3 else "7bd88f"); s.e(16,b-17,4.5,4.5,"59626f"); s.r(15,b-24,2,14,"c29a35" if k==3 else "7bd88f"); s.r(9,b-18,14,2,"c29a35" if k==3 else "7bd88f"); s.r(14,b-19,4,4,"2f2d31")
    if k in (5,6):   # máy lọc khí, ba ngăn
        s.r(2,b-46,28,44,"4a5a6a"); s.r(2,b-46,28,3,"8aa0b4"); s.r(2,b-6,28,4,"2f3a46"); s.r(5,b-40,22,18,"1c2228"); [s.r(6+i*7,b-38,6,14,"2f3a46") for i in range(3)]
        s.e(16,b-14,6,6,"1c2228"); s.e(16,b-14,4,4,"8dffcf" if k==6 else "39463f"); s.r(8,b-54,5,8,"6a7a86"); s.r(19,b-54,5,8,"6a7a86"); s.r(8,b-54,5,2,"98a2b0"); s.r(19,b-54,5,2,"98a2b0"); s.r(25,b-18,3,3,"ff5a4a" if k==5 else "7bd88f")
    if k in (7,8):   # bánh xe mở cổng
        c="d8a838" if k==7 else "6a7a72"; s.r(12,b-16,8,14,"59626f"); s.r(9,b-5,14,3,"3b414b"); s.e(16,b-26,11,11,c); s.e(16,b-26,8.5,8.5,"232a26"); s.r(15,b-37,2,22,c); s.r(5,b-27,22,2,c); s.e(16,b-26,3,3,"98a2b0"); s.r(8,b-34,3,1,"f0d880" if k==7 else "8a9a92")
    if k>=9:   # trụ điện: tắt sửa được, đã chạy, hỏng hẳn
        c={9:"ffcf5a",10:"8dffcf",11:"3a3f3a"}[k]; s.r(8,b-10,16,8,"3b4540"); s.r(8,b-10,16,2,"6a7a72"); s.r(12,b-56,8,47,"5a6a62"); s.r(12,b-56,2,47,"82968a"); s.r(10,b-58,12,4,"39463f"); s.r(11,b-66,10,9,c); s.r(13,b-64,3,4,"ffffff" if k==10 else c); s.r(9,b-32,14,12,"2f3a34"); s.r(11,b-30,4,3,c); s.r(17,b-30,4,3,c if k!=11 else "5e2a24"); s.r(11,b-25,10,2,"1c2420")
        [s.r(13,b-52+i*6,6,1,"39463f") for i in range(3)]
        if k==11: s.r(18,b-54,3,6,"15131c"); s.r(10,b-22,5,5,"15131c")
        s.r(4,b-4,6,2,"23281f"); s.r(22,b-3,8,2,"23281f")
    return s.outline().im
a=Image.new("RGBA",(32*12,72)); [a.paste(fix(k),(k*32,0)) for k in range(12)]; a.save(OUT+"/fixtures2.png")
# ---------- Vật phẩm: mỗi phòng một món phải mang (ô 5) ----------
base=Image.new("RGBA",(224,14)); base.paste(Image.open(OUT+"/items.png"),(0,0))
s=S(14,14); s.r(4,4,7,9,"3a2f3c"); s.r(3,6,9,6,"3a2f3c"); s.r(5,2,5,3,"98a2b0"); s.r(4,7,3,3,"8a5ab0"); s.r(8,9,2,2,"c08a3a"); s.r(6,5,2,1,"6a5a70"); base.paste(Image.new("RGBA",(14,14)),(126,0)); base.paste(s.outline().im,(126,0))   # dầu đặc
s=S(14,14); s.e(7,9,5.5,3.6,"5fc48a"); s.e(7,6,3.2,3.4,"5fc48a"); s.r(4,5,2,2,"b0f0c4"); s.r(9,9,2,1,"b0f0c4"); s.r(3,11,8,1,"3a8a5e"); base.paste(s.outline().im,(210,0))
s=S(14,14); s.r(4,5,7,7,"c0402c"); s.r(5,4,5,9,"c0402c"); s.r(5,5,2,5,"ff9a5a"); s.r(6,2,3,2,"98a2b0"); s.r(9,1,3,1,"f0c04a"); s.r(7,7,2,4,"ffe07a"); base.paste(Image.new("RGBA",(14,14)),(42,0)); base.paste(s.outline().im,(42,0))   # lựu đạn lửa
def load(k):
    s=S(14,14)
    if k==0: s.r(4,2,6,10,"8fd8e8"); s.r(4,1,6,2,"59626f"); s.r(4,11,6,2,"59626f"); s.r(5,4,2,6,"e8fbff"); s.r(8,5,1,5,"4aa0b8")
    if k==1: s.r(3,3,8,10,"c0402c"); s.r(3,3,8,2,"e8704a"); s.r(3,7,8,1,"7a2418"); s.r(6,8,2,3,"ffd24a"); s.r(4,4,1,8,"e8704a"); s.r(5,1,4,2,"98a2b0")
    if k==2: s.r(4,4,6,8,"4a5a6a"); s.r(5,5,4,6,"8dffcf"); s.r(6,6,2,3,"ffffff"); s.r(5,1,4,1,"98a2b0"); s.r(4,2,1,2,"98a2b0"); s.r(9,2,1,2,"98a2b0"); s.r(3,12,8,1,"2f3a46")
    return s.outline().im
for k in range(3): b=base.copy(); b.paste(Image.new("RGBA",(14,14)),(70,0)); b.paste(load(k),(70,0)); b.save(OUT+"/items%d.png"%(6+k))
b=Image.new("RGBA",(224,14)); b.paste(Image.open(OUT+"/items.png"),(0,0)); b.crop((0,0,224,14)).save(OUT+"/items.png")
# ---------- Súng phun lửa, biểu tượng túi, xưởng ----------
s=S(30,9); s.r(1,3,6,3,"6b4a33"); s.r(6,2,8,4,"59626f"); s.r(6,2,8,1,"98a2b0"); s.r(14,3,7,2,"7c879c"); s.r(21,2,2,4,"c29a35"); s.r(8,6,5,2,"c0402c"); s.r(8,6,5,1,"e8704a"); s.r(23,3,2,2,"ffb04a")
g=Image.open(OUT+"/guns.png").convert("RGBA").crop((0,0,120,9)); a=Image.new("RGBA",(150,9)); a.paste(g,(0,0)); a.paste(s.outline().im,(120,0)); a.save(OUT+"/guns.png")
def bag(k):   # 14 áo chống độc, 15 dầu đặc, 16 chất nhầy, 17 nhiên liệu, 18 lựu đạn lửa
    s=S(16,16)
    if k==14: s.r(4,3,8,11,"d8b23a"); s.r(2,4,3,7,"d8b23a"); s.r(11,4,3,7,"b08a24"); s.r(6,2,4,3,"2f3a34"); s.r(6,7,4,3,"2f3a34"); s.r(7,8,2,1,"9adf4a"); s.r(4,3,1,10,"f0d468")
    if k==15: s.r(4,4,8,10,"3a2f3c"); s.r(3,6,10,7,"3a2f3c"); s.r(6,2,4,3,"98a2b0"); s.r(5,7,3,3,"8a5ab0"); s.r(9,10,2,2,"c08a3a")
    if k==16: s.e(8,10,6,4,"5fc48a"); s.e(8,7,4,4,"5fc48a"); s.r(5,6,2,2,"b0f0c4"); s.r(10,10,2,1,"b0f0c4"); s.r(4,13,8,1,"3a8a5e")
    if k==17: s.r(3,5,10,9,"c0402c"); s.r(3,5,10,2,"e8704a"); s.r(5,3,3,2,"c0402c"); s.r(10,2,2,3,"98a2b0"); s.r(6,9,4,3,"ffd24a"); s.r(7,8,2,1,"ffd24a")
    if k==18: s.r(4,6,8,8,"c0402c"); s.r(5,5,6,10,"c0402c"); s.r(5,6,2,6,"ff9a5a"); s.r(6,3,4,2,"98a2b0"); s.r(10,2,3,1,"f0c04a"); s.r(12,3,1,3,"f0c04a"); s.r(7,8,3,4,"ffe07a")
    return s.outline().im
a=Image.new("RGBA",(16*19,16)); a.paste(Image.open(OUT+"/bag.png").convert("RGBA").crop((0,0,224,16)),(0,0)); [a.paste(bag(k),(k*16,0)) for k in range(14,19)]; a.save(OUT+"/bag.png")
a=Image.new("RGBA",(144,16)); a.paste(Image.open(OUT+"/shop.png").convert("RGBA").crop((0,0,128,16)),(0,0)); a.paste(bag(18),(128,0)); a.save(OUT+"/shop.png")
# ---------- The Mireborn, chỉ dùng trong cảnh xuất hiện: thân (hai khung) và cánh tay ----------
def mire(k):
    s=S(200,150); m,d,h="4f5a3a","333c26","7c8a58"; f="8a5a56"; fd="5e3638"
    random.seed(5+k)
    s.e(100,140,96,20,d); s.e(100,104,72,52,m); s.e(100,62,52,40,m); s.e(66,84,36,28,m); s.e(140,88,34,30,d)
    for x,y,rx,ry in ((78,100,20,12),(128,70,18,11),(104,124,26,9),(60,70,12,9),(120,104,13,8)): s.e(x,y,rx,ry,f); s.e(x,y+2,rx-3,ry-4,fd); [s.r(int(x-rx+4+i*6),y-1,3,1,"c08a80") for i in range(int(rx/3.4))]
    for _ in range(150): x,y=random.randrange(16,184),random.randrange(26,146); s.im.getpixel((x,y))[3] and s.r(x,y,random.choice([2,3,4]),1,random.choice([h,d,"5f7a3a"]))
    for x,y,l in ((52,60,26),(74,34,20),(150,70,30),(120,40,16),(40,110,22),(168,104,20)): s.r(x,y,2,l,"5b8a3a"); s.r(x+1,y+l,1,5,"7fae4a")
    for x,y in ((70,28),(128,26),(98,20)): s.r(x,y,4,12,"d8cfae"); s.r(x+1,y-4,2,5,"d8cfae")
    s.e(100,64,30,20,d); s.e(100,64,25,15,"20180f")
    if k: s.e(100,64,17,14,"e8e0cc"); s.e(100,64,9,10,"6a8a4a"); s.e(100,64,4,8,"15131c"); s.r(94,56,4,3,"ffffff"); [s.r(x,60+i%5,5,1,"b0504a") for i,x in enumerate((84,87,112,110))]
    else: s.r(78,62,44,4,"3a2f20"); s.r(82,66,36,2,"0f0b08")
    s.e(100,98,24,8,"1a0f0f"); [s.r(80+i*6,92+(i%2)*2,2,6,"d8cfae") for i in range(8)]
    return s.outline().im
a=Image.new("RGBA",(400,150)); a.paste(mire(0),(0,0)); a.paste(mire(1),(200,0)); a.save(OUT+"/mireborn.png")
s=S(90,64); m,d,h="4f5a3a","333c26","7c8a58"; s.e(45,44,42,16,d); s.e(45,38,40,15,m); s.r(10,30,70,10,m)
for i in range(4): s.r(8+i*20,8,14,32,m); s.r(8+i*20,8,3,30,h); s.r(18+i*20,12,3,28,d); s.r(11+i*20,4,7,6,"d8cfae"); s.r(12+i*20,22,7,5,"8a5a56")
s.r(20,46,50,3,"5b8a3a"); s.outline().im.save(OUT+"/mirehand.png")

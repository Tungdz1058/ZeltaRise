# Tranh nền của cốt truyện Region 1, 320x180, phóng 4 lần trong game. Dùng: python3 tools/story/scenes.py
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from room import *
OUT=HERE+'/../../assets/story/'; Z=Image.open(A+'zombies.png').convert('RGBA'); E=Image.open(A+'elite.png').convert('RGBA'); W,HT=320,180
def mix(a,b,k): return tuple(int(a[i]+(b[i]-a[i])*k) for i in range(3))+(255,)
def sky(stops):
    im=Image.new('RGBA',(W,HT)); px=im.load(); st=[(y,H(c)) for y,c in stops]
    for y in range(HT):
        for i in range(len(st)-1):
            if st[i][0]<=y<=st[i+1][0]: a,b=st[i],st[i+1]
        k=(y-a[0])/max(1,b[0]-a[0])
        for x in range(W):   # phân cấp thô kèm chấm xen kẽ, để ra chất pixel
            q=k*7+((x+y)%2)*.5; px[x,y]=mix(a[1],b[1],min(1,int(q)/7))
    return im
def D(im): return ImageDraw.Draw(im)
def city(im,base,c,seed,lo,hi,win=None,broken=.5):
    random.seed(seed); d=D(im); x=-6
    while x<W:
        w=random.randrange(14,34); h=random.randrange(lo,hi); y=base-h; d.rectangle((x,y,x+w,base),fill=H(c))
        if random.random()<broken:   # nóc gãy
            for i in range(0,w,3): d.rectangle((x+i,y-random.randrange(0,9),x+i+2,y),fill=H(c))
        else: d.line((x+w//2,y-10,x+w//2,y),fill=H(c))
        if win:
            for yy in range(y+5,base-3,7):
                for xx in range(x+3,x+w-2,5):
                    if random.random()<.10: d.rectangle((xx,yy,xx+1,yy+2),fill=H(win))
        x+=w+random.randrange(-3,5)
def shade(s,c,k):
    t=Image.new('RGBA',s.size,H(c)); r=Image.blend(s,t,k); r.putalpha(s.split()[3]); return r
def zed(row,f): 
    h=Z.height//10; return Z.crop((f*24,row*h,f*24+24,row*h+h))
def big(s,k): return s.resize((int(s.width*k),int(s.height*k)),0)
def eyes(im,x,y): D(im).rectangle((x,y,x+1,y),fill=H('ff5a3a'))
def ov(im,f):
    o=Image.new('RGBA',im.size); f(D(o)); im.alpha_composite(o)
def rain(im,n,seed=3):
    random.seed(seed); ov(im,lambda d:[d.line((x,y,x-3,y+9),fill=(170,190,215,70)) for x,y in [(random.randrange(W+9),random.randrange(-9,HT)) for _ in range(n)]])
def vig(im,k=150):
    m=Image.new('L',(W,HT),k); ImageDraw.Draw(m).ellipse((-30,-34,W+30,HT+34),fill=0); b=Image.new('RGBA',im.size,(5,6,12,255)); b.putalpha(m.filter(ImageFilter.GaussianBlur(26))); im.alpha_composite(b); return im
def ground(im,y,c,l):
    d=D(im); d.rectangle((0,y,W,HT),fill=H(c)); d.line((0,y,W,y),fill=H(l)); random.seed(9)
    for _ in range(90): x=random.randrange(W); q=random.randrange(y+2,HT); d.line((x,q,x+random.randrange(2,8),q),fill=H(l))
def car(d,x,y,c='2a2b33'): d.rectangle((x,y,x+34,y+8),fill=H(c)); d.rectangle((x+7,y-6,x+26,y),fill=H(c)); d.rectangle((x+9,y-4,x+15,y-1),fill=H('454b57')); d.rectangle((x+18,y-4,x+24,y-1),fill=H('454b57')); d.rectangle((x+4,y+8,x+9,y+10),fill=H('121318')); d.rectangle((x+25,y+8,x+30,y+10),fill=H('121318'))
def dawn(): 
    im=sky([(0,'3a4560'),(70,'8a6f78'),(120,'d99a6a'),(180,'d99a6a')]); ov(im,lambda d:d.ellipse((196,78,236,118),fill=(255,226,170,220))); city(im,140,'6a5a68',1,30,80); city(im,146,'463f50',2,16,60); return im
def city1():
    im=dawn(); ground(im,144,'2c2a35','3a3743'); d=D(im); car(d,40,150); car(d,236,146,'33303b'); d.line((150,144,150,96),fill=H('201f28')); d.line((150,97,166,97),fill=H('201f28')); d.rectangle((162,97,168,100),fill=H('201f28')); d.line((0,104,150,97),fill=H('2a2833')); d.line((150,97,320,108),fill=H('2a2833'))
    for x,y in ((90,60),(96,56),(104,61),(212,40),(219,44)): d.line((x,y,x+2,y+1),fill=H('2a2833')); d.line((x+2,y+1,x+4,y),fill=H('2a2833'))
    return vig(im)
def rise():
    im=sky([(0,'2c3346'),(66,'6e5a68'),(108,'b5765a'),(180,'b5765a')]); city(im,112,'4c4454',2,24,66); ground(im,112,'262530','33313d'); car(D(im),20,118)
    for r,f,x,y,k in ((0,0,66,78,1.5),(1,2,108,74,1.6),(2,1,226,76,1.5),(3,0,264,80,1.4)): im.alpha_composite(shade(big(zed(r,f),k),'191822',.72),(x,y))
    s=shade(big(zed(0,4),2.6),'14131b',.5); D(im).rectangle((146,128,198,131),fill=H('17161e')); im.alpha_composite(s,(144,59))
    return vig(im)
def horde():
    im=sky([(0,'1a1c2c'),(70,'4a2c3c'),(120,'a8433a'),(180,'a8433a')]); city(im,120,'2c2334',4,20,64)
    random.seed(6)
    for row,(y,k,sh,n) in enumerate(((92,1.1,.86,17),(104,1.6,.8,12),(118,2.3,.7,8))):
        for i in range(n):
            t=random.choice([0,1,2,3,4,5,6,8,9]); s=big(zed(t,random.randrange(4)),k); x=int(i*W/n+random.randrange(-6,6))-8; im.alpha_composite(shade(s,'120f18',sh),(max(0,x),y+random.randrange(0,5)))
    e=E.crop((0,0,56,64)); im.alpha_composite(shade(big(e,1.7),'120f18',.6),(206,66)); 
    ov(im,lambda d:d.rectangle((0,168,W,HT),fill=(10,8,14,235))); return vig(im,190)
def wall(k):
    im=sky([(0,'232a3a'),(90,'4a5468'),(180,'5c6474')]); d=D(im)
    d.rectangle((0,34,W,150),fill=H('39404d')); d.rectangle((0,30,W,36),fill=H('525c6b')); random.seed(5)
    for y in range(36,150,14):
        d.line((0,y,W,y),fill=H('2e343f'))
        for x in range(-10 if (y//14)%2 else 0,W,28): d.line((x,y,x,y+13),fill=H('2e343f'))
    for x in range(0,W,64): d.rectangle((x+4,18,x+14,40),fill=H('2b313b')); d.rectangle((x+6,21,x+12,25),fill=H('ffcf6a'))
    for x in range(0,W,6): d.point((x,28),fill=H('8b96a5')); d.point((x+1,27),fill=H('8b96a5')); d.point((x+2,28),fill=H('8b96a5'))
    ground(im,150,'22252d','2c3039')
    if k:   # cổng, hàng người xếp nhận bánh mì
        d=D(im); d.rectangle((112,58,208,150),fill=H('14161b')); 
        for x in range(116,208,10): d.rectangle((x,62,x+7,150),fill=H('4c4038')); d.line((x,62,x,150),fill=H('6c5848'))
        d.rectangle((108,52,212,62),fill=H('6e222c')); d.rectangle((150,44,170,64),fill=H('d8a93a')); d.rectangle((154,48,166,60),fill=H('6e222c')); d.rectangle((158,50,162,58),fill=H('d8a93a'))
        for i,x in enumerate(range(8,104,15)): im.alpha_composite(shade(who(i%4,0),'1b1e26',.78),(x,132))
        for x in (214,240): im.alpha_composite(guard(True).resize((30,43),0),(x,112))
        d=D(im); d.rectangle((262,136,300,152),fill=H('5a4632')); [d.rectangle((266+i*8,132,271+i*8,136),fill=H('c99a5a')) for i in range(4)]
    else:
        for x,c in ((120,1),(150,3),(176,0)): im.alpha_composite(shade(who(c,0),'16181f',.84),(x,140))
        light(im,[(160,60,150,60,130)],120)
    return vig(im)
def poster():
    im=sky([(0,'20242e'),(180,'2c323e')]); d=D(im)
    for y in range(0,HT,12):
        d.line((0,y,W,y),fill=H('1b1f28'))
        for x in range(-9 if (y//12)%2 else 0,W,24): d.line((x,y,x,y+11),fill=H('1b1f28'))
    def one(x,y,w,h,k):
        d.rectangle((x-1,y-1,x+w+1,y+h+1),fill=H('12141a')); d.rectangle((x,y,x+w,y+h),fill=H('8e2430')); d.rectangle((x+3,y+3,x+w-3,y+h-3),outline=H('d8b25a')); cx=x+w//2
        for a in range(0,180,15): d.line((cx,y+h*.62,cx+int(math.cos(math.radians(a))*w*.44),y+h*.62-int(math.sin(math.radians(a))*w*.5)),fill=H('b23440'))
        r=w//5; cy=int(y+h*.42); d.ellipse((cx-r,cy-r,cx+r,cy+r),fill=H('d8b25a')); d.rectangle((cx-r//2,cy-r//2,cx+r//2,cy+r//2),fill=H('8e2430')); d.rectangle((cx-1,cy-r,cx+1,cy+r),fill=H('8e2430'))
        for i in range(2): d.rectangle((x+8,y+h-18+i*7,x+w-8,y+h-15+i*7),fill=H('f0e2c0' if not i else 'd8b25a'))
    one(118,22,84,112,1); one(24,46,54,76,0); one(238,40,58,80,0); one(90,120,24,34,0); one(208,126,24,34,0)
    im.alpha_composite(shade(who(2,0),'0f1116',.6).resize((36,42),0),(140,136)); im.alpha_composite(shade(who(3,0),'0f1116',.6),(172,150)); light(im,[(160,70,90,80,150)],130); return vig(im)
def seals():
    im=sky([(0,'2b2417'),(46,'4a3c20'),(90,'262a34'),(180,'0c0d11')]); d=D(im); rows=((4,'d8b04a','fff0b0','5a4820'),(37,'98a4b4','dfe8f2','39414e'),(70,'6b7480','98a2ad','262c35'),(103,'8a5434','b8764a','241a15'))
    for i,(y,c,l,bg) in enumerate(rows):
        ins=(3-i)*0; x0=112-i*30; x1=208+i*30; d.rectangle((x0,y+2,x1,y+31),fill=H(bg)); d.rectangle((x0,y+29,x1,y+31),fill=H(c)); d.line((x0,y+29,x1,y+29),fill=H(l))
        n=(2,4,7,10)[i]; w=(x1-x0-34)/n
        for k in range(n): im.alpha_composite(shade(who((k+i)%4,0),c,.72),(int(x0+30+k*w),y+2)); 
        d=D(im); y-=5; d.ellipse((x0+5,y+10,x0+25,y+30),fill=H(c)); d.ellipse((x0+8,y+13,x0+22,y+27),fill=H(bg)); d.rectangle((x0+13,y+15,x0+17,y+25),fill=H(l)); d.rectangle((x0+10,y+18,x0+20,y+21),fill=H(l))
    return vig(im,110)
def throne():
    im=sky([(0,'2a1218'),(110,'5a1f28'),(180,'2a1218')]); d=D(im)
    for x in list(range(0,70,10))+list(range(250,320,10)): d.rectangle((x,0,x+6,150),fill=H('7a2530')); d.line((x,0,x,150),fill=H('a83a44'))
    d.rectangle((70,18,250,104),fill=H('16181f')); d.rectangle((70,18,250,104),outline=H('d8b04a'))
    t=Image.new('RGBA',(178,84)); t.paste(horde().crop((60,60,238,144)),(0,0)); im.paste(t,(72,20)); d=D(im); ov(im,lambda q:[q.line((72,y,248,y),fill=(0,0,0,70)) for y in range(20,104,2)])
    d.rectangle((0,150,W,HT),fill=H('1c0d12')); d.line((0,150,W,150),fill=H('d8b04a'))
    for i,x in enumerate((44,104,164,224)):
        d.rectangle((x,112,x+46,162),fill=H('3a141b')); d.rectangle((x,112,x+46,116),fill=H('d8b04a')); d.ellipse((x+15,96,x+31,113),fill=H('0f0a0e')); d.rectangle((x+9,112,x+37,140),fill=H('0f0a0e')); 
        if i%2: d.rectangle((x+16,92,x+30,97),fill=H('0f0a0e')); d.rectangle((x+13,97,x+33,99),fill=H('0f0a0e'))
        d.line((x+42,120,x+42,128),fill=H('e8d9a0')); d.rectangle((x+39,114,x+45,120),fill=H('c0313c'))
    return vig(im)
def arena():
    im=sky([(0,'120d18'),(180,'34182a')]); d=D(im); random.seed(8)
    for r in range(7):
        y=40+r*9; d.rectangle((0,y,W,y+8),fill=H(['1b1522','201828'][r%2]))
        for x in range(0,W,5): d.ellipse((x+r%3,y+1+random.randrange(0,3),x+3+r%3,y+5),fill=H(random.choice(['2e2438','3a2c46','2a2032'])))
    d.polygon([(0,104),(W,104),(W,HT),(0,HT)],fill=H('6a5a48')); d.line((0,104,W,104),fill=H('d8b04a')); ov(im,lambda q:[q.polygon([(x,0),(x+8,0),(160+(x-160)*.2+46,150),(160+(x-160)*.2-46,150)],fill=(255,236,190,34)) for x in (30,110,200,286)])
    for i,x in enumerate((112,140,168,196)): im.alpha_composite(shade(who(i,0),'1a1016',.35),(x-12,124))
    d=D(im); d.polygon([(130,34),(130,14),(141,25),(150,10),(160,24),(170,10),(179,25),(190,14),(190,34)],fill=H('e8b93a')); d.rectangle((130,34,190,41),fill=H('b5832a')); [d.rectangle((x,36,x+3,39),fill=H('c0313c')) for x in (138,158,178)]
    return vig(im,190)
def cell(tv,mode):
    im=base(tv); bench(im,176,104,58); seats=((0,66,96),(3,232,92),(2,188,85),(1,284,82))
    for c,x,y in seats: put(im,who(c,0,x>150,c==2),x,y,60 if mode=='dark' else 0)
    if mode=='dark': light(im,[(150,60,60,40,40)],215)
    else:
        light(im,[(160,40,64,44,150 if tv else 30),(150,104,130,40,165)]); 
        if tv: glow(im,160,60,70,'c0242f',60)
        else: glow(im,150,84,60,'ffd9a0',34)
    return im
def rest():
    im=base(None); bench(im,120,110,80)
    for c,x,y in ((0,96,96),(3,130,91),(2,176,91),(1,230,92)): put(im,who(c,0,x>150,c in(2,3)),x,y)
    light(im,[(160,100,140,54,170)]); glow(im,150,80,80,'ffb060',40); return im
def lift():
    im=sky([(0,'20252d'),(180,'14171c')]); d=D(im); d.rectangle((58,14,262,150),fill=H('323a45')); 
    for x in range(58,262,34): d.line((x,14,x,150),fill=H('262d36')); d.line((x+1,14,x+1,150),fill=H('424c59'))
    d.rectangle((58,96,262,100),fill=H('5d5148')); d.rectangle((58,150,262,176),fill=H('4c5562')); [d.line((x,150,x-10,176),fill=H('39424e')) for x in range(66,276,10)]
    d.rectangle((196,40,240,68),fill=H('0b0c10')); d.rectangle((196,40,240,68),outline=H('6b7480')); [d.line((200,46+i*5,200+w,46+i*5),fill=H('7be0a0')) for i,w in enumerate((30,22,34,16))]
    for c,x in ((0,84),(2,118),(3,150),(1,214)): put(im,who(c,0,x>150),x,126 if c!=1 else 124)
    light(im,[(160,90,120,70,160)]); glow(im,218,54,40,'7be0a0',40); return vig(im)
SEP='4a3524'
def memory(im,c=SEP,k=.26):   # hồi ức: ngả màu ấm, mờ viền
    im.alpha_composite(Image.new('RGBA',im.size,H(c,int(255*k)))); return vig(im,230)
def fb_fort():
    im=sky([(0,'1c2230'),(180,'2c3442')]); d=D(im)
    for x0,x1 in ((0,92),(228,320)):
        d.rectangle((x0,0,x1,150),fill=H('39333a')); [d.line((x0,y,x1,y),fill=H('2e2930')) for y in range(0,150,9)]
        for y in (26,70): d.rectangle((x0+28,y,x0+56,y+26),fill=H('1a171d')); d.rectangle((x0+28,y,x0+41,y+26),fill=H('54453c')); d.rectangle((x0+43,y,x0+56,y+26),fill=H('54453c')); d.line((x0+42,y,x0+42,y+26),fill=H('e0a850' if y==26 else '1a171d'))
    ground(im,122,'24262f','3a404e'); d=D(im); d.rectangle((176,66,232,124),fill=H('1b1d24')); d.rectangle((180,70,206,102),fill=H('0c0d11')); d.rectangle((214,78,230,94),fill=H('454d5a')); d.ellipse((184,118,196,130),fill=H('0c0d11')); d.ellipse((216,118,228,130),fill=H('0c0d11'))
    for x,f in ((150,0),(172,1),(206,0)): im.alpha_composite(shade(guard(x>160),'14151b',.35).resize((26,37),0),(x,94))
    im.alpha_composite(shade(who(1,0),'8a8078',.6),(163,108)); im.alpha_composite(who(0,0).resize((36,42),0),(62,96)); d=D(im); d.ellipse((110,132,118,136),fill=H('c99a5a')); d.ellipse((124,128,132,132),fill=H('c99a5a')); rain(im,190); glow(im,104,60,60,'ffb060',50); return memory(im,k=.18)
def fb_bucker():
    im=sky([(0,'181624'),(180,'3a2430')]); city(im,108,'221c2a',7,40,96,'ffcf6a',0); ground(im,108,'2c2730','3d3541'); d=D(im)
    for x in (30,250): d.line((x,108,x,48),fill=H('0f0e14')); d.ellipse((x-5,40,x+5,50),fill=H('ffe6a0'))
    for i,x in enumerate((6,28,50,262,284,300)): im.alpha_composite(shade(who((i+1)%4,0,x>150),'17131b',.75),(x,90))
    im.alpha_composite(who(2,0).resize((48,56),0),(112,76)); p=Image.open(A+'players.png').convert('RGBA'); w=shade(p.crop((240,28,264,56)),'ffffff',.55).resize((48,56),0); im.alpha_composite(w,(176,88))
    d=D(im); d.rectangle((172,126,174,128),fill=H('ffffff')); d.rectangle((166,132,168,134),fill=H('ffffff')); d.line((170,122,164,116),fill=H('c0313c')); glow(im,30,46,46,'ffd890',90); glow(im,250,46,46,'ffd890',90); return memory(im,k=.16)
def fb_renna():
    im=sky([(0,'141c34'),(100,'2f4468'),(180,'2f4468')]); d=D(im); d.ellipse((236,16,262,42),fill=H('f4ecd0')); d.ellipse((230,12,254,36),fill=H('1f2c4a')); city(im,150,'1a2338',3,30,76,'ffcf6a',.1)
    d=D(im); d.polygon([(0,96),(120,96),(134,108),(0,108)],fill=H('3a2c38')); d.rectangle((0,108,126,180),fill=H('241c28')); [d.rectangle((x,124,x+12,140),fill=H('ffcf6a' if x==40 else '15111a')) for x in (12,40,70,98)]
    im.alpha_composite(who(3,0).resize((36,42),0),(84,62)); d=D(im); d.rectangle((134,150,W,HT),fill=H('20222c')); d.line((134,150,W,150),fill=H('39404e'))
    for x in (146,204,262): d.rectangle((x,136,x+46,158),fill=H('39423a')); d.rectangle((x,128,x+30,136),fill=H('2b332d')); d.rectangle((x+38,140,x+45,146),fill=H('ffe6a0')); d.ellipse((x+5,154,x+15,164),fill=H('0f1014')); d.ellipse((x+31,154,x+41,164),fill=H('0f1014')); ov(im,lambda q:q.polygon([(x+46,143),(x+70,136),(x+70,158)],fill=(255,230,160,50)))
    d=D(im); d.rectangle((216,122,226,129),fill=H('7be0ff')); glow(im,221,126,26,'7be0ff',150); return memory(im,k=.1)
def fb_kenza():
    im=sky([(0,'2a2018'),(180,'3a2a1e')]); d=D(im)
    for x in range(0,W,16): d.line((x,0,x,128),fill=H('241a13'))
    d.rectangle((0,128,W,HT),fill=H('2c2018')); [d.line((0,y,W,y),fill=H('3d2d20')) for y in range(128,HT,9)]
    d.rectangle((214,30,266,76),fill=H('17100c')); d.rectangle((217,33,263,73),fill=H('26334a')); d.line((240,33,240,73),fill=H('17100c')); d.line((217,53,263,53),fill=H('17100c'))
    def chair(x,y): d.rectangle((x,y,x+4,y+50),fill=H('6e4c30')); d.rectangle((x,y,x+30,y+5),fill=H('8a6240')); d.rectangle((x+2,y+10,x+28,y+14),fill=H('6e4c30')); d.rectangle((x,y+26,x+32,y+31),fill=H('8a6240')); d.rectangle((x+28,y,x+32,y+50),fill=H('6e4c30'))
    chair(170,96); d.rectangle((60,104,140,109),fill=H('7a5638')); d.rectangle((64,109,68,146),fill=H('5a3e28')); d.rectangle((132,109,136,146),fill=H('5a3e28')); d.rectangle((96,92,101,104),fill=H('e8e0c8')); d.rectangle((97,87,100,92),fill=H('ffcf6a'))
    k=who(1,0).resize((30,35),0); im.alpha_composite(k,(218,124)); d=D(im); [d.rectangle(r,fill=H('140e0a')) for r in ((20,40,40,128),)]; d.rectangle((22,42,38,128),fill=H('4a3626')); light(im,[(98,92,96,70,190)],170); glow(im,98,90,50,'ffb050',120); return memory(im,k=.12)
def fb_fire():
    im=sky([(0,'0f1220'),(90,'3a1c20'),(180,'8a3a20')]); city(im,128,'15131c',5,14,40); ground(im,126,'1c1a20','3a2a28'); d=D(im); d.rectangle((150,96,232,136),fill=H('1a1618')); d.rectangle((232,108,254,136),fill=H('221c1e')); d.ellipse((160,130,174,144),fill=H('0c0b0f')); d.ellipse((232,130,246,144),fill=H('0c0b0f')); random.seed(4)
    for c,n,r in (('c8401e',46,15),('ff8a2a',34,10),('ffd86a',18,6)):
        for _ in range(n): x=random.randrange(148,240); h=random.randrange(r,r*4); d.polygon([(x-r//2,106),(x+r//2,106),(x+random.randrange(-3,4),106-h)],fill=H(c))
    for _ in range(40): x=random.randrange(120,270); y=random.randrange(10,90); d.point((x,y),fill=H('ffb04a'))
    im.alpha_composite(shade(who(1,0),'0b0a10',.8).resize((48,56),0),(56,118)); glow(im,196,90,90,'ff7a2a',150); return memory(im,k=.05)
def screens():
    im=sky([(0,'14181f'),(180,'0c0e12')]); random.seed(2); d=D(im); t=[]
    for f in ('kho','x'): pass
    for r in range(3):
        for c in range(6):
            x=22+c*47; y=10+r*37; d.rectangle((x,y,x+42,y+32),fill=H('2b323c')); d.rectangle((x+2,y+2,x+40,y+28),fill=H('10262a')); 
            for i in range(0,26,5): d.line((x+2,y+2+i,x+40,y+2+i),fill=H('153238'))
            w=shade(who((r*6+c)%4,random.randrange(4)),'3f9a8a',.45); im.alpha_composite(w.crop((0,2,24,28)),(x+4+random.randrange(0,14),y+3)); 
            if random.random()<.6: im.alpha_composite(shade(zed(random.randrange(3),1),'3f9a8a',.6).crop((0,4,18,28)),(x+22,y+4))
            d=D(im); d.rectangle((x+35,y+4,x+37,y+6),fill=H('e5484d'))
    d.rectangle((0,122,W,HT),fill=H('1b2028')); d.rectangle((60,116,260,124),fill=H('39424e'))
    for i,x in enumerate((66,112,160,206)): im.alpha_composite(shade(who(i,0),'0a0c10',.45).resize((42,49),0),(x,124))
    d=D(im); 
    for k,c in enumerate(('f08a3c','3fc1b8','e04a52','f0cf4a')):
        y=52+k*5+37; 
    light(im,[(160,60,190,80,150)],120); glow(im,160,60,120,'3fc1b8',50); return vig(im)
def truck():
    im=sky([(0,'0e1424'),(100,'1f3040'),(180,'2c4a48')]); d=D(im); d.ellipse((40,14,62,36),fill=H('d8e4d0')); random.seed(3)
    for _ in range(40): d.point((random.randrange(W),random.randrange(70)),fill=H('8fa0b8'))
    for x in range(-4,W,13): h=random.randrange(16,46); d.rectangle((x+5,122-h,x+7,122),fill=H('10181c')); d.polygon([(x,122-h+12),(x+12,122-h+12),(x+6,122-h-8)],fill=H('10181c'))
    d.rectangle((0,122,W,HT),fill=H('151c1e')); d.rectangle((0,146,W,164),fill=H('22282c')); [d.rectangle((x,154,x+12,155),fill=H('6a6a50')) for x in range(0,W,28)]
    for _ in range(7): x=random.randrange(W); d.ellipse((x,128,x+30,133),fill=H('3f6a4a'))
    d.rectangle((70,92,206,146),fill=H('39423a')); d.rectangle((74,96,202,136),fill=H('241c18')); d.rectangle((206,106,240,146),fill=H('4c574d')); d.rectangle((218,110,236,124),fill=H('8fb0b8')); d.rectangle((236,130,243,136),fill=H('ffe6a0'))
    for c,x in ((0,82),(2,108),(3,140),(1,170)): im.alpha_composite(who(c,0,x>130,True),(x,108))
    d=D(im); d.rectangle((70,132,206,146),fill=H('39423a')); [d.ellipse((x,138,x+18,156),fill=H('0c0e11')) for x in (84,176,214)]; [d.ellipse((x+6,144,x+12,150),fill=H('4c5562')) for x in (84,176,214)]
    ov(im,lambda q:q.polygon([(243,133),(320,118),(320,160)],fill=(255,230,160,60))); glow(im,138,116,60,'ffc070',90); return vig(im)
ALL={'city':city1,'rise':rise,'horde':horde,'wall':lambda:wall(0),'gate':lambda:wall(1),'poster':poster,'seals':seals,'throne':throne,'arena':arena,'cell':lambda:cell(None,''),'tv':lambda:cell((0,),''),'tv2':lambda:cell((2,),''),
 'pill':lambda:scene(0).resize((320,180),0),'pill2':lambda:scene(1).resize((320,180),0),'guard':lambda:scene(2).resize((320,180),0),'dark':lambda:cell(None,'dark'),'rest':rest,'lift':lift,'fort':fb_fort,'bucker':fb_bucker,'renna':fb_renna,'kenza':fb_kenza,'fire':fb_fire,'screens':screens,'truck':truck}
if __name__=='__main__':
    ims=[]
    for k,f in ALL.items(): im=f().convert('RGB'); im.save(OUT+k+'.png'); ims.append(im)
    n=5; b=Image.new('RGB',(n*324,((len(ims)+n-1)//n)*184)); [b.paste(im,((i%n)*324,(i//n)*184)) for i,im in enumerate(ims)]; b.save('/tmp/scenes.png')

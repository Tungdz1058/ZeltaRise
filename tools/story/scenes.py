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
from PIL import ImageFont
def word(im,x,y,t,c,size):   # chữ có dấu, không khử răng cưa cho hợp tranh pixel
    m=Image.new('1',im.size); q=ImageDraw.Draw(m); q.fontmode='1'; q.text((x,y),t,fill=1,font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',size)); im.paste(Image.new('RGBA',im.size,H(c)),(0,0),m)
# ---------- 1.1.1: tranh theo kịch bản 1.5 ----------
def folk(hair,skin,top,pants,beard=None,apron=None,flip=False,bun=False,small=False,scarf=None):
    s=Image.new('RGBA',(24,28)); d=D(s); r=lambda x,y,w,h,c:d.rectangle((x,y,x+w-1,y+h-1),fill=H(c))
    r(7,4,11,10,skin); r(6,3,12,4,hair); r(6,5,3,6,hair); r(13,8,1,2,'15131c'); r(16,8,1,2,'15131c')
    if bun: r(9,0,5,4,hair)
    if beard: r(9,11,9,3,beard); r(11,10,6,1,beard)
    r(6,14,13,8,top); r(4,15,3,6,top); r(18,15,2,6,top); r(4,20,3,2,skin); r(18,20,2,2,skin)
    if apron: r(9,15,8,8,apron)
    if scarf: r(7,13,11,2,scarf)
    r(8,22,4,4,pants); r(13,22,4,4,pants); r(8,26,4,1,'15131c'); r(13,26,4,1,'15131c')
    q=s.copy(); px=s.load(); o=q.load()
    for y in range(28):
        for x in range(24):
            if px[x,y][3]==0 and any(0<=x+i<24 and 0<=y+j<28 and px[x+i,y+j][3] for i,j in((1,0),(-1,0),(0,1),(0,-1))): o[x,y]=(21,19,28,255)
    if small: q=q.resize((19,22),0)
    return q.transpose(Image.FLIP_LEFT_RIGHT) if flip else q
def st(im,s,x,y,k=1.5):   # đặt nhân vật, y là chân
    s=big(s,k); ov(im,lambda d:d.ellipse((x+s.width*.15,y-3,x+s.width*.85,y+3),fill=(0,0,0,110))); im.alpha_composite(s,(int(x),int(y-s.height)))
OLD=lambda flip=False: folk('d8d4cc','d9a884','6e5a48','3a3530','e8e4dc','c9b48a',flip)
GRAN=lambda flip=False: folk('d0ccd4','e0b494','6a5a7a','4a3f56',None,'8a7a9a',flip,True)
KID=lambda flip=False: folk('1c1a26','e6bd9c','4a6a72','2c3440',None,None,flip,small=True)
THUG=lambda flip=False: folk('1a1a20','b98a6a','2e3038','1c1d24',None,None,flip,scarf='7a2a2a')
def flash_v(im,c=SEP,k=.12): return memory(im,c,k)
def cart():
    im=sky([(0,'5a4660'),(60,'c0785a'),(110,'e8b070'),(180,'e8b070')]); d=D(im)
    for x0,x1,c in ((0,86,'4c3c40'),(236,320,'44363c')):
        d.rectangle((x0,0,x1,132),fill=H(c)); [d.line((x0,y,x1,y),fill=H('3c2f34')) for y in range(0,132,9)]
        for y in (20,64): d.rectangle((x0+26,y,x0+54,y+26),fill=H('ffcf7a')); d.rectangle((x0+39,y,x0+40,y+26),fill=H('3a2c30'))
    city(im,118,'8a6060',5,16,44,None,0); ground(im,128,'5c4a48','70594f'); d=D(im)
    d.rectangle((150,104,226,130),fill=H('8a5c38')); d.rectangle((150,104,226,107),fill=H('b07a48')); [d.line((x,108,x,130),fill=H('6e482c')) for x in range(160,226,12)]
    for x in (162,210): d.ellipse((x-9,124,x+9,142),fill=H('2a2024')); d.ellipse((x-5,128,x+5,138),fill=H('7a5638'))
    d.line((154,104,154,62),fill=H('6e482c')); d.line((222,104,222,62),fill=H('6e482c'))
    for i,x in enumerate(range(146,230,12)): d.polygon([(x,50),(x+12,50),(x+12,66),(x+6,70),(x,66)],fill=H(('c8483c','f0e0c0')[i%2]))
    for i,x in enumerate(range(158,218,11)): d.ellipse((x,97,x+9,104),fill=H('d99a4e')); d.line((x+2,99,x+6,99),fill=H('f4cf8a'))
    st(im,OLD(True),226,148,1.7); st(im,who(0,0),104,150,1.8); d=D(im); d.ellipse((142,118,152,125),fill=H('d99a4e')); glow(im,190,84,60,'ffd890',90); return flash_v(im)
def haul():
    im=sky([(0,'1c1e28'),(180,'2a2830')]); d=D(im); [d.rectangle((x,0,x+6,130),fill=H('15161e')) for x in range(20,320,58)]; d.polygon([(120,0),(170,0),(230,130),(90,130)],fill=H('343440')); ground(im,130,'26242c','35323c'); d=D(im)
    for x,y in ((18,96),(50,96),(34,64),(256,96),(286,96)): d.rectangle((x,y,x+30,y+32),fill=H('6a4c34')); d.rectangle((x,y,x+30,y+32),outline=H('3c2a1e')); d.line((x,y,x+30,y+32),fill=H('4c3626'))
    d.polygon([(128,150),(160,144),(166,158),(132,164)],fill=H('6a4c34')); [d.line((x,152+x%7,x+9,156+x%5),fill=H('b98a5a')) for x in range(118,186,13)]
    fallen=folk('5a5048','c49a7a','5c5a54','3a3834').rotate(90,expand=True); im.alpha_composite(big(fallen,1.5),(192,120)); st(im,who(0,0),168,156,1.8)
    st(im,THUG(),96,140,1.6); st(im,guard(True),236,142,1.3); glow(im,150,30,80,'ffe0a0',60); return flash_v(im)
def bar(k):
    im=sky([(0,'2a1c1a'),(180,'3a2620')]); d=D(im)
    for x in range(0,W,20): d.line((x,0,x,118),fill=H('231614'))
    d.rectangle((14,20,120,86),fill=H('1a1110'))
    for r in (34,56,78):
        d.rectangle((16,r,118,r+3),fill=H('6e482c'))
        for i,x in enumerate(range(20,114,9)): d.rectangle((x,r-13,x+4,r-1),fill=H(('5a8a5a','a85a3a','c8a04a','4a6a8a')[(i+r)%4])); d.rectangle((x+1,r-16,x+3,r-13),fill=H('2a1c1a'))
    d.rectangle((0,96,128,130),fill=H('6e4830')); d.rectangle((0,96,128,100),fill=H('9a6a42')); [d.line((x,101,x,130),fill=H('573824')) for x in range(12,128,16)]
    for y in range(118,HT,12):
        for x in range(0,W,16): d.rectangle((x,y,x+15,y+11),fill=H(('4a3830','42322c')[((x//16)+(y//12))%2])) if y>=130 or x>128 else None
    for x in (170,262): d.line((x,0,x,22),fill=H('15100f')); d.polygon([(x-9,30),(x+9,30),(x+5,21),(x-5,21)],fill=H('8a3a2a'))
    def table(x,y): d2=D(im); d2.rectangle((x,y,x+40,y+4),fill=H('8a5c38')); d2.rectangle((x+18,y+4,x+22,y+18),fill=H('573824'))
    st(im,folk('3a2a22','d0a080','7a6a50','2c2824','3a2a22','c8c0b0'),40,118,1.5)
    im2=im; d=D(im); d.rectangle((0,96,128,130),fill=H('6e4830')); d.rectangle((0,96,128,100),fill=H('9a6a42')); [d.line((x,101,x,130),fill=H('573824')) for x in range(12,128,16)]
    if k!=3:
        for i,x in enumerate((150,186)): st(im,shade(folk(('4a3a2a','6a6a6a')[i],'c49a7a',('4a5a4a','5a4a5a')[i],'2a2a30'),'1c1210',.35),x,136,1.4)
        table(158,122)
    g=folk('5a3020','e6bd9c','c8b8a0','6a5a4a',None,'e8e0d0',small=True)
    vest=lambda f=False: folk('d8b04a','e8c8a8','f0ece4','e0dcd4',None,None,f)
    if k==1: st(im,who(2,0,True,True),266,150,1.8); table(244,138); d=D(im); d.rectangle((250,130,253,138),fill=H('d8a040')); d.rectangle((260,126,264,138),fill=H('5a8a5a'))
    if k==2:
        st(im,vest(),182,162,1.9); st(im,g,238,162,1.7); d=D(im); [d.rectangle((x,y,x+2,y+1),fill=H('e8b04a')) for x,y in ((226,128),(231,124),(236,130),(230,133),(241,126),(223,133),(238,136))]; d.rectangle((219,130,223,137),fill=H('dfe8f2')); st(im,shade(who(2,0,True,True),'120c0c',.35),288,140,1.4)
    if k==3:
        st(im,who(2,0),150,162,2.0); f=vest().rotate(90,expand=True); im.alpha_composite(big(f,1.9),(210,122)); d=D(im); d.rectangle((206,166,208,168),fill=H('ffffff')); d.rectangle((198,160,200,162),fill=H('ffffff')); d.rectangle((228,137,232,141),fill=H('f0b93a')); st(im,g,276,150,1.6)
        d=D(im); d.rectangle((252,158,274,161),fill=H('8a5c38')); d.line((254,158,246,150),fill=H('573824'))
    glow(im,170,34,60,'ffcf7a',90); glow(im,262,34,60,'ffcf7a',80); return flash_v(im)
def file():
    im=sky([(0,'1a1a20'),(180,'2a2622')]); d=D(im); d.rectangle((0,120,W,HT),fill=H('4a3424')); d.line((0,120,W,120),fill=H('7a5638'))
    d.rectangle((24,18,92,110),fill=H('33363c')); [d.rectangle((28,y,88,y+20),fill=H('454a52')) for y in (22,46,70)]; [d.rectangle((52,y+8,64,y+11),fill=H('9aa4b0')) for y in (22,46,70)]
    d.polygon([(96,60),(246,52),(256,168),(104,174)],fill=H('d9c9a0')); d.polygon([(102,66),(240,58),(249,162),(110,168)],fill=H('efe6cc'))
    im.paste(big(F.crop((0,128,64,192)),.62).convert('RGB'),(114,76)); d.rectangle((113,75,154,116),outline=H('2b2620'))
    for i in range(5): d.line((164,82+i*8,230-(i%2)*14,78+i*8),fill=H('7a6a52'))
    word(im,116,124,'HỦY','a8323a',26); d=D(im); d.line((112,147,176,141),fill=H('2b2620'),width=3); word(im,184,122,'GIỮ','1f5a3a',30); d=D(im)
    d.polygon([(250,120),(300,92),(306,102),(256,130)],fill=H('c8a07c')); d.rectangle((286,84,319,116),fill=H('2e3440')); d.line((236,150,268,118),fill=H('1a1a1a'),width=3); glow(im,190,100,90,'ffe0a0',80); return flash_v(im,k=.06)
def kho(k):
    im=Image.new('RGBA',(W,HT),H('0e0f16')); d=D(im); [d.line((x,0,x,140),fill=H('14161f')) for x in range(0,W,15)]; d.rectangle((0,140,W,HT),fill=H('12131b'))
    d.rectangle((146,12,154,140),fill=H('5a80b4')); d.rectangle((147,12,153,60),fill=H('8ab4dc')); [d.point((148+i%5,20+i*9),fill=H('ffffff')) for i in range(5)]
    d.rectangle((92,8,144,140),fill=H('1c1f2a')); d.rectangle((156,8,210,140),fill=H('1c1f2a')); [d.rectangle((x,y,x+50,y+2),fill=H('272b38')) for x in (93,157) for y in (30,74,118)]
    ov(im,lambda q:q.polygon([(146,140),(154,140),(196,180),(110,180)],fill=(130,180,230,90)))
    if k==1:
        for i,(x,y) in enumerate(((20,150),(46,158),(72,148),(222,150),(248,160),(276,150),(296,164),(36,174),(262,176))): st(im,shade(folk(('2a2028','4a3a2a','1c1a26')[i%3],'b89a84',('4a4a52','5a4a40')[i%2],'2a2a30',small=True),'0e0f16',.5),x,y,1.4)
        st(im,shade(folk('3f9a52','e6bd9c','c8a03a','2c3440',small=True),'0e0f16',.08),138,166,1.6)
    else: st(im,shade(who(3,0),'0e0f16',.1),132,170,1.9); D(im).rectangle((150,70,190,80),fill=H('5d5148')); D(im).rectangle((168,66,176,90),fill=H('b5832a'))
    glow(im,150,60,50,'7ab0e8',80); return flash_v(im,'1c2438',.08)
def chase():
    im=sky([(0,'101628'),(110,'2a3a5a'),(180,'2a3a5a')]); city(im,150,'141a2c',9,40,92,'ffcf6a',.1); d=D(im)
    d.polygon([(0,84),(96,84),(108,94),(0,94)],fill=H('3a2c38')); d.rectangle((0,94,102,180),fill=H('211a26')); d.polygon([(176,102),(320,102),(320,112),(168,112)],fill=H('3a2c38')); d.rectangle((176,112,320,180),fill=H('211a26'))
    [d.rectangle((x,122,x+11,136),fill=H('15111a')) for x in range(188,316,26)]
    ov(im,lambda q:q.polygon([(60,64),(200,18),(200,78)],fill=(255,240,190,46)))
    for x in (6,34): st(im,guard(False),x,86,1.15)
    st(im,shade(guard(False),'0c0e16',.2),64,86,1.15); r=who(3,2).rotate(12,resample=0,expand=True); im.alpha_composite(big(r,1.8),(120,38)); d=D(im); d.rectangle((160,70,168,76),fill=H('7be0ff')); [d.line((x,60+i*7,x+16,58+i*7),fill=H('8ab4dc')) for i,x in enumerate((98,90,100))]
    for i in range(6): im.alpha_composite(shade(big(zed(i%3,i%4),1.1),'10141f',.45),(104+i*11,150+(i%2)*4))
    glow(im,164,73,26,'7be0ff',150); return flash_v(im,'1c2438',.08)
def room2(night=False):
    im=sky([(0,'2a2018'),(180,'3a2a1e')]); d=D(im)
    for x in range(0,W,16): d.line((x,0,x,122),fill=H('241a13'))
    d.rectangle((0,122,W,HT),fill=H('33251b')); [d.line((0,y,W,y),fill=H('453324')) for y in range(122,HT,9)]
    d.rectangle((222,24,274,70),fill=H('17100c')); d.rectangle((225,27,271,67),fill=H('26334a')); d.line((248,27,248,67),fill=H('17100c')); d.line((225,47,271,47),fill=H('17100c')); return im
def chair(d,x,y): d.rectangle((x,y,x+4,y+50),fill=H('6e4c30')); d.rectangle((x,y,x+30,y+5),fill=H('8a6240')); d.rectangle((x+2,y+10,x+28,y+14),fill=H('6e4c30')); d.rectangle((x,y+26,x+32,y+31),fill=H('8a6240')); d.rectangle((x+28,y,x+32,y+50),fill=H('6e4c30'))
def mend():
    im=room2(); st(im,GRAN(),104,146,2.0); st(im,KID(True),208,152,1.9); d=D(im); d.rectangle((112,122,214,128),fill=H('8a6240')); d.rectangle((118,128,123,164),fill=H('5a3e28')); d.rectangle((204,128,209,164),fill=H('5a3e28'))
    d.rectangle((188,106,194,122),fill=H('e8e0c8')); d.rectangle((189,100,193,106),fill=H('ffcf6a')); d.ellipse((146,113,156,122),outline=H('dfe8f2')); d.ellipse((160,113,170,122),outline=H('dfe8f2')); d.line((156,117,160,117),fill=H('dfe8f2')); [d.ellipse((x,117,x+13,122),fill=H('d8d0c0')) for x in (122,174)]
    light(im,[(176,112,120,80,200)],150); glow(im,190,100,60,'ffb050',130); return flash_v(im,k=.06)
def hide():
    im=room2(); d=D(im); d.rectangle((18,26,74,124),fill=H('0c0a0c')); d.polygon([(74,26),(90,34),(90,132),(74,124)],fill=H('5a3e28')); d.polygon([(128,150),(196,150),(204,164),(120,164)],fill=H('241a13')); d.line((128,150,196,150),fill=H('6e4c30')); chair(d,146,106)
    for x,y in ((20,136),(48,144),(76,152)): st(im,THUG(),x,y,1.9)
    st(im,GRAN(True),190,154,2.0); st(im,KID(True),254,158,1.9); light(im,[(46,90,60,80,120),(190,120,110,70,160)],140); glow(im,46,70,60,'c0402f',60); return flash_v(im,k=.06)
def cam():
    im=sky([(0,'2a323c'),(180,'161a20')]); d=D(im); d.polygon([(0,0),(150,56),(150,180),(0,180)],fill=H('303a45')); d.polygon([(150,56),(320,0),(320,180),(150,180)],fill=H('39444f')); d.line((150,56,150,180),fill=H('1c2229'))
    for i in range(1,6): d.line((150-i*30,56-i*11,150-i*30,180),fill=H('262e37')); d.line((150+i*34,56-i*11,150+i*34,180),fill=H('2c353f'))
    d.rectangle((140,58,164,66),fill=H('1a1d23')); d.polygon([(126,66),(178,66),(186,98),(118,98)],fill=H('15171c')); d.rectangle((124,68,180,94),fill=H('4c5562')); d.rectangle((124,68,180,71),fill=H('76808d')); d.ellipse((134,70,162,96),fill=H('0c0d11')); d.ellipse((140,75,157,92),fill=H('1d2a3a')); d.ellipse((143,78,149,84),fill=H('5a80b4')); d.ellipse((168,76,175,83),fill=H('ff3a3a')); d.point((170,78),fill=H('ffd0d0'))
    for c,x in ((0,56),(3,112),(2,176),(1,232)): st(im,shade(who(c,0,x>150),'0c0f14',.55),x,178,1.9)
    glow(im,171,80,40,'ff3a3a',130); return vig(im,170)
def shard():
    im=sky([(0,'1c222a'),(180,'11141a')]); d=D(im); d.polygon([(74,40),(210,22),(256,70),(236,136),(150,158),(92,120)],fill=H('15171d')); d.polygon([(80,44),(206,28),(249,72),(230,131),(152,151),(98,117)],fill=H('6b7480')); d.polygon([(90,50),(200,36),(238,74),(222,124),(154,142),(106,112)],fill=H('8d97a4')); d.polygon([(90,50),(200,36),(204,42),(96,56)],fill=H('c2ccd8'))
    for x in (132,170): d.rectangle((x,68,x+26,112),fill=H('5b6470')); d.rectangle((x+7,75,x+19,105),fill=H('8d97a4')); d.line((x,112,x+26,112),fill=H('b8c2ce'))
    d.rectangle((177,86,189,91),fill=H('5b6470')); d.polygon([(40,180),(70,112),(92,96),(104,104),(100,180)],fill=H('d9b090')); d.polygon([(220,180),(230,118),(246,104),(262,116),(286,180)],fill=H('d9b090')); d.rectangle((30,160,106,180),fill=H('2f4a52')); d.rectangle((216,162,296,180),fill=H('2f4a52')); random.seed(3); [d.line((x,y,x+5,y+2),fill=H('6b7480')) for x,y in [(random.randrange(104,222),random.randrange(48,130)) for _ in range(16)]]; glow(im,164,80,80,'9fc4e8',50); return vig(im,150)
def cable():
    im=sky([(0,'2a2724'),(180,'191a1e')]); d=D(im); [d.line((x,0,x,112),fill=H('23211f')) for x in range(0,W,22)]; ground(im,112,'26282e','34373f'); d=D(im)
    d.rectangle((34,30,150,116),fill=H('4c5562')); d.rectangle((34,30,150,35),fill=H('7a8593')); [d.rectangle((44+i*16,46,54+i*16,78),fill=H('2b313a')) for i in range(6)]; d.rectangle((44,88,86,104),fill=H('15171d')); d.rectangle((48,92,70,95),fill=H('7be0a0')); d.rectangle((108,88,140,104),fill=H('d9a02e'))
    for i,c in enumerate(('15161c','1f2028','15161c','282a33','15161c')):
        d.line((150,60+i*9,196+i*4,60+i*9),fill=H(c),width=9); d.line((196+i*4,56+i*9,196+i*4,142),fill=H(c),width=9); d.line((150,57+i*9,194+i*4,57+i*9),fill=H('3c3f4a'))
    d.ellipse((176,132,238,154),fill=H('07080b')); d.arc((176,132,238,154),0,360,fill=H('6b7480')); [d.rectangle((x,74,x+3,132),fill=H('d9a02e')) for x in ()]
    for i in range(5): d.line((196+i*4,120,196+i*4,140),fill=H('15161c'),width=9)
    d.line((150,44,300,44),fill=H('c0482f'),width=3); d.rectangle((292,20,319,70),fill=H('39424e')); d.rectangle((298,28,314,40),fill=H('7be0a0')); st(im,who(1,0,True),254,160,2.0); glow(im,206,140,40,'ff8a3a',60); glow(im,60,94,30,'7be0a0',70); return vig(im,150)
def carve():
    im=sky([(0,'2c3038'),(180,'1c1f26')]); d=D(im); random.seed(12)
    for y in range(0,HT,20):
        for x in range(-24 if (y//20)%2 else 0,W,48): c=random.choice(['343a44','30353e','383e49']); d.rectangle((x+1,y+1,x+46,y+18),fill=H(c)); d.line((x+1,y+1,x+46,y+1),fill=H('444b57'))
    for _ in range(46):
        x=random.randrange(W); y=random.randrange(HT)
        for i in range(random.randrange(3,6)): d.line((x+i*4,y,x+i*4-1,y+8),fill=H('59616d'))
        if random.random()<.6: d.line((x-2,y+6,x+18,y+1),fill=H('59616d'))
    glow(im,160,60,130,'ffe6a0',70); return vig(im,200)
def control(k):
    im=sky([(0,'161b22'),(180,'0d1015')]); d=D(im); random.seed(2)
    for r in range(2):
        for c in range(6): x=66+c*36; y=14+r*32; d.rectangle((x,y,x+32,y+28),fill=H('2b323c')); d.rectangle((x+2,y+2,x+30,y+25),fill=H('0b0e12')); d.point((x+28,y+27),fill=H('8a3a3a'))
    x,y=138,46; d.rectangle((x+2,y+2,x+30,y+25),fill=H('0f2a26')) if 0 else d.rectangle((140,48,168,71),fill=H('0f2a26'))
    for i,c in enumerate(('f08a3c','3fc1b8','e04a52','f0cf4a')): d.line([(141+j*3,51+i*5+((j*7+i*3)%4==0)*-2) for j in range(9)],fill=H(c))
    d.rectangle((52,92,288,104),fill=H('39424e')); d.rectangle((52,92,288,94),fill=H('6b7480')); d.rectangle((60,104,280,130),fill=H('252c35')); [d.rectangle((x,96,x+3,98),fill=H(('e5484d','7be0a0','f0b93a')[x%3])) for x in range(70,200,9)]
    d.rectangle((224,82,234,92),fill=H('e8e0d0')); d.rectangle((234,84,237,89),outline=H('e8e0d0')); ov(im,lambda q:[q.line((227+i*3,80,225+i*3+(i%2)*3,66),fill=(230,235,240,110)) for i in range(3)])
    d.rectangle((146,108,178,132),fill=H('4a2a30')); d.rectangle((150,86,176,110),fill=H('5c343c')); d.rectangle((160,132,164,144),fill=H('15171c')); d.line((148,146,176,146),fill=H('15171c'),width=3); d.arc((136,136,188,154),200,330,fill=H('8a94a0'))
    ground(im,146,'1b2028','262d37'); d=D(im); d.rectangle((160,132,164,146),fill=H('15171c')); d.line((148,148,176,148),fill=H('15171c'),width=3)
    pts=[(0,0),(58,0),(40,22),(52,48),(30,70),(46,104),(24,130),(38,180),(0,180)]; d.polygon(pts,fill=H('3a4048')); d.line(pts[1:-1],fill=H('6b7480')); q=[(W-a,b) for a,b in pts]; d.polygon(q,fill=H('3a4048')); d.line(q[1:-1],fill=H('6b7480'))
    for _ in range(26): x=random.choice([random.randrange(20,80),random.randrange(240,300)]); y=random.randrange(152,176); d.rectangle((x,y,x+random.randrange(3,9),y+3),fill=H('4c545f'))
    for i,x in enumerate((64,98,188,222)): st(im,shade(who(i,0,x>150),'0a0c10',.4),x,178,1.6)
    glow(im,154,60,40,'3fc1b8',100); return vig(im,120)
def pulse(v):
    im=sky([(0,'11151b'),(180,'0b0d11')]); d=D(im); d.rectangle((38,8,282,146),fill=H('2b323c')); d.rectangle((38,8,282,11),fill=H('4c5562')); d.rectangle((48,18,272,136),fill=H('0b1f1c'))
    if v:
        f=big(F.crop((128,256,192,320)),1.84); im.paste(Image.new('RGBA',(224,118),H('3a121b')),(48,18)); im.alpha_composite(f.crop((0,0,117,118)),(100,18)); ov(im,lambda q:[q.line((48,y,272,y),fill=(0,0,0,70)) for y in range(18,137,2)])
    else:
        d=D(im); [d.line((48,y,272,y),fill=H('123029')) for y in range(18,137,8)]; [d.line((x,18,x,136),fill=H('123029')) for x in range(48,273,12)]
        for i,(c,p) in enumerate((('f08a3c',34),('3fc1b8',46),('e04a52',24),('f0cf4a',29))):
            y=36+i*28; pts=[]; x=52
            while x<268: pts+=[(x,y),(x+p*.3,y),(x+p*.36,y-13),(x+p*.44,y+8),(x+p*.5,y)]; x+=p
            d.line([(int(min(a,268)),int(b)) for a,b in pts],fill=H(c),width=2)
    d=D(im); d.polygon([(116,150),(208,148),(209,169),(117,171)],fill=H('e0d8b8')); 
    word(im,126,150,'NHÓM 04','2b2620',15)
    glow(im,160,76,120,'c0242f' if v else '3fc1b8',60); return vig(im,130)
def warden():
    im=sky([(0,'1a0c0c'),(180,'2a1210')]); d=D(im)
    for y in range(0,132,18): d.line((0,y,W,y),fill=H('120808'))
    d.rectangle((96,8,224,134),fill=H('15131c')); d.rectangle((100,12,220,134),fill=H('4c5562')); d.rectangle((106,18,214,134),fill=H('7a1c10'))
    for i,c in enumerate(('a83218','d8541e','ff8a30','ffc858')): d.rectangle((114+i*11,34+i*16,206-i*11,134),fill=H(c))
    ground(im,134,'2a1614','4a201a'); b=Image.open(A+'brute.png').convert('RGBA').crop((0,0,80,72)); ov(im,lambda q:q.ellipse((86,150,234,176),fill=(0,0,0,150))); im.alpha_composite(big(b,2.1),(76,18))
    random.seed(8); d=D(im); [d.point((random.randrange(W),random.randrange(HT)),fill=H(random.choice(['ffb04a','ff7a30','ffe0a0']))) for _ in range(120)]
    glow(im,160,96,150,'ff6a20',90); return vig(im,150)
ALL={'city':city1,'rise':rise,'horde':horde,'wall':lambda:wall(0),'gate':lambda:wall(1),'poster':poster,'seals':seals,'throne':throne,'arena':arena,'cell':lambda:cell(None,''),'tv':lambda:cell((0,),''),'tv2':lambda:cell((2,),''),
 'pill':lambda:scene(0).resize((320,180),0),'pill2':lambda:scene(1).resize((320,180),0),'guard':lambda:scene(2).resize((320,180),0),'dark':lambda:cell(None,'dark'),'rest':rest,'lift':lift,'fort':fb_fort,'renna':fb_renna,'kenza':fb_kenza,'fire':fb_fire,'truck':truck,
 'cart':cart,'haul':haul,'bar1':lambda:bar(1),'bar2':lambda:bar(2),'bar3':lambda:bar(3),'file':file,'kho':lambda:kho(1),'kho2':lambda:kho(2),'chase':chase,'mend':mend,'hide':hide,'cam':cam,'shard':shard,'cable':cable,'carve':carve,'warden':warden,'control':lambda:control(0),'pulse':lambda:pulse(0),'pulsev':lambda:pulse(1)}
if __name__=='__main__':
    ims=[]
    for k,f in ALL.items(): im=f().convert('RGB'); im.save(OUT+k+'.png'); ims.append(im)
    ims=ims[-18:]; n=5; b=Image.new('RGB',(n*324,((len(ims)+n-1)//n)*184)); [b.paste(im,((i%n)*324,(i//n)*184)) for i,im in enumerate(ims)]; b.save('/tmp/scenes.png')

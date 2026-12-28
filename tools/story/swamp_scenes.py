# Tranh cốt truyện khu vực 2, cùng cỡ và cùng cách vẽ với scenes.py. Dùng: python3 tools/story/swamp_scenes.py
from scenes import *
I=lambda n: Image.open(A+n+'.png').convert('RGBA')
def water(im,y,c='16302a',l='2f5a48',seed=2,n=90):
    d=D(im); d.rectangle((0,y,W,HT),fill=H(c)); d.line((0,y,W,y),fill=H(l)); random.seed(seed)
    for _ in range(n): q=random.randrange(y+2,HT); w=2+(q-y)//5; x=random.randrange(-6,W); d.line((x,q,x+random.randrange(w,w*3+3),q),fill=H(random.choice([l,'3f7a58','1f4438'])))
def pipe(im,x,y,r,l=60,c='4a5650'):
    d=D(im); d.rectangle((x,y-r,x+l,y+r),fill=H(c)); d.rectangle((x,y-r,x+l,y-r+3),fill=H('7a8a80')); d.rectangle((x,y+r-5,x+l,y+r),fill=H('2f3834')); d.ellipse((x-r//2,y-r,x+r//2,y+r),fill=H('6a7a70')); d.ellipse((x-r//2+3,y-r+4,x+r//2-3,y+r-4),fill=H('0f1512'))
def tiles(im,c='2c3a36',l='22302c',lit='3a4a44'):
    d=D(im); d.rectangle((0,0,W,HT),fill=H(c))
    for y in range(0,HT,15):
        d.line((0,y,W,y),fill=H(l)); d.line((0,y+1,W,y+1),fill=H(lit))
        for x in range(-12 if (y//15)%2 else 0,W,24): d.line((x,y,x,y+14),fill=H(l))
    random.seed(7)
    for _ in range(26): x=random.randrange(W); h=random.randrange(5,34); d.line((x,0,x,h),fill=H('3f6a3a')); d.point((x+1,h),fill=H('5b8a4a'))
def swamp(hand=0):
    im=sky([(0,'1d2a30'),(60,'3c5248'),(112,'8a9a62'),(180,'8a9a62')]); d=D(im); random.seed(3)
    for x in range(0,W,17): h=random.randrange(8,34); d.rectangle((x+6,106-h,x+7,106),fill=H('24322c')); d.line((x+6,106-h+8,x+1,106-h+2),fill=H('24322c')); d.line((x+7,106-h+12,x+13,106-h+5),fill=H('24322c'))
    d.rectangle((210,40,320,108),fill=H('26332e')); [d.rectangle((x,20,x+9,44),fill=H('26332e')) for x in (222,250,290)]; [d.rectangle((x,58,x+5,62),fill=H('d8c24a')) for x in (226,244,276,300)]
    ov(im,lambda q:[q.ellipse((x-r,y-r//2,x+r,y+r//2),fill=(170,200,120,26)) for x,y,r in ((228,14,26),(256,8,34),(296,12,30),(60,100,70),(180,104,90))])
    water(im,106,'22382c','4a6a48'); 
    if hand:
        pipe(im,196,104,34,130); d=D(im); [d.rectangle((188+i%3,130+i*2,206,132+i*2),fill=H('6a7a3a')) for i in range(8)]
        for x,y,w,h,c in ((60,144,30,10,'4a3a2e'),(92,150,24,8,'5a5a4a'),(150,146,36,12,'3f3a34'),(128,158,22,9,'6a4a3a'),(36,160,28,9,'4a4a44')): d.rectangle((x,y,x+w,y+h),fill=H(c)); d.line((x,y,x+w,y),fill=H('8a7a5a'))
        d.polygon([(112,150),(124,150),(122,116),(113,116)],fill=H('b0a08a')); d.rectangle((110,104,126,118),fill=H('b8a894')); [d.rectangle((108+i*5,90-(3 if i in(1,2) else 0),111+i*5,106),fill=H('b8a894')) for i in range(4)]; d.rectangle((126,106,131,112),fill=H('b8a894')); d.rectangle((111,136,124,140),fill=H('6b7480')); d.line((112,117,112,150),fill=H('7a6a5a'))
        ov(im,lambda q:q.ellipse((92,146,146,158),outline=(170,210,150,140))); glow(im,118,110,40,'d8f0a0',50); return vig(im,190)
    for x,y,r in ((20,96,20),(60,78,15),(262,92,24)): pipe(im,x,y,r,200 if x>200 else 0 or 24); 
    d=D(im)
    for x,y,h in ((20,104,40),(60,86,30),(262,104,40)): d.rectangle((x-6,y,x+4,y+h),fill=H('6a7a2e')); d.rectangle((x-6,y,x-4,y+h),fill=H('9ab04a'))
    d.polygon([(96,150),(236,150),(250,180),(80,180)],fill=H('2a2a26')); d.line((96,150,236,150),fill=H('4a4a3e'))
    for i,x in enumerate((112,140,170,200)): st(im,shade(who(i,0,x>160),'10140f',.45),x,172,1.4)
    return vig(im,170)
def tape():
    im=sky([(0,'161d1c'),(180,'0d1211')]); tiles(im); d=D(im); d.rectangle((0,128,W,HT),fill=H('3a3026')); d.line((0,128,W,128),fill=H('6a5640')); [d.line((0,y,W,y),fill=H('2e261e')) for y in range(138,HT,12)]
    d.rectangle((84,54,236,140),fill=H('15181a')); d.rectangle((88,58,232,136),fill=H('4a5250')); d.rectangle((88,58,232,61),fill=H('7a8684')); d.rectangle((96,66,224,110),fill=H('1c2120'))
    for cx in (128,192):
        d.ellipse((cx-19,70-1,cx+19,107),fill=H('5a4632')); d.ellipse((cx-9,79,cx+9,97),fill=H('c8cec8')); d.ellipse((cx-3,85,cx+3,91),fill=H('1c2120')); [d.line((cx,88,cx+int(8*math.cos(a)),88+int(8*math.sin(a))),fill=H('1c2120')) for a in (0.4,2.5,4.6)]
    d.line((128,107,192,107),fill=H('8a6a48')); d.rectangle((150,100,170,110),fill=H('6b7480')); [d.rectangle((100+i*17,118,112+i*17,130),fill=H('c0402c' if i==3 else '8a9290')) for i in range(5)]; d.rectangle((196,116,226,130),fill=H('d8cfa0')); d.polygon([(211,129),(203,119),(205,118),(212,128)],fill=H('c0313c')); word(im,98,56,'Đ-02','2a2f2e',8)
    d=D(im); d.line((236,120,262,132,290,128,320,140),fill=H('15181a'),width=2); d.ellipse((94,112,97,115),fill=H('ff5a4a')); light(im,[(160,94,110,60,190)],170); glow(im,96,113,16,'ff5a4a',120); return vig(im)
def lake(k):
    im=sky([(0,'16211f'),(180,'1f3029')]); tiles(im,'26332f','1c2724','33433d'); d=D(im)
    for x in (12,92,172,252): d.rectangle((x,30,x+52,76),fill=H('151c1a')); [d.rectangle((x+4+i*8,30,x+8+i*8,76),fill=H('4a5a52')) for i in range(6)]; d.ellipse((x+18,8,x+34,24),outline=H('c29a35'),width=2)
    d.rectangle((0,92,W,HT),fill=H('2f2a1e')); random.seed(5); [d.line((x,y,x+random.randrange(4,16),y),fill=H(random.choice(['3d3626','25211a','4a5a34']))) for x,y in [(random.randrange(W),random.randrange(94,HT)) for _ in range(120)]]; d.line((0,92,W,92),fill=H('55604a'))
    if k==0:
        d.rectangle((0,78,70,110),fill=H('3a4642')); [d.rectangle((i*14,110+i*7,70+0*i,117+i*7),fill=H('4a5852')) for i in range(4)]; 
        for i,x in ((0,34),(1,14),(2,54)): st(im,shade(who(i,0),'0f1613',.35),x,84,1.3)
        r=who(3,0).crop((0,0,24,20)); r=r.resize((60,50),0); im.alpha_composite(r,(168,86)); d=D(im); d.ellipse((160,128,238,146),fill=H('4a3e28')); d.ellipse((166,126,232,138),fill=H('352c1c')); im.alpha_composite(r.crop((0,0,60,44)),(168,86)); d=D(im); [d.line((x,134,x+9,134),fill=H('6a5a3a')) for x in (170,196,216)]
        glow(im,300,14,40,'ff3a2a',150); d.rectangle((292,10,306,18),fill=H('ff5a4a')); light(im,[(200,112,70,44,170),(40,70,56,40,120)],130)
    else:
        for i in range(60): x=random.randrange(196,320); y=random.randrange(40,170); d.line((x,y,x-random.randrange(4,14),y+random.randrange(6,20)),fill=H(random.choice(['3f8a68','6fc49a','2a5f4a','bfe8d0'])))
        d.polygon([(200,180),(214,120),(236,80),(270,44),(320,30),(320,180)],fill=H('2a6a50')); [d.line((214+i*9,176-i*3,250+i*8,60+i*4),fill=H('6fc49a')) for i in range(9)]; [d.ellipse((x,y,x+7,y+5),fill=H('d8f4e4')) for x,y in ((204,132),(214,112),(226,92),(208,150),(240,70),(200,166),(258,52))]
        st(im,who(1,3),94,160,2.3); st(im,who(3,2),150,164,2.2); d=D(im); d.line((112,132,140,136),fill=H('e8b98f'),width=5); d.rectangle((124,131,132,139),fill=H('f0c4a0')); d.ellipse((60,156,190,174),fill=H('352c1c')); light(im,[(126,122,80,60,190)],110)
    return vig(im,170)
def door(mode=0):
    im=sky([(0,'161d1c'),(180,'0f1514')]); tiles(im); d=D(im); d.rectangle((92,12,228,132),fill=H('15181a')); d.rectangle((97,17,223,132),fill=H('5a665e')); d.rectangle((103,24,217,132),fill=H('0a0d0c'))
    for s in (0,1):
        x=103+s*58; d.rectangle((x,24,x+56,132),fill=H('44504a')); [d.rectangle((x,y,x+56,y+3),fill=H('2c3630')) for y in (44,78,112)]; [d.rectangle((x+6+i*22,50+j*34,x+20+i*22,70+j*34),outline=H('55635b')) for i in range(2) for j in range(2)]
    d.rectangle((156,24,164,132),fill=H('c29a35')); [d.rectangle((156,y,164,y+5),fill=H('2f2d31')) for y in range(24,132,12)]; d.ellipse((153,4,167,16),fill=H('ff5a4a')); d.rectangle((0,132,W,HT),fill=H('2f3a34')); d.line((0,132,W,132),fill=H('55635b')); [d.line((0,y,W,y),fill=H('26302b')) for y in range(142,HT,11)]
    if mode==0:
        put(im,who(3,0,False,True),118,124); put(im,who(1,0,True,True),146,124); put(im,who(0,0,True),236,112); put(im,who(2,0),60,112)
    else: [put(im,who(i,0,i>1),104+i*30,122) for i in range(4)]
    light(im,[(150,128,90,40,180)],120); glow(im,160,10,30,'ff5a4a',110); return vig(im)
def tank(on):
    im=sky([(0,'101716'),(180,'0b100f')]); tiles(im,'1f2a27','172120','283531'); d=D(im)
    for x in (8,252):
        d.rectangle((x,26,x+60,146),fill=H('3a4642')); d.rectangle((x+5,34,x+55,138),fill=H('0f1614')); d.polygon([(x+5,34),(x+30,60),(x+14,80),(x+38,100),(x+20,138),(x+5,138)],fill=H('22302c')); [d.line((x+a,b,x+a+9,b+13),fill=H('7a9088')) for a,b in ((20,44),(34,70),(18,96))]
    d.rectangle((92,8,228,158),fill=H('15181a')); d.rectangle((96,12,224,22),fill=H('5a665e')); d.rectangle((96,146,224,156),fill=H('5a665e')); g='2f7a5a' if on else '101a17'; d.rectangle((100,22,220,146),fill=H(g))
    if on: ov(im,lambda q:[q.rectangle((100+i*5,22,220-i*5,146),fill=(140,255,190,9)) for i in range(9)])
    d=D(im); c,l=('1d3f34','4a8a6a') if on else ('0c1412','141f1c')
    d.ellipse((132,44,176,84),fill=H(c)); d.ellipse((120,74,196,138),fill=H(c)); d.line((182,88,200,70,204,46),fill=H(c),width=9); [d.line((204,46,197+i*4,34),fill=H(c),width=3) for i in range(4)]; d.line((132,90,118,104,112,124),fill=H(c),width=9); d.line((140,130,126,146),fill=H(c),width=7); d.line((176,128,190,146),fill=H(c),width=9)
    if on:
        d.ellipse((146,58,154,65),fill=H('e8e0cc')); d.ellipse((149,60,152,64),fill=H('15131c')); d.arc((136,46,172,80),200,300,fill=H(l)); d.arc((124,78,190,134),190,260,fill=H(l)); [d.ellipse((x,y,x+r,y+r),outline=H('9affd0')) for x,y,r in ((112,36,4),(208,50,3),(116,70,3),(204,112,5),(196,32,3),(128,30,2))]
        m=Image.new('RGBA',im.size); word(m,112,96,'LẠNH','c8fbe0',30); m=m.crop((100,90,224,140)); im.alpha_composite(m,(100,92)); d=D(im); [d.line((x,128,x+random.choice([-1,1]),128+h),fill=H('c8fbe0',150)) for x,h in ((118,10),(140,7),(168,12),(192,8))]
        glow(im,160,86,80,'6fffb8',70)
    for i,x in enumerate((26,62,234,272)): st(im,shade(who(i,0,x>160),'070b0a',.6 if on else .85),x,180,1.7)
    return vig(im,150 if on else 210)
def filters():
    im=sky([(0,'1a2220'),(180,'121816')]); d=D(im); [d.line((0,y,W,y),fill=H('202a27')) for y in range(0,HT,10)]
    d.rectangle((40,62,280,156),fill=H('15181a')); d.rectangle((44,66,276,152),fill=H('7a8684')); d.rectangle((44,66,276,70),fill=H('b0bcba')); d.rectangle((52,76,268,146),fill=H('5a6664'))
    for i in range(4):
        x=66+i*50; d.ellipse((x,84,x+38,96),fill=H('2a2f2e')); d.rectangle((x,90,x+38,128),fill=H('1c201f')); d.ellipse((x,122,x+38,136),fill=H('15181a')); d.ellipse((x+4,85,x+34,95),fill=H('0c0e0e')); [d.line((x+6+j*7,92,x+4+j*7+random.randrange(5),126),fill=H('33302a')) for j in range(4)]; d.rectangle((x,104,x+38,108),fill=H('4a4438')); [d.point((x+random.randrange(38),138+random.randrange(6)),fill=H('0c0e0e')) for _ in range(22)]
    d.ellipse((58,136,110,146),fill=H('15181a')); light(im,[(160,108,130,60,200)],180); glow(im,160,60,90,'d8f0c0',50); return vig(im)
def eter():
    im=sky([(0,'0f1514'),(180,'0a0e0d')]); d=D(im); d.rectangle((40,2,280,150),fill=H('2f3a38')); d.rectangle((40,2,280,6),fill=H('5a6a66')); d.rectangle((52,14,268,138),fill=H('07120f')); [d.line((52,y,268,y),fill=H('0b1c17')) for y in range(15,138,3)]
    random.seed(4); [d.rectangle((64+c*50,96+r*13,64+c*50+random.randrange(18,42),102+r*13),fill=H(random.choice(['10261f','15322a','0d1f1a']))) for r in range(3) for c in range(4)]
    for x,y,r in ((226,40,30),(250,64,26),(204,104,22),(240,112,28)): d.ellipse((x-r,y-r*.7,x+r,y+r*.7),fill=H('030606')); d.arc((x-r,y-r*.7,x+r,y+r*.7),random.randrange(360),random.randrange(360,700),fill=H('7a3a1a'))
    d.rectangle((40,150,280,HT),fill=H('1c2422')); [d.rectangle((70+i*17,158,82+i*17,166),fill=H('39463f')) for i in range(11)]; glow(im,140,60,110,'3fe0a0',50); return vig(im,120)
def box():
    im=sky([(0,'1c201f'),(180,'141816')]); d=D(im); [d.line((0,y,W,y),fill=H('232927')) for y in range(0,HT,12)]
    p=Image.new('RGBA',(170,126),H('e8e0c8')); q=ImageDraw.Draw(p); q.rectangle((8,8,161,104),fill=H('3a3a34')); q.rectangle((8,78,161,104),fill=H('5a4a38')); q.polygon([(52,44),(112,44),(122,56),(62,56)],fill=H('a8b4b8')); q.rectangle((62,56,122,86),fill=H('6a767a')); q.polygon([(52,44),(62,56),(62,86),(52,74)],fill=H('4a5458')); q.rectangle((86,64,98,76),fill=H('15181a')); q.rectangle((90,67,94,73),fill=H('7be0ff')); q.line((62,60,122,60),fill=H('c8d4d8')); q.rectangle((8,8,161,12),fill=H('2a2a26'))
    word(p,16,108,'Chìa khóa','2f4a8a',12); p=p.rotate(-5,expand=True,resample=0); ov(im,lambda k:k.rectangle((82,34,254,164),fill=(0,0,0,110))); im.alpha_composite(p,(74,18)); d=D(im); d.rectangle((226,128,262,180),fill=H('e6c23a')); d.rectangle((216,112,250,134),fill=H('f0c4a0')); [d.rectangle((208,114+i*5,220,117+i*5),fill=H('f0c4a0')) for i in range(4)]; light(im,[(166,88,110,70,200)],170); return vig(im,130)
def knock():
    im=sky([(0,'121917'),(180,'0c1110')]); tiles(im,'222c29','1a2321','2c3835'); d=D(im); d.rectangle((0,70,W,HT),fill=H('3a4642')); [d.line((x,70,x+(x-160)//2,180),fill=H('2c3633')) for x in range(-160,480,26)]; [d.line((0,y,W,y),fill=H('2c3633')) for y in (84,102,126,154)]; d.line((0,70,W,70),fill=H('5a6a62'))
    ov(im,lambda q:[q.ellipse((166-r,136-r*.42,166+r,136+r*.42),outline=(160,255,205,190-i*42),width=2) for i,r in enumerate((16,38,64,96))])
    f=who(0,0,False,True).resize((60,70),0); im.alpha_composite(f,(96,72)); d=D(im); d.line((140,112,160,130),fill=H('8a5a3c'),width=7); d.ellipse((156,126,170,139),fill=H('8a5a3c')); 
    for i,x in ((3,30),(1,236),(2,272)): st(im,shade(who(i,0,x>160),'0f1513',.35),x,112,1.5)
    light(im,[(150,122,110,56,190)],140); glow(im,166,136,60,'8dffcf',70); return vig(im)
def rest2():
    im=sky([(0,'1a2422'),(180,'121a18')]); tiles(im); d=D(im); d.rectangle((0,122,W,HT),fill=H('2f3a34')); d.line((0,122,W,122),fill=H('55635b')); d.rectangle((108,22,212,74),fill=H('15181a')); d.rectangle((112,26,208,70),fill=H('1d4a3c')); random.seed(2); [d.line((x,y,x+random.randrange(4,14),y),fill=H('2f6a52')) for x,y in [(random.randrange(112,194),random.randrange(28,70)) for _ in range(26)]]; ov(im,lambda q:q.ellipse((150,40,196,58),fill=(5,20,16,150)))
    bench(im,96,118,130)
    for c,x in ((0,100),(3,134),(2,176)): put(im,who(c,0,x>160,True),x,99)
    put(im,who(1,0,True),250,112); light(im,[(160,104,130,60,175)],130); glow(im,160,48,60,'6fffc0',60); return vig(im)
def deep(k):
    im=sky([(0,'070d0c'),(180,'10211c')]); d=D(im); random.seed(6); [d.polygon([(x,0),(x+9,0),(x+4,random.randrange(8,34))],fill=H('16211e')) for x in range(0,W,11)]; water(im,84,'0c1c18','1c3a30',4,70)
    if k:
        b=I('mireborn').crop((200,0,400,150)); im.alpha_composite(b.resize((300,225),0).crop((0,0,300,150)),(10,2)); h=I('mirehand'); im.alpha_composite(h,(6,104)); im.alpha_composite(h.transpose(Image.FLIP_LEFT_RIGHT),(224,104)); glow(im,160,86,100,'8dffb0',60)
    d=D(im); d.polygon([(70,150),(250,150),(280,180),(40,180)],fill=H('39443f')); d.line((70,150,250,150),fill=H('7a8a80')); [d.line((x,150,x+(x-160)//5,180),fill=H('2a332f')) for x in range(82,250,24)]
    for i,x in enumerate((112,138,164,190)): st(im,shade(who(i,0,x>160),'060a09',.55),x,176,1.2)
    if not k: glow(im,160,120,90,'6fffc0',60)
    return vig(im,170)
ALL2={'swamp':swamp,'hand':lambda:swamp(1),'tape':tape,'lake':lambda:lake(0),'pull':lambda:lake(1),'door':door,'tank':lambda:tank(1),'tank0':lambda:tank(0),'filter':filters,'eter':eter,'box':box,'knock':knock,'rest2':rest2,'deep':lambda:deep(0),'mireborn':lambda:deep(1)}
if __name__=='__main__':
    ims=[]
    for k,f in ALL2.items(): im=f().convert('RGB'); im.save(OUT+k+'.png'); ims.append(im)
    n=4; b=Image.new('RGB',(n*484,((len(ims)+n-1)//n)*274)); [b.paste(im.resize((480,270),0),((i%n)*484,(i//n)*274)) for i,im in enumerate(ims)]; b.save('/tmp/scenes2.png')

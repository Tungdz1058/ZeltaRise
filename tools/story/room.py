from PIL import Image, ImageDraw, ImageFilter
import random
import os
HERE=os.path.dirname(os.path.abspath(__file__)); A=HERE+'/../../assets/img/'
P=Image.open(A+'players.png').convert('RGBA'); F=Image.open(A+'faces.png').convert('RGBA'); PR=Image.open(A+'props.png').convert('RGBA'); FX=Image.open(A+'fixtures.png').convert('RGBA')
def H(h,a=255): return tuple(int(h[i:i+2],16) for i in (0,2,4))+(a,)
def who(c,f=0,flip=False,sit=False):
    s=P.crop((f*24,c*28,f*24+24,c*28+28))
    if flip: s=s.transpose(Image.FLIP_LEFT_RIGHT)
    if sit:  # ngồi: rút chân lại
        t=Image.new('RGBA',(24,28)); t.paste(s.crop((0,0,24,22)),(0,3)); t.paste(s.crop((0,24,24,28)),(1,24)); s=t
    return s
def base(tv):
    random.seed(4); im=Image.new('RGBA',(320,180),H('20242b')); d=ImageDraw.Draw(im)
    d.rectangle((0,0,319,92),fill=H('343b45'))
    for y in range(0,92,23):
        d.line((0,y,319,y),fill=H('2a3038'))
        for x in range(-20 if (y//23)%2 else 0,320,46): d.line((x,y,x,y+22),fill=H('2a3038')); d.line((x+1,y+1,x+44,y+1),fill=H('3d4550'))
    for _ in range(26):   # vệt gỉ, bẩn
        x=random.randrange(320); y=random.randrange(0,70); l=random.randrange(6,26); d.line((x,y,x,y+l),fill=H(random.choice(['4a3a30','5a4030','2c323a'])))
    for y in range(92,180,16):
        for x in range(0,320,16):
            c=random.choice(['2f353d','2d333b','31373f']); d.rectangle((x,y,x+15,y+15),fill=H(c)); d.line((x,y,x+15,y),fill=H('262b32')); d.line((x,y,x,y+15),fill=H('262b32'))
    d.rectangle((0,88,319,93),fill=H('1a1d23')); d.line((0,88,319,88),fill=H('4c5562'))
    # cửa cuốn bên trái
    d.rectangle((20,22,82,90),fill=H('1a1d23')); 
    for y in range(24,82,6): d.rectangle((23,y,79,y+4),fill=H('5d5148')); d.line((23,y,79,y),fill=H('7d6a58')); d.line((23,y+4,79,y+4),fill=H('3f362f'))
    d.rectangle((23,82,79,90),fill=H('08090c')); 
    for x in range(20,83,8): d.polygon([(x,18),(x+4,18),(x,22),(x-4,22)],fill=H('d9a02e'))
    # song sắt bên phải
    d.rectangle((246,16,312,90),fill=H('0f1116'))
    for x in range(248,312,8): d.rectangle((x,16,x+2,90),fill=H('6b7480')); d.line((x,16,x,90),fill=H('98a2ad'))
    d.rectangle((244,14,314,18),fill=H('4c5562')); d.rectangle((244,50,314,52),fill=H('4c5562'))
    # màn hình
    d.rectangle((158,0,162,10),fill=H('15131c')); d.rectangle((112,8,208,72),fill=H('15131c')); d.rectangle((114,10,206,70),fill=H('4c5562')); d.rectangle((117,13,203,67),fill=H('0b0c10'))
    if tv:
        f=F.crop((tv[0]*64,256,tv[0]*64+64,320)).crop((0,2,64,56)); sc=Image.new('RGBA',(86,54),H('3a121b')); sc.paste(f,(11,0)); 
        dd=ImageDraw.Draw(sc)
        for x in (0,6,78,84): dd.rectangle((x,0,x+2,53),fill=H('551822'))
        ov=Image.new('RGBA',sc.size); o=ImageDraw.Draw(ov)
        for y in range(0,54,2): o.line((0,y,85,y),fill=(0,0,0,46))
        o.rectangle((3,3,23,9),fill=H('d8323a')); sc.alpha_composite(ov); im.paste(sc,(117,13)); d.rectangle((122,17,123,18),fill=(255,255,255,255)); d.rectangle((126,17,136,18),fill=(255,220,220,255))
    else: d.rectangle((158,39,161,41),fill=H('8a4a52'))
    return im
def put(im,s,x,y,shade=0):
    sh=Image.new('RGBA',im.size); ImageDraw.Draw(sh).ellipse((x+3,y+25,x+21,y+30),fill=(0,0,0,110)); im.alpha_composite(sh)
    if shade: 
        k=Image.new('RGBA',s.size,(12,16,26,shade)); s=Image.composite(Image.alpha_composite(s,k),s,s.split()[3])
        a=s.copy(); 
    im.alpha_composite(s,(x,y))
def tray(im,x,y,n):
    d=ImageDraw.Draw(im); d.rectangle((x+4,y+5,x+7,y+15),fill=H('4c5562')); d.rectangle((x+19,y+5,x+22,y+15),fill=H('4c5562'))
    d.rectangle((x,y,x+27,y+5),fill=H('15131c')); d.rectangle((x+1,y+1,x+26,y+4),fill=H('98a2ad')); d.line((x+1,y+1,x+26,y+1),fill=H('dfe6ee'))
    for i in range(n): d.rectangle((x+4+i*6,y+1,x+6+i*6,y+2),fill=H('ffffff')); d.point((x+6+i*6,y+2),fill=H('c0c8d4'))
def light(im,spots,dark=150):
    m=Image.new('L',im.size,dark); d=ImageDraw.Draw(m)
    for (x,y,rx,ry,k) in spots:
        g=Image.new('L',im.size,0); ImageDraw.Draw(g).ellipse((x-rx,y-ry,x+rx,y+ry),fill=k); g=g.filter(ImageFilter.GaussianBlur(14)); 
        m=Image.composite(Image.eval(m,lambda v:0),m,g) if False else Image.fromarray((__import__('numpy').clip(__import__('numpy').array(m).astype(int)-__import__('numpy').array(g),0,255)).astype('uint8'))
    b=Image.new('RGBA',im.size,(8,10,20,255)); b.putalpha(m); im.alpha_composite(b)
def glow(im,x,y,r,c,a):
    g=Image.new('RGBA',im.size,H(c,0)); m=Image.new('L',im.size,0); ImageDraw.Draw(m).ellipse((x-r,y-r*.7,x+r,y+r*.7),fill=a); g.putalpha(m.filter(ImageFilter.GaussianBlur(16))); im.alpha_composite(g)
def bench(im,x,y,w):
    d=ImageDraw.Draw(im); d.rectangle((x,y,x+w,y+5),fill=H('15131c')); d.rectangle((x+1,y+1,x+w-1,y+4),fill=H('6e5238')); d.line((x+1,y+1,x+w-1,y+1),fill=H('9a7248')); 
    for q in (x+4,x+w-7): d.rectangle((q,y+5,q+3,y+11),fill=H('15131c'))
def guard(flip):
    s=Image.new('RGBA',(24,34)); d=ImageDraw.Draw(s); r=lambda x,y,w,h,c:d.rectangle((x,y,x+w-1,y+h-1),fill=H(c))
    r(7,2,11,9,'2b313a'); r(6,8,13,2,'1f242b'); r(9,6,9,3,'7a1c26'); r(15,6,2,1,'ff8a7a'); r(8,11,9,4,'20252c'); r(5,14,14,10,'39414c'); r(5,14,3,10,'2b313a'); r(8,16,8,5,'4c5562'); r(5,22,14,2,'15131c'); r(7,24,4,7,'262b33'); r(13,24,4,7,'262b33'); r(6,30,6,2,'0f1116'); r(13,30,6,2,'0f1116')
    r(12,18,14,2,'15131c'); r(10,17,5,4,'22272e'); r(3,15,3,7,'39414c')
    a=s.copy(); px=s.load(); o=a.load()
    for y in range(34):
        for x in range(24):
            if px[x,y][3]==0 and any(0<=x+i<24 and 0<=y+j<34 and px[x+i,y+j][3] for i,j in((1,0),(-1,0),(0,1),(0,-1))): o[x,y]=(21,19,28,255)
    return a.transpose(Image.FLIP_LEFT_RIGHT) if flip else a
def scene(k):
    im=base((0,) if k==0 else (1,) if k==1 else None if k==3 else (2,)); bench(im,176,104,58)
    if k<2:
        put(im,who(0,0),92,92); put(im,who(3,0,k==1),130,96); tray(im,150,112,4 if k==0 else 3); put(im,who(2,0,True,True),188,85); put(im,who(1,0,True),272,78,90)
        light(im,[(160,40,64,44,150),(150,108,92,36,165),(280,98,22,24,40)]); glow(im,160,60,70,'c0242f',60)
    else:
        put(im,who(0,0),84,92,70); put(im,who(3,0),124,96,70); tray(im,150,112,1); put(im,who(2,0,False,True),188,85,70); put(im,who(1,0,True),276,84)
        g=guard(False); sh=Image.new('RGBA',im.size); ImageDraw.Draw(sh).ellipse((240,108,262,114),fill=(0,0,0,120)); im.alpha_composite(sh); im.alpha_composite(g.resize((28,40),0),(238,74))
        light(im,[(160,40,54,38,90),(268,98,46,38,170),(140,112,66,26,85)]); glow(im,160,60,60,'c0242f',45)
    return im.resize((1280,720),0)

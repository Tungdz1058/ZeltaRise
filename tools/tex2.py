import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
R='/home/claude/zf2/tex/'; rng=np.random.default_rng(5)
def fbm(n,f0,oc,ax=1.0,ay=1.0,pw=1.0):
    F=np.fft.fftfreq(n)*n; fx,fy=np.meshgrid(F*ax,F*ay); r=np.hypot(fx,fy); r[0,0]=1
    a=np.where((r>=f0),r**(-pw-1),0); a[0,0]=0
    z=np.fft.ifft2(a*np.exp(2j*np.pi*rng.random((n,n)))).real; z-=z.min(); s=np.argsort(np.argsort(z.ravel())).reshape(n,n)/(n*n-1); return s
n=1024   # r: mảng lớn, g: vừa, b: vệt chảy dọc, a không dùng
Image.fromarray((np.stack([fbm(n,2,5,pw=.9),fbm(n,6,5,pw=.35),fbm(n,3,5,ax=.35,ay=5.0,pw=.6)],-1)*255).astype('u1')).save(R+'noise.png')
# mặt kính đèn pin: lõi sáng, quầng, vệt bẩn
m=512; y,x=np.mgrid[0:m,0:m]; x=(x-m/2)/(m/2); y=(y-m/2)/(m/2); r=np.hypot(x,y); th=np.arctan2(y,x)
v=1.0*np.exp(-(r/.30)**2)+.42*np.exp(-(r/.62)**4)+.10*np.exp(-((r-.70)/.035)**2)+.05*np.exp(-((r-.47)/.03)**2)
v*=1+.05*np.sin(th*9+1)+.04*np.sin(th*23); q=fbm(m,3,4,pw=.6); v*=.86+.28*q; v*=np.clip((.97-r)/.10,0,1); v=np.clip(v,0,1)
Image.fromarray((np.stack([v,v*.985,v*.94],-1)*255).astype('u1')).save(R+'cookie.png')
# chữ in trên container, tên hãng tự đặt
f=lambda s: ImageFont.truetype('/home/claude/zf2/ui.ttf',s)
wear=np.array(Image.open(R+'noise.png').resize((1024,512)))[:,:,1]/255.
for i,(a,b,c) in enumerate([('MERIDIAN','FREIGHT LINES','MRDU 204817 3'),('NORTH QUAY','CONTAINER CO.','NQCU 618204 5'),('HALVEK','LOGISTICS','HVKU 990172 1'),('OSTRA SEA','CARGO','OSTU 447301 8')]):
    im=Image.new('L',(1024,512),0); d=ImageDraw.Draw(im); s=190
    while d.textlength(a,f(s))>960: s-=6
    d.text((24,20),a,255,f(s)); d.text((30,20+s*1.12),b,220,f(76)); d.text((1000-d.textlength(c,f(62)),420),c,235,f(62)); d.rectangle([30,400,560,406],fill=200)
    al=np.array(im)/255.*np.clip((wear-.22)/.2,0,1)
    o=np.zeros((512,1024,4),'u1'); o[...,:3]=[214,209,196]; o[...,3]=(al*235).astype('u1'); Image.fromarray(o).save(R+f'label{i}.png')
# máu: vũng và vệt, có độ nổi
def blood(i,kind):
    m=512; y,x=np.mgrid[0:m,0:m]; h=np.zeros((m,m)); k=rng.integers(1,1e6); g=np.random.default_rng(k)
    c=g.normal(0,.10,2)*m+m/2; nn=fbm(m,3,4,pw=.6)-.5
    base={0:.23,1:.13,2:.09,3:.28}[kind]*m
    ang=np.arctan2(y-c[1],x-c[0]); w=sum(g.normal(0,.11)*np.cos(j*ang+g.random()*6.3) for j in range(2,9)); rr=np.hypot(x-c[0],y-c[1])
    h=np.maximum(h,np.clip((base*(1+w)+nn*70-rr)/18,0,1))
    for _ in range({0:60,1:120,2:150,3:30}[kind]):
        a=g.random()*6.283; L=base*(.8+g.exponential(.75)); s=g.exponential(5.5)+1.5; px,py=c[0]+np.cos(a)*L,c[1]+np.sin(a)*L; el=1+g.random()*3*(kind>0)
        dx,dy=x-px,y-py; u=dx*np.cos(a)+dy*np.sin(a); vv=-dx*np.sin(a)+dy*np.cos(a); h=np.maximum(h,np.clip((s-np.hypot(u/el,vv))/2.2,0,1))
    ed=np.minimum(np.minimum(x,m-1-x),np.minimum(y,m-1-y)); h*=np.clip(ed/24,0,1)
    a=np.clip(h*1.6,0,1); thick=np.array(Image.fromarray((h*255).astype('u1')).filter(ImageFilter.GaussianBlur(5)))/255.
    dark=.35+.65*(1-thick); col=np.stack([.30*dark+.05,.018*dark+.004,.014*dark+.004],-1)
    o=np.dstack([col*255,a*245]).astype('u1'); Image.fromarray(o).save(R+f'blood{i}.png')
    H=thick*3+nn*.25; gy,gx=np.gradient(H*6); N=np.dstack([-gx,gy,np.ones_like(H)]); N/=np.linalg.norm(N,axis=2,keepdims=True); Image.fromarray(((N*.5+.5)*255).astype('u1')).save(R+f'blood{i}_n.png')
for i,k in enumerate([0,1,2,3]): blood(i,k)

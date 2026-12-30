import numpy as np
from PIL import Image, ImageFilter
rng=np.random.default_rng(9); im=Image.open('/home/claude/zf2/models/fat_0.png').convert('RGB'); N=2048
a=np.array(im.resize((N,N),Image.LANCZOS)).astype('f4')/255; y,x=np.mgrid[0:N,0:N]
def fbm(f0,pw):
    F=np.fft.fftfreq(N)*N; fx,fy=np.meshgrid(F,F); r=np.hypot(fx,fy); r[0,0]=1; q=np.where(r>=f0,r**(-pw-1),0); z=np.fft.ifft2(q*np.exp(2j*np.pi*rng.random((N,N)))).real; z=(z-z.mean())/z.std(); return z
bg=np.abs(a-np.array([120,125,120])/255.).max(2)<.05; g=a.mean(2)
skin=(~bg)&((a[...,0]>a[...,2]+.03)); skin=np.array(Image.fromarray((skin*255).astype('u1')).filter(ImageFilter.GaussianBlur(9))).astype('f4')/255
torso=((y>.3*N)&(x>.36*N)&(x<.99*N)); H=np.zeros((N,N),'f4'); M=np.zeros((N,N),'f4')
for _ in range(150):          # mụn mủ căng trên bụng, vai, lưng
    cx,cy=rng.uniform(.38,.97)*N,rng.uniform(.31,.97)*N; r=rng.gamma(3,7)+9
    x0,x1,y0,y1=int(max(0,cx-r*2)),int(min(N,cx+r*2)),int(max(0,cy-r*2)),int(min(N,cy+r*2)); d=np.hypot(x[y0:y1,x0:x1]-cx,y[y0:y1,x0:x1]-cy)/r
    H[y0:y1,x0:x1]=np.maximum(H[y0:y1,x0:x1],np.sqrt(np.clip(1-d*d,0,1))*min(1.6,r/18)); M[y0:y1,x0:x1]=np.maximum(M[y0:y1,x0:x1],np.clip(1.25-d,0,1))
H*=skin; M*=skin; v=np.abs(fbm(5,.9)); vein=np.clip(1-v/.055,0,1)*np.clip(fbm(2,1.)*.6+.35,0,1)*skin*torso
fine=fbm(90,.2); mid=fbm(14,.6); blood=np.clip((fbm(3,.8)-1.05)/.35,0,1)
c=a*(1+fine[...,None]*.045)*(1+mid[...,None]*.05); c=c*.92
c=c*(1-vein[...,None]*.55)+np.array([.16,.10,.17])*vein[...,None]*.55
p=np.clip(M,0,1)[...,None]; c=c*(1-p*.5)+np.array([.62,.55,.20])*p*.5; ring=np.clip(M*(1-H)*2,0,1)[...,None]; c=c*(1-ring*.5)+np.array([.38,.10,.08])*ring*.5
b=blood[...,None]*(1-.0); c=c*(1-b*.85)+np.array([.19,.012,.01])*b*.85
Image.fromarray((np.clip(c,0,1)*255).astype('u1')).save('/home/claude/zf2/mat/fat_c.png')
G=lambda q,s: np.array(Image.fromarray((np.clip(q,0,1)*255).astype('u1')).filter(ImageFilter.GaussianBlur(s))).astype('f4')/255
h=(G(g,1.2)-G(g,8))*16+(G(g,5)-G(g,34))*10+H*7+vein*1.2+fine*.10+mid*.35; gy,gx=np.gradient(h); n=np.dstack([-gx,gy,np.ones_like(h)*1.0]); n/=np.linalg.norm(n,axis=2,keepdims=True); Image.fromarray(((n*.5+.5)*255).astype('u1')).save('/home/claude/zf2/mat/fat_n.png')
ro=.62+fine*.03-skin*.10-np.clip(M,0,1)*.30-blood*.35; em=np.clip(np.clip(M,0,1)*.9+vein*.35,0,1)
Image.fromarray((np.dstack([np.clip(.75+G(g,4)*.4,0,1),np.clip(ro,.12,1),em])*255).astype('u1')).save('/home/claude/zf2/mat/fat_mr.png'); Image.fromarray((np.clip(c,0,1)*255).astype('u1')).resize((800,800)).save('/tmp/fatc.jpg')

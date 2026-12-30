import numpy as np
from PIL import Image, ImageFilter
R='/home/claude/zf2/tex/'; rng=np.random.default_rng(21); m=512
def fbm(n,f0,pw):
    F=np.fft.fftfreq(n)*n; fx,fy=np.meshgrid(F,F); r=np.hypot(fx,fy); r[0,0]=1; a=np.where(r>=f0,r**(-pw-1),0); z=np.fft.ifft2(a*np.exp(2j*np.pi*rng.random((n,n)))).real; return np.argsort(np.argsort(z.ravel())).reshape(n,n)/(n*n-1)
y,x=np.mgrid[0:m,0:m]; x=(x-m/2)/(m/2); y=(y-m/2)/(m/2)
for i in range(3):
    n1,n2,n3=fbm(m,2,.7),fbm(m,2,.7),fbm(m,5,.5)
    X=x+(n1-.5)*.34; Y=y+(n2-.5)*.34; r=np.hypot(X,Y); th=np.arctan2(Y,X); lob=np.zeros_like(r)
    k=rng.integers(4,7)
    for j in range(k):
        a=j/k*6.283+rng.normal(0,.35); L=rng.uniform(.38,.82); w=rng.uniform(.16,.34); d=np.abs((th-a+np.pi)%(2*np.pi)-np.pi); lob=np.maximum(lob,L*np.exp(-(d/w)**2))
    e=np.clip(1-r/(.20+lob*.72),0,1)**1.35*(.55+.9*n3); core=np.exp(-(r/.15)**2)*1.5; h=np.clip(e*1.25+core,0,2.2)
    h*=np.clip((.98-np.hypot(x,y))/.25,0,1)
    c=np.stack([np.clip(h*1.5,0,1),np.clip(h*1.05-.06,0,1)**1.25,np.clip(h*.95-.32,0,1)**1.5],-1); c=np.clip((c-.045)/.955,0,1); im=Image.fromarray((c*255).astype('u1')).filter(ImageFilter.GaussianBlur(1.4)); im.save(R+f'flash{i}.png')

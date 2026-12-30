import numpy as np
from PIL import Image
R='/home/claude/fps_src/zr/'
c=np.array(Image.open(R+'zc.png').convert('RGB')).astype('f4'); n=np.array(Image.open(R+'zn.png').convert('RGB')).astype('f4'); r=np.array(Image.open(R+'zr.png').convert('L')).astype('f4'); o=np.array(Image.open(R+'zo.png').convert('L').resize((4096,4096),Image.BILINEAR)).astype('f4')
mask=(r>0)&(c.sum(2)>0)
def fill(a):
    a=a if a.ndim==3 else a[...,None]; lv=[(a*mask[...,None],mask.astype('f4'))]
    while lv[-1][1].shape[0]>4:
        x,w=lv[-1]; s=x.shape[0]//2; X=x.reshape(s,2,s,2,-1).sum((1,3)); W=w.reshape(s,2,s,2).sum((1,3)); q=np.maximum(W,1e-6); lv.append((X/q[...,None]*(W>0)[...,None],(W>0).astype('f4')))
    f=lv[-1][0]
    for x,w in lv[-2::-1]: f=np.repeat(np.repeat(f,2,0),2,1); f=np.where(w[...,None]>0,x,f)
    return np.clip(f,0,255).astype('u1')
Image.fromarray(fill(c)).save('mat/walker_c.png'); Image.fromarray(fill(n)).save('mat/walker_n.png')
Image.fromarray(np.dstack([fill(o)[...,0],fill(r)[...,0],np.zeros(r.shape,'u1')])).resize((2048,2048),Image.LANCZOS).save('mat/walker_mr.png'); print(mask.mean(),o[mask].mean())

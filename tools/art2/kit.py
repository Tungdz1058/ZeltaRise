from mut import *
from multiprocessing import Pool
import os,sys
OUTD=os.environ.get('ART_OUT',os.path.join(HERE,'../../assets/img')); HD=os.path.join(OUTD,'hd'); os.makedirs(HD,exist_ok=True)
def trim(c,w,h,dx=0,dy=0):
    """đưa Cv (đã viền, rộng thêm 2) về đúng ô w x h, giữ gốc tọa độ"""
    o=np.zeros((h,w,4),np.uint8); e=np.zeros((h,w),bool); a=np.dstack([c.c,getattr(c,'al',c.a*255)]).astype(np.uint8); x0=dx-1; y0=dy-1
    X0,Y0=max(0,x0),max(0,y0); X1,Y1=min(w,x0+c.w),min(h,y0+c.h); o[Y0:Y1,X0:X1]=a[Y0-y0:Y1-y0,X0-x0:X1-x0]; e[Y0:Y1,X0:X1]=c.e[Y0-y0:Y1-y0,X0-x0:X1-x0]; return o,e&(o[...,3]>0)
def save(name,o,e=None):
    Image.fromarray(o).save(f'{HD}/{name}.png')
    if e is not None and e.any(): g=o.copy(); g[~e]=0; Image.fromarray(g).save(f'{HD}/{name}_e.png')
    print(name,o.shape[1],o.shape[0],'glow' if e is not None and e.any() else '')
def sheet(name,S,cols,w,h,center=False,off=None):
    rows=-(-len(S)//cols); O=np.zeros((rows*h,cols*w,4),np.uint8); E=np.zeros((rows*h,cols*w),bool)
    for i,s in enumerate(S):
        if s is None: continue
        dx,dy=((w-s.w+2)//2,(h-s.h+2)//2) if center else (off[i] if off else (0,0)); o,e=trim(s,w,h,dx,dy); y,x=i//cols*h,i%cols*w; O[y:y+h,x:x+w]=o; E[y:y+h,x:x+w]=e
    save(name,O,E); return O

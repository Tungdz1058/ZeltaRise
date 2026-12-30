"""Nhuộm người mẫu thành zombie: da chết, mắt đục, máu quanh miệng và tay, vết thương khoét sâu đặt theo vị trí thật trên người.
python3 dead.py ten kieu ...   kieu: song (người sống) | chet | bun (dưới đầm lầy) | axit | to (Kẻ Nhả Tơ) | xe | tru | nhua | lo (Boss lò) | giap"""
import numpy as np,json,sys,os,glob,re
from PIL import Image,ImageFilter
R='/home/claude/fps_src/out/'; O='/home/claude/z3/mat/'
def rd(n):
    J=json.load(open(R+n+'_sk.json')); f=open(R+n+'.bin','rb'); S=[]
    for s in J['surf']:
        a={k:np.frombuffer(f.read(s['nv']*c*4),t).reshape(-1,c) for k,c,t in (('P',3,'<f4'),('N',3,'<f4'),('U',2,'<f4'),('B',4,'<i4'),('W',4,'<f4'))}; a['I']=np.frombuffer(f.read(s['nt']*12),'<i4').reshape(-1,3); a.update(s); S.append(a)
    return J,S
def raster(s,Z):   # vị trí 3D của từng điểm ảnh
    M=np.full((Z,Z,3),np.nan,'f4'); U=(s['U']%1.0001)*Z
    for t in s['I']:
        u=U[t]; x0,y0=np.maximum(np.floor(u.min(0)).astype(int)-1,0); x1,y1=np.minimum(np.ceil(u.max(0)).astype(int)+2,Z)
        if x1-x0>Z//2 or y1-y0>Z//2: continue
        yy,xx=np.mgrid[y0:y1,x0:x1]; a,b,c=u; d=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
        if abs(d)<1e-9: continue
        l0=((b[1]-c[1])*(xx+.5-c[0])+(c[0]-b[0])*(yy+.5-c[1]))/d; l1=((c[1]-a[1])*(xx+.5-c[0])+(a[0]-c[0])*(yy+.5-c[1]))/d; l2=1-l0-l1
        m=(l0>-.04)&(l1>-.04)&(l2>-.04)
        M[y0:y1,x0:x1][m]=(l0[...,None]*s['P'][t[0]]+l1[...,None]*s['P'][t[1]]+l2[...,None]*s['P'][t[2]])[m]
    return M
def noise3(p,f,seed):   # nhiễu trơn theo vị trí thật nên không lộ đường nối
    r=np.random.default_rng(seed); T=r.random((32,32,32)).astype('f4'); q=p*f; i=np.floor(q).astype(int); w=q-i; w=w*w*(3-2*w); o=0
    for a in (0,1):
        for b in (0,1):
            for c in (0,1): o=o+T[(i[...,0]+a)%32,(i[...,1]+b)%32,(i[...,2]+c)%32]*(w[...,0] if a else 1-w[...,0])*(w[...,1] if b else 1-w[...,1])*(w[...,2] if c else 1-w[...,2])
    return o
def fbm(p,f,s,n=4): return sum(noise3(p,f*2**k,s+k)*.5**k for k in range(n))/sum(.5**k for k in range(n))
ss=lambda a,b,x: (lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def hsv(c):
    mx=c.max(2);mn=c.min(2);d=mx-mn+1e-6;r,g,b=c[...,0],c[...,1],c[...,2]; h=np.where(mx==r,(g-b)/d%6,np.where(mx==g,(b-r)/d+2,(r-g)/d+4))*60; return h,d/(mx+1e-6),mx
def hue(c,h,mask,sat=1.,val=1.):   # đổi màu giữ nguyên nếp vải
    v=c.max(2,keepdims=True); s=(v-c.min(2,keepdims=True))/(v+1e-6); k=(np.array([5,3,1])+h/60)%6; new=v-v*np.clip(s*sat,0,1)*np.maximum(np.minimum(np.minimum(k,4-k),1),0); return c*(1-mask[...,None])+new*val*mask[...,None]
def tex(src,mat,part):
    d=os.path.dirname(os.path.dirname(src))+'/Textures/'; g=glob.glob(d+f'*{mat}_{part}.tga'); return g[0] if g else None
def go(n,st,out=None,Z=None):
    J,S=rd(n); out=out or n; seed=abs(hash(out))%9999 if 0 else sum(map(ord,out)); rng=np.random.default_rng(seed); mouth=np.array(J['mouth'])
    H={b['n'].split('_')[-1]:np.array(b['go']) for b in J['bones']}; live=st in('song','suit'); alln=[]
    # chỗ khoét vết thương
    allP=np.concatenate([s['P'] for s in S if re.search('body|head',s['mat'])]); C=allP[rng.choice(len(allP),{'xe':13,'lo':0}.get(st,8 if not live else 0))]; Cr=rng.uniform(.035,.085,len(C))
    for s in S:
        m=s['mat']; f=tex(J['src'],m,'color') or tex(J['src'],m,'color_acu')
        if not f: print('thieu',n,m); continue
        im=Image.open(f); al=np.array(im.convert('RGBA'))[...,3] if im.mode=='RGBA' else None; z=Z or (2048 if live and m.endswith(('body','head')) else 1024); 
        if not m.endswith(('body','head')): z=min(z,512 if not live else 1024)
        c=np.array(im.convert('RGB').resize((z,z),Image.LANCZOS)).astype('f4')/255; nf=tex(J['src'],m,'normal'); nr=np.array(Image.open(nf).convert('RGB').resize((z,z),Image.LANCZOS)).astype('f4')/255 if nf else np.full((z,z,3),(.5,.5,1),'f4')
        P=raster(s,min(z,1024)); 
        ok=~np.isnan(P[...,0]); from scipy.ndimage import distance_transform_edt as ed
        idx=ed(~ok,return_distances=False,return_indices=True); P=P[idx[0],idx[1]]
        if z!=P.shape[0]: P=np.stack([np.array(Image.fromarray(P[...,k]).resize((z,z),Image.BILINEAR)) for k in range(3)],2)
        h,sa,v=hsv(c); skin=((h<48)|(h>345))*ss(.12,.22,sa)*ss(.12,.3,v)*(1-ss(.72,.85,sa)); head=m.endswith('head'); hand=np.minimum(np.linalg.norm(P-H['LeftHand'],axis=2),np.linalg.norm(P-H['RightHand'],axis=2)); bare=skin*(1 if head else ss(.30,.18,hand)) if n not in('bare','zshirt','zgirl','zlab','zcon') else skin
        rough=np.full((z,z),.8,'f4'); rough-=bare*.22; hgt=np.zeros((z,z),'f4'); em=np.zeros((z,z),'f4'); lum=c.mean(2,keepdims=True); n1=fbm(P,7,seed); n2=fbm(P,26,seed+9); n3=fbm(P,70,seed+20,3)
        if n=='fort' and m=='body': c=hue(c,26,((h>38)&(h<75))*ss(.45,.65,sa)*(hand>.13),1.0,.95)
        if n=='kenza':
            if m=='body': c=hue(c,178,((h<14)|(h>340))*ss(.35,.55,sa)*ss(.25,.1,P[...,1]*0+(P[...,1]<.9)),.75,1.05)
            hair=(ss(.42,.2,v)*(P[...,1]>1.62) if head else np.ones_like(v)*(m=='opacity')); c=c*(1-hair[...,None])+(lum*1.5+.02)*np.array([.42,.52,1.25])*hair[...,None]
        if n=='renna':
            if m=='body': c=hue(c,44,((h<25)|(h>320))*ss(.2,.32,sa)*(P[...,1]>.85)*ss(.26,.29,hand)*(np.linalg.norm(P-H['Neck'],axis=2)>.11),1.25,.95)
            hair=((h>22)&(h<60))*ss(.16,.3,sa)*(((P[...,1]>mouth[1]+.122)&(np.linalg.norm(P-mouth,axis=2)>.128))|(P[...,2]<mouth[2]-.095)) if head else np.ones_like(v)*(m=='opacity'); c=c*(1-hair[...,None])+(lum**1.1)*np.array([.30,1.02,.55])*hair[...,None]
        if n=='bucker' and m=='body': pass
        if n=='suit' and m=='body': dk=ss(.62,.42,lum[...,0])*(1-bare)*(P[...,1]>.12); c=c*(1-dk[...,None])+np.clip(lum*1.9+.05,0,1)*np.array([.72,.035,.045])*dk[...,None]
        dirt=ss(.42,.68,n1*.6+n2*.4)*(.42 if live else .75); low=ss(.55,.0,P[...,1])*.45; k=np.clip(dirt+low,0,.85)[...,None]; mud={'bun':np.array([.10,.105,.055])}.get(st,np.array([.105,.085,.06])); c=c*(1-k*.62)+mud*k*.62
        if live:
            sp=ss(.72,.78,n2*.55+n3*.45)*.6; c=c*(1-sp[...,None])+np.array([.20,.02,.015])*sp[...,None]
        else:
            pal={'chet':(.60,.62,.50),'bun':(.42,.50,.36),'axit':(.55,.66,.36),'to':(.80,.80,.78),'xe':(.66,.52,.46),'tru':(.60,.55,.60),'nhua':(.5,.5,.5),'lo':(.20,.17,.16),'giap':(.55,.55,.5)}[st]
            l=lum/ .62; g=np.clip(l,0,1.35)*np.array(pal); b=bare[...,None]; c=c*(1-b*.86)+g*b*.86; cloth=(1-b); c=c*(1-cloth*.30)+lum*np.array([.86,.86,.78])*cloth*.30; c*=.80
            vein=ss(.05,.0,np.abs(fbm(P,17,seed+33,3)-.5))*bare*ss(.45,.6,n1); c=c*(1-vein[...,None]*.55)+np.array([.13,.09,.14])*vein[...,None]*.55
            rot=ss(.56,.70,fbm(P,11,seed+50))*bare; c=c*(1-rot[...,None]*.7)+np.array([.17,.12,.075])*rot[...,None]*.7; hgt-=rot*.8*n3
            # máu: miệng, cằm, ngực chảy xuống, tay
            dm=np.linalg.norm((P-mouth)*np.array([1,.8,1]),axis=2); stq=noise3(P*np.array([1,.10,1]),60,seed+3); chest=(np.abs(P[...,0])<.16)*(P[...,2]>0)*ss(1.05,1.45,P[...,1])*ss(1.62,1.5,P[...,1])*ss(.35,.75,stq*.7+n1*.5)
            bl=np.maximum.reduce([ss(.085,.03,dm+n2*.05),chest*.95,ss(.20,.08,hand+n1*.16)*.95,ss(.66,.76,n1*.55+n2*.45)*.85]); bl*=(0.35 if st in('to','nhua','lo','giap') else 1)
            fresh=ss(.4,.75,n2)[...,None]; bc=np.array([.095,.028,.020])*(1-fresh)+np.array([.205,.036,.030])*fresh; c=c*(1-bl[...,None]*.88)+bc*bl[...,None]*.88; rough=rough*(1-bl*.6)+.24*bl*.6
            for q,r in zip(C,Cr):   # vết khoét: mép rách, thịt đỏ, giữa tối, lòi xương
                d=np.linalg.norm(P-q,axis=2)/(r*(.65+.8*n2)); 
                if d.min()>1.3: continue
                w=ss(1.0,.82,d)[...,None]; core=ss(.6,.15,d)[...,None]; fl=np.array([.27,.062,.050])*(.35+1.3*n3[...,None]**1.4); c=c*(1-w)+fl*w; c=c*(1-core*.75)+np.array([.045,.006,.006])*core*.75
                rim=(ss(1.35,1.05,d)*ss(.8,1.0,d))[...,None]; c=c*(1-rim*.7)+np.array([.10,.03,.028])*rim*.7; hgt+=-3.2*ss(1.02,.5,d)+rim[...,0]*1.6+w[...,0]*n3*1.5; rough=rough*(1-w[...,0])+.22*w[...,0]
            if st=='bun': al2=ss(.52,.66,fbm(P,9,seed+70)); c=c*(1-al2[...,None]*.6)+np.array([.075,.115,.035])*al2[...,None]*.6; rough-=.28*ss(.4,.7,n1); hgt+=al2*n3*1.4
            if st=='axit': a=np.maximum(ss(.62,.74,fbm(P,14,seed+80))*bare,ss(.22,.07,np.linalg.norm(P-np.array([0,mouth[1]-.10,.03]),axis=2))); em=a; c=c*(1-a[...,None]*.6)+np.array([.55,.72,.10])*a[...,None]*.6; hgt+=a*1.8*n3; rough-=.35*a
            if st=='tru': a=ss(.10,.02,dm); c=c*(1-a[...,None])+np.array([.06,.0,.0])*a[...,None]; hgt-=a*3
            if st=='nhua': pl=(1-ss(.10,.06,np.linalg.norm(P-mouth-np.array([0,.055,0]),axis=2)))*ss(.2,.35,1-0*n1); cr=np.abs(fbm(P*np.array([1,.45,1]),22,seed+91,4)-.5); c=c*(1-pl[...,None])+np.array([.018,.020,.022])*pl[...,None]; rough=rough*(1-pl)+(.16+.2*n2)*pl; hgt+=(ss(.09,.0,cr)*3.0+n1*2)*pl
            if st=='lo':
                cr=np.abs(fbm(P,8,seed+91,5)-.5); a=ss(.035,.006,cr)*ss(.42,.55,n1+.12*(P[...,1]>1.0)); core=ss(.24,.05,np.linalg.norm(P-np.array([0,1.28,.12]),axis=2)); em=np.maximum(a,core); c=np.clip(lum,0,1)*np.array([.115,.10,.095])*(.5+n2)[...,None]+.012; hgt+=n2*2.2+n1*2-a*4; rough=.86-.2*n3
                c=c*(1-em[...,None])+np.array([1,.30,.03])*em[...,None]
            if head and s['eye']:   # mắt đục, viền đỏ
                e=np.zeros((z,z),bool); u=(s['U'][s['eye']]*z).astype(int)
                es=set(s['eye']); 
                from PIL import ImageDraw
                mi=Image.new('L',(z,z)); dr=ImageDraw.Draw(mi)
                for t in s['I']:
                    if t[0] in es and t[1] in es and t[2] in es: dr.polygon([tuple(x) for x in (s['U'][t]*z)],fill=255)
                e=np.array(mi).astype('f4')/255; ec={'lo':(1,.45,.08),'axit':(.75,.85,.3),'tru':(.8,.1,.06)}.get(st,(.62,.60,.50)); c=c*(1-e[...,None]*.93)+np.array(ec)*(.65+.5*n3[...,None])*e[...,None]*.93; rough=rough*(1-e)+.12*e; em=np.maximum(em,e*(.9 if st in('lo','axit','tru') else .12))
                er=np.minimum(np.linalg.norm(P-(mouth+[.033,.057,-.01]),axis=2),np.linalg.norm(P-(mouth+[-.033,.057,-.01]),axis=2)); sh=ss(.034,.012,er)*(1-e); c=c*(1-sh[...,None]*.62)+np.array([.05,.012,.02])*sh[...,None]*.62
        c=np.clip(c,0,1)
        if np.abs(hgt).max()>0:
            G=lambda a,r:np.array(Image.fromarray(a.astype('f4')).filter(ImageFilter.GaussianBlur(r))) if False else a
            gy,gx=np.gradient(hgt*z/1024*1.6); nr=nr*2-1; nr[...,0]-=gx; nr[...,1]+=gy; nr/=np.linalg.norm(nr,axis=2,keepdims=True); nr=nr*.5+.5
        q='opacity' in m; fn=O+f'{out}_{m}'
        if q and al is not None: a=np.array(Image.fromarray(al).resize((z,z),Image.LANCZOS)); Image.fromarray(np.dstack([(c*255).astype('u1'),a])).save(fn+'_c.png')
        else: Image.fromarray((c*255).astype('u1')).save(fn+'_c.png')
        Image.fromarray((np.clip(nr,0,1)*255).astype('u1')).save(fn+'_n.png')
        Image.fromarray((np.dstack([np.full((z,z),1.),np.clip(rough,.1,1),np.clip(em,0,1)])*255).astype('u1')).save(fn+'_mr.png')
    print(out,st,flush=True)
for a in sys.argv[1:]:
    p=a.split(':'); go(p[0],p[1],p[2] if len(p)>2 else None)

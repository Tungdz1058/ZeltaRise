"""Mảnh xác: cắt từng zombie thành thân, đầu, tay, hai chân (hoặc 5 mảng với quái không ra hình người), thêm vụn thịt, xương, giáp.
Mỗi mảnh giữ đúng chỗ của nó trong ô 186x144, nên chồng 5 ô lên nhau thì ra lại con zombie. Tâm mỗi mảnh ghi vào scripts/gibs.gd"""
import zed, cv2
from kit import *
W_,H_,GY=zed.W_,zed.H_,zed.GY
_z=zed.zombie2; rec={}
def spy(*a,**k):
    m=k.get('mut')
    def mu(st,**j):
        rec.update(hip=j['hip'].copy(),shd=j['shd'].copy(),hd=j['hd'].copy()); return m(st,**j) if m else None
    k['mut']=mu; return _z(*a,**k)
zed.zombie2=spy
def put_cell(c):
    ys=np.nonzero(c.a.any(1))[0]; h=c.h-2; base={134:125,132:118,140:126,130:121,120:117,146:137}.get(h,h-9); dx,dy=round((W_-(c.w-2))/2),GY-base
    o,e=trim(c,W_,H_,dx,dy); return o,e,dx,dy
def noise(k,s=3.): return nz(H_,W_,s,s,k)
def raw(o,part,other,k):
    """viền chỗ bị cắt: thịt đỏ, mép đen, lõi xương"""
    d=cv2.distanceTransform((~other).astype(np.uint8),cv2.DIST_L2,3); R_=Q['raw']; q=part&(d<4.6+noise(k)*1.1); lv=np.clip(np.floor(3.4-d*.35+noise(k+1,1.2)*.9),0,6).astype(int); c=o[...,:3]; c[q]=R_[lv][q]; q=part&(d<1.6); c[q]=BL[1]
    ys,xs=np.nonzero(part&(d<2.4)&(d>=1))
    if len(xs)>6: cx,cy=int(np.median(xs)),int(np.median(ys)); b=part&(np.hypot(Xg-cx,Yg-cy)<2.7); c[b]=Q['bone'][4]; b=part&(np.hypot(Xg-cx-.6,Yg-cy-.6)<1.4); c[b]=Q['bone'][2]
    q=part&(d<16)&(noise(k+2,2.)>1.15); c[q]=BL[3]
Yg,Xg=np.mgrid[0:H_,0:W_].astype(np.float32)
def cut(a):
    reg,row=a; rec.clear(); c=zed.cell((reg,row,0))
    if c is None: return None
    o,e,dx,dy=put_cell(c); A=o[...,3]>0; lab=np.zeros((H_,W_),int); n=noise(row*7+reg,2.6)*1.5
    if rec and row not in(6,):
        off=np.array([dx,dy]); hip,shd,hd=[rec[k]+off for k in('hip','shd','hd')]
        lab[(Yg>hip[1]+5+n)&(np.abs(Xg-hip[0])<44)]=3; lab[(lab==3)&(Xg-hip[0]>(Yg-hip[1])*.05+1+n*.4)]=4
        ar=(Xg>shd[0]+12.5+n)&(Yg>shd[1]-4)&(Yg<hip[1]+16)&(lab<3); lab[ar]=2
        r=13.5 if row not in(4,5) else 15; hc=hd+np.array([1,0]); lab[(np.hypot(Xg-hc[0],Yg-hc[1])<r+n)|((Yg<shd[1]-8+n)&(np.abs(Xg-hc[0])<24))]=1; lab[(lab==1)&(Yg>shd[1]-3+n)]=0
    else: lab=voro(A,5,row*3+reg)
    O=np.zeros((H_,W_*5,4),np.uint8); mid=[]
    for i in range(5):
        p=clean(A&(lab==i))
        if p.sum()<12: mid.append((W_//2,GY-30)); continue
        ot=A&((lab<3) if i>2 and rec and row!=6 else (lab!=i)); q=o.copy(); raw(q,p,ot,row*11+i); q[~p]=0; ed_=p&~(np.roll(p,1,0)&np.roll(p,-1,0)&np.roll(p,1,1)&np.roll(p,-1,1)); q[ed_,:3]=(q[ed_,:3]*.35).astype(np.uint8); O[:,i*W_:(i+1)*W_]=q; ys,xs=np.nonzero(p); mid.append((float(xs.mean()),float(ys.mean())))
    return O,mid
def clean(p):
    n,l,s,_=cv2.connectedComponentsWithStats(p.astype(np.uint8),connectivity=8); return p&np.isin(l,[j for j in range(1,n) if s[j][4]>=26])
def voro(A,k,seed):
    ys,xs=np.nonzero(A); P=np.stack([xs,ys],1).astype(np.float32); rs=np.random.default_rng(seed); C=P[rs.choice(len(P),k,False)]
    for _ in range(14): d=((P[:,None]-C[None])**2).sum(-1); l=d.argmin(1); C=np.array([P[l==i].mean(0) if (l==i).any() else C[i] for i in range(k)])
    h,w=A.shape; Y,X=np.mgrid[0:h,0:w].astype(np.float32); jx=nz(h,w,5,5,seed+3)*2.6; jy=nz(h,w,5,5,seed+4)*2.6; D=np.stack([(X+jx-c[0])**2+(Y+jy-c[1])**2 for c in C]); L=D.argmin(0)
    o=np.argsort(-np.bincount(L[A],minlength=k)); m=np.zeros(k,int); m[o]=np.arange(k); return m[L]
def bigcut():
    """tinh anh vỡ thành 8 mảng: 0 Kẻ Bọc Giáp, 1 lúc hết giáp, 2 Kẻ Tái Sinh"""
    global Yg,Xg,W_,H_
    out=[]; mids=[]
    S=[(np.array(Image.open(HD+'/elite.png')),11,2,0),(np.array(Image.open(HD+'/elite.png')),11,2,1),(np.array(Image.open(HD+'/reviver.png')),12,2,1)]; CW,CH=252,228
    for j,(im,cols,rows,r) in enumerate(S):
        h,w=im.shape[0]//rows,im.shape[1]//cols; c=np.zeros((CH,CW,4),np.uint8); s=im[r*h:(r+1)*h,:w]; y0=CH-h; x0=(CW-w)//2; c[y0:y0+h,x0:x0+w]=s; A=c[...,3]>100; W_,H_=CW,CH; Yg,Xg=np.mgrid[0:H_,0:W_].astype(np.float32); L=voro(A,8,40+j); O=np.zeros((CH,CW*8,4),np.uint8); mid=[]
        for i in range(8):
            p=clean(A&(L==i)); q=c.copy(); raw(q,p,A&(L!=i),200+j*9+i); q[~p]=0; ed_=p&~(np.roll(p,1,0)&np.roll(p,-1,0)&np.roll(p,1,1)&np.roll(p,-1,1)); q[ed_,:3]=(q[ed_,:3]*.35).astype(np.uint8); O[:,i*CW:(i+1)*CW]=q; ys,xs=np.nonzero(p); mid.append((float(xs.mean()),float(ys.mean())))
        out.append(O); mids.append(mid)
    save('gib_big',np.vstack(out)); return mids
def meat(i):
    f=F(48,48,seed=300+i); X=Y=24; R_=Q['raw']; B_=Q['bone']; rd=random.Random(i)
    if i<4: blob(f,[(X,Y,(9,6.5,5,7)[i],(6,5.5,3.6,4)[i],i*.7),(X+5-i*2,Y+3,5-i*.5,4,.4)],R_,'skin',i); f.wound(X-2,Y-1,3.4,2.6,i,f.a); [f.dots(R_[6],[(X-4+j*3,Y-2+j%2)]) for j in range(3)]
    elif i==4: f.limb([(X-12,Y+5),(X+11,Y-5)],[2.4,2.2],B_,'flat',1); [blob(f,[(X+a*12,Y-a*5+b,3.2,2.8)],B_,'flat',2) for a in(-1,1) for b in(-1.6,1.6)]; f.wound(X-9,Y+4,3,3,3,f.a)
    elif i==5: [f.limb([(X-10,Y-8+j*5),(X,Y-11+j*5),(X+9,Y-5+j*5)],[1.7,1.8,1.2],B_,'flat',j) for j in range(4)]; f.limb([(X-10,Y-10),(X-10,Y+9)],[2.6,2.4],R_,'skin',7); [f.line((X-7,Y-7+j*5),(X+4,Y-7+j*5),R_[3]) for j in range(4)]
    elif i==6: tent(f,[(X-15,Y+2),(X-6,Y-12),(X+4,Y+14),(X+10,Y-9),(X+16,Y+6)],3.4,2.6,R_,1,n=40); [f.dots(R_[6],[(X-8+j*4,Y-1+(j*5)%4)]) for j in range(5)]
    elif i==7: eye(f,X,Y,5,(.6,.3)); tent(f,[(X-5,Y+1),(X-11,Y+4),(X-15,Y+1)],1.8,.9,R_,2)
    elif i==8: blob(f,[(X,Y,8,7)],B_,'flat',1,cut=(f.Y+f.noise(2,2,1)*2>Y-4)); f.wound(X,Y-3,6,3,2,f.a); f.dots(OUT,[(X+2,Y+2),(X+3,Y+2),(X+2,Y+3),(X-3,Y+2),(X-4,Y+2),(X-3,Y+3)])
    elif i in(9,10,11): S=Q['steel']; P=[(X-11,Y-7),(X+8,Y-10),(X+12,Y+4),(X+2,Y+10),(X-9,Y+7)] if i==9 else [(X-7,Y-11),(X+6,Y-8),(X+9,Y+9),(X-5,Y+11)] if i==10 else [(X-12,Y-3),(X+10,Y-6),(X+12,Y+3),(X-10,Y+6)]; p=f.poly(P,S,'flat',i,grad=.6); patch(f,p,.6,Q['rust'],i+1,7,.3); [boil(f,X+a,Y+b,1.5,S) for a,b in((-5,-3),(5,3))]
    elif i in(12,13): blob(f,[(X,Y,8-(i-12)*2,5,i*.9),(X+5,Y+3,5,4)],Q['slime'],'skin',i)
    elif i in(14,15): T=rp('0c0806','20120a','3a2210','5c3616','8a5420','c88a38','ffe0a0'); f.poly([(X-8,Y-5),(X+3,Y-9),(X+9,Y+1),(X+1,Y+8),(X-7,Y+5)] if i==14 else [(X-5,Y-8),(X+6,Y-3),(X+4,Y+8),(X-7,Y+4)],T,'flat',i,grad=.9)
    return f.done()
if __name__=='__main__':
    txt=[]
    J=[(g,r) for g in(0,1) for r in range(15)]
    with Pool(2) as p: S=p.map(cut,J,3)
    for g,nm in((0,'gibs'),(1,'gibs2')):
        T=S[g*15:g*15+15]; save(nm,np.vstack([t[0] if t else np.zeros((H_,W_*5,4),np.uint8) for t in T])); txt.append([[ (round(x/3,1),round(y/3,1)) for x,y in (t[1] if t else [(31,33)]*5)] for t in T])
    big=[[(round(x/3,1),round(y/3,1)) for x,y in m] for m in bigcut()]
    sheet('meat',[meat(i) for i in range(16)],16,48,48,center=True)
    fmt=lambda L:'[%s]'%', '.join('Vector2(%s, %s)'%v for v in L)
    open(os.path.join(HERE,'../../scripts/gibs.gd'),'w').write('class_name Gibs\n## Tâm từng mảnh xác, đơn vị pixel thế giới trong ô hình. File do tools/art2/gib.py sinh ra, đừng sửa tay.\nconst MID := [[\n\t%s,\n], [\n\t%s,\n]]\nconst BIG := [\n\t%s,\n]\n'%(*(',\n\t'.join(fmt(m) for m in t) for t in txt),',\n\t'.join(fmt(m) for m in big)))

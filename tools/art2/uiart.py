"""Mảnh giao diện: thép sờn, rỉ, vết máu, chữ tên game"""
from kit import *
from tiles import sn,raw
def tilea(name,seed,kind):
    S=192; n=sn(S,S,24,seed)+sn(S,S,6,seed+1)*.5; n2=sn(S,S,3,seed+2,2); B=np.tile(B8,(24,24)); o=np.zeros((S,S,4),np.uint8)
    if kind=='steel': k=n+B*.8; o[k>1.1]=(255,255,255,16); o[k>1.9]=(255,255,255,30); o[k<-1.1]=(0,0,0,60); o[k<-1.8]=(0,0,0,96); o[(n2>2.0)]=(255,255,255,34); 
    if kind=='rust':
        k=n*.8+n2*.35+B*.9; P=[(20,6,4,150),(46,14,6,120),(0,0,0,0),(255,170,90,40),(255,206,140,84)]; i=np.digitize(k,[-1.5,-.7,.8,1.7]); o=np.array(P,np.uint8)[i]
    rd=random.Random(seed)
    for _ in range(26): # xước
        x,y=rd.randrange(S),rd.randrange(S); a=rd.uniform(-.5,.5)+(1.57 if rd.random()<.3 else 0); c=(255,255,255,40) if rd.random()<.6 else (0,0,0,110)
        for t in range(rd.randint(6,30)): o[int(y+math.sin(a)*t)%S,int(x+math.cos(a)*t)%S]=c
    Image.fromarray(o).save(f'{HD}/{name}.png'); print(name)
def drop(k):
    W,H=150,150; f=F(W,H,900+k); o=np.zeros((H,W,4),np.uint8); n=f.noise(11,11,1); n2=f.noise(3,3,2); rd=random.Random(k); d=np.hypot((f.X-62)/(42+k*4),(f.Y-40)/28)+n*.18+n2*.05; m=d<1
    for _ in range(9): x=rd.randint(26,100); L=rd.randint(20,84); w=rd.randint(1,3); m|=(np.abs(f.X-x)<w*(1-.4*(f.Y-40)/max(L,1)))&(f.Y>40)&(f.Y<40+L); m|=np.hypot(f.X-x,(f.Y-40-L)*.8)<w+.8
    c=np.array([BL[1]]*1+[BL[2],BL[3],BL[4]],float); i=np.clip(np.floor(1.2+n*.5+n2*.3-(f.Y-40)*.004),0,2).astype(int); o[m]=np.dstack([c[i],np.full((H,W),238)])[m].astype(np.uint8); e=m&~np.roll(m,1,0); o[e]=(*c[2],240); e=m&~np.roll(m,-1,0); o[e]=(*BL[0],240); q=m&(n2>1.9)&(f.Y<60); o[q]=(*c[3],240)
    for _ in range(50): a=rd.random()*6.28; q=rd.uniform(36,70); x,y=int(62+math.cos(a)*q),int(40+math.sin(a)*q*.7); s=rd.choice([1,2,2,3]); 
    for _ in range(40):
        a=rd.random()*6.28; q=rd.uniform(38,74); x,y=int(62+math.cos(a)*q),int(42+math.sin(a)*q*.7); s=rd.choice([1,1,2,3])
        if 0<=x<W-3 and 0<=y<H-3: o[y:y+s,x:x+s]=(*BL[2],230)
    return o
def title():
    S=250; W=1600; im=Image.new('L',(W,S*2),0); d=ImageDraw.Draw(im); d.fontmode='1'; d.text((W//2,30),'ZELTARISE',font=ImageFont.truetype(HERE+'/dirt.ttf',S),fill=255,anchor='ma'); m=np.array(im)>0; H=S*2; f=F(W,H,77); n=f.noise(10,10,1); n2=f.noise(3,3,2); n3=f.noise(60,40,3); m&=(n+n2*.5)<2.3
    ys=np.nonzero(m.any(1))[0]; xs=np.nonzero(m.any(0))[0]; y0,y1=ys[0],ys[-1]; rd=random.Random(4); dr=np.zeros_like(m)
    for _ in range(46):
        x=rd.randint(xs[0]+6,xs[-1]-8); col=np.nonzero(m[:,x])[0]
        if len(col): Y=col[-1]; L=int(abs(rd.gauss(0,1))*52)+8; w=rd.choice([2,3,3,4,6]); dr[Y-4:Y+L,x:x+w]=True; cv=np.hypot(f.X-x-w/2,(f.Y-Y-L)*.75)<w*.8+1; dr|=cv
    G=cv2.GaussianBlur(np.where(m,8.+n2*.7+n*.8,0).astype(np.float32),(0,0),1.8); gx=np.gradient(G,axis=1); gy=np.gradient(G,axis=0); k=(f.Y-y0)/(y1-y0); B=np.tile(B8,(H//8+1,W//8+1))[:H,:W]; v=np.clip(np.floor(4.4-k*2.6+(-gx-gy*1.3)*1.7+n*.35+n3*.35+B*.7),0,7).astype(int); P=np.array([hx('1c0606'),hx('3a0c0a'),hx('64180c'),hx('98300e'),hx('cc5616'),hx('ee8a30'),hx('ffbe64'),hx('ffe8b0')],float)
    o=np.zeros((H,W,4),np.uint8); a=m|dr; sh=cv2.dilate(a.astype(np.uint8),np.ones((9,9)))>0; o[sh]=(5,3,6,235); bl=np.array([BL[1],BL[2],BL[3]]); c=bl[np.clip(np.floor(1.4+n*.5),0,2).astype(int)]; o[dr]=np.dstack([c,np.full((H,W),255)]).astype(np.uint8)[dr]; o[m]=np.dstack([P[v],np.full((H,W),255)]).astype(np.uint8)[m]; e=(n3*.5+n*.4+k*1.1>1.35)&m; o[e]=np.dstack([c*(.8+v[...,None]*.09),np.full((H,W),255)]).clip(0,255).astype(np.uint8)[e]
    o=o[max(0,y0-10):y1+150,max(0,xs[0]-12):xs[-1]+14]; Image.fromarray(o).save(f'{HD}/title.png'); print('title',o.shape)
if __name__=='__main__':
    tilea('ui_steel',5,'steel'); tilea('ui_rust',9,'rust'); raw('ui_blood',[drop(k) for k in range(4)],4); title()

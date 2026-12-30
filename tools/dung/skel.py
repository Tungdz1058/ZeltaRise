import json,struct,numpy as np,re
R='/home/claude/fps_src/out/'
yk=json.load(open('/tmp/sk_yaku.json')); nm=[b['n'].replace('mixamorig_','') for b in yk]; ix={n:i for i,n in enumerate(nm)}
L=[np.array(b['r']).reshape(3,4) for b in yk]; Rg=[None]*len(yk)
for i,b in enumerate(yk):
    r=L[i][:,:3]; r=r/np.linalg.norm(r,axis=0); L[i][:,:3]=r; Rg[i]=r if b['p']<0 else Rg[b['p']]@r
def rot(a,b):
    a=a/np.linalg.norm(a); b=b/np.linalg.norm(b); v=np.cross(a,b); c=a@b; K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+K+K@K/(1+c)
def out(n,Gr,Go,off):
    d=np.load(R+n+'.npz'); names=[re.sub(r'_\d+$','',x).replace('mixamorig:','').replace('mixamorig_','') for x in json.load(open(R+n+'.json'))['names']]
    B=np.array([ix.get(x,0) for x in names])[d['B']]
    bones=[{'n':yk[i]['n'],'p':yk[i]['p'],'rot':L[i][:,:3].T.ravel().tolist(),'o':list(map(float,off[i])),'gr':Gr[i].T.ravel().tolist(),'go':list(map(float,Go[i]))} for i in range(len(yk))]
    with open(R+n+'.bin','wb') as f:
        for a,t in ((d['P'],'<f4'),(d['N'],'<f4'),(d['U'],'<f4'),(B,'<i4'),(d['W'],'<f4'),(d['I'],'<i4')): f.write(a.astype(t).tobytes())
    json.dump({'nv':len(d['P']),'nt':len(d['I']),'bones':bones},open(R+n+'_sk.json','w')); print(n,len(d['P']),len(d['I']),'hong',off[0])
yg=[np.array(b['g']) for b in yk]
# zombie thường
F={k:np.array(v,float) for k,v in json.load(open(R+'walker.json'))['F'].items()}
nxt={'Neck':'Head','Head':'HeadTop','LeftHand':'LeftTip','RightHand':'RightTip'}
Gr=[None]*65;Go=[None]*65;off=[None]*65
for i,b in enumerate(yk):
    n=nm[i]; p=b['p']; Gr[i]=Rg[i]; 
    if n in F and n not in('Hips','Spine','Spine1','Spine2','LeftToeBase','RightToeBase'):
        side=n[:4] if n.startswith('Left') else n[:5] if n.startswith('Right') else ''; q=n[len(side):]
        ch={'Shoulder':'Arm','Arm':'ForeArm','ForeArm':'Hand','UpLeg':'Leg','Leg':'Foot','Foot':'ToeBase'}.get(q)
        if q=='Hand': dr=yg[ix[side+'HandMiddle1']]-yg[i]; df=F[side+'Tip']-F[n]
        elif q=='Neck': dr=yg[ix['Head']]-yg[i]; df=F['Head']-F['Neck']; 
        elif q=='Head': dr=df=np.array([0,1.,0])
        else: dr=yg[ix[side+ch]]-yg[i]; df=F[side+ch]-F[n]
        if q!='Neck': Gr[i]=rot(dr,df)@Rg[i]
    if n in F: Go[i]=F[n]
    elif p>=0: Go[i]=Go[p]+Gr[p]@(L[i][:,3]*.8)
    else: Go[i]=yg[i]
    off[i]=Go[i] if p<0 else Gr[p].T@(Go[i]-Go[p])
out('walker',Gr,Go,off)
# zombie chạy nhanh
b=open('/mnt/user-data/uploads/adf4616b-zombie.glb','rb').read(); Ln=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+Ln]); Bn=b[28+Ln:]
s=j['skins'][0]; a=j['accessors'][s['inverseBindMatrices']]; v=j['bufferViews'][a['bufferView']]
M=np.frombuffer(Bn,'<f4',16*a['count'],v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,4,4).transpose(0,2,1)
k=1.85/(.2689+3.8226); G={}
for q,jn in enumerate(s['joints']):
    m=np.linalg.inv(M[q]); n=re.sub(r'_\d+$','',j['nodes'][jn]['name']).replace('mixamorig:','')
    r=m[:3,:3]; G[n]=(r/np.linalg.norm(r,axis=0),(m[:3,3]+[0,3.8226,0])*k)
print([n for n in nm if n not in G],[n for n in G if n not in ix])
Gr=[G[n][0] for n in nm]; Go=[G[n][1] for n in nm]
off=[Go[i] if yk[i]['p']<0 else Gr[yk[i]['p']].T@(Go[i]-Go[yk[i]['p']]) for i in range(65)]
# độ lệch hướng so với chuẩn
print('lech', {nm[i]:round(float(np.degrees(np.arccos(np.clip((np.trace(Rg[i].T@Gr[i])-1)/2,-1,1)))),0) for i in (0,1,3,4,5,8,9,10,55,56,57)})
out('runner',Gr,Go,off)

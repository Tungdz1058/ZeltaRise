import numpy as np,json,struct,re
R='/home/claude/fps_src/'
b=open('/mnt/user-data/uploads/adf4616b-zombie.glb','rb').read(); L=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+L]); B=b[28+L:]
def acc(i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]; d=np.dtype({5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']])
    st=v.get('byteStride',0) or n*d.itemsize; o=v.get('byteOffset',0)+a.get('byteOffset',0)
    raw=np.frombuffer(B,'u1',st*(a['count']-1)+n*d.itemsize,o); return raw[np.arange(a['count'])[:,None]*st+np.arange(n*d.itemsize)].copy().view(d).reshape(-1,n)
names=[re.sub(r'_\d+$','',j['nodes'][x]['name']).replace('mixamorig:','') for x in j['skins'][0]['joints']]
yk=json.load(open('/tmp/sk_yaku.json')); ix={x['n'].replace('mixamorig_',''):i for i,x in enumerate(yk)}
pr=j['meshes'][0]['primitives'][0]; at=pr['attributes']; k=1.85/(.2689+3.8226)
P=(acc(at['POSITION'])+[0,3.8226,0])*k; J=acc(at['JOINTS_0']).astype(int); W=acc(at['WEIGHTS_0']); F=acc(pr['indices']).reshape(-1,3).astype(int)
q,first,inv=np.unique(np.round(P,6),axis=0,return_index=True,return_inverse=True); inv=inv.ravel(); F=inv[F]; P=P[first]; J=J[first]; W=W[first]
F=F[(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,0]!=F[:,2])]
fn=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); N=np.zeros_like(P)
for c in range(3): np.add.at(N,F[:,c],fn)
E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]])
def smooth(X,n,lam=.5):
    for _ in range(n):
        S=np.zeros_like(X); C=np.zeros(len(X)); np.add.at(S,E[:,0],X[E[:,1]]); np.add.at(S,E[:,1],X[E[:,0]]); np.add.at(C,E[:,0],1); np.add.at(C,E[:,1],1); X=X+(S/np.maximum(C,1)[:,None]-X)*lam
    return X
P=smooth(P,6); dom=J[np.arange(len(J)),W.argmax(1)]; dn=np.array([names[x] for x in dom])
fn=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); N=np.zeros_like(P)
for c in range(3): np.add.at(N,F[:,c],fn)
N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
out={}
for s in ('Left','Right'):
    hand=np.char.startswith(dn,s+'Hand'); fore=dn==s+'ForeArm'; ok=(hand|fore)[F].all(1); isg=hand[F].any(1)
    for part,sel in (('sleeve',ok&~isg),('glove',ok&isg)):
        f=F[sel]; u,iv=np.unique(f,return_inverse=True); f=iv.reshape(-1,3)
        out[s+part]={'P':(P[u]+N[u]*(.007 if part=='sleeve' else .0015)).ravel().round(5).tolist(),'N':N[u].ravel().round(4).tolist(),'I':f[:,[0,1,2]].ravel().tolist(),'B':[ix[names[x]] for x in J[u].ravel()],'W':W[u].ravel().round(4).tolist()}
        print(s,part,len(u),len(f))
json.dump(out,open(R+'out/arms.json','w'))

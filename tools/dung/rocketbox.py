"""Đổi người mẫu Rocketbox (MIT) sang bộ xương tên Mixamo để dùng chung mọi động tác. python3 rocketbox.py ten=NguoiMau ... hoặc anim"""
import bpy,sys,json,re,glob,os,numpy as np
A='/home/claude/find/rb/Assets/'; R='/home/claude/fps_src/out/'
yk=json.load(open('/tmp/sk_yaku.json')); nm=[b['n'].replace('mixamorig_','') for b in yk]; ix={n:i for i,n in enumerate(nm)}
L=[np.array(b['r']).reshape(3,4) for b in yk]; Rg=[None]*len(yk)
for i,b in enumerate(yk):
    r=L[i][:,:3]; r=r/np.linalg.norm(r,axis=0); L[i][:,:3]=r; Rg[i]=r if b['p']<0 else Rg[b['p']]@r
yg=[np.array(b['g']) for b in yk]
M={'Bip01 Pelvis':'Hips','Bip01 Spine':'Spine','Bip01 Spine1':'Spine1','Bip01 Spine2':'Spine2','Bip01 Neck':'Neck','Bip01 Head':'Head'}
for s,S in (('L','Left'),('R','Right')):
    M.update({f'Bip01 {s} Clavicle':S+'Shoulder',f'Bip01 {s} UpperArm':S+'Arm',f'Bip01 {s} Forearm':S+'ForeArm',f'Bip01 {s} Hand':S+'Hand',f'Bip01 {s} Thigh':S+'UpLeg',f'Bip01 {s} Calf':S+'Leg',f'Bip01 {s} Foot':S+'Foot',f'Bip01 {s} Toe0':S+'ToeBase'})
    for k,f in enumerate(('Thumb','Index','Middle','Ring','Pinky')):
        for q in range(3): M[f'Bip01 {s} Finger{k}{q if q else ""}']=f'{S}Hand{f}{q+1}'
Y=np.array([[1,0,0],[0,0,1],[0,-1,0]],float)   # Blender (z lên) sang Godot (y lên)
def rot(a,b):
    a=a/np.linalg.norm(a); b=b/np.linalg.norm(b); v=np.cross(a,b); c=a@b; K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+K+K@K/(1+c)
def load(f):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.fbx(filepath=f); return next(o for o in bpy.data.objects if o.type=='ARMATURE')
def bind(arm):
    F={};G={}
    for b in arm.data.bones:
        if b.name in M:
            m=arm.matrix_world@b.matrix_local; F[M[b.name]]=Y@np.array(m.translation); r=np.array(m.to_3x3()); G[M[b.name]]=Y@(r/np.linalg.norm(r,axis=0))
    return F,G
def child(n):
    S='Left' if n.startswith('Left') else 'Right' if n.startswith('Right') else ''; q=n[len(S):]
    c={'Shoulder':'Arm','Arm':'ForeArm','ForeArm':'Hand','Hand':'HandMiddle1','UpLeg':'Leg','Leg':'Foot','Foot':'ToeBase'}.get(q)
    if c is None and q[-1:] in '12' and q.startswith('Hand') and len(q)>4: c=q[:-1]+str(int(q[-1])+1)
    return S+c if c else None
def frames(F):
    Gr=[None]*len(yk);Go=[None]*len(yk);off=[None]*len(yk)
    for i,b in enumerate(yk):
        n=nm[i];p=b['p'];Gr[i]=Rg[i];c=child(n)
        if n in F and c and c in F and not n.endswith('Foot'): Gr[i]=rot(yg[ix[c]]-yg[i],F[c]-F[n])@Rg[i]
        elif n=='Neck': Gr[i]=Rg[i]
        elif 'Hand' in n and n not in F and p>=0: Gr[i]=Gr[p]@L[i][:,:3]
        elif n in F and 'Hand' in n and n[-1]=='3': Gr[i]=Gr[p]@L[i][:,:3]
        if n in F: Go[i]=F[n]
        elif p>=0: Go[i]=Go[p]+Gr[p]@(L[i][:,3]*.8)
        else: Go[i]=yg[i]
        off[i]=Go[i] if p<0 else Gr[p].T@(Go[i]-Go[p])
    return Gr,Go,off
def person(out,f):
    arm=load(f); F,_=bind(arm); Gr,Go,off=frames(F); o=max((o for o in bpy.data.objects if o.type=='MESH'),key=lambda o:len(o.data.polygons)); me=o.data; me.calc_loop_triangles(); W=np.array(o.matrix_world)
    V=np.array([v.co[:] for v in me.vertices])@W[:3,:3].T+W[:3,3]; V=V@Y.T
    par={b.name:b.parent.name if b.parent else None for b in arm.data.bones}
    def up(n):
        while n and n not in M: n=par.get(n)
        return ix[M[n]] if n else 0
    ey={g.index for g in o.vertex_groups if g.name.endswith('Eye')}; EY=[v.index for v in me.vertices if any(g.group in ey and g.weight>.6 for g in v.groups)]
    gi=[up(g.name) for g in o.vertex_groups]; nv=len(V); B=np.zeros((nv,4),'i4'); Wt=np.zeros((nv,4),'f4')
    for v in me.vertices:
        d={}
        for g in v.groups: d[gi[g.group]]=d.get(gi[g.group],0)+g.weight
        t=sorted(d.items(),key=lambda x:-x[1])[:4]; s=sum(x[1] for x in t) or 1
        for k,(b,w) in enumerate(t): B[v.index,k]=b; Wt[v.index,k]=w/s
        if not t: Wt[v.index,0]=1
    EYS=set(EY); uv=me.uv_layers[0].data; cn=me.corner_normals; Rn=np.linalg.inv(W[:3,:3]).T; surf={}
    for t in me.loop_triangles:
        s=surf.setdefault(t.material_index,{'m':{},'P':[],'N':[],'U':[],'B':[],'W':[],'I':[]})
        for q in (0,2,1):
            l=t.loops[q]; vi=me.loops[l].vertex_index; n=cn[l].vector; u=uv[l].uv; key=(vi,round(u[0],5),round(u[1],5),round(n[0],2),round(n[1],2),round(n[2],2))
            if key not in s['m']:
                s['m'][key]=len(s['P']); s['P'].append(V[vi]); s.setdefault('E',[]).append(vi in EYS); w=Y@(Rn@np.array(n[:])); w=w if np.linalg.norm(w)>1e-9 and np.isfinite(w).all() else np.array([0,1.,0]); s['N'].append(w/np.linalg.norm(w)); s['U'].append((u[0],1-u[1])); s['B'].append(B[vi]); s['W'].append(Wt[vi])
            s['I'].append(s['m'][key])
    J={'surf':[],'bones':[{'n':yk[i]['n'],'p':yk[i]['p'],'rot':L[i][:,:3].T.ravel().tolist(),'o':list(map(float,off[i])),'gr':Gr[i].T.ravel().tolist(),'go':list(map(float,Go[i]))} for i in range(len(yk))]}
    with open(R+out+'.bin','wb') as fo:
        for mi,s in sorted(surf.items()):
            J['surf'].append({'mat':re.sub(r'^[mf]\d+_','',me.materials[mi].name),'nv':len(s['P']),'nt':len(s['I'])//3,'eye':[i for i,e in enumerate(s['E']) if e]})
            for k,t in (('P','<f4'),('N','<f4'),('U','<f4'),('B','<i4'),('W','<f4'),('I','<i4')): fo.write(np.array(s[k]).astype(t).tobytes())
    J['mouth']=(Y@np.array(arm.matrix_world@arm.data.bones['Bip01 MUpperLip'].head_local)).tolist(); J['src']=f; json.dump(J,open(R+out+'_sk.json','w')); print(out,[(x['mat'],x['nt'],len(x['eye'])) for x in J['surf']],'cao',round(V[:,1].max(),2))
def anim(out,f,ref,loop=True):
    Fr,Gs=ref; Gr,Go,off=frames(Fr); arm=load(f); act=next(a for a in bpy.data.actions if a.name.startswith('Bip01|')); a,b=map(int,act.frame_range); sc=bpy.context.scene; K=[]; H=[]
    for t in range(a,b+1):
        sc.frame_set(t); g={}
        for pb in arm.pose.bones:
            if pb.name in M:
                m=arm.matrix_world@pb.matrix; r=np.array(m.to_3x3()); g[M[pb.name]]=(Y@(r/np.linalg.norm(r,axis=0)),Y@np.array(m.translation))
        Gt=[None]*len(yk); q=[]
        for i,bn in enumerate(yk):
            n=nm[i];p=bn['p']
            Gt[i]=g[n][0]@Gs[n].T@Gr[i] if n in g and n in Gs else (Gt[p]@L[i][:,:3] if p>=0 else Gr[i])
            l=Gt[i] if p<0 else Gt[p].T@Gt[i]; q.append(l.T.ravel().round(5).tolist())
        K.append(q); H.append(g['Hips'][1].tolist())
    H=np.array(H); n=len(H)
    if loop: H[:,[0,2]]-=np.linspace(0,1,n)[:,None]*(H[-1]-H[0])[[0,2]]; 
    H[:,[0,2]]-=H[:,[0,2]].mean(0); print(out,n,'di',np.linalg.norm((H[-1]-H[0])))
    return {'n':n,'rot':K,'hip':H.round(5).tolist(),'fps':30.0,'hip0':float(Fr['Hips'][1])}
if __name__=='__main__':
    if sys.argv[1]=='anim':
        o={}
        for sx,av in (('m','Adults/Male_Adult_10'),('f','Adults/Female_Adult_01')):
            ref=bind(load(glob.glob(A+f'Avatars/{av}/Export/*.fbx')[0]))
            for k,c in (('walk','walk_neutral_01'),('run','run_neutral_01'),('sprint','run_fast_01'),('idle','idle_breathe_01'),('drunk','walk_drunk'),('hurtwalk','walk_bruised'),('limp','run_injured')):
                f=glob.glob(A+f'Animations/*/{sx}_{c}.max.fbx')
                if f: o[sx+'_'+k]=anim(sx+'_'+k,f[0],ref)
            if sx=='m': o['m_crouch']=anim('m_crouch',glob.glob(A+'Animations/*/m_crouch_idle.max.fbx')[0],ref)
        json.dump({'names':[b['n'] for b in yk],'clips':o},open(R+'rb_anim.json','w'))
    else:
        for a in sys.argv[1:]:
            k,v=a.split('='); person(k,[x for x in glob.glob(A+f'Avatars/*/{v}/Export/*.fbx') if 'facial' not in x][0])

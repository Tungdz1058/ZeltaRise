import bpy,numpy as np,json,struct
R='/home/claude/fps_src/'
b=open('/mnt/user-data/uploads/adf4616b-zombie.glb','rb').read(); L=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+L]); B=b[28+L:]
def acc(i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]; d=np.dtype({5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']])
    st=v.get('byteStride',0) or n*d.itemsize; o=v.get('byteOffset',0)+a.get('byteOffset',0)
    raw=np.frombuffer(B,'u1',st*(a['count']-1)+n*d.itemsize,o); idx=(np.arange(a['count'])[:,None]*st+np.arange(n*d.itemsize)); return raw[idx].copy().view(d).reshape(-1,n)
names=[j['nodes'][x]['name'] for x in j['skins'][0]['joints']]
bpy.ops.wm.read_factory_settings(use_empty=True); C=bpy.context
P=[];N=[];U=[];I=[];BW=[]; k=1.85/(.2689+3.8226)
for m in j['meshes']:
    pr=m['primitives'][0]; at=pr['attributes']; p=acc(at['POSITION']); uv=acc(at['TEXCOORD_0']); jn=acc(at['JOINTS_0']); w=acc(at['WEIGHTS_0']).astype('f4'); f=acc(pr['indices']).reshape(-1,3).astype(int)
    q,first,inv=np.unique(np.round(p,5),axis=0,return_index=True,return_inverse=True); inv=inv.ravel()
    ff=inv[f]; good=(ff[:,0]!=ff[:,1])&(ff[:,1]!=ff[:,2])&(ff[:,0]!=ff[:,2]); ff=ff[good]; fo=f[good]
    me=bpy.data.meshes.new('m'); me.from_pydata(p[first].tolist(),[],ff.tolist()); ob=bpy.data.objects.new('m',me); C.collection.objects.link(ob); C.view_layer.objects.active=ob; ob.select_set(True)
    ul=me.uv_layers.new(name='uv'); ul.data.foreach_set('uv',uv[fo.ravel()].ravel()) if len(me.polygons)==len(ff) else print('LECH MAT')
    gs=[ob.vertex_groups.new(name=str(x)) for x in range(len(names))]
    for vi,s in enumerate(first):
        for a,c in zip(jn[s],w[s]):
            if c>0: gs[a].add([vi],float(c),'ADD')
    nf=len(ff); mo=ob.modifiers.new('d','DECIMATE'); mo.ratio=.27 if nf>50000 else .3
    bpy.ops.object.modifier_apply(modifier='d'); bpy.ops.object.shade_smooth(); me=ob.data; me.calc_loop_triangles(); ud=me.uv_layers[0].data; key={}
    for t in me.loop_triangles:
        tri=[]
        for l in t.loops:
            vi=me.loops[l].vertex_index; u=ud[l].uv; q=(vi,round(u[0],5),round(u[1],5))
            if q not in key:
                key[q]=len(P); v=me.vertices[vi]; P.append((v.co[0]*k,(v.co[1]+3.8226)*k,v.co[2]*k)); N.append(v.normal[:]); U.append(u[:])
                g=sorted([(x.weight,x.group) for x in v.groups],reverse=True)[:4]; s=sum(a for a,_ in g) or 1; g=[(a/s,c) for a,c in g]+[(0,0)]*4; BW.append(g[:4])
            tri.append(key[q])
        I.append((tri[0],tri[2],tri[1]))
    print(nf,len(me.polygons)); bpy.data.objects.remove(ob)
BW=np.array(BW,'f4'); np.savez(R+'out/runner.npz',P=np.array(P,'f4'),N=np.array(N,'f4'),U=np.array(U,'f4'),I=np.array(I,'i4'),B=BW[:,:,1].astype('i4'),W=BW[:,:,0])
json.dump({'names':names},open(R+'out/runner.json','w')); print(len(P),len(I),np.array(P).min(0),np.array(P).max(0))

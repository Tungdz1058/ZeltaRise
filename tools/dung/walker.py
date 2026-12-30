import bpy,numpy as np,json,mathutils
R='/home/claude/fps_src/'
bpy.ops.wm.open_mainfile(filepath=R+'zr/lo.blend'); C=bpy.context
lo=bpy.data.objects['lo']; bpy.data.objects.remove(bpy.data.objects['hi'])
s=1.8/1.1602
def g2b(p): return mathutils.Vector((p[0]/s,-p[2]/s,p[1]/s))
F={'Hips':(0,.98,-.02),'Spine':(0,1.06,-.02),'Spine1':(0,1.16,-.02),'Spine2':(0,1.27,-.03),'Neck':(0,1.49,-.02),'Head':(0,1.58,.0),'HeadTop':(0,1.80,.02),
'LeftShoulder':(.05,1.46,-.03),'LeftArm':(.19,1.42,-.03),'LeftForeArm':(.40,1.385,.005),'LeftHand':(.575,1.385,.14),'LeftTip':(.74,1.34,.25),
'RightShoulder':(-.05,1.46,-.03),'RightArm':(-.19,1.42,-.02),'RightForeArm':(-.40,1.38,.025),'RightHand':(-.565,1.38,.155),'RightTip':(-.72,1.33,.255),
'LeftUpLeg':(.105,.93,-.01),'LeftLeg':(.145,.48,-.005),'LeftFoot':(.16,.08,-.055),'LeftToeBase':(.185,.02,.07),'LeftToeEnd':(.2,.01,.16),
'RightUpLeg':(-.11,.93,-.01),'RightLeg':(-.12,.48,-.01),'RightFoot':(-.145,.09,-.06),'RightToeBase':(-.16,.02,.07),'RightToeEnd':(-.175,.01,.16)}
CH=[('Hips','Spine'),('Spine','Spine1'),('Spine1','Spine2'),('Spine2','Neck'),('Neck','Head'),('Head','HeadTop')]
for a in ('Left','Right'): CH+=[(a+'Shoulder',a+'Arm'),(a+'Arm',a+'ForeArm'),(a+'ForeArm',a+'Hand'),(a+'Hand',a+'Tip'),(a+'UpLeg',a+'Leg'),(a+'Leg',a+'Foot'),(a+'Foot',a+'ToeBase'),(a+'ToeBase',a+'ToeEnd')]
# lưới kín để tính trọng số
px=lo.copy(); px.data=lo.data.copy(); C.collection.objects.link(px); bpy.ops.object.select_all(action='DESELECT'); px.select_set(True); C.view_layer.objects.active=px
for ob in (px,): ob.data.transform(mathutils.Matrix.Scale(10,4))
ad=bpy.data.armatures.new('a'); arm=bpy.data.objects.new('a',ad); C.collection.objects.link(arm); C.view_layer.objects.active=arm; arm.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
for a,b in CH:
    e=ad.edit_bones.new(a); e.head=g2b(F[a])*10; e.tail=g2b(F[b])*10
bpy.ops.object.mode_set(mode='OBJECT')
base=px.data.copy(); best=None; names=[a for a,_ in CH]
def tri(sz):
    global W
    px.data=base.copy(); px.vertex_groups.clear()
    for m in list(px.modifiers): px.modifiers.remove(m)
    px.parent=None; C.view_layer.objects.active=px
    m=px.modifiers.new('r','REMESH'); m.mode='VOXEL'; m.voxel_size=sz; bpy.ops.object.select_all(action='DESELECT'); px.select_set(True); bpy.ops.object.modifier_apply(modifier='r')
    arm.select_set(True); C.view_layer.objects.active=arm; bpy.ops.object.parent_set(type='ARMATURE_AUTO')
    W=np.zeros((len(px.data.vertices),len(names)),'f'); gi={g.index:names.index(g.name) for g in px.vertex_groups if g.name in names}
    for v in px.data.vertices:
        for q in v.groups:
            if q.group in gi: W[v.index,gi[q.group]]=q.weight
    return (W.sum(1)<.01).mean()
r={z:tri(z) for z in (.1,.12,.095,.14,.11,.13,.16)}; print(r); tri(min(r,key=r.get))
print('khong trong so',(W.sum(1)<.01).mean(), dict(zip(names,W.sum(0).round())))
W[W.sum(1)<.01]=0
T=[(np.array(g2b(F[a])*10),np.array(g2b(F[b])*10)) for a,b in CH]
for v in px.data.vertices:
    if W[v.index].sum()<.01:
        p=np.array(v.co); d=[np.linalg.norm(p-(a+(b-a)*np.clip(np.dot(p-a,b-a)/np.dot(b-a,b-a),0,1))) for a,b in T]; W[v.index,int(np.argmin(d))]=1
kd=mathutils.kdtree.KDTree(len(px.data.vertices)); ok=W.sum(1)>.01
for v in px.data.vertices:
    if ok[v.index]: kd.insert(v.co/10,v.index)
kd.balance()
me=lo.data; n=len(me.vertices); w=np.zeros((n,len(names)),'f')
for v in me.vertices:
    for co,i,d in kd.find_n(v.co,6): w[v.index]+=W[i]/(d+.002)
w/=w.sum(1,keepdims=True)
E=np.array([e.vertices[:] for e in me.edges])
for _ in range(3):
    q=w.copy(); c=np.ones(n)
    np.add.at(q,E[:,0],w[E[:,1]]); np.add.at(q,E[:,1],w[E[:,0]]); np.add.at(c,E[:,0],1); np.add.at(c,E[:,1],1); w=q/c[:,None]
# xuất
me.calc_loop_triangles(); me.corner_normals
uv=me.uv_layers[0].data; key={}; P=[];N=[];U=[];S=[];I=[]
for t in me.loop_triangles:
    for l in t.loops:
        vi=me.loops[l].vertex_index; u=uv[l].uv; k=(vi,round(u[0],5),round(u[1],5))
        if k not in key:
            key[k]=len(P); c=me.vertices[vi].co; nn=me.vertices[vi].normal
            P.append((c[0]*s,c[2]*s,-c[1]*s)); N.append((nn[0],nn[2],-nn[1])); U.append((u[0],1-u[1])); S.append(vi)
        I.append(key[k])
I=np.array(I,'i4').reshape(-1,3)[:,[0,2,1]]   # Godot quay mặt ngược chiều
w=w[S]; o=np.argsort(-w,1)[:,:4]; ww=np.take_along_axis(w,o,1); ww/=ww.sum(1,keepdims=True)
np.savez(R+'out/walker.npz',P=np.array(P,'f4'),N=np.array(N,'f4'),U=np.array(U,'f4'),I=I,B=o.astype('i4'),W=ww.astype('f4'))
json.dump({'names':names,'F':F},open(R+'out/walker.json','w')); print('dinh',len(P),'mat',len(I))

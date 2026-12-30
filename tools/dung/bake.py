import bpy,sys,numpy as np,time
R='/home/claude/fps_src/zr/'; T=R+'textures/texture_pbr_20260108'
bpy.ops.wm.open_mainfile(filepath=R+'raw.blend')
hi=[x for x in bpy.data.objects if x.type=='MESH'][0]; hi.name='hi'
C=bpy.context; C.view_layer.objects.active=hi; hi.select_set(True)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
lo=hi.copy(); lo.data=hi.data.copy(); lo.name='lo'; C.collection.objects.link(lo)
bpy.ops.object.select_all(action='DESELECT'); lo.select_set(True); C.view_layer.objects.active=lo
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.remove_doubles(threshold=0.00002)
bpy.ops.object.mode_set(mode='OBJECT'); print('sau han',len(lo.data.vertices),len(lo.data.polygons))
# giữ nhiều mặt hơn ở đầu và tay
g=lo.vertex_groups.new(name='k'); v=np.empty(len(lo.data.vertices)*3,'f'); lo.data.vertices.foreach_get('co',v); v=v.reshape(-1,3)
face=np.where((v[:,2]>.97)&(v[:,1]<.03))[0]
g.add(face.tolist(),1.0,'REPLACE')
m=lo.modifiers.new('d','DECIMATE'); m.ratio=13000/len(lo.data.polygons)
bpy.ops.object.modifier_apply(modifier='d'); lo.vertex_groups.clear()
print('thap',len(lo.data.vertices),len(lo.data.polygons))
bpy.ops.object.shade_smooth()
import xatlas
me=lo.data; me.calc_loop_triangles(); V=np.array([x.co[:] for x in me.vertices],'f4'); F=np.array([t.vertices[:] for t in me.loop_triangles],'u4'); LI=np.array([t.loops[:] for t in me.loop_triangles])
Nn=np.array([x.normal[:] for x in me.vertices],'f4')
at=xatlas.Atlas(); at.add_mesh(V,F,Nn); co=xatlas.ChartOptions(); co.max_cost=9.0; co.normal_deviation_weight=1.0; co.roundness_weight=.02; co.straightness_weight=2.0; co.normal_seam_weight=1.0; co.max_iterations=2
po=xatlas.PackOptions(); po.resolution=4096; po.padding=5; po.bilinear=True
at.generate(co,po); vm,ix,uv=at[0]; print('manh uv',at.chart_count,'dinh',len(vm),at.utilization if hasattr(at,'utilization') else '')
while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
ul=me.uv_layers.new(name='uv'); arr=np.zeros((len(me.loops),2),'f4'); arr[LI.ravel()]=uv[ix.ravel()]; ul.data.foreach_set('uv',arr.ravel())
bpy.ops.wm.save_as_mainfile(filepath=R+'lo.blend')
# vật liệu nguồn
def mat(name):
    mt=bpy.data.materials.new(name); mt.use_nodes=True; return mt
hm=mat('hm'); n=hm.node_tree.nodes; l=hm.node_tree.links; b=n['Principled BSDF']
def im(p,non=True):
    t=n.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(T+p)
    if non: t.image.colorspace_settings.name='Non-Color'
    return t
c=im('.jpeg',False); r=im('_roughness.jpeg'); nn=im('_normal.jpeg'); nm=n.new('ShaderNodeNormalMap'); l.new(nn.outputs[0],nm.inputs[1]); l.new(nm.outputs[0],b.inputs['Normal']); l.new(r.outputs[0],b.inputs['Roughness'])
em=n.new('ShaderNodeEmission'); l.new(c.outputs[0],em.inputs[0]); out=n['Material Output']
hi.data.materials.clear(); hi.data.materials.append(hm)
lm=mat('lm'); lo.data.materials.clear(); lo.data.materials.append(lm); ln=lm.node_tree.nodes
S=C.scene; S.render.engine='CYCLES'; S.cycles.device='CPU'; S.cycles.samples=1
S.render.bake.use_selected_to_active=True; S.render.bake.cage_extrusion=0.012; S.render.bake.max_ray_distance=0.028; S.render.bake.margin=5
bpy.ops.object.select_all(action='DESELECT'); hi.select_set(True); lo.select_set(True); C.view_layer.objects.active=lo
N=int(sys.argv[1])
def bake(kind,name,sp,samples,**k):
    t0=time.time(); S.cycles.samples=samples
    im=bpy.data.images.new(name,N,N,alpha=False,float_buffer=False); im.colorspace_settings.name=sp
    t=ln.new('ShaderNodeTexImage'); t.image=im; ln.active=t; t.select=True
    bpy.ops.object.bake(type=kind,**k); im.filepath_raw=R+name+'.png'; im.file_format='PNG'; im.save(); print('xong',name,round(time.time()-t0),flush=True)
surf=out.inputs['Surface']; l.new(em.outputs[0],surf); bake('EMIT','zc','sRGB',2)
l.new(b.outputs[0],surf); bake('NORMAL','zn','Non-Color',2)
bake('ROUGHNESS','zr','Non-Color',2)
bake('AO','zo','Non-Color',10)

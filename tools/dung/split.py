import bpy,numpy as np,bmesh
def go(n,cls,cx):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f'/home/claude/find/w/{n}.glb',merge_vertices=True)
    o=[x for x in bpy.data.objects if x.type=='MESH'][0]; C=bpy.context
    mw=o.matrix_world.copy(); o.parent=None; o.data.transform(mw); o.matrix_world=__import__('mathutils').Matrix.Translation((-cx,0,0)); 
    for x in list(bpy.data.objects):
        if x!=o: bpy.data.objects.remove(x)
    o.data.transform(o.matrix_world); o.matrix_world.identity()
    me=o.data; v=np.array([list(x.co) for x in me.vertices]); par=list(range(len(v)))
    def f(a):
        while par[a]!=a: par[a]=par[par[a]]; a=par[a]
        return a
    for e in me.edges: a,b=f(e.vertices[0]),f(e.vertices[1]); par[a]=b
    r=np.array([f(i) for i in range(len(v))]); lab={}
    fm={}
    for p in me.polygons: fm.setdefault(r[p.vertices[0]],p.material_index)
    for k in set(r): q=v[r==k]; lab[k]=cls(q.min(0),q.max(0),fm.get(k,0))
    L=[lab[r[p.vertices[0]]] for p in me.polygons]; print(n,{x:L.count(x) for x in set(L)})
    outs=[]
    for nm in sorted(set(L)-{'x'}):
        d=o.copy(); d.data=me.copy(); d.name=nm; C.collection.objects.link(d); outs.append(d)
        bm=bmesh.new(); bm.from_mesh(d.data); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[fc for i,fc in enumerate(bm.faces) if L[i]!=nm],context='FACES'); bm.to_mesh(d.data); bm.free()
    bpy.data.objects.remove(o)
    bpy.ops.export_scene.gltf(filepath=f'/home/claude/zf2/guns/{n[3:]}.glb',export_format='GLB',export_tangents=False,export_normals=True)
    # hình bên để soi
    s=C.scene; s.render.engine='CYCLES'; s.cycles.samples=12; s.cycles.use_denoising=False; s.render.resolution_x=1100; s.render.resolution_y=420
    w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.9,.9,.9,1); w.node_tree.nodes['Background'].inputs[1].default_value=1.5
    c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); s.collection.objects.link(c); s.camera=c; c.data.type='ORTHO'; c.data.ortho_scale=1.1; c.location=(3,.2 if 'spas' not in n else .4,0); c.rotation_euler=(1.5708,0,1.5708)
    for d in outs: d.location.z-=.12 if d.name!='body' else 0
    s.render.filepath=f'/tmp/p_{n}.png'; bpy.ops.render.render(write_still=True)
def ak(a,b,m):
    if a[1]>.378 or (a[1]>.0185 and b[1]<.0199 and a[2]>.081): return 'x'
    if a[1]>-.032 and b[1]<.14 and (a[2]<-.03 or b[2]<-.012): return 'mag'
    return 'body'
def sp(a,b,m): return 'pump' if m==3 and a[1]>.3 else 'body'
go('zz_ak',ak,.0115); go('zz_spas',sp,.0045)

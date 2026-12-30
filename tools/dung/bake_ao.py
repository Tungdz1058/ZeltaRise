import bpy
R='/home/claude/fps_src/zr/'; bpy.ops.wm.open_mainfile(filepath=R+'lo.blend'); C=bpy.context
hi=bpy.data.objects['hi']; lo=bpy.data.objects['lo']; print(len(lo.data.polygons))
for x in list(bpy.data.images): bpy.data.images.remove(x)
hm=bpy.data.materials.new('h'); hi.data.materials.clear(); hi.data.materials.append(hm); lm=bpy.data.materials.new('l'); lm.use_nodes=True; lo.data.materials.clear(); lo.data.materials.append(lm)
S=C.scene; S.render.engine='CYCLES'; S.cycles.device='CPU'; S.cycles.samples=10; S.render.bake.use_selected_to_active=True; S.render.bake.cage_extrusion=.012; S.render.bake.max_ray_distance=.028; S.render.bake.margin=4
bpy.ops.object.select_all(action='DESELECT'); hi.select_set(True); lo.select_set(True); C.view_layer.objects.active=lo
im=bpy.data.images.new('zo',2048,2048,alpha=False); im.colorspace_settings.name='Non-Color'; t=lm.node_tree.nodes.new('ShaderNodeTexImage'); t.image=im; lm.node_tree.nodes.active=t
bpy.ops.object.bake(type='AO'); im.filepath_raw=R+'zo.png'; im.file_format='PNG'; im.save(); print('xong ao')

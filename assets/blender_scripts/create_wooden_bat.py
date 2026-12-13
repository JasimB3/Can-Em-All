import bpy, math, os
root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
def mat(name, color):
    m=bpy.data.materials.new(name); m.diffuse_color=(*color,1); m.roughness=.9; return m
wood=mat('Golden wood',(184/255,117/255,24/255)); tape=mat('Athletic tape',(250/255,248/255,235/255))
grain=mat('Dark wood grain',(45/255,27/255,12/255))
profile=[(0,.12),(.06,.17),(.12,.17),(.18,.11),(.3,.10),(.8,.11),(1.05,.125),(1.4,.155),(1.8,.19),(2.1,.21),(2.28,.20),(2.37,.14),(2.40,0)]
verts=[]; faces=[]; n=24
for y,r in profile:
    for i in range(n):
        a=2*math.pi*i/n; verts.append((r*math.cos(a),r*math.sin(a),y))
for j in range(len(profile)-1):
    for i in range(n):
        a=j*n+i; b=j*n+(i+1)%n; faces.append((a,b,b+n,a+n))
mesh=bpy.data.meshes.new('BatMesh'); mesh.from_pydata(verts,[],faces); mesh.update(); obj=bpy.data.objects.new('Wooden_Bat',mesh); bpy.context.collection.objects.link(obj); obj.data.materials.append(wood)
obj.data.materials.append(grain)
for p in mesh.polygons:
    ring, side = divmod(p.index, n)
    if (side, ring) in {(2,7),(2,8),(7,8),(7,9),(14,7),(14,8),(19,8),(19,9)}: p.material_index=1
for p in mesh.polygons: p.use_smooth=True
bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=.12, depth=.52, location=(0,0,.55)); bpy.context.object.name='Grip_Tape'; bpy.context.object.data.materials.append(tape)
bpy.ops.object.camera_add(location=(6,-9,5)); cam=bpy.context.object; from mathutils import Vector
cam.rotation_euler=(Vector((0,0,1.2))-cam.location).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.camera=cam
scene=bpy.context.scene; scene.render.engine='BLENDER_WORKBENCH'; scene.display.shading.color_type='MATERIAL'; scene.render.resolution_x=800; scene.render.resolution_y=800
scene.render.filepath=os.path.join(root,'rendered_previews','wooden_bat.png'); bpy.ops.render.render(write_still=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(root,'source_models','Wooden_Bat.blend'))
bpy.ops.object.select_all(action='DESELECT')
for o in bpy.context.scene.objects:
    if o.type=='MESH': o.select_set(True)
bpy.ops.export_scene.fbx(filepath=os.path.join(root,'exports','Wooden_Bat.fbx'),use_selection=True,object_types={'MESH'},axis_forward='-Z',axis_up='Y')

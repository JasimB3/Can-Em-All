import bpy, os, math
from mathutils import Vector
root=os.path.abspath(os.path.join(os.path.dirname(__file__),'..'))
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
def material(name,color,metallic):
 m=bpy.data.materials.new(name); m.diffuse_color=(*color,1); m.metallic=metallic; m.roughness=.38; return m
silver=material('Silver',(.65,.68,.72),.8); black=material('Black grip',(.025,.025,.03),0)
def cube(name,loc,size,mat):
 bpy.ops.mesh.primitive_cube_add(location=loc); o=bpy.context.object; o.name=name; o.dimensions=size; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); o.data.materials.append(mat); b=o.modifiers.new('Bevel','BEVEL'); b.width=.015; b.segments=2; return o
def cylinder(name,loc,radius,depth,mat,rot=(0,0,0)):
 bpy.ops.mesh.primitive_cylinder_add(vertices=24,radius=radius,depth=depth,location=loc,rotation=rot); o=bpy.context.object; o.name=name; o.data.materials.append(mat); return o
# Z-up. Pommel bottom is zero; grip centre is z=.35. Blade starts at z=.7.
cylinder('Pommel',(0,0,.11),.11,.08,silver,(math.pi/2,0,0))
cylinder('Handle',(0,0,.35),.065,.5,black)
for i in range(9): cylinder('GripWrap_%02d'%i,(0,0,.135+i*.05),.067,.012,black)
cube('Crossguard',(0,0,.67),(.65,.07,.08),silver)
verts=[(-.08,-.025,.7),(.08,-.025,.7),(.08,.025,.7),(-.08,.025,.7),(-.07,-.025,3.25),(.07,-.025,3.25),(.07,.025,3.25),(-.07,.025,3.25),(0,0,3.5)]
faces=[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,8),(5,6,8),(6,7,8),(7,4,8),(3,2,1,0)]
mesh=bpy.data.meshes.new('Blade'); mesh.from_pydata(verts,[],faces); mesh.update(); o=bpy.data.objects.new('Blade',mesh); bpy.context.collection.objects.link(o); o.data.materials.append(silver)
bpy.ops.object.camera_add(location=(5,-7,3)); cam=bpy.context.object; cam.rotation_euler=(Vector((0,0,1.7))-cam.location).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.camera=cam
scene=bpy.context.scene; scene.render.engine='BLENDER_WORKBENCH'; scene.display.shading.color_type='MATERIAL'; scene.render.resolution_x=800; scene.render.resolution_y=800; scene.render.filepath=os.path.join(root,'rendered_previews','sword.png'); bpy.ops.render.render(write_still=True)
bpy.context.preferences.filepaths.save_version=0; bpy.ops.wm.save_as_mainfile(filepath=os.path.join(root,'source_models','Sword.blend'))
bpy.ops.object.select_all(action='DESELECT')
for o in scene.objects:
 if o.type=='MESH': o.select_set(True)
bpy.ops.export_scene.fbx(filepath=os.path.join(root,'exports','Sword.fbx'),use_selection=True,object_types={'MESH'},axis_forward='-Z',axis_up='Y')

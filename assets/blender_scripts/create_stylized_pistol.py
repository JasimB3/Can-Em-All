import bpy, math, os
from mathutils import Vector
root=os.path.abspath(os.path.join(os.path.dirname(__file__),'..'))
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
def mat(name,color):
 m=bpy.data.materials.new(name); m.diffuse_color=(*color,1); m.roughness=.8; return m
body=mat('Desert tan',(.42,.32,.22)); slide=mat('Bronze tan',(.61,.48,.34)); black=mat('Dark accents',(.035,.035,.035))
def box(name,loc,size,m,rot=(0,0,0)):
 bpy.ops.mesh.primitive_cube_add(location=loc,rotation=rot); o=bpy.context.object; o.name=name; o.dimensions=size; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); o.data.materials.append(m); mod=o.modifiers.new('Bevel','BEVEL'); mod.width=.04; mod.segments=3
 return o
# Blender Z is up, negative Y is the muzzle; origin is the center of the grip.
box('Slide',(0,-.24846915,.47),(.34,1.4530617,.29),slide)
box('Frame',(0,-.26,.26),(.32,1.26,.18),body)
box('Grip',(0,.20,-.12),(.31,.39,.84),body,rot=(math.radians(-12),0,0))
box('TriggerGuardBottom',(0,-.25,-.23),(.12,.54,.07),body)
box('TriggerGuardFront',(0,-.52,-.08),(.12,.07,.35),body)
box('Trigger',(0,-.21,-.06),(.07,.07,.28),black,rot=(math.radians(-18),0,0))
box('RearSight',(0,.24,.65),(.20,.10,.08),black)
box('FrontSight',(0,-.88,.65),(.13,.09,.08),black)
for i in range(6): box('SlideGroove_%02d'%i,(.174,.04+i*.048,.47),(.012,.014,.20),black)
for i in range(5): box('GripTexture_%02d'%i,(.16,.19,-.37+i*.10),(.012,.23,.014),slide)
scene=bpy.context.scene; scene.render.engine='BLENDER_WORKBENCH'; scene.display.shading.color_type='MATERIAL'; scene.render.resolution_x=800; scene.render.resolution_y=800
bpy.ops.object.camera_add(location=(3,-3,2)); cam=bpy.context.object; cam.rotation_euler=(Vector((0,-.2,.1))-cam.location).to_track_quat('-Z','Y').to_euler(); scene.camera=cam
scene.render.filepath=os.path.join(root,'rendered_previews','stylized_pistol.png'); bpy.ops.render.render(write_still=True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(root,'source_models','Stylized_Pistol.blend'))
bpy.ops.object.select_all(action='DESELECT')
for o in scene.objects:
 if o.type=='MESH': o.select_set(True)
bpy.ops.export_scene.fbx(filepath=os.path.join(root,'exports','Stylized_Pistol.fbx'),use_selection=True,object_types={'MESH'},axis_forward='-Z',axis_up='Y')

import bpy, os

root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
bpy.ops.wm.open_mainfile(filepath=os.path.join(root, 'source_models', 'Stylized_Pistol.blend'))
slide = bpy.data.objects['Slide']
grip = bpy.data.objects['Grip']
bpy.context.view_layer.update()
top = max(v.co.z for v in grip.data.vertices)
rear = max((grip.matrix_world @ v.co).y for v in grip.data.vertices if abs(v.co.z - top) < 1e-4)
slide_rear = max(v.co.y for v in slide.data.vertices)
for vertex in slide.data.vertices:
    if abs(vertex.co.y - slide_rear) < 1e-5:
        vertex.co.y = rear - slide.location.y
slide.data.update()
camera = bpy.data.objects.new('SideInspection', bpy.data.cameras.new('SideInspection'))
bpy.context.collection.objects.link(camera)
camera.location = (5, 0, 0)
camera.rotation_euler = (0, 1.57079632679, 0)
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 2.5
bpy.context.scene.camera = camera
bpy.context.scene.render.filepath = os.path.join(root, 'rendered_previews', 'pistol_side_alignment.png')
bpy.ops.render.render(write_still=True)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(root, 'source_models', 'Stylized_Pistol.blend'))
bpy.ops.object.select_all(action='DESELECT')
for obj in bpy.context.scene.objects:
    if obj.type == 'MESH': obj.select_set(True)
bpy.ops.export_scene.fbx(filepath=os.path.join(root, 'exports', 'Stylized_Pistol.fbx'), use_selection=True, object_types={'MESH'}, axis_forward='-Z', axis_up='Y')
print('Rear aligned at', rear)

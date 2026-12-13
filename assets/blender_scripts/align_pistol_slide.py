import bpy, os

root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
bpy.ops.wm.open_mainfile(filepath=os.path.join(root, 'source_models', 'Stylized_Pistol.blend'))
slide = bpy.data.objects['Slide']
frame = bpy.data.objects['Frame']
rear = max((frame.matrix_world @ v.co).y for v in frame.data.vertices)
slide_rear = max(v.co.y for v in slide.data.vertices)
for vertex in slide.data.vertices:
    if abs(vertex.co.y - slide_rear) < 1e-5:
        vertex.co.y = rear - slide.location.y
slide.data.update()
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(root, 'source_models', 'Stylized_Pistol.blend'))
bpy.ops.object.select_all(action='DESELECT')
for obj in bpy.context.scene.objects:
    if obj.type == 'MESH': obj.select_set(True)
bpy.ops.export_scene.fbx(filepath=os.path.join(root, 'exports', 'Stylized_Pistol.fbx'), use_selection=True, object_types={'MESH'}, axis_forward='-Z', axis_up='Y')
print('Rear aligned at', rear)

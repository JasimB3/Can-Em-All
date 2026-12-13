import bpy, os

root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
source = os.path.join(root, 'source_models', 'Wooden_Bat.blend')
bpy.ops.wm.open_mainfile(filepath=source)
colors = [(184/255,117/255,24/255,1), (45/255,27/255,12/255,1), (250/255,248/255,235/255,1)]
image = bpy.data.images.new('WoodenBatColors', width=96, height=32)
image.pixels = [v for y in range(32) for x in range(96) for v in colors[min(x//32, 2)]]
image.filepath_raw = os.path.join(root, 'exports', 'textures', 'WoodenBat_Color.png')
image.file_format = 'PNG'
os.makedirs(os.path.dirname(image.filepath_raw), exist_ok=True)
image.save()
image.pack()
material = bpy.data.materials.new('Wooden Bat Color Atlas')
material.use_nodes = True
nodes = material.node_tree.nodes
texture = nodes.new('ShaderNodeTexImage'); texture.image = image; texture.interpolation = 'Closest'
material.node_tree.links.new(texture.outputs['Color'], nodes.get('Principled BSDF').inputs['Base Color'])
nodes.get('Principled BSDF').inputs['Roughness'].default_value = .9
for obj in bpy.context.scene.objects:
    if obj.type != 'MESH': continue
    mesh = obj.data
    uv = mesh.uv_layers.active or mesh.uv_layers.new(name='ColorAtlas')
    is_tape = obj.name.startswith('Grip_Tape')
    for poly in mesh.polygons:
        color_index = 2 if is_tape else min(poly.material_index, 1)
        for loop_index in poly.loop_indices: uv.data[loop_index].uv = ((color_index + .5)/3, .5)
        poly.material_index = 0
    mesh.materials.clear(); mesh.materials.append(material)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=source)
bpy.ops.object.select_all(action='DESELECT')
for obj in bpy.context.scene.objects:
    if obj.type == 'MESH': obj.select_set(True)
bpy.ops.export_scene.fbx(filepath=os.path.join(root, 'exports', 'Wooden_Bat.fbx'), use_selection=True, object_types={'MESH'}, axis_forward='-Z', axis_up='Y', path_mode='COPY', embed_textures=True)

"""Export the original conveyor with independent animated assemblies and rigid pivots."""

import argparse
import json
import math
from pathlib import Path
import sys

import bpy
from mathutils import Vector

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--assets', type=Path, default=Path(__file__).resolve().parents[1])
args = parser.parse_args(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [])
assets = args.assets.resolve()
source = assets / 'source_models' / 'CF04_Industrial_Conveyor.blend'
output = assets / 'exports'
output.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(source))

scene = bpy.context.scene
atlas = next(material for material in bpy.data.materials if material.name.startswith('CF04'))
export_collection = bpy.data.collections.new('Roblox export only')
scene.collection.children.link(export_collection)
depsgraph = bpy.context.evaluated_depsgraph_get()
roller_parts = list(bpy.data.collections['Rollers'].objects)


def role(obj):
    """Ignore Blender's numeric suffix on repeated authored parts."""
    return obj.name.split('.')[0]


def matching(kind):
    return sorted((obj for obj in roller_parts if role(obj) == kind), key=lambda obj: obj.location.x)


drums = matching('Turnaround drum')
load_rollers = matching('Load idler')
return_rollers = matching('Return roller')
end_rings = matching('Steel drum end ring')
assert (len(drums), len(load_rollers), len(return_rollers), len(end_rings)) == (2, 7, 4, 4)
rotating = set(drums + load_rollers + return_rollers + end_rings)

frame = [
    obj for name in ('Frame', 'Supports', 'Fasteners') for obj in bpy.data.collections[name].objects
] + [obj for obj in roller_parts if obj not in rotating]
belt = bpy.data.collections['Belt'].objects[0]
groups = [
    ('Stationary_Frame_Legs_and_Bearings', 'stationary', frame, Vector((0, 0, 0))),
    ('Stationary_Motor_and_Gearbox', 'stationary', list(bpy.data.collections['Drive'].objects), Vector((0, 0, 0))),
    ('Moving_Belt_Rubber', 'belt', [belt], Vector((0, 0, 1.58))),
]
for end, drum in zip(('Infeed', 'Discharge'), drums):
    rings = [obj for obj in end_rings if math.isclose(obj.location.x, drum.location.x, abs_tol=.001)]
    groups.append((f'Moving_Drum_{end}', 'roller', [drum] + rings, drum.location.copy()))
for family, rollers in (('Load', load_rollers), ('Return', return_rollers)):
    for index, roller in enumerate(rollers, start=1):
        groups.append((f'Moving_Roller_{family}_{index:02d}', 'roller', [roller], roller.location.copy()))


def studio_vector(vector):
    """Canonical local coordinates when viewed as Y-up, negative-Z-forward."""
    return [round(float(value), 5) for value in (vector[0], vector[2], -vector[1])]


manifest = {
    'asset': 'CF04_Industrial_Conveyor_Roblox.fbx',
    'source': source.name,
    'blender': bpy.app.version_string,
    'units': 'meters in source; Studio import scale can be adjusted',
    'forward': '-Z',
    'up': '+Y',
    'line_travel': '+X',
    'model_origin_blender_xyz': [0, 0, 0],
    'model_origin_studio_xyz': [0, 0, 0],
    'belt_deck': {'length': 7.168, 'width': 1.508, 'height_above_floor': 1.854},
    'components': [],
}

exported = []
for name, kind, originals, pivot in groups:
    copies = []
    for original in originals:
        # Retain the source export's low-cost surfaces on hex hardware and
        # small rollers. Keep authored bevels on framing, drums and motor.
        low_detail = original in bpy.data.collections['Fasteners'].objects[:]
        low_detail = low_detail or role(original).startswith(('Load idler', 'Return roller'))
        if low_detail:
            mesh = original.data.copy()
        else:
            mesh = bpy.data.meshes.new_from_object(
                original.evaluated_get(depsgraph), preserve_all_data_layers=True, depsgraph=depsgraph,
            )
        mesh.transform(original.matrix_world)
        for vertex in mesh.vertices:
            vertex.co -= pivot
        obj = bpy.data.objects.new('Export assembly input', mesh)
        export_collection.objects.link(obj)
        copies.append(obj)

    bpy.ops.object.select_all(action='DESELECT')
    for obj in copies:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = copies[0]
    if len(copies) > 1:
        bpy.ops.object.join()

    obj = bpy.context.object
    obj.name = obj.data.name = name
    obj.location = pivot
    obj.data.materials.clear()
    obj.data.materials.append(atlas)
    obj.data.calc_loop_triangles()
    count = len(obj.data.loop_triangles)
    assert 0 < count < 10_000, (name, count)

    component = {
        'name': name,
        'kind': kind,
        'pivot_blender_xyz': [round(float(value), 5) for value in pivot],
        'pivot_studio_xyz': studio_vector(pivot),
        'triangles': count,
    }
    if kind == 'roller':
        component['axle_studio_local_xyz'] = [0, 0, 1]
    manifest['components'].append(component)
    exported.append(obj)

bpy.ops.object.select_all(action='DESELECT')
for obj in exported:
    obj.select_set(True)
bpy.ops.export_scene.fbx(
    filepath=str(output / manifest['asset']),
    use_selection=True,
    object_types={'MESH'},
    axis_forward='-Z',
    axis_up='Y',
    global_scale=1.0,
    apply_unit_scale=True,
    apply_scale_options='FBX_SCALE_UNITS',
    use_mesh_modifiers=False,
    use_triangles=True,
    mesh_smooth_type='OFF',
    add_leaf_bones=False,
    bake_anim=False,
    path_mode='COPY',
    embed_textures=True,
)
(output / 'CF04_assembly.json').write_text(json.dumps(manifest, indent=2) + '\n')
print(f"Exported {len(exported)} meshes to {output / manifest['asset']}")

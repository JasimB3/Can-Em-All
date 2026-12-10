"""Re-import the delivery FBX in a clean scene and write geometry checks."""
import argparse
import json
import math
from pathlib import Path
import sys

import bpy

parser = argparse.ArgumentParser()
parser.add_argument('--out', type=Path, default=Path(__file__).resolve().parents[1])
args = parser.parse_args(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [])
root = args.out.resolve()
fbx = root / 'exports' / 'CF04_Industrial_Conveyor.fbx'
assert fbx.exists() and fbx.stat().st_size > 0
assert fbx.read_bytes()[:20] == b'Kaydara FBX Binary  '

source = root / 'source_models' / 'CF04_Industrial_Conveyor.blend'
assert bpy.ops.wm.open_mainfile(filepath=str(source)) == {'FINISHED'}
asset = next(group for group in bpy.data.collections if group.name.startswith('CF-04'))
source_parts = len(asset.all_objects)
source_maps = [image for image in bpy.data.images if image.name.startswith('CF04_')]
assert source_parts > 100 and len(source_maps) == 4 and all(image.packed_file for image in source_maps)
assert len([item for item in bpy.context.scene.objects if item.type == 'CAMERA']) == 3

bpy.ops.wm.read_factory_settings(use_empty=True)
assert bpy.ops.import_scene.fbx(filepath=str(fbx), use_image_search=True) == {'FINISHED'}
items = sorted(bpy.context.scene.objects, key=lambda item: item.name)
expected = {'CF04_Frame', 'CF04_Supports', 'CF04_Rollers', 'CF04_Drive', 'CF04_Fasteners', 'CF04_Belt'}
assert {item.name for item in items} == expected
rows, points = [], []
for item in items:
    assert item.type == 'MESH', item.name
    mesh = item.data
    mesh.calc_loop_triangles()
    assert 0 < len(mesh.loop_triangles) < 10000, item.name
    assert all(len(face.vertices) == 3 for face in mesh.polygons), item.name
    assert len(mesh.uv_layers) == 1 and len(mesh.materials) == 1, item.name
    assert all(math.isfinite(value) for v in mesh.vertices for value in v.co), item.name
    assert all(-0.00001 <= value <= 1.00001 for uv in mesh.uv_layers[0].uv for value in uv.vector), item.name
    assert all(triangle.area > 1e-10 for triangle in mesh.loop_triangles), item.name
    assert item.matrix_world.translation.length < 0.0001, item.name
    points.extend(tuple(item.matrix_world @ vertex.co) for vertex in mesh.vertices)
    rows.append({'mesh': item.name, 'triangles': len(mesh.loop_triangles), 'vertices': len(mesh.vertices)})

lower = [round(min(point[i] for point in points), 5) for i in range(3)]
upper = [round(max(point[i] for point in points), 5) for i in range(3)]
dimensions = [round(b - a, 5) for a, b in zip(lower, upper)]
assert 7 <= dimensions[0] <= 7.4 and 3 <= dimensions[1] <= 3.5 and 1.8 <= dimensions[2] <= 2.1
assert abs(lower[2]) < 0.001
assert any(image.name.startswith('CF04_BaseColor') and image.size[0] == 1024 for image in bpy.data.images)
for name in ('BaseColor', 'Normal', 'Roughness', 'Metalness'):
    path = root / 'exports' / 'textures' / f'CF04_{name}.png'
    image = bpy.data.images.load(str(path), check_existing=True)
    assert tuple(image.size) == (1024, 1024)
report = {
    'status': 'passed', 'verified_with': f'Blender {bpy.app.version_string}',
    'source': {'editable_parts': source_parts, 'packed_maps': len(source_maps), 'cameras': 3},
    'fbx': fbx.name, 'mesh_count': len(items), 'triangles': sum(row['triangles'] for row in rows),
    'dimensions_in_blender_units_XYZ': dimensions, 'mesh_breakdown': rows,
    'checks': ['fresh FBX import', 'all triangles with nonzero area', 'finite vertices',
               'one UV set and atlas slot per mesh', 'shared floor pivot', 'embedded base color and separate PBR maps'],
}
out = root / 'exports' / 'verification.json'
out.write_text(json.dumps(report, indent=2) + '\n')
print(out.read_text())

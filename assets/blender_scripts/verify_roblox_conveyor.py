"""Verify the integration FBX, world size, and each independent moving pivot."""

import argparse
import hashlib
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
output = assets / 'exports'
manifest = json.loads((output / 'CF04_assembly.json').read_text())
fbx = output / manifest['asset']
assert fbx.read_bytes().startswith(b'Kaydara FBX Binary')

bpy.ops.wm.read_factory_settings(use_empty=True)
assert bpy.ops.import_scene.fbx(filepath=str(fbx), use_image_search=True) == {'FINISHED'}
items = {item.name: item for item in bpy.context.scene.objects}
expected = {component['name'] for component in manifest['components']}
assert set(items) == expected and len(items) == 16
counts = {'stationary': 0, 'belt': 0, 'roller': 0}
rows, points = [], []
for component in manifest['components']:
    name, kind = component['name'], component['kind']
    item = items[name]
    assert item.type == 'MESH', name
    mesh = item.data
    mesh.calc_loop_triangles()
    triangles = len(mesh.loop_triangles)
    assert 0 < triangles == component['triangles'] < 10_000, name
    assert all(len(face.vertices) == 3 for face in mesh.polygons), name
    assert all(triangle.area > 1e-10 for triangle in mesh.loop_triangles), name
    assert len(mesh.uv_layers) == 1 and len(mesh.materials) == 1, name
    assert all(-.00001 <= value <= 1.00001 for uv in mesh.uv_layers[0].uv for value in uv.vector), name
    pivot = Vector(component['pivot_blender_xyz'])
    assert (item.matrix_world.translation - pivot).length < .0002, (name, item.matrix_world.translation)
    # All imported pieces have the same orientation. Verify the anatomical
    # roller axle runs along local Blender Y and passes through its origin.
    basis = item.matrix_world.to_3x3()
    axes = [(basis @ Vector(v)).normalized() for v in ((1, 0, 0), (0, 1, 0), (0, 0, 1))]
    assert all((axis - Vector(v)).length < .0002 for axis, v in zip(axes, ((1, 0, 0), (0, 1, 0), (0, 0, 1)))), name
    world = [item.matrix_world @ vertex.co for vertex in mesh.vertices]
    assert all(math.isfinite(value) for point in world for value in point), name
    if kind == 'roller':
        offsets = [point - pivot for point in world]
        axle_span = max(point.y for point in offsets) - min(point.y for point in offsets)
        center = [(min(point[i] for point in offsets) + max(point[i] for point in offsets)) / 2 for i in (0, 2)]
        assert axle_span > 1 and max(abs(value) for value in center) < .007, name
    if kind == 'belt':
        assert math.isclose(max(point.z for point in world), manifest['belt_deck']['height_above_floor'], abs_tol=.0003)
        length = max(v.x for v in world) - min(v.x for v in world)
        width = max(v.y for v in world) - min(v.y for v in world)
        assert math.isclose(length, manifest['belt_deck']['length'], abs_tol=.0003)
        assert math.isclose(width, manifest['belt_deck']['width'], abs_tol=.0003)
    counts[kind] += 1
    points.extend(world)
    rows.append({'name': name, 'triangles': triangles, 'pivot_verified': True})

assert counts == {'stationary': 2, 'belt': 1, 'roller': 13}
minimum = [min(point[i] for point in points) for i in range(3)]
maximum = [max(point[i] for point in points) for i in range(3)]
bounds = [round(maximum[i] - minimum[i], 5) for i in range(3)]
assert abs(minimum[2]) < .001 and all(abs(a - b) < .001 for a, b in zip(bounds, (7.168, 3.332, 1.9725)))
assert any(image.name.startswith('CF04_BaseColor') and tuple(image.size) == (1024, 1024)
           for image in bpy.data.images), 'Embedded color atlas missing'
textures = []
for suffix in ('BaseColor', 'Normal', 'Roughness', 'Metalness'):
    path = output / 'textures' / f'CF04_{suffix}.png'
    image = bpy.data.images.load(str(path), check_existing=True)
    dimensions = tuple(image.size)
    assert dimensions == (1024, 1024), path
    textures.append({'file': path.name, 'size_px': dimensions, 'bytes': path.stat().st_size})

report = {
    'status': 'passed',
    'test': 'fresh Blender FBX re-import; geometry, axes, physical size, pivots, and textures',
    'verified_with': f'Blender {bpy.app.version_string}',
    'fbx_bytes': fbx.stat().st_size,
    'fbx_sha256': hashlib.sha256(fbx.read_bytes()).hexdigest(),
    'fbx_and_textures_bytes': fbx.stat().st_size + sum(texture['bytes'] for texture in textures),
    'dimensions_blender_meters_xyz': bounds,
    'mesh_count': len(items),
    'components_by_role': counts,
    'triangles': sum(row['triangles'] for row in rows),
    'largest_mesh_triangles': max(row['triangles'] for row in rows),
    'textures': textures,
    'meshes': rows,
}
path = output / 'verification.json'
path.write_text(json.dumps(report, indent=2) + '\n')
print(path.read_text())

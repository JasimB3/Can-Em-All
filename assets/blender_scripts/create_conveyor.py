"""Build, export, and render the CF-04 conveyor with Blender 4.3+."""
import argparse
import math
from pathlib import Path
import struct
import sys
import zlib

import bpy
import numpy as np
from mathutils import Vector

parser = argparse.ArgumentParser()
parser.add_argument('--out', type=Path, default=Path(__file__).resolve().parents[1])
parser.add_argument('--samples', type=int, default=56)
parser.add_argument('--denoise', action='store_true', help='Enable OpenImageDenoise on Blender builds that include it')
parser.add_argument('--threads', type=int, default=3)
parser.add_argument('--no-render', action='store_true')
args = parser.parse_args(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [])
root = args.out.resolve()
source, exports, previews = (root / name for name in ('source_models', 'exports', 'rendered_previews'))
textures = exports / 'textures'
for path in (source, textures, previews):
    path.mkdir(parents=True, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
scene.unit_settings.length_unit = 'METERS'
scene.render.fps = 24

TILE, GRID, PAD = 256, 4, 6
SURFACES = {
    # Color in sRGB, metalness, roughness, grain style
    'teal': ((29, 83, 88), 0.14, 0.39, 'paint'),
    'teal_light': ((49, 115, 120), 0.15, 0.38, 'paint'),
    'steel': ((160, 175, 181), 0.83, 0.29, 'brushed'),
    'blackened': ((55, 65, 71), 0.68, 0.42, 'brushed'),
    'amber': ((226, 146, 43), 0.08, 0.37, 'paint'),
    'rubber': ((42, 47, 51), 0.0, 0.80, 'tread'),
    'rubber_edge': ((37, 39, 42), 0.0, 0.72, 'paint'),
    'motor_blue': ((50, 109, 139), 0.24, 0.42, 'paint'),
    'cable': ((29, 34, 36), 0.0, 0.68, 'paint'),
    'hazard': ((239, 170, 51), 0.04, 0.49, 'hazard'),
    'serial': ((15, 40, 48), 0.16, 0.46, 'serial'),
    'motor_tag': ((177, 188, 188), 0.22, 0.44, 'motor_tag'),
    'zinc': ((180, 167, 140), 0.74, 0.38, 'brushed'),
    'shadow': ((24, 31, 34), 0.15, 0.75, 'paint'),
}
INDICES = {name: i for i, name in enumerate(SURFACES)}
GLYPHS = {
    'A': ('01110','10001','10001','11111','10001','10001','10001'),
    'C': ('01111','10000','10000','10000','10000','10000','01111'),
    'F': ('11111','10000','10000','11110','10000','10000','10000'),
    'I': ('111','010','010','010','010','010','111'),
    'M': ('10001','11011','10101','10101','10001','10001','10001'),
    'N': ('10001','11001','10101','10011','10001','10001','10001'),
    'O': ('01110','10001','10001','10001','10001','10001','01110'),
    'R': ('11110','10001','10001','11110','10100','10010','10001'),
    'T': ('11111','00100','00100','00100','00100','00100','00100'),
    'V': ('10001','10001','10001','10001','10001','01010','00100'),
    '0': ('01110','10001','10011','10101','11001','10001','01110'),
    '4': ('00010','00110','01010','10010','11111','00010','00010'),
    '8': ('01110','10001','10001','01110','10001','10001','01110'),
    '-': ('000','000','000','111','000','000','000'),
    '/': ('00001','00001','00010','00100','01000','10000','10000'),
    ' ': ('000',) * 7,
}


def stamp(image, value, x, y, sx, sy, color):
    for letter in value:
        glyph = GLYPHS[letter]
        for row, bits in enumerate(glyph):
            for col, bit in enumerate(bits):
                if bit == '1':
                    image[y + row * sy:y + (row + 1) * sy, x + col * sx:x + (col + 1) * sx] = color
        x += (len(glyph[0]) + 1) * sx


def png_write(path, data):
    height, width, channels = data.shape

    def chunk(tag, payload):
        return struct.pack('!I', len(payload)) + tag + payload + struct.pack('!I', zlib.crc32(tag + payload) & 0xffffffff)

    rows = b''.join(b'\0' + row.tobytes() for row in data)
    header = struct.pack('!2I5B', width, height, 8, {3: 2, 4: 6}[channels], 0, 0, 0)
    path.write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', header)
                     + chunk(b'IDAT', zlib.compress(rows, 7)) + chunk(b'IEND', b''))


def build_atlas():
    maps = {key: np.zeros((GRID * TILE, GRID * TILE, 3), dtype=np.uint8)
            for key in ('BaseColor', 'Roughness', 'Metalness', 'Normal')}
    maps['Normal'][:] = (128, 128, 255)
    y, x = np.mgrid[0:TILE, 0:TILE].astype(float)
    random = np.random.default_rng(404)
    for key, (base, metal, rough, style) in SURFACES.items():
        grain = random.normal(0, 1, (TILE, TILE))
        slow = np.sin(x * 0.097) * np.cos(y * 0.104)
        if style == 'brushed':
            scratches = random.normal(0, 1, (TILE, 1)) * 2.2
            variation = grain * 1.55 + scratches + slow * 2.5
            height = scratches * 0.34 + grain * 0.12
        elif style == 'tread':
            groove = (np.mod(x + np.abs(y - TILE / 2) * 0.35, 14) <= 2.2)
            variation = grain * 2.0 - groove * 10 + slow * 2
            height = -groove.astype(float) * 4.6 + grain * 0.25
        else:
            variation = grain * 1.5 + slow * 2.35
            height = grain * 0.29 + slow * 0.16

        color = np.array(base, dtype=float)[None, None, :] + variation[:, :, None]
        if style == 'hazard':
            stripe = np.mod(x + y * 0.56, 76) > 42
            color[stripe] = np.array((33, 37, 41)) + grain[stripe, None] * 2
            color[:19] *= 0.83
            color[-19:] *= 0.83
        elif style == 'serial':
            color[12:-12, 12:15] = (116, 184, 185)
            stamp(color, 'CF-04', 30, 54, 6, 16, (221, 234, 231))
            stamp(color, 'CONV / 04', 30, 181, 4, 6, (130, 176, 179))
            color[20:25, 30:221] = (66, 126, 132)
        elif style == 'motor_tag':
            stamp(color, 'MTR-08', 30, 51, 5, 15, (24, 47, 55))
            color[186:195, 30:208] = (84, 110, 118)
            color[213:219, 30:168] = (96, 118, 124)

        dy, dx = np.gradient(height)
        normal = np.stack((-dx * 0.10, dy * 0.10, np.ones_like(dx)), axis=-1)
        normal /= np.linalg.norm(normal, axis=-1, keepdims=True)
        idx = INDICES[key]
        top = (GRID - 1 - idx // GRID) * TILE
        left = (idx % GRID) * TILE
        target = np.s_[top:top + TILE, left:left + TILE]
        maps['BaseColor'][target] = np.clip(color, 0, 255).astype(np.uint8)
        maps['Roughness'][target] = np.clip((rough + variation[..., None] * 0.0025) * 255, 0, 255).astype(np.uint8)
        maps['Metalness'][target] = round(metal * 255)
        maps['Normal'][target] = (normal * 127.5 + 127.5).astype(np.uint8)
    for key, pixels in maps.items():
        png_write(textures / f'CF04_{key}.png', pixels)


def atlas_material():
    material = bpy.data.materials.new('CF04 • Atlas (PBR)')
    material.use_nodes = True
    nodes = material.node_tree.nodes
    links = material.node_tree.links
    shader = nodes.get('Principled BSDF')
    shader.location = (210, 80)
    for i, (name, socket) in enumerate((('BaseColor', 'Base Color'), ('Roughness', 'Roughness'), ('Metalness', 'Metallic'), ('Normal', 'Normal'))):
        node = nodes.new('ShaderNodeTexImage')
        node.name, node.label = name, name
        node.location = (-480, 260 - 235 * i)
        image = bpy.data.images.load(str(textures / f'CF04_{name}.png'), check_existing=True)
        image.colorspace_settings.name = 'sRGB' if name == 'BaseColor' else 'Non-Color'
        image.pack()
        node.image = image
        if name == 'Normal':
            normal = nodes.new('ShaderNodeNormalMap')
            normal.location = (-105, -192)
            normal.inputs['Strength'].default_value = 0.72
            links.new(node.outputs['Color'], normal.inputs['Color'])
            links.new(normal.outputs['Normal'], shader.inputs[socket])
        else:
            links.new(node.outputs['Color'], shader.inputs[socket])
    return material


def collection(name, parent):
    group = bpy.data.collections.new(name)
    parent.children.link(group)
    return group


build_atlas()
material = atlas_material()
asset = collection('CF-04 | Industrial Conveyor', scene.collection)
groups = {name: collection(name, asset) for name in ('Frame', 'Supports', 'Rollers', 'Drive', 'Fasteners', 'Belt')}
studio = collection('Preview Studio | excluded from export', scene.collection)


def move_to(obj, target):
    for current in list(obj.users_collection):
        current.objects.unlink(obj)
    target.objects.link(obj)


def tile_uv(uv, key):
    idx = INDICES[key]
    factor = (TILE - 2 * PAD) / (TILE * GRID)
    base_x = (idx % GRID * TILE + PAD) / (TILE * GRID)
    base_y = (idx // GRID * TILE + PAD) / (TILE * GRID)
    return base_x + max(0, min(1, uv[0])) * factor, base_y + max(0, min(1, uv[1])) * factor


def surface(obj, name, key, group, bevel=0, segments=1, box_uv=False):
    obj.name = name
    move_to(obj, groups[group])
    mesh = obj.data
    mesh.materials.append(material)
    uv = mesh.uv_layers.active or mesh.uv_layers.new(name='Atlas UV')
    uv.name = 'Atlas UV'
    if box_uv:
        dims = [max(abs(vert.co[axis]) for vert in mesh.vertices) for axis in range(3)]
        for face in mesh.polygons:
            axis = max(range(3), key=lambda k: abs(face.normal[k]))
            for loop in face.loop_indices:
                v = mesh.vertices[mesh.loops[loop].vertex_index].co
                if axis == 0:
                    u, vv = 0.5 + (1 if face.normal.x > 0 else -1) * v.y / (2 * dims[1]), 0.5 + v.z / (2 * dims[2])
                elif axis == 1:
                    u, vv = 0.5 + (1 if face.normal.y < 0 else -1) * v.x / (2 * dims[0]), 0.5 + v.z / (2 * dims[2])
                else:
                    u, vv = 0.5 + v.x / (2 * dims[0]), 0.5 + v.y / (2 * dims[1])
                uv.data[loop].uv = tile_uv((u, vv), key)
    else:
        for uv_loop in uv.data:
            uv_loop.uv = tile_uv(uv_loop.uv, key)

    if bevel > 0:
        mod = obj.modifiers.new('Manufactured edges', 'BEVEL')
        mod.width, mod.segments, mod.limit_method = bevel, segments, 'ANGLE'
        mod.harden_normals = True
        norm = obj.modifiers.new('Weighted normals', 'WEIGHTED_NORMAL')
        norm.keep_sharp = True
    return obj


def box(name, location, dims, key, group='Frame', bevel=0.025, segments=1, rotation=None):
    bpy.ops.mesh.primitive_cube_add(size=2, location=location)
    obj = bpy.context.object
    obj.dimensions = dims
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if rotation:
        obj.rotation_euler = rotation
    return surface(obj, name, key, group, bevel, segments, box_uv=True)


def cyl(name, location, radius, length, key, group='Rollers', vertices=16, axis='Y', bevel=0.009):
    rotations = {'X': (0, math.pi / 2, 0), 'Y': (math.pi / 2, 0, 0), 'Z': (0, 0, 0)}
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=length,
                                        location=location, rotation=rotations[axis])
    obj = bpy.context.object
    for face in obj.data.polygons:
        if len(face.vertices) == 4:
            face.use_smooth = True
    return surface(obj, name, key, group, bevel)


def bolt(name, xyz, axis='Y', radius=0.042):
    cyl(name, xyz, radius, 0.043, 'zinc', 'Fasteners', vertices=6, axis=axis, bevel=0.004)


def beam(name, a, b, thickness, key, group='Supports'):
    start, end = Vector(a), Vector(b)
    direction = end - start
    member = box(name, (start + end) / 2, (thickness, thickness, direction.length), key,
                 group, bevel=0.014)
    member.rotation_euler = direction.to_track_quat('Z', 'Y').to_euler()
    return member


# Frame and roller supports
for side in (-1, 1):
    y = side * 0.91
    box('Formed main side channel', (0, y, 1.46), (7.14, .15, .27), 'teal', segments=2)
    box('Rolled top flange', (0, y, 1.606), (6.96, .18, .043), 'teal_light', bevel=.013)
    box('Lower reinforcing channel', (0, y * .97, 1.24), (5.75, .115, .11), 'blackened', bevel=.012)
    for x in (-2.85, -1.36, 0, 1.36, 2.85):
        box('Web stiffener', (x, side * .929, 1.45), (.109, .128, .255), 'teal_light', bevel=.012)
        bolt('Side channel fastener', (x + .16, side * 1.001, 1.49))
    for x in (-3.29, 3.29):
        box('Roller end guard', (x, side * .96, 1.57), (.55, .14, .54), 'amber', bevel=.043, segments=2)
        box('End guard hazard inlay', (x, side * 1.036, 1.69), (.33, .014, .12), 'hazard', bevel=.002)
        for dx in (-.19, .19):
            bolt('End guard bolt', (x + dx, side * 1.052, 1.43), radius=.032)
    box('Factory identification plate', (.12, side * .993, 1.48), (.82, .018, .175), 'serial', bevel=.006)
    for x in (-.32, .56):
        bolt('Identification plate rivet', (x, side * 1.008, 1.48), radius=.022)
    box('Side belt guide strip', (0, side * .755, 1.835), (5.86, .032, .046), 'blackened', bevel=.009)

for x in (-2.55, -1.25, 0, 1.25, 2.55):
    box('Under-belt transverse crossmember', (x, 0, 1.26), (.16, 1.67, .105), 'teal', bevel=.016)

# Legs and feet
for x in (-2.40, 2.40):
    for side in (-1, 1):
        y = side * .73
        box('Square upright column', (x, y, .74), (.21, .23, 1.17), 'teal', 'Supports', segments=2)
        box('Telescoping lower insert', (x, y, .24), (.155, .17, .38), 'steel', 'Supports', bevel=.012)
        box('Foot anchor plate', (x, y, .064), (.48, .425, .128), 'blackened', 'Supports', bevel=.021, segments=2)
        box('Rubber isolation pad', (x, y, .018), (.44, .382, .036), 'rubber_edge', 'Supports', bevel=.012)
        box('Upright mounting flange', (x, y, 1.225), (.38, .29, .075), 'teal_light', 'Supports', bevel=.016)
        bolt('Upright height adjustment', (x, y + side * .127, .36), radius=.055)
        for dx, dy in ((-.152, -.122), (-.152, .122), (.152, -.122), (.152, .122)):
            bolt('Foot anchor nut', (x + dx, y + dy, .144), axis='Z', radius=.038)

    box('Transverse leg stretcher', (x, 0, .46), (.135, 1.41, .142), 'teal', 'Supports')
    for side in (-1, 1):
        beam('Knee brace', (x, side * .68, .82), (x, side * .29, 1.245), .081, 'blackened')
        inward = -1 if x > 0 else 1
        beam('Longitudinal knee brace', (x, side * .72, .63), (x + inward * .61, side * .72, 1.24), .095, 'teal')

end_x, axle_z = 3.31, 1.58
for x in (-end_x, end_x):
    cyl('Turnaround drum', (x, 0, axle_z), .24, 1.66, 'steel', vertices=28, bevel=.015)
    cyl('Drive shaft', (x, 0, axle_z), .079, 2.19, 'steel', vertices=16)
    for side in (-1, 1):
        cyl('Steel drum end ring', (x, side * .811, axle_z), .208, .065, 'steel', vertices=20)
        cyl('Pillow block bearing', (x, side * 1.04, axle_z), .126, .081, 'blackened', vertices=16)
        cyl('Axle retaining cap', (x, side * 1.09, axle_z), .064, .035, 'steel', vertices=12)
for x in (-2.67, -1.78, -.89, 0, .89, 1.78, 2.67):
    cyl('Load idler', (x, 0, 1.714), .107, 1.56, 'steel', vertices=14)
    cyl('Load idler axle', (x, 0, 1.714), .040, 1.78, 'blackened', vertices=10, bevel=.004)
for x in (-2.1, -.70, .70, 2.1):
    cyl('Return roller', (x, 0, 1.253), .079, 1.55, 'steel', vertices=14)
    cyl('Return roller shaft', (x, 0, 1.253), .04, 1.73, 'blackened', vertices=10, bevel=.004)
    for side in (-1, 1):
        box('Return roller bracket', (x, side * .796, 1.306), (.174, .091, .172), 'teal_light', 'Rollers', bevel=.011)
        bolt('Return bracket pin', (x, side * .859, 1.253), radius=.027)


def make_belt():
    half_width, arc_segments = .754, 22
    outer, inner = .274, .237
    points = [(end_x, -math.pi / 2 + i * math.pi / arc_segments) for i in range(arc_segments + 1)]
    points += [(-end_x, math.pi / 2 + i * math.pi / arc_segments) for i in range(arc_segments + 1)]
    vertices, faces, faces_uv, types = [], [], [], []
    for cx, angle in points:
        for side, r in ((-1, outer), (1, outer), (-1, inner), (1, inner)):
            vertices.append((cx + r * math.cos(angle), side * half_width, axle_z + r * math.sin(angle)))

    # Subdivide the two long spans analytically through their UVs. The capsule
    # remains four quads per section and has no overlapping end components.
    centerline = [Vector((cx + (inner + outer) / 2 * math.cos(angle),
                          axle_z + (inner + outer) / 2 * math.sin(angle)))
                  for cx, angle in points]
    spans = [(centerline[(i + 1) % len(points)] - p).length for i, p in enumerate(centerline)]
    total = sum(spans)
    current = 0
    for i, span in enumerate(spans):
        j = (i + 1) % len(points)
        a, b = 4 * i, 4 * j
        uv0, uv1 = current / total, (current + span) / total
        current += span
        for corners, uv, role in [
            ((a, b, b + 1, a + 1), ((uv0, 0), (uv1, 0), (uv1, 1), (uv0, 1)), 'rubber'),
            ((a + 3, b + 3, b + 2, a + 2), ((uv0, 1), (uv1, 1), (uv1, 0), (uv0, 0)), 'rubber_edge'),
            ((a + 2, b + 2, b, a), ((uv0, .2), (uv1, .2), (uv1, .8), (uv0, .8)), 'rubber_edge'),
            ((a + 1, b + 1, b + 3, a + 3), ((uv0, .8), (uv1, .8), (uv1, .2), (uv0, .2)), 'rubber_edge'),
        ]:
            faces.append(corners)
            faces_uv.append(uv)
            types.append(role)
    mesh = bpy.data.meshes.new('Closed endless belt')
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new('Endless rubber belt', mesh)
    groups['Belt'].objects.link(obj)
    mesh.materials.append(material)
    layer = mesh.uv_layers.new(name='Atlas UV')
    for face, coords, role in zip(mesh.polygons, faces_uv, types):
        for loop, value in zip(face.loop_indices, coords):
            layer.data[loop].uv = tile_uv(value, role)
    # Recalculate outside normals on the watertight rubber volume.
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode='OBJECT')


make_belt()

# Motor, gearbox, cooling fins, and power conduit
motor_x, motor_z = 3.10, 1.50
box('Cast reduction gearbox', (3.28, -1.18, 1.55), (.53, .34, .55), 'motor_blue', 'Drive', bevel=.065, segments=2)
box('Gearbox mounting face', (3.28, -1.375, 1.55), (.46, .078, .47), 'blackened', 'Drive', bevel=.037)
for dx in (-.144, .144):
    for dz in (-.148, .148):
        bolt('Gearbox cover bolt', (3.28 + dx, -1.43, 1.55 + dz), radius=.036)
cyl('Motor mounting flange', (motor_x, -1.445, motor_z), .31, .13, 'zinc', 'Drive', vertices=20, bevel=.014)
cyl('Electric motor body', (motor_x, -1.76, motor_z), .225, .61, 'motor_blue', 'Drive', vertices=24, bevel=.019)
for i in range(13):
    a = math.tau * i / 13
    box('Axial heat sink fin', (motor_x + .23 * math.cos(a), -1.755, motor_z + .23 * math.sin(a)),
        (.094, .49, .041), 'motor_blue', 'Drive', bevel=.013, rotation=(0, -a, 0))
cyl('Fan cowl rim', (motor_x, -2.095, motor_z), .247, .155, 'blackened', 'Drive', vertices=24, bevel=.018)
cyl('Fan cover recessed field', (motor_x, -2.179, motor_z), .199, .022, 'shadow', 'Drive', vertices=24, bevel=.004)
for i in range(12):
    a = math.tau * i / 12
    box('Fan cover vent', (motor_x + .121 * math.cos(a), -2.197, motor_z + .121 * math.sin(a)),
        (.143, .017, .020), 'steel', 'Drive', bevel=.004, rotation=(0, -a, 0))
cyl('Fan cover hub', (motor_x, -2.211, motor_z), .063, .027, 'motor_blue', 'Drive', vertices=12)
box('Motor junction box', (motor_x, -1.76, 1.82), (.285, .305, .185), 'motor_blue', 'Drive', bevel=.025, segments=2)
box('Junction box lid', (motor_x, -1.76, 1.926), (.32, .331, .034), 'blackened', 'Drive', bevel=.011)
box('Motor data plaque', (motor_x, -1.927, 1.828), (.209, .014, .086), 'motor_tag', 'Drive', bevel=.003)
for dx in (-.112, .112):
    bolt('Junction lid screw', (motor_x + dx, -1.87, 1.951), axis='Z', radius=.019)
cyl('Cable gland', (2.945, -1.76, 1.84), .049, .072, 'zinc', 'Drive', vertices=12, axis='X')
curve = bpy.data.curves.new('Power conduit sweep', 'CURVE')
curve.dimensions, curve.resolution_u, curve.bevel_depth, curve.bevel_resolution = '3D', 8, .024, 2
curve.use_fill_caps = True
spline = curve.splines.new('BEZIER')
path = [(2.914, -1.76, 1.84), (2.72, -1.76, 1.76), (2.64, -1.74, 1.41),
        (2.49, -1.48, 1.23), (2.38, -1.135, 1.23)]
spline.bezier_points.add(len(path) - 1)
for point, position in zip(spline.bezier_points, path):
    point.co = position
    point.handle_left_type = point.handle_right_type = 'AUTO'
wire = bpy.data.objects.new('Motor power conduit', curve)
groups['Drive'].objects.link(wire)
bpy.ops.object.select_all(action='DESELECT')
wire.select_set(True)
bpy.context.view_layer.objects.active = wire
bpy.ops.object.convert(target='MESH')
surface(bpy.context.object, 'Motor power conduit', 'cable', 'Drive')

# Preview stage
floor = bpy.data.materials.new('Studio slate')
floor.diffuse_color = (.055, .068, .086, 1)
floor.use_nodes = True
shader = floor.node_tree.nodes.get('Principled BSDF')
shader.inputs['Base Color'].default_value = (.054, .068, .081, 1)
shader.inputs['Roughness'].default_value = .72
bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -.018))
ground = bpy.context.object
ground.name = 'Studio cyclorama'
ground.data.materials.append(floor)
move_to(ground, studio)

world = bpy.data.worlds.new('Slate studio environment')
scene.world = world
world.use_nodes = True
background = world.node_tree.nodes.get('Background')
background.inputs[0].default_value = (.26, .34, .48, 1)
background.inputs[1].default_value = .28


def light(name, xyz, power, size, color, target=(0, 0, .85)):
    data = bpy.data.lights.new(name, 'AREA')
    data.energy, data.color, data.shape, data.size = power, color, 'DISK', size
    obj = bpy.data.objects.new(name, data)
    studio.objects.link(obj)
    obj.location = xyz
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat('-Z', 'Y').to_euler()


light('Key • broad softbox', (0, -5.5, 8), 3750, 7.0, (1, .90, .78))
light('Cool edge • overhead strip', (-1.6, 5.2, 5.4), 4100, 5.2, (.67, .83, 1))
light('Warm rim • drive end', (7.2, 2.6, 4.5), 2400, 3.8, (1, .79, .53), (2.6, -.55, 1.15))
light('Front fill', (2, -8, 2.9), 900, 4.8, (.81, .91, 1))


def camera(name, xyz, target, lens):
    data = bpy.data.cameras.new(name)
    data.lens = lens
    obj = bpy.data.objects.new(name, data)
    studio.objects.link(obj)
    obj.location = xyz
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat('-Z', 'Y').to_euler()
    return obj


shots = [
    ('01_hero', camera('01 Hero • motor side', (7.4, -11.6, 6.4), (0, -.28, .87), 54)),
    ('02_belt_and_frame', camera('02 Belt • reverse elevation', (-6.8, 8.9, 7.7), (0, -.16, .90), 51)),
    ('03_drive_detail', camera('03 Drive • low detail', (6.0, -6.3, 2.85), (2.42, -.65, 1.16), 62)),
]
scene.camera = shots[0][1]
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = args.samples
scene.cycles.use_denoising = args.denoise
scene.cycles.adaptive_threshold = 0.025
scene.cycles.max_bounces = 5
scene.render.threads_mode, scene.render.threads = 'FIXED', args.threads
scene.render.resolution_x, scene.render.resolution_y = 1200, 800
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.view_settings.view_transform = 'AgX'
scene.view_settings.look = 'AgX - Medium High Contrast'
scene.view_settings.exposure = -.15
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == 'VIEW_3D':
            area.spaces.active.region_3d.view_perspective = 'CAMERA'
bpy.ops.object.select_all(action='DESELECT')
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(source / 'CF04_Industrial_Conveyor.blend'))

# Evaluate manufacturing bevels, then merge by functional assembly. All six
# meshes use one atlas and share the same floor-level origin for alignment.
export_set = collection('Temporary export meshes', scene.collection)
depsgraph = bpy.context.evaluated_depsgraph_get()
optimized = []
for group_name, group in groups.items():
    copies = []
    for original in group.objects:
        low_detail = group_name == 'Fasteners' or original.name.startswith(('Load idler', 'Return roller'))
        if low_detail:
            # Keep the hex silhouette and rubber clearance, but skip the tiny
            # bevel rings on hardware and mostly hidden under-belt rollers.
            mesh = original.data.copy()
        else:
            evaluated = original.evaluated_get(depsgraph)
            mesh = bpy.data.meshes.new_from_object(evaluated, preserve_all_data_layers=True, depsgraph=depsgraph)
        mesh.transform(original.matrix_world)
        copy = bpy.data.objects.new('Export component', mesh)
        export_set.objects.link(copy)
        copies.append(copy)
    bpy.ops.object.select_all(action='DESELECT')
    for copy in copies:
        copy.select_set(True)
    bpy.context.view_layer.objects.active = copies[0]
    if len(copies) > 1:
        bpy.ops.object.join()
    chunk = bpy.context.object
    chunk.name = f'CF04_{group_name}'
    chunk.data.name = chunk.name
    # Joining parts can preserve duplicate slots even when their shader is identical.
    chunk.data.materials.clear()
    chunk.data.materials.append(material)
    chunk.data.calc_loop_triangles()
    triangles = len(chunk.data.loop_triangles)
    print(f'EXPORT_MESH {chunk.name} triangles={triangles}', flush=True)
    assert 0 < triangles < 10000, chunk.name
    optimized.append(chunk)

bpy.ops.object.select_all(action='DESELECT')
for obj in optimized:
    obj.select_set(True)
bpy.ops.export_scene.fbx(
    filepath=str(exports / 'CF04_Industrial_Conveyor.fbx'), use_selection=True,
    object_types={'MESH'}, axis_forward='-Z', axis_up='Y', global_scale=1.0,
    apply_unit_scale=True, apply_scale_options='FBX_SCALE_UNITS', use_mesh_modifiers=False,
    use_triangles=True, mesh_smooth_type='OFF', add_leaf_bones=False, bake_anim=False,
    path_mode='COPY', embed_textures=True,
)
for obj in optimized:
    bpy.data.objects.remove(obj, do_unlink=True)
bpy.data.collections.remove(export_set)

if not args.no_render:
    for name, shot in shots:
        scene.camera = shot
        scene.render.filepath = str(previews / f'{name}.png')
        print(f'RENDER {name}', flush=True)
        bpy.ops.render.render(write_still=True)

print(f'COMPLETE {root}', flush=True)

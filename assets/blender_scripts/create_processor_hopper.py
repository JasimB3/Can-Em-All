import bpy, math, os
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
for folder in ('source_models', 'exports', 'rendered_previews'):
    os.makedirs(os.path.join(ROOT, folder), exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

def material(name, color, metallic=0.0, roughness=.45):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.metallic, m.roughness = metallic, roughness
    return m

orange = material('Orange Painted Industrial Steel', (.72, .18, .035), .72, .3)
teal = material('Teal Structural Steel', (.035, .24, .20), .85, .28)
dark = material('Drive Components', (.045, .055, .06), .9, .25)
metal = material('Machined Metal', (.32, .36, .38), .95, .2)
floor_mat = material('Factory Floor', (.035, .05, .06), .2, .7)

def cube(name, loc, scale, mat, bevel=.06, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rot)
    o = bpy.context.object; o.name = name; o.scale = tuple(v / 2 for v in scale)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(mat)
    if bevel:
        b = o.modifiers.new('Beveled edges', 'BEVEL'); b.width = bevel; b.segments = 2
    return o

def cylinder(name, loc, radius, depth, mat, rot=(math.pi / 2, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=radius, depth=depth, location=loc, rotation=rot)
    o = bpy.context.object; o.name = name; o.data.materials.append(mat)
    b = o.modifiers.new('Edge bevel', 'BEVEL'); b.width = .04; b.segments = 2
    return o

topx, topz, botx, botz = 7.0, 5.8, 3.0, 2.2
base_y, top_y = 4.1, 7.2
wall_h = top_y - base_y
sx = math.atan(((topx - botx) / 2) / wall_h)
sz = math.atan(((topz - botz) / 2) / wall_h)
cube('Hopper_Front', (0, 5.65, -2.0), (topx, wall_h, .18), orange, .06, (-sz, 0, 0))
cube('Hopper_Back', (0, 5.65, 2.0), (topx, wall_h, .18), orange, .06, (sz, 0, 0))
cube('Hopper_Left', (-2.5, 5.65, 0), (.18, wall_h, topz), orange, .06, (0, 0, sx))
cube('Hopper_Right', (2.5, 5.65, 0), (.18, wall_h, topz), orange, .06, (0, 0, -sx))
cube('Hopper_Rim_Front', (0, 7.28, -2.9), (7.3, .22, .25), teal, .04)
cube('Hopper_Rim_Back', (0, 7.28, 2.9), (7.3, .22, .25), teal, .04)
cube('Hopper_Rim_Left', (-3.55, 7.28, 0), (.25, .22, 5.8), teal, .04)
cube('Hopper_Rim_Right', (3.55, 7.28, 0), (.25, .22, 5.8), teal, .04)
cube('Hopper_Throat', (0, 4.0, 0), (3.1, .35, 2.3), orange, .06)
cube('Processing_Chamber', (0, 2.45, 0), (4.8, 2.2, 4.2), orange, .12)
cube('Chamber_Door', (0, 2.45, -2.15), (2.3, 1.25, .12), dark, .05)
for x in (-3.0, 3.0):
    for z in (-2.25, 2.25):
        cube('Support_Leg', (x, 2.05, z), (.34, 4.1, .34), teal, .05)
        cube('Mounting_Plate', (x, .12, z), (.95, .18, .95), teal, .04)
        for dx in (-.25, .25):
            for dz in (-.25, .25): cylinder('Mount_Bolt', (x + dx, .25, z + dz), .08, .12, metal)
for z in (-2.35, 2.35):
    cube('Diagonal_Brace', (-1.5, 2.2, z), (3.8, .22, .22), teal, .03, (0, 0, math.radians(28)))
    cube('Diagonal_Brace', (1.5, 2.2, z), (3.8, .22, .22), teal, .03, (0, 0, math.radians(-28)))
for x in (-1.35, 0, 1.35):
    cylinder('Processing_Roller', (x, 3.45, 0), .34, 3.4, metal, (0, math.pi / 2, 0))
    cylinder('Roller_Housing', (x, 3.45, -1.8), .48, .22, dark, (0, math.pi / 2, 0))
cylinder('Drive_Motor', (2.75, 1.25, -1.6), .62, 1.45, dark, (0, math.pi / 2, 0))
cube('Motor_Mount', (2.75, .75, -1.6), (1.7, .22, 1.3), teal, .05)
cube('Output_Chute', (3.0, 1.25, 0), (2.3, .3, 2.3), teal, .06)
cube('PreviewFloor', (0, -.12, 0), (14, .2, 12), floor_mat, .02)

scene = bpy.context.scene
scene.render.engine = 'BLENDER_WORKBENCH'
scene.render.resolution_x, scene.render.resolution_y, scene.render.resolution_percentage = 900, 700, 100
for i, loc in enumerate(((12, 9, 14), (-13, 7, 10), (9, 11, -15)), 1):
    bpy.ops.object.camera_add(location=loc)
    cam = bpy.context.object
    cam.name = 'PreviewCamera_%02d' % i
    cam.rotation_euler = (Vector((0, 3.2, 0)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    scene.camera = cam
    scene.render.filepath = os.path.join(ROOT, 'rendered_previews', 'processor_hopper_%02d.png' % i)
    bpy.ops.render.render(write_still=True)
bpy.ops.object.select_all(action='SELECT')
bpy.data.objects.get('PreviewFloor').select_set(False)
bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, 'source_models', 'CF05_Industrial_Processor_Hopper.blend'))
bpy.ops.export_scene.fbx(filepath=os.path.join(ROOT, 'exports', 'CF05_Industrial_Processor_Hopper_Roblox.fbx'), use_selection=True, apply_scale_options='FBX_SCALE_ALL', axis_forward='-Z', axis_up='Y', object_types={'MESH'})
print('Created CF05 processor hopper asset')

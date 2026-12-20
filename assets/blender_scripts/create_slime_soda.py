"""UV and label pass for the existing Kenney can. Keeps the original envelope."""
from pathlib import Path
import math

import bmesh
import bpy
import numpy as np
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
EXPORTS = ROOT / "exports"
PALETTES = {
    "Common": ("21603E", "69DC76"),
    "Fast": ("195789", "64CBFF"),
    "Heavy": ("502B77", "BD91FB"),
    "Rare": ("9A3068", "FF9BCE"),
    "Giant": ("9A3D23", "FFAA62"),
    "Golden": ("8D611D", "FFDB5A"),
}
W, H = 1024, 512


def rgb(hex_color):
    return [int(hex_color[i:i + 2], 16) / 255 for i in (0, 2, 4)] + [1]


def image(name, pixels, data=False):
    result = bpy.data.images.new(name, W, H, alpha=False)
    if data:
        result.colorspace_settings.name = "Non-Color"
    result.pixels.foreach_set(np.ascontiguousarray(pixels, dtype=np.float32).ravel())
    result.filepath_raw = str(EXPORTS / "textures" / f"{name}.png")
    result.file_format = "PNG"
    result.save()
    return result


def label(name, background, slime):
    u, v = np.meshgrid((np.arange(W) + 0.5) / W, (np.arange(H) + 0.5) / H)
    # Exactly four repeat cells; each is centered on a separate 90-degree quadrant.
    x = (u * 4) % 1 - 0.5
    y = (v - 0.20) / 0.76
    pixels = np.empty((H, W, 4), dtype=np.float32)
    pixels[:] = rgb(background)
    line = (abs(y - 0.045) < 0.012) | (abs(y - 0.955) < 0.012)
    pixels[line] = rgb(slime)
    halo = (x / 0.39) ** 2 + ((y - 0.50) / 0.37) ** 2 < 1
    pixels[halo] = np.array(rgb(background)) * 0.74 + np.array(rgb(slime)) * 0.26
    # Rounded, broad based silhouette with large black eyes, as on the game mesh.
    height = {"Fast": 0.34, "Heavy": 0.25, "Giant": 0.34}.get(name, 0.29)
    width = {"Fast": 0.24, "Heavy": 0.34, "Giant": 0.33}.get(name, 0.29)
    body = (abs(x) / width) ** 2.65 + (abs(y - 0.46) / height) ** 2.1 < 1
    body &= y >= 0.25 + 0.32 * x * x
    pixels[body] = rgb(slime)
    pixels[body & (y < 0.31)] = np.array(rgb(slime)) * 0.77 + np.array(rgb(background)) * 0.23
    highlight = ((x + 0.12) / 0.092) ** 2 + ((y - 0.62) / 0.034) ** 2 < 1
    pixels[highlight & body] = np.array(rgb(slime)) * 0.60 + np.array(rgb("FFFFFF")) * 0.40
    for eye in (-0.107, 0.107):
        eye_shape = ((x - eye) / 0.053) ** 2 + ((y - 0.49) / 0.078) ** 2 < 1
        glint = ((x - eye + 0.016) / 0.016) ** 2 + ((y - 0.518) / 0.018) ** 2 < 1
        pixels[eye_shape] = rgb("15252D")
        pixels[glint] = rgb("FFF9EA")
    smile = (abs(x) < 0.034) & (abs(y - (0.395 + 8 * x*x)) < 0.009)
    pixels[smile] = rgb("26363D")
    for sx, sy in ((-0.36, 0.69), (0.34, 0.73), (0.37, 0.33)):
        sparkle = abs(x - sx) + 0.72 * abs(y - sy) < (0.053 if name == "Golden" else 0.032)
        pixels[sparkle] = rgb("FFF1C9")
    for index, metal in enumerate(("CAD4DA", "8D9AA3", "DEE6E8", "81909B")):
        pixels[(v < 0.18) & (u >= index / 4) & (u < (index + 1) / 4)] = rgb(metal)
    return image(f"SlimeSoda{name}_Label", pixels)


def pull_tab(mesh):
    bm = bmesh.new()
    bm.from_mesh(mesh)
    segments = 20
    rings = []
    for x_radius, y_radius, z in ((0.138, 0.235, 0.469), (0.138, 0.235, 0.498),
                                   (0.072, 0.135, 0.469), (0.072, 0.135, 0.498)):
        rings.append([bm.verts.new((x_radius * math.cos(i * math.tau / segments),
                                    -0.035 + y_radius * math.sin(i * math.tau / segments), z))
                      for i in range(segments)])
    outer_bottom, outer_top, inner_bottom, inner_top = rings
    for i in range(segments):
        j = (i + 1) % segments
        for vertices in ((outer_top[i], outer_top[j], inner_top[j], inner_top[i]),
                         (outer_bottom[i], inner_bottom[i], inner_bottom[j], outer_bottom[j]),
                         (outer_bottom[i], outer_bottom[j], outer_top[j], outer_top[i]),
                         (inner_bottom[j], inner_bottom[i], inner_top[i], inner_top[j])):
            bm.faces.new(vertices).material_index = 1
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()


def build(name, background, slime):
    bpy.ops.import_scene.fbx(filepath=str(EXPORTS / "SourcedCan.fbx"))
    can, = [obj for obj in bpy.context.selected_objects if obj.type == "MESH"]
    can.name = f"SlimeSoda{name}"
    mesh = can.data
    pull_tab(mesh)
    uv = mesh.uv_layers.active.data
    for polygon in mesh.polygons:
        tab = polygon.material_index == 1
        coords = [mesh.vertices[mesh.loops[i].vertex_index].co for i in polygon.loop_indices]
        if not tab and max(abs(p.z) for p in coords) < 0.40 and abs(polygon.normal.z) < 0.4:
            angles = [(math.atan2(p.y, p.x) / math.tau) % 1 for p in coords]
            if max(angles) - min(angles) > 0.5:
                angles = [angle + 1 if angle < 0.5 else angle for angle in angles]
            for loop, angle, point in zip(polygon.loop_indices, angles, coords):
                uv[loop].uv = (angle, 0.20 + 0.76 * (point.z / 0.7875 + 0.5))
        else:
            swatch = 2 if tab else 1 if abs(polygon.normal.z) < 0.75 else 0
            for corner, loop in enumerate(polygon.loop_indices):
                a = corner * math.tau / polygon.loop_total
                uv[loop].uv = ((swatch + 0.5) / 4 + 0.01 * math.cos(a), 0.09 + 0.01 * math.sin(a))
        polygon.material_index = 0
    mat = bpy.data.materials.new(can.name)
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    shader = nodes.get("Principled BSDF")
    metal = np.ones((H, W, 4), dtype=np.float32)
    metal[:, :, :3] = 0.03
    metal[:int(0.18 * H), :, :3] = 0.63
    roughness = np.ones((H, W, 4), dtype=np.float32)
    roughness[:, :, :3] = 0.68
    roughness[:int(0.18 * H), :, :3] = 0.38
    for texture, slot in ((label(name, background, slime), "Base Color"),
                          (image("SlimeSoda_Metalness", metal, True), "Metallic"),
                          (image("SlimeSoda_Roughness", roughness, True), "Roughness")):
        node = nodes.new("ShaderNodeTexImage")
        node.image = texture
        links.new(node.outputs["Color"], shader.inputs[slot])
    mesh.materials.clear()
    mesh.materials.append(mat)
    return can


def render(name, location, look_at, scale, width, height):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 32
    scene.cycles.use_denoising = False
    scene.world = bpy.data.worlds.new("SoftStudio")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.21, 0.25, 0.32, 1)
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = 0.8
    for point, energy in (((1, -4, 6), 650), ((-4, 2, 5), 470)):
        bpy.ops.object.light_add(type="AREA", location=point)
        light = bpy.context.object
        light.data.energy, light.data.size = energy, 5
        light.rotation_euler = (-light.location).to_track_quat("-Z", "Y").to_euler()
    bpy.ops.object.camera_add(location=location)
    camera = bpy.context.object
    camera.rotation_euler = (Vector(look_at) - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.type, camera.data.ortho_scale = "ORTHO", scale
    scene.camera = camera
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = width, height
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(ROOT / "rendered_previews" / f"{name}.png")
    bpy.ops.render.render(write_still=True)


for variant, colors in PALETTES.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    can = build(variant, *colors)
    bpy.ops.export_scene.fbx(filepath=str(EXPORTS / f"{can.name}.fbx"), use_selection=True,
                            object_types={"MESH"}, axis_forward="-Z", axis_up="Y",
                            path_mode="COPY", embed_textures=True)
    render(can.name, (4, 0.75, 2.45), (0, 0, 0), 1.85, 640, 640)

# The real conveyor geometry, with the six can bases seated at deck height.
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=str(EXPORTS / "CF04_Industrial_Conveyor_Roblox.fbx"))
belt = bpy.data.objects["Moving_Belt_Rubber"]
corners = [belt.matrix_world @ Vector(corner) for corner in belt.bound_box]
deck = max(point.z for point in corners)
deck_center = sum(corners, Vector()) / len(corners)
for i, variant in enumerate(PALETTES):
    bpy.ops.import_scene.fbx(filepath=str(EXPORTS / f"SlimeSoda{variant}.fbx"))
    can, = [obj for obj in bpy.context.selected_objects if obj.type == "MESH"]
    can.location = (deck_center.x + (i - 2.5) * 1.08, deck_center.y, deck + can.dimensions.z / 2)
    can.rotation_euler.z += i * math.radians(22.5)
target = (deck_center.x, deck_center.y, deck)
render("SlimeSodaConveyor", (1.8, -9, deck + 5), target, 8.0, 1400, 720)

"""Repaint the four existing FBXs without changing their mesh coordinates."""

from collections import defaultdict
import math
from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[1]
EXPORTS = ROOT / "exports"
TEXTURES = EXPORTS / "textures"
TOOLS = ("SourcedMachineGun", "SourcedRocketLauncher", "SourcedLaserCannon", "SourcedHandVacuum")
MATTE_METAL = (0.67, 0.32)
MATTE_PLASTIC = (0.76, 0.0)
RUBBER = (0.86, 0.0)
FINISHES = {
    "receiver": ("414D59", MATTE_METAL), "gunmetal": ("343E47", MATTE_METAL),
    "small": ("252B30", RUBBER), "launcher": ("748176", MATTE_METAL),
    "launcher_secondary": ("4D594F", MATTE_METAL), "silver": ("C5C9C6", MATTE_METAL),
    "yellow": ("FFC32B", MATTE_PLASTIC), "tip": ("E82C2C", MATTE_PLASTIC),
    "launcher_grip": ("292D30", RUBBER), "ice_housing": ("97B9D9", MATTE_PLASTIC),
    "blue_housing": ("7297BA", MATTE_PLASTIC), "framework": ("303030", MATTE_METAL),
    "energy": ("00D1E8", MATTE_PLASTIC), "ice_trim": ("B2D9FA", MATTE_PLASTIC),
    "vacuum": ("F18B24", MATTE_PLASTIC), "motor": ("293B43", MATTE_METAL),
    "storage": ("E4DFCE", MATTE_PLASTIC), "intake": ("48DCEB", MATTE_PLASTIC),
    "hose": ("22282C", RUBBER),
}


def finish(tool, slot, center):
    x, y, z = center
    if tool == "SourcedMachineGun":
        # The imported rifle has no separately modeled ammunition or container.
        return {4: "gunmetal", 5: "gunmetal" if abs(y) > 0.8 else "small",
                6: "receiver", 7: "gunmetal"}[slot]
    if tool == "SourcedRocketLauncher":
        return {8: "yellow" if y < -0.95 else "launcher_grip" if z < -0.2 else "launcher",
                9: "launcher_secondary" if y > 0.5 else "launcher_grip",
                10: "launcher_secondary", 11: "tip" if y < -1.0 else "silver"}[slot]
    if tool == "SourcedLaserCannon":
        return {12: "framework", 13: "ice_housing", 14: "energy" if abs(x) > 0.2
                else "ice_trim" if abs(x) > 0.04 else "blue_housing", 15: "framework"}[slot]
    return {16: "hose" if y < -0.1 else "vacuum",
            17: "motor", 18: "storage" if y < 0 else "hose" if y < 0.25 else "vacuum",
            19: "storage" if y < 0 else "intake" if y > 0.4 else "motor",
            20: "storage" if y < 0.13 else "vacuum" if y < 0.3 else "motor",
            21: "storage" if y < 0 else "intake"}[slot]


def groups_by_swatch(mesh):
    uv = mesh.uv_layers.active.data
    slots, adjacent = defaultdict(set), defaultdict(set)
    # FBX splits vertices at UV seams. Use coincident positions to recover material islands.
    vertices = [tuple(round(c, 5) for c in vertex.co) for vertex in mesh.vertices]
    for polygon in mesh.polygons:
        u, v = uv[polygon.loop_start].uv
        slot = int(u * 8) + 8 * int(v * 4)
        slots[slot].add(polygon.index)
        for vertex in polygon.vertices:
            adjacent[slot, vertices[vertex]].add(polygon.index)
    for slot, remaining in slots.items():
        while remaining:
            stack = [remaining.pop()]
            island = []
            while stack:
                polygon = mesh.polygons[stack.pop()]
                island.append(polygon)
                for vertex in polygon.vertices:
                    neighbors = adjacent[slot, vertices[vertex]] & remaining
                    remaining.difference_update(neighbors)
                    stack.extend(neighbors)
            yield slot, island


def make_map(label, samples, non_color=False):
    image = bpy.data.images.new(label, width=256, height=128, alpha=False)
    if non_color:
        image.colorspace_settings.name = "Non-Color"
    image.pixels = [channel for y in range(128) for x in range(256)
                    for channel in samples[min(len(samples) - 1, (y // 32) * 8 + x // 32)]]
    image.filepath_raw = str(TEXTURES / f"RecoloredTools_{label}.png")
    image.file_format = "PNG"
    image.save()
    return image


def gray(value):
    return (value, value, value, 1)


def material_for(mesh):
    names = list(FINISHES)
    shades = list(FINISHES.values())
    albedo = make_map("Color", [
        tuple(int(code[i:i + 2], 16) / 255 for i in (0, 2, 4)) + (1,) for code, _ in shades
    ])
    roughness = make_map("Roughness", [gray(values[0]) for _, values in shades], True)
    metalness = make_map("Metalness", [gray(values[1]) for _, values in shades], True)
    emission = make_map("Emissive", [gray(float(key == "energy")) for key in names], True)
    material = bpy.data.materials.new("RecoloredTools")
    material.use_nodes = True
    nodes, links = material.node_tree.nodes, material.node_tree.links
    shader = nodes.get("Principled BSDF")
    for image, socket in ((albedo, "Base Color"), (roughness, "Roughness"),
                          (metalness, "Metallic"), (emission, "Emission Strength")):
        texture = nodes.new("ShaderNodeTexImage")
        texture.image = image
        texture.interpolation = "Closest"
        if image == emission:
            scale = nodes.new("ShaderNodeMath")
            scale.operation = "MULTIPLY"
            scale.inputs[1].default_value = 0.25
            links.new(texture.outputs["Color"], scale.inputs[0])
            links.new(scale.outputs[0], shader.inputs[socket])
        else:
            links.new(texture.outputs["Color"], shader.inputs[socket])
    shader.inputs["Emission Color"].default_value = (0.0, 0.64, 0.8, 1.0)
    mesh.materials.clear()
    mesh.materials.append(material)
    return names


for tool in TOOLS:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(EXPORTS / f"{tool}Painted.fbx"))
    model, = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    mesh = model.data
    islands = list(groups_by_swatch(mesh))
    names = material_for(mesh)
    uv = mesh.uv_layers.active.data
    for slot, polygons in islands:
        center = sum((polygon.center for polygon in polygons), Vector()) / len(polygons)
        index = names.index(finish(tool, slot, center))
        u, v = (index % 8 + 0.5) / 8, (index // 8 + 0.5) / 4
        for polygon in polygons:
            polygon.material_index = 0
            for corner, loop in enumerate(polygon.loop_indices):
                angle = math.tau * corner / polygon.loop_total
                uv[loop].uv = (u + 0.01 * math.cos(angle), v + 0.01 * math.sin(angle))
    model.name = f"{tool}Recolor"
    bpy.ops.export_scene.fbx(filepath=str(EXPORTS / f"{model.name}.fbx"), use_selection=True,
                            object_types={"MESH"}, axis_forward="-Z", axis_up="Y",
                            path_mode="COPY", embed_textures=True)

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 64
    scene.cycles.use_denoising = False
    scene.world = bpy.data.worlds.new("PreviewWorld")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.32, 0.35, 0.41, 1)
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = 0.7
    for position, energy, size in (((3, 2, 4), 550, 4), ((-2, -2, 2), 380, 3)):
        bpy.ops.object.light_add(type="AREA", location=position)
        light = bpy.context.object
        light.data.energy, light.data.size = energy, size
        light.rotation_euler = (-light.location).to_track_quat("-Z", "Y").to_euler()
    bpy.ops.object.camera_add(location=(6, 2, 2))
    camera = bpy.context.object
    camera.rotation_euler = (-camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = max(model.dimensions) * 1.25
    scene.camera = camera
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = 800, 500
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(ROOT / "rendered_previews" / f"{model.name}.png")
    bpy.ops.render.render(write_still=True)

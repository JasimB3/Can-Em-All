"""Prepare the manifest's downloaded GLBs. Pass the input directory after --."""

import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector


ROOT = Path(__file__).resolve().parents[1]
ARGS = sys.argv[sys.argv.index("--") + 1:]
INPUT = Path(ARGS[0]).resolve()
# Blender Z is up. Blender +Y becomes Roblox -Z.
ASSETS = (
    ("metal-bat", "SourcedMetalBat", "Baseball Bat", Matrix.Identity(4), (0.26, 0.26, 2.8)),
    ("shotgun", "SourcedShotgun", "Shotgun_3", Matrix.Rotation(math.pi / 2, 4, "Z"), (0.36, 2.2, 0.68)),
    ("slime", "SourcedCreature", "Slime", Matrix.Identity(4), (2, 2, 2)),
    ("can", "SourcedCan", "can", Matrix.Identity(4), (1.05, 1.05, 1.05)),
    ("crystal", "SourcedResource", "crystal_4", Matrix.Identity(4), (0.9, 0.9, 0.65)),
    ("crate", "SourcedParcel", "Cube_Crate", Matrix.Identity(4), (0.76, 0.76, 0.6)),
    ("sci-fi-rifle", "SourcedMachineGun", "AR_6", Matrix.Rotation(math.pi / 2, 4, "Z"), (0.32, 2.4, 0.67)),
    ("rocket-launcher", "SourcedRocketLauncher", "RocketLauncher", Matrix.Rotation(math.pi / 2, 4, "Z"), (0.60, 2.5, 0.88)),
    ("lightning-gun", "SourcedLaserCannon", "Lightning Gun", Matrix.Identity(4), (0.55, 2.65, 0.85)),
    ("turret-cannon", "SourcedTurret", ("Turret_Cannon_Base", "Turret_Cannon_Top"), Matrix.Identity(4), (1.8, 1.8, 1.6)),
    ("vacuum", "SourcedHandVacuum", "group115819083", Matrix.Rotation(math.pi / 2, 4, "X"), (0.7, 1.4, 0.5)),
    ("robot-vacuum", "SourcedFieldVacuum", "ChamferCyl001", Matrix.Identity(4), (1.7, 1.7, 1.0)),
    ("transfer-belt", "SourcedTransportRail", "group1751849987", Matrix.Rotation(math.pi / 2, 4, "Z"), (1.0, 2, 0.2)),
    ("floor-tile", "SourcedFloorTile", "Floor_Modular", Matrix.Identity(4), (4, 4, 0.2)),
    ("barrier", "SourcedCover", "Concrete_Barrier_Cube", Matrix.Identity(4), (9, 2, 5)),
)

for filename, name, source_name, rotation, size in ASSETS:
    if len(ARGS) > 1 and filename not in ARGS[1:]:
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(INPUT / (filename + ".glb")))
    bpy.context.view_layer.update()
    if isinstance(source_name, tuple):
        vertices, faces = [], []
        for component in source_name:
            source = bpy.data.objects[component]
            base = len(vertices)
            vertices.extend(rotation @ source.matrix_world @ v.co for v in source.data.vertices)
            faces.extend([base + i for i in polygon.vertices] for polygon in source.data.polygons)
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(vertices, [], faces)
        mesh.update()
    else:
        source = bpy.data.objects[source_name]
        mesh = source.data.copy()
        mesh.transform(rotation @ source.matrix_world)
    for obj in list(bpy.context.scene.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if filename == "robot-vacuum":
        modifier = obj.modifiers.new("Robot vacuum triangle budget", "DECIMATE")
        modifier.ratio = 0.10
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.modifier_apply(modifier=modifier.name)
        mesh = obj.data
    low = Vector(min(v.co[i] for v in mesh.vertices) for i in range(3))
    high = Vector(max(v.co[i] for v in mesh.vertices) for i in range(3))
    center = (low + high) / 2
    for vertex in mesh.vertices:
        vertex.co = [(vertex.co[i] - center[i]) * size[i] / (high[i] - low[i]) for i in range(3)]
    palette = {
        "metal-bat": ((0.48, 0.56, 0.64, 1),),
        "shotgun": ((0.25, 0.31, 0.36, 1),),
        "slime": ((0.48, 0.86, 0.57, 1), (0.025, 0.03, 0.04, 1)),
        "can": ((0.64, 0.75, 0.81, 1),),
        "crystal": ((0.21, 0.70, 0.95, 1),),
        "crate": ((0.16, 0.52, 0.59, 1),),
    }.get(filename, ((0.25, 0.39, 0.44, 1),))
    slots = [1 if filename == "slime" and mesh.materials[p.material_index].name == "Eyes" else 0
             for p in mesh.polygons]
    mesh.materials.clear()
    for index, color in enumerate(palette):
        material = bpy.data.materials.new(f"{name}_{index}")
        material.diffuse_color = color
        material.use_nodes = True
        shader = material.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = color
        shader.inputs["Roughness"].default_value = 0.55
        mesh.materials.append(material)
    for polygon, index in zip(mesh.polygons, slots):
        polygon.material_index = index
    if filename == "slime":
        # Neutral atlas lets Roblox tint the body per variant while keeping the eyes dark.
        atlas = bpy.data.images.new("CreaturePalette", width=64, height=32)
        atlas.pixels = [c for _ in range(32) for x in range(64)
                        for c in ((1, 1, 1, 1) if x < 32 else (0.04, 0.04, 0.04, 1))]
        atlas.filepath_raw = str(ROOT / "exports/textures/CreaturePalette.png")
        atlas.file_format = "PNG"
        atlas.save()
        uv = mesh.uv_layers.active or mesh.uv_layers.new()
        for polygon, index in zip(mesh.polygons, slots):
            for loop in polygon.loop_indices:
                uv.data[loop].uv = (0.25 + 0.5 * index, 0.5)
        mesh.materials.clear()
        material = bpy.data.materials.new("CreaturePalette")
        material.diffuse_color = palette[0]
        material.use_nodes = True
        node = material.node_tree.nodes.new("ShaderNodeTexImage")
        node.image = atlas
        material.node_tree.links.new(node.outputs["Color"], material.node_tree.nodes.get("Principled BSDF").inputs["Base Color"])
        mesh.materials.append(material)
        for polygon in mesh.polygons:
            polygon.material_index = 0
    obj.select_set(True)
    mesh.calc_loop_triangles()
    print(name, len(mesh.loop_triangles), "triangles", size)
    bpy.ops.export_scene.fbx(filepath=str(ROOT / "exports" / (name + ".fbx")),
                            use_selection=True, object_types={"MESH"}, axis_forward="-Z",
                            axis_up="Y", path_mode="COPY", embed_textures=True)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.color_type = "TEXTURE" if filename == "slime" else "MATERIAL"
    scene.render.resolution_x = scene.render.resolution_y = 560
    scene.render.resolution_percentage = 100
    bpy.ops.object.camera_add(location=(5, -6, 3) if size[2] >= size[1] else (6, 2, 2))
    camera = bpy.context.object
    camera.rotation_euler = (-camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = max(size) * 1.3
    scene.camera = camera
    scene.render.filepath = str(ROOT / "rendered_previews" / (name + ".png"))
    bpy.ops.render.render(write_still=True)

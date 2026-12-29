"""Export the four editable slime scenes as textured Roblox FBXs."""
from pathlib import Path

import bpy
from mathutils import Vector

ASSETS = Path(__file__).resolve().parents[1]
EXPORTS = ASSETS / "exports"

for variant in ("Common", "Fast", "Heavy", "Rare"):
    name = f"Slime{variant}"
    source = ASSETS / "source_models" / "slimes" / f"{name}.blend"
    bpy.ops.wm.open_mainfile(filepath=str(source), use_scripts=False)
    scene = bpy.context.scene
    for obj in scene.objects:
        for modifier in obj.modifiers:
            if modifier.type == "SUBSURF":
                modifier.levels = min(1, modifier.levels)
        if obj.name.startswith("Star"):
            modifier = obj.modifiers.new("Roblox triangle budget", "DECIMATE")
            modifier.ratio = 0.72
    bpy.context.view_layer.update()
    depsgraph = bpy.context.evaluated_depsgraph_get()
    components = [obj for obj in scene.objects if obj.type == "MESH" and obj.name != "Plane"]
    bpy.ops.object.select_all(action="DESELECT")
    copies = []
    for obj in components:
        evaluated = obj.evaluated_get(depsgraph)
        mesh = bpy.data.meshes.new_from_object(evaluated)
        mesh.transform(evaluated.matrix_world)
        component = bpy.data.objects.new("component", mesh)
        scene.collection.objects.link(component)
        copies.append(component)
    for obj in list(scene.objects):
        if obj not in copies:
            bpy.data.objects.remove(obj, do_unlink=True)
    for component in copies:
        component.select_set(True)
    slime = copies[0]
    bpy.context.view_layer.objects.active = slime
    if len(copies) > 1:
        bpy.ops.object.join()
    slime.name = name

    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(island_margin=0.018)
    bpy.ops.object.mode_set(mode="OBJECT")

    paint = bpy.data.images.new(f"{name}Paint", 512, 512)
    for material in set(slime.data.materials):
        node = material.node_tree.nodes.new("ShaderNodeTexImage")
        node.image = paint
        material.node_tree.nodes.active = node
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 1
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"}, margin=2)
    paint.filepath_raw = str(EXPORTS / "textures" / f"{name}.png")
    paint.file_format = "PNG"
    paint.save()
    paint.pack()

    material = bpy.data.materials.new(f"{name}Paint")
    material.use_nodes = True
    texture = material.node_tree.nodes.new("ShaderNodeTexImage")
    texture.image = paint
    shader = material.node_tree.nodes.get("Principled BSDF")
    material.node_tree.links.new(texture.outputs["Color"], shader.inputs["Base Color"])
    slime.data.materials.clear()
    slime.data.materials.append(material)
    for polygon in slime.data.polygons:
        polygon.material_index = 0
    points = [vertex.co.copy() for vertex in slime.data.vertices]
    center = Vector([(max(p[axis] for p in points) + min(p[axis] for p in points)) / 2 for axis in range(3)])
    for vertex in slime.data.vertices:
        vertex.co -= center
    bpy.ops.export_scene.fbx(
        filepath=str(EXPORTS / f"{name}.fbx"), use_selection=True, object_types={"MESH"},
        path_mode="COPY", embed_textures=True, bake_anim=False,
    )

import bpy
bpy.ops.mesh.primitive_cube_add(size=1.5)
assert bpy.context.object.type == 'MESH'
assert len(bpy.context.object.data.polygons) == 6
assert bpy.app.background
print('HEADLESS_BPY_OK', bpy.app.version_string, bpy.context.object.dimensions[:])

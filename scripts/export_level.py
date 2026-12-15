"""Build the real-time pier from an unmodified source .blend in background Blender."""
import bpy, bmesh
from pathlib import Path

assert bpy.app.background and bpy.data.filepath, "Run on a background copy with Blender -b"
target = Path(__file__).resolve().parents[1] / "game/scenes/rain_harbor"
target.mkdir(parents=True, exist_ok=True)
ctx = bpy.context
scene = ctx.scene
layers = ["Pier", "Shed", "Trawler", "Shore", "Gear", "Lights"]
joined = []

# Keep project materials intact on disk. Only PBR values and tags cross into glTF.
# Godot shaders restore the animated wet surfaces and lights.
for m in bpy.data.materials:
    if not m.node_tree:
        continue
    node = next((n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if not node:
        continue
    metal = node.inputs["Metallic"].default_value
    rough = node.inputs["Roughness"].default_value
    intensity = node.inputs["Emission Strength"].default_value
    emission = node.inputs["Emission Color"].default_value[:]
    color = m.diffuse_color[:]
    m.node_tree.nodes.clear()
    bs = m.node_tree.nodes.new("ShaderNodeBsdfPrincipled")
    out = m.node_tree.nodes.new("ShaderNodeOutputMaterial")
    m.node_tree.links.new(bs.outputs[0], out.inputs[0])
    bs.inputs["Base Color"].default_value = color
    bs.inputs["Metallic"].default_value = metal
    bs.inputs["Roughness"].default_value = rough
    if intensity:
        bs.inputs["Emission Color"].default_value = emission
        bs.inputs["Emission Strength"].default_value = intensity
    print("MAT", m.name, tuple(round(v,3) for v in color[:3]), round(intensity,2))
    m.use_backface_culling = False

for i, name in enumerate(layers, 1):
    coll = next(c for c in scene.collection.children if c.name.startswith(f"{i:02} |"))
    bpy.ops.object.select_all(action="DESELECT")
    items = [o for o in coll.objects if o.type in {"MESH", "CURVE", "FONT"}]
    # Cut two 20-board gaps in the real-time copy. Remap existing anchors
    # to the center landing. Supports are rebuilt per platform in Godot.
    if name == "Pier":
        items = [o for o in items if not o.name.startswith(("Substructure", "Slack lifeline", "End of pier"))]
        for o in items:
            if o.name.startswith(("Hand laid", "Countersunk")):
                bm = bmesh.new()
                bm.from_mesh(o.data)
                remove = [v for v in bm.verts if v.co.x > -2.101 and (4.14 < v.co.y < 8.28 or 10.35 < v.co.y < 14.49)]
                bmesh.ops.delete(bm, geom=remove, context='VERTS')
                bm.to_mesh(o.data)
                bm.free()
            elif o.name.startswith("Mushroom"):
                for v in o.data.vertices:
                    if 11.2 < v.co.y < 11.7:
                        v.co.y -= 1.55
            elif o.name.startswith("Mooring wrap") and 11.25 < o.data.splines[0].points[0].co.y < 11.7:
                o.location.y -= 1.55
    if name == "Trawler":
        for o in items:
            if o.name.startswith("FV | Dock eye") and o.location.y > 11:
                o.location.y -= 1.55
            elif o.name.startswith(("FV | Mooring warp","FV | Return warp")):
                pts = o.data.splines[0].points
                if pts[-1].co.y > 11:
                    for k, p in enumerate(pts):
                        p.co.y -= 1.55 * k / (len(pts)-1)
    for o in items:
        if o.type == "CURVE":
            o.data.bevel_resolution = min(1, o.data.bevel_resolution)
            o.data.resolution_u = min(5, o.data.resolution_u)
        for mod in o.modifiers:
            if o.name.startswith("Countersunk"):
                mod.show_viewport = False
            elif mod.type == 'BEVEL':
                mod.segments = min(2, mod.segments)
        o.select_set(True)
    ctx.view_layer.objects.active = items[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    ob = ctx.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    ob.name = ob.data.name = name
    print(name, len(ob.data.polygons), 'faces', len(ob.material_slots), 'slots')
    joined.append(ob)

bpy.ops.object.select_all(action="DESELECT")
for ob in joined:
    ob.select_set(True)
bpy.ops.export_scene.gltf(
    filepath=str(target / "pier.glb"), export_format='GLB', use_selection=True,
    export_yup=True, export_texcoords=True, export_normals=True, export_tangents=False,
    export_materials='EXPORT', export_animations=False, export_cameras=False,
    export_lights=False, export_extras=False, export_skins=False, export_morph=False,
)
print("Export complete", target / "pier.glb")

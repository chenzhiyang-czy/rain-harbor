"""Run in background Blender against the shipped or rebuilt scene."""
from hashlib import sha256
from pathlib import Path
import bpy

root = Path(__file__).resolve().parents[1]
scene = bpy.context.scene
assert bpy.app.background and bpy.data.filepath, "Open the project in background mode"
assert scene.render.engine == "CYCLES" and scene.camera, "Missing render camera or engine"
assert scene.camera in list(scene.objects), "Active camera is outside the scene"
assert scene.compositing_node_group, "Missing sea mist and lens diffusion"
assert not bpy.data.libraries, "External Blender libraries would prevent offline use"

collections = ("Timber pier", "Net loft", "Trawler", "Coast", "Mooring gear",
               "Jetty lanterns", "Tide & weather", "Player view")
for index, label in enumerate(collections, 1):
    layer = scene.collection.children.get(f"{index:02} | {label}")
    assert layer and len(layer.all_objects), f"Missing or empty layer: {label}"

assets = {p.name: p for p in (root / "assets").iterdir() if p.suffix in {".hdr", ".jpg"}}
assert len(assets) >= 4, "Source textures missing"
seen = set()
for image in bpy.data.images:
    if image.source != "FILE" or not image.filepath:
        continue
    assert image.filepath.startswith("//"), f"Non-relative path: {image.name}"
    name = Path(image.filepath).name
    assert name in assets and image.packed_file, f"Unrecognized or unpacked texture: {name}"
    assert sha256(image.packed_file.data).digest() == sha256(assets[name].read_bytes()).digest(), name
    seen.add(name)
assert seen == set(assets), f"Missing images: {sorted(set(assets) - seen)}"
print(f"Verified {len(collections)} layers and {len(seen)} packed images in {Path(bpy.data.filepath).name}")

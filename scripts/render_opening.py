"""Render the title plate from the original set. Run with Blender in background mode."""
from pathlib import Path

import bpy
from mathutils import Vector

assert bpy.app.background and bpy.data.filepath
scene = bpy.context.scene
camera = scene.camera
camera.location = (0.54, -2.51, 0.57)
subject = Vector((0.735, 0.18, 0.51))
camera.rotation_euler = (subject - camera.location).to_track_quat("-Z", "Y").to_euler()
camera.data.lens = 37.0
camera.data.dof.use_dof = True
camera.data.dof.focus_distance = 2.89
camera.data.dof.aperture_fstop = 1.28
scene.view_settings.exposure = 0.22

fill = bpy.data.lights.new("Warm side fill", "AREA")
fill.shape = "DISK"
fill.size = 1.6
fill.energy = 14
fill.color = (1, 0.66, 0.38)
lamp = bpy.data.objects.new(fill.name, fill)
scene.collection.objects.link(lamp)
lamp.location = (2.77, -0.66, 1.29)
lamp.rotation_euler = (Vector((1.4, 0, 0.26)) - lamp.location).to_track_quat("-Z", "Y").to_euler()
scene.render.resolution_x = 2560
scene.render.resolution_y = 1440
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "JPEG"
scene.render.image_settings.quality = 97
scene.cycles.samples = 112
scene.cycles.adaptive_threshold = 0.014
scene.render.filepath = str(Path(__file__).resolve().parents[1] / "game/scenes/rain_harbor/opening.jpg")
bpy.ops.render.render(write_still=True)

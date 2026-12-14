"""An optional low-angle still, rendered without changing the saved camera."""
import bpy
from mathutils import Vector

assert bpy.app.background and bpy.data.filepath, "Use a background copy of the Blender scene"
scene = bpy.context.scene
camera = scene.camera
camera.location = (.74, -2.06, .52)
subject = Vector((1.39, .19, .263))
camera.rotation_euler = (subject - camera.location).to_track_quat('-Z', 'Y').to_euler()
camera.data.lens = 32.5
camera.data.dof.use_dof = True
camera.data.dof.focus_distance = (subject - camera.location).length
camera.data.dof.aperture_fstop = 1.45
scene.view_settings.exposure = .68

# A soft, warm off-axis fill isolates the rope against the cold reflections.
light = bpy.data.lights.new("Mooring detail fill", "AREA")
light.shape = "DISK"
light.size = 1.25
light.energy = 17
light.color = (1.0, .63, .34)
fixture = bpy.data.objects.new(light.name, light)
scene.collection.objects.link(fixture)
fixture.location = (2.91, -.72, 1.52)
fixture.rotation_euler = (subject - fixture.location).to_track_quat('-Z', 'Y').to_euler()

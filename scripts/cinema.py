"""Rain Harbor, final camera and film settings, also executed through MCP."""
import bpy,math
from mathutils import Vector
s=bpy.context.scene
assert s.name.startswith('Rain Harbor')
rig=bpy.data.collections.new('08 | Player view')
s.collection.children.link(rig)
cam=bpy.data.cameras.new('28.4mm • salt spray')
p=bpy.data.objects.new('Player • 1.54m',cam)
rig.objects.link(p)
cam.clip_end=720
cam.clip_start=.05
cam.lens=28.4
cam.sensor_width=36
p.location=(-.23,-6.21,1.54)
p.rotation_euler=(Vector((.12,9,1.30))-p.location).to_track_quat('-Z','Y').to_euler()
cam.dof.use_dof=True
cam.dof.focus_distance=8.2
cam.dof.aperture_fstop=4.5
cam.dof.aperture_blades=9
cam.passepartout_alpha=1
s.camera=p
s.render.engine='CYCLES'
s.cycles.samples=72
s.cycles.use_denoising=True
s.cycles.max_bounces=6
s.cycles.diffuse_bounces=2
s.cycles.glossy_bounces=3
s.cycles.transmission_bounces=4
s.cycles.transparent_max_bounces=6
s.cycles.sample_clamp_indirect=5
s.cycles.use_adaptive_sampling=True
s.cycles.adaptive_threshold=.025
s.render.resolution_x=1920
s.render.resolution_y=1080
s.render.resolution_percentage=100
s.render.image_settings.file_format='PNG'
s.render.image_settings.color_mode='RGB'
s.render.filepath='//renders/RainHarbor.png'
s.view_settings.view_transform='AgX'
s.view_settings.look='AgX - Medium High Contrast'
s.view_settings.exposure=0.0
s.render.film_transparent=False
s.view_layers[0].use_pass_mist=True
s.world.mist_settings.start=5
s.world.mist_settings.depth=165
s.world.mist_settings.falloff='LINEAR'
tree=bpy.data.node_groups.new('Sea mist • lens diffusion','CompositorNodeTree')
s.compositing_node_group=tree
tree.interface.new_socket(name='Image',in_out='OUTPUT',socket_type='NodeSocketColor')
def N(t):return tree.nodes.new(t)
def L(a,b):return tree.links.new(a,b)
live=N('CompositorNodeRLayers')
live.location=(-790,160)
fog=N('ShaderNodeMath')
fog.operation='MULTIPLY'
fog.inputs[1].default_value=.47
fog.location=(-575,-115)
L(live.outputs['Mist'],fog.inputs[0])
mix=N('ShaderNodeMix')
mix.data_type='RGBA'
mix.location=(-345,165)
mix.inputs[7].default_value=(.06,.114,.157,1)
L(fog.outputs[0],mix.inputs[0])
L(live.outputs['Image'],mix.inputs[6])
gl=N('CompositorNodeGlare')
gl.location=(-85,160)
gl.inputs['Type'].default_value='Fog Glow'
gl.inputs['Threshold'].default_value=.86
gl.inputs['Strength'].default_value=.94
gl.inputs['Size'].default_value=.81
L(mix.outputs[2],gl.inputs['Image'])
out=N('NodeGroupOutput')
out.location=(190,160)
L(gl.outputs['Image'],out.inputs[0])
s.render.use_compositing=True
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            v=area.spaces.active
            v.region_3d.view_perspective='CAMERA'
            v.region_3d.view_camera_zoom=10
            v.clip_end=700
            v.overlay.show_overlays=False
            v.shading.type='SOLID'
            v.shading.color_type='MATERIAL'
            v.shading.show_cavity=True
            v.shading.cavity_type='WORLD'
            v.shading.show_object_outline=False
print('Camera ready',s.camera.name,len(s.objects))

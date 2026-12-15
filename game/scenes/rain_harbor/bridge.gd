extends Node3D
## Positive depth is seaward. The bridges are one reused silhouette.
const RIG := preload("res://scenes/rain_harbor/rig.gd")
const SHADOW := preload("res://core/projected_shadow.gd")
const SHAFT := preload("res://weather/shaft.gdshader")
const NEAR := 5.15
const FAR := 13.48
const CENTER := 9.315
const SLAB := Vector3(0, 2.85, -CENTER)
const SLAB_SIZE := Vector2(1.14, 2.55)
const FIRST := Vector2(4.14, 8.28)
const SECOND := Vector2(10.35, 14.49)
var depth := CENTER
var link := 0
var rig := RIG.new()
var shadow := SHADOW.new()
var lamp := SpotLight3D.new()
var volume := MeshInstance3D.new()
var cone := CylinderMesh.new()
var guides: Array[MeshInstance3D] = []


func _ready() -> void:
	add_child(rig)
	rig.setup()
	add_child(shadow)
	lamp.name = "Projection lamp"
	lamp.light_color = Color("ffe2a2")
	lamp.light_energy = 29.0
	lamp.spot_range = 18.0
	lamp.spot_attenuation = 1.38
	lamp.spot_angle = 37
	lamp.spot_angle_attenuation = 0.58
	lamp.shadow_enabled = true
	lamp.shadow_bias = 0.015
	lamp.light_specular = 0.36
	add_child(lamp)
	var mist := ShaderMaterial.new()
	mist.shader = SHAFT
	mist.set_shader_parameter("strength", 0.17)
	cone.top_radius = 0.095
	cone.bottom_radius = 1.45
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = mist
	volume.mesh = cone
	volume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(volume)
	for i in 2:
		var line := MeshInstance3D.new()
		var rod := CylinderMesh.new()
		rod.top_radius = 0.009
		rod.bottom_radius = 0.009
		rod.radial_segments = 6
		var amber := StandardMaterial3D.new()
		amber.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		amber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		amber.albedo_color = Color(1.0,0.82,0.47,0.73)
		rod.material = amber
		line.mesh = rod
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(line)
		guides.append(line)
	show_rays(false)
	set_depth(CENTER)


func set_depth(next: float) -> void:
	depth = clampf(next, NEAR, FAR)
	rig.set_depth(depth)
	lamp.position = Vector3(0, 5.70, -depth)
	lamp.look_at(SLAB, Vector3.RIGHT)
	var beam := SLAB - lamp.position
	volume.position = (SLAB + lamp.position) / 2
	volume.rotation.x = atan2(CENTER - depth, 5.70 - SLAB.y)
	cone.height = beam.length()
	shadow.project(lamp.position, SLAB, SLAB_SIZE, 0.0)
	var near_edge := -shadow.footprint.end.y
	var far_edge := -shadow.footprint.position.y
	link = 0
	if near_edge <= FIRST.x and far_edge >= FIRST.y:
		link = 1
	elif near_edge <= SECOND.x and far_edge >= SECOND.y:
		link = 2
	shadow.set_linked(link != 0)
	for i in guides.size():
		# Guide each ray along a real edge, ending on the shadow corner.
		var d := shadow.footprint.position.y if i == 0 else shadow.footprint.end.y
		var target := Vector3(shadow.footprint.end.x,0,d)
		var ray := guides[i]
		ray.position = (lamp.position + target) * 0.5
		ray.quaternion = Quaternion(Vector3.UP,(lamp.position - target).normalized())
		ray.scale.y = lamp.position.distance_to(target) / 2.0


func show_rays(enabled: bool) -> void:
	for g in guides:
		g.visible = enabled

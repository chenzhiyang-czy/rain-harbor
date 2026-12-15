extends Node3D
## Three draw calls. Wave displacement, falling rain and impacts run entirely on the GPU.

const SEA := preload("res://weather/harbour.gdshader")
const RAIN := preload("res://weather/rain.gdshader")
const IMPACT := preload("res://weather/spray.gdshader")

var _rng := RandomNumberGenerator.new()


func setup(camera: Camera3D) -> void:
	if not is_instance_valid(camera) or has_node("Tide"):
		return
	_rng.seed = 940617
	_make_tide()
	# The shader wraps around the current view, so walking never drags rain along.
	_make_shower("Windblown rain", RAIN, 20500, false)
	_make_shower("Deck spray", IMPACT, 1350, true)


func _make_tide() -> void:
	var sea := MeshInstance3D.new()
	sea.name = "Tide"
	var grid := PlaneMesh.new()
	grid.size = Vector2(2.0, 2.0)
	grid.subdivide_width = 251
	grid.subdivide_depth = 299
	var noise := FastNoiseLite.new()
	noise.seed = 568
	noise.frequency = 0.046
	noise.fractal_octaves = 3
	var normals := NoiseTexture2D.new()
	normals.noise = noise
	normals.seamless = true
	normals.as_normal_map = true
	normals.bump_strength = 2.1
	normals.generate_mipmaps = true
	var water := ShaderMaterial.new()
	water.shader = SEA
	water.set_shader_parameter("ripples", normals)
	grid.material = water
	sea.mesh = grid
	sea.position = Vector3(0.0, -0.72, -5.0)
	sea.custom_aabb = AABB(Vector3(-420, -0.22, -420), Vector3(840, 0.44, 840))
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(sea)


func _make_shower(label: String, shader: Shader, count: int, on_deck: bool) -> void:
	var sheet := MultiMeshInstance3D.new()
	sheet.name = label
	var material := ShaderMaterial.new()
	material.shader = shader
	var quad := QuadMesh.new()
	quad.material = material
	var drops := MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.use_custom_data = true
	drops.mesh = quad
	drops.instance_count = count
	drops.custom_aabb = AABB(Vector3(-42, -2, -54), Vector3(84, 14, 93))
	for i in count:
		var p := Vector3.ZERO
		if on_deck:
			p.x = _rng.randf_range(-2.03, 2.03)
			p.z = _rng.randf_range(-18.12, 8.0)
			if i % 17 == 0:
				p.x = _rng.randf_range(-5.73, -2.16)
				p.z = _rng.randf_range(-1.19, -0.08)
		else:
			p.x = _rng.randf_range(-14.0, 14.0)
			p.z = _rng.randf_range(-14.0, 14.0)
		drops.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
		drops.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf()))
	sheet.multimesh = drops
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(sheet)

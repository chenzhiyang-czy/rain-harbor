extends Node3D
const SET := preload("res://scenes/rain_harbor/pier.glb")
const SKY := preload("res://scenes/rain_harbor/sky.gdshader")
const TIMBER := preload("res://scenes/rain_harbor/timber.gdshader")
const PAINT := preload("res://scenes/rain_harbor/paint.gdshader")
const T := "res://scenes/rain_harbor/textures/"
var cloud := NoiseTexture2D.new()
var lamps: Array[OmniLight3D] = []
var deck := ShaderMaterial.new()
var static_mesh: Node3D


func _ready() -> void:
	_collision()
	if DisplayServer.get_name() == "headless":
		return
	var noise := FastNoiseLite.new()
	noise.seed = 423
	noise.frequency = 0.033
	noise.fractal_octaves = 6
	cloud.noise = noise
	cloud.seamless = true
	_world()
	static_mesh = SET.instantiate()
	add_child(static_mesh)
	_surface()
	_lighting()
	_supports()
	add_child(preload("res://scenes/rain_harbor/loft_supplies.gd").new())
	var puddles := preload("res://scenes/rain_harbor/wet_reflection.gd").new()
	add_child(puddles)
	puddles.setup(deck)


func _world() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	world.environment = env
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = SKY
	sky_mat.set_shader_parameter("dusk",preload(T+"qwantani_dusk_2_puresky_2k.hdr"))
	sky_mat.set_shader_parameter("clouds",cloud)
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("92b8de")
	env.ambient_light_energy = 0.125
	env.ambient_light_sky_contribution = 0.18
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.72
	env.glow_enabled = true
	env.glow_intensity = 0.32
	env.glow_strength = 1.03
	env.glow_bloom = 0.009
	env.glow_hdr_threshold = 1.22
	env.fog_enabled = true
	env.fog_light_color = Color("57778a")
	env.fog_light_energy = 0.48
	env.fog_density = 0.0088
	env.fog_sky_affect = 0.30
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.004
		env.volumetric_fog_length = 25.0
		env.volumetric_fog_albedo = Color("abbfcc")
		env.volumetric_fog_sky_affect = 0.12
	env.ssao_enabled = true
	env.ssao_radius = 1.24
	env.ssao_intensity = 2.4
	env.ssr_enabled = false
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-32,-33,0)
	moon.light_energy = 0.16
	moon.light_color = Color("b9daff")
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 43
	add_child(moon)


func _surface() -> void:
	deck.shader = TIMBER
	deck.set_shader_parameter("planks", preload(T+"wood_planks_diff_2k.jpg"))
	deck.set_shader_parameter("grain", preload(T+"wood_planks_nor_gl_2k.jpg"))
	deck.set_shader_parameter("wear", preload(T+"wood_planks_rough_2k.jpg"))
	deck.set_shader_parameter("pools", cloud)
	for item in static_mesh.find_children("*","MeshInstance3D",true,false):
		var part := item as MeshInstance3D
		if part.name in ["Trawler", "Lights"]:
			part.layers = 2
		elif part.name != "Pier":
			part.layers = 8
		for i in part.mesh.get_surface_count():
			var mat := part.mesh.surface_get_material(i) as StandardMaterial3D
			if mat == null:
				continue
			var tag := mat.resource_name
			if "Timber |" in tag:
				part.set_surface_override_material(i,deck)
				continue
			if "windscreen" in tag:
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.albedo_color = Color(0.4,0.53,0.6,0.13)
				continue
			if "Coast" in tag or "Opal glass" in tag:
				continue
			var cover := ShaderMaterial.new()
			cover.shader = PAINT
			var col := mat.albedo_color.srgb_to_linear()
			var glow := Color.BLACK
			if mat.emission_enabled:
				glow = mat.emission.srgb_to_linear() * mat.emission_energy_multiplier
			if "Smoked glass" in tag:
				glow = Color(1.0,0.38,0.106) * (0.29 if "002" in tag else 0.89)
			elif "teal" in tag:
				col = Color(0.021,0.058,0.057)
			elif "Red oxide primer" in tag:
				col = Color(0.132,0.022,0.009)
			elif "Old cream" in tag:
				col = Color(0.295,0.226,0.144)
			var wood := "Loft" in tag and ("teal" in tag or "primer" in tag or "cream" in tag or "beam" in tag)
			cover.set_shader_parameter("wood",wood or "larch" in tag)
			cover.set_shader_parameter("glass","glass" in tag or "bulkhead" in tag or "wheelhouse" in tag.to_lower())
			cover.set_shader_parameter("boat","Trawler" in tag)
			cover.set_shader_parameter("fiber","manila" in tag or "Sisal" in tag)
			cover.set_shader_parameter("oak",preload(T+"wood_planks_diff_2k.jpg"))
			cover.set_shader_parameter("cloud",cloud)
			cover.set_shader_parameter("base",Vector3(col.r,col.g,col.b))
			cover.set_shader_parameter("lit",Vector3(glow.r,glow.g,glow.b))
			cover.set_shader_parameter("alloy",mat.metallic)
			cover.set_shader_parameter("polish",mat.roughness*0.84)
			part.set_surface_override_material(i,cover)


func _lamp(p: Vector3, power: float, radius: float, color: Color = Color("ffae63"), shadows := false) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = p
	light.light_energy = power * 0.70
	light.light_color = color
	light.omni_range = radius
	light.omni_attenuation = 1.45
	light.light_volumetric_fog_energy = 2.3
	light.light_specular = 0.29
	light.shadow_enabled = shadows
	add_child(light)
	return light


func _lighting() -> void:
	_lamp(Vector3(-3.54,0.84,0.18),0.32,2.7,Color("ffca8e"))
	_lamp(Vector3(1.93,1.42,1.54),0.94,3.2,Color("a4c9ea"))
	_lamp(Vector3(-2.175,2.17,-1.19), 2.25, 4.4, Color("ffaf64"),true)
	_lamp(Vector3(-3.94,1.58,-0.65), 0.79, 3.2)
	_lamp(Vector3(-1.04,1.58,-3.54), 0.83, 3.6)
	_lamp(Vector3(-1.04,1.58,-6.92), 0.43, 3.6)
	for z: float in [-2.74,-9.2,-17.38]:
		lamps.append(_lamp(Vector3(1.32,3.26,z), 7.8, 7.8,Color("ffbf77"),true))
	_lamp(Vector3(4.45,1.77,-5.68), 0.88,4.8)
	_lamp(Vector3(3.16,1.5,-6.99), 1.18,3.9)
	_lamp(Vector3(4.45,2.21,-10.88), 1.5,4.3)
	_lamp(Vector3(3.19,2.33,-6.18), 0.67,1.1,Color("ff381d"))
	_lamp(Vector3(1.4,13.38,-84.66),12.0,12.0, Color("ffe6ad"))
	_lamp(Vector3(0.92,3.63,-83.89),6.0,6.3)


func _block(center: Vector3, dimensions: Vector3) -> void:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	body.position = center
	add_child(body)


func _collision() -> void:
	_block(Vector3(-4.05,0.37,-1.13),Vector3(0.82,0.74,0.61))
	_block(Vector3(-3.25,0.21,-1.04),Vector3(0.79,0.42,0.59))
	# No support spans the two gaps. Only the shadow uses collision layer 2.
	_block(Vector3(0,-0.15,1.965),Vector3(4.2,0.3,12.21))
	_block(Vector3(0,-0.15,-9.315),Vector3(4.2,0.3,2.07))
	_block(Vector3(0,-0.15,-16.353),Vector3(4.2,0.3,3.726))
	_block(Vector3(-3.955,-0.15,-4.968),Vector3(3.71,0.3,9.936))
	_block(Vector3(-3.33,1.51,-5.30),Vector3(3.96,3.02,7.14))
	_block(Vector3(1.57,0.25,-0.99),Vector3(0.92,0.5,2.62))
	for z: float in [-2.74,-9.2,-17.38]:
		_block(Vector3(2.01,1.83,z),Vector3(0.2,3.66,0.2))
	for z: float in [-3.79,-14.84]:
		for x: float in [-1.82,1.82]:
			_block(Vector3(-0.97 if x < 0 and z > -5 else x,1.95,z), Vector3(0.2,3.9,0.22))
	for p: Vector2 in [Vector2(2,-3.5),Vector2(2,-9.95),Vector2(2,-16.1),Vector2(-2,2.1),Vector2(-2,-9.85),Vector2(-2,-15.7)]:
		_block(Vector3(p.x,0.22,p.y),Vector3(0.26,0.44,0.26))


func _supports() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("44332e")
	wood.roughness = 0.44
	for z: float in [7.9,4.15,1.25,-1.46,-4.025,-8.39,-10.24,-14.61,-17.99]:
		_box(Vector3(0,-0.18,z),Vector3(4.22,0.24,0.21),wood)
		for x: float in [-1.91,1.91]:
			_box(Vector3(x,-0.93,z),Vector3(0.23,1.81,0.23),wood)
	for zone: Vector2 in [Vector2(1.965,12.21),Vector2(-9.315,2.07),Vector2(-16.353,3.726)]:
		for x: float in [-2.02,0,2.02]:
			_box(Vector3(x,-0.205,zone.x),Vector3(0.14,0.23,zone.y),wood)
	for x: float in [-5.65,-3.59,-2.21]:
		_box(Vector3(x,-0.2,-4.965),Vector3(0.19,0.22,9.92),wood)
		for z: float in [-0.19,-5.0,-9.7]:
			_box(Vector3(x,-0.77,z),Vector3(0.24,1.42,0.22),wood)


func _box(pos: Vector3, size: Vector3, mat: Material) -> void:
	var instance := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	m.material = mat
	instance.mesh = m
	instance.position = pos
	add_child(instance)

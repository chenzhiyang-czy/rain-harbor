extends Node3D
## Snow pass. All distances are in metres. Use the exact three landings used by the projection puzzle.

const T := "res://scenes/rain_harbor/textures/"
const SKY := preload("res://scenes/high_pass/dawn.gdshader")
const CLIFF := preload("res://scenes/high_pass/granite.gdshader")
const SNOW := preload("res://scenes/high_pass/drift.gdshader")
const DECK := preload("res://scenes/high_pass/deck.gdshader")
const ZONES := [Vector2(1.965,12.21), Vector2(-9.315,2.07), Vector2(-16.353,3.726)]
const HUT := Vector3(-3.42,1.46,-1.135)
const SIZE := Vector3(4.12,2.92,5.57)
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _patina := NoiseTexture2D.new()
var _parts: Dictionary = {}
var _cache: Dictionary = {}
var _deck := ShaderMaterial.new()
var _red: StandardMaterial3D
var _pine: StandardMaterial3D
var _iron: StandardMaterial3D
var _steel: StandardMaterial3D
var _white: StandardMaterial3D
var _ice: StandardMaterial3D
var _glass: StandardMaterial3D
var _dark: StandardMaterial3D
var _lit: StandardMaterial3D
var _cable: StandardMaterial3D


func _ready() -> void:
	_collision()
	if DisplayServer.get_name() == "headless":
		return
	_rng.seed = 482921
	_noise.seed = 86423
	_noise.frequency = 0.069
	_noise.fractal_octaves = 6
	var detail := FastNoiseLite.new()
	detail.seed = 4367
	detail.frequency = 0.029
	detail.fractal_octaves = 6
	_patina.noise = detail
	_patina.seamless = true
	_world()
	_materials()
	_terrain()
	_platforms()
	_finish("Snowbound viaduct")
	_station()
	_finish("Haul station")
	_ropeway()
	_finish("Cable cars", 2)
	_cache.clear()
	_flurries()


func _block(p: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	var hit := CollisionShape3D.new()
	hit.shape = shape
	body.add_child(hit)
	body.position = p
	add_child(body)


func _collision() -> void:
	for z: Vector2 in ZONES:
		_block(Vector3(0,-0.15,z.x),Vector3(4.2,0.3,z.y))
		for s: float in [-1.0,1.0]:
			if s < 0 and z.x > 0:
				_block(Vector3(-2.02,0.518,5.275),Vector3(0.118,1.036,5.59))
			else:
				_block(Vector3(s*2.02,0.518,z.x),Vector3(0.118,1.036,z.y-0.115))
	_block(Vector3(-3.955,-0.15,-0.83),Vector3(3.71,0.3,6.62))
	_block(HUT,SIZE)
	for z: float in [-3.79,-14.84]:
		for x: float in [-1.82,1.82]:
			_block(Vector3(-0.97 if x < 0 and z > -5 else x,1.95,z),Vector3(0.2,3.9,0.22))


func _world() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = SKY
	sky_mat.set_shader_parameter("alpine",preload(T+"qwantani_dusk_2_puresky_2k.hdr"))
	sky_mat.set_shader_parameter("weather",_patina)
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a7c1e3")
	env.ambient_light_energy = 0.56
	env.ambient_light_sky_contribution = 0.13
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.56
	env.glow_enabled = true
	env.glow_intensity = 0.27
	env.glow_strength = 0.94
	env.glow_hdr_threshold = 1.3
	env.fog_enabled = true
	env.fog_light_color = Color("a2bfdc")
	env.fog_light_energy = 0.62
	env.fog_density = 0.0052
	env.fog_sky_affect = 0.06
	env.fog_sun_scatter = 0.035
	env.ssao_enabled = true
	env.ssao_radius = 1.14
	env.ssao_intensity = 2.3
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "Alpenglow"
	sun.light_color = Color("ffcd9c")
	sun.light_energy = 1.26
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 50
	sun.light_angular_distance = 0.42
	add_child(sun)
	sun.look_at(Vector3(-0.315,-0.182,1.0))


func _metal(c: String, rough: float, metal: float = 0.0, lit: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.roughness = rough
	m.metallic = metal
	if lit > 0:
		m.emission_enabled = true
		m.emission = Color(c)
		m.emission_energy_multiplier = lit
	return m


func _materials() -> void:
	_red = _metal("913023",0.47,0.26)
	_iron = _metal("475153",0.47,0.57)
	_steel = _metal("a7aaac",0.35,0.68)
	_white = _metal("e6dbc5",0.55,0.11)
	_dark = _metal("202427",0.56,0.14)
	_cable = _metal("242525",0.69,0.27)
	_glass = _metal("233440",0.13,0.42)
	_lit = _metal("ffa755",0.32,0.02,1.03)
	_ice = _metal("e4efff",0.82)
	_pine = _metal("9c7d5e",0.66)
	_pine.albedo_texture = preload(T+"wood_planks_diff_2k.jpg")
	_pine.uv1_triplanar = true
	_pine.uv1_scale = Vector3(0.45,0.31,0.45)
	for m: StandardMaterial3D in [_red,_iron,_ice]:
		m.roughness_texture = _patina
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.38,0.38,0.38)
	_deck.shader = DECK
	_deck.set_shader_parameter("grain",preload(T+"wood_planks_nor_gl_2k.jpg"))
	_deck.set_shader_parameter("timber",preload(T+"wood_planks_diff_2k.jpg"))
	_deck.set_shader_parameter("frost",_patina)


func _append(mesh: PrimitiveMesh, mat: Material, p: Vector3, axes: Basis) -> void:
	var group := _parts.get(mat) as SurfaceTool
	if group == null:
		group = SurfaceTool.new()
		group.begin(Mesh.PRIMITIVE_TRIANGLES)
		_parts[mat] = group
	group.append_from(mesh,0,Transform3D(axes,p))


func _finish(label: String, layer: int = 1) -> void:
	var mesh := ArrayMesh.new()
	for mat in _parts:
		var batch := _parts[mat] as SurfaceTool
		batch.set_material(mat)
		batch.commit(mesh)
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.layers = layer
	piece.mesh = mesh
	add_child(piece)
	_parts.clear()


func _box(p: Vector3, d: Vector3, mat: Material, basis3: Basis = Basis.IDENTITY) -> void:
	var piece := _cache.get(d) as BoxMesh
	if piece == null:
		piece = BoxMesh.new()
		piece.size = d
		_cache[d] = piece
	_append(piece,mat,p,basis3)


func _rod(a: Vector3,b: Vector3,r: float,mat: Material,k: int = 8) -> void:
	var v := b-a
	var key := Vector2(r,k)
	var tube := _cache.get(key) as CylinderMesh
	if tube == null:
		tube = CylinderMesh.new()
		tube.top_radius = r
		tube.bottom_radius = r
		tube.height = 1.0
		tube.radial_segments = k
		tube.rings = 0
		_cache[key] = tube
	var axes := Basis(Quaternion(Vector3.UP,v.normalized()))
	axes.y *= v.length()
	_append(tube,mat,(a+b)*0.5,axes)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (b-a).cross(c-a).normalized()
	# Both sides of the valley use a clockwise front face when seen from above.
	var reverse := normal.y > 0.0
	st.set_normal(normal if reverse else -normal)
	st.add_vertex(a)
	st.add_vertex(c if reverse else b)
	st.add_vertex(b if reverse else c)


func _strip(tool: SurfaceTool, prev: PackedVector3Array, nxt: PackedVector3Array) -> void:
	if prev.is_empty():
		return
	for i in range(nxt.size()-1):
		_tri(tool,prev[i],nxt[i],prev[i+1])
		_tri(tool,nxt[i],nxt[i+1],prev[i+1])


func _terrain() -> void:
	var stone := ShaderMaterial.new()
	stone.shader = CLIFF
	stone.set_shader_parameter("scar",_patina)
	var mountains := SurfaceTool.new()
	mountains.begin(Mesh.PRIMITIVE_TRIANGLES)
	mountains.set_material(stone)
	var trees: Array[Transform3D] = []
	# Layered escarpments. Leave the low notch at 17 degrees open to the sunrise.
	for band in 2:
		var prev := PackedVector3Array()
		var radius := 83.0 + 87.0*band
		for j in 24:
			var nxt := PackedVector3Array()
			var u := float(j)/23.0
			for i in 357:
				var a := float(i)*TAU/356.0
				var d := Vector2(sin(a),-cos(a))
				var ridge := _noise.get_noise_2d(d.x*100.0+band*37.0,d.y*100.0)
				var r := radius*(0.57+u*0.82+0.082*ridge)
				var crag := _noise.get_noise_2d(d.x*r*1.12,d.y*r*1.12)
				var cut := 1.0-smoothstep(0.0,0.208,d.distance_to(Vector2(0.301,-0.954)))
				var pass_cut := 1.0-smoothstep(0.02,0.41,d.distance_to(Vector2(-0.076,0.997)))
				var crest := 0.23 + 0.085*band + 0.093*ridge + 0.068*sin(9*a+band*4.7)+crag*0.039
				crest = lerpf(crest,0.104+crag*0.014,cut)
				crest = lerpf(crest,0.065+0.045*band+ridge*0.046+crag*0.014,pass_cut)
				var y := radius*(crest - absf(u-0.59-ridge*0.12)*1.17)
				nxt.append(Vector3(d.x*r,y,d.y*r-6.0))
			_strip(mountains,prev,nxt)
			prev = nxt
	for s: float in [-1.0,1.0]:
		var prev := PackedVector3Array()
		for i in 45:
			var row := PackedVector3Array()
			for j in 135:
				var z := j*1.02-74.0
				var t := i/44.0
				var x := s*(10.8+t*41.0+5.0*_noise.get_noise_2d(z*0.65,s*33.0))
				var ridge := _noise.get_noise_2d(x*0.66,z*0.74)
				var crag := _noise.get_noise_2d(x*3.31,z*3.0)
				var y := -39.0 + minf(t*107.0,36.0+t*11.0)+ridge*8.0+crag*1.9
				var p := Vector3(x,y,z)
				row.append(p)
				if i > 11 and y > -12.0 and _rng.randf() < 0.142:
					var h := _rng.randf_range(3.4,9.3)
					var spin := Basis(Vector3.UP,_rng.randf()*TAU).scaled(Vector3.ONE*h)
					trees.append(Transform3D(spin,p-Vector3.UP*0.53))
			_strip(mountains,prev,row)
			prev = row
	var ranges := MeshInstance3D.new()
	ranges.name = "Glacial cirque"
	ranges.mesh = mountains.commit()
	ranges.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ranges)
	_box(Vector3(0,-38,-6),Vector3(190,0.2,200),_ice)
	_forest(trees)


func _forest(placements: Array[Transform3D]) -> void:
	# Serrated overlapping boughs, with snow only on the upper bough faces.
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.89
	leaves.set_material(paint)
	leaves.set_color(Color(0.039,0.024,0.015))
	for j in 6:
		var a := j*TAU/6.0
		var b := (j+1)*TAU/6.0
		_tri(leaves,Vector3(sin(a)*0.018,-0.056,cos(a)*0.018),Vector3(sin(b)*0.018,-0.056,cos(b)*0.018),Vector3(0,0.805,0))
	for i in 10:
		var h := 0.128+i*0.084
		var width := 0.151-i*0.0107
		var ring := PackedVector3Array()
		for j in 22:
			var a := j*TAU/22.0+i*1.87
			var r := width*_rng.randf_range(0.64,1.17)*(1.0 if j%2 == 0 else 0.45)
			ring.append(Vector3(sin(a)*r,h+_rng.randf_range(-0.038,0.016),cos(a)*r))
		for j in ring.size():
			var a := ring[j]
			var b := ring[(j+1)%ring.size()]
			var tip := Vector3(0,h+0.176,0)
			leaves.set_color(Color(0.017,0.043,0.037))
			_tri(leaves,a,b,tip)
			if _rng.randf() < 0.54:
				var whiteness := _rng.randf_range(0.21,0.56)
				leaves.set_color(Color(0.81*whiteness,0.90*whiteness,whiteness))
				_tri(leaves,a.lerp(tip,0.2)+Vector3.UP*0.008,b.lerp(tip,0.14)+Vector3.UP*0.009,tip+Vector3.UP*0.01)
	var trees := MultiMesh.new()
	trees.transform_format = MultiMesh.TRANSFORM_3D
	trees.mesh = leaves.commit()
	trees.instance_count = placements.size()
	for i in placements.size():
		trees.set_instance_transform(i,placements[i])
	var grove := MultiMeshInstance3D.new()
	grove.multimesh = trees
	grove.name = "Frosted firs"
	grove.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grove)


func _balustrade(x: float, z: float, span: float) -> void:
	var n := ceili(span/1.67)
	for i in range(n+1):
		var u := z+(float(i)/n-0.5)*(span-0.16)
		_box(Vector3(x,0.52,u),Vector3(0.076,1.04,0.077),_iron)
		_box(Vector3(x,0.093,u),Vector3(0.116,0.186,0.119),_red)
		_box(Vector3(x,0.895,u),Vector3(0.083,0.102,0.085),_red)
		_box(Vector3(x,1.064,u),Vector3(0.102,0.06,0.102),_ice)
	_box(Vector3(x,1.007,z),Vector3(0.093,0.064,span-0.105),_red)
	_box(Vector3(x,1.049,z),Vector3(0.092,0.021,span-0.115),_ice)
	for h: float in [0.335,0.668]:
		_rod(Vector3(x,h,z-(span-0.17)*0.5),Vector3(x,h,z+(span-0.17)*0.5),0.013,_steel)
	_box(Vector3(x,0.057,z),Vector3(0.141,0.122,span-0.061),_pine)
	_box(Vector3(x,0.136,z),Vector3(0.154,0.046,span-0.064),_ice)


func _platforms() -> void:
	for z: Vector2 in ZONES:
		var n := roundi(z.y/0.207)
		var length := z.y/n
		for i in n:
			var p := z.x+length*(i-float(n-1)*0.5)
			_box(Vector3(0,-0.058,p),Vector3(4.2,0.116,length-0.006),_deck)
			for x: float in [-1.82,-0.824,0.824,1.82]:
				_rod(Vector3(x,-0.019,p),Vector3(x,0.001,p),0.012,_iron,6)
		for s: float in [-1.0,1.0]:
			var edge := z.x+s*(z.y*0.5-0.118)
			_box(Vector3(0,-0.251,edge),Vector3(4.2,0.273,0.232),_iron)
			_box(Vector3(0,-0.022,edge+s*0.089),Vector3(4.2,0.047,0.054),_red)
			for x: float in [-1.785,1.785]:
				_box(Vector3(x,-19.2,edge),Vector3(0.226,38.0,0.236),_iron)
				for i in 7:
					var y := -i*4.12-0.36
					_rod(Vector3(x,y,edge),Vector3(-x,y-4.12,edge),0.073,_iron)
					_box(Vector3(x,y,edge),Vector3(0.324,0.484,0.33),_red)
					_box(Vector3(0,y,edge),Vector3(3.52,0.164,0.127),_iron)
			_box(Vector3(s*1.865,-0.231,z.x),Vector3(0.193,0.223,z.y),_iron)
			if s < 0 and z.x > 0:
				_balustrade(-2.02,5.275,5.59)
			else:
				_balustrade(s*2.02,z.x,z.y)
	_box(Vector3(-3.955,-0.143,-0.83),Vector3(3.71,0.286,6.62),_deck)
	for x: float in [-5.45,-3.1]:
		for z: float in [-3.85,2.16]:
			_box(Vector3(x,-19.12,z),Vector3(0.33,38.0,0.33),_iron)
			_rod(Vector3(x,-0.23,z),Vector3(-1.74,-4.74,z),0.11,_iron)


func _station() -> void:
	# Slatted crimson station, snow-bound eaves and a long glazed control room.
	_box(HUT,SIZE,_red)
	for j in range(32):
		var z := -3.868+0.175*j
		_box(Vector3(-1.339,1.435,z),Vector3(0.041,2.87,0.03),_pine)
	for s: float in [-1.0,1.0]:
		var wall_z := HUT.z+s*SIZE.z*0.5
		for j in 23:
			_box(Vector3(-5.421+j*0.18,1.46,wall_z),Vector3(0.038,2.92,0.043),_pine)
		for h: float in [0.159,2.573,2.842]:
			_box(Vector3(HUT.x,h,wall_z),Vector3(4.159,0.099,0.092),_white)
		for x: float in [-5.457,-1.405]:
			_box(Vector3(x,1.474,wall_z),Vector3(0.147,2.95,0.151),_white)
		var front := wall_z+s*0.057
		_box(Vector3(-3.974,1.121,front),Vector3(1.114,2.24,0.067),_dark)
		_box(Vector3(-3.974,1.104,front+s*0.046),Vector3(1.016,2.16,0.045),_pine)
		_box(Vector3(-3.974,1.437,front+s*0.079),Vector3(0.749,0.702,0.041),_lit)
		_box(Vector3(-3.974,1.437,front+s*0.106),Vector3(0.038,0.703,0.017),_dark)
		_box(Vector3(-2.427,1.683,front),Vector3(1.473,1.211,0.083),_white)
		for j in 4:
			_box(Vector3(-2.93+j*0.335,1.683,front+0.052*s),Vector3(0.296,1.102,0.032),_lit if j < 2 else _glass)
		_box(Vector3(-2.427,1.896,front+0.079*s),Vector3(1.396,0.043,0.03),_iron)
		_box(Vector3(-2.427,1.064,front+0.067*s),Vector3(1.6,0.083,0.26),_ice)
		_box(Vector3(-3.976,2.346,front+0.15*s),Vector3(0.263,0.134,0.191),_lit)
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ffab58")
		lamp.light_energy = 1.08
		lamp.omni_range = 4.2
		lamp.position = Vector3(-3.976,2.21,front+s*0.402)
		add_child(lamp)
	_box(Vector3(-1.304,1.733,HUT.z),Vector3(0.103,1.341,4.663),_dark)
	for j in 12:
		var z := HUT.z-2.0625+j*0.375
		_box(Vector3(-1.233,1.739,z),Vector3(0.048,1.217,0.326),_lit if j in [0,1,6,7,8,9] else _glass)
		_box(Vector3(-1.203,1.954,z),Vector3(0.033,0.052,0.369),_dark)
	for h: float in [1.038,2.421]:
		_box(Vector3(-1.243,h,HUT.z),Vector3(0.237,0.052,4.74),_white)
	for j: int in [0,1,6,7,8,9]:
		var z := HUT.z-2.0625+j*0.375
		for n in range(3 + j%3):
			_box(Vector3(-1.20,2.30-n*0.063,z),Vector3(0.027,0.031,0.326),_iron)
		for n: int in range(j%4):
			var h := 0.088+n*0.041
			_rod(Vector3(-1.167,1.109,z+n*0.052),Vector3(-1.167,1.109+h,z+n*0.052),0.019,_dark,9)
	_box(Vector3(-1.208,1.087,HUT.z),Vector3(0.191,0.053,4.804),_ice)
	var roof := Basis(Vector3.BACK,-0.092)
	_box(Vector3(HUT.x,3.118,HUT.z),Vector3(4.657,0.391,6.02),_pine,roof)
	_box(Vector3(HUT.x,3.341,HUT.z),Vector3(4.68,0.089,6.09),_iron,roof)
	_box(Vector3(HUT.x,3.506,HUT.z),Vector3(4.705,0.252,6.112),_ice,roof)
	for j in 28:
		var z := HUT.z-2.927+j*0.21
		_box(Vector3(-1.184,2.756,z),Vector3(0.224,0.103,0.082),_pine)
		_rod(Vector3(-1.094,3.167,z),Vector3(-1.094,2.957-_rng.randf()*0.23,z),0.013,_ice,6)
	for z: float in [-3.554,1.228]:
		_rod(Vector3(-1.194,0.06,z),Vector3(-1.194,2.893,z),0.058,_iron)
		for y: float in [0.3,2.35]:
			_rod(Vector3(-1.194,y,z),Vector3(-1.194,y+0.063,z),0.068,_steel)
	_rod(Vector3(-4.122,3.423,-0.72),Vector3(-4.122,5.163,-0.72),0.139,_steel,16)
	_rod(Vector3(-4.122,5.163,-0.72),Vector3(-4.122,5.277,-0.72),0.201,_dark,16)
	_rod(Vector3(-2.275,3.32,-2.88),Vector3(-2.275,6.479,-2.88),0.026,_steel)
	for h: float in [5.817,6.109,6.33]:
		_rod(Vector3(-2.64,h,-2.88),Vector3(-1.906,h,-2.88),0.013,_iron)


func _gondola(x: float, z: float, y: float) -> void:
	var p := Vector3(x,y,z)
	# Boxy 1970s cable car, ivory waist stripe, bumpers, sprung hanger.
	_box(p+Vector3.DOWN*0.568,Vector3(1.84,0.879,2.42),_red)
	_box(p+Vector3.DOWN*0.934,Vector3(1.714,0.269,2.223),_dark)
	_box(p+Vector3.DOWN*0.244,Vector3(1.863,0.129,2.439),_white)
	_box(p+Vector3.UP*0.423,Vector3(1.793,1.128,2.348),_glass)
	_box(p+Vector3.UP*1.024,Vector3(1.905,0.117,2.504),_red)
	_box(p+Vector3.UP*1.107,Vector3(1.923,0.063,2.462),_ice)
	for s: float in [-1.0,1.0]:
		for u: float in [-1.164,-0.587,0,0.587,1.164]:
			_box(p+Vector3(s*0.895,0.398,u),Vector3(0.069,1.177,0.071),_red)
		for u: float in [-0.418,0.418]:
			_box(p+Vector3(u,0.398,s*1.179),Vector3(0.052,1.179,0.039),_white)
		_box(p+Vector3(0,0.669,s*1.179),Vector3(1.79,0.038,0.043),_dark)
		_box(p+Vector3(0.9*s,0.669,0),Vector3(0.041,0.038,2.378),_dark)
		_box(p+Vector3(0.9*s,-0.777,0),Vector3(0.102,0.099,2.47),_dark)
		_box(p+Vector3(0.609*s,-0.56,1.212),Vector3(0.146,0.134,0.047),_lit)
		for n in 6:
			_box(p+Vector3(0.157*s,-0.48-0.049*n,1.219),Vector3(0.181,0.018,0.017),_dark)
		_box(p+Vector3(0.86*s,0.29,1.189),Vector3(0.024,1.13,0.03),_iron)
		_rod(p+Vector3(s*0.651,1.154,0),p+Vector3(0,1.563,0),0.06,_iron)
		_rod(p+Vector3(0.035,1.55,0),p+Vector3(0.035,2.654,0.324*s),0.077,_iron)
		_rod(p+Vector3(-0.15,2.695,0.322*s),p+Vector3(0.15,2.695,0.322*s),0.146,_dark,14)
	_box(p+Vector3(0,2.734,0),Vector3(0.179,0.149,1.056),_iron)


func _line_y(z: float) -> float:
	return 4.54+0.00187*(z+11.0)*(z+11.0)


func _ropeway() -> void:
	var x := 5.12
	for offset: float in [-0.07,0.07]:
		for i in range(72):
			var a := -79.0+i*2.0
			_rod(Vector3(x+offset,_line_y(a),a),Vector3(x+offset,_line_y(a+2.0),a+2.0),0.033,_cable)
	for z: float in [-42.5,-16.38,-2.376,21.17,43.25]:
		_gondola(x,z,_line_y(z)-2.76)
	for z: float in [-31.0,11.0]:
		var h := _line_y(z)
		for side: float in [-1.0,1.0]:
			var u := x+1.639+0.56*side
			_box(Vector3(u,h-0.23,z),Vector3(0.26,0.63,1.043),_red)
			_box(Vector3(u,h-0.051,z),Vector3(0.266,0.165,1.051),_white)
			_rod(Vector3(u+side*1.6,-38,z),Vector3(u,h,z),0.168,_iron)
			for j in 9:
				var a := h-j*4.0
				_rod(Vector3(u+j*0.16*side,a,z),Vector3(x+1.639-(0.726+j*0.16)*side,a-4.0,z),0.069,_iron)
		_box(Vector3(x+1.115,h-0.122,z),Vector3(3.28,0.247,0.484),_iron)
		_box(Vector3(x+1.115,h+0.023,z),Vector3(3.28,0.076,0.484),_ice)


func _flurries() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SNOW
	var flake := QuadMesh.new()
	flake.material = mat
	var flakes := MultiMesh.new()
	flakes.transform_format = MultiMesh.TRANSFORM_3D
	flakes.use_custom_data = true
	flakes.mesh = flake
	flakes.instance_count = 2592
	flakes.custom_aabb = AABB(Vector3(-50,-30,-65),Vector3(100,75,113))
	for i in flakes.instance_count:
		var p := Vector3(_rng.randf(),_rng.randf(),_rng.randf())*20.0
		flakes.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
		flakes.set_instance_custom_data(i,Color(_rng.randf(),_rng.randf(),_rng.randf(),_rng.randf()))
	var cloud := MultiMeshInstance3D.new()
	cloud.name = "Crosswind"
	cloud.multimesh = flakes
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud)

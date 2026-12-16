extends Node3D
## The rail and cables are decorative. Only the load blocks the puzzle light.
## Coordinates are local to the pier, with positive depth measured along -Z.

const LOAD_DEPTH := 9.315
const LOAD_Y := 2.85
const LAMP_Y := 5.70
const NEAR_END := -3.79
const FAR_END := -14.84
const HALF_GAUGE := 1.82
const RAIL_Y := 6.45
const WOOD := preload("res://scenes/rain_harbor/textures/wood_planks_diff_2k.jpg")
const GRAIN := preload("res://scenes/rain_harbor/textures/wood_planks_nor_gl_2k.jpg")

var _carriage: Node3D
var _head: Node3D
var _frame: StandardMaterial3D
var _yellow: StandardMaterial3D
var _iron: StandardMaterial3D
var _dark: StandardMaterial3D
var _lens: StandardMaterial3D
var _timber: StandardMaterial3D
var _surfaces: Dictionary = {}
var _boxes: Dictionary = {}
var _rounds: Dictionary = {}


func setup() -> void:
	if _carriage != null:
		return
	_materials()
	_build_trestles()
	_build_suspension()
	_finish(self, "Gantry and slings")
	_build_load()
	_finish(self, "Suspended timber", true)

	_carriage = Node3D.new()
	_carriage.name = "Travelling winch"
	add_child(_carriage)
	_build_trolley()
	_finish(_carriage, "Chain drive and yoke")

	_head = Node3D.new()
	_head.name = "Trunnion"
	_carriage.add_child(_head)
	_build_lamp()
	_finish(_head, "Work lamp")
	_boxes.clear()
	_rounds.clear()
	set_depth(LOAD_DEPTH)


func set_depth(depth: float) -> void:
	_carriage.position = Vector3(0.0, LAMP_Y, -depth)
	# The lens faces local -Y. Its axle passes through the light origin.
	_head.rotation.x = atan2(LOAD_DEPTH - depth, LAMP_Y - LOAD_Y)


func _metal(base: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = base
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


func _paint(chip: Color, low: Color, high: Color) -> StandardMaterial3D:
	var mat := _metal(Color.WHITE, 0.39, 0.31)
	var noise := FastNoiseLite.new()
	noise.seed = 37489
	noise.frequency = 0.081
	noise.fractal_octaves = 5
	var finish := NoiseTexture2D.new()
	finish.width = 256
	finish.height = 256
	finish.seamless = true
	finish.noise = noise
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.202, 0.244, 0.78])
	ramp.colors = PackedColorArray([Color("291d19"), chip, low, high])
	finish.color_ramp = ramp
	mat.albedo_texture = finish
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(1.2, 0.72, 1.2)
	return mat


func _materials() -> void:
	_frame = _paint(Color("865637"), Color("243537"), Color("5a726f"))
	_yellow = _paint(Color("7e4729"), Color("bb6914"), Color("ffd34e"))
	_iron = _metal(Color("a5a49b"), 0.31, 0.72)
	_dark = _metal(Color("212628"), 0.48, 0.21)
	_lens = _metal(Color("fff4d2"), 0.2, 0.03)
	_lens.emission_enabled = true
	_lens.emission = Color("ffcc76")
	_lens.emission_energy_multiplier = 5.4
	_timber = _metal(Color("cca781"), 0.42, 0.0)
	_timber.albedo_texture = WOOD
	_timber.normal_enabled = true
	_timber.normal_texture = GRAIN
	_timber.normal_scale = 0.55
	_timber.uv1_triplanar = true
	_timber.uv1_scale = Vector3(0.44, 0.44, 0.44)


# Batch by material and moving assembly instead of keeping separate drawables
# for all the flanges, axle journals, lamp rings and fasteners.
func _append(piece: PrimitiveMesh, mat: Material, at: Vector3, axes: Basis) -> void:
	var batch := _surfaces.get(mat) as SurfaceTool
	if batch == null:
		batch = SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		_surfaces[mat] = batch
	batch.append_from(piece, 0, Transform3D(axes, at))


func _finish(parent: Node3D, label: String, cast: bool = false) -> void:
	var mesh := ArrayMesh.new()
	for mat in _surfaces:
		var batch := _surfaces[mat] as SurfaceTool
		batch.set_material(mat)
		batch.commit(mesh)
	var item := MeshInstance3D.new()
	item.name = label
	item.mesh = mesh
	if not cast:
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	_surfaces.clear()


func _box(at: Vector3, dims: Vector3, mat: Material, axes: Basis = Basis.IDENTITY) -> void:
	var piece := _boxes.get(dims) as BoxMesh
	if piece == null:
		piece = BoxMesh.new()
		piece.size = dims
		_boxes[dims] = piece
	_append(piece, mat, at, axes)


func _rod(a: Vector3, b: Vector3, radius: float, mat: Material, sides: int = 10, top: float = -1.0) -> void:
	var span := b - a
	var key := Vector4(radius, top, span.length(), float(sides))
	var piece := _rounds.get(key) as CylinderMesh
	if piece == null:
		piece = CylinderMesh.new()
		piece.bottom_radius = radius
		piece.top_radius = radius if top < 0.0 else top
		piece.height = span.length()
		piece.radial_segments = sides
		piece.rings = 0
		_rounds[key] = piece
	_append(piece, mat, (a + b) * 0.5, Basis(Quaternion(Vector3.UP, span.normalized())))


func _build_trestles() -> void:
	for z: float in [NEAR_END, FAR_END]:
		# A deep welded I-beam spans the pier. Keep the side view open below it.
		_box(Vector3(0, 6.68, z), Vector3(3.95, 0.215, 0.036), _frame)
		for y: float in [6.568, 6.793]:
			_box(Vector3(0, y, z), Vector3(3.99, 0.025, 0.186), _frame)
		for side: float in [-1.0, 1.0]:
			var x := -0.97 if side < 0 and z == NEAR_END else HALF_GAUGE * side
			_box(Vector3(x, 3.27, z), Vector3(0.128, 6.57, 0.14), _frame)
			_box(Vector3(x, 0.03, z), Vector3(0.316, 0.066, 0.332), _iron)
			_box(Vector3(x, 0.23, z), Vector3(0.167, 0.355, 0.18), _frame)
			for dx: float in [-0.119, 0.119]:
				for dz: float in [-0.12, 0.12]:
					_rod(Vector3(x+dx, 0.061, z+dz), Vector3(x+dx, 0.095, z+dz), 0.023, _iron, 6)
			for y: float in [0.495, 0.66, 5.97, 6.523]:
				_box(Vector3(x, y, z), Vector3(0.155, 0.077, 0.166), _yellow if y < 1 else _iron)
			_rod(Vector3(x, 5.98, z), Vector3(side*1.2, 6.59, z), 0.042, _frame)
			_box(Vector3(0, RAIL_Y, z+0.235*side), Vector3(0.262, 0.249, 0.058), _yellow)
	# Centre track with a polished lower flange for the trolley wheels.
	var span := NEAR_END - FAR_END + 0.74
	_box(Vector3(0, RAIL_Y, -LOAD_DEPTH), Vector3(0.048, 0.185, span), _frame)
	_box(Vector3(0, RAIL_Y+0.096, -LOAD_DEPTH), Vector3(0.18, 0.023, span), _frame)
	_box(Vector3(0, RAIL_Y-0.094, -LOAD_DEPTH), Vector3(0.209, 0.027, span), _iron)
	_box(Vector3(-0.119, RAIL_Y+0.027, -LOAD_DEPTH), Vector3(0.043, 0.066, span), _dark)


func _build_suspension() -> void:
	for s: float in [-1.0, 1.0]:
		var x := 0.79 * s
		_box(Vector3(x, 6.51, -LOAD_DEPTH), Vector3(0.081, 0.099, 11.22), _frame)
		for end: float in [-1.0, 1.0]:
			var z := -LOAD_DEPTH + end * 1.132
			_box(Vector3(x, 6.501, z), Vector3(0.136, 0.153, 0.158), _iron)
			var high := Vector3(x, 6.44, z)
			var low := Vector3(0.489*s, LOAD_Y+0.048, z)
			_rod(low, high, 0.009, _iron, 8)
			_rod(low, low.lerp(high, 0.038), 0.022, _dark)
			_rod(high.lerp(low, 0.051), high, 0.025, _dark)
			_box(low, Vector3(0.049, 0.066, 0.084), _iron)


func _build_load() -> void:
	# The weathered core is solid. The four protective edge irons define the
	# exact 1.14 x 2.55 m silhouette, including the corner straps.
	var mid := Vector3(0, LOAD_Y, -LOAD_DEPTH)
	_box(mid, Vector3(1.092, 0.064, 2.495), _timber)
	for s: float in [-1.0, 1.0]:
		# Rolled lips soften the long edges and catch grazing light from below.
		_box(mid+Vector3(0.554*s, 0, 0), Vector3(0.032, 0.059, 2.49), _frame)
		_box(mid+Vector3(0.55*s, 0, 0), Vector3(0.024, 0.073, 2.49), _frame)
		for f: float in [-1.0, 1.0]:
			var lip := mid + Vector3(0.562*s, 0.029*f, 0)
			_rod(lip+Vector3.FORWARD*1.241, lip+Vector3.BACK*1.241, 0.008, _iron, 12)
		_box(mid+Vector3(0, 0, 1.257*s), Vector3(1.14, 0.075, 0.036), _yellow)
		_box(mid+Vector3(0, 0, 1.132*s), Vector3(1.138, 0.08, 0.136), _yellow)
		for i in range(-3, 4):
			var offset := Vector3(i*0.144, 0, 1.132*s)
			_box(mid+offset, Vector3(0.053, 0.082, 0.13), _dark, Basis(Vector3.UP, 0.46))
		for a: float in [-1.0, 1.0]:
			_box(mid+Vector3(a*0.549, 0, 1.143*s), Vector3(0.042, 0.084, 0.252), _yellow)
			for f: float in [-1.0, 1.0]:
				var bolt := mid + Vector3(0.489*a, f*0.038, 1.132*s)
				_rod(bolt, bolt+Vector3.UP*f*0.009, 0.019, _iron, 6)
		# Recessed rain-darkened board joints read from underneath as well.
		for x: float in [-0.32, -0.11, 0.106, 0.328]:
			_box(mid+Vector3(x, 0.032*s, 0), Vector3(0.004, 0.002, 2.475), _dark)


func _build_trolley() -> void:
	# Travelling axle and wheel pairs embrace the lower flange of the I-beam.
	_box(Vector3(0, 0.513, 0), Vector3(0.484, 0.129, 0.56), _yellow)
	_box(Vector3(0, 0.431, 0), Vector3(0.41, 0.055, 0.445), _frame)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(s*0.151, 0.621, 0), Vector3(0.048, 0.235, 0.47), _frame)
		for end: float in [-1.0, 1.0]:
			var z := end*0.184
			_rod(Vector3(0.04*s, 0.745, z), Vector3(0.107*s, 0.745, z), 0.077, _dark, 18)
			_rod(Vector3(0.106*s, 0.745, z), Vector3(0.186*s, 0.745, z), 0.035, _iron, 12)
		var x := 0.263*s
		_box(Vector3(x, 0.211, 0), Vector3(0.044, 0.534, 0.122), _yellow)
		_box(Vector3(x*0.9, 0.456, 0), Vector3(0.099, 0.121, 0.171), _iron)
		_rod(Vector3(x*0.48, 0, 0), Vector3(x*1.12, 0, 0), 0.074, _frame, 20)
		_rod(Vector3(x*1.12, 0, 0), Vector3(x*1.195, 0, 0), 0.046, _iron, 6)
	# A flexible loop feeds the swivel from the insulated pickup.
	var path := PackedVector3Array([
		Vector3(-0.119, 0.781, 0.298), Vector3(-0.24, 0.714, 0.345),
		Vector3(-0.31, 0.551, 0.323), Vector3(-0.32, 0.31, 0.27),
		Vector3(-0.313, 0.115, 0.18), Vector3(-0.295, 0.057, 0.078),
		Vector3(-0.275, 0.035, 0.0)])
	for i in range(1, path.size()):
		_rod(path[i-1], path[i], 0.014, _dark, 8)


func _build_lamp() -> void:
	# Turned reflector, cooling ribs, porcelain surround and luminous opal lens.
	_ring(-0.082, 0.034, 0.224, 0.186, _yellow)
	_ring(0.034, 0.183, 0.186, 0.134, _yellow)
	_ring(0.183, 0.239, 0.135, 0.118, _frame)
	for i in 4:
		var y := 0.191 + 0.016*i
		_ring(y, y+0.008, 0.148, 0.148, _dark)
	_ring(0.239, 0.286, 0.101, 0.082, _iron)
	_ring(-0.097, -0.072, 0.236, 0.238, _dark)
	_ring(-0.115, -0.096, 0.232, 0.235, _yellow)
	_ring(-0.119, -0.114, 0.21, 0.219, _iron)
	_ring(-0.132, -0.119, 0.186, 0.206, _lens)
	for i in 8:
		var angle := i * TAU / 8.0
		var offset := Vector3(cos(angle), 0, sin(angle)) * 0.218
		_rod(offset+Vector3.DOWN*0.112, offset+Vector3.DOWN*0.124, 0.009, _iron, 6)


func _ring(bottom: float, top: float, r0: float, r1: float, mat: Material) -> void:
	_rod(Vector3.UP*bottom, Vector3.UP*top, r0, mat, 36, r1)

extends Node3D
## Salvaged slat crates and a cork float line, batched by finish.
var batches := {}
var random := RandomNumberGenerator.new()


func _ready() -> void:
	random.seed = 941
	var board := _finish("c5aa91",0.48)
	board.albedo_texture = preload("res://scenes/rain_harbor/textures/wood_planks_diff_2k.jpg")
	board.uv1_triplanar = true
	board.uv1_scale = Vector3(0.48,0.62,0.45)
	var metal := _finish("65544a",0.37)
	metal.metallic = 0.74
	var rope := _finish("ab9265",0.83)
	var chalk := _finish("d0c5ad",0.35)
	var orange := _finish("ad451a",0.31)
	for layout: Vector4 in [Vector4(-4.05,0,1.13,0.09),Vector4(-4.11,0.37,1.16,-0.13),Vector4(-3.25,0,1.04,-0.18)]:
		var pivot := Transform3D(Basis(Vector3.UP,layout.w),Vector3(layout.x,layout.y,-layout.z))
		for x: float in [-0.323,0.323]:
			for z: float in [-0.214,0.214]:
				_plank(pivot,Vector3(x,0.185,z),Vector3(0.044,0.37,0.044),board)
				for i in 4:
					_plank(pivot,Vector3(x,0.052+i*0.087,z*1.251),Vector3(0.012,0.012,0.009),metal)
		for i in 4:
			var y := 0.052+i*0.087
			for side: float in [-1.0,1.0]:
				_plank(pivot,Vector3(0,y,side*0.251),Vector3(0.746,0.075,0.027),board)
				_plank(pivot,Vector3(0.359*side,y,0),Vector3(0.026,0.075,0.474),board)
		_plank(pivot,Vector3(0,0.027,0),Vector3(0.69,0.039,0.45),board)
		for side: float in [-1.0,1.0]:
			_plank(pivot,Vector3(0,0.351,side*0.235),Vector3(0.751,0.038,0.06),board)
	# An uneven coil hangs from a single hook on the shed.
	var hook := Vector3(-3.00,1.18,-1.65)
	_rod(hook,hook+Vector3.FORWARD*0.22,0.016,metal)
	for turn in 6:
		var pts := PackedVector3Array()
		for i in 33:
			var a := i*TAU/32.0
			var r := 0.26+0.014*turn
			pts.append(hook+Vector3(0.109*sin(a)+0.01*sin(2*a+turn),r*(cos(a)-1),0.012+0.019*turn))
			if i > 0:
				_rod(pts[i-1],pts[i],0.010,rope)
	for k in 5:
		var offset := Vector3(-3.50+0.122*k,0.35+random.randf_range(-0.028,0.025),-1.06)
		var buoy := SphereMesh.new()
		buoy.radius = 0.063
		buoy.height = 0.157
		buoy.radial_segments = 14
		buoy.rings = 8
		_batch(buoy,orange if k%2 == 0 else chalk,Transform3D(Basis(Vector3.BACK,0.39*k),offset))
	var mesh := ArrayMesh.new()
	for mat in batches:
		var batch := batches[mat] as SurfaceTool
		batch.set_material(mat)
		batch.commit(mesh)
	var props := MeshInstance3D.new()
	props.mesh = mesh
	props.layers = 8
	add_child(props)
	batches.clear()


func _finish(tint: String,roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(tint)
	m.roughness = roughness
	return m


func _batch(src: PrimitiveMesh,mat: Material,pose: Transform3D) -> void:
	if not batches.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		batches[mat] = st
	batches[mat].append_from(src,0,pose)


func _plank(parent: Transform3D,pos: Vector3,extent: Vector3,mat: Material) -> void:
	var slat := BoxMesh.new()
	slat.size = extent
	_batch(slat,mat,parent*Transform3D(Basis.IDENTITY,pos))


func _rod(a: Vector3,b: Vector3,r: float,mat: Material) -> void:
	var tube := CylinderMesh.new()
	tube.top_radius = r
	tube.bottom_radius = r
	tube.radial_segments = 7
	tube.rings = 0
	tube.height = a.distance_to(b)
	_batch(tube,mat,Transform3D(Basis(Quaternion(Vector3.UP,(b-a).normalized())),(a+b)*0.5))

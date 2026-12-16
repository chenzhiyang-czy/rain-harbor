extends Node
## A second, half-resolution view of above-deck geometry. The mirrored basis
## reverses X to keep a right-handed camera. The deck shader undoes that flip.
var view := SubViewport.new()
var mirror := Camera3D.new()
var material: ShaderMaterial


func setup(deck: ShaderMaterial) -> void:
	material = deck
	view.name = "Rainwater"
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.transparent_bg = false
	view.size = Vector2i(640,360)
	add_child(view)
	view.world_3d = get_viewport().world_3d
	mirror.cull_mask = 2 | 8
	mirror.far = 240.0
	view.add_child(mirror)
	mirror.make_current()
	deck.set_shader_parameter("reflection",view.get_texture())


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var enabled := is_instance_valid(camera) and camera.global_position.y > 0.08 and (camera.cull_mask & 2) != 0
	material.set_shader_parameter("mirror_active",enabled)
	if not enabled:
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var target := Vector2i(viewport_size * minf(0.5, 832.0/viewport_size.x))
	if target.x < 2 or target.y < 2:
		return
	if target != view.size:
		view.size = target
	mirror.keep_aspect = camera.keep_aspect
	mirror.fov = camera.fov
	var transform := camera.global_transform
	var flip := Vector3(1,-1,1)
	mirror.global_transform = Transform3D(Basis(-transform.basis.x*flip,transform.basis.y*flip,
		transform.basis.z*flip), transform.origin*flip)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _exit_tree() -> void:
	material.set_shader_parameter("reflection", null)

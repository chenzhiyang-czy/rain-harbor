extends SceneTree
## Godot viewport QA, no image editing or input capture.
var level
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path('res://../checks/shots'))
	_run.call_deferred()

func _save(label: String, count := 18) -> void:
	for f in count:
		await process_frame
		if not DisplayServer.window_can_draw():
			RenderingServer.force_draw(false)
	RenderingServer.force_draw(false)
	var frame := root.get_texture().get_image()
	var filename := ProjectSettings.globalize_path("res://../checks/shots/" + label + ".png")
	print("FRAME ",label, " ",frame.get_size()," fps=", Engine.get_frames_per_second()," draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	if frame.save_png(filename) != OK:
		push_error("Could not write " + filename)
		quit(1)

func _run() -> void:
	level = load("res://scenes/rain_harbor/harbor.tscn").instantiate()
	root.add_child(level)
	await _save("entry",45)
	level.started = true
	level.stopped = true
	level._refresh()
	await _save("pause",34)
	level.hud._switch("guide")
	await _save("guide",36)
	level.hud._switch("options")
	await _save("options",35)
	level.hud._switch("restart")
	await _save("confirm",16)
	level.stopped = false
	level.player.teleport(Vector3(0,0.002,-1.75),0,-0.27)
	level._refresh()
	await _save("first")
	level.inspecting = true
	level.bridge.show_rays(true)
	level.overhead.make_current()
	level.marker.visible = true
	level.marker.position = Vector3(0,0.09,-1.75)
	level.bridge.set_depth(12.42)
	level._refresh()
	await _save("side")
	level.inspecting = false
	level.bridge.show_rays(false)
	level.marker.visible = false
	level.player.camera.make_current()
	level._refresh()
	await _save("cross")
	level.player.teleport(Vector3(0,0.002,-9.315),0,-0.33)
	level.checkpoint = 1
	level.bridge.set_depth(6.21)
	await _save("far")
	level.player.set_flashlight(true)
	await _save("flash")
	level.hud.show_event("已抵达对岸",true)
	await _save("arrived",24)
	level.queue_free()
	level = null
	for i in 6:
		await process_frame
	quit(0)

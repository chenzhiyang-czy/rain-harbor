extends SceneTree
## Fixed, HUD-free comparisons. No live profile, no player input.
var scene

func _initialize() -> void:
	_run.call_deferred()

func _shot(id: String, feet: Vector3, yaw: float, pitch: float) -> void:
	scene.player.teleport(feet, yaw, pitch)
	for i in 55:
		await process_frame
	RenderingServer.force_draw(false)
	var path := ProjectSettings.globalize_path("res://../checks/polish/")
	DirAccess.make_dir_recursive_absolute(path)
	var image := root.get_texture().get_image()
	if image.save_png(path + id + ".png") != OK:
		quit(1)
	print(id, " ", Engine.get_frames_per_second(), " FPS")

func _run() -> void:
	scene = load("res://scenes/rain_harbor/harbor.tscn").instantiate()
	scene.hosted = true
	root.add_child(scene)
	await _shot("pier",scene.SPAWN,-0.023,-0.065)
	await _shot("shed",Vector3(-1.18,0.01,1.64),0.48,-0.12)
	await _shot("gear",Vector3(0.29,0.01,1.9),-0.55,-0.49)
	scene.bridge.set_depth(12.42)
	await _shot("bridge",Vector3(0,0.01,-1.75),0,-0.27)
	scene.queue_free()
	for i in 8:
		await process_frame
	quit(0)

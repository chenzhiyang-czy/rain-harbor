extends SceneTree
## Render the actual menu and camera views without overwriting the player's data.
var home
var folder: String
var user_prefix: String

func _initialize() -> void:
	_run.call_deferred()


func _step(count: int) -> void:
	for i in count:
		await process_frame


func _save(label: String, wait := 18) -> void:
	await _step(wait)
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	print("FRAME ",label," ",image.get_size()," ",Engine.get_frames_per_second()," fps")
	if image.save_png(folder.path_join(label+".png")) != OK:
		quit(1)


func _view(id: int) -> void:
	home._change("maps",id)
	while home.busy:
		await process_frame


func _run() -> void:
	folder = ProjectSettings.globalize_path("res://../checks/home/frames")
	DirAccess.make_dir_recursive_absolute(folder)
	user_prefix = "user://qa_views_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	home = load("res://home/main.tscn").instantiate()
	home.prefs = load("res://core/preferences.gd").new(user_prefix+".prefs")
	home.progress = load("res://core/run_save.gd").new(user_prefix+".progress")
	root.add_child(home)
	await _save("title",48)
	await _save("title_motion",45)
	home._switch("options")
	await _save("options",24)
	home.back()
	await _view(0)
	await _save("harbor")
	await _view(1)
	await _save("pass")
	home._change("play",1)
	while home.busy:
		await process_frame
	await _save("ski")
	home.level._view(true)
	await _save("overview")
	home.level._command("pause")
	await _save("pause")
	home.level.hud._switch("guide")
	await _save("guide",32)
	home.level.hud.back()
	home.level._command("leave")
	while home.busy:
		await process_frame
	await _save("resume")
	home.queue_free()
	await _step(15)
	for ext in [".prefs",".progress"]:
		if FileAccess.file_exists(user_prefix+ext):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(user_prefix+ext))
	quit(0)

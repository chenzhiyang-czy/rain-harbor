extends SceneTree
## Reproduce the menu-to-game journey with Godot Movie Maker at 30 fps.
## Render to a folder outside res://. The player profile is always isolated.

var home
var scratch: String


func _initialize() -> void:
	_run.call_deferred()


func _hold(frames: int) -> void:
	for i in frames:
		await process_frame


func _press(id: String) -> void:
	var action := home.find_child(id,true,false) as BaseButton
	assert(is_instance_valid(action) and action.is_visible_in_tree())
	action.grab_focus()
	await _hold(7)
	action.pressed.emit()
	await _hold(2)
	while home.busy:
		await process_frame


func _key(key: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.physical_keycode = key
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _run() -> void:
	scratch = "user://capture_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	home = load("res://home/main.tscn").instantiate()
	home.prefs = load("res://core/preferences.gd").new(scratch+".prefs")
	home.progress = load("res://core/run_save.gd").new(scratch+".progress")
	root.add_child(home)
	await _hold(125)
	await _press("Choose")
	await _hold(75)
	await _press("HighPass")
	await _hold(76)
	await _press("RainHarbor")
	await _hold(43)
	await _press("Enter")
	await _hold(35)
	_key(KEY_W,true)
	await _hold(102)
	_key(KEY_W,false)
	await _hold(16)
	home.queue_free()
	await _hold(6)
	for ext in [".prefs",".progress"]:
		if FileAccess.file_exists(scratch+ext):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch+ext))
	quit(0)

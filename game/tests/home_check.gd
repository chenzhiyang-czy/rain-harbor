extends SceneTree
## godot --headless --path game --script res://tests/home_check.gd
## Go through the home screen, map preview and in-game pause menu as a player.

const Home := preload("res://home/main.tscn")
const Preferences := preload("res://core/preferences.gd")
const RunSave := preload("res://core/run_save.gd")
const HARBOR := "rain_harbor"
const PASS := "high_pass"
var home
var _files: Array[String] = []
var _finished := false


func _initialize() -> void:
	_run.call_deferred()
	create_timer(35.0).timeout.connect(_finish.bind("Timed out waiting for the home screen"))


func _finish(reason := "") -> void:
	if _finished:
		return
	_finished = true
	if not reason.is_empty():
		push_error("Home check failed: %s (page %s)" % [reason, home.page if home else "unavailable"])
	# Let the level's exit-time save and the music shutdown finish before cleanup.
	if is_instance_valid(home):
		home.queue_free()
	await _frames(12)
	for path in _files:
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
			reason = "Failed to clean temporary profile"
			push_error(reason)
	if reason.is_empty():
		print("PASS: title, both map previews, blocked input, enter, pause, home, continue and restored lamp")
	quit(0 if reason.is_empty() else 1)


func _frames(count := 8) -> void:
	for _i in count:
		await physics_frame


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _move_and_adjust() -> void:
	_key(KEY_W, true)
	_key(KEY_E, true)
	await _frames(14)
	_key(KEY_W, false)
	_key(KEY_E, false)
	await _frames(10)


func _button(id: String) -> BaseButton:
	for item: BaseButton in root.find_children(id, "BaseButton", true, false):
		if item.is_visible_in_tree() and not item.disabled:
			return item
	return null


func _center(item: BaseButton) -> Vector2:
	return item.get_global_transform_with_canvas() * (item.size * 0.5)


func _click(id: String) -> bool:
	var item := _button(id)
	if not item:
		_finish("Missing visible button " + id)
		return false
	var p := _center(item)
	if not root.get_visible_rect().has_point(p):
		_finish("Off-screen button " + id)
		return false
	var motion := InputEventMouseMotion.new()
	motion.position = p
	motion.global_position = p
	root.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = p
		event.global_position = p
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.pressed = down
		root.push_input(event, true)
	await _frames()
	return true


func _preview(id: String) -> bool:
	if home.page != "maps" or not is_instance_valid(home.level) or home.level.map_id != id:
		_finish("Expected preview for " + id)
		return false
	var level = home.level
	var feet: Vector3 = level.player.global_position
	var lamp: float = level.bridge.depth
	await _move_and_adjust()
	if (level.started or level.player.active or not feet.is_equal_approx(level.player.global_position)
			or not is_equal_approx(lamp, level.bridge.depth)):
		_finish("W/E changed the preview for " + id)
		return false
	print("Preview %s: player and lamp locked" % id)
	return true


func _enter() -> bool:
	var item := _button("Enter")
	if not item or _center(item).x <= root.get_visible_rect().get_center().x or _center(item).y <= root.get_visible_rect().get_center().y:
		_finish("Missing lower-right Enter button")
		return false
	if not await _click("Enter"):
		return false
	if (home.page != "play" or not is_instance_valid(home.level) or home.level.map_id != HARBOR
			or not home.level.started or not home.level.player.active or home.level.stopped):
		_finish("Enter did not start the selected map")
		return false
	return true


func _run() -> void:
	var prefix := "user://home_check_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var prefs_path := prefix + "_prefs.cfg"
	var save_path := prefix + "_progress.cfg"
	for path in [prefs_path, save_path]:
		if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
			_finish("Temporary profile path already exists")
			return
	_files.assign([prefs_path, save_path])
	home = Home.instantiate()
	home.instant = true
	home.prefs = Preferences.new(prefs_path)
	home.progress = RunSave.new(save_path)
	root.add_child(home)
	await _frames()
	if home.page != "title" or not _button("Choose") or not _button("Options") or not _button("Quit"):
		_finish("Incomplete initial menu")
		return
	if not await _click("Choose") or not await _preview(HARBOR):
		return
	if not await _click("HighPass") or not await _preview(PASS):
		return
	if not await _click("RainHarbor") or not await _preview(HARBOR):
		return
	if not await _click("Back"):
		return
	if home.page != "title" or home.progress.has_run(HARBOR) or home.progress.has_run(PASS):
		_finish("Back failed or preview created a run")
		return
	if not await _click("Choose") or not await _preview(HARBOR) or not await _enter():
		return
	var feet: Vector3 = home.level.player.global_position
	var lamp: float = home.level.bridge.depth
	await _move_and_adjust()
	var moved_lamp: float = home.level.bridge.depth
	if home.level.player.global_position.z >= feet.z - 0.1 or moved_lamp <= lamp + 0.1:
		_finish("The same W/E input did not take effect in play")
		return
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await _frames()
	if not home.level.stopped or home.level.player.active or home.level.hud.page != "pause":
		_finish("Escape did not reach the level pause menu")
		return
	if not await _click("Leave") or not await _click("Confirm"):
		return
	if home.page != "title" or home.level != null:
		_finish("Confirmed leave did not unload the level and return home")
		return
	var saved := RunSave.new(save_path)
	saved.load_saved()
	if not saved.has_run(HARBOR) or saved.has_run(PASS) or not is_equal_approx(saved.depth(HARBOR), moved_lamp):
		_finish("Wrong map or lamp saved after leaving")
		return
	if not await _click("Continue") or not await _preview(HARBOR) or not await _enter():
		return
	if not is_equal_approx(home.level.bridge.depth, moved_lamp):
		_finish("Continue did not restore the saved lamp")
		return
	_finish()

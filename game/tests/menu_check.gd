extends SceneTree
## godot --headless --path game --script res://tests/menu_check.gd
## Real HUD, real input routing, isolated settings. Never touch the player's save.

const Harbor := preload("res://scenes/rain_harbor/harbor.tscn")
const Preferences := preload("res://core/preferences.gd")
var level
var hud
var settings_file := ""
var failed := false


func _initialize() -> void:
	_run.call_deferred()
	create_timer(18.0).timeout.connect(_fail.bind("Menu check timed out"))


func _finalize() -> void:
	if not settings_file.is_empty() and FileAccess.file_exists(settings_file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_file))


func _fail(reason: String) -> void:
	if not failed:
		failed = true
		push_error("Menu check failed: %s (page %s)" % [reason, hud.page if hud else "unavailable"])
		quit(1)


func _frames(count: int = 2) -> void:
	for _i in count:
		await physics_frame


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _check_page(page: String) -> void:
	if hud.page != page:
		_fail("Expected page '%s'" % page)
	elif page == "play" and (not level.started or level.stopped or not level.player.active):
		_fail("Gameplay has not resumed")
	elif page != "play" and level.player.active:
		_fail("Player active while menu is open")


func _click(id: String, next_page: String, ratio := 0.5) -> void:
	var control := hud.find_child(id, true, false) as Control
	if control == null or not control.is_visible_in_tree():
		_fail("Missing or hidden control: " + id)
		return
	var rect := control.get_global_rect()
	var p := rect.position + rect.size * Vector2(ratio, 0.5)
	if not root.get_visible_rect().has_point(p):
		_fail("Control offscreen: %s at %s" % [id, p])
		return
	var move := InputEventMouseMotion.new()
	move.position = p
	move.global_position = p
	root.push_input(move, true)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.position = p
		event.global_position = p
		event.pressed = pressed
		root.push_input(event, true)
	await _frames()
	_check_page(next_page)


func _settings() -> void:
	await _click("Options", "options")
	await _click("volume", "options", 0.34)
	await _click("sensitivity", "options", 0.76)
	for id: String in ["muted", "bob", "aim"]:
		await _click(id, "options")
	var prefs: Preferences = level.prefs
	if prefs.volume >= 80 or prefs.sensitivity <= 115 or not prefs.muted or prefs.aim or prefs.bob:
		_fail("Sliders and toggles did not update all five preferences")
		return
	var saved := Preferences.new(settings_file)
	saved.load_saved()
	if not saved.save_ok or not FileAccess.file_exists(settings_file):
		_fail("Settings were not saved to the temporary profile")
		return
	for key: String in Preferences.DEFAULTS:
		if saved.get(key) != prefs.get(key):
			_fail("Saved preference mismatch: " + key)
			return
	_tap(KEY_ESCAPE)
	await _frames()
	_check_page("title")
	print("Settings: five modified preferences reloaded from an isolated profile")


func _pause_checks() -> void:
	_tap(KEY_H)
	_tap(KEY_ESCAPE)
	await _frames()
	_check_page("pause")
	if not level.stopped or not hud.hud_hidden:
		_fail("H and Esc did not hide gameplay overlays and open pause")
		return
	_tap(KEY_H)
	await _click("Guide", "guide")
	level.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames()
	_check_page("guide")
	_tap(KEY_ESCAPE)
	await _frames()
	_check_page("pause")
	await _click("Options", "options")
	await _click("Defaults", "options")
	var reset := Preferences.new(settings_file)
	reset.load_saved()
	for key: String in Preferences.DEFAULTS:
		if reset.get(key) != Preferences.DEFAULTS[key] or level.prefs.get(key) != Preferences.DEFAULTS[key]:
			_fail("Defaults did not restore " + key)
			return
	_tap(KEY_ESCAPE)
	await _frames()
	_check_page("pause")
	var pos: Vector3 = level.player.global_position
	var depth: float = level.bridge.depth
	_key(KEY_W, true)
	_key(KEY_E, true)
	await _frames(10)
	_key(KEY_W, false)
	_key(KEY_E, false)
	if not pos.is_equal_approx(level.player.global_position) or not is_equal_approx(depth, level.bridge.depth):
		_fail("Movement or lamp input leaked through pause")
		return
	await _click("Resume", "play")
	if hud.hud_hidden:
		_tap(KEY_H)
	print("Pause: H, guide, settings, Esc back, defaults, blocked W/E, resume")


func _run() -> void:
	var path := "user://menu_check_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
		_fail("Temporary profile path is already in use")
		return
	settings_file = path
	level = Harbor.instantiate()
	level.prefs = Preferences.new(settings_file)
	root.add_child(level)
	hud = level.hud
	await _frames(4)
	_check_page("title")
	_tap(KEY_H)
	await _click("Quit", "quit")
	await _click("Cancel", "title")
	await _settings()
	await _click("Start", "play")
	await _frames(8)
	# Show that the same held input changes both the player and the lamp in gameplay.
	var spawn: Vector3 = level.player.global_position
	var initial_depth: float = level.bridge.depth
	_key(KEY_W, true)
	_key(KEY_E, true)
	await _frames(14)
	_key(KEY_W, false)
	_key(KEY_E, false)
	await _frames(10)
	if level.player.global_position.z > spawn.z - 0.1 or level.bridge.depth < initial_depth + 0.1:
		_fail("W and E had no effect in gameplay")
		return
	await _pause_checks()
	_tap(KEY_R)
	await _frames()
	_check_page("restart")
	_tap(KEY_ESCAPE)
	await _frames()
	_check_page("pause")
	_tap(KEY_ESCAPE)
	await _frames()
	_check_page("play")
	if level.bridge.depth <= initial_depth:
		_fail("Opening a retry prompt reset the puzzle before confirmation")
		return
	_tap(KEY_SPACE)
	await _frames()
	if not level.inspecting:
		_fail("Space did not activate the side camera")
		return
	await _click("Pause", "pause")
	await _click("Restart", "restart")
	await _click("Cancel", "pause")
	if not level.inspecting or level.bridge.depth < initial_depth + 0.1:
		_fail("Cancelling retry changed the puzzle state")
		return
	await _click("Restart", "restart")
	await _click("Confirm", "play")
	await _frames(7)
	if level.inspecting or level.checkpoint != 0 or not is_equal_approx(level.bridge.depth, initial_depth) or level.player.global_position.distance_to(spawn) > 0.05:
		_fail("Confirmed restart did not restore spawn, camera and lamp")
		return
	_tap(KEY_ESCAPE)
	await _frames()
	await _click("Leave", "leave")
	_tap(KEY_ESCAPE)
	await _frames()
	_check_page("pause")
	await _click("Leave", "leave")
	await _click("Confirm", "title")
	if level.started or level.stopped:
		_fail("Returning to title left gameplay running")
		return
	_tap(KEY_ENTER)
	await _frames()
	_check_page("play")
	if not failed:
		# Give the dummy audio driver time to release the looping harbour streams.
		level.queue_free()
		await _frames(9)
		print("PASS: menu clicks, keyboard navigation, saved settings, pause, retry and title return")
		quit(0)

extends SceneTree
## godot --headless --path game --script res://tests/preferences_check.gd

const Preferences := preload("res://core/preferences.gd")

var _failures := 0
var _changes := 0


func _check(condition: bool, reason: String) -> void:
	if not condition:
		_failures += 1
		push_error("Preferences check failed: " + reason)


func _initialize() -> void:
	var path := "user://preferences_check_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
		push_error("Refusing to overwrite existing preferences test path")
		quit(1)
		return
	_run(path)
	if FileAccess.file_exists(path):
		_check(DirAccess.remove_absolute(path) == OK, "temporary preferences cleanup")
	if _failures == 0:
		print("Preferences check passed.")
	quit(0 if _failures == 0 else 1)


func _run(path: String) -> void:
	var prefs := Preferences.new(path)
	prefs.changed.connect(func(): _changes += 1)
	prefs.load_saved()
	_check(prefs.save_ok and not FileAccess.file_exists(path), "first load should not write")
	_check(prefs.volume == 100 and prefs.sensitivity == 100, "initial levels")
	_check(prefs.aim and prefs.bob and not prefs.muted, "initial switches")

	var config := ConfigFile.new()
	config.set_value("unrelated", "locale", "zh_CN")
	config.set_value("play", "future_setting", 17)
	_check(config.save(path) == OK, "create isolated fixture")
	prefs.update("volume", 38.0)
	prefs.update("sensitivity", 155)
	prefs.update("muted", true)
	prefs.update("bob", false)
	prefs.update("aim", false)
	var saved_changes := _changes
	prefs.update("volume", 38)
	prefs.update("unknown_key", 42)
	prefs.update("aim", "invalid")
	_check(prefs.save_ok and _changes == saved_changes and _changes == 6, "change notifications")

	var copy := Preferences.new(path)
	copy.load_saved()
	_check(copy.save_ok and copy.volume == 38 and copy.sensitivity == 155, "saved levels")
	_check(copy.muted and not copy.bob and not copy.aim, "saved switches")
	copy.update("volume", -1)
	copy.update("sensitivity", 999)
	prefs.load_saved()
	_check(prefs.volume == 0 and prefs.sensitivity == 200, "lower volume and upper sensitivity")
	copy.update("volume", 101)
	copy.update("sensitivity", 0)
	prefs.load_saved()
	_check(prefs.volume == 100 and prefs.sensitivity == 25, "upper volume and lower sensitivity")
	copy.update("volume", 58)
	copy.restore_defaults()
	prefs.load_saved()
	_check(prefs.volume == 100 and prefs.sensitivity == 100, "restore levels")
	_check(prefs.aim and prefs.bob and not prefs.muted and prefs.save_ok, "restore switches")
	_check(config.load(path) == OK, "read back after restore")
	_check(config.get_value("unrelated", "locale", "") == "zh_CN", "other sections preserved")
	_check(config.get_value("play", "future_setting", 0) == 17, "unknown keys preserved")

	config.set_value("play", "volume", "broken")
	_check(config.save(path) == OK, "write invalid field to isolated file")
	prefs.load_saved()
	_check(not prefs.save_ok and prefs.volume == 100, "invalid field reported and defaulted")
	prefs.update("volume", 100)
	_check(not prefs.save_ok, "unchanged value must not reset failure state")
	prefs.update("volume", 75)
	_check(prefs.save_ok, "successful save clears previous failure")

	# A regular file cannot be a directory, forcing a harmless write failure.
	var blocked := Preferences.new(path + "/blocked.cfg")
	blocked.update("volume", 51)
	_check(not blocked.save_ok and blocked.volume == 51, "session changes survive a failed save")
	blocked.update("volume", 51)
	_check(not blocked.save_ok, "unchanged value preserves failed save")

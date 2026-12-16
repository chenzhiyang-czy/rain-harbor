extends SceneTree
## godot --headless --path game --script res://tests/run_save_check.gd

const RunSave := preload("res://core/run_save.gd")
const HARBOR := "rain_harbor"
const PASS := "high_pass"
var _failures := 0


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		push_error("Map save check failed: " + label)


func _initialize() -> void:
	var path := "user://run_save_check_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
		push_error("Temporary progress path is already in use")
		quit(1)
		return
	_run(path)
	if FileAccess.file_exists(path):
		_check(DirAccess.remove_absolute(path) == OK, "clean up isolated profile")
	if _failures == 0:
		print("PASS: per-map saves, safe platforms, depth, isolation, invalid data and write failure")
	quit(0 if _failures == 0 else 1)


func _run(path: String) -> void:
	var a := RunSave.new(path)
	var b := RunSave.new(path)
	a.load_saved()
	_check(a.save_ok and not FileAccess.file_exists(path), "first launch is read-only")
	_check(not a.has_run(HARBOR) and a.checkpoint(HARBOR) == 0 and a.depth(HARBOR) == 9.315, "fresh map")
	_check(a.record(HARBOR, 0, 5.15) and a.has_run(HARBOR), "start platform counts as a save")
	_check(not a.has_run(PASS), "no inferred progress on another map")
	b.load_saved()
	_check(b.has_run(HARBOR) and b.depth(HARBOR) == 5.15, "minimum depth persists")
	_check(b.record(PASS, 2, 13.48), "complete second map at maximum depth")
	_check(a.record(HARBOR, 1, 12.42), "update first map from stale instance")
	b.load_saved()
	_check(b.checkpoint(HARBOR) == 1 and b.depth(HARBOR) == 12.42, "latest checkpoint persists")
	_check(b.last_map == HARBOR, "most recently played map survives reopening")
	_check(b.checkpoint(PASS) == 2 and b.depth(PASS) == 13.48, "other map preserved")

	var before := FileAccess.get_file_as_string(path)
	_check(not b.record("other", 1, 9.315) and not b.has_run("other"), "unknown map")
	for stage in [-1, 3]:
		_check(not b.record(PASS, stage, 8.25), "unsafe platform")
	for value in [5.149, 13.481, INF, -INF, NAN]:
		_check(not b.record(PASS, 0, value), "invalid depth")
	_check(not b.save_ok and b.checkpoint(PASS) == 2, "bad input preserves memory")
	_check(FileAccess.get_file_as_string(path) == before, "bad input preserves disk")

	var config := ConfigFile.new()
	_check(config.load(path) == OK, "decode save")
	config.set_value("future_map", "custom", "keep")
	config.set_value(HARBOR, "checkpoint", "1")
	_check(config.save(path) == OK, "write invalid platform fixture")
	a.load_saved()
	_check(not a.save_ok and not a.has_run(HARBOR) and a.checkpoint(PASS) == 2, "discard one bad map only")
	config.set_value(HARBOR, "checkpoint", 0)
	config.set_value(HARBOR, "depth", 17.0)
	_check(config.save(path) == OK, "write invalid depth fixture")
	a.load_saved()
	_check(not a.has_run(HARBOR) and a.depth(HARBOR) == 9.315, "bad depth cannot resume")
	_check(a.record(HARBOR, 0, 9.315) and a.save_ok, "replace bad map with valid new run")
	_check(config.load(path) == OK and config.get_value("future_map", "custom", "") == "keep", "retain unrelated sections")
	_check(a.checkpoint(PASS) == 2, "repair preserves other map")

	config.set_value("meta", "version", 99)
	_check(config.save(path) == OK, "write future version fixture")
	before = FileAccess.get_file_as_string(path)
	b.load_saved()
	_check(not b.save_ok and not b.has_run(HARBOR) and not b.has_run(PASS), "incompatible version")
	_check(not b.record(PASS, 0, 6.21) and FileAccess.get_file_as_string(path) == before, "do not overwrite future save")
	var blocked := RunSave.new(path + "/blocked.cfg")
	_check(not blocked.record(HARBOR, 1, 9.315) and not blocked.save_ok and not blocked.has_run(HARBOR), "write failure")

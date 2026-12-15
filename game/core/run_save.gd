extends RefCounted
## One safe platform and lamp setting per map. Never store an arbitrary player pose.

const VERSION := 1
const MAPS := ["rain_harbor", "high_pass"]
const CENTER := 9.315

var save_ok := true
var last_map := ""
var _path: String
var _runs := {}


func _init(path: String = "user://map_progress.cfg") -> void:
	_path = path


func has_run(map_id: String) -> bool:
	return _runs.has(map_id)


func checkpoint(map_id: String) -> int:
	return _runs[map_id].checkpoint if has_run(map_id) else 0


func depth(map_id: String) -> float:
	return _runs[map_id].depth if has_run(map_id) else CENTER


func _valid(stage: Variant, lamp_depth: Variant) -> bool:
	return (typeof(stage) == TYPE_INT and stage >= 0 and stage <= 2
		and typeof(lamp_depth) in [TYPE_FLOAT, TYPE_INT] and is_finite(lamp_depth)
		and lamp_depth >= 5.15 and lamp_depth <= 13.48)


func _read(data: ConfigFile) -> bool:
	if DirAccess.dir_exists_absolute(_path):
		return false
	if not FileAccess.file_exists(_path):
		return true
	if data.load(_path) != OK:
		return false
	var version: Variant = data.get_value("meta", "version", -1)
	return typeof(version) == TYPE_INT and version == VERSION


func _decode(data: ConfigFile) -> bool:
	_runs.clear()
	last_map = ""
	var intact := true
	for id: String in MAPS:
		if not data.has_section(id):
			continue
		var stage: Variant = data.get_value(id, "checkpoint", -1)
		var lamp: Variant = data.get_value(id, "depth", -1.0)
		if _valid(stage, lamp):
			_runs[id] = {"checkpoint": stage, "depth": float(lamp)}
		else:
			intact = false
	var previous: Variant = data.get_value("meta","last_map","")
	if previous is String and _runs.has(previous):
		last_map = previous
	return intact


func load_saved() -> void:
	_runs.clear()
	last_map = ""
	var data := ConfigFile.new()
	save_ok = _read(data) and _decode(data)


func record(map_id: String, stage: int, lamp_depth: float) -> bool:
	save_ok = false
	if not MAPS.has(map_id) or not _valid(stage, lamp_depth):
		return false
	# Merge with the latest file, including sections this version does not own.
	var data := ConfigFile.new()
	if not _read(data):
		return false
	data.set_value("meta", "version", VERSION)
	data.set_value("meta", "last_map", map_id)
	data.set_value(map_id, "checkpoint", stage)
	data.set_value(map_id, "depth", lamp_depth)
	if not _replace(data):
		return false
	_decode(data)
	save_ok = true
	return true


func _replace(data: ConfigFile) -> bool:
	# A sibling allows a single filesystem rename, keeping the old save on write failure.
	var dest := ProjectSettings.globalize_path(_path)
	var temp := "%s.%d.%d.tmp" % [dest, OS.get_process_id(), Time.get_ticks_usec()]
	if FileAccess.file_exists(temp) or DirAccess.dir_exists_absolute(temp):
		return false
	var encoded := data.encode_to_text()
	var stream := FileAccess.open(temp, FileAccess.WRITE)
	if stream == null:
		return false
	var wrote := stream.store_string(encoded)
	stream.close()
	if wrote and FileAccess.get_file_as_string(temp) == encoded:
		if DirAccess.rename_absolute(temp, dest) == OK:
			return true
	DirAccess.remove_absolute(temp)
	return false

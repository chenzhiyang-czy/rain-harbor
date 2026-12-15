extends RefCounted
## Local play preferences. Tests can supply their own user:// path.

signal changed

const SECTION := "play"
const DEFAULTS := {
	"volume": 100,
	"sensitivity": 100,
	"bob": true,
	"muted": false,
	"aim": true,
}

var volume: int = DEFAULTS.volume
var sensitivity: int = DEFAULTS.sensitivity
var bob: bool = DEFAULTS.bob
var muted: bool = DEFAULTS.muted
var aim: bool = DEFAULTS.aim
var save_ok: bool = true
var _path: String


func _init(path: String = "user://play_preferences.cfg") -> void:
	_path = path


func load_saved() -> void:
	var config := ConfigFile.new()
	var exists := FileAccess.file_exists(_path)
	var result := config.load(_path) if exists else ERR_FILE_NOT_FOUND
	save_ok = not exists or result == OK
	if not save_ok:
		push_warning("Cannot read preferences at %s: %s" % [_path, error_string(result)])
	for key: String in DEFAULTS:
		var value: Variant = config.get_value(SECTION, key, DEFAULTS[key]) if result == OK else DEFAULTS[key]
		var checked: Variant = _validated(key, value, null)
		if checked == null:
			save_ok = false
			checked = DEFAULTS[key]
		set(key, checked)
	changed.emit()


func update(key: String, value: Variant) -> void:
	if not DEFAULTS.has(key):
		return
	var next: Variant = _validated(key, value, get(key))
	if get(key) == next:
		return
	set(key, next)
	_commit()


func restore_defaults() -> void:
	for key: String in DEFAULTS:
		set(key, DEFAULTS[key])
	_commit()


func _validated(key: String, value: Variant, fallback: Variant) -> Variant:
	if key == "volume" or key == "sensitivity":
		if typeof(value) == TYPE_INT or (typeof(value) == TYPE_FLOAT and is_finite(value)):
			if key == "volume":
				return roundi(clampf(value, 0.0, 100.0))
			return roundi(clampf(value, 25.0, 200.0))
	elif typeof(value) == TYPE_BOOL:
		return value
	return fallback


func _commit() -> void:
	# Re-read to retain unrelated keys and never replace a file we cannot parse.
	var config := ConfigFile.new()
	var result := config.load(_path) if FileAccess.file_exists(_path) else ERR_FILE_NOT_FOUND
	if result == OK or result == ERR_FILE_NOT_FOUND:
		for key: String in DEFAULTS:
			config.set_value(SECTION, key, get(key))
		result = config.save(_path)
	save_ok = result == OK
	if not save_ok:
		push_warning("Cannot save preferences at %s: %s" % [_path, error_string(result)])
	# Even on a read-only filesystem changes still apply for this play session.
	changed.emit()

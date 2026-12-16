extends Node
## Original soundscape for Rain Harbor. Add to the scene tree before start().
## Independent players keep the tide and rain running across footsteps and cues.

const RAIN = preload("res://audio/rain.ogg")
const TIDE = preload("res://audio/tide.ogg")
const TIMBER = preload("res://audio/timber.ogg")
const STEPS = [
	preload("res://audio/boot_0.ogg"),
	preload("res://audio/boot_1.ogg"),
	preload("res://audio/boot_2.ogg"),
	preload("res://audio/boot_3.ogg"),
]
const SWITCH = preload("res://audio/switch.ogg")
const CLICK = preload("res://audio/click.ogg")
const CHIME = preload("res://audio/chime.ogg")
const BELL = preload("res://audio/harbor_bell.ogg")

var _muted := false
var _volume := 100
var _started := false
var _beds: Array[AudioStreamPlayer] = []
var _last_step := -1
var _creak_timer: Timer
var _random := RandomNumberGenerator.new()


func start(mountain := false) -> void:
	if _started:
		return
	_started = true
	_random.randomize()
	var ambience: Array = [preload("res://home/wind.ogg")] if mountain else [RAIN, TIDE]
	for stream: AudioStreamOggVorbis in ambience:
		var player := _player(stream, true)
		_beds.append(player)
		player.volume_db = -50.0
		player.play()
		player.stream_paused = _muted or _volume == 0
		create_tween().tween_property(player, "volume_db", -1.5, 1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_creak_timer = Timer.new()
	_creak_timer.one_shot = true
	_creak_timer.timeout.connect(_hull)
	add_child(_creak_timer)
	_creak_timer.start(_random.randf_range(6.0, 12.0))


func set_muted(muted: bool) -> void:
	_muted = muted
	_apply_mix()


func set_volume(percent: int) -> void:
	_volume = clampi(percent, 0, 100)
	_apply_mix()


func _apply_mix() -> void:
	var silent := _muted or _volume == 0
	# Bus 0 is Godot's own master mix, independent of the OS output level.
	AudioServer.set_bus_mute(0, silent)
	if _volume > 0:
		AudioServer.set_bus_volume_db(0, linear_to_db(_volume / 100.0))
	for player in _beds:
		player.stream_paused = silent
	if silent:
		for child in get_children():
			if child is AudioStreamPlayer and not _beds.has(child):
				child.stop()
				child.queue_free()


func step() -> void:
	# No two consecutive steps can use the same impact.
	_last_step = (_last_step + _random.randi_range(1, STEPS.size() - 1)) % STEPS.size()
	_cue(STEPS[_last_step], _random.randf_range(-2.5, -0.8), _random.randf_range(0.935, 1.07))


func toggle_light() -> void:
	_cue(SWITCH, -0.5, _random.randf_range(0.96, 1.04))


func interact() -> void:
	_cue(CLICK, -2.0, _random.randf_range(0.98, 1.02))
	_cue(CHIME, -3.0, 1.0)


func complete() -> void:
	_cue(BELL, -0.5, 1.0)


func _hull() -> void:
	_cue(TIMBER, -2.0, _random.randf_range(0.84, 1.14))
	_creak_timer.start(_random.randf_range(15.0, 34.0))


func _player(sound: AudioStreamOggVorbis, looping: bool) -> AudioStreamPlayer:
	# Keep each looping policy explicit even when the import preset changes.
	sound.loop = looping
	if looping:
		sound.loop_offset = 0.0
	var player := AudioStreamPlayer.new()
	player.stream = sound
	add_child(player)
	return player


func _cue(sound: AudioStreamOggVorbis, volume: float, pitch: float) -> void:
	if _muted or _volume == 0:
		return
	var player := _player(sound, false)
	player.volume_db = volume
	player.pitch_scale = pitch
	player.finished.connect(player.queue_free)
	player.play()

extends "res://tests/bridge_check.gd"
## godot --headless --path game --script res://tests/high_pass_check.gd
## The mountain starts at the opposite end. Reuse the harbour's input, ray and
## timing helpers, but run the full route in +Z without teleporting the player.

const START_Z := -15.95
const FINISH_Z := -3.5


func _at_start() -> bool:
	return (level.map_id == "high_pass" and player.active and player.is_on_floor()
		and absf(player.global_position.z - START_Z) < 0.08
		and level.checkpoint == 0 and is_equal_approx(level.bridge.depth, 9.315)
		and not _has_floor(FIRST) and _has_floor(MIDDLE) and not _has_floor(SECOND))


func _aim(key: Key, target: float) -> bool:
	_send_key(key, true)
	for _i in 235:
		await physics_frame
		if is_equal_approx(level.bridge.depth, target):
			break
	_send_key(key, false)
	await _frames(4)
	var toward_middle := key == KEY_Q
	print("Lamp %.3f  near=%s  far=%s" % [level.bridge.depth, _has_floor(FIRST), _has_floor(SECOND)])
	return (is_equal_approx(level.bridge.depth, target) and _has_floor(MIDDLE)
		and _has_floor(FIRST) != toward_middle and _has_floor(SECOND) == toward_middle)


func _walk_positive(target_z: float, stage: int) -> bool:
	_forward(true)
	for _i in 305:
		await physics_frame
		if falls != 0 or player.global_position.y < -0.12 or player.global_position.z >= target_z:
			break
	_forward(false)
	await _frames(12)
	print("W toward +Z  feet=%s  checkpoint=%d" % [player.global_position, level.checkpoint])
	return (falls == 0 and player.is_on_floor() and absf(player.global_position.y) < 0.1
		and absf(player.global_position.z - target_z) < 0.25 and level.checkpoint == stage)


func _run() -> void:
	level = HARBOR.instantiate()
	level.testing = true
	level.map_id = "high_pass"
	root.add_child(level)
	await _frames(3)
	level.begin()
	await _frames(10)
	player = level.player
	player.fell.connect(func(): falls += 1)
	if not _at_start():
		_fail("High pass must start at the far platform with both gaps open")
		return
	if not await _aim(KEY_Q, 6.21):
		_fail("Q must cover only the gap at z=-12.42")
		return
	if not await _walk_positive(MIDDLE, 1):
		_fail("W did not reach the central platform in +Z")
		return
	if not await _aim(KEY_E, 12.42):
		_fail("E must cover only the gap at z=-6.21")
		return
	if not await _walk_positive(FINISH_Z, 2):
		_fail("W did not complete the high pass")
		return
	level.restart()
	await _frames(10)
	if not _at_start():
		_fail("Restart did not restore the high pass starting platform and centered lamp")
		return
	print("PASS: high pass Q/W/E/W in +Z, both shadow collisions, checkpoints and restart")
	quit(0)

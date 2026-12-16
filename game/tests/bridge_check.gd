extends SceneTree
## godot --headless --path game --script res://tests/bridge_check.gd

const HARBOR := preload("res://scenes/rain_harbor/harbor.tscn")
const FIRST := -6.21
const MIDDLE := -9.315
const SECOND := -12.42

var level
var player
var falls := 0


func _initialize() -> void:
	# Run four times faster without changing the controller's normal fixed timestep.
	Engine.physics_ticks_per_second = 240
	Engine.time_scale = 4.0
	_run.call_deferred()
	create_timer(75.0).timeout.connect(func(): quit(1))


func _frames(count: int) -> void:
	for _i in count:
		await physics_frame


func _forward(pressed: bool) -> void:
	_send_key(KEY_W,pressed)


func _tap(code: Key) -> void:
	_send_key(code,true)
	_send_key(code,false)


func _send_key(code: Key, pressed: bool) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = pressed
	Input.parse_input_event(key)
	Input.flush_buffered_events()


func _fail(reason: String) -> void:
	_forward(false)
	push_error("Bridge check failed: %s [feet=%s, checkpoint=%s, falls=%d]" %
		[reason, player.global_position, level.checkpoint, falls])
	quit(1)


func _has_floor(z: float) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(0, 1.0, z), Vector3(0, -0.4, z))
	ray.exclude = [player.get_rid()]
	var hit: Dictionary = level.get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and absf(hit.position.y) < 0.09 and hit.normal.y > 0.92


func _check_light(depth: float, first: bool, second: bool) -> bool:
	level.bridge.set_depth(depth)
	await _frames(3)
	var near_hit := _has_floor(FIRST)
	var far_hit := _has_floor(SECOND)
	print("Lamp %.3f  near=%s  far=%s" % [depth, near_hit, far_hit])
	return near_hit == first and far_hit == second and _has_floor(MIDDLE)


func _walk_to(target_z: float, expected_checkpoint: int) -> bool:
	var initial_falls := falls
	_forward(true)
	await physics_frame
	if not Input.is_physical_key_pressed(KEY_W):
		_forward(false)
		push_error("Headless input failed to register physical W")
		return false
	var arrived := false
	for _i in 565:
		await physics_frame
		var feet: Vector3 = player.global_position
		if feet.y < -0.12 or falls != initial_falls:
			break
		if feet.z <= target_z or (expected_checkpoint == 2 and level.checkpoint == 2 and feet.z < -14.49):
			arrived = true
			break
	_forward(false)
	await _frames(12)
	print("Walk to %.3f  feet=%s  checkpoint=%d" % [target_z, player.global_position, level.checkpoint])
	return (arrived and falls == initial_falls and absf(player.global_position.y) < 0.1
		and level.checkpoint == expected_checkpoint)


func _run() -> void:
	level = HARBOR.instantiate()
	level.testing = true
	root.add_child(level)
	await _frames(3)
	level.begin()
	await _frames(8)
	player = level.player
	player.fell.connect(func(): falls += 1)
	if not player.active or level.checkpoint != 0 or not is_instance_valid(player.camera):
		_fail("Bad initial player state")
		return
	_tap(KEY_F)
	if not player.flashlight_on:
		_fail("Flashlight did not switch on")
		return
	if not await _check_light(9.315, false, false):
		_fail("Centered light must leave both gaps open")
		return
	if not await _check_light(6.21, false, true):
		_fail("Near lamp must cover only the second gap")
		return
	if not await _check_light(12.42, true, false):
		_fail("Far lamp must cover only the first gap")
		return

	# Do not call the reset code directly. The player must lose its footing, fall
	# under gravity and return to solid ground through the level's own handling.
	player.teleport(Vector3(0, 0.035, FIRST), 0.0, 0.0)
	await _frames(12)
	if not player.is_on_floor() or absf(player.global_position.y) > 0.09:
		_fail("The first shadow does not support the player")
		return
	level.bridge.set_depth(9.315)
	var dropped := false
	var returned := false
	for _i in 205:
		await physics_frame
		var feet: Vector3 = player.global_position
		dropped = dropped or (feet.y < -0.20 and player.velocity.y < 0.0)
		if dropped and feet.z > -4.14 and absf(feet.y) < 0.1 and player.active and player.is_on_floor():
			returned = true
			break
	if not returned or level.checkpoint != 0:
		_fail("Moving the light away did not trigger a fall and automatic respawn")
		return
	print("Fall and automatic respawn verified at ", player.global_position)

	# Exercise actual controls from the original spawn. No direct teleport or
	# lamp-position setter is used for this second part of the run.
	level.restart()
	await _frames(5)
	_tap(KEY_SPACE)
	_send_key(KEY_E,true)
	await _frames(118)
	_send_key(KEY_E,false)
	await _frames(4)
	if not level.inspecting or level.bridge.link != 1 or not _has_floor(FIRST) or _has_floor(SECOND):
		_fail("Space and E did not align the first shadow")
		return
	_tap(KEY_SPACE)
	if not await _walk_to(MIDDLE, 1):
		_fail("W did not carry the player over the first bridge to the middle checkpoint")
		return
	_send_key(KEY_Q,true)
	await _frames(209)
	_send_key(KEY_Q,false)
	await _frames(4)
	if level.bridge.link != 2 or _has_floor(FIRST) or not _has_floor(SECOND):
		_fail("Q did not swap shadow bridges from the middle checkpoint")
		return
	if not await _walk_to(-16.0, 2):
		_fail("W did not carry the player over the second bridge to the exit")
		return
	level.restart()
	await _frames(3)
	if level.checkpoint != 0 or level.bridge.link != 0 or player.flashlight_on:
		_fail("Restart did not restore the initial puzzle")
		return
	print("PASS: moving shadow, fall, respawn, F, Space, E/W/Q/W from spawn, restart")
	quit(0)

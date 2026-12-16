extends CharacterBody3D
## The body origin is at the feet. The host owns pointer capture and pause UI.

signal flashlight_changed(on: bool)
signal stepped
signal fell

const EYE_HEIGHT := 1.54
const WALK_SPEED := 1.85
const RUN_SPEED := 3.3
const MOUSE_RADIANS_PER_PIXEL := 0.0021
const PITCH_LIMIT := 1.47
const FALL_LIMIT := -0.86

var camera: Camera3D
var active: bool = false
var controls_enabled := true
var flashlight_on: bool = false

var _beam: SpotLight3D
var _pitch: float = 0.0
var _look_scale := 1.0
var _bob_enabled := true
var _stride_phase: float = 0.0
var _sway: float = 0.0
var _fall_reported: bool = false


func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.25
	capsule.height = 1.75
	var collider := CollisionShape3D.new()
	collider.name = "Body"
	collider.shape = capsule
	collider.position.y = capsule.height * 0.5
	add_child(collider)
	floor_snap_length = 0.18
	floor_constant_speed = true
	floor_stop_on_slope = true

	camera = Camera3D.new()
	camera.name = "Eyes"
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 66.0
	camera.near = 0.045
	camera.position.y = EYE_HEIGHT
	add_child(camera)
	camera.make_current()

	# Keep the source inside the capsule, including when looking straight down.
	_beam = SpotLight3D.new()
	_beam.name = "Flashlight"
	_beam.position = Vector3(0.105, -0.105, -0.065)
	_beam.rotation.y = 0.021
	_beam.light_color = Color(0.95, 0.977, 1.0)
	_beam.light_energy = 5.5
	_beam.light_specular = 0.32
	_beam.spot_range = 17.0
	_beam.spot_attenuation = 1.22
	_beam.spot_angle = 22.0
	_beam.spot_angle_attenuation = 0.62
	_beam.shadow_enabled = true
	_beam.shadow_bias = 0.025
	_beam.shadow_normal_bias = 0.6
	_beam.visible = flashlight_on
	camera.add_child(_beam)
	set_active(active)


func teleport(feet: Vector3, yaw: float, pitch: float) -> void:
	global_position = feet
	rotation = Vector3(0.0, yaw, 0.0)
	_pitch = clampf(pitch, -PITCH_LIMIT, PITCH_LIMIT)
	velocity = Vector3.ZERO
	_fall_reported = false
	_clear_sway()
	reset_physics_interpolation()


func set_active(value: bool) -> void:
	active = value
	set_physics_process(value)
	set_process_unhandled_input(value)
	if not value:
		velocity = Vector3.ZERO
		_clear_sway()


func apply_preferences(sensitivity_percent: int, enable_bob: bool) -> void:
	_look_scale = clampi(sensitivity_percent, 25, 200) / 100.0
	_bob_enabled = enable_bob
	if not _bob_enabled:
		# Leave stride phase intact so the next footfall still lands on time.
		_sway = 0.0
		if camera != null:
			camera.position = Vector3(0.0, EYE_HEIGHT, 0.0)
			camera.rotation.z = 0.0


func set_flashlight(on: bool) -> void:
	if flashlight_on == on:
		return
	flashlight_on = on
	if _beam != null:
		_beam.visible = on
	flashlight_changed.emit(on)


func _unhandled_input(event: InputEvent) -> void:
	if not active or not controls_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(-event.screen_relative * MOUSE_RADIANS_PER_PIXEL)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F or (event.physical_keycode == KEY_NONE and event.keycode == KEY_F):
			set_flashlight(not flashlight_on)
			get_viewport().set_input_as_handled()


func _look(change: Vector2) -> void:
	change *= _look_scale
	rotation.y = wrapf(rotation.y + change.x, -PI, PI)
	_pitch = clampf(_pitch + change.y, -PITCH_LIMIT, PITCH_LIMIT)
	camera.rotation.x = _pitch


func _key(code: Key, alternate: Key = KEY_NONE) -> float:
	if Input.is_physical_key_pressed(code):
		return 1.0
	if alternate != KEY_NONE and Input.is_physical_key_pressed(alternate):
		return 1.0
	return 0.0


func _physics_process(delta: float) -> void:
	if not active:
		return
	var turn := Vector2(_key(KEY_J) - _key(KEY_L), _key(KEY_I) - _key(KEY_K))
	if controls_enabled and not turn.is_zero_approx():
		_look(turn * Vector2(1.75, 1.25) * delta)

	var axes := Vector3(
		_key(KEY_D, KEY_RIGHT) - _key(KEY_A, KEY_LEFT),
		0.0,
		_key(KEY_S, KEY_DOWN) - _key(KEY_W, KEY_UP)
	)
	if not controls_enabled:
		axes = Vector3.ZERO
		velocity.x = 0.0
		velocity.z = 0.0
	var speed := RUN_SPEED if Input.is_key_pressed(KEY_SHIFT) else WALK_SPEED
	var target := global_basis * axes.normalized() * speed
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var acceleration := 14.0 if is_on_floor() else 4.0
	horizontal = horizontal.move_toward(target, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if is_on_floor() and velocity.y <= 0.0:
		velocity.y = -0.1
	else:
		velocity.y = maxf(velocity.y - 9.81 * delta, -32.0)
	move_and_slide()

	if global_position.y < FALL_LIMIT:
		if not _fall_reported:
			_fall_reported = true
			fell.emit()
		return
	_fall_reported = false
	_track_steps(delta)


func _clear_sway() -> void:
	_stride_phase = 0.0
	_sway = 0.0
	if camera != null:
		camera.position = Vector3(0.0, EYE_HEIGHT, 0.0)
		camera.rotation = Vector3(_pitch, 0.0, 0.0)


func _track_steps(delta: float) -> void:
	# Use actual travel, so pressing into an obstacle never produces footsteps.
	var travel := get_position_delta()
	var distance := Vector2(travel.x, travel.z).length() if is_on_floor() else 0.0
	var speed := distance / maxf(delta, 0.00001)
	var amplitude := clampf(speed / WALK_SPEED, 0.0, 1.35)
	_sway = lerpf(_sway, amplitude, 1.0 - exp(-12.0 * delta)) if _bob_enabled else 0.0
	var landed := false
	if speed > 0.1:
		var stride := lerpf(0.78, 1.05, smoothstep(WALK_SPEED, RUN_SPEED, speed))
		var next_phase := _stride_phase + distance * PI / stride
		landed = floori(next_phase / PI) != floori(_stride_phase / PI)
		_stride_phase = fmod(next_phase, TAU)
	var lateral := sin(_stride_phase) * _sway
	camera.position.x = lateral * 0.014
	camera.position.y = EYE_HEIGHT - cos(2.0 * _stride_phase) * 0.012 * _sway
	camera.rotation.z = -lateral * 0.003
	if landed:
		stepped.emit()

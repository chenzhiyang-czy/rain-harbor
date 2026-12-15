extends Node3D

signal home_requested
signal quit_requested
const RunSave := preload("res://core/run_save.gd")
const World := preload("res://scenes/rain_harbor/environment.gd")
const HighPass := preload("res://scenes/high_pass/environment.gd")
const Bridge := preload("res://scenes/rain_harbor/bridge.gd")
const Walker := preload("res://core/walker.gd")
const Weather := preload("res://weather/weather.gd")
const Preferences := preload("res://core/preferences.gd")
const Hud := preload("res://ui/play_hud.gd")
const Sound := preload("res://audio/sound.gd")
const SPAWN := Vector3(-0.23,0.025,6.21)
const MIDDLE := Vector3(0,0.025,-9.315)
const EXIT := Vector3(0,0.025,-15.95)
const RETRY := Vector3(0,0.025,-2.38)
const SPEED := 2.10

var map_id := "rain_harbor"
var hosted := false
var testing := false
var progress: RunSave
var mountain := false
var _saved_stage := -1
var _saved_depth := -100.0
var player := Walker.new()
var bridge := Bridge.new()
var checkpoint := 0
var overhead := Camera3D.new()
var hud: Hud
var sound: Sound
var inspecting := false
var started := false
var stopped := false
var prefs := Preferences.new()
var drag := false
var marker: MeshInstance3D
var _was_sliding := false
var _latched_direction := 0.0
var _last_link := 0


func _ready() -> void:
	mountain = map_id == "high_pass"
	if mountain:
		add_child(HighPass.new())
	else:
		add_child(World.new())
	add_child(bridge)
	add_child(player)
	player.collision_mask = 3
	player.platform_floor_layers = 1
	_spawn(0)
	player.fell.connect(_respawn)
	add_child(overhead)
	overhead.name = "ProjectionView"
	overhead.position = Vector3(13.6,10.1,-9.315)
	overhead.look_at(Vector3(0,2.04,-9.315))
	overhead.fov = 43
	overhead.set_cull_mask_value(2,false)
	player.camera.make_current()
	_marker()
	if not testing:
		if not mountain:
			var weather := Weather.new()
			add_child(weather)
			weather.setup(player.camera)
		hud = Hud.new()
		sound = Sound.new()
		hud.prefs = prefs
		hud.location = "雪  岭     /     索道站" if mountain else "雨  港     /     17 号栈桥"
		hud.hosted = hosted
		hud.reverse = mountain
		hud.cover = preload("res://scenes/rain_harbor/opening.jpg")
		hud.command.connect(_command)
		add_child(hud)
		add_child(sound)
		prefs.changed.connect(_apply_preferences)
		if not hosted:
			prefs.load_saved()
		player.stepped.connect(sound.step)
		player.flashlight_changed.connect(func(_on: bool): sound.toggle_light())
		if hosted:
			hud.visible = false
			set_process_input(false)
			set_process_unhandled_input(false)
			_apply_preferences()
		else:
			_refresh()


func _spawn(stage: int) -> void:
	if mountain:
		var pos: Vector3 = [EXIT,MIDDLE,RETRY][stage]
		player.teleport(pos,PI,-0.16)
	else:
		var pos: Vector3 = [SPAWN,MIDDLE,EXIT][stage]
		player.teleport(pos,-0.023 if stage == 0 else 0.0,-0.065 if stage == 0 else -0.18)


func enter_game() -> void:
	if progress != null and progress.has_run(map_id) and progress.checkpoint(map_id) < 2:
		checkpoint = progress.checkpoint(map_id)
		bridge.set_depth(progress.depth(map_id))
	_spawn(checkpoint)
	player.camera.make_current()
	if not testing:
		hud.visible = true
	set_process_input(true)
	set_process_unhandled_input(true)
	begin()
	save_run()


func save_run() -> void:
	if not started or progress == null:
		return
	if _saved_stage == checkpoint and is_equal_approx(_saved_depth,bridge.depth):
		return
	if progress.record(map_id,checkpoint,bridge.depth):
		_saved_stage = checkpoint
		_saved_depth = bridge.depth
	else:
		_notify("未能保存本次进度")


func _exit_tree() -> void:
	save_run()


func _marker() -> void:
	marker = MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.19
	mesh.outer_radius = 0.24
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffce75")
	mesh.material = mat
	marker.mesh = mesh
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)
	marker.visible = false


func begin() -> void:
	if not started and not testing:
		sound.start(mountain)
	started = true
	stopped = false
	_update_input()


func _update_input() -> void:
	# Keep gravity active in side view. Pulling a shadow out from underneath
	# the player must always cause a fall.
	player.set_active(started and not stopped)
	player.controls_enabled = not inspecting
	marker.visible = inspecting
	bridge.show_rays(inspecting)
	if not testing:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if player.active and not inspecting else Input.MOUSE_MODE_VISIBLE
		sound.set_muted(prefs.muted or stopped or not started)
	_refresh()


func _view(side: bool) -> void:
	inspecting = side
	drag = false
	if side:
		overhead.make_current()
	else:
		player.camera.make_current()
	_update_input()


func _notify(text: String, success := false) -> void:
	if not testing:
		hud.show_event(text,success)


func _respawn() -> void:
	if mountain:
		_spawn(checkpoint)
	else:
		var spawn: Vector3 = [RETRY,MIDDLE,EXIT][checkpoint]
		player.teleport(spawn,0,-0.21)
	_notify("已返回落脚点")
	_view(false)


func restart() -> void:
	checkpoint = 0
	_latched_direction = 0.0
	_was_sliding = false
	bridge.set_depth(Bridge.CENTER)
	_spawn(0)
	player.set_flashlight(false)
	if not testing:
		hud.clear_event()
	_view(false)
	begin()
	save_run()


func _physics_process(delta: float) -> void:
	if not started or stopped:
		return
	var move := float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
	if move != 0:
		if _latched_direction != move:
			var old := bridge.depth
			var target := 12.42 if move > 0 else 6.21
			if _latched_direction != 0.0:
				_latched_direction = 0.0
			bridge.set_depth(old + move*SPEED*delta)
			if not is_equal_approx(old,target) and (old-target) * (bridge.depth-target) <= 0.0:
				bridge.set_depth(target)
				_latched_direction = move
			_was_sliding = true
	elif _was_sliding:
		_was_sliding = false
		_latched_direction = 0.0
		_settle()
	if player.is_on_floor() and absf(player.position.x) < 2.1:
		var z := -player.position.z
		if checkpoint == 0 and z > 8.61 and z < 10.16:
			checkpoint = 1
			save_run()
			_notify("已到达中间平台")
			if not testing:
				sound.interact()
		elif checkpoint == 1 and ((not mountain and z > 14.92 and z < 18.21) or (mountain and z < 3.76 and z > -8.07)):
			checkpoint = 2
			save_run()
			_notify("已抵达对岸",true)
			if not testing:
				sound.complete()
	if _last_link != bridge.link:
		_last_link = bridge.link
		if _last_link != 0 and not testing:
			sound.interact()
	marker.position = player.position + Vector3.UP * 0.09
	if inspecting:
		marker.position.z = minf(marker.position.z,-1.0)


func _settle() -> void:
	if bridge.link == 1:
		bridge.set_depth(12.42)
	elif bridge.link == 2:
		bridge.set_depth(6.21)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and started and not stopped and not testing:
		stopped = true
		save_run()
		drag = false
		_update_input()


func _apply_preferences() -> void:
	player.apply_preferences(prefs.sensitivity,prefs.bob)
	if not testing and (started or not hosted):
		sound.set_volume(prefs.volume)
		sound.set_muted(prefs.muted or stopped or not started)


func _command(action: String) -> void:
	match action:
		"start":
			begin()
		"pause":
			stopped = true
			save_run()
			drag = false
			_update_input()
		"restart":
			restart()
		"leave":
			if hosted:
				save_run()
				home_requested.emit()
				return
			started = false
			stopped = false
			_was_sliding = false
			_latched_direction = 0.0
			checkpoint = 0
			bridge.set_depth(Bridge.CENTER)
			_spawn(0)
			player.set_flashlight(false)
			hud.hud_hidden = false
			hud.clear_event()
			_view(false)
		"quit":
			save_run()
			if hosted:
				quit_requested.emit()
			else:
				get_tree().quit()


func _input(event: InputEvent) -> void:
	if not testing and event is InputEventMouse:
		hud.pointer_used()
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if not testing and hud.handle_menu_key(key):
			get_viewport().set_input_as_handled()
			return
		if not started or stopped:
			return
		match key:
			KEY_M:
				prefs.update("muted",not prefs.muted)
			KEY_R:
				if not testing:
					hud.confirm_restart()
			KEY_SPACE:
				_view(not inspecting)
			KEY_H:
				if not testing:
					hud.hud_hidden = not hud.hud_hidden
					_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not started or stopped:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and inspecting:
			drag = event.pressed
			if not drag:
				_settle()
		elif event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				bridge.set_depth(bridge.depth + 0.24)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				bridge.set_depth(bridge.depth - 0.24)
	if event is InputEventMouseMotion and drag and inspecting:
		bridge.set_depth(bridge.depth + event.relative.x*18.5/get_viewport().get_visible_rect().size.x)


func _refresh() -> void:
	if testing or not hud.is_inside_tree():
		return
	var page := "title" if not started else ("pause" if stopped else "play")
	hud.set_view(page,checkpoint,inspecting)

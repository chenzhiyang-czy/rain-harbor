extends Node3D

const World := preload("res://scenes/rain_harbor/environment.gd")
const Bridge := preload("res://scenes/rain_harbor/bridge.gd")
const Walker := preload("res://core/walker.gd")
const Weather := preload("res://weather/weather.gd")
const Hud := preload("res://ui/play_hud.gd")
const Sound := preload("res://audio/sound.gd")
const SPAWN := Vector3(-0.23,0.025,6.21)
const MIDDLE := Vector3(0,0.025,-9.315)
const EXIT := Vector3(0,0.025,-15.95)
const RETRY := Vector3(0,0.025,-2.38)
const SPEED := 2.10

var testing := false
var player := Walker.new()
var bridge := Bridge.new()
var checkpoint := 0
var overhead := Camera3D.new()
var hud: Hud
var sound: Sound
var inspecting := false
var started := false
var stopped := false
var muted := false
var drag := false
var notice := ""
var ttl := 0.0
var marker: MeshInstance3D
var _was_sliding := false
var _latched_direction := 0.0
var _last_link := 0


func _ready() -> void:
	add_child(World.new())
	add_child(bridge)
	add_child(player)
	player.collision_mask = 3
	player.platform_floor_layers = 1
	player.teleport(SPAWN,-0.023,-0.065)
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
		var weather := Weather.new()
		add_child(weather)
		weather.setup(player.camera)
		hud = Hud.new()
		sound = Sound.new()
		add_child(hud)
		add_child(sound)
		player.stepped.connect(sound.step)
		player.flashlight_changed.connect(func(_on: bool): sound.toggle_light())
		_refresh()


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
		sound.start()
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
		sound.set_muted(muted or stopped)
	_refresh()


func _view(side: bool) -> void:
	inspecting = side
	drag = false
	if side:
		overhead.make_current()
	else:
		player.camera.make_current()
	_update_input()


func _notify(text: String, duration := 2.2) -> void:
	notice = text
	ttl = duration


func _respawn() -> void:
	var spawn: Vector3 = [RETRY,MIDDLE,EXIT][checkpoint]
	player.teleport(spawn,0,-0.21)
	_notify("落水了，已回到最近的平台")
	_view(false)


func restart() -> void:
	checkpoint = 0
	_latched_direction = 0.0
	_was_sliding = false
	bridge.set_depth(Bridge.CENTER)
	player.teleport(SPAWN,-0.023,-0.065)
	player.set_flashlight(false)
	ttl = 0.0
	_view(false)
	begin()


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
			_notify("中间平台已到达，移灯搭出下一段",2.5)
			if not testing:
				sound.interact()
		elif checkpoint == 1 and z > 14.92 and z < 18.21:
			checkpoint = 2
			ttl = 0.0
			if not testing:
				sound.complete()
	if _last_link != bridge.link:
		_last_link = bridge.link
		if _last_link != 0 and not testing:
			sound.interact()
	marker.position = player.position + Vector3.UP * 0.09
	if inspecting:
		marker.position.z = minf(marker.position.z,-1.0)
	ttl = maxf(0.0,ttl-delta)
	_refresh()


func _settle() -> void:
	if bridge.link == 1:
		bridge.set_depth(12.42)
	elif bridge.link == 2:
		bridge.set_depth(6.21)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and started and not testing:
		stopped = true
		drag = false
		_update_input()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if key == KEY_ESCAPE:
			if not started:
				get_tree().quit()
				return
			stopped = not stopped
			drag = false
			_update_input()
			return
		if key == KEY_M:
			muted = not muted
			_update_input()
			return
		if key == KEY_R and started:
			restart()
			return
		if key == KEY_ENTER:
			begin()
			return
		if key == KEY_SPACE:
			if not started or stopped:
				begin()
			_view(not inspecting)
			return
		if key == KEY_H and not testing:
			hud.visible = not hud.visible
		if key == KEY_X and stopped:
			get_tree().quit()
			return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if not started or stopped:
				if event.pressed:
					begin()
				return
			if inspecting:
				drag = event.pressed
				if not drag:
					_settle()
		elif event.pressed and started and not stopped:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				bridge.set_depth(bridge.depth + 0.24)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				bridge.set_depth(bridge.depth - 0.24)
	if event is InputEventMouseMotion and drag and inspecting and not stopped:
		bridge.set_depth(bridge.depth + event.relative.x*18.5/get_viewport().get_visible_rect().size.x)


func _refresh() -> void:
	if testing or not hud.is_inside_tree():
		return
	var title := "雨港     /     17 号栈桥      ·      %s" % ["第一段","第二段","通过"][checkpoint]
	var goal := ["让影子接上中间平台","把影子移到另一侧","已抵达对岸"][checkpoint] as String
	var detail := ""
	var linked := checkpoint < 2 and bridge.link == checkpoint+1
	if linked:
		detail = "影子已连通，沿着暗面走过去"
	elif checkpoint < 2:
		if checkpoint == 0:
			detail = "按住 E 移灯，让影子靠近这一岸" if bridge.depth < 12.42 else "灯移远了，按 Q 往回调"
		else:
			detail = "按住 Q 往回移灯，影子就会伸向对岸" if bridge.depth > 6.21 else "按 E 微调，让影子接上平台"
	else:
		detail = "两段断桥都已通过。按 R 可以重试"
	var keys := "W A S D   行走       Q / E   移灯       空格   侧视       F   手电       Esc   暂停"
	var tag := ("手电已开      " if player.flashlight_on else "") + ("已静音" if muted else "")
	var overlay := ""
	if inspecting:
		keys = "拖动鼠标或按 Q / E 移灯          空格   返回行走          Esc   暂停"
		if linked:
			detail = "桥已接好，按空格回到第一人称"
	if ttl > 0 and not inspecting:
		detail = notice
	if not started:
		goal = "用影子搭桥"
		overlay = "单击开始"
		detail = "移动吊灯，用同一片影子越过两处缺口"
		keys = "空格   侧视调灯        Q / E   移灯        W A S D   行走"
	elif stopped:
		overlay = "已暂停"
		detail = "单击或按 Esc 继续"
		keys = "R   重新开始        M   声音        H   隐藏界面        X   退出"
		hud.visible = true
	hud.set_status(title,goal,tag,keys,detail,overlay,linked,not inspecting)

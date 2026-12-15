extends "res://ui/play_hud.gd"
## Root menu. A level only exists while it is previewed or being played.
const Level := preload("res://scenes/rain_harbor/harbor.tscn")
const Lake := preload("res://home/lake.gdshader")
const Still := preload("res://home/moonlit_lake.png")
const Flock := preload("res://home/flight.gd")
const Logotype := preload("res://home/wordmark.gd")
const Item := preload("res://home/menu_item.gd")
const Rim := preload("res://home/shoreline.gdshader")
const Save := preload("res://core/run_save.gd")
const THEME := preload("res://home/theme.ogg")
const MAPS := [
	{"id":"rain_harbor","title":"雨港","site":"17 号栈桥","time":"21:17","node":"RainHarbor"},
	{"id":"high_pass","title":"雪岭","site":"索道站","time":"06:42","node":"HighPass"},
]
var instant := false
var progress := Save.new()
var level
var selected := 0
var busy := false
var _closing := false
var _landscape := ColorRect.new()
var _haze := ColorRect.new()
var _fade := ColorRect.new()
var _music := AudioStreamPlayer.new()
var _audio_fade: Tween
var _scan: Camera3D
var _seconds := 0.0
var _map_ui: Control
var _home_sound: Item
var _enter: Item
var _maps_back: Action


func _init() -> void:
	prefs = Prefs.new()
	cover = Still


func _ready() -> void:
	super._ready()
	if get_tree().current_scene == self:
		get_tree().auto_accept_quit = false
	command.connect(_menu_command)
	layer = 12
	prefs.load_saved()
	progress.load_saved()
	prefs.changed.connect(_mix)
	_root.resized.connect(_arrange)
	# Three independent layers let the lake animate without a loaded 3D map.
	_full(_landscape)
	_root.move_child(_landscape,0)
	var material := ShaderMaterial.new()
	material.shader = Lake
	material.set_shader_parameter("landscape",Still)
	var pattern := FastNoiseLite.new()
	pattern.seed = 276
	pattern.frequency = 0.031
	pattern.fractal_octaves = 4
	var mist := NoiseTexture2D.new()
	mist.seamless = true
	mist.noise = pattern
	material.set_shader_parameter("weather_noise",mist)
	_landscape.material = material
	var birds := Flock.new()
	_paste(_landscape,birds,0,0,0,0)
	birds.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ShaderMaterial.new()
	shade.shader = Rim
	_haze.material = shade
	_full(_haze)
	_root.move_child(_haze,1)
	_full(_fade)
	_fade.color = Color("040b10")
	_fade.modulate.a = 0.0
	_fade.hide()
	_music.stream = THEME
	(_music.stream as AudioStreamOggVorbis).loop = true
	add_child(_music)
	_mix()
	_music.volume_db = -55.0
	if not instant and DisplayServer.get_name() != "headless":
		_music.play()
		_volume(-4.0,1.5)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_switch("title")


func _menu_command(action: String) -> void:
	if action == "quit":
		_leave_app()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		_leave_app()


func _leave_app() -> void:
	if _closing:
		return
	_closing = true
	busy = true
	if is_instance_valid(level):
		level.set_process_input(false)
		level.set_physics_process(false)
		level.player.set_active(false)
		level.save_run()
	if is_instance_valid(_audio_fade):
		_audio_fade.kill()
	_fade.show()
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var closing := create_tween().set_parallel()
	closing.tween_property(_fade,"modulate:a",1.0,0.18)
	closing.tween_property(_music,"volume_db",-58.0,0.16)
	await closing.finished
	_music.stop()
	_music.stream = null
	_discard_level()
	# Leave the mixer a few buffers to retire its Ogg voices before teardown.
	await get_tree().create_timer(0.2,true,false,true).timeout
	get_tree().quit()


func _full(control: Control) -> void:
	_paste(_root,control,0,0,0,0)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _volume(db: float, seconds: float) -> void:
	if instant:
		return
	if is_instance_valid(_audio_fade):
		_audio_fade.kill()
	_music.stream_paused = false
	_audio_fade = create_tween()
	_audio_fade.tween_property(_music,"volume_db",db,seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if db < -50:
		_audio_fade.tween_callback(_music.set_stream_paused.bind(true))


func _mix() -> void:
	if page == "play":
		return
	AudioServer.set_bus_mute(0,prefs.muted or prefs.volume == 0)
	if prefs.volume > 0:
		AudioServer.set_bus_volume_db(0,linear_to_db(float(prefs.volume)/100.0))
	if is_instance_valid(_home_sound):
		_home_sound.silent = prefs.muted or prefs.volume == 0
		_home_sound.accessibility_name = "打开声音" if _home_sound.silent else "静音"
		_home_sound.queue_redraw()


func _switch(dest: String) -> void:
	if dest == "maps":
		_via_keys = false
	super._switch(dest)
	_glass.visible = dest in ["options","quit"]
	_landscape.visible = dest == "title"
	_haze.visible = dest == "maps"
	if dest == "maps":
		_map_screen()
	elif dest != "play":
		_menu.size = Vector2(1280,720)
	_arrange()


func _arrange() -> void:
	var extent := _root.size
	if page == "maps":
		_menu.position = Vector2.ZERO
		_menu.size = extent
		if is_instance_valid(_map_ui):
			_map_ui.position = Vector2(roundf(0.064*extent.x),extent.y-240)
			_enter.position = Vector2(extent.x-72-_enter.size.x,extent.y-118)
			_maps_back.position = Vector2(_map_ui.position.x,42)
	elif page == "title" and is_instance_valid(_home_sound):
		_home_sound.position = extent - _menu.position - Vector2(88,81)


func _item(parent: Control, id: String, label: String, x: float, y: float, width: float,
		height: float, style: String, callback: Callable) -> Item:
	var button := Item.new()
	button.name = id
	button.label = label
	button.style = style
	button.face = _body
	button.font_px = 23 if style == "home" else 19
	button.pressed.connect(callback)
	_paste(parent,button,x,y,width,height)
	if style == "home":
		button.mouse_entered.connect(_select.bind(button))
		button.focus_entered.connect(_select.bind(button))
		if _buttons.is_empty():
			_select(button)
	_buttons.append(button)
	return button


func _opening() -> void:
	var mark := Logotype.new()
	mark.serif = _serif
	mark.roman = _numbers
	mark.title = ProjectSettings.get_setting("application/config/name")
	mark.subtitle = "BORROWED SHADOWS"
	_paste(_menu,mark,52,94,423,240)
	var y := 384.0
	var resume := _resume_map()
	if resume >= 0:
		_item(_menu,"Continue","继续游戏",113,y-26,300,56,"home",_change.bind("maps",resume))
		y += 33.0
	_item(_menu,"Choose","选择关卡",113,y,300,56,"home",_change.bind("maps",selected))
	_item(_menu,"Options","游戏设置",113,y+59,300,56,"home",_switch.bind("options"))
	_item(_menu,"Quit","退出游戏",113,y+118,300,56,"home",_switch.bind("quit"))
	_home_sound = _item(_menu,"Mute","静音",1188,636,48,48,"sound",_mute)
	_mix()


func _mute() -> void:
	if prefs.volume == 0:
		prefs.update("volume",50)
		prefs.update("muted",false)
	else:
		prefs.update("muted",not prefs.muted)


func _resume_map() -> int:
	for i in MAPS.size():
		var id: String = MAPS[i].id
		if progress.last_map == id and progress.has_run(id) and progress.checkpoint(id) < 2:
			return i
	for i in MAPS.size():
		var id: String = MAPS[i].id
		if progress.has_run(id) and progress.checkpoint(id) < 2:
			return i
	return -1


func _spread() -> void:
	# Guidance belongs to pause, where the active puzzle and checkpoint are known.
	_mast(111,ProjectSettings.get_setting("application/config/name"))
	_text(_menu,"设置",105,153,350,88,61,IVORY,_serif)
	var options := _button(_menu,"Options","声音与操作",111,294,238,52,"row","controls",_focus.bind(2))
	options.active = true
	_button(_menu,"Back","返回首页",111,589,192,48,"small","back",back)
	_line(404,88,1,546)
	_settings()


func _map_screen() -> void:
	_maps_back = _button(_menu,"Back","返回首页",76,42,155,46,"small","back",back)
	_map_ui = Control.new()
	_paste(_menu,_map_ui,78,480,562,192)
	var choice: Dictionary = MAPS[selected]
	var id: String = choice.id
	var chapter := "第 %02d 关     /     %s" % [selected+1, choice.time]
	var info := _text(_map_ui,chapter,2,0,530,28,15,GOLD)
	_legible(info)
	_legible(_text(_map_ui,choice.title,0,28,307,85,62,IVORY,_serif))
	_legible(_text(_map_ui,choice.site,155,66,326,32,20,IVORY))
	for index in MAPS.size():
		var data: Dictionary = MAPS[index]
		var card := _item(_map_ui,data.node,data.title,index*184.0,127,169,50,"map",_pick.bind(index))
		card.number = "%02d" % (index+1)
		card.current = index == selected
		card.accessibility_name = "第%d关，%s，%s" % [index+1,data.title,data.site]
	_enter = _item(_menu,"Enter","进入游戏",981,602,227,56,"enter",_change.bind("play",selected))
	_enter.font_px = 21
	if progress.has_run(id) or not progress.save_ok:
		var caption: String = ["上次进度 · 起点","上次进度 · 中间平台","已通过 · 再玩一次"][progress.checkpoint(id)]
		if not progress.save_ok:
			caption = "进度文件异常，本次可能无法保存"
		var memo := _text(_enter,caption,-90,-38,316,30,15,IVORY)
		memo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_legible(memo)


func _legible(label: Label) -> void:
	label.add_theme_color_override("font_shadow_color",Color(0,0.01,0.018,0.64))
	label.add_theme_constant_override("shadow_outline_size",3)
	label.add_theme_constant_override("shadow_offset_y",2)


func _pick(index: int) -> void:
	if index != selected:
		_change("maps",index)


func _input(event: InputEvent) -> void:
	if _closing:
		get_viewport().set_input_as_handled()
		return
	if page == "play":
		return
	if busy:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouse:
		pointer_used()
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if page == "maps":
			if key in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
				var step := -1 if key == KEY_LEFT or key == KEY_A else 1
				_pick(posmod(selected+step,MAPS.size()))
				get_viewport().set_input_as_handled()
				return
			if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and _root.get_viewport().gui_get_focus_owner() == null:
				_change("play",selected)
				get_viewport().set_input_as_handled()
				return
		if handle_menu_key(key):
			get_viewport().set_input_as_handled()


func back() -> void:
	if page == "maps":
		_change("title",selected)
	else:
		super.back()


func _change(dest: String, index: int) -> void:
	if busy:
		return
	busy = true
	_fade.show()
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	if dest == "play":
		_volume(-57.0,0.58)
	elif page == "play":
		_volume(-4.0,1.0)
	_transition.call_deferred(dest,index)


func _transition(dest: String, index: int) -> void:
	if not instant:
		var close := create_tween()
		close.tween_property(_fade,"modulate:a",1.0,0.18).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
		await close.finished
	if _closing:
		return
	match dest:
		"title":
			_discard_level()
			paused = false
			_switch("title")
			_mix()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		"maps":
			_discard_level()
			selected = index
			_prepare_map()
			_switch("maps")
			_mix()
		"play":
			_switch("play")
			_live.hide()
			_scan.queue_free()
			_scan = null
			level.enter_game()
	if not instant:
		# Let the selected camera produce a complete frame before the reveal.
		await get_tree().process_frame
		await get_tree().process_frame
		var open := create_tween()
		open.tween_property(_fade,"modulate:a",0.0,0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		await open.finished
	_fade.hide()
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	busy = false


func _discard_level() -> void:
	if is_instance_valid(level):
		remove_child(level)
		level.queue_free()
		level = null
	_scan = null


func _prepare_map() -> void:
	var map_id: String = MAPS[selected].id
	level = Level.instantiate()
	level.hosted = true
	level.map_id = map_id
	level.progress = progress
	level.prefs = prefs
	level.quit_requested.connect(_leave_app)
	level.home_requested.connect(_change.bind("title",selected))
	add_child(level)
	_seconds = 0
	_scan = Camera3D.new()
	_scan.name = "MapPreview"
	_scan.fov = 48.0
	_scan.far = 680.0
	level.add_child(_scan)
	_position_camera()
	_scan.make_current()


func _process(delta: float) -> void:
	if is_instance_valid(_scan):
		_seconds += delta
		_position_camera()


func _position_camera() -> void:
	var sweep := sin(_seconds * 0.16)
	if selected == 0:
		_scan.position = Vector3(-0.19 + 0.58*sweep,1.52+0.061*sin(_seconds*0.31),6.16-0.46*sweep)
		_scan.look_at(Vector3(0.02,1.5,-6.7))
	else:
		_scan.position = Vector3(0.04+0.43*sweep,2.28+0.18*sin(_seconds*0.18),7.78-0.27*sweep)
		_scan.look_at(Vector3(0.45,2.20,-9.2))

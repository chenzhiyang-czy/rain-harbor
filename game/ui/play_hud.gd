extends CanvasLayer
## The game view has no instruction strip. Only the menu owns guidance and settings.

signal command(action: String)
const Action := preload("res://ui/menu_action.gd")
const Ink := preload("res://ui/engraving.gd")
const Diagram := preload("res://ui/shadow_diagram.gd")
const Prefs := preload("res://core/preferences.gd")
const GLASS := preload("res://ui/veil.gdshader")
const GOLD := Color("e9c493")
const IVORY := Color("fff7e8")
const SOFT := Color("c1d0d4")
const LINE := Color(0.77,0.85,0.86,0.21)

var hosted := false
var reverse := false
var location := "雨  港     /     17 号栈桥"
var cover: Texture2D
var page := ""
var paused := false
var prefs: Prefs
var hud_hidden := false
var _checkpoint := 0
var _camera_side := false
var _last_message := ""
var _body := SystemFont.new()
var _serif := SystemFont.new()
var _numbers := SystemFont.new()
var _root := Control.new()
var _glass := ColorRect.new()
var _veil := ShaderMaterial.new()
var _menu := Control.new()
var _live := Control.new()
var _target: Ink
var _pause: Action
var _toast := Control.new()
var _toast_text: Label
var _toast_seal: Ink
var _buttons: Array[Control] = []
var _fields := {}
var _via_keys := false
var _title_appearance: Tween
var _toast_fade: Tween
var _previous_page := ""
var _last_selection: Action


func _ready() -> void:
	layer = 4
	_body.font_names = PackedStringArray(["PingFang SC","Noto Sans CJK SC","Microsoft YaHei","Heiti SC","Arial Unicode MS"])
	_body.font_weight = 500
	_body.fallbacks = [preload("res://fonts/ui-sans.otf")]
	_serif.fallbacks = [preload("res://fonts/ui-serif.otf")]
	_numbers.fallbacks = [preload("res://fonts/ui-serif.otf")]
	_serif.font_names = PackedStringArray(["Songti SC","STSong","Noto Serif CJK SC","SimSun","PingFang SC"])
	_serif.font_weight = 400
	_numbers.font_names = PackedStringArray(["Baskerville","Georgia","Noto Serif"])
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_paste(_root,_glass,0,0,0,0)
	_glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.shader = GLASS
	_veil.set_shader_parameter("cover",cover)
	_glass.material = _veil
	_paste(_root,_menu,0,0,1280,720)
	_paste(_root,_live,0,0,0,0)
	_live.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_target = _art(_live,"reticle",0,0,10,10)
	_pause = _button(_live,"Pause","暂停",0,0,44,44,"bar","pause",func(): command.emit("pause"))
	_pause.focus_mode = Control.FOCUS_NONE
	_paste(_live,_toast,0,0,380,54)
	var tint := Gradient.new()
	tint.offsets = PackedFloat32Array([0,0.27,0.73,1])
	var night := Color("06141ddd")
	tint.colors = PackedColorArray([Color(night,0),night,night,Color(night,0)])
	var fill := GradientTexture2D.new()
	fill.gradient = tint
	fill.width = 380
	var fade := TextureRect.new()
	fade.texture = fill
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_paste(_toast,fade,0,0,380,54)
	_toast_text = _text(_toast,"",0,0,380,54,20,IVORY)
	_toast_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_seal = _art(_toast,"seal",86,13,28,28)
	_toast.hide()
	_live.hide()
	_root.resized.connect(_layout)
	prefs.changed.connect(_sync)
	_layout()


func _layout() -> void:
	var extent := _root.size
	# Canvas stretch expands along the larger axis. Keep the title anchored to
	# the left edge on wide monitors, center the two-column settings spread.
	_menu.position = Vector2((extent.x-1280.0)*(0.12 if page in ["title","pause"] else 0.5), (extent.y-720.0)/2.0).round()
	_target.position = (extent*0.5-Vector2(5,5)).round()
	_pause.position = Vector2(extent.x-73,26)
	_toast.position = Vector2((extent.x-380)/2.0,extent.y-117).round()


func _paste(parent: Control, item: Control, x: float, y: float, w: float, h: float) -> void:
	item.position = Vector2(x,y)
	item.size = Vector2(w,h)
	if not item is BaseButton and not item is Slider:
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)


func _art(parent: Control, kind: String, x: float, y: float, w: float, h: float) -> Ink:
	var art := Ink.new()
	art.kind = kind
	_paste(parent,art,x,y,w,h)
	return art


func _text(parent: Control, value: String, x: float,y: float,w: float,h: float,
		px: int, color: Color = IVORY, face: Font = null) -> Label:
	var t := Label.new()
	t.add_theme_font_override("font",face if face != null else _body)
	t.add_theme_font_size_override("font_size",px)
	t.add_theme_color_override("font_color",color)
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.text = value
	_paste(parent,t,x,y,w,h)
	return t


func _line(x: float,y: float,w: float,h: float = 1.0, color: Color = LINE) -> void:
	var rule := ColorRect.new()
	rule.color = color
	_paste(_menu,rule,x,y,w,h)


func _button(parent: Control, id: String, label: String,x: float,y: float,w: float,h: float,
		style: String, symbol: String, callback: Callable) -> Action:
	var button := Action.new()
	button.name = id
	button.face = _body
	button.style = style
	button.label = label
	button.symbol = symbol
	button.font_px = 23 if style in ["nav","lead"] else (17 if style in ["small","toggle"] else 19)
	if style in ["lead","nav"]:
		button.mouse_entered.connect(_select.bind(button))
		button.focus_entered.connect(_select.bind(button))
		if style == "lead":
			_select(button)
	button.pressed.connect(callback)
	_paste(parent,button,x,y,w,h)
	if parent == _menu:
		_buttons.append(button)
	return button


func _select(which: Action) -> void:
	if is_instance_valid(_last_selection):
		_last_selection.primary = false
		_last_selection.queue_redraw()
	_last_selection = which
	which.primary = true
	which.queue_redraw()


func _focus(index: int) -> void:
	if not _buttons.is_empty():
		_buttons[posmod(index,_buttons.size())].grab_focus()


func _switch(dest: String) -> void:
	var focus := _root.get_viewport().gui_get_focus_owner()
	if focus and _root.is_ancestor_of(focus):
		focus.release_focus()
	_previous_page = page
	page = dest
	_fields.clear()
	_buttons.clear()
	_last_selection = null
	for child in _menu.get_children():
		_menu.remove_child(child)
		child.queue_free()
	_menu.visible = page != "play"
	_glass.visible = _menu.visible
	_live.visible = not _menu.visible and not hud_hidden
	_veil.set_shader_parameter("panel",0.0 if page in ["title","pause"] else 1.0)
	_veil.set_shader_parameter("opening",0.0 if paused else 1.0)
	if page == "play":
		_layout()
		return
	match page:
		"title": _opening()
		"pause": _paused()
		"guide","options": _spread()
		"quit","restart","leave": _confirmation()
	_layout()
	if _title_appearance:
		_title_appearance.kill()
	_menu.modulate.a = 1.0
	if _via_keys:
		_focus(1 if page == "options" else 0)
	elif _previous_page == "" or page in ["guide","options"]:
		_menu.modulate.a = 0.0
		_title_appearance = create_tween()
		_title_appearance.tween_property(_menu,"modulate:a",1.0,0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _mast(y: float, text: String) -> void:
	_line(109,y+15,36,1.0,Color(GOLD,0.83))
	_text(_menu,text,161,y,310,31,16,GOLD)


func _opening() -> void:
	_mast(136,"雨  港      /      21:17")
	_text(_menu,"17",99,182,115,120,104,IVORY,_numbers)
	_text(_menu,"号栈桥",206,188,282,105,74,IVORY,_serif)
	_button(_menu,"Start","进入场景",110,376,242,55,"lead","",_start)
	_button(_menu,"Options","设置",110,436,242,55,"nav","",_switch.bind("options"))
	_button(_menu,"Quit","退出游戏",110,496,242,55,"nav","",_switch.bind("quit"))


func _paused() -> void:
	_mast(111,location)
	_text(_menu,"已暂停",105,153,380,88,61,IVORY,_serif)
	_button(_menu,"Resume","继续游戏",110,289,264,50,"lead","",_start)
	_button(_menu,"Guide","玩法与操作",110,345,264,50,"nav","",_switch.bind("guide"))
	_button(_menu,"Options","偏好设置",110,401,264,50,"nav","",_switch.bind("options"))
	_line(110,474,162)
	_button(_menu,"Restart","重新开始",110,491,264,47,"nav","",_switch.bind("restart"))
	_button(_menu,"Leave","返回首页" if hosted else "返回开场",110,542,264,47,"nav","",_switch.bind("leave"))
	_button(_menu,"Quit","退出游戏",110,593,264,47,"nav","",_switch.bind("quit"))


func _spread() -> void:
	_mast(111,location)
	_text(_menu,"已暂停" if paused else "设置",105,153,350,88,61,IVORY,_serif)
	var guide := _button(_menu,"Guide","玩法与操作",111,294,238,52,"row","guide",_switch.bind("guide"))
	var options := _button(_menu,"Options","偏好设置",111,356,238,52,"row","controls",_switch.bind("options"))
	guide.active = page == "guide"
	options.active = not guide.active
	_button(_menu,"Back","返回",111,589,163,48,"small","back",back)
	_line(404,88,1,546)
	if page == "guide":
		_guide()
	else:
		_settings()


func _guide() -> void:
	_text(_menu,"用影子搭桥",482,77,590,58,37,IVORY,_serif)
	var diagram := Diagram.new()
	diagram.mirror = reverse
	diagram.set_stage(_checkpoint)
	_paste(_menu,diagram,537,148,565,185)
	_text(_menu,"移动吊灯，让悬板的影子接上缺口。边缘变成青绿色时，就能踏上影子。",485,345,754,30,17,IVORY)
	_text(_menu,"先在中间平台站稳，再把灯移向另一侧。影子移走后，脚下会失去支撑。",485,375,754,30,17,SOFT)
	_line(485,426,711)
	var rows := [
		["行走","W A S D  /  方向键","移动吊灯","Q  /  E  /  滚轮"],
		["转动视角","鼠标  /  I J K L","切换侧视","空格"],
		["加速","Shift","侧视调灯","按住左键拖动"],
		["手电照明","F","暂停或返回","Esc"],
		["静音  /  隐藏界面","M  /  H","重新开始","R"],
	]
	for i in rows.size():
		var y := 443 + i*39
		var line: Array = rows[i]
		for side in 2:
			var x := 485 + 377*side
			_text(_menu,line[2*side],x,y,150,32,16,SOFT)
			_text(_menu,line[2*side+1],x+149,y,209,32,17,GOLD)


func _settings() -> void:
	_text(_menu,"偏好设置",482,79,600,58,37,IVORY,_serif)
	_slider("volume","游戏音量",175,0,100,1)
	_toggle("muted","静音",246)
	_line(485,312,675)
	_slider("sensitivity","视角灵敏度",338,25,200,5)
	_toggle("bob","行走时镜头起伏",411)
	_toggle("aim","显示准星",477)
	_line(485,555,675)
	_button(_menu,"Defaults","恢复默认",486,587,156,46,"small","retry",prefs.restore_defaults)
	var saved := _text(_menu,"",897,591,262,38,15,SOFT)
	_fields["saved"] = saved
	saved.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sync()


func _toggle(key: String, title: String, y: int) -> void:
	var item := _button(_menu,key,title,485,y,675,46,"toggle","",func(): prefs.update(key,not prefs.get(key)))
	_fields[key] = item


func _slider(key: String, title: String, y: int, lower: int, upper: int, step_size: int) -> void:
	_text(_menu,title,485,y,259,48,17)
	var track := HSlider.new()
	track.name = key
	track.accessibility_name = title
	track.min_value = lower
	track.max_value = upper
	track.step = step_size
	track.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	track.scrollable = false
	for item in ["slider","grabber_area","grabber_area_highlight"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("435863") if item == "slider" else GOLD
		box.content_margin_top = 2
		box.content_margin_bottom = 2
		track.add_theme_stylebox_override(item,box)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color(GOLD,0.8)
	focus.set_border_width_all(1)
	track.add_theme_stylebox_override("focus",focus)
	var thumb := GradientTexture2D.new()
	thumb.width = 20
	thumb.height = 20
	thumb.fill = GradientTexture2D.FILL_RADIAL
	thumb.fill_from = Vector2(0.5,0.5)
	thumb.fill_to = Vector2(1,0.5)
	thumb.gradient = Gradient.new()
	thumb.gradient.offsets = PackedFloat32Array([0,0.62,0.68,0.88,0.95])
	thumb.gradient.colors = PackedColorArray([IVORY,IVORY,Color("4c453e"),GOLD,Color(GOLD,0)])
	track.add_theme_icon_override("grabber",thumb)
	track.add_theme_icon_override("grabber_highlight",thumb)
	_paste(_menu,track,716,y+2,350,44)
	_buttons.append(track)
	var amount := _text(_menu,"",1078,y,82,48,18,GOLD)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fields[key] = track
	_fields[key+"_value"] = amount
	track.value_changed.connect(func(v: float): prefs.update(key,roundi(v)))


func _sync() -> void:
	_target.visible = prefs.aim and not _camera_side
	if page != "options":
		return
	_fields["saved"].text = "更改自动保存" if prefs.save_ok else "无法保存，仅本次生效"
	for key in ["volume","sensitivity"]:
		_fields[key].set_value_no_signal(prefs.get(key))
		_fields[key+"_value"].text = "%d%%" % prefs.get(key)
	for key in ["muted","bob","aim"]:
		_fields[key].checked = prefs.get(key)
		_fields[key].queue_redraw()


func _confirmation() -> void:
	var action: String = {"quit":"退出游戏","restart":"重新开始","leave":"返回首页" if hosted else "返回开场"}[page]
	var title := _text(_menu,action+"？",210,207,860,78,48,IVORY,_serif)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var note := "当前进度将会重置。" if paused else "下次进入时会保留你的偏好设置。"
	if not paused and not prefs.save_ok:
		note = "本次更改的设置未能保存。"
	if paused and hosted and page != "restart":
		note = "下次可从最近的平台继续。"
	var subtitle := _text(_menu,note,250,300,780,43,18,SOFT)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(_menu,"Cancel","取消",480,391,139,54,"lead","",back)
	_button(_menu,"Confirm",action,704,391,155,54,"nav","",func(): command.emit(page))


func _start() -> void:
	command.emit("start")


func confirm_restart() -> void:
	command.emit("pause")
	_switch("restart")


func back() -> void:
	match page:
		"play": command.emit("pause")
		"pause": _start()
		"title": _switch("quit")
		_: _switch("pause" if paused else "title")


func handle_menu_key(key: Key) -> bool:
	_via_keys = true
	if key == KEY_ESCAPE:
		back()
		return true
	if page == "play":
		return false
	var current := _buttons.find(_root.get_viewport().gui_get_focus_owner())
	if current < 0 and is_instance_valid(_last_selection):
		current = _buttons.find(_last_selection)
	if key in [KEY_LEFT,KEY_RIGHT] and page in ["restart","leave","quit"]:
		_focus(1 if key == KEY_RIGHT else 0)
		return true
	if key == KEY_UP or key == KEY_DOWN:
		_focus((0 if current < 0 else current + (1 if key == KEY_DOWN else -1)))
		return true
	if key == KEY_ENTER or key == KEY_KP_ENTER or key == KEY_SPACE:
		if current >= 0 and _buttons[current] is Action:
			_buttons[current].pressed.emit()
		elif page in ["title","pause"]:
			_start()
		elif current < 0:
			_focus(0)
		return true
	return false


func pointer_used() -> void:
	var focused := _root.get_viewport().gui_get_focus_owner()
	if _via_keys and focused is Action and _root.is_ancestor_of(focused):
		focused.release_focus()
	_via_keys = false


func set_view(next: String, stage: int, side: bool) -> void:
	_checkpoint = stage
	_camera_side = side
	if next in ["pause","title"]:
		paused = next == "pause"
	if next != page:
		_switch(next)
	_pause.visible = side
	_target.visible = prefs.aim and not side
	_live.visible = next == "play" and not hud_hidden


func show_event(message: String, success: bool = false) -> void:
	if _toast_fade:
		_toast_fade.kill()
	_toast.visible = true
	_toast.modulate.a = 0.0
	_toast_text.text = message
	_toast_seal.visible = success
	_toast_fade = create_tween()
	_toast_fade.tween_property(_toast,"modulate:a",1.0,0.15)
	_toast_fade.tween_interval(2.6 if success else 1.35)
	_toast_fade.tween_property(_toast,"modulate:a",0.0,0.22)
	_toast_fade.tween_callback(_toast.hide)


func clear_event() -> void:
	if _toast_fade:
		_toast_fade.kill()
	_toast.hide()

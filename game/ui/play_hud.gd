extends CanvasLayer
## Location and task are supplied by the current level. No game title is assumed.
var canvas := Control.new()
var main: Label
var place: Label
var help: Label
var feedback: Label
var mode: Label
var prompt: Label
var mark: Label
var veil: ColorRect
var accent := Color("ffd497")
var ice := Color("9af2d6")
var font := SystemFont.new()


func _ready() -> void:
	layer = 4
	font.font_names = PackedStringArray(["PingFang SC","Noto Sans CJK SC","Microsoft YaHei","Heiti SC","Arial Unicode MS"])
	font.font_weight = 500
	add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil = ColorRect.new()
	canvas.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.015,0.034,0.054,0.35)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place = _line(15,Vector2(34,26),Vector2(420,26),0,0)
	place.modulate = accent
	main = _line(24,Vector2(33,53),Vector2(560,44),0,0)
	mode = _line(15,Vector2(-456,27),Vector2(420,26),1,0)
	mode.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	help = _line(16,Vector2(-620,-64),Vector2(1240,35),0.5,1)
	feedback = _line(19,Vector2(-400,-107),Vector2(800,35),0.5,1)
	prompt = _line(25,Vector2(-500,-157),Vector2(1000,42),0.5,1)
	mark = _line(17,Vector2(-11,-11),Vector2(22,22),0.5,0.5)
	mark.text = "·"


func _line(px: int, offset: Vector2, area: Vector2, ax: float, ay: float) -> Label:
	var label := Label.new()
	canvas.add_child(label)
	label.set_anchor(SIDE_LEFT,ax)
	label.set_anchor(SIDE_RIGHT,ax)
	label.set_anchor(SIDE_TOP,ay)
	label.set_anchor(SIDE_BOTTOM,ay)
	label.offset_left = offset.x
	label.offset_right = offset.x + area.x
	label.offset_top = offset.y
	label.offset_bottom = offset.y + area.y
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if ax == 0.5:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font",font)
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",Color("fff9ee"))
	label.add_theme_color_override("font_shadow_color",Color(0.002,0.008,0.011,0.96))
	label.add_theme_constant_override("shadow_offset_y",2)
	label.add_theme_constant_override("shadow_offset_x",0)
	label.add_theme_constant_override("shadow_outline_size",3)
	label.add_theme_constant_override("outline_size",1)
	label.add_theme_color_override("font_outline_color",Color(0.006,0.014,0.021,0.58))
	return label


func set_status(location: String, task: String, sub: String, keys: String, message: String,
		overlay: String, linked: bool, show_aim: bool) -> void:
	place.text = location
	main.text = task
	mode.text = sub
	help.text = keys
	feedback.text = message
	feedback.modulate = ice if linked else accent
	prompt.text = overlay
	mark.visible = show_aim and overlay.is_empty()
	veil.visible = not overlay.is_empty()
	veil.color.a = 0.22 if overlay.begins_with("单击") else 0.53

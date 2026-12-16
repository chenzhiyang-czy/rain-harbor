extends Button
## Keep Godot button activation, focus navigation and hit testing.

const PAPER := Color("f6f0df")
const GOLD := Color("efc68c")
const DIM := Color("c2ced1")

var style := "row"
var symbol := ""
var label := ""
var face: Font
var font_px := 20
var active := false
var checked := false
var _heat := 0.0
var primary := false
var _hover: Tween


func _ready() -> void:
	flat = true
	focus_mode = FOCUS_ALL
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	accessibility_name = label
	for state in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	mouse_entered.connect(_highlight.bind(true))
	mouse_exited.connect(_highlight.bind(false))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)


func _highlight(on: bool) -> void:
	if _hover and _hover.is_valid():
		_hover.kill()
	_hover = create_tween()
	_hover.tween_method(_warm, _heat, 1.0 if on else 0.0, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _warm(value: float) -> void:
	_heat = value
	queue_redraw()


func _ink(x: float, color: Color) -> void:
	var y := size.y*0.5 + (face.get_ascent(font_px)-face.get_descent(font_px))*0.5
	draw_string(face,Vector2(x,round(y)),label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_px,color)


func _draw() -> void:
	var intensity := 1.0 if has_focus() or active else _heat
	var mid := size.y * 0.5
	var pressed := is_pressed()
	var color := DIM.lerp(GOLD,intensity)
	if style == "lead" or style == "nav":
		# The same small brass pointer follows focus from first load to exit.
		var weight := maxf(1.0 if primary else 0.0, _heat)
		var text_color := Color("dee4e4").lerp(GOLD,weight)
		var indent := 5.0*_heat
		if pressed:
			text_color = GOLD.darkened(0.14)
		_ink(indent + (2.0 if pressed else 0.0),text_color)
		if weight > 0.01:
			var dot := Vector2(-20+indent,mid)
			draw_line(dot-Vector2(31,0),dot-Vector2(4,0),Color(GOLD,weight*0.78),1.0,true)
			var diamond := PackedVector2Array([dot+Vector2(-4,0),dot+Vector2(0,-4),dot+Vector2(4,0),dot+Vector2(0,4)])
			draw_colored_polygon(diamond,Color(GOLD,weight))
	elif style == "toggle":
		_ink(0,PAPER.lerp(GOLD,intensity))
		var pos := Vector2(size.x-25,mid)
		var tube := GOLD if checked else Color("697983")
		draw_line(pos-Vector2(12,0),pos+Vector2(12,0),tube,22.0,true)
		for side in [-1,1]:
			draw_circle(pos+Vector2(12*side,0),11,tube,true,-1,true)
		draw_circle(pos+Vector2(12 if checked else -12,0),7.6,Color("122129") if checked else PAPER,true,-1,true)
	elif style == "small":
		var tone := PAPER.lerp(GOLD,intensity)
		if pressed:
			tone = GOLD.darkened(0.2)
		_symbol(Vector2(12,mid),tone)
		_ink(35,tone)
	elif style == "bar":
		draw_rect(Rect2(0,0,size.x,size.y), Color(0.025,0.050,0.064,0.6+intensity*0.28))
		_symbol(Vector2(size.x*0.5,mid),PAPER.lerp(GOLD,intensity))
	else:
		var dx := 6.0*_heat
		if active:
			draw_rect(Rect2(-14,1,size.x+14,size.y-2),Color(GOLD,0.09))
			draw_rect(Rect2(-14,1,2.0,size.y-2),GOLD)
		_symbol(Vector2(14+dx,mid),color)
		_ink(42+dx,PAPER.lerp(GOLD,intensity).darkened(0.15 if pressed else 0.0))
	if has_focus() and style not in ["nav","lead"] and not is_hovered():
		draw_rect(Rect2(-5,-4,size.x+10,size.y+8),Color(GOLD,0.68),false,1.0)


func _stroke(c: Vector2, coords: Array, tint: Color, weight := 1.35) -> void:
	var points := PackedVector2Array()
	for point in coords:
		points.append(c+Vector2(point[0],point[1]))
	draw_polyline(points,tint,weight,true)


func _symbol(c: Vector2, tint: Color) -> void:
	match symbol:
		"controls":
			for n in 3:
				var y := n*7-7
				var x := -4 if n != 1 else 5
				_stroke(c,[[-10,y],[x-2,y]],tint)
				_stroke(c,[[x+2,y],[10,y]],tint)
				draw_circle(c+Vector2(x,y),2.4,tint,false,1.4,true)
		"guide":
			for side in [-1,1]:
				_stroke(c,[[0,8],[side*4,6],[side*10,6],[side*10,-8],[side*5,-8],[0,-6],[0,8]],tint)
		"retry":
			draw_arc(c,8.6,-2.62,2.97,36,tint,1.6,true)
			_stroke(c,[[-8,-10],[-8,-4],[-2,-4]],tint)
		"back":
			_stroke(c,[[-2,-7],[-9,0],[-2,7]],tint)
			_stroke(c,[[-9,0],[9,0]],tint)
		"pause":
			_stroke(c,[[-3.5,-7],[-3.5,7]],tint,2.6)
			_stroke(c,[[3.5,-7],[3.5,7]],tint,2.6)

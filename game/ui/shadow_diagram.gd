extends Control
## Elevation of the current harbour puzzle, drawn in a 530 × 175 design space.

const BRIDGE := preload("res://scenes/rain_harbor/bridge.gd")
const PAPER := Color("e7dfcc")
const LAMP := Color("efbf7a")
const LINK := Color("79d6be")
const FRAME := Vector2(530, 175)
const X_SCALE := 24.0
const Y_SCALE := 18.0
const DECK := 133.0
const AXIS := 265.0

var mirror := false
var _stage := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func set_stage(stage: int) -> void:
	_stage = clampi(stage, 0, 2)
	queue_redraw()


func _x(depth: float) -> float:
	return AXIS + (depth - BRIDGE.CENTER) * X_SCALE


func _line(x1: float, y1: float, x2: float, y2: float, ink: Color, weight := 1.0) -> void:
	draw_line(Vector2(x1, y1), Vector2(x2, y2), ink, weight, true)


func _disc(x: float, y: float, radius: float, ink: Color) -> void:
	draw_circle(Vector2(x, y), radius, ink, true, -1.0, true)


func _draw() -> void:
	var ratio := minf(size.x / FRAME.x, size.y / FRAME.y)
	if ratio <= 0.0:
		return
	var offset := (size - FRAME * ratio) * 0.5
	if mirror:
		offset.x += FRAME.x * ratio
	draw_set_transform(offset, 0.0, Vector2(-ratio if mirror else ratio,ratio))
	var target: Vector2 = BRIDGE.FIRST if _stage == 0 else BRIDGE.SECOND
	var gap_center := _x((target.x + target.y) / 2.0)
	var panel_y := DECK - BRIDGE.SLAB.y * Y_SCALE
	var lens_y := DECK - BRIDGE.RIG.LAMP_Y * Y_SCALE
	# Reverse the point projection to find the trolley, then extend the two
	# actual panel corners to deck height. The shadow deliberately laps the piers.
	var magnification := (DECK - lens_y) / (panel_y - lens_y)
	var lens := Vector2(AXIS + (AXIS - gap_center) / (magnification - 1.0), lens_y)
	var half_width := BRIDGE.SLAB_SIZE.y * X_SCALE * 0.5
	var a := Vector2(AXIS - half_width, panel_y)
	var b := Vector2(AXIS + half_width, panel_y)
	var left := lens + (a - lens) * magnification
	var right := lens + (b - lens) * magnification
	_water()
	_pier(9.0, _x(BRIDGE.FIRST.x))
	_pier(_x(BRIDGE.FIRST.y), _x(BRIDGE.SECOND.x))
	_pier(_x(BRIDGE.SECOND.y), 521.0)
	_rail(a, b)
	draw_polygon(PackedVector2Array([lens, a, b]), PackedColorArray([
		Color(LAMP, 0.41), Color(LAMP, 0.055), Color(LAMP, 0.055)]))
	# The cone stops at the timber. Beyond it only the two construction rays remain.
	for point: Vector2 in [left, right]:
		draw_line(lens, point, Color(LAMP, 0.92), 1.25, true)
	draw_rect(Rect2(a.x, a.y - 2.5, b.x - a.x, 5.0), PAPER)
	for x: float in [a.x + 4.5, b.x - 4.5]:
		_line(x, a.y - 4.0, x, a.y + 4.0, Color(LAMP, 0.96), 2.0)
		_disc(x, a.y, 1.1, Color(PAPER, 1.0).darkened(0.73))
	_carriage(lens, Vector2(AXIS, panel_y))
	for thickness: float in [13.0, 7.0, 2.6]:
		var alpha := 0.045 if thickness > 8.0 else (0.14 if thickness > 4.0 else 1.0)
		draw_line(left, right, Color(LINK, alpha), thickness, true)
	for point: Vector2 in [left, right]:
		draw_circle(point, 4.4, Color(LINK, 0.58), false, 1.0, true)
		_disc(point.x, point.y, 2.4, LINK)
	_walker([93.0, AXIS, 436.0][_stage])


func _rail(a: Vector2, b: Vector2) -> void:
	var low := Color(PAPER, 0.28)
	var mid := Color(PAPER, 0.55)
	for side: float in [-1.0, 1.0]:
		var post := AXIS + side * 137.0
		_line(post, 11, post, DECK - 1, low, 2.0)
		_line(post, 37, post - side * 24.0, 13, low)
		_line(post - 4, DECK - 3, post + 4, DECK - 3, mid, 3.0)
		_line(post, 8, post, 17, mid, 3.0)
	_line(119, 8, 411, 8, mid, 1.4)
	_line(119, 13, 411, 13, mid)
	for i in range(-12, 13):
		var x := AXIS + i * 10.0
		_line(x, 8, x, 11.5 if i % 5 == 0 else 10.0, low)
	for point: Vector2 in [a, b]:
		var pin := point.x + signf(AXIS - point.x) * 4.5
		_line(pin, 14, pin, point.y - 2, Color(PAPER, 0.66))
		_line(pin - 3.0, 15, pin + 3.0, 15, mid, 3.0)


func _carriage(lens: Vector2, panel: Vector2) -> void:
	var x := lens.x
	_line(x - 10, 15.0, x + 10, 15.0, LAMP, 2.8)
	_line(x, 15.5, x, lens.y - 2.0, Color(LAMP, 0.8), 2.0)
	for side: float in [-1.0, 1.0]:
		_disc(x + side * 6.0, 10, 3.4, LAMP)
		_disc(x + side * 6.0, 10, 1.25, LAMP.darkened(0.70))
		# Short travel arrows beside the carriage leave the optical path clear.
		var tip := x + side * 29.0
		_line(x + side * 14.0, 21, tip, 21, Color(LAMP, 0.85))
		_line(tip, 21, tip - side * 4.0, 18, LAMP)
		_line(tip, 21, tip - side * 4.0, 24, LAMP)
	var axis := lens.direction_to(panel)
	var rim := axis.orthogonal()
	for i in range(6, 0, -1):
		_disc(x, lens.y, 3.3 * i, Color(LAMP, 0.024))
	var socket := lens - axis * 10.0
	draw_colored_polygon(PackedVector2Array([socket + rim * 3.0, socket - rim * 3.0,
		lens - rim * 7.0, lens + rim * 7.0]), LAMP.darkened(0.27))
	draw_line(lens - rim * 7.8, lens + rim * 7.8, LAMP, 2.1, true)
	_disc(x, lens.y, 3.7, LAMP)
	_disc(x, lens.y, 2.1, PAPER.lightened(0.8))


func _pier(start: float, end: float) -> void:
	var low := Color(PAPER, 0.29)
	draw_rect(Rect2(start, DECK, end - start, 7), Color(PAPER, 0.13))
	_line(start, DECK, end, DECK, Color(PAPER, 0.87), 1.75)
	_line(start, DECK + 7, end, DECK + 7, Color(PAPER, 0.49))
	for i in range(ceili((end - start) / 9.0)):
		var x := start + i * 9.0
		_line(x, DECK + 1, x, DECK + 5, low)
	for x: float in [start + 9, end - 9]:
		_line(x, DECK + 7, x, 159, low, 4.0)
		_line(x - 4, DECK + 9, x + 4, DECK + 9, Color(PAPER, 0.5), 2.5)
		_line(x, 153, x + signf(start + end - x * 2) * 11.0, DECK + 7, low, 1.25)


func _water() -> void:
	for i in 3:
		var path := PackedVector2Array()
		for j in 247:
			var x := float(j * 2 + 19)
			path.append(Vector2(x, 153.0 + i * 6.0 + 1.35 * sin(0.188 * x + i * 1.78)
				+ 0.8 * sin(0.091 * x + i * 0.81)))
		draw_polyline(path, Color(PAPER, 0.25 - i * 0.062), 1.0, true)


func _walker(x: float) -> void:
	var feet := DECK - 1.5
	_disc(x + 1.7, feet - 29.1, 3.4, PAPER)
	_line(x + 1.1, feet - 25.5, x - 0.3, feet - 13, PAPER, 5.9)
	_line(x, feet - 22.5, x - 5.1, feet - 17, PAPER, 2.3)
	_line(x - 5.1, feet - 17, x - 6.1, feet - 12.2, PAPER, 2.1)
	_line(x + 2, feet - 22.5, x + 5.2, feet - 16.3, PAPER, 2.3)
	_line(x + 5.2, feet - 16.3, x + 9.4, feet - 14, PAPER, 2.0)
	_line(x - 1.5, feet - 14.5, x - 5.4, feet, PAPER, 3.3)
	_line(x + 0.5, feet - 14.5, x + 5.1, feet - 8.2, PAPER, 3.4)
	_line(x + 5.1, feet - 8.8, x + 6.6, feet, PAPER, 3.0)
	for dx: float in [-5.4, 6.6]:
		_line(x + dx - 1.5, feet, x + dx + 3.5, feet, PAPER, 2.0)

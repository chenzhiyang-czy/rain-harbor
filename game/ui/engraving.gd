extends Control
## Quiet feedback marks rendered at viewport resolution.

var kind := "reticle"
var brass := Color("eec385")



func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _stroke(points: Array, color: Color, width := 1.3) -> void:
	var poly := PackedVector2Array()
	for pair in points:
		poly.append(Vector2(pair[0], pair[1]))
	draw_polyline(poly, color, width, true)


func _draw() -> void:
	if kind == "reticle":
		draw_circle(Vector2(5,5), 2.65, Color(0.01,0.02,0.02,0.48),true,-1,true)
		draw_circle(Vector2(5,5), 1.55, Color(1,0.99,0.89,0.82),true,-1,true)
	elif kind == "seal":
		draw_arc(Vector2(14,14),12.6,0,TAU,64,brass,1.3,true)
		_stroke([[8.5,14],[12.5,18],[20,10]],brass,1.8)

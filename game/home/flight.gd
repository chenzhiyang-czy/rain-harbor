extends Control
## A small flock of wading birds banks past the moon. The wings hinge at
## shoulder and elbow with a slight phase lag during the recovery stroke.

const FORMATION := [
	Vector3(0, 0, 1), Vector3(-41, -18, 0.92), Vector3(-73, -24, 0.75),
	Vector3(-39, 14, 0.84), Vector3(-79, 19, 0.73), Vector3(-106, 24, 0.66),
	Vector3(-161, 35, 0.62)
]
var time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	time += delta
	queue_redraw()


func _draw() -> void:
	var ratio := maxf(size.x/1280.0, size.y/720.0)
	var start := Vector2(size.x*0.5,size.y*0.5)
	var beat := fmod(time+6.6,31.0)
	if beat > 24.5:
		return
	var x := -146.0+beat*40.0
	for i in FORMATION.size():
		var offset: Vector3 = FORMATION[i]
		var age := time*0.88 - i*0.37
		var f := clampf((beat-0.1)/3.2,0.0,1.0) * clampf((24.4-beat)/4.0,0.0,1.0)
		var y := -150.0 - sin(beat*0.21)*49.0 + 0.028*x + 3.1*sin(age*1.6)
		var pt := start+Vector2(x+offset.x,y+offset.y)*ratio
		var scale_factor := ratio*offset.z*(1.0+0.053*sin(age))
		var flight := smoothstep(-0.61,0.32,sin(time*0.72 + i*0.73))
		var phase := age*(9.0+i*0.09)
		var dark := Color(0.019,0.044,0.059,0.86*f)
		draw_set_transform(pt,-0.08+0.09*sin(age),Vector2.ONE*scale_factor)
		for side in [-1,1]:
			var lift: float = -3.6+flight*4.9*sin(phase)
			var tip: float = -2.4+flight*6.1*sin(phase-0.79)+side*1.45*cos(age)
			var wing := PackedVector2Array([Vector2(0,0),Vector2(side*4.5,lift-0.6),
				Vector2(side*9.1,tip),Vector2(side*4.6,lift+0.92),Vector2(0,1.7)])
			draw_colored_polygon(wing,dark)
			draw_polyline(wing,Color(dark,0.50*f),0.72,true)
		draw_line(Vector2(-1.9,1.2),Vector2(2.4,0.2),dark,1.15,true)
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

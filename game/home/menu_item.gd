extends "res://ui/menu_action.gd"
## Keyboard and pointer activation use the same Button.

var number := ""
var current := false
var silent := false


func _draw() -> void:
	var heat := 1.0 if has_focus() or is_hovered() else _heat
	var light := GOLD if primary or current else PAPER.lerp(GOLD,heat)
	var c := size * 0.5
	var baseline := roundf(c.y + (face.get_ascent(font_px) - face.get_descent(font_px)) * 0.5)
	var tw := face.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_px).x
	var at := Vector2(roundf(c.x - tw / 2.0),baseline)
	if is_pressed():
		at.y += 1.2
		light = light.darkened(0.12)
	match style:
		"home":
			var hot := maxf(1.0 if primary else 0.0,heat)
			if hot > 0.01:
				# A moonlit glint traces the active row without enclosing it.
				for side in [-1.0,1.0]:
					var anchor := c + Vector2(side*(tw*0.5+22.0),0.0)
					var dim := Color(GOLD,hot*0.86)
					_diamond(anchor,3.1,dim)
					for j in 12:
						var start := anchor + Vector2(side*(6.0+j*4.0),0.0)
						draw_line(start,start+Vector2(side*4.0,0),Color(dim,dim.a*(1.0-j/12.0)),1.0)
			draw_string(face,at+Vector2(0,2),label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_px,Color(0.0,0.02,0.04,0.65))
			draw_string(face,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_px,light)
		"map":
			draw_rect(Rect2(0,0,size.x,size.y),Color(0.009,0.033,0.045,0.35+0.22*heat))
			draw_line(Vector2(0,size.y-1),Vector2(size.x,size.y-1),Color(light,0.88 if current else 0.27),2 if current else 1)
			draw_string(face,Vector2(18,baseline-1),number,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color(light,0.87))
			draw_string(face,Vector2(54,baseline),label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_px,light)
			if current:
				_diamond(Vector2(size.x-20,c.y),4,GOLD)
			if has_focus():
				draw_rect(Rect2(0,0,size.x,size.y),Color(GOLD,0.64),false,1.0)
		"enter":
			var base := Color("e3c28e").lerp(Color("ffdda8"),heat)
			if is_pressed():
				base = base.darkened(0.14)
			draw_rect(Rect2(Vector2.ZERO,size),base)
			var text_color := Color("172629")
			draw_rect(Rect2(4,4,size.x-8,size.y-8),Color(text_color,0.29),false,1.0)
			draw_string(face,Vector2(27,at.y),label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_px,text_color)
			var a := Vector2(size.x-35+_heat*4.0,c.y)
			_stroke(a,[[-26,0],[7,0]],text_color,1.4)
			_stroke(a,[[-1,-7],[7,0],[-1,7]],text_color,1.4)
			if has_focus():
				draw_rect(Rect2(-4,-4,size.x+8,size.y+8),Color(GOLD,0.72),false,1.0)
		"sound":
			var tint := Color(light,0.83+0.17*heat)
			for j in 5:
				var height := (2.0 if silent else 4.5+3.5*sin(j*1.3-1.0))
				_stroke(c,[[j*4.7-9.4,-height],[j*4.7-9.4,height]],tint,1.7)
			if silent:
				_stroke(c,[[-12,9],[12,-9]],tint,1.5)
			if has_focus():
				draw_arc(c,20,0,TAU,48,tint,1,true)
		_:
			super._draw()


func _diamond(p: Vector2, radius: float, color: Color) -> void:
	var a := Vector2(radius,0)
	var b := Vector2(0,radius)
	draw_colored_polygon(PackedVector2Array([p-a,p-b,p+a,p+b]),color)

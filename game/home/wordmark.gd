extends Control
## The working title is typography, separate from the art and the level names.
const CREAM := Color("fff4dd")
const SAND := Color("dfc18c")
var serif: Font
var roman: Font
var title := ""
var subtitle := ""


func _text_tracked(font: Font, text: String, y: float, px: int, spacing: float, tint: Color) -> void:
	var length := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x + (text.length()-1)*spacing
	var x := (size.x-length)*0.5
	for letter in text:
		draw_string(font,Vector2(x,y)+Vector2(0,2),letter,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(0,0.03,0.05,0.46))
		draw_string(font,Vector2(x,y),letter,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)
		x += font.get_string_size(letter,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x + spacing


func _draw() -> void:
	var center := Vector2(size.x*0.5,20)
	# A fine crescent, a small star, and a reflection echo the waterline.
	draw_arc(center,13.0,0,PI*2.0,64,Color(SAND,0.68),1.15,true)
	draw_arc(center+Vector2(4.6,-3),10.6,PI*0.4,PI*1.5,56,SAND,1.5,true)
	for signum in [-1.0,1.0]:
		for j in 26:
			var p := center+Vector2(signum*(23+j*3),0)
			draw_line(p,p+Vector2(signum*3,0),Color(SAND,0.68-j*0.025),0.82,true)
	var star := center+Vector2(7,-5)
	draw_colored_polygon(PackedVector2Array([star+Vector2(-3,0),star+Vector2(0,4),star+Vector2(3,0),star+Vector2(0,-4)]),CREAM)
	_text_tracked(serif,title,170,mini(132,int(340.0/maxi(2,title.length()))),20.0,CREAM)
	_text_tracked(roman,subtitle,218,16,5.1,SAND)

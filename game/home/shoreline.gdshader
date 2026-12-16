shader_type canvas_item;
render_mode unshaded;
void fragment(){
	vec2 uv = UV;
	float base = smoothstep(0.46,1.03,uv.y);
	float top = 1.0-smoothstep(0.03,0.24,uv.y);
	float caption = (1.0-smoothstep(0.08,0.46,uv.x))*smoothstep(0.49,0.78,uv.y);
	float border = smoothstep(0.55,0.78,length(uv-0.5));
	COLOR=vec4(0.006,0.017,0.026,clamp(0.96*base*base+0.59*top+0.41*caption+0.09*border,0.0,0.98));
}

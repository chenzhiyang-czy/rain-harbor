shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool linked = false;
uniform vec2 extent = vec2(2.28, 5.1);
varying vec3 world;

void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	vec2 border = (0.5 - abs(UV-0.5))*extent;
	float edge = min(border.x,border.y);
	float shimmer = sin(17.0*world.z + TIME*2.3 + 1.7*sin(8.0*world.x+TIME))
		* sin(world.x*11.3 - TIME*1.7 + sin(4.0*world.z));
	float grazing = pow(1.0-abs(dot(VIEW,NORMAL)), 3.0);
	vec3 rim = linked ? vec3(0.19,0.98,0.76) : vec3(1.0,0.55,0.17);
	vec3 ink = vec3(0.002,0.0048,0.009) + (0.47+shimmer*0.26+grazing)*vec3(0.002,0.008,0.011);
	float trace = exp(-max(0.0,edge)*(62.0-shimmer*13.0))*(0.78+0.2*shimmer);
	ALBEDO = ink + rim*(trace + 0.035*exp(-edge*7.5)*(1.0+shimmer));
}

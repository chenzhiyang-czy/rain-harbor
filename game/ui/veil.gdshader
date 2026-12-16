shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D cover : source_color, repeat_disable, filter_linear_mipmap;
uniform float panel = 0.0;
uniform float opening = 0.0;

// Sparse, independently drifting streaks in front of the camera. The plate
// stays fixed, so neither type nor the subject swims with the weather.
float rain(vec2 uv, float seed, float rate, float scale) {
	vec2 q = vec2(uv.x + 0.19*uv.y,uv.y - TIME * rate);
	q *= vec2(107.0, 9.0)*scale;
	vec2 cell = floor(q);
	float k = fract(52.982*fract(dot(cell,vec2(0.06711056,0.00583715))+seed));
	vec2 p = fract(q) - vec2(0.22+0.56*fract(k*15.43),0.5);
	float line = (1.0-smoothstep(0.0,0.087,abs(p.x))) * (1.0-smoothstep(0.0,0.37,abs(p.y)));
	return line * smoothstep(0.84,1.0,k);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float edge = 1.0-smoothstep(0.0,0.62,uv.x);
	float foot = smoothstep(0.69,1.05,uv.y);
	float vignette = smoothstep(0.24,0.72,length((uv-0.5)*vec2(1.12,1.0)));
	vec3 view;
	if (opening>0.5) {
		float ratio = (SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x) * 0.5625;
		vec2 crop = vec2(min(1.0,ratio),min(1.0,1.0/ratio));
		vec2 coord = (uv-0.5)*crop+0.5;
		view = textureLod(cover,coord,panel*4.2).rgb;
		vec2 xy = uv*vec2(ratio,1.0);
		float drops = rain(xy,0.0,0.72,1.00) + rain(xy,0.47,1.07,0.67);
		view += (vec3(0.064,0.091,0.106)+view*0.11)*drops;
	} else {
		view = textureLod(screen,uv,mix(0.18+edge*1.2,4.0,panel)).rgb;
	}
	vec3 ink = mix(vec3(0.012,0.029,0.049),vec3(0.023,0.060,0.080),uv.y);
	float density = (0.091+0.76*edge + 0.16*foot + 0.113*vignette);
	if (opening>0.5) density = 0.01+0.79*edge + 0.20*foot + 0.144*vignette;
	density = mix(min(density,0.975),0.846+0.079*edge,panel);
	float speck = fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(0.06711056,0.00583715))));
	COLOR = vec4(mix(view,ink,density) + (speck-0.5) * (0.018+0.006*edge),1.0);
}

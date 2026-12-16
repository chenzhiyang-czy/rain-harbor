shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, world_vertex_coords, blend_add, fog_disabled;

uniform float rain_strength = 0.34;
varying float opacity;
varying vec3 tint;

float light_pool(vec3 delta) {
	return 1.0 / (1.0 + 1.8*dot(delta,delta));
}

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	float speed = 6.5 + seed.y*3.3;
	float fall = fract(seed.x + TIME*speed/9.0);
	float height = 8.28 - fall*9.0;
	vec2 wind = vec2(-0.286,0.114) + vec2(0.064,0.041)*sin(TIME*0.83+seed.w);
	vec3 direction = vec3(wind.x,-1.0,wind.y);
	vec2 xz = MODEL_MATRIX[3].xz + wind*(fall*9.0);
	xz = mod(xz-CAMERA_POSITION_WORLD.xz+14.0,28.0)-14.0+CAMERA_POSITION_WORLD.xz;
	vec3 at = vec3(xz.x,height,xz.y);
	vec3 eye = CAMERA_POSITION_WORLD-at;
	float d = length(eye);
	float gate = smoothstep(0.43,1.67,d)*(1.0-smoothstep(8.0,13.93,d));
	bool over_gap = (xz.y >= -8.28 && xz.y <= -4.14) || (xz.y >= -14.49 && xz.y <= -10.35);
	if ((abs(xz.x)<2.1 && xz.y<8.07 && xz.y>-18.21 && !over_gap)
			|| (xz.x< -2.1 && xz.x> -5.81 && xz.y<0.0 && xz.y> -9.93)) {
		gate *= smoothstep(-0.025,0.078,height);
	}
	if (xz.x< -1.09 && xz.x> -5.82 && xz.y< -1.50 && xz.y> -9.10 && height<2.5) {
		gate = 0.0;
	}
	float warmth = light_pool(at-vec3(1.32,3.49,-2.74)) + light_pool(at-vec3(1.32,3.42,-9.20))
		+ light_pool(at-vec3(1.32,3.42,-17.38)) + light_pool(at-vec3(-2.175,2.25,-1.40))
		+ light_pool(at-vec3(4.45,1.82,-5.78));
	tint = vec3(0.29,0.42,0.56) + vec3(2.42,1.14,0.33)*warmth;
	opacity = gate*rain_strength*(0.22+0.77*seed.z*seed.z)/(1.0+d*0.10);
	vec3 across = normalize(cross(eye,direction)+vec3(0.0001));
	float exposure = (0.011+0.012*seed.w)*speed;
	float width = max(0.0025+0.0024*seed.z,0.00172*d);
	VERTEX = at + direction*((UV.y-0.5)*exposure) + across*((UV.x-0.5)*width);
}

void fragment() {
	vec2 f = UV*2.0-1.0;
	float streak = max(0.0,1.0-dot(f,f));
	ALBEDO = tint;
	ALPHA = opacity * streak * streak;
}

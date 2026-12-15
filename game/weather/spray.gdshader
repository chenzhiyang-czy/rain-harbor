shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, world_vertex_coords, blend_add, fog_disabled;

varying float age;
varying float brightness;
varying float spray;
varying vec3 color_tint;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	float time = TIME*(0.84+seed.z*0.66)+seed.x;
	float cycle = floor(time);
	age = min(fract(time)*3.25,1.0);
	vec3 p = MODEL_MATRIX[3].xyz;
	p.xz += (fract(vec2(0.5961,0.8127)*cycle+seed.yw)-0.5)*0.12;
	p.y = 0.0053;
	float d = distance(p,CAMERA_POSITION_WORLD);
	float fade = 1.0-smoothstep(5.0,11.5,d);
	// Include the maximum ring radius so no ripples hang over the missing planks.
	if (abs(p.x) < 2.1 && (abs(p.z + 6.21) < 2.15 || abs(p.z + 12.42) < 2.15)) {
		fade = 0.0;
	}
	spray = step(0.68,seed.w);
	vec2 f = UV*2.0 - 1.0;
	// A few specular droplets leave the film on impact and fall back under gravity.
	if (spray>0.5) {
		float t = age * (0.11+seed.y*0.09);
		p.y += 4.905*t*((0.11+seed.y*0.09)-t);
		p.xz += vec2(seed.x-0.64,seed.y-0.42)*t*0.67;
		VERTEX = p + INV_VIEW_MATRIX[0].xyz*f.x*0.004 + vec3(0.0,0.007*f.y,0.0);
	} else {
		float radius = 0.006+sqrt(age)*(0.024+0.042*seed.z);
		VERTEX = p + vec3(f.x,0.0,f.y)*radius;
	}
	float warm = max(1.0-smoothstep(0.0,4.1,distance(p.xz,vec2(1.32,-2.74))),
		1.0-smoothstep(0.0,4.1,distance(p.xz,vec2(1.32,-9.20))));
	color_tint = mix(vec3(0.21,0.32,0.47),vec3(0.72,0.43,0.21),warm);
	brightness = fade*(1.0-age)*(0.16+0.28*seed.x);
	if (age>=1.0 || fade<=0.0) {
		VERTEX = p;
	}
}

void fragment() {
	vec2 f = UV*2.0-1.0;
	float r = length(f);
	float ring = 1.0-smoothstep(0.0,0.22,abs(r-0.78));
	float lobes = (0.12+0.88*abs(f.x-f.y));
	ALBEDO = color_tint;
	ALPHA = brightness*mix(ring*lobes,max(0.0,1.0-r),spray);
}

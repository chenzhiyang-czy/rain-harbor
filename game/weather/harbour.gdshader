shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D ripples : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float trail_energy = 1.0;
varying vec3 surface_pos;
varying vec2 gradient;

// Wavenumbers are radians per metre. The derivative travels with each swell.
vec3 swell(vec2 p, vec2 k, float amplitude, float rate) {
	float a = dot(p, k) + TIME * rate;
	return vec3(k * (amplitude * cos(a)), amplitude * sin(a));
}

void vertex() {
	// Concentrate triangles around both ends of the pier and thin out towards the horizon.
	vec2 uv = VERTEX.xz;
	vec2 q = uv * uv;
	vec2 q8 = q * q;
	q8 *= q8;
	VERTEX.xz = uv * (vec2(14.5, 22.0) + 44.0*q*q + 350.0*q8*q8);
	vec2 p = VERTEX.xz + MODEL_MATRIX[3].xz;
	float d = length(p - CAMERA_POSITION_WORLD.xz);
	vec3 wave = swell(p, vec2(1.32,-2.18), 0.034, 2.64)
			  + swell(p, vec2(-0.34,1.19), 0.023, 1.88)
			  + swell(p, vec2(3.81,1.41), 0.017, 3.45)
			  + swell(p, vec2(-1.84,-4.45), 0.012, 4.14)
			  + swell(p, vec2(1.41,-8.80), 0.006, 5.68);
	wave *= 1.0 - smoothstep(15.0, 52.0, d);
	VERTEX.y += wave.z;
	surface_pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	gradient = wave.xy;
}

// Approximate the broken trail of an off-screen emitter, which SSR cannot see.
// The lobe is narrow across the line of sight and broad along it, especially at dusk.
float glimmer(vec3 lamp, vec3 eye, vec3 n, float spread) {
	vec3 l = lamp - surface_pos;
	vec3 h = eye + normalize(l);
	vec2 delta = h.xz - h.y*n.xz;
	float off_axis = dot(delta, vec2(eye.z, -eye.x));
	float along = dot(delta, eye.xz);
	float cone = 0.009 + h.y*spread;
	float shine = exp2(-off_axis*off_axis/(cone*cone) - along*along/(0.034*h.y*h.y + 0.0001));
	return shine * smoothstep(0.25, 0.7, length(eye.xz)) * smoothstep(0.0, 0.25, -dot(eye.xz,normalize(l).xz));
}

void fragment() {
	vec2 p = surface_pos.xz;
	vec3 offset = CAMERA_POSITION_WORLD - surface_pos;
	float d = length(offset);
	vec3 eye = offset/d;
	vec2 a = texture(ripples, p*vec2(0.045,0.111) + TIME*vec2(0.006,-0.029)).rg - 0.5;
	vec2 b = texture(ripples, p.yx*vec2(0.172,-0.085) + TIME*vec2(0.031,0.005)).gr - 0.5;
	vec2 c = texture(ripples, p*vec2(0.371,0.533) + TIME*vec2(-0.058,0.034)).rg - 0.5;
	vec2 slope = gradient + a*vec2(0.43,0.82) + b*vec2(0.34,-0.56) + c*0.126;
	vec3 n = normalize(vec3(-slope.x,1.0,-slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n,0.0)).xyz);
	float rough = smoothstep(8.0,90.0,d);
	ROUGHNESS = 0.106 + 0.082*rough + abs(c.x)*0.21;
	SPECULAR = 0.35;
	METALLIC = 0.0;
	float under_boat = length((p-vec2(4.45,-7.72))*vec2(0.57,0.24));
	float open_water = smoothstep(0.61,1.33,under_boat)
		* smoothstep(-0.16,1.95,length(max(abs(p-vec2(0.0,-5.05))-vec2(2.1,13.15),vec2(0.0))));
	ALBEDO = mix(vec3(0.004,0.018,0.026),vec3(0.008,0.041,0.047),open_water);
	float boat = glimmer(vec3(4.45,1.81,-5.78), eye,n,0.044)
		+ 0.36*glimmer(vec3(3.16,1.53,-6.99), eye,n,0.073)
		+ 0.49*glimmer(vec3(4.45,2.23,-10.88), eye,n,0.039);
	float pier = glimmer(vec3(1.32,3.49,-2.74),eye,n,0.045)
		+ 0.69*glimmer(vec3(1.32,3.42,-9.2),eye,n,0.045)
		+ 0.68*glimmer(vec3(1.32,3.42,-17.38),eye,n,0.039)
		+ 0.44*glimmer(vec3(-2.17,2.24,-1.40),eye,n,0.044);
	float horizon = glimmer(vec3(1.55,13.38,-86.0),eye,n,0.028);
	float sidelight = glimmer(vec3(3.25,2.33,-6.27),eye,n,0.028);
	vec3 lights = vec3(1.0,0.442,0.139)*(0.31*boat+0.19*pier)
		+ vec3(1.0,0.688,0.359)*0.66*horizon
		+ vec3(0.16,0.004,0.001)*sidelight;
	float crest = smoothstep(-0.22,0.28, dot(n.xz,eye.xz));
	EMISSION = (0.27 + 0.73*open_water) * (lights*trail_energy +
		vec3(0.004,0.013,0.023)*(0.36+crest)*(1.0-clamp(eye.y,0.0,1.0)));
}

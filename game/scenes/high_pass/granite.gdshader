shader_type spatial;
render_mode cull_disabled;
uniform sampler2D scar : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying vec3 slope;

void vertex(){
	wp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	slope = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment(){
	vec3 n=normalize(slope);
	vec3 w=pow(abs(n),vec3(3.0));
	w/=max(0.0001,w.x+w.y+w.z);
	vec2 side=vec2(wp.x+wp.z*0.31,wp.y+wp.z*0.13-wp.x*0.19);
	vec2 p=side*vec2(0.042,0.021);
	float seams=texture(scar,p).r;
	float ragged=texture(scar,p*0.276+vec2(0.437,0.025)).r;
	float micro=texture(scar,wp.zy*0.22).r*w.x + texture(scar,wp.xz*0.22).r*w.y + texture(scar,wp.xy*0.22).r*w.z;
	float grain=0.42*micro+0.58*seams;
	float snow=smoothstep(0.52,0.685,n.y + (grain-0.5)*1.42 + (ragged-0.51)*0.6 + clamp(wp.y*0.007,-0.18,0.14));
	vec3 stone=mix(vec3(0.021,0.027,0.035),vec3(0.226,0.203,0.188),grain*grain*1.72);
	stone*=mix(0.42,1.13,smoothstep(0.23,0.56,seams));
	vec3 ice=mix(vec3(0.31,0.418,0.54),vec3(0.91,0.95,0.965),grain);
	ALBEDO=mix(stone,ice,snow);
	ROUGHNESS=mix(0.87,0.7,snow);
	float haze=1.0-smoothstep(-42.0,-3.8,wp.y);
	EMISSION=vec3(0.17,0.24,0.33)*haze;
}

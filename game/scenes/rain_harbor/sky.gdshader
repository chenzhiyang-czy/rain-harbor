shader_type sky;
uniform sampler2D dusk : filter_linear, repeat_enable;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;

void sky() {
	vec3 d = EYEDIR;
	float u = atan(d.x, -d.z) * 0.15915494 + 0.635;
	vec3 light = texture(dusk, vec2(u, 0.5 - asin(clamp(d.y,-1.0,1.0)) * 0.3183099)).rgb;
	vec2 q = d.xz / (0.21 + max(0.0,d.y)) * 0.105;
	float mist = texture(clouds, q).r*0.7 + texture(clouds, q*2.37).r*0.3;
	float cloud = smoothstep(0.22,0.76,mist);
	vec3 base = mix(vec3(0.052,0.108,0.18), vec3(0.003,0.012,0.033),smoothstep(-0.12,0.7,d.y));
	vec3 glow = min(light,vec3(3.0))*vec3(0.037,0.072,0.11);
	COLOR = base*0.58 + glow*mix(0.09,0.86,cloud)*(1.0-smoothstep(0.05,0.8,d.y));
}

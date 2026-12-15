shader_type sky;
uniform sampler2D weather : filter_linear_mipmap, repeat_enable;
uniform sampler2D alpine : filter_linear, repeat_enable;

void sky() {
	vec3 v = EYEDIR;
	vec3 sun = normalize(vec3(0.315, 0.182, -1.0));
	float disk = length(v-sun);
	float a = smoothstep(-0.03,0.48,v.y);
	vec3 fog = vec3(0.83,0.59,0.43);
	vec3 blue = mix(vec3(0.42,0.63,0.91),vec3(0.062,0.159,0.325),smoothstep(0.14,0.88,v.y));
	vec2 sph = vec2(atan(v.x,-v.z)*0.15915494+0.44, 0.5-asin(clamp(v.y,-1.0,1.0))*0.3183099);
	vec3 hdr = min(vec3(1.5),texture(alpine,sph).rgb);
	vec3 col = mix(fog,blue,pow(a,0.5)) + hdr*vec3(0.11,0.12,0.17);
	vec2 p = v.xz/(0.08+max(0.0,v.y))*vec2(0.087,0.137);
	float cirrus = texture(weather,p).r*0.7+texture(weather,p*3.14).r*0.3;
	col = mix(col, vec3(1.0,0.865,0.783),smoothstep(0.46,0.76,cirrus)*0.46);
	col += vec3(1.0,0.49,0.205)*(0.43*exp(-disk*4.0)+1.25*exp(-disk*19.0)+3.9*exp(-disk*75.0));
	col += vec3(12.0,8.9,6.2)*(1.0-smoothstep(0.010,0.013,disk));
	COLOR = mix(vec3(0.31,0.429,0.57),col,smoothstep(-0.24,0.06,v.y));
}

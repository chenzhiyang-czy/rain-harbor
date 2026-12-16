shader_type spatial;
uniform sampler2D timber : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D frost : filter_linear_mipmap, repeat_enable;
varying vec3 p;
varying float up;
void vertex(){
	p = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	up=(MODEL_NORMAL_MATRIX*NORMAL).y;
}
void fragment(){
	vec2 q=p.zx*vec2(0.5,0.33);
	float mask=texture(frost,p.xz*0.148).r*0.65+texture(frost,p.xz*0.63).r*0.35;
	float fleck=texture(frost,p.zx*3.8).r;
	float snow=smoothstep(0.556,0.675,mask+smoothstep(0.35,2.07,abs(p.x))*0.32+0.15*(fleck-0.5))*smoothstep(0.3,0.95,up);
	vec3 base=texture(timber,q).rgb*vec3(0.756,0.675,0.553)+vec3(0.023,0.022,0.024);
	vec3 white=mix(vec3(0.514,0.6,0.653),vec3(0.895,0.937,0.964),fleck);
	ALBEDO=mix(base,white,snow);
	ROUGHNESS=mix(0.46,0.81,snow);
	NORMAL_MAP=texture(grain,q).rgb;
	NORMAL_MAP_DEPTH=0.74-snow*0.51;
}

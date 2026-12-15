shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D planks : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pools : filter_linear_mipmap, repeat_enable;
varying vec3 pos;
void vertex() {
	pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	float p=texture(pools,pos.xz*0.073).r;
	float wet=smoothstep(0.27,0.62,p);
	vec3 wood=texture(planks,UV).rgb;
	float r=texture(wear,UV).r;
	ALBEDO=wood*vec3(0.35,0.47,0.61)*(1.0-0.23*wet);
	ROUGHNESS=mix(0.21*r+0.085,0.04+0.051*r,wet);
	SPECULAR=0.51;
	NORMAL_MAP=texture(grain,UV).xyz;
	NORMAL_MAP_DEPTH=mix(0.33,0.065,wet);
	// Rain pools lose the deep mill grooves but keep a thin wet clear coat.
	CLEARCOAT=0.10+0.41*wet;
	CLEARCOAT_ROUGHNESS=0.115;
}

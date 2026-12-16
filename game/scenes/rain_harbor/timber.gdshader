shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D planks : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pools : filter_linear_mipmap, repeat_enable;
uniform sampler2D reflection : source_color, filter_linear, repeat_disable;
uniform bool mirror_active = false;
varying vec3 pos;
void vertex() {
	pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	float p=texture(pools,pos.xz*0.073).r;
	float wet=smoothstep(0.29,0.575,p);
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
	if(mirror_active && pos.y > -0.015) {
		vec2 size = vec2(textureSize(reflection,0));
		vec2 pixel = 1.0 / size;
		vec2 uv = vec2(1.0-SCREEN_UV.x, SCREEN_UV.y);
		vec2 grain_vector = NORMAL_MAP.xy-0.5;
		float board = fract(sin(floor(-pos.z/0.207)*175.513)*127.51)-0.5;
		vec2 rain = texture(pools,pos.xz*0.65).rg-0.5;
		vec2 wobble = vec2(grain_vector.x*0.062,grain_vector.y*0.135) + rain*0.016;
		uv += wobble*(1.0-0.65*wet) + vec2(0.0,board*0.009);
		vec2 spread = pixel*vec2(1.9,3.2)*(1.58-wet);
		vec3 radiance = texture(reflection,uv).rgb*0.24;
		for(int i=0;i<8;i++){
			float a = float(i)*2.39996;
			radiance += 0.095*texture(reflection,uv+vec2(cos(a),sin(a))*spread*sqrt(float(i)+1.0)).rgb;
		}
		float grazing = pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.0);
		EMISSION = radiance*(0.15+0.59*wet)*(0.47+0.90*grazing);
	}
}

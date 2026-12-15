shader_type spatial;
render_mode cull_disabled;
uniform vec3 base;
uniform vec3 lit;
uniform float polish;
uniform float alloy;
uniform float grain;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
varying vec3 place;
varying vec3 facing;
void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment(){
	vec2 uv = abs(facing.x) > abs(facing.z) ? place.zy : place.xy;
	if(abs(facing.y)>0.76) uv = place.xz;
	vec2 st=uv*vec2(0.84*grain,0.39);
	float patina=texture(cloud,st).r;
	patina = mix(patina, texture(cloud,st*vec2(2.78,1.1)).r, 0.27);
	float dirt=texture(cloud,uv*0.47).r;
	float h=smoothstep(0.16,0.84,patina*0.58+0.42*dirt);
	vec3 pigment=base*mix(0.61,1.26,h);
	ALBEDO=pigment;
	ROUGHNESS=clamp(polish+0.28*(h-0.5),0.09,0.94);
	METALLIC=alloy;
	EMISSION=lit*mix(0.48,1.24,h);
	if(!FRONT_FACING) NORMAL = -NORMAL;
}

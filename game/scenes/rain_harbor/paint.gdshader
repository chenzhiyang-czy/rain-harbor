shader_type spatial;
render_mode cull_disabled;
uniform vec3 base;
uniform vec3 lit;
uniform float polish;
uniform float alloy;
uniform bool wood;
uniform bool glass;
uniform bool boat;
uniform bool fiber;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform sampler2D oak : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec2 uv = abs(facing.x) > abs(facing.z) ? place.zy : place.xy;
	if(abs(facing.y) > 0.76) uv = place.xz;
	float dirt = texture(cloud,uv*0.42).r;
	float drips = texture(cloud,uv*vec2(2.7,0.14)).r;
	float speck = texture(cloud,uv*6.2).r;
	float age = 0.37*dirt+0.36*drips+0.27*speck;
	float chip = smoothstep(0.611,0.679,age);
	float polish_loss = age-0.5;
	vec3 pigment = base*mix(0.72,1.23,age);
	float relief = speck*0.0004;
	if(wood) {
		float seam = fract(uv.x*7.0);
		float stripe = floor(uv.x*7.0);
		float tint = fract(sin(stripe*2.267)*73.6);
		vec2 cut = vec2(uv.y*0.43+tint,0.0625+0.103*(seam-0.5)+floor(tint*7.99)*0.125);
		vec3 bark = texture(oak,cut).rgb;
		float fiber_tone = clamp(bark.r*3.55,0.14,1.52);
		pigment *= (0.49+0.57*fiber_tone)*(0.73+0.40*tint);
		pigment = mix(pigment,bark*0.56,chip*0.65);
		relief += 0.002*chip+0.0023*fiber_tone;
	} else if(boat || alloy > 0.43) {
		float brine = 1.0-smoothstep(-0.55,-0.37,place.y+0.074*drips);
		pigment = mix(pigment,vec3(0.115,0.044,0.012),chip*0.54);
		pigment *= 1.0-0.59*brine;
		relief += 0.00089*chip;
	} else if(fiber) {
		pigment *= 0.56+0.69*speck;
		relief += speck*0.0015;
	}
	float splash = 1.0-smoothstep(-0.09,0.36,place.y+drips*0.065);
	ALBEDO = pigment*(1.0-0.33*splash);
	ROUGHNESS = clamp(polish+0.34*polish_loss-0.094*splash,0.13,0.93);
	METALLIC = alloy;
	EMISSION = lit;
	if(glass) {
		float streak = texture(cloud,uv*vec2(5.7,0.22)).r;
		float smoke = clamp(0.36+0.59*dirt+0.30*streak,0.42,1.0);
		float falloff = 0.7+0.32*smoothstep(0.92,2.12,place.y);
		EMISSION *= smoke*falloff;
		ROUGHNESS = 0.17+streak*0.18;
		relief = streak*0.00055;
	}
	vec3 dpdx = dFdx(VERTEX), dpdy = dFdy(VERTEX);
	vec3 u = cross(dpdy,NORMAL), v = cross(NORMAL,dpdx);
	float det = dot(dpdx,u);
	vec3 slope = sign(det)*(dFdx(relief)*u+dFdy(relief)*v);
	NORMAL = normalize(max(abs(det),1e-9)*NORMAL-slope);
}

shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_add, fog_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.76, 0.47);
uniform float strength : hint_range(0.0, 0.5) = 0.102;

void fragment() {
	// CylinderMesh maps the side wall into the first half of the UV atlas.
	float depth_along = clamp(UV.y * 2.0, 0.0, 1.0);
	float forward = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float profile = smoothstep(0.0, 0.5, forward) * (0.54 + 0.46 * forward);
	float falloff = (1.0 - smoothstep(0.07, 1.0, depth_along)) / (1.0 + depth_along * 3.2);
	float near_fade = smoothstep(0.18, 1.1, length(VERTEX));
	ALBEDO = tint;
	ALPHA = strength * profile * falloff * near_fade;
}

shader_type canvas_item;
render_mode unshaded;
uniform sampler2D landscape : source_color, filter_linear_mipmap;
uniform sampler2D weather_noise : repeat_enable,filter_linear_mipmap;

// Project a plane of capillary ripples and reflected light onto the lake only.
// The artwork is never displaced, so the timber and distant ridges stay still.
float shimmer(vec2 p, float clock) {
	vec2 direction = vec2(1.0,0.29);
	vec2 fetch = vec2(p.x*0.84, p.y*5.35);
	float a = texture(weather_noise,fetch + vec2(0.018,0.061)*clock).r;
	float b = texture(weather_noise,fetch*1.68 + direction*clock*0.054).r;
	return a*0.57+b*0.43;
}

void fragment() {
	vec2 uv = UV;
	float aspect = (SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x) / (1672.0/941.0);
	vec2 crop = vec2(min(aspect,1.0),min(1.0,1.0/aspect));
	vec2 p = (uv-vec2(0.5))*crop+vec2(0.5);
	vec3 view = texture(landscape,p).rgb;
	float t = TIME;
	float y = p.y - 0.559;
	float lake = smoothstep(0.001,0.021,y);
	float pier = (0.043+max(0.0,y-0.085)*0.62);
	float water = smoothstep(pier,pier+0.034,abs(p.x-0.718))*lake;
	float d = max(0.032, y+0.053);
	float rough = shimmer(vec2((p.x-0.7)/d*0.43,0.32/d),t);
	float glints = pow(clamp((rough-0.465)*3.5,0.0,1.0),2.1);
	float lane = exp(-pow(abs((p.x-0.706)/(0.057+d*0.46)),2.0));
	view += (vec3(0.029,0.055,0.071) + lane*vec3(0.22,0.17,0.116)) * glints * water;
	view *= 1.0 + water * (rough-0.5) * 0.41;
	float fog_a = texture(weather_noise,vec2(p.x*0.43-t*0.005,p.y*1.7+0.18)).r;
	float fog_b = texture(weather_noise,vec2(p.x*0.86+t*0.009,p.y*3.87)).r;
	float fog = (smoothstep(0.30,0.89,fog_a*0.66+fog_b*0.34)) * exp(-pow(abs(p.y-0.442)*9.9,2.0));
	view = mix(view, vec3(0.54,0.68,0.72), fog*0.31);
	// Breathing light from the wick catches the damp wood and the coat.
	vec2 lamp = (p-vec2(0.735,0.714))*vec2(1.777,1.0);
	float strength = 0.85+0.076*sin(t*4.7)+0.087*sin(t*7.4)+0.047*cos(t*15.1);
	view += vec3(1.0,0.38,0.068)*strength*(0.115*exp(-length(lamp)*23.0) + 0.17*exp(-length(lamp)*79.0));
	float left = 1.0-smoothstep(0.0,0.515,uv.x);
	float edge = smoothstep(0.27,0.81,length((uv-0.5)*vec2(1.12,1.0)));
	float vignette = 0.12*edge + 0.38*left + 0.22*smoothstep(0.81,1.0,uv.y);
	view = mix(view, vec3(0.003,0.014,0.025), vignette);
	COLOR = vec4(view,1.0);
}

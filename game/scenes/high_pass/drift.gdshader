shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, world_vertex_coords;
varying float veil;
void vertex(){
	vec4 r=INSTANCE_CUSTOM;
	float t=TIME*(0.61+0.55*r.w);
	vec3 cam=CAMERA_POSITION_WORLD;
	vec3 offset=vec3(t*0.77+0.31*sin(t*1.73+r.z*18.0),-t*(0.85+r.x*0.56),sin(t+r.y*9.0)*0.44-t*0.19);
	vec3 pos=mod(MODEL_MATRIX[3].xyz+offset-cam+vec3(10.0),vec3(20.0))-vec3(10.0)+cam;
	float dist=distance(cam,pos);
	veil=smoothstep(0.31,1.5,dist)*(1.0-smoothstep(6.5,9.9,dist))*(0.44+0.47*r.z);
	float radius=(0.012+0.022*r.y)*max(1.0,dist*0.23);
	VERTEX=pos+INV_VIEW_MATRIX[0].xyz*((UV.x-0.5)*radius)+INV_VIEW_MATRIX[1].xyz*((UV.y-0.5)*radius*1.36);
}
void fragment(){
	float f=length(UV*2.0-1.0);
	ALBEDO=vec3(1.34,1.24,1.15);
	ALPHA=veil*(1.0-smoothstep(0.13,1.0,f));
}

shader_type spatial;
render_mode diffuse_burley, cull_disabled;
varying vec2 water_pos;
void vertex() {
	water_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
}
void fragment() {
	float wave=sin(water_pos.x*0.48+water_pos.y*0.35+TIME*1.4);
	float cross_wave=sin(water_pos.x*0.23-water_pos.y*0.71-TIME*0.9);
	float ripple=wave*cross_wave;
	ALBEDO=mix(vec3(0.10,0.39,0.49),vec3(0.28,0.65,0.69),0.5+0.5*ripple);
	ROUGHNESS=0.30;
	SPECULAR=0.48;
	NORMAL=normalize(NORMAL+vec3(0.07*wave,0.0,0.07*cross_wave));
}

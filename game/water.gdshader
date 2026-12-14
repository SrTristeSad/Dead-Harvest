shader_type spatial;
render_mode diffuse_burley, cull_disabled;
varying vec2 water_pos;
varying float depth;
void vertex() {
	water_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
	depth=UV.x;
}
void fragment() {
	float wave=sin(water_pos.x*0.48+water_pos.y*0.35+TIME*1.4);
	float cross_wave=sin(water_pos.x*0.23-water_pos.y*0.71-TIME*0.9);
	float ripple=wave*cross_wave;
	float deep=smoothstep(0.06,3.1,depth);
	vec3 shallows=vec3(0.25,0.44,0.36);
	vec3 depths=vec3(0.045,0.18,0.23);
	vec3 base=mix(shallows,depths,deep);
	float edge=(1.0-smoothstep(0.035,0.24,depth))*smoothstep(0.0,0.035,depth);
	ALBEDO=base+0.025*ripple+vec3(0.09,0.11,0.08)*edge;
	// From beneath, show the lighter moving underside instead of opaque dark ground.
	if (!FRONT_FACING) {
		ALBEDO=mix(vec3(0.14,0.36,0.38),vec3(0.39,0.57,0.52),0.5+0.5*ripple);
	}
	ROUGHNESS=0.30;
	SPECULAR=0.48;
	NORMAL=normalize(NORMAL+vec3(0.036*wave,0.0,0.045*cross_wave));
}

shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform bool wind_enabled = true;
void vertex() {
	if (wind_enabled) {
	vec2 anchor=MODEL_MATRIX[3].xz;
	float bend=clamp(VERTEX.y/0.48,0.0,1.0);
	bend*=bend;
	float gust=sin(TIME*1.65+anchor.x*0.28+anchor.y*0.19);
	float sway=sin(TIME*2.4+anchor.y*0.44-anchor.x*0.16);
	VERTEX.x+=bend*(0.045*gust+0.018*sway);
	VERTEX.z+=bend*0.030*sway;
	}
}
void fragment() {
	ALBEDO=COLOR.rgb;
	ROUGHNESS=1.0;
}

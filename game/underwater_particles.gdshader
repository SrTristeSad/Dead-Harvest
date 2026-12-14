shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
uniform bool bubble = false;

void fragment() {
	float rim = pow(1.0-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0),2.0);
	vec3 tint = bubble ? vec3(0.76,0.92,0.91) : vec3(0.58,0.68,0.54);
	ALBEDO = tint * COLOR.rgb;
	ALPHA = COLOR.a * (bubble ? mix(0.06,0.62,rim) : 0.42);
}

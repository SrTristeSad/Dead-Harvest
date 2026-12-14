shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform bool wind_enabled = true;
uniform vec2 wind_direction = vec2(1.0, 0.0);
uniform float wind_strength : hint_range(0.0, 1.0) = 0.25;
void vertex() {
	if (wind_enabled) {
		vec2 anchor = MODEL_MATRIX[3].xz;
		float bend = clamp(VERTEX.y / 0.65, 0.0, 1.0);
		bend *= bend;
		float phase = dot(anchor, wind_direction) * 0.39;
		float gust = 0.48 + 0.34 * sin(TIME * 1.65 - phase)
			+ 0.18 * sin(TIME * 2.4 - phase * 1.4);
		vec3 direction = vec3(wind_direction.x, 0.0, wind_direction.y);
		vec2 local_wind = vec2(dot(direction, normalize(MODEL_MATRIX[0].xyz)),
			dot(direction, normalize(MODEL_MATRIX[2].xyz)));
		VERTEX.xz += local_wind * (0.18 * bend * gust * wind_strength);
	}
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
}

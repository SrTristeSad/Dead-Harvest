shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform bool wind_enabled = true;
uniform vec2 wind_direction = vec2(1.0, 0.0);
uniform float wind_strength : hint_range(0.0, 1.0) = 0.25;

void vertex() {
	if (wind_enabled) {
		vec2 anchor = MODEL_MATRIX[3].xz;
		// The normalized model is one unit tall. Roots remain fixed.
		float bend = smoothstep(0.15, 1.0, VERTEX.y);
		bend *= bend;
		float wave = dot(anchor, wind_direction) * 0.19;
		float gust = 0.55 + 0.27 * sin(TIME * 1.2 - wave)
			+ 0.18 * sin(TIME * 2.1 - wave * 1.7);
		vec3 direction = vec3(wind_direction.x, 0.0, wind_direction.y);
		vec2 local_wind = vec2(dot(direction, normalize(MODEL_MATRIX[0].xyz)),
			dot(direction, normalize(MODEL_MATRIX[2].xyz)));
		// All crowns share a wind field; different positions have different phases.
		VERTEX.xz += local_wind * (0.048 * bend * gust * wind_strength);
	}
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.94;
}

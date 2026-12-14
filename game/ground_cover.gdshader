shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform bool wind_enabled = true;
uniform vec2 wind_direction = vec2(1.0, 0.0);
uniform float wind_strength : hint_range(0.0, 1.0) = 0.25;
uniform float contact_strength : hint_range(0.0, 1.0) = 0.0;
uniform bool canopy_enabled = false;
uniform sampler2D canopy_mask : filter_linear, repeat_disable;
uniform float canopy_strength : hint_range(0.0, 0.5) = 0.0;
varying vec2 cover_ground;
uniform vec4 contact_now = vec4(0.0);
uniform vec4 contact_trail_0 = vec4(0.0);
uniform vec4 contact_trail_1 = vec4(0.0);
uniform vec4 contact_trail_2 = vec4(0.0);

// Each stamp stores ground position and remaining influence.
// A vertical check keeps a player on an upper floor from bending grass below.
vec3 contact_bend(vec3 anchor, vec4 stamp) {
	vec2 offset = anchor.xz - stamp.xz;
	float d = length(offset);
	float influence = (1.0 - smoothstep(0.18, 1.05, d))
		* (1.0 - smoothstep(0.25, 0.65, abs(anchor.y - stamp.y))) * stamp.w;
	vec2 direction = offset / max(d, 0.08);
	return vec3(direction * influence, influence);
}

void vertex() {
	cover_ground = MODEL_MATRIX[3].xz;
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
	if (contact_strength > 0.0) {
		vec3 anchor = MODEL_MATRIX[3].xyz;
		vec3 effect = contact_bend(anchor, contact_now);
		vec3 trailing = contact_bend(anchor, contact_trail_0);
		if (trailing.z > effect.z) { effect = trailing; }
		trailing = contact_bend(anchor, contact_trail_1);
		if (trailing.z > effect.z) { effect = trailing; }
		trailing = contact_bend(anchor, contact_trail_2);
		if (trailing.z > effect.z) { effect = trailing; }
		float bend = clamp(VERTEX.y / 0.65, 0.0, 1.0);
		bend *= bend;
		vec3 direction = vec3(effect.x, 0.0, effect.y);
		vec2 local_push = vec2(dot(direction, normalize(MODEL_MATRIX[0].xyz)),
			dot(direction, normalize(MODEL_MATRIX[2].xyz)));
		VERTEX.xz += local_push * (0.34 * bend * contact_strength);
		VERTEX.y *= 1.0 - 0.30 * bend * effect.z * contact_strength;
	}
}
void fragment() {
	float canopy = 0.0;
	if (canopy_enabled) {
		canopy = smoothstep(0.06,0.95,texture(canopy_mask,clamp(cover_ground/240.0+vec2(0.5),vec2(0.0),vec2(1.0))).b);
	}
	AO = 1.0 - canopy * canopy_strength * 0.88;
	AO_LIGHT_AFFECT = 0.0;
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
}

shader_type spatial;
render_mode diffuse_burley;
varying vec2 ground_position;
varying float altitude;
uniform bool roads_enabled = false;
uniform sampler2D road_mask : filter_linear, repeat_disable;
float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f*f*(3.0-2.0*f);
	return mix(mix(hash2(i), hash2(i+vec2(1,0)), u.x), mix(hash2(i+vec2(0,1)), hash2(i+vec2(1,1)), u.x), u.y);
}
void vertex() {
	ground_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	altitude = VERTEX.y;
}
void fragment() {
	float broad = value_noise(ground_position*0.045);
	float small = value_noise(ground_position*0.6);
	ALBEDO = mix(vec3(0.30,0.42,0.20), vec3(0.56,0.61,0.34), smoothstep(0.20,0.80,broad));
	ALBEDO = mix(ALBEDO, vec3(0.43,0.45,0.30), smoothstep(3.0,10.0,altitude)*0.65);
	ALBEDO = mix(ALBEDO,vec3(0.62,0.56,0.37),1.0-smoothstep(-0.15,0.0,altitude));
	if (roads_enabled && altitude >= -0.12) {
		float track = texture(road_mask, clamp(ground_position/240.0+vec2(0.5),vec2(0.0),vec2(1.0))).r;
		vec3 dirt = mix(vec3(0.37,0.27,0.17),vec3(0.55,0.43,0.29),small);
		ALBEDO = mix(ALBEDO,dirt,track*0.94);
	}
	float fine = value_noise(ground_position*2.8);
	ALBEDO *= mix(0.92,1.08,small)*mix(0.96,1.04,fine);
	ROUGHNESS = 1.0;
}

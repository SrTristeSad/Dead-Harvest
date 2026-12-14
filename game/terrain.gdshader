shader_type spatial;
render_mode diffuse_burley;
#include "res://game/underwater_lighting.gdshaderinc"
varying vec2 ground_position;
varying float altitude;
varying float slope;
uniform bool roads_enabled = false;
uniform bool habitat_enabled = false;
uniform float canopy_strength : hint_range(0.0, 0.5) = 0.0;
uniform sampler2D habitat_mask : filter_linear, repeat_disable;
uniform int detail_level = 1;
uniform sampler2D road_mask : filter_linear, repeat_disable;
uniform sampler2D surface_grain : filter_linear_mipmap_anisotropic, repeat_enable;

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
	slope = 1.0 - clamp(NORMAL.y, 0.0, 1.0);
}
void fragment() {
	// Broad regions, irregular patches and near-ground grain; no extra textures.
	float broad = value_noise(ground_position*0.045);
	float patch = value_noise(ground_position*0.22);
	float small = value_noise(ground_position*0.53);
	float fine = 0.5;
	float near_detail = 0.0;
	// Skip high-frequency work when its contribution is zero.
	if (detail_level > 0) {
		float cutoff = detail_level == 2 ? 75.0 : 55.0;
		float distance_to_eye = length(VERTEX);
		if (distance_to_eye < cutoff) {
			near_detail = 1.0-smoothstep(18.0,cutoff,distance_to_eye);
			fine = texture(surface_grain,ground_position*0.24).r;
			if (detail_level == 2) {
				fine = mix(fine,texture(surface_grain,ground_position*0.67+vec2(0.37,0.62)).r,0.28);
			}
		}
	}
	vec3 grass = mix(vec3(0.23,0.34,0.15),vec3(0.48,0.53,0.26),smoothstep(0.10,0.90,broad));
	grass = mix(grass,vec3(0.43,0.39,0.23),smoothstep(0.48,0.92,patch)*0.42);
	grass *= mix(0.94,1.06,small);
	float canopy = 0.0;
	if (habitat_enabled) {
		vec3 habitat = texture(habitat_mask,clamp(ground_position/240.0+vec2(0.5),vec2(0.0),vec2(1.0))).rgb;
		canopy = smoothstep(0.06, 0.95, habitat.b);
		vec3 forest_floor = mix(vec3(0.21,0.24,0.13),vec3(0.38,0.32,0.19),smoothstep(0.16,0.9,patch));
		forest_floor = mix(forest_floor,vec3(0.48,0.40,0.22),smoothstep(0.67,0.97,small)*0.42);
		grass = mix(grass,forest_floor,smoothstep(0.06,0.93,habitat.r)*0.86);
		vec3 riverbank = mix(vec3(0.29,0.38,0.17),vec3(0.44,0.45,0.24),small);
		grass = mix(grass,riverbank,habitat.g*0.52);
	}

	// Exposed earth and rock on the hills without changing their geometry.
	float exposed = smoothstep(0.035,0.16,slope+(patch-0.5)*0.035);
	vec3 rock = mix(vec3(0.34,0.33,0.26),vec3(0.51,0.49,0.39),small);
	vec3 surface = mix(grass,rock,exposed*0.82);
	surface = mix(surface,vec3(0.44,0.44,0.30),smoothstep(3.0,10.0,altitude)*0.22);

	// Narrow earthy shoreline, darker below the existing water level.
	float bank = (1.0-smoothstep(-0.12,0.0,altitude));
	vec3 sand = mix(vec3(0.45,0.37,0.25),vec3(0.62,0.54,0.36),small);
	vec3 wet = sand*vec3(0.73,0.78,0.76);
	surface = mix(surface,mix(wet,sand,smoothstep(-0.55,-0.08,altitude)),bank);

	if (roads_enabled && altitude >= -0.12) {
		float track = texture(road_mask, clamp(ground_position/240.0+vec2(0.5),vec2(0.0),vec2(1.0))).r;
		float worn = smoothstep(0.22,0.78,track);
		vec3 dirt = mix(vec3(0.32,0.25,0.17),vec3(0.53,0.43,0.30),small);
		dirt = mix(dirt,vec3(0.46,0.42,0.34),smoothstep(0.64,0.90,patch)*0.45);
		float edge = smoothstep(0.02,0.35,track) * (1.0-smoothstep(0.48,0.92,track));
		float coverage = clamp(track*0.8+worn*0.18-edge*(1.0-small)*0.16,0.0,1.0);
		surface = mix(surface,dirt,coverage);
	}
	// Material AO affects ambient light, leaving direct lamps and flashlights intact.
	// Modulate the soft canopy with existing ground variation, not a second shadow pass.
	AO = 1.0 - canopy * canopy_strength * mix(0.76,1.0,small) * (1.0-bank);
	AO_LIGHT_AFFECT = 0.0;
	ALBEDO = submerged_color(surface * mix(1.0,mix(0.88,1.12,fine),near_detail),vec3(ground_position.x,altitude,ground_position.y),length(VERTEX),TIME);
	ROUGHNESS = mix(0.98,0.83,bank);
}

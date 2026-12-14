shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
#include "res://game/underwater_lighting.gdshaderinc"
varying vec3 bed_position;
uniform float bed_roughness = 0.96;
uniform bool motion_enabled = true;
uniform float river_side = 1.0;
uniform float river_phase = 0.0;
uniform vec2 wind_direction = vec2(1.0, 0.0);
uniform float wind_strength : hint_range(0.0, 1.0) = 0.25;

void vertex() {
	if (motion_enabled) {
		vec2 anchor = MODEL_MATRIX[3].xz;
		float z = anchor.y;
		float river_x = river_side*58.0+sin(z*0.034+river_phase)*11.0+sin(z*0.071+river_phase)*3.0;
		float flow = 1.0-smoothstep(7.0,10.0,abs(anchor.x-river_x));
		vec2 tangent = normalize(vec2(0.374*cos(z*0.034+river_phase)+0.213*cos(z*0.071+river_phase),1.0));
		vec2 direction = mix(wind_direction,tangent,flow);
		float sway = sin(TIME*1.1-dot(anchor,direction)*0.65);
		float bend = clamp(VERTEX.y/0.85,0.0,1.0);
		bend *= bend;
		float shift = mix(0.035*sway*(0.5+wind_strength),0.065+0.032*sway,flow);
		vec3 world_push = vec3(direction.x,0.0,direction.y);
		vec2 push = vec2(dot(world_push,normalize(MODEL_MATRIX[0].xyz)),dot(world_push,normalize(MODEL_MATRIX[2].xyz)));
		VERTEX.xz += push * bend * shift;
	}
	bed_position = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	ALBEDO=submerged_color(COLOR.rgb,bed_position,length(VERTEX),TIME);
	ROUGHNESS=bed_roughness;
}

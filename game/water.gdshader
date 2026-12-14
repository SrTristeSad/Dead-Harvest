shader_type spatial;
render_mode blend_mix, depth_draw_never, diffuse_burley, cull_disabled;
varying vec2 water_pos;
varying float depth;
varying float river;
uniform float river_side = 1.0;
uniform float river_phase = 0.0;
uniform vec2 wind_direction = vec2(1.0, 0.0);
uniform float wind_strength : hint_range(0.0,1.0) = 0.25;
uniform float rain_strength : hint_range(0.0,1.0) = 0.0;
uniform float daylight : hint_range(0.0,1.0) = 1.0;
uniform vec4 sky_tint : source_color = vec4(0.65,0.79,0.87,1.0);
uniform int detail_level = 1;

float hash2(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}

void vertex() {
	water_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
	depth=UV.x;
	river=UV.y;
}

void fragment() {
	// The interpolated signed depth uses the same triangles as the terrain.
	if (depth<=0.0) { discard; }
	float flow=clamp(river,0.0,1.0);
	float z=water_pos.y;
	float river_x=river_side*58.0+sin(z*0.034+river_phase)*11.0+sin(z*0.071+river_phase)*3.0;
	float side=water_pos.x-river_x;
	vec2 tangent=normalize(vec2(0.374*cos(z*0.034+river_phase)+0.213*cos(z*0.071+river_phase),1.0));
	vec2 transverse=vec2(tangent.y,-tangent.x);
	vec2 wind_cross=vec2(-wind_direction.y,wind_direction.x);
	float lake_a=dot(water_pos,wind_direction)*1.8-TIME*(0.62+wind_strength*0.8);
	float lake_b=dot(water_pos,wind_cross)*2.9+TIME*0.71;
	// Phase advances downstream (+Z), following the bend of the river.
	float river_a=side*2.9+z*0.35-TIME*(1.6+wind_strength*0.6);
	float river_b=side*0.55+z*1.95-TIME*2.35;
	float wave_a=mix(sin(lake_a),sin(river_a),flow);
	float wave_b=mix(sin(lake_b),sin(river_b),flow);
	float ripple=wave_a*wave_b;
	vec2 slope=mix(wind_direction*wave_a*0.035+wind_cross*wave_b*0.025,
		transverse*wave_a*0.032+tangent*wave_b*0.045,flow);
	slope*=0.65+0.75*wind_strength;
	float rings=0.0;
	if (detail_level==2 && rain_strength>0.015) {
		vec2 rain_uv=water_pos*1.65;
		vec2 cell=floor(rain_uv);
		vec2 center=vec2(0.42+0.16*hash2(cell),0.42+0.16*hash2(cell+vec2(19.0,2.0)));
		float age=fract(TIME*1.25+hash2(cell+vec2(3.0,11.0)));
		float distance_to_center=length(fract(rain_uv)-center);
		float radius=0.06+0.34*age;
		rings=(1.0-smoothstep(0.018,0.046,abs(distance_to_center-radius)))*(1.0-age)*rain_strength;
	}
	float deep=smoothstep(0.06,3.0,depth);
	vec3 shallows=vec3(0.29,0.48,0.38);
	vec3 depths=vec3(0.038,0.145,0.20);
	vec3 base=mix(shallows,depths,deep);
	// Shallow transparency reveals the actual terrain, not a fake flat bottom.
	float alpha=mix(0.34,0.94,smoothstep(0.06,2.65,depth));
	float foam=0.0;
	if (detail_level>0 && FRONT_FACING) {
		float shore=smoothstep(0.015,0.055,depth)*(1.0-smoothstep(0.13,0.40,depth));
		float streak=sin(water_pos.x*2.2+z*1.75-TIME*(0.95+flow*1.1))+sin(side*4.1-z*0.46+TIME*0.8)*0.6;
		float broken=smoothstep(0.22,1.05,streak);
		foam=shore*broken*mix(0.30,0.86,flow)*mix(0.65,1.0,wind_strength+rain_strength*0.3);
	}
	// NORMAL and VIEW are view-space; transform the horizontal wave normal.
	vec3 world_normal=normalize(vec3(-slope.x,1.0,-slope.y));
	if (!FRONT_FACING) { world_normal=-world_normal; }
	NORMAL=normalize((VIEW_MATRIX*vec4(world_normal,0.0)).xyz);
	float fresnel=pow(1.0-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0),4.0);
	if (FRONT_FACING) {
		base+=vec3(0.022*ripple+0.035*rings);
		base=mix(base,sky_tint.rgb,0.18*fresnel*mix(0.45,1.0,daylight));
		base=mix(base,vec3(0.72,0.82,0.75),foam*0.72);
		alpha=clamp(alpha+fresnel*0.17+foam*0.27,0.0,0.98);
	} else {
		// The underside stays visible while diving; no screen refraction required.
		base=mix(vec3(0.10,0.29,0.30),vec3(0.31,0.49,0.46),0.5+0.5*ripple);
		base=mix(base,sky_tint.rgb,0.12*daylight);
		alpha=mix(0.75,0.92,deep);
	}
	ALBEDO=base;
	ALPHA=alpha*smoothstep(0.0,0.035,depth);
	ROUGHNESS=clamp(0.23+wind_strength*0.18+rain_strength*0.10+foam*0.38,0.23,0.80);
	SPECULAR=0.50;
}

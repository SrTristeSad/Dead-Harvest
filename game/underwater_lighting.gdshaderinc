// Shared world-space appearance, not a second lighting or reflection pass.
uniform float water_level = -0.12;
uniform float caustic_strength : hint_range(0.0, 0.5) = 0.0;
uniform vec2 caustic_projection = vec2(0.0);
uniform int caustic_detail = 0;

vec3 submerged_color(vec3 base, vec3 position, float eye_distance, float clock) {
	float depth = water_level - position.y;
	if (depth <= 0.0) { return base; }
	float blend = smoothstep(0.0, 0.18, depth);
	// Approximate wavelength-dependent attenuation in freshwater.
	vec3 transmission = mix(vec3(1.0), vec3(0.60,0.82,0.85), 1.0-exp(-depth*0.48));
	base *= mix(vec3(1.0),transmission,blend);
	if (caustic_strength > 0.001 && eye_distance < 36.0) {
		float distance_fade = 1.0-smoothstep(14.0,36.0,eye_distance);
		float depth_fade = exp(-depth*0.52)*blend;
		// Refract toward the approximate surface projection of the sun.
		vec2 p = (position.xz+caustic_projection*depth*0.52)*2.3;
		float a = sin(p.x+sin(p.y*1.31+clock*0.72)*0.90+clock*0.49);
		float b = sin(p.y*1.18+sin(p.x*0.81-clock*0.63)*1.10-clock*0.41);
		float lines = 1.0-smoothstep(0.045,0.29,abs(a+b*0.71));
		if (caustic_detail==2) {
			float c = sin(p.x*0.69-p.y*0.88+sin(p.y*0.57+clock*0.54)+clock*0.36);
			float crossing = 1.0-smoothstep(0.04,0.22,abs(c-a*0.60));
			lines = max(lines*0.86,crossing*0.66);
		}
		float shimmer = lines*caustic_strength*depth_fade*distance_fade;
		// Albedo modulation remains subject to scene illumination and shadow.
		// No self-emissive glow in dark underwater areas.
		base *= vec3(1.0)+vec3(0.78,1.0,0.91)*shimmer;
	}
	return clamp(base,vec3(0.0),vec3(1.0));
}

shader_type sky;

// World-direction sky, with procedural cloud silhouettes and no external textures.
uniform vec4 top_color : source_color = vec4(0.30,0.55,0.78,1.0);
uniform vec4 horizon_color : source_color = vec4(0.76,0.84,0.86,1.0);
uniform vec4 ground_color : source_color = vec4(0.38,0.43,0.35,1.0);
uniform vec4 sun_color : source_color = vec4(1.0,0.89,0.73,1.0);
uniform vec4 cloud_color : source_color = vec4(0.85,0.88,0.90,1.0);
uniform vec3 sun_direction = vec3(0.0,0.5,0.866);
uniform float sunlight = 1.0;
uniform float cloud_cover = 0.0;
uniform float drift = 0.0;
uniform int detail_level = 1;

float hash2(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float noise2(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	vec2 u=f*f*(3.0-2.0*f);
	return mix(mix(hash2(i),hash2(i+vec2(1.0,0.0)),u.x),mix(hash2(i+vec2(0.0,1.0)),hash2(i+vec2(1.0,1.0)),u.x),u.y);
}
void sky() {
	float h=EYEDIR.y;
	vec3 upper=mix(horizon_color.rgb,top_color.rgb,pow(clamp(h,0.0,1.0),0.55));
	vec3 lower=mix(horizon_color.rgb,ground_color.rgb,smoothstep(0.0,0.55,-h));
	vec3 base=mix(lower,upper,smoothstep(-0.025,0.025,h));
	float alignment=max(dot(EYEDIR,sun_direction),0.0);
	float visible_sun=smoothstep(-0.035,0.065,sun_direction.y)*sunlight;
	float halo=pow(alignment,20.0)*0.16;
	float disc=smoothstep(0.9992,0.99965,alignment)*0.85;
	base+=sun_color.rgb*(halo+disc)*visible_sun*(1.0-cloud_cover*0.85);

	// A shallow projected layer fades at the horizon instead of stretching into stripes.
	vec2 p=EYEDIR.xz/max(h+0.28,0.28)*3.6+vec2(drift,drift*0.38);
	float broad_cloud=noise2(p);
	float shape=broad_cloud;
	if (detail_level > 0) {
		shape=broad_cloud*0.72+noise2(p*2.13+vec2(13.0,8.0))*0.28;
		if (detail_level == 2) {
			shape+=0.14*(noise2(p*4.37)-broad_cloud);
		}
	}
	float threshold=mix(0.68,0.31,cloud_cover);
	float clouds=smoothstep(threshold,threshold+0.16,shape)*smoothstep(0.015,0.18,h);
	vec3 lit_cloud=cloud_color.rgb*mix(0.76,1.12,smoothstep(0.36,0.78,shape));
	lit_cloud=mix(lit_cloud,sun_color.rgb,halo*visible_sun*0.85);
	COLOR=mix(base,lit_cloud,clouds*mix(0.66,0.95,cloud_cover));
}

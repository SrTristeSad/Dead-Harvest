shader_type spatial;
render_mode diffuse_burley;
uniform vec4 tint : source_color = vec4(0.6,0.6,0.6,1.0);
uniform int finish = 0; // plaster, wood, roofing, concrete
varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 local_pos;
void vertex() {
	local_pos=VERTEX;
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float hash2(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float noise2(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	vec2 u=f*f*(3.0-2.0*f);
	return mix(mix(hash2(i),hash2(i+vec2(1.0,0.0)),u.x),mix(hash2(i+vec2(0.0,1.0)),hash2(i+vec2(1.0,1.0)),u.x),u.y);
}
void fragment() {
	vec3 n=abs(normalize(world_normal));
	vec2 wall=vec2(n.x>n.z?world_pos.z:world_pos.x,world_pos.y);
	vec2 uv=n.y>0.6?world_pos.xz:wall;
	float patch=noise2(uv*1.4);
	float grain=noise2(uv*12.0);
	vec3 base=tint.rgb;
	if (finish==0) {
		float damp=(1.0-smoothstep(0.10,0.72,world_pos.y))*smoothstep(0.25,0.75,patch);
		base*=mix(0.84,1.09,patch)*mix(0.94,1.04,grain);
		base=mix(base,base*vec3(0.65,0.72,0.61),damp*0.65);
	} else if (finish==1) {
		vec2 plank=vec2(uv.x,uv.y/0.23);
		float seam=1.0-smoothstep(0.015,0.065,min(fract(plank.y),1.0-fract(plank.y)));
		float board=hash2(vec2(floor(plank.y),floor(plank.x/3.0)));
		float fibers=noise2(vec2(uv.x*2.0,uv.y*48.0));
		base*=mix(0.80,1.10,board)*mix(0.90,1.06,fibers)*(1.0-seam*0.40);
	} else if (finish==2) {
		float line=fract(local_pos.x/0.42);
		float seam=1.0-smoothstep(0.018,0.07,min(line,1.0-line));
		base*=mix(0.82,1.08,patch)*(1.0-seam*0.33);
		base=mix(base,vec3(0.32,0.22,0.15),smoothstep(0.68,0.88,patch)*0.30);
	} else {
		base*=mix(0.86,1.08,patch)*mix(0.94,1.04,grain);
	}
	ALBEDO=base;
	ROUGHNESS=finish==2?0.84:0.97;
}

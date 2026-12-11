shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

varying vec3 lens_point;
void vertex() {
	lens_point = VERTEX;
}
void fragment() {
	// Optical fibers radiate between the pupil and the dark limbal ring.
	vec2 q = lens_point.xz/vec2(0.443,0.367);
	float r = length(q);
	float angle = atan(q.y,q.x);
	float fold = 34.0*angle + 2.7*sin(angle*5.0+r*4.8) + 2.7*r;
	float broad = 0.5+0.5*cos(fold);
	float fine = 0.5+0.5*cos(fold*2.0+1.4*sin(angle*4.0-r*6.0));
	float fiber = mix(broad, fine,clamp(0.3-fwidth(fold)*0.16,0.0,0.3));
	vec3 blue = mix(vec3(0.041,0.061,0.070),vec3(0.220,0.248,0.226),fiber);
	float gold = (1.0-smoothstep(0.35,0.76,r))*(0.48+0.52*broad);
	vec3 iris = mix(blue,vec3(0.255,0.210,0.135),gold*.68);
	float limbus = smoothstep(0.77,0.93,r);
	ALBEDO = mix(iris,vec3(0.031,0.039,0.043),limbus*.88);
	float lid_shadow = 0.63+0.33*smoothstep(-0.49,0.51,q.y);
	ALBEDO *= lid_shadow;
	EMISSION = iris*(0.038-0.026*limbus);
	SPECULAR = 0.30;
	ROUGHNESS = 0.38 + 0.085*(1.0-fiber);
	METALLIC = 0.055;
}

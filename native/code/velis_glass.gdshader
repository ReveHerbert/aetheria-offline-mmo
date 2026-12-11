shader_type spatial;
render_mode cull_back, depth_draw_never, diffuse_burley, specular_schlick_ggx;

#include "res://code/velis_membrane.gdshaderinc"

varying vec3 mantle_point;

void vertex() {
	mantle_point = VERTEX;
}

void fragment() {
	float incidence = max(dot(normalize(NORMAL), normalize(VIEW)), 0.0);
	float edge = pow(1.0 - incidence, 3.1);
	float angle = atan(mantle_point.x, mantle_point.z);
	vec4 paint = mantle_pattern(mantle_point);
	float strand = 50.0*angle + 2.4*sin(angle*7.0 + mantle_point.y*4.0) + paint.a*5.0;
	float filter_width = clamp(1.0-fwidth(strand)*0.45,0.0,1.0);
	float striae = smoothstep(0.84,0.997,cos(strand)) * filter_width * smoothstep(0.09,0.54,paint.a);
	float margin = 1.0-smoothstep(-0.02,0.15,mantle_point.y);
	vec3 smoke = mix(vec3(0.008,0.012,0.020),vec3(0.037,0.046,0.067),paint.a);
	vec3 nacre = vec3(0.132,0.128,0.111);
	ALBEDO = smoke + 0.064 * paint.rgb + nacre * (striae*0.42 + edge*(0.19+0.25*margin));
	EMISSION = vec3(0.005,0.006,0.007) * edge;
	ROUGHNESS = clamp(0.45 + 0.20*paint.a - 0.08*margin - 0.06*edge,0.30,0.66);
	METALLIC = 0.035;
	SPECULAR = 0.25;
	ALPHA = clamp(0.20 + 0.21*paint.a + 0.32*edge + 0.16*striae + 0.05*margin,0.18,0.78);
}

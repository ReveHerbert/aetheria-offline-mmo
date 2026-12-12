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
	vec3 smoke = mix(vec3(0.011,0.028,0.042),vec3(0.067,0.138,0.174),paint.a);
	vec3 nacre = mix(vec3(0.139,0.213,0.224),vec3(0.234,0.209,0.203),edge);
	float canal = canal_light(mantle_point);
	ALBEDO = smoke + 0.093*paint.rgb + nacre*(striae*0.65+edge*(0.26+0.28*margin));
	EMISSION = vec3(0.007,0.014,0.016)*edge + vec3(0.12,0.37,0.40)*canal;
	ROUGHNESS = clamp(0.40+0.20*paint.a-0.065*margin-0.07*edge,0.26,0.60);
	METALLIC = 0.035;
	SPECULAR = 0.25;
	ALPHA = clamp(0.23+0.22*paint.a+0.37*edge+0.17*striae+0.05*margin+0.27*canal,0.20,0.86);
}

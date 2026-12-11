shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://code/velis_membrane.gdshaderinc"

uniform int tissue_kind = 0;
varying vec3 tissue_point;
void vertex() {
	tissue_point = VERTEX;
}

void fragment() {
	vec3 p = tissue_point;
	if (tissue_kind == 0) {
		vec4 paint = mantle_pattern(p);
		float y = p.y;
		float rim = (1.0 - smoothstep(0.01,0.23,y)) * (0.32 + paint.a*0.68);
		float longitudinal = 0.5+0.5*sin(atan(p.x,p.z)*18.0 + 1.8*sin(y*5.0));
		float plume = clamp((paint.a-0.09)*3.2,0.0,1.0);
		vec3 ink = mix(vec3(0.003,0.005,0.009), vec3(0.033,0.037,0.049), plume*longitudinal);
		ALBEDO = ink + min(paint.rgb*0.26,vec3(0.052)) + rim*vec3(0.036,0.032,0.029);
		ROUGHNESS = 0.60 - paint.a*0.15;
		SPECULAR = 0.20;
	} else {
		vec2 uv = vec2(p.x*0.85+p.z*0.37,p.y*0.9+p.z*0.66);
		vec3 marbling = texture(membrane,uv).rgb;
		float fibers = clamp(sqrt(dot(marbling,vec3(0.3,0.5,0.2))),0.0,1.0);
		float edge = pow(1.0-max(0.0,dot(normalize(NORMAL),normalize(VIEW))),2.1);
		ALBEDO = COLOR.rgb*(0.34 + fibers*0.85) + marbling*0.035;
		if (tissue_kind == 2) {
			ALBEDO += edge*vec3(0.050,0.040,0.034);
			EMISSION = vec3(0.007,0.010,0.012)*edge;
		}
		ROUGHNESS = 0.62 - 0.13*fibers - 0.06*edge;
		SPECULAR = tissue_kind == 2 ? 0.28 : 0.16;
	}
	METALLIC = 0.025;
}

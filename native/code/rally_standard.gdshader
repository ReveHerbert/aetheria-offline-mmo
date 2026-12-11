shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D embroidery : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D wool : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform float wind_clock = 0.0;

// Coordinates follow the cut of the pennon from the laced hoist towards the fly.
vec3 drape(vec2 uv) {
	float fly = uv.x;
	float down = uv.y;
	float standing_fold = sin(11.7 * fly + 1.8 * down - 0.6);
	float swell = sin(9.4 * fly - 2.8 * wind_clock + down);
	float ripple = sin(18.9 * fly - 4.2 * wind_clock - down * 1.9);
	float lift = fly * (0.068 * swell + 0.033 * ripple + 0.036 * down);
	return vec3(0.047 + 1.54 * fly - 0.040 * fly * swell,
			2.45 - 1.00 * down - 0.35 * fly + 0.16 * fly * down + lift,
			0.031 + 0.13 * fly + 0.22 * fly * down + 0.115 * fly * standing_fold
			+ fly * (0.15 * swell + 0.055 * ripple));
}

void vertex() {
	VERTEX = drape(UV);
	vec3 along = drape(UV + vec2(0.002, 0.0)) - VERTEX;
	vec3 across = drape(UV + vec2(0.0, 0.002)) - VERTEX;
	NORMAL = normalize(cross(across, along));
}

void fragment() {
	float thread = texture(embroidery, UV).a;
	float yarn = dot(texture(wool, UV * vec2(5.2, 3.2)).rgb, vec3(0.26, 0.54, 0.20));
	float hem = min(min(UV.y, 1.0 - UV.y), min(UV.x * 1.51, 1.0 - UV2.x));
	float aa = max(fwidth(hem) * 0.65, 0.001);
	float braid = 1.0 - smoothstep(0.007 - aa, 0.018 + aa, abs(hem - 0.025));
	float piping = 1.0 - smoothstep(0.002, 0.007 + aa, abs(hem - 0.054));
	float selvedge = (1.0 - smoothstep(0.056, 0.070 + aa, hem)) * (1.0 - braid);
	vec3 dyed_wool = mix(vec3(0.053, 0.068, 0.169), vec3(0.080, 0.112, 0.225),
			0.5 + 0.5 * sin(11.0 * UV.x - 3.0 * UV.y));
	dyed_wool *= (0.91 + 0.48 * yarn) * (1.0 - 0.34 * selvedge);
	vec3 silver = vec3(0.64, 0.69, 0.67) * (0.89 + 0.30 * yarn);
	vec3 silk = mix(dyed_wool, vec3(0.36, 0.263, 0.135), piping * 0.88);
	float needlework = max(braid, thread);
	ALBEDO = mix(silk, silver, needlework);
	ROUGHNESS = mix(0.91, 0.51, needlework);
	METALLIC = 0.22 * needlework;
	SPECULAR = mix(0.21, 0.39, needlework);
	EMISSION = needlework * vec3(0.035, 0.042, 0.044);
}

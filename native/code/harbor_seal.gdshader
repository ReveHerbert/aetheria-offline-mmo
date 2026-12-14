shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;

void fragment() {
	vec3 carving = texture(stone, UV).rgb;
	if (OUTPUT_IS_SRGB) {
		carving = pow(carving, vec3(2.2));
	}
	float lightness = dot(carving, vec3(0.21, 0.72, 0.07));
	float recess = 1.0 - smoothstep(0.015, 0.066, lightness);
	float tarnish = texture(grain, UV * 2.4).r;

	// Trace the original warm engraving rather than painting a second
	// pattern across the dragons, compass rose and tiny lunar phases.
	float bronze = smoothstep(0.001, 0.022, carving.r - carving.b);
	bronze *= smoothstep(0.02, 0.085, lightness);
	float polish = smoothstep(0.49, 0.72, tarnish);
	vec3 alloy = mix(vec3(0.29, 0.17, 0.065), vec3(0.58, 0.37, 0.16), polish);
	alloy *= clamp(0.32 + lightness * 4.7, 0.4, 1.6);

	// Follow the slightly off-center cut of the circular tablet. Its
	// surrounding corner stones recede into the same dark slate as the quay.
	float radius = length((UV - vec2(0.5, 0.49)) * vec2(1.0, 1.013));
	float border = smoothstep(0.463, 0.482, radius);
	vec2 margin = min(UV, 1.0 - UV);
	float edge = min(margin.x, margin.y);
	float joint = 1.0 - smoothstep(0.002, 0.015, edge);
	vec3 basalt = carving * mix(vec3(0.57, 0.67, 0.76), vec3(0.28, 0.36, 0.44), border);
	basalt *= 0.85 + 0.21 * polish;
	vec3 color = mix(basalt, alloy, bronze) * (1.0 - 0.56 * joint);
	ALBEDO = OUTPUT_IS_SRGB ? pow(color, vec3(1.0 / 2.2)) : color;

	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = mix(0.8, 0.55, polish) * (1.0 - 0.39 * bronze);
	ROUGHNESS = mix(0.63 - 0.18 * polish + 0.11 * border, 0.39 - 0.09 * polish, bronze);
	METALLIC = bronze * 0.78;
	SPECULAR = 0.38;
	AO = (1.0 - 0.39 * recess) * (1.0 - 0.42 * joint);
	AO_LIGHT_AFFECT = 0.16;
}

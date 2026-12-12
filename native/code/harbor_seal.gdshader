shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;

const vec3 LUMA = vec3(0.21, 0.72, 0.07);
const float RIM_RADIUS = 0.461;

// A graduated brass limb follows the outside of the old astronomical dial.
// Measure the punches in arc length so their edges filter like the radial cut.
float graduation(float turns, float divisions, float width, float footprint) {
	float arc = abs(fract(turns * divisions + 0.5) - 0.5) * TAU * RIM_RADIUS / divisions;
	return 1.0 - smoothstep(width - footprint, width + footprint, arc);
}

void fragment() {
	vec3 carving = texture(stone, UV).rgb;
	vec3 bed = texture(stone, UV, 2.25).rgb;
	if (OUTPUT_IS_SRGB) {
		carving = pow(carving, vec3(2.2));
		bed = pow(bed, vec3(2.2));
	}
	float lightness = dot(carving, LUMA);
	// Compare each scale to its own neighborhood, keeping the relief in
	// dark tails as well as bright crests without whitening the entire seal.
	float local_height = (lightness - dot(bed, LUMA)) / (0.055 + lightness);
	float recess = 1.0 - smoothstep(0.014, 0.066, lightness);
	float undercut = 1.0 - smoothstep(-0.42, 0.0, local_height);
	float crest = smoothstep(0.05, 0.39, local_height);
	vec2 radial = UV - vec2(0.50, 0.489);
	float radius = length(radial);
	float run = radius - RIM_RADIUS;
	float footprint = max(0.55 * fwidth(radius), 0.0004);
	float band = 1.0 - smoothstep(0.005 - footprint, 0.005 + footprint, abs(run));
	float incision = 0.0;
	if (band > 0.0) {
		float turns = atan(radial.y, radial.x) / TAU;
		float major = graduation(turns, 12.0, 0.0017, footprint);
		float minor = graduation(turns, 96.0, 0.0010, footprint);
		incision = band * max(major, minor * smoothstep(-0.001, 0.001, run));
	}
	float channel = 1.0 - smoothstep(0.005, 0.010 + footprint, abs(run));
	float border = smoothstep(0.463, 0.482, radius);
	vec2 margin = min(UV, 1.0 - UV);
	float joint = 1.0 - smoothstep(0.002, 0.015, min(margin.x, margin.y));

	// Bronze follows the original warm inlay. Copper salts gather in the
	// cuts while the high spots of the cast dragons take a cooler polish.
	float grain_value = texture(grain, UV * 2.4).r;
	float bronze = smoothstep(0.015, 0.20, (carving.r - carving.b) / (lightness + 0.025));
	bronze *= smoothstep(0.018, 0.070, lightness);
	bronze = max(bronze, band * (0.84 - 0.41 * undercut));
	float polish = smoothstep(0.40, 0.78, grain_value + 0.09 * crest - 0.21 * recess);
	float oxide = (1.0 - polish) * (0.36 + 0.5 * undercut + 0.14 * incision);
	vec3 alloy = mix(vec3(0.23, 0.115, 0.044), vec3(0.51, 0.325, 0.14), polish);
	alloy = mix(alloy, vec3(0.045, 0.119, 0.105), oxide);
	alloy *= clamp(0.48 + lightness * 4.1, 0.53, 1.31);
	vec3 basalt = carving * mix(vec3(0.56, 0.60, 0.62), vec3(0.29, 0.35, 0.38), border);
	float iron = (1.0 - border) * smoothstep(0.028, 0.115, lightness);
	basalt *= 0.79 + 0.19 * polish + 0.18 * crest;
	vec3 color = mix(basalt, alloy, bronze);
	color *= (1.0 - 0.56 * joint) * (1.0 - 0.54 * incision) * (1.0 - 0.39 * (channel - band));
	ALBEDO = OUTPUT_IS_SRGB ? pow(color, vec3(1.0 / 2.2)) : color;

	vec2 cast_normal = texture(relief, UV).rg - 0.5;
	vec2 bevel = radial * vec2(1.0, -1.0) * clamp(run / 0.005, -1.0, 1.0) * channel;
	NORMAL_MAP = vec3(0.5 + cast_normal * (0.88 - 0.34 * bronze) + 0.32 * bevel, 1.0);
	NORMAL_MAP_DEPTH = 0.92 - 0.14 * polish;
	ROUGHNESS = mix(0.71 - 0.15 * polish - 0.092 * iron + 0.06 * border, 0.52 - 0.13 * polish + 0.11 * oxide, bronze);
	METALLIC = mix(0.33 * iron, 0.77 - 0.41 * oxide, bronze);
	SPECULAR = 0.35;
	AO = (1.0 - 0.35 * recess) * (1.0 - 0.36 * undercut) * (1.0 - 0.42 * joint);
	AO_LIGHT_AFFECT = 0.24;
}

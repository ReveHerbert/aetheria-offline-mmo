shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mineral : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 tile_scale = vec2(1.0);

varying vec3 deck;
varying float up;
varying float bed_center;

void vertex() {
	deck = VERTEX;
	up = NORMAL.y;
	// Each top triangle in court3d's flagstone fan stores the center first.
	// Its interpolated weight falls continuously to zero at the cut perimeter.
	bed_center = up > 0.999 && VERTEX_ID % 3 == 0 ? 1.0 : 0.0;
	// Each horizontal slab is cut at a different, constant height. Index
	// the quarry texture by that height so fractures end at the real joints.
	if (up > 0.999) {
		UV += fract(deck.y * vec2(563.4, 927.1));
	}
}

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThanEqual(c, vec3(0.04045)));
}

vec3 to_srgb(vec3 c) {
	return mix(1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, c * 12.92, lessThanEqual(c, vec3(0.0031308)));
}

void fragment() {
	vec2 p = deck.xz;
	vec2 uv = UV * tile_scale;
	vec3 slab = texture(stone, uv).rgb;
	// Baked vertex colors are linear. Only the two source_color inputs need
	// decoding in Compatibility, where the shader receives sRGB values.
	vec3 pigment = OUTPUT_IS_SRGB ? to_linear(tint.rgb) : tint.rgb;
	if (OUTPUT_IS_SRGB) {
		slab = to_linear(slab);
	}
	float density = dot(slab, vec3(0.21, 0.72, 0.07));
	float cavity = 1.0 - smoothstep(0.010, 0.044, density);

	// The mason's beds range from 14 mm below datum to 3 mm above it.
	// Spray reaches farther across low stones along the two open quays.
	float low = 1.0 - smoothstep(-0.014, 0.003, deck.y);
	float top = smoothstep(0.65, 0.99, up);
	float shore = min(p.y + 4.719 - 0.17 * abs(p.x - 0.336), 8.451 - p.y);
	float spray = 1.0 - smoothstep(0.0, 2.55, shore);
	vec2 run = vec2(0.92 * p.x + 0.39 * p.y, 0.92 * p.y - 0.39 * p.x);
	float pool = texture(grain, p * vec2(0.057, 0.092)).g;
	float vein = texture(grain, run * vec2(0.24, 0.067) + vec2(0.1, 0.6)).r;
	// Brine wicks up from the joints and collects beneath the seal's metal sill.
	// The grain breaks up the waterline without drawing a regular border.
	float wick = 1.0 - smoothstep(0.0, 0.12 + 0.21 * vein, bed_center);
	vec2 apron = abs(p - vec2(-0.15, 1.293)) - vec2(4.205);
	float sill = 1.0 - smoothstep(0.0, 0.19, length(max(apron, vec2(0.0))));
	float level = mix(pool, vein, 0.27) + 0.18 * (low - 0.5) + 0.105 * spray;
	level += 0.075 * cavity + 0.11 * wick + 0.06 * sill;
	float damp = smoothstep(0.49, 0.73, level);
	float film = smoothstep(0.65, 0.78, level) * top;

	// A broken line of dried salt rims the receding water. Keep the unlit
	// joint faces dark and the cut lips slightly polished.
	float lip = smoothstep(0.08, 0.48, up) * (1.0 - top);
	float salt = (1.0 - smoothstep(0.008, 0.054, abs(level - 0.54))) * smoothstep(0.55, 0.80, vein);
	float wear = smoothstep(0.045, 0.125, density) * (1.0 - damp);
	vec3 rock = slab * pigment * COLOR.rgb;
	rock *= mix(vec3(1.23, 1.17, 1.09), vec3(0.56, 0.65, 0.70), damp);
	rock *= 1.0 - 0.21 * wick - 0.20 * sill;
	rock += vec3(0.011, 0.010, 0.007) * salt * top * (1.0 - cavity);
	rock += vec3(0.010, 0.008, 0.005) * lip * wear;
	// Wind scours the busy walk down to wet stone. A broken crust of rime
	// survives at the rail and in sheltered cuts near the water.
	float drift = texture(grain, run * vec2(0.12, 0.38)).b;
	float snowline = shore + (drift - 0.61) * 2.8 + (vein - 0.58) * 1.6;
	float frost = (1.0 - smoothstep(0.04, 0.89, snowline - 0.22 * wick)) * top;
	frost *= smoothstep(0.21, 0.69, drift + 0.14 * cavity);
	rock = mix(rock, vec3(0.38, 0.46, 0.51) * (0.53 + 0.52 * vein), frost);
	film *= 1.0 - frost;
	ALBEDO = OUTPUT_IS_SRGB ? to_srgb(rock) : rock;

	vec2 cut = texture(relief, uv).rg - 0.5;
	vec2 grit = texture(mineral, p * vec2(0.42, -0.42)).rg - 0.5;
	NORMAL_MAP = vec3(0.5 + cut + grit * 0.43, 1.0);
	NORMAL_MAP_DEPTH = mix(0.89 - 0.19 * wear, 0.12, film) * (1.0 - 0.47 * frost);
	float dry = 0.83 - 0.11 * vein - 0.08 * wear - 0.07 * lip;
	ROUGHNESS = mix(mix(dry - 0.16 * damp, 0.23 + 0.075 * vein, film), 0.84, frost);
	SPECULAR = mix(0.32, 0.40, film);
	AO = (1.0 - cavity * 0.29) * (1.0 - 0.22 * wick - 0.27 * sill);
	AO_LIGHT_AFFECT = 0.21;
}

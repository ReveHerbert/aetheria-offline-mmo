shader_type spatial;

uniform float glow = 0.0;
uniform float discharge = 0.0;
uniform sampler2D scute_hide : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scute_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

float grain(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	float ice = step(0.8, COLOR.a);
	float lip = step(0.2, COLOR.a) * (1.0 - ice);
	vec2 p = UV * vec2(6.7, 3.3);
	p.x += UV.y * 1.6;
	vec2 origin = floor(p);
	vec2 offset = fract(p);
	float nearest = 8.0;
	float second = 8.0;
	float facet = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 neighbor = vec2(float(x), float(y));
			vec2 seed = origin + neighbor;
			vec2 site = vec2(grain(seed), grain(seed + vec2(9.4, 17.1)));
			vec2 delta = neighbor + 0.18 + 0.64 * site - offset;
			float dist = dot(delta, delta);
			if (dist < nearest) {
				second = nearest;
				nearest = dist;
				facet = site.x;
			} else {
				second = min(second, dist);
			}
		}
	}
	float vein = (1.0 - smoothstep(0.012, 0.085 + 0.20 * fwidth(p.x), second - nearest));
	float stria = 130.0 * UV.x + 5.3 * sin(13.0 * UV.y) + 32.0 * UV.y;
	float wear = sin(stria) * (1.0 - smoothstep(0.7, 3.0, fwidth(stria)));
	vec2 grain_uv = vec2(UV.y * 0.82 + UV.x * 0.21, UV.x * 1.15 - UV.y * 0.29);
	vec3 hide = texture(scute_hide, grain_uv).rgb;
	vec3 steel = COLOR.rgb * (0.20 + hide * 2.45 + 0.035 * wear + 0.045 * facet);
	vec3 ice_tone = mix(vec3(0.011, 0.039, 0.063), vec3(0.07, 0.19, 0.25), facet);
	ice_tone += vein * vec3(0.14, 0.22, 0.24);
	ALBEDO = mix(steel, ice_tone, ice);
	NORMAL_MAP = mix(texture(scute_relief, grain_uv).rgb, vec3(0.5, 0.5, 1.0), ice);
	NORMAL_MAP_DEPTH = 0.64;
	ROUGHNESS = mix(0.59 - 0.16 * lip + 0.036 * wear, 0.28 + 0.13 * facet, ice);
	METALLIC = mix(0.21 + 0.19 * lip, 0.06, ice);
	SPECULAR = 0.43;
	EMISSION = ice * (vec3(0.031, 0.116, 0.19) * (0.25 + 0.85 * facet) + vec3(0.29, 0.52, 0.61) * vein) * glow;
	EMISSION += (ice * (0.19 + vein) + lip * 0.21) * discharge * vec3(0.75, 0.87, 0.97);
}

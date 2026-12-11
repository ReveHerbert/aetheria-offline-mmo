shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform int kind = 0;
uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 surface_point;
varying vec3 surface_normal;

void vertex() {
	surface_point = VERTEX;
	surface_normal = NORMAL;
}

float stroke(float cycles) {
	float visible = 1.0 - smoothstep(0.13, 0.50, fwidth(cycles));
	return visible * cos(cycles * TAU);
}

float hair_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 t = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	vec4 seeds = dot(cell, vec2(17.27, 71.19)) + vec4(0.0, 17.27, 71.19, 88.46);
	vec4 corners = fract(sin(seeds) * 4371.31);
	return mix(mix(corners.x, corners.y, t.x), mix(corners.z, corners.w, t.x), t.y);
}

void fragment() {
	vec3 p = surface_point;
	if (kind == 0) {
		// Each shell has its own UV interval. The root is at 1 in the
		// baked V coordinate. Small openings expose the actual skin below.
		float band = 2.0 * floor(UV.x * 0.5);
		vec2 chart = vec2(UV.x - band, 1.0 - UV.y);
		float angle = atan(p.x, p.z + 0.018);
		vec2 grain = vec2(angle * 0.09, p.y);
		float variation = hair_noise(grain * 113.0);
		float grain_width = max(fwidth(grain.x), fwidth(grain.y));
		float fine = mix(hair_noise(grain * 478.0), 0.5, smoothstep(0.0007, 0.0022, grain_width));
		if (band >= 2.0 && band <= 6.0) {
			float edge = chart.y;
			if (band >= 4.0) {
				edge = min(edge, 5.0 * min(chart.x, 1.0 - chart.x));
				edge = min(edge, (1.0 - chart.y) * 1.6);
			}
			float feather = band == 4.0 ? 0.17 : 0.075;
			if (edge < feather * (0.36 * variation + 0.64 * fine)) {
				discard;
			}
		}
		float fibers;
		float value;
		if (band == 2.0 || band == 4.0 || band == 8.0) {
			// Closely cropped hair takes light on the turns of each coil.
			float coil = grain.y * 137.0 + grain.x * 69.0 + 1.65 * variation;
			fibers = stroke(coil + 0.25 * sin(grain.x * 650.0 + variation));
			value = 0.80 + 0.27 * variation + 0.15 * fine + 0.07 * fibers;
		} else {
			float comb = angle * 12.0 + p.y * 4.8 + 0.42 * sin(p.y * 32.0 + angle * 3.0);
			fibers = stroke(comb * 3.5 + 0.45 * sin(comb * 0.8) + variation * 0.33);
			float wisps = stroke(comb * 8.1 + 0.68 * sin(comb * 1.4) + variation * 0.61);
			value = 0.90 + 0.04 * stroke(comb) + 0.08 * fibers + 0.055 * wisps + 0.075 * variation;
		}
		ALBEDO = COLOR.rgb * value;
		SPECULAR = 0.25;
		ROUGHNESS = 0.75 + 0.045 * fibers + 0.045 * fine;
	} else {
		vec3 weights = pow(abs(normalize(surface_normal)), vec3(3.0));
		weights /= max(dot(weights, vec3(1.0)), 0.001);
		vec3 swatch = texture(weave, p.zy*4.4).rgb * weights.x
			+ texture(weave, p.xz*4.4).rgb * weights.y
			+ texture(weave, p.xy*4.4).rgb * weights.z;
		float thread = dot(swatch, vec3(0.25, 0.57, 0.18));
		ALBEDO = COLOR.rgb * clamp(0.58 + thread*2.9, 0.60, 1.26);
		ROUGHNESS = 0.96;
		SPECULAR = 0.14;
	}
}

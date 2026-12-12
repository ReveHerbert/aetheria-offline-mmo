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
		float grain_width = max(fwidth(grain.x), fwidth(grain.y));
		float variation = mix(hair_noise(grain * 113.0), 0.5, smoothstep(0.003, 0.009, grain_width));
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
		// Darken where the locks emerge, leaving silver along the turns.
		// Fade the larger, curved strands independently of the fine fibers.
		float root = 1.0 - smoothstep(0.0,0.44,chart.y);
		float lock = stroke(3.0*angle + .27*sin(25.0*p.y + 2.0*angle) + p.y);
		vec3 hair = COLOR.rgb * value * (.93 + .14*lock - .15*root);
		ALBEDO = OUTPUT_IS_SRGB ? pow(hair,vec3(1./2.2)) : hair;
		AO = 1.0 - .24*root;
		SPECULAR = .215 + .025*lock;
		ROUGHNESS = .76 - .06*lock + .045*fibers + .045*fine;
	} else {
		vec3 weights = pow(abs(normalize(surface_normal)), vec3(3.0));
		weights /= max(dot(weights, vec3(1.0)), 0.001);
		vec3 swatch = texture(weave, p.zy*4.4).rgb * weights.x
			+ texture(weave, p.xz*4.4).rgb * weights.y
			+ texture(weave, p.xy*4.4).rgb * weights.z;
		float thread = dot(swatch, vec3(0.25, 0.57, 0.18));
		if (OUTPUT_IS_SRGB) {
			thread = pow(thread,2.2);
		}
		// A pressed fold at the foot of the crown and two fine rows of
		// couching follow the warped brim all the way around its UV seam.
		float radius = length(p.xz+vec2(0.,.017));
		float brim = smoothstep(.14,.20,radius)*smoothstep(.16,.205,p.y);
		float fold = 1.-smoothstep(.0,.043,abs(p.y-.243)+.56*abs(radius-.117));
		float pixel = max(.01,fwidth(UV.y));
		float seam = 1.-smoothstep(.007,.012+.5*pixel,abs(abs(UV.y-.906)-.026));
		float braid = seam*brim*min(1.,.026/pixel);
		vec3 felt = COLOR.rgb * clamp(.57 + thread*3.1,.60,1.26);
		felt *= 1.-.30*fold;
		felt = mix(felt,vec3(.195,.145,.09),braid*.84);
		ALBEDO = OUTPUT_IS_SRGB ? pow(felt,vec3(1./2.2)) : felt;
		AO = 1.-.27*fold;
		ROUGHNESS = .95 - .23*braid;
		SPECULAR = .14 + .14*braid;
	}
}

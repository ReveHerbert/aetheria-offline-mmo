shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec2 sites[5];
uniform int site_count;
uniform float reach;
uniform float impact;
instance uniform float elapsed = 0.;
instance uniform float closure = 0.;
instance uniform float exposure = 0.;
varying vec2 world_point;

float stroke(float dist, float width, float feather) {
	return 1. - smoothstep(width, width + feather, abs(dist));
}

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}

void fragment() {
	// Evaluate one signed distance to the whole chord. No brighter wash
	// at intersections, no interior seams pretending to be exits.
	float nearest_sq = 100000.;
	vec2 local = vec2(0.);
	for (int i = 0; i < site_count; i++) {
		vec2 delta = world_point - sites[i];
		float d = dot(delta, delta);
		if (d < nearest_sq) {
			nearest_sq = d;
			local = delta;
		}
	}
	float dist = sqrt(nearest_sq);
	float edge = reach - dist;
	float aa = clamp(fwidth(edge), .008, .046);
	float depth = textureLod(scene_depth, SCREEN_UV, 0.).r;
	vec4 under = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., depth, 1.);
	float support = 1. - smoothstep(.40, 1., VERTEX.z - under.z / max(.00001, under.w));
	float after = clamp((elapsed - impact) / (1. - impact), .0, 1.);
	float fading = 1. - smoothstep(.0, 1., after);
	float inside = smoothstep(.0, aa, edge);
	float tide = smoothstep(.40, 1., closure);
	float angle = atan(local.y, local.x + .00001);
	float spoke = abs(fract(12. * angle / TAU + .5) - .5);
	float facets = 1. - smoothstep(.05, .13, spoke);
	// Fine ivory scales advance to the fixed gold boundary, then
	// dissolve outwards into the blue instead of spawning twenty rings.
	float approaching = .19 + .51 * (1. - closure);
	float teeth = stroke(edge - approaching + spoke * .50, .017, aa)
			* (1. - smoothstep(.13, .22, spoke)) * inside;
	float rim = stroke(edge - .018, .020, aa);
	float inlay = stroke(edge - .105, .010, aa) * (.44 + .55 * facets);
	float notch = facets * smoothstep(.06, .12, edge) * (1. - smoothstep(.18, .24, edge));
	float swell = stroke(edge - approaching, .010, aa) * (.18 + .41 * tide);
	float scale = max(max(rim, inlay), max(notch * .78, max(teeth, swell)));
	float border = stroke(edge - .042, .096, aa);
	float eddy = sin(17. * dist - closure * TAU + cos(angle * 3.) * .62);
	float shoal = smoothstep(.92, 1., eddy) * smoothstep(.08, .30, dist);
	float wash = inside * (.017 + .008 * tide + .017 * exposure + .037 * shoal);
	float pearl = (1. - smoothstep(.016, .078, dist)) * .72;
	scale = max(scale, pearl);
	vec3 gold = mix(vec3(.79, .61, .28), vec3(1., .90, .60), tide);
	vec3 color = mix(gold, vec3(.70, .91, 1.), max(teeth, pearl));
	float alpha = max(wash, max(border * .66, scale));
	color = mix(color, vec3(.008, .023, .044), border * (1. - smoothstep(.12, .65, scale)));
	float gleam = scale * (.28 + .24 * tide + .37 * exposure);
	if (elapsed >= impact) {
		float breaker = stroke(edge + .235 * after, .022, aa);
		color = mix(vec3(.80, .89, .76), vec3(.18, .64, .79), sqrt(after));
		alpha = breaker * fading * .81;
		gleam = 1.12 * alpha;
	}
	ALBEDO = color;
	EMISSION = color * gleam;
	ALPHA = clamp(alpha * support, 0., .98);
}

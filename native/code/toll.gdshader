shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

// Each strike shares this material. The radii are world meters, so the floor
// tell matches the combat test as the camera moves or the player zooms.
instance uniform vec4 toll = vec4(3.0, 0.0, 0.0, 0.0);
uniform sampler2D opaque_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 oxidized_bronze : source_color = vec3(.54, .24, .16);
uniform vec3 polished_brass : source_color = vec3(.87, .64, .40);
uniform vec3 cold_silver : source_color = vec3(.78, .87, .89);
varying float floor_y;

void vertex() {
	floor_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

float stroke(float distance_to_line, float width, float feather) {
	return 1.0 - smoothstep(width, width + feather, abs(distance_to_line));
}

void fragment() {
	vec2 xy = (UV * 2.0 - 1.0) * toll.x;
	float r = length(xy);
	float aa = max(fwidth(r), .005);
	if (r > toll.x || r < toll.y) {
		discard;
	}

	// A wave in the stone ends at the drop into the flooded shaft. Opaque
	// actors and architecture still occlude it through normal depth testing.
	float depth = texture(opaque_depth, SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ndc.z = depth * 2.0 - 1.0;
	#endif
	vec4 view_point = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float ground_y = (INV_VIEW_MATRIX * vec4(view_point.xyz / max(view_point.w, .00001), 1.0)).y;
	if (ground_y < floor_y - .30) {
		discard;
	}

	float band = max(.001, toll.x - toll.y);
	float u = (r - toll.y) / band;
	float progress = clamp(toll.z, 0.0, 1.0);
	float angle = atan(xy.y, xy.x + .000001);
	float outer = stroke(toll.x - r - .028, .025, aa);
	float inner = toll.y > .001 ? stroke(r - toll.y - .030, .028, aa) : 0.;
	float scribe = stroke(toll.x - r - .122, .012, aa);

	// Short hammer marks follow the turned lip, like the ornament on the bell.
	float teeth = pow(max(0.0, cos(angle * 48.0)), 12.0);
	float marks = teeth * smoothstep(.018, .046, toll.x-r) * (1.-smoothstep(.078,.125,toll.x-r));
	float crest_center = toll.y + progress * band;
	float warp = .014 * sin(7.0*angle + .4) + .008 * sin(13.0*angle);
	float crest = stroke(r - crest_center + warp, .014, aa+.014);
	float echo = stroke(r - crest_center + .16 + warp, .009, aa+.021);
	float edge = max(outer, inner);
	vec3 color = mix(oxidized_bronze, polished_brass, clamp(.80*outer + .50*scribe + .42*marks + .55*crest, 0., 1.));
	color = mix(color, cold_silver, .85*inner);
	float opacity = .22 + .12*progress + .53*edge + .17*scribe + .20*marks + .24*crest + .09*echo;
	if (toll.w > .5) {
		// The aftershock moves outward quickly and releases the floor again.
		float front = 1.0-pow(1.0-progress, 2.1);
		float shock = exp(-abs(u-front)*18.);
		color = mix(polished_brass, cold_silver, shock*.74);
		opacity = (.07 + .72*shock + .33*edge) * (1.-smoothstep(.10, 1., progress));
	}
	ALBEDO = color;
	ALPHA = clamp(opacity, 0., .94);
}

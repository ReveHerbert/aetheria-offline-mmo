shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

instance uniform float rescue = 0.0;
instance uniform float phase_offset = 0.0;

float stroke(float distance_from_line, float width, float feather) {
	return 1.0 - smoothstep(width, width + feather, abs(distance_from_line));
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x + 0.00001);
	float aa = max(fwidth(r), 0.004);
	// Eight breaks in the silver bezel keep its silhouette distinct
	// from an enemy's continuous warning circle.
	float segment = abs(sin(a * 4.0));
	float bezel = stroke(r - 0.79, 0.009, aa) * smoothstep(0.10, 0.20, segment);
	float fillet = stroke(r - 0.746, 0.004, aa) * smoothstep(0.38, 0.5, segment);
	float diamond = abs(r - 0.794) + segment * 0.10;
	float clasps = stroke(diamond - 0.056, 0.007, aa) * (1.0 - smoothstep(0.55, 0.64, segment));
	float edges = max(bezel, max(fillet * 0.67, clasps));
	float swept = fract(0.25 + a / TAU);
	float healing = stroke(r - 0.62, 0.022, aa) * step(swept, rescue) * step(0.001, rescue);
	float glint = 0.86 + 0.14 * sin(TIME * 2.2 + phase_offset);
	vec3 old_silver = mix(vec3(0.49, 0.63, 0.65), vec3(0.84, 0.79, 0.60), clasps);
	ALBEDO = mix(old_silver * glint, vec3(0.69, 0.97, 1.0) * 1.55, healing);
	ALPHA = clamp(max(edges * 0.88, healing), 0.0, 1.0);
}

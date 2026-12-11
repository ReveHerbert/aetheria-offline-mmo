shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 reach = vec3(1.0, -0.84, 0.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	float t = UV.y;
	float arch = sin(PI * t);
	vec3 axis = normalize(reach + vec3(0.00001));
	vec3 cross_axis = cross(axis, vec3(0.0, 1.0, 0.0));
	vec3 side = length(cross_axis) > 0.001 ? normalize(cross_axis) : vec3(1.0, 0.0, 0.0);
	float drift = sin(2.0 * TAU * t - TIME * 3.2);
	vec3 center = reach * t + vec3(0.0, arch * 0.44, 0.0) + side * drift * arch * 0.038;
	VERTEX = center + side * (UV.x - 0.5) * (0.083 + arch * 0.12);
}

void fragment() {
	float t = UV.y;
	float x = UV.x * 2.0 - 1.0;
	float twist = sin(t * TAU * 2.0 - TIME * 3.2) * 0.58;
	float main_strand = 1.0 - smoothstep(0.11, 0.43, abs(x - twist));
	float other_strand = 1.0 - smoothstep(0.075, 0.34, abs(x + twist));
	float traveling = pow(0.5 + 0.5 * cos((t - TIME * 0.88) * TAU * 1.8), 5.0);
	float fade = smoothstep(0.0, 0.04, t) * (1.0 - smoothstep(0.94, 1.0, t));
	ALBEDO = mix(vec3(0.37, 0.72, 0.77), vec3(0.92, 0.96, 0.92), main_strand * 0.7 + traveling * 0.3);
	EMISSION = ALBEDO * (0.25 + traveling * (0.85 + progress * 0.55));
	ALPHA = max(main_strand, other_strand * 0.74) * fade;
}

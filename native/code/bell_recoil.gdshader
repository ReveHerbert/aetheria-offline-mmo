shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;

instance uniform vec2 phase = vec2(0.0);

void fragment() {
	float angle = UV.x * 6.2831853;
	float glint = 0.5 + 0.5 * cos(angle * 3.0 + phase.y * 11.0 - phase.x * 4.0);
	float hammered = 0.5 + 0.5 * sin(angle * 23.0 + sin(angle * 7.0));
	vec3 brass = vec3(.51, .38, .23);
	vec3 silver = vec3(.71, .86, .95);
	vec3 alloy = mix(brass, silver, smoothstep(.16, .86, glint));
	float crest = sin(3.14159265 * phase.x);
	ALBEDO = alloy;
	EMISSION = alloy * (.52 + glint);
	ALPHA = crest * (.24 + .71 * glint) * (.8 + .2 * hammered);
}

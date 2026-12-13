shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tissue : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int livery = 0;
varying vec3 rest_position;

void vertex() {
	// No displacement. The facets must meet the leadwork throughout the wing stroke.
	rest_position = VERTEX;
}

void fragment() {
	vec3 facing = normalize(NORMAL);
	if (dot(facing, VIEW) < 0.0) facing = -facing;
	NORMAL = facing;
	float fresnel = pow(1.0 - clamp(dot(facing, VIEW), 0.0, 1.0), 3.0);
	vec2 chart = vec2(abs(rest_position.x), rest_position.z) * .87 + UV * vec2(.15, .41);
	float grain = texture(tissue, chart).g;
	float ripple = sin(chart.x*8.6 + chart.y*5.2 + 5.2*grain - TIME*.87);
	vec3 pane = pow(max(COLOR.rgb, vec3(.001)), vec3(2.2));
	float light = dot(pane, vec3(.21, .72, .07));
	if (livery==1) pane = mix(pane, light*vec3(.69, 1.18, 1.68), .40);
	if (livery==2) pane = mix(pane, light*vec3(.19, 1.57, 1.13), .51);
	vec3 glaze = pane * (.72 + .26*grain + .067*ripple);
	ALBEDO = OUTPUT_IS_SRGB ? pow(glaze,vec3(.454545)) : glaze;
	ROUGHNESS = .18 + .12*grain;
	SPECULAR = .71;
	BACKLIGHT = pane * .66;
	EMISSION = pane * (.24 + .15*grain + .13*ripple*ripple) + fresnel * vec3(.057, .104, .133);
	ALPHA = clamp(.72 + .09*grain + .12*fresnel, .72, .87);
}

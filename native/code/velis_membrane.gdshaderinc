uniform sampler2D membrane : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

// Wrap the painted membrane twice around the bell. A second, differently
// oriented sample breaks up repeated motifs. Both mappings meet at the seam.
vec4 mantle_pattern(vec3 p) {
	float lon = atan(p.x, p.z) / TAU;
	float twist = 0.021 * sin(18.84956 * lon + p.y * 3.9);
	vec2 uv = vec2(2.0 * lon + twist, 0.92 * p.y + 0.14);
	vec2 uv2 = vec2(3.0 * lon - twist, p.y * 1.23 - 0.13);
	vec3 a = texture(membrane, uv).rgb;
	vec3 b = texture(membrane, uv2).rgb;
	float pigment = dot(a, vec3(0.27, 0.55, 0.18));
	float dendrites = dot(b, vec3(0.36, 0.48, 0.16));
	return vec4(a, clamp(0.68 * sqrt(max(0.0, pigment)) + 0.32 * sqrt(max(0.0, dendrites)), 0.0, 1.0));
}

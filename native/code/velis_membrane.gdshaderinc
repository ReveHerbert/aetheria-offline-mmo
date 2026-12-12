uniform sampler2D membrane : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
instance uniform vec4 pearl_state = vec4(0.0);

// Each radial canal carries the same pressure front toward the lens. Its
// visible extent tracks the combat clock so a paused cast stops in the tissue.
float canal_light(vec3 p) {
	float sector = atan(p.x,p.z)*8.0;
	float rib = 0.5+0.5*cos(sector+0.29*sin(3.0*sector/8.0+4.0*p.y));
	float crest = clamp(1.0-fwidth(sector)*0.18,0.0,1.0)*pow(rib,7.0);
	float front = -0.12+1.16*pearl_state.x;
	float dist = (p.y-front)/0.17;
	float wave = exp(-dist*dist)*smoothstep(0.0,0.11,pearl_state.x);
	return crest*(wave*(0.62+0.38*pearl_state.y)+0.25*pearl_state.z+0.38*pearl_state.w);
}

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

shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform int part = 0;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
varying float exposure;

void vertex() {
	exposure = NORMAL.y;
	if (part == 1) {
		float gust = sin(TIME * 1.24 + VERTEX.x * 1.7 + VERTEX.z * .65);
		float flutter = sin(TIME * 3.06 + VERTEX.z * 5.2 + VERTEX.y * 6.7);
		VERTEX.x += .023 * gust * UV.x;
		VERTEX.y += .015 * gust + .025 * UV.x * flutter;
	}
}

void fragment() {
	// Narrow silhouettes can leave MSAA interpolation outside the triangle.
	// Keep the vertex dye in gamut before converting to the lighting space.
	vec3 dye = clamp(COLOR.rgb,vec3(0.),vec3(1.));
	vec3 tint = OUTPUT_IS_SRGB ? dye : dye*dye*.87;
	if (part == 0) {
		float bark = texture(grain, UV * vec2(3.2, .47)).r;
		float flake = texture(grain, UV * vec2(7.5, 2.) + vec2(bark*.08,0.)).g;
		float rime = smoothstep(.31,.77,exposure + (flake-.52)*.95 + (bark-.49)*.63);
		ALBEDO = mix(tint * (.48 + bark*.82 + flake*.48), vec3(.45,.55,.63)*(.71+flake*.45),rime);
		ROUGHNESS = .91 - .22*rime;
	} else {
		float reach = clamp(UV.x,0.,1.);
		float vein = (1. - smoothstep(.01,.12+fwidth(UV.y),abs(UV.y))) * (1.-reach);
		ALBEDO = tint * (.89 + .12*reach + .14*vein);
		ROUGHNESS = .76;
	}
}

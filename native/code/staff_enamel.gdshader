shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D etching : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	// UV stores the metal fraction and the depth of the luminous inlay.
	vec2 p = vec2(local.x + .64 * local.z, local.y - .37 * local.z);
	vec3 enamel = pow(COLOR.rgb, vec3(2.2));
	vec3 alloy = texture(etching, p * 4.65).rgb;
	if (OUTPUT_IS_SRGB) {
		alloy = pow(alloy, vec3(2.2));
	}
	float grain = dot(alloy, vec3(.24,.57,.19));
	float tarnish = 1. - smoothstep(.015,.16,grain);
	float grazing = pow(1. - clamp(abs(dot(NORMAL,VIEW)),0.,1.), 2.8);
	vec3 metal = enamel * mix(vec3(1.28),vec3(.39,.52,.57),tarnish);
	vec3 colour = mix(enamel,metal,UV.x);
	ALBEDO = OUTPUT_IS_SRGB ? pow(colour,vec3(1./2.2)) : colour;
	ROUGHNESS = mix(.24,.36 + .29*tarnish,UV.x);
	METALLIC = UV.x * .68;
	SPECULAR = .42;

	// A travelling caustic inside the glass. The enamel and metal stay
	// opaque so the far face of a twisted strand never sorts over its rim.
	float current = 49.*local.y + 2.8*sin(32.*p.x + 14.*p.y) - TIME*2.15;
	float glint = pow(.5+.5*cos(current),6.);
	float light = .51 + .49*glint + 1.34*grazing + .21*grain;
	EMISSION = enamel * (UV.y*light + UV.x*(.033+.21*grazing));
}

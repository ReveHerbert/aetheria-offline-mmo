shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

instance uniform float tide_clock = 0.;
varying vec3 shell;

void vertex() {
	shell = VERTEX;
}

void fragment() {
	vec3 nacre = COLOR.rgb;
	float rim = pow(1. - clamp(abs(dot(NORMAL,VIEW)),0.,1.), 2.4);
	float current = 5.3*shell.y + 2.*shell.x - tide_clock*2.35;
	float ripple = sin(19.*shell.y + 4.*shell.z + 1.3*sin(current));
	float glimmer = pow(.5+.5*cos(current+.23*ripple),4.);
	float pearl = smoothstep(.16,.42,nacre.g);
	float luminous = smoothstep(.07,.22,nacre.g-nacre.r) * smoothstep(.04,.17,nacre.g-nacre.b);
	vec3 sheen = mix(vec3(.21,.49,.98),vec3(.18,.92,.78),.5+.5*ripple);
	vec3 colour = mix(nacre,sheen,.23*rim+.09*glimmer);
	ALBEDO = OUTPUT_IS_SRGB ? pow(colour,vec3(1./2.2)) : colour;
	METALLIC = .29;
	ROUGHNESS = .25+.16*(1.-pearl);
	SPECULAR = .54;
	EMISSION = nacre * (.24 + .22*pearl + luminous*(.38+.51*glimmer))
			+ sheen * (.22*rim + .12*glimmer*pearl);
}

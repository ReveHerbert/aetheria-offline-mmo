shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D currents : repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex() {
	p = VERTEX;
	VERTEX.y += .093 * sin(p.x*1.21 - TIME*.37 + p.z);
	VERTEX.z += .17 * cos(p.x*.83 - TIME*.27);
}
void fragment() {
	vec2 flow = p.xz*vec2(.068,.14) + p.y*vec2(.025,.143) - TIME*vec2(.019,.003);
	float a = texture(currents,flow).r;
	float b = texture(currents,flow*2.7 + vec2(.17*a,.28*a) + vec2(-.021,.001)*TIME).r;
	float soft = smoothstep(.03,.41,UV.x)*(1.-smoothstep(.64,.99,UV.x));
	float y = UV.y - .51 + .4*(a-.5) + .29*(b-.5);
	float fog = exp(-28.*y*y) + .35*exp(-154.*y*y);
	float feather = smoothstep(.01,.28,UV.y)*(1.-smoothstep(.68,.99,UV.y));
	float light = smoothstep(.15,.83,a*.57+b*.43);
	ALBEDO = mix(vec3(.074,.141,.32),vec3(.123,.36,.33),light);
	ALPHA = soft * feather * fog * (.09+.35*light);
}

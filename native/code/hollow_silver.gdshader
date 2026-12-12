shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D etching : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D vein : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
// x is the rising tide, y is the defeat, z is the chamber clock.
instance uniform vec3 tide = vec3(0.);
varying vec3 carved;

void vertex() {
	carved = VERTEX;
}

void fragment() {
	vec3 base = pow(max(COLOR.rgb, vec3(0.)), vec3(2.2));
	vec2 grain_uv = carved.xy + carved.z * vec2(.37, -.68);
	float grain = texture(etching, grain_uv * 1.68).g;
	float cloud = texture(vein, grain_uv * .72).g;
	if (OUTPUT_IS_SRGB) {
		cloud = pow(cloud, 2.2);
		grain = pow(grain, 2.2);
	}
	float bevel = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.);
	float bloom = smoothstep(.015,.23, grain);
	float patina = smoothstep(.05,.46, cloud + grain*.14);
	// The underside of each chased plate retains more oxide.
	float tarnish = .38 * (1.-patina) * (1.-.7*bloom);
	vec3 silver = mix(base * (.71 + .56*bloom), vec3(.035,.12,.128), tarnish);
	float spark = .93 + .07*sin(2.4*tide.z - 1.7*carved.x);
	float frost = UV.y;
	float chasm = abs(sin(26.*(carved.y + .57*carved.x) + 10.*cloud + 2.5*carved.z));
	float filament = 1. - smoothstep(.018, .095 + min(.55, fwidth(chasm)), chasm);
	vec3 ice = base * (.62 + .45*patina + .38*bevel);
	vec3 body = mix(silver, ice, frost);
	ALBEDO = OUTPUT_IS_SRGB ? pow(body,vec3(1./2.2)) : body;
	METALLIC = UV.x * (.72 - .21*tarnish);
	ROUGHNESS = mix(.51 - .17*bloom + .15*tarnish, .21 + .12*cloud, frost);
	SPECULAR = .38 + .19*frost;
	vec3 summer = mix(vec3(.25,.55,.95),vec3(.17,.95,.75),tide.x);
	float wake = mix(.32 + .32*bevel + .14*filament, .08, tide.y);
	EMISSION = frost * (summer*.62 + base*.57) * spark * wake * (1.+.78*tide.x)
			+ silver * (.045+.11*bevel);
}

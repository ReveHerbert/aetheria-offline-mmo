shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D current_grain : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 coast;

void vertex() {
	coast = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
	VERTEX.y += .065*sin(coast.y*.83 + coast.x*.24 + TIME*.86)
			+ .029*sin(coast.x*1.04 - coast.y*.46 - TIME*.54);
}

void fragment() {
	// The contact line follows the six actual edges of the stone terrace.
	float offset = abs(coast.x + .072);
	float north = -7.047 + .12*offset - coast.y;
	float south = coast.y - 8.331 + .045*offset;
	float distance_out = max(max(north,south),abs(coast.x)-16.127);
	vec2 drift = vec2(.028,-.019)*TIME;
	float long_wave = texture(current_grain,coast*vec2(.045,.215)+drift).r;
	float cross_wave = texture(current_grain,coast.yx*vec2(.29,.06)-drift.yx).g;
	float chop = texture(current_grain,coast*vec2(.17,.72)+drift*.69+cross_wave*.041).r;
	float swell = sin(coast.x*.54 + coast.y*2.1 + 1.24*TIME + long_wave*2.2);
	float depth_color = smoothstep(.39,.81,.58*long_wave + .42*cross_wave);
	float breaker = .54+.21*swell+.44*(long_wave-.56)+.38*(cross_wave-.57);
	float shallows = 1.-smoothstep(.28,3.7,distance_out+long_wave-.6);
	float wash = 1.-smoothstep(.035,.47,abs(distance_out-breaker+chop*.23));
	float foam = smoothstep(.54,.86,chop + .35*(cross_wave-.55)) * wash;
	foam += .23*shallows*smoothstep(.7,.93,chop+long_wave*.09);

	vec3 swell_color = mix(vec3(.026,.066,.099),vec3(.069,.139,.184),depth_color);
	swell_color += vec3(.01,.059,.054)*shallows*(.52+.48*swell);
	vec3 water = mix(swell_color,vec3(.35,.49,.51),clamp(foam,0.,1.));
	vec2 slope = vec2(long_wave-.58,cross_wave-.60)*.72 + vec2(.019,.085)*swell;
	slope += vec2(.064,-.077)*(chop-.57);
	NORMAL_MAP = normalize(vec3(slope,1.))*.5+.5;
	ALBEDO = OUTPUT_IS_SRGB ? water : pow(water,vec3(1.92));
	// Scattered light under the surface remains visible between the arcade shadows.
	EMISSION = (OUTPUT_IS_SRGB ? water : pow(water,vec3(2.2)))*.29;
	ROUGHNESS = mix(.26+.14*long_wave,.78,foam);
	METALLIC = .15;
	SPECULAR = .44;
}

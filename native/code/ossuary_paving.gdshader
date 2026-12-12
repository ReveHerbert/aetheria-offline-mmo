shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 site_position;

void vertex() {
	site_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = site_position.xz;
	vec3 slab = texture(stone, UV).rgb;
	float density = dot(slab, vec3(.24,.63,.13));
	// Match the texture's density between the linear and compatibility pipelines.
	if (!OUTPUT_IS_SRGB) {
		density = pow(max(density,0.0), 1.0/2.2);
	}
	float tooth = smoothstep(.10,.48,density);
	float bedding = texture(grain, p*vec2(.047,.063) + vec2(.15,-.21)).r;
	float lamina = texture(grain, vec2(p.x*.095+p.y*.038,p.y*.31)).g;
	float outer = smoothstep(2.5,7.0,abs(p.y-.16*p.x));
	float damp = outer*smoothstep(.35,.76,bedding*.72+lamina*.28);
	float value = mix(.76,1.14,UV2.x)*mix(.82,1.18,tooth);
	vec3 flag = mix(vec3(.105,.129,.143),vec3(.132,.169,.177),bedding) * value;
	flag = mix(flag,flag*vec3(.62,.76,.80),damp);
	float bevel = smoothstep(.15,.24,UV2.y)*(1.0-smoothstep(.42,.52,UV2.y));
	flag = mix(flag,flag*1.14,bevel);
	flag = mix(flag,vec3(.054,.066,.070)*mix(.8,1.16,lamina),smoothstep(.48,.66,UV2.y));
	if (site_position.y < -.12) {
		flag *= mix(.62,.92,lamina);
	}
	ALBEDO = OUTPUT_IS_SRGB ? flag : pow(flag,vec3(1.62));
	NORMAL_MAP = texture(relief,UV).rgb;
	NORMAL_MAP_DEPTH = mix(.43,.17,damp);
	ROUGHNESS = mix(.83,.43,damp);
	METALLIC = .025;
	SPECULAR = mix(.22,.37,damp);
}

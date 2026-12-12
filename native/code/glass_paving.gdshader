shader_type spatial;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 world_xz;
void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	vec2 p = world_xz - vec2(2.0,0.65);
	vec2 uv = world_xz * vec2(.15,.16);
	vec3 slab = texture(stone,uv).rgb;
	vec3 relief_sample = texture(relief,uv).rgb;
	float erosion = texture(grain,p*.38).g;
	float r = length(p);
	float a = atan(p.y,p.x+.00001);
	float groove = min(abs(r-5.0),abs(r-5.21));
	float marks = max(abs(r-5.11)-.11, abs(sin(a*32.0))*.18);
	float brass = (1.0-smoothstep(.011,.026,min(groove,marks))) * (.32+.68*erosion);
	float pools = smoothstep(.44,.67,texture(grain,p*vec2(.085,.075)).g);
	float caustic = pow(clamp(1.0-abs(sin(p.x*.70+sin(p.y*.93+TIME*.23)) + sin(p.y*1.17+.47*cos(p.x*1.32-TIME*.29)))*3.1,0.,1.),2.);
	ALBEDO = mix(slab*vec3(.38,.47,.56),vec3(.19,.17,.12),brass);
	NORMAL_MAP = mix(relief_sample,vec3(.5,.5,1.0),pools*.67);
	NORMAL_MAP_DEPTH = .42;
	ROUGHNESS = mix(.84,.43,pools) * (1.-.19*brass);
	SPECULAR = .23+.10*pools;
	METALLIC = .05+.38*brass;
	EMISSION = caustic * (.005+.023*pools) * vec3(.34,.72,.90);
}

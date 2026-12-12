shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D slate : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 undertone : source_color = vec3(.24,.31,.38);
uniform float salt = .5;
varying vec3 site;
varying vec3 rock_normal;

void vertex() {
	site = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	rock_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	// Each voussoir and each shard has a bed, a dressed face and chipped edges.
	// Project in world meters so the texture extends across the irregular cuts.
	vec3 n = normalize(rock_normal);
	vec3 w = pow(abs(n),vec3(5.));
	w /= max(.001, w.x+w.y+w.z);
	vec3 p = site * .38;
	vec2 yz = vec2(p.z,p.y+.13*p.z);
	vec2 xz = p.xz;
	vec2 xy = vec2(p.x,p.y-.16*p.x);
	vec3 cut = texture(slate,yz).rgb*w.x + texture(slate,xz).rgb*w.y + texture(slate,xy).rgb*w.z;
	float beds = texture(slate,vec2(p.x+p.z,p.y*3.1-p.x*.37)*.46).g;
	float seepage = texture(slate,vec2(p.x+.7*p.z,p.y*.18)*1.8).r;
	float value = dot(cut,vec3(.31,.53,.16));
	float cleft = 1.-smoothstep(.24,.37,value*.65+beds*.35);
	float lip = smoothstep(.66,.93,COLOR.g);
	float top = smoothstep(.33,.9,n.y);
	float wet = 1.-smoothstep(-1.35,.76,site.y+(seepage-.5)*1.19);
	float drift = smoothstep(.43,.69,cut.r*.51+seepage*.49+.17*top);
	float patina = smoothstep(.4,.76,beds*.48+seepage*.52);
	vec3 base = undertone * (.53+value*.76+beds*.31) * (.55+.62*COLOR.r);
	base *= mix(vec3(1.),vec3(.49,.69,.78),wet);
	base *= 1.-.41*cleft;
	base *= 1.+lip*.44;
	base = mix(base,vec3(.055,.175,.157),patina*.24*(1.-top));
	base = mix(base,vec3(.68,.78,.85),(.36*top+.17*lip)*drift*salt);
	// Thin strands in the submerged fault planes show through the lower haze.
	float luminous = COLOR.b * (.44+.56*smoothstep(.22,.62,seepage))*(1.-.5*wet);
	ALBEDO = base;
	EMISSION = vec3(.091,.62,.47)*luminous;
	ROUGHNESS = clamp(.81-.29*wet-.08*lip+.13*(value-.5),.34,.9);
	SPECULAR = .31+.16*wet;
	vec2 nx = texture(grain,yz*1.35).rg*2.-1.;
	vec2 ny = texture(grain,xz*1.35).rg*2.-1.;
	vec2 nz = texture(grain,xy*1.35).rg*2.-1.;
	vec3 variation = vec3(0.,nx.y,nx.x)*w.x + vec3(ny.x,0.,ny.y)*w.y + vec3(nz,0.)*w.z;
	NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(variation,0.)).xyz*.52);
}

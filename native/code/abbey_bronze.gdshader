shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D casting : repeat_enable, filter_linear_mipmap;
uniform sampler2D salt : repeat_enable, filter_linear_mipmap;
uniform vec3 core : source_color;
varying vec3 local_point;
varying vec3 normal_model;

void vertex(){
	local_point=VERTEX;
	normal_model=NORMAL;
}

void fragment(){
	vec3 p=local_point;
	vec3 n=normalize(normal_model);
	vec3 w=pow(abs(n),vec3(3.));
	w/=max(dot(w,vec3(1.)),.001);
	vec3 marks=texture(casting,p.zy*1.76).rgb*w.x+texture(casting,p.xz*1.76).rgb*w.y+texture(casting,p.xy*1.76).rgb*w.z;
	float grit=texture(salt,vec2(p.x+.71*p.z,p.y+.32*p.z)*3.3).r;
	float verdigris=smoothstep(.35,.68,marks.g*.78+grit*.33+.09*(1.-n.y));
	vec3 copper=mix(COLOR.rgb,vec3(.039,.133,.107),verdigris*.86);
	vec3 to_core=vec3(0.,.92,0.)-p;
	float under=clamp(.65-dot(normalize(to_core),n)*.43,.2,1.);
	float falloff=1./(1.+6.2*dot(to_core,to_core));
	float worn=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	ALBEDO=copper*(.74+.63*grit);
	ROUGHNESS=.21+.38*verdigris+.16*grit;
	METALLIC=.82-.46*verdigris;
	EMISSION=copper*(.19+.76*worn)+core*(.034+.18*under)*falloff*(.68+grit);
}

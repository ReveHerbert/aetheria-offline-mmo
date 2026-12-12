shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D flake:repeat_enable, filter_linear_mipmap;
uniform sampler2D grain:repeat_enable, filter_linear_mipmap;
varying vec3 rest;
void vertex(){rest=VERTEX;}
void fragment(){
	vec3 n=dot(NORMAL,VIEW)<0. ? -NORMAL : NORMAL;
	float grazing=1.-clamp(dot(n,VIEW),0.,1.);
	vec2 s=vec2(rest.x+.61*rest.z,rest.y+.27*rest.z);
	float leaf=texture(flake,s*.67).r;
	float grit=texture(grain,s*1.63).r;
	float wash=texture(flake,s*vec2(.21,.045)).g;
	float gilt=smoothstep(.57,.74,UV.x);
	float crust=smoothstep(.48,.79,leaf*.73+wash*.38+grit*.54);
	vec3 oxide=vec3(.027,.059,.046);
	vec3 base=COLOR.rgb*(.54+.81*leaf+.69*grit);
	base=mix(base,oxide,.61*crust*(.35+UV.x));
	ALBEDO=base;
	NORMAL=n;
	METALLIC=UV.x*(1.-.7*crust);
	ROUGHNESS=clamp(.79-UV.x*.66+.29*crust-.16*grit,.22,.93);
	EMISSION=base*UV.y+gilt*vec3(.29,.144,.045)*(.17+grazing*grazing)*(.54+grit);
}

shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D sea : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mist : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 glass;
void vertex() {
	glass=VERTEX;
}
void fragment() {
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.2);
	vec2 uv=glass.xy+glass.z*vec2(.32,.08);
	float grain=texture(sea,uv*.54+vec2(-TIME*.025,.0)).g;
	float spray=texture(sea,uv*1.27+vec2(TIME*.039,.011)).g;
	float tide=glass.y+.19*sin(4.5*glass.x+.85*TIME+glass.z)+.08*cos(6.*glass.z+TIME)+.13*grain+.16*spray;
	float sub=1.-smoothstep(-.04,.037,tide);
	float curl=smoothstep(.64,.97,cos(14.*tide-3.1*spray));
	float air=texture(mist,uv*.69+vec2(TIME*.012,.37)).g;
	float vein=texture(mist,uv*2.7+vec2(-TIME*.025,.32)).r;
	float cloud=smoothstep(.22,.31,air+.41*vein-.074);
	vec3 surface=mix(vec3(.073,.157,.216),vec3(.018,.081,.094),sub);
	surface*=.61+.56*cloud+.41*vein;
	surface+=vec3(.08,.205,.226)*grain;
	surface+=vec3(.206,.31,.285)*(1.-smoothstep(.0,.056,abs(tide+.16*(cloud-.5)))+.29*curl*sub)*(.44+.59*cloud);
	surface+=vec3(.264,.41,.42)*rim;
	ALBEDO=surface*.59;
	EMISSION=surface*(.27+.21*rim);
	ROUGHNESS=.17+.18*cloud;
	SPECULAR=.34;
}

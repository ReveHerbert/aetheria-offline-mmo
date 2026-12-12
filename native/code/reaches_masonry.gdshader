shader_type spatial;
render_mode cull_disabled;
uniform sampler2D slate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D etch : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 stone;
varying vec3 pole;
void vertex(){stone=VERTEX; pole=NORMAL;}
void fragment(){
	vec3 w=pow(abs(pole),vec3(5.));
	w/=max(.001,w.x+w.y+w.z);
	vec3 salt=texture(slate,stone.xz*.328).rgb*w.y+texture(slate,stone.xy*.328).rgb*w.z+texture(slate,stone.zy*.328).rgb*w.x;
	float wear=texture(etch,(stone.xz+stone.y*vec2(.28,.65))*.51).g;
	float metal=step(1.5,UV2.x)*(1.-step(2.5,UV2.x));
	float glass=step(2.5,UV2.x);
	vec3 c=pow(max(COLOR.rgb,vec3(.0)),vec3(2.2));
	vec3 oxide=mix(vec3(.018,.083,.074),c,smoothstep(.02,.21,wear+salt.g));
	vec3 tint=mix(c,oxide,metal)*(.57+1.43*salt.g+.59*wear);
	tint*=.53+.47*smoothstep(-1.35,.17,stone.y);
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	float silhouette=pow(1.-abs(dot(n,VIEW)),3.);
	NORMAL=n;
	ALBEDO=tint;
	METALLIC=.62*metal+.27*glass;
	ROUGHNESS=mix(.81-.26*salt.r,.41,metal+glass);
	EMISSION=tint*(.08+silhouette*.097)+c*glass*(.85+.9*silhouette);
}


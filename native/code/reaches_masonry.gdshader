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
	// Relief follows the original stone coordinates, so it remains
	// continuous across the bevels, including instanced masonry.
	float relief=salt.g*.072+wear*.016;
	vec3 dpdx=dFdx(VERTEX),dpdy=dFdy(VERTEX);
	vec3 tx=cross(dpdy,n),ty=cross(n,dpdx);
	float area=dot(dpdx,tx);
	vec3 slope=(dFdx(relief)*tx+dFdy(relief)*ty)*sign(area)/max(abs(area),.000001);
	float splash=1.-smoothstep(-.4,.87,stone.y+.42*wear);
	float sheen=smoothstep(.12,.45,salt.r+wear*.33);
	float polish=metal*sheen;
	float damp=splash*(1.-metal)*(1.-glass);
	NORMAL=normalize(n-slope*(1.-glass)*(.56-.36*polish));
	ALBEDO=tint*(1.-.33*damp);
	METALLIC=metal*(.38+.48*sheen)+.18*glass;
	ROUGHNESS=clamp(.83-.19*salt.r-.44*polish-.36*glass-.42*damp,.17,.94);
	EMISSION=tint*(.031+silhouette*.064)+c*glass*(.59+.68*silhouette);
}

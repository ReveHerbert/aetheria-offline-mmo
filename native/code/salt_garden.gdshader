shader_type spatial;
render_mode unshaded, cull_disabled;
instance uniform float bud = 0.;
void vertex(){
	float f=smoothstep(UV.x,UV.x+.51,bud);
	float phase=UV.x*39.+bud*5.2;
	float fold=(1.-f)*VERTEX.y;
	VERTEX.xz+=VERTEX.y*.055*vec2(sin(phase),cos(phase));
	VERTEX.xz*=1.-.31*fold;
	VERTEX.y*=f;
	VERTEX.y-=.088*(1.-smoothstep(.0,.23,f));
}
void fragment(){
	ALBEDO=COLOR.rgb*(.78+.46*bud)+vec3(.31,.36,.15)*(1.-smoothstep(.0,.105,UV.y));
	EMISSION=COLOR.rgb*.22*bud;
}

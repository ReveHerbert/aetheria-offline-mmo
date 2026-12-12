shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tide : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 point;
void vertex(){point=VERTEX.xz;}
void fragment(){
	float r=length(point);
	vec2 uv=point*.136;
	float fleck=texture(tide,uv+.011*TIME*vec2(.13,.5)).b;
	float wash=texture(tide,uv*1.35+.024*TIME*vec2(.41,-.3)).r;
	float glint=smoothstep(.15,.43,fleck+wash);
	float a=atan(point.y,point.x+.00001);
	float aa=max(.004,.56*fwidth(r));
	float roses=abs(fract(a*1.27323954+.5)-.5);
	float reach=clamp(1.-6.4*roses,0.,1.);
	float rose=abs(r-(1.26+reach*.86));
	float fringe=(1.-smoothstep(.0,.021+aa,rose))*smoothstep(.05,.24,reach);
	fringe+=1.-smoothstep(.0,.034+aa,abs(r-2.37));
	fringe+=.63*(1.-smoothstep(.0,.018+aa,abs(r-2.46)));
	fringe+=.71*(1.-smoothstep(.0,.026+aa,abs(r-2.84)));
	float bead=pow(max(.0,cos(48.*a)),5.);
	fringe+=bead*(1.-smoothstep(.02,.071+aa,abs(r-2.56)));
	fringe+=.5*(1.-smoothstep(.0,.02+aa,abs(r-2.701-.069*sin(24.*a))));
	float shoal=sin(21.*r-1.6*TIME+wash*10.)*.5+.5;
	float pool=smoothstep(.3,1.9,r)*(1.-smoothstep(2.4,6.,r));
	vec3 patina=mix(vec3(.128,.32,.282),vec3(.65,.46,.17),glint);
	vec3 sea=mix(vec3(.004,.012,.024),vec3(.024,.095,.102),glint*.65+pool*.37);
	ALBEDO=mix(sea,patina,min(1.,fringe));
	EMISSION=patina*.22*fringe+vec3(.02,.07,.07)*pool*(.39+shoal*glint);
	ROUGHNESS=.42+wash*.27-.17*fringe;
	METALLIC=.3+.44*min(1.,fringe);
}

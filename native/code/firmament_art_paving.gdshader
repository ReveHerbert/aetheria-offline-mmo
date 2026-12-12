shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D slate : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D engraving : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int site = 15;
uniform float water_time = 0.;
uniform float phase = 0.;
varying vec3 point;

void vertex() {
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float mark(float d,float half_width,float aa) {
	return (1.-smoothstep(max(.0,half_width-aa),half_width+aa,abs(d)))*min(1.,half_width/aa);
}
float glint(vec2 p,float width,float aa) {
	float k=abs(p.x)+abs(p.y)*.65;
	return mark(k-width*.41,width*.24,aa)+.6*mark(k-width*.86,width*.09,aa);
}
float sleeping_lid(vec2 p,float aa) {
	// The lowered lid sits under a chipped layer of ice. Silver rivulets
	// run along the outside rather than drawing a bright combat circle.
	float x=abs(p.x);
	float y=p.y+.25*x*x-.38;
	float rim=1.-smoothstep(1.34,1.52,x);
	float lash=mark(y,.029,aa)*rim;
	float fold=mark(y+.30-.096*x*x,.013,aa)*rim;
	vec2 q=vec2(fract(x*4.25+.49)-.5,y);
	float cut=mark(q.x-y*(1.1+x*1.1),.061,4.25*aa);
	float fringe=cut*smoothstep(-.02,.04,y)*(1.-smoothstep(.13,.21,y))*rim;
	return lash+.44*fold+.62*fringe;
}

void fragment() {
	vec2 p=point.xz;
	float aa=clamp(.65*max(length(dFdx(p)),length(dFdy(p))),.003,.068);
	vec2 uv=vec2(.183*p.x-.074*p.y,.183*p.y+.074*p.x);
	float slate_grain=texture(slate,uv).g;
	float vein=texture(engraving,.7*uv).r;
	float grit=texture(engraving,uv*2.83).b;
	float luster=texture(slate,.25*uv+.08*vein).g;
	float edge=min(16.08-abs(p.x),min(p.y+6.99-.12*abs(p.x),8.28-p.y-.045*abs(p.x)));
	float margin=1.-smoothstep(.51,1.62,edge);
	float frost=clamp(.49+.51*slate_grain+.44*grit-.18*vein,.34,1.23);
	vec3 stone=vec3(.118,.18,.263);
	float inlay=.0;
	float spark=.0;
	float gloss=.15;
	float water=water_time;
	if(site==15) {
		// Broken brass scales continue fragments of the instrument over
		// the walking surface. Missing teeth and offset centers are fixed.
		vec2 q=p-vec2(-2.87,-1.48);
		float angle=atan(q.y,q.x+.0001);
		float r=length(q);
		float gap=smoothstep(.03,.20,cos(angle*3.1+.31)+.17*vein);
		float rails=mark(abs(r-5.74)-.19,.021,aa);
		float notch=abs(fract(angle*28./TAU+.5)-.5)*1.26;
		float teeth=mark(notch,.018,aa)*mark(r-5.74,.135,aa);
		float etched=(rails+.72*teeth)*gap;
		float inner=mark(r-4.11,.015,aa)*smoothstep(.14,.46,sin(angle*3.17));
		stone=mix(vec3(.092,.122,.243),vec3(.178,.255,.327),luster*.54+margin*.36);
		inlay=etched+inner;
		spark=glint(p-vec2(.59,3.06),.215,aa)+glint(p-vec2(-5.84,3.41),.17,aa);
	} else if(site==16) {
		vec2 q=p-vec2(-1.3,1.74);
		float fissure=sin(.816*p.x+.54*p.y+vein*.66)+cos(.36*p.x-1.42*p.y+slate_grain*.26);
		float streak=1.-smoothstep(.004,.043,abs(fissure));
		float eyelid=sleeping_lid(vec2(abs(q.x)-2.87,q.y+.12*(vein-.5)),aa);
		float frost_line=mark(abs(edge-.69)-.23,.022,aa);
		stone=mix(vec3(.089,.207,.324),vec3(.274,.41,.483),clamp(.43*vein+.33*margin+.16*streak,.0,1.));
		inlay=.68*eyelid+.43*frost_line;
		spark=.20*streak+.62*eyelid;
		gloss=.43;
	} else {
		// Keep the original constellation relief beneath Vaelora. Slender
		// spokes and drilled star points meet its existing outer corners.
		float frame=max(abs(p.x),abs(p.y));
		float axes=abs(abs(p.x)-abs(p.y))*.7071;
		float spoke=mark(axes,.014,aa)*smoothstep(4.27,4.56,frame);
		float lines=mark(abs(edge-.79)-.081,.018,aa);
		float outer=mark(frame-4.48,.028,aa);
		spark=glint(abs(p)-vec2(4.73),.15,aa);
		stone=mix(vec3(.098,.135,.18),vec3(.24,.284,.345),.34*vein+.34*margin);
		inlay=lines+spoke+outer;
		gloss=.29;
	}
	float trim=clamp((inlay*.80+spark*.53)*(.51+.49*grit),.0,.92);
	vec3 patina=stone*frost*(.71+.28*slate_grain+.26*luster+.21*vein);
	patina=mix(patina,site==15 ? vec3(.56,.54,.43) : vec3(.46,.61,.66),trim);
	float top=smoothstep(-.16,-.024,point.y);
	patina*=.41+.59*top;
	ALBEDO=OUTPUT_IS_SRGB?patina:pow(max(patina,vec3(.001)),vec3(2.15));
	EMISSION=vec3(.027,.096,.124)*spark*top*(.43+.18*phase+.06*sin(water*.58+vein));
	NORMAL_MAP=texture(relief,uv*.934).rgb;
	NORMAL_MAP_DEPTH=.36-.22*trim;
	ROUGHNESS=clamp(.74-.19*vein-.13*grit-.31*gloss-.11*trim,.28,.8);
	METALLIC=.056+.43*trim;
	SPECULAR=.26+.12*gloss;
}

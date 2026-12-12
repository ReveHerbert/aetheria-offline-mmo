shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// An inlay on the real paving. Lines stay on the chipped stones, under every telegraph.
uniform sampler2D slate : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D detail : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D normal_rock : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform bool raid = false;
uniform float phase = 0.;
uniform vec3 response = vec3(0.);
varying vec3 world;

void vertex() { world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }

float wire(float d,float w,float aa) {
	return (1.-smoothstep(max(0.,w-aa),w+aa,abs(d)))*min(1.,w/aa);
}
float petal(vec2 p,vec2 size,float a) {
	vec2 q = abs(p)/size;
	return wire(q.x+q.y*q.y-1.,.045,a/size.x);
}
void fragment() {
	vec2 p=world.xz;
	float aa=clamp(.65*max(length(dFdx(p)),length(dFdy(p))),.003,.06);
	vec2 h=p+vec2(.072,0.);
	float edge=min(16.127-abs(h.x),min(h.y+7.047-.120*abs(h.x),8.331-.045*abs(h.x)-h.y));
	vec2 st=vec2(.217*p.x+.083*p.y,.217*p.y-.083*p.x);
	float s=texture(slate,st).g;
	float vein=texture(detail,p*.089).r;
	float grain=texture(detail,st*3.).g;
	float wet=smoothstep(.22,.67,vein+.14*grain);
	float rim=1.-smoothstep(.54,2.1,edge+vein-.5);
	float facing=smoothstep(-.046,-.009,world.y);
	float variation=.68+.48*s+.41*grain;
	vec3 tint=raid ? mix(vec3(.109,.169,.207),vec3(.105,.139,.192),phase) : mix(vec3(.127,.178,.228),vec3(.076,.146,.175),phase);
	vec3 rock=(tint*variation+vec3(.128,.16,.164)*s*s)*(.98-.21*wet);
	float lustre=texture(slate,p*.037+vec2(.07,.1)*s).g;
	float fault=abs(vein*.72+lustre*.44-.56+s*.057);
	rock*=.73+.39*lustre+.16*grain;
	rock+=vec3(.041,.062,.071)*(1.-smoothstep(.004,.033,fault))*(.2+.65*wet);
	float fleck=smoothstep(.33,.56,s+.13*grain+.21*vein);
	rock*=.85+.22*fleck;
	if(!raid){
		float hoar=smoothstep(.36,.79,rim*.44+.73*vein+.33*grain);
		rock=mix(rock,vec3(.37,.51,.61)*variation,.41*hoar);
	}

	// Fold the polar chart into twelve leaves of a mariner's rose. The two
	// kingdoms share the same construction but differ in their lost enamel.
	float rad=length(p);
	float a=atan(p.y,p.x+.0001);
	float sector=fract(a*12./TAU+.5)-.5;
	vec2 q=vec2(sin(sector*TAU/12.),cos(sector*TAU/12.))*rad;
	float line=0.;
	float enamel=0.;
	float relief=0.;
	float field=0.;
	if (raid) {
		// In the raid the moon is a strip of pearl set in the pavement.
		float shadow=length(p-vec2(2.58-2.44*phase,-.15));
		float crescent=(1.-smoothstep(1.40,1.45,rad))*smoothstep(1.24,1.29,shadow);
		field=crescent*.87;
		line=wire(rad-1.48,.022,aa);
		line=max(line,wire(rad-1.63,.011,aa));
		float f=abs(q.x)-.27*sin((q.y-1.71)*1.95);
		float gate=smoothstep(1.60,1.75,rad)*(1.-smoothstep(3.35,3.54,rad));
		line=max(line,gate*max(wire(f,.017,aa),wire(f+.071,.012,aa)));
		field+=gate*(1.-smoothstep(-.01,.018,f))*.24;
		enamel=max(petal(q-vec2(0.,3.84),vec2(.105,.32),aa),gate*wire(q.x,.013,aa));
		relief=wire(abs(rad-3.59)-.048,.013,aa);
		float minute=abs(fract(a*72./TAU+.5)-.5)*rad*TAU/72.;
		relief=max(relief,wire(minute,.016,aa)*wire(rad-3.63,.103,aa));
		// Tangent circles leave four cusps, with open ends at the sea.
		float curve=length(vec2(abs(p.x)-6.22,p.y*.84))-2.12;
		float worn=smoothstep(.03,1.98,abs(p.y))*smoothstep(.25,.57,vein);
		line=max(line,wire(abs(curve)-.052,.012,aa)*.58*worn);
		enamel=max(enamel,wire(curve,.019,aa)*.29*worn);
	} else {
		// Ice kingdom. Six spearheads and short secondary rays are kept
		// entirely separate from the round danger indicators.
		float b=(fract(a*6./TAU+.5)-.5)*TAU/6.;
		vec2 k=vec2(abs(sin(b)),cos(b))*rad;
		float shell=k.x+.26*abs(k.y-1.98)-.51;
		float spear=k.x+.115*abs(k.y-2.31)-.28;
		field=(1.-smoothstep(-.03,.04,shell))*.34;
		line=max(wire(shell,.021,aa),wire(shell+.094,.015,aa));
		enamel=wire(spear,.022,aa)*smoothstep(.52,.96,rad);
		enamel=max(enamel,wire(k.x,.026,aa)*smoothstep(.1,.45,rad)*(1.-smoothstep(2.64,4.52,rad)));
		float cusp=length(vec2(abs(q.x)-1.44,q.y-3.16))-1.4;
		line=max(line,wire(cusp,.015,aa)*(1.-smoothstep(3.34,3.62,rad)));
		relief=petal(q-vec2(0.,1.54),vec2(.138,.46),aa);
		// Parallel broken veins like a fissure crossing a frozen estuary.
		float split=sin(p.x*.8+2.6*vein)+cos(p.y*1.1-.41*p.x)+.31*s;
		rock+=vec3(.058,.096,.105)*(1.-smoothstep(.003,.052,abs(split)))*wet;
	}
	// A braided selvage follows the six actual edges of the arena.
	float along=abs(h.x)>14.75?h.y:h.x;
	float strap=wire(abs(edge-.72)-.22,.024,aa);
	float interlock=wire(abs(edge-.72)-.146*abs(sin(4.5*along)),.019,aa);
	line=max(line,strap);
	relief=max(relief,interlock);
	float near_rail=1.-smoothstep(.26,.31,abs(edge-.72));
	rock*=1.-.41*near_rail-.21*rim;
	rock=mix(rock,raid ? vec3(.51,.61,.61) : vec3(.48,.66,.72),field*.64*(.54+.77*vein));
	float age=.52+.48*smoothstep(.23,.77,vein*.63+grain*.59);
	float bullion=clamp(max(line,relief)*(.7+.30*fleck)*age,0.,1.);
	vec3 silver=raid?vec3(.60,.54,.39):vec3(.50,.62,.65);
	rock=mix(rock,silver*(.71+.42*grain),bullion);
	rock=mix(rock,vec3(.29,.64,.59),enamel*.56*age);
	rock*=.50+.50*facing;
	ALBEDO=OUTPUT_IS_SRGB?rock:pow(max(rock,vec3(.001)),vec3(2.16));
	float mood=clamp(.25*response.x+.76*response.y,0.,1.);
	EMISSION=vec3(.026,.124,.127)*(enamel*age*(.16+.63*mood)+.25*interlock)*facing;
	NORMAL_MAP=texture(normal_rock,st*.83).rgb;
	NORMAL_MAP_DEPTH=.43-.24*bullion;
	ROUGHNESS=.74-.18*wet-.19*bullion;
	METALLIC=.49*bullion;
	SPECULAR=.26+.12*wet;
}

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled, shadows_disabled;

uniform vec3 pigment : source_color;
uniform vec3 gilt : source_color;
// Local reach, vertical displacement, time to contact, spell scale.
instance uniform vec4 flight = vec4(3.0,-1.4,0.2,1.0);
// Exposure, orientation seed, spell slot and family.
instance uniform vec4 glaze = vec4(1.0);
instance uniform float elapsed = 0.0;
varying float radiance;
varying float phase;
varying float enamel;

vec2 turn(vec2 p,float a) {
	float s=sin(a);
	float c=cos(a);
	return vec2(c*p.x-s*p.y,s*p.x+c*p.y);
}

void vertex() {
	float layer=UV2.x;
	float seed=UV2.y;
	float age=clamp(elapsed,0.,1.);
	float force=flight.w;
	float family=glaze.w;
	vec3 stop=vec3(0.,flight.y,flight.x);
	vec3 pos=VERTEX;
	vec2 offset=vec2(0.);
	radiance=glaze.x*COLOR.g;
	enamel=COLOR.r;
	phase=age;
	if (layer<.5) {
		// Project the caster's rotating engraving onto an inclined plane.
		float open=smoothstep(.0,.175,age);
		vec2 p=turn(pos.xy,glaze.y+age*(1.-2.*seed)*2.5);
		p*=force*(.25+.75*open+.18*age);
		pos=vec3(p.x,.08+p.y*.87,.61+p.y*.49);
		radiance*=smoothstep(.0,.086,age)*(1.-smoothstep(.13,.53,age));
	} else if (layer<1.5) {
		// Stretch to the actual recipient. The ray is anchored at both
		// ends, so jumping and mounted spells keep a continuous arc.
		float t=UV.x;
		float delay=t*flight.z+seed*.061;
		float passed=age-delay;
		float arc=sin(t*PI)*smoothstep(.19,1.6,flight.x);
		vec2 curl=turn(pos.xy,glaze.y+age*7.9+seed*3.1);
		vec3 dest=stop+vec3(0.,.86,0.);
		pos=dest*t+vec3(curl.x,.39+curl.y,0.)*arc*force;
		vec2 along=(MODELVIEW_MATRIX*vec4(dest,0.)).xy;
		vec2 side=vec2(-along.y,along.x)/max(.001,length(along));
		offset=side*(UV.y*force*(.036+.097*arc));
		phase=clamp(passed*2.7,0.,1.);
		radiance*=smoothstep(.0,.034,passed)*(1.-smoothstep(.035,.345,passed));
		radiance*=smoothstep(.21,.76,flight.x)*(.68+.32*arc);
	} else {
		float local=(age-flight.z)/max(.1,1.-flight.z);
		float stage=local-(layer<2.5 ? seed : seed*.26);
		float t=clamp(stage,0.,1.);
		float open=1.-pow(1.-smoothstep(0.,.66,t),2.);
		float life=smoothstep(.0,.07,stage)*(1.-smoothstep(.19,.89,stage));
		phase=t;
		if (layer<2.5) {
			// Growth starts at the keel. Ice locks quickly, fire rises
			// and folds, soft currents and buds unwind more slowly.
			float rise=smoothstep(.0,.34,max(.0,stage-.12*UV.x));
			float swing=family<1.5 ? .17 : .48;
			if (family>4.5 && family<5.5) {
				swing=1.48;
				pos.y+=t*t*(.46+.76*UV.x);
			}
			if (family>5.5) {
				swing=.08;
				pos.y+=.36*t;
			}
			if (family>8.5 && family<9.5) swing=1.08;
			if (family>1.5 && family<2.5) open=smoothstep(.0,.085,t);
			float spread=.14+.86*open+.13*t;
			pos.xz=turn(pos.xz,swing*(open-.76))*spread;
			pos.y=.54+(pos.y-.54)*(.15+.85*rise);
			pos*=force;
			radiance*=life*(.32+.68*rise);
		} else {
			// A second, slower population of beads hangs in the afterglow.
			float a=glaze.y+seed*TAU;
			float radius=force*(.118+.137*abs(sin(seed*74.)));
			pos.xz=turn(pos.xz,.73*t)*(.32+.68*open+.61*t);
			pos.y+=t*(1.79+.41*cos(a))-1.51*t*t;
			pos*=force;
			offset=turn(UV,a+t*.84)*radius*(1.-.49*t);
			radiance*=life*(.61+.39*cos(31.*t+a));
		}
		pos+=stop;
	}
	vec4 eye=MODELVIEW_MATRIX*vec4(pos,1.);
	eye.xy+=offset;
	radiance*=smoothstep(.5,1.72,-eye.z)*(1.-smoothstep(.85,1.,age));
	POSITION=PROJECTION_MATRIX*eye;
}

void fragment() {
	float layer=UV2.x;
	float t=phase;
	float w=abs(UV.y);
	float alpha;
	float flash=0.;
	vec3 dye=mix(pigment,gilt,enamel);
	if (layer<.5) {
		float etch=exp(-6.*w);
		flash=.42*etch;
		alpha=.62+.35*etch;
	} else if (layer<1.5) {
		float hair=exp(-15.*w);
		float wave=sin(33.*UV.x-12.*t+.79*sin(64.*UV.x));
		float thread=exp(-11.*abs(UV.y-.47*wave));
		flash=.78*hair+.21*thread;
		alpha=(.36*exp(-2.66*w*w)+.74*hair+.44*thread)*(1.-smoothstep(.74,1.,w));
	} else if (layer<2.5) {
		float spine=exp(-14.*w);
		float moon=smoothstep(.79,.99,w);
		float vein=sin(UV.x*41.-w*6.+t*4.);
		float highlight=exp(-74.*pow(abs(UV.x-2.37*t+.07),2.));
		flash=.42*spine+.25*moon+.58*highlight;
		dye=mix(dye,gilt,.28*UV.x+.22*moon);
		alpha=.17+.27*COLOR.b+.28*spine+.21*moon+.09*vein;
		if (glaze.w>1.5 && glaze.w<2.5) {
			alpha*=1.-smoothstep(.27,.72,t);
			flash+=.31;
		}
	} else {
		float d=length(UV);
		float pearl=exp(-51.*d*d);
		float glint=exp(-23.*min(abs(UV.x),w)-3.4*d);
		alpha=(.37*exp(-4.3*d*d)+pearl+.89*glint)*(1.-smoothstep(.66,.97,d));
		flash=pearl+.52*glint;
	}
	ALBEDO=mix(dye*1.41,vec3(1.44,1.71,1.75),clamp(flash,0.,1.));
	ALPHA=clamp(radiance*alpha,.0,.91);
}

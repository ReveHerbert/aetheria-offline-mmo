shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D pattern : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wool : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fossil : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fibers : repeat_enable, filter_linear_mipmap_anisotropic;
uniform int tack = 0;
varying vec3 rest;

void vertex() {
	rest = VERTEX;
	float kind = UV2.x;
	float t = UV2.y;
	float side = sign(rest.x);
	float inhale = sin(TIME*1.63+.27*sin(TIME*.71));
	if (kind>8.5 && kind<9.5) {
		float beat = mod(TIME+.013*side,7.61);
		float blink = smoothstep(5.41,5.54,beat)*(1.-smoothstep(5.59,5.9,beat));
		VERTEX.y += t*blink;
		VERTEX.x += .011*side*blink*(1.-UV.y);
		VERTEX.z += .007*blink*(1.-UV.y);
	} else if (kind>9.5 && kind<10.5) {
		float beat = mod(TIME+side*2.35,8.52);
		float f = smoothstep(.16,.42,abs(rest.x));
		float listen = smoothstep(1.71,1.94,beat)*(1.-smoothstep(1.96,2.83,beat));
		VERTEX.z += f*(.11*listen+.013*inhale);
		VERTEX.y += f*(.061*listen+.024*sin(TIME*.93+side));
		VERTEX.x -= f*side*.043*listen;
	} else if (kind>5.5 && kind<6.5) {
		// Irregular growth around the beam, fading away towards each tip.
		float knot = (.0041*sin(17.*rest.y+31.*rest.x)+.0023*cos(113.*rest.y+47.*rest.z));
		VERTEX += NORMAL*knot*(1.-UV.y);
	} else if (kind>6.5 && kind<7.5) {
		VERTEX.x += .0021*side*inhale;
	} else {
		// Only the tips of the tail, tresses and streamers may flex.
		float sway = (kind>11.5 || abs(kind-2.)<.5) ? t*t : .0;
		VERTEX.x += sway*(sin(TIME*1.72+rest.z*4.2)*.054+cos(TIME*.91+rest.y*6.7)*.043);
		VERTEX.y += sway*.042*sin(TIME*2.15+rest.z*3.1+rest.x);
		float chest = smoothstep(.37,.84,rest.z)*(1.-smoothstep(1.12,1.27,rest.z));
		chest *= smoothstep(.69,.94,rest.y)*(1.-smoothstep(1.24,1.78,rest.y));
		VERTEX.x += rest.x*.032*chest*inhale;
		VERTEX.z += .009*chest*inhale;
	}
}

float pencil(float d,float w) {
	float px = max(.0001,.62*fwidth(d));
	return (1.-smoothstep(max(.0,w-px),w+px,abs(d)))*min(1.,w/px);
}

vec3 sculpt(vec3 pt,vec3 n,float height) {
	vec3 dx = dFdx(pt);
	vec3 dy = dFdy(pt);
	vec3 a = cross(dy,n);
	vec3 b = cross(n,dx);
	vec3 slope = a*dFdx(height)+b*dFdy(height);
	float det = dot(dx,a);
	return normalize(n-slope*sign(det)/max(1e-8,max(abs(det),length(slope)*2.46)));
}

void fragment() {
	vec3 n = dot(NORMAL,VIEW)<.0 ? -NORMAL : NORMAL;
	float edge = 1.-clamp(dot(n,VIEW),.0,1.);
	float grazing = edge*edge;
	float kind = UV2.x;
	vec3 dye = pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
	vec2 p = vec2(abs(rest.x)+.56*rest.z,rest.y-.29*rest.z);
	vec2 grain_uv = p*vec2(4.3,.77);
	vec3 inlay = texture(pattern,p*2.1).rgb;
	if (OUTPUT_IS_SRGB) inlay = pow(inlay,vec3(2.2));
	float felt = texture(wool,grain_uv).g;
	float silk = texture(wool,grain_uv*vec2(2.4,1.7)+felt*.034).r;
	float tide = texture(fibers,p*vec2(3.21,1.37)).g;
	float salt = texture(fossil,p*1.7).r;
	float chip = texture(fossil,p*6.8).r;
	float texturing = clamp(.31+1.79*salt+.62*chip+.27*tide,.42,1.31);
	vec3 silver = vec3(.34,.418,.45);
	vec3 trim = tack==1 ? vec3(.373,.446,.483) : tack==2 ? vec3(.317,.223,.118) : vec3(.239,.227,.177);
	vec3 lamp = tack==1 ? vec3(.23,.466,.72) : tack==2 ? vec3(.113,.486,.327) : vec3(.171,.473,.492);
	vec3 winter = tack==1 ? vec3(.94,1.06,1.25) : tack==2 ? vec3(.58,.98,.85) : vec3(.86,.95,1.);
	vec3 base = dye;
	vec3 glow = vec3(.0);
	float rough = .63;
	float spec = .23;
	float metal = .0;
	float height = .00131*chip+.00052*salt;
	float life = .42+.5*sin(TIME*1.31+rest.y*4.3+.89*rest.x);
	if(kind<.5 || abs(kind-5.)<.5 || abs(kind-10.)<.5 || kind>11.5) {
		// Guard hairs stand above the tightly packed, dark undercoat.
		// The strongest highlights run along the grain of each lock.
		float hair = .5+.5*cos((p.x+.12*p.y+.008*felt+.012*tide)*479.);
		float guard = .5+.5*sin(51.*UV.x+2.7*UV.y+9.*silk+7.13*felt);
		float pile = clamp(.24+.63*felt+.57*silk+.23*hair+.21*guard,.34,1.31);
		base = dye*winter*pile*(.58+.42*texturing);
		if(kind>11.5) {
			float tips = smoothstep(.31,.96,UV.y+.16*(guard-.5));
			base *= .68+.21*guard+.46*tips;
			base += silver*.031*tips*guard;
			glow += base*.18*tips;
		} else {
			float dapples = smoothstep(.29,.467,salt+.43*chip+.062*felt);
			base += silver*.087*dapples*(.71+.29*tide);
		}
		rough = .79-.16*guard;
		height += .0008*hair+.0007*guard+.0011*felt;
		glow += base*.18+lamp*grazing*.032;
	} else if(abs(kind-1.)<.5) {
		base = mix(dye*.53,vec3(.024,.039,.049),.33)*texturing;
		rough = .4+.31*salt;
		height += .00041*sin(73.*UV.x+3.1*tide);
	} else if(abs(kind-2.)<.5) {
		float oxide = smoothstep(.18,.42,salt+chip*.41);
		base = mix(trim,vec3(.051,.092,.084),oxide*.61)*(.48+1.32*inlay.g+.27*chip);
		metal = .69;
		rough = .32+.31*oxide;
		height += .0023*inlay.g;
		glow = base*.093;
	} else if(abs(kind-3.)<.5) {
		base = mix(dye*.43,lamp,.17+.18*grazing)*texturing;
		metal = .36;
		rough = .29;
	} else if(abs(kind-4.)<.5) {
		float meniscus = smoothstep(.29,.84,UV.y);
		base = mix(vec3(.027,.073,.082),lamp*.66,meniscus);
		glow = lamp*(.18+.21*life+.24*meniscus+.29*grazing);
		rough = .17;
		spec = .51;
		height *= .05;
	} else if(abs(kind-6.)<.5) {
		// Moss and dark salt cling to the root. Exposed tips polish pale.
		float channel = .5+.5*cos(UV.x*TAU*13.+1.72*sin(UV.y*5.7)+6.1*salt);
		float crack = pencil(sin(53.*UV.y+2.6*salt+1.4*channel),.103);
		float age = smoothstep(2.19,3.37,rest.y+.28*tide+.19*chip);
		vec3 ivory = vec3(.324,.351,.322);
		base = mix(vec3(.042,.063,.071),ivory,age*.78+.16*UV.y);
		base *= (.63+.28*channel-.23*crack)*texturing;
		base += silver*.177*smoothstep(.33,.51,chip+.39*salt);
		rough = .64+.14*chip;
		height += .0013*channel-.0019*crack;
		glow = base*.21+lamp*.043*age*age;
	} else if(abs(kind-7.)<.5 || kind>10.5) {
		float pores = texture(fossil,p*23.4).g;
		base = kind>10.5 ? vec3(.001,.002,.003) : dye*(.43+.64*pores);
		spec = kind>10.5 ? .13 : .38;
		rough = kind>10.5 ? .56 : .42+.21*pores;
		height = .00133*pores;
	} else if(abs(kind-8.)<.5) {
		// The hart's broad, horizontal pupil sits beneath reflected sky.
		vec2 q = UV*vec2(1.44,.75)-vec2(.127+.034*sin(TIME*.78),-.019);
		float r = length(q);
		float angle = atan(q.y,q.x+.00001);
		float eddy = sin(angle*11.+7.*r)+.77*sin(19.*angle-14.*r);
		float field = angle+.049*eddy+.047*sin(12.*r+2.41*sin(angle*5.));
		float iris = 1.-smoothstep(.548,.737,r+.028*eddy);
		float pupil = 1.-smoothstep(.353,.391,length(q*vec2(.841,2.14)));
		float branch = .49+.22*cos(24.*field+.74*eddy)+.19*cos(52.*field-4.*r);
		float ring = pencil(r-.542+.034*eddy,.019);
		vec3 stream = mix(vec3(.031,.073,.096),lamp,.21+.67*branch);
		stream = (stream+vec3(.179,.119,.052)*ring)*(.22+.83*smoothstep(-.43,.44,-q.y));
		base = mix(vec3(.003,.007,.012),stream,iris*(1.-pupil));
		float reflection = 1.-smoothstep(.016,.109,length(q-vec2(.19,.168)));
		float haze = exp(-7.3*length(q+vec2(.41,-.19)));
		glow = .61*base+vec3(.723,.859,.867)*reflection+.21*silver*haze;
		rough = .129;
		spec = .57;
		height = .0;
	} else {
		base = dye*(.31+.54*texturing+.26*felt);
		float rim = 1.-smoothstep(.0,.13,UV.y);
		rough = .63-.44*rim;
		spec = .18+.22*rim;
		glow = silver*.027*rim;
	}
	NORMAL = sculpt(VERTEX,n,height);
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(base,vec3(.0001)),vec3(.4545)) : base;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = glow;
}

shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Salt cracks follow the bedded rock. Work in a local cotangent frame
// because each hand-built surface carries finish IDs in its UV channel.
uniform sampler2D marl : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fossil : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

vec3 hewn(vec3 pos, vec3 n, vec2 uv, vec2 slope) {
	vec3 horiz = dFdx(pos);
	vec3 vert = dFdy(pos);
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	vec3 across = cross(vert,n);
	vec3 down = cross(n,horiz);
	vec3 t = across*dx.x+down*dy.x;
	vec3 b = across*dx.y+down*dy.y;
	float inv = inversesqrt(max(1.0e-13,max(dot(t,t),dot(b,b))));
	return normalize(n+inv*(t*slope.x-b*slope.y));
}
float cutline(float d,float w,float aa) {
	return (1.-smoothstep(max(.0,w-aa),w+aa,abs(d)))*min(1.,w/aa);
}

uniform sampler2D slate : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D frieze : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D carving : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool crossing = false;
varying vec3 rest;
varying vec3 upright;
void vertex() {
	rest = VERTEX;
	upright = NORMAL;
}

void fragment() {
	vec3 n = dot(NORMAL,VIEW)<0. ? -NORMAL : NORMAL;
	float rim = 1.-clamp(dot(n,VIEW),0.,1.);
	bool bridge = crossing;
	bool terrace = !bridge && UV2.x>.5;
	bool floor_stone = terrace || (bridge && UV.x<.5);
	vec2 plane = rest.xz;
	vec2 vertical = vec2(rest.x*.81+.56*rest.z,-rest.y);
	vec2 p = abs(upright.y)>.62 ? plane : vertical;
	float aa = max(.001,.54*max(length(dFdx(p)),length(dFdy(p))));
	float sweep = texture(slate,p*.121+.118).g;
	// At the quay the stones were cut along the current. Here the grain
	// runs diagonally inland and crosses the older tide measurements.
	vec2 uv = vec2(.177*p.x+.068*p.y,.177*p.y-.068*p.x);
	uv += vec2(.084,.043)*(sweep-.48);
	float bed = texture(marl,uv).g;
	float vein = texture(fossil,.69*uv-.23).r;
	float grit = texture(fossil,2.63*uv).b;
	float crack = 1.-smoothstep(.127,.219,bed);
	float crust = smoothstep(.29,.51,vein+.3*(grit-.213));
	float flank = smoothstep(.29,.454,bed+.33*(grit-.213));
	float scatter = clamp(.58+1.41*vein+1.13*(grit-.18),.38,1.52);
	vec2 perturb = texture(relief,uv).rg*2.-1.;
	float tide = .5+.5*cos(rim*8.6+7.13*sweep+3.18*vein);
	vec3 nacre = mix(vec3(.091,.17,.169),vec3(.169,.171,.19),tide);
	vec3 verdigris = vec3(.064,.137,.116);
	vec3 shell = vec3(.63,.39,.11);
	vec3 grain = COLOR.rgb;
	vec3 pigment = grain;
	vec3 glow = vec3(.0);
	float rough = .60;
	float metal = .13;
	float bump = .61;
	float x = rest.x;
	float axis = 3.+1.22*sin(PI*clamp((x-14.4)/15.,0.,1.));
	float edge = abs(rest.z-axis);
	float radius = length(plane);
	float theta = atan(plane.y,plane.x+.00001);
	float wave = sin(1.19*x+.23*sin(1.98*x));
	// The same carved dragon once flanked the library doors. Its worn
	// undercut relief survives in two strips of the causeway and one
	// narrow annulus. Use the actual radius for continuous curvature.
	vec2 scroll = bridge ? vec2((x-15.31)*.237,(edge-1.42)*1.322)
		: vec2(theta*(14./TAU),(radius-5.31)*1.128);
	float plate = texture(frieze,scroll).g;
	vec2 depth = texture(carving,scroll).rg*2.-1.;
	vec3 chiseled = hewn(VERTEX,n,scroll,depth*.69);
	float salt = clamp(.62+.31*sweep+.46*vein-.28*crack,.25,1.34);
	if (floor_stone) {
		float wash = smoothstep(.38,.63,sweep+.21*(vein-.24));
		float gloss = smoothstep(.28,.61,sweep-.37*crack+.18*grit);
		float shine = .034*flank+.057*crust;
		float ash = clamp(.31+.91*scatter-.21*wash,.5,1.53);
		vec3 rock = vec3(.65,.65,.59)*bed*bed*ash;
		pigment = rock*(.64+.47*wash)+.1*grain;
		pigment += vec3(.55,.74,.72)*shine;
		pigment *= 1.-.53*crack;
		float inlay = .0;
		float rim_dark = .0;
		float rust = .0;
		float inset = smoothstep(.01,.08,scroll.y)*(1.-smoothstep(.9,.985,scroll.y));
		if (bridge) {
			float threshold = cutline(x-13.98,.034,aa)+cutline(length(plane-vec2(47.,3.))-17.52,.045,aa);
			float run = edge-1.266-.074*wave;
			inlay = cutline(run,.023,aa)+cutline(run+.11-.068*wave,.012,aa);
			inlay += cutline(edge-2.27,.031,aa)+threshold;
			rim_dark = cutline(edge-1.40,.035,aa)+cutline(edge-2.21,.04,aa);
			inset *= smoothstep(15.,16.23,x)*(1.-smoothstep(27.29,28.96,x));
			rust = smoothstep(1.4,2.63,edge);
		} else {
			float mark = cutline(abs(radius-1.917)-.067,.014,aa);
			float seat = min(length(plane-vec2(-10.6,-9.05)),length(plane-vec2(10.8,-9.2)));
			float shade = 1.-smoothstep(.056,1.47,seat);
			pigment *= 1.-.66*shade;
			gloss *= 1.-.77*shade;
			float k = theta*7.+.23*sin(radius*3.);
			float tooth = abs(fract(4.*k/TAU+.5)-.5);
			float leaf = cutline(radius-2.03-.158*cos(k*2.),.022,aa);
			float hours = cutline(tooth,.048,aa*.9)*cutline(radius-2.22,.13,aa);
			inlay = mark+leaf+hours+cutline(abs(radius-5.75)-.533,.025,aa);
			inlay += cutline(radius-7.99+.11*sin(k*2.),.034,aa);
			rim_dark = cutline(abs(radius-5.75)-.45,.036,aa);
			inlay += cutline(abs(radius-16.67)-.10,.033,aa);
			inlay += cutline(radius-17.52+.13*sin(k*2.),.044,aa);
			rust = smoothstep(14.9,18.75,radius);
		}
		float chipped = clamp(.16+2.1*bed+.61*grit-.38*crack,.09,.96);
		vec3 cameo = vec3(.55,.65,.68)*(.018+.65*plate*plate)*salt;
		cameo = mix(cameo,verdigris,smoothstep(.53,.69,sweep)*.26);
		pigment = mix(pigment,cameo,inset*chipped);
		pigment *= 1.-.64*rim_dark;
		pigment = mix(pigment,mix(shell,verdigris,wash),.86*min(1.,inlay)*chipped);
		pigment += nacre*crust*rust*.65;
		// Seven shell fans, each enclosed by two scalloped gilt wires.
		// Both radial and circumferential distances are in floor metres.
		if (!bridge) {
			float u=abs(fract(theta*7./TAU+.25)-.5)*TAU/7.;
			float x0=radius*sin(u);
			float y0=radius*cos(u)-2.36;
			float a=atan(x0,max(.001,y0));
			float d=length(vec2(x0,y0));
			float boundary=d-2.46+.33*a-.087*cos(a*17.);
			float blade=x0-.452*y0-.51*sin(y0*1.17);
			float field=smoothstep(.03,.11,y0)*(1.-smoothstep(-.012,.025,boundary));
			float panel=field*(1.-smoothstep(.01,.05,blade));
			float rib=cutline(sin(a*8.5)*d*.117,.016,aa)*panel;
			float rim=cutline(blade,.042,aa)*field+cutline(boundary,.043,aa)*(1.-smoothstep(-.04,.04,blade));
			float coils=0.;
			for(int i=0;i<2;i++){
				vec2 q=vec2(x0-.992,y0-1.722);
				float curl=atan(q.y,q.x+.0001)/TAU+.5;
				float line=abs(length(q)-(.065+.186*curl+float(i)*.186));
				coils+=cutline(line,.036,aa)*smoothstep(.01,.16,curl)*(1.-smoothstep(.9,1.,curl));
			}
			float braid=cutline(radius-7.48-.24*sin(theta*28.),.024,aa)+cutline(radius-7.48+.24*sin(theta*28.),.02,aa);
			float foil=min(1.,.72*rib+.91*rim+coils*.74+inlay*.71+.84*braid)*(.18+.82*chipped);
			pigment*=1.-.33*panel;
			pigment=mix(pigment,vec3(.48,.318,.138),foil*.61);
			glow+=vec3(.082,.045,.013)*foil;
		}
		metal = .086+.34*min(1.,inlay)+.19*inset;
		rough = .70-.33*gloss+.07*crack+.08*(grit-.213);
		bump = .92-.41*gloss;
		n = mix(n,chiseled,inset*.64);
	} else {
		float polish = bridge ? (UV.x>1.5 ? .81 : .27) : UV.x;
		float light = bridge ? .0 : UV.y;
		float drip = texture(fossil,p*vec2(.81,.125)).b;
		float mortar = 1.-smoothstep(.008,.028,abs(fract(rest.y*1.94+.1*vein)-.047));
		float scab = smoothstep(.26,.42,vein+.38*drip-.052);
		float wet = (1.-smoothstep(-.4,.84,rest.y))*smoothstep(.11,.35,drip);
		pigment = grain*(.18+.79*bed+.22*grit)*scatter;
		pigment = mix(pigment,nacre,.13*polish+.16*rim*rim);
		pigment *= 1.-.49*crack;
		pigment *= 1.-.34*mortar;
		pigment += crust*vec3(.067,.098,.104)+.34*scab*verdigris;
		pigment *= 1.-.29*wet;
		glow = grain*(light*(.32+.17*sweep));
		rough = clamp(.81-.26*polish-.21*wet+.08*crack,.27,.87);
		metal = .07+.32*polish;
		bump = .77-.27*polish;
		if (bridge && UV.x>2.5) {
			if (UV.x<3.5) {
				pigment *= .62;
				glow = vec3(.009,.058,.044)*salt;
			} else if (UV.x<4.5) {
				float pulse = 1.-smoothstep(.0,.54,abs(UV.y-.37));
				glow = vec3(.035,.087,.086)+vec3(.22,.27,.209)*pulse;
				bump = .19;
			} else {
				pigment *= .13;
				rough = .89;
			}
		}
	}
	if(!floor_stone) {
		float v=dot(pigment,vec3(.24,.66,.1));
		pigment=mix(pigment,v*vec3(1.09,.97,.72),.68);
	}
	NORMAL = hewn(VERTEX,normalize(n),uv,perturb*bump);
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(pigment,vec3(.0001)),vec3(.4545)) : pigment;
	EMISSION = glow;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = .27;
}

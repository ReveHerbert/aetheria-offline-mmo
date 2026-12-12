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
uniform sampler2D shell : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 rest;

void vertex() {
	rest = VERTEX;
}

float stroke(float d,float half_width) {
	float px = max(.0001,fwidth(d)*.62);
	return cutline(d,half_width,px);
}

void fragment() {
	vec3 n = dot(NORMAL,VIEW)<0. ? -NORMAL : NORMAL;
	float edge = 1.-clamp(dot(n,VIEW),0.,1.);
	float fresnel = edge*edge;
	float material_type = UV2.x;
	float seed = UV2.y;
	vec2 p = vec2(dot(rest,vec3(.39,.051,.23)),-rest.y*.297+rest.z*.018);
	float grain = texture(slate,p*.72).g;
	float film = texture(shell,p*.60+vec2(.13,.21)).r;
	float scratch = texture(fossil,p*1.17).g;
	vec2 uv = p*.59+vec2(.062,.023)*(grain-.45);
	float bed = texture(marl,uv).g;
	vec2 perturb = texture(relief,uv).rg*2.-1.;
	float glint = smoothstep(.301,.44,bed+.56*(scratch-.22));
	float crack = 1.-smoothstep(.107,.236,bed);
	float drip = texture(fossil,p*vec2(2.51,.52)).g;
	float algae = smoothstep(.17,.37,drip+.46*(grain-.5))*(1.-smoothstep(-.83,1.63,rest.y));
	float salt = smoothstep(.32,.44,bed+.41*(scratch-.23)+.37*(drip-.21));
	float patina = clamp(.36+1.47*bed+.84*scratch+.54*(drip-.23),.31,1.48);
	float ripples = .5+.5*cos(film*6.+fresnel*11.+rest.y*.74);
	vec3 iridescence = mix(vec3(.086,.193,.18),vec3(.205,.234,.28),ripples);
	vec3 base = COLOR.rgb;
	vec3 light = vec3(.0);
	float metal = .14;
	float rough = .59;
	float weight = .62;
	if (material_type<1.5) {
		float pearl = step(.5,material_type);
		float y = rest.y*1.95+.21*(scratch-.24);
		float across = p.x*1.97+.39*floor(y)+.14*bed;
		float yjoint = abs(fract(y)-.5);
		float xjoint = abs(fract(across)-.5);
		float joints = 1.-smoothstep(.008,.04,min(yjoint,xjoint));
		float bevel = 1.-smoothstep(.01,.05,min(abs(yjoint-.052),abs(xjoint-.05)));
		base *= mix(.64,.41,pearl)*patina;
		base += vec3(.4,.51,.58)*bed*bed*(.69-.36*pearl);
		base = mix(base,vec3(.027,.059,.044),algae*.61);
		base *= 1.-.52*crack;
		base *= 1.-joints*(.49-.32*pearl);
		base += iridescence*(.14*fresnel+.13*bevel+.26*glint+.16*salt);
		base *= .79+.21*smoothstep(-.75,1.4,rest.y);
		rough = .70-.18*pearl-.19*algae+.09*crack;
		metal = .08+.24*pearl;
		weight = .94-.39*pearl;
		light = vec3(.012,.017,.019)*salt+iridescence*(.046*fresnel+.017*pearl);
	} else if (material_type<2.5) {
		// Silver leading, staggered narrow lights and a second bank of
		// panes. Only a few rooms are occupied this late in the evening.
		float x = abs(UV.x);
		float y = UV.y;
		float fork = max(.0,y-.49);
		float spine = stroke(x-1.6*fork*fork,.037);
		float scallop = stroke(abs(x-.48)+2.4*max(.0,y-.65)-.43,.047);
		float rim = stroke(x-.92,.071);
		float bar = stroke(y-.29,.016)+stroke(y-.527,.009)+stroke(y-.68,.013);
		float lancet = stroke(abs(x-.47)+1.51*max(.0,y-.66)-.213,.029);
		float lead = clamp(max(max(spine,scallop),rim)+.89*bar+.76*lancet,.0,1.);
		float wave = sin(TIME*.34+seed*17.+y*4.4);
		float current = 1.-smoothstep(.0,.13,abs(y-.26-.054*wave-.033*cos(6.*x+seed)));
		float pulse = pow(.5+.5*sin(TIME*.48+seed*9.),4.);
		float room = smoothstep(.27,.59,fract(seed*2.39+.32));
		float shade = .39+.43*grain+.093*wave+.15*film;
		float candle = smoothstep(.74,.87,fract(seed*3.91+.24));
		float scene = smoothstep(.23,.41,scratch+.14*grain);
		float shelves = .09+.29*scene+.51*room+.14*y+.17*step(.48,y);
		vec3 hue = mix(vec3(.131,.283,.302),COLOR.rgb*.64,.48);
		hue = mix(hue,vec3(.69,.606,.361),candle);
		base = mix(hue*.18,vec3(.023,.037,.043),lead);
		light = hue*(.043+.52*shelves*shade+.16*pulse+.107*current)*(1.-.97*lead);
		rough = .39;
		weight = .041;
	} else {
		float beat = .5+.5*sin(seed*14.-TIME*.83);
		base *= .39;
		light = COLOR.rgb*(.25+.49*beat*beat*beat+.23*fresnel);
		rough = .34;
		weight = .09;
	}
	if (material_type<1.5) {
		float chalk=dot(base,vec3(.26,.64,.10));
		base=mix(base,chalk*mix(vec3(.73,.81,.75),vec3(1.27,1.08,.74),step(.5,material_type)),.81);
		light*=vec3(1.25,.84,.42);
	} else {
		light=mix(light,vec3(1.62,.92,.35)*dot(light,vec3(.26,.64,.10)),.74);
	}
	NORMAL = hewn(VERTEX,n,uv,perturb*weight);
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(base,vec3(0.)),vec3(.4545)) : base;
	EMISSION = light;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = .28;
}

shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Geometry is in chest space or in the local space of each fin. The
// standing wave arrives later at the free edge than at the cartilage.
instance uniform vec4 flow = vec4(.0);
uniform sampler2D tissue : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dermis : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fossil : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wrinkles : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 rest;
varying vec3 direction;

void vertex() {
	rest = VERTEX;
	direction = NORMAL;
	float kind = UV2.x;
	float t = UV2.y;
	float inhaling = sin(TIME*1.72);
	if (kind>7.5 && kind<9.5) {
		// The whip bends smoothly through its curl when the mount banks.
		float wave = sin(TIME*1.73 - t*6.79);
		VERTEX.x += t*t*(.24*wave+.34*flow.z-.13*flow.y);
		VERTEX.y += t*t*(.11*cos(TIME*1.59-t*4.1)-.12*flow.y);
		VERTEX.z -= t*t*.32*flow.y;
	} else if (kind>9.5) {
		// The embroidered edge and clasp at v=0 remain on the wrist.
		float chord = kind>11.5 ? 1. : UV.y;
		float u = abs(rest.x)*.465;
		float bend = cos(flow.x-2.37*u-.88*chord);
		float lift = (.067+.088*flow.y)*bend;
		float curl = .046*sin(TIME*2.7+u*4.38-3.1*chord);
		VERTEX.y += t*(lift+curl+flow.z*sign(rest.x)*.039);
		VERTEX.z -= t*(.044*flow.y+.027*bend);
	} else if (abs(kind-4.)<.5) {
		VERTEX.x += .033*sign(rest.x)*t*t*sin(TIME*1.72-.88*t);
		VERTEX.y += t*t*(.033*inhaling-.037*flow.y);
	} else if (abs(kind-5.)<.5) {
		VERTEX.y -= .012*sin(TIME*1.72-1.6*t);
	} else if (kind<3.5) {
		// Leave the back, eye socket and saddle still.
		float throat = smoothstep(.59,.87,rest.z)*(1.-smoothstep(.97,1.08,rest.y));
		VERTEX.y -= .020*throat*inhaling;
	}
}

float pencil(float d,float w,float aa) {
	float px = max(.0001,.62*aa);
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
	float rim = 1.-clamp(dot(n,VIEW),.0,1.);
	float grazing = rim*rim;
	float kind = UV2.x;
	vec3 natural = pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
	vec2 coord = vec2(abs(rest.x)+.21*rest.y,rest.z+.51*rest.y);
	float tide = texture(tissue,coord*.79).g;
	float salt = texture(fossil,coord*1.37).r;
	float pitting = texture(fossil,coord*4.76).r;
	vec2 pore = texture(wrinkles,coord*1.63).rg-.5;
	vec3 shell = texture(dermis,coord*vec2(1.11,-1.23)+pore*.058).rgb;
	if (OUTPUT_IS_SRGB) shell=pow(shell,vec3(2.2));
	float wear = clamp(.24+1.26*salt+.81*pitting+1.47*shell.g,.26,1.44);
	vec3 sea = vec3(.069,.292,.307);
	vec3 silver = vec3(.39,.499,.52);
	vec3 lamp = vec3(.168,.579,.618);
	if (flow.w>.5) {
		sea=flow.w>1.5 ? vec3(.09,.24,.174) : vec3(.139,.20,.37);
		lamp=flow.w>1.5 ? vec3(.17,.57,.45) : vec3(.29,.50,.77);
	}
	float life = .53+.31*sin(.91*TIME-rest.z*3.1+2.*tide)+.16*cos(TIME*1.27+rest.x*4.);
	float nacre = .49+.48*sin(6.14*rim+3.27*tide+1.73*salt+rest.z);
	vec3 opal = mix(sea,silver,nacre);
	float height = .002*salt+.00132*pore.x+.0015*shell.g;
	vec3 pigment = natural*wear;
	vec3 light = vec3(.0);
	vec3 scatter = vec3(.0);
	float wet = .18;
	if (kind<1.5) {
		float milk = smoothstep(.29,.77,-direction.y);
		float patch = smoothstep(.24,.43,salt+.49*shell.g+.108*tide);
		float barb = .5+.5*cos(coord.y*173.+pitting*8.);
		pigment += shell*vec3(.37,.35,.29)+opal*patch*.037;
		pigment += vec3(.072,.086,.07)*milk;
		height += .0004*barb+.0034*shell.g;
		light = lamp*(.048*milk+.026*patch+.034*grazing);
	} else if (kind<2.5) {
		pigment = vec3(.002,.005,.009)*wear;
		height *= .16;
		wet = .45;
	} else if (kind<5.5) {
		float furrow = .5+.5*cos(UV.y*63.+tide*4.+salt*3.);
		pigment = mix(pigment,shell*.61,.41);
		pigment += (.015*furrow+.024*tide)*opal;
		height += .00036*furrow;
		wet = .32;
		light = opal*(.029+.062*life*grazing);
		if (abs(kind-4.)<.5) {
			float ridge = pencil(UV.y-.82,.016,fwidth(UV.y));
			light += lamp*.133*ridge*(.28+life);
		}
	} else if (kind<6.5) {
		// A gold limbus, blue-green iris and horizontal pupil beneath a
		// convex wet lens. The reflected window is small and off-centre.
		vec2 q = UV-vec2(.061*sin(TIME*.37),.034*cos(TIME*.29));
		float r = length(q*vec2(1.,.71));
		float pupil = 1.-smoothstep(.276,.313,length(q*vec2(.77,1.63)));
		float rim_low = .44+.56*smoothstep(-.19,.47,-q.y);
		float theta = atan(q.y,q.x+.0001);
		float caustic = .27*cos(8.*theta+11.*r)+.23*cos(17.*theta-7.*r)+.36*(salt-.29);
		float hazy = r+.046*caustic;
		float iris = 1.-smoothstep(.51,.68,hazy);
		float ring = pencil(hazy-.537,.035,fwidth(r));
		float inner = pencil(hazy-.33,.026,fwidth(r));
		float streak = .61+.22*cos(theta*23.+6.*caustic)+.17*cos(theta*43.-r*5.+caustic*3.);
		vec3 hue = mix(vec3(.059,.253,.367),vec3(.146,.382,.387),smoothstep(.26,.55,r));
		pigment = mix(vec3(.003,.011,.018),hue*streak*rim_low,iris*(1.-pupil));
		pigment += vec3(.103,.087,.063)*rim_low*(ring+.72*inner*(1.-pupil));
		float catchlight = 1.-smoothstep(.028,.117,length(q-vec2(.251,.276)));
		// A translucent membrane crosses the eye in the direction of
		// travel. Its waterline catches the sky briefly on the return.
		float time = mod(TIME+.064*sign(rest.x),8.83);
		float sweep = smoothstep(4.51,4.87,time)*(1.-smoothstep(4.97,5.51,time));
		float fold = q.x+1.23-2.44*sweep+.213*q.y*q.y;
		float film = 1.-smoothstep(-.07,.03,fold);
		pigment = mix(pigment,sea*(.139+.211*wear),.89*film);
		light = pigment*.41+vec3(.43,.64,.69)*catchlight*(1.-.53*film);
		light += silver*.23*pencil(fold,.024,fwidth(fold));
		height *= .012;
		wet = .985;
	} else if (kind<7.5) {
		pigment = mix(pigment,shell*.73,.27)+opal*grazing*.032;
		wet = .63;
	} else if (kind<8.5) {
		pigment = natural*.29;
		light = lamp*(.046+.31*life*life);
		wet = .52;
	} else if (kind<9.5) {
		pigment += shell*.35+opal*.071*UV2.y;
		light = lamp*(.07*life+.017)*UV2.y;
	} else if (kind<10.5) {
		// Fine radial cartilages. A band of off-white markings branches
		// toward the fin tips and gradually disappears into the underside.
		float u = UV.x;
		float v = UV.y;
		float dorsal = smoothstep(-.31,.14,direction.y);
		float axis = u+.119*v*(1.-u)+.018*sin(v*4.3+2.17*u);
		float field = axis*18.+.048*(salt-.26);
		float rays = pencil(fract(field+.5)-.5,.027,fwidth(field));
		float twig = pencil(fract(field*3.+.24*sin(v*4.7))-.5,.042,fwidth(field)*3.);
		float blade = smoothstep(.034,.12,v)*(1.-smoothstep(.83,.97,v));
		float lip = 1.-smoothstep(.0,.087,min(v,1.-v));
		float thread = blade*(.67*rays+.24*twig)*(1.-smoothstep(.76,.97,u));
		float horizon = v-.242-.118*cos(u*6.8)-.061*sin(u*15.)+.16*(tide-.5)+.047*(pitting-.23);
		float bloom = smoothstep(.12,.31,u)*(1.-smoothstep(.59,.86,u));
		float stripe = 1.-smoothstep(.017,.068+.087*bloom,abs(horizon));
		float moon = smoothstep(.18,.267,u)*(1.-smoothstep(.26,.64,v));
		float field_light = clamp(.44+1.46*salt-.31*tide,.22,1.);
		float color = stripe*(.33+.67*moon)*field_light;
		vec2 spot_coord = vec2((u+.014*sin(13.*v))*36.,(horizon+.09)*12.);
		spot_coord.x+=.39*floor(spot_coord.y);
		vec2 center = fract(spot_coord)-.5;
		float island = 1.-smoothstep(.081,.191,length(center)+.12*sin(5.*u+8.*v));
		float spots = island*smoothstep(.204,.29,salt+.12*tide)*smoothstep(.33,.51,v)*blade;
		vec3 blue = mix(vec3(.011,.026,.046),sea*.44,.19+.57*tide);
		vec3 clouds = natural*(.57+.56*wear)+shell*.16;
		pigment = mix(clouds,blue,.36);
		pigment += (color*.31+spots*.34)*mix(silver,opal,.44)*dorsal;
		pigment += opal*(.16*lip+.12*thread);
		pigment *= .81+.17*wear;
		scatter = lamp*blade*(.029+.15*v)*(.58+.42*wear);
		light = lamp*(.028*life+.057*color+.081*lip+.32*spots+.11*thread)*(.38+.45*life);
		height += .0042*thread+.0015*color;
		wet = .13+.17*lip;
	} else {
		pigment += shell*.38+opal*.043;
		light = sea*(.023+.071*grazing);
	}
	pigment += opal*grazing*.069;
	NORMAL = sculpt(VERTEX,n,height);
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(pigment,vec3(.0001)),vec3(.4545)) : pigment;
	ROUGHNESS = clamp(.64+.17*salt-.53*wet,.105,.76);
	METALLIC = .043;
	SPECULAR = .24+.34*wet;
	EMISSION = light+.062*pigment;
	BACKLIGHT = scatter;
}

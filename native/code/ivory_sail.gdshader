shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_prepass_alpha;

uniform sampler2D tissue : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool moon_silk = false;
uniform int livery = 0;
uniform int legend = 0;
#include "res://code/spectral_motion.gdshaderinc"
varying vec3 rest_point;

void vertex() {
	rest_point = VERTEX;
	// The spar seams and the root share vertices with the rigid silhouette.
	if(legend==0)VERTEX=current(VERTEX,TIME);
	if(limb>.5 && limb<1.5) caudal(VERTEX,NORMAL,2.32,4.12,.86);
	float flex = sin(UV.x*PI)*UV.y;
	if (UV.x>3.5) {
		float wave=UV.y;
		float phase=UV.x*1.306+TIME*1.86;
		VERTEX.x+=wave*(.164*sin(phase-wave*8.34)+.081*sin(TIME*3.4-wave*17.));
		VERTEX.y+=wave*(.18*cos(phase-5.73*wave)-.06*wave);
		VERTEX.z-=wave*wave*(.32+1.52*surge.x);
	} else if (UV.x>1.5) {
		VERTEX.y+=UV.y*UV.y*.106*sin(2.1*TIME-6.9*UV.y+VERTEX.x);
		VERTEX.x+=UV.y*UV.y*.09*cos(2.6*TIME-4.*UV.y-3.*VERTEX.y);
	}
	VERTEX.y += flex * (.028*sin(TIME*2.7 - 5.7*UV.y + VERTEX.x*3.1));
}

// Thin structure is integrated over the pixel, including the narrow
// wedges next to the wrist. The phase stays continuous across each fork.
float strand(float distance_to_line, float width, float footprint) {
	float blur = max(.0004,.5*footprint);
	return (1.-smoothstep(max(0.,width-blur),width+blur,abs(distance_to_line)))
		* min(1.,width/blur);
}

vec3 ribs(vec2 chart, vec3 point) {
	float reach = chart.y;
	float shift = 2.4*point.y + 1.2*point.z + .76*abs(point.x);
	float stem = chart.x-.48 - reach*(.064*sin(4.3*reach+shift)+.014*sin(13.*reach+shift));
	float lateral = abs(stem);
	float web = 5.2*(reach - lateral*(.43+.58*lateral) + .018*sin(19.*lateral+shift)+.09*stem);
	float sector = fract(web+.5)-.5;
	float fork = web - .87*(lateral-.146) - .29*(reach-.42);
	float split = fract(fork+.5)-.5;
	float frame = strand(stem,mix(.021,.005,reach),fwidth(stem));
	float vein = strand(sector,.028,fwidth(web));
	float twig = strand(split,.015,fwidth(fork))*smoothstep(.15,.26,lateral);
	float ends = smoothstep(.08,.30,reach)*(1.-smoothstep(.79,.943,reach));
	float filaments = max(vein,.68*twig)*(1.-smoothstep(.36,.51,lateral));
	float fiber = chart.x*17.+1.14*stem+.32*sin(4.7*reach+shift)+.12*sin(shift*3.);
	float silk = strand(fract(fiber+.5)-.5,.072,fwidth(fiber));
	float support = (1.-smoothstep(.10,.51,fwidth(web))) * (1.-smoothstep(.043,.29,fwidth(stem)));
	return vec3(frame*ends,filaments*ends*support,silk*ends*(1.-smoothstep(.23,.64,fwidth(fiber))));
}

void fragment() {
	float reach = UV.y;
	float across = max(0.,sin(PI * UV.x));
	vec2 p = vec2(UV.x*(.47+.53*reach),reach);
	vec2 offset = vec2(abs(rest_point.x),rest_point.z)*.17;
	vec3 skin = texture(tissue,p+offset).rgb;
	if (OUTPUT_IS_SRGB) skin=pow(skin,vec3(2.2));
	float veins = smoothstep(.045,.27,skin.r);
	vec3 bone = ribs(UV,rest_point);
	float ray = .79*bone.x + .46*bone.y + .20*bone.z;
	float rim = smoothstep(.87,1.,reach);
	float lace = strand(reach-.928,.009,fwidth(reach))+.5*strand(reach-.96,.004,fwidth(reach));
	float iridescence = 1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.);
	float angle = .5+.5*cos(iridescence*6.8 + reach*3.2 + 1.6*veins);
	vec3 film = mix(vec3(.24,.57,.79),vec3(.23,.68,.53),angle);
	vec3 base = mix(vec3(.007,.026,.057),vec3(.074,.262,.315),smoothstep(.03,.94,reach));
	if (moon_silk) {
		base = mix(vec3(.006,.013,.024),vec3(.042,.088,.126),smoothstep(.04,.96,reach));
		film = mix(vec3(.117,.373,.814),vec3(.29,.669,.773),angle);
	}
	if(legend==12)film=mix(vec3(.076,.326,.383),vec3(.244,.592,.46),angle);
	if(legend==13)film=mix(vec3(.158,.129,.222),vec3(.485,.425,.398),angle);
	if(legend==14)film=mix(vec3(.148,.302,.52),vec3(.548,.715,.781),angle);
	if(legend==16)film=mix(vec3(.159,.102,.259),vec3(.375,.273,.49),angle);
	if(legend!=0)base=mix(base,film,.042+.076*reach);
	if (livery==1)film=vec3(.54,.65,.82);
	if (livery==2)film=vec3(.071,.49,.43);
	base = mix(base,film,.08*iridescence*(.1+.9*reach)+.095*rim);
	vec3 tissue_color = base*(.42+.63*veins)+film*(.061*ray+.019*lace);
	ALBEDO = OUTPUT_IS_SRGB ? pow(tissue_color,vec3(1./2.2)) : tissue_color;
	ROUGHNESS = .55-.16*ray-.12*lace;
	SPECULAR = .30+.12*bone.x;
	BACKLIGHT = base*(.43+.35*veins)+film*.21*ray;
	EMISSION = base*(.072+.20*rim)+film*(.084*ray+.052*lace);
	float ice=texture(tissue,p*vec2(1.43,.57)+vec2(.018*TIME,-.051*TIME)+offset).g;
	float salt=smoothstep(.02,.31,ice);
	EMISSION+=film*(.012+.084*salt)*(.29+reach);
	ALPHA = clamp(.89-across*(.22+.36*reach)*(.80+.27*veins)+.04*lace+.12*ray-.17*rim,.26,.96);
	if(legend!=0){
		// The dark span remains visible against a bright sky from below.
		// The last quarter thins wherever a ray forks into the trailing hem.
		float margin=smoothstep(.57,1.,reach)*across;
		float tendon=pow(1.-across,3.);
		float thickness=.23+.62*veins+.15*salt;
		float opacity=(legend==13?.77:1.)*(.814+.121*thickness+.053*ray-.257*margin);
		ALPHA=clamp(max(opacity,ALPHA),.28,.985);
		ALBEDO*=.44+.36*thickness;
		EMISSION=EMISSION*.51+film*(.029*veins+.068*ray+.015*tendon);
		BACKLIGHT*=.34+.44*margin;
	}
	if (moon_silk && UV.x<1.5) {
		// Thin breaks between the spar and the softer seam. No two bays
		// share the same tear even where the membrane pattern repeats.
		vec2 chart=rest_point.zy*.94+rest_point.x*vec2(.73,.38);
		float scab=texture(tissue,chart*vec2(.85,.96)).r;
		float fringe=texture(tissue,chart*vec2(4.2,3.98)).g;
		float wear=clamp(scab*2.35+fringe*.81,0.,1.);
		float light=smoothstep(.15,.55,across);
		float hem=abs(sin(rest_point.z*3.41+rest_point.x*2.51+.7*scab));
		float tear=light*smoothstep(.593,.927,reach)*smoothstep(.41,.872,wear)*hem;
		float edge=1.-reach+.008-(.022+.088*hem+.057*fringe)*across*wear;
		float loss=min(edge,.42-tear);
		float aa=max(.003,.5*fwidth(loss));
		float thin=smoothstep(-aa,aa,loss);
		ALPHA*=thin;
		ALBEDO+=vec3(.118,.131,.15)*(1.-smoothstep(.0,.015,abs(loss)))*light;
		EMISSION*=.79;
	}
	if(UV.x>3.5) {
		float lane=floor(.5*(UV.x-4.));
		float horizontal=UV.x-4.-2.*lane;
		float fog=temper.w-.235*reach;
		float puff=smoothstep(.408,.536,fog)*(1.-smoothstep(.56,.826,fog));
		float fade=smoothstep(.005,.096,reach)*(1.-smoothstep(.371,.99,reach));
		vec2 mist=vec2(horizontal*.71+lane*.32,reach*1.32-TIME*.53);
		vec2 cell=texture(tissue,mist+.07*rest_point.xx).rg;
		float fleck=texture(tissue,mist*.62-cell.gr*.21+vec2(lane*.18,TIME*.13)).g;
		vec2 wind=vec2(4.1*horizontal+.58*lane+sin(11.*reach-TIME*3.42),reach*8.7-TIME*3.21);
		float eddy=.53+.21*sin(wind.x*3.+wind.y)+.17*cos(wind.y*2.+wind.x)+.09*sin(wind.y*4.-wind.x*7.);
		float vein=smoothstep(.19,.872,eddy+.37*fleck-.06*cell.g);
		float w=clamp(sin(PI*horizontal),0.,1.);
		ALBEDO=vec3(.15,.193,.24);
		EMISSION=vec3(.076,.129,.15);
		BACKLIGHT=vec3(.14,.20,.247);
		ROUGHNESS=1.;
		SPECULAR=0.;
		ALPHA=w*puff*fade*(.016+.113*vein)*(.95-.38*surge.x);
	} else if (UV.x>1.5) {
		float x=UV.x-2.;
		float thread=abs(x-.5+.21*sin(9.*reach+rest_point.x+TIME*1.35)+.16*(salt-.5));
		float veil=smoothstep(.0,.11,reach)*(1.-smoothstep(.23,1.,reach));
		float wave=smoothstep(.0,.25,texture(tissue,vec2(1.56*x,.61*reach-.32*TIME)+rest_point.xy*.22).g);
		float leaf=pow(max(0.,sin(PI*x)),1.6);
		ALBEDO=vec3(.018,.087,.164);
		EMISSION=mix(vec3(.013,.098,.28),vec3(.082,.55,1.),wave)+vec3(.14,.28,.41)*(1.-smoothstep(.0,.084,thread));
		ALPHA=veil*leaf*(.08+.39*wave)*(.43+.61*salt);
	}
}

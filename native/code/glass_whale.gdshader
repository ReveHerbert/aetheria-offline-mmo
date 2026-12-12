shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://code/glass_whale_current.gdshaderinc"

uniform sampler2D silk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D etch : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D marbling : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D limestone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D crevice : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int style = 0;
varying vec3 rest;
varying vec3 local_n;
varying float blink;

void vertex() {
	rest=VERTEX;
	local_n=NORMAL;
	float k=UV2.x;
	float barb=step(10.5,k)*(1.-step(11.5,k));
	VERTEX=sound_wave(rest,TIME,barb,UV2.y);
	blink=.0;
	if (k>5.5 && k<7.5) {
		float beat=mod(TIME-.038*sign(rest.x),10.75);
		blink=smoothstep(6.78,7.06,beat)*(1.-smoothstep(7.21,7.58,beat));
		VERTEX.y-=UV2.y*blink;
	}
}

// Tiny plankton trapped in the surface. Keep their footprints round at
// the pole of the face by using a projection common to all the sections.
float stars(vec2 p,float time) {
	vec2 cell=floor(p);
	vec2 h=fract(sin(vec2(dot(cell,vec2(23.01,19.86)),dot(cell,vec2(79.4,17.1))))*7328.137);
	vec2 q=fract(p)-(.19+.62*h);
	float size=mix(.019,.087,h.x*h.x);
	float aa=max(.009,max(fwidth(p.x),fwidth(p.y)));
	float light=1.-smoothstep(max(.0,size-aa*.48),size+aa*.65,length(q));
	return light*(1.-smoothstep(.26,.86,aa))*smoothstep(.15,.83,h.y)*(.74+.26*sin(time+h.x*22.));
}

vec3 scraped(vec3 point,vec3 n,float h) {
	vec3 u=dFdx(point);
	vec3 v=dFdy(point);
	vec3 a=cross(v,n);
	vec3 b=cross(n,u);
	vec3 d=a*dFdx(h)+b*dFdy(h);
	float det=dot(a,u);
	return normalize(n-d*sign(det)/max(1e-10,max(abs(det),3.12*length(d))));
}

float groove(float x,float width) {
	float aa=max(.0004,.56*fwidth(x));
	return (1.-smoothstep(max(.0,width-aa),width+aa,abs(x)))*min(1.,width/aa);
}

void fragment() {
	float kind=UV2.x;
	float front=1.-clamp(abs(dot(NORMAL,VIEW)),.0,1.);
	float rim=front*front;
	vec3 ice=style==2 ? vec3(.12,.77,.55) : (style==1 ? vec3(.55,.78,.96) : vec3(.12,.643,.761));
	vec3 dye=vec3(.78,.93,1.071);
	if (style==1) dye=vec3(2.42,2.11,1.85);
	if (style==2) dye=vec3(.47,1.31,.91);
	vec3 base=COLOR.rgb;
	vec2 cut=vec2(rest.x+.61*rest.y,rest.z+.71*rest.y);
	vec2 contour=vec2(rest.z+.41*rest.x,rest.y+.28*rest.x);
	vec3 grain=texture(crevice,contour*vec2(1.47,1.651)).rgb;
	float veins=texture(silk,cut*.72+.026*grain.xy).g;
	float chiseling=texture(etch,cut*1.14).g;
	float fog=texture(marbling,contour*.682).g;
	vec3 salt=texture(limestone,contour*1.18+grain.rg*.023).rgb;
	if (OUTPUT_IS_SRGB) {
		salt=pow(salt,vec3(2.2));
		veins=pow(veins,2.2);
		fog=pow(fog,2.2);
		chiseling=pow(chiseling,2.2);
	}
	float crust=smoothstep(.013,.113,salt.g);
	float patchiness=smoothstep(.13,.5,fog);
	float frost=smoothstep(.071,.287,veins);
	float wear=smoothstep(.031,.181,chiseling);
	float nacre=.5+.5*cos(rest.z*4.7+front*6.7+veins*2.5);
	vec3 opal=mix(vec3(.216,.436,.671),ice,nacre);
	vec3 tint=base;
	vec3 glow=vec3(.0);
	float metal=.086;
	float gloss=.62;
	float height=.0;
	float gloss_edge=.0;
	// Preserve the same salt tracery across the eye socket, blowhole
	// and folds even though these are individual raised surfaces.
	vec3 hide=salt*vec3(.381,.682,1.04)+vec3(.009,.021,.037);
	float wet=.58+.52*patchiness+.42*frost;
	vec3 patina=vec3(.038,.062,.071)*crust*(.42+.59*patchiness);
	vec3 skin=(hide+vec3(.005,.013,.037))*wet+patina;
	if (kind<.5 || abs(kind-5.)<.47) {
		float fin=step(4.5,kind);
		float pale=smoothstep(.103,.499,base.g);
		float belly=smoothstep(.021,.37,-local_n.y);
		float chine=smoothstep(.68,1.316,rest.z);
		vec3 natural=(base*.291+hide)*wet+patina;
		// Dark krill marks against the whitish belly. Broad scratches
		// break the smooth water line under the projecting lower jaw.
		float line=rest.y-.601+.117*sin(2.21*rest.z+rest.x)-.062*patchiness;
		float albescent=(1.-smoothstep(.046,.16,line))*(.21+.53*patchiness);
		tint=natural+vec3(.044,.075,.082)*albescent;
		tint*=dye;
		tint+=opal*(.076*rim+.032*wear*crust);
		float rill=2.3*cut.x+3.8*cut.y+sin(cut.x*5.1+veins);
		float wave=pow(.5+.5*sin(rill-TIME*.49),4.);
		vec3 wn=abs(local_n);
		float w=wn.y/(wn.x+wn.y+wn.z+.0001);
		float dust=mix(stars(contour*5.8+NORMAL.xy*.177,TIME*1.29),stars(cut*5.7+NORMAL.xz*.147,TIME*1.43),w);
		// A dim constellation lives between the rough outer hide and
		// a moving reflection of the night sky.
		glow=ice*(.044*rim+.022*wave+.73*dust)*(.48+.52*patchiness)*(1.-.53*pale);
		height=.0058*salt.g+.0027*fog+.0021*veins+.0014*grain.g;
		gloss=.636-.116*crust-.092*frost+.039*belly;
		if (fin>.5) {
			float ribs=171.*UV.x-29.*UV.y+3.6*sin(UV.y*5.3+UV.x*8.);
			float rays=pow(.5+.5*cos(ribs),5.)*(1.-smoothstep(.58,2.6,fwidth(ribs)));
			float tip=smoothstep(.49,1.,UV.y);
			tint+=opal*(.039*rays+.032*wave+.053*tip);
			glow+=ice*(.037*wave+.04*rays)*tip;
			height+=.00086*rays;
			BACKLIGHT=ice*(.057+.104*frost)*tip;
		} else {
			float mark=rest.z-.68+.39*abs(rest.x)+.72*(rest.y-.92)+.014*sin(rest.y*21.);
			float scratch=max(groove(mark,.011),groove(mark+.048,.0063));
			float scar=scratch*smoothstep(.31,.77,abs(rest.x))*(1.-smoothstep(.91,1.27,rest.y));
			tint+=vec3(.082,.107,.116)*scar*(.32+.68*frost);
			height-=.0039*scar;
			glow+=ice*(.034*chine*(.62+.48*patchiness)*pale);
		}
	} else if (kind<1.5) {
		tint=(base*.167+opal*.071+salt*.46)*(.64+.38*wear);
		glow=ice*(.022+.026*rim)*frost;
		height=.0012*wear;
	} else if (kind<2.5) {
		tint=base*(.53+.25*wear)*dye;
		metal=.67;
		gloss=.44;
		height=.00061*wear;
	} else if (kind<3.5) {
		tint=opal*.34;
		glow=ice*(.33+.18*sin(TIME*1.36+rest.z*4.6))+.052*base;
		gloss=.28;
	} else if (kind<4.5) {
		tint=(base*(.51+.36*wear)+salt*.17)*dye;
		gloss=.495+.117*crust;
		height=.0012*wear;
	} else if (kind>5.5 && kind<6.5) {
		vec2 q=vec2(UV.x*1.49+.056+.051*sin(TIME*.49),UV.y*.508-.066);
		float r=length(q);
		float ray=atan(q.y,q.x+.0001)*17.2+.65*sin(17.*r);
		float fibers=cos(ray)*(1.-smoothstep(.7,3.8,fwidth(ray)));
		float iris=1.-smoothstep(.49,.724,r);
		float pupil=1.-smoothstep(.295,.348,length(q*vec2(.916,1.)));
		float glass=1.-smoothstep(.018,.121,length(q-vec2(.19,.168)));
		glass+=.54*(1.-smoothstep(.014,.073,length(q-vec2(.326,.116))));
		float rim_light=smoothstep(.394,.556,r)*(1.-smoothstep(.559,.69,r));
		float lid=(1.-smoothstep(.47,1.,abs(UV.y)))*(1.-.67*smoothstep(-.25,.84,UV.y));
		vec3 moon=mix(ice,vec3(.47,.87,.96),.31*iris);
		vec3 iris_glow=moon*(.012+(.214+.117*fibers)*iris+.218*rim_light)*(.13+.87*lid);
		tint=mix(iris_glow*.29,vec3(.002,.006,.014),pupil);
		glow=(iris_glow*(1.-pupil)+glass*vec3(.78,1.22,1.26))*(1.-blink);
		gloss=.15;
		gloss_edge=.39;
	} else if (kind<7.5) {
		float age=smoothstep(.271,.791,UV.y+.11*crust+.05*veins);
		float crease=groove(UV.y-.386-.033*sin(UV.x*21.),.026);
		tint=mix(base*.22+skin*.17,skin*.86,age)*(1.-.31*crease)*dye;
		glow=opal*(.042*rim+.116*smoothstep(.32,.54,base.g));
		gloss=.45+.104*wear;
		height=.0017*grain.g+.0045*salt.g-.0018*crease;
	} else if (kind<8.5) {
		tint=(base*.48+salt*.692)*(.55+.46*crust+.25*frost)*dye;
		height=.0036*grain.g+.0038*salt.g;
		glow=opal*(.064*rim+.086*patchiness)*crust;
	} else if (kind<10.5) {
		float vent=step(9.5,kind);
		float opening=vent*(1.-smoothstep(.359,.67,UV.y));
		float lip=1.-smoothstep(.068,.367,abs(UV.y-.522));
		float line=mix(1.-.74*lip,1.-.858*opening,vent);
		tint=(skin*.84+base*.122)*dye*line;
		height=.0032*grain.g+.0032*salt.g;
	} else if (kind<11.5) {
		tint=mix(vec3(.021,.039,.068),opal*.31,UV.y);
		glow=ice*(.061+.27*UV.y+.076*rim)*(.43+.49*wear);
		gloss=.33;
	} else {
		tint=kind>12.5 ? vec3(.005,.011,.017) : base*.38;
		height=.00052*wear;
	}
	NORMAL=scraped(VERTEX,NORMAL,height);
	ALBEDO=OUTPUT_IS_SRGB?pow(max(tint,vec3(.0)),vec3(1./2.2)):tint;
	ROUGHNESS=gloss;
	METALLIC=metal;
	SPECULAR=.294+gloss_edge;
	EMISSION=max(vec3(.0),glow)+tint*.153;
}

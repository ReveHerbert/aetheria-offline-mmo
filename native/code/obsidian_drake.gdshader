shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D slate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fracture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D graving : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int style = 0;
instance uniform vec2 surge = vec2(.0);
#include "res://code/caudal.gdshaderinc"
varying vec3 rest;
varying vec3 surface_normal;
varying float blink;

// The neck yields gently into the turn. All facial features travel
// together, including the iris, which sits between two closing lids.
void vertex() {
	rest = VERTEX;
	surface_normal = NORMAL;
	float breath = sin(1.48*TIME+.12*cos(TIME*1.78));
	float pace = surge.x;
	float turn = surge.y;
	float head = max(smoothstep(.63,1.93,VERTEX.z)*smoothstep(.46,1.02,VERTEX.y),smoothstep(1.72,2.08,VERTEX.y));
	float yaw = (.042*sin(TIME*.83)+turn*.176)*head;
	float x = VERTEX.x;
	float reach = VERTEX.z-.77;
	VERTEX.x = x*cos(yaw)+reach*sin(yaw);
	VERTEX.z = .77+reach*cos(yaw)-x*sin(yaw);
	// Lower the snout as a single mass about the base of the neck.
	// The supporting legs use local coordinates below this hinge.
	float dip=(.037+.041*pace-.009*breath)*head;
	vec2 arm=VERTEX.yz-vec2(1.37,1.08);
	VERTEX.yz=vec2(1.37,1.08)+mat2(vec2(cos(dip),sin(dip)),vec2(-sin(dip),cos(dip)))*arm;
	NORMAL.yz=mat2(vec2(cos(dip),sin(dip)),vec2(-sin(dip),cos(dip)))*NORMAL.yz;
	VERTEX.y += head*(.034*breath-.084*pace+.019*turn*rest.x);
	VERTEX.z += head*(.129*pace+.014*breath);
	float chest = smoothstep(.16,.71,rest.z)*(1.-smoothstep(.91,1.37,rest.z))*(1.-smoothstep(1.19,1.57,rest.y));
	VERTEX.x += .038*rest.x*chest*breath;
	float tail = max(smoothstep(.84,2.18,-rest.z),smoothstep(.66,1.28,-rest.x)*smoothstep(.57,.91,-rest.z));
	tail*=1.-.8*rudder.w;
	float drag = 1.73*TIME+rest.z*2.7+rest.x*1.61;
	VERTEX.x += tail*(.111*sin(drag)+.061*turn-.135*pace);
	VERTEX.y += tail*(.052+.046*cos(drag*1.07)+.055*pace+.307*max(.0,-turn));
	VERTEX.z += tail*(.063*cos(drag*1.11)-pace*.21+.087*turn);
	blink = .0;
	if (UV2.x>9.5 && UV2.x<11.5) {
		float beat=mod(TIME+.012*sign(x),8.36);
		blink=smoothstep(4.21,4.38,beat)*(1.-smoothstep(4.446,4.724,beat));
		VERTEX.y-=UV2.y*blink;
	} else if (UV2.x>2.5 && UV2.x<3.5) {
		float flex=UV2.y*UV2.y;
		VERTEX.y+=flex*.092*sin(drag*1.4);
		VERTEX.x+=flex*(.085*sin(TIME*2.26+5.1*UV2.y)+.11*turn);
	} else if (UV2.x>8.5 && UV2.x<9.5) {
		VERTEX.y-=smoothstep(2.04,2.76,rest.z)*(.007+.009*breath);
	}
	caudal(VERTEX,NORMAL,2.32,3.26,.86);
}

// Surface gradient in metres. The clamps limit glints along a thin
// grazing contour where shading normals turn faster than the geometry.
vec3 weather(vec3 point,vec3 n,float height) {
	vec3 dx=dFdx(point);
	vec3 dy=dFdy(point);
	vec3 a=cross(dy,n);
	vec3 b=cross(n,dx);
	float det=dot(dx,a);
	vec3 slope=a*dFdx(height)+b*dFdy(height);
	return normalize(n-sign(det)*slope/max(1e-10,max(abs(det),length(slope)*2.3)));
}

float cut_line(float d,float half_width) {
	float px=max(.0004,.5*fwidth(d));
	return (1.-smoothstep(max(.0,half_width-px),half_width+px,abs(d)))*min(1.,half_width/px);
}

void fragment() {
	vec3 base = pow(max(vec3(.0),COLOR.rgb),vec3(2.2));
	float rim = 1.-clamp(abs(dot(NORMAL,VIEW)),.0,1.);
	float up = smoothstep(-.51,.76,surface_normal.y);
	float vein = .79 + .17*sin(TIME*1.62+rest.z*4.27-rest.y*3.1)+.04*cos(TIME*2.2);
	vec2 cut = vec2(rest.z+.37*rest.x,-rest.y-.46*rest.x);
	vec3 flint=texture(fracture,cut*vec2(1.47,2.06)).rgb;
	float wear=texture(graving,cut*2.75).g;
	// Each grown blade exposes a different part of the same slate.
	// The phase stays constant from its root to its chipped edge.
	vec2 seam_offset=abs(UV2.x-5.)<.1 ? vec2(.361,-.219)*UV2.y : vec2(.0);
	vec3 grain=texture(slate,cut*vec2(.75,.91)+.027*(flint.rg-.5)+seam_offset).rgb;
	vec3 hide=texture(slate,UV*vec2(.741,-.873)+.019*(flint.gr-.5)).rgb;
	if (OUTPUT_IS_SRGB) {
		grain=pow(grain,vec3(2.2));
		hide=pow(hide,vec3(2.2));
		wear=pow(wear,2.2);
	}
	float rough=smoothstep(.018,.213,wear);
	float mineral=smoothstep(.031,.158,grain.g);
	float abrasion=smoothstep(.049,.198,hide.g);
	float kind=UV2.x;
	vec3 tint=base;
	vec3 flame=vec3(.183,.489,.72);
	vec3 patina=vec3(.78,.801,.837);
	if (style==1) {
		patina=vec3(2.46,2.11,1.69);
		flame=vec3(.54,.77,.94);
	} else if (style==2) {
		patina=vec3(.52,1.42,.97);
		flame=vec3(.117,.762,.58);
	}
	vec3 glow=vec3(0.);
	float scale_height=.0;
	float gloss=.68;
	float spec=.33;
	float metal=.13;
	float light=.0;
	
	bool tooth=kind>7.5 && kind<8.5;
	bool inset=kind>6.5 && kind<7.5;
	bool eye=kind>9.5 && kind<10.5;
	if (kind<.5) {
		// Hide on the shoulder and belly. The scale pattern follows the
		// built-in chart, with a second layer of chips on the high planes.
		float detail=smoothstep(.056,.18,COLOR.g);
		tint=mix(base,base*.18+hide*vec3(.76,.71,.58)+grain*.185,detail);
		tint*=.76+.32*up+.15*rough;
		scale_height=.016*detail*(hide.g+.12*grain.g);
		light=detail*.74;
		gloss=.67-.18*abrasion;
	} else if (kind<1.5 || (kind>4.5 && kind<6.5)) {
		// The dark split crescent catches pale light at its worn edges.
		float crown=step(5.5,kind);
		float phase=UV.x*(10.+6.*crown)+UV.y*1.3+.14*flint.g;
		float flute=cos(TAU*phase)*(1.-smoothstep(.086,.46,fwidth(phase)));
		float year=UV.y*14.19+.23*flute+.087*flint.r;
		float ring=cos(TAU*year)*(1.-smoothstep(.1,.56,fwidth(year)));
		float rub=smoothstep(.33,.86,flute)*(.36+.64*mineral);
		float old=smoothstep(.38,.93,UV.y)*mineral;
		vec3 natural=base*.32+grain*vec3(.68,.56,.47)+hide*.091;
		tint=natural*(.51+.36*up+.24*rough+.094*flute+.084*ring);
		tint+=vec3(.031,.041,.046)*(rub+.48*old+.12*rim);
		float lip=pow(smoothstep(.18,.95,UV.y),1.6);
		if (kind>4.5) {
			// A copper-green seam remains at the edges of older plates.
			tint*=mix(vec3(.67,.78,.86),vec3(1.16,1.05,1.),lip);
			glow=flame*mineral*lip*(.06+.055*rough);
		}
		if (crown>.5) {
			float seam=abs(fract(UV.x*3.+.24*sin(UV.y*5.12))-.5);
			float fissure=cut_line(seam,.008)*smoothstep(.31,.56,UV.y);
			tint*=1.-.61*fissure;
			tint+=vec3(.056,.073,.091)*old;
		}
		scale_height=.009*grain.g+.004*hide.g+.00054*flute+.00027*ring;
		gloss=.66-.16*rough-.1*rub;
		metal=.14+.083*rough;
		light=.72;
		if(kind>4.5 && kind<5.5) {
			// Each blade has twelve sections and a chipped cutting edge.
			// The two furrows stay chalky, the exposed rib is polished.
			float x=12.*UV.x;
			float resolved=1.-smoothstep(.33,2.8,fwidth(x));
			float lip_age=smoothstep(.14,.79,UV.y+.12*(UV2.y-.5));
			float rib=1.-smoothstep(.21,1.55,abs(x-3.54));
			float furrow=1.-smoothstep(.04,.87,min(abs(x-2.),abs(x-6.)));
			float under=smoothstep(8.,9.2,x)*(1.-smoothstep(10.73,12.,x));
			float scoured=rib*lip_age*(.28+.72*abrasion)*resolved;
			float hollow=max(under*.83,furrow*.63)*resolved;
			tint=tint*(1.-.59*hollow)+vec3(.054,.082,.089)*scoured;
			gloss=clamp(gloss+.163*hollow-.134*scoured,.285,.78);
			metal*=.6+.33*scoured;
			scale_height+=.0017*scoured-.0013*hollow;
			glow*=.14+.7*furrow*resolved;
			light*=.58;
		}
	} else if (kind<2.5) {
		tint=mix(vec3(.014,.023,.033),vec3(.146,.19,.218),rough);
		gloss=.65-.19*rough;
		spec=.31;
		metal=.71;
	} else if (kind<4.5) {
		tint=mix(vec3(.008,.051,.081),flame*.26,rough);
		glow=flame*vein*(.13+.28*mineral+.17*rim);
		gloss=.39;
	} else if (tooth) {
		float band=smoothstep(.22,.91,UV.y);
		float root=smoothstep(.11,.47,UV.y);
		float chip=.5+.5*cos(UV.x*TAU*4.+UV.y*5.31);
		tint=base*(.24+.27*band+.19*rough+.057*chip)*root+vec3(.026,.023,.019);
		gloss=.54-.12*rough;
		scale_height=.0011*wear;
	} else if (eye) {
		// A slice of a much larger iris. The pupil looks past the
		// rider; a second glint turns across the cornea at a grazing view.
		vec2 q=vec2(UV.x*1.42-.085-.052*sin(TIME*.64),UV.y*.457-.085);
		float r=length(q);
		float ray=atan(q.y,q.x+.0001)*22.+.43*sin(8.*r);
		float fibers=cos(ray)*(1.-smoothstep(.8,3.8,fwidth(ray)));
		float iris=1.-smoothstep(.465,.696,r);
		float slit=abs(q.x)+.528*q.y*q.y;
		float pupil=1.-smoothstep(.125,.162,slit);
		float glass=1.-smoothstep(.031,.116,length(q-vec2(.117,.147)));
		glass+=.54*(1.-smoothstep(.014,.064,length(q-vec2(.263,.126))));
		float limb=smoothstep(.351,.46,r)*(1.-smoothstep(.46,.538,r));
		float lid=(1.-smoothstep(.48,1.,abs(UV.y)))*(1.-.59*smoothstep(-.086,.81,UV.y));
		vec3 moon=mix(flame,vec3(.28,.83,.88),iris*.53);
		vec3 iris_glow=moon*(.026+(.196+.10*fibers)*iris+.148*limb);
		iris_glow*=.14+.86*lid;
		vec3 caustic=vec3(.23,.71,.89)*(1.-smoothstep(.0,.043,abs(slit-.165)))*lid;
		tint=mix(iris_glow*.37,vec3(.002,.006,.014),pupil);
		glow=((iris_glow+.271*caustic)*(1.-pupil)+glass*vec3(.72,1.01,1.13))*(1.-blink);
		gloss=.17;
		spec=.67;
		metal=.03;
	} else if (inset || (kind>10.5 && kind<11.5)) {
		float shade=smoothstep(.06,.27,COLOR.g);
		tint=(base*.33+grain*.46*shade)*(.62+.52*rough);
		scale_height=.0031*grain.g*shade;
		gloss=.44+.16*shade;
		light=shade*.48;
	} else {
		// Weathered plates turn into bare, pitted skin near the lip.
		float pitted=smoothstep(2.49,2.86,rest.z);
		float between=1.-smoothstep(.024,.116,abs(rest.y-1.629+.66*(rest.z-2.31)));
		float hollow=(1.-smoothstep(.04,.19,abs(rest.z-2.31)))*between;
		vec3 jaw=mix(base*.42+grain*.68,base*.45+hide*.41+grain*.19,pitted);
		tint=jaw*(.64+.39*up+.31*rough-.37*hollow);
		scale_height=.006*grain.g+.003*hide.g+.0012*wear;
		float line=rest.z-2.237+.16*(rest.y-1.697)+.009*sin(43.*rest.y)+.009*(flint.g-.5);
		float bare=smoothstep(1.411,1.536,rest.y)*(1.-smoothstep(1.759,1.912,rest.y))*step(rest.x,.0);
		float cut_scar=cut_line(line,.0062)*bare;
		float pale=cut_line(line-.012,.0043)*bare;
		tint=tint*(1.-cut_scar*.76)+vec3(.114,.129,.124)*pale;
		scale_height+=.0023*pale-.0049*cut_scar;
		gloss=.61-.17*rough;
		light=.44;
	}
	float age=scale_height+.00037*(flint.g-.5);
	NORMAL=weather(VERTEX,NORMAL,age);
	vec3 scar=flint-vec3(.5,.5,1.);
	NORMAL=normalize(NORMAL+.21*light*(scar.x*TANGENT+scar.y*BINORMAL));
	if (!eye && !tooth && !inset) {
		float mane=smoothstep(.69,1.14,rest.z)*(1.-smoothstep(1.24,1.53,rest.z))*smoothstep(.63,1.29,rest.y);
		float throat=smoothstep(.94,1.33,rest.z)*(1.-smoothstep(1.08,1.56,rest.y))*smoothstep(.55,.89,rest.y);
		float tail=smoothstep(1.06,2.27,-rest.z);
		tint*=patina;
		glow+=flame*(.073*pow(rim,3.)+.041*mane+.246*throat+.112*tail)*light*vein*(.19+mineral);
		float delta=rest.z-2.209+.167*(rest.y-1.7);
		float scar=delta+.009*sin(43.*rest.y)+.018*(flint.g-.5);
		float healed=smoothstep(1.533,1.612,rest.y)*(1.-smoothstep(1.778,1.922,rest.y))*step(rest.x,.0);
		float tear=cut_line(scar,.0067)*healed;
		float healed_lip=cut_line(scar+.009,.0038)*healed;
		tint=tint*(1.-tear*.74)+vec3(.067,.091,.102)*healed_lip;
	}
	// A careful touch of cool fill lets the face turn into shadow.
	float skull=smoothstep(.94,1.68,rest.z)*smoothstep(1.14,1.76,rest.y);
	ALBEDO=OUTPUT_IS_SRGB ? pow(max(tint,vec3(.0)),vec3(1./2.2)) : tint;
	float sheen=.3+.7*max(.0,dot(mat3(INV_VIEW_MATRIX)*NORMAL,vec3(-.57,.79,.22)));
	if(!eye)glow+=vec3(.18,.44,.42)*sheen*(.042+.14*rim);
	EMISSION=glow+tint*(eye?.16+.349*skull:.076+.152*skull);
	ROUGHNESS=gloss;
	METALLIC=metal;
	SPECULAR=spec;
}

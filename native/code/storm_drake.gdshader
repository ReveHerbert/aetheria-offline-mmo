shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Both species developed in the same sea. Under the coarse shale there
// are streaks of blue keratin in one and a film of nacre in the other.
uniform sampler2D slate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D limestone : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D erosion : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool brine = false;
uniform float charge = .0;
uniform vec3 tides = vec3(.0); // lid closure, iris travel, local clock
varying vec3 rest;
varying vec3 axis;

void vertex() {
	rest=VERTEX;
	axis=NORMAL;
	float group=UV2.x;
	if(group>9.5 && group<11.5) {
		VERTEX.yz+=UV2.y*tides.x*(brine?vec2(1.,.0):vec2(.736,.677));
	} else if(group>8.5 && group<9.5) {
		float tip=clamp(UV2.y,.0,1.);
		float wave=1.84*tides.z-3.1*tip+VERTEX.z*.77;
		VERTEX+=tip*tip*vec3(.066*sin(wave),.093*cos(wave*.81),.021*cos(wave));
	}
	// The motion dies out inside the base of the tail, leaving the
	// animated flippers, legs, watchfire sleeves and jaw joints aligned.
	float beat=1.95*tides.z+VERTEX.z*2.19;
	float flex=smoothstep(.86,2.77,-VERTEX.z);
	VERTEX.x+=(brine?.134:.058)*flex*sin(beat);
	VERTEX.y+=(brine?.058:.025)*flex*cos(beat+.65);
}

float circle(vec2 p,float r,float w) {
	return 1.-smoothstep(r-w,r+w,length(p));
}

// The pupil is inset in a ring of radial fibres. The hard limbus fades
// into the deep socket and the inner edge of the lid shades the iris.
vec3 ancient_eye(vec2 p,float raw_salt) {
	vec2 q=vec2(p.x+.052-tides.y,p.y+.006);
	float r=length(q*vec2(.903,1.));
	float angle=atan(q.y,q.x+.00001);
	// A broken iris. The pigment runs in bent, branching streams under
	// the lens, with a second interrupted ring around the pupil.
	float streak=cos(17.*angle+.76*sin(36.*r+6.*angle)+.59*cos(59.*r+3.*angle));
	float spot=cos(26.*angle+2.6*streak+33.*r+3.*raw_salt);
	float fibres=sin(43.*angle+1.94*spot+.71*cos(79.*r-2.*angle));
	float rising=.082*sin(12.*angle+.97*streak)+.051*spot;
	float inner=1.-smoothstep(.0,.049,abs(r-.214-rising*.46));
	float brightness=.43+.126*streak+.129*spot+.061*fibres+.19*raw_salt+.19*inner;
	float halo=(1.-smoothstep(.201,.387,r))*smoothstep(.12,.287,r);
	float crown=1.-smoothstep(.304,.419,r-rising*.076);
	float cloud=smoothstep(.03,.318,q.y);
	float width=.071+.016*charge+.011*sin(tides.z*.49);
	float slit=abs(q.x)-width*(1.-q.y*q.y*7.6);
	float pupil=1.-smoothstep(-.012,.013,slit);
	vec3 tapetum=brine?vec3(.085,.132,.119):vec3(.084,.102,.107);
	vec3 wash=brine?vec3(.278,.367,.291):vec3(.251,.284,.272);
	vec3 iris=mix(tapetum,wash,.67*halo);
	iris*=brightness*(.61+.56*halo)*(.98-.53*cloud)*(1.+charge*.73);
	vec3 eye=mix(vec3(.002,.006,.013),iris,crown);
	eye=mix(eye,vec3(.0006,.002,.006),pupil);
	vec2 glint=q-vec2(-.124,.126);
	float wet=circle(glint*vec2(.944,.86),.032,.04);
	float reflected=circle(glint+vec2(.082,.039),.01,.021);
	float pearl=circle(glint*vec2(.84,.9),.073,.115);
	float line=1.-smoothstep(.007,.039,abs(q.y-.119+.67*q.x*q.x));
	float arc=line*(1.-smoothstep(.105,.4,abs(q.x)));
	float gloss=circle((p-vec2(.579,.057))*vec2(.714,1.14),.054,.159);
	float sky=1.-smoothstep(.0,.187,abs(q.y-.139+.24*q.x*q.x));
	eye+=vec3(.411,.659,.789)*(.58*wet+.123*reflected+.062*arc+.186*pearl+.107*gloss+.022*sky);
	return eye*(1.-.91*tides.x);
}

void fragment() {
	float group=UV2.x;
	vec3 tint=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
	float edge=1.-clamp(abs(dot(NORMAL,VIEW)),.0,1.);
	vec2 point=vec2(rest.z+.345*rest.x,rest.y+.34*rest.x);
	vec2 local=vec2(.704*point.x,-.916*point.y);
	vec3 porous=texture(limestone,local*1.67).rgb;
	vec3 grain=texture(slate,local+(porous.xy-.5)*.041).rgb;
	vec3 scale=texture(slate,UV*vec2(.999,.834)+(porous.rg-.5)*.036).rgb;
	vec3 hide_detail=texture(slate,point*vec2(1.86,-2.671)+porous.r*.082).rgb;
	float salt=texture(erosion,vec2(2.18,1.81)*local).r;
	float flake=texture(erosion,vec2(UV.x*1.14,UV.y*.39)).g;
	if(OUTPUT_IS_SRGB) {
		grain=pow(grain,vec3(2.2));
		scale=pow(scale,vec3(2.2));
		hide_detail=pow(hide_detail,vec3(2.2));
	}
	vec3 dusk=vec3(.009,.015,.029);
	vec3 glow=brine?vec3(.103,.693,.609):vec3(.066,.341,.763);
	vec3 stone=mix(grain,scale,.17)*vec3(.92,.887,.79);
	vec3 color=dusk;
	vec3 light=vec3(.0);
	float rough=.65;
	float metal=.072;
	float bump=.0;
	float gloss=.27;
	float portrait=smoothstep(1.33,1.77,rest.y)*smoothstep(.62,1.39,rest.z);
	float mineral=.0;
	if(group<.5) {
		vec3 scutes=mix(scale,grain,.13)*vec3(.887,.841,.78);
		color=.18*tint+vec3(.005,.011,.016)+scutes*.83;
		bump=scutes.g;
		float collar=smoothstep(1.1,1.56,rest.y)*smoothstep(.51,.89,rest.z);
		float flank=1.-smoothstep(.0,.52,abs(rest.x));
		mineral=clamp(.17+flank*.35+collar*.33,.0,.61);
		if(brine)color=mix(color,.039*tint+vec3(.006,.031,.039)+scutes*vec3(.66,1.11,1.09),.77);
	} else if(group<2.5) {
		float channel=cos(TAU*(UV.x*7.+.115*UV.y+.053*porous.x+.092*flake));
		float terrace=1.-smoothstep(.011,.096,abs(fract(UV.y*14.75+.39*flake+.36*UV.x)-.5));
		float wear=clamp(.21+.63*UV.y+1.16*(porous.r-.5),.0,1.);
		float chisel=.708+.26*channel+.41*flake-.14*terrace;
		color=mix(tint*chisel,stone,group>1.5?.24:.42)*(.51+.57*wear);
		color+=vec3(.041,.059,.067)*smoothstep(.568,.65,porous.g);
		bump=.72*grain.r+.041*channel+.012*terrace;
		metal=.121;
		rough=.72-.17*wear;
		gloss=.21;
		if(brine) {
			float oil=.5+.5*cos(8.*edge+2.03*UV.y+3.1*salt);
			vec3 shell=mix(vec3(.547,.71,.745),vec3(.716,.774,.714),oil);
			color=mix(color,shell*chisel,.042+.113*wear);
			light+=glow*(.026+.024*charge)*pow(edge,3.);
		}
	} else if(group<3.5) {
		color=tint*.45+stone*.55;
		bump=grain.g;
		light+=glow*(.037+.23*charge)*(.31+1.77*grain.g);
	} else if(group<4.5) {
		color=.316*tint;
		light=glow*(.274+.83*charge);
	} else if(group<6.5) {
		vec3 leather=mix(stone,hide_detail,.43);
		color=.229*tint+leather*vec3(.865,.813,.761)+dusk*.381;
		bump=leather.g;
		mineral=.12;
		if(brine)color*=vec3(.719,.827,.875);
	} else if(group<7.5) {
		color=tint*.19+.036*stone;
		rough=.72;
	} else if(group<8.5) {
		color=mix(.26*tint,stone,.68)+dusk*.43;
		bump=.81*grain.g;
		mineral=.91;
	} else if(group<9.5) {
		color=.58*tint+stone*.22;
		float tip=clamp(UV.y,.0,1.);
		light=glow*(.069+.17*charge)*tip*tip;
	} else if(group<10.5) {
		color=vec3(.003,.011,.021);
		vec3 iris=ancient_eye(UV,salt);
		color+=iris*.76;
		light=iris*.51;
		gloss=.41;
		rough=.244;
	} else if(group<11.5) {
		float rim=1.-smoothstep(.0,.144,UV.y);
		color=mix(.43*tint+.72*stone,vec3(.008,.015,.019),rim);
		bump=.42*grain.g;
		light+=glow*(.023+.026*charge)*rim;
		rough=mix(.62,.27,rim);
		gloss=.44;
	} else {
		color=stone*.36+tint*.62;
		rough=.86;
	}
	// An old pale cut runs from the temple across the worn orbital ridge.
	// Keep the wound closed and leave the underlying pupil clear.
	if(!brine && rest.x<-.124 && rest.y>1.549 && rest.z>1.976 && group<7.) {
		float slit=rest.z-2.139+.43*(rest.y-1.866)+.032*(salt-.32)+.013*sin(32.*rest.y)+.007*cos(59.*rest.y);
		float angle_cut=1.-smoothstep(.001,.011,abs(slit));
		float scar=1.-smoothstep(.005,.026,abs(slit-.014));
		color*=1.-.52*angle_cut;
		color+=vec3(.034,.051,.056)*scar*(.31+salt);
		bump+=scar*.072;
	}
	vec2 gradient=clamp(vec2(dFdx(bump),dFdy(bump))*1.37,vec2(-.19),vec2(.19));
	vec3 pores=TANGENT*(porous.r-.5)+BINORMAL*(porous.g-.5);
	NORMAL=normalize(NORMAL+pores*.79-vec3(gradient,.0));
	float under=.65+.35*sin(2.1*tides.z+3.71*rest.z+7.*grain.g);
	float submerged=smoothstep(.051,.228,grain.g);
	light+=glow*mineral*(.05+.24*charge+.11*submerged)*(.83+.17*under);
	if(group<9.5)light+=color*(.256+.248*portrait+.139*edge);
	ALBEDO=OUTPUT_IS_SRGB?pow(max(color,vec3(.0)),vec3(.4545)):color;
	EMISSION=light;
	METALLIC=metal;
	ROUGHNESS=clamp(rough-.134*smoothstep(.04,.18,bump),.23,.86);
	SPECULAR=gloss;
}

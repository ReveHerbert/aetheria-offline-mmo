shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D scale_hide : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D etch : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int layer = 0;
uniform sampler2D flake : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform vec2 rime = vec2(0.);
varying vec3 rest;
varying vec3 orientation;
void vertex() {
	rest = VERTEX;
	orientation = NORMAL;
}

float split(float phase) {
	float k = fract(phase);
	return abs(k-.5)*2.-.5;
}
float line(float d,float w) {
	float aa = max(.001,.62*fwidth(d));
	return (1.-smoothstep(max(.0,w-aa),w+aa,abs(d)))*min(1.,w/aa);
}
void fragment() {
	vec3 n = dot(NORMAL,VIEW)<0. ? -NORMAL : NORMAL;
	float edge = 1.-clamp(dot(VIEW,n),.0,1.);
	vec3 p = vec3(abs(rest.x),rest.yz);
	vec2 film = vec2(p.z+.23*p.y,p.x+.59*p.y);
	float hide = texture(scale_hide,UV*.96).g;
	float salt = texture(etch,film*1.63).r;
	float vein = texture(sail,film*.77).r;
	float rasp = texture(etch,film*vec2(4.31,1.22)).g;
	// Blend the two projections across the haunches. Even in a close
	// profile view, a ridge has no abrupt axis change at the shoulder.
	vec2 scale_uv = vec2(p.x+.53*p.y,p.z+.36*p.y);
	vec2 flank_uv = vec2(p.y+.21*p.x,p.z-.14*p.y);
	vec3 a_plate = texture(flake,scale_uv*vec2(.714,.8)+salt*.026).rgb;
	vec3 b_plate = texture(flake,flank_uv*vec2(.714,.8)+salt*.026).rgb;
	vec3 plate = mix(a_plate,b_plate,smoothstep(.57,.87,abs(orientation.x)));
	vec3 grain = texture(flake,film*vec2(1.48,-1.45)).rgb;
	if (OUTPUT_IS_SRGB) {
		plate = pow(plate,vec3(2.2));
		grain = pow(grain,vec3(2.2));
	}
	float patina = clamp(.31+1.86*salt+.85*rasp-.16*vein,.29,1.24);
	vec3 sapphire = vec3(.022,.258,.831);
	vec3 base = vec3(.026,.05,.083);
	vec3 glow = vec3(.0);
	vec3 through = vec3(.0);
	float relief = .0011*rasp+.0017*vein;
	float rough = .61;
	float flicker = .57+.43*pow(.5+.5*cos(TIME*1.63+rest.x*.71-rest.z*2.9),4.);
	if(layer==1) {
		// Lightning follows the fingers out from the wrist. The uneven
		// forks never leave the surface and never reach the floor.
		vec2 q = p.xz-vec2(1.11,.734);
		float r = length(q);
		float a = atan(q.y,q.x+.0001);
		float fault = .067*split(2.84*r+1.79*a)+.031*split(6.91*r)+.014*split(14.8*r-.81*a);
		float branch = a*2.11+.18*r+fault+.16*(salt-.25)-.25*vein;
		float distance_to_ray = abs(fract(branch+.5)-.5)*r;
		float stair = abs(fract(branch+.31*sin(r*4.2)+.052*split(r*11.7)+.5)-.5)*r;
		float flash = line(distance_to_ray,.017)+.34*line(stair,.009);
		float bleed = 1.-smoothstep(.0,.148,distance_to_ray);
		float strength = smoothstep(.08,.47,r)*(1.-smoothstep(1.3,2.77,r));
		float fib = sin(89.*r+6.9*vein+2.*a);
		float ribs = .5+.5*cos(31.*a+2.7*r+6.1*vein+2.6*salt);
		float tissue = pow(ribs,6.)*strength;
		float old = smoothstep(.31,.53,rasp+.43*salt+.21*vein);
		base = mix(vec3(.009,.018,.037),vec3(.039,.084,.162),.21+.53*vein+.26*hide);
		base *= patina*(.92+.08*fib);
		float pulse = rime.y*(1.-smoothstep(.0,.71,abs(r-2.8*(1.-rime.y))));
		float storm = strength*(flash+.24*bleed)*(.39*flicker+.76*rime.x+.71*pulse);
		base = mix(base,plate*.46,.22)+grain*.19+vec3(.027,.047,.061)*(tissue+.54*old);
		glow = sapphire*(storm*.66+.018*vein)+vec3(.22,.55,.72)*storm*storm*.44;
		through = vec3(.012,.036,.055)*(.31+vein+.38*rime.x)*(1.-.86*tissue);
		relief += .0031*flash+.0025*bleed+.00031*fib+.0035*tissue-.0017*old;
		rough = .57+.14*salt;
	} else if(layer==2) {
		float grooves = UV.x*23.+UV2.y+.24*vein+.027*UV.y;
		float band = line(sin(grooves),.078);
		float edge_lip = .5+.5*cos(UV.y*TAU+1.4*salt);
		base = COLOR.rgb*patina*(.66+.29*edge_lip+.18*band);
		base = mix(base,plate*.66,.53)+grain*.19;
		float wick = smoothstep(.0,.4,UV.x)*(1.-smoothstep(.6,.95,UV.x));
		glow = sapphire*UV2.x*(.13+.44*edge_lip)*(.51*flicker+.51*rime.x+.37*rime.y)*wick;
		glow += base*.17;
		relief += .0028*band+.0017*edge_lip;
		rough = .63+.13*rasp;
	} else if(layer==4) {
		base = vec3(.009,.023,.046);
		glow = sapphire*.074;
	} else {
		float shale = smoothstep(.13,.58,hide);
		float pale = smoothstep(.13,.79,COLOR.g);
		float ventral = smoothstep(.21,.98,-orientation.y);
		float rim = smoothstep(.074,.236,plate.g+.16*grain.g);
		float weather = smoothstep(.19,.57,salt+rasp*.48+grain.g*.72);
		float pearl = smoothstep(.23,.71,plate.g+rasp*.56+.38*vein);
		vec3 hide_dye = mix(vec3(.012,.024,.044),vec3(.067,.093,.119),.21+.38*shale+.21*pale);
		base = mix(hide_dye,plate*vec3(.92,.94,.87),.72)*patina+grain*.29;
		base += vec3(.087,.101,.104)*ventral*(.32+.41*shale);
		base += vec3(.046,.052,.061)*weather*pearl;
		relief += .0068*plate.g+.0043*grain.g+.0019*rim+.0014*shale;
		glow = base*.17+sapphire*(.007*rim+.016*edge*edge)*flicker;
		rough = .69-.16*rim+.12*weather;
	}
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy,n);
	vec3 b = cross(n,dx);
	float det = dot(dx,a);
	vec3 slope = a*dFdx(relief)+b*dFdy(relief);
	NORMAL = normalize(n-slope*sign(det)/max(1e-8,max(abs(det),length(slope)*2.1)));
	base += vec3(.027,.051,.081)*edge*edge*patina;
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(base,vec3(.0001)),vec3(.4545)) : base;
	EMISSION = glow;
	BACKLIGHT = through;
	METALLIC = .095;
	ROUGHNESS = rough;
	SPECULAR = .22;
}

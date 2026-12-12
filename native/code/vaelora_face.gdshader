shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D flake : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chipping : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grooves : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D filaments : filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform vec2 rime = vec2(0.);
varying vec3 rest;
varying vec3 facing;

float blink(float time) {
	float k = mod(time,9.43);
	float lid = smoothstep(5.09,5.232,k)*(1.-smoothstep(5.258,5.583,k));
	float second = smoothstep(5.87,5.97,k)*(1.-smoothstep(6.01,6.41,k));
	return max(lid,second*.23);
}
void vertex() {
	rest = VERTEX;
	facing = NORMAL;
	float kind = UV2.x;
	if(kind>5.5 && kind<7.5) {
		// Lid and waterline meet on the convex cornea. She holds her
		// gaze through the inhale so the shock of release reads clearly.
		float close = (1.-rime.x)*blink(TIME+.012*sign(rest.x));
		VERTEX.y += UV2.y*close;
		VERTEX.x += sign(rest.x)*.012*close*(1.-UV.y);
		VERTEX.z += .007*close*(1.-UV.y);
	} else if(kind>8.5 && kind<9.5) {
		float f = UV2.y*UV2.y;
		VERTEX.x += f*.067*sin(TIME*1.63-5.3*UV2.y+rest.z*4.);
		VERTEX.y += f*.043*cos(TIME*1.42-4.1*UV2.y+rest.x*6.3);
	}
}

float stroke(float v,float width) {
	float aa = max(.001,.57*fwidth(v));
	return (1.-smoothstep(max(.0,width-aa),width+aa,abs(v)))*min(1.,width/aa);
}
vec3 sculpt(vec3 pt,vec3 n,float height) {
	vec3 dx = dFdx(pt);
	vec3 dy = dFdy(pt);
	vec3 a = cross(dy,n);
	vec3 b = cross(n,dx);
	vec3 slope = a*dFdx(height)+b*dFdy(height);
	float det = dot(dx,a);
	return normalize(n-slope*sign(det)/max(1e-8,max(abs(det),length(slope)*1.98)));
}

void fragment() {
	vec3 n = dot(NORMAL,VIEW)<.0 ? -NORMAL : NORMAL;
	float rim = 1.-clamp(dot(n,VIEW),.0,1.);
	float grazing = rim*rim;
	vec2 p = vec2(rest.z+.41*abs(rest.x),rest.y+.73*abs(rest.x));
	vec2 uv = vec2(rest.y+.81*rest.x,rest.z-.114*rest.y);
	vec2 flank = vec2(rest.y+.29*abs(rest.x),rest.z-.31*abs(rest.x));
	vec2 chip = texture(grooves,p*2.7).rg-.5;
	float salt = texture(chipping,p*1.91).r;
	float gouge = texture(chipping,p*5.31+.041*chip).r;
	float tide = texture(filaments,p*1.42).g;
	vec3 scale = texture(flake,uv*vec2(1.34,1.56)+chip*.036).rgb;
	vec3 profile = texture(flake,flank*vec2(1.34,1.56)+chip*.036).rgb;
	scale = mix(scale,profile,smoothstep(.57,.84,abs(facing.x)));
	vec3 grit = texture(flake,p*vec2(2.59,-2.61)+.31).rgb;
	if (OUTPUT_IS_SRGB) {
		scale=pow(scale,vec3(2.2));
		grit=pow(grit,vec3(2.2));
	}
	float kind = UV2.x;
	float lift = clamp(.31+1.31*salt+.85*gouge+1.37*grit.b,.39,1.41);
	vec3 dye = pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
	vec3 base = dye*lift;
	vec3 glow = vec3(.0);
	float rough = .63;
	float sheen = .28;
	float height = .0013*salt+.0011*gouge+.00021*chip.x;
	vec3 cold = vec3(.106,.298,.524);
	vec3 ash = vec3(.44,.481,.473);
	float ossified = smoothstep(.286,.476,salt+.63*grit.r+.029*chip.y);
	if(kind<.5) {
		float mask = smoothstep(.098,.283,rest.z);
		base = mix(dye*.67,scale*vec3(.91,.859,.782),.45)*lift;
		base += grit*.33+ash*(.067*ossified+.019*mask);
		float pores = smoothstep(.156,.26,gouge)*smoothstep(.059,.16,tide);
		base *= .68+.32*pores;
		glow = base*.28;
		height += .0041*scale.g+.0027*grit.g;
	} else if (kind<1.5) {
		// Layered scutes. Deep valleys fall away abruptly at a raised,
		// frost-scoured lip. Several carved channels run down each blade.
		float edge = smoothstep(.71,.95,abs(UV.y))+.6*smoothstep(.71,.95,UV.x);
		float keel = .53+.47*cos(9.43*UV.y+.76*UV.x+5.1*salt);
		base = mix(dye*(.37+.21*keel),scale*.86,.53)*lift;
		base += grit*.31+ash*(.066*edge+.083*ossified);
		base *= .77+.23*keel;
		glow = cold*(.026+.054*rime.x)*edge+.17*base;
		height += .0047*scale.g+.0017*grit.g+.00089*keel;
	} else if (kind<2.5) {
		float striae = .5+.5*cos(UV.y*26.*TAU+.8*sin(UV.x*8.)+6.32*salt);
		float fault = stroke(sin(53.*UV.x+3.1*salt+.69*cos(9.*UV.y)),.103);
		base *= (.63+.32*striae-.21*fault);
		base += grit*.46+ash*(.047*ossified+.054*UV2.y);
		glow = base*.19;
		rough = .55+.17*gouge;
		height += .0025*grit.g+.0012*striae-.0022*fault;
	} else if (kind<3.5) {
		vec3 ivory = vec3(.42,.387,.301)*(.71+.34*salt);
		float tip = smoothstep(.11,.83,UV.x+.22*(gouge-.16));
		base = mix(vec3(.103,.078,.073),ivory,tip)*lift;
		glow = base*.24;
		rough=.46;
		height*=.38;
	} else if (kind<4.5) {
		base = vec3(.003,.005,.009)*lift;
		rough = .37;
		height*=.29;
	} else if (kind<5.5) {
		// The dark pupil is buried under two radial iris rings. The pupil
		// narrows with the breath. The scarred side carries a clouded edge.
		vec2 q = UV*vec2(1.57,.82);
		float shift = .044*sin(TIME*.71)+.026*sin(TIME*1.44+.4);
		q -= vec2(.131+shift-.063*rime.x,.012-.04*rime.x);
		float angle = atan(q.y,q.x+.00001);
		float r = length(q);
		// Irregular, folded fibres. Branches break against islands of
		// old pigment instead of converging in mechanical spokes.
		float shear = angle+.071*sin(14.*r+2.7*sin(angle*7.))+.038*sin(31.*r-4.*angle);
		float fiber = sin(shear*23.+r*5.2+1.6*sin(shear*11.+r*17.));
		float twig = cos(shear*43.+2.6*sin(shear*12.-r*14.)+r*8.3);
		float drift = .44*fiber+.33*twig+.23*sin(17.*angle+18.*r);
		float band = r+.047*drift+.024*sin(7.*angle-.9);
		float feather = .61+.24*drift+.16*cos(29.*shear+13.*r);
		float iris = 1.-smoothstep(.603,.773,band+.061*salt);
		float ring = stroke(band-.571,.027);
		float inner = stroke(band-.35-.032*fiber,.027);
		float line = abs(q.x+.026*q.y)+.241*q.y*q.y;
		float pupil = 1.-smoothstep(.123,.139,line+.047*rime.x);
		pupil*=1.-smoothstep(.551,.69,abs(q.y));
		vec3 abyss = vec3(.002,.006,.012);
		vec3 iris_color = mix(vec3(.012,.049,.11),vec3(.163,.412,.493),feather);
		iris_color += vec3(.162,.091,.029)*inner+.21*ash*ring;
		iris_color *= (.28+.94*feather)*(.42+.75*smoothstep(-.42,.38,-q.y));
		base = mix(abyss,iris_color,iris*(1.-pupil));
		if(UV2.y<0.)base+=ash*.084*smoothstep(.11,.47,-q.x+q.y)*iris;
		vec2 reflection = q-vec2(.164,.134);
		float moon = 1.-smoothstep(.029,.121,length(reflection));
		float sky = stroke(q.y-.186+.21*q.x*q.x+.025*drift,.011)*(1.-smoothstep(.17,.61,abs(q.x)));
		glow = base*(.67+.88*rime.x)+vec3(.69,.832,.901)*(moon+.103*sky);
		glow += vec3(.039,.104,.158)*exp(-9.8*length(reflection));
		rough=.13;
		sheen=.61;
		height=.000009;
	} else if(kind<7.5) {
		float run = .5+.5*cos(31.*UV.y+3.7*salt);
		base = mix(dye*.71,grit*.81,.38)*(.69+.19*run+.31*lift);
		if(UV.y<.044) {
			float lacrimal = (.41+.39*run)*lift;
			base+=ash*.047*lacrimal;
			rough=.18;
			glow=vec3(.007,.017,.023)*lacrimal;
		}
		height+=.00093*run+.0013*grit.b;
	} else if(kind<8.5) {
		base = mix(base,vec3(.219,.224,.205),.57*lift);
		height+=.0012*grit.r;
	} else {
		base=ash*.46*lift;
		glow=cold*(.061+.14*rime.x);
	}
	base+=vec3(.067,.093,.113)*grazing*(.31+.58*lift);
	NORMAL=sculpt(VERTEX,n,height);
	ALBEDO=OUTPUT_IS_SRGB ? pow(max(base,vec3(.0001)),vec3(.4545)) : base;
	EMISSION=glow;
	METALLIC=.068;
	ROUGHNESS=rough;
	SPECULAR=sheen;
}

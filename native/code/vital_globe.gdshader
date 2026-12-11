shader_type canvas_item;
render_mode unshaded;

uniform bool is_mana = false;
uniform float fill_level : hint_range(0.0, 1.0) = 1.0;

float grain(vec2 p) {
	vec3 a = fract(p.xyx * vec3(0.1031,0.1030,0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y)*a.z);
}

float field(vec2 p) {
	vec2 a = floor(p);
	vec2 t = fract(p);
	t = t*t*(3.0-2.0*t);
	return mix(mix(grain(a),grain(a+vec2(1.0,0.0)),t.x),
		mix(grain(a+vec2(0.0,1.0)),grain(a+vec2(1.0)),t.x),t.y);
}

float molding(float offset, float width) {
	float u = offset/width;
	return exp(-u*u);
}

// Sweep a chiseled rib up the side of the glass. Its four-sided cross section
// gives the two faces different reflections all the way to the tapered tip.
float claw(vec2 p, bool inner) {
	float t = inner ? (.62-p.y)/.89 : (.67-p.y)/1.36;
	float u = clamp(t,0.0,1.0);
	float x = inner ? .42+.284*sin(u*1.72) : .45+.39*sin(u*2.37);
	float w = inner ? mix(.092,.007,u) : mix(.149,.003,pow(u,1.4));
	float d = abs(p.x-x)/w;
	float section = max(0.0,1.0-d);
	float taper = smoothstep(-.018,.02,t) * (1.0-smoothstep(.988,1.008,t));
	return section*taper*(inner ? .077 : .121);
}

// The soft wax model consists of a rolled bezel, a curved lower shoe, and
// paired forged claws. Height is in the same units as the casting profile.
float relief(vec2 pixel) {
	vec2 p = vec2(abs(pixel.x),pixel.y);
	float r = length(pixel-vec2(0.0,-.104));
	float bezel = max(0.0,1.0-abs(r-.716)/.089)*.060;
	bezel += .028*molding(r-.757,.016) + .019*molding(r-.662,.012);
	float shoe_edge = max(p.x-(.55-.16*abs(p.y-.773)/.127),abs(p.y-.773)-.127);
	float shoe = .061*clamp(-shoe_edge/.035,0.0,1.0);
	shoe += .020*molding(shoe_edge+.022,.010);
	float stem = max(0.0,1.0-abs(p.x-(.06+.45*clamp((.81-p.y)/.21,0.0,1.0)))/.05);
	shoe += .037*stem*smoothstep(.60,.65,p.y)*(1.0-smoothstep(.73,.79,p.y));
	return max(max(bezel,shoe),max(claw(p,false),claw(p,true)));
}

vec3 iron(vec2 p, float h, float aa) {
	float step_size = max(aa*.55,.003);
	vec2 slope = vec2(relief(p+vec2(step_size,0.0))-relief(p-vec2(step_size,0.0)),
		relief(p+vec2(0.0,step_size))-relief(p-vec2(0.0,step_size)))/(2.0*step_size);
	vec3 n = normalize(vec3(-slope.x,slope.y,1.0));
	float light = max(dot(n,normalize(vec3(-.46,.75,.47))),0.0);
	float edge = pow(max(dot(n,normalize(vec3(-.31,.60,.74))),0.0),18.0);
	float bounce = pow(max(dot(n,normalize(vec3(.79,-.26,.55))),0.0),12.0);
	float wear = field(p*17.0)*.62+field(p*69.0)*.38;
	float r = length(p-vec2(0.0,-.104));
	float wire = molding(r-.757,.011) + molding(r-.662,.009);
	float crest = smoothstep(.06,.099,h)*clamp(length(slope)*.55,0.0,1.0);
	float silver = clamp(wire*.70+crest,0.0,1.0)*(.62+.38*wear);
	vec3 base = mix(vec3(.095,.111,.123),vec3(.30,.31,.30),silver);
	vec3 metal = base*(.46+.76*light)*(.71+.45*wear) + vec3(.54,.56,.55)*edge*(.47+.53*wear);
	metal += vec3(.30,.34,.36)*bounce;
	return metal;
}

vec3 glass(vec2 q) {
	float h = sqrt(max(0.0,1.0-dot(q,q)));
	vec3 n = vec3(q.x,-q.y,h);
	float level = 1.0-2.0*fill_level;
	float span = sqrt(max(0.0,1.0-level*level));
	float surface_curve = sqrt(max(0.0,span*span-q.x*q.x));
	float ripple = sin(q.x*7.0+TIME*1.15)*.011 + sin(q.x*12.0-TIME*.71)*.004;
	float top = level-(.094+ripple)*surface_curve;
	float back = level+.059*surface_curve;
	float aa = max(fwidth(q.y),.004);
	float fluid = smoothstep(top-aa,top+aa,q.y);
	if (fill_level < .001) {fluid = 0.0;}
	if (fill_level > .999) {fluid = 1.0;}
	float drift = is_mana ? .23 : .0;
	float veil = field(q*vec2(3.5,4.7) + vec2(drift+TIME*.024,-TIME*.018));
	float mottle = field(q*vec2(11.0,6.0)+vec2(veil*2.9,TIME*.023));
	float upwelling = smoothstep(.28,.92,veil*.73+mottle*.27)*h;
	vec3 ground = is_mana ? vec3(.042,.083,.176) : vec3(.196,.025,.039);
	vec3 gem = is_mana ? vec3(.113,.292,.457) : vec3(.497,.088,.108);
	vec3 glint = is_mana ? vec3(.39,.62,.74) : vec3(.75,.31,.293);
	float backlight = max(0.0,dot(n,normalize(vec3(.32,-.64,.67))));
	vec3 liquid = mix(ground,gem,clamp(backlight*.61+upwelling*.72,0.0,1.0));
	liquid *= (.66+.34*h)*(.82+.21*mottle);
	float meniscus = (1.0-smoothstep(top+aa,back+aa,q.y))*fluid
			*smoothstep(.01,.08,fill_level)*(1.0-smoothstep(.92,.995,fill_level));
	liquid = mix(liquid,glint,.52*meniscus);
	vec3 empty = mix(vec3(.016,.023,.032),vec3(.082,.104,.117),h*.62+veil*.16);
	vec3 color = mix(empty,liquid,fluid);
	// Reflections of a high, divided lancet window bend into the glass edge.
	float rim = pow(1.0-h,2.7);
	float reflectance = max(0.0,dot(n,normalize(vec3(-.58,.65,.49))));
	float reflection = pow(reflectance,18.0)*(.27+.73*smoothstep(.031,.077,abs(q.x+.52+q.y*.20)));
	color += vec3(.61,.65,.65)*(reflection*.43+pow(reflectance,145.0)*.31+rim*.30);
	return color;
}

void fragment() {
	vec2 p = UV*2.0-1.0;
	vec2 q = (p-vec2(0.0,-.104))/.674;
	float r = length(q);
	float aa = max(fwidth(p.x),.003);
	float h = relief(p);
	float mount = smoothstep(.001,aa*.55+.002,h);
	float lens = 1.0-smoothstep(1.0-aa,1.0+aa,r);
	float alpha = max(lens,mount);
	if (alpha <= 0.0) {discard;}
	vec3 rgb = glass(q);
	if (mount > .001) {rgb = mix(rgb,iron(p,h,aa),mount / max(alpha,.0001));}
	COLOR = vec4(rgb,alpha);
}

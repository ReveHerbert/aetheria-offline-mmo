shader_type spatial;
render_mode cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool is_warning = false;
uniform float gap_x = 0.0;
uniform float island = 0.0;
uniform float gap_half = 1.65;
uniform float wave_dir = 1.0;
uniform float age = 0.0;
varying vec3 world_p;
varying float front;
varying float rise;

// The surge breaks into two shoulders around the dry channel. Its steep
// face tracks the gameplay crest; a longer back slope leaves a lace of foam.
float surface_height(float x, float depth) {
	float drift = .10*sin(x*1.41+age*2.7)+.035*sin(x*4.31-age*3.1);
	float f = depth-drift;
	float peak = exp(-f*f*(f>0.0?16.0:2.9));
	float shoulder = smoothstep(0.0,.62,abs(x-gap_x)-gap_half);
	float chop = .83+.11*sin(x*1.84+age*2.3)+.06*cos(x*3.94-age*3.8);
	float wash = .085*(.5+.5*cos(f*8.6+x*.73+age*3.0))*exp(-abs(f+.70)*2.1);
	return shoulder*(peak*chop+wash);
}

void vertex() {
	world_p = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	front = VERTEX.z*wave_dir;
	rise = 0.0;
	if (!is_warning) {
		rise = surface_height(world_p.x,front);
		float hx = surface_height(world_p.x+.03,front)-surface_height(world_p.x-.03,front);
		float hz = surface_height(world_p.x,front+.03)-surface_height(world_p.x,front-.03);
		VERTEX.y += rise;
		NORMAL = normalize(vec3(-hx/.06,1.0,-hz*wave_dir/.06));
	}
}

void fragment() {
	vec2 p = world_p.xz;
	// Match the room's tapered paving at its northern and southern ends.
	float dx=abs(p.x-island);
	float bank=abs(island)<.01 ? min(min(18.4-dx,11.45-abs(p.y)),(26.-dx-abs(p.y))*.7071)
		: min(min(16.-dx,9.7-abs(p.y)),(21.-dx*1.13-abs(p.y))*.66);
	if (bank<=0.0) discard;
	float shore = smoothstep(0.0,.18,bank);
	float margin = abs(p.x-gap_x)-gap_half;
	float grit = texture(grain,p*vec2(.31,.67)+vec2(age*.029,-age*.13)).g;
	float fines = texture(grain,p.yx*vec2(.91,.42)+vec2(age*.072,.03)).g;
	if (is_warning) {
		// Silver seams bound the opening for the whole warning, including
		// when the approach itself is outside the camera.
		float seam = exp(-abs(margin-.022)*24.0);
		float etch = exp(-abs(margin-.152)*46.0);
		float advancing = p.y*wave_dir-age*2.15;
		float tips = 1.0-smoothstep(.018,.083,abs(fract((advancing+min(abs(margin-.10),.34)*.9)/1.53)-.5));
		float reeds = exp(-abs(margin-.28)*5.8)*tips;
		float ripple = sin(advancing*4.7+1.3*sin(p.x*1.3)+grit*2.7)*.5+.5;
		float strands = smoothstep(.83,1.0,ripple)*smoothstep(.42,.71,grit);
		float wash = smoothstep(.0,.30,margin)*(.065+.19*strands);
		float ink = clamp(seam+etch*.45+reeds*.62,0.0,1.0);
		float strength = smoothstep(.0,.22,age);
		ALBEDO = mix(vec3(.08,.27,.39),vec3(.59,.78,.85),ink);
		EMISSION = vec3(.24,.43,.54)*ink;
		METALLIC = .38;
		ROUGHNESS = .35;
		ALPHA = (wash+.9*ink)*shore*strength;
	} else {
		if (margin<=0.0) discard;
		float edge = smoothstep(.0,.14,margin);
		float drift = .10*sin(p.x*1.41+age*2.7)+.035*sin(p.x*4.31-age*3.1);
		float crest = front-drift;
		float body = (1.0-smoothstep(.14,.57,crest))*smoothstep(-1.81,-.69,crest);
		float breakup = grit*.74+fines*.26;
		float lip = (crest+.03+sin(p.x*3.75+age)*.035)/.19;
		float crowning = exp(-lip*lip);
		float lace = 1.0-smoothstep(.012,.053,abs(breakup-.59+sin(crest*5.+p.x*.76)*.08));
		float trailing = smoothstep(-1.80,-.91,crest)*(1.0-smoothstep(-.30,-.10,crest));
		float froth = clamp(crowning*(.22+.78*smoothstep(.47,.67,breakup))+trailing*lace*.79,0.,1.);
		vec3 brine = mix(vec3(.012,.078,.115),vec3(.10,.30,.34),clamp(rise*.73+breakup*.29,0.,1.));
		ALBEDO = mix(brine,vec3(.63,.76,.76),froth);
		ROUGHNESS = mix(.16,.68,froth);
		SPECULAR = mix(.76,.38,froth);
		METALLIC = mix(.21,0.,froth);
		EMISSION = vec3(.07,.12,.15)*froth;
		ALPHA = clamp(body*.64+rise*.14+froth*.41,0.,.98)*shore*edge;
	}
}

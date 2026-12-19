shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tissue : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
// Phase, pigment variation and maturity of the bell.
instance uniform vec3 brood = vec3(0.0);
varying vec3 rest;

void vertex() {
	rest = VERTEX;
	float clock = TIME*2.35 + brood.x;
	float pulse = sin(clock) - 0.21*sin(2.0*clock);
	float margin = smoothstep(0.14,0.66,length(rest.xz));
	float stream = step(0.5,COLOR.r)*UV.y;
	// Attach the arms to the same pressure pulse as the skirt. The tips
	// lag behind and trail in the current below the contracted bell.
	VERTEX.xz *= 1.0 - 0.048*margin*pulse;
	VERTEX.y += (0.03*margin - 0.019)*pulse;
	vec2 drift = vec2(sin(clock-3.6*stream),cos(clock*0.68-3.3*stream));
	vec2 curl = vec2(cos(clock+COLOR.b*TAU),sin(clock+COLOR.b*TAU));
	VERTEX.xz += stream*(0.059*drift+0.029*curl);
	VERTEX.y += 0.021*stream*sin(2.0*clock-4.9*stream+COLOR.b*TAU);
}

float thread(float d, float half_width) {
	float px = max(0.0001,0.57*fwidth(d));
	return (1.0-smoothstep(half_width-px,half_width+px,abs(d))) * min(1.0,1.9*half_width/px);
}

void fragment() {
	float t = TIME*2.35+brood.x;
	float angle = TAU*UV.x;
	float r = length(rest.xz);
	float water = clamp(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0);
	float edge = water*water;
	vec2 trace = vec2(2.0*UV.x+0.031*sin(9.4*UV.y),UV.y*1.27+0.13*brood.y);
	vec3 grain = texture(tissue,trace).rgb;
	if (!OUTPUT_IS_SRGB) {
		grain = sqrt(max(grain,vec3(0.0)));
	}
	float cell = smoothstep(0.16,0.73,dot(grain,vec3(0.36,0.45,0.19)));
	float vein = max(grain.r-grain.g,0.0);
	vec3 deep = mix(vec3(0.072,0.176,0.238),vec3(0.143,0.135,0.236),brood.y);
	vec3 ice = mix(vec3(0.30,0.63,0.69),vec3(0.40,0.54,0.73),brood.y);
	vec3 pearl = mix(vec3(0.79,0.78,0.71),vec3(0.96,0.69,0.47),brood.z);
	vec3 pigment;
	vec3 light;
	if (COLOR.r < 0.5) {
		// Four folded horseshoes in the mesoglea. Keep the inner ends
		// open toward the mouth, with a darker pocket under each arc.
		vec2 sac = abs(rest.xz)-vec2(0.142);
		sac += vec2(0.008*sin(3.0*angle),0.012*cos(5.0*angle))*smoothstep(0.04,0.12,r);
		sac += (grain.gb-0.38)*0.024;
		float lobe = length(sac)-0.089;
		float aperture = smoothstep(-0.074,0.015,sac.x+sac.y);
		float arc = thread(lobe,0.015+0.006*cell)*aperture*(0.62+0.38*cell);
		float fold = (1.0-smoothstep(-0.04,0.072,lobe));
		float pearl_eye = 1.0-smoothstep(0.014,0.048,r);
		float crown = 1.0-smoothstep(0.25,0.47,r);
		// Eight fluted canals divide into pairs above the scallops.
		float meridian = 8.0*angle+0.35*sin(2.8*rest.y);
		float fork = smoothstep(0.30,0.77,UV.y);
		float split = 1.68*fork+0.15*sin(11.6*UV.y)*fork;
		float central = thread(sin(0.5*meridian+0.13*grain.g),0.055);
		float branch = thread(abs(sin(0.5*meridian+0.13*grain.g))-sin(0.5*split),0.043);
		float canals = max(central*(1.0-0.64*fork),branch)*smoothstep(0.20,0.37,r);
		float rim = thread(UV.y-0.953,0.019);
		float belt = thread(UV.y-0.750,0.009);
		float node = thread(sin(8.0*angle),0.19)*thread(UV.y-0.902,0.033);
		float pulse = 0.5+0.5*cos(6.28*UV.y-t);
		float top = 1.0-smoothstep(1.00,1.13,UV.y);
		float glass = 0.034+0.53*cell+0.11*cos(meridian)+0.10*crown+0.055*pulse;
		float panes = smoothstep(0.12,0.84,cos(meridian+0.9*grain.g));
		float bands = smoothstep(0.27,0.68,UV.y)*(1.0-smoothstep(0.75,0.88,UV.y));
		float freckles = thread(sin(24.0*angle+sin(7.0*angle)),0.34);
		freckles *= thread(UV.y-0.60-0.042*sin(16.0*angle+1.4*grain.g),0.012);
		float moon = brood.z*(1.0-smoothstep(0.28,0.59,r));
		float corona = r-0.33+0.037*(cell-0.5);
		float halo = thread(corona,0.011)*brood.z;
		float rays = smoothstep(0.61,0.99,sin(39.0*angle+0.85*grain.g));
		rays *= (1.0-smoothstep(0.007,0.069,abs(corona)))*brood.z;
		rays *= 1.0-smoothstep(1.0,3.8,fwidth(39.0*angle));
		pigment = mix(deep,ice,clamp(glass,0.0,1.0));
		pigment *= (1.0-0.49*fold)*(1.0-0.53*smoothstep(0.61,0.73,UV.y));
		pigment *= (0.73+0.27*panes)*(1.0-0.64*moon);
		pigment += vec3(0.028,0.077,0.10)*bands*panes;
		pigment += vec3(0.47,0.19,0.21)*vein + ice*(0.25*canals+0.34*edge);
		pigment = mix(pigment,pearl,0.44*arc+0.31*pearl_eye);
		pigment += (0.23*rim+0.12*belt+0.35*node+0.34*freckles+0.30*halo)*pearl;
		light = ice*(0.045+0.095*cell+0.31*edge+canals*(0.14+0.21*pulse)+0.32*rim);
		light += pearl*(arc*(0.21+0.12*pulse)+0.34*pearl_eye+0.42*node+0.23*freckles+0.32*halo+0.28*rays);
		pigment *= 0.38+0.62*top;
		light *= top;
		ROUGHNESS = 0.35+0.20*cell+0.09*fold;
		SPECULAR = 0.22;
	} else {
		float taper = smoothstep(0.02,0.46,UV.y);
		float spine = 1.0-smoothstep(0.0,0.23,abs(UV.x-0.5));
		float fringe = COLOR.g;
		float sting = step(0.85,COLOR.r);
		float flash = 0.5+0.5*cos(10.0*UV.y-t+COLOR.b*TAU);
		pigment = mix(deep,ice,0.15+0.19*cell+0.22*fringe+0.17*sting+0.15*spine);
		pigment += pearl*(0.24*fringe+0.16*sting*flash);
		pigment *= 0.46+0.54*taper;
		light = ice*(0.14+0.19*edge+0.26*fringe+0.20*sting*flash)*taper;
		ROUGHNESS = 0.46+0.13*cell;
		SPECULAR = 0.21;
	}
	pigment = clamp(pigment,vec3(0.0),vec3(0.94));
	ALBEDO = OUTPUT_IS_SRGB ? 0.59*pigment : pigment*pigment;
	EMISSION = OUTPUT_IS_SRGB ? 0.72*light : 1.52*light*light;
}

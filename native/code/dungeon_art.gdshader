shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The fractures and growth lines are in world meters, including across
// joinery. The nacre shifts from blue to cold silver at grazing angles.
uniform sampler2D slate : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nacre : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tide : source_color = vec3(.39,.91,.83);
uniform float clock = 0.;
uniform float echo = 0.;
uniform float exposed = 0.;
varying vec3 surface;
varying vec3 axis;

void vertex() {
	// Alpha describes the suspension of the whole piece. Equal UV.x across
	// every facet of one droplet preserves its silhouette during movement.
	float phase = UV.x * 6.2831853;
	float drift = sin(1.48*clock+phase);
	if (COLOR.a > .85) {
		VERTEX.y += drift*.078 + echo*.074;
		VERTEX.x += .024*cos(.87*clock+phase);
	} else if (COLOR.a > .35) {
		float t = fract(.137*clock+UV.x);
		float lift = smoothstep(.0,.15,t)*(1.-smoothstep(.72,1.,t));
		VERTEX = mix(vec3(UV2,UV.y),VERTEX,lift);
		VERTEX.xy += vec2(.68*t+.12*drift,1.56*t);
		COLOR.b *= lift;
	}
	surface = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment() {
	vec3 n = normalize(axis);
	vec3 w = pow(abs(n),vec3(3.2));
	w /= max(.001,w.x+w.y+w.z);
	vec3 p = .79*surface;
	vec2 yz = vec2(p.z,p.y+.13*p.z);
	vec2 xz = p.xz;
	vec2 xy = vec2(p.x,p.y-.12*p.x);
	float mineral = dot(vec3(texture(slate,yz).g,texture(slate,xz).g,texture(slate,xy).g),w);
	float fault = texture(slate,vec2(p.x+.42*p.z,.33*p.y-.08*p.x)*2.71).r;
	float edge = pow(1.-clamp(abs(dot(NORMAL,VIEW)),.0,1.),2.);
	float shell = COLOR.r;
	float alloy = COLOR.g;
	float stria = surface.y*52.+surface.x*8.+p.z*13.+6.2*mineral;
	float curl = .5+.5*sin(stria)*clamp(1.0-fwidth(stria)*.49,.0,1.);
	float salt = smoothstep(.45,.84,mineral*.44+fault*.43+max(n.y,.0)*.24);
	float wet = 1.-smoothstep(-.36,1.08,surface.y+.28*fault);
	vec3 basalt = mix(vec3(.012,.024,.051),vec3(.039,.088,.112),mineral);
	vec3 pearl = mix(vec3(.211,.35,.42),vec3(.762,.854,.89),.37*curl+.41*salt+.21*edge);
	vec3 silver = mix(vec3(.177,.214,.218),vec3(.565,.584,.557),.61*fault+.39*edge);
	vec3 body = mix(mix(basalt,pearl,shell),silver,alloy);
	body *= (.57+.57*mineral+.32*salt)*(1.-.39*wet);
	vec3 interference = mix(vec3(.21,.42,.69),tide,.46+.34*curl);
	ALBEDO = body + .11*interference*edge*shell;
	METALLIC = alloy*.72;
	ROUGHNESS = clamp(.56-.23*shell-.17*alloy-.13*wet+.17*(fault-.5),.22,.71);
	SPECULAR = .43;
	vec2 tx = texture(nacre,yz*.68).rg*2.-1.;
	vec2 ty = texture(nacre,xz*.68).rg*2.-1.;
	vec2 tz = texture(nacre,xy*.68).rg*2.-1.;
	vec3 relief = vec3(.0,tx.y,tx.x)*w.x + vec3(ty.x,.0,ty.y)*w.y + vec3(tz,.0)*w.z;
	NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(relief,.0)).xyz*(.24-.15*shell));
	float pulse = .5+.5*cos(1.3*clock+surface.x*1.41+surface.y*2.7);
	float current = .43+.17*pulse+echo*(.41+.34*pulse)+exposed*.26;
	EMISSION = mix(tide,vec3(.69,.86,1.),.26*edge+.25*curl)*COLOR.b*current*1.47;
	EMISSION += edge*interference*(.046*shell+.035*alloy);
}

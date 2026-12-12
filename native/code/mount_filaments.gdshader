shader_type spatial;
render_mode cull_disabled, diffuse_burley, depth_draw_never, shadows_disabled;
uniform bool deep;
uniform bool ivory;
uniform bool pennant;
uniform sampler2D silk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 local_point;

void vertex() {
	local_point = VERTEX;
	if (pennant) {
		float age = UV.y;
		float current = 2.44*TIME - 7.*age + UV2.x;
		// Adjacent vertices on the two selvedges drift together.
		VERTEX.y += age*age*(.143*sin(current) + .038*cos(2.2*current));
		VERTEX.x += age*age*.093*cos(.81*current);
	} else if (ivory) {
		VERTEX.y += .028*sin(UV.x*PI)*UV.y*sin(TIME*2.7-5.7*UV.y+VERTEX.x*3.1);
	}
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
	float fiber_line = strand(fract(fiber+.5)-.5,.072,fwidth(fiber));
	float support = (1.-smoothstep(.10,.51,fwidth(web))) * (1.-smoothstep(.043,.29,fwidth(stem)));
	return vec3(frame*ends,filaments*ends*support,fiber_line*ends*(1.-smoothstep(.23,.64,fwidth(fiber))));
}

// The baked fins do not carry the stitched sail's UV chart. Recover
// a span and a reach in the wing's own plane, relative to the hinge.
vec2 fin_chart(vec3 point) {
	vec2 p = vec2(abs(point.x),point.z-.017);
	vec2 a = vec2(0.,.795);
	vec2 b = vec2(.647,.629);
	if (p.y*b.x < b.y*p.x) {
		a = b;
		b = vec2(1.944,-.421);
	}
	if (p.y*b.x < b.y*p.x) {
		a = b;
		b = vec2(.833,-.506);
	}
	if (p.y*b.x < b.y*p.x) {
		a = b;
		b = vec2(0.,-.94);
	}
	vec2 w = vec2(p.x*b.y-p.y*b.x,a.x*p.y-a.y*p.x)/(a.x*b.y-a.y*b.x);
	float u = clamp(w.y/max(.0001,w.x+w.y),0.,1.);
	float v = (w.x+w.y)/(1.-.17*sin(PI*u));
	return vec2(u,v);
}

void fragment() {
	vec3 flare = deep ? vec3(.066,.86,.54) : vec3(.31,.67,1.);
	if (pennant) {
		float t = clamp(UV.y,0.,1.);
		float u = UV.x*2.-1.;
		float phase = TIME*2.1 - t*18. + UV2.x;
		float edge = 1.-smoothstep(.72,1.,abs(u));
		float gold = strand(abs(u)-.65,.051,fwidth(u));
		float silk_thread = .52+.25*sin(phase+u*5.2)+.18*cos(u*21.-t*3.)*(1.-smoothstep(.04,.16,fwidth(u)));
		float vein = strand(u-.42*sin(phase*.43),.097,fwidth(u));
		EMISSION = flare*(.20+.36*silk_thread+.75*vein+gold*.55);
		ALBEDO = flare*.46;
		ALPHA = edge * (1.-smoothstep(.61,1.,t)) * (.56 + .32*vein + .10*gold);
	} else {
		vec2 chart = ivory ? UV : fin_chart(local_point);
		float t = clamp(chart.y,0.,1.);
		float across = max(0.,sin(chart.x*PI));
		float texture_vein = texture(silk,UV+vec2(abs(local_point.x),local_point.z)*.2).r;
		if (OUTPUT_IS_SRGB) texture_vein=pow(texture_vein,2.2);
		float vein = smoothstep(.044,.30,texture_vein);
		vec3 struts = ribs(chart,local_point);
		float ray = .79*struts.x+.46*struts.y+.22*struts.z;
		float edge = smoothstep(.80,1.,t);
		float contour = strand(chart.y-.912,.009,fwidth(chart.y));
		float thin_edge = strand(chart.y-.971,.004,fwidth(chart.y));
		float glance = 1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.);
		vec3 nacre = mix(vec3(.44,.80,.97),vec3(.39,.90,.70),.5+.5*cos(6.*glance+3.4*t+vein));
		vec3 shade = deep ? vec3(.003,.017,.024) : vec3(.015,.044,.116);
		vec3 teal = deep ? vec3(.064,.66,.48) : vec3(.16,.66,.74);
		vec3 tint = mix(shade,flare,(.13+.44*vein)*smoothstep(.04,.99,t)*(.4+.60*t));
		tint += teal*ray*.28 + nacre*(.225*contour+.16*thin_edge+.062*glance*t);
		ALBEDO = OUTPUT_IS_SRGB ? pow(tint,vec3(1./2.2)) : tint;
		EMISSION = flare*(.014+.084*edge)+nacre*(.063*contour+.052*thin_edge)+teal*ray*.105;
		BACKLIGHT = tint*.76;
		ALPHA = clamp(.94-across*(.105+.42*t)+.18*contour+.14*ray,.40,1.);
	}
	ROUGHNESS = .47;
	SPECULAR = .32;
}

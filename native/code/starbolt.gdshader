shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled, shadows_disabled;

instance uniform float elapsed = 0.;
instance uniform float charged = 0.;

// The same mesh carries the sidereal point, its straight ray and two
// helical wakes. Their clock is supplied by the combat simulation.
void vertex() {
	float t = elapsed * 1.7;
	float u = UV.x;
	float strand = UV2.x;
	vec4 eye = MODELVIEW_MATRIX * vec4(0.,0.,0.,1.);
	if (strand < .5) {
		eye.xy += VERTEX.xy * (1.61 + charged*.29);
	} else {
		float radius = step(1.5,strand) * (.175+.071*charged) * sin(3.14159*u);
		float a = strand*3.14159 + 7.8*u - t*14.;
		float length_z = min(22.*t,2.24+.74*charged);
		vec3 offset = vec3(cos(a)*radius,sin(a)*radius,u*length_z);
		eye += MODELVIEW_MATRIX * vec4(offset,0.);
		vec2 axis = MODELVIEW_MATRIX[2].xy;
		vec2 side = length(axis) < .001 ? vec2(1.,0.) : normalize(vec2(axis.y,-axis.x));
		float width = mix(.195,.082,step(1.5,strand)) * (1.12-.78*u);
		eye.xy += side * width * (UV.y*2.-1.);
	}
	POSITION = PROJECTION_MATRIX * eye;
}

void fragment() {
	vec3 sea = mix(vec3(.055,.34,.92),vec3(.11,.87,.64),charged);
	vec3 silver = vec3(1.56,1.88,2.14);
	vec2 p = UV*2.-1.;
	if (UV2.x < .5) {
		float r = length(p);
		float heart = exp(-53.*r*r);
		float rays = exp(-30.*abs(p.x)-4.5*abs(p.y)) + exp(-4.5*abs(p.x)-30.*abs(p.y));
		float curl = atan(p.y,p.x+.00001)*3.+r*13.-elapsed*19.;
		float streamer = (.23+.48*charged)*exp(-17.*abs(r-.37-.08*sin(curl)));
		ALBEDO = silver*(1.66*heart+.56*rays) + sea*(1.74*exp(-4.2*r)+streamer);
		ALPHA = 1.-smoothstep(.72,1.,r);
	} else {
		float edge = 1.-smoothstep(.0,.98,abs(p.y));
		float core = 1.-step(1.5,UV2.x);
		float streak = exp(-7.*abs(p.y));
		float pulse = .5+.5*cos(16.*UV.x-elapsed*49.);
		ALBEDO = mix(sea,silver,streak*(.39+.61*core))*(1.09+.41*pulse);
		ALPHA = edge * (1.-UV.x) * (.69+.2*core+.1*charged);
	}
}

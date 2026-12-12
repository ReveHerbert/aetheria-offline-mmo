shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;

// A miniature tide circles the open hand. Each streak trails a head moving
// in its own inclined orbital plane, above a dim cloud of scattered light.
varying float wake;
varying float kind;
void vertex() {
	kind = UV2.x;
	float t = TIME * 1.53;
	vec3 center = vec3(.034*sin(t*.71),.029*sin(t*1.17),.018*cos(t));
	float edge = UV.y;
	wake = 1.;
	if (kind < .5) {
		vec4 eye = MODELVIEW_MATRIX * vec4(center,1.);
		eye.xy += VERTEX.xy;
		POSITION = PROJECTION_MATRIX * eye;
	} else {
		float tilt = kind*1.16 + .28*sin(t*.45);
		float phase = t*(1.+.097*kind)+kind*2.39 - UV.x*4.8;
		float radius = (.135+.028*kind) * (1.-.16*sin(phase*2.));
		vec3 orbit = vec3(cos(phase),.57*sin(phase)*sin(tilt),sin(phase)*cos(tilt));
		vec4 eye = MODELVIEW_MATRIX * vec4(center + orbit*radius,1.);
		wake = (1.-UV.x)*(1.-UV.x);
		eye.y += edge * (.0019 + .008*wake);
		POSITION = PROJECTION_MATRIX * eye;
	}
}
void fragment() {
	vec2 p = UV*2.-1.;
	float d = length(p);
	if (kind < .5) {
		float core = exp(-d*d*415.);
		float haze = exp(-d*6.9);
		float spark = exp(-abs(p.x)*97.-abs(p.y)*7.) + exp(-abs(p.x)*10.-abs(p.y)*151.);
		float tide = sin(atan(p.y,p.x) * 3. - TIME*2.3 + d*17.);
		ALBEDO = vec3(.064,.63,.74)*haze*(.8+.28*tide) + vec3(.57,1.4,1.23)*(1.97*core + .55*spark);
		ALPHA = 1.-smoothstep(.72,1.,d);
	} else {
		ALBEDO = mix(vec3(.12,.59,.78),vec3(.59,1.54,1.12),wake);
		ALPHA = .67 * wake * (1.-smoothstep(.16,1.,abs(UV.y)));
	}
}

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

varying float opacity;

void vertex() {
	float seed = UV2.x * 91.;
	float age = fract(TIME * (.047 + UV2.y*.066) + UV2.x);
	float phase = seed + age * 19.;
	VERTEX.y = 7. * (1.-age) + .17*sin(phase);
	VERTEX.x += 8.*age + .57*sin(TIME*.81 + VERTEX.z*.4) + .17*cos(phase);
	VERTEX.z += 1.65*age + .32*cos(phase*.64);
	vec4 eye = MODELVIEW_MATRIX * vec4(VERTEX, 1.);
	float size = .009 + .027*pow(UV2.y, 3.);
	eye.xy += size * vec2(UV.x + .21*UV.y, UV.y*(.69+.22*sin(phase*1.72)));
	POSITION = PROJECTION_MATRIX * eye;
	opacity = (.59 + .26*sin(phase*2.7)) * smoothstep(.0,.14,age) * (1.-smoothstep(.87,1.,age));
}

void fragment() {
	ALBEDO = vec3(.6,.76,.89);
	ALPHA = opacity * (1. - smoothstep(.1,1.,length(UV)));
}

shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;

varying float life;

void vertex() {
	vec2 size = COLOR.rg*2.;
	vec2 corner = UV - .5;
	float seed = UV2.y;
	life = 1.;
	if (UV2.x < .5) {
		corner.y = UV.y;
		size.y *= .94 + .105*sin(seed + TIME*8.) + .061*sin(seed*3.1 + TIME*13.4);
		corner.x += UV.y * (.12 + .085*sin(seed+TIME*4.2));
	} else if (UV2.x > 1.5) {
		float age = fract(.16*seed + TIME*(.39 + .081*sin(seed)));
		VERTEX.x += .44*age*age + .085*sin(9.*age+seed);
		VERTEX.y += age*(1.17+.58*sin(seed));
		VERTEX.z += .14*cos(8.*age+seed);
		life = smoothstep(.18,.31,age) * (1.-smoothstep(.48,.98,age));
	}
	vec4 eye = MODELVIEW_MATRIX * vec4(VERTEX, 1.);
	eye.xy += corner * size;
	POSITION = PROJECTION_MATRIX * eye;
}

void fragment() {
	vec2 q = UV*2.-1.;
	float seed = UV2.y;
	if (UV2.x < .5) {
		float h = clamp(UV.y,0.,1.);
		float phase = TIME*9. + seed - h*7.;
		float bend = (.135*sin(phase) + .061*sin(phase*1.72))*h;
		float envelope = pow(max(.0, sin(pow(h,.58)*3.14159)),.87) * (.93-.27*h);
		float center = abs(q.x + bend) / max(.002,envelope);
		float edge = 1.-smoothstep(.44,1.,center);
		float core = (1.-smoothstep(.12,.67,center)) * (1.-smoothstep(.12,.84,h));
		ALBEDO = mix(vec3(1.32,.44,.091), vec3(3.1,2.26,1.21), core);
		ALPHA = edge * smoothstep(.0,.09,h) * (1.-smoothstep(.57,1.,h));
	} else if (UV2.x < 1.5) {
		ALBEDO = vec3(.91,.34,.058);
		ALPHA = .29 * pow(1.-min(length(q),1.), 3.);
	} else {
		ALBEDO = vec3(3.1,.92,.19);
		ALPHA = life * (1.-smoothstep(.0,1.,length(q)));
	}
}

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D currents : repeat_enable, filter_linear_mipmap;

void vertex() {
	float stream = VERTEX.x-.46*TIME;
	float swell = sin(stream*1.6+UV2.x) + .52*cos(stream*2.85+.22*TIME+UV2.x);
	VERTEX.y += UV2.y*(.126*swell+.048*sin(stream*4.2+UV2.x));
	VERTEX.z += .14*swell;
}

void fragment() {
	vec2 st = vec2(UV.x*.38 - TIME*.018,UV.y*.1 + UV2.x*.32);
	float drift = texture(currents,st).r;
	float curl = texture(currents,st*2.67 + vec2(TIME*.006,drift*.091)).r;
	float edge = smoothstep(.0,.32,UV.x) * (1.-smoothstep(.61,1.,UV.x));
	float folded = UV.y-.5 + (drift-.5)*.49 + (curl-.5)*.21;
	float braid = exp(-folded*folded*97.) + .53*exp(-folded*folded*21.);
	float softness = smoothstep(.0,.24,UV.y)*(1.-smoothstep(.74,1.,UV.y));
	ALBEDO = mix(vec3(.082,.29,.45),vec3(.14,.72,.53),smoothstep(.19,.73,drift));
	ALPHA = .29 * edge * softness * braid * smoothstep(.24,.81,curl*.62+drift*.38);
}

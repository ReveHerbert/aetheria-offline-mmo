shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

instance uniform float elapsed : hint_range(0.0, 1.0) = 0.0;
uniform vec3 silver : source_color = vec3(.82, .91, 1.);
uniform vec3 deep_blue : source_color = vec3(.21, .53, .88);

void fragment() {
	vec2 p = UV * 2. - 1.;
	float r = length(p);
	float a = atan(p.y, p.x + .00001);
	float front = .19 + .79 * (1. - pow(1. - elapsed, 3.1));
	float warp = .028 * sin(7. * a + 1.) + .019 * sin(11. * a);
	float distance_to_front = abs(r - front * (1. + warp));
	float metal = pow(.5 + .5 * cos(a * 5. + .8 * sin(9. * a)), 2.);
	float rim = exp(-distance_to_front * 58.) * (.18 + .82 * metal);
	// Four tapering rays share the sight bearings on the descending dial.
	float sight = abs(sin(2.*(a+1.11)));
	float rays = exp(-sight*r*29.) * (1.-smoothstep(.10,.74,r))
			* (1.-smoothstep(front-.07,front,r)) * (1.-smoothstep(.03,.55,elapsed));
	float core = exp(-r * 9. - elapsed * 8.);
	// Hairline fractures vary in reach and fork as they pass through the stone.
	float branches = pow(.5 + .5 * cos(a * 14. + 2.8 * r + 1.15 * sin(6. * a + 13. * r)), 25.);
	float cracks = branches * smoothstep(.08, .23, r) * (1. - smoothstep(.32, .91, r));
	cracks *= 1. - smoothstep(front - .10, front, r);
	float fade = 1. - smoothstep(.20, 1., elapsed);
	float opacity = (core + .78 * rim + .62 * cracks + .66*rays) * fade;
	ALBEDO = mix(deep_blue, silver, clamp(core + rim + rays + cracks * (1. - elapsed), 0., 1.));
	EMISSION = ALBEDO * (.54 * core + .31 * rim + .56*rays) + vec3(.03,.41,.42)*cracks;
	ALPHA = clamp(opacity, 0., .84);
}

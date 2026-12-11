shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

instance uniform float inhale : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D opaque_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 deep_ice : source_color = vec3(.34, .49, .56);
uniform vec3 cut_silver : source_color = vec3(.72, .85, .86);
uniform vec3 danger_edge : source_color = vec3(.78, .57, .41);
varying float floor_y;

void vertex() {
	floor_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float depth = texture(opaque_depth, SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ndc.z = depth * 2.0 - 1.0;
	#endif
	vec4 point = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float ground = (INV_VIEW_MATRIX * vec4(point.xyz / max(point.w,.00001),1.0)).y;
	if (ground < floor_y - .30) { discard; }

	float flank = abs(UV.x * 2. - 1.);
	float aa = max(fwidth(flank), .004);
	float lip = smoothstep(.96-aa, .976, flank) * (1.-smoothstep(.992,1.+aa,flank));
	float z = UV.y * 25.4;
	// Fine chevron-shaped frost cracks draw inward as the dragon inhales.
	float branch = abs(fract(z * 1.22 + flank * 1.07 + .075*sin(8.*flank+z))-.5);
	float veins = (1.-smoothstep(.015,.048+fwidth(z),branch)) * smoothstep(.29,.84,flank);
	float moving = .5 + .5*cos(z*2.9 + inhale*10.0 + flank*2.6);
	float lattice = veins * (.34+.66*moving);
	float end_fade = smoothstep(.0,.010,UV.y)*smoothstep(.0,.014,1.-UV.y);
	vec3 color = mix(deep_ice,cut_silver,lattice);
	color = mix(color,danger_edge,lip * (.68+.28*inhale));
	ALBEDO = color;
	ALPHA = (.095+.065*inhale + .42*lattice + (.62+.14*inhale)*lip) * end_fade;
}

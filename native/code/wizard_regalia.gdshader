shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brocade : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform int surface_kind = 3;
varying vec3 local_point;
varying vec3 local_normal;

void vertex() {
	local_point = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	vec2 textile_uv = vec2(local_point.x + local_point.z * 0.62, local_point.y - local_point.z * 0.27);
	float grain = dot(texture(weave, textile_uv * 8.5).rgb, vec3(0.25, 0.55, 0.2));
	// The dyes belong to the garment. The sampled yarn alters their value
	// within a narrow range, preserving both the black cloth and pale linen.
	if (surface_kind == 3) {
		vec2 threads = textile_uv * vec2(430., 340.);
		vec2 footprint = fwidth(threads);
		vec2 filtered = 1. - smoothstep(vec2(.20), vec2(.85), footprint);
		vec2 warp_weft = cos(fract(threads) * 6.28318) * filtered;
		// Project the cloth from three axes so the repeat keeps its width
		// around the shoulders, the raised collar and the back of the cape.
		vec3 weight = pow(abs(normalize(local_normal)),vec3(6.));
		weight /= max(dot(weight,vec3(1.)),.001);
		vec3 p = local_point * 1.15;
		vec3 thread = texture(brocade,vec2(p.z,-p.y)+.5).rgb * weight.x;
		thread += texture(brocade,p.xz+.5).rgb * weight.y;
		thread += texture(brocade,vec2(p.x,-p.y)+.5).rgb * weight.z;
		float glint = smoothstep(.08,.38,dot(thread,vec3(.25,.55,.2)));
		vec3 cloth = mix(COLOR.rgb * .72,thread, .79);
		ALBEDO = cloth * (.95 + grain * .23 + .035 * (warp_weft.x + warp_weft.y));
		ROUGHNESS = .91 - .22 * glint;
		SPECULAR = .20 + .13 * glint;
	} else if (surface_kind == 2) {
		ALBEDO = COLOR.rgb * (.76 + .51 * grain);
		METALLIC = .55;
		ROUGHNESS = .41 + .18 * (1. - grain);
		SPECULAR = .43;
	} else {
		ALBEDO = COLOR.rgb * (.96 + grain * .13);
		ROUGHNESS = .77;
		SPECULAR = .24;
	}
}

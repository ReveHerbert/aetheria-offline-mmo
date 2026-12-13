shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_schlick_ggx;

// Keep vertices locked to the copper tracery carried by the wing joint.
uniform sampler2D tissue : filter_linear_mipmap,repeat_enable;
uniform int livery = 0;

void fragment() {
	vec3 pane = pow(max(COLOR.rgb,vec3(.001)), vec3(2.2));
	vec3 nacre = vec3(1.,.55,.18);
	if (livery==1) {
		nacre = vec3(.69,.76,1.);
		pane = mix(pane, pane.gbr*vec3(.73,.88,1.08),.28);
	} else if (livery==2) {
		nacre = vec3(.36,.93,.62);
		pane = mix(pane, pane.brg*vec3(.59,1.12,.84),.31);
	}
	float grain = texture(tissue,vec2(UV.x*3.1,UV.y*1.93)).r;
	float rim = pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	float swirl = sin(17.*UV.x+5.6*UV.y-1.11*TIME+1.6*grain);
	float glint = smoothstep(.84,1.,swirl);
	vec3 glaze = pane*(.83+.18*grain);
	ALBEDO = OUTPUT_IS_SRGB ? pow(glaze,vec3(.454545)) : glaze;
	EMISSION = pane*(.41+.14*grain+.14*glint) + nacre*(.09*rim+.013*glint);
	METALLIC = .095;
	SPECULAR = .51;
	ROUGHNESS = .18+.14*grain;
	ALPHA = clamp(COLOR.a+.12*rim,.45,.97);
}

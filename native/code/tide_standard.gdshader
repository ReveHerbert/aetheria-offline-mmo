shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D silk : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D threads : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

void vertex() {
	float hang = UV.y;
	float phase = TIME * 1.65 + MODEL_MATRIX[3].x * 1.2 - hang * 4.1;
	float billow = sin(phase + 2.7 * UV.x) + 0.37 * sin(2.4 * phase + 4.2 * UV.x);
	VERTEX.z += hang * hang * (0.13 + 0.086 * billow);
	VERTEX.x += hang * hang * (0.065 * cos(phase) + 0.065);
}

void fragment() {
	vec3 silk_color = texture(silk, UV).rgb;
	float brocade = smoothstep(0.038,0.27,silk_color.g);
	float yarn = texture(threads,UV * vec2(5.,8.)).x;
	ALBEDO = silk_color * (1.22 + 1.4 * yarn);
	METALLIC = brocade * 0.41;
	ROUGHNESS = mix(.91,.53,brocade);
	SPECULAR = mix(.2,.41,brocade);
	RIM = .23;
	RIM_TINT = .72;
}

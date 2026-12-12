shader_type spatial;
render_mode cull_disabled;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 tile = UV * 0.68;
	vec3 slab = texture(stone, tile).rgb;
	vec3 normals = texture(relief, tile).rgb;
	// Shallow sheets collect between irregular beds of stone.
	float low = texture(grain, p * vec2(0.055, 0.08)).g;
	float fissure = texture(grain, vec2(p.x + p.y * 0.36, p.y) * vec2(0.20, 0.033)).g;
	float basin = smoothstep(0.48, 0.70, low * 0.68 + fissure * 0.32);
	float film = basin * smoothstep(-0.15, -0.02, world_pos.y);
	vec2 ripple = vec2(sin(p.y * 8.0 + p.x + TIME * 1.2), cos(p.x * 6.0 - p.y * 3.0 - TIME));
	ALBEDO = slab * COLOR.rgb * mix(1.7, 0.96, film);
	NORMAL_MAP = mix(normals, vec3(0.5 + ripple * 0.012, 1.0), film * 0.88);
	NORMAL_MAP_DEPTH = 0.71;
	ROUGHNESS = mix(0.78, 0.18, film);
	METALLIC = 0.08;
	SPECULAR = mix(0.38, 0.72, film);
}

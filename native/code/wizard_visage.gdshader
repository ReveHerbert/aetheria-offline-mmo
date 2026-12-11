shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D face_atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 skull;

void vertex() {
	skull = VERTEX;
}

void fragment() {
	// Each quadrant is a registered frontal study. The unpainted vertex tone
	// carries over the temples, scalp and back of the skull.
	vec2 tile = fract(UV * 2.0);
	float front = smoothstep(0.018, 0.073, skull.z);
	front *= 1.0 - smoothstep(0.236, 0.254, skull.y);
	front *= smoothstep(0.014, 0.032, skull.y);
	float side = smoothstep(0.015, 0.11, min(tile.x, 1.0 - tile.x));
	vec3 paint = texture(face_atlas, UV).rgb;
	vec3 natural = COLOR.rgb;
	float weight = 0.85 * front * side;
	// The eyes and lips share the paint with the surrounding creases and each
	// retains a fitted curved surface that catches the studio or world light.
	float oil = (1.0 - smoothstep(0.005, 0.050, abs(skull.x))) * smoothstep(0.11, 0.15, skull.y);
	float cornea = 1.0 - smoothstep(0.60, 1.0, length(vec2((abs(skull.x)-0.040)/0.019,(skull.y-0.188)/0.0065)));
	ALBEDO = mix(natural, paint, weight);
	ROUGHNESS = 0.78 - 0.10 * oil - 0.36 * cornea;
	SPECULAR = 0.22 + 0.08 * cornea;
}

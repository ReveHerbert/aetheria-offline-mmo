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
	if (OUTPUT_IS_SRGB) {
		paint = pow(paint,vec3(2.2));
	}
	float weight = 0.85 * front * side;
	// The eyes and lips share the paint with the surrounding creases and each
	// retains a fitted curved surface that catches the studio or world light.
	float oil = (1.0 - smoothstep(0.005, 0.050, abs(skull.x))) * smoothstep(0.11, 0.15, skull.y);
	// Use the registered eye line to account for each head's height and
	// width. Only the front surface gets a tear film and recessed orbits.
	vec2 eye = vec2(abs(tile.x-.5)-.20,tile.y-.28);
	float cornea = front * (1.-smoothstep(.59,1.,length(eye/vec2(.097,.031))));
	float socket = front * (1.-smoothstep(.26,1.,length(eye/vec2(.18,.115))));
	float cheek = front * (1.-smoothstep(.0,1.,length((eye-vec2(.073,.168))/vec2(.192,.156))));
	// Preserve the modeled iris and pupil even when the atlas is filtered
	// across the whites, especially for oblique views in the atelier.
	float iris = 1.-smoothstep(.028,.046,max(COLOR.r,COLOR.g));
	vec3 skin = mix(COLOR.rgb,paint,weight*(1.-cornea*(.31+.61*iris)));
	skin *= mix(vec3(1.),vec3(1.055,.974,.961),cheek);
	skin *= 1.-.25*socket;
	ALBEDO = OUTPUT_IS_SRGB ? pow(skin,vec3(1./2.2)) : skin;
	AO = 1.-.22*socket;
	ROUGHNESS = mix(.76-.095*oil,.31,cornea);
	SPECULAR = .215 + .12*cornea;
}

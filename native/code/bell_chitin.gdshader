shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D hide : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 pigment = vec3(1.05, 1.16, 1.17);
uniform float rough : hint_range(0.0,1.0) = 0.53;
uniform float deposit = 0.0;
varying vec3 surface_pos;
varying vec3 axis_weight;

void vertex() {
	surface_pos = VERTEX * 0.75;
	axis_weight = pow(abs(NORMAL), vec3(5.0));
}

void fragment() {
	vec3 w = axis_weight / max(dot(axis_weight,vec3(1.0)), 0.0001);
	// Local projection keeps the shell markings attached to each moving limb.
	vec3 sample_color = texture(hide, surface_pos.zy + vec2(.23,.18)).rgb * w.x
		+ texture(hide, surface_pos.xz).rgb * w.y
		+ texture(hide, surface_pos.xy + vec2(.31,.43)).rgb * w.z;
	float grain = dot(sample_color, vec3(.24,.62,.14));
	float lifted_edge = clamp(dot(COLOR.rgb,vec3(.21,.72,.07))*1.65, 0.0, .45);
	vec3 chitin = mix(sample_color, vec3(grain), 0.46) * pigment;
	ALBEDO = chitin * (1.32 + lifted_edge * 2.4) + lifted_edge * (grain + .025)
		+ vec3(.20,.183,.143) * deposit * (.48+grain);
	ROUGHNESS = clamp(rough + grain*.64 - lifted_edge*.14, .26, .92);
	SPECULAR = .37;
	// Convert the photographed pits into shallow relief in view space.
	vec3 dp_x = dFdx(VERTEX), dp_y = dFdy(VERTEX);
	vec3 u = cross(dp_y,NORMAL), v = cross(NORMAL,dp_x);
	float determinant = dot(dp_x,u);
	float height = sqrt(max(grain,0.0)) * .024;
	vec3 slope = sign(determinant) * (dFdx(height)*u + dFdy(height)*v);
	NORMAL = normalize(max(abs(determinant),.0000001)*NORMAL - slope);
}

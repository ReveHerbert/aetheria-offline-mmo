shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D hide : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 pigment = vec3(1.05, 1.16, 1.17);
uniform float rough : hint_range(0.0,1.0) = 0.53;
uniform float deposit = 0.0;
uniform int warden_tissue = 0;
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
	if (warden_tissue != 0) {
		// Treat the scan as relief and pigment density. White minerals in the
		// source photograph do not turn an entire black shell into calcite.
		float linear_grain = OUTPUT_IS_SRGB ? pow(max(grain, 0.0), 2.2) : grain;
		float grain_band = smoothstep(0.010, 0.105, linear_grain);
		vec3 vertex_tint = COLOR.rgb;
		float plate_value = dot(vertex_tint, vec3(0.21, 0.72, 0.07));
		float rim = smoothstep(0.06, 0.23, plate_value);
		vec3 surface_color = mix(vec3(0.020, 0.040, 0.049), vec3(0.063, 0.113, 0.122), rim);
		surface_color *= mix(0.72, 1.18, grain_band);
		ROUGHNESS = mix(0.64, 0.53, rim) + 0.055 * grain_band;
		SPECULAR = 0.13;
		if (warden_tissue == 6) {
			surface_color = vec3(0.008, 0.013, 0.016) * mix(0.83, 1.22, grain_band);
			ROUGHNESS = 0.85;
			SPECULAR = 0.065;
		} else if (warden_tissue == 8) {
			surface_color = mix(vec3(0.10, 0.108, 0.104), vec3(0.214, 0.219, 0.199), grain_band);
			ROUGHNESS = 0.72;
			SPECULAR = 0.105;
		} else if (warden_tissue == 9) {
			// Mineral bloom on the median shield and the crowns of the chelae.
			surface_color = mix(vec3(0.065, 0.107, 0.108), vec3(0.142, 0.182, 0.170), grain_band);
			ROUGHNESS = 0.61;
			SPECULAR = 0.15;
		} else if (warden_tissue == 10) {
			// These are narrow sculpted edges of the gill, frontal and keel plates.
			surface_color = mix(vec3(0.129, 0.166, 0.156), vec3(0.227, 0.259, 0.221), grain_band);
			ROUGHNESS = 0.67;
			SPECULAR = 0.12;
		}
		// Forward+ lights linear color. The desktop compatibility pass
		// lights in display space, where the direct moon contributes much
		// more to dark paint and the wet sheen needs a lower response.
		ALBEDO = OUTPUT_IS_SRGB ? pow(surface_color, vec3(0.78)) : surface_color;
	}
	// Convert the photographed pits into shallow relief in view space.
	vec3 dp_x = dFdx(VERTEX), dp_y = dFdy(VERTEX);
	vec3 u = cross(dp_y,NORMAL), v = cross(NORMAL,dp_x);
	float determinant = dot(dp_x,u);
	float height = sqrt(max(grain,0.0)) * .024;
	vec3 slope = sign(determinant) * (dFdx(height)*u + dFdy(height)*v);
	NORMAL = normalize(max(abs(determinant),.0000001)*NORMAL - slope);
}

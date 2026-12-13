shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D slate : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D salt : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local_p;
varying vec3 local_eye;

void vertex() {
	local_p = VERTEX;
	local_eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.)).xyz;
}

void fragment() {
	vec3 p = local_p;
	float finish_id = UV.x;
	// A tangent to the circular envelope separates either camera from
	// scenery on its own side. Only distant geometry uses this rejection.
	if (finish_id < 2.5 && dot(local_eye.xz - p.xz, p.xz) > 0.) {
		discard;
	}
	vec2 chart = p.xz + p.y * vec2(.37, -.81);
	float grain = texture(slate, chart * vec2(.34, .58)).r;
	float wear = texture(salt, chart * vec2(.82, .37) + .043 * grain).g;
	float green = smoothstep(.47, .66, .72 * grain + .38 * wear);
	float fleck = smoothstep(.34, .75, wear);
	vec3 bronze = mix(vec3(.43,.285,.119), vec3(.118,.228,.201), green * .81);
	vec3 basalt = mix(vec3(.052,.09,.148), vec3(.167,.248,.313), grain + .27 * fleck);
	vec3 waterlight = vec3(.14,.79,.78);
	float rough = .74;
	float metal = .08;
	vec3 glow = vec3(0.);
	vec3 base = basalt;
	if (finish_id > 2.5) {
		// Inlays are deliberately darker than skills and capture indicators.
		float chip = smoothstep(.15,.43,grain * .45 + wear * .55);
		base = mix(vec3(.08,.105,.127), bronze * .78, chip);
		if (finish_id > 3.5) {
			base = waterlight * .31;
			glow = waterlight * .086;
		} else {
			glow = bronze * .082 * chip;
		}
		rough = .56;
		metal = .34;
	} else if (finish_id > 1.5) {
		float pulse = .9 + .1 * sin(TIME * 1.41 + p.y * .64 + p.x * .31);
		base = waterlight * .62;
		glow = waterlight * pulse * (.72 + .68 * fleck);
		rough = .29;
	} else if (finish_id > .5) {
		base = bronze;
		rough = .32 + .26 * green;
		metal = .62;
	} else {
		float bed = p.y * 1.83 + .055 * (grain - .48);
		float seam = smoothstep(.42, .5, abs(fract(bed) - .5));
		float tide = 1. - smoothstep(-1.32,.16,p.y + .22 * grain);
		base *= (1. - .32 * seam) * (1. - .44 * tide);
		base += vec3(.039,.071,.089) * fleck;
		rough -= .31 * tide;
	}
	NORMAL = dot(NORMAL, VIEW) < 0. ? -NORMAL : NORMAL;
	ALBEDO = OUTPUT_IS_SRGB ? sqrt(base) : base;
	METALLIC = metal;
	ROUGHNESS = rough;
	EMISSION = glow;
}

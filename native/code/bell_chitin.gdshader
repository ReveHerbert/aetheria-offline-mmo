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

// Measure coverage in periods before wrapping. Suppress grooves as they
// approach two pixels a cycle, including on the foreshortened chelae.
float etch(float phase, float half_width) {
	float px = max(fwidth(phase), .0001);
	float dist = abs(fract(phase + .5) - .5);
	float coverage = 1.0 - smoothstep(max(0.0, half_width - .5*px), half_width + .5*px, dist);
	return coverage * min(1.0, 2.0*half_width/px) * (1.0 - smoothstep(.19,.46,px));
}

void fragment() {
	vec3 w = axis_weight / max(dot(axis_weight,vec3(1.0)), 0.0001);
	// Local projection keeps the shell markings attached to each moving limb.
	vec3 sample_color = texture(hide, surface_pos.zy + vec2(.23,.18)).rgb * w.x
		+ texture(hide, surface_pos.xz).rgb * w.y
		+ texture(hide, surface_pos.xy + vec2(.31,.43)).rgb * w.z;
	float grain = dot(sample_color, vec3(.24,.62,.14));
	float lifted_edge = clamp(dot(COLOR.rgb,vec3(.21,.72,.07))*1.65, 0.0, .45);
	float height = sqrt(max(grain,0.0)) * .024;
	float pearl = 0.0;
	CLEARCOAT = 0.0;
	CLEARCOAT_ROUGHNESS = .55;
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
	} else {
		vec3 p = surface_pos / .75;
		float tone = OUTPUT_IS_SRGB ? pow(max(grain,0.0),2.2) : grain;
		float patina = smoothstep(.007,.081,tone);
		float salt = smoothstep(.058,.223,tone);
		// In the baked shell a high roughness marks either flexible joints
		// or calcareous growth. Only the latter carries mineral deposits.
		float chalk = smoothstep(.1,.8,deposit);
		float armour = 1.0 - smoothstep(.51,.66,rough)*(1.0-chalk);
		float crusher = smoothstep(.32,.68,pigment.x-pigment.z)*(1.0-chalk);
		float wear = smoothstep(.093,.39,lifted_edge);
		// Growth spreads from the paired gill chambers. Old edges fork
		// around the median suture and are broken where calcite flakes off.
		float wing = sqrt(p.x*p.x+.0036);
		vec2 lobe = vec2((wing-.29)*.87, p.z-.29+.21*wing);
		float age = length(lobe) + .21*p.y + .023*sin(13.0*p.z + wing*5.0);
		float flow = sin(11.0*wing - 6.0*p.z + 4.0*p.y);
		float course = age*5.8 + .11*flow + .067*(patina-.5);
		float chip = smoothstep(.42,.91,.72*salt + .33*flow + .19*wear);
		float furrow = etch(course,.053)*(1.0-.82*chip);
		float ridge = etch(course-.115,.076)*(1.0-chip);
		float comb = etch(3.0*course+.16*flow,.046);
		float scar_pos = 6.8*p.x - 3.2*p.z + 1.9*p.y + .33*sin(5.4*p.z+2.7*wing);
		float scrape = (etch(scar_pos,.026) + .47*etch(scar_pos+.087+.11*p.z,.014))
			* smoothstep(.22,.82,.39*patina + .57*sin(9.2*p.z+5.0*p.x)) * (.26+.74*wear);
		float stain = smoothstep(.24,.86,.46 - .35*flow + .36*(.38-patina));
		vec3 blue = mix(vec3(.012,.036,.064), vec3(.041,.122,.143),patina);
		blue = mix(blue,vec3(.014,.075,.069),.48*stain);
		blue = mix(blue,vec3(.025,.056,.102) + vec3(.047,.079,.102)*patina,crusher*.86);
		blue *= .82 + .40*wear + .25*ridge - .51*furrow;
		vec3 shell = blue + vec3(.047,.078,.084)*(salt+.49*comb);
		shell = mix(shell,vec3(.135,.226,.237)+.086*patina,.52*wear);
		shell = mix(shell,vec3(.19,.255,.261)*(.65+.57*patina),chalk);
		shell += vec3(.13,.21,.23)*(.57*chip+scrape);
		shell = mix(vec3(.009,.021,.029)*(.73+.66*patina),shell,armour);
		ALBEDO = OUTPUT_IS_SRGB ? pow(shell,vec3(.78)) : shell;
		pearl = armour*(.21+.53*wear+.26*ridge)*(1.0-.62*chalk);
		ROUGHNESS = clamp(rough+.091*stain+.083*furrow+.046*chip-.127*pearl-.093*scrape,.30,.87);
		SPECULAR = mix(.115,.286,armour)-.096*chalk;
		CLEARCOAT = .19*pearl;
		CLEARCOAT_ROUGHNESS = .42;
		height = .011*sqrt(max(tone,0.0)) + armour*(.0038*ridge-.0031*furrow
			+.0007*comb-.0024*chip-.0010*scrape);
	}
	// Convert the photographed pits into shallow relief in view space.
	vec3 dp_x = dFdx(VERTEX), dp_y = dFdy(VERTEX);
	vec3 u = cross(dp_y,NORMAL), v = cross(NORMAL,dp_x);
	float determinant = dot(dp_x,u);
	vec3 slope = sign(determinant) * (dFdx(height)*u + dFdy(height)*v);
	float area = max(abs(determinant),.0000001);
	float scale = warden_tissue == 0 ? max(area,length(slope)*1.6) : area;
	NORMAL = normalize(scale*NORMAL - slope);
	if (warden_tissue == 0) {
		float glancing = 1.0 - clamp(dot(NORMAL,VIEW),0.0,1.0);
		ALBEDO += vec3(.042,.114,.11)*pearl*glancing*glancing;
	}
}

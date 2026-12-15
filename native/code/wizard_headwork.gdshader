shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform int kind = 0;
uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 surface_point;
varying vec3 surface_normal;

void vertex() {
	// The hair cap stops one ring short of the pole. Bring the last
	// row together over the crown, clear of the separate cropped curls.
	if (kind == 0 && UV.x <= 1.001 && VERTEX.y > .324 && UV.y < .01) {
		VERTEX.xz = vec2(0.,-.014);
		VERTEX.y += .003;
		NORMAL = vec3(0.,1.,0.);
	}
	// The four linen wraps must bridge the nose, including the lowest
	// edge. A gradual lift keeps them in contact at the temples.
	if (kind == 1) {
		float wrap = smoothstep(.081,.102,VERTEX.z)*(1.-smoothstep(.220,.232,VERTEX.y));
		float lift = wrap*(1.-smoothstep(.003,.034,abs(VERTEX.x)));
		VERTEX.z += lift*mix(.013,.004,smoothstep(.165,.202,VERTEX.y));
	}
	surface_point = VERTEX;
	surface_normal = NORMAL;
}

float stroke(float cycles) {
	float visible = 1.0 - smoothstep(0.13, 0.50, fwidth(cycles));
	return visible * cos(cycles * TAU);
}

float hair_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 t = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	vec4 seeds = dot(cell, vec2(17.27, 71.19)) + vec4(0.0, 17.27, 71.19, 88.46);
	vec4 corners = fract(sin(seeds) * 4371.31);
	return mix(mix(corners.x, corners.y, t.x), mix(corners.z, corners.w, t.x), t.y);
}

// Limit the strongest dye without flattening the differences between locks.
// The baked vertex colors are linear on both rendering paths.
vec3 pigment(vec3 linear_color) {
	vec3 dye = pow(clamp(linear_color,vec3(0.),vec3(1.)),vec3(1./2.2));
	float peak = max(dye.r,max(dye.g,dye.b));
	float excess = max(peak-.365,0.);
	return dye*(1.-excess*excess/((excess+.265)*max(.001,peak)));
}

float seam(float distance_to_line, float width) {
	float pixel = max(.0001, fwidth(distance_to_line));
	return (1.-smoothstep(.42*width, width+.48*pixel, abs(distance_to_line)))
			* min(1.,1.4*width/pixel);
}

void fragment() {
	vec3 p = surface_point;
	vec3 dye = pigment(COLOR.rgb);
	if (kind == 0) {
		// Each shell has its own UV interval. The root is at 1 in the
		// baked V coordinate. Small openings expose the actual skin below.
		float band = 2.0 * floor(UV.x * 0.5);
		vec2 chart = vec2(UV.x - band, 1.0 - UV.y);
		float angle = atan(p.x, p.z + 0.018 + .000001);
		vec2 grain = vec2(angle * 0.09, p.y);
		float variation = hair_noise(grain * 113.0);
		float grain_width = max(fwidth(grain.x), fwidth(grain.y));
		// Loose fibers resolve only in portrait view. Blend to a continuous
		// coat when one pixel covers several strands.
		variation = mix(variation, .5, smoothstep(.003,.011,grain_width));
		float fine = mix(hair_noise(grain * 478.0), 0.5, smoothstep(0.0007, 0.0022, grain_width));
		if (band >= 2.0 && band <= 6.0) {
			float edge = chart.y;
			if (band >= 4.0) {
				edge = min(edge, 5.0 * min(chart.x, 1.0 - chart.x));
				edge = min(edge, (1.0 - chart.y) * 1.6);
			}
			float feather = band == 4.0 ? 0.17 : 0.075;
			if (edge < feather * (0.36 * variation + 0.64 * fine)) {
				discard;
			}
		}
		float fibers;
		float value;
		if (band == 2.0 || band == 4.0 || band == 8.0) {
			// Closely cropped hair takes light on the turns of each coil.
			float coil = grain.y * 137.0 + grain.x * 69.0 + 1.65 * variation;
			fibers = stroke(coil + 0.25 * sin(grain.x * 650.0 + variation));
			value = 0.80 + 0.27 * variation + 0.15 * fine + 0.07 * fibers;
		} else {
			// Sweep a few large locks across the scalp and down the jaw.
			// The narrower fibers follow their bends. The lower beard fans
			// outward across the chest instead of following the head radius.
			float beard = smoothstep(.06,.121,p.z)*(1.-smoothstep(.046,.119,p.y));
			float sweep = mix(angle*.093,p.x*(1.-.86*p.y),beard);
			float flow = sweep+.0046*sin(25.*p.y+16.*sweep)+.0023*sin(48.*p.y-36.*sweep);
			float comb = flow*41. + p.y*3.1 + .21*sin(flow*93.+p.y*12.);
			float body = stroke(comb);
			fibers = stroke(143.*flow + .36*sin(comb*1.7) + variation*.19);
			float wisps = stroke(364.*flow + .82*sin(comb*1.1) + variation*.51);
			float hollow = smoothstep(.40,.98,-body);
			float ash = hair_noise(vec2(flow*79.,p.y*8.));
			ash = mix(ash,.5,smoothstep(.004,.016,grain_width));
			value = .84+.17*ash+.049*body-.144*hollow+.10*fibers+.066*wisps;
			// A soft shadow under the lip joins the overlapping chin locks.
			value *= 1.-.18*beard*smoothstep(-.032,.057,p.y);
		}
		float silver = smoothstep(.24,.47,dye.g);
		float turn = 1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.);
		float root = smoothstep(.265,.325,p.y);
		vec3 hair = dye*mix(vec3(1.),vec3(.95,.99,1.065),silver);
		hair *= value*(1.-silver*.15*root);
		hair += vec3(.022,.032,.039)*turn*(.75+.25*fibers);
		hair = clamp(hair,vec3(0.),vec3(.665));
		ALBEDO = OUTPUT_IS_SRGB ? hair : hair*hair;
		SPECULAR = .155 + .044*turn;
		ROUGHNESS = clamp(.765 + .042*fibers + .052*fine - .059*turn,.65,.90);
	} else {
		vec3 axis = surface_normal / max(length(surface_normal),.0001);
		vec3 weights = pow(abs(axis), vec3(3.0));
		weights /= max(dot(weights, vec3(1.0)), 0.001);
		vec3 swatch = texture(weave, p.zy*4.4).rgb * weights.x
			+ texture(weave, p.xz*4.4).rgb * weights.y
			+ texture(weave, p.xy*4.4).rgb * weights.z;
		vec3 thread = OUTPUT_IS_SRGB ? swatch : pow(max(swatch,vec3(0.)),vec3(1./2.2));
		float nap = smoothstep(.09,.53,dot(thread,vec3(.25,.57,.18)));
		// Track the original cut. On the brim V is 1 at the rolled edge,
		// while a separate thin strip of brown leather encircles the crown.
		float radius = length(vec2(p.x+.012,p.z+.017));
		float brim = smoothstep(.149,.20,radius)*(1.-smoothstep(.292,.32,p.y));
		brim *= smoothstep(.183,.205,p.y);
		float leather = smoothstep(.022,.035,dye.r-dye.b)*smoothstep(.235,.246,p.y);
		leather *= (1.-smoothstep(.270,.279,p.y))*(1.-smoothstep(.33,.39,dye.g));
		float far_edge = 1.-UV.y;
		float rolled = brim*(1.-smoothstep(.06,.12,far_edge));
		float braid = brim*seam(far_edge-.062,.009);
		float stitch = .58+.42*stroke(UV.x*128.);
		float binding = max(seam(p.y-.251,.00135),seam(p.y-.266,.00135))*leather;
		float dents = hair_noise(vec2(p.x+p.z*.55,p.y-p.z*.41)*32.);
		float salt = smoothstep(.44,.82,.59*dents+.41*nap);
		float crown = smoothstep(.276,.345,p.y);
		vec3 felt = dye*(.665+.31*nap+.11*dents);
		felt *= mix(vec3(1.),vec3(.83,.934,1.045),crown+.57*brim);
		felt *= 1.-.16*rolled-.18*leather;
		felt += vec3(.062,.069,.073)*salt*(.34+.66*brim);
		vec3 flax = mix(vec3(.32,.276,.193),vec3(.61,.55,.416),nap);
		felt = mix(felt,flax,(braid*.79+binding*.66)*stitch);
		// The Oracle's veils and the Exile's cowl share the wool surface.
		// A narrow woven selvedge follows the two free edges of the drape.
		float apron = (1.-smoothstep(.150,.175,p.y))*smoothstep(.070,.112,abs(p.x));
		float border = min(UV.x,1.-UV.x);
		float piping = max(seam(border-.011,.0035),seam(border-.022,.002))*apron;
		felt *= 1.-apron*.17*(1.-smoothstep(.025,.053,border));
		// Shadow between the linen strips and a single folded selvedge.
		float wrap = smoothstep(.055,.078,p.z)*(1.-smoothstep(.216,.229,p.y));
		float pleat = sin(6.28318*(UV.y+.11*sin(p.x*45.)));
		felt *= 1.-wrap*(.09+.061*pleat);
		felt += vec3(.068,.063,.050)*wrap*seam(UV.y-.82,.042);
		felt = mix(felt,flax,piping*(.52+.22*nap));
		felt = clamp(felt,vec3(.015),vec3(.625));
		ALBEDO = OUTPUT_IS_SRGB ? felt : felt*felt;
		ROUGHNESS = .926-.24*leather-.10*braid-.06*nap;
		SPECULAR = .115+.11*leather+.073*rolled;
	}
}

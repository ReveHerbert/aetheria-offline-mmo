shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// family follows Group in portrait_finish.gd. Each draw uses a single branch.
uniform int family = 0;
uniform int look = 0;
uniform vec2 head_scale = vec2(1.0);
uniform vec3 complexion = vec3(1.0);
uniform vec3 hair_tint = vec3(1.0);
uniform vec3 brow_tint = vec3(.1);
uniform vec3 iris_tint = vec3(.08);
uniform sampler2D face_atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 local_point;
varying vec3 local_normal;
varying float eye_surface;
varying vec3 sculpture;

float oval(vec2 offset, vec2 radii) {
	return 1.0 - smoothstep(.15, 1.0, length(offset / radii));
}

// Work in the sculptor's unscaled millimetres. Displace every layer in
// the same field so the brows, lid rims and fitted beard ride the skin.
vec3 carve(vec3 point) {
	vec3 p = point * 1000. / vec3(head_scale, 1.);
	if (family == 3 || p.z < -24. || p.y < -15. || p.y > 248.) {
		return vec3(0.);
	}
	float a = abs(p.x);
	float s = sign(p.x);
	vec2 q = vec2(a, p.y);
	float front = smoothstep(13., 61., p.z);
	float jaw = oval(q - vec2(68., 72.), vec2(51., 65.));
	float chin = (1. - smoothstep(20., 77., p.y)) * smoothstep(3., 57., p.z);
	float high = oval(q - vec2(63., 151.), vec2(46., 38.));
	float hollow = oval(q - vec2(61., 110.), vec2(35., 37.));
	float bridge = oval(q - vec2(0., 164.), vec2(21., 48.));
	float tip = oval(q - vec2(0., 133.), vec2(30., 26.));
	float wing = oval(q - vec2(16., 133.), vec2(16., 27.));
	vec2 eye = q - vec2(40., 187.);
	float lids = (1. - smoothstep(19., 38., abs(eye.x))) * (1. - smoothstep(6., 18., abs(eye.y)));
	float brow = oval(q - vec2(40., 208.), vec2(41., 20.));
	float t = clamp((a - 17.) / 51., 0., 1.);
	float arch = 4. * t * (1. - t);
	float width = 0.;
	float rise = 0.;
	float depth = 0.;
	float bend = 0.;
	// Each expression combines an aperture, a cant and a brow gesture.
	vec3 expression = vec3(0.);
	if (look == 0) {
		// Deep-set eyes under a heavy shelf, a broad, once-broken nose.
		width = 3. * high + 3.6 * wing + 3. * jaw;
		rise = front * (-4.2 * tip + 1.6 * high);
		depth = 7. * brow + 5. * high - 6. * hollow + 4.8 * tip;
		depth -= 2.4 * oval(eye - vec2(.5, -17.), vec2(23., 6.5));
		bend = 3.2 * tip - 1.4 * bridge;
		expression = vec3(-.14, .035, -7. + 5. * t - 1.6 * arch + s * 1.2);
	} else if (look == 1) {
		// A broad, high cheek falls into a much shorter tapered chin.
		// Lift the outer canthus and arch one brow into the circlet.
		width = 6.8 * high - 10. * jaw - 2.8 * wing - .17 * a * chin;
		rise = 15. * chin + front * (5. * tip + 3. * high);
		depth = 4.6 * high + 2.5 * hollow - 10. * tip - 4. * bridge - 3. * chin;
		expression = vec3(-.05, .135, -4.1 + 6.3 * t + .8 * arch - s * 1.8);
	} else if (look == 2) {
		// A level gaze, one lifted brow and a square jaw under the curls.
		width = 7. * jaw + 5. * high + 2. * wing;
		rise = 5. * chin + front * (3. * high + 1.8 * tip);
		depth = 5. * high - 3. * hollow + 5. * brow - 2.4 * bridge + 5. * chin;
		expression = vec3(-.07, -.012, -4.2 + 3. * t - 2.6 * arch + s * 2.1);
	} else if (look == 3) {
		// Leave space for the Oracle's crossing linen wraps.
		width = -5. * jaw + 2. * hollow - 1.8 * wing;
		rise = 8. * chin + front * 1.8 * tip;
		depth = 4. * hollow + 4.8 * chin - 2.5 * tip;
	} else if (look == 4) {
		// Long blade of the nose, sunken cheeks, a guarded uneven squint.
		width = -5.5 * hollow + 2. * high + 3. * jaw - 1.8 * wing;
		rise = -3. * chin - front * 4. * tip;
		depth = 5. * brow + 5. * high - 7. * hollow + 6. * bridge + 5. * tip + 6. * chin;
		bend = -2. * tip;
		expression = vec3(-.17 + .08 * s, .05, -6. + t * 1.4 + s * 2.3);
	} else {
		// The Exile's raised gold seams stay fixed on the cheeks.
		depth = 4.8 * brow + 4. * bridge - 2. * tip;
		width = -2. * wing;
	}
	if (look != 3 && look != 5) {
		// The fitted opening is already 38–39 mm wide in sculpt space.
		// Seat both the eyelid and globe at the same depth. Do not spread
		// the pupil when the brow animation crosses its inner corner.
		float socket_bed = oval(eye, vec2(36.,24.));
		width += front * lids * eye.x * -.067;
		depth -= 1.65 * socket_bed;
		depth += 1.50 * oval(q-vec2(23.,117.),vec2(16.,21.));
		depth -= 1.26 * oval(q-vec2(0.,104.),vec2(5.,17.));
		rise += front * (lids * (eye.y * expression.x * .27 + eye.x * expression.y * .24) + brow * expression.z * .42);
	}
	// Pin the central lip surface to the pipe socket in every pose.
	float strength = smoothstep(1., 1.85, length((q - vec2(0., 85.)) / vec2(20., 12.)));
	vec3 delta = vec3(s * width + front * bend * .51, rise, front * depth);
	if(look!=3 && look!=5){
		// Bring the tip back toward the bridge, preserve the alae and chin.
		delta.z -= front * (look==1 ? 2.2 : 5.4) * tip;
		delta.y *= .71;
	}
	return delta * vec3(head_scale, 1.) * (.001 * strength * smoothstep(-24., 13., p.z)
			* smoothstep(-15., 13., p.y) * (1. - smoothstep(234., 248., p.y)));
}

void vertex() {
	vec3 offset = carve(VERTEX);
	sculpture = (MODELVIEW_MATRIX * vec4(offset, 0.)).xyz;
	local_point = VERTEX;
	local_normal = NORMAL;
	eye_surface = 0.0;
	// In sculptWizardHead, only the fitted eye meshes have an offset from
	// portraitUV inside these bounds. Test before interpolation so the
	// iris and sclera can never spill onto a cheek, even at grazing angles.
	vec2 p = VERTEX.xy / head_scale;
	if (family == 0 && look != 3 && abs(p.x) < .07 && abs(p.y - .187) < .01 && VERTEX.z > .02) {
		vec2 shift = fract(UV * 2.0) - vec2(.5 + p.x * 5.0, (.25 - p.y) * 4.45);
		eye_surface = step(.0015, length(shift));
	}
	VERTEX += offset;
}

float luma(vec3 c) {
	return dot(c, vec3(.24, .62, .14));
}

float stroke(float cycles) {
	return cos(TAU * cycles) * (1.0 - smoothstep(.13, .50, fwidth(cycles)));
}

// Interpolated grain fades to its mean when a cell falls below two pixels.
float fleck(vec2 p) {
	vec2 cell = floor(p);
	vec2 t = smoothstep(vec2(0.), vec2(1.), fract(p));
	vec4 keys = dot(cell, vec2(17.27, 71.19)) + vec4(0., 17.27, 71.19, 88.46);
	vec4 seeds = fract(sin(keys) * 4371.31);
	float value = mix(mix(seeds.x, seeds.y, t.x), mix(seeds.z, seeds.w, t.x), t.y);
	vec2 pixel = fwidth(p);
	return mix(value, .5, smoothstep(.29, 1., max(pixel.x, pixel.y)));
}

// A bounded surface gradient follows the actual deformed mesh and its
// lighting, including the cheek, without needing a UV-aligned tangent.
vec3 relief(vec3 pos, vec3 n, float h, vec3 offset) {
	vec3 dx = dFdx(pos);
	vec3 dy = dFdy(pos);
	vec3 u = cross(dy, n);
	vec3 v = cross(n, dx);
	float det = dot(dx, u);
	float du = dFdx(h) + dot(dFdx(offset), n);
	float dv = dFdy(h) + dot(dFdy(offset), n);
	vec3 slope = sign(det) * (du * u + dv * v);
	return normalize(n - slope / max(max(1e-10, abs(det)), 1.95 * length(slope)));
}

void fragment() {
	vec3 p = local_point;
	vec2 face = p.xy / head_scale;
	vec2 orbit = vec2(abs(face.x) - .040, face.y - .187);
	float front = smoothstep(.018, .073, p.z);
	float socket = front * oval(orbit, vec2(.037, .025));
	float cheek = front * oval(orbit - vec2(.014, -.033), vec2(.04, .033));
	vec3 pigment = COLOR.rgb;
	float height = 0.;
	bool clip_hair = false;
	float rough = .7;
	float spec = .22;
	float metal = 0.;
	float occlusion = 1.;

	if (family == 0 || family == 1) {
		// Blend out the registered skin study at the temples. The second
		// filtered sample isolates the fine grooves already in each face.
		float oil = front * oval(face - vec2(0., .159), vec2(.031, .078));
		float mouth = front * oval(face - vec2(0., .085), vec2(.036, .012));
		float ridge = 0.;
		if (family == 0) {
			vec2 tile = fract(UV * 2.);
			float area = front * smoothstep(.015, .11, min(tile.x, 1. - tile.x));
			area *= smoothstep(.014, .032, p.y) * (1. - smoothstep(.236, .254, p.y));
			vec3 paint = texture(face_atlas, UV).rgb;
			vec3 wash = texture(face_atlas, UV, 1.6).rgb;
			if (OUTPUT_IS_SRGB) {
				paint = pow(paint, vec3(2.2));
				wash = pow(wash, vec3(2.2));
			}
			ridge = clamp((luma(paint) - luma(wash)) / (.08 + luma(wash)), -.3, .3);
			ridge *= area * (1. - eye_surface);
			pigment = mix(pigment, paint, .86 * area) * (1. + .24 * ridge);
		}
		pigment = mix(pigment, vec3(luma(pigment)), look == 2 ? .11 : .14) * complexion;
		// The hat and wrap sit close enough to shade the brow. Narrower
		// occlusion on the lids keeps them distinct from the eye whites.
		float brim = (look == 0 || look == 4) ? smoothstep(.151, .224, face.y) * front : 0.;
		float lid = family == 1 ? socket : 0.;
		float hollow = front * oval(orbit - vec2(.024, -.066), vec2(.044, .029));
		// Shape the cheek light with a broken, sloping edge. The pigment
		// follows the head, keeping the cheek plane legible during a turn.
		vec2 grain = vec2(orbit.x, orbit.y - .46 * orbit.x);
		float dry = fleck(grain * vec2(96., 302.));
		float edge = smoothstep(-.055, -.038, grain.y + .006 * (dry - .5));
		float plane = cheek * edge;
		float cheek_cut = (look == 1 || look == 3) ? .045 : .135;
		float arch = front * oval(orbit - vec2(.001, .017), vec2(.036, .014));
		float soft = (look == 1 || look == 3) ? .64 : 1.;
		pigment *= 1. + .14 * plane - cheek_cut * hollow - .23 * socket - .16 * brim;
		pigment *= mix(vec3(1.), vec3(.78, .82, .88), arch * soft);
		pigment *= mix(vec3(1.), vec3(.83, .77, .77), mouth);
		// The dark upper edge of the actual lid wraps the wet sphere.
		float upper = smoothstep(-.002, .003, orbit.y - .05 * orbit.x);
		float lash = lid * (.115 + .39 * upper);
		pigment = mix(pigment, vec3(.014,.012,.014), lash);
		occlusion = 1. - .22 * socket - .17 * brim - .13 * hollow;
		rough = .71 - .115 * oil - .095 * plane - .068 * mouth - .15 * ridge + .1 * lid;
		spec = .207 + .042 * plane + .029 * oil - .115 * lid;
		height = .00047 * ridge * soft + .00019 * plane * (dry - .5);
		if (look == 0) {
			// Windburn on the cheek follows the lower lid. A second finer
			// cut fans out at the temple and catches the cold key light.
			float pixel = max(.001, max(fwidth(face.x), fwidth(face.y)));
			float jitter = .002*sign(face.x) + .0025*(dry-.5);
			float curve = orbit.y+.020-12.*orbit.x*orbit.x+jitter;
			float bag = oval(orbit-vec2(.002,-.018),vec2(.036,.024));
			float temple = oval(orbit-vec2(.030,-.008),vec2(.022,.023));
			float fan = orbit.y+.004+.55*(orbit.x-.021)-.5*jitter;
			float billow = oval(orbit-vec2(.001,-.012),vec2(.022,.011));
			float fold = orbit.x-.001+.56*(face.y-.106)-jitter;
			float smile = oval(orbit-vec2(.0,-.076),vec2(.029,.044));
			float crease = bag*(1.-smoothstep(.001,.0035+pixel,abs(curve)));
			crease += temple*(1.-smoothstep(.0008,.0023+pixel,abs(fan)));
			crease += smile*(1.-smoothstep(.001,.0047+pixel,abs(fold)));
			crease *= front*min(1.,.005/pixel);
			float skin = front*(1.-eye_surface);
			float spots = smoothstep(.57,.84,fleck(face*151.))*cheek;
			float high = max(oil*.59,plane)*skin;
			pigment *= mix(vec3(1.),vec3(1.22,1.08,.88),skin);
			pigment *= 1. + .24*high - .19*hollow - .27*arch - .16*spots;
			pigment *= 1. - .47*min(1.,crease) - .18*billow*skin;
			pigment += vec3(.022,.026,.031)*high;
			height += .0013*billow*skin - .0015*crease + .00057*high;
			occlusion *= 1.-.16*crease;
		}
		if (look == 4) {
			// A patchy, ash-dark stain beneath one eye of the Fen Pilgrim.
			float stain = front * oval(face - vec2(.057, .157), vec2(.034, .051));
			float sediment = fleck(face * 102.) + .42 * fleck(face * 321.);
			pigment *= 1. - stain * smoothstep(.42, 1.1, sediment) * .49;
		}
		// Keep the modeled pupil, limbus and whites. A slightly rounder
		// optical normal gives the wet eye a live reflection as the head turns.
		vec2 gaze = orbit - vec2(-.00036, .00052);
		float radius = length(gaze);
		float fibers = stroke(atan(gaze.y, gaze.x + .000001) * 2.55 + radius * 69.);
		float aa = clamp(.46 * fwidth(radius), .0004, .0022);
		float pupil = 1. - smoothstep(.0032 - aa, .0032 + aa, radius);
		float iris = 1. - smoothstep(.0069 - aa, .0069 + aa, radius);
		float rim = smoothstep(.005, .0068, radius);
		float under_lid = smoothstep(-.0038, .0045, gaze.y);
		vec3 white = vec3(.202,.186,.166) * (look == 2 ? .72 : 1.);
		vec3 eye = mix(white, iris_tint * (1. + .16 * fibers - .63 * rim), iris);
		eye = mix(eye, vec3(.006, .006, .007), pupil);
		eye *= (1. - .45 * under_lid) * (1. - .54 * smoothstep(.010, .019, abs(orbit.x)));
		if (look != 3 && look != 5) {
			// A single small catchlight on the same side of both corneas.
			float glint = length(gaze-vec2(.0022*sign(face.x),.0013));
			eye += vec3(.39,.425,.45)*(1.-smoothstep(.00037,.00127+aa,glint))*min(1.,.00068/aa);
		}
		pigment = mix(pigment, eye, eye_surface);
		rough = mix(rough, .355 + .14 * under_lid, eye_surface);
		spec = mix(spec, .205 - .085 * under_lid, eye_surface);
		occlusion = mix(occlusion, .87 - .19 * under_lid, eye_surface);
		height += eye_surface * .00125 * max(0., 1. - dot(orbit, orbit) / .000169);
	} else if (family == 2) {
		// Respect the original shell chart intervals and feathered openings
		// in wizard_headwork. Chart V travels from roots to ends.
		float band = 2. * floor(UV.x * .5);
		vec2 chart = vec2(UV.x - band, 1. - UV.y);
		float angle = atan(p.x, p.z + .018);
		vec2 grain = vec2(angle * .09, p.y);
		float variation = fleck(grain * 113.);
		float fine = fleck(grain * 478.);
		float root = 1. - smoothstep(.0, .44, chart.y);
		float lock = stroke(3. * angle + .27 * sin(25. * p.y + 2. * angle) + p.y);
		float fibers;
		float wisp;
		if (band == 2. || band == 4. || band == 8.) {
			float coil = grain.y * 137. + grain.x * 69. + 1.65 * variation;
			fibers = stroke(coil + .25 * sin(grain.x * 650. + variation));
			wisp = stroke(coil * 2. + .44 * fine);
		} else {
			float comb = angle * 12. + p.y * 4.8 + .42 * sin(p.y * 32. + angle * 3.);
			fibers = stroke(comb * 3.5 + .45 * sin(comb * .8) + variation * .33);
			wisp = stroke(comb * 8.1 + .68 * sin(comb * 1.4) + variation * .61);
		}
		float turn = clamp(.5 + .31 * lock + .16 * fibers + .09 * wisp, 0., 1.);
		float silver = .0;
		if (look == 2) {
			// Sparse silver at the temples and across the chin, with the
			// deepest umber still visible inside the curls.
			float grey = max(smoothstep(.058, .097, abs(p.x)), 1. - smoothstep(.046, .105, p.y));
			silver = grey * smoothstep(.56, .93, variation + .12 * fibers) * .19;
		} else if (look == 0 || look == 1 || look == 3) {
			silver = .085 * turn + (band == 6. ? .15 : .0);
		}
		pigment *= hair_tint * (.66 + .47 * turn + .24 * variation - .23 * root);
		pigment = mix(pigment, vec3(.71, .72, .75), silver * (1. - .58 * root));
		occlusion = 1. - .27 * root;
		spec = .23 + .11 * turn;
		rough = .755 - .19 * turn + .054 * fine;
		height = .00016 * fibers + .00008 * wisp;
		// Only the two frontal brow locks lie in this interval. Let the
		// hairline remain silver above a darker, expressive brow.
		float brow = smoothstep(.025,.055,p.z) * oval(orbit - vec2(.001, .02), vec2(.054, .023));
		pigment = mix(pigment, brow_tint * (.64 + .61 * turn + .16 * fine), min(1., brow * 1.7));
		spec *= 1. - .52 * brow;
		rough += .083 * brow;
		if (band >= 2. && band <= 6.) {
			float edge = chart.y;
			if (band >= 4.) {
				edge = min(edge, 5. * min(chart.x, 1. - chart.x));
				edge = min(edge, (1. - chart.y) * 1.6);
			}
			float feather = band == 4. ? .17 : .075;
			clip_hair = edge < feather * (.36 * variation + .64 * fine);
		}
	} else if (family == 3) {
		vec3 weights = pow(abs(normalize(local_normal)), vec3(3.));
		weights /= max(dot(weights, vec3(1.)), .001);
		vec3 swatch = texture(weave, p.zy * 4.4).rgb * weights.x
			+ texture(weave, p.xz * 4.4).rgb * weights.y
			+ texture(weave, p.xy * 4.4).rgb * weights.z;
		float thread = luma(swatch);
		if (OUTPUT_IS_SRGB) {
			thread = pow(thread, 2.2);
		}
		vec2 grain = p.xy + vec2(.57, -.31) * p.z;
		float salt = fleck(grain * 67.) * .62 + fleck(grain * 211.) * .38;
		pigment *= clamp(.57 + thread * 3.1, .6, 1.26) * (.8 + .4 * salt);
		height = .00135 * thread + .00032 * salt;
		rough = .94;
		spec = .15;
		if (look == 0 || look == 4) {
			// Bleached, abraded felt. The green crust accumulates only on
			// the Fen Pilgrim's brim, leaving the raised piping readable.
			float radius = length(p.xz + vec2(0., .017));
			float brim = smoothstep(.14, .20, radius) * smoothstep(.16, .205, p.y);
			float fold = 1. - smoothstep(.0, .043, abs(p.y - .243) + .56 * abs(radius - .117));
			float pixel = max(.01, fwidth(UV.y));
			float seam = 1. - smoothstep(.007, .012 + .5 * pixel, abs(abs(UV.y - .906) - .026));
			float braid = seam * brim * min(1., .026 / pixel);
			float wear = smoothstep(.26, .86, salt) * brim;
			pigment *= look == 0 ? vec3(.91,.97,1.14) : vec3(.86,.89,.97);
			pigment = mix(pigment, look == 0 ? vec3(.29,.28,.26) : vec3(.135,.138,.071), wear * .5);
			pigment = mix(pigment, vec3(.195,.145,.09), braid * .84);
			pigment *= 1. - .3 * fold;
			occlusion = 1. - .27 * fold;
			rough -= .23 * braid;
			spec += .14 * braid;
			height += .00038 * braid;
		} else if (look == 3) {
			// Warm linen catches light on the turned selvedges of the wrap.
			float binding = smoothstep(.049, .08, p.z);
			float folds = stroke(p.y * 248. - 1.96 * sin(13. * p.x) + .15 * salt);
			float hem = smoothstep(.31, .49, abs(UV.y - .5)) * binding;
			pigment *= vec3(1.01, 1., 1.04) * (1. + .081 * folds + .13 * hem);
			height += .00017 * folds + .00036 * hem;
			rough -= .085 + .07 * hem;
		} else {
			pigment *= vec3(.69,.75,.99);
			rough -= .09 * salt;
		}
	} else {
		// The dark sockets and bronze branches share the Exile's silver
		// mesh. Isolate the cooler casting by its baked alloy color.
		float silver = smoothstep(.15, .31, COLOR.g) * smoothstep(-.02, .014, COLOR.g - COLOR.r);
		vec2 grain = p.xy + vec2(.49, .27) * p.z;
		float tarnish = .69 * fleck(grain * 71.) + .31 * fleck(grain * 272.);
		float line = stroke(1053. * grain.x + 396. * grain.y + .31 * tarnish);
		float polish = smoothstep(.16, .87, tarnish + .23 * cheek - .34 * socket);
		pigment *= mix(vec3(.82,.85,.96), vec3(1.16,1.14,1.19), polish);
		pigment *= 1. - .71 * socket + .036 * line;
		metal = mix(.61, .76, silver);
		occlusion = 1. - .41 * socket;
		rough = .49 - .21 * polish + .026 * line + .18 * socket;
		spec = .45 - .21 * socket;
		height = .00033 * tarnish + .000032 * line;
	}

	ALBEDO = OUTPUT_IS_SRGB ? pow(pigment, vec3(1. / 2.2)) : pigment;
	NORMAL = relief(VERTEX, NORMAL, height, sculpture);
	AO = occlusion;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	if (clip_hair) {
		discard;
	}
}

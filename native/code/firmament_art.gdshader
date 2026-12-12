shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D slate : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D film : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float water_time = 0.;
uniform float phase = 0.;
uniform float echo = 0.;
varying vec3 rest;

void vertex() {
	rest = VERTEX;
	// Fin and body share the same world-space wave. The head barely moves;
	// the peduncle bends and the two lobes of the fluke follow a beat later.
	if (UV2.x >= 3.5 && UV2.x < 6.5) {
		float tail = smoothstep(-1.61,6.39,-rest.x);
		float stroke = water_time*1.53 + rest.x*.55;
		float sway = sin(.54*water_time+.11*rest.x);
		VERTEX.y += .079*sway + tail*tail*.31*sin(stroke);
		VERTEX.z += .11*tail*cos(stroke*.77);
		VERTEX.x += .26*sin(.34*water_time);
	} else if (UV2.x > 6.5 && UV2.x < 7.5) {
		// Suspended fragments rise and fall about their own balance point.
		VERTEX.y += .103*sin(.65*water_time+UV2.y*13.);
	}
}
void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	float rim = 1.-clamp(abs(dot(n,VIEW)),0.,1.);
	float grazing = rim*rim;
	float kind = UV2.x;
	float seed = UV2.y;
	vec2 p = vec2(.27*rest.x+.11*rest.z,.39*rest.y+.087*rest.z);
	float grain = texture(slate,p*.91).g;
	float vein = texture(film,.48*p).r;
	float brush = texture(slate,p*vec2(.73,7.63)).b;
	float stripe = sin(11.5*rest.y-2.37*rest.x+vein*8.);
	float t = water_time;
	vec3 tint = COLOR.rgb;
	vec3 rock = tint*(.57+.61*grain+.23*brush);
	vec3 glow = vec3(.0);
	float rough = .63;
	float metal = .12;
	vec3 jade = vec3(.096,.49,.48);
	vec3 ice = vec3(.41,.70,.97);
	vec3 iridescence = mix(jade,ice,.5+.5*cos(rim*9.3+2.6*vein+rest.y*1.75));
	if (kind < .5) {
		rock += iridescence*(.018*vein+.049*grazing);
	} else if (kind > 7.5) {
		// The dark ice is stationary. Seen through the open lip, the
		// same travelling swell that drives the tail moves under the ice.
		float brine = texture(film, vec2(.16*rest.z,.67*rest.y)+.08*grain).g;
		float swell = .5+.5*cos(.55*rest.z-1.53*t+brine*2.);
		float salt = smoothstep(.44,.76,brine+.16*brush);
		rock *= .61+.42*salt;
		rock += ice*grazing*.027;
		glow = tint*(.037+.065*salt)+jade*seed*(.23+.46*swell+.12*phase);
		rough = .22+.24*salt;
		metal = .16;
	} else if (kind < 1.5 || kind > 6.5) {
		float salt = smoothstep(.49,.8,grain+.24*brush);
		rock *= .84+.25*salt;
		rock += iridescence*(.27*grazing+.042*stripe);
		rough = .29+.18*grain;
		metal = .28;
		glow = tint*(.08+.28*grazing+.13*phase)+.014*ice*stripe;
	} else if (kind < 2.5) {
		metal = .69;
		rough = .29+.14*grain;
		rock *= .69+.57*vein;
		glow = tint*(.094+.097*brush+.18*grazing);
	} else if (kind < 3.5) {
		float twinkle = .5+.5*sin(1.37*t+12.6*seed);
		float pulse = twinkle*twinkle*twinkle;
		rough = .18;
		glow = tint*(.80+.71*pulse+echo*.93+phase*.18);
		rock *= .43;
	} else {
		// Moving seams in the whale's hide reveal constellations buried
		// under the blubber, brighter along the baleen and fin margins.
		float wave = texture(film,p*vec2(.69,1.34)+vec2(.013*t,.061*vein)).g;
		float strand = sin(29.*rest.y-2.3*rest.x+wave*6.+1.67*t);
		float fleck = texture(film,vec2(.52*rest.x,.83*rest.y)+.29*vec2(rest.z,vein)).b;
		float salt = smoothstep(.49,.81,fleck+.19*grain+.075*strand);
		float under = 1.-smoothstep(.61,1.58,rest.y);
		float snout = smoothstep(.15,2.1,rest.x);
		float hush = (1.-.39*under)*(1.-.44*snout);
		rock *= (.49+.26*wave+.21*salt)*hush;
		glow = (tint*(.08+.11*salt+.21*grazing) + iridescence*(.026+.074*salt*grazing))*hush;
		glow += ice*smoothstep(1.39,1.98,rest.y)*(.013+.047*salt+.036*grazing);
		// Preserve the line of nacre below the throat, with a much
		// smaller highlight on the iris than on the combatant in front.
		if (kind > 4.5) {
			rock += tint*.17;
			glow += tint*(kind>5.5 ? mix(.57,.076,seed) : .108+.108*salt);
		}
		metal = .13;
		rough = .33+.21*salt;
	}
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(rock,vec3(.001)),vec3(.4545)) : max(rock,vec3(.001));
	EMISSION = max(glow,vec3(.0));
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = .29;
}

shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Ivory has a finish ID on each vertex. Baked mounts group a whole
// surface by material, and the added silverwork uses the same ID scheme.
uniform bool deep;
uniform bool ivory;
uniform int finish = -1;
uniform sampler2D hide : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D graving : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 local_point;
varying float dorsal;

void vertex() {
	local_point = VERTEX;
	dorsal = NORMAL.y;
	if (ivory) {
		float weight = UV2.y;
		float sway = TIME * 1.94 - 6.1 * weight + VERTEX.z;
		VERTEX.y += weight * weight * (.086 * sin(sway) + .022 * sin(2.4*sway));
		VERTEX.x += weight * weight * .075 * cos(.74 * sway + VERTEX.x);
	}
}

// Two rows of overlapping plates. The end of each arc meets the
// crown of the next. Distances follow the slope of each individual lip.
// The first two channels are tangent slopes, then a glint and a recess.
vec4 nacre(vec2 p) {
	vec2 pixel = fwidth(p);
	vec2 x = fract(p.x + vec2(0.,.5)) - .5;
	vec2 slope = 8.*x;
	vec2 dy = mod(p.y + vec2(1.,0.) - 4.*x*x,2.) - 1.;
	vec2 norm = inversesqrt(1.+slope*slope);
	vec2 sd = dy*norm;
	float select_row = step(abs(sd.y),abs(sd.x));
	float d = mix(sd.x,sd.y,select_row);
	vec2 direction = vec2(-mix(slope.x,slope.y,select_row),1.) * mix(norm.x,norm.y,select_row);
	float blur = max(.009, .52*dot(abs(direction),pixel));
	float visible = 1. - smoothstep(.10,.47,max(pixel.x,pixel.y));
	float groove = (1.-smoothstep(.012,.049+blur,abs(d+.012))) * visible;
	float lip = (1.-smoothstep(.009,.058+blur,abs(d-.056))) * visible;
	float crown = (1.-smoothstep(.016,.16+blur,abs(d-.112))) * visible;
	return vec4(direction*(.43*groove-.20*crown),lip,.87*groove);
}

// Two opposed strokes make rows of chased leaves. Work in joint space,
// since the little silver facets have no texture coordinates of their own.
float filigree(vec2 chart) {
	vec2 p = chart*vec2(8.4,11.3);
	vec2 delta = fwidth(p);
	float leaf = sin(TAU*(p.x+.074*sin(TAU*p.y)));
	float vein = abs(fract(p.y+.5)-.5) - .263*abs(leaf);
	float width = max(.013,.5*max(delta.x,delta.y));
	return (1.-smoothstep(.012,.036+width,abs(vein)))*(1.-smoothstep(.036,.16,width));
}

void fragment() {
	vec3 pearl = deep ? vec3(.098,.88,.61) : vec3(.41,.78,1.);
	float metal = finish < 0 ? UV2.x : float(finish);
	float rim = 1. - clamp(abs(dot(NORMAL,VIEW)),0.,1.);
	vec2 uv = UV * (ivory ? vec2(1.72,2.45) : vec2(.93));
	vec2 cut = local_point.xy + vec2(.65,-.43)*local_point.z;
	vec3 silver = deep ? vec3(.26,.41,.29) : vec3(.76,.80,.83);
	vec3 patina = deep ? vec3(.027,.104,.096) : vec3(.115,.185,.257);
	vec3 albedo;
	if (metal < .5) {
		float luma = dot(COLOR.rgb,vec3(.21,.72,.07));
		float pigment = ivory ? smoothstep(.19,.75,luma) : smoothstep(.008,.26,luma);
		float mineral = texture(hide,uv).g;
		if (OUTPUT_IS_SRGB) mineral=pow(mineral,2.2);
		float shell = smoothstep(.038,.226,mineral);
		float polish = .23*shell + .77*pigment;
		vec3 bed = deep ? vec3(.003,.012,.024) : vec3(.056,.123,.241);
		vec3 glint = deep ? vec3(.031,.153,.127) : vec3(.82,.89,.98);
		vec2 chart = ivory ? UV*vec2(10.,10.4) : (local_point.xz+local_point.y*vec2(.73,-.48))*vec2(9.2,10.4);
		chart += vec2(.15*sin(local_point.z*5.+local_point.y*3.),.19*sin(local_point.x*8.+local_point.z*2.7));
		vec4 scales = nacre(chart);
		if (ivory) scales *= smoothstep(.09,.31,COLOR.g);
		float exposed = scales.z*(.50+.50*shell);
		float belly = 1.-smoothstep(-.86,.52,dorsal);
		float glancing = .5+.5*cos(6.7*rim+2.7*shell+3.*local_point.y);
		vec3 film = mix(pearl,vec3(.39,.89,.75),glancing*.63);
		vec3 dye = mix(vec3(.64,.79,.96),vec3(1.04,1.10,1.05),belly);
		albedo = mix(bed,glint,polish)*(.50+.84*shell)*dye*(1.-.53*scales.w);
		albedo += film*exposed*(deep ? .096 : .18);
		vec3 map_sample = texture(relief,uv).rgb;
		NORMAL_MAP = vec3(clamp(map_sample.xy+scales.xy*(ivory ? .51 : .25),vec2(.02),vec2(.98)),map_sample.z);
		NORMAL_MAP_DEPTH = .53;
		METALLIC = (deep ? .41 : .27)+.14*exposed;
		ROUGHNESS = .64-.19*shell-.17*exposed+.062*scales.w;
		AO = 1.-.40*scales.w;
		SPECULAR = .32;
		EMISSION = film * rim*rim * (.026+.085*shell+.075*exposed);
	} else if (metal < 2.5) {
		float grain = texture(graving,cut*2.7).g;
		if (OUTPUT_IS_SRGB) grain = pow(grain,2.2);
		float chased = smoothstep(.041,.35,grain);
		float edge = .5+.5*cos(UV.x*TAU*7.)*(1.-smoothstep(.023,.08,fwidth(UV.x)));
		float leaves = filigree(cut);
		float sheen = metal < 1.5 ? .43+.26*edge : .40+.40*chased;
		float polish = leaves*(.63+.37*chased);
		sheen = mix(sheen,1.,.71*polish);
		albedo = mix(patina,silver,sheen);
		if (finish == -2) { albedo *= COLOR.rgb; }
		float oxide = (1.-chased)*(1.-polish);
		albedo = mix(albedo,deep ? vec3(.026,.112,.091) : vec3(.064,.132,.165),.27*oxide);
		METALLIC = .78-.27*oxide;
		ROUGHNESS = .45-.10*chased-.095*polish+.10*oxide;
		SPECULAR = .41;
	} else {
		float pulse = .9+.10*sin(TIME*1.6+local_point.z*4.);
		albedo = pearl*.68;
		EMISSION = pearl * (metal > 3.5 ? 1.16 : .25) * pulse;
		METALLIC = .13;
		ROUGHNESS = .26;
	}
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(albedo,vec3(.0)),vec3(1./2.2)) : albedo;
}

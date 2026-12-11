shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

varying vec3 casting_position;
varying vec3 casting_normal;

void vertex() {
	casting_position = VERTEX;
	casting_normal = NORMAL;
}

float grain_hash(vec2 cell) {
	vec3 a = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

// Wrap the random field around the circumference. Independent width and height
// let rain trails run down across the mold lines.
float surface_noise(float turn, float height, float columns, float rows) {
	vec2 p = vec2(turn * columns, height * rows);
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 cols = mod(cell.xx + vec2(0.0, 1.0), vec2(columns));
	float a = mix(grain_hash(vec2(cols.x,cell.y)), grain_hash(vec2(cols.y,cell.y)), f.x);
	float b = mix(grain_hash(vec2(cols.x,cell.y+1.0)), grain_hash(vec2(cols.y,cell.y+1.0)), f.x);
	return mix(a,b,f.y);
}

float casting_band(float h, float center, float width) {
	return 1.0-smoothstep(width*.45,width,abs(h-center));
}

void fragment() {
	float h = casting_position.y;
	float angle = atan(casting_position.x, casting_position.z + 0.000001);
	float turn = angle / TAU + 0.5;
	float flow = turn + 0.028*(surface_noise(turn,h,6.0,1.1)-0.5);
	float blooms = 0.60*surface_noise(turn,h,8.0,1.75) + 0.40*surface_noise(flow,h,22.0,4.2);
	float drips = surface_noise(flow,h,65.0,1.85);
	float grains = surface_noise(turn,h,156.0,23.0);
	float pits = smoothstep(0.75,0.93,grains);
	float streak = smoothstep(0.49,0.77,drips) * (0.50+0.50*blooms);
	float oxidation = smoothstep(0.39,0.70,blooms + 0.21*streak);

	float rim = max(casting_band(h,0.11,0.048),casting_band(h,0.306,0.025));
	rim = max(rim,max(casting_band(h,1.62,0.026),casting_band(h,1.76,0.025)));
	float wear = rim * smoothstep(0.17,0.67,1.0-blooms);
	oxidation *= 1.0-0.86*wear;

	// Incised wave crests under the shoulder. Packed oxide darkens the cuts,
	// while the narrow raised die edges catch reflected light.
	float wave = cos(angle*12.0);
	float incision = min(abs(h-1.30-0.116*wave),abs(h-1.30+0.116*wave));
	float trace = 1.0-smoothstep(0.008,0.025,incision);
	float bevel = (1.0-smoothstep(0.006,0.024,abs(incision-0.026))) * (1.0-0.72*oxidation);
	vec3 alloy = mix(vec3(0.068,0.047,0.028),vec3(0.225,0.151,0.084),grains*0.52+blooms*0.48);
	vec3 verdigris = mix(vec3(0.024,0.048,0.044),vec3(0.115,0.166,0.140),clamp(grains*0.5+streak*0.7,0.0,1.0));
	vec3 patina = mix(alloy,verdigris,oxidation);
	patina *= (1.0-0.44*streak)*(1.0-0.39*pits)*(1.0-0.58*trace);
	patina = mix(patina,vec3(0.29,0.204,0.118),wear*0.84+bevel*0.24);

	float outward = dot(normalize(casting_normal),normalize(vec3(casting_position.x,0.0001,casting_position.z)));
	float interior = 1.0-smoothstep(-0.45,0.20,outward);
	ALBEDO = mix(patina,patina*0.30,interior);
	METALLIC = clamp(0.60-oxidation*0.41+wear*0.12-interior*0.12,0.10,0.72);
	ROUGHNESS = clamp(0.54+oxidation*0.27+streak*0.09+pits*0.08-wear*0.17,0.41,0.91);
	SPECULAR = 0.29;
}

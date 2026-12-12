shader_type canvas_item;
render_mode unshaded;

uniform bool is_mana = false;
uniform float fill_level : hint_range(0.0, 1.0) = 1.0;

float grain(vec2 p) {
	vec3 a = fract(p.xyx * vec3(0.1031,0.1030,0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y)*a.z);
}

float field(vec2 p) {
	vec2 a = floor(p);
	vec2 t = fract(p);
	t = t*t*(3.0-2.0*t);
	return mix(mix(grain(a),grain(a+vec2(1.0,0.0)),t.x),
		mix(grain(a+vec2(0.0,1.0)),grain(a+vec2(1.0)),t.x),t.y);
}

// Shallow glass channels flanking the spell row. The amount is rendered
// by the crisp text layer above this gauge and the nameplate beneath it.
void fragment() {
	vec2 p = UV * 126.;
	float aa = max(.26,.55 * fwidth(p.x));
	float y = p.y-81.;
	float within = abs(p.x-63.);
	// The dark trough and its cut ends remain visible at zero health.
	float contour = max(abs(y)-6.,within+.83*abs(y)-57.);
	float alpha = 1.-smoothstep(-aa,aa,contour);
	if (alpha<=0.) {discard;}
	float rim = 1.-smoothstep(.72-aa,.72+aa,abs(contour+.85));
	float level = 6.+114.*fill_level;
	float pool = 1.-smoothstep(-aa,aa,contour+1.85);
	float filled = 1.-smoothstep(level-aa,level+aa,p.x);
	float meniscus = 1.-smoothstep(.37,1.10+aa,abs(p.x-level));
	if (fill_level < .001) {filled = 0.;}
	if (fill_level > .999) {filled = 1.;}
	vec3 low = is_mana ? vec3(.09,.20,.38) : vec3(.028,.24,.23);
	vec3 high = is_mana ? vec3(.40,.71,.90) : vec3(.31,.78,.62);
	float t = TIME*.067;
	float drift = field(vec2(p.x*.081-t,y*.27+t));
	float wave = .5+.5*cos(p.x*.23+y*.77+drift*4.);
	float edge = 1.-smoothstep(0.,2.8,abs(y+3.1));
	vec3 glass = mix(low,high,.19+.31*drift+.085*wave+.34*edge);
	glass += vec3(.30,.39,.39)*meniscus;
	// Thin breaks mark quarters without interfering with the moving edge.
	float tick = abs(fract((p.x-6.)/28.5+.5)-.5)*28.5;
	glass *= 1.-.55*(1.-smoothstep(.17,.48+aa,tick))*smoothstep(-.5,2.,y);
	vec3 dark = vec3(.026,.061,.084);
	vec3 metal = mix(vec3(.24,.31,.34),vec3(.50,.57,.57),smoothstep(.18,.71,drift));
	vec3 channel = mix(dark,metal,rim*.79);
	COLOR = vec4(mix(channel,glass,pool*filled),alpha);
}

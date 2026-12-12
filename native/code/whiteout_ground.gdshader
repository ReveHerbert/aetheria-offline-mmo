shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
instance uniform float elapsed = 0.;
float hash2(vec2 uv) { return fract(sin(dot(uv,vec2(12.9898,78.233)))*43758.5453); }
float striation(vec2 p,float t) {
	vec2 strip = vec2(p.x*1.35 - p.y*.9 - t*6.,p.y*5.2);
	strip.x += floor(strip.y)*.71;
	vec2 cell = floor(strip);
	vec2 f = fract(strip);
	float seed = hash2(cell);
	float blade = smoothstep(.05,.46,f.x)*(1.-smoothstep(.48,.98,f.x));
	float strand = exp(-abs(f.y-.53-(f.x-.5)*.24)*17.);
	return blade*strand*seed*seed;
}
void fragment() {
	vec2 p = (UV-.5)*44.;
	float r = length(p);
	float edge = smoothstep(2.62,2.77,r);
	float front = 2.67+elapsed*18.;
	float direction = atan(p.y,p.x+.00001);
	float streak = .5+.5*sin(p.y*3.5+sin(p.x*.62+elapsed));
	float fringe = exp(-abs(r-front+.38*sin(direction*4.)+.24*sin(direction*11.))*(1.54+streak));
	fringe *= .12+.54*pow(.5+.5*cos(direction*2.-.72),2.)+.28*streak;
	float decay = 1.-smoothstep(.19,1.,elapsed);
	float snow = striation(p,elapsed)+.53*striation(p*.64+vec2(1.9,-4.3),elapsed*.69);
	float scarf = .5+.5*sin(p.y*2.6+sin(p.x*.9+p.y*.57)+elapsed*4.5);
	float rim = exp(-abs(r-2.67)*12.)*.55;
	ALBEDO = mix(vec3(.30,.48,.60),vec3(.76,.88,.95),clamp(snow+fringe,0.,1.));
	ALPHA = clamp(.67*rim+edge*(snow*(.72+.31*fringe)+.21*fringe+scarf*.065),0.,.72)*decay;
}

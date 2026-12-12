shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D stream : repeat_enable, filter_linear_mipmap;
uniform float breeze = 0.;
uniform float tide = .5;
uniform float phase = 0.;

void vertex() {
	float drift = VERTEX.x*.68 + VERTEX.z*.4 - breeze*.4 + phase + UV2.x;
	VERTEX.y += (.11*sin(drift)+.06*sin(drift*2.7+.23*breeze))*UV2.y;
	VERTEX.z += .14*cos(drift*.81);
}

void fragment() {
	float seed = phase+UV2.x;
	vec2 cloud = vec2(UV.x*.79-breeze*.019,UV.y*.23+seed);
	float flow = texture(stream,cloud).r;
	float curl = texture(stream,vec2(cloud.x*1.91+breeze*.012,cloud.y*1.4+flow*.15)).g;
	float strand = texture(stream,cloud*vec2(4.,2.8)+vec2(-.008*breeze,curl*.14)).b;
	float edge = smoothstep(.0,.28,UV.x)*(1.-smoothstep(.7,1.,UV.x));
	float bank = smoothstep(.0,.21,UV.y)*(1.-smoothstep(.77,1.,UV.y));
	float height = UV.y-.47+(flow-.49)*.54+(curl-.53)*.27+.09*cos(UV.x*18.+seed+.28*breeze);
	float film = .67*exp(-height*height*13.)+.33*exp(-height*height*92.);
	float foam = smoothstep(.21,.72,.44*flow+.32*curl+.24*strand);
	ALBEDO = mix(vec3(.26,.41,.59),vec3(.24,.71,.64),tide*(.61+.28*curl));
	ALPHA = (.12+.38*foam)*edge*bank*film;
}

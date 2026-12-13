shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec3 enamel : source_color;
uniform vec3 tide : source_color;
uniform vec3 ember : source_color;
uniform sampler2D stone : repeat_enable, filter_linear_mipmap;
uniform sampler2D foil : repeat_enable, filter_linear_mipmap;
uniform vec2 state;

void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	float a=atan(p.y,p.x+.0001);
	float edge=max(.001,fwidth(r));
	float rim=1.-smoothstep(.998-edge,1.+edge,r);
	float marble=texture(stone,p*.93).r;
	vec2 current=vec2(sin(a*3.+TIME*.49),cos(a*4.-TIME*.34))*.016;
	float dent=texture(foil,p*.87+current).r;
	float fleck=texture(foil,p*2.7-current).g;
	float vein=sin(r*59.+(dent+marble)*7.-TIME*1.52);
	float foam=smoothstep(.72,1.,vein)*smoothstep(.20,.75,dent);
	float chop=sin(13.*a+dent*3.+TIME*.47)*.011+.017*(fleck-.5);
	float wave=smoothstep(.91,.982,r+chop);
	float gold=smoothstep(.987-edge,.988+edge,r);
	float scallop=abs(r-.838-.084*abs(cos(7.*a)));
	float petal=1.-smoothstep(.001,.008+edge,scallop);
	float spiral=1.-smoothstep(.001,.009+edge,abs(r-.73-.14*cos(14.*a)));
	vec3 metal=vec3(.69,.43,.17);
	vec3 colour=enamel;
	// Fill the chasing band from the top as presence takes hold.
	float progress=abs(state.x);
	float sector=abs(atan(p.x,-p.y+.00001))/3.141593;
	vec3 contender=state.x>0.?tide:ember;
	float contested=state.y;
	vec3 border=mix(enamel,contender,1.-smoothstep(progress-.01,progress+.01,sector));
	border=mix(border,mix(ember,tide,smoothstep(-.16,.16,sin(7.*a-TIME))),contested);
	float scroll=(petal+.48*spiral)*(.33+.59*fleck);
	colour*=.11+.17*dent+.21*foam+.087*marble;
	colour+=scroll*metal+border*(.84*wave+.68*gold);
	ALBEDO=colour;
	ALPHA=rim*clamp(.17+marble*.12+.1*foam+wave*.72+.58*scroll+.34*smoothstep(.84,1.,r),.0,.95);
}

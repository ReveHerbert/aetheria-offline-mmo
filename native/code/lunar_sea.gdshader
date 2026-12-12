shader_type spatial;
render_mode cull_disabled;
uniform sampler2D slate : repeat_enable,filter_linear_mipmap_anisotropic;
uniform float depth = 0.;
uniform vec3 response = vec3(0.);
varying vec3 pos;

void vertex() {
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y+=.084*sin(pos.x*.81+response.z*.51)+.047*cos(pos.z*1.41-response.z*.37);
}
void fragment() {
	vec2 p=pos.xz;
	float time=response.z*.014;
	float a=texture(slate,p*vec2(.07,.18)+vec2(time,-.8*time)).g;
	float b=texture(slate,p.yx*vec2(.16,.095)-vec2(.96*time,.45*time)).r;
	float c=texture(slate,p*vec2(.17,.43)+vec2(a*.1,-3.*time)).r;
	float front=p.y+7.05-.12*abs(p.x);
	float side=16.12-abs(p.x);
	float back=8.33-.045*abs(p.x)-p.y;
	float dist=max(0.,-min(side,min(front,back)));
	float offset=dist+.73*a-.72*b+.18*c;
	float light=exp(-.51*dist)*(.36+.66*depth);
	float caustic=pow(.5+.5*cos(offset*7.-time*19.+2.6*c),6.);
	float tide=1.-smoothstep(.0,.54,abs(offset-.89));
	float lightline=exp(-1.13*abs(p.x-2.19+1.12*(c-.5)));
	vec3 abyss=mix(vec3(.004,.012,.033),vec3(.023,.096,.137),.47*a+.53*b);
	ALBEDO=abyss+vec3(.044,.094,.127)*(caustic+tide)*light;
	EMISSION=vec3(.012,.173,.159)*light*(.21+caustic*.62+tide*.51+response.x*.21)
			+vec3(.036,.122,.16)*lightline*c;
	NORMAL_MAP=normalize(vec3((a-.5)*.51,(b-.5)*.45+(c-.5)*.24,1.))*.5+.5;
	METALLIC=.28;
	ROUGHNESS=.21+.27*c;
}

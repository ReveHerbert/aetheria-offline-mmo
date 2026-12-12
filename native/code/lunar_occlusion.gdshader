shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D lunar_stone : repeat_enable,filter_linear_mipmap;
uniform float phase = 0.;
uniform vec3 response = vec3(0.);

// A brass meridian frames a shadow passing over the engraved lunar face.
// The light behind the black disk remains visible through the final eclipse.
void fragment() {
	vec2 p=(UV-.5)*3.;
	float r=length(p);
	float a=atan(p.y,p.x+.00001);
	float aa=max(.008,fwidth(r));
	float clock=response.z;
	float cast=response.x;
	float fall=response.y;
	float noise=texture(lunar_stone,p*.57+.19).g;
	float vein=texture(lunar_stone,p*1.41).r;
	float inside=1.-smoothstep(.974-aa,.974+aa,r);
	float dark=length(p-vec2((1.-phase)*1.66+.055+.16*fall-.049*cast,.063));
	float veil=1.-smoothstep(.89-aa,.933+aa,dark);
	float surface=(.17+.54*noise+.15*vein)*(.91-.32*r*r);
	float silver=(1.-smoothstep(.012,.088,abs(r-.951)));
	float rays=.52+.22*sin(14.*a+sin(7.*a)+clock*.18)+.21*cos(39.*a-1.6*noise)+.15*sin(83.*a);
	float corona=exp(-abs(r-.99)*(7.8-2.*rays))*(.38+.71*rays);
	vec3 moon=mix(vec3(.39,.75,.93),vec3(.39,.93,.75),cast);
	vec3 body=mix(moon*surface*1.64,vec3(.007,.017,.041)*(1.+noise),veil);
	body+=moon*corona*(.54+phase+.53*cast);
	body+=vec3(.71,.91,1.)*silver*(.84+.24*cast);
	ALBEDO=body*(1.-.67*fall)*(.90-.21*phase);
	ALPHA=max(inside,corona*(1.-smoothstep(1.02,1.43,r)));
}

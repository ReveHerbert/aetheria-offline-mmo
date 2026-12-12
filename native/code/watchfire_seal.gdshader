shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
instance uniform vec3 watch = vec3(0.,1.,0.);
float band(float x, float thickness) {
	return 1.-smoothstep(thickness,thickness+max(fwidth(x),.008),abs(x));
}
void fragment() {
	vec2 p = (UV-.5)*5.58;
	float r = length(p);
	float a = atan(p.y,p.x+.00001);
	float broken = smoothstep(.02,.23,abs(sin(a*6.)));
	float sill = band(r-2.65,.018)*(.21+.55*broken);
	float marks = band(sin(a*24.)*max(r,1.),.026)*smoothstep(2.44,2.52,r)*(1.-smoothstep(2.60,2.65,r));
	float crest = band(abs(sin(a*4.))*.80 - (2.53-r)*.80,.019)*smoothstep(2.25,2.31,r)*(1.-smoothstep(2.51,2.55,r));
	float haze = exp(-abs(r-2.63)*9.)*.14;
	float curl = .5+.5*sin(a*8.+r*5.+watch.x*10.);
	float veil = .03*(1.-smoothstep(1.7,2.65,r))*(.5+.5*curl);
	vec3 silver = mix(vec3(.36,.43,.48),vec3(.62,.81,.94),.36+.46*watch.x);
	ALBEDO = mix(silver,vec3(.76,.68,.48),smoothstep(.1,.8,crest+marks));
	ALPHA = clamp(sill+marks*.56+crest*.69+haze+veil,0.,.9)*watch.y;
}

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 cast = vec4(0.0);
float line(float d,float w,float aa) {
	return 1.0-smoothstep(w,w+aa,abs(d));
}
void fragment() {
	vec2 p = (UV-.5)*2.045;
	float r = length(p);
	float a = atan(p.y,p.x+.00001);
	float aa = max(fwidth(r),.0014);
	float edge = line(r-.991,.005,aa);
	float inner = line(r-.965,.0018,aa);
	float teeth = step(.976,cos(a*48.)) * smoothstep(.91,.929,r) * (1.-smoothstep(.963,.974,r));
	float halo = exp(-24.*abs(1.-r));
	float wave = .5+.5*cos(r*32.-cast.x*14.+sin(a*8.)*.35);
	// Eight curved shutters share a small engraved collar at the cast origin.
	// The perimeter stays copper even when the shutters become vulnerable.
	float sector = fract(a/TAU*8.+.13*cast.y);
	float blade_radius = .14+cast.y*.12+sector*sector*.22;
	float lid = line(r-blade_radius,.003,aa) * smoothstep(.02,.13,sector);
	float pupil = line(r-.21,.0045,aa)*cast.y;
	float tracer = line(r-mix(.14,.97,cast.x),.003,aa);
	vec3 copper = vec3(.68,.32,.19);
	vec3 pearl = vec3(.67,.89,.92);
	vec3 ink = mix(copper,pearl,cast.y*.79);
	float engraving = max(edge,max(inner*.78,teeth*.8));
	float eye = max(lid*.68,pupil*.63);
	float mask = (1.-smoothstep(.999,1.006,r));
	float alpha = mask*(.09+wave*.025+halo*.13+max(engraving,max(eye,tracer*.27))*.72);
	vec3 color = mix(copper*.37,mix(ink,pearl,cast.y*.42),max(eye,tracer*.49));
	color = mix(color,mix(copper,vec3(.79,.65,.45),cast.y*.52),engraving);
	if (abs(cast.z)>.1) {
		float age = cast.w;
		float crest = cast.z>0. ? age : 1.-age;
		float ripple = exp(-21.*abs(r-crest));
		float veins = pow(max(0.,cos(a*9.+sin(r*9.)*.72)),18.);
		alpha = mask * (1.-age)*(engraving*.56+ripple*.72+eye*.37+veins*ripple*.65);
		color = mix(cast.z<0.?pearl:copper,vec3(1.,.98,.85),ripple);
	}
	ALBEDO = color;
	ALPHA = clamp(alpha,0.,.94);
}

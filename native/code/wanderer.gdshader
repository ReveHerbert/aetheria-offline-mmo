shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D wool : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D etch : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 rest;

void vertex() {
	rest = VERTEX;
	if (UV2.x>.001) {
		float wind = TIME*1.72 + dot(MODEL_MATRIX[3].xz, vec2(.37,.21)) + dot(VERTEX, vec3(3.2,5.6,-2.8));
		float gust = sin(wind) + .28*sin(wind*2.7+VERTEX.z*11.);
		VERTEX += UV2.x * vec3(.014*gust, .005*sin(1.83*wind), .008*cos(wind));
	}
}

// Surface gradient in the deformed local coordinates. Clamp the slope
// so a turned seam cannot produce a sharp flash at the edge of a fold.
vec3 relief(vec3 pos, vec3 n, float h) {
	vec3 u=dFdx(pos);
	vec3 v=dFdy(pos);
	vec3 a=cross(v,n);
	vec3 b=cross(n,u);
	vec3 d=a*dFdx(h)+b*dFdy(h);
	float det=dot(a,u);
	return normalize(n-d*sign(det)/max(1e-10,max(abs(det),3.7*length(d))));
}

void fragment() {
	vec2 p=vec2(rest.x+rest.z*.61,rest.y-rest.z*.78);
	vec3 dye=pow(max(COLOR.rgb,vec3(.0)),vec3(2.2));
	vec3 grain=texture(wool,p*1.65).rgb;
	vec3 wear=texture(etch,p*3.48).rgb;
	float angle=1.-clamp(abs(dot(VIEW,NORMAL)),.0,1.);
	float rim=angle*angle;
	// Retain the same dye values under the preview's Mobile renderer.
	if (OUTPUT_IS_SRGB) {
		grain=pow(grain,vec3(2.2));
		wear=pow(wear,vec3(2.2));
	}
	float frost=smoothstep(.26,.65,wear.g+grain.b*.28);
	vec2 wave=vec2(67.*p.x-82.*p.y,108.*p.x+92.*p.y);
	vec2 ribs=cos(wave*TAU)*(vec2(1.)-smoothstep(vec2(.19),vec2(.72),fwidth(wave)));
	float nap=clamp(.24+1.6*grain.g+.08*ribs.x+.045*ribs.y,.0,1.);
	float salt=frost*frost*(.35+.65*abs(NORMAL.y));
	float stroke=p.x*23.+p.y*5.7+.51*sin(19.*p.y+8.*p.x)+.32*sin(p.x*11.+rest.z*9.);
	vec2 tooth=vec2(stroke,stroke*2.7+.14*rest.z);
	vec2 raised=cos(tooth)*(vec2(1.)-smoothstep(vec2(.49),vec2(2.1),fwidth(tooth)));
	float brush=.71*raised.x+.29*raised.y;
	float rub=smoothstep(.028,.21,grain.b)*(.64+.36*brush);
	vec3 wool_dye=dye*(.41+.96*nap+.37*brush)*vec3(.73,.85,1.08);
	wool_dye+=grain*.024+vec3(.015,.028,.049)*rim+vec3(.011,.014,.026)*rub;
	wool_dye+=vec3(.047,.079,.102)*salt*(.61+.39*rub);
	// Wind has teased the silver strands away from the darker locks.
	float hair=(1.-smoothstep(.081,.182,rest.y))*smoothstep(.078,.22,dye.g)*(1.-UV.x);
	float fiber=rest.x*177.+rest.z*52.+sin(24.*rest.y+11.*rest.x)*1.47;
	float strands=cos(fiber)*(1.-smoothstep(.62,2.1,fwidth(fiber)));
	wool_dye=mix(wool_dye,dye*(.78+.22*strands+.19*brush)+vec3(.091,.102,.107)*rim,hair);
	vec3 old_silver=mix(dye*.53,dye*1.28,smoothstep(.035,.26,wear.g));
	old_silver=mix(old_silver,vec3(.039,.084,.085),.32*(1.-frost));
	vec3 tint=mix(wool_dye,old_silver,UV.x);
	float pearl=clamp(UV.y,0.,1.);
	vec3 thinfilm=mix(vec3(.33,.56,.74),vec3(.79,.71,.56),.5+.5*sin(angle*7.3+grain.r*7.));
	tint=mix(tint,dye*.78+thinfilm*(.12+.33*rim),pearl);
	float height=mix(.00069*nap+.0004*salt+.0038*brush+.00046*hair*strands,.00021*wear.g,UV.x)*(1.-pearl);
	NORMAL=relief(VERTEX,NORMAL,height);
	float gloss=mix(.76-.21*nap,.28+.28*wear.g,UV.x);
	float alloy=.77*UV.x;
	vec3 shine=pearl*dye*(.071+.12*rim);
	if (UV.y>1.2) {
		// The cold horizon appears upside down inside the drop. Keep it
		// readable in oblique view without a full-screen refractive pass.
		float tide=smoothstep(-.14,.32,NORMAL.y-.22*NORMAL.x);
		float light=pow(max(0.,dot(NORMAL,normalize(vec3(-.31,-.42,.84)))),12.);
		tint=mix(vec3(.13,.46,.51),vec3(.018,.087,.111),tide);
		tint+=rim*vec3(.46,.79,.87)+light*.45;
		shine=tint*(.32+.36*rim)+light*.39;
		gloss=.12;
		alloy=.19;
	}
	ALBEDO=OUTPUT_IS_SRGB ? pow(max(tint,vec3(.0)),vec3(1./2.2)) : tint;
	METALLIC=alloy;
	ROUGHNESS=mix(gloss,.22,pearl*.72);
	EMISSION=shine;
	SPECULAR=.26+.26*UV.x+.22*pearl;
}

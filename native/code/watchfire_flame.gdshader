shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
instance uniform vec3 watch = vec3(0.,1.,0.);
varying float height;
varying float seed;
varying float cinder_life;
void vertex() {
	height = UV.y;
	seed = UV.x;
	float t = watch.x * mix(23.,10.,watch.z);
	cinder_life = fract(t*.071-seed*3.3);
	if (seed < 0.) {
		VERTEX.x += cinder_life*(.24+.16*sin(seed*54.+t*.36));
		VERTEX.z += cinder_life*.13*cos(seed*19.+t*.3);
		VERTEX.y += cinder_life*(1.13+.22*sin(seed*37.));
	} else {
		VERTEX.x += height*height*(.16*sin(t+seed*19.+height*3.1)+.065*cos(t*1.9+seed*9.));
		VERTEX.z += height*height*.115*cos(t*1.17+seed*23.-height*4.);
		VERTEX.y = .978 + (VERTEX.y-.978)*(.75+.23*watch.y+.15*sin(t+seed*12.));
	}
}
void fragment() {
	if (seed < 0.) {
		ALBEDO = mix(vec3(.82,.37,.09), vec3(.90,.73,.43), 1.-cinder_life);
		ALPHA = watch.y*.81*sin(3.14159*cinder_life);
	} else {
		// Thin lateral edges, a warm fuel bed and a darker blue upper plume.
		float middle = abs(dot(normalize(NORMAL),normalize(VIEW)));
		float core = (1.-smoothstep(.17,.74,height))*smoothstep(.16,.88,middle);
		vec3 bed = mix(vec3(.62,.27,.078),vec3(.62,.76,.80),smoothstep(.075,.35,height));
		ALBEDO = mix(vec3(.10,.29,.45),bed,core);
		ALPHA = watch.y*(.14+.41*middle+.13*core)*(1.-smoothstep(.59,1.,height));
	}
}

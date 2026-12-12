shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled, shadows_disabled;

uniform vec3 tint : source_color;
uniform int school;
instance uniform float age = 0.;
instance uniform float brilliance = 1.;

// Each vertex carries a time of arrival, a width and a height of drift.
// The clock belongs to the spell group, so even the embers pause in a menu.
void vertex() {
	float t = clamp((age-UV.x)/max(.08,COLOR.g),0.,1.);
	vec4 eye = MODELVIEW_MATRIX * vec4(VERTEX,1.);
	float gust = sin(t*2.7 + VERTEX.x*3.4 + VERTEX.z*2.6);
	eye.xyz += (MODELVIEW_MATRIX * vec4(.044*gust*t,t*COLOR.b,.023*gust*t,0.)).xyz;
	if (UV2.y < .5) {
		// In the ribbon mesh the normal stores the tangent to the stroke.
		vec2 path = (MODELVIEW_MATRIX*vec4(NORMAL,0.)).xy;
		vec2 across = vec2(-path.y,path.x) / max(.001,length(path));
		float span = (1.-.49*t*t)*mix(.91,1.26,brilliance);
		if (school==5) span *= .78+.21*gust;
		if (school==4) span *= 1.+.23*gust;
		eye.xy += across * UV2.x * UV.y * span;
	}
	POSITION = PROJECTION_MATRIX*eye;
}

void fragment() {
	float t = clamp((age-UV.x)/max(.08,COLOR.g),0.,1.);
	float attack = smoothstep(.0,.052,t);
	float decay = 1.-smoothstep(.17,1.,t);
	float hold = attack*decay;
	if (school==2) {
		float echo = exp(-370.*(t-.43)*(t-.43));
		hold *= exp(-4.7*t)+.68*echo;
	}
	float core;
	float energy;
	float glint = 0.;
	// Each spell's leading edge burns white for a few frames. Behind it
	// the school colour remains readable even with several simultaneous casts.
	float head = exp(-78.*(t-.102)*(t-.102));
	if (UV2.y<.5) {
		float r = abs(UV.y);
		float aa = clamp(fwidth(r)*.33,.012,.33);
		core = 1.-smoothstep(.08,.205+aa,r);
		float mist = exp(-3.9*r)*(1.-smoothstep(.66,1.,r));
		energy = .61*core+.75*mist;
		if (school==0) {
			// A gold-green vein appears between the barbs.
			float vein = .5+.5*cos(UV.x*93.-t*8.);
			glint += core*vein*.45;
		} else if (school==1) {
			glint += .28*core;
		} else if (school==2) {
			glint += .54*core;
		} else if (school==3) {
			glint += pow(.5+.5*cos(126.*UV.x-7.*t),6.)*core*.62;
		} else if (school==4) {
			float ripple = sin(57.*UV.x-6.*t);
			float caustic = exp(-14.*abs(UV.y-.42*ripple));
			energy = .26*core+.68*(1.-smoothstep(.19,1.,r))+.34*caustic;
			glint += .79*caustic;
		} else if (school==5) {
			float eddy = sin(67.*UV.x-9.*t+2.*sin(4.*UV.y-5.*t));
			float fire = exp(-6.*abs(UV.y+.17*eddy));
			energy = .26*core+.86*exp(-3.5*r*r)+.39*fire;
			glint += .87*fire;
		} else if (school==6) {
			glint += .37*core*(1.-t);
		}
	} else {
		// Cut ice, thorns and leaves retain their chiseled side faces.
		core = UV2.x;
		energy = .30 + .54*core + .15*smoothstep(.72,.99,UV.y);
		if (school==1) {
			float tip = exp(-23.*abs(UV.y-.83+t*.52));
			glint += .59*tip+.24*core;
		}
	}
	glint += (.19+.49*head)*core;
	vec3 white = (school==6 || school==0) ? vec3(1.10,1.33,.94) : vec3(1.03,1.22,1.49);
	ALBEDO = mix(tint,white,clamp(glint,0.,1.))*(1.+brilliance*(.17+.59*head)*core);
	ALPHA = clamp(hold*energy*COLOR.r*mix(.89,1.66,brilliance)*(1.-smoothstep(.85,1.,age)),0.,1.);
}

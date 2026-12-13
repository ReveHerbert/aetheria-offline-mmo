shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// One transparent surface in draw order, with simulation seconds supplied by
// Magic.advance. A room transition can therefore remove the entire contact.
uniform sampler2D opaque_depth : hint_depth_texture, repeat_disable, filter_nearest;
instance uniform vec4 phase = vec4(0.,1.,.55,1.);
instance uniform vec4 tincture = vec4(.25,.68,1.,1.);
instance uniform vec2 scatter = vec2(.5,1.);
instance uniform float soft_contact = 0.;
varying float strength;
varying float age;
varying float grain_id;
varying float eye_distance;

mat2 turn(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}

void vertex() {
	float layer = UV2.x;
	float family = tincture.w;
	float t = max(phase.x,0.);
	float power = phase.y;
	float height = phase.z;
	float k = fract(UV2.y*3.79+scatter.x);
	float j = fract(UV2.y*7.31+scatter.x*1.83);
	grain_id = k;
	float spread = (.51+.49*power);
	vec3 p = vec3(0.,height,0.);
	vec2 billboard = vec2(0.);
	vec3 v = VERTEX;
	v.xz = turn((scatter.x-.5)*1.24)*v.xz;
	strength = phase.w;
	age = t;
	if (layer < .5) {
		p = vec3(UV.x*.91,.0,UV.y*1.14+.11)*power;
		p.y = .056;
		strength *= scatter.y;
		if (family == 6.) strength = 0.;
	} else if (layer < 1.5) {
		// Pressure drives the first cloud outwards. Smoke then lifts while
		// the dense cold mist sinks and spreads at the base of the target.
		float plume = clamp((t-k*.072)/(.54+j*.31),0.,1.);
		age = plume;
		p.xz = (v.xz+vec2(.0,.36))*(1.-exp(-4.7*t))*.55*spread;
		p.y = .17+v.y*.33*plume+height*(.18+.45*k);
		if (family == 5. || family == 6.) p.y += .76*plume;
		if (family == 1. || family == 4.) p.y = mix(p.y,.15,.91*plume);
		billboard = turn(k*6.28+.67*plume)*(UV*vec2(1.12,.84))*(.21+.53*plume+.15*j)*spread;
		strength *= smoothstep(.0,.085,plume)*(1.-smoothstep(.19,1.,plume));
	} else if (layer < 2.5) {
		// The shortest-lived part, a shallow lens of light at the hit.
		// In the softer setting the pearl glows on contact, swells once
		// and recedes. Keep the impact point and incoming line unchanged.
		age = t/mix(.175,.31,soft_contact);
		billboard = UV * vec2(.58,.47)*spread*(.59+.69*age);
		float pearl = (.32+.31*smoothstep(.0,.044,t))*(1.-smoothstep(.12,1.,age));
		strength *= mix(1.-smoothstep(.0,1.,age),pearl,soft_contact);
	} else if (layer < 4.5) {
		bool chips = layer < 3.5;
		float elapsed = max(0.,t-j*(chips ? .063 : .024));
		float life = chips ? .39+.39*k : .16+.25*k;
		float u = elapsed/life;
		age = u;
		float drag = chips ? 2.1 : 3.8;
		float drop = chips ? 10.1 : 8.7;
		v.z += chips ? 1.19 : 2.34;
		v.xz *= spread * mix(1.,.78,soft_contact);
		strength *= mix(1.,chips ? .83 : .55,soft_contact);
		if (family == 4.) v.y += .72;
		if (family == 5. || family == 6.) {
			// Ash and pollen ride the hot updraft.
			drop = 2.1;
			v.y = .82+.52*abs(v.y);
		}
		if (family == 6.) v.xz *= .48;
		// Sample the incoming speed at contact once. The later the sample,
		// the less time remains in the bounce. Ice skips, water spreads.
		float impact = sqrt(v.y*v.y+2.*drop*(height-.038));
		float landing = (v.y+impact)/drop;
		float rebound = max(0.,elapsed-landing);
		float glide = exp(-drag*elapsed);
		float drag_integral = (1.-glide)/drag;
		p.y += v.y*elapsed-.5*drop*elapsed*elapsed;
		v.y -= drop*elapsed;
		if (rebound > 0.) {
			float restitution = family == 1. ? .39 : (family == 4. ? .07 : .26);
			if (family == 0. || family == 2.) restitution = .15;
			float reflected = impact*restitution;
			p.y = .038+max(.0,reflected*rebound-.5*drop*rebound*rebound);
			v.y = drop*rebound < 2.*reflected ? reflected-drop*rebound : 0.;
			// Lose 49% of tangential velocity at the same instant. Keep the
			// spark's apparent bearing consistent with its displacement.
			drag_integral -= .49*(exp(-drag*landing)-glide)/drag;
			glide *= .51;
		}
		p.xz = v.xz*drag_integral;
		strength *= smoothstep(.0,.052,u)*(1.-smoothstep(.27,1.,u));
		if (chips) {
			float spin = 6.28*j+(j-.48)*u*9.8;
			vec2 shape = vec2(.064,.037);
			if (family == 0.) {
				spin += .45*sin(6.28*k+u*7.);
			} else if (family == 1.) {
				shape = vec2(.094,.025);
			} else if (family == 4.) {
				float splash = smoothstep(.0,.041,rebound);
				shape = mix(vec2(.043,.053),vec2(.083,.017),splash);
				spin = 0.;
				strength *= 1.-smoothstep(.034,.12,rebound);
			} else if (family == 5. || family == 7.) {
				shape = vec2(.026,.061);
				spin = .41*sin(6.28*k+u*5.);
			}
			billboard = turn(spin)*(UV*shape)*(.47+.87*j)*spread;
		} else {
			v.xz *= glide;
			vec2 flight = (MODELVIEW_MATRIX*vec4(v,0.)).xy;
			vec2 bearing = flight/max(.001,length(flight));
			float half_length = .027+min(.19,.027*length(flight));
			billboard = bearing*UV.x*half_length + vec2(-bearing.y,bearing.x)*UV.y*(.018+.016*k);
		}
	} else {
		// A shallow fan that shears along the incoming line on the floor.
		float u = clamp((t-.019-.049*k)/(.24+.08*j),0.,1.);
		float advance = 1.-(1.-u)*(1.-u);
		age = u;
		vec2 tangent = normalize(VERTEX.xz);
		vec2 side = vec2(-tangent.y,tangent.x);
		p.xz = (VERTEX.xz*.245*advance+tangent*UV.x*(.47-.28*u)+side*(.04*UV.y+.16*(k-.5)))*power;
		p.y = .076+.023*sin(u*3.14159);
		strength *= scatter.y*smoothstep(.0,.12,u)*(1.-smoothstep(.16,1.,u));
		if (family == 6.) strength = 0.;
	}
	vec4 eye = MODELVIEW_MATRIX*vec4(p,1.);
	eye.xy += billboard;
	eye_distance = -eye.z;
	// With the brief spray over, collapse all quads except the residue.
	POSITION = strength < .002 ? vec4(2.,2.,2.,1.) : PROJECTION_MATRIX*eye;
}

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float grain(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash21(cell),hash21(cell+vec2(1.,0.)),f.x),
		mix(hash21(cell+vec2(0.,1.)),hash21(cell+vec2(1.)),f.x),f.y);
}

// These are broken, directional marks. Keep them smaller than the spell's
// area, with no solid circles that could be read as an enemy warning.
vec4 residue(vec2 uv, float t, vec3 tint, float family) {
	vec2 p = uv+vec2(0.,.11);
	float r = length(p);
	float a = atan(p.y,p.x+.00001);
	float split = grain(p*5.+scatter.x*9.);
	float flecks = grain(p*24.+split*1.31);
	float front = min(1.18,.13+t*4.85);
	float wave = r+.24*(split-.5)+.095*(flecks-.5);
	float footprint = (1.-smoothstep(front-.12,front,wave))*(1.-smoothstep(.29,.83,wave));
	footprint *= 1.-smoothstep(.82,.99,r);
	float fracture = abs(sin(a*6. + floor(split*3.)*.28 + r*2.7 + .31*flecks))*r;
	float seam = 1.-smoothstep(.002,.021+.4*fwidth(fracture),fracture);
	float rim = exp(-abs(front-wave)*18.);
	float fade = 1.-smoothstep(.29,1.37,t);
	float heat = exp(-5.*t);
	vec3 base = vec3(.014,.022,.039);
	float opacity = .35;
	if (family == 1.) {
		// Frost feathers extend out of the main fracture in oblique steps.
		float spur = abs(fract(14.*r+fracture*5.+split*.32)-.5);
		float fern = (1.-smoothstep(.03,.24,spur))*(1.-smoothstep(.025,.19,fracture));
		float ice = clamp(.18+.64*seam+.39*fern+.32*flecks,0.,1.);
		base = mix(vec3(.056,.16,.24),tint,ice)+vec3(.58,.79,.9)*rim;
		opacity = .32+.44*ice;
	} else if (family == 4.) {
		// Short capillary ripples across a wet patch.
		float caustic = pow(.5+.5*cos(r*29.-t*18.+split*2.3),7.);
		base = mix(base,tint,.14+.78*caustic);
		opacity = .18+.42*caustic;
		fade *= 1.-smoothstep(.31,.85,t);
	} else if (family == 0.) {
		base += tint*(.17+.84*seam*(1.-t)+.64*rim);
		opacity = .21+.33*seam;
	} else {
		// Ionised stone and blue fire cool to an uneven charcoal scuff.
		float char_strength = family == 5. ? .58 : .33;
		float fissure = seam*flecks+rim*.81+.16*split;
		base += tint*(fissure*(.23+1.93*heat)+.37*heat);
		opacity = char_strength*(.59+.64*flecks)+fissure*.31;
	}
	return vec4(base,footprint*fade*opacity);
}

void fragment() {
	float layer = UV2.x;
	float family = tincture.w;
	vec3 tint = tincture.rgb;
	vec3 silver = mix(vec3(1.44,1.76,1.89),vec3(1.32,1.46,1.42),soft_contact);
	float raw = texture(opaque_depth,SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV*2.-1.,raw);
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ndc.z = raw*2.-1.;
	#endif
	vec4 back = INV_PROJECTION_MATRIX*vec4(ndc,1.);
	float clearance = -back.z/max(.00001,back.w)-eye_distance;
	float soften = smoothstep(.0,.061,clearance);
	vec4 ink;
	if (layer < .5 || layer > 4.5) {
		// Require opaque ground beneath the mark. On a shoreline the stain
		// stops at solid stone instead of extending across open air.
		float floor_y = (INV_VIEW_MATRIX*vec4(back.xyz/max(.00001,back.w),1.)).y;
		soften *= 1.-smoothstep(.09,.23,abs(floor_y));
		if (layer < .5) {
			ink = residue(UV,age,tint,family);
		} else {
			float glint = exp(-5.*abs(UV.y))*(1.-smoothstep(.0,1.,abs(UV.x)));
			ink = vec4(mix(tint,silver,glint*.62),glint*.84);
		}
	} else if (layer < 1.5) {
		float turb = grain(3.*UV+vec2(grain_id*13.,age));
		float mist = 1.-smoothstep(.04,.96,length(UV)+.32*(turb-.5));
		vec3 vapour = mix(vec3(.19,.23,.33),tint,family == 5. ? .39 : .67);
		ink = vec4(vapour+.32*exp(-age*5.),mist*(.11+.18*turb));
		soften = smoothstep(.0,.27,clearance);
	} else if (layer < 2.5) {
		float r = length(UV);
		float focus = exp(-24.*r*r);
		ink = vec4(mix(tint,silver,focus),.91*focus+.46*exp(-4.9*r)*(1.-r));
	} else if (layer < 3.5) {
		vec2 q = UV;
		float bevel = abs(q.y+.16*q.x);
		float fleck = 1.-smoothstep(.68,.98,abs(q.x)+bevel);
		float facet = .38+.54*step(.0,q.y+.16*q.x);
		vec3 crystal = tint*facet+silver*exp(-18.*bevel)*.51;
		if (family == 0.) {
			// A tapered leaflet with an off-centre fold along its vein.
			float leaf = abs(q.y-.16*(1.-q.x*q.x));
			fleck = 1.-smoothstep(.54,.91,q.x*q.x+leaf);
			crystal = tint*(.41+.38*facet)+silver*.24*exp(-16.*leaf);
		} else if (family == 4.) {
			float edge = length(q);
			fleck = 1.-smoothstep(.65,.94,edge);
			crystal = mix(tint*.37,silver,exp(-8.*abs(edge-.56)));
		}
		ink = vec4(crystal,fleck*.93);
	} else {
		float edge = abs(UV.y);
		if (family == 2.) {
			// Split the discharge into two short changes of direction.
			float kink = abs(UV.x+.29)-abs(UV.x-.29);
			edge = abs(UV.y+kink*(grain_id-.5)*1.1);
		}
		float taper = 1.-smoothstep(.07,1.,abs(UV.x));
		float spark = taper*(1.-smoothstep(.0,.95,edge));
		ink = vec4(mix(tint,silver,spark),spark*.97);
	}
	ALBEDO = max(ink.rgb,vec3(.0));
	ALPHA = clamp(ink.a*strength*soften,.0,.96);
}

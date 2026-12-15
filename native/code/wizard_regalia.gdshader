shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brocade : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform int surface_kind = 3;
varying vec3 local_point;
varying vec3 local_normal;
varying float drape;

// The cape is cut in elliptical courses around its shoulder joint. Compare
// each vertex with the unpleated pattern to locate real hollows and ridges.
// The skirt, arms and mantle are built around their own local origins.
float cape_drape(vec3 point) {
	float drop = -point.y;
	if (drop < .10 || (drop < .50 && point.z > -.145)) {
		return 1.;
	}
	// The mounted pattern shortens the last two courses.
	float hem = drop > .79 && drop < 1.0 ? .84 : 1.255;
	vec3 section = mix(vec3(.325,.134,-.026), vec3(.311,.144,-.138),
			clamp((drop-.20)/.51,0.,1.));
	section = mix(section, vec3(.51,.21,-.255), clamp((drop-.71)/(hem-.71),0.,1.));
	if (drop > hem+.015) {
		section = vec3(.53,.215,-.285);
	}
	vec2 cut = vec2(point.x,point.z-section.z)/section.xy;
	float ridge = smoothstep(.89,1.105,length(cut));
	float under_yoke = mix(.69,1.,smoothstep(.16,.65,drop));
	return mix(.59,1.10,ridge) * under_yoke;
}

void vertex() {
	// The separate trim was cut flatter than the wool. Ease its two rows
	// over the first full pleat so the cloth cannot break through the metal.
	// Mounted coats have the same strip at the shorter hem.
	if (surface_kind == 2 || surface_kind == 4) {
		float offset = VERTEX.y - (VERTEX.y > .5 ? .57 : .155);
		bool bottom = abs(offset-.035) < .0002;
		bool top = abs(offset-.064) < .0002;
		if (bottom || top) {
			vec2 radius = vec2(.462,bottom ? .398 : .397);
			vec2 ring = (VERTEX.xz+vec2(0.,.07))/radius;
			if (length(ring) > .91) {
				float a = atan(ring.x,ring.y);
				float tuck = 1.+.056*(sin(11.*a+.26)+.43*sin(19.*a));
				VERTEX.xz = normalize(ring)*vec2(.468,.398)*tuck-vec2(0.,.07);
			}
		}
	}
	local_point = VERTEX;
	local_normal = NORMAL;
	drape = surface_kind == 3 ? cape_drape(VERTEX) : 1.;
}

// Aglets, braid and the fine stitched borders should resolve softly when
// the whole garment occupies only a few dozen pixels on screen.
float stitch(float d, float width) {
	float px = max(.0001,fwidth(d));
	return (1. - smoothstep(.40*width,width+.48*px,abs(d))) * min(1.,1.4*width/px);
}

// Perturb the visible surface using the slope of the raised thread. The
// derivatives come from view space, so the embroidery turns with each joint.
vec3 relief_normal(vec3 n, vec3 point, float height) {
	vec3 dx = dFdx(point);
	vec3 dy = dFdy(point);
	vec3 a = cross(dy,n);
	vec3 b = cross(n,dx);
	float area = dot(dx,a);
	vec3 slope = (dFdx(height)*a+dFdy(height)*b)*sign(area)/max(abs(area),.0000001);
	return normalize(n - slope * min(1.,.46/max(.0001,length(slope))));
}

void fragment() {
	vec2 textile_uv = vec2(local_point.x + local_point.z * 0.62, local_point.y - local_point.z * 0.27);
	float grain = dot(texture(weave, textile_uv * 8.5).rgb, vec3(0.25, 0.55, 0.2));
	// The dyes belong to the garment. The sampled yarn alters their value
	// within a narrow range, preserving both the black cloth and pale linen.
	if (surface_kind == 3) {
		vec2 threads = textile_uv * vec2(430., 340.);
		vec2 footprint = fwidth(threads);
		vec2 filtered = 1. - smoothstep(vec2(.20), vec2(.85), footprint);
		vec2 warp_weft = cos(fract(threads) * 6.28318) * filtered;
		// Project the cloth from three axes so the repeat keeps its width
		// around the shoulders, the raised collar and the back of the cape.
		vec3 axis = local_normal / max(length(local_normal), .0001);
		vec3 weight = pow(abs(axis),vec3(6.));
		weight /= max(dot(weight,vec3(1.)),.001);
		vec3 p = local_point * 1.15;
		vec3 thread = texture(brocade,vec2(p.z,-p.y)+.5).rgb * weight.x;
		thread += texture(brocade,p.xz+.5).rgb * weight.y;
		thread += texture(brocade,vec2(p.x,-p.y)+.5).rgb * weight.z;
		// These vertex dyes are baked in linear color. Evaluate them and the
		// photographed cloth in one space before limiting the brightest silk.
		vec3 dye = pow(clamp(COLOR.rgb,vec3(0.),vec3(1.)),vec3(1./2.2));
		vec3 yarn = OUTPUT_IS_SRGB ? thread : pow(max(thread,vec3(0.)),vec3(1./2.2));
		float glint = smoothstep(.26,.60,dot(yarn,vec3(.25,.55,.2)));
		vec3 cloth = mix(yarn,dye,.45);
		float peak = max(cloth.r,max(cloth.g,cloth.b));
		float excess = max(peak-.30,0.);
		cloth *= 1. - excess*excess / ((excess+.14)*max(.001,peak));

		vec3 q = local_point;
		float body = smoothstep(.094,.13,q.y);
		float skirt = body*(1.-smoothstep(1.015,1.088,q.y));
		float shoulder = smoothstep(1.30,1.54,q.y);
		// Follow the eleven deep pleats and nineteen shallower tucks cut
		// into each elliptical course. The front has a higher curved hem.
		float flare = 1.-smoothstep(.19,.89,q.y);
		vec2 ellipse = vec2(q.x,(q.z+.07*flare)*1.17);
		float angle = atan(ellipse.x,ellipse.y+.000001);
		float roll = sin(11.*angle + .8*q.y) + .43*sin(19.*angle);
		float trough = 1.-smoothstep(-1.12,.26,roll);
		float gather = smoothstep(.61,1.02,q.y)*(1.-smoothstep(1.09,1.37,q.y));
		float fold = clamp(.35+.39*roll,0.,1.);
		float cut = q.y-.155-.024*cos(angle);
		float belt = 1.-smoothstep(.033,.128,abs(q.y-1.052));
		float throat = shoulder*(1.-smoothstep(.104,.238,length(q.xz)));
		float ridge = .5+.5*sin(14.*angle + 3.*q.y);
		cloth *= 1.-(.25*skirt+.19*gather)*trough-.27*belt-.39*throat;
		cloth *= 1.-.19*shoulder*(1.-ridge);
		// Velvet is darker in the nap. The crest of each fold keeps a
		// little sky color, as does the worn pile along the shoulder.
		float pile = 1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.);
		cloth *= mix(vec3(.835,.85,.885),vec3(.98,.99,1.),pile*pile);
		cloth += vec3(.012,.017,.024)*(fold*skirt+ridge*shoulder);
		// Double braid with a scalloped inner edge. The points are picked
		// out in tarnished silver where the cut opens over a raised pleat.
		float edge = q.y+1.335-.056*clamp((q.z+.285)/.215,-1.,1.);
		float border = mix(edge,cut,body);
		float facing = 1.-smoothstep(.092,.115,border);
		float scallop = .5+.5*sin(11.*angle+.26);
		float vine = cut-.109-.043*scallop;
		float braid = max(stitch(border-.066,.0075),stitch(border-.088,.004));
		float loop = max(stitch(vine,.0043),stitch(vine-.013,.0028));
		float bud = stitch(abs(vine-.029)+.025*(1.-scallop),.0055);
		braid = max(braid,skirt*max(.70*loop,bud));
		// Silver quills fan out from the collar. Each narrow shaft forks
		// toward the outside of its leaf, fading into the front clasp.
		float spread = length(vec2(q.x,q.z*1.36));
		float yoke = shoulder*smoothstep(.15,.193,spread)*(1.-smoothstep(.278,.355,spread));
		float leaf = abs(fract(18.*angle/TAU+.5)-.5);
		float barb = abs(spread-.23)-(.045-.36*leaf*leaf);
		float quill = max(stitch(leaf,.038),stitch(barb,.0035)*(1.-smoothstep(.28,.35,leaf)));
		braid = max(braid,.57*yoke*quill);
		float cuff = (1.-smoothstep(-.263,-.231,q.y))*smoothstep(-.514,-.47,q.y);
		float wrist = q.z+.11*(q.y+.39)-.134;
		braid = max(braid,cuff*max(stitch(wrist,.0065),stitch(wrist+.029,.004)));
		cloth *= mix(vec3(1.),vec3(.46,.51,.58),facing);
		cloth *= 1.-.20*cuff*smoothstep(.092,.131,q.z);
		vec3 silver = mix(vec3(.36,.323,.269),vec3(.585,.585,.544),.32+.54*glint);
		cloth = mix(cloth,silver,braid*.84);
		float height = .006*skirt*fold+.0035*ridge*shoulder+.0015*braid+.00045*glint;
		NORMAL = relief_normal(NORMAL,VERTEX,height);
		// At a subpixel fold, MSAA can shade outside the triangle. Keep
		// the interpolated light within the range of the original pleats.
		cloth *= clamp(drape, .40, 1.10) * (.94 + grain*.17 + .028*(warp_weft.x+warp_weft.y));
		cloth = clamp(cloth, vec3(0.), vec3(1.));
		ALBEDO = OUTPUT_IS_SRGB ? cloth : cloth * cloth;
		ROUGHNESS = .94 - .16*glint - .20*braid;
		SPECULAR = .17 + .085*glint + .10*braid;
	} else if (surface_kind == 2) {
		// A blackened bronze shaft with fine fluting, just below the socket.
		vec3 q = local_point;
		vec2 axis = vec2(.102,.23)+(q.y+1.052)*vec2(.099,.065)/1.689;
		vec2 delta = q.xz-axis;
		float shaft = (1.-smoothstep(.024,.033,length(delta)))*(1.-smoothstep(.431,.48,q.y));
		float flute = cos(8.*atan(delta.x,delta.y+.000001)+q.y*2.);
		float wear = smoothstep(.32,.68,grain);
		vec3 alloy = mix(vec3(.84,.88,.94),vec3(1.06,1.02,.96),wear);
		alloy *= mix(1.,.65+.095*flute,shaft);
		ALBEDO = clamp(COLOR.rgb,vec3(0.),vec3(1.)) * alloy;
		METALLIC = .62-.22*shaft;
		ROUGHNESS = .60-.18*wear+.08*shaft;
		SPECULAR = .35;
	} else {
		ALBEDO = COLOR.rgb * (.96 + grain * .13);
		ROUGHNESS = .77;
		SPECULAR = .24;
	}
}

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
	local_point = VERTEX;
	local_normal = NORMAL;
	drape = surface_kind == 3 ? cape_drape(VERTEX) : 1.;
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
		vec3 cloth = mix(yarn,dye,.38);
		float peak = max(cloth.r,max(cloth.g,cloth.b));
		float excess = max(peak-.30,0.);
		cloth *= 1. - excess*excess / ((excess+.14)*max(.001,peak));

		// A turned hem follows the curl at the foot of the full-length cape.
		// A thin aged braid above the facing softens to its footprint at distance.
		float edge = local_point.y + 1.335 - .056*clamp((local_point.z+.285)/.215,-1.,1.);
		float facing = 1. - smoothstep(.062,.085,edge);
		float footprint_y = max(.004,fwidth(edge));
		float braid = (1. - smoothstep(.004,.009+footprint_y*.5,abs(edge-.086)))
				* min(1.,.020/footprint_y);
		cloth *= mix(vec3(1.),vec3(.57,.62,.67),facing);
		cloth = mix(cloth,vec3(.415,.364,.282),braid*.73);
		// At a subpixel fold, MSAA can shade outside the triangle. Keep
		// the interpolated light within the range of the original pleats.
		cloth *= clamp(drape, .40, 1.10) * (.94 + grain*.17 + .028*(warp_weft.x+warp_weft.y));
		cloth = clamp(cloth, vec3(0.), vec3(1.));
		ALBEDO = OUTPUT_IS_SRGB ? cloth : cloth * cloth;
		ROUGHNESS = .94 - .16*glint - .20*braid;
		SPECULAR = .17 + .085*glint + .10*braid;
	} else if (surface_kind == 2) {
		ALBEDO = COLOR.rgb * (.76 + .51 * grain);
		METALLIC = .55;
		ROUGHNESS = .41 + .18 * (1. - grain);
		SPECULAR = .43;
	} else {
		ALBEDO = COLOR.rgb * (.96 + grain * .13);
		ROUGHNESS = .77;
		SPECULAR = .24;
	}
}

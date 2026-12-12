shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D velvet : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D etching : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 joint;

void vertex() {
	joint = VERTEX;
	if (UV2.x>.001 && joint.y<.65) {
		float phase = TIME*1.67 + dot(MODEL_MATRIX[3].xz, vec2(.37,.21)) + dot(joint, vec3(3.2,5.6,-2.8));
		float gust = sin(phase) + .28*sin(phase*2.7 + joint.z*11.);
		VERTEX += UV2.x * vec3(.018 * gust, .006 * sin(phase*1.83), .009 * cos(phase));
	}
}

// Weave and chasing are measured along the moving joint. Limit the
// surface slope on the turned lip, where a stitch can be almost edge-on.
vec3 thread_normal(vec3 v, vec3 n, float h) {
	vec3 a = dFdx(v);
	vec3 b = dFdy(v);
	vec3 u = cross(b,n);
	vec3 w = cross(n,a);
	vec3 slope = u*dFdx(h)+w*dFdy(h);
	float determinant = dot(a,u);
	float divisor = max(1e-10,max(abs(determinant),3.7*length(slope)));
	return normalize(n-slope*sign(determinant)/divisor);
}

void fragment() {
	// UV stores the metal fraction and the transmission of an inset stone.
	// Local planar charts stay fixed to the three articulated fittings.
	vec2 p = vec2(joint.x + .37*joint.z, joint.y - .82*joint.z);
	vec3 textile = texture(velvet,p*1.72).rgb;
	vec3 pattern = texture(etching,p*4.65).rgb;
	if (OUTPUT_IS_SRGB) {
		textile = pow(textile,vec3(2.2));
		pattern = pow(pattern,vec3(2.2));
	}
	float grain = dot(pattern,vec3(.26,.55,.19));
	float tarnish = 1.-smoothstep(.025,.19,grain);
	float nap = dot(textile,vec3(.26,.55,.19));
	float satin = smoothstep(.024,.27,nap);
	vec3 dye = pow(COLOR.rgb,vec3(2.2));
	// A short satin float crossing two darker diagonal ribs. Suppress
	// unresolved threads before they can sparkle on a moving shoulder.
	vec2 ribs = vec2(dot(p,vec2(67.,-91.)),dot(p,vec2(108.,124.)));
	vec2 fiber = cos(TAU*ribs)*(1.-smoothstep(vec2(.20),vec2(.78),fwidth(ribs)));
	float twill = .68*fiber.x+.32*fiber.y;
	float grazing = 1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.);
	float sheen = grazing*grazing*(.3+.7*satin);
	vec3 cloth = dye*(.56+.58*satin+.058*twill)+textile*.042;
	cloth += vec3(.028,.039,.056)*sheen;
	// Broad changes in value tie the woven yarns into a single painted fold.
	float stroke = dot(joint,vec3(3.,7.,-4.))+.18*sin(16.*joint.x+5.*joint.z);
	cloth *= .89+.17*smoothstep(-.35,.2,sin(stroke*4.8))-.14*(1.-smoothstep(.0,.27,joint.y))*(1.-UV.x);
	// A double row of couched thread runs along the rounded yoke, just
	// below the neck. Small gaps reveal individual silver stitches.
	float radial = length(joint.xz*vec2(.81,1.));
	float radius = radial-.255+.022*(joint.y-1.56);
	float pitch = clamp(fwidth(radial),.0004,.042);
	float row = abs(abs(radius+.0014*(grain-.10))-.012);
	float seam = (1.-smoothstep(.002,.003+pitch,row))*min(1.,.005/pitch);
	float gaps = cos(320.*joint.x+195.*joint.z)*(1.-smoothstep(.004,.016,pitch));
	seam *= smoothstep(1.425,1.515,joint.y)*(1.-smoothstep(1.62,1.66,joint.y));
	seam *= .63+.25*gaps;
	cloth = mix(cloth,vec3(.36,.45,.52)*(.63+.5*satin),seam);
	vec3 metal = dye*mix(vec3(1.15,1.11,1.),vec3(.37,.45,.44),tarnish);
	metal = mix(metal,vec3(.041,.060,.055),.35*tarnish*tarnish);
	vec3 finish = mix(cloth,metal,UV.x);
	finish = mix(finish,dye,UV.y);
	float height = mix(.00055*satin+.00019*twill+.0017*seam,.00033*grain,UV.x);
	NORMAL = thread_normal(VERTEX,NORMAL,height*(1.-UV.y));
	ALBEDO = OUTPUT_IS_SRGB ? pow(finish,vec3(1./2.2)) : finish;
	METALLIC = mix(.39*seam,.74,UV.x);
	ROUGHNESS = mix(.89-.19*satin-.031*twill-.20*seam,.46+.24*tarnish,UV.x)-.32*UV.y;
	SPECULAR = .19+.18*UV.x+.22*UV.y+.12*(1.-UV.x)*seam;
	EMISSION = dye*UV.y*.39;
}

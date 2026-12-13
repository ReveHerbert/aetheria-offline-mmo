shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D slate : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D erosion : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
instance uniform float sight = 1.;
varying vec3 p;
varying vec2 shore_uv;

void vertex() {
	shore_uv = VERTEX.xz;
	p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

void fragment() {
	// Keep the lowest few inches of the occluder to mark its real footprint.
	// Only the two pillars can receive a sight value below one.
	if (sight < .999) {
		float threshold = fract(52.982 * fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
		if (threshold > mix(1.,sight,smoothstep(.04,.25,p.y))) discard;
	}
	// The horizontal fractures are cut through a single great bed of rock.
	// Displace the texture charts slightly from column to column.
	vec2 q = p.xz + p.y * vec2(.52,-.96);
	vec2 facets = q + vec2(UV.x*1.35,UV.x*.61);
	float bedding = texture(slate,q*vec2(.055,.078)+vec2(.241,.12)).r;
	float splinter = texture(slate,facets*vec2(.39,.21)+.058*bedding).r;
	vec2 cut = facets*vec2(.34,.48)+vec2(.024*splinter);
	vec3 wall = texture(erosion,cut).rgb;
	vec3 srgb = OUTPUT_IS_SRGB ? wall : pow(max(wall,vec3(0.)),vec3(1./2.2));
	float g = dot(srgb,vec3(.27,.58,.15));
	float depth = clamp(UV.y,0.,1.);
	float vein = smoothstep(.49,.64,bedding*.64 + splinter*.28 + g*.14);
	float shelf = length(shore_uv / vec2(11.,6.3));
	float sea = smoothstep(.79,1.115,shelf+.079*(bedding-.5));
	float low = 1. - smoothstep(-1.45,-.58,p.y);
	float wet = max(smoothstep(.495,.63,bedding*.60 + splinter*.22 + g*.22), max(sea*.74,low));
	vec3 rock = mix(vec3(.115,.151,.185),vec3(.332,.371,.36),g*.88 + bedding*.17);
	rock *= (.72 + .39*splinter + .17*vein) * mix(.91,1.12,UV.x);
	rock *= mix(vec3(1.),vec3(.65,.75,.80),wet);
	float lichen=smoothstep(.395,.68,bedding*.44+splinter*.36+g*.42);
	rock*=mix(vec3(.79,.86,1.),vec3(1.3,1.18,.98),lichen);
	rock=mix(rock,vec3(.17,.33,.23)*(.68+.74*splinter),lichen*sea*.86);
	rock *= mix(.47,1.,depth);
	float top = smoothstep(.01,.9,p.y);
	rock += vec3(.034,.083,.086)*vein*top;
	float lip = exp(-48.*abs(depth-.75));
	rock += lip*vec3(.059,.069,.068);
	// The raised outcrop is above the floor, beyond the limit of travel.
	float salt = smoothstep(.58,.75,g*.47 + splinter*.44 + bedding*.22);
	rock += vec3(.21,.22,.21) * salt * max(sea,top);
	float frost = smoothstep(.6,.81,UV2.y);
	float pearl = UV2.x;
	vec3 silver = mix(vec3(.225,.335,.411),vec3(.674,.766,.765),.22 + .58*g + .29*vein);
	vec3 surface = mix(rock,silver,pearl);
	ALBEDO = OUTPUT_IS_SRGB ? surface : pow(surface,vec3(2.2));
	METALLIC = mix(.054,.46,pearl);
	ROUGHNESS = mix(.86-.13*bedding,.31+.11*splinter,wet) - .095*pearl;
	SPECULAR = mix(.24,.45,wet);
	vec2 recess = texture(relief,cut).rg*2.-1.;
	vec3 bump = (VIEW_MATRIX * vec4(recess.x,.42*recess.y,recess.y,0.)).xyz;
	NORMAL = normalize(NORMAL + bump*mix(.56,.27,wet));
	float drift = texture(slate,q*vec2(.42,.28)+vec2(-.042,.016)*TIME).r;
	float surf = 1.-smoothstep(.0,.28,abs(p.y+1.31+(drift-.43)*.45));
	vec3 marine = mix(vec3(.017,.132,.197),vec3(.082,.445,.352),smoothstep(.41,.78,drift));
	EMISSION = marine * (frost*(.46+.42*splinter)+.53*surf+.11*low+.094*vein*sea);
}

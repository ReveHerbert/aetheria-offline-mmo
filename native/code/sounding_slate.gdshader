shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D frieze : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D carving : hint_normal, repeat_disable, filter_linear_mipmap_anisotropic;
uniform bool second_gallery = false;

varying vec3 bed;
varying float up;

void vertex() {
	bed = VERTEX;
	up = NORMAL.y;
	// Each horizontal bed has a unique elevation in the original mesh.
	// Offset its bedding planes without shifting the continuous inlay.
	if (up > .999) {
		UV += fract(bed.y*vec2(631.24,372.05));
	}
}

float tooling(float dist, float width) {
	float px = max(.0001,fwidth(dist));
	return (1.-smoothstep(.39*width,width+.48*px,abs(dist)))*min(1.,1.4*width/px);
}

void fragment() {
	vec2 p = bed.xz;
	vec2 uv = UV*.73;
	vec3 tile = texture(stone,uv).rgb;
	vec2 chisel = texture(relief,uv).rg-.5;
	float top = smoothstep(.67,.995,up);
	float low = 1.-smoothstep(-.014,.003,bed.y);
	float tide = second_gallery ? 1. : 0.;
	vec2 stream = vec2(p.x*.84+p.y*.54,p.y*.84-p.x*.54);
	float bedrock = texture(grain,p*vec2(.058,.093)).g;
	float vein = texture(grain,stream*vec2(.20,.042)+vec2(.15,.43)).r;
	float pits = texture(grain,p*.63+vec2(.47,.76)).g;
	float shore = min(7.047+p.y-.12*abs(p.x+.072),8.33-p.y-.045*abs(p.x+.072));
	float spray = 1.-smoothstep(.3,3.,shore);
	float wet = mix(bedrock,vein,.34)+.14*(low-.48)+.09*spray+.07*tide;
	float puddle = smoothstep(.665,.774,wet)*top;
	float damp = smoothstep(.45,.72,wet);
	float salt = (1.-smoothstep(.003,.051,abs(wet-.561)))*smoothstep(.51,.76,pits);

	// Work in linear light on both rendering paths. Baked vertex colors
	// are already linear, but Compatibility leaves source textures in sRGB.
	if (OUTPUT_IS_SRGB) {
		tile = pow(max(tile,vec3(0.)),vec3(2.2));
	}
	vec3 stone_color = tile*clamp(COLOR.rgb,vec3(0.),vec3(.62))*vec3(1.68,1.72,1.85);
	stone_color *= mix(vec3(1.11,1.13,1.17),vec3(.50,.62,.72),damp);
	stone_color += vec3(.005,.010,.013)*salt*top;

	// The long axis of the bronze casting runs between the lamps.
	// Clip the corners against the diagonals of four octagonal bosses.
	// Original grout and chamfered joints interrupt the carving.
	// In the reef gallery the two halves flank a sluice. Each dragon
	// faces the open channel under its own blue lantern.
	vec2 q = vec2(p.x-2.58*sign(p.x)*tide,p.y+4.03);
	vec2 half_size = vec2(5.01,1.59);
	vec2 margin = half_size-abs(q);
	if (second_gallery) {
		margin.x = min(margin.x,abs(p.x)-2.58);
		float channel = (1.-smoothstep(1.63,2.52,abs(p.x)))*(1.-smoothstep(-2.51,-.08,p.y));
		stone_color *= mix(vec3(1.),vec3(.54,.78,.85),channel);
		puddle = max(puddle,channel*top*smoothstep(.33,.79,vein));
	}
	float frame = min(min(margin.x,margin.y),.7071*(margin.x+margin.y-.48));
	float face = smoothstep(.006,.047,frame)*top;
	vec2 plate = q/(half_size*2.)+.5;
	vec3 casting = texture(frieze,plate).rgb;
	vec2 cut = texture(carving,plate).rg-.5;
	if (OUTPUT_IS_SRGB) {
		casting = pow(max(casting,vec3(0.)),vec3(2.2));
	}
	float height = dot(casting,vec3(.23,.62,.15));
	float high = smoothstep(.069,.34,height);
	float corrosion = smoothstep(.42,.78,.62*vein+.38*pits+.08*tide);
	vec3 recess = mix(vec3(.009,.015,.022),vec3(.005,.017,.021),corrosion);
	vec3 pale = mix(vec3(.166,.128,.088),vec3(.073,.124,.133),corrosion);
	vec3 enamel = mix(recess,pale,high);
	enamel *= .48+height*1.29;
	enamel *= .70+.49*pits;
	float wear = smoothstep(.25,.65,pits*.55+bedrock*.45-.095*tide);
	float carved = face*(.63+.33*wear);
	vec3 color = mix(stone_color,enamel,carved);
	vec2 slope = mix(chisel,cut,carved*.87);

	// A second wire sits outside the braid. Short cuts like those on
	// a sounding rod mark the long edge, with a deeper stroke every fourth.
	float border = max(tooling(frame,.030),tooling(frame+.134,.016));
	float notch = abs(fract(q.x/.177+.5)-.5)*.177;
	float long_cut = 1.-smoothstep(.024,.043,abs(fract(q.x/.708+.5)-.5)*.708);
	float scale_mark = tooling(notch,.009)*tooling(margin.y+.072,.024+.028*long_cut);
	border = max(border,scale_mark*smoothstep(.49,.57,margin.x));
	vec2 pin = abs(margin-vec2(.26,.27));
	float nut = max(max(pin.x,pin.y),.7071*(pin.x+pin.y));
	float ring = max(tooling(nut-.137,.024),tooling(nut-.196,.011));
	float head = 1.-smoothstep(.057,.092,nut);
	border = mix(border,max(ring,head),1.-smoothstep(.21,.26,nut));
	float loss = smoothstep(.40,.63,pits+.32*(bedrock-.55));
	float inlay = border*top*(.32+.59*wear)*(.45+.55*loss);
	// The cold chisel leaves a shadow and a narrow polished shoulder.
	float lip = tooling(frame-.054,.018)*top;
	vec2 outward = sign(q);
	if (second_gallery && abs(q.x) < half_size.x*.5) {
		outward.x *= -1.;
	}
	slope += .16*(lip-inlay)*step(margin.xy,margin.yx)*outward;
	slope += 1.7*head*(vec2(.26,.27)-margin)*outward;
	float undercut = max(tooling(frame+.061,.067),tooling(nut-.145,.083));
	color *= 1.-.49*undercut*top;
	color = mix(color,mix(vec3(.116,.079,.047),vec3(.044,.064,.061),corrosion),inlay);
	color *= 1.-.22*puddle;
	color = clamp(color,vec3(0.),vec3(.72));
	ALBEDO = OUTPUT_IS_SRGB ? pow(color,vec3(1./2.2)) : color;

	// Shallow water softens the tool marks and gathers in the hollows.
	float metal = max(carved*(.21+.53*high),inlay);
	NORMAL_MAP = vec3(.5+slope,1.);
	NORMAL_MAP_DEPTH = mix(.84,.24,puddle);
	ROUGHNESS = mix(.82-.12*vein-.19*metal,.275+.06*pits,puddle);
	METALLIC = .05+.53*metal;
	SPECULAR = .32+.08*metal;
	AO = .78+.22*top-.26*undercut*top;
	AO_LIGHT_AFFECT = .23;
}

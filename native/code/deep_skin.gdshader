shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The short tendons in the hinge and long radial capillaries in each wing
// use the same local origin as its animated wrist. No screen-space noise.
uniform sampler2D hide : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fibers : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D graving : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 chart = vec2(.88);
uniform bool sail;
uniform bool lunar;
uniform int species = 1;
varying vec3 rest;
varying vec3 facing;

float cut(float d, float half_width, float aa) {
	float px = max(.0001, aa);
	return (1. - smoothstep(max(0.,half_width-px), half_width+px, abs(d))) * min(1.,half_width/px);
}

vec3 carved(vec3 point, vec3 norm, float depth) {
	vec3 dx = dFdx(point);
	vec3 dy = dFdy(point);
	vec3 a = cross(dy,norm);
	vec3 b = cross(norm,dx);
	float det = dot(dx,a);
	vec3 slope = a*dFdx(depth) + b*dFdy(depth);
	return normalize(norm - slope*sign(det)/max(1e-8,max(abs(det),length(slope)*2.1)));
}

void vertex(){
	rest=VERTEX;
	facing=NORMAL;
}

void fragment(){
	vec3 p = vec3(abs(rest.x),rest.yz);
	vec3 dye = OUTPUT_IS_SRGB ? pow(max(COLOR.rgb,vec3(0.)),vec3(2.2)) : COLOR.rgb;
	vec3 pearls = vec3(.34,.62,.65);
	vec3 sea = vec3(.033,.21,.185);
	float angle = 1.-clamp(abs(dot(VIEW,NORMAL)),0.,1.);
	float edge = angle*angle;
	float pale = smoothstep(.18,.65,dot(dye,vec3(.21,.72,.07)));
	vec3 field = texture(hide,UV*chart).rgb;
	vec3 fiber = texture(fibers, vec2(p.x+.37*p.y,p.z-.41*p.y)*.71).rgb;
	vec3 scratches = texture(graving, vec2(p.z-.47*p.x,p.y+.63*p.x)*2.38).rgb;
	if (OUTPUT_IS_SRGB) {
		field=pow(field,vec3(2.2));
		fiber=pow(fiber,vec3(2.2));
		scratches=pow(scratches,vec3(2.2));
	}
	float grain = smoothstep(.028,.22,scratches.g);
	float vein = smoothstep(.025,.20,fiber.g);
	float source = clamp(dot(field,vec3(.25,.55,.2)),0.,.56);
	float depth = .00055*grain;
	vec3 col = dye * field * 1.9;
	float gloss = .30;
	float sheen = .0;
	float scattered = .0;

	if(sail) {
		// Paired arcs converge at the carpal, then open into branching fans.
		bool ray = species==1;
		bool small = ray || species==2;
		vec2 q = p.xz - (small ? vec2(0.,.017) : vec2(.975,.436));
		float r = length(q);
		float theta = atan(q.y,q.x+.00001);
		float t = clamp(r/(ray ? 1.92 : (small ? 1.13 : 2.46)),0.,1.);
		float branch = theta*(ray?18.:24.) + 1.8*t + .31*sin(19.*t+3.*theta)+.23*vein;
		float wide = max(fwidth(branch),.001);
		float rib = cut(sin(branch),.100,wide*.61) * (1.-smoothstep(.59,1.52,wide));
		float blade = 1.-abs(sin(branch));
		float chevron = 45.*t+blade*3.1+vein;
		float filaments = cut(cos(chevron),.15,fwidth(chevron)*.45)*(1.-smoothstep(.7,1.8,fwidth(chevron)));
		float hinge = smoothstep(.07,.53,t);
		float fade = 1.-smoothstep(.8,.975,t);
		float fingers = hinge*fade*(.88*rib+.24*filaments);
		float root = .46 + .54*hinge;
		float band = t + .034*sin(theta*5.+.35*vein);
		float fringe = cut(band-.838,.007,fwidth(band)*.6);
		vec3 bed = species==6 ? vec3(.028,.062,.105) : vec3(.008,.028,.052);
		vec3 outer = ray ? vec3(.037,.193,.202) : vec3(.031,.091,.143);
		col = mix(col, mix(bed,outer,t)*(.68+.48*vein),ray?.76:.59)*root;
		col += (.048*fingers+.085*fringe)*vec3(.49,1.,.90);
		col += pale*pearls*(.095+.15*grain);
		scattered = (.08+.13*vein)*hinge;
		sheen = .035*vein*hinge + .058*fingers;
		gloss = .25+.25*t+.15*vein;
		depth += .0013*vein+.0031*fingers+.0012*fringe;
		// The Heir has one broken, finely abraded crescent in each sail.
		// Vaelora carries a much fainter ring of ice around her wrist.
		if(lunar || species==6) {
			vec2 moon = (p.xz-vec2(1.86,-.57))*vec2(1.,.88);
			float arc = length(moon) - .55 + .009*(grain-.5)+.008*sin(12.*moon.y);
			float shade = smoothstep(.49,.67,length(moon-vec2(.174,.089)));
			float pearl = cut(arc+.022,.033,fwidth(arc)*.68)*shade*(.50+.50*grain);
			float scratch = cut(arc-.057,.006,fwidth(arc)*.52)*shade;
			float ink = (lunar?1.:.42)*(pearl+.65*scratch);
			col += ink*vec3(.17,.24,.211);
			depth += ink*.0023;
			sheen += .061*ink;
		}
	} else if (species==5) {
		// Twelve opal tear ducts run between the medusa's hanging tendrils.
		float theta = atan(rest.x,rest.z+.00001);
		float height = clamp((p.y-.84)*1.38,0.,1.);
		float duct = sin(6.*theta+.52*sin(height*7.)+.18*vein);
		float light = cut(abs(duct)-.19,.052,.56*fwidth(duct));
		float lip = cut(height-.105-.041*cos(12.*theta),.015,.6*fwidth(height));
		float body = smoothstep(.77,1.02,p.y);
		float channels = (light*(1.-height)+lip)*smoothstep(.81,.88,p.y);
		col = mix(col,vec3(.013,.072,.10)*(.61+vein)+pearls*(.10*height+.14*channels),.63*body);
		col += vec3(.043,.142,.118)*channels;
		depth += .0019*channels + .0013*vein;
		gloss = .42+.21*height;
		sheen = .078*channels+.026*body;
		scattered = .1*body;
	} else if (species==1) {
		// The ray's dorsal surface is velvet, fading to quiet spots at its margins.
		vec2 g=vec2(p.x+.028*sin(8.*p.z),p.z)*vec2(13.,10.);
		g.y+=.31*sin(2.8*g.x);
		float pixel=length(fwidth(g));
		float dots=cut(length(fract(g)-.5),.134,pixel*.38)*(1.-smoothstep(.38,1.2,pixel));
		float flank=smoothstep(.15,.55,p.x);
		col = mix(col,vec3(.009,.044,.069)*(.63+.64*vein),.48);
		col += pearls*dots*flank*(.07+.19*grain);
		gloss=.22+.14*grain;
		sheen=.017*vein;
		depth+=.0006*dots;
	} else {
		// Asymmetric overlapping scutes. Each chevron has a shadow below
		// the overlap, a polished lip and two finer growth lines inside it.
		vec3 n=abs(facing);
		vec2 uv=vec2((p.z+.12*p.y)*7.4,(p.x*.76+p.y*.92)*9.1);
		uv.x+=.22*sin(uv.y*.97)+.056*(vein-.5);
		uv.y+=.21*sin(uv.x*1.12)+.045*(grain-.5);
		float footprint=length(fwidth(uv));
		float resolved=1.-smoothstep(.30,.94,footprint);
		float fish=abs(fract(uv.y)-.5)*2.;
		float arch=.37*fish*fish+.108*fish;
		float s=fract(uv.x+arch+.5)-.5;
		float groove=cut(s+.059,.063,footprint*.45)*resolved;
		float lip=cut(s-.027,.039,footprint*.38)*resolved;
		float rings=cut(abs(s-.223)-.062,.014,footprint*.43)*resolved;
		float face=1.-smoothstep(.03,.46,abs(s-.153));
		float sail_light=.45+.55*n.y;
		float polish=clamp(.27*grain+.31*face*resolved+.49*lip,0.,1.);
		float throat=(1.-n.y)*smoothstep(.63,1.58,p.y);
		vec3 shell=species==6 ? vec3(.37,.59,.79) : (species==4?vec3(.61,.70,.70):vec3(.17,.38,.39));
		col *= (1.-.41*groove)*(.92+.19*grain);
		col += shell*(.132*lip+.036*rings+.016*vein+.014*throat)*sail_light;
		col += vec3(.008,.016,.028)*(.56+.44*grain);
		gloss=.28+.38*polish+.12*pale;
		sheen=.012+.048*polish;
		depth+=.0031*resolved*face+.0019*lip-.0026*groove+.0009*rings+.0012*source;
	}
	vec3 film=mix(sea,pearls,.5+.5*cos(angle*8.+4.*vein));
	col+=film*edge*(.047+.135*gloss);
	NORMAL=carved(VERTEX,NORMAL,depth);
	ALBEDO=OUTPUT_IS_SRGB ? pow(max(col,vec3(0.)),vec3(1./2.2)) : col;
	METALLIC=.075+.126*gloss;
	ROUGHNESS=clamp(.82-.62*gloss,.26,.81);
	SPECULAR=.21+.23*gloss;
	BACKLIGHT=col*scattered;
	EMISSION=film*sheen*(.29+.71*edge);
}

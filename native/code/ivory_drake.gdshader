shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D hide : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scales : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D graving : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool obsidian = false;
#include "res://code/spectral_motion.gdshaderinc"
varying vec3 rest_point;
varying float dorsal;

void vertex() {
	rest_point = VERTEX;
	dorsal = NORMAL.y;
	VERTEX = current(VERTEX,TIME);
	// Weight is arc length along a whisker. Its root stays sewn into the lip.
	float weight = UV2.y;
	float sway = TIME * 1.94 - 6.1 * weight + VERTEX.z;
	VERTEX.y += weight * weight * (.086 * sin(sway) + .022 * sin(2.4*sway));
	VERTEX.x += weight * weight * .075 * cos(.74 * sway + VERTEX.x);
}

// Two rows of overlapping plates. The end of each arc meets the
// crown of the next. Distances follow the slope of each individual lip.
// The first two channels are tangent slopes, then a glint and a recess.
vec4 nacre(vec2 p) {
	vec2 pixel = fwidth(p);
	vec2 x = fract(p.x + vec2(0.,.5)) - .5;
	vec2 slope = 8.*x;
	vec2 dy = mod(p.y + vec2(1.,0.) - 4.*x*x,2.) - 1.;
	vec2 norm = inversesqrt(1.+slope*slope);
	vec2 sd = dy*norm;
	float select_row = step(abs(sd.y),abs(sd.x));
	float d = mix(sd.x,sd.y,select_row);
	vec2 direction = vec2(-mix(slope.x,slope.y,select_row),1.) * mix(norm.x,norm.y,select_row);
	float blur = max(.009, .52*dot(abs(direction),pixel));
	float visible = 1. - smoothstep(.10,.47,max(pixel.x,pixel.y));
	float groove = (1.-smoothstep(.012,.049+blur,abs(d+.012))) * visible;
	float lip = (1.-smoothstep(.009,.058+blur,abs(d-.056))) * visible;
	float crown = (1.-smoothstep(.016,.16+blur,abs(d-.112))) * visible;
	return vec4(direction*(.43*groove-.20*crown),lip,.87*groove);
}

void fragment() {
	vec3 base = pow(max(COLOR.rgb,vec3(0.)),vec3(2.2));
	float grazing = 1. - clamp(abs(dot(NORMAL,VIEW)),0.,1.);
	vec2 uv = UV * vec2(1.72, 2.45);
	vec3 color;
	if (UV2.x < 0.5) {
		// The body wraps 2.7 units, and each quill wraps one. Ten plates
		// per unit closes both seams. Bend the courses with the spine.
		vec2 chart = UV * vec2(12.,14.1);
		chart += vec2(.15*sin(rest_point.z*5.+rest_point.y*3.),.19*sin(rest_point.x*8.+rest_point.z*2.7));
		vec4 shell_edge = nacre(chart);
		float detail = smoothstep(.079,.255,COLOR.g);
		shell_edge *= detail;
		vec3 relief = texture(scales,uv).rgb;
		float shell = texture(hide,uv).r;
		if (OUTPUT_IS_SRGB) shell = pow(shell,2.2);
		float mineral = smoothstep(.032,.19,shell);
		float belly = 1.-smoothstep(-.86,.52,dorsal);
		vec3 tint = mix(vec3(.58,.78,1.08),vec3(1.07,1.08,.96),belly);
		float band = .5+.5*cos(6.7*grazing + 2.7*mineral + rest_point.y*3.);
		vec3 film = mix(vec3(.113,.495,.97),vec3(.225,.843,.85),band);
		float pearl = shell_edge.z*(.44+.56*mineral);
		// Silver on the pale animal, blue-black slate on its walking cousin.
		// Leave the pupils, lip, nostrils, and other dark insets intact.
		if (obsidian) {
			base = mix(base,vec3(.012,.017,.024)+base*vec3(.13,.11,.08),detail);
			film = mix(vec3(.12,.22,.33),vec3(.45,.51,.57),band);
		} else {
			vec3 silver = mix(vec3(.008,.015,.039),vec3(.254,.357,.439),smoothstep(.11,.87,COLOR.g));
			base = mix(base,silver,detail*.81);
			tint = mix(tint,vec3(1.),.43);
		}
		color = base * tint * (.63 + .72*mineral) * (1.-.56*shell_edge.w);
		// Darken the roots of the legs and the roll beneath the jaw.
		float planes = smoothstep(-.34,.265,dorsal+.135*sin(rest_point.z*17.+rest_point.x*13.));
		color *= mix(vec3(.56,.64,.78),vec3(1.),planes);
		color += film*pearl*(.067+.089*grazing);
		NORMAL_MAP = vec3(clamp(relief.xy + .5*shell_edge.xy,vec2(.02),vec2(.98)),relief.z);
		NORMAL_MAP_DEPTH = .82;
		ROUGHNESS = .70 - .18*mineral - .18*pearl + .074*shell_edge.w;
		METALLIC = .17+.16*pearl;
		AO = 1.-.45*shell_edge.w;
		SPECULAR = .36;
		RIM = .25+.16*pearl;
		RIM_TINT = .81;
		EMISSION = film * grazing*grazing * (.024+.049*mineral+.072*pearl)*detail;
	} else if (UV2.x < 1.5) {
		float grain = texture(graving,uv*2.7).g;
		if (OUTPUT_IS_SRGB) grain = pow(grain,2.2);
		float phase = UV.x*10.+UV.y*1.3;
		float fluting = cos(TAU*phase)*(1.-smoothstep(.15,.55,fwidth(phase)));
		// The lathed horn already has growth rings at 53 radians per length.
		float age = UV.y*53. + .24*fluting;
		float ring = sin(age)*(1.-smoothstep(1.,3.1,fwidth(age)));
		color = base * (.76 + grain) * (1.+.094*fluting+.121*ring);
		if (!obsidian) {
			vec2 fracture=texture(graving,rest_point.zy*vec2(1.34,5.25)+rest_point.x*.87).rg;
			float mark=smoothstep(.04,.31,fracture.r);
			color*=vec3(.48,.60,.83)*(.55+.97*mark);
			color+=vec3(.06,.12,.17)*mark*grazing*grazing;
			NORMAL_MAP=texture(scales,UV*vec2(.73,1.08)).rgb;
			NORMAL_MAP_DEPTH=.43;
			EMISSION=vec3(.073,.25,.48)*grazing*grazing*(.12+.4*mark);
		}
		ROUGHNESS = .48 + .1*grain-.045*ring;
		METALLIC = .18;
		SPECULAR = .33;
	} else if (UV2.x < 2.5) {
		float burnish = texture(graving,uv * 2.).r;
		if (OUTPUT_IS_SRGB) burnish=pow(burnish,2.2);
		float course = UV.y*7.+.24*sin(TAU*UV.x*3.);
		float worn = (1.-smoothstep(.08,.47,fwidth(course))) * smoothstep(.61,.96,cos(TAU*course));
		float oxide = (1.-smoothstep(.016,.20,burnish))*(1.-.77*worn);
		color = mix(vec3(.045,.077,.113)*(.89+.88*burnish+.22*worn),vec3(.064,.174,.159),.53*oxide);
		METALLIC = .81-.37*oxide;
		ROUGHNESS = .36+.23*oxide-.062*worn;
	} else {
		color = base;
		ROUGHNESS = .29;
		EMISSION = base * (UV2.x > 3.5 ? 4.1 : .22);
	}
	float eddy=.5+.5*sin(2.84*rest_point.y+rest_point.z*3.1-TIME*1.27);
	float height=smoothstep(.29,1.52,rest_point.y);
	float tide=smoothstep(.92,1.35,-rest_point.z)*smoothstep(1.94,4.0,-rest_point.z);
	float throat=smoothstep(1.05,1.34,rest_point.z)*(1.-smoothstep(1.46,1.76,rest_point.y))*height;
	vec2 strata=texture(graving,rest_point.yz*vec2(1.6,.64)+.51*rest_point.x+vec2(.021*TIME,0.)).rg;
	float frost=smoothstep(.021,.235,strata.r+strata.g*.3);
	vec3 ghost=mix(vec3(.027,.27,.68),vec3(.091,.48,.51),eddy);
	float sharpen=pow(grazing,3.)*(.25+.43*height);
	float sheen=.31+.69*max(.0,dot(mat3(INV_VIEW_MATRIX)*NORMAL,vec3(-.57,.79,.22)));
	EMISSION+=vec3(.21,.41,.42)*(.039+.096*frost+.115*grazing)*sheen;
	EMISSION+=ghost*(.34+frost)*(.44*sharpen+.56*tide+.31*throat)*smoothstep(.089,.24,COLOR.g);
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(color,vec3(0.)),vec3(1./2.2)) : color;
}

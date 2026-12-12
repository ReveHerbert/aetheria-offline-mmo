shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D mother_of_pearl : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
#include "res://code/velis_membrane.gdshaderinc"

varying vec3 plate_point;
void vertex() {
	plate_point = VERTEX;
}

// Phase is in turns, so an unresolved line can fade away without a
// discontinuity at the edge of a chart or between successive growth rings.
float pearl_line(float phase, float half_width) {
	float px = max(.0001,fwidth(phase));
	float d = abs(fract(phase+.5)-.5);
	float edge = 1.0 - smoothstep(max(0.0,half_width-.5*px),half_width+.5*px,d);
	return edge * min(1.0,2.0*half_width/px) * (1.0-smoothstep(.22,.48,px));
}

void fragment() {
	vec3 shell = texture(mother_of_pearl,UV).rgb;
	if (OUTPUT_IS_SRGB) {
		shell = pow(max(shell,vec3(0.0)),vec3(2.2));
	}
	float layers = dot(shell,vec3(0.23,0.61,0.16));
	float x = UV.x*2.0-1.0;
	float t = UV.y;
	float root = smoothstep(.02,.39,t);
	float lip = smoothstep(.77,.97,t);
	// Match the seven flutes and split distal corners of the sculpt.
	// The cleft folds the growth rings inward between the two palisades.
	float wide = abs(x);
	float cleft = exp(-32.0*x*x);
	float scallop = t*(1.0-.18*wide*wide*wide-.12*cleft*t*t);
	float radial = wide*3.5 + .13*scallop;
	float flute = .5+.5*cos(TAU*radial)*(1.0-smoothstep(.16,.42,fwidth(radial)));
	float rib = pearl_line(radial,.055);
	float curl = t - .14*pow(wide,1.7);
	float wave = 48.0*curl + 1.3*sin(13.0*UV.y)+layers*3.1;
	float ledge = (0.5+0.5*cos(wave))*clamp(1.0-fwidth(wave)*0.30,0.0,1.0);
	// Vary adjacent fans with their bind positions, without world-space
	// noise drifting over the animated bell.
	float bend = dot(plate_point,vec3(3.1,1.4,-2.83));
	float age = 6.7*scallop + .39*x*x + .18*sin(5.2*t+bend) + .21*layers;
	float seam = pearl_line(age,.041);
	float shelf = pearl_line(age-.12,.072);
	float hair = pearl_line(2.0*age+.21*flute,.028);
	float sediment = smoothstep(.12,.77,.48-.67*layers+.24*sin(bend+4.0*scallop)+.19*(1.0-flute));
	float nick = smoothstep(.35,.76,.35*sin(17.0*x+bend)+.17*flute+.43*(1.0-layers))*lip;
	float scar = x*3.3+t*2.1-.39*t*t+.073*bend;
	float burnish = (pearl_line(scar,.022)+.43*pearl_line(scar+.09+.045*x,.014))
		* smoothstep(.19,.62,t)*smoothstep(.15,.83,.5+.44*sin(9.4*t+4.3*x+bend));
	float polish = clamp(.24*flute+.26*rib+.52*lip+.42*burnish-.48*nick,0.0,1.0);
	float relief = layers*.0036 + .0013*ledge + .0014*flute + .0009*rib
		+ .0016*shelf - .0012*seam + .00043*hair - .0015*nick - .0006*burnish;
	// Bump gradients in view space follow each fanned plate's UV chart.
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	vec3 u = cross(dy,NORMAL), v = cross(NORMAL,dx);
	float determinant = dot(dx,u);
	vec3 slope = sign(determinant)*(u*dFdx(relief)+v*dFdy(relief));
	NORMAL = normalize(NORMAL - slope / max(max(abs(determinant),.0000001),length(slope)*1.75));
	float incidence = clamp(dot(NORMAL,VIEW),0.0,1.0);
	float grazing = pow(1.0-incidence,2.3);
	// Each shell fan grows from a darker bed. Keep the naturally irregular
	// vertex pigment through the middle; silver is concentrated at the lip.
	vec3 bed = vec3(0.12,0.16,0.18)+COLOR.rgb*(0.42+0.27*lip);
	vec3 mineral = (shell*vec3(.62,.75,.80)+vec3(.031,.067,.095))*bed*(.56+.44*root);
	mineral *= .82 + .29*flute + .22*shelf - .37*seam;
	mineral = mix(mineral,vec3(.014,.059,.069),sediment*(.24+.36*(1.0-root)));
	mineral += vec3(.103,.158,.18)*(.42*rib+.27*hair+.53*lip+.83*burnish);
	mineral = mix(mineral,vec3(.075,.118,.145),.62*nick);
	// A cool interference wash rolls from indigo to sea glass as the
	// plate turns. Avoid high-frequency hue changes in the fine relief.
	float thickness = .32*scallop + .25*layers + .051*flute + .064*sin(bend);
	float phase = thickness+.81*(1.0-incidence);
	float interference = .5 + .5*sin(TAU*phase)*(1.0-smoothstep(.16,.46,fwidth(phase)));
	vec3 lustre = mix(vec3(.067,.093,.221),vec3(.036,.202,.176),interference);
	mineral += lustre*(.09*root + .22*polish + grazing*(.24+.32*lip));
	ALBEDO = OUTPUT_IS_SRGB ? pow(mineral,vec3(.78)) : mineral;
	ROUGHNESS = clamp(.57-.068*root+.065*sediment+.054*nick-.166*polish-.042*grazing,.305,.68);
	METALLIC = .034;
	SPECULAR = .215+.078*polish;
	CLEARCOAT = .076+.18*polish;
	CLEARCOAT_ROUGHNESS = .47-.1*polish;
	float current = canal_light(plate_point);
	EMISSION = vec3(0.062,0.172,0.194)*current*(0.24+0.76*ledge) + vec3(0.009,0.016,0.018)*lip*grazing;
}

shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

instance uniform vec4 pearl_state = vec4(0.0);
varying vec3 lens_point;

void vertex() {
	lens_point = VERTEX;
}

void fragment() {
	// Physical lens radii from the rig. The raised pigment dome at its center
	// sets the minimum pupil size. The surrounding iris can relax over it.
	vec2 p = lens_point.xz / vec2(.443,.367);
	float radius = length(p);
	float azimuth = atan(p.y,p.x+.00001);
	float charging = pearl_state.x;
	float opened = pearl_state.y;
	float exposed = smoothstep(0.,.20,pearl_state.z);
	float shatter = pearl_state.w * pearl_state.w;
	float pupil = .33 + .047*charging + .135*opened - .035*exposed;
	float slit_axis = p.y - (.014/.367)*cos(TAU*p.x/(.150/.443))*(1.-smoothstep(.34,.58,abs(p.x)));
	float pupil_radius = length(vec2(.79*p.x,(2.65-.57*opened)*slit_axis));
	float edge_px = clamp(fwidth(radius)*.60,.007,.072);
	float aperture = smoothstep(pupil-edge_px,pupil+edge_px,pupil_radius);
	float radial = clamp((pupil_radius-pupil)/max(.02,pupil_radius-pupil+.95-radius),0.,1.);

	// Unequal crypts enlarge with the pupil. Shorter filaments branch only
	// toward the limbus; filter frequencies the combat camera cannot resolve.
	float stream = azimuth + .039*sin(5.*azimuth+radial*5.4)
			+ .028*sin(8.*azimuth-radial*4.1);
	float ridge = .5+.5*cos(24.*stream+2.3*radial);
	float fine_phase = 66.*stream + 3.2*sin(5.*azimuth+radial*5.);
	float fine = .5 + .5*cos(fine_phase)*(1.-smoothstep(.6,2.4,fwidth(fine_phase)));
	float fiber = mix(ridge,fine,.35*radial);
	float root = exp(-3.2*radial);
	float silvery = (.24+.48*fiber + .22*root) * (1.-.75*smoothstep(.70,.95,radius));
	// A cold interference band follows the convex cornea. Neutral pearl near
	// the visual center keeps the open eye legible across the blue vault floor.
	float grazing = 1.-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.,1.);
	vec3 slate = vec3(.014,.036,.049);
	vec3 pearl = mix(vec3(.185,.251,.235),vec3(.107,.171,.223),grazing);
	vec3 iris = mix(slate,pearl,silvery);
	float gold = (.26+.44*fiber)*root;
	iris = mix(iris,vec3(.146,.109,.055),gold*(1.-.66*exposed));
	float crest_offset = (radial-.16)*9.;
	float crest = exp(-crest_offset*crest_offset);
	iris += (.25*opened+.42*exposed+.29*shatter)*crest*vec3(.21,.32,.34);
	iris *= .65+.35*smoothstep(-.4,.51,p.y);
	float limbus = smoothstep(.80,.98,radius);
	vec3 surface = mix(vec3(.007,.013,.019),iris,aperture);
	ALBEDO = mix(surface,vec3(.046,.070,.081),.85*limbus);
	EMISSION = aperture*(1.-limbus)*(iris*(.036+.12*opened+.16*exposed)
			+ (crest*shatter)*vec3(.16,.27,.31));
	SPECULAR = .32;
	ROUGHNESS = mix(.22,.40+.09*(1.-fiber),aperture);
	METALLIC = .095;
	CLEARCOAT = .20;
	CLEARCOAT_ROUGHNESS = .28;
}

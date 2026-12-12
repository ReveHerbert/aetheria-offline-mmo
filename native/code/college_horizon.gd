extends Node3D

# Local to Stillwater. One open cyclorama leaves the west quay and the
# approach behind the player clear. The paint coordinates are in metres.
const RADIUS := 58.
const SEGMENTS := 72
static var panorama: ArrayMesh

func _ready() -> void:
	name = "TheUpliftedTide"
	if panorama == null:
		panorama = _paint()
	var horizon := MeshInstance3D.new()
	horizon.name = "MoonThroughSpindrift"
	horizon.mesh = panorama
	horizon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	horizon.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(horizon)

func _paint() -> ArrayMesh:
	var brush := Shader.new()
	brush.code = PAINT
	var paint := ShaderMaterial.new()
	paint.shader = brush
	paint.set_shader_parameter("wash",preload("res://art/slate.webp"))
	paint.render_priority = -125
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	sheet.set_material(paint)
	for i in SEGMENTS+1:
		var a := lerpf(-1.04,2.24,i/float(SEGMENTS))
		# Keep both ends linear in angle. A folded edge presents its
		# opaque interior in silhouette to a rider looking from the quay.
		var x := RADIUS*sin(a)
		var z := -RADIUS*cos(a)
		for height: float in [-3.6,72.]:
			sheet.set_uv(Vector2(a*RADIUS,height))
			sheet.add_vertex(Vector3(x,height,z))
		if i:
			var j := 2*i
			for index: int in [j-2,j-1,j,j,j-1,j+1]:
				sheet.add_index(index)
	return sheet.commit()

const PAINT := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D wash : repeat_enable, filter_linear_mipmap;

// The slate's single channel carries broken pigment at several scales.
float pigment(vec2 p) {
	return texture(wash,p).r-.5;
}

void fragment() {
	vec2 p = UV;
	float drift = TIME*.0024;
	float cloud = pigment(p*vec2(.014,.019)+vec2(drift,.32));
	float chalk = pigment(p*vec2(.053,.081)-vec2(.21,drift));
	float salt = pigment(p*vec2(.19,.28)+.34);
	float weather = cloud+.43*chalk+.23*salt;
	float h = p.y+weather*5.;
	vec3 haze = vec3(.401,.566,.708);
	vec3 sky = mix(haze,vec3(.070,.128,.241),smoothstep(3.,48.,h));
	sky += vec3(.16,.18,.204)*weather;
	vec2 glow = (p-vec2(12.,16.))*vec2(.034,.056);
	sky += vec3(.088,.171,.221)/(1.+dot(glow,glow));

	// A cold halo shows through the ragged upper cloud bank.
	vec2 lunar = (p-vec2(39.6,30.2))*vec2(.94,1.);
	float r2 = dot(lunar,lunar);
	float veil = clamp(.81+.83*weather,.36,1.);
	sky += veil*vec3(.74,.72,.62)/(1.+.041*r2);
	sky += veil*vec3(1.65,1.57,1.32)*(1.-smoothstep(1.85,2.5,r2));

	// Two shelves of broken rock dissolve into horizontal strands of mist.
	float bank = pigment(vec2(.024*p.x,.42))+.39*pigment(vec2(.10*p.x,.68));
	float shelf = 9.2+3.1*cos(p.x*.109+1.7)+15.*bank+.64*chalk;
	float coast = 4.7+1.6*sin(p.x*.21)+7.*bank+.88*salt;
	float beds = pigment(p*vec2(.024,.20)+vec2(drift,0.));
	float cliff = pigment(p*vec2(.13,.027))+.45*salt;
	sky = mix(sky,vec3(.165,.26,.391)+.14*cliff,.61*(1.-smoothstep(shelf-.43,shelf+.13,p.y)));
	sky = mix(sky,vec3(.055,.122,.199)+.11*cliff,.74*(1.-smoothstep(coast-.21,coast+.12,p.y)));
	float mist = 1.-smoothstep(.7,9.,abs(p.y-4.+4.4*beds+weather));
	sky = mix(sky,vec3(.386,.557,.696)+.16*weather,mist*.73);

	// The sea travels up the eastern sky, then curls back toward the moon.
	// Paint along the arc so the fine strands turn with the crest.
	vec2 q = vec2((p.x-38.4)*.84,p.y-12.6);
	float curl = length(q)-10.36;
	float strand = pigment(vec2(.028*p.x+drift,.235*curl-.2*cloud));
	float lip = 22.8-.037*(p.x-49.)*(p.x-49.)+3.4*weather;
	float edge = min(curl+weather*1.72+strand*.48,lip-p.y);
	float rise = smoothstep(37.,46.,p.x+2.7*weather)*(1.-smoothstep(63.,78.,p.x));
	float body = rise*smoothstep(-.36,.41,edge);
	float foam = rise*(1.-smoothstep(.09,1.62,abs(edge)+.77*salt));
	vec3 ocean = mix(vec3(.016,.054,.123),vec3(.053,.248,.291),1.-smoothstep(0.,7.8,edge));
	ocean += vec3(.099,.222,.286)*(strand+.65*chalk+.35*salt);
	ocean += vec3(.095,.172,.208)*smoothstep(3.,21.,p.y);
	sky = mix(sky,max(ocean,vec3(.008)),body*.94);
	sky += vec3(.54,.75,.81)*foam*(.71+.81*salt+.21*strand);
	sky += vec3(.14,.26,.29)*body*smoothstep(.16,.34,strand+.23*salt);

	// Thin the mist over a broader arc. Keep the crest and moon intact.
	float taper = clamp(weather*4.+beds*1.6,-2.,2.);
	float sides = smoothstep(-40.5,-17.,p.x+taper)*(1.-smoothstep(76.,91.,p.x-taper));
	float top = smoothstep(37.,63.,p.y);
	sky = mix(sky,vec3(.231,.292,.366),top);
	// Sunlight through a ragged bank of ash. The wave keeps its sea glass.
	float wick = smoothstep(.57,.98,1.-.00051*r2);
	float density = smoothstep(.04,.77,h*.023+weather*.68);
	float luma = dot(sky,vec3(.23,.66,.11));
	vec3 gilt = mix(vec3(.151,.238,.241),vec3(.95,.698,.373),density*.72+.28*wick);
	vec3 evening = luma*gilt + vec3(.064,.046,.026)*max(weather,-.08);
	evening += vec3(.74,.50,.23)*wick*max(.19,.62+weather)*smoothstep(3.,30.,h);
	// Horizontal shreds of rain catch the setting sun above the sea.
	evening *= .74+.26*smoothstep(-.19,.13,weather+beds*.29);
	sky = mix(evening,sky*vec3(.75,.86,.72),.64*body);
	sky = max(sky,vec3(.003));
	ALBEDO = OUTPUT_IS_SRGB ? pow(sky,vec3(1./2.2)) : sky;
	// The camera can travel outside the arc and see it edge-on. Use the
	// continuous radial normal, not a per-triangle normal, to soften the
	// grazing outline while leaving the front of the painting untouched.
	vec2 sight = (INV_VIEW_MATRIX * vec4(VIEW,0.)).xz;
	vec2 inward = vec2(-sin(p.x/58.),cos(p.x/58.));
	float face = dot(inward,sight) / max(.0001,length(sight));
	// Fade across several degrees of sky when circling the western cliff.
	// Keep the sea crest dense at normal incidence.
	float vapor = clamp(.21*cloud+.075*chalk+.035*beds,-.085,.085);
	float bank_view = smoothstep(.012,.68,face*max(face,0.)+vapor*smoothstep(.03,.38,face));
	// From high above the quay the waterline must merge with the actual
	// ocean instead of ending in a second straight line across the water.
	float aloft = smoothstep(5.,17.,CAMERA_POSITION_WORLD.y);
	float foot = smoothstep(-2.,.65+aloft*5.,p.y+aloft*2.7*weather);
	ALPHA = sides*(1.-top)*foot*bank_view;
}
"""


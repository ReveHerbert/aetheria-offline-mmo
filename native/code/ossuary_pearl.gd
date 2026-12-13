extends Node3D

const VOICE := preload("res://art/ossuary_fracture.wav")
const FLIGHT := .70
const SPLINTERS := 8
const CUTS := [-.72,.88,2.18,4.35,5.563185307]
const ROCK := .04
const PEARL := .34
const ENAMEL := .65
const SILVER := .95
static var models: Dictionary = {}
static var pearl_shader: Shader

var state: StringName = &"idle"
var spent: bool:
	get: return state == &"spent"
var fracture_age := 0.
var burst := false
var paused := false
var finish := ShaderMaterial.new()
var crown := Node3D.new()
var splinters := MultiMeshInstance3D.new()
var voice := AudioStreamPlayer.new()

func _ready() -> void:
	name = "OssuaryPearl"
	if models.is_empty():
		models["bed"] = make_bed()
		for i in CUTS.size()-1: models[i] = make_plate(i)
		models["flake"] = make_flake()
	if pearl_shader == null:
		pearl_shader = Shader.new()
		pearl_shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D sediment : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float loosened = 0.0;
varying vec3 local_point;
void vertex() { local_point = VERTEX; }
void fragment() {
	float grains = texture(sediment, UV * 1.35).g;
	float fleck = smoothstep(.08,.38,grains);
	float edge = pow(1.0-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0),2.0);
	float lamina = length((local_point.xz+vec2(.073,-.044))*vec2(1.0,1.32))*75.0+1.6*sin(local_point.z*14.0);
	float silk = (.5+.5*cos(lamina)) * clamp(1.0-fwidth(lamina)*.28,0.,1.);
	vec3 albedo;
	EMISSION=vec3(0.0);
	if (COLOR.r < .18) {
		albedo=mix(vec3(.107,.133,.131),vec3(.31,.325,.28),.24+.55*fleck);
		ROUGHNESS=.79; METALLIC=.015; SPECULAR=.20;
	} else if (COLOR.r < .50) {
		vec3 blue=mix(vec3(.019,.032,.048),vec3(.077,.141,.161),.22+.43*silk+.20*fleck);
		albedo=blue+mix(vec3(.084,.102,.164),vec3(.114,.162,.135),fleck)*edge;
		ROUGHNESS=.30+.14*fleck; METALLIC=.22; SPECULAR=.49;
	} else if (COLOR.r < .82) {
		albedo=mix(vec3(.215,.273,.28),vec3(.495,.472,.395),.18+.41*silk+.19*fleck)+vec3(.035,.064,.071)*edge;
		ROUGHNESS=.37+.13*fleck; METALLIC=.12; SPECULAR=.39;
		EMISSION=vec3(.025,.051,.056)*loosened;
	} else {
		albedo=mix(vec3(.15,.16,.15),vec3(.40,.39,.33),.16+.63*fleck);
		ROUGHNESS=.45+.21*fleck; METALLIC=.67; SPECULAR=.41;
	}
	ALBEDO=OUTPUT_IS_SRGB?pow(albedo,vec3(.88)):albedo;
}
"""
	finish.shader = pearl_shader
	finish.set_shader_parameter("sediment",preload("res://art/bell_chitin.png"))
	piece(self,"PearlBed",models.bed)
	crown.name = "PearlCrown"
	add_child(crown)
	for i in CUTS.size()-1: piece(crown,"Plate%d" % (i+1),models[i])
	var flakes := MultiMesh.new()
	flakes.transform_format = MultiMesh.TRANSFORM_3D
	flakes.mesh = models.flake
	flakes.instance_count = SPLINTERS
	splinters.name = "FractureSplinters"
	splinters.multimesh = flakes
	splinters.material_override = finish
	splinters.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	splinters.custom_aabb = AABB(Vector3(-.95,-.13,-.95),Vector3(1.9,1.25,1.9))
	add_child(splinters)
	voice.name = "FractureVoice"
	voice.bus = preload("res://code/soundings.gd").CUES
	voice.stream = VOICE
	voice.volume_db = -7.5
	add_child(voice)
	sync_state()
	if burst: play_fracture()

func piece(parent: Node3D, label: String, mesh_data: ArrayMesh) -> void:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh_data
	part.material_override = finish
	parent.add_child(part)

func set_state(next: StringName) -> void:
	if next not in [&"idle",&"primed",&"spent"] or state == next: return
	state = next
	burst = false
	fracture_age = FLIGHT if spent else 0.
	if is_node_ready():
		voice.stop()
		sync_state()

func sync_state() -> void:
	crown.visible = not spent
	splinters.visible = burst
	var gap := 1. if state == &"primed" else 0.
	finish.set_shader_parameter("loosened",gap)
	# Individual plates lift off the pale cleavage faces. The motion changes
	# the silhouette even under a light that gives the pearl no specular glint.
	for i in crown.get_child_count():
		var part := crown.get_child(i) as MeshInstance3D
		var angle: float = (CUTS[i]+CUTS[i+1])*.5
		var out := Vector3(cos(angle),0.,sin(angle))
		part.transform = Transform3D(Basis(out.cross(Vector3.UP),-.20*gap),out*.052*gap+Vector3.UP*.048*gap)

func fracture() -> void:
	if spent: return
	state = &"spent"
	burst = true
	fracture_age = 0.
	if is_node_ready():
		sync_state()
		play_fracture()

func play_fracture() -> void:
	position_splinters()
	voice.play()
	voice.stream_paused = paused

func set_paused(value: bool) -> void:
	if paused == value: return
	paused = value
	if is_node_ready(): voice.stream_paused = paused

func advance(dt: float) -> void:
	if not burst or paused or dt <= 0. or not is_node_ready(): return
	fracture_age = minf(FLIGHT,fracture_age+dt)
	if fracture_age >= FLIGHT:
		burst = false
		splinters.hide()
	else:
		position_splinters()

func position_splinters() -> void:
	for i in SPLINTERS:
		var a := i*2.399963+.27
		var out := Vector3(cos(a),0.,sin(a))
		var life := FLIGHT*(.78+.22*sin(i*1.12+.32))
		var t := minf(life,fracture_age)
		var at := out*(.095+(.59+.15*cos(i*1.53))*t)
		at.y = maxf(.03,.31+(1.15+.30*sin(i*1.65))*t-3.85*t*t)
		var scale_factor := (.69+.31*cos(i*1.26))*(1.-smoothstep(life*.70,life,t))
		var spin := Basis.from_euler(Vector3(.5+2.9*t,a+t*(1.6+i*.38),.36-i*.56+t*4.8))
		splinters.multimesh.set_instance_transform(i,Transform3D(spin.scaled(Vector3.ONE*maxf(.001,scale_factor)),at))

func _exit_tree() -> void:
	voice.stop()
	voice.stream = null

static func batch() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return surface

static func triangle(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tone: float,outward: Vector3) -> void:
	var n := (c-a).cross(b-a)
	if n.length_squared() < .000000000001: return
	if n.dot(outward)<0.:
		var swap := b
		b = c
		c = swap
		n = -n
	n = n.normalized()
	for v: Vector3 in [a,b,c]:
		st.set_normal(n)
		st.set_color(Color(tone,.5,.5))
		st.set_uv(Vector2(v.x+v.y*.31,v.z+v.y*.72))
		st.add_vertex(v)

static func quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,tone: float,outward: Vector3) -> void:
	triangle(st,a,b,c,tone,outward)
	triangle(st,a,c,d,tone,outward)

static func rim(a: float,r: float,y: float) -> Vector3:
	var lobe := 1.+.054*cos(3.*a-.44)+.028*sin(8.*a)+.022*cos(13.*a)
	return Vector3(.514*r*lobe*cos(a),y+(.030*cos(a+.81)-.015*sin(5.*a))*r,.411*r*lobe*sin(a))

static func make_bed() -> ArrayMesh:
	var st := batch()
	# Traverse the inside of the empty valve, rise over the layered lip,
	# then turn underneath the concretion. The hollow survives the burst.
	const PROFILE := [[.0,.068],[.35,.067],[.54,.080],[.72,.118],[.83,.166],[.91,.191],
		[.94,.207],[.965,.194],[.989,.203],[1.,.181],[.965,.155],[1.015,.113],[.94,.070],[.84,.041],[.61,-.016]]
	for i in 64:
		var a := TAU*i/64.
		var b := TAU*(i+1)/64.
		var out := Vector3(cos((a+b)*.5),0.,sin((a+b)*.5))
		for j in PROFILE.size()-1:
			var p: Array = PROFILE[j]
			var q: Array = PROFILE[j+1]
			var layer := PEARL if j<4 else ENAMEL if j<9 else ROCK
			var direction := (Vector3.UP-out*.38) if j<6 else (Vector3.UP*.24+out)
			quad(st,rim(a,p[0],p[1]),rim(b,p[0],p[1]),rim(b,q[0],q[1]),rim(a,q[0],q[1]),layer,direction)
	# Calcite grew along two adjacent faults. Fine shards remain on the far
	# shoulder; open stretches between clusters expose the valve itself.
	for i in 11:
		var a: float = [2.28,2.47,2.64,2.80,2.99,3.13,-1.62,-1.77,-1.94,.57,.70][i]
		var h := .087+.068*(.5+.5*cos(i*2.17))
		var girth := .037+.025*(.5+.5*sin(i*1.74+.9))
		var center := rim(a,.91+.045*sin(i),.104)
		var tilt := Vector3(.020*cos(a+.6),0.,.020*sin(a+.6))
		for side in 5:
			var p := Vector3(cos(a+TAU*side/5.),0.,sin(a+TAU*side/5.))*girth
			var q := Vector3(cos(a+TAU*(side+1)/5.),0.,sin(a+TAU*(side+1)/5.))*girth
			var lip := center+Vector3.UP*h+tilt
			quad(st,center+p,center+q,lip+q*.69,lip+p*.69,ROCK,p+q)
			triangle(st,lip+p*.69,lip+q*.69,lip+tilt*.61+Vector3.UP*.021,ENAMEL,Vector3.UP)
	for angle: float in [-2.57,-.27,1.34]: silver_clasp(st,angle)
	st.index()
	return st.commit()

static func silver_clasp(st: SurfaceTool,a: float) -> void:
	# Hammered saddle staples return down both faces of the rim.
	var axis := Vector3(cos(a),0.,sin(a))
	var width := Vector3(-sin(a),0.,cos(a))
	var previous: Array[Vector3] = []
	for section: Array in [[1.018,.072,.045],[1.013,.16,.051],[.967,.21,.041],[.878,.222,.035],[.75,.194,.019]]:
		var p := rim(a,section[0],section[1])
		var w: float = section[2]
		var current: Array[Vector3] = [p-width*w,p-width*(w*.72)+Vector3.UP*.012,
			p+width*(w*.72)+Vector3.UP*.012,p+width*w]
		if not previous.is_empty():
			for j in 3: quad(st,previous[j],previous[j+1],current[j+1],current[j],SILVER,Vector3.UP*.6+axis)
		previous = current

static func lip_angle(sector: int,u: float) -> float:
	var side := sector%4
	return float(CUTS[sector])+.125*sin(PI*u*2.+side*1.42)*sin(PI*u)+.05*sin(u*15.+side)*u

static func plate_point(a: float,u: float) -> Vector3:
	var edge := 1.+.035*cos(3.*a+.7)+.035*sin(5.*a)
	var center := (1.-u)
	return Vector3(-.061*center+.417*edge*u*cos(a),
		.186+.243*pow(maxf(0.,1.-u*u),.69)+u*.035*cos(a+.52)+.009*u*sin(17.*u+3.*a),
		.04*center+.349*edge*u*sin(a))

static func plate_angle(i: int,col: float,u: float) -> float:
	var gap := .014+.006*sin(PI*u)
	return lerpf(lip_angle(i,u)+gap,lip_angle(i+1,u)-gap,col)

static func make_plate(i: int) -> ArrayMesh:
	var st := batch()
	for j in 11:
		var u := float(j)/11.
		var v := float(j+1)/11.
		for k in 15:
			var l := float(k)/15.
			var h := float(k+1)/15.
			var a := plate_point(plate_angle(i,l,u),u)
			var b := plate_point(plate_angle(i,h,u),u)
			var c := plate_point(plate_angle(i,h,v),v)
			var d := plate_point(plate_angle(i,l,v),v)
			quad(st,a,b,c,d,PEARL,Vector3.UP)
		for side: float in [0.,1.]:
			var angle := plate_angle(i,side,u)
			var p := plate_point(angle,u)
			var q := plate_point(plate_angle(i,side,v),v)
			var outward := Vector3(-sin(angle),0.,cos(angle))*(2.*side-1.)
			quad(st,p,q,q-Vector3.UP*.046,p-Vector3.UP*.046,ENAMEL,outward)
	# Three interrupted nacre shelves pick up a broken glint along their
	# actual raised edges. They thin to nothing at either end of the arc.
	for band in 3:
		var previous: Array[Vector3] = []
		for j in 13:
			var t := float(j)/12.
			var u := .48+.157*band+.074*sin(t*PI+i*.71+band*.36)
			var x := lerpf(.10+.07*sin(i+band),.87-.13*cos(i*1.43+band),t)
			var a := plate_angle(i,x,u)
			var thickness := (.017+.007*band)*sin(PI*t)
			var current: Array[Vector3] = [plate_point(a,u-thickness)+Vector3.UP*.002,
				plate_point(a,u)+Vector3.UP*(.002+.010*sin(PI*t)),plate_point(a,u+thickness)+Vector3.UP*.002]
			if not previous.is_empty():
				quad(st,previous[0],previous[1],current[1],current[0],PEARL,Vector3.UP)
				quad(st,previous[1],previous[2],current[2],current[1],ENAMEL,Vector3.UP)
			previous=current
	st.index()
	return st.commit()

static func make_flake() -> ArrayMesh:
	var st := batch()
	var previous: Array[Vector3] = []
	for j in 8:
		var t := j/7.
		var r := .040*pow(maxf(0.,sin(t*PI)),.68)
		var p := Vector3((t-.5)*.22,.037*sin(PI*t),.021*cos(t*PI))
		var current: Array[Vector3] = [p+Vector3(0.,0.,-r),p+Vector3.UP*r*.34,p+Vector3(0.,-.011,r)]
		if not previous.is_empty():
			for i in 2:
				quad(st,previous[i],previous[i+1],current[i+1],current[i],ENAMEL,Vector3.UP)
				quad(st,previous[i],previous[i+1],current[i+1],current[i],PEARL,Vector3.DOWN)
		previous=current
	st.index()
	return st.commit()

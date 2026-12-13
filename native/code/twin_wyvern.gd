extends RefCounted

## Nacrewing, a low-flying sea wyrm from the winter sound.
## +Z is the jaw axis. The match retains ownership of position and yaw.
const Encounter = preload("res://code/encounter_forms.gd")
const Wyrm = preload("res://code/whitecap_wyrm.gd")
const Talons = preload("res://code/ivory_talons.gd")
const Sculpt = preload("res://code/legend_form.gd")
const FIGURE = preload("res://assets/beastW.scn")
const SLATE = preload("res://art/slate.webp")
const VEIN = preload("res://art/etching.webp")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const RIDGE := Color("587889")
const DEEP := Color("263f56")
const FROST := Color("8fbad1")
const SHELL := Color("e6e8d9")
const MARK := [Color("57edd2"),Color("ffbc50")]
const SCALE := .856
const RECOVERY := .555
enum { HORN, ICE, BOND, MILK, TARNISH }

class Drake extends Node3D:
	var figure:Node3D
	var frame:Node3D
	var jaw:Marker3D
	var watch:Node
	var pivots:Array[Node3D] = []
	var hind:Array[Node3D] = []
	var fore:Array[Node3D] = []
	var rime:Array[MeshInstance3D] = []
	var breath:MeshInstance3D
	var lift := .0
	var beat := .0
	var surge := .0
	var recoil := .0
	var bank := .0
	var course := .0
	var tracking := false

static var _enamel:Shader
static var _frost:Array[ShaderMaterial] = []
static var _vapour:ShaderMaterial
static var _parts := {}
static var _hide:ShaderMaterial
static var _silk:ShaderMaterial
var _serial := 0

func make(team:int) -> Node3D:
	var drake := Drake.new()
	drake.name = "Nacrewing"
	drake.figure = FIGURE.instantiate()
	drake.figure.name = "Figure"
	Encounter.prepare("beastW")
	Wyrm.airborne(drake.figure)
	var animator := drake.figure.get_node("Animator") as AnimationPlayer
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animator.stop()
	drake.figure.scale = Vector3.ONE*SCALE
	drake.add_child(drake.figure)
	drake.frame = drake.figure.get_node("Joint0/Joint1")
	drake.watch = drake.frame.get_node("OldWatch")
	drake.watch.set_process(false)
	drake.jaw = Marker3D.new()
	drake.jaw.name = "Mouth"
	drake.jaw.position = Wyrm.MOUTH
	drake.frame.add_child(drake.jaw)
	# Override this actor's surfaces. The encounter meshes and materials
	# must remain unchanged for Dragonsong and other summoned creatures.
	if _parts.is_empty():
		_make_ice()
	for path in Wyrm.SOCKETS:
		var shell := drake.frame.get_node(path) as MeshInstance3D
		shell.set_surface_override_material(0,_hide)
		shell.set_surface_override_material(1,_silk)
	for path in Talons.LEGS:
		var foot := drake.frame.get_node(path) as MeshInstance3D
		foot.material_override = _hide
		var pivot := foot.get_parent() as Node3D
		if pivot.position.z>0.:
			drake.fore.append(pivot)
		else:
			drake.hind.append(pivot)
	var side := clampi(team,0,1)
	var crown := _attach(drake.frame,"IceCrown",_frost[side])
	crown.set_instance_shader_parameter("limb",2.)
	drake.rime.append(crown)
	drake.breath = _attach(drake.jaw,"RimeBreath",_vapour)
	for i in 2:
		var socket := drake.frame.get_node("Joint7" if i==0 else "Joint14") as Node3D
		drake.pivots.append(socket)
		for title in ["Rachis","Spindrift"]:
			var wing := _attach(socket,title+str(i),_frost[side] if title=="Rachis" else _vapour)
			wing.set_instance_shader_parameter("limb",-1.)
			drake.rime.append(wing)
	_serial += 1
	drake.beat = fposmod(_serial*2.37,TAU)
	drake.lift = fposmod(_serial*1.03,TAU)
	pose(drake,false,false,0.)
	return drake

func _attach(parent:Node3D,id:String,material:ShaderMaterial) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = id
	part.mesh = _parts[id]
	part.material_override = material
	part.extra_cull_margin = .29
	if material==_vapour:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

func muzzle(body:Node3D) -> Vector3:
	var drake := body as Drake
	if drake.is_inside_tree():
		return drake.jaw.global_position
	return drake.transform*drake.figure.transform*drake.frame.get_parent().transform*drake.frame.transform*Wyrm.MOUTH

func pose(body:Node3D,walking:bool,cast:bool,dt:float) -> void:
	var drake := body as Drake
	if not drake:
		return
	dt = maxf(0.,dt)
	var heading := drake.rotation.y
	var turn := .0
	if drake.tracking and dt>.00001:
		turn = clampf(wrapf(heading-drake.course,-PI,PI)/dt*.23,-1.,1.)
	drake.tracking = true
	drake.course = heading
	drake.bank = lerpf(drake.bank,turn,1.-exp(-dt*5.7))
	drake.surge = lerpf(drake.surge,float(walking),1.-exp(-dt*(6.1 if walking else 4.7)))
	drake.recoil = RECOVERY if cast else maxf(0.,drake.recoil-dt)
	var time := 1.-drake.recoil/RECOVERY
	var snap := 1.-smoothstep(.025,.54,time)
	var brace := sin(PI*smoothstep(.094,.98,time))
	var drive := drake.surge
	# A quicker power stroke, then a soft elbow-first recovery. Thorax
	# height lags the shoulder, so the body rises after the wing descends.
	drake.beat = fposmod(drake.beat+dt*TAU*(.831+.489*drive),TAU)
	drake.lift = fposmod(drake.lift+dt*1.91,TAU)
	var beat := drake.beat
	var wingbeat := sin(beat+.148*sin(beat))
	var hover := .042*sin(drake.lift)-.075*sin(beat-.64)
	var roll := -.149*drake.bank*(.3+.7*drive)+.018*sin(beat+.28)
	drake.figure.position.y = .325+.079*drive+hover+.058*brace+.04*snap
	drake.frame.position.z = .119*snap-.109*brace
	drake.frame.rotation = Vector3(.055*drive+.096*snap-.033*brace+.028*cos(beat),.04*drake.bank,roll)
	for i in 2:
		var side := -1. if i==0 else 1.
		var arc := -.085+wingbeat*(.214+.049*drive)-.098*snap+.078*brace
		var sweep := .107+.054*cos(beat+.15)+.084*drive+.107*snap
		drake.pivots[i].rotation = Vector3(.041*cos(beat+.25),side*sweep,side*arc-roll*.35)
		drake.fore[i].rotation = Vector3(.17+.37*drive+.068*cos(beat+.79)+.13*brace,side*.084,-side*.19)
		drake.hind[i].rotation = Vector3(.43+.56*drive+.062*cos(beat+1.23)-.17*snap,side*.123,-side*.12)
	# The existing aquatic blink and sail flex have a single driver. This
	# also allows an unattached model to be inspected before entering a tree.
	if drake.watch.is_inside_tree():
		drake.watch.shift(drive,drake.bank*.55)
		drake.watch.drive(dt)
	var vapour := Vector2(drive,snap)
	for plate in drake.rime:
		plate.set_instance_shader_parameter("plume",vapour)
		if plate!=drake.rime[0]:
			plate.set_instance_shader_parameter("temper",drake.watch.attitude)
			plate.set_instance_shader_parameter("surge",drake.watch.motion)
	drake.breath.visible = snap>.001
	if drake.breath.visible:
		drake.breath.set_instance_shader_parameter("plume",vapour)

func _make_ice() -> void:
	_hide = Wyrm.pearl.duplicate()
	_hide.set_shader_parameter("tack",0)
	_silk = Wyrm.silk.duplicate()
	_silk.set_shader_parameter("moon_silk",true)
	_silk.set_shader_parameter("livery",1)
	_enamel = Shader.new()
	_enamel.code = PRISM
	for light:Color in MARK:
		var skin := ShaderMaterial.new()
		skin.shader = _enamel
		skin.set_shader_parameter("fleet",light)
		skin.set_shader_parameter("salt",SLATE)
		skin.set_shader_parameter("veins",VEIN)
		_frost.append(skin)
	_vapour = ShaderMaterial.new()
	_vapour.shader = Shader.new()
	_vapour.shader.code = DRIFT
	_vapour.set_shader_parameter("salt",SLATE)
	_parts["IceCrown"] = _crest()
	_parts["RimeBreath"] = _stream(0.)
	for i in 2:
		var side := -1. if i==0 else 1.
		_parts["Rachis"+str(i)] = _span(side)
		_parts["Spindrift"+str(i)] = _stream(side)

# Solid rime grows against the current. The six uneven cleavage planes
# narrow into a split spear, with a different cut on its windward edge.
func _shard(m:Sculpt,a:Vector3,b:Vector3,c:Vector3,r:float,hue:Color,seed_value:float) -> void:
	var axis := a.direction_to(c)
	var right := axis.cross(U if absf(axis.y)<.9 else Z).normalized()
	right = right.rotated(axis,seed_value*3.13)
	var next := axis.cross(right)
	var prev := PackedVector3Array()
	var last := .0
	for i in 5:
		var t:float = [.0,.26,.655,.837,1.][i]
		var radius:float = [.62,1.,.794,.609,.017][i]
		var p := a.lerp(b,t).lerp(b.lerp(c,t),t)
		var row := PackedVector3Array()
		for j in 6:
			var phase := TAU*j/6.+seed_value*.145+.144*t
			var size := radius*r*(1.+.129*sin(j*4.+seed_value))
			var v := right*cos(phase)*size+next*sin(phase)*size*.705
			if i==3:
				v += axis*r*(.42+.37*sin(phase+seed_value))
			row.append(p+v)
		if i>0:
			for j in 6:
				var k := (j+1)%6
				var n := (prev[k]-prev[j]).cross(row[j]-prev[j]).normalized()
				var cold := hue.lerp(SHELL,.12+.097*cos(j+seed_value))
				var id := m.point(prev[j],n,Vector2(.0,last),cold,ICE)
				m.point(row[j],n,Vector2(.0,t),cold,ICE)
				m.point(row[k],n,Vector2(1.,t),cold,ICE)
				m.point(prev[k],n,Vector2(1.,last),cold,ICE)
				m.tri(id,id+1,id+2)
				m.tri(id,id+2,id+3)
		prev = row
		last = t

func _crest() -> ArrayMesh:
	var m := Sculpt.new()
	# Paired salt horns rise from the bony ridges behind the eyes. The old
	# port horn has broken across its second growth ring. Two smaller spurs
	# emerge from its fracture in place of the long starboard blade.
	for side:float in [-1.,1.]:
		var out := X*side
		var root := out*.149+U*1.961+Z*1.286
		var poll := out*.357+U*2.226+Z*1.036
		var curve := out*.492+U*2.403+Z*.683
		var tip := out*.692+U*2.792+Z*.226
		m.tube([root,poll,curve],[.119,.143,.075],DEEP,HORN,10)
		m.tube([root+.044*Z,poll+.112*Z,curve+.061*Z],[.049,.043,.012],SHELL,MILK,7)
		if side<0.:
			tip = out*.648+U*2.513+Z*.524
			_shard(m,curve-U*.025,curve+out*.07+U*.132,curve+out*.198+U*.247-Z*.136,.071,SHELL,.8)
			_shard(m,curve-Z*.044,curve+U*.069-Z*.108,curve+U*.204-Z*.241,.055,RIDGE,.37)
		_shard(m,poll-U*.056,curve+out*.04,tip,.129,FROST,side)
		_shard(m,root,root+out*.131+U*.243,root+out*.09+U*.594-Z*.376,.091,RIDGE,2.*side)
		for j in 3:
			var anchor := root.lerp(poll,.18+.21*j)
			m.ring(anchor,root.direction_to(poll),.157-.003*j,.013 if j!=1 else .024,SHELL,TARNISH if j!=1 else BOND)
		# Short, recurved gill fins below the cheek leave the iris exposed.
		for j in 4:
			var a := out*(.197+.007*j)+U*(1.847-.063*j)+Z*(1.302-.084*j)
			var b := a+out*(.274+.024*j)+U*(.196-.083*j)-Z*.304
			var c := b+out*.188+U*(.055-.044*j)-Z*(.304+.065*cos(j+side))
			_shard(m,a,b,c,.089-.011*j,RIDGE,.79*j+side)
			m.tube([a,b-out*.013,c],[.037,.031,.004],FROST,MILK,6)
		var eye := out*.167+U*1.942+Z*1.434
		m.tube([eye,eye+out*.093+U*.046-Z*.15,poll+out*.026],[.033,.036,.014],FROST,BOND,7)
	# A high central sliver and a descending fan along the dorsal ridge.
	_shard(m,Vector3(0,1.949,1.454),Vector3(-.052,2.238,1.291),Vector3(.013,2.634,.682),.106,SHELL,.5)
	for i in 8:
		var t := i/7.
		var a := Vector3(.032*cos(4.5*i),1.354+.101*cos(5.2*t)-.117*t,.47-1.42*t)
		var c := a+Vector3(.12*sin(2.5*i),.281+.38*cos(1.43*t)+.079*sin(3.1*i),-.556+.219*t)
		_shard(m,a,a.lerp(c,.47)+U*.167,c,.127-.061*t,FROST.lerp(RIDGE,t),.61*i)
		if i%2==0:
			var spur := a.lerp(c,.49)
			_shard(m,a,spur,spur+Vector3(.215,.113,-.23),.064,SHELL,t)
	return m.finish().body[0]

# These are the cooked flight spar's actual control points. Following its
# curve keeps the cuffs attached during the full sweep of each shoulder.
func _spar(side:float,t:float) -> Vector3:
	var a := Vector3(1.04*side,1.42,.09)
	var b := Vector3(3.12*side,1.69,-1.07)
	var bow := Vector3(.30*side,.48,.41)
	var k := a.lerp(b,.79)+bow*.70
	return a.bezier_interpolate(a.lerp(b,.28)+bow,k,b+(b-k)*.18,t)

func _span(side:float) -> ArrayMesh:
	var m := Sculpt.new()
	var out := X*side
	var wrist := _spar(side,.0)
	var elbow := Vector3(.66*side,.46,-.69)
	m.tube([elbow,Vector3(.743*side,.982,-.345),wrist],[.081,.11,.11],DEEP,HORN,9)
	var spine:Array = []
	var radii:Array = []
	for i in 8:
		var t := i/7.
		spine.append(_spar(side,t)+Vector3(0,.036,.029)*(1.-t))
		radii.append(.069*(1.-t)+.006)
	m.tube(spine,radii,SHELL,MILK,7)
	for j in 3:
		var t := .064+.032*j
		var axis := _spar(side,t-.017).direction_to(_spar(side,t+.017))
		m.ring(_spar(side,t),axis,.131-.009*j,.024 if j==1 else .014,SHELL,BOND if j==1 else TARNISH)
	for i in 9:
		var t := .029+.102*i+.011*sin(4.*i+side)
		var p := _spar(side,t)
		var length := .433-.267*t+.046*sin(i*3.43+side)
		if side>0. and i in [3,6]:
			length *= .43
		var bend := p+out*length*.235+U*length*.422+Z*length*.31
		var tip := p+out*length*.86+U*length*.759+Z*length*.423
		_shard(m,p,bend,tip,(.101-.055*t),FROST.lerp(SHELL,.36*t),.73*i+side)
		if i<4:
			_shard(m,p,bend+Z*.098,tip-out*.115+Z*.074,.058,RIDGE,t)
	# The bright hook at the prow of each wing is visible from overhead.
	m.tube([wrist+U*.08,wrist+out*.04+U*.197+Z*.114,wrist+out*.102+U*.242+Z*.294],[.107,.063,.021],FROST,BOND,8)
	_shard(m,wrist+Z*.21+U*.16,wrist+Z*.341+U*.284,wrist+out*.18+Z*.472+U*.204,.064,SHELL,.71)
	return m.finish().body[0]

func _stream(side:float) -> ArrayMesh:
	var strips := SurfaceTool.new()
	strips.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mouth := side==0.
	for i in 3:
		var start := Vector3.ZERO if mouth else _spar(side,.981-.141*i)
		var reach := .722 if mouth else .942-.13*i
		for j in 15:
			var t := j/14.
			var p := start-Z*t*reach+X*(side*.103*t)+U*(.041*t-.245*t*t)
			var across := (X+U*(.69-i*.37)).normalized()
			if mouth:
				p = Z*t*reach+X*(i-1)*.178*t-U*.137*t
				across = X.rotated(Z,i*PI/3.)
			for v:float in [0.,1.]:
				strips.set_normal(U)
				strips.set_uv(Vector2(t,v))
				strips.set_uv2(Vector2(float(i),float(mouth)))
				strips.add_vertex(p+across*(v-.5)*(.076+t*(.432 if mouth else .196)))
			if j:
				var k := 30*i+j*2
				for d in [-2,-1,0,0,-1,1]:
					strips.add_index(k+d)
	return strips.commit()

const PRISM := """
shader_type spatial;
render_mode cull_disabled;
#include "res://code/spectral_motion.gdshaderinc"
uniform vec4 fleet : source_color;
uniform sampler2D salt : repeat_enable, filter_linear_mipmap;
uniform sampler2D veins : repeat_enable, filter_linear_mipmap;
instance uniform vec2 plume = vec2(0.);
varying vec3 bind_point;
void vertex(){
	bind_point=VERTEX;
	VERTEX=current(VERTEX,TIME);
}
void fragment(){
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	float rim=1.-clamp(abs(dot(n,VIEW)),0.,1.);
	vec2 p=bind_point.zy+vec2(.371,.632)*bind_point.x;
	float grain=texture(salt,p*2.17).r;
	float nick=texture(veins,p*vec2(.87,2.74)).g;
	float stria=sin(39.*p.y+31.*p.x+4.*grain+3.1*nick);
	float shell=.52+.48*cos(rim*6.+4.*p.y+.79*grain);
	float crack=smoothstep(.69,.85,.61*nick+.42*grain+.21*stria);
	vec3 pearl=mix(vec3(.48,.60,.83),vec3(.69,.89,.77),shell);
	vec3 pigment=pow(max(COLOR.rgb,vec3(.0)),vec3(2.2));
	vec3 glow=vec3(0.);
	float polished=0.;
	if(UV2.x<.5){
		pigment*=.54+.71*grain;
	} else if(UV2.x<1.5){
		float tip=smoothstep(.33,1.,UV.y);
		float edge=smoothstep(.84,1.,abs(2.*UV.x-1.));
		float core=clamp(.19+.39*tip+.073*stria+.31*crack+.073*edge,0.,1.);
		pigment=mix(vec3(.017,.041,.066),pigment*pearl,core);
		glow=pearl*(.056+.099*tip+.09*rim+crack*.121+plume.y*.67)*core;
		polished=.84;
	} else if(UV2.x<2.5){
		pigment=fleet.rgb*(.43+.64*grain);
		glow=fleet.rgb*(.71+.14*rim+plume.y*.75);
		polished=.56;
	} else if(UV2.x<3.5){
		pigment=pearl*(.61+.45*nick);
		glow=pearl*(.136+.16*rim+.38*plume.y);
		polished=.9;
	} else {
		pigment=mix(vec3(.043,.114,.117),vec3(.72,.49,.21),smoothstep(.27,.79,grain));
		polished=.58;
	}
	NORMAL=n;
	ALBEDO=pigment;
	EMISSION=glow;
	METALLIC=UV2.x>3.5?.71:.074;
	ROUGHNESS=.61-.356*polished+.082*nick;
	SPECULAR=.36+.14*polished;
}
"""

const DRIFT := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://code/spectral_motion.gdshaderinc"
uniform sampler2D salt : repeat_enable, filter_linear_mipmap;
instance uniform vec2 plume = vec2(0.);
void vertex(){
	if(UV2.y<.5)VERTEX=current(VERTEX,TIME);
	float t=UV.x;
	float ripple=sin(9.3*t-3.72*TIME+UV2.x*2.6);
	VERTEX.x+=.052*ripple*t;
	VERTEX.y+=.083*cos(6.6*t-TIME*3.13+UV2.x)*t;
}
void fragment(){
	vec2 p=vec2(UV.x*1.12-.61*TIME,UV.y*.38+UV2.x*.32);
	float whorl=texture(salt,p).g;
	float cut=texture(salt,p*1.69+vec2(TIME*.17,whorl*.16)).b;
	float jet=abs(UV.y-.5+.39*(whorl-.57));
	float feather=1.-smoothstep(.04,.428,jet);
	float flicker=smoothstep(.38,.85,cut*.49+whorl*.51);
	float fade=smoothstep(0.,.11,UV.x)*(1.-smoothstep(.27,1.,UV.x));
	float intensity=mix(.16+.27*plume.x+.13*plume.y,plume.y*.76,UV2.y);
	ALBEDO=mix(vec3(.197,.417,.64),vec3(.77,.96,1.),flicker);
	ALPHA=feather*fade*flicker*intensity;
}
"""

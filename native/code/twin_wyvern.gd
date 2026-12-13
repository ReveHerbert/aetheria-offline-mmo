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
const SKIN_NAMES := ["Stormglass", "Sunken Crown", "Night Orchid"]
const HUES := [Color("65e9ff"),Color("45ffdc"),Color("ff94bf")]
const GILT := Color("e6ad58")
const JADE := Color("167b75")
const PLUM := Color("321e51")
const ORCHID := Color("c29be9")
const ROSE := Color("ff9ba7")
enum { HORN, ICE, BOND, MILK, TARNISH, GOLD, GLAZE, VELVET, PETAL }

class Drake extends Node3D:
	var skin_id := -1
	var team := 0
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
static var _scales:Shader
static var _sails:Shader
static var _breeze:Shader
static var _wardrobe := {}
static var _parts := {}
var _serial := 0

func make(team:int,skin_id:=0) -> Node3D:
	var drake := Drake.new()
	drake.team = clampi(team,0,1)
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
	if _parts.is_empty():
		_make_ice()
	for path in Talons.LEGS:
		var foot := drake.frame.get_node(path) as MeshInstance3D
		var pivot := foot.get_parent() as Node3D
		if pivot.position.z>0.:
			drake.fore.append(pivot)
		else:
			drake.hind.append(pivot)
	var crown := _attach(drake.frame,"IceCrown")
	drake.rime.append(crown)
	drake.breath = _attach(drake.jaw,"RimeBreath")
	for i in 2:
		var socket := drake.frame.get_node("Joint7" if i==0 else "Joint14") as Node3D
		drake.pivots.append(socket)
		for title in ["Rachis","Spindrift"]:
			var wing := _attach(socket,title+str(i))
			drake.rime.append(wing)
	dress(drake,skin_id)
	_serial += 1
	drake.beat = fposmod(_serial*2.37,TAU)
	drake.lift = fposmod(_serial*1.03,TAU)
	pose(drake,false,false,0.)
	return drake

func _attach(parent:Node3D,id:String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = id
	part.extra_cull_margin = .29
	if _parts.has(id):
		part.mesh = _parts[id]
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

# Swap the three joint meshes and their surface overrides in place. The
# preview and the player never change one another's livery or wing phase.
func dress(body:Node3D,skin_id:int) -> void:
	var drake := body as Drake
	if not drake:return
	var id := clampi(skin_id,0,SKIN_NAMES.size()-1)
	if drake.skin_id == id:return
	if not _wardrobe.has(id):_tailor(id)
	var kit:Dictionary = _wardrobe[id]
	for path in Wyrm.SOCKETS:
		var shell := drake.frame.get_node(path) as MeshInstance3D
		shell.set_surface_override_material(0,kit.hide)
		shell.set_surface_override_material(1,kit.sail)
	for path in Talons.LEGS:
		var foot := drake.frame.get_node(path) as MeshInstance3D
		foot.material_override = kit.hide
	drake.breath.material_override = kit.wind
	for part in drake.rime:
		var key := String(part.name)
		if kit.has(key):
			part.mesh = kit[key]
			part.material_override = kit.armor[drake.team]
			part.set_instance_shader_parameter("limb",2. if key=="IceCrown" else -1.)
		else:
			part.material_override = kit.wind
			part.set_instance_shader_parameter("limb",-1.)
	drake.skin_id = id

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
	_enamel = Shader.new()
	_enamel.code = PRISM
	_breeze = Shader.new()
	_breeze.code = DRIFT
	# Preserve the original eyelids, scute texture, damage and caudal flex.
	# Both source shaders finish with fragment(); layer dye inside that pass.
	_scales = _overglaze(Wyrm.pearl.shader, SCALE_DYE)
	_sails = _overglaze(Wyrm.silk.shader, SAIL_DYE)
	_parts["RimeBreath"] = _stream(0.)
	for i in 2:
		var side := -1. if i==0 else 1.
		_parts["Spindrift"+str(i)] = _stream(side)

func _overglaze(original:Shader,layer:String) -> Shader:
	var shader := Shader.new()
	var src := original.code
	var end := src.rfind("}")
	shader.code = src.left(end).replace("void fragment()", "uniform int heraldry = 0;\n"+FINISH+"\nvoid fragment()") + layer + "\n}"
	return shader

# Preserve fine cracks as the wings deform. Derive a tangent frame from each
# surface chart, independent of how the original mesh stored its tangents.
const FINISH:="""
uniform sampler2D hide_scan : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D hide_bump : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D hide_rough : repeat_enable, filter_linear_mipmap_anisotropic;
vec3 micro_normal(vec3 v,vec3 n,vec2 st,vec2 xy) {
	vec3 a=cross(dFdy(v),n);
	vec3 b=cross(n,dFdx(v));
	vec3 t=a*dFdx(st).x+b*dFdy(st).x;
	vec3 d=a*dFdx(st).y+b*dFdy(st).y;
	return normalize(n+(xy.x*t+xy.y*d)*inversesqrt(max(1.e-10,max(dot(t,t),dot(d,d)))));
}
"""

func _tailor(id:int) -> void:
	var hide := ShaderMaterial.new()
	hide.shader = _scales
	for key in ["fleck","miniature","grain","skull_shift","unfold"]:
		hide.set_shader_parameter(key,Wyrm.pearl.get_shader_parameter(key))
	hide.set_shader_parameter("heraldry",id)
	var sail := ShaderMaterial.new()
	sail.shader = _sails
	sail.set_shader_parameter("moon_silk",true)
	sail.set_shader_parameter("tissue",Wyrm.silk.get_shader_parameter("tissue"))
	sail.set_shader_parameter("heraldry",id)
	for surface in [hide,sail]:
		surface.set_shader_parameter("hide_scan",preload("res://art/scales.webp"))
		surface.set_shader_parameter("hide_bump",preload("res://art/scales_normal.png"))
		surface.set_shader_parameter("hide_rough",preload("res://art/slate.webp"))
	var wind := ShaderMaterial.new()
	wind.shader = _breeze
	wind.set_shader_parameter("salt",SLATE)
	wind.set_shader_parameter("mist_dye",HUES[id])
	var armor:Array[ShaderMaterial] = []
	for side in 2:
		var metal := ShaderMaterial.new()
		metal.shader = _enamel
		metal.set_shader_parameter("fleet",HUES[id].lerp(MARK[side],.06 if side==0 else .58))
		metal.set_shader_parameter("salt",SLATE)
		metal.set_shader_parameter("veins",VEIN)
		metal.set_shader_parameter("heraldry",id)
		metal.set_shader_parameter("forge_map",preload("res://art/etching.webp"))
		metal.set_shader_parameter("forge_n",preload("res://art/tidal_frieze_normal.png"))
		metal.set_shader_parameter("forge_r",preload("res://art/slate.webp"))
		armor.append(metal)
	_wardrobe[id] = {"hide":hide,"sail":sail,"wind":wind,"armor":armor,
		"IceCrown":_crest(id),"Rachis0":_span(-1.,id),"Rachis1":_span(1.,id)}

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

# A raised metal or nacre rib on a curving, three-dimensional lamella.
func _leaf(m:Sculpt,a:Vector3,b:Vector3,c:Vector3,w:float,tone:Color,kind:int,trim:int) -> void:
	var up := Vector3(0.,.82,.572)
	m.blade(a,b,c,w,tone,kind,up)
	var points := []
	var radii := []
	for i in 6:
		var t := i*.2
		points.append(a.lerp(b,t).lerp(b.lerp(c,t),t)+up*w*(.044+.117*sin(PI*t)))
		radii.append(w*(.107-.089*t))
	m.tube(points,radii,ROSE if trim==PETAL else SHELL,trim,6)

func _regalia(m:Sculpt,id:int) -> void:
	for side:float in [-1.,1.]:
		var out := X*side
		var brow := out*.169+U*1.959+Z*1.315
		var cheek := out*.231+U*1.846+Z*1.239
		var temple := out*.41+U*2.166+Z*.988
		if id == 1:
			# Seven gilded tines surround a central emerald. The scallops
			# sit behind the orbital sockets, leaving the eyes unmasked.
			m.tube([brow,temple,temple+out*.197+U*.086-Z*.31],[.126,.165,.054],JADE,GLAZE)
			m.tube([brow+Z*.105,temple+Z*.146,temple+out*.22+U*.126-Z*.31],[.051,.045,.009],GILT,GOLD)
			for j in 3:
				var a := brow.lerp(temple,j*.46)
				var b := a+out*(.08+.108*j)+U*.374-Z*.075
				var tip := b+out*(.022+.05*j)+U*(.417-.112*j)-Z*(.119+.212*j)
				_leaf(m,a,b,tip,.216-.023*j,GILT,GOLD,GLAZE)
				m.gem(a.lerp(b,.55)+Z*.036,b+Z*.062,.078,JADE,BOND)
			for j in 3:
				var a := cheek-U*.11*j
				_leaf(m,a,a+out*.34+U*.092-Z*.192,a+out*.43-U*.091-Z*.748,.21-.018*j,JADE,GLAZE,GOLD)
		else:
			# An orchid of recurved blades opens around the ears, with a
			# pair of almost black horns arching well behind the shoulder.
			m.tube([brow,temple,temple+out*.68+U*.332-Z*.548,temple+out*.478+U*.528-Z*1.08],
				[.148,.182,.098,.006],PLUM,VELVET)
			m.tube([brow+Z*.126,temple+U*.143,temple+out*.694+U*.39-Z*.56,temple+out*.48+U*.528-Z*1.08],
				[.033,.043,.027,.003],ORCHID,PETAL,7)
			for j in 5:
				var a := cheek+U*(.071*j)
				var b := a+out*(.467+.069*j)+U*(.149*j-.264)-Z*.164
				var tip := a+out*(.618+.062*j)+U*(.201*j-.369)-Z*(.592+.08*j)
				_leaf(m,a,b,tip,.153+.031*sin(float(j)),ORCHID if j%2==0 else PLUM,PETAL if j%2==0 else VELVET,BOND)
			m.gem(brow+U*.053,temple+Z*.057,.091,ROSE,BOND)
		for j in 7:
			var t := j/6.
			var a := Vector3(side*.035,1.552-.39*t,.647-1.6*t)
			var b := a+out*(.419-.108*t)+U*.188-Z*.157
			var c := a+out*(.61-.128*t)-U*.316-Z*.514
			if id == 1:
				_leaf(m,a,b,c,.254-.052*t,JADE,GLAZE,GOLD)
				m.tube([a,a.lerp(b,.76)+U*.018,c],[.054,.043,.007],GILT,GOLD,7)
			else:
				_leaf(m,a,b+U*.064,c+U*.464-Z*.352,.194-.068*t,ORCHID if j%2==0 else PLUM,PETAL if j%2==0 else VELVET,BOND)
	var keel:=Vector3(0.,1.977,1.406)
	if id == 1:
		_leaf(m,keel,keel+U*.573+Z*.072,keel+U*.968-Z*.312,.241,GILT,GOLD,GLAZE)
		m.gem(keel+Z*.11,keel+U*.451+Z*.123,.117,JADE,BOND)
		var boss:=Vector3(0.,1.642,.317)
		m.ball(boss,Vector3(.302,.112,.336),GILT,GOLD)
		m.ring(boss+U*.083,U,.244,.034,GILT,GOLD)
		m.gem(boss+U*.072,boss+U*.386,.177,JADE,BOND)
	else:
		_leaf(m,keel,keel+U*.58-Z*.25,keel+U*.718-Z*.94,.184,ROSE,PETAL,BOND)
		m.gem(keel+Z*.042,keel+U*.318+Z*.006,.096,ROSE,BOND)

func _crest(id:int) -> ArrayMesh:
	var m := Sculpt.new()
	if id != 0:
		_regalia(m,id)
		return m.finish().body[0]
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
		_leaf(m,poll,poll+out*.454+U*.516-Z*.18,poll+out*.689+U*.33-Z*.985,.158,SHELL,MILK,BOND)
		for j in 4:
			var a:=Vector3(side*.074,1.578-.095*j,.444-.351*j)
			_leaf(m,a,a+out*.368+U*.117-Z*.177,a+out*.61-U*.079-Z*.541,.182,DEEP,HORN,MILK)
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

func _mantle(m:Sculpt,side:float,id:int) -> void:
	var out := X*side
	var top := _spar(side,0.)
	var elbow := Vector3(.66*side,.46,-.69)
	m.tube([elbow,elbow+U*.511+out*.061+Z*.26,top],[.108,.136,.132],JADE if id==1 else PLUM,GLAZE if id==1 else VELVET)
	for i in 7:
		var a := _spar(side,i/7.)
		var b := _spar(side,(i+.56)/7.)
		var c := _spar(side,(i+1.)/7.)
		if id==1:
			# Stepped pauldrons with a countersunk enamel well.
			var width := .194-.017*i
			m.tube([a,b,c],[width*.78,width,width*.67],GILT,GOLD,10)
			m.tube([a+U*width*.71,b+U*width*.79,c+U*width*.57],[width*.25,width*.50,width*.207],JADE,GLAZE,8)
			m.gem(b+U*width,b+U*(width+.071),width*.306,JADE,BOND)
			if i%2==0:
				_leaf(m,a,b+U*.437+Z*.127,c+U*.427+out*.239+Z*.189,.194,GILT,GOLD,GLAZE)
		else:
			m.tube([a,b,c],[.108-.009*i,.114-.009*i,.097-.009*i],PLUM,VELVET,8)
			_leaf(m,a,b+out*.039+U*.393,c+out*.283+U*.298+Z*.189,.183,ORCHID,PETAL,BOND)
	var tip := _spar(side,1.)
	if id==1:
		var axis := Vector3(0.,.76,.65).normalized()
		m.ring(top+U*.137,axis,.327,.055,GILT,GOLD)
		m.ring(top+U*.137,axis,.228,.025,GILT,GOLD)
		m.gem(top-U*.052,top+U*.382,.16,JADE,BOND)
		_leaf(m,tip-out*.18,tip+out*.621+U*.44,tip+out*.464+U*.148-Z*.519,.218,GILT,GOLD,GLAZE)
	else:
		# Swept, layered sickles fixed at the actual distal finger tips.
		for i in 4:
			var anchor:Vector3=[tip,Vector3(2.76*side,.83,-2.14),Vector3(2.17*side,.414,-2.61),Vector3(1.54*side,.08,-2.62)][i]
			var curl := anchor+out*(1.053-.15*i)+U*(.383+.101*i)-Z*.277
			var hook := anchor+out*(.351-.19*i)+U*(.142+.117*i)-Z*(1.338-.143*i)
			_leaf(m,anchor,curl,hook,.304-.038*i,PLUM,VELVET,BOND)
			_leaf(m,anchor,curl+U*.036-Z*.172,hook-out*.19+Z*.209,.159-.018*i,ORCHID,PETAL,VELVET)
			m.gem(anchor,anchor+U*.184,.082,ROSE,BOND)

func _span(side:float,id:int) -> ArrayMesh:
	var m := Sculpt.new()
	if id != 0:
		_mantle(m,side,id)
		return m.finish().body[0]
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
	for i in 4:
		var stem := _spar(side,.39+.173*i)
		var end := stem+out*(.581+.076*i)+U*(.496-.044*i)+Z*(.633-.279*i)
		_shard(m,stem,stem.lerp(end,.54)+U*.083,end,.147-.014*i,FROST,.311*i)
		m.tube([stem,stem.lerp(end,.57)+U*.107,end],[.038,.019,.004],SHELL,BOND,6)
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

const SCALE_DYE := """
	// Glaze the raised scutes while retaining the painted eye and wet lip.
	if (UV2.x<7.5 || UV2.x>18.5) {
		float lum=dot(dye,vec3(.23,.66,.11));
		float picked=smoothstep(.047,.23,lum+.056*relief);
		vec3 dye_low=vec3(.009,.028,.088);
		vec3 dye_high=vec3(.206,.527,.68);
		vec3 glimmer=vec3(.108,.79,1.);
		if(heraldry==1){
			dye_low=vec3(.008,.066,.059);
			dye_high=vec3(.113,.452,.346);
			glimmer=vec3(.32,.93,.73);
			if(UV2.x>.5 && UV2.x<2.5){
				dye_low=vec3(.157,.064,.012);
				dye_high=vec3(.935,.603,.177);
				METALLIC=.49;
			}
		}else if(heraldry==2){
			dye_low=vec3(.044,.014,.078);
			dye_high=vec3(.505,.209,.649);
			glimmer=vec3(1.,.317,.535);
		}
		vec3 lacquer=mix(dye_low,dye_high,picked)*(.61+.51*pore+.35*lum);
		vec3 coat=mix(dye,lacquer,.82);
		vec2 chart_scale=(rest.zy+vec2(.73,.38)*rest.x)*.58;
		float pebble=texture(hide_scan,chart_scale).r;
		coat*=clamp(.82+pebble*1.72,.72,1.23);
		NORMAL=micro_normal(VERTEX,NORMAL,chart_scale,(texture(hide_bump,chart_scale).rg-.5)*.57);
		ROUGHNESS=mix(ROUGHNESS,texture(hide_rough,chart_scale).r,.29);
		ALBEDO=OUTPUT_IS_SRGB?pow(max(coat,vec3(.0)),vec3(.4545)):coat;
		EMISSION=EMISSION*.57+glimmer*(.036*picked+.062*lit*ghost+.081*tail*pore);
	}
"""

const SAIL_DYE := """
	if(UV.x<1.5){
		float wavelet=reach+.076*cos(UV.x*TAU)+.037*veins;
		float hemline=strand(wavelet-.738,.023,fwidth(wavelet));
		float barbs=abs(sin(UV.x*PI*3.+.84*reach));
		float dust=smoothstep(.29,.83,veins+.157*barbs);
		vec3 low=vec3(.006,.019,.078);
		vec3 high_color=vec3(.026,.317,.602);
		vec3 edge_color=vec3(.22,.836,1.);
		float tracer=.44*hemline+.36*ray+.49*lace;
		if(heraldry==1){
			low=vec3(.004,.058,.063);
			high_color=vec3(.019,.386,.267);
			edge_color=vec3(1.,.579,.144);
			float crown_line=wavelet-.48-.126*barbs;
			tracer+=.94*strand(crown_line,.026,fwidth(crown_line));
			tracer+=.61*strand(crown_line+.072,.012,fwidth(crown_line));
		}else if(heraldry==2){
			low=vec3(.034,.009,.084);
			high_color=vec3(.446,.11,.603);
			edge_color=vec3(1.,.279,.495);
			float ocellus=length(vec2((UV.x-.5)*1.51,(reach-.62)*2.1));
			tracer+=.63*strand(ocellus-.33,.054,fwidth(ocellus));
			tracer+=.91*(1.-smoothstep(.085,.18,ocellus));
		}
		float fade_in=smoothstep(.04,.96,wavelet);
		vec3 glaze=mix(low,high_color,fade_in)*(.55+.38*dust+.116*angle);
		glaze=mix(glaze,edge_color,clamp(tracer*.8,0.,.78));
		vec2 sail_uv=vec2(abs(rest_point.x),rest_point.z)*.43;
		float hide_luma=texture(hide_scan,sail_uv).r;
		glaze*=clamp(.78+1.93*hide_luma,.71,1.26);
		NORMAL=micro_normal(VERTEX,NORMAL,sail_uv,(texture(hide_bump,sail_uv).rg-.5)*.68);
		ROUGHNESS=mix(ROUGHNESS,texture(hide_rough,sail_uv).r,.41);
		ALBEDO=OUTPUT_IS_SRGB?pow(glaze,vec3(.4545)):glaze;
		EMISSION=glaze*(.14+.09*salt)+edge_color*(.085*rim+.137*tracer);
		BACKLIGHT=glaze*.55;
		ALPHA=min(.98,ALPHA*(1.26+.1*tracer));
	}
"""

const PRISM := """
shader_type spatial;
render_mode cull_disabled;
#include "res://code/spectral_motion.gdshaderinc"
uniform vec4 fleet : source_color;
uniform int heraldry = 0;
uniform sampler2D salt : repeat_enable, filter_linear_mipmap;
uniform sampler2D veins : repeat_enable, filter_linear_mipmap;
uniform sampler2D forge_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D forge_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D forge_r : repeat_enable, filter_linear_mipmap_anisotropic;
instance uniform vec2 plume = vec2(0.);
varying vec3 bind_point;
void vertex(){
	bind_point=VERTEX;
	VERTEX=current(VERTEX,TIME);
}
void fragment(){
	vec3 n=dot(NORMAL,VIEW)<0.?-NORMAL:NORMAL;
	float rim=1.-clamp(abs(dot(n,VIEW)),0.,1.);
	vec2 p=bind_point.zy+vec2(.371,.632)*bind_point.x;
	float grain=texture(salt,p*2.17).r;
	float nick=texture(veins,p*vec2(.87,2.74)).g;
	float stria=sin(39.*p.y+31.*p.x+4.*grain+3.1*nick);
	float shell=.52+.48*cos(rim*6.+4.*p.y+.79*grain);
	float crack=smoothstep(.69,.85,.61*nick+.42*grain+.21*stria);
	vec3 pearl=mix(vec3(.153,.56,.857),vec3(.686,.96,1.),shell);
	float shine=pow(max(0.,cos(4.7*bind_point.z+3.1*bind_point.y+TIME*.95+.29*nick)),24.);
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
		glow=pearl*(.083+.175*tip+.105*rim+crack*.151+plume.y*.67+.23*shine)*core;
		polished=.84;
	} else if(UV2.x<2.5){
		pigment=fleet.rgb*(.43+.64*grain);
		glow=fleet.rgb*(.71+.14*rim+plume.y*.75);
		polished=.56;
	} else if(UV2.x<3.5){
		pigment=pearl*(.61+.45*nick);
		glow=pearl*(.136+.16*rim+.38*plume.y);
		polished=.9;
	} else if(UV2.x<4.5){
		pigment=mix(vec3(.043,.114,.117),vec3(.72,.49,.21),smoothstep(.27,.79,grain));
		polished=.58;
	} else if(UV2.x<5.5){
		float patina=smoothstep(.41,.78,.62*grain+.55*nick+.084*stria);
		pigment=mix(vec3(.226,.082,.009),vec3(.97,.672,.202),patina);
		pigment=mix(pigment,vec3(.034,.169,.131),.45*crack);
		glow=vec3(.99,.52,.094)*(.077+.23*shine+.101*rim)*(.53+.47*patina);
		polished=.69;
	} else if(UV2.x<6.5){
		pigment=mix(vec3(.004,.051,.056),vec3(.025,.426,.34),shell*grain+.17);
		glow=fleet.rgb*(.034+.093*rim+.082*crack);
		polished=.94;
	} else if(UV2.x<7.5){
		pigment=mix(vec3(.011,.005,.028),vec3(.18,.044,.284),.51*shell+.17*grain+.21*rim);
		glow=vec3(.65,.183,.638)*(.11*rim+.024*shine);
		polished=.75;
	} else {
		pigment=mix(vec3(.216,.041,.331),vec3(.801,.493,.933),.47*UV.y+.38*shell+.195*nick);
		glow=mix(vec3(.34,.153,.538),fleet.rgb,UV.y)*(.105+.15*rim+.14*shine);
		polished=.52;
	}
	vec2 plate_uv=p*.54;
	float metal_cut=smoothstep(3.4,4.,UV2.x);
	vec2 scratch=texture(forge_n,plate_uv).rg-.5;
	vec3 tangent=cross(n,abs(n.y)>.9?vec3(1.,0.,0.):vec3(0.,1.,0.));
	NORMAL=normalize(n+(tangent*scratch.x+cross(n,tangent)*scratch.y)*(.24+.54*metal_cut));
	ALBEDO=pigment*mix(1.,.72+min(.58,texture(forge_map,plate_uv).r*1.35),.44+.5*metal_cut);
	EMISSION=glow;
	METALLIC=(UV2.x>3.5 && UV2.x<5.5)?.62:.074;
	ROUGHNESS=mix(.61-.356*polished+.082*nick,texture(forge_r,plate_uv).r,.12+.35*metal_cut);
	SPECULAR=.36+.14*polished;
}
"""

const DRIFT := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://code/spectral_motion.gdshaderinc"
uniform sampler2D salt : repeat_enable, filter_linear_mipmap;
uniform vec4 mist_dye : source_color;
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
	ALBEDO=mix(mist_dye.rgb*.52,mix(mist_dye.rgb,vec3(1.),.54),flicker);
	ALPHA=feather*fade*flicker*intensity;
}
"""

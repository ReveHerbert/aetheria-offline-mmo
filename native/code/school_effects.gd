extends RefCounted

const HUES := [Color("#65d794"),Color("#98e3ff"),Color("#849bff"),Color("#a292ff"),
		Color("#31d8cb"),Color("#4385ff"),Color("#97f4b4")]
const UP := Vector3.UP
const AXIS := Vector3.RIGHT
const FACE := Vector3(0.,.61,-.79)
static var _finishes := {}

# Group ownership and all lifetimes stay in Magic. Reading the same
# countdown prevents menu pauses from advancing the visual independently.
class Signature extends MeshInstance3D:
	var record: Dictionary
	func _process(_delta: float) -> void:
		set_instance_shader_parameter("age",clampf(1.-record.left/record.max,0.,1.))

var _mesh:=SurfaceTool.new()
var _index:=0
var _seed:=RandomNumberGenerator.new()
var _a:=Vector3.ZERO
var _b:=Vector3.ZERO
var _ground:=Vector3.ZERO
var _forward:=Vector3.RIGHT
var _side:=Vector3.BACK
var _scale:=1.
var _spread:=1.
var _extra:=0
var _reach:=0.

static func cast(game,school:int,slot:int,origin:Vector3,target:Vector3,hero:=true,primary:=true) -> void:
	if school<0 or school>=HUES.size() or slot<1 or slot>5:return
	if not origin.is_finite() or not target.is_finite():return
	if hero and primary:preload("res://code/tidecall.gd").school(game,school,slot,origin,target)
	if school==6 and slot==4 and hero:
		preload("res://code/healer_aegis.gd").cast(game,game.profile.healing_path)
	if school==6 and hero and game.profile.healing_path in range(1,6):
		preload("res://code/healing_light.gd").cast(game,game.profile.healing_path,slot,origin,target)
		return
	if not _finishes.has(school):
		var ink:=ShaderMaterial.new()
		ink.shader=preload("res://code/school_trace.gdshader")
		ink.set_shader_parameter("school",school)
		ink.set_shader_parameter("tint",HUES[school])
		_finishes[school]=ink
	var life:float=[.34,.57,.66,.47,.81][slot-1]
	if school==2:life*=.81
	var group:Node3D=game.magic.group(life)
	var effect:=Signature.new()
	effect.name="SchoolSignature"
	effect.record=game.magic.flashes.back()
	effect.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effect.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	effect.extra_cull_margin=1.5
	var maker:=new()
	effect.mesh=maker._draw(school,slot,origin,target,hero)
	effect.material_override=_finishes[school]
	var brilliance:=.58 if game.profile.get("soothing",true) else 1.
	effect.set_instance_shader_parameter("brilliance",brilliance if hero else .0)
	effect.position=origin
	group.add_child(effect)
	# Keep secondary casters legible without stacking another spray. Delay
	# the contact by the travel fraction of this school's leading filament.
	if hero:
		var arrival: float = [.32,.25,.122,.32,.35,.27,.27][school]
		var height: float = [.81,.43,.83,.88,.46,.58,.67][school]
		var power: float = [1.01,1.22,1.39,1.13,1.46][slot-1]
		var family := 6 if slot == 4 and school in [1,4] else school
		game.magic.contacts.strike(game.magic,target+UP*height,target-origin,family,power,life*arrival)

func _draw(school:int,slot:int,origin:Vector3,target:Vector3,hero:=true) -> ArrayMesh:
	_seed.seed=hash([origin.snappedf(.01),target.snappedf(.01),school,slot])
	_ground=target-origin
	_reach=Vector2(_ground.x,_ground.z).length()
	if _reach>.02:_forward=Vector3(_ground.x,0.,_ground.z).normalized()
	_side=_forward.cross(UP)
	_scale=[.59,1.,1.21,.88,1.44][slot-1]
	_spread=[.58,1.06,1.34,.89,1.69][slot-1]
	_extra=[0,2,3,1,5][slot-1]
	if hero:
		_scale *= 1.22
		_spread *= 1.17
	else:
		_extra = mini(1,_extra)
	_a=UP*1.41
	_b=_ground+UP*.88
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	match school:
		0:_thorn()
		1:_rime()
		2:_thunder()
		3:_stars()
		4:_swell()
		5:_flame()
		6:_mend()
	if slot==4 and school in [1,4,6]:_ward()
	if school==2 and slot==3:_skyfall()
	if school==5 and slot==5:_sun()
	return _mesh.commit()

func _bearing(angle:float) -> Vector3:
	return _forward*cos(angle)+_side*sin(angle)

# A protective spell closes above the recipient. Leave the floor free
# of circles so the ward cannot be mistaken for an enemy telegraph.
func _ward() -> void:
	for i in 6:
		var bow:=PackedVector3Array()
		for j in 17:
			var t:=j/16.
			var a:=i*TAU/6.+.57*t*t
			var reach:=.88*sqrt(maxf(0.,1.-t*t))+.17*sin(PI*t)
			bow.append(_ground+_bearing(a)*reach+UP*(.34+1.91*t))
		_stroke(bow,.041,.07,.29,.71,.025,.62)
	_star(_ground+UP*2.25,.25,.37)

func _skyfall() -> void:
	var leader:=PackedVector3Array()
	for i in 17:
		var t:=i/16.
		var joint:=_ground+UP*(.16+4.66*(1.-t))
		joint+=_bearing(i*2.44)*sin(t*PI)*_seed.randf_range(.073,.34)
		leader.append(joint)
		if i in [3,9]:
			var arm:=_bearing(i*1.52)
			_stroke(PackedVector3Array([joint,joint+arm*.44-UP*.15,joint+arm*.51-UP*.58,
				joint+arm*.81-UP*.76]),.075,.046*t,.16,.68)
	_stroke(leader,.145,.045,.112,.95,.0,.76)

func _sun() -> void:
	var eye:=_ground+UP*2.32
	for i in 13:
		var a:=i*TAU/13.
		var spoke:=AXIS*cos(a)+FACE*sin(a)
		var skew:=FACE*cos(a)-AXIS*sin(a)
		var r:=.81 if i%2==0 else .60
		_stroke(PackedVector3Array([eye,eye+spoke*.23,eye+spoke*.47+skew*.11,
			eye+spoke*r+skew*.26]),.083,.22,.21,.56,.14,.53)
	_star(eye,.41,.29)

# Each visible filament is a strip in the same indexed mesh, with a
# narrow core and a softer falloff. The shader expands its width in view.
func _stroke(path:PackedVector3Array, width:float, delay:float, travel:float,
		power:=.72, drift:=.0, duration:=.47) -> void:
	var count:=path.size()
	for i in count:
		var t:=float(i)/(count-1)
		var heading:=path[maxi(i-1,0)].direction_to(path[mini(i+1,count-1)])
		if heading.is_zero_approx():heading=UP
		var envelope:=.24+.76*sqrt(maxf(0.,sin(t*PI)))
		_mesh.set_color(Color(power,duration,drift))
		_mesh.set_normal(heading)
		_mesh.set_uv2(Vector2(width*envelope*_scale,0.))
		for edge:float in [-1.,1.]:
			_mesh.set_uv(Vector2(delay+travel*t,edge))
			_mesh.add_vertex(path[i])
		if i>0:
			for offset in [-2,-1,0,0,-1,1]:_mesh.add_index(_index+offset)
		_index+=2

func _lance(start:Vector3,tip:Vector3,width:Vector3,deep:Vector3,delay:float,
		power:=.7,drift:=.0) -> void:
	var waist:=start.lerp(tip,.42)
	var foot:=PackedVector3Array([waist+width,waist+deep,waist-width,waist-deep])
	_mesh.set_color(Color(power,.55,drift))
	_mesh.set_normal(UP)
	for i in 4:
		_mesh.set_uv2(Vector2([.91,.54,.15,.37][i],1.))
		_mesh.set_uv(Vector2(delay,0.))
		_mesh.add_vertex(start)
		_mesh.set_uv(Vector2(delay+.047,.45))
		_mesh.add_vertex(foot[i])
		_mesh.set_uv(Vector2(delay+.12,1.))
		_mesh.add_vertex(tip)
		_mesh.set_uv(Vector2(delay+.047,.45))
		_mesh.add_vertex(foot[(i+1)%4])
		for j in [0,1,2,0,2,3]:_mesh.add_index(_index+j)
		_index+=4

func _thorn() -> void:
	var vine:=PackedVector3Array()
	for i in 24:
		var t:=i/23.
		var arc:=sin(t*PI)*_scale
		var knot:=_a.lerp(_b,t)+(UP*(.44+.11*cos(t*16.))+_side*.15*sin(t*16.))*arc
		vine.append(knot)
		if i%3==2 and i<22:
			var side:=1. if i%2==0 else -1.
			var rise:=_side*(.21*side)+UP*.16-_forward*.18
			_lance(knot,knot+rise*arc,_forward*.055*arc,UP*.042*arc,t*.28,.73)
	_stroke(vine,.076,.0,.32,.71,.04)
	for i in 3+_extra:
		var axis:=_bearing(i*2.39)
		var root:=_ground+axis*.77*_spread+UP*.075
		var path:=PackedVector3Array()
		for j in 9:
			var u:=j/8.
			path.append(root-axis*.50*u*_spread + axis.cross(UP)*sin(u*5.)*.17*_scale
					+UP*(u*u*.96+.14*sin(u*PI))*_scale)
		_stroke(path,.079,.26,.27,.68)
		_lance(path[5],path[8]+axis*.18,axis.cross(UP)*.094*_scale,axis*.058,.39)

func _rime() -> void:
	for i in 3+_extra:
		var angle:=TAU*i/(3.+_extra)
		var radial:=_bearing(angle)
		var base:=_ground+radial*.37*_spread+UP*.073
		var tip:=base+(radial*.36+UP*_seed.randf_range(.62,1.57))*_scale
		var delay:=.21+.047*(i%3)
		_lance(base,tip,radial.cross(UP)*.119*_scale,radial*.091*_scale,delay,.66)
		_stroke(PackedVector3Array([base,base.lerp(tip,.71),tip+UP*.23*_scale]),.051,delay,.14,.53)
		if i<3 and _reach>.4:
			var leg:=_a.lerp(_b,.61)+(UP*.33+radial*.38)*_scale
			_stroke(PackedVector3Array([_a,leg,tip.lerp(base,.56)]),.051,.045*i,.22,.59,.0,.27)

func _thunder() -> void:
	var step_count:=clampi(ceili(_reach*2.2),7,27)
	var discharge:=PackedVector3Array()
	for i in step_count+1:
		var t:=float(i)/step_count
		var point:=_a.lerp(_b,t)+(_side*_seed.randf_range(-.29,.29)+UP*_seed.randf_range(-.16,.41))*sin(t*PI)*_scale
		discharge.append(point)
		if i%5==2:
			var axis:=_bearing(i*1.38)
			var elbow:=point+(axis*.31+UP*.19)*_scale
			_stroke(PackedVector3Array([point,elbow,elbow+_forward*.26,elbow+axis*.47]),.075,t*.12,.063,.76)
	_stroke(discharge,.133,.0,.122,.94,.0,.66)
	for i in 3+_extra:
		var ray:=_bearing(i*2.4)*_spread
		var foot:=_ground+ray*.64+UP*.085
		_stroke(PackedVector3Array([_b,_b+ray*.24-UP*.17,foot-ray*.38+UP*.19,foot,foot+ray*.37]),.084,.126,.118,.79,.0,.57)

func _star(at:Vector3, radius:float, delay:float) -> void:
	for axis:Vector3 in [AXIS,FACE*1.31]:
		_stroke(PackedVector3Array([at-axis*radius,at,at+axis*radius]),.074,delay,.039,.84,.12,.43)

func _stars() -> void:
	var course:=PackedVector3Array()
	for i in 16:
		var t:=i/15.
		var mark:=_a.lerp(_b,t)+UP*sin(t*PI)*.57*_scale
		course.append(mark)
		if i%4==2:_star(mark,.15*_scale,t*.31)
	_stroke(course,.039,.0,.32,.64,.0,.27)
	_star(_b,.57*_scale,.31)
	for ring in (2 if _extra>0 else 1):
		var arc:=PackedVector3Array()
		for i in 31:
			var a:=i/30.*TAU+.67*ring
			var axis:Vector3=AXIS.rotated(Vector3.BACK,.36-1.10*ring)
			var pos:=_b+(axis*cos(a)*.95+Vector3.BACK*sin(a)*.56+UP*sin(a)*.24)*_spread
			arc.append(pos)
			if i in [3,15,23]:_star(pos,.15*_scale,.29+i*.009)
		_stroke(arc,.037,.24,.31,.7)

func _swell() -> void:
	for lane in 3:
		var strand:=PackedVector3Array()
		for i in 25:
			var t:=i/24.
			var bend:=sin(t*PI)*_spread
			var a:=t*7.7+.64*lane
			var p:=_a.lerp(_b,t)+_side*sin(a)*.55*bend+UP*(.33*cos(a)-.11)*bend
			strand.append(p)
		_stroke(strand,.184 if lane==1 else .081,.045*lane,.35,.54,.06,.37)
	for arm:float in [-1.,1.]:
		var surf:=PackedVector3Array()
		var foam:=PackedVector3Array()
		for i in 22:
			var t:=i/21.
			var a:=arm*(PI-.11-2.94*t)
			var radial:=_bearing(a)
			var lift:=.36+.65*sin(PI*t)+.18*arm
			var crest:=_ground+radial*(.61+.56*t)*_spread+UP*lift*_scale
			surf.append(crest)
			foam.append(crest+UP*.12*_scale)
			if i%4==0:
				_lance(crest+UP*.13,crest+(radial*.14+UP*.41)*_scale,_side*.043,UP*.042,.28+t*.29,.61,.27)
		_stroke(surf,.237,.27,.29,.62,.094,.36)
		_stroke(foam,.056,.28,.29,.83,.094,.39)

func _flame() -> void:
	for i in 2:
		var wake:=PackedVector3Array()
		for j in 17:
			var u:=j/16.
			var spin:=u*13.+i*PI
			wake.append(_a.lerp(_b,u)+(_side*cos(spin)+UP*sin(spin))*.127*sin(u*PI)*_scale)
		_stroke(wake,.119,.022*i,.27,.76,.17,.27)
	for i in 5+_extra:
		var angle:=i*2.39
		var axis:=_bearing(angle)
		var root:=_ground+axis*_seed.randf_range(.13,.57)*_spread+UP*.085
		var delay:=.19+.047*(i%5)
		var height:=_seed.randf_range(.76,1.66)*_scale
		var tongue:=PackedVector3Array()
		for j in 13:
			var t:=j/12.
			tongue.append(root+UP*height*t+_bearing(angle+t*6.)*.17*_scale*sin(t*PI)+_side*.18*t*t)
		_stroke(tongue,.187,delay,.13,.73,.32,.49)
		if i%2==0:
			_stroke(tongue,.051,delay,.08,.92,.16,.34)
		_stroke(PackedVector3Array([tongue[8]+axis*.06,tongue[9]+axis*.19,tongue[11]+axis*.22]),
				.049,delay+.094,.09,.96,.68,.39)

func _mend() -> void:
	if _reach>.6:
		for side:float in [-1.,1.]:
			var thread:=PackedVector3Array()
			for i in 19:
				var u:=i/18.
				thread.append(_a.lerp(_b,u)+UP*sin(u*PI)*.24+_side*(.14*side*sin(u*TAU)))
			_stroke(thread,.052,.0,.27,.82,.16,.43)
	for i in 3+_extra:
		var branch:=PackedVector3Array()
		var bearing:=i*TAU/(3.+_extra)
		for j in 16:
			var u:=j/15.
			var radial:=_bearing(bearing+u*1.94)
			var bud:=_ground+UP*(.15+1.50*u*_scale)+radial*(.4+.34*sin(u*PI))*_spread
			branch.append(bud)
			if j in [5,11]:
				var side:=radial.cross(UP)
				var rise:Vector3=side*(.30 if j==5 else -.32)+UP*.25
				_lance(bud,bud+rise*_scale,UP*.103*_scale,radial*.074*_scale,.23+.24*u,.8,.24)
		_stroke(branch,.044,.18,.31,.74,.24,.46)
		if i%2==0:_star(branch[15],.11*_scale,.48)

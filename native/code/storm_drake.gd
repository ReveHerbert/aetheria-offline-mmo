extends "res://code/brine_anatomy.gd"

# Wild storm drake. The old Harrow sleeves pass through the two measured
# horn roots. Its four lames still lie against the original throat stations.
const WEATHER:=preload("res://code/storm_drake.gdshader")
const TALONS:=preload("res://code/ivory_talons.gd")
const SLATE:=Color("344561")
const SHALE:=Color("515e74")
const HULL:=Color("263447")
const KEEL:=Color("727e89")
const BONE:=Color("a19c95")
const RIME:=Color("7abff2")
const WINGS:=[^"Joint7/Joint8",^"Joint14/Joint15"]
static var castings:={}
static var patina:ShaderMaterial
static var mandible:ArrayMesh

static var sleeves:ArrayMesh
const POLL:=Vector3(.0,1.804,1.328)
const STRIKE:=Vector3(.0,1.902,2.073)
var skull_frame:=false

# The stifles are carried forward, the elbows back. Both long forearms
# brace against the force of a breath, down to the original sole datum.
class WildFeet extends "res://code/ivory_talons.gd":
	var toes:=false
	var perch:=Vector3.ZERO
	func build(flank:float,fore:bool,material:Material) -> ArrayMesh:
		side=flank
		sculpt.begin(Mesh.PRIMITIVE_TRIANGLES)
		sculpt.set_material(material)
		var base:=[[-.186,.503,.023,.101,.136],[-.045,.484,.031,.227,.268],
			[.121,.415,-.036,.259,.291],[.271,.351,-.127,.224,.252],
			[.398,.275,-.263,.187,.219],[.486,.187,-.422,.155,.191],
			[.55,.087,-.528,.163,.156],[.613,-.007,-.497,.154,.162],
			[.676,-.086,-.388,.16,.173],[.747,-.202,-.243,.141,.161],
			[.797,-.319,-.088,.118,.128],[.844,-.454,.073,.102,.107],
			[.869,-.561,.196,.091,.092],[.884,-.678,.287,.097,.097],
			[.891,-.765,.357,.108,.107],[.894,-.81,.418,.051,.041]] if fore else [
			[-.137,.391,-.377,.108,.133],[-.04,.308,-.387,.266,.28],
			[.053,.218,-.357,.294,.31],[.173,.137,-.294,.282,.289],
			[.277,.026,-.175,.257,.244],[.369,-.102,-.049,.214,.229],
			[.436,-.19,.027,.194,.194],[.501,-.262,-.008,.183,.193],
			[.545,-.328,-.163,.165,.196],[.566,-.359,-.385,.141,.166],
			[.599,-.405,-.594,.124,.129],[.619,-.464,-.756,.106,.112],
			[.62,-.549,-.799,.11,.11],[.592,-.641,-.756,.094,.104],
			[.585,-.74,-.661,.102,.107],[.588,-.804,-.612,.06,.053]]
		sweep(base,Color("3a495c"),Finish.SCALE,26)
		for j in range(2,14):
			var row:Array=base[j]
			var k:float=row[3]
			var p:=Vector3(row[0]+k*.868,row[1],row[2])
			var tip:=p+Vector3(.061,-.099,-.168-.061*cos(j*2.7))
			sweep([ring(p,.05),ring(p.lerp(tip,.28)+Vector3(.035,.0,.0),k*.465),
				ring(p.lerp(tip,.628)+Vector3(.03,.0,.0),k*.307),ring(tip,.002)],
				Color("485e78"),Finish.SCALE,10)
		var spur:=Vector3(.616,.039,-.594) if fore else Vector3(.648,-.489,-.769)
		sweep([ring(spur,.073),ring(spur+Vector3(.04,.04,-.101),.071),
			ring(spur+Vector3(.071,.077,-.19),.044),ring(spur+Vector3(.1,.197,-.32),.001)],Color("675f59"),Finish.HORN)
		perch=Vector3(.438,.0,.317) if fore else Vector3(.133,.0,-.692)
		toes=true
		foot()
		sculpt.generate_tangents()
		return sculpt.commit()

	func sweep(rows:Array,tint:Color,finish:int,sides:=10) -> void:
		if toes:
			for r in rows:
				r[0]=perch.x+.467+(r[0]-.467)*1.31
				r[2]=perch.z+1.273*r[2]
				r[3]*=1.27
				if finish==Finish.HORN:tint=Color("908876")
				else:tint=Color("35445b")
		super.sweep(rows,tint,finish,sides)

# The forehead bows toward the adventurer while the roots of the two
# old scythes turn back across the nape. Bake the same posture into the
# boss's local sleeves, keeping the encounter's shared resource intact.
static func _angle(p:Vector3) -> float:
	return .744*smoothstep(.71,1.345,p.z)

static func _bow(p:Vector3) -> Vector3:
	var d:=(p-POLL)*Vector3(.799,.847,1.124)
	return STRIKE+d.rotated(Vector3.RIGHT,_angle(p))

func _vertex(pos:Vector3,normal:Vector3,tint:Color,uv:Vector2,kind:int,flex:=.0) -> void:
	if skull_frame:
		var n:=(normal/Vector3(.799,.847,1.124)).normalized().rotated(Vector3.RIGHT,_angle(pos))
		super._vertex(_bow(pos),n,tint,uv,kind,flex*.847)
	else:super._vertex(pos,normal,tint,uv,kind,flex)

static func _fit_sleeves(node:Node):
	if node.name!="HarrowRegalia" or not node is MeshInstance3D:return
	var armor:=node as MeshInstance3D
	if sleeves==null:
		sleeves=ArrayMesh.new()
		for i in armor.mesh.get_surface_count():
			var arrays:=armor.mesh.surface_get_arrays(i)
			var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
			for j in points.size():
				var p:=points[j]
				if i==2:
					points[j]=_bow(p)
					normals[j]=normals[j].rotated(Vector3.RIGHT,_angle(p))
				else:
					points[j]=Vector3(p.x*1.126,p.y+.276,.844+(p.z-.663)*1.432)
					normals[j]=(normals[j]/Vector3(1.126,1.,1.432)).normalized()
			arrays[Mesh.ARRAY_VERTEX]=points
			arrays[Mesh.ARRAY_NORMAL]=normals
			sleeves.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			sleeves.surface_set_material(i,armor.mesh.surface_get_material(i))
	armor.mesh=sleeves

static func dress(figure:Node3D) -> void:
	var chest:Node3D=figure.get_node("Joint0/Joint1")
	if castings.is_empty():
		var carver:=new()
		carver._forge()
	var breath:=_muscles(figure,"StormBreath",patina,mandible,_bow(Vector3(0,1.612,1.198)),.261)
	_mount(chest,castings,breath)
	chest.child_entered_tree.connect(_fit_sleeves)
	# Keep both eye pivot nodes alive, embedding the old spheres inside
	# the cheek as dark sockets under the new recessed eyelids.
	for eye in ["Joint2","Joint9"]:
		var lens:MeshInstance3D=chest.get_node(eye)
		lens.material_override=breath.skin
		lens.position=_bow(lens.position)
		lens.scale*=.27

func _forge():
	patina=_skin(false)
	_begin(patina)
	_anatomy()
	skull_frame=true
	_skull()
	castings[^"Joint16"]=_done()
	_begin(patina)
	_jaw()
	mandible=_done()
	skull_frame=false
	for i in 2:
		_begin(patina)
		_mantle(-1. if i==0 else 1.)
		castings[WINGS[i]]=_done()
	for i in 4:
		castings[TALONS.LEGS[i]]=WildFeet.new().build(-1. if i<2 else 1.,i%2==1,patina)

func _anatomy():
	var body:=[
		[1.16,.386,-3.489,.003,.003],[1.046,.319,-3.226,.074,.073],
		[.731,.271,-3.025,.104,.094],[.19,.259,-2.881,.133,.119],[-.256,.336,-2.684,.174,.149],
		[-.413,.462,-2.383,.201,.192],[-.362,.657,-2.02,.246,.235],[-.141,.849,-1.653,.337,.31],
		[0,.994,-1.374,.454,.428],[0,1.076,-1.09,.551,.507],[0,1.096,-.796,.522,.49],
		[0,1.122,-.465,.447,.42],[0,1.136,-.128,.488,.467],[0,1.186,.226,.572,.546],
		[0,1.257,.486,.634,.592],[0,1.339,.692,.585,.544],
		[0,1.451,.844,.487,.453],[0,1.562,.982,.406,.389],[0,1.674,1.092,.349,.341],
		[0,1.775,1.202,.317,.302],[0,1.905,1.324,.295,.316],[0,1.997,1.496,.273,.302],
		[0,2.016,1.686,.257,.267],[0,1.976,1.874,.234,.236],[0,1.904,2.042,.201,.167]]
	_neck(body,SLATE,Mark.HIDE,36)
	for i in range(2,24):
		var r:Array=body[i]
		var p:=Vector3(r[0],r[1],r[2])
		var prev:Array=body[i-1]
		var next:Array=body[i+1]
		var axis:=Vector3(next[0]-prev[0],next[1]-prev[1],next[2]-prev[2]).normalized()
		var wide:=Vector3.RIGHT.slide(axis).normalized()
		var up:=axis.cross(wide)
		var breadth:float=r[3]
		var depth:float=r[4]
		var maturity:=smoothstep(.096,.434,breadth)
		var base:=p+up*depth*.85
		var tip:=base-axis*(.221+.18*maturity)+up*(.134+.088*maturity+.065*cos(1.47*i))
		_sickle(base,base+up*.125,base.lerp(tip,.69)+up*.104,tip,up,.054+.063*maturity,.044+.069*maturity,HULL,11,12,Mark.KERATIN,.266)
		for s:float in [-1.,1.]:
			for row in (1 if i<6 else 3 if i<16 else 5):
				var t:=sin(i*4.44+row*.771+s*.801)
				var angle:=s*(.47+row*.375+.087*t)
				var n:=wide*sin(angle)+up*cos(angle)
				var w:=.047+.104*maturity
				var q:=p+(wide*breadth*sin(angle)+up*depth*cos(angle))*.911
				var d:=-axis*(.222+.199*maturity+.033*t)+n*(.053+.066*maturity)
				_sickle(q,q+d*.24+n*w*.91,q+d*.68+n*.118,q+d,n,w,.054+.032*maturity,HULL,10,10,Mark.MASK,.171)
				if row==1 and i>13 and i%2==0:
					_sickle(q,q+d*.34+n*.115,q+d*.76+n*.144,q+d+n*.025,n,.017,.021,SHALE,9,8,Mark.RIM)
			if i>10:
				var q:=p-up*depth*.884
				var n:=-up*.68+s*wide*.47
				var d:=-axis*.192+wide*s*breadth
				_sickle(q,q+d*.27-up*.103,q+d*.72-up*.121,q+d+up*.013,n,.156,.061,BROW,12,10,Mark.THROAT)
	_sickle(Vector3(.744,.26,-3.011),Vector3(.992,.344,-3.19),Vector3(1.206,.426,-3.51),Vector3(1.113,.653,-3.72),Vector3.UP,.085,.081,SHALE,17,12,Mark.KERATIN,.31)

func _skull():
	# High zygoma, sloping nasal bridge and a fractured, downturned tip.
	_neck([[0,1.791,.909,.083,.061],[0,1.839,1.063,.292,.219],[0,1.87,1.236,.341,.242],
		[0,1.849,1.386,.317,.217],[0,1.792,1.544,.264,.17],[0,1.751,1.683,.209,.132],
		[0,1.713,1.833,.172,.12],[0,1.668,1.939,.133,.113],[0,1.63,2.016,.088,.085],
		[0,1.565,2.051,.045,.047],[0,1.516,2.054,.003,.003]],SHALE,Mark.MASK,36)
	_neck([[0,1.61,1.165,.133,.092],[0,1.606,1.375,.211,.106],[0,1.602,1.526,.189,.078],
		[0,1.58,1.806,.112,.044],[0,1.557,1.984,.031,.009]],NIGHT,Mark.INK,22)
	for s:float in [-1.,1.]:
		_temporal(s)
		_scythes(s)
		# The nostril cuts through a nasal boss and slopes under a fold.
		_narial(Vector3(s*.141,1.713,1.936),s,Vector3(s*.739,.404,.552),.068)
		_sickle(Vector3(s*.061,1.631,1.978),Vector3(s*.186,1.694,1.943),Vector3(.168*s,1.843,1.903),Vector3(.119*s,1.868,1.678),Vector3(s,.47,.16),.039,.028,BROW,17)
		_sickle(Vector3(s*.014,1.621,2.007),Vector3(s*.037,1.831,1.901),Vector3(s*.069,1.98,1.562),Vector3(s*.043,2.277,1.232),Vector3.UP,.066,.059,SHALE,22,12,Mark.KERATIN,.22)
		# A broad maxillary flange bridges the underside of the snout.
		# Teeth emerge through its lower margin, never through the cheek.
		_neck([[.108*s,1.743,1.292,.028,.054],[.177*s,1.729,1.417,.106,.114],
			[.169*s,1.691,1.537,.083,.101],[.143*s,1.662,1.693,.068,.098],
			[.118*s,1.635,1.825,.056,.091],[.086*s,1.612,1.929,.049,.079],
			[.031*s,1.609,1.997,.035,.064],[.0,1.602,2.022,.028,.031]],BROW,Mark.MASK,22)
		for i in 5:
			var q:=Vector3(s*(.139-.013*i),1.675-.015*i,1.573+.073*i)
			_sickle(q,q+Vector3(.09*s,.038,-.023),q+Vector3(.099*s,.073,-.077),q+Vector3(.103*s,.09,-.129),Vector3(s,.19,.33),.047,.042,SKIN,10,10,Mark.MASK,.093)
		for j in 7:
			var z:=1.505+j*.068+.009*cos(j*5.45)
			var root:=Vector3(s*(.157-.013*j),1.667-.013*j,z)
			var depth:=.164+.015*sin(j*3.61)+(.042 if j==1 else .0)
			if j==4 and s<0.:depth=.114
			_sickle(root,root+Vector3(s*.029,-.05,.014),root+Vector3(s*.053,-depth*.78,.006),root+Vector3(s*.031,-depth,-.041),Vector3(s,.0,.2),.024+.005*cos(j*2.3),.024,FOSSIL,12,10,Mark.BONE)
	_sickle(Vector3(.0,1.986,1.453),Vector3(.0,2.153,1.322),Vector3(.0,2.291,1.195),Vector3(.0,2.495,.873),Vector3.UP,.091,.092,HULL,17)

func _temporal(s:float):
	var eye:=Vector3(s*.293,1.851,1.454)
	var outside:=Vector3(s*.798,.112,.593)
	_gaze(eye,s,outside,.117,.044,.032,.034)
	# A weighty upper lid, pinched tear duct, and a fan of hooked scales
	# pulling the outer eye down to a scarred corner of the mouth.
	_sickle(Vector3(s*.097,1.767,1.738),Vector3(s*.25,1.886,1.592),Vector3(s*.398,1.977,1.305),Vector3(s*.46,2.04,1.12),outside,.058,.068,HULL,20,16,Mark.KERATIN,.17)
	_sickle(Vector3(s*.067,1.815,1.718),Vector3(s*.251,1.962,1.534),Vector3(s*.33,2.046,1.312),Vector3(s*.463,2.234,.958),outside,.074,.082,SLATE,18,14,Mark.KERATIN,.24)
	_sickle(Vector3(s*.237,1.791,1.515),Vector3(s*.334,1.726,1.343),Vector3(s*.506,1.757,1.171),Vector3(s*.674,1.901,.864),outside,.096,.07,SLATE,17)
	_sickle(Vector3(s*.165,1.633,1.633),Vector3(s*.253,1.694,1.423),Vector3(s*.427,1.639,1.161),Vector3(s*.534,1.523,.911),outside,.046,.048,SCUTE,18,10,Mark.MASK)
	for i in 5:
		var t:=i*.25
		var p:=Vector3(s*(.24-.061*t),1.92-.301*t,1.303+.04*t)
		var end:=Vector3(s*(.491+.116*sin(2.74*t)+.064*cos(5.41*i)),2.217-.766*t,.743+.154*cos(3.47*i)+.195*t)
		var a:=p+Vector3(s*.179,.056-.089*t,-.144)
		var b:=p.lerp(end,.71)+Vector3(.026*s,.105-.061*t,.074)
		_sickle(p,a,b,end,Vector3(s,.33,.2),.113+.03*cos(i),.085,HULL,19,12,Mark.KERATIN,.296)
		var offset:=Vector3(s*.026,.025,.024)
		_sickle(p+offset*.4,a+offset,b+offset,end+offset*.47,Vector3(s,.33,.2),.032,.034,SHALE,14,10,Mark.MASK)
		if i>=2:
			var q:=p.lerp(a,.48)
			_reed([q,q+Vector3(s*.121,-.061,.014),b+Vector3(s*.064,-.208,.114),end+Vector3(s*.038,-.271,-.205)],.009,.0001,SHALE,Mark.WHISKER,17,6,true)

func _scythes(s:float):
	# A weathered cleft separates the root from the upper blade. The great
	# left horn closes over the spine. The right retains a broken spur.
	var p:=Vector3(s*.185,1.868,1.16)
	var join:=Vector3(s*.45,2.224,.534)
	_sickle(p,Vector3(s*.391,2.091,.765),Vector3(s*.458,2.38,.363),Vector3(.58*s,2.674,.107),Vector3(s*.481,.829,.23),.163,.165,SLATE,29,18,Mark.KERATIN,.224)
	var a:=Vector3(s*.64,2.793,.0)
	var b:=Vector3(s*.863,2.912,-.438)
	var d:=Vector3(s*.651,2.469,-1.068)
	if s>0.:
		a+=Vector3(.038,-.092,.106)
		b+=Vector3(.147,-.023,.129)
		d+=Vector3(.217,.116,.327)
	_sickle(join,a,b,d,Vector3(s*.28,1.,.026),.089,.127,SLATE,33,20,Mark.KERATIN,.243)
	_sickle(join,a+Vector3(s*.08,-.13,.061),b+Vector3(s*.059,-.085,.014),d+Vector3(s*.028,-.071,.188),Vector3(s,.74,.07),.056,.053,HULL,26,12,Mark.KERATIN,.298)
	_sickle(Vector3(.118*s,2.001,1.273),Vector3(.286*s,2.477,.997),Vector3(.131*s,2.698,.685),Vector3(.218*s,2.548,.445+.14*s),Vector3.UP,.092,.107,HULL,27,14,Mark.KERATIN,.23)
	var tine:=Vector3(.352*s,2.102,.77)
	_sickle(tine,tine+Vector3(.238*s,.213,.019),tine+Vector3(.372*s,.226,-.151),tine+Vector3(.439*s,.261-.093*s,-.426),Vector3.UP,.082,.062,SHALE,18,12,Mark.KERATIN,.276)

func _jaw():
	_neck([[0,1.615,1.11,.141,.129],[0,1.592,1.307,.275,.154],
		[0,1.536,1.482,.218,.101],[0,1.501,1.701,.158,.077],[0,1.473,1.875,.124,.069],
		[0,1.476,1.939,.093,.056],[0,1.502,2.02,.007,.01]],SHALE,Mark.MASK,30)
	_neck([[0,1.612,1.286,.125,.043],[0,1.564,1.476,.171,.037],
		[0,1.534,1.703,.121,.026],[0,1.501,1.903,.094,.017],[0,1.5,1.945,.005,.006]],NIGHT,Mark.INK,20)
	for s:float in [-1.,1.]:
		var p:=Vector3(.097*s,1.467,1.83)
		_sickle(p,p+Vector3(.014*s,-.096,-.034),p+Vector3(.117*s,-.176,-.165),p+Vector3(.139*s,-.293,-.274),Vector3(s,.17,.04),.054,.048,HULL,16)
		_sickle(Vector3(.084*s,1.451,1.924),Vector3(.162*s,1.437,1.737),Vector3(.25*s,1.456,1.38),Vector3(.39*s,1.579,1.034),Vector3(s,.0,.14),.049,.039,SHALE,17,10,Mark.MASK)
		for i in 3:
			var q:=Vector3(s*(.103-.015*i),1.505-.012*i,1.552+.102*i)
			_sickle(q,q+Vector3(.021*s,.039,.0),q+Vector3(.02*s,.083,.01),q+Vector3(.007*s,.091-.014*cos(i),-.02),Vector3(s,.0,.12),.016,.021,FOSSIL,9,8,Mark.BONE)
		_reed([Vector3(.061*s,1.521,1.48),Vector3(.087*s,1.597,1.509),Vector3(.069*s,1.546,1.76),Vector3(.016*s,1.54,1.883)],.014,.003,RIME,Mark.GLOW,16,7)

func _mantle(s:float):
	# A curved humerus carries the tense web in front of the elbow. The
	# wrist's leading talon hooks back towards the shoulder, and the rays
	# thin progressively into the torn trailing margin.
	var elbow:=Vector3(.72*s,.777,-.565)
	var wrist:=Vector3(1.453*s,1.832,.416)
	var a:=Vector3(.266*s,.381,-.195)
	var b:=Vector3(.608*s,.455,-.561)
	var fore:=Vector3(.933*s,1.146,-.428)
	var joint:=Vector3(1.196*s,1.688,.163)
	_reed([Vector3.ZERO,a,b,elbow],.201,.102,SLATE,Mark.HIDE,20,16)
	_reed([elbow,fore,joint,wrist],.117,.089,SHALE,Mark.HIDE,20,14)
	_sickle(Vector3(-.041*s,-.022,.0),a+Vector3(.0,.034,.052),b+Vector3(.095*s,.147,.0),elbow+Vector3(.081*s,.283,-.305),Vector3.UP,.146,.114,SLATE,19,14,Mark.HIDE)
	_sickle(elbow,fore+Vector3(.072*s,.049,.043),joint+Vector3(.047*s,.054,.021),wrist+Vector3(.076*s,.083,.01),Vector3(s,.42,.0),.134,.112,HULL,21)
	var hook:=wrist+Vector3(-.346*s,.395,.439)
	_bead(wrist,Vector3(.143,.132,.155),SLATE,Finish.SCALE,s*.37)
	_sickle(wrist-Vector3(.05*s,.041,.018),wrist+Vector3(.079*s,.233,.195),wrist+Vector3(-.133*s,.507,.349),hook,Vector3(s,.05,.22),.141,.121,SHALE,24,16,Mark.KERATIN,.21)
	_sickle(wrist-Vector3(.047*s,.047,.041),wrist+Vector3(-.079*s,.169,.186),wrist+Vector3(-.069*s,.284,.253),wrist+Vector3(-.182*s,.353,.327),Vector3(s,.18,.0),.073,.092,HULL,17)
	for i in 6:
		var root:=wrist.bezier_interpolate(joint,fore,elbow,i*.154)
		var d:=Vector3(.178*s,.275-.033*i+.066*sin(i*2.15),-.141-.014*i*i)
		_sickle(root,root+d*.49+Vector3(.0,.053,.0),root+d*.71,root+d,Vector3.UP,.081,.072,HULL,11)
	# The longest rays sweep up and back. Viewed from the flank, the
	# break in the trailing edge opens over the hocks and the curled tail.
	var tips:=[Vector3(3.479*s,.717,-.647),Vector3(3.272*s,.39,-1.353),Vector3(2.985*s,.274,-2.061),
		Vector3(2.542*s,.007,-2.431),Vector3(2.06*s,.122,-2.71),Vector3(1.368*s,-.073,-2.451),
		Vector3(.794*s,-.265,-2.073),Vector3(.216*s,-.327,-1.638),Vector3.ZERO]
	var rise:=Vector3(.241*s,.835,-.281)
	for i in tips.size():
		var tip:Vector3=tips[i]
		var first:=wrist.lerp(tip,.33)+rise
		var last:=wrist.lerp(tip,.71)+rise*.35
		var thick:=.124 if i==0 else .055
		_reed([wrist,first,last,tip],thick,.016,HULL,Mark.HIDE,25,11)
		_sickle(wrist,first+Vector3(.0,thick,.0),last+Vector3(.0,.012,.0),tip,Vector3.UP,thick*.92,thick*.87,SHALE,20,10,Mark.KERATIN,.19)
		if i<7:
			var hook_end:=tip+tip.direction_to(last)*(-.165-.04*sin(i*3.47)) + Vector3(.0,.039,-.062)
			_sickle(tip.lerp(last,.079),tip,tip.lerp(hook_end,.67)+Vector3(.0,.044,.0),hook_end,Vector3.UP,.035,.038,KEEL,12,10)
		if i==0:
			for j in 7:
				var p:=wrist.bezier_interpolate(first,last,tip,.123+j*.114)
				var d:=Vector3((.069+.059*cos(j*5.1))*s,.268-.023*j+.069*cos(j*1.72),-.202+.093*sin(j*2.38))
				_sickle(p,p+d*.28,p+d*.69+Vector3(.019*s,.044,.0),p+d,Vector3(.0,1.,.51),.071,.054,SLATE,12,10)
			continue
		_panel(wrist,tips[i-1],tip,rise,i+.13*s,.123,.143+.042*sin(2.77*i),.134)

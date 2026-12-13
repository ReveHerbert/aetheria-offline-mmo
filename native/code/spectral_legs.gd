extends RefCounted
const GIRDLE=preload("res://code/dragon_girdle.gd")

# A separate carpus leaves the shoulder animation untouched. The long
# talons unfold as the weight comes forward and curl under on the return.
# The same clip drives an idle mount, a turning rider and the stable view.
const LEGS := [^"Joint3/Joint4", ^"Joint5/Joint6", ^"Joint10/Joint11", ^"Joint12/Joint13"]
const MASS:=Vector3(1.38,1.14,1.42)
const JOINT := Vector3(.451,-.718,.014)
const FRONT_REACH := Vector3(.012,-.30,.339)
const BACK_REACH := Vector3(-.052,-.38,-.173)
const DUSK := Color("#304355")
const SLATE := Color("#40576b")
const DEEP := Color("#182738")
const RIME := Color("#8196a1")
const KERATIN := Color("#445669")
const EDGE := Color("#c1cecf")
const SKIN := 0
const HORN := 1
static var sets:Dictionary={}
var surface:=SurfaceTool.new()
var count:=0
var side:=1.
var fore:=true
var origin:=Vector3.ZERO

class Carpus extends MeshInstance3D:
	var humerus:Node3D
	var radius:Node3D
	var frame:Node3D
	var root_bone:Node3D
	var back:Node3D
	var socket:Vector3
	var neutral:Vector3
	var attachment:Vector3
	var girdle:Vector3
	var footprint:PackedVector3Array
	var fold:=.0
	var curl:=.0
	var rest_basis:Basis
	var folded:=false
	func flex()->void:
		# Mixer callbacks and the flight update may run in either order.
		# Always solve contact in the unbent forearm's rest frame.
		if folded:
			radius.basis=rest_basis
			folded=false
		var forward:Vector3=(humerus.basis*radius.basis).z.normalized()
		var pitch:=atan2(-forward.y,forward.z)
		# Ease the palm into the load, avoid overextending a lifted toe.
		rotation.x=-clampf(pitch,-.42,.42)*(.37+.57*smoothstep(-.075,.09,pitch))
		# The turn banks the entire rig toward its inside toes. Compress
		# the planted carpus only, in the gait's own ground coordinates.
		var shoulder:=frame.transform*root_bone.transform*back.transform*humerus.transform
		# A longer forearm amplifies every degree of shoulder rotation.
		# Let the scapula carry the extra reach along the horizontal plane.
		var excess:=(shoulder.basis*radius.basis*(socket-neutral/MASS)).y
		radius.position=attachment+humerus.basis.inverse()*girdle-shoulder.basis.inverse().y*excess
		var chain:=shoulder*radius.transform
		var pad:=chain*Transform3D(basis,socket)
		# Let the metacarpals settle a little farther when the weight
		# comes to rest on a scaled or inclined forearm.
		var clearance:=.021*chain.basis.y.length()*(1.-smoothstep(.19,.32,absf(pitch)))
		for p in footprint:clearance=minf(clearance,(pad*p).y-.0036)
		position=socket+Vector3.UP*minf(.076,-clearance/maxf(.75,chain.basis.y.y))
		if fold>0.:
			var fore:=humerus.position.z>0.
			var relaxed:=attachment+humerus.basis.inverse()*girdle+Vector3.UP*(.30 if fore else .38)
			radius.position=radius.position.lerp(relaxed,fold)
			radius.basis=Basis(Vector3.RIGHT,((1.44 if fore else .69)+curl)*fold)*rest_basis
			position=position.lerp(socket,fold)
			rotation.x=lerpf(rotation.x,(.89 if fore else 1.16)+curl,fold)
			folded=true

static func fit(body:Node3D)->void:
	var animator:=body.get_node_or_null("../../Animator") as AnimationPlayer
	body.get_node("Joint16").position.y=.30
	for path in LEGS:
		var leg:=body.get_node(path) as MeshInstance3D
		var pivot:=leg.get_parent() as Node3D
		var s:=signf(pivot.position.x)
		if not sets.has(path):
			var carver:=new()
			carver.side=s
			carver.fore=pivot.position.z>0.
			var shin:=carver._make(false,leg.material_override)
			var palm:=carver._make(true,leg.material_override)
			# Retain a small set of lowest points across the sole and claws.
			var points:={}
			for point:Vector3 in palm.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				if point.y>-.136:continue
				var cell:=Vector2i(roundi(point.x*16.),roundi(point.z*16.))
				if not points.has(cell) or points[cell].y>point.y:points[cell]=point
			sets[path]=[shin,palm,PackedVector3Array(points.values())]
		leg.mesh=sets[path][0]
		var paw:=leg.get_node_or_null("Carpus") as Carpus
		if not paw:
			paw=Carpus.new()
			paw.name=&"Carpus"
			paw.radius=leg
			paw.humerus=pivot
			paw.back=body
			paw.root_bone=body.get_parent()
			paw.frame=paw.root_bone.get_parent()
			paw.socket=(JOINT+(FRONT_REACH if pivot.position.z>0. else BACK_REACH))*Vector3(s,1.,1.)
			paw.neutral=JOINT*Vector3(s,1.,1.)
			paw.attachment=leg.position
			paw.girdle=GIRDLE.FRONT if pivot.position.z>0. else -GIRDLE.HIND
			paw.footprint=sets[path][2]
			leg.add_child(paw)
			if animator:animator.mixer_applied.connect(paw.flex)
		# The entire carpus inherits the same thickening as the radius.
		# Carry the added length at the shoulder so the sole keeps its datum.
		if not paw.folded:
			if not leg.has_meta("unladen"):leg.set_meta("unladen",leg.scale)
			var original:Vector3=leg.get_meta("unladen")
			leg.scale=original*MASS
			paw.rest_basis=leg.basis
		paw.mesh=sets[path][1]
		paw.material_override=leg.material_override
		paw.flex()

func _make(hand:bool,material:Material)->ArrayMesh:
	surface.clear()
	count=0
	origin=JOINT if hand else Vector3.ZERO
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	if hand:_palm()
	else:_leg()
	surface.generate_tangents()
	return surface.commit()

func _put(p:Vector3,n:Vector3,dye:Color,u:float,v:float,kind:int,stride:int,join:bool)->void:
	var mirror:=Vector3(side,1.,1.)
	if origin==Vector3.ZERO:
		# The wrist reaches ahead of the elbow. Ease this bend over the
		# radius and leave the sockets of both shoulders where they were.
		var flex:=smoothstep(.234,.707,-p.y)
		var mid:=smoothstep(-.23,.338,-p.y)
		# Extend the actual long bones between the two articular heads.
		# Preserve the shape of the wrist, palm, pads and nail beds.
		var reach:=FRONT_REACH if fore else BACK_REACH
		var t:=clampf((.042-p.y)/.76,0.,1.)
		p+=Vector3(reach.x,0,reach.z)*(.37*mid+.63*flex)
		p.y+=reach.y*(.78*t+.22*smoothstep(0.,1.,t))
		if t>0. and t<1.:
			n.y/=1.-reach.y*(.78+1.32*t*(1.-t))/.76
			n=n.normalized()
	surface.set_normal(n*mirror)
	surface.set_uv(Vector2(u,v))
	surface.set_uv2(Vector2(kind,0.))
	surface.set_color(dye)
	surface.add_vertex((p-origin)*mirror)
	if join:
		var a:=count-stride-1
		var b:=a+1 if side>0. else count-1
		var d:=count-1 if side>0. else a+1
		for i in [a,b,count,a,count,d]:surface.add_index(i)
	count+=1

# Transport elliptical muscle sections around the folded elbow or stifle.
# The two creases following the extensor fade away at the ends of the joint.
func _mass(rows:Array,col:Color,steps:int=14,furrow:float=.05)->void:
	var path:=PackedVector3Array()
	var size:=PackedVector2Array()
	for row in rows:
		path.append(Vector3(row[0],row[1],row[2]))
		size.append(Vector2(row[3],row[4]))
	var wide:=Vector3.RIGHT
	var distance:=0.
	for i in rows.size():
		var a:=maxi(0,i-1)
		var b:=mini(rows.size()-1,i+1)
		var dir:=path[a].direction_to(path[b])
		var taper:=(size[b]-size[a])/maxf(.001,path[a].distance_to(path[b]))
		wide=wide.slide(dir).normalized()
		var up:=dir.cross(wide)
		distance+=path[i].distance_to(path[a])
		for j in steps+1:
			var u:=float(j)/steps
			var angle:=TAU*u
			var q:=Vector2(sin(angle),cos(angle))
			var flank:=sin(3.*angle+2.6*distance)+.48*cos(5.*angle-3.1*distance)
			var form:=1.+furrow*flank
			var offset:=size[i]*q*form
			var slope:=q/size[i]
			var n:=(wide*slope.x+up*slope.y-dir*slope.dot(taper*q)).normalized()
			var tint:=col.lerp(DEEP,.18*(1.-q.x)).lightened(.047*flank+.03*q.y)
			_put(path[i]+wide*offset.x+up*offset.y,n,tint,u,distance*1.72,SKIN,steps+1,i>0 and j>0)

# The free lip of each scale is imperfect, with a folded central flute
# and a chipped side. These grow in staggered rows along the bone.
func _scute(a:Vector3,b:Vector3,out:Vector3,w:float,h:float,base:Color,steps:=5)->void:
	var axis:=a.direction_to(b)
	var x:=axis.cross(out).normalized()
	var y:=x.cross(axis)
	var seed:=a.dot(Vector3(38.,102.,-56.))
	var profile:=[Vector2(0,1),Vector2(.23,.48),Vector2(.78,.28),Vector2(1,.06),
		Vector2(.68,-.22),Vector2(0,-.52),Vector2(-.61,-.22),Vector2(-1,.03),
		Vector2(-.74,.22),Vector2(-.19,.53),Vector2(0,1)]
	for i in steps+1:
		var t:=float(i)/steps
		var arch:=sin(PI*t)
		var k:=(1.-t*.98)*(.73+1.12*arch)
		var pivot:=a.lerp(b,t)+y*h*.54*arch
		for j in profile.size():
			var q:Vector2=profile[j]
			var chip:=.087*cos(i*2.7+j*1.3+seed)
			var pos:=pivot+k*(x*q.x*w*(1.+chip)+y*q.y*h)
			var tint:=base.darkened(.32*(1.-t))
			if j in [0,3,7,10]:tint=tint.lerp(RIME,.44+.23*cos(10.*t+seed))
			if j in [4,5,6]:tint=tint.darkened(.39)
			var n:=(x*q.x*h+y*q.y*w+axis*t*t*.39*h).normalized()
			_put(pos,n,tint,j/10.,t*.38,HORN,11,i>0 and j>0)

# The thicker dorsal groove and narrow bright cutting edge twist along
# the curve of each claw. The cross-section thins to a hooked sliver.
func _talon(a:Vector3,b:Vector3,c:Vector3,d:Vector3,width:float,depth:float,twist:float,steps:=17)->void:
	var x:=Vector3.RIGHT
	for i in steps+1:
		var t:=float(i)/steps
		var p:=a.bezier_interpolate(b,c,d,t)
		var axis:=a.bezier_derivative(b,c,d,t).normalized()
		x=x.slide(axis).normalized()
		var right:=x.rotated(axis,twist*t)
		var top:=axis.cross(right)
		var taper:=pow(1.-t*.998,.77)*(.96+.15*sin(t*PI*1.6)+.022*cos(t*34.))
		for j in 17:
			var u:=j/16.
			var sx:=sin(TAU*u)
			var sy:=cos(TAU*u)
			var edge:=pow(absf(sy),13.)
			var groove:=.081*cos(8.*TAU*u+.63*t)
			var q:=right*sx*width*(1.+groove)+top*sy*depth*(.79+.29*edge)
			var n:=(right*sx*depth+top*sy*width+axis*t*t*width*.49).normalized()
			var tint:=KERATIN.lerp(EDGE,.07+.61*edge+.24*t*t+groove)
			tint=tint.darkened(.32*(1.-smoothstep(.0,.21,t)))
			_put(p+q*taper,n,tint,u,t,HORN,17,i>0 and j>0)

func _leg()->void:
	# Both legs descend from the original gait sockets. The haunch carries
	# more mass, with a forward stifle and long raised rear hock. The
	# foreleg bends behind the breast then runs forward into the wrist.
	var bend:=-1. if fore else 1.
	var width:=1.22 if fore else 1.41
	var hock:=-.021 if fore else -.136
	var high:=.298 if fore else .349
	_mass([
		[-.124,high+.022,-.026,.018,.018],
		[-.079,high-.009,-.018,.113,.139*width],
		[-.003,high-.047,-.033*bend,.172,.192*width],
		[.077,.129,-.006*bend,.209,.242*width],
		[.147,.042,.063*bend,.224,.254*width],
		[.204,-.061,.132*bend,.198,.221*width],
		[.253,-.146,.21*bend,.157,.174*width],
		[.282,-.208,.246*bend,.14,.166],
		[.318,-.255,.256*bend,.152,.162],
		[.337,-.315,.235*bend,.157,.153],
		[.357,-.366,.197*bend,.153,.144],
		[.378,-.415,.132*bend,.139,.128],
		[.393,-.473,.076*bend,.118,.111],
		[.405,-.524,hock*.47,.103,.101],
		[.417,-.58,hock*.83,.092,.086],
		[.425,-.618,hock,.094,.084],
		[.431,-.66,hock*.72,.105,.099],
		[.445,-.702,hock*.23,.111,.111],
		[.451,-.733,.022,.097,.097],
		[.455,-.765,.047,.061,.061],
		[.459,-.783,.065,.016,.018]
	],SLATE,24,.065)
	# Deltoid taper and the paired cords over the elbow.
	_mass([[.073,.17,.028*bend,.057,.044],[.151,.097,.057*bend,.176,.172],
		[.236,.003,.121*bend,.173,.158],[.286,-.113,.171*bend,.113,.128],
		[.318,-.211,.212*bend,.086,.096],[.342,-.26,.237*bend,.023,.039]],DUSK,15,.082)
	for s:float in [-1.,1.]:
		_mass([[.381,-.305,.247*bend+.076*s,.054,.037],
			[.425,-.377,.19*bend+.073*s,.067,.053],
			[.444,-.447,.101*bend+.066*s,.052,.044],
			[.47,-.516,hock*.41+.046*s,.037,.032],
			[.48,-.601,hock+.038*s,.026,.018],
			[.485,-.685,hock*.47+.036*s,.023,.016]],SLATE,9)
	# Overlap the outer muscle and the lifted elbow. Leave the inner
	# surfaces soft where the skin needs to compress on the return.
	for i in 5:
		var y:=.21-.093*i
		var radius:float=[.138,.244,.308,.32,.31][i]
		for k in range(-1,2):
			var z:=bend*(.019+.044*i)+k*.112*width
			var root:=Vector3(radius-.038*absf(k),y-.036*absf(k),z)
			var tip:=root+Vector3(.158-.014*i,-.133+.012*cos(k*8.+i),-.069+.055*bend)
			_scute(root,tip,Vector3(1,.31,k*.65),.102*width-.006*i,.068-.004*i,SLATE)
	var elbow:=Vector3(.395,-.263,.24*bend)
	var spur:=elbow+Vector3(.03,0,-.071)
	_talon(spur,spur+Vector3(.093,.069,-.102),spur+Vector3(.116,.115,-.208),
			spur+Vector3(.136,.218,-.297),.061,.068,.37,12)
	# Flat, shingled bones spiral down the extensor, losing height
	# before the flare of the wrist. Each scale tucks into the tendon.
	var run:=[Vector3(.392,-.256,.247*bend),Vector3(.418,-.318,.229*bend),
		Vector3(.453,-.387,.162*bend),Vector3(.466,-.459,.092*bend),
		Vector3(.468,-.522,hock*.37),Vector3(.474,-.582,hock*.89),
		Vector3(.481,-.642,hock*.85),Vector3(.49,-.694,hock*.26)]
	for i in range(7):
		for k in range(-1,2):
			var rake:=Vector3(-.016*absf(k),-.019*absf(k),(.065-.004*i)*k)
			var p:Vector3=run[i]+rake
			var q:Vector3=run[i+1]+rake
			var dir:=Vector3(1.,.11,k*.96)
			_scute(p,q+dir*(.083-.004*i)+Vector3(0,-.044,-.009),dir,.059-.003*i,.036-.002*i,DUSK if k else SLATE)
	_talon(Vector3(.461,-.628,hock),Vector3(.552,-.648,hock-.038),
		Vector3(.55,-.681,hock-.187),Vector3(.538,-.761,hock-.186),.039,.042,-.13,11)

func _palm()->void:
	# Weight falls onto the broad pad behind the three separate
	# metacarpals. Fold the gripping thumb under the inner wrist.
	_mass([[.439,-.727,-.096,.027,.039],[.441,-.772,-.063,.092,.071],
		[.454,-.801,-.006,.121,.103],[.461,-.813,.053,.166,.108],
		[.463,-.818,.113,.181,.101],[.463,-.827,.154,.159,.084],
		[.468,-.829,.19,.097,.05],[.47,-.822,.234,.041,.016]],DUSK,18,.033)
	_mass([[.397,-.73,.038,.057,.051],[.36,-.761,-.023,.051,.056],
		[.315,-.756,-.081,.039,.037],[.298,-.754,-.113,.03,.021]],SLATE,10)
	_talon(Vector3(.32,-.753,-.078),Vector3(.273,-.706,-.139),
		Vector3(.268,-.761,-.219),Vector3(.29,-.858,-.205),.04,.045,.36,13)
	for finger in range(-1,2):
		var s:=float(finger)
		var center:=1.-absf(s)
		var reach:=.238+.063*center-.014*s-(0. if fore else .023)
		var toe:=.477+s*.176
		var arch:=-.703-.024*absf(s)
		# Individual extensor, knuckle and raised nail bed.
		_mass([[.453+s*.051,-.714,.015,.039,.032],
			[.464+s*.085,-.761,.072,.062,.059],
			[.465+s*.112,-.792,.108,.075,.079],
			[.47+s*.136,-.807,.151,.078,.083],
			[.472+s*.151,-.792,reach-.048,.067,.067],
			[toe,-.746,reach-.013,.074,.072],
			[toe+s*.012,arch-.018,reach+.036,.066,.059],
			[toe+s*.017,arch-.023,reach+.063,.037,.04]],SLATE,14,.054)
		for j in 3:
			var t:=j*.32
			var a:=Vector3(.458+s*(.067+.102*t),-.725+.018*t-.025*sin(t*PI),.038+reach*t)
			var b:=Vector3(toe+s*.012,arch+.058,reach+.055)
			_scute(a,a.lerp(b,.48+.27*t)+Vector3(0,.028,.012),Vector3.UP,.055+.006*center,.033,DUSK,6)
		# Heavy root, a thin crescent where the claw grows past the pad,
		# then a second curve back toward the sole as the foot lands.
		var root:=Vector3(toe+s*.004,arch-.023,reach+.012)
		var l:=.202+.037*center
		var tip:=Vector3(toe+.083*s,-.905+.008*absf(s),reach+l*.69)
		var b:=root+Vector3(s*.056,.071,l*.53)
		var c:=Vector3(toe+s*.103,-.73,reach+l*1.11)
		_talon(root,b,c,tip,.052+.006*center,.065+.007*center,-s*.31,20)
		_scute(root+Vector3(0,.025,-.054),root+Vector3(.024*s,.054,.063),Vector3.UP,.071,.047,SLATE,7)

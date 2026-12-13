extends "res://code/ivory_drake.gd"

# Top right of the stable plate. The four hips share the native drake walk
# cycle. This animal has a short, weight-bearing back, a wedge skull, and a
# recurved tail instead of a swimming serpent's sail.
const BASALT := Color("#23415b")
const BLUE := Color("#365671")
const INK := Color("#050911")
const CHITIN := Color("#223341")
const LIP := Color("#7392a6")
const FROST := Color("#42b6ea")
const TOOTH := Color("#8ea6a7")
const LIMBS = preload("res://code/spectral_legs.gd")
const ARMOUR := 5
const SCYTHE := 6
const ORBIT := 7
const FANG := 8
const JAW := 9
static var carving: ArrayMesh
static var glaze: ShaderMaterial
static var dyes:={}
var ear_spur:=false
var axial:=false
const GIRDLE=preload("res://code/dragon_girdle.gd")
var seat_pass:=false

# The supporting shoulder rises into the withers as the rider banks.
# Apply before the carpus solves contact against the stones. The upper
# arm sockets have no translation keys, only their native stride pitch.
class Withers extends Node:
	var mount:Node3D
	var joints:Array[Node3D]=[]
	var sockets:=PackedVector3Array()
	func support()->void:
		var roll:=sin(mount.rotation.z)
		for i in joints.size():
			var root:=sockets[i]
			var inward:=-signf(root.x)*roll
			var lift:=maxf(.0,inward-.031)*1.12+minf(.0,inward)*.62
			joints[i].position=root+Vector3.UP*lift

static func dress(figure: Node3D,style:=0) -> void:
	var chest: Node3D = figure.get_node("Joint0/Joint1")
	style=clampi(style,0,2)
	if not carving:
		glaze = ShaderMaterial.new()
		glaze.shader=preload("res://code/obsidian_drake.gdshader")
		glaze.set_shader_parameter("graving",preload("res://art/etching.webp"))
		glaze.set_shader_parameter("slate",preload("res://art/slate_scales.png"))
		glaze.set_shader_parameter("fracture",preload("res://art/ossuary_limestone_normal.png"))
		glaze.set_shader_parameter("style",0)
		dyes[0]=glaze
		carving = new().carve()
	if not dyes.has(style):
		dyes[style]=glaze.duplicate()
		dyes[style].set_shader_parameter("style",style)
	var torso: MeshInstance3D = chest.get_node("Joint16")
	torso.mesh=carving
	torso.material_override=dyes[style]
	torso.extra_cull_margin=.89
	# Hide the four baked accessories, not their animated parents. The
	# walking rig retains all of its original animation track targets.
	for path in ["Joint2","Joint9","Joint7/Joint8","Joint14/Joint15"]:
		chest.get_node(path).hide()
	var shoulder:=chest.get_node_or_null("Withers") as Withers
	if not shoulder:
		shoulder=Withers.new()
		shoulder.name="Withers"
		shoulder.mount=figure
		chest.add_child(shoulder)
		var animator:=figure.get_node_or_null("Animator") as AnimationPlayer
		if animator:animator.mixer_applied.connect(shoulder.support)
	for path in LIMBS.LEGS:
		var arm: MeshInstance3D = chest.get_node(path)
		var upper:=arm.get_parent() as Node3D
		var reach:=signf(upper.position.z)
		var fore:=reach>0.
		var length:=1.154 if fore else 1.108
		if not shoulder.joints.has(upper):
			shoulder.joints.append(upper)
			# Carpus supplies the full fore/aft girdle displacement below.
			shoulder.sockets.append(Vector3(signf(upper.position.x)*.364,.906*length+.012,.791 if fore else -.763))
		arm.scale=Vector3(1.135,length,1.09)
		arm.rotation.x=-reach*.182
		arm.material_override=dyes[style]
	shoulder.support()
	LIMBS.fit(chest)

# Lay the arch of the neck forward of the forelegs. The skull is kept
# rigid around its hinge so the nictitating lids and teeth remain seated.
func _rest(p:Vector3)->Vector3:
	if seat_pass:return p
	p.y+=.08*smoothstep(.34,.83,-p.z)
	if axial:return GIRDLE.barrel(p)
	var head:=1.
	if not ear_spur and p.z<1.515 and p.y<2.097:
		head=maxf(smoothstep(.69,1.515,p.z),smoothstep(1.49,1.928,p.y)*smoothstep(.14,.964,p.z))
		head=maxf(head,smoothstep(1.83,2.097,p.y))
	var hinge:=Vector3(0,1.84,1.52)
	var q:=(p-hinge)*.938
	var tilt:=Vector3(q.x,.976*q.y-.218*q.z,.218*q.y+.976*q.z)
	p.z-=.16*smoothstep(.294,.852,-p.z)
	p.z+=.14*smoothstep(.24,.84,p.z)
	return GIRDLE.barrel(p.lerp(hinge+Vector3(0,-.135,.895)+tilt,head))

func _facet(stride:int)->void:
	var end:=solid_count-1
	solid.add_index(end-stride-1)
	solid.add_index(end-stride)
	solid.add_index(end)
	solid.add_index(end-stride-1)
	solid.add_index(end)
	solid.add_index(end-1)

func carve() -> ArrayMesh:
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	solid.set_material(glaze)
	# Keep the sternum above the forearms and the seat at its native
	# contact patch. The shoulders arch above the narrower hindquarter.
	# Neck rings are measured in the finished animal's space, unwarped
	# by the old skull hinge. Keep the original withers and seat contacts.
	axial=true
	var rings:=[]
	for r in [[0,.819,-1.03,.407,.368],[0,.925,-.827,.544,.439],
		[0,.967,-.586,.559,.436],[0,.96,-.3,.476,.384],
		[0,1.005,-.05,.462,.353],[0,1.038,.226,.503,.412],
		[0,1.093,.421,.616,.501],[0,1.128,.612,.647,.553]]:
		r[2]+=.14*smoothstep(.24,.84,r[2])-.16*smoothstep(.294,.852,-r[2])
		rings.append(r)
	for i in 19:
		var t:=float(i)/18.
		var center:=_cervical(t)
		rings.append([0.,center.y,center.z,_radius(t),_depth(t)])
	# Subdivide the intercostal spans so the load-bearing belly rounds
	# gradually from the saddle into the deep chest.
	var stations:=[]
	for i in rings.size():
		stations.append(rings[i])
		if i>=7:continue
		for j in [1,2]:
			var q:=[]
			for k in 5:q.append(cubic_interpolate(rings[i][k],rings[i+1][k],rings[maxi(i-1,0)][k],rings[i+2][k],j/3.))
			stations.append(q)
	_loft(stations,BASALT,40)
	for s:float in [-1.,1.]:
		for j in range(6,18):
			var row:Array=stations[j]
			var shoulder:float=row[3]
			var p:=Vector3(s*shoulder*.916,row[1]+.062,row[2])
			var q:=p+Vector3(.034*s,-.201,-.123)
			_blade(p,q,Vector3(s,-.12,.01),.119,.067,.042,CHITIN if j%3 else BASALT)
	axial=false
	_tail_coil()
	_skull()
	seat_pass=true
	_bead(Vector3(0,1.314,-.129),Vector3(.456,.105,.367),Color("#201f2a"),Finish.HORN)
	seat_pass=false
	for s: float in [-1.,1.]:
		_crown(s)
		_mask(s)
		_mantle(s)
		_lamellae(s)
		_bridle(s)
	axial=true
	for i in 9:
		var t:=.04+i*.093
		var a:=_cervical(t)+_dorsal(t)*(_depth(t)-.049)
		var b:=a+Vector3(.029*sin(3.38*i),.15+.084*t+.044*cos(i*2.7),-.214-.13*t+.049*sin(i*3.8))
		_blade(a,b,Vector3.UP,.081-.022*t,.075-.02*t,.045,CHITIN)
		_blade(a+Vector3(0,.023,.04),b+Vector3(.009,.014,.025),Vector3.UP,.028,.043,.041,BLUE)
	axial=false
	solid.generate_tangents()
	return solid.commit()

# A flattened skull with a strong line from the temporal arch to the
# tusk, sharpened at the blind side of the beak. Stations give depth,
# crown, lower edge, and distance to the outermost cheek plane.
const UPPER:=[
	Vector4(1.016,1.969,1.626,.208),Vector4(1.154,2.067,1.557,.298),
	Vector4(1.345,2.139,1.558,.384),Vector4(1.504,2.119,1.609,.392),
	Vector4(1.628,2.064,1.661,.348),Vector4(1.73,2.008,1.638,.303),
	Vector4(1.852,1.926,1.586,.24),Vector4(1.993,1.832,1.534,.214),
	Vector4(2.121,1.774,1.506,.191),Vector4(2.207,1.702,1.496,.153),
	Vector4(2.274,1.641,1.473,.109),Vector4(2.318,1.567,1.409,.067),
	Vector4(2.341,1.493,1.352,.027),Vector4(2.344,1.409,1.359,.004)]
const LOWER:=[
	Vector4(1.221,1.689,1.514,.089),Vector4(1.375,1.644,1.427,.294),
	Vector4(1.501,1.608,1.406,.306),Vector4(1.643,1.593,1.411,.251),
	Vector4(1.793,1.552,1.396,.207),Vector4(1.943,1.497,1.376,.169),
	Vector4(2.12,1.455,1.364,.135),Vector4(2.208,1.45,1.366,.102),
	Vector4(2.274,1.422,1.379,.013)]
const FACE := 12
const IRIS := 10
const LID := 11

func _skull()->void:
	_jaw_section(UPPER,false)
	_jaw_section(LOWER,true)
	# Flexible lip inside the jaw opening. It closes the space behind
	# the tooth row but keeps the gaps between the old worn fangs.
	_loft([[0,1.582,1.341,.235,.08],[0,1.62,1.576,.276,.061],
		[0,1.587,1.762,.21,.076],[0,1.521,1.928,.166,.055],
		[0,1.474,2.125,.134,.043],[0,1.467,2.222,.088,.048],
		[0,1.448,2.29,.033,.032]], INK,20)
	_blade(Vector3(0.,1.607,2.234),Vector3(.0,1.358,2.344),Vector3.BACK,.05,.038,.057,CHITIN)
	_blade(Vector3(.0,1.687,2.175),Vector3(.017,1.983,1.836),Vector3.UP,.075,.039,.037,BLUE)
	_blade(Vector3(.008,1.846,1.984),Vector3(-.018,2.14,1.568),Vector3.UP,.092,.057,.032,BASALT)
	_blade(Vector3(0.,2.032,1.668),Vector3(.028,2.305,1.237),Vector3.UP,.134,.086,.049,CHITIN)

func _jaw_section(rows:Array,lower:bool)->void:
	var bands:=[0.,.019,.05,.118,.218,.314,.395,.492,.565,.64,.75,.849,.918,.975,1.]
	var widths:=[0.,.205,.343,.524,.724,.821,.881,.944,.986,1.,.945,.862,.832,.694,0.]
	var n:=bands.size()
	var steps:=(rows.size()-1)*6
	for s:float in [-1.,1.]:
		var points:=PackedVector3Array()
		for i in steps+1:
			var j:=mini(i/6,rows.size()-2)
			var q:Vector4=rows[j].cubic_interpolate(rows[j+1],rows[maxi(0,j-1)],rows[mini(j+2,rows.size()-1)],i/6.-j)
			for k in n:
				var v:float=bands[k]
				var y:=lerpf(q.y,q.z,v)
				var pit:=exp(-pow((q.x-1.653)/.127,2.)-pow((y-1.861)/.065,2.))
				var hollow:=exp(-pow((q.x-1.869)/.089,2.)-pow((y-1.757)/.056,2.))
				var delta:=.012*sin(v*PI)*sin(q.x*29.+v*7.+s*.26)
				var mass:float=q.w*widths[k]*(1.+delta-.109*pit-.066*hollow)
				points.append(Vector3(mass*s,y,q.x))
		for i in steps+1:
			for k in n:
				var m:=i*n+k
				var p:=points[m]
				var dx:=points[m+int(k<n-1)]-points[m-int(k>0)]
				var dz:=points[m+n*int(i<steps)]-points[m-n*int(i>0)]
				var normal:=dz.cross(dx).normalized()*s
				if k==0:normal=Vector3.UP
				if k==n-1:normal=Vector3.DOWN
				var hue:=BASALT.lerp(LIP,.22+.18*sin(k*1.72+i*.26)+.13*cos(k*.89))
				if lower:hue=hue.darkened(.29)
				if k>=12:hue=hue.darkened(.19)
				_vertex(p,normal,hue,Vector2(p.z*.91,bands[k]*.48),JAW if lower else FACE)
				if i and k:_facet(n)

# The armour grows as overlapping keeled blades. Each section turns
# back under the rim, so it remains solid in a low view from the flank.
func _blade(a:Vector3,b:Vector3,face:Vector3,w:float,h:float,arc:float,shade:Color)->void:
	var axis:=a.direction_to(b)
	var x:=axis.cross(face).normalized()
	var y:=x.cross(axis)
	var seed:=a.dot(Vector3(12.2,38.7,21.4))
	var profile:=[Vector2(-1,0),Vector2(-.83,.24),Vector2(-.58,.26),
		Vector2(-.12,.91),Vector2(.0,1.),Vector2(.15,.83),Vector2(.61,.22),
		Vector2(.89,.21),Vector2(1.,.0),Vector2(.65,-.26),Vector2(.0,-.42),
		Vector2(-.62,-.23),Vector2(-1.,0.)]
	for i in 9:
		var t:=i*.125
		var point:=a.lerp(b,t)+y*arc*sin(PI*t)+x*w*(.113*sin(seed+5.4*t)+.18*t*t*cos(seed))
		var swell:=pow(1.-t*.998,.68)*(.62+.82*smoothstep(0.,.235+.101*sin(seed),t))
		var tangent:=(b-a+y*arc*PI*cos(PI*t)).normalized()
		var up:=x.cross(tangent)
		for j in profile.size():
			var q:Vector2=profile[j]
			var edge:=absf(q.x)
			var chip:=.093*sin(seed+i*3.93+q.x)+.068*cos(i*2.7+seed*3.1)-.24*pow(maxf(.0,cos(seed*4.3+2.7*i+q.x)),8.)
			var rib:=.021*cos(seed+7.*q.x-6.*t)
			var normal:Vector3
			if j in [0,8,12]:normal=x*q.x
			elif j>8:normal=(x*q.x*.56-up).normalized()
			else:normal=(x*signf(q.x)*h/w*(.97-edge*.47)+up).normalized()
			normal=(normal+axis*t*t*.26).normalized()
			var p:=point+swell*(x*q.x*w*(1.+chip*edge)+up*h*(q.y+rib))
			p+=tangent*w*.33*edge*swell*(chip-.4*edge)
			var tint:=shade.darkened(.43) if j>=9 and j<12 else shade
			if j in [0,1,7,8,12]:tint=tint.lerp(LIP,.22+.18*t+.15*sin(seed+15.*t))
			if j in [3,4]:tint=tint.lerp(LIP,.27+.13*cos(seed+8.*t))
			if j in [2,6]:tint=tint.darkened(.27)
			tint=tint.darkened(.44*(1.-smoothstep(.0,.36,t)))
			_vertex(p,normal,tint,Vector2(j/12.,t),ARMOUR,seed)
			if i and j:_facet(profile.size())

func _tail_coil()->void:
	# Draw a long S past the hock and turn only the last vertebrae on
	# itself. Derive each scale from the same section as its vertebra.
	var rows:=[[0,.878,-.846,.487,.426],[-.045,.808,-1.04,.42,.373],
		[-.093,.736,-1.34,.359,.326],[-.13,.646,-1.67,.323,.291],
		[-.126,.539,-2.015,.285,.264],[-.038,.43,-2.352,.252,.226],
		[.107,.354,-2.698,.217,.196],[.252,.312,-3.025,.175,.164],
		[.32,.292,-3.34,.148,.136],[.288,.303,-3.617,.124,.111],
		[.166,.344,-3.854,.097,.088],[-.045,.418,-4.019,.072,.063],
		[-.32,.521,-4.108,.053,.05],[-.568,.64,-4.086,.038,.038],
		[-.803,.783,-3.978,.004,.004]]
	# Reversed row order keeps the belly on the inside of the first bend.
	rows.reverse()
	_loft(rows,BASALT,24)
	for i in range(1,rows.size()-1):
		var r:Array=rows[i]
		var last:Array=rows[i-1]
		var a:=Vector3(r[0],r[1],r[2])
		var dir:=a.direction_to(Vector3(last[0],last[1],last[2]))
		var across:=Vector3.UP.cross(dir).normalized()
		var up:=dir.cross(across)
		var width:float=r[3]
		var length:=.154+width*.69
		var ridge:=a+up*width*.73
		var point:=ridge+dir*length+up*(.108+.23*width+.041*sin(2.7*i))
		_blade(ridge-dir*.081,point,up,width*.41,.044+width*.1,.024,BLUE)
		for s:float in [-1.,1.]:
			var out:=across*s
			var root:=a+(up*.37+out*.71)*width
			var end:=root+dir*length+(out+up*.54)*(.061+width*.18)
			_blade(root-dir*.083,end,out+up*.7,width*.46,.028+width*.13,.032,BASALT)
			if i%2==0:
				_quill([root,root+out*.038,root+dir*.127+out*.042,end],.014,.002,FROST,Finish.PEARL,6,5)
	_blade(Vector3(-.338,.527,-4.11),Vector3(-.954,.984,-3.85),Vector3.UP,.092,.057,-.083,CHITIN)

# An old break interrupts one crescent. Long flutes twist over the
# outside planes. The shorter horn ends on an uneven mineral section,
# the intact one curves back toward the poll.
func _crown(s:float)->void:
	var broken:=s>0.
	var knobs:=[Vector4(.193,1.992,1.501,.142),Vector4(.251,2.088,1.38,.191),
		Vector4(.357,2.201,1.197,.168),Vector4(.459,2.282,.997,.137),
		Vector4(.563,2.357,.77,.111),Vector4(.646,2.482,.539,.095),
		Vector4(.693,2.632,.362,.063),Vector4(.689,2.818,.259,.031),
		Vector4(.614,2.967,.248,.001)]
	if broken:
		knobs[3]=Vector4(.482,2.304,.986,.144)
		knobs[4]=Vector4(.603,2.417,.767,.117)
		knobs[5]=Vector4(.703,2.591,.565,.084)
		knobs[6]=Vector4(.767,2.746,.471,.061)
		knobs.resize(7)
	var steps:=(knobs.size()-1)*8
	var frame:=Vector3.RIGHT
	var last:=PackedVector3Array()
	var cap:=Vector3.ZERO
	var tip:=Vector3.UP
	var shell:=PackedVector3Array()
	for i in steps+1:
		var j:=mini(i/8,knobs.size()-2)
		var q:Vector4=knobs[j].cubic_interpolate(knobs[j+1],knobs[maxi(0,j-1)],knobs[mini(j+2,knobs.size()-1)],i/8.-j)
		shell.append(Vector3(q.x*s,q.y,q.z))
	for i in steps+1:
		var t:=float(i)/steps
		var j:=mini(i/8,knobs.size()-2)
		var q:Vector4=knobs[j].cubic_interpolate(knobs[j+1],knobs[maxi(0,j-1)],knobs[mini(j+2,knobs.size()-1)],i/8.-j)
		var axis:=shell[maxi(0,i-1)].direction_to(shell[mini(i+1,steps)])
		frame=frame.slide(axis).normalized()
		var up:=axis.cross(frame)
		cap=shell[i]
		tip=axis
		var radius:=q.w
		var breadth:=.71+.113*cos(4.5*t)
		for k in 37:
			var u:=k/36.
			var a:=TAU*u+t*.66*s+.105*cos(t*4.85+s)
			var fa:=4.*a+.31*sin(11.*t)
			var cut:=.117*cos(fa)+.071*cos(9.*a-1.42*t)+.042*sin(16.*a+2.6*t)
			var ridge:=.11*pow(maxf(.0,cos(6.*a-.24)),10.)
			var ring:=.058*cos(108.*t+1.3*sin(7.*a))*(1.-t)+.026*cos(135.*t+4.4*cos(2.*a))
			var chip:=.23*pow(maxf(.0,cos(28.*t+.68+sin(a*1.7))),22.)*pow(maxf(.0,cos(2.*a+1.)),8.)
			var qx:=sin(a)*breadth
			var qy:=cos(a)
			var n:=(frame*sin(a)/breadth+up*qy+axis*.14).normalized()
			var p:=cap+(frame*qx+up*qy)*radius*(1.+cut+ridge+ring-chip)
			if broken:
				var split:=smoothstep(.88,1.,t)
				p+=axis*split*(.066*sin(a*3.1)+.037*sin(a*5.)+.071*qx+.022*cos(13.*a))
			var hue:=CHITIN.lerp(LIP,.12+.38*t*t+.77*cut+1.62*ridge+ring-.8*chip)
			_vertex(p,n,hue,Vector2(u,t),SCYTHE)
			if i and k:_facet(37)
			if i==steps:last.append(p)
	if broken:
		for i in 4:
			for k in 37:
				var u:=k/36.
				var p:=last[k].lerp(cap-tip*.012,i/3.)
				var hue:=LIP.lerp(BASALT,.31*i+.16*cos(u*21.))
				_vertex(p,tip,hue,Vector2(u,.96-.02*i),SCYTHE)
				if k and i:_facet(37)
	for j in [5,13,19]:
		var root:=shell[j]+Vector3(s*.056,.015,.013)
		var end:=root+Vector3(s*(.226-.0048*j),.206+.11*cos(.441*j+s),-.303-.0068*j)
		_blade(root,end,Vector3(s,.42,.18),.124-.003*j,.13-.003*j,.054,CHITIN)
	# A broken parallel spur rises from the ear. It steps clear of the
	# upper arch, then turns back under it, leaving a notch of sky.
	var root:=Vector3(.269*s,1.957,1.304)
	var reach:=Vector3(.687*s,2.144+.044*s,.156-.083*s)
	ear_spur=true
	_keel(root,root+Vector3(.278*s,.042,-.19),reach+Vector3(-.041*s,-.135,.19),
		reach,Vector3(s,.45,.137),.115,.114,SLATE_GREY,21)
	ear_spur=false

const SLATE_GREY:=Color("#48596f")

func _eye_frame(s:float)->Basis:
	var n:=Vector3(s*.894,.076,.441).normalized()
	var along:=Vector3(-s*.441,0,.894).normalized()
	return Basis(along,n.cross(along)*-s,n)

func _eye_origin(s:float)->Vector3:
	return Vector3(s*.309,1.85+(.006 if s<0. else .0),1.653)

func _eye_edge(s:float,u:float,v:float)->Vector3:
	var curve:=pow(maxf(.0,1.-u*u),.85)
	var height:=(.026-.003*s)
	var sag:=.006*curve+.004*s*u*u
	var line:=-.018*u+sag
	return Vector3(u*.112,line+curve*height*v,.014+.036*curve*(1.-.154*v*v))

func _orbit(s:float)->void:
	var local:=_eye_frame(s)
	var eye:=_eye_origin(s)
	var normal:=local.z
	for i in 33:
		var u:float=clampf(i/16.-1.,-.998,.998)
		for j in 17:
			var v:float=j/8.-1.
			var shape:=_eye_edge(s,u,v)
			var weight:=1.-u*u
			var n:=(normal+local.x*u*.59+local.y*v*.41).normalized()
			_vertex(eye+local*shape,n,Color("#5fbed1"),Vector2(u,v),IRIS,v*weight*(.026-.003*s))
			if i and j:_facet(17)
	for edge:float in [-1.,1.]:
		var folds:=[Vector2(0.,-.019),Vector2(.0,.001),Vector2(.003,.008),
			Vector2(.007,.006),Vector2(.013,.001),Vector2(.018,-.003),
			Vector2(.026,.007),Vector2(.036,.004),Vector2(.044,-.006),
			Vector2(.051,-.002),Vector2(.065,-.009),Vector2(.079,-.027),
			Vector2(.084,-.076)]
		for i in 39:
			var u:=i/19.-1.
			var fade:=pow(maxf(.0,1.-u*u),.66)
			var lip:=_eye_edge(s,u,edge)
			var width:=.54+.46*fade
			for j in folds.size():
				var p:Vector2=folds[j]
				var q:=lip+Vector3(p.x*.62*u,p.x*edge*width,p.y*width)
				q.z-=.004*sin(5.*u+s)*j*.11
				q.y+=.004*cos(6.*u+s)*j*.09
				var tint:=INK if j<2 else (LIP if j==2 else (CHITIN if j<6 else BLUE))
				var n:Vector3=(normal+local.x*.43*u+local.y*edge*(.47 if j>3 else -.59)).normalized()
				var blink:=edge*fade*(.026-.003*s)*maxf(.0,1.-p.x*16.)
				_vertex(eye+local*q,n,tint,Vector2(u*.5+.5,j/12.),LID,blink)
				if i and j:_facet(folds.size())
	# The outer corner is pulled down by a healed split on the left.
	for j in 3:
		var a:=eye+local*Vector3(-.068-.018*j,.014-.013*j,.012)
		var b:=a+Vector3(.054*s,.008-.01*j,-.073)
		var c:=a+Vector3(.069*s,.013-.032*j,-.114)
		var d:=a+Vector3(.083*s,.063-.046*j,-.202)
		_quill([a,b,c,d],.007,.001,SLATE_GREY,Finish.SCALE,10,5)

func _nostril(s:float)->void:
	var n:=Vector3(s*.861,.375,.327).normalized()
	var x:=Vector3(-s*.243,-.586,.832).slide(n).normalized()
	var y:=x.cross(n).normalized()*s
	var root:=Vector3(s*.148,1.661,2.146)
	for i in 8:
		var r:float=[.01,.51,.73,.81,.94,1.08,1.26,1.69][i]
		var depth:float=[.022,.023,.024,.028,.041,.046,.039,-.026][i]
		for j in 29:
			var a:=TAU*j/28.
			var delta:=x*.059*cos(a)+y*.019*sin(a)*(1.-.52*cos(a))
			var p:=root+delta*r+n*depth*(1.-.21*sin(a))
			var tint:=INK if i<4 else (SLATE_GREY if i==5 else BLUE)
			_vertex(p,(n+delta.normalized()*(r-.87)).normalized(),tint,Vector2(j/28.,i/7.),ORBIT)
			if i and j:_facet(29)

func _fang(p:Vector3,s:float,height:float,w:float,age:float)->void:
	for i in 11:
		var t:=i*.1
		var base:=p+Vector3(s*.011*sin(t*PI),-t*height,(.028+.013*cos(age))*t-.067*t*t)
		var r:=w*pow(1.-t*.986,.81)*(.93+.19*sin(4.6*t))
		for j in 10:
			var u:=j/9.
			var n:=Vector3(sin(TAU*u),.0,cos(TAU*u))*(1.+.059*sin(6.*PI*u+2.17*t+age))
			var tint:=TOOTH.lerp(Color("#ddd2bb"),.32*t+.12*cos(u*23.+age))
			_vertex(base+n*r,(n+Vector3.DOWN*t*.32).normalized(),tint,Vector2(u,t),FANG)
			if i and j:_facet(10)

func _mask(s:float)->void:
	var side:=Vector3.RIGHT*s
	var air:=Vector3(s,.42,.18)
	_orbit(s)
	_nostril(s)
	# Brow shields sweep up away from the aperture. The lower cheek
	# wraps toward the ear in three overlapping scales of different ages.
	_blade(Vector3(.209*s,1.854,1.812),Vector3(.442*s,2.117,1.218),air,.102,.107,.041,BASALT)
	_blade(Vector3(.196*s,1.899,1.708),Vector3(.372*s,2.238,1.158),air,.12,.105,.038,CHITIN)
	_blade(Vector3(.141*s,1.831,1.894),Vector3(.269*s,2.177,1.566),Vector3(s,1.,.51),.091,.081,.017,BLUE)
	_blade(Vector3(.267*s,1.717,1.731),Vector3(.436*s,1.816,1.227),side,.059,.072,.036,BLUE)
	# All five tips follow the cheek. Leaving some of them in the chest
	# frame made long flattened slivers crossing the entire neck.
	ear_spur=true
	_blade(Vector3(.296*s,1.677,1.588),Vector3(.502*s,1.653,1.054),side,.105,.086,.036,BASALT)
	_blade(Vector3(.293*s,1.578,1.539),Vector3(.412*s,1.549,1.127),side,.083,.061,.029,SLATE_GREY)
	for i in 5:
		var noise:=cos(6.52*i+.438*i*i+s)
		var p:=Vector3(s*(.261+.017*i),2.017-.098*i,1.489-.038*i)
		var end:=p+Vector3(s*(.236+.058*noise),.213-.066*i+.065*noise,-.427-.208*absf(noise))
		_blade(p,end,air,.123-.004*i,.093,.017+.042*noise,CHITIN if i%2 else BLUE)
		_blade(p+Vector3(.021*s,-.011,.036),end.lerp(p,.37)+Vector3(.06*s,-.049,0),air,.068,.043,.039,BASALT)
	ear_spur=false
	# The nasal arch is broad behind the paired vents.
	_blade(Vector3(.074*s,1.688,2.173),Vector3(.161*s,1.942,1.823),air,.059,.039,.018,BASALT)
	for i in 5:
		var p:=Vector3(s*(.146+.017*i),1.624+.031*i,2.142-.072*i)
		_blade(p,p+Vector3(.051*s,.083,-.123-.031*cos(i*2.7)),side,.036,.031,.009,SLATE_GREY)
	# Not every tooth survived. The long pair brackets several broken
	# points and an uneven gap where one of the tusks was lost.
	var row:=[Vector4(.331,1.65,1.565,.119),Vector4(.288,1.668,1.68,.125),
		Vector4(.25,1.636,1.768,.086),Vector4(.221,1.612,1.853,.11),
		Vector4(.194,1.573,1.946,.167),Vector4(.179,1.557,2.008,.102),
		Vector4(.155,1.531,2.082,.071),Vector4(.149,1.519,2.146,.083),
		Vector4(.106,1.493,2.23,.091)]
	var gum:=[[s*.298,1.597,1.478,.04,.034]]
	for i in row.size():
		var r:Vector4=row[i]
		gum.append([s*(r.x-.019),r.y+.018,r.z,.061-.0026*i,.071-.0048*i])
		if (i==3 and s>0.) or (i==6 and s<0.):continue
		var w:float=[.029,.026,.018,.021,.032,.02,.014,.017,.019][i]
		var root:=Vector3(s*r.x,r.y,r.z)
		_fang(root,s,r.w*(.97+.16*sin(i*3.47+s)),w*1.07,i*.83)
	# A worn, continuous lip draws over the wide roots. The upper
	# teeth leave short irregular traces between the jaws.
	gum.append([s*.041,1.469,2.309,.019,.012])
	_loft(gum,CHITIN,13)
	_quill([Vector3(s*.286,1.55,1.482),Vector3(s*.235,1.614,1.74),
		Vector3(s*.147,1.439,2.067),Vector3(s*.072,1.429,2.234)],.036,.016,BLUE,JAW,26,8)
	_blade(Vector3(.158*s,1.461,1.537),Vector3(.321*s,1.193,1.208),side,.072,.043,.013,CHITIN)
	_blade(Vector3(.092*s,1.436,1.794),Vector3(.144*s,1.279,1.542),side,.049,.026,.021,BASALT)
	# Fine sensory filaments give the lower jaw a soft edge.
	for j in 3:
		var a:=Vector3(s*(.14+.034*j),1.456+.018*j,1.88-.101*j)
		_quill([a,a+Vector3(s*.196,-.016,-.103),
			a+Vector3(s*.472,-.069-.029*j,-.207),a+Vector3(s*(.491+.079*j),-.309-.127*j,-.719-.066*j)],
			.0053-.00086*j,.00046,LIP,Finish.PEARL,24,5,true)

func _cervical(t:float)->Vector3:
	return Vector3(0.,1.161,.812).bezier_interpolate(Vector3(0.,1.247,1.29),
		Vector3(0.,1.698,1.607),Vector3(0.,1.695,2.369),t)

func _dorsal(t:float)->Vector3:
	return (_cervical(t+.003)-_cervical(t-.003)).cross(Vector3.RIGHT).normalized()

func _radius(t:float)->float:
	return .241+.353*pow(1.-t,3.8)-.052*smoothstep(.8,1.,t)

func _depth(t:float)->float:
	return .246+.292*pow(1.-t,2.96)-.075*smoothstep(.82,1.,t)

func _mantle(s:float)->void:
	var side:=Vector3.RIGHT*s
	axial=true
	# Three overlapping courses run back towards the shoulder. The
	# lowest one ends under the ears instead of projecting past the jaw.
	for j in 3:
		for i in 10:
			var t:=.10+i*.082
			var drift:=sin(27.*t+1.87*j+s)
			var angle:=.63+.54*j+.035*drift
			var above:=_dorsal(t)
			var normal:=side*sin(angle)+above*cos(angle)
			var root:=_cervical(t)+(side*sin(angle)*_radius(t)+above*cos(angle)*_depth(t))*.93
			var reach:=.264+.053*drift+.032*cos(i*3.62+j*.72)
			var tip:=root+normal*(.076+.037*drift)+Vector3(s*.036,.084-.051*j,-reach)
			_blade(root,tip,normal,.097-.011*j,.064-.01*j,.033+.015*drift,BLUE if j!=1 else BASALT)
			if j==1 and i%3!=0:
				var p:=root.lerp(tip,.19)
				_quill([p,p+side*.056,tip+Vector3(-.031*s,-.019,.066),tip],.007,.001,FROST,Finish.PEARL,8,5)
	# V-shaped ventral scutes wrap the larynx.
	for i in 12:
		var t:=.09+i*.07
		var c:=_cervical(t)
		var ventral:=-_dorsal(t)
		var reach:=side*_radius(t)
		var bottom:=ventral*_depth(t)
		_keel(c+bottom*.96+Vector3.BACK*.041,c+bottom*1.12+reach*.49,
			c+reach*.91+bottom*.77,c+reach*.93+bottom*.24-Vector3.BACK*.073,
			ventral+side*.49,.105-.041*t,.042-.016*t,SLATE_GREY if i%2 else BLUE,10,false)
	_reef_frill(s)
	axial=false
	# Two courses of flanking plates run over the haunches, with a
	# clear space between them for the rider's shin and the cinch.
	for i in 4:
		var root:=Vector3(.366*s,1.189-.093*i,-.528)
		var end:=Vector3((.46+.054*i)*s,1.211-.141*i,-1.18+.067*i)
		_blade(root,end,side+Vector3.UP*.53,.136,.092,.057,BASALT)
		var scapula:=Vector3(s*(.287+.055*i),1.388-.107*i,.945)
		var shoulder:=Vector3(s*(.67+.015*i),1.32-.124*i,.388)
		_blade(scapula,shoulder,side+Vector3.UP*.54,.122,.098,.039,BLUE)
	_blade(Vector3(s*.243,1.206,-.597),Vector3(.367*s,1.424,-1.307),Vector3.UP,.127,.098,.054,CHITIN)

# Cross-grain layers of blue-black shell. A thin seam of pale mineral
# branches along the crest and disappears at the chipped outer edge.
func _reef_frill(s:float)->void:
	var side:=Vector3.RIGHT*s
	for j in 13:
		var t:=.157+.06*j
		var c:=_cervical(t)
		var normal:=_dorsal(t)
		var along:=_cervical(t-.01).direction_to(_cervical(t+.01))
		var swell:=pow(sin(PI*(j+.5)/13.),1.3)
		for band in 2:
			var a:=.57+band*.81+.061*sin(j*2.7+band)
			var out:=side*sin(a)+normal*cos(a)
			var base:=c+side*_radius(t)*sin(a)+normal*_depth(t)*cos(a)
			var root:=base-out*.041+along*.072
			var cusp:=base+out*(.105+swell*.1)+normal*.026-along*.048
			var chipped:=.033*cos(2.07*j+s+band*.61)
			var tip:=base-along*(.196+.18*swell+chipped)+out*(.161+.1*swell)+normal*(.12-band*.157)
			var edge:=cusp.lerp(tip,.53)+out*.052
			var ink:=Color("15273c").lerp(Color("347780"),.23+chipped*3.+swell*.35)
			_keel(root,cusp,edge,tip,out,.119-.023*band,.071-.017*band,ink,10)
			var keel:=cusp+out*.071
			var ridge:=edge+out*.014
			_quill([root,keel,ridge,tip],.017,.002,FROST if j%4 else Color("958771"),Finish.PEARL,9,6)
			if j%3!=1:
				var fork:=root.bezier_interpolate(keel,ridge,tip,.48)
				var crack:=out.cross(along)*(.047*s)
				_quill([fork,fork+crack*.62,tip.lerp(ridge,.84)+crack,tip.lerp(ridge,.44)],.007,.001,BLUE,Finish.PEARL,6,5)

# Corrugated nacre grows in overlapping courses over the shoulder and
# the haunch. Work in the final saddle frame, clear of the rider's knees.
func _lamellae(s:float)->void:
	seat_pass=true
	var side:=Vector3.RIGHT*s
	for front in [true,false]:
		for i in 7:
			var t:=i/6.
			var ridge:=sin(PI*t)
			var z:float=(1.87 if front else -.57)-.124*i
			var crown:float=(1.308 if front else 1.214)+.064*ridge
			for layer in 2:
				var tip_height:float=(.35 if front else .24)-.215*layer+.185*ridge-.047*t
				var jut:=.095*sin(1.71*i+layer*.83)
				var a:=Vector3(s*(.226+.102*layer),crown-.173*layer,z)
				var b:=a+Vector3(s*.142,.106-.027*layer,-.107)
				var c:=a+Vector3(s*(.205+.135*layer),tip_height*.95,-.47+jut)
				var tip:=a+Vector3(s*(.24+.166*layer),tip_height,-.652+jut)
				var normal:=(side+Vector3.UP*(.88-.37*layer)).normalized()
				var ink:=Color("15293b").lerp(Color("386b70"),.21+.53*ridge-.15*layer)
				_keel(a,b,c,tip,normal,.144-.025*layer,.069-.014*layer,ink,13)
				var lip:=b+normal*.072
				var spine:=c+normal*.036
				var salt:=Color("7e9f9e").lerp(Color("d2ac70"),.28+.26*sin(i*2.7))
				_quill([a,lip,spine,tip],.019,.001,salt,Finish.PEARL,12,6)
				if i%2==layer:
					_quill([a,lip-side*.046,spine-side*.025,tip],.008,.001,FROST,Finish.PEARL,10,5)
	seat_pass=false

func _bridle(s:float)->void:
	# Two worn gunmetal strips retain the cut of the padded breast
	# collar. Their ends tuck beneath the central shield at the throat.
	axial=true
	var a:=Vector3(s*.416,1.297,.254)
	var b:=Vector3(s*.907,1.205,.723)
	var c:=Vector3(s*.468,.927,1.111)
	var d:=Vector3(0.,.892,1.247)
	for y in [-.058,.0,.058]:
		var shift:=Vector3(0.,y,0.)
		_quill([a+shift,b+shift,c+shift,d+shift], .032 if y==0. else .007,.031 if y==0. else .006,CHITIN if y==0. else LIP,Finish.SCALE if y==0. else Finish.BRASS,24)
	_blade(Vector3(s*.151,.967,1.231),Vector3(0,.718,1.095),Vector3.BACK,.099,.063,.029,CHITIN)
	axial=false
	for z in [-.423,.135]:
		_quill([Vector3(0,1.402,z),Vector3(s*.465,1.48,z),Vector3(s*.689,.784,z),Vector3(s*.35,.698,z)],.032,.024,CHITIN,Finish.BRASS)

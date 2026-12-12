extends Node3D
# The north embankment is built in the local frame of each playable chamber.
# A moving landmark, a near row of lanterns, and a carved skyline are packed
# into few draws. Nothing here owns combat, lights, the floor, or collision.
const Stone=preload("res://code/sea_stone.gd")
const X:=Vector3.RIGHT
const U:=Vector3.UP
const Z:=Vector3.BACK
const D:=Color("1c2936")
const B:=Color("a57e4f")
const G:=Color("d4b377")
const W:=Color("beceb9")
const A:=Color("eac884")
const O:=Color("584339")
const F:=Color("817058")
const S:=Color("9bb3c1")
const NAMES:=[
	"Ringers' Landing","The Broken Escapement",
	"Vault of Facets","The Witness Well",
	"Pilgrims' Ascent","The Watcher's Pyre",
	"Salt Pipes","The Singing Shrouds",
	"Winter Procession","Throne Without a King",
	"The Burnt Orchard","The Hanging Censer",
	"Cradle of Nacre","Nursery of the Lost",
	"Parallax","The Blind Observatory",
	"Foundering","The Lantern Salvage",
	"Cloister of Silence","The Book of Oaths"]
const PALETTES:=[
	["46535e","3c7778","97d7e9"],["46607a","44899d","7ee8e3"],
	["566378","3c526b","95c7ea"],["627575","3b857c","87e9d8"],
	["617187","47738e","a1e1f3"],["534c4b","497068","80e4ca"],
	["75746a","4b817b","9deaeb"],["3d445e","505887","a6bff6"],
	["354759","337477","71e8cd"],["647580","385171","b3e8fa"]]
enum { SWAY, ROLL, TURN, RISE, DRIFT, GLOW, GAZE, ROCK }

static var _common:ShaderMaterial
static var _cache:={}
var _stone:Stone
var _m
var _random:=RandomNumberGenerator.new()
var _rock:Color
var _wash:Color
var _gleam:Color
var _parts:={}
var _movables:Array[MeshInstance3D]=[]
var _motion:Array[Vector4]=[]
var _rest:=PackedVector3Array()
var _time:=0.
var _near:=0.

func build(site:int,leg:int)->void:
	if site<0 or site>9 or leg<0 or leg>1 or not _movables.is_empty():return
	var id:=site*2+leg
	if not _common:
		_common=ShaderMaterial.new()
		_common.shader=Stone.MAT
		_common.set_shader_parameter("slate",preload("res://art/slate.webp"))
		_common.set_shader_parameter("etch",preload("res://art/etching.webp"))
	if not _cache.has(id):
		_rock=Color(PALETTES[site][0])
		_wash=Color(PALETTES[site][1])
		_gleam=Color(PALETTES[site][2])
		_random.seed=3673+id*197
		_stone=Stone.new()
		_m=_stone.m
		_quay(leg)
		match id:
			0:_belfry()
			1:_escapement()
			2:_prisms()
			3:_iris()
			4:_stair()
			5:_watch()
			6:_pipes()
			7:_harp()
			8:_procession()
			9:_throne()
			10:_orchard()
			11:_censer()
			12:_cradle()
			13:_columbarium()
			14:_eclipse()
			15:_observatory()
			16:_wreck()
			17:_salvage()
			18:_cloister()
			19:_oaths()
		var pieces:Dictionary=_m.finish()
		for key:String in pieces:
			if key!="body":pieces[key].append(_parts[key])
			pieces[key][0].surface_set_material(0,_common)
		if _cache.size()>=4:_cache.erase(_cache.keys()[0])
		_cache[id]=pieces
		_stone=null
		_m=null
		_parts.clear()
	for key:String in _cache[id]:
		var data:Array=_cache[id][key]
		var piece:=MeshInstance3D.new()
		piece.name=NAMES[id] if key=="body" else key
		piece.mesh=data[0]
		piece.position=data[1]
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(piece)
		if key=="body":continue
		_movables.append(piece)
		_rest.append(data[1])
		_motion.append(data[2])
	_time=leg*1.721+site*.934
	_process(0.)

func _process(dt:float)->void:
	if _movables.is_empty() or not is_visible_in_tree():return
	var camera:=get_viewport().get_camera_3d()
	if camera:
		var at:=to_local(camera.global_position)
		if absf(at.x)>60.:return
		_near=lerpf(_near,clampf(at.x,-16.,16.),1.-exp(-dt*5.2))
	_time+=dt
	for i in _movables.size():
		var p:=_movables[i]
		var act:=_motion[i]
		var rest:=_rest[i]
		var phase:=act.y*_time+act.w
		var amount:=sin(phase)*act.z
		match int(act.x):
			SWAY:p.rotation.z=amount
			ROLL:p.rotation.z=phase
			TURN:p.rotation.y=phase
			RISE:p.position=rest+U*amount
			DRIFT:p.position=rest+Vector3(amount,.14*cos(phase*1.47),.081*sin(phase*1.69))
			GLOW:
				var lit:=1.-smoothstep(.75,5.6,absf(_near-rest.x))
				p.position=rest+U*(amount+.257*lit)
				p.scale=Vector3.ONE*(.75+.304*lit+.057*sin(phase*2.7))
			GAZE:p.position=rest+X*(amount+clampf(_near*.046,-.42,.42))+U*.117*sin(phase*1.31)
			ROCK:p.rotation.x=amount

func _joint(title:String,pivot:Vector3,how:int,hz:float,extent:=1.,offset:=.0)->void:
	_m.part(title,pivot)
	_parts[title]=Vector4(how,hz,extent,offset)

func _fixed()->void:
	_m.part("body")

func _stonework(p:Vector3,size:Vector3,c:Color,kind:=0,frame:=Basis.IDENTITY)->void:
	_stone.block(p,size,c,kind,frame)

func _line(a:Vector3,b:Vector3,width:float,c:Color,k:=2,n:=6)->void:
	_m.tube([a,b],[width,width],c,k,n)

func _round(p:Vector3,r:float,c:Color,k:=2,n:=10)->void:
	_m.ball(p,Vector3.ONE*r,c,k,Vector3.ZERO,n)

func _strut(a:Vector3,b:Vector3,width:float,c:Color,k:=0)->void:
	_stone.bar(a,b,width,width,c,k)

func _dais(p:Vector3,w:float,d:float,h:float,steps:int)->void:
	for i in steps:
		var span:=Vector3(w-.497*i,h/steps,d-.348*i)
		var q:=p+U*(i+.5)*(h/steps)
		_stonework(q,span,_rock.lerp(D,.16+.081*(i%3)))
		_stonework(q+U*(.434*h/steps),Vector3(span.x+.067,.102,span.z+.054),_wash if i==steps-1 else _rock.lightened(.146))
		if i<steps-1:continue
		var top:=q+U*(.434*h/steps+.055)
		for s:float in [-1.,1.]:
			_stonework(top+X*s*(span.x*.5-.131),Vector3(.108,.047,span.z-.169),B,2)
			_stonework(top+Z*s*(span.z*.5-.131),Vector3(span.x-.162,.047,.108),B,2)
			for j in 3:
				var a:=top+X*s*(span.x*.5-.392-.416*j)
				_stonework(a,Vector3(.093,.029,span.z-.446),B,2)
		var radius:=span.z*.449
		_m.ring(top,U,radius,.038,B)
		for j in 8:
			var axis:=Z.rotated(U,j*TAU/8.)
			var side:=axis.cross(U)
			_stone.face(top,top+axis*.284*radius+side*.177*radius,top+axis*radius,top+axis*.291*radius-side*.139*radius,G,2)

func _pier(o:Vector3,h:float,r:float)->void:
	_stone.column(o,h,r,_rock,_wash.lerp(W,.24))
	for s:float in [-1.,1.]:
		var p:=o+Z*r*.986+X*r*s*.42
		_line(p+U*.221*h,p+U*.708*h,.043,B,2,5)
	var a:=o+Z*r*1.35+U*h*.801
	_m.gem(a-U*.286,a+U*.227,.108,_gleam)

func _chain(a:Vector3,b:Vector3,drop:float,w:=.035)->void:
	var path:=[a,a.lerp(b,.25)-U*.739*drop,a.lerp(b,.5)-U*drop,a.lerp(b,.75)-U*.739*drop,b]
	_m.tube(path,[w,w,w,w,w],B,2,5)
	for j in 3:
		_round(path[j+1],w*1.87,G,2,6)

func _pennant(a:Vector3,w:float,h:float,signet:=true)->void:
	_line(a-X*w*.64,a+X*w*.64,.075,B)
	var last:=a-X*w*.5
	var foot:=last-U*h*.753
	for i in range(1,13):
		var t:=i/12.
		var q:=a+X*w*(t-.5)+Z*(.068*sin(t*PI*5.))
		var e:=q-U*h*(1.-absf(t-.5)*.49)+Z*(.082*cos(t*PI*4.)+.096)
		_stone.face(last,q,e,foot,_wash.lightened(.056*sin(t*12.)))
		_line(foot,e,.019,G,2,4)
		if i in [1,12]:_line(q,e,.031,G,2,4)
		last=q
		foot=e
	if signet:
		var o:=a-U*h*.426+Z*.264
		_m.ring(o,Z,w*.27,.038,G)
		_m.gem(o-U*w*.393,o+U*w*.483,w*.109,_gleam)

func _quay(leg:int)->void:
	# Leave the whole playing field open. Deep stepped footings read
	# as part of the bank even when the camera pitches down at the bridge.
	for j in range(-4,5):
		var p:=X*3.153*j-Z*16.978
		var depth:=8.341+.54*sin(j*2.03+leg)
		_stonework(p-U*1.188,Vector3(3.094,2.218,depth),_rock.darkened(.24))
		_stonework(p-U*.117,Vector3(3.134,.236,depth+.093),_rock.lerp(_wash,.14*(j%3+1)))
		var ledge:=p+Z*depth*.5
		_stonework(ledge-U*.327,Vector3(3.167,.142,.118),B,2)
		for n in 3:
			var a:=ledge+X*(n-1)*.988+Z*_random.randf_range(.047,.579)
			var h:=_random.randf_range(.337,1.039)
			var basis:=Basis.from_euler(Vector3(.143*sin(j*1.37),_random.randf(),.247*cos(n)))
			_stonework(a-U*.566,Vector3(.833,h*1.89,.974),_rock.darkened(.11*n),0,basis)
	var prev:=Vector3.ZERO
	for j in 5:
		var p:=X*(j-2.)*5.746-Z*12.334
		_stonework(p-U*.32,Vector3(1.015,2.061,1.056),_rock)
		for y:float in [.194,.712]:_stonework(p+U*y,Vector3(1.114,.119,1.08),B,2)
		var hook:=p+U*1.084
		if j:
			if leg:
				_chain(prev,hook,.844,.046)
			else:
				var a:=prev-U*.688
				var b:=hook-U*.688
				_stone.bar(a,b,.284,.164,_rock.lightened(.158))
				for k in range(1,6):
					var axis:=a.lerp(b,k/6.)
					var peak:=.317+.146*cos(k*2.965)
					_m.gem(axis-U*.055,axis+U*peak,.147,_wash,2)
		prev=hook
		_m.tube([p+U*.759,p+U*.914,hook],[.436,.274,.387],_wash,2,8)
		var lantern:=hook+U*.348
		_joint("Lamplight%d"%j,lantern,GLOW,1.82,.041,-j*.708)
		_m.gem(lantern-U*.197,lantern+U*.287,.143,_gleam)
		_fixed()

# Drowned Belfry. The first bell is still hung. The gear that once
# regulated the second now turns alone above the collapsed bell mouth.
func _bell(top:Vector3,h:float)->void:
	var mouth:=top-U*h
	_m.tube([top,top-U*h*.124,top-U*h*.257,top-U*h*.691,top-U*h*.84,mouth],
			[.08*h,.191*h,.253*h,.287*h,.38*h,.476*h],_wash,2,20)
	for i in 4:
		var d:float=[.206,.339,.714,.961][i]
		var radius:float=[.238,.268,.303,.453][i]
		_m.ring(top-U*d*h,U,h*radius,.021*h,B)
	_m.ring(top+U*h*.045,Z,.122*h,.036*h,G)
	for j in 10:
		var out:=Z.rotated(U,j*TAU/10.)
		var p:=mouth+out*.298*h+U*.26*h
		_m.blade(p,p+U*.204*h+out*.028*h,top-U*.29*h+out*.25*h,.092*h,G,2,out)
	_line(mouth+U*.133*h,mouth-U*.106*h,.044*h,D)
	_round(mouth-U*h*.157,.094*h,G)

func _belfry()->void:
	var p:=-Z*16.642
	for x:float in [-11.4,-5.431,5.431,11.4]:
		var h:=8.36 if absf(x)<7. else 5.43
		var a:=p+X*x
		_pier(a,h,.79)
		_m.gem(a+U*h,a+U*(h+1.714),.48,_wash,2)
		_stone.lamp(a+U*4.52+Z*1.205,_gleam,.487)
		if absf(x)>7.:
			var b:=p+X*signf(x)*5.431
			_stone.arch(a+U*5.16,b+U*5.16,2.78,.436,_rock)
			_chain(a+U*5.12,b+U*6.41,1.41)
			_bell(a.lerp(b,.5)+U*4.12,2.345)
	_stone.arch(p-X*5.431+U*8.27,p+X*5.431+U*8.27,4.047,.815,_rock)
	var top:=p+U*8.679
	_stonework(top,Vector3(12.16,.482,.843),O)
	for s:float in [-1.,1.]:
		_strut(top+X*5.457*s,top+X*.189*s+U*3.151,.231,B,2)
		_chain(top+X*.366*s,top+X*5.372*s,1.475)
	_dais(p,7.143,4.572,.946,3)
	_joint("Toll",top,SWAY,1.03,.187)
	_bell(top-U*.478,5.643)
	_fixed()

func _escapement()->void:
	var p:=-Z*17.488
	for i in 5:
		var x:=(i-2.)*5.695
		var o:=p+X*x-Z*1.81
		var h:=6.987 if i>0 else 4.369
		_pier(o,h,.732)
		if i>1:_stone.arch(o+U*h,o-X*5.695+U*h,2.086,.416,_rock)
	var axle:=p+U*5.118-X*1.04+Z*1.026
	_line(axle-Z*4.318,axle+Z*1.499,.55,D)
	for s:float in [-1.,1.]:
		_strut(axle+Z*1.317,axle+X*s*3.589-U*5.116+Z*1.317,.458,O)
		_stonework(p+X*s*9.728+U*4.902,Vector3(.472,9.864,.636),O)
		_chain(p+X*s*9.728+U*9.863,axle+U*3.147,.762)
		var q:=p+X*s*9.714+U*4.61
		_line(q+U*5.391,q,.066,G)
		_joint("Counterweight%d"%int(s+1),q,RISE,.906,.592,PI if s>0 else .0)
		_bell(q,2.891)
		_fixed()
	_joint("Escapement",axle,ROLL,-.138)
	for r:float in [.97,3.713,4.266]:
		_m.ring(axle,Z,r,.169,B)
		_m.ring(axle+Z*.136,Z,r,.033,G)
	for j in 24:
		var axis:=U.rotated(Z,TAU*j/24.)
		var edge:=axle+axis*4.376
		_stonework(edge,Vector3(.367,.711,.634),_wash,2,Basis(Z,TAU*j/24.))
		if j%2==0:
			_strut(axle+axis*.841,axle+axis*3.788,.214,B,2)
			_m.gem(edge+Z*.341,edge+Z*.563,.154,_gleam)
	_fixed()

func _frost(p:Vector3,h:float,number:=5)->void:
	for j in number:
		var s:=j/float(number-1)-.5
		var axis:=Vector3(s*.928,1.,.092*cos(j*2.7))
		var q:=p+X*s*h*.397
		var tip:=q+axis*h*(1.-absf(s)*.64)*_random.randf_range(.837,1.173)
		_m.gem(q,tip,h*(.079+.061*(1.-absf(s))),_wash.lerp(S,.18+.097*(j%3)),2)
		if j%2==0:
			_m.gem(q+Z*.129,tip+Z*.111-U*.104,h*.046,_gleam)

func _prisms()->void:
	var o:=-Z*16.873
	for j in range(-3,4):
		var p:=o+X*j*3.556-Z*(1.84*cos(j*.821))
		var h:=7.839+.853*cos(j*1.163)
		var rot:=Basis(Z,.089*j)
		_dais(p,3.376,3.078,.981,2)
		var mid:=p+U*(h*.5+.214)
		_stonework(mid,Vector3(2.671,h-.429,.684),_rock.darkened(.21),2,rot)
		_stonework(mid+Z*.375,Vector3(2.437,h-.662,.091),_wash,2,rot)
		for s:float in [-1.,1.]:
			var rail:=mid+rot.x*1.214*s+Z*.491
			_line(rail-rot.y*(h*.5-.327),rail+rot.y*(h*.5-.327),.076,S)
			var left:=mid+Z*.463+rot.x*s*1.018
			_strut(mid+Z*.463+rot.y*2.451,left,.084,W,2)
			_strut(mid+Z*.463-rot.y*2.451,left,.084,W,2)
			_m.gem(mid+rot.y*(h*.5)+rot.x*.592*s,mid+rot.y*(h*.5+1.366)+rot.x*.796*s,.377,_rock.lightened(.217),2)
		_m.gem(mid-U*1.796+Z*.489,mid+U*1.133+Z*.489,.381,_gleam)
	for s:float in [-1.,1.]:_frost(o+X*s*10.52+Z*2.128,5.532,7)
	var school:=o+U*2.146+Z*3.277
	_joint("GlassShoal",school,DRIFT,.386,.957)
	for i in 17:
		var p:=school+Vector3((i-8)*.665,1.167*sin(i*.486)+.343*cos(5.043*i),.379*cos(i*1.747))
		var r:=.147+.044*sin(i*1.835)
		_m.ball(p,Vector3(2.127,1.,.629)*r,_gleam,3,Vector3.ZERO,7)
		_m.blade(p-X*r*1.32,p-X*r*2.064,p-X*r*3.367,r*1.438,_wash,2,Z)
	_fixed()

func _iris()->void:
	var p:=-Z*16.772
	for s:float in [-1.,1.]:
		_frost(p+X*s*10.434,8.149,6)
		_frost(p+X*s*7.022+Z*2.541,3.785,5)
		var start:=p+X*s*5.64
		_m.tube([start,start+X*s*1.238+U*2.021,p+X*s*4.716+U*4.426,p+X*s*4.512+U*7.459,p+X*s*2.058+U*10.592],
				[1.114,.883,.496,.439,.052],_wash,2,12)
	_dais(p,11.876,5.319,1.427,4)
	var eye:=p+U*5.841
	for k in 3:
		_m.ring(eye+Z*.166*k,Z,3.573+.217*k,.241-.049*k,[W,_rock,B][k])
	for i in 24:
		var q:=eye+U.rotated(Z,TAU*i/24.)*3.923+Z*.647
		_m.gem(q,q+Z*.299,.233,_gleam if i%3==0 else G,3 if i%3==0 else 2)
	_m.ball(eye,Vector3(3.488,2.811,1.077),_rock.lightened(.167),2,Vector3.ZERO,26)
	for s:float in [-1.,1.]:
		var apex:=eye+U*s*1.983+Z*.919
		var side:=eye+U*s*1.461
		var arr:=[eye-X*3.451,side-X*1.927+Z*.783,apex,side+X*1.927+Z*.783,eye+X*3.451]
		_m.tube(arr,[.164,.314,.396,.314,.164],_wash,2,12)
	_joint("Unblinking",eye,GAZE,.677,.289)
	var iris:=eye+Z*1.051
	_m.ball(iris,Vector3(1.544,1.52,.392),_gleam,3,Vector3.ZERO,24)
	_m.ring(iris+Z*.087,Z,1.515,.102,B)
	_m.ball(iris+Z*.318,Vector3(.357,1.419,.173),D,2,Vector3.ZERO,16)
	_round(iris+Z*.458-X*.371+U*.482,.163,W,3)
	_fixed()

func _fire(p:Vector3,s:float,lit:bool)->void:
	_m.tube([p,p+U*.802*s,p+U*1.231*s],[.477*s,.277*s,.718*s],_rock,0,9)
	_m.ring(p+U*1.202*s,U,.723*s,.047*s,G)
	for j in 8:
		var q:=p+U*1.243*s
		var ray:=X.rotated(U,TAU*j/8.)*s
		_m.blade(q+ray*.619,q+ray*.834+U*.317*s,q+ray*.708+U*.593*s,.104*s,B,2,ray)
		if lit:
			_m.blade(q+ray*.293,q+ray*.424+U*.679*s,q+ray*.217+U*s*(.931+.294*cos(j*7.211)),.267*s,A if j%2 else _gleam,3,ray)

func _stair()->void:
	var o:=-Z*16.884
	for i in 30:
		var h:=.271*(i+1)
		var p:=o+X*(i-14.5)*.753-Z*i*.052
		_stonework(p+U*(h*.5),Vector3(.762,h,4.35),_rock.lerp(D,.093*(i%3)))
		_stonework(p+U*h,Vector3(.803,.096,4.431),S)
		if i%5==1:
			var start:=p+U*h-Z*1.458
			_pier(start,3.133,.427)
			_m.gem(start+U*3.147,start+U*4.083,.326,_wash,2)
			_fire(p+U*h+Z*1.55,.891,i==1)
	_strut(o-X*11.676+Z*2.239-U*.433,o+X*11.318+Z*2.239+U*7.798-Z*1.508,.197,B,2)
	for j in range(-2,3):
		var p:=o+X*j*4.713+Z*3.43
		var h:=1.397+.53*(j+2)
		_pier(p,h,.537)
		_pennant(p+U*h+Z*.892,1.164,h*.816)
	var c:=o-X*9.787+U*2.083+Z*1.444
	_joint("LostSparks",c,RISE,1.091,.434)
	for j in 37:
		var p:=c+Vector3(j*.389,.091*j+.719*sin(j*.442),.27*cos(j*5.31))
		_round(p,.024+.047*_random.randf(),A if j%3 else W,3,6)
	_fixed()

func _watch()->void:
	var o:=-Z*17.822
	_dais(o,12.76,6.879,1.647,5)
	for s:float in [-1.,1.]:
		var a:=o+X*s*9.875+Z*.658
		_pier(a,7.648,.85)
		_pennant(a+U*7.547+Z*1.474,2.097,5.86)
		_fire(a+U*7.648,1.446,false)
		_chain(a+U*6.456,o+U*8.789,1.726)
	# A carved drake's skull has split the wall above the last living coal.
	var skull:=o+U*6.311
	_pier(o-Z*1.516+U*1.637,5.494,1.161)
	for s:float in [-1.,1.]:
		_m.tube([o+X*s*3.747+U*1.636,o+X*s*2.813+U*2.859,skull+X*s*1.679-Z*1.341],
				[.728,.426,.194],_wash,2,9)
	_m.tube([skull-Z*2.36,skull-Z*.837,skull+Z*.628,skull+Z*1.633-U*.417,skull+Z*2.796-U*.704,skull+Z*3.552-U*.99,skull+Z*3.908-U*1.182],
			[Vector2(1.652,1.414),Vector2(2.646,1.921),Vector2(2.273,1.646),Vector2(1.614,1.126),Vector2(1.211,.686),Vector2(1.497,.723),Vector2(1.172,.391)],_rock,0,15)
	for j in 4:
		var root:=skull+U*(1.281+.197*j)-Z*(.678*j-.793)
		_m.blade(root-Z*.18,root+U*.759-Z*.419,root+U*(.852+.129*j)-Z*1.531,.413,W,2,X)
	for s:float in [-1.,1.]:
		var cheek:=skull+X*s*1.806
		var socket:=cheek+Z*1.673
		_m.ball(socket,Vector3(.759,.373,.338),D,0,Vector3(0,0,.454*s),10)
		_m.ball(socket+Z*.318,Vector3(.071,.221,.069),_gleam,3,Vector3.ZERO,8)
		var nasal:=skull+X*.679*s+Z*3.637-U*.632
		_m.ball(nasal,Vector3(.213,.168,.397),D,0,Vector3(.377,s*.371,s*.63),9)
		_m.tube([socket-X*s*.549,nasal-Z*.731+U*.313,nasal+U*.156-X*.011*s],[.379,.173,.086],_rock.lightened(.203),0,9)
		_m.tube([socket-X*s*.611+Z*.154,skull+X*s*.848+U*.996+Z*.729,skull+X*s*1.687+U*2.037-Z*1.611],[.212,.394,.021],S,2,9)
		_m.tube([socket-X*s*.812+Z*.242,socket+U*.489,socket+X*s*1.826+U*.821-Z*1.04],[.148,.367,.061],_rock.lightened(.196),0,11)
		var root:=cheek+U*1.496
		_m.tube([root,root+X*s*1.198+U*.625,root+X*s*2.426+U*2.184-Z*.884,root+X*s*2.052+U*3.911-Z*1.66],[.736,.527,.273,.018],S,2,11)
		for j in 6:
			var a:=skull+X*s*(.364+j*.237)+Z*(3.448-j*.178)-U*1.439
			_m.gem(a,a-U*(.579+.34*sin(j*.874)),.177,W,0)
			var q:=cheek+U*(j*.44-1.153)+Z*.587
			_m.blade(q,q+X*s*2.155,q+X*s*(3.24+.173*j)+U*(j*.367-.362)-Z*1.731,.693,_rock.lightened(.061*j),0,Z)
	_fire(o+U*1.646+Z*2.318,1.332,true)
	var coal:=o+U*4.328+Z*2.21
	_joint("LastCoal",coal,RISE,2.811,.171)
	for j in 28:
		_round(coal+Vector3(.61*sin(j*6.81),j*.076,.711*cos(j*4.71)),.038+.037*sin(j*4.4),A,3,6)
	_fixed()

func _pipes()->void:
	var o:=-Z*16.544
	_dais(o,25.8,6.266,1.493,4)
	for s:float in [-1.,1.]:
		var anchor:=o+X*6.418*s
		for flank:float in [-1.,1.]:_pier(anchor+X*flank*5.425,7.464,.713)
		_stone.arch(anchor-X*5.425+U*7.461,anchor+X*5.425+U*7.461,3.746,.633,_rock)
		for j in range(-5,6):
			var p:=anchor+X*j*.802+Z*.991
			var h:=9.091-.635*absf(j)-.783*(j%2)
			_m.tube([p+U*1.532,p+U*2.206,p+U*2.738,p+U*h],[.102,.184,.333,.301],_wash,2,10)
			_line(p+U*h,p+U*(h+.164),.388,G)
			_line(p+U*(h+.164),p+U*(h+.173),.263,D)
			for y:float in [2.993,h-.378]:
				_m.ring(p+U*y,U,.327,.048,B)
			_stonework(p+U*(h-.864)+Z*.311,Vector3(.344,.367,.106),D)
		for a in 2:
			var y:=2.841+a*2.082
			_chain(anchor-X*5.432+U*y+Z*1.484,anchor+X*5.432+U*y+Z*1.484,.738,.071)
		var tune:=anchor+Z*2.146+U*3.717
		_joint("Hymn%d"%int(s+1),tune,RISE,1.297,.333,s)
		for j in 12:
			var c:=tune+X*(j-5.5)*.761+U*sin(j*.511+s)
			_m.gem(c-U*.162,c+U*.222,.078,_gleam)
		_fixed()

func _string_anchor(curve:Array,x:float)->Vector3:
	# Intersect the actual cubic soundboards so even the two shortest
	# strings are anchored in the gilding at both ends.
	for j in curve.size()-1:
		if curve[j].x>x or curve[j+1].x<x:continue
		var left:Vector3=curve[j]
		var right:Vector3=curve[j+1]
		var prev:Vector3=curve[maxi(0,j-1)]
		var next:Vector3=curve[mini(j+2,curve.size()-1)]
		for i in 3:
			var p:=left.cubic_interpolate(right,prev,next,i/3.)
			var q:=left.cubic_interpolate(right,prev,next,(i+1)/3.)
			if p.x<=x and q.x>=x:return p.lerp(q,inverse_lerp(p.x,q.x,x))
	return curve[0]

func _harp()->void:
	var o:=-Z*17.188
	_dais(o,14.675,5.611,.995,3)
	for s:float in [-1.,1.]:
		for j in 3:
			var a:=o+X*s*(8.044+2.331*j)+Z*(.549*j)
			_pier(a,5.772-.631*j,.554)
			_stone.lamp(a+U*(6.418-.631*j),_gleam,.487)
	var a:=o+U*1.164-X*5.418
	var b:=o+U*1.163+X*5.632
	var c:=a+U*9.769
	var neck:=[a,a-X*.454+U*5.117,c,c+X*1.924-U*.217,o+U*7.071,b+U*7.348,b+U*8.438+X*.671]
	var base:=[a,b-X*2.072+U*4.462,b+U*7.282]
	_m.tube(neck,[.661,.399,.743,.571,.579,.321,.055],B,2,11)
	_m.tube(base,[.695,.633,.411],_wash,2,11)
	_strut(b,b+U*7.061,.193,G,2)
	_stonework(b,Vector3(1.678,.564,1.679),_rock)
	for j in 18:
		var x:=a.x+.672+.541*j
		var top:=_string_anchor(neck,x)
		var foot:=_string_anchor(base,x)
		_line(foot,top,.033,G)
		_round(top+Z*.475,.141,W)
		var clapper:=foot.lerp(top,.392+.204*sin(j*1.269))
		_m.gem(clapper-U*.179,clapper+U*.266,.084,_gleam)
	_joint("Chimes",b+U*7.073,SWAY,.942,.193)
	for i in 4:
		var tip:=b+U*(4.318+i*.469)+X*i*.301
		_line(b+U*7.312,tip,.019,B)
		_bell(tip,.636)
	_fixed()

func _procession()->void:
	var o:=-Z*17.331
	for i in 7:
		var j:=i-3.
		var p:=o+X*4.178*j+Z*.263*j*j
		var h:=8.221-absf(j)*.719
		_pier(p,h,.713)
		_m.gem(p+U*h,p+U*(h+2.724),.538,S,2)
		if i<6:
			var q:=o+X*4.178*(j+1.)+Z*.263*(j+1.)*(j+1.)
			var top:=h-.981
			_stone.arch(p+U*top,q+U*top,2.994,.413,_rock)
			var mid:=p.lerp(q,.5)
			_pennant(mid+U*(top+.249)+Z*.093,2.437,4.291)
			_frost(mid,2.081,3)
		if i%2==0:
			var c:=p+U*(h*.571)+Z*1.262
			_joint("Escorts%d"%i,c,RISE,.914,.391,i*1.63)
			_stone.lamp(c,_gleam,.434)
			_fixed()

func _throne()->void:
	var o:=-Z*17.35
	_dais(o,15.46,7.661,2.292,7)
	var base:=o+U*2.319
	_stonework(base+U*.823,Vector3(6.076,1.732,3.717),D)
	_stonework(base+U*1.791,Vector3(6.337,.299,3.778),S,2)
	_stonework(base+U*4.197-Z*1.183,Vector3(5.661,8.314,1.039),_wash)
	for s:float in [-1.,1.]:
		_frost(o+X*s*9.739,8.596,7)
		_frost(o+X*s*11.977+Z*2.411,4.136,5)
		var arm:=base+X*s*2.681
		_stonework(arm+U*2.351,Vector3(.874,1.189,3.186),B,2)
		_stonework(arm+U*2.908,Vector3(.943,.143,3.367),G,2)
		_m.gem(arm+Z*1.41+U*2.111,arm+Z*1.41+U*3.732,.371,_gleam)
	for i in range(-4,5):
		var spot:=base+X*i*.657+U*4.661-Z*.579
		var end:=spot+X*i*.52+U*(6.388-.671*absf(i))
		_m.blade(spot,spot.lerp(end,.39)+Z*.28,end,.686,S if i%2 else B,2,Z)
		_line(spot,end,.064,G)
	var p:=base+U*4.632+Z*.697
	_m.ring(p,Z,2.291,.164,G)
	_m.ring(p,Z,1.857,.048,S)
	for i in 12:
		var axis:=U.rotated(Z,i*TAU/12.)
		_m.gem(p+axis*1.998,p+axis*2.712,.136,_wash,2)
	_joint("WinterHeart",p,RISE,1.141,.163)
	for j in range(-2,3):
		var foot:=p-U*1.562
		_m.gem(foot+X*.104*j,p+X*j*.513+U*(1.284-.237*absf(j)),.467,_gleam if not j else _wash.lightened(.163),3 if not j else 2)
	_fixed()

func _deadwood(o:Vector3,h:float,dir:float)->void:
	var top:=o+X*dir*h*.136+U*h
	var knee:=o+U*h*.396-X*dir*h*.105
	var dark:=O.darkened(.41)
	_m.tube([o-U*.269,o+U*h*.081,knee,o+U*h*.739,top,top+X*h*.117*dir+U*.214*h],
			[h*.152,h*.098,h*.062,h*.047,h*.021,.017],dark,0,9)
	for i in 6:
		var v:=X.rotated(U,i*TAU/6.)
		var p:=o+v*h*.175
		_m.tube([o+U*h*.271,p+U*.32,p+v*h*.112-U*.073],[h*.039,h*.029,.028],O.darkened(.36),0,6)
		var t:=.082+.146*i
		var sign_x:=1. if i%2==0 else -1.
		var a:=knee.lerp(top,t)
		var b:=a+Vector3(h*.227*sign_x,.141*h,.014*h*sin(i*1.782))
		var c:=b+U*h*.209-X*sign_x*.044*h
		var d:=c+X*sign_x*.141*h+U*.072*h
		_m.tube([a,a.lerp(b,.446)+U*.156*h,b,c,d],[h*.041,h*.029,h*.021,h*.012,.013],dark,0,7)
		for s:float in [-1.,1.]:
			var tip:=b+X*h*.134*s+Z*h*.123*s+U*h*.215
			_m.tube([b,b.lerp(tip,.7)+U*.084*h,tip],[h*.021,h*.009,.019],dark,0,6)
			if i%2:_m.blade(tip-U*.348,tip+X*.223*s,tip+U*.484,.164,A,3,Z)
		if i in [1,4]:
			var bulb:=d-U*h*.249
			_line(d,bulb,.026,B)
			_stone.lamp(bulb,_gleam,.217)

func _orchard()->void:
	var o:=-Z*17.326
	for i in range(-2,3):
		var p:=o+X*i*5.174+Z*sin(i*1.573)*1.32
		var h:=8.292-absf(i)*.976+sin(i*1.897)
		_deadwood(p,h,-1. if i%2 else 1.)
		_fire(p+Z*2.187,.971,i%2==0)
		if i in [-2,1]:_pennant(p+U*h*.645+Z*1.296,1.672,2.473,false)
	var plume:=o+U*3.121+Z*2.803
	_joint("CharredScales",plume,DRIFT,.557,.668)
	for j in 59:
		var q:=plume+Vector3(_random.randf_range(-11.5,11.5),_random.randf_range(-2.223,3.622),_random.randf_range(-1.,1.))
		_m.blade(q,q+Vector3(.085,.163,.035),q+Vector3(-.084,.294,.166),.104,W if j%4 else A,3 if j%4==0 else 0,Z)
	_fixed()

func _censer()->void:
	var o:=-Z*17.434
	for s:float in [-1.,1.]:
		var p:=o+X*s*8.46
		_deadwood(p+X*s*1.743,6.52,-s)
		_pier(p,9.084,.84)
		_pennant(p+U*8.816+Z*1.469,2.038,5.474)
		_strut(p+U*8.049,o+U*11.731,.633,O)
		_strut(p+U*6.949,p-X*s*4.289+U*10.089,.271,G,2)
		_chain(p+U*9.201,o+U*11.559,2.212,.062)
	_dais(o,10.772,6.537,.936,3)
	var hinge:=o+U*11.497
	_joint("Incense",hinge,SWAY,.651,.151)
	var bowl:=o+U*3.671
	_m.tube([bowl-U*1.748,bowl-U*.719,bowl,bowl+U*.285],[.371,1.624,2.128,2.237],B,2,20)
	_m.tube([bowl+U*.192,bowl+U*.797,bowl+U*1.599,bowl+U*2.886],[2.233,2.042,1.392,.119],_wash,2,16)
	for i in 16:
		var axis:=X.rotated(U,i*TAU/16.)
		var edge:=bowl+axis*2.229+U*.351
		_m.blade(edge,edge+U*1.166,bowl+U*2.93,.36,G,2,axis)
		_m.gem(edge-U*.112,edge+U*.244,.126,A)
		if i%4==0:_line(hinge,edge,.063,G)
	_m.ring(bowl+U*.251,U,2.234,.137,G)
	_m.ring(bowl+U*.061,U,2.167,.067,_gleam,3)
	_fixed()
	var c:=bowl+U*2.888
	_joint("IncenseVeil",c,RISE,.973,.278)
	for j in 24:
		var t:=j*.391
		var p:=c+Vector3(cos(t)*.463,j*.147,sin(t)*.731)
		_round(p,.049+.037*sin(j*4.031),A if j%4 else _gleam,3,6)
	_fixed()

func _shell(p:Vector3,r:float)->void:
	# Share the grooves of the fluted shell instead of sweeping an entire
	# tube per rib. A thumbnail-sized shell needs only 170 vertices.
	var large:=r>1.
	var width:=33 if large else 17
	var rows:=7 if large else 4
	for s:float in [-1.,1.]:
		var prev:=p
		for i in rows+1:
			var t:=.04+.96*i/rows
			for j in width:
				var u:=float(j)/(width-1)
				var a:=(u-.5)*2.12
				var ridge:=.043 if j%2 else -.034
				var v:=Vector3(1.32*sin(a),.78*cos(a)+.21,-.739*cos(a)) if s>0 else Vector3(1.23*sin(a),.213*cos(a)+.069,.953*cos(a))
				var n:=Vector3(.442*sin(a),.253*cos(a) if s>0 else .927,.811 if s>0 else -.132).normalized()
				var loc:=p+r*(v*t+n*(ridge*t+.153*sin(t*PI)*s))
				var col:=W.lerp(_wash,.146+.218*(j%2)+.152*(1.-t))
				var index:int=_m.point(loc,n,Vector2(u,t),col,0)
				if i and j:
					_m.tri(index-width-1,index-width,index)
					_m.tri(index-width-1,index,index-1)
				if i==rows:
					if j and large:_line(prev,loc,.027*r,B,2,4)
					prev=loc

func _cradle()->void:
	var o:=-Z*17.126
	for s:float in [-1.,1.]:
		for j in 5:
			var p:=o+X*s*(5.337+j*1.696)+Z*(1.243*sin(j*1.312))
			var h:=8.441-.837*j
			_m.tube([p,p+X*s*1.073+U*h*.446,p+U*h*.862,p-X*s*2.136+U*h],
					[.694,.517,.307,.037],W.lerp(_rock,.334),0,11)
			_m.tube([p+U*.301,p+X*s*1.072+U*h*.446+Z*.465,p+U*h*.862+Z*.256],[.127,.076,.031],B,2,6)
			if j in [1,3]:_shell(p+U*.314+Z*1.336,1.302)
	_dais(o,10.417,7.682,1.034,4)
	_shell(o+U*1.226,3.499)
	var pearl:=o+U*4.586
	for i in 3:
		_m.ring(pearl,Vector3(.387*sin(i*PI),.766*sin(i*1.329),1.).normalized(),2.091+i*.417,.053,B)
	_joint("FirstPearl",pearl,RISE,1.041,.316)
	_round(pearl,1.529,_gleam,3,24)
	for j in 11:
		var a:=X.rotated(U,TAU*j/11.)
		_round(pearl+a*2.229+U*.627*sin(j*2.618),.126+.072*cos(j*1.726),W,2)
	_fixed()

func _columbarium()->void:
	var o:=-Z*18.921
	for j in range(-3,4):
		var p:=o+X*j*3.812+Z*.269*j*j
		var levels:=3 if abs(j)<3 else 2
		_stonework(p+U*levels*1.559,Vector3(3.759,3.132*levels,1.603),D)
		for i in levels:
			var q:=p+U*(1.521+i*3.117)+Z*.889
			_stonework(q-U*1.373,Vector3(3.827,.284,1.973),_rock)
			for n in 16:
				var ray:=X.rotated(Z,n*TAU/16.)
				var next:=X.rotated(Z,(n+1)*TAU/16.)
				var edge:=q+Z*.162
				_stone.face(q+ray*1.317,q+next*1.317,edge+next*1.104,edge+ray*1.104,W.darkened(.101*(n%3)))
				_stone.face(edge+ray*1.104,edge+next*1.104,q+next*.939,q+ray*.939,B,2)
				if n%4==0:_m.gem(edge+ray*.997,edge+ray*1.426,.128,S,2)
			_shell(q-U*.889+Z*.043,.794)
			if (i+j)%3:
				_round(q+Z*.119-U*.206,.441,W,2)
				_round(q+Z*.555-U*.206,.073,_gleam,3,6)
			else:
				for n in 3:
					var v:=q+X*(n-1)*.233-U*.357
					_m.tube([v,v+Z*.694+U*.451,v+Z*1.206+X*.347-U*.246],[.128,.074,.009],_wash,2,6)
	var mist:=o+U*1.793+Z*4.73
	_joint("PearlBrood",mist,DRIFT,.718,.479)
	for j in range(-6,7):
		var center:=mist+X*j*1.571+U*.671*cos(j*.888)
		_round(center,.113+.067*sin(1.379*j),_gleam,3,8)
		for s:float in [-1.,1.]:
			_m.blade(center,center+U*.241+X*s*.235,center+X*s*.416-U*.123,.117,W,2,Z)
	_fixed()

func _stars(o:Vector3,w:float,h:float,count:int)->void:
	for i in count:
		var q:=o+Vector3(_random.randf_range(-w,w),_random.randf_range(-h,h),_random.randf_range(-.722,.744))
		var r:=_random.randf_range(.032,.118)
		_m.gem(q-U*r,q+U*r,r*.574,A if i%4==0 else _gleam)
		if i%4==0:_line(q-X*r,q+X*r,.009,G)

func _eclipse()->void:
	var o:=-Z*17.96
	_dais(o,12.474,5.982,.848,3)
	var core:=o+U*6.263
	_stars(core-Z*2.568,12.992,4.729,93)
	for s:float in [-1.,1.]:
		var pier:=o+X*10.437*s
		_pier(pier,4.612,.838)
		_m.ring(pier+U*6.307,Z,1.799,.158,S)
		_round(pier+U*6.307,1.124,D,2,18)
		_m.ring(pier+U*6.307,(Z+U*s).normalized(),1.684,.064,G)
		_chain(pier+U*4.131,core+X*5.36*s,1.109)
	_m.ring(core,Z,5.391,.248,_rock,0)
	_m.ring(core,Z,5.141,.089,S,2)
	_m.ring(core,(U*.588+Z).normalized(),4.909,.067,G,2)
	_joint("HourScale",core,ROLL,.105)
	for j in 48:
		var dir:=X.rotated(Z,TAU*j/48.)
		var p:=core+dir*4.487
		_line(p,p+dir*(.696 if j%4 else .914),.051,G)
		if j%4==0:
			_m.gem(p,p-dir*.623,.149,A)
			_round(p+dir*.871+Z*.299,.173,_gleam,3,7)
	_m.ring(core,Z,3.187,.083,_gleam,3)
	_m.ring(core,Z,3.461,.079,G)
	_fixed()
	_m.ball(core,Vector3(3.022,3.022,.461),A,3,Vector3.ZERO,28)
	var shade:=core+Z*1.022
	_joint("Eclipse",shade,DRIFT,.226,1.538)
	_m.ball(shade,Vector3(2.943,2.943,.691),D,0,Vector3.ZERO,30)
	_m.ring(shade,Z,2.883,.076,S)
	_fixed()

func _observatory()->void:
	var o:=-Z*17.614
	for s:float in [-1.,1.]:
		var p:=o+X*9.711*s
		_m.tube([p,p+U*.72,p+U*4.536,p+U*5.238],[3.449,3.136,3.136,3.496],_rock,0,16)
		_m.ball(p+U*5.252,Vector3(3.539,2.372,3.539),_wash,2,Vector3.ZERO,20)
		for j in 10:
			var ray:=Z.rotated(U,TAU*j/10.)
			var q:=p+ray*3.23
			_line(q+U*.719,q+U*4.539,.131,W,0,8)
			_m.tube([p+U*7.588,p+U*6.967+ray*2.471,p+U*5.263+ray*3.576],[.055,.084,.093],G,2,7)
			_m.gem(q+U*1.54+ray*.121,q+U*3.727+ray*.121,.198,_gleam)
		_m.ring(p+U*5.238,U,3.495,.146,B)
		_m.gem(p+U*7.622,p+U*9.031,.277,G,2)
	_dais(o,8.739,5.749,1.099,3)
	var pivot:=o+U*5.739
	for s:float in [-1.,1.]:
		_strut(pivot+Z*.891,o+X*s*2.814+Z*.891+U*.992,.339,S,2)
		_strut(pivot-Z*.891,o+X*s*2.814-Z*.891+U*.992,.339,S,2)
	_line(pivot-Z*2.109,pivot+Z*2.109,.412,B)
	_m.ring(pivot+Z*2.102,Z,.832,.126,G)
	_stars(pivot-Z*2.831,6.693,4.891,58)
	_joint("SiderealScope",pivot,SWAY,.241,.127)
	var dir:=Vector3(.778,.588,.241).normalized()
	var tip:=pivot+dir*6.297
	_m.tube([pivot-dir*5.14,pivot-dir*3.539,pivot,pivot+dir*4.772,tip],[.391,.612,.952,1.327,1.582],_wash,2,16)
	for t:float in [-5.192,-4.917,-3.568,-.778,.871,2.776,4.836,5.871,6.217]:
		_m.ring(pivot+dir*t,dir,.979+.104*t,.119,G)
	_m.ball(tip,Vector3(1.462,1.462,.308),_gleam,3,Basis.looking_at(-dir,U).get_euler(),18)
	_fixed()

func _wreck()->void:
	var o:=-Z*17.736
	_joint("ListingHull",o,ROCK,.746,.049)
	# Curving strakes sweep up toward the prow. One yard still carries
	# canvas. Narrow intact strips lie between tears in the upper sail.
	for j in 7:
		var y:=-.828+j*.573
		var beam:=1.333+j*.243
		for i in 16:
			var t:=(i-8.)/8.
			var u:=(i-7.)/8.
			var a:=o+Vector3(t*11.727,y+.886*t+1.739*pow(absf(t),4.),beam*(1.-pow(absf(t),3.)))
			var b:=o+Vector3(u*11.727,y+.886*u+1.739*pow(absf(u),4.),beam*(1.-pow(absf(u),3.)))
			_stone.bar(a,b,.292,.546,O.lightened(.021*((i+3*j)%5)))
			if j in [1,5,6]:_line(a+U*.221,b+U*.221,.067,G if j==6 else B)
			if not i%2:_round(a+Z*.163,.071,B,2,6)
	var prow:=o+X*11.449+U*4.969
	_strut(prow-U*2.131,prow+X*2.513+U*1.74,.346,F)
	_stone.lamp(prow+X*2.357+U*.793,_gleam,.487)
	var mast:=o-X*1.29
	var top:=mast-X*1.287+U*12.254
	_strut(mast+U*1.028,top,.386,F)
	_chain(top,prow,.787,.049)
	_chain(top,o-X*10.841+U*4.169,1.527,.043)
	_chain(top-U*1.674,prow-X*3.421,.863,.041)
	var cross:=top+U*(-1.45)
	_strut(cross-X*5.134-U*.831,cross+X*5.134+U*.831,.193,F)
	for i in 18:
		var t:=i/18.
		var u:=(i+1.)/18.
		var a:=cross+(X*9.673+U*1.564)*(t-.5)
		var b:=cross+(X*9.673+U*1.564)*(u-.5)
		var h:=4.242+1.166*cos(t*PI*2.)-.916*cos(i*4.671)
		var aa:=a-X*.569-U*h+Z*.53
		var bb:=b-X*.569-U*(h-.273*sin(i*3.224))+Z*.532
		var pa:=a.lerp(aa,.516)+Z*1.126
		var pb:=b.lerp(bb,.516)+Z*1.126
		_stone.face(a,b,pb,pa,_wash if i%6==0 else W.darkened(.324))
		if i not in [2,3,14]:_stone.face(pa,pb,bb,aa,_wash if i%6==0 else W.darkened(.274))
	_fixed()
	for i in range(-4,5):
		var q:=o+X*i*2.738+Z*4.447
		_line(q-U*.635,q+U*.987,.206,O,0)
		_m.ring(q+U*.827,U,.217,.049,G)

func _salvage()->void:
	var o:=-Z*17.407
	for s:float in [-1.,1.]:
		var p:=o+X*s*10.126
		_pier(p,6.811,.938)
		_strut(p+U*6.596,p-X*s*4.344+U*9.522,.613,O)
		_strut(p+U*4.079,p-X*s*4.344+U*9.522,.36,F)
		var wheel:=p+U*6.057+Z*1.532
		_m.ring(wheel,Z,1.992,.194,B)
		for j in 8:_strut(wheel,wheel+X.rotated(Z,j*TAU/8.)*2.433,.118,F)
		_round(wheel,.468,G)
	_stonework(o+U*9.39,Vector3(14.149,.436,1.017),F)
	for j in range(-4,5):
		var p:=o+X*1.486*j+U*9.381
		var q:=p-U*(3.974+.761*sin(4.052*j))
		_line(p,q,.049,B)
		_m.tube([q,q-U*.316,q-U*1.146],[.093,.261,.023],G,2,7)
		_m.ring(q-U*.322,U,.276,.061,_gleam,3)
	# A massive weathered anchor and one warm light rising out of the tide.
	var crown:=o+Z*2.038+U*6.017-X*2.879
	_m.ring(crown,Z,.691,.143,B)
	_line(crown-U*.571,crown-U*5.422,.24,D)
	_strut(crown-X*2.258-U*1.981,crown+X*2.258-U*1.637,.384,F)
	for s:float in [-1.,1.]:
		var foot:=crown-U*5.213
		var end:=foot+X*s*2.497+U*1.91
		_m.tube([foot,foot+X*1.576*s+U*.393,end],[.284,.232,.146],D,2,9)
		_m.blade(end-U*.354,end+X*s*.096,end+U*.956-X*s*.329,.588,_wash,2,Z)
	var p:=o+X*3.36+U*3.014+Z*2.138
	_joint("SalvagedLight",p,RISE,.697,.596)
	_line(p+U,p+U*7.431,.063,B)
	_stone.lamp(p,A,1.342)
	_m.ring(p,Z,2.071,.106,G)
	_fixed()

func _cloister()->void:
	var o:=-Z*17.689
	for i in range(-3,4):
		var p:=o+X*4.17*i
		_pier(p,6.514,.593)
		_m.gem(p+U*6.516,p+U*9.114,.462,S,2)
		if i==3:continue
		var q:=p+X*4.17
		_stone.arch(p+U*6.443,q+U*6.443,3.461,.459,S)
		var mid:=p.lerp(q,.5)
		_pennant(mid+U*7.461,2.614,5.879)
		_dais(mid+Z*2.154,3.417,2.801,.816,2)
		var helm:=mid+U*1.674+Z*2.389
		_m.ball(helm,Vector3(.625,.711,.556),S,2,Vector3.ZERO,12)
		_stonework(helm+Z*.507,Vector3(1.146,.146,.161),D,2)
		_line(helm+U*.724,helm-U*.448+Z*.662,.096,G)
		for side:float in [-1.,1.]:
			var a:=helm+X*side*.499
			_m.blade(a,a+X*side*.646+U*.397,a+X*side*.523+U*1.037,.241,G,2,Z)
	var flame:=o+U*3.137+Z*2.534
	_joint("Vigil",flame,RISE,1.239,.243)
	for j in 6:_stone.lamp(flame+X*(j-2.5)*4.17,_gleam,.314)
	_fixed()

func _oaths()->void:
	var o:=-Z*17.737
	_dais(o,14.161,7.828,1.829,5)
	var crest:=o+U*7.089
	_m.ring(crest,Z,3.643,.209,S)
	_m.ring(crest,Z,3.953,.059,G)
	for s:float in [-1.,1.]:
		var a:=o+X*s*3.637+U*2.143
		var knuckle:=o+X*s*8.227+U*8.821
		var peak:=o+X*s*13.535+U*11.137
		_m.tube([a,a+X*s*1.661+U*4.31,knuckle,peak],[.589,.483,.318,.044],S,2,11)
		for j in 13:
			var t:=j/12.
			var p:=a.lerp(knuckle,t)+U*sin(t*PI)*.741
			var tip:=peak-X*s*(1.-t)*3.619-U*(1.-t)*9.173
			_m.blade(p,p.lerp(tip,.491)+U*.864,tip,.735,S.lerp(_wash,.23+.206*sin(j*4.12)),2,Z)
			_m.tube([p,p.lerp(tip,.491)+U*.422+Z*.146,tip],[.026,.061,.012],G,2,5)
		_pier(o+X*s*10.874,2.312,.911)
		_fire(o+X*s*10.874+U*2.312,1.241,true)
	var p:=crest+Z*.891-U*1.103
	_joint("LastVow",p,RISE,.738,.357)
	for s:float in [-1.,1.]:
		var basis:=Basis(U,s*.226)
		var page:=p+X*s*1.632
		_stonework(page-Z*.291,Vector3(3.413,4.869,.462),_wash,2,basis)
		_stonework(page,Vector3(3.181,4.622,.313),W,0,basis)
		for i in 14:
			var a:=page+U*(1.847-i*.281)+basis.z*.179-basis.x*1.231
			_strut(a,a+basis.x*(1.92+.492*sin(13.71*i)),.056,B,2)
	_line(p+U*2.484+Z*.526,p-U*2.614+Z*.526,.162,G)
	_m.ring(p+Z*.804,Z,.86,.129,G)
	for j in 8:_m.gem(p+Z*.828,p+Z*.824+X.rotated(Z,j*PI*.25)*.743,.177,_gleam)
	_fixed()

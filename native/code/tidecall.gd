extends RefCounted

# The engraving at the hand, the wake and the impact share a single draw.
# Meshes describe the fully opened flowers, shards and fins in local space.
# Only the span, colour, activity and clock vary between casts.
const FINISH:=preload("res://code/tidecall.gdshader")
const UP:=Vector3.UP
const RIGHT:=Vector3.RIGHT
const FACE:=Vector3.BACK
const LIFE:=[.49,.79,1.08,.96,1.38]
const SIZE:=[.59,.94,1.18,1.,1.43]
const LIMIT:=8
enum { GARDEN, ICE, STORM, ORBIT, SURF, FIRE, WINGS, ROOTS, SUN, SILK, LOTUS, RIVER }
const BASE:=["209263","428ce5","6553f6","7756ee","08879b","2542df","43b995",
	"4aa337","e39837","179996","af56d4","1976ce"]
const PEARL:=["dfff81","a8f4ff","72e9ff","efc583","94ffe1","ffad5c","ffe9aa",
	"cbf579","fff3b7","7fffdc","ffd0ee","83f3ff"]
static var _cache:={}
var _ink:=SurfaceTool.new()
var _count:=0

# Physical Arcane projectiles own their flight and arrival times. Only
# paint the hand seal for a live bolt, and let its actual contact bloom.
static func arcane(game,slot:int,hand:Vector3,target:Vector3) -> void:
	if slot<1 or slot>5:return
	var family:int=[ORBIT,ICE,ORBIT,STORM,ORBIT][slot-1]
	var mark:=slot==1
	# Dragonsong follows a direction. A distant ground ray has no impact.
	var end:Vector3=target if slot!=5 else hand-UP*1.41+game.player.global_basis.z*1.94
	var arrival:float=game.FALLING_STAR_FLIGHT if slot==3 else [.0,.11,.0,.07,.29][slot-1]
	game.magic.Litany.cast(game.magic,3,slot,0,0,hand,end,game.player.global_basis.z,1 if mark else 3 if slot==3 else 0)
	_emit(game.magic,family,slot,hand,end,game.player.global_basis.z,arrival,1 if mark else 0)

static func impact(host,at:Vector3,travel:Vector3,charged:bool) -> void:
	host.Litany.cast(host,4 if charged else 3,1,0,0,at,at-UP*.63,travel,2)
	_emit(host,SURF if charged else ORBIT,1,at,at-UP*.63,travel,.0,2)

static func school(game,kind:int,slot:int,origin:Vector3,target:Vector3) -> void:
	var family:=kind
	if kind==WINGS:family+=clampi(game.profile.healing_path,0,5)
	var travel:float=[.115,.154,.16,.145,.25][slot-1]
	if kind==STORM:travel*=.52
	_emit(game.magic,family,slot,origin+UP*1.41,target,game.player.global_basis.z,travel,0)

static func _emit(host,family:int,slot:int,hand:Vector3,foot:Vector3,direction:Vector3,arrival:float,mode:int) -> void:
	if not hand.is_finite() or not foot.is_finite():return
	var active:=0
	for mark in host.flashes:
		if mark.has("tidecall"):active+=1
	if active>=LIMIT:return
	var delta:=foot-hand
	var flat:=delta.slide(UP)
	var reach:=flat.length()
	if reach>50.:return
	var forward:=flat.normalized() if reach>.05 else direction.slide(UP).normalized()
	if forward.is_zero_approx():forward=FACE
	var key:=family*100+slot*10+mode
	if not _cache.has(key):
		var maker:=new()
		_cache[key]=maker._build(family,slot,mode)
	var piece:=MeshInstance3D.new()
	piece.name="Tidecall"
	piece.mesh=_cache[key]
	piece.transform=Transform3D(Basis(UP.cross(forward),UP,forward),hand)
	var lower:=minf(0.,delta.y)
	piece.custom_aabb=AABB(Vector3(-5.,lower-2.,-5.),Vector3(10.,absf(delta.y)+10.,reach+10.))
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	var life:float=.32 if mode==1 else LIFE[slot-1]
	var power:=1./(1.+.21*active)
	var phase:=float(host.get_instance_id()%997)*.017
	piece.set_instance_shader_parameter("flight",Vector4(reach,delta.y,arrival/life,SIZE[slot-1]))
	piece.set_instance_shader_parameter("glaze",Vector4(power,phase,slot,family))
	host.add_child(piece)
	host.flashes.append({"node":piece,"left":life,"max":life,"tidecall":true})

func _build(family:int,slot:int,mode:int) -> ArrayMesh:
	_ink.begin(Mesh.PRIMITIVE_TRIANGLES)
	var finish:=ShaderMaterial.new()
	finish.shader=FINISH
	finish.set_shader_parameter("pigment",Color(BASE[family]))
	finish.set_shader_parameter("gilt",Color(PEARL[family]))
	_ink.set_material(finish)
	if mode!=2:_compass(family,slot)
	if mode==1:return _ink.commit()
	if mode==0:_wake(family,slot)
	var n:int=[4,6,8,7,10][slot-1]
	match family:
		GARDEN,ROOTS:_leaves(n,family==ROOTS)
		ICE:_crystals(n)
		STORM:_lightning(n)
		ORBIT:_stars(n)
		SURF,RIVER:_breakers(n,family==RIVER)
		FIRE:_embers(n)
		WINGS,SUN:_wings(n,family==SUN)
		SILK:_silk(n)
		LOTUS:_lotus(n)
	for j in 3*n:
		var t:float=(j+.5)/(3.*n)
		_spark(_ray(j*2.39996)*(.53+.81*t)+UP*(.34+1.09*absf(sin(j*2.1))),t)
	return _ink.commit()

func _ray(a:float) -> Vector3:
	return Vector3(cos(a),0,sin(a))

func _v(p:Vector3,uv:Vector2,kind:float,seed_value:float,tone:Color) -> void:
	_ink.set_uv(uv)
	_ink.set_uv2(Vector2(kind,seed_value))
	_ink.set_color(tone)
	_ink.add_vertex(p)
	_count+=1

func _join(stride:int) -> void:
	for index in [-stride-2,-stride-1,-1,-stride-2,-1,-2]:_ink.add_index(_count+index)

func _compass(family:int,slot:int) -> void:
	# Broken dial, tide divisions and a pointed star. The threaded pearl
	# changes colour on the outer edge, beside the darker central opening.
	var rays:int=[7,6,3,8,5,9,6,7,8,4,8,5][family]
	for band in (1 if slot==1 else 2):
		for i in rays:
			for j in 8:
				var t:=j/7.
				var a:=(i+.085+t*.83)*TAU/rays+.24*band
				var width:=.009+.013*sin(t*PI)
				for side:float in [-1.,1.]:
					var r:=.57+.111*band+side*width
					_v(Vector3(cos(a)*r,sin(a)*r,.0),Vector2(t,side),0.,float(band),Color(.32+.45*band,.86,.0))
				if j:_join(2)
		var tips:=rays if band==0 else rays*2
		for i in tips:
			var a:=i*TAU/tips+.24*band
			var axis:=Vector3(cos(a),sin(a),0)
			var normal:=Vector3(-axis.y,axis.x,0)
			var r:=.57+.111*band
			var depth:=.18 if band==0 else .058
			for j in 3:
				for side:float in [-1.,1.]:
					var p:=axis*(r+(j-1)*depth)
					if j==1:p+=normal*side*(.053 if band==0 else .02)
					_v(p,Vector2(j*.5,side),0.,float(band),Color(.92,1.,.0))
				if j:_join(2)

func _wake(family:int,slot:int) -> void:
	# A folded ribbon has separate edges and a fine central filament.
	var n:=2 if slot<3 else 3
	for strand in n:
		for i in 33:
			var t:=i/32.
			var a:=strand*TAU/n+t*(5.2+family*.51)
			var r:=.16+.059*strand
			var p:=Vector3(r*cos(a),r*sin(a),t)
			for side:float in [-1.,1.]:
				_v(p,Vector2(t,side),1.,strand/3.,Color(.15+.3*strand,.8,.0))
			if i:_join(2)

# Keel between two broad faces. All trajectories follow actual cubic
# spines. The side vector sets the fold, whether a leaf or a breaking wave.
func _fin(a:Vector3,b:Vector3,c:Vector3,d:Vector3,side:Vector3,width:float,
		dye:float,delay:float,kind:=2.,steps:=9) -> void:
	var flank:=side.normalized()
	var fold:=(d-a).cross(flank).normalized()
	for i in steps+1:
		var t:=float(i)/steps
		var spine:=a.bezier_interpolate(b,c,d,t)
		var span:=width*(.036+.964*pow(maxf(.0,sin(PI*t)),.7))
		for s in 3:
			var p:=spine+flank*(s-1.)*span
			if s==1:p+=fold*span*.42
			var color:=Color(dye,.79 if s==1 else .61,.26 if s==0 else .92 if s==1 else .56)
			_v(p,Vector2(t,s-1.),kind,delay,color)
			if i and s:_join(3)

func _leaves(n:int,roots:bool) -> void:
	for i in n:
		var ray:=_ray(i*TAU/n)
		var edge:=ray.cross(UP)
		var tip:=ray*(1.34 if not roots else .84)+UP*(.91 if i%2 else 1.53)
		var base:=UP*.31+ray*.21
		var hook:=ray*.74+edge*.38+UP*1.79
		_fin(base,ray*.91+UP*.34,hook,tip,edge,.055,.15,i%3*.045)
		for j in 3:
			var p:=base.bezier_interpolate(ray*.91+UP*.34,hook,tip,.39+j*.215)
			var leaf:=edge*(.47 if j%2 else -.44)+ray*.25+UP*.25
			_fin(p,p+leaf*.12,p+leaf*.71+UP*.28,p+leaf,UP,.12,.87,.08+j*.05,2.,5)

func _crystals(n:int) -> void:
	for i in 6:
		var ray:=_ray(i*TAU/6.)
		var edge:=ray.cross(UP)
		var base:=ray*.28+UP*.21
		var tip:=ray*(1.31 if i%2 else .82)+UP*(1.08 if i%2 else 2.)
		_fin(base,base,base.lerp(tip,.48),tip,edge,.212,.15,i*.017,2.,4)
		for hand:float in [-1.,1.]:
			var p:=base.lerp(tip,.43)
			var q:=p+edge*hand*.32+(tip-base)*.21
			_fin(p,p,q,q,UP,.076,.75,.103,2.,3)
		if n>6:
			_fin(base,base,tip+ray*.17,tip+ray*.28,edge,.022,1.,.14,2.,4)

func _lightning(n:int) -> void:
	for i in n:
		var ray:=_ray(i*TAU/n)
		var edge:=ray.cross(UP)
		var old:=ray*.19+UP*1.12
		for j in 5:
			var r:=(j+1)*.34
			var p:=ray*r+UP*(1.18+sin(j*3.1+i)*.33-r*.31)+edge*(.17 if j%2 else -.17)
			_fin(old,old,p,p,UP,.062 if j<3 else .03,float(j)/5.,j*.033,2.,2)
			if j==2:
				var q:=p+ray*.32+edge*.36+UP*.54
				_fin(p,p,q,q,edge,.033,.82,.16,2.,2)
			old=p

func _stars(n:int) -> void:
	var focus:=UP*.96
	for k in (3 if n>=7 else 2):
		var u:=_ray(PI*k/3.)
		var v:=(u.cross(UP)*.55+UP*(.77 if k%2 else -.77)).normalized()
		var r:=1.04+.21*k
		for j in 8:
			var a:=j*PI*.25
			var b:=a+.73
			var p:=focus+(u*cos(a)+v*sin(a))*r
			var q:=focus+(u*cos(b)+v*sin(b))*r
			_fin(p,p+(v*cos(a)-u*sin(a))*r*.25,q-(v*cos(b)-u*sin(b))*r*.25,q,u.cross(v),.032,.22+.38*k,.053*k,2.,5)
			if (k+j)%2==0:_spark(p,j/8.)

func _breakers(n:int,river:bool) -> void:
	for side:float in [-1.,1.]:
		for j in n:
			var t:=(j+.5)/n
			var r:=RIGHT*side
			var aft:=FACE*(t-.5)*1.95
			var high:=UP*(1.51+.76*sin(t*PI))
			var lip:=r*.53+high*.62+aft
			var sweep:=r*(1.44 if river else 2.01)
			_fin(aft+UP*.21+r*.12,aft+sweep+UP*.3,aft+sweep+high*1.23,lip,FACE,.177,t*.56,t*.085)
			_fin(lip,lip-r*.53+UP*.21,lip-r*.21-UP*.34,lip+r*.08-UP*.16,FACE,.086,.93,.12+t*.12,2.,6)

func _embers(n:int) -> void:
	for i in n+2:
		var ray:=_ray(i*2.39996)
		var edge:=ray.cross(UP)
		var tip:=UP*(1.78+.73*cos(i*4.11))+ray*.44
		var root:=UP*.19+ray*.22
		_fin(root,ray*1.27+edge*.73+UP*.48,tip+edge*.68-UP*.79,tip,edge,.238,.14,i%4*.039)
		_fin(root,ray*.94+edge*.78+UP*.61,tip+edge*.39-UP*.83,tip,ray,.073,.96,i%4*.039+.076)

func _wings(n:int,holy:bool) -> void:
	for side:float in [-1.,1.]:
		for i in n:
			var t:=(i+.5)/n
			var root:=RIGHT*side*.2+UP*(.56+.61*t)
			var x:=RIGHT*side
			var tip:=x*(.96+.77*t)+UP*(.68+1.43*t*t)-FACE*.22
			if holy:tip=UP*(2.49-.74*t)+x*(.16+1.08*t)
			var feather:=(tip-root).cross(FACE)
			_fin(root,root+x*.7,tip-UP*(.69 if holy else .35),tip,feather,.113,.27+.7*t,t*.115)

func _silk(n:int) -> void:
	for i in n:
		var ray:=_ray(i*TAU/n)
		var edge:=ray.cross(UP)
		_fin(UP*.27+edge*.46,ray*2.8+UP*.75,-ray*.54+edge*1.7+UP*1.42,UP*2.24-edge*.69,edge,.14,.28,.044*(i%4),2.,15)

func _lotus(n:int) -> void:
	for layer in 2:
		for i in n:
			var ray:=_ray((i+.5*layer)*TAU/n)
			var tip:=ray*(1.46-layer*.71)+UP*(.98+layer*.81)
			_fin(UP*.21,ray*.26+UP*.18,tip-UP*.8,tip,ray.cross(UP),.36-.135*layer,.17+.58*layer,.14*layer,2.,10)

func _spark(p:Vector3,t:float) -> void:
	for corner:Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
		_v(p,corner,3.,t,Color(.54,.91,.0))
	_join(2)

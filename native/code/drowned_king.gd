extends "res://code/ivory_drake.gd"

# Mount 0. Rib cages, jaw sections and the swept horn are built in the
# coordinate system of the original painting. Only the flank of the skull
# uses its pigment. The rest of the animal has its own UVs and relief.
const PALETTE=preload("res://code/drowned_king.gdshader")
const GIRDLE=preload("res://code/dragon_girdle.gd")
const WING_SKIN=preload("res://code/ivory_sail.gdshader")
const LITHIC:=Color("#4c5868")
# Changing the horizontal reach must not move any of the contact points
# between the saddle and the rig. The dried pigment chart moves with the head.
const SKULL_SHIFT:=Vector3(0.,-.825,1.121)
const POLL:=Vector3(0.,2.76,1.98)
const BEARING:=-.421
var head_pass:=false
var inclination:=Basis(Vector3.RIGHT,BEARING)

static func relative(p:Vector3)->Vector3:
	return GIRDLE.skull(POLL+SKULL_SHIFT+(p-POLL).rotated(Vector3.RIGHT,BEARING))+GIRDLE.FRONT

var trunk_pass:=false
func _rest(p:Vector3)->Vector3:
	if head_pass:return GIRDLE.skull(inclination*(p-SKULL_SHIFT-POLL)+POLL+SKULL_SHIFT)+GIRDLE.FRONT
	if trunk_pass:
		p.y+=.08*smoothstep(.34,.83,-p.z)
		# Stretch the run of vertebrae, preserving the narrow hooked tip.
		p.z-=.89*smoothstep(1.,4.18,-p.z)
		p=GIRDLE.barrel(p)
	return super._rest(p)

func _vertex(pos:Vector3,normal:Vector3,tint:Color,uv:Vector2,kind:int,flex:=0.)->void:
	super._vertex(pos,inclination*normal if head_pass else normal,tint,uv,kind,flex)
const LIP:=Color("#111620")
const NAPE:=Color("#3f5064")
const SHELL:=Color("#445370")
const FLOE:=Color("#668699")
static var profiles:={}
static var veins:={}
static var bones:={}
const SOCKETS:=[^"Joint16",^"Joint7/Joint8",^"Joint14/Joint15"]

static func _tints(style:int) -> void:
	if veins.has(style):return
	var frost:=ShaderMaterial.new()
	frost.shader=PALETTE
	frost.set_shader_parameter("tack",style)
	frost.set_shader_parameter("skull_shift",relative(Vector3.ZERO))
	frost.set_shader_parameter("unfold",Basis(Vector3.RIGHT,-BEARING).scaled(Vector3.ONE/GIRDLE.SKULL))
	frost.set_shader_parameter("fleck",preload("res://art/slate_scales.png"))
	frost.set_shader_parameter("miniature",preload("res://art/the_tide_that_remembers.png"))
	frost.set_shader_parameter("grain",preload("res://art/ossuary_limestone_normal.png"))
	bones[style]=frost
	var sail:=ShaderMaterial.new()
	sail.shader=WING_SKIN
	sail.set_shader_parameter("moon_silk",true)
	sail.set_shader_parameter("livery",style)
	sail.set_shader_parameter("tissue",preload("res://art/membrane.webp"))
	veins[style]=sail

# The wing pivots are keyed in the original clips. Keep the new root
# fixed to the raised scapula while the membrane rotates around it.
class WingBind extends Node:
	var wings:Array[Node3D]=[]
	func sync()->void:
		for wing in wings:
			wing.position=wing.get_parent().basis.inverse()*(Vector3.UP*.30+GIRDLE.FRONT)

static func saddle(figure:Node3D,style:=0) -> void:
	var chest:=figure.get_node("Joint0/Joint1")
	_tints(style)
	if profiles.is_empty():
		_tints(0)
		var mason:=new()
		mason._sculpt()
	for joint in ["Joint2","Joint9"]:chest.get_node(joint).hide()
	for i in 3:
		var shell:=chest.get_node(SOCKETS[i]) as MeshInstance3D
		shell.mesh=profiles[i]
		shell.extra_cull_margin=.52
		shell.set_surface_override_material(0,bones[style])
		shell.set_surface_override_material(1,veins[style])
		if i:
			var s:=1. if i==2 else -1.
			shell.rotation=Vector3(0.,s*.48,-s*.13)
	for path in preload("res://code/ivory_talons.gd").LEGS:
		var foot:=chest.get_node(path) as MeshInstance3D
		foot.material_override=bones[style]
		if not chest.has_meta("fitted"):continue
		for child in foot.find_children("*","MeshInstance3D",true,false):
			child.material_override=bones[style]
	if not chest.has_meta("fitted"):
		preload("res://code/spectral_legs.gd").fit(chest)
		var bind_pose:=WingBind.new()
		chest.add_child(bind_pose)
		bind_pose.wings.assign([chest.get_node(SOCKETS[1]),chest.get_node(SOCKETS[2])])
		bind_pose.sync()
		figure.get_node("Animator").mixer_applied.connect(bind_pose.sync)
		preload("res://code/old_watch.gd").new().bind(chest)
		chest.set_meta("fitted",true)

func _sculpt() -> void:
	for i in 3:
		solid.clear()
		sails.clear()
		solid_count=0
		sail_count=0
		solid.begin(Mesh.PRIMITIVE_TRIANGLES)
		solid.set_material(bones[0])
		sails.begin(Mesh.PRIMITIVE_TRIANGLES)
		sails.set_material(veins[0])
		if i==0:
			trunk_pass=true
			_back()
			trunk_pass=false
			head_pass=true
			_face()
			head_pass=false
		else:_mantled_wing(-1. if i==1 else 1.)
		solid.generate_tangents()
		var shell:=solid.commit()
		sails.commit(shell)
		profiles[i]=shell

# Orbital centre, station 1222 by 307. The brow rises higher than the
# muzzle. Preserve its lower outline as well, including the small underbite.
func _p(x:float,y:float,across:=0.) -> Vector3:
	return SKULL_SHIFT+Vector3(across,2.76+(307.-y)/245.,1.98+(x-1222.)/234.)

func _jaw(rows:Array,top:bool) -> void:
	# Rows give the dorsal and ventral outlines and the temple width.
	var bands:=[0.,.042,.126,.235,.367,.498,.655,.773,.896,.965,1.]
	var widths:=[0.,.29,.54,.73,.85,.96,1.,.945,.768,.509,0.]
	for side:float in [-1.,1.]:
		var steps:=(rows.size()-1)*6
		var grid:=PackedVector3Array()
		for i in steps+1:
			var j:=mini(i/6,rows.size()-2)
			var q:Vector4=rows[j].cubic_interpolate(rows[j+1],rows[maxi(0,j-1)],rows[mini(j+2,rows.size()-1)],float(i)/6.-j)
			for k in bands.size():
				var h:float=bands[k]
				var y:=lerpf(q.y,q.z,h)
				var pit:=exp(-pow((q.x-1222.)/15.,2)-pow((y-307.)/11.,2.))
				var flat:=.012*sin(h*PI)*sin(q.x*.159+3.*h)
				var x:float=q.w*widths[k]+flat-.024*pit
				if top and q.x>1284.:x-=.042*exp(-pow((q.x-1310.)/8.5,2.)-pow((y-415.)/14.,2.))
				grid.append(_p(q.x,y,side*x))
		var stride:=bands.size()
		for i in steps+1:
			for k in stride:
				var pos:=i*stride+k
				var slope:=grid[mini(i+1,steps)*stride+k]-grid[maxi(i-1,0)*stride+k]
				var crosswise:=grid[i*stride+mini(k+1,stride-1)]-grid[i*stride+maxi(k-1,0)]
				var n:=slope.cross(crosswise).normalized()*side
				_vertex(grid[pos],n,LITHIC,Vector2(float(i)/steps,bands[k]),6 if top else 7)
				if i and k:_quad(solid,solid_count-1,stride)

func _face() -> void:
	_jaw([Vector4(1034,184,314,.084),Vector4(1088,149,341,.226),
		Vector4(1153,173,354,.306),Vector4(1199,223,362,.324),
		Vector4(1225,253,377,.268),Vector4(1248,286,395,.21),
		Vector4(1272,310,413,.158),Vector4(1296,353,439,.146),
		Vector4(1312,382,454,.131),Vector4(1324,406,458,.107),
		Vector4(1328,420,453,.074),Vector4(1330,433,436,.002)],true)
	_jaw([Vector4(1100,288,342,.05),Vector4(1143,301,374,.219),
		Vector4(1184,323,405,.267),Vector4(1219,367,418,.213),
		Vector4(1254,404,438,.172),Vector4(1288,435,470,.106),
		Vector4(1299,449,482,.056),Vector4(1301,486,491,.001)],false)
	_keel(_p(1310,399),_p(1336,419),_p(1320,468),_p(1307,484),Vector3.BACK,.077,.068,LITHIC,20)
	# Brow plates meet the profile of the nasal ridge. The forward point
	# of every arc is embedded in the underlying wedge, including at the tip.
	for i in 9:
		var x:=1309.-13.1*i
		var y:=382.-17.*i-3.*sin(i*1.9)
		var b:=_p(x-13,y-14)
		var tip:=_p(x-19.-i*.56,y-28.-.22*i*i)
		_keel(_p(x,y+18.),b,_p(x-17.,y-27.),tip,Vector3.UP,.055+.006*i,.041,NAPE,10)
	for side:float in [-1.,1.]:
		_orbit(side)
		_temples(side)
	if _short_reach:return
	# A single bead of sea water on the lower jaw.
	_quill([_p(1300,481),_p(1300,492),_p(1299,497),_p(1299,504)],.004,.0015,PEARL,17,9,7)
	_bead(_p(1299,504),Vector3(.011,.016,.011),FLOE,18)
	for s:float in [-1.,1.]:_exhale(s)

func _exhale(s:float) -> void:
	# Three ribbons leave each nostril in the same gust but turn
	# differently as the cold breath mixes and falls away.
	var nose:=_p(1310,415,.132*s)
	for lane in 3:
		var phase:=lane*PI/3.+.54*s
		for i in 31:
			var t:=i/30.
			var p:=nose.bezier_interpolate(nose+Vector3(s*.18,-.18,.081),nose+Vector3(s*.315,-.473,.278),nose+Vector3(s*.53,-.431,.56),t)
			var normal:=Vector3(s*.52,-.72,.46).normalized()
			var wide:=Vector3.UP.slide(normal).normalized().rotated(normal,phase+1.31*t)
			for j in 9:
				var u:=float(j)/8.
				var span:=(.041+.849*t)*(.93+.14*sin(8.*t+phase))
				sails.set_uv(Vector2(4.+lane*2.+u,t))
				sails.set_normal(wide.cross(normal))
				sails.add_vertex(_rest(p+wide*(u-.5)*span))
				sail_count+=1
				if i and j:_quad(sails,sail_count-1,9)

func _orbit(s:float) -> void:
	var n:=Vector3(.856*s,.183,.47).normalized()
	var eye:=_p(1222,310,.246*s)
	preload("res://code/tidal_eye.gd").new().carve(self,eye,s)
	_keel(_p(1244,309,s*.184),_p(1227,278,.324*s),_p(1194,267,.331*s),_p(1151,244,.361*s),n,.042,.038,Color("#2b3445"),18)
	_keel(_p(1243,327,s*.196),_p(1221,329,.267*s),_p(1202,321,.339*s),_p(1191,313,.328*s),n,.034,.022,LITHIC,13)
	_keel(_p(1262,311,.128*s),_p(1239,248,.303*s),_p(1160,229,.406*s),_p(1115,155,.343*s),n,.099,.075,LITHIC,24)
	preload("res://code/old_muzzle.gd").new().carve(self,s)

func _temples(s:float) -> void:
	# Two swept horns of different ages. Traces of the rounded root
	# emerge under chipped shields. Raised seams follow their helices.
	var n:=Vector3(.81*s,.67,-.05)
	var a:=_p(1141,201,.137*s)
	var b:=_p(1004,100,.456*s)
	var c:=_p(959,-59,.677*s)
	var d:=_p(710+48*s,63+9*s,.72*s)
	if not _short_reach:
		b.y+=.179
		c.y+=.43
		d.y+=.577
		d.x+=s*.114
	preload("res://code/stranded_horn.gd").carve(self,a,b,c,d,s)
	_keel(_p(1168,218,.133*s),_p(1103,127,.354*s),_p(1103,70,.219*s),_p(1021,34,.194*s),n,.088,.071,LITHIC,25)
	for i in 12:
		var t:=float(i)/11.
		var p:=a.bezier_interpolate(b,c,d,t*.61)
		var rear:=p+Vector3(s*(.139-.081*t),.091+.109*sin(i*1.44),-.26+.11*t)
		_keel(p,p.lerp(rear,.32)+n*.053,p.lerp(rear,.71)+n*.036,rear,n,.077-.046*t,.064-.032*t,LITHIC,9)
	# Fine scales at the cheek break into increasingly long strands at
	# the throat. Distinct channels of empty air cut through this fringe.
	for j in 3:
		for i in 11:
			var t:=float(i)/10.
			var rough:=sin(i*77.1+j*8.15+s)
			var p:=_p(1199.-36.*j-31.*t,246.+126.*t-23.*j,(.282-.021*j-.065*t)*s)
			var end:=p+Vector3((.149+.047*rough)*s,.241-.257*t+.113*j+.046*rough,-.36-.162*j+.102*rough)
			var h:=Vector3(.087*s,.068*cos(i*.61),.043)
			_keel(p,p.lerp(end,.36)+h,p.lerp(end,.69)+h*.78,end,Vector3(s,.36,0),.059+.018*j,.045,Color("#42526a"),10)
			if i%2==0:
				_vapor(p,p.lerp(end,.51)+h,end,end+Vector3(.078*s,.042,-.251),Vector3(.01,.102,0.))
	for k in 6:
		var p:=_p(1177.-11.*k,363.-4.*k,(.21-.012*k)*s)
		var e:=p+Vector3(s*(.226+.031*k),-.22+.128*sin(4.3*k),-.589-.083*k)
		_quill([p,p+Vector3(.166*s,.043,-.104),e+Vector3(.0,.25,.206),e],.0045,.00023,FLOE,Finish.PEARL,24,5,true)

func _back() -> void:
	# Along each section transport a horizontal axis by the minimum
	# rotation. Catmull-Rom interpolation keeps shoulders and neck tangent.
	var rows:=[
		[1.16,.65,-4.21,.002,.003],[1.10,.595,-4.038,.023,.02],
		[.834,.453,-3.857,.05,.052],[.44,.32,-3.64,.077,.07],
		[-.031,.235,-3.458,.11,.102],[-.493,.253,-3.205,.149,.136],
		[-.684,.27,-2.945,.162,.148],[-.72,.29,-2.604,.179,.17],
		[-.626,.38,-2.32,.196,.222],[-.398,.489,-1.91,.272,.265],
		[-.15,.653,-1.5,.339,.312],[0,.764,-1.13,.45,.377],[0,.862,-.825,.53,.453],
		[0,.925,-.457,.495,.418],[0,.964,-.16,.41,.365],[0,.99,.14,.437,.39],
		[0,1.05,.44,.556,.492],[0,1.093,.70,.585,.574],[0,1.154,.906,.537,.529],
		[0,1.252,1.092,.471,.468],[0,1.357,1.247,.403,.411],
		[0,1.472,1.395,.354,.366],[0,1.585,1.554,.318,.335],[0,1.689,1.723,.284,.307],
		[0,1.774,1.905,.264,.284],[0,1.841,2.091,.247,.257],
		[0,1.877,2.277,.231,.235],[0,1.903,2.506,.219,.209],[0,1.922,2.853,.163,.141]]
	var dense:=[]
	for i in rows.size()-1:
		for j in 4:
			var station:=[]
			for k in 5:station.append(cubic_interpolate(rows[i][k],rows[i+1][k],rows[maxi(i-1,0)][k],rows[mini(i+2,rows.size()-1)][k],float(j)/4.))
			dense.append(station)
	dense.append(rows.back())
	_loft(dense,Color("#405671"),56)
	trunk_pass=false
	_bead(Vector3(0,1.304,-.113), Vector3(.418,.121,.379),Color("#202535"),Finish.HORN)
	trunk_pass=true
	for s:float in [-1.,1.]:
		_wake(s)
		_mane(rows,s)
		_gill_crown(dense,s)
		# Grow the throat plates on the actual sections of the neck.
		# The scutes sweep lengthwise near the shoulder and flatten under the jaw.
		for i in range(68,107,3):
			var r:Array=dense[i]
			var t:=float(i-68)/39.
			var forward:=Vector3(0.,dense[i+1][1]-dense[i-1][1],dense[i+1][2]-dense[i-1][2]).normalized()
			var ventral:=Vector3.RIGHT.cross(forward)
			var axis:=Vector3(0.,r[1],r[2])
			var breadth:=Vector3.RIGHT*s*float(r[3])
			var depth:=ventral*float(r[4])
			var point:=axis+depth*.98+forward*(.072-.037*t)
			var end:=axis+breadth*.92+depth*.31-forward*(.089-.055*t)
			_keel(point,axis+depth*1.085+breadth*.38,axis+breadth*.94+depth*.83,end,
				ventral+Vector3.RIGHT*s*.38,.116-.036*t,.041-.014*t+.005*sin(i*1.8),FLOE,12,false)

# Ribbed opercula follow the measured cross sections of the throat. The
# crown fades into shorter, weathered scales behind the forelimb.
func _gill_crown(rings:Array,s:float)->void:
	var side:=Vector3.RIGHT*s
	for index in 11:
		var i:=103-index*3
		var r:Array=rings[i]
		var c:=Vector3(0.,r[1],r[2])
		var along:=Vector3(0.,rings[i+1][1]-rings[i-1][1],rings[i+1][2]-rings[i-1][2]).normalized()
		var crest:=along.cross(Vector3.RIGHT)
		var bow:=sin(PI*(index+.5)/11.)
		for j in 3:
			var a:=.67+j*.51+.06*cos(index*3.1+s)
			var n:=side*sin(a)+crest*cos(a)
			var lip:=c+side*float(r[3])*sin(a)+crest*float(r[4])*cos(a)
			var foot:=lip-n*.047+along*.065
			var ragged:=.029*sin(index*3.57+j*1.41+s*4.)
			var ridge:=lip+n*(.109+bow*.06)-along*.088
			var end:=lip+n*(.145+.094*bow+ragged)-along*(.256+bow*.126-j*.029)+crest*(.176-j*.096)
			var tint:=Color("26394f").lerp(Color("618a97"),.24+.32*bow+.14*j)
			var outer:=ridge.lerp(end,.63)+n*.035
			_keel(foot,ridge,outer,end,n,.112-.013*j,.039,tint,10)
			var spine:=ridge+n*.017
			var shaft:=outer+n*.022
			_quill([foot,spine,shaft,end],.014,.002,Color("aac0b6") if j==0 else FLOE,Finish.PEARL,9,6)
			if (index+j)%2==0:
				var bud:=foot.bezier_interpolate(spine,shaft,end,.62)
				_bead(bud,Vector3(.013,.012,.021),Color("8ab7bf"),Finish.PEARL)
	# Interrupted scutes like the lobes along the bell of an abyssal medusa.
	for j in 15:
		var i:=14+2*j
		var r:Array=rings[i]
		var c:=Vector3(r[0],r[1],r[2])
		var t:=c.direction_to(Vector3(rings[i+1][0],rings[i+1][1],rings[i+1][2]))
		var normal:=Vector3.UP.cross(t).normalized()*s
		var tip:=normal*.73+Vector3.UP*.684
		var root:=c+normal*float(r[3])*.65+Vector3.UP*float(r[4])*.6
		var length:=.077+.1*j/15.+.026*cos(j*1.89+s)
		_keel(root,root+tip*.062,root+tip*.101-t*length*.46,root+tip*.069-t*length,tip,.05,.024,NAPE,7)

func _mane(rows:Array,s:float) -> void:
	for i in range(26,2*(rows.size()-3)):
		var rib:=i/2
		var row:Array=rows[rib].duplicate()
		if i%2:
			for k in 5:row[k]=lerpf(rows[rib][k],rows[rib+1][k],.5)
		var tangent:=Vector3(0,rows[rib+1][1]-rows[rib-1][1],rows[rib+1][2]-rows[rib-1][2]).normalized()
		var up:=tangent.cross(Vector3.RIGHT)
		for j in 5:
			if j==0 and rib<18:continue
			var rough:=cos(j*18.122+i*3.71+s)
			var angle:=j*.489+.134+.082*rough
			var n:=Vector3(s*sin(angle),0,0)+up*cos(angle)
			var p:Vector3=Vector3(s*sin(angle)*row[3]*.86,row[1],row[2])+up*cos(angle)*row[4]*.85
			var shoulder:=smoothstep(16.,21.,rib)
			var e:=p+Vector3(s*.05,.114-.038*j,-.315+.087*rough)+n*(.077+.031*rough)-tangent*.046
			var reach:=.081+.012*rough-.018*shoulder
			_keel(p,p.lerp(e,.31)+n*.092,p.lerp(e,.74)+n*.067,e,n,reach+.036,.055,Color("#42516c"),10)
			if rib>17 and (i+j)%2==1:
				var end:=e+Vector3(.021*s,.039+.052*rough,-.093)
				_keel(p,p.lerp(e,.33)+n*.104,p.lerp(end,.66)+n*.078,end,n,reach*.44,.032,NAPE,10)
				_vapor(p,p.lerp(e,.67)+n*.195,e,end+Vector3(.14*s,.06,-.22),n*.27)

func _mantled_wing(s:float) -> void:
	var arm:=Vector3(.809*s,.56,-.819)
	var palm:=Vector3(1.444*s,2.196,.195)
	var socket:=Vector3(0.,-.06,0.)
	_quill([socket,Vector3(.48*s,.147,-.147),Vector3(.602*s,.19,-.663),arm],.211,.106,NAPE,Finish.SCALE,21,18)
	_quill([arm,Vector3(.981*s,.975,-1.012),Vector3(.841*s,1.773,-.369),palm],.136,.068,LITHIC,Finish.SCALE,22,18)
	_keel(palm,palm+Vector3(-.072*s,.13,.166),palm+Vector3(.014*s,.349,.084),palm+Vector3(.282*s,.58,.122),Vector3.RIGHT,.105,.127,NAPE,19)
	var tips:=[Vector3(4.38*s,1.29,-1.73),Vector3(3.51*s,.593,-2.876),Vector3(2.618*s,.05,-3.117),Vector3(1.794*s,-.22,-2.849),Vector3(1.038*s,-.322,-2.139),arm,socket]
	var bends:=[Vector3(.381*s,.497,.527),Vector3(.39*s,.061,.16),Vector3(.28*s,.079,-.04),Vector3(.13*s,.14,-.24),Vector3(.084*s,.09,-.24),Vector3(-.087*s,.026,-.197),Vector3(-.184*s,.109,-.04)]
	var paths:=[]
	for i in tips.size():
		var p:Vector3=tips[i]
		var b:Vector3=bends[i]
		var c:=palm.lerp(p,.28)+b
		var d:=palm.lerp(p,.77)+b*.68
		paths.append([palm,c,d,p])
		_quill([palm,c,d,p],.092 if i==0 else .058,.012,NAPE,Finish.SCALE,32,12)
		if i<5:
			var end:=p+(p-d)*.229+Vector3(-.051*s,-.093,-.012)
			_keel(p.lerp(d,.052),p,p.lerp(end,.65)+Vector3(.03*s,0,0),end,Vector3.RIGHT,.019,.021,LITHIC,9)
		if i:_web(paths[i-1],paths[i],i,s)
	# Uneven spurs only on the wrist, with a scarred strip along the spar.
	for i in 14:
		var t:=float(i)/18.
		var path:Array=paths[0]
		var a:=palm.bezier_interpolate(path[1],path[2],path[3],t)
		var b:=a+Vector3((.162+.04*sin(i*3.))*s,.036+.132*exp(-i*.64)-.066*t,-.068)
		_keel(a,a.lerp(b,.35)+Vector3(0,.067,0),a.lerp(b,.7)+Vector3(0,.037,0),b,Vector3.UP,.092-.074*t,.124-.111*t,LITHIC,8)

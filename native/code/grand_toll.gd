extends RefCounted

# A Grand Raid fields two wings. The same file number in each wing shares
# a toll. Neither the targets nor the countdown change on death or pause.
const COLUMNS := ["I","II","III","IV","V","VI","VII","VIII"]
const STRENGTH := 1.38
const HULL := 1.88
const RETINUE := 1.65
const WARNING := 4.
const OPENING := 6.
const INTERVAL := 12.
const BREAK := 12400.
const PENALTY := 23.
const REDUCED := 21.
const FULL := 73.
const CREW := ["Edran","Lowen","Merle","Isolde","Selkie",
	"Rhosyn","Berenice","Orla","Vesper","Veyrin",
	"Theon","Aven","Cerys","Darian","Fenric",
	"Nimue","Yvaine","Adel","Nivelle","Elior"]
# Leave the middle lane clear for the camera behind the player.
const LANES := [-6.5,-4.8,-3.1,-1.4,.3,3.55,5.25]
var turn := 0
var rest := OPENING
var left := 0.
var shield := 0.
var broken := 0
var sounded := 0
var verdict := 0.
var echoes := 0
var _bank := 0.
var _health := 0.
var _healing := 0.
var _reeds:MultiMeshInstance3D
static var _casting:ArrayMesh

static func station(index:int)->Vector3:
	var wing:=index-4
	return Vector3(-8.52-(wing%5)*1.61,0.,LANES[floori(wing/5.)])

func marked(group:int)->bool:
	return left>0. and group%4==turn%4

func names()->String:
	return COLUMNS[turn%4]+" + "+COLUMNS[turn%4+4]

func advance(g,dt:float)->void:
	verdict=maxf(0.,verdict-dt)
	var boss:Dictionary=g.boss_actor()
	if boss.is_empty():
		if is_instance_valid(_reeds):_reeds.hide()
		verdict=0.
		left=0.
		return
	if left<=0.:
		rest=maxf(0.,rest-dt)
		if rest>0.:return
		_health=boss.hp
		# A healer can save a group before its bell starts, not just
		# during the cast. Carry up to a quarter of the next seal.
		_bank=minf(BREAK*.25,maxf(0.,g.meter.restored-_healing)*1.5)
		_healing=g.meter.restored
		shield=BREAK-_bank
		left=WARNING
		_sprout(g)
		g.sound("focus_call",true,.71)
		return
	# Count damage actually removed from this boss and the player's
	# effective healing. No credit for overheal or attacking a guard.
	shield=maxf(0.,BREAK-_bank-(_health-boss.hp)-2.*(g.meter.restored-_healing))
	left=maxf(0.,left-dt)
	if shield>0. and left>0.:
		_sprout(g)
		return
	_reeds.hide()
	var stopped:=shield<=0.
	var power:=REDUCED if stopped else FULL+PENALTY*echoes
	_healing=g.meter.restored
	echoes=0 if stopped else mini(echoes+1,6)
	var top:Vector3=boss.node.position+Vector3.UP*2.7
	var ink:=Color("8bd8c3") if stopped else Color("f4b76e")
	# Resolve a pair once, even when a group member has just been revived.
	var strikes:Array[Vector3]=[]
	for column in [turn%4,turn%4+4]:
		for row in 5:
			var id:int=column*5+row-1
			if id<0:
				if g.hp<=0.:continue
				g.damage_player(power)
			else:
				var a:Dictionary=g.companions[id]
				if a.hp<=0.:continue
				g.damage_companion(a,power)
			var body:Node3D=g.mending.recipient(g,id)
			strikes.append(body.position+Vector3.UP)
	g.magic.volley(top,strikes,ink,.021)
	verdict=2.15
	if stopped:broken+=1
	else:sounded+=1
	g.sound("toll_recoil",true,1.14 if stopped else .78)
	# Count from the start of the cast. A fast break buys more recovery.
	rest=INTERVAL+left-WARNING
	left=0.
	turn+=1

# Salt lilies grow around the ankles of the two threatened groups. The
# stalk bends back on itself to carry a weighted bell and amber tongue.
# One batch for the whole room, driven exclusively by the encounter clock.
static func _lily()->ArrayMesh:
	if _casting:return _casting
	var brass:=preload("res://code/sea_stone.gd").new()
	var m=brass.m
	var gold:=Color("d4a465")
	var shell:=Color("ffe7b0")
	var reed:=Color("61af93")
	var nectar:=Color("ffb55b")
	var up:=Vector3.UP
	var x:=Vector3.RIGHT
	var z:=Vector3.BACK
	var tip:=x*.63+up*.86+z*.065
	m.tube([x*.13,x*.37+up*.16-z*.12,x*.41+up*.62,x*.53+up*.92,tip],
		[.042,.035,.021,.015,.022],gold,2,6)
	m.blade(x*.19,x*.48+up*.23-z*.36,x*.52+up*.79-z*.17,.083,reed,2,x)
	m.blade(x*.26,x*.66+up*.08+z*.15,x*.86+up*.27+z*.38,.106,gold,2,up)
	m.blade(x*.21,x*.41+up*.11-z*.32,x*.64+up*.22-z*.43,.084,reed,2,up)
	m.tube([x*.26,x*.607+up*.12+z*.17,x*.86+up*.27+z*.38],[.012,.013,.003],nectar,3,4)
	var rim:=tip-up*.213
	m.tube([tip,tip-up*.067,tip-up*.158,rim],[.036,.095,.102,.164],gold,2,12)
	m.ring(rim,up,.163,.017,shell,3)
	m.gem(rim+up*.017,rim-up*.195,.063,nectar,3)
	for j in 5:
		var ray:=x.rotated(up,TAU*j/5.)
		m.blade(tip+ray*.035,tip+ray*.126-up*.129,rim+ray*.172-up*.048,.033,shell,3,ray)
	_casting=brass.finish()
	return _casting

func _sprout(g)->void:
	if not is_instance_valid(_reeds):
		_reeds=MultiMeshInstance3D.new()
		_reeds.name="Bellflowers"
		_reeds.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var field:=MultiMesh.new()
		field.transform_format=MultiMesh.TRANSFORM_3D
		field.mesh=_lily()
		field.instance_count=30
		_reeds.multimesh=field
		g.allies_root.add_child(_reeds)
	var elapsed:=WARNING-left
	var n:=0
	var mesh:=_reeds.multimesh
	for column in [turn%4,turn%4+4]:
		for row in 5:
			var id:int=column*5+row-1
			if (g.hp if id<0 else g.companions[id].hp)<=0.:continue
			var foot:Vector3=g.mending.recipient(g,id).position
			for i in 3:
				var phase:float=id*1.713+i*TAU/3.
				var sway:=sin(elapsed*3.1+phase)
				var stretch:=smoothstep(.0,.54,elapsed+.11-.046*i)
				var rise:=(.77+.095*i+.063*sway+.34*(1.-smoothstep(.0,1.3,left)))*stretch
				var arc:=Basis(Vector3.UP,phase+.14*sway)
				arc=arc.scaled(Vector3(.8+.2*stretch,maxf(.015,rise),.8+.2*stretch))
				mesh.set_instance_transform(n,Transform3D(arc,foot+Vector3.UP*.054))
				n+=1
	mesh.visible_instance_count=n
	_reeds.visible=n>0

extends RefCounted
const SeaRoutes=preload("res://code/sea_routes.gd")

# A call is attached to one boss, so restarts, abandoned runs and Endless
# never inherit another room's timer or cast markers.
const LEVELS:=[.80,.45]
const WARNING:=1.8
const RECOVERY:=8.
const EMBER:=Color("ff8364")
const WICK:=Color("ffd09b")
const Stone=preload("res://code/sea_stone.gd")
static var _seal:ArrayMesh
var wave:=0
var remaining:=0.
var rest:=0.
var _marks:Array[Node3D]=[]
var _ports:Array[Vector3]=[]
var _flock:=""

static func tick(g,dt:float)->void:
	if g.enemies.is_empty() or g.run_finished:return
	var boss:Dictionary=g.enemies[0]
	if not boss.boss or boss.hp<=0.:return
	boss.summons.advance(g,boss,dt)

func advance(g,b:Dictionary,dt:float)->void:
	if remaining>0.:
		remaining=maxf(0.,remaining-dt)
		var t:=1.-remaining/WARNING
		for mark in _marks:
			mark.rotation.y=t*1.35
			mark.scale=Vector3.ONE*(.67+.33*smoothstep(0.,.32,t))
			mark.scale.y=.35+t*t*.94
		if remaining<=0.:_release(g)
		return
	rest=maxf(0.,rest-dt)
	if wave>=LEVELS.size() or b.hp>b.max_hp*LEVELS[wave]:return
	# Allow a full warning's worth of breathing room after a landing.
	# One straggler can be intercepted during the warning. Keep the longer
	# respite while the previous wave still has a pair on the field.
	if rest>RECOVERY-WARNING:return
	if rest>0.:
		var survivors:=0
		for foe in g.enemies:
			if foe.hp>0. and foe.get("reinforcement",false):
				survivors+=1
				if survivors>=2:return
	var raid:bool=g.site in SeaRoutes.RAIDS
	var pack:String=g.Instances.PACKS[g.site]
	# Draw from the native escort. Never layer two simultaneous tide casts.
	_flock=""
	for i in (3 if raid else 2):
		var kind:=pack.substr((i+wave*2)%pack.length(),1)
		if kind=="S" and _flock.contains(kind):kind="C"
		_flock+=kind
		var point:=_shore(g,i)
		_ports.append(point)
		var marker:=MeshInstance3D.new()
		marker.name="DrownedSigil"
		marker.mesh=_carve()
		marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.allies_root.add_child(marker)
		marker.position=point
		_marks.append(marker)
		g.magic.arc(b.node.position+Vector3.UP*1.65,point+Vector3.UP*.42,EMBER,.021)
	remaining=WARNING
	g.sound("focus_call",true,.79)

func incoming_count() -> int:
	return _ports.size() if remaining > 0. else 0

func _shore(g,index:int)->Vector3:
	# Two flanks and, in raids, a third route from behind the boss. Prefer
	# empty tiles. A player can deliberately move onto a seal to intercept.
	var side:float=1. if (index+wave+g.site)%2==0 else -1.
	var best:=-INF
	var point:=Vector3.ZERO
	var x:float=clampf(g.enemies[0].node.position.x,-7.5,4.)
	for dx:float in [-2.,1.4,-5.1,4.7]:
		var p:=Vector3(x+dx,0.,side*6.4) if index<2 else Vector3(x+7.5,0.,dx*.53)
		var dist:float=p.distance_squared_to(g.player.position)
		for a in g.companions:
			if a.hp>0.:dist=minf(dist,p.distance_squared_to(a.node.position))
		for e in g.enemies:
			if e.hp>0.:dist=minf(dist,p.distance_squared_to(e.node.position))
		var rank:=minf(dist,16.)-.18*absf(dx)
		if rank>best:
			point=p
			best=rank
	return point

func _release(g)->void:
	_clear_marks()
	var bodies:=PackedStringArray()
	for kind in _flock:bodies.append("beast"+kind)
	g.spawn_pack({"roster":_flock,"name":""},bodies,_ports)
	for p in _ports:g.magic.ring(p,1.26,EMBER,.38)
	wave+=1
	rest=RECOVERY
	_ports.clear()

func _clear_marks()->void:
	for mark in _marks:
		if is_instance_valid(mark):
			mark.hide()
			mark.queue_free()
	_marks.clear()

func dismiss(g)->void:
	_clear_marks()
	remaining=0.
	_ports.clear()
	# The original escort fights on. Bound spirits dissolve with their
	# summoner and award no extra damage, charge, currency or clear.
	for foe in g.enemies:
		if foe.hp<=0. or not foe.get("reinforcement",false):continue
		foe.hp=0.
		g.hide_score_marks(foe)
		if is_same(g.focus_order.target,foe):g.focus_order.clear()
		if is_same(g.selected_enemy,foe):g.selected_enemy={}
		if is_instance_valid(foe.shatter_sigil):g.release_shatter_sigil(foe)
		foe.node.hide()
		g.magic.ring(foe.node.position,.82,Color("abcfc7"),.31)

static func _carve()->ArrayMesh:
	if _seal:return _seal
	var stone:=Stone.new()
	var center:=Vector3.UP*.13
	stone.m.ring(center,Vector3.UP,1.02,.051,EMBER,3)
	stone.m.ring(center,Vector3.UP,.76,.019,WICK,3)
	for j in 8:
		var r:=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/8.)
		var p:=center+r*.89
		var h:=.92 if j%2==0 else .44
		stone.m.gem(p,p+r*.12+Vector3.UP*h,.095,EMBER,3)
		stone.m.gem(p,p-r*.62,.062,WICK,3)
	_seal=stone.finish()
	return _seal

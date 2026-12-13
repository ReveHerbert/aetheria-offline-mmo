extends RefCounted

# Public slots match the party frames. A pursuit follows a live actor's
# position. An attack only commits a point, never a tracking reference.
const NONE:=-2
const WIZARD:=-1
const REACH:=21.
const REPEAT:=2.8
var _reserved:={}
var _pressure:={}
var _sample_at:=-INF
var _last_damage:={}
var _activity:={}
var _generation:=0

func reset()->void:
	_reserved.clear()
	_pressure.clear()
	_last_damage.clear()
	_activity.clear()
	_sample_at=-INF
	_generation+=1

func _living(g,id:int)->bool:
	if id==WIZARD:return g.hp>0. and is_instance_valid(g.player)
	if id<0 or id>=g.companions.size():return false
	var unit:Dictionary=g.companions[id]
	return unit.hp>0. and is_instance_valid(unit.node)

func _point(g,id:int)->Vector3:
	return g.player.position if id==WIZARD else g.companions[id].node.position

func _in_room(g,id:int)->bool:
	if not _living(g,id):return false
	if not g.voyage.active:return true
	# When the party enters first, the player can still be on the previous
	# island. Let the moving party draw pursuit from the western bridge.
	var dx:float=_point(g,id).x-g.voyage.center()
	var west:float=-17.65 if g.voyage.leg==2 else -16.
	if id!=WIZARD:west=-28.
	return dx>=west and dx<=17.65

func _reachable(g,id:int,origin:Vector3)->bool:
	return _in_room(g,id) and origin.distance_squared_to(_point(g,id))<=REACH*REACH

func player_present(g,enemy:Dictionary)->bool:
	return _reachable(g,WIZARD,enemy.node.position)

func has_target(g,enemy:Dictionary)->bool:
	var origin:Vector3=enemy.node.position
	for id in range(WIZARD,g.companions.size()):
		if _reachable(g,id,origin):return true
	return false

# Read the existing combat totals at most four times a second. Only the
# recent increase matters. A big opening hit cannot hold a whole room.
func _sample(g,now:float)->void:
	var elapsed:=now-_sample_at
	if elapsed<.25:return
	_sample_at=now
	var fade:=exp(-.86*elapsed)
	for row in g.meter.actors:
		var id:int=row.slot-1
		var amount:float=row.damage
		var delta:=maxf(0.,amount-float(_last_damage.get(id,0.)))
		_activity[id]=minf(1.65,float(_activity.get(id,0.))*fade+log(1.+delta/120.)*.51)
		_last_damage[id]=amount

func _covers(g,from:Vector3,aim:Vector3,kind:String,at:Vector3)->bool:
	if kind=="breath":
		var axis:=from.direction_to(aim)
		return axis.length_squared()>.01 and g.inside_breath(at,from,axis,1.79)
	var radius:float=g.GROUND_STRIKE_RADIUS+.16
	if aim.distance_squared_to(at)<radius*radius:return true
	if kind not in ["starburst","shards"]:return false
	var offset:=Vector3(2.7,0.,.8 if kind=="starburst" else -.32)
	return minf((aim+offset).distance_squared_to(at),(aim-offset).distance_squared_to(at))<radius*radius

# After a full volley every ally may be on notice. Remember accumulated
# exposure for a little longer, lest two targets alternate indefinitely.
func _exposure(id:int,now:float)->float:
	var mark:Vector2=_pressure.get(id,Vector2.ZERO)
	return maxf(0.,mark.x-.47*maxf(0.,now-mark.y))

func _warn(id:int,now:float)->void:
	_reserved[id]=now+REPEAT
	_pressure[id]=Vector2(minf(8.,_exposure(id,now)+2.4),now)

func _pick(g,e:Dictionary,kind:String)->int:
	var casting:=not kind.is_empty()
	var now:float=g.run_clock
	_sample(g,now)
	var origin:Vector3=e.node.position
	var claimed:={}
	var avoid:Array[Vector3]=[]
	for other in g.enemies:
		if other.hp<=0. or is_same(other,e) or other.get("hunt_epoch",-1)!=_generation:continue
		var seat:int=other.get("hunt_slot",NONE)
		if seat!=NONE:claimed[seat]=int(claimed.get(seat,0))+1
	if casting:
		for seat:int in _reserved:
			if _reserved[seat]>now and _in_room(g,seat):avoid.append(_point(g,seat))
	var best:=NONE
	var high:=-INF
	var previous:int=e.get("hunt_slot",NONE) if e.get("hunt_epoch",-1)==_generation else NONE
	for id in range(WIZARD,g.companions.size()):
		if not _in_room(g,id):continue
		var p:=_point(g,id)
		var distance:=p.distance_to(origin)
		if casting and distance>REACH:continue
		var actor:Dictionary={} if id==WIZARD else g.companions[id]
		var health:float=g.hp/g.armour if id==WIZARD else actor.hp/actor.max_hp
		var casting_now:bool=g.cast_time>0. if id==WIZARD else actor.cast>0.
		var healing:bool=g.profile.school==6 if id==WIZARD else actor.role=="Mender"
		var warden:bool=id!=WIZARD and actor.role=="Warden"
		var score:float=-(.22 if casting else .43)*distance
		score+=float(_activity.get(id,0.))+.72*(1.-health)
		if casting_now:score+=.81 if healing else .37
		if warden and e.boss and distance<8.:score+=1.03
		if id==previous:score+=.63 if casting else 1.24
		# Separate pursuers before the first volley. A target just warned,
		# or caught in a wider blast, gets a stronger temporary reprieve.
		score-=int(claimed.get(id,0))*(.67 if casting else 1.94)
		if _reserved.get(id,-INF)>now:score-=12. if casting else 1.14
		if casting:
			score-=_exposure(id,now)
			if id==e.get("last_aim",NONE):score-=2.2
			for avoid_at in avoid:
				if _covers(g,origin,p,kind,avoid_at):
					score-=5.4
					break
		elif distance>REACH:score-=7.
		if score>high:
			high=score
			best=id
	return best

func _track(g,e:Dictionary,id:int)->void:
	e.hunt_epoch=_generation
	e.hunt_slot=id
	# Slightly different attention spans keep a large pack from turning
	# simultaneously. Death and leaving the island break a lock at once.
	e.hunt_until=g.run_clock+.64+.21*absf(sin(e.home.z*2.7+e.home.x))

func frontline(game,enemy:Dictionary)->Vector3:
	var id:int=enemy.get("hunt_slot",NONE)
	if enemy.get("hunt_epoch",-1)!=_generation or game.run_clock>=enemy.get("hunt_until",-INF) or not _in_room(game,id):
		id=_pick(game,enemy,"")
		_track(game,enemy,id)
	return _point(game,id) if id!=NONE else enemy.node.position

func reserve_player(game)->void:
	if _in_room(game,WIZARD):_warn(WIZARD,game.run_clock)

func choose(game,e:Dictionary,kind:String)->Vector3:
	if kind not in ["claw","shards","starburst","undertow","breath"]:
		return frontline(game,e)
	# These counterattacks are taught through the player's own dodge.
	# In an unmanned raid a living ally substitutes for the absent wizard.
	var personal:bool=(kind=="breath" and (e.vaelora or (e.has("eclipse") and e.cycle==1))) or (
		kind=="claw" and e.get("mourner",false) and is_instance_valid(game.mourner_pearl) and not game.mourner_pearl.spent
	) or (e.ithren and e.cycle==1)
	var id:=WIZARD if personal and player_present(game,e) else _pick(game,e,kind)
	if id==NONE:return e.node.position
	var point:=_point(game,id)
	e.last_aim=id
	_track(game,e,id)
	_warn(id,game.run_clock)
	for other in range(WIZARD,game.companions.size()):
		if other==id or not _in_room(game,other):continue
		if _covers(game,e.node.position,point,kind,_point(game,other)):
			_reserved[other]=maxf(_reserved.get(other,-INF),game.run_clock+1.12)
	return point

func choir(game,e:Dictionary)->Array:
	# The Eclipse puzzle uses the first quintet. Empty or distant sections
	# fall through to the next active section on the deck.
	var columns:=8 if game.companions.size()==39 else 4
	var group:int=e.get("choir_group",0) if game.companions.size()>=19 and not e.has("eclipse") else 0
	var centers:=[]
	for attempt in columns:
		for id in range(WIZARD,game.companions.size()):
			if floori((id+1)/5.)!=group or not _reachable(game,id,e.node.position):continue
			centers.append(_point(game,id))
			_warn(id,game.run_clock)
		group=(group+1)%columns
		if not centers.is_empty():break
	e.choir_group=group
	return centers if not centers.is_empty() else [e.node.position]


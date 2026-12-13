extends RefCounted

# Movement time is independent of the local spell clock, even in the
# Time Cathedral. Reserve the cooldown on key-down, before the next tick.
const RECHARGE:=2.15
const REACH:=3.6
const DURATION:=.18
var cooldown:=0.
var _pending:=false
var _origin:=Vector3.ZERO
var _goal:=Vector3.ZERO
var _phase:=1.

func press(leap)->void:
	if cooldown>0.:
		leap.press(cooldown)
	else:
		cooldown=RECHARGE
		_pending=true

func release(cancel:bool)->void:
	if cancel:
		if _pending:cooldown=0.
		_pending=false
		_phase=1.

func advance(g,dt:float,direction:Vector3,sideways:bool)->bool:
	cooldown=maxf(0.,cooldown-dt)
	if _pending:
		_pending=false
		_begin(g,direction,sideways)
	if _phase>=1.:return false
	_phase=minf(1.,_phase+dt/DURATION)
	# Fast launch, gentle braking. The route and ground checks stay live.
	var t:=_phase*(1.55-.55*_phase)
	g.player.position=g.walk_step(_origin.lerp(_goal,t))
	if g.walk_target!=null and g.player.position.distance_to(g.walk_target)<.13:
		g.walk_target=null
		g.step_mark.clear()
	return true

func _begin(g,direction:Vector3,sideways:bool)->void:
	var heading:Vector3=direction if direction.length_squared()>.0001 else g.player.basis.z
	heading=heading.slide(Vector3.UP).normalized()
	_origin=g.player.position
	_goal=_origin
	var reach:=REACH
	if g.walk_target!=null:
		reach=minf(reach,_origin.distance_to(g.travel_aim(g.walk_target)))
	# Never take a shortcut over seawater, a bend in the causeway or the
	# far side of the castle wall, even when both endpoints are walkable.
	for i in range(1,37):
		var point:=_origin+heading*minf(reach,.1*i)
		var landed:Vector3=g.walk_step(point)
		if g.gates.on_stairs():
			if (landed-point).slide(Vector3.UP).length_squared()>.0001 or absf(landed.y-_goal.y)>.12:break
		elif landed.distance_squared_to(point)>.0001:break
		_goal=landed
		if .1*i>=reach:break
	if _origin.distance_squared_to(_goal)<.0025:return
	if not sideways:
		g.aim_last=heading
		g.face(g.player,heading)
	_phase=0.
	g.leap.dash(_goal-_origin,DURATION)
	if not g.gates.timeless():preload("res://code/dash_wake.gd").cast(g,_origin,_goal)
	g.sound("step",true,1.08)


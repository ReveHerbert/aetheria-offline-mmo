extends RefCounted

# Visiting wizards own no guild, save fields or combat slots. Their names
# are stable so a keepsake can change hands again on a later visit.
const Portal=preload("res://code/veil_portal.gd")
const Airspace=preload("res://code/college_airspace.gd")
const Exchange=preload("res://code/social_exchange.gd")
const NAMES:=["Enid","Orrin","Cerys","Darian","Ysra","Lowen","Merle","Aldin",
	"Rhosyn","Bastien","Adel","Nivelle","Elior","Maris","Vesper","Iona","Kellan","Orla"]
const ORDER:=[0,3,5,1,2,6,4,7]
const CONTACT:=.43
enum { OPENING, WALKING, LOOKING, WAITING, LEAVING }
var _host:WeakRef
var _routes:Array[PackedVector3Array]=[]
var _visits:Array[Dictionary]=[]
var _effects:Array[WeakRef]=[]
var _rng:=RandomNumberGenerator.new()
var _next:=.0
var _gap:=.0
var _route:=0
var _name:=0
var _away
var _foreign:=false
var _hall:=false
var _exchange:=Exchange.new()

func setup(game) -> void:
	reset()
	_host=weakref(game)
	_rng.randomize()
	_next=1.8
	_gap=.0
	_route=0
	_name=_rng.randi_range(0,NAMES.size()-1)
	if is_instance_valid(game.get("crossroads")):game.crossroads.bind_town(game)
	# Keep the center and cathedral doors clear for arrivals. The two
	# southern arcs follow the terraces below the reading stones.
	_routes=[
		_court([[-4.7,-12.7],[-5.7,-9.8],[-6.3,-7.3],[-7.55,-4.92],[-9.42,-3.73],[-12.6,-3.6]]),
		_court([[3.9,-12.68],[4.8,-9.9],[5.3,-6.2],[6.5,-4.51],[9.,-3.76],[12.52,-3.65]]),
		_court([[-16.2,1.2],[-15.,-2.5],[-14.,-4.1],[-13.,-5.06],[-11.87,-5.3]]),
		_court([[-12.7,6.45],[-9.52,8.8],[-5.47,11.38],[-.72,12.4],[4.3,11.93],[8.46,10.48],[12.7,7.15]]),
		_path([[57.4,3.91],[60.1,3.3],[63.2,2.71],[66.34,2.65],[67.27,1.93],[67.94,-.13],[69.16,-2.03]]),
		_crescent(-1.),
		_crescent(1.),
		_court([[-8.23,4.45],[-5.47,5.1],[-3.1,4.91],[.03,4.72],[3.3,5.08],[6.65,6.03]])
	]

func _court(rows:Array) -> PackedVector3Array:
	var route:=_path(rows)
	for i in route.size():route[i]+=Airspace.College.COURT
	return route

# The home roster belongs to the stage and sleeps intact while the player
# travels. Only the small guest company of the current world is replaced.
func setup_away(game,zone:int) -> void:
	clear_away(game)
	_away=get_script().new()
	_away._begin_visit(game,zone)

func _begin_visit(game,zone:int) -> void:
	_host=weakref(game)
	_foreign=true
	_rng.randomize()
	_next=2.3
	_name=posmod(_rng.randi_range(0,NAMES.size()-1)+zone,NAMES.size())
	_route=posmod(zone,3)
	_hall=zone==10
	if _hall:
		_routes=[
			_path([[-4.5,11.4],[-3.73,6.2],[-4.59,1.3],[-4.1,-3.6],[-4.84,-8.5],[-3.,-11.82]]),
			_path([[3.2,-11.5],[5.3,-7.2],[4.4,-2.4],[4.55,3.8],[3.62,8.2],[4.4,11.2]]),
			_path([[-5.58,-7.3],[-2.2,-6.8],[.9,-4.26],[1.84,.3],[.75,4.62],[-2.95,6.75]])
		]
		return
	# No paths through the world entrance or the spawn point at (0,0,3).
	_routes=[
		_path([[-7.31,2.8],[-6.14,1.04],[-4.09,.49],[-3.73,-1.92],[-4.55,-4.76],[-.83,-6.78]]),
		_path([[.83,-6.91],[3.69,-5.27],[4.72,-3.02],[4.34,-.98],[6.68,.78],[7.82,2.81]]),
		_path([[-5.48,4.47],[-4.25,5.79],[-1.85,6.08],[.14,6.76],[2.54,6.27],[4.86,4.72]])
	]

func advance_away(game,dt:float) -> void:
	if _away!=null:_away.advance(game,dt)

func clear_away(_game) -> void:
	if _away==null:return
	_away.reset()
	_away=null

func _path(rows:Array) -> PackedVector3Array:
	var route:=PackedVector3Array()
	for xz in rows:route.append(Vector3(xz[0],0.,xz[1]))
	return route

func _crescent(side:float) -> PackedVector3Array:
	var route:=PackedVector3Array()
	for i in 13:
		var a:=lerpf(.319,2.252 if side<0. else PI-.306,i/12.)
		var p:=Airspace.WATER*Vector2(cos(a),side*sin(a))*Airspace.PATH
		route.append(Airspace.LAKE+Vector3(p.x,0.,p.y))
	return route

func reset() -> void:
	var game=_host.get_ref() if _host!=null else null
	clear_away(game)
	_exchange.release()
	_exchange=Exchange.new()
	for v in _visits:_remove(game,v)
	_visits.clear()
	_routes.clear()
	for ref in _effects:
		var effect=ref.get_ref()
		if is_instance_valid(effect):effect.queue_free()
	_effects.clear()
	_host=null

func _remove(game,v:Dictionary) -> void:
	var actor:Dictionary=v.actor
	if actor.is_empty():return
	if is_instance_valid(game):
		game.travelers.erase(actor)
		if is_same(game.inspected,actor):game.inspected={}
	if is_instance_valid(actor.node):actor.node.queue_free()
	v.actor={}

func _portal(game,p:Vector3,arriving:bool,look:int) -> void:
	for i in range(_effects.size()-1,-1,-1):
		if _effects[i].get_ref()==null:_effects.remove_at(i)
	var gate:=Portal.new()
	gate.position=p
	game.allies_root.add_child(gate)
	gate.open(arriving,look)
	_effects.append(weakref(gate))

func _open_spot(game,p:Vector3) -> bool:
	if is_instance_valid(game.player) and game.player.position.distance_squared_to(p)<2.89:return false
	for actor in game.travelers:
		if not is_instance_valid(actor.node) or not actor.node.visible:continue
		if actor.node.position.distance_squared_to(p)<(3.24 if actor.mount>=0 else 1.44):return false
	return true

func _invite(game) -> void:
	# Spread out the portals and reserve only one traveler per path.
	for attempt in _routes.size():
		var lane:int=_route if _foreign else ORDER[_route]
		_route=(_route+1)%_routes.size()
		var occupied:=false
		for v in _visits:
			if v.lane==lane:
				occupied=true
				break
		if occupied:continue
		var route:=_routes[lane].duplicate()
		if _rng.randf()<.5:route.reverse()
		if not _open_spot(game,route[0]):
			route.reverse()
			if not _open_spot(game,route[0]):continue
		var tag:=_next_tag(game)
		var look:int=NAMES.find(tag)%game.LOOKS.size()
		var speed:=_rng.randf_range(1.04,1.49)
		_visits.append({"lane":lane,"path":route,"original":route.duplicate(),"state":OPENING,"time":CONTACT,
			"stay":_rng.randf_range(70.,116.),"avoid":Vector3.ZERO,"stuck":0.,"last":INF,
			"actor":{},"look":look,"tag":tag,"pace":speed,"speed":.0,"index":1,
			"pause":_rng.randi_range(2,route.size()-2),"turn":_rng.randf_range(-1.07,1.07)})
		_portal(game,route[0],true,look)
		# No second gate while the first one's embers are still in view.
		_next=_rng.randf_range(4.5,7.) if _visits.size()<4 else _rng.randf_range(7.,11.)
		_gap=maxf(_gap,4.)
		return
	_next=.54

func _next_tag(game) -> String:
	for i in NAMES.size():
		var tag:String=NAMES[_name]
		_name=(_name+1)%NAMES.size()
		var found:=false
		for v in _visits:
			if v.tag==tag:
				found=true
				break
		if _foreign:
			for other in game.travelers:
				if other.tag==tag:found=true
		if not found:return tag
	return "Traveler"

func _arrive(game,v:Dictionary) -> void:
	var path:PackedVector3Array=v.path
	# actor() rolls a wandering delay. Keep this procession independent
	# of the resident schedule and all subsequent encounter rolls.
	var prior:int=game.rng.state
	var actor:Dictionary=game.actor("wizard%d"%v.look,path[0],v.tag)
	game.rng.state=prior
	actor.social=true
	actor.available=true
	actor.veil_guest=true
	actor.look=v.look
	preload("res://code/harbor_pipe.gd").fit(game,actor.figure,v.look)
	actor.node.name="Visitor_"+v.tag
	actor.goal=path[1]
	game.face(actor.node,path[1]-path[0])
	game.travelers.append(actor)
	v.actor=actor
	v.state=WALKING
	v.time=.0

func _return_trip(game,v:Dictionary,turn_back:=false) -> void:
	var path:PackedVector3Array=v.path.duplicate()
	path.reverse()
	# Repeat a familiar journey along a different side of the street.
	# Always start from the original route so detours cannot accumulate.
	# On the narrow lakeshore keep the surveyed chords unchanged.
	if not turn_back and (_foreign or v.lane not in [5,6]):
		var rail:PackedVector3Array=v.original.duplicate()
		if rail[0]!=path[0]:rail.reverse()
		var side:=_rng.randf_range(-.78,.78)
		for i in range(1,rail.size()-1):
			var tangent:=rail[i-1].direction_to(rail[i+1])
			var alt:=rail[i]+Vector3(-tangent.z,0.,tangent.x)*side*sin(PI*i/(rail.size()-1))
			path[i]=game.gates.confine(alt) if _foreign else Airspace.project(alt,false)
		v.pace=_rng.randf_range(1.02,1.52)
	v.path=path
	v.index=1
	v.pause=_rng.randi_range(2,path.size()-2)
	v.turn=_rng.randf_range(-1.07,1.07)
	v.state=WALKING
	v.last=INF
	v.stuck=0.
	v.actor.goal=path[1]
	_stride(game,v)

# Look ahead on the current leg. The same side wins when two walkers
# meet head-on. A short filtered offset keeps the evasive step continuous.
func _detour(relative:Vector3,forward:Vector3,width:float,distance:float)->Vector3:
	var along:=relative.dot(forward)
	if along<-.1 or along>minf(2.55,distance+.15):return Vector3.ZERO
	var right:=Vector3(-forward.z,0.,forward.x)
	var side:=relative.dot(right)
	if absf(side)>=width:return Vector3.ZERO
	var hand:float=1. if absf(side)<.06 else -signf(side)
	return right*hand*(width-absf(side))*1.65*(1.-smoothstep(.72,2.55,along))

func _walk(game,v:Dictionary,dt:float) -> void:
	var actor:Dictionary=v.actor
	var pivot:Node3D=actor.node
	var path:PackedVector3Array=v.path
	var target:=path[v.index]
	var remaining:=pivot.position.distance_to(target)
	var heading:=pivot.position.direction_to(target)
	var bias:=Vector3.ZERO
	var occupied:=false
	if is_instance_valid(game.player) and game.player.position.y<1.9:
		var hero:Vector3=game.player.position.slide(Vector3.UP)
		var radius:=1.52 if game.riding else 1.07
		# There is no passing lane between the lake and the tree roots.
		# Turn back along the same chord instead of brushing the rider.
		if not _foreign and v.lane in [5,6] and hero.distance_to(pivot.position)<radius+.48 and (hero-pivot.position).dot(heading)>.05:
			var return_index:int=path.size()-v.index
			_return_trip(game,v,true)
			v.index=return_index
			v.speed=0.
			v.avoid=Vector3.ZERO
			actor.goal=v.path[return_index]
			return
		bias+=_detour(hero-pivot.position,heading,radius,remaining)
		occupied=hero.distance_to(target)<radius
	for other in game.travelers:
		if is_same(other,actor) or not is_instance_valid(other.node) or not other.node.visible:continue
		var offset:Vector3=other.node.position-pivot.position
		if offset.length_squared()>9.:continue
		bias+=_detour(offset,heading,.86,remaining)
		if other.node.position.distance_squared_to(target)<.63:occupied=true
	v.avoid=v.avoid.lerp(bias.limit_length(1.75),1.-exp(-10.*dt))
	var course:Vector3=(heading+v.avoid).normalized()
	var stop:bool=v.index==v.pause or v.index==path.size()-1
	var pace:float=v.pace
	if stop:pace=minf(pace,sqrt(5.4*remaining))
	elif remaining<.72:
		var next:=target.direction_to(path[v.index+1])
		course=course.lerp(next,.42*(1.-smoothstep(0.,.72,remaining))).normalized()
	if not course.is_zero_approx():
		pivot.rotation.y=lerp_angle(pivot.rotation.y,atan2(course.x,course.z),1.-exp(-9.4*dt))
		pace*=lerpf(.08,1.,smoothstep(-.25,.84,pivot.basis.z.dot(course)))
	v.speed=move_toward(v.speed,pace,3.65*dt)
	var step:float=v.speed*dt
	var arrived:=remaining<=maxf(step+.0001, .055 if stop else .19) or (occupied and remaining<1.25)
	var proposed:=pivot.position+course*minf(step,remaining)
	var previous:=pivot.position
	pivot.position=game.gates.confine(proposed) if _hall else proposed if _foreign else Airspace.project(proposed,false)
	game.Stride.track(actor.figure,pivot.position-previous,dt)
	v.stuck=0. if remaining<v.last-.005 else v.stuck+dt
	if remaining<v.last-.005:v.last=remaining
	if v.stuck>2.2:arrived=true
	if not arrived:return
	v.stuck=.0
	v.last=INF
	if v.index==path.size()-1:
		v.state=WAITING
		v.time=_rng.randf_range(2.2,5.3)
	elif v.index==v.pause:
		v.state=LOOKING
		v.time=_rng.randf_range(2.1,5.1)
		v.turn=pivot.rotation.y+v.turn
	v.index+=1
	if v.state!=WALKING:
		v.speed=.0
		game.animate(actor.figure,"idle")
		actor.figure.get_node("Animator").speed_scale=1.
	if v.index<path.size():actor.goal=path[v.index]

func _stride(game,v:Dictionary) -> void:
	game.animate(v.actor.figure,"walk")
	v.actor.figure.get_node("Animator").speed_scale=v.pace/1.26

func advance(game,dt:float) -> void:
	if dt<=0. or _host==null or _host.get_ref()!=game or (not _foreign and not game.town):return
	if game.hud.page!="":return
	_exchange.advance(game,dt,_foreign,_rng)
	_next-=dt
	_gap-=dt
	for i in range(_visits.size()-1,-1,-1):
		var v:=_visits[i]
		if v.actor.get("speaking",false):
			v.speed=0.
			v.avoid=Vector3.ZERO
			v.stuck=0.
			continue
		v.time-=dt
		v.stay-=dt
		if v.state in [LOOKING,WAITING,LEAVING]:game.Stride.track(v.actor.figure,Vector3.ZERO,dt)
		match v.state:
			OPENING:
				if v.time<=0.:
					_arrive(game,v)
					_stride(game,v)
			WALKING:_walk(game,v,dt)
			LOOKING:
				var guest:Node3D=v.actor.node
				var glance:float=v.turn
				guest.rotation.y=lerp_angle(guest.rotation.y,glance,1.-exp(-3.27*dt))
				if v.time<=0.:
					v.state=WALKING
					_stride(game,v)
			WAITING:
				if v.time>0.:continue
				if v.stay<=0. and _gap<=0. and _visits.size()>(2 if _foreign else 5):
					v.state=LEAVING
					v.actor.available=false
					v.time=CONTACT
					_portal(game,v.actor.node.position,false,v.look)
					_gap=_rng.randf_range(9.,15.)
					_next=maxf(_next,_rng.randf_range(4.2,6.6))
				else:_return_trip(game,v)
			LEAVING:
				if v.time<=0.:
					_remove(game,v)
					_visits.remove_at(i)
	if _next<=0. and _visits.size()<_routes.size():_invite(game)


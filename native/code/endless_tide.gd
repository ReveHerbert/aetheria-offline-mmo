extends RefCounted

# Only the enemy pack changes between waves. The pier, party, spells on
# cooldown and encounter clock belong to the whole expedition.
const SITE:=9
const PATROLS:=[
	["Reef Watch","CJSCSJCDW"],
	["Mist Runners","JSCJCWSCD"],
	["The Pale Shoal","SCJWSCCJD"],
	["Ivory Squadron","WCJSDSJCC"],
	["Undertow","SJCCSDJCW"],
	["Black Sails","DCWJSCCSJ"],
	["Lantern Watch","CJWSSJCDD"],
	["The Drowned Choir","JSCJDCWCS"],
]
# The native encounter score takes over after the opening pattern. Each
# captain changes rhythm below the first health threshold.
const CAPTAINS:=[
	["Vessa, Bell Keeper","CJSCCJSWD","KTU","WTK"],
	["Neris of the Veil","JSCSJWCCD","FOU","XOW"],
	["Thane of White Ice","WCJSCJDCS","BWF","FOX"],
	["The Ninth Current","SJCWJCSCD","WUK","OXW"],
	["Orven, Ash Admiral","DJCWCSJCS","BOT","BFX"],
]
# Offsets along the attacking side and across the width of the pier.
const FORMS:=[
	[Vector2(0,.8),Vector2(1.7,-2.1),Vector2(1.7,3.8),Vector2(3.9,.8),Vector2(4.5,-3.3),Vector2(4.5,5.),Vector2(6.6,-1.7),Vector2(6.6,2.4),Vector2(7.7,5.6)],
	[Vector2(1.25,.8),Vector2(0,-2.1),Vector2(0,3.65),Vector2(2.7,-3.1),Vector2(2.7,4.75),Vector2(4.45,.8),Vector2(5.65,-2.1),Vector2(5.65,4.1),Vector2(7.4,.8)],
	[Vector2(1.,.8),Vector2(.4,-2.85),Vector2(.4,4.3),Vector2(3.6,-1.15),Vector2(3.6,2.75),Vector2(5.9,-3.3),Vector2(5.9,5.),Vector2(6.35,.8),Vector2(8.35,2.55)],
]

var active:=false
var launching:=false
var group_size:=5
var wave:=1
var cleared:=0
var earned:=0
var elite:=false
var rest:=0.
# The oldest unpaid company owns the wave number. At most one other
# company can be on the pier, even if a player keeps one enemy alive.
var overlap:=false
var warning:=0.
var age:=0.
var _armed:=false
var _settling:=false
var _room:Dictionary={}
var _formation:=0
var _side:=1.
var _edge:=1.

# If the only survivors are AI healers, they can dodge and repair one
# another forever. Their staves stay healing-only. After a full period
# without enemy health loss, the oldest front can call a rising storm.
const STILL_WATER:=15.
const SURGE_BEAT:=5.
var surge:=0
var surge_left:=0.
var _still:=0.
var _last_pool:=0.

func _calm()->void:
	surge=0
	surge_left=0.
	_still=0.
	_last_pool=0.

func pressure(g,dt:float)->void:
	if not active or g.run_finished or g.town or g.hud.page!="" or dt<=0.:return
	if g.hp>0. or not _armed or _settling:
		if _still>0.:_calm()
		return
	var healers:=0
	for a in g.companions:
		if a.hp<=0.:continue
		if a.role!="Mender":
			if _still>0.:_calm()
			return
		healers+=1
	var pool:=0.
	var source:Dictionary={}
	for foe in g.enemies:
		if foe.hp<=0.:continue
		pool+=foe.hp
		if source.is_empty() and foe.tide_wave==wave:source=foe
	if healers==0 or source.is_empty() or pool<_last_pool:
		_calm()
		return
	_last_pool=pool
	_still+=dt
	if _still<STILL_WATER:return
	if surge==0:
		surge=1
		surge_left=SURGE_BEAT
		g.hud.toast("Only healers remain    ·    The tide gathers strength",2.5)
		return
	surge_left=maxf(0.,surge_left-dt)
	if surge_left>0.:return
	# Use the usual damage path, including protection and unspent revives.
	# Always allow another full warning even after a slow frame.
	var impacts:Array[Vector3]=[]
	for a in g.companions:
		if a.hp<=0.:continue
		impacts.append(a.node.position+Vector3.UP)
		g.damage_companion(a,40.*surge)
	g.magic.volley(source.node.position+Vector3.UP*1.6,impacts,Color("#88bcd0"),.029)
	surge+=1
	surge_left=SURGE_BEAT

# Dress at most one incoming model per step during the existing warning.
# Detached figures never run scripts, block the camera, take damage or roll
# combat RNG. Spawn still owns all pivots, targeting, clocks and rewards.
var _ready_models:Array[Node3D]=[]
var _incoming:=""
var _rest_between_models:=0.

func _discard_models()->void:
	for figure in _ready_models:
		if is_instance_valid(figure) and not figure.get_parent():figure.free()
	_ready_models.clear()
	_incoming=""
	_rest_between_models=0.

func _prepare_one(g,step:float)->void:
	var i:=_ready_models.size()
	if i>=_incoming.length() or step<=0.:return
	_rest_between_models-=step
	if _rest_between_models>0.:return
	_ready_models.append(g.world.instance("beast"+_incoming.substr(i,1)))
	_rest_between_models=.045

func stop()->void:
	_calm()
	_discard_models()
	active=false
	launching=false
	overlap=false
	warning=0.
	age=0.
	_armed=false
	rest=0.
	_room={}

func start(g,size:int=5)->void:
	if launching or _settling or size not in [5,20]:return
	if active and not g.run_finished and not g.town:return
	stop()
	group_size=size
	wave=1
	elite=false
	cleared=0
	earned=0
	_side=1.
	_edge=1.
	_formation=0
	active=true
	launching=true
	g.join(SITE)
	launching=false
	if g.town or g.site!=SITE:stop()

func _line(n:int)->Array:
	var round_id:=floori((n-1)/3.)
	if n%3==0:return CAPTAINS[round_id%CAPTAINS.size()]
	return PATROLS[(round_id*2+(n-1)%3)%PATROLS.size()]

func _roster(n:int)->String:
	# A fresh pair of patrols after each captain. Cap concurrent bodies,
	# then scale their durability instead of filling the entire screen.
	var count:=mini(7,3+floori(n/2.))
	if group_size==20:count+=2
	return str(_line(n)[1]).left(count)

func title()->String:return _line(wave)[0]
func incoming()->String:return _line(wave+1)[0]

func _xp(n:int)->int:
	# Each elite permanently raises the value of the next patrols.
	return 20+5*(n-1)+40*floori(n/3.)

func next_xp()->int:
	return _xp(wave+1 if rest>0. else wave)

# Exponential pressure over playable depths. Continue with a rising
# quadratic of matched initial slope beyond 40 steps to avoid infinity.
static func growth(steps:int,rate:float)->float:
	var tail:=maxf(0.,float(steps-40))*log(rate)
	return pow(rate,mini(steps,40))*(1.+tail+.5*tail*tail)

func force_at(n:int)->float:
	return (1.08 if group_size==20 else 1.)*growth(n-1,1.16)

func damage_scale()->float:
	return force_at(wave) if active else 1.

func budget(n:int)->float:
	# A wave owns its total armour. A captain takes a large share, so
	# dropping the elite flag can never reset the next wave to trash HP.
	var raid:=group_size==20
	if n==1:return 605. if raid else 324.
	if n==2:return 2280. if raid else 1380.
	return (13200. if raid else 8280.)*growth(n-3,1.26)

func room(g)->Dictionary:
	if not active:return g.route().rooms.back()
	if _room.is_empty():
		_room=g.route().rooms.back().duplicate(true)
		_room.roster=_roster(wave)
		_room.name=title() if elite else ""
		_room.score=_line(wave)[2] if elite else "K"
		_room.last=_line(wave)[3] if elite else "K"
	return _room

func spawn(i:int,_count:int)->Vector3:
	var point:Vector2=FORMS[_formation][i]
	return Vector3(_side*(_edge+point.x),0.,point.y)

func fit(g,enemy:Dictionary,i:int)->void:
	if not active:return
	var depth:=float(wave-1)
	var chief:=elite and i==0
	var count:=_roster(wave).length()
	var pool:=budget(wave)
	var share:=.91 if elite else 0.
	var rating:=pool*share if chief else pool*(1.-share)/(count-int(elite))
	g.Balance.equip(enemy,roundf(rating))
	# Preserve a full first warning after every arrival. Later packs
	# stagger their attacks without reducing the actual dodge window.
	enemy.wait=1.1 if chief else 1.28+i*maxf(.42,.74-depth*.018)
	enemy.tide_wave=wave
	if chief:
		enemy.tide_score=room(g)
		enemy.ward_strike_at=g.run_clock+3.8

func on_entry(g)->void:
	if not active or not launching or wave!=1 or _armed:return
	_armed=g.site==SITE and not g.town and g.enemies.size()==_roster(1).length()
	if _armed:g.hud.toast("Wave 1    ·    "+title()+"    ·    First elite on wave 3",2.4)

func _survivors(g)->bool:
	if g.hp>0.:return true
	for ally in g.companions:
		if ally.hp>0.:return true
	return false

func _recover(g)->void:
	g.set_revive_held(false)
	if g.hp<=0.:
		g.hp=g.armour*.3
		g.player.get_node("Figure/Animator").play("idle",.15)
		g.invulnerable=maxf(g.invulnerable,1.)
	else:
		g.hp=minf(g.armour,g.hp+g.armour*(.28 if elite else .12))
	g.mana=minf(100.,g.mana+(45. if elite else 22.))
	if elite:g.potions=mini(2,g.potions+1)
	var rescues:=(3 if group_size==20 else 1) if elite else 0
	for ally in g.companions:
		if ally.hp>0.:
			ally.hp=minf(ally.max_hp,ally.hp+ally.max_hp*(.24 if elite else .10))
		elif rescues>0:
			rescues-=1
			ally.fallen_pose=false
			ally.hp=ally.max_hp*.35
			ally.figure.transform=Transform3D.IDENTITY
			g.animate(ally.figure,"idle")
			ally.wait=.45
			ally.cast=0.

func _signal(g,duration:float)->void:
	var next:=wave+1
	var incoming_elite:=next%3==0
	_formation=((next-1)+floori((next-1)/3.))%FORMS.size()
	var x:float=g.player.position.x
	_side=1. if x<=0. else -1.
	_edge=clampf(7.5-absf(x),.8,5.)
	var roster:=_roster(next)
	if _incoming!=roster:
		_discard_models()
		_incoming=roster
	var count:=roster.length()
	for i in count:
		var leader:=incoming_elite and i==0
		g.magic.ring(spawn(i,count),1.25 if leader else .72,Color("#efc777") if leader else Color("#81dbd5"),duration)

func _deploy(g,early:bool)->void:
	var old_room:=_room
	overlap=early
	wave+=1
	elite=wave%3==0
	_room={}
	var pack:=room(g)
	var models:=PackedStringArray()
	for kind in pack.roster:models.append("beast"+kind)
	if pack.roster!=_incoming:_discard_models()
	var arrivals:Array[Vector3]=[]
	g.spawn_pack(pack,models,arrivals,_ready_models)
	_discard_models()
	var label:=("Elite" if elite else "Wave")+" %d    ·    "%wave+title()
	if early:
		wave-=1
		elite=wave%3==0
		_room=old_room
		label+="    ·    Two fronts"
	else:
		_armed=g.enemies.size()==models.size()
		label+="    ·    Damage ×%.2f"%damage_scale()
	age=0.
	g.hud.toast(label,1.65)

func _retire(g,count:int)->void:
	# Leave projectiles, marks, telegraphs and selected targets belonging
	# to the new wave in place. Do not recreate or refill any newcomers.
	for i in count:
		var foe:Dictionary=g.enemies.pop_front()
		if foe.has("pressure"):foe.pressure.release()
		if is_instance_valid(foe.shatter_sigil):g.release_shatter_sigil(foe)
		if is_instance_valid(foe.node):foe.node.queue_free()
	g.pick_shapes.clear()
	for ally in g.companions:
		var id:int=ally.get("mark_id",-1)
		ally.mark_id=id-count if id>=count else -1
	g.powers.next_wave()
	g.target_plate.refresh()

func on_clear(g)->void:
	if not active or not _armed or _settling or cleared>=wave or g.town or g.run_finished or g.site!=SITE:return
	if not _survivors(g):return
	var count:=_roster(wave).length()
	if g.enemies.size()!=count+(_roster(wave+1).length() if overlap else 0):return
	for i in count:
		if g.enemies[i].hp>0. or g.enemies[i].tide_wave!=wave:return
	_armed=false
	_settling=true
	_calm()
	cleared=wave
	var key:="endless_best20" if group_size==20 else "endless_best"
	g.profile[key]=maxi(g.profile.get(key,0),cleared)
	g.season.award(_xp(wave))
	earned+=g.season.last_gain
	var reward:String=g.season.notice
	_recover(g)
	if overlap:
		_retire(g,count)
		overlap=false
		wave+=1
		_room={}
		elite=wave%3==0
		_armed=true
		g.hud.toast(reward+"    ·    "+title(),1.5)
	else:
		g.clear_pack()
		# A fast wipe can beat the warning. Keep its markers and shorten
		# the gap without spawning twice, or animate a fresh short warning.
		rest=warning if warning>0. else .82
		_signal(g,rest)
		g.hud.toast(reward+"    ·    "+incoming(),1.3)
		age=0.
	warning=0.
	_settling=false

func advance(g,dt:float)->bool:
	if not active:return false
	if g.town or g.site!=SITE:
		stop()
		return false
	if _settling or g.run_finished or g.hud.page!="":return true
	if not _survivors(g):return false
	var step:=maxf(0.,dt)
	if rest>0.:
		if g.hp>0. and not g.revive_ally.is_empty():g.advance_revive(step)
		rest=maxf(0.,rest-step)
		if rest<=0.:_deploy(g,false)
		else:_prepare_one(g,step)
		return true
	if not _armed:return false
	age+=step
	if overlap:return false
	if warning>0.:
		warning=maxf(0.,warning-step)
		if warning<=0.:_deploy(g,true)
		else:_prepare_one(g,step)
		return false
	var health:=0.
	var pool:=0.
	for e in g.enemies:
		health+=e.hp
		pool+=e.max_hp
	if health>0. and (health<=pool*.70 or age>=(11. if elite else 5.)):
		warning=1.35 if (wave+1)%3==0 else .92
		_signal(g,warning)
	return false

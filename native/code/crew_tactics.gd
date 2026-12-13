extends RefCounted

# Decisions belong to each combatant. Their mark expires on its own
# clock, and a fresh pack never inherits a reference to a dead enemy.
const Spells=preload("res://code/crew_spells.gd")
const STAFFS:={"Warden":2,"Mender":8,"Evoker":2,"Invoker":14,"Seer":3}
# Each party member gets a school build, separate from the player's
# keys and resources. Raid wings rotate specialities to cover one another.
static func specialize(g,a:Dictionary)->void:
	var aspect:int
	match a.role:
		"Warden":aspect=1
		"Mender":aspect=0
		"Evoker":aspect=3 if a.slot<4 or a.slot%2==0 else 2
		"Invoker":aspect=4 if a.slot<4 or a.slot%2==0 else 5
		_:aspect=2 if a.slot%2 else 5
	a.aspect=aspect
	a.school=g.Schools.ASPECT_SCHOOLS[aspect] if aspect else g.Schools.HEALER
	a.healing_path=2 if a.slot==1 and not aspect else 5 if not aspect else 0
	a.calling=g.Schools.ASPECTS[aspect] if aspect else ("Holy" if a.healing_path==2 else "Water Healer")
	if not a.has("healing"):a.healing=0.

func mend(g,a:Dictionary,id:int,amount:float,shine:=true)->float:
	var actual:float=g.schools.restore(id,amount,shine,false)
	a.healing+=actual
	return actual

var helper:=-1
var patient:=-2
var remaining:=0.
var spent:=false
var next_check:=0.
var next_sound:=0.
var next_flare:=0.
var observed:=-1

# The slot survives role changes. The value is the end of its grace period
# on the paused encounter clock, and the key stays spent until the next join.
const RETURN_GRACE:=1.25
var revived:={}
var _next_return_notice:=0.

func begin_attempt()->void:
	revived.clear()
	_next_return_notice=0.

func self_revive(g,slot:int)->bool:
	if g.town or g.run_finished or g.arena.state!="" or not (g.voyage.active or g.endless.active):return false
	if revived.has(slot) or slot< -1 or slot>=g.companions.size():return false
	if (g.hp if slot==-1 else g.companions[slot].hp)>0.:return false
	revived[slot]=g.run_clock+RETURN_GRACE
	if slot==-1:
		recover(g,g.REVIVE_HEALTH)
		g.hud.life_notice("You revived at 45% health    ·    Protected for 1.25 s",RETURN_GRACE)
		_next_return_notice=g.run_clock+2.4
	else:
		var ally:Dictionary=g.companions[slot]
		if helper==slot:_release()
		g.mending.fallen(g,slot)
		ally.hp=ally.max_hp*g.REVIVE_HEALTH
		ally.cast=0.
		ally.wait=maxf(.45,ally.wait)
		g.animate(ally.figure,"idle")
		g.magic.ring(ally.node.position,.59,Color("9cebd9"),.65)
		# A raid-wide hit gives every member a cue without drowning the
		# player's message in a burst of sounds and names.
		if g.run_clock>=_next_return_notice:
			g.hud.toast("%s revived at 45%% health"%ally.tag,1.6)
			g.sound("companion_returns",true)
			_next_return_notice=g.run_clock+1.6
	return true

func reset(g)->void:
	helper=-1
	patient=-2
	remaining=0.
	spent=false
	next_check=0.
	next_sound=0.
	next_flare=0.
	observed=-1
	for a in g.companions:
		a.mark_id=-1
		a.evaluate=0.
		a.volley=a.slot%3

static func select(g,a:Dictionary)->Dictionary:
	var slot:int=a.get("mark_id",-1)
	var old:Dictionary=g.enemies[slot] if slot>=0 and slot<g.enemies.size() else {}
	var here:Vector3=a.node.position
	if g.run_clock<a.get("evaluate",0.) and old.get("hp",0.)>0. and here.distance_squared_to(old.node.position)<196.:return old
	var best:=-INF
	var choice:=-1
	for i in g.enemies.size():
		var e:Dictionary=g.enemies[i]
		if e.hp<=0.:continue
		var distance:=here.distance_to(e.node.position)
		var value:float= -distance*.24 + (1.-e.hp/e.max_hp)*1.95
		if i==slot:value+=.64
		if distance>=14.:value-=5.
		if a.slot==0:
			if e.boss:value+=6.
			if e.get("last_aim",-1) in g.Schools.MENDERS:value+=1.1
		else:
			if e.boss:value-=1.4
			if e.get("reinforcement",false):value+=3.8
			if e.cast>0.:value+=.66
			if a.role=="Evoker" and e.kind=="S":value+=1.05
			if a.role=="Invoker" and e.kind=="J":value+=1.15
			if a.role=="Seer":value+=1.5*(1.-e.hp/e.max_hp)
			if a.role=="Mender" and e.get("last_aim",-1)==a.slot:value+=1.5
		if value>best:
			best=value
			choice=i
	a.mark_id=choice
	a.evaluate=g.run_clock+.39+(a.slot%7)*.043
	return g.enemies[choice] if choice>=0 else {}

func _hit(g,a:Dictionary,foe:Dictionary,power:float)->void:
	if foe.hp<=0.:return
	var before:float=foe.hp
	g.hit(foe,power,false)
	g.meter.record(1+a.slot,foe,before-foe.hp)

func fire(g,a:Dictionary,foe:Dictionary,style:int)->void:
	a.volley=a.get("volley",0)+1
	var strong:bool=a.volley%3==0
	var power:float=[17.,12.,24.,28.][style]*(.165 if g.companions.size()>=19 else 1.)
	# Apply the specialist bonus once. The existing per-party
	# coefficient still controls total raid pressure.
	if a.aspect>0:
		power*=1.23 if strong else 1.12
	else:power*=1.1
	if not strong:
		if a.slot<4 or a.slot%5==int(g.run_clock)%5:
			g.magic.arc(a.node.position+Vector3.UP,foe.node.position+Vector3.UP,Color("#a3b8c9"),.013)
		_hit(g,a,foe,power*1.65)
		return
	if a.aspect>0 and g.run_clock>=next_flare:
		g.schools.aspect_effect(a.aspect,3,a.node.position,foe.node.position)
		next_flare=g.run_clock+.43
	else:Spells.cast(g,a,foe)
	match a.aspect:
		1:
			if not foe.boss:foe.frozen=maxf(foe.frozen,.62)
		2:
			var whom:int=g.schools.patient()
			if whom>=-1:mend(g,a,whom,10.)
		3:
			if foe.cast>0.:power*=1.23
		4:
			if foe.hp<foe.max_hp*.35:power*=1.38
			if a.hp<a.max_hp:mend(g,a,a.slot,8.,false)
		5:
			_hit(g,a,foe,power*.85)
	if g.run_clock>=next_sound and a.node.position.distance_squared_to(g.world.camera.global_position)<1050.:
		next_sound=g.run_clock+.38
		g.spell_sound(STAFFS[a.role],4 if a.role in ["Evoker","Seer"] else 3,true)
	# Resolve arcs before the primary hit can dismiss the whole escort.
	match a.role:
		"Evoker":
			for linked in Spells.links(g,foe):_hit(g,a,linked,power*1.55)
		"Invoker":
			for other in g.enemies:
				if not is_same(foe,other) and other.node.position.distance_squared_to(foe.node.position)<=3.4*3.4:
					_hit(g,a,other,power*1.42)
		"Mender":
			var id:int=g.schools.patient()
			if id!=-2:mend(g,a,id,18.)
	_hit(g,a,foe,power*(3.65 if a.role=="Seer" else 3.2))

# Observer choices are camera-only. A squad order, a heal and a watched
# portrait must never share a target, even on the tick a wizard gets up.
func watching(g)->bool:
	return g.hp<=0. and not g.town and not g.run_finished and not g.ending_session and g.arena.state=="" and g.hud.page==""

func follow_ally(g,slot:int)->bool:
	if not watching(g) or slot<0 or slot>=g.companions.size():return false
	var ally:Dictionary=g.companions[slot]
	if ally.hp<=0. or not is_instance_valid(ally.node):return false
	observed=slot
	return true

func cycle_watch(g,direction:int)->void:
	if not watching(g):return
	watch(g)
	var count:int=g.companions.size()
	for step in range(1,count+1):
		if follow_ally(g,posmod(observed+step*direction,count)):return

func watch(g)->void:
	if observed>=0 and observed<g.companions.size() and g.companions[observed].hp>0. and is_instance_valid(g.companions[observed].node):return
	observed=-1
	var nearest:Dictionary=g.nearest(g.player.position,g.companions)
	if not nearest.is_empty():observed=nearest.slot

func recover(g,portion:float)->void:
	if g.hp>0.:return
	g.hp=g.armour*portion
	g.invulnerable=RETURN_GRACE
	g.cast_time=0.
	g.walk_target=null
	g.primary_keys.clear()
	g.held_basic=false
	g.player.get_node("Figure/Animator").play("idle",.16)
	# mend_land consumes the active beam. Do not cut short a Mender
	# who is still channelling a heal on someone else.
	if is_instance_valid(g.magic.mend_thread):g.magic.ring(g.player.position,.72,Color("9cebd9"),.65)
	else:g.magic.mend_land(g.player)
	g.sound("companion_returns",true)
	observed=-1

func down(g)->bool:
	return patient!=-2 and (g.hp<=0. if patient==-1 else g.companions[patient].hp<=0.)

func _release()->void:
	helper=-1
	patient=-2
	remaining=0.

func plan_rescue(g)->void:
	# A single field rescue per encounter. A manual rescue always has
	# priority. The team must be able to lose; Endless has its own rules.
	if spent or not g.voyage.active:return
	if helper>=0:
		if not down(g) or g.companions[helper].hp<=0. or g.revive_ally.get("slot",-2)==patient or g.rally.mode=="held":
			_release()
		else:return
	if g.run_clock<next_check or g.rally.mode=="held":return
	next_check=g.run_clock+.38
	var best:=INF
	for id in range(-1,g.companions.size()):
		if id==g.revive_ally.get("slot",-2) or (g.hp>0. if id<0 else g.companions[id].hp>0.):continue
		var at:Vector3=g.mending.recipient(g,id).position
		for a in g.companions:
			if a.hp<a.max_hp*.28 or a.cast>0. or a.node.position.distance_squared_to(at)>100.:continue
			if g.nacre_spells.protected_ally(a):continue
			var cost:float=a.node.position.distance_to(at)+(4. if a.slot==0 else .0)
			if id==-1 or id in g.Schools.MENDERS:cost-=3.
			if cost<best:
				best=cost
				helper=a.slot
				patient=id
				remaining=g.REVIVE_TIME

func rescue(g,a:Dictionary,dt:float,evading:bool)->bool:
	if helper!=a.slot:return false
	if evading or not down(g):
		_release()
		return false
	var body:Node3D=g.mending.recipient(g,patient)
	var here:Vector3=a.node.position
	if here.distance_squared_to(body.position)>g.REVIVE_RANGE*g.REVIVE_RANGE:
		g.move_actor(a,body.position,3.8,dt)
		return true
	if remaining>=g.REVIVE_TIME:
		g.face(a.node,body.position-here)
		g.animate(a.figure,"cast")
		g.magic.arc(here+Vector3.UP,body.position+Vector3.UP*.34,Color("79f6dc"),.035)
	remaining-=dt
	if remaining>0.:return true
	if patient==-1:recover(g,g.REVIVE_HEALTH)
	else:
		var ally:Dictionary=g.companions[patient]
		ally.hp=ally.max_hp*g.REVIVE_HEALTH
		ally.fallen_pose=false
		ally.figure.transform=Transform3D.IDENTITY
		g.animate(ally.figure,"idle")
		ally.wait=.45
		g.magic.mend_land(ally.node)
		g.sound("companion_returns",true)
	g.hud.toast("%s revived %s"%[a.tag,"you" if patient<0 else g.companions[patient].tag],2.)
	a.wait=maxf(.6,a.wait)
	spent=true
	_release()
	return true

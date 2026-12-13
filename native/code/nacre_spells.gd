extends RefCounted

# These are the rider's keys. Other Frost wizards retain their own spellbook.
# Time belongs to the active fight, so pausing also stops every pulse and flight.
const BOOK:=[
	{"title":"Rimewake","text":"Breathe ice in a narrow fan, grazing two more foes. Restore 5 mana.","cost":0,"cd":.34},
	{"title":"Cloud Mantle","text":"Fly 22% faster for 4 s. Chill one foe and strike it each second.","cost":18,"cd":9.},
	{"title":"Splinter Comet","text":"Fire a crystal that bursts into shards at up to four nearby foes.","cost":26,"cd":5.},
	{"title":"Winter Reliquary","text":"Encase the weakest ally in ice for 2 s. Block damage and heal in four pulses.","cost":22,"cd":12.},
	{"title":"The Pale Accord","text":"Bind a foe and compel up to three nearby followers to strike it three times.","cost":0,"cd":25.}
]
# Shared with the expedition grimoire. Duels keep their own values.
const BREATH:=29.
const GRAZE:=9.
const WIND_HIT:=28.
const WIND_PULSE:=15.
const COMET:=117.
const SHARD:=57.
const MEND:=15.
const ACCORD:=139.
const COMPEL:=15.
const U:=Vector3.UP
const ICE:=Color("#80d1d1")
const PEARL:=Color("#bee9d6")
const HAUNT:=Color("#b09bd9")
const Frost=preload("res://code/school_effects.gd")
var flying:=false
var _wind:Dictionary={}
var _comet:Dictionary={}
var _ward:Dictionary={}
var _accord:Dictionary={}

func reset()->void:
	flying=false
	for effect in [_ward,_comet,_accord]:
		if is_instance_valid(effect.get("visual")):effect.visual.hide()
	_wind={}
	_comet={}
	_ward={}
	_accord={}

# Match the original combat record, never another wizard at the same slot.
# PvE uses an empty dictionary for the player, as in the two damage gates.
func readout()->Dictionary:
	if not _ward.is_empty():
		var ally:String="You" if _ward.self_pve else _ward.actor.get("tag","Ally")
		return {"label":"Sheltered  ·  "+ally,"left":2.-_ward.age,"span":2.}
	if not _accord.is_empty():return {"label":"The Pale Accord","left":1.85-_accord.age,"span":1.85}
	if not _wind.is_empty():return {"label":"Cloud Mantle  ·  +22%","left":4.-_wind.age,"span":4.}
	if not _comet.is_empty():return {"label":"Splinter Comet","left":_comet.duration-_comet.age,"span":_comet.duration}
	return {}

func protected_ally(subject:Dictionary)->bool:
	if _ward.is_empty() or not is_instance_valid(_ward.node):return false
	if subject.is_empty():return _ward.self_pve
	return not _ward.self_pve and is_same(subject,_ward.actor)

func _equipped(g)->bool:
	return g.profile.get("nacrewing",false) and g.profile.school==1 and g.profile.get("aspect",0)==0

func _muzzle(g)->Vector3:
	if is_instance_valid(g.nacre_body) and g.nacre_body.active():
		return g.nacre_body.muzzle()
	return g.player.global_position+U*(1.46+g.leap.height)

func _alive(g,a,unit:Dictionary)->bool:
	if unit.is_empty() or unit.hp<=0. or not is_instance_valid(unit.node):return false
	for current in (a.units if a else g.enemies):
		if is_same(current,unit):return true
	return false

func _reach(a)->float:
	return a.RANGE+(1.8 if flying else 0.)

func _clear(a,first:Vector3,last:Vector3)->bool:
	return not a or not a._blocked(first,last)

func _deal(g,a,target:Dictionary,field:float,duel:float)->void:
	if a:a._hurt(a.units[0],target,duel)
	else:g.hit(target,field)

func pve(g,slot:int)->bool:
	if slot<1 or slot>5 or not _equipped(g) or g.town or g.arena.state!="" or g.run_finished or g.end_clock>0.:return false
	if g.hp<=0. or g.hud.page!="" or g.arena.choosing or g.dodge_time>0. or g.cooldowns[slot]>0.:return false
	var spell:Dictionary=BOOK[slot-1]
	if g.mana<spell.cost or (slot==5 and g.charge<100.):return false
	var target:Dictionary=g.spell_target(slot,g.selected_enemy)
	if slot!=4 and not _alive(g,null,target):return false
	var patient:=-1
	if slot==4:patient=maxi(-1,g.schools.patient(-2))
	g.cancel_revive()
	g.cast_time=.43
	g.cooldowns[slot]=2. if slot==5 else spell.cd
	g.mana=clampf(g.mana-spell.cost+(5. if slot==1 else 0.),0.,100.)
	if slot==5:g.charge=0.
	_cast(g,null,slot,target,patient)
	if slot==5:g.charge=minf(25.,g.charge)
	g.powers.cast(g,slot,target)
	g.orders.cast(g,slot,target)
	return true

func pvp(a,slot:int,j:int)->bool:
	if slot<1 or slot>5 or a.state!="battle" or a.choosing or a.units.is_empty() or not _equipped(a.game):return false
	var hero:Dictionary=a.units[0]
	if hero.hp<=0. or hero.stun>0. or hero.cd[slot]>0. or (slot==1 and hero.cast>.21):return false
	var target:Dictionary={}
	var patient:=0
	if slot==4:
		patient=a._lowest(0)
		if a._enemy(0,a.target):target=a.units[a.target]
	else:
		if not a._enemy(0,j):j=a._best_enemy(0)
		if j<0:return false
		target=a.units[j]
		var from:Vector3=hero.node.position
		var to:Vector3=target.node.position
		if from.distance_to(to)>_reach(a) or a._blocked(from,to):
			if slot!=1 or not a.auto:a._say("Move closer" if from.distance_to(to)>_reach(a) else "Stone blocks the cast")
			return false
		if target.immune>0.:return false
		a.target=j
	# Arena abilities use cooldowns, never the expedition mana pool.
	hero.cd[slot]=BOOK[slot-1].cd
	hero.cast=.35
	_cast(a.game,a,slot,target,patient)
	a.game.orders.cast(a.game,slot,target,true)
	return true

func _cast(g,a,slot:int,target:Dictionary,patient:int)->void:
	var recipient:Node3D
	if slot==4:recipient=a.units[patient].node if a else g.mending.recipient(g,patient)
	else:recipient=target.node
	var point:=recipient.global_position
	g.face(g.player,point-g.player.global_position)
	g.animate(g.player.get_node("Figure"),"cast")
	g.nacre_body.cast(slot)
	var jaw:=_muzzle(g)
	g.spell_voice(1,slot,0,g.profile.healing_path)
	# The comet owns its terminal effect. The other casts originate at the
	# animal's mouth, even while the rider is above the navigation plane.
	g.magic.Litany.cast(g.magic,1,slot,0,0,jaw,point,g.player.global_basis.z,1 if slot==3 else 0)
	match slot:
		1:
			_breath(g,a,target,jaw,point)
		2:
			flying=true
			_wind={"foe":target,"age":0.,"next":1.}
			if a:
				target.rooted=maxf(target.rooted,.6)
			else:
				if target.velis:g.interrupt_pearl_gaze(target)
				if g.profile.focus==3:g.cooldowns[6]=0.
				target.frozen=maxf(target.frozen,.45 if target.boss else .95)
			g.magic.frost(point)
			_deal(g,a,target,WIND_HIT,10.)
		3:
			var duration:=clampf(jaw.distance_to(point)/24.,.12,.60)
			var bolt:Node3D=g.magic.group(duration+.06)
			bolt.name="SplinterComet"
			bolt.global_position=jaw
			var tip:Node3D=g.magic.shard(bolt,-U*.38,.95,.15,PEARL,0.)
			tip.scale.z=.72
			for side in [-1.,1.]:
				g.magic.shard(bolt,Vector3(side*.1,-.46,0),.55,.09,ICE,side*.26)
			_comet={"foe":target,"visual":bolt,"origin":g.player.global_position,"start":jaw,"age":0.,"duration":duration}
			_move_comet(g,a,0.)
		4:
			_shelter(g,a,patient,recipient,jaw)
		5:
			_bind(g,a,target,point)

func _breath(g,a,target:Dictionary,jaw:Vector3,point:Vector3)->void:
	var start:Vector3=g.player.global_position
	var forward:Vector3=start.direction_to(point)
	var distance:=start.distance_to(point)
	var limit:=minf(distance+.75,_reach(a)) if a else distance+.75
	var bonus:float=0. if a else g.watchfire.take_charge()
	Frost.cast(g,1,1,jaw-U*1.41,point,true,false)
	_deal(g,a,target,BREATH+bonus,13.)
	if distance<.1:return
	var grazed:=0
	for other in (a.units if a else g.enemies):
		if other.hp<=0. or is_same(other,target) or (a and other.team==0):continue
		var at:Vector3=other.node.global_position
		if start.distance_to(at)>limit or start.direction_to(at).dot(forward)<.951 or not _clear(a,start,at):continue
		g.magic.contacts.strike(g.magic,at+U*.67,forward,g.magic.Contact.FROST,.52)
		_deal(g,a,other,GRAZE,4.)
		grazed+=1
		if grazed==2:break

func _shelter(g,a,index:int,recipient:Node3D,jaw:Vector3)->void:
	var actor:Dictionary=a.units[index] if a else g.companions[index] if index>=0 else {}
	var shell:Node3D=g.magic.group(2.)
	shell.name="WinterReliquary"
	shell.global_position=recipient.global_position
	for i in 7:
		var theta:=TAU*i/7.
		var radial:=Vector3(sin(theta),0.,cos(theta))
		var splinter:Node3D=g.magic.shard(shell,radial*.59,1.4+.46*cos(theta*2.),.138,ICE if i%2 else PEARL,.23)
		splinter.rotation.y=theta-PI*.5
	_ward={"actor":actor,"node":recipient,"self_pve":not a and index==-1,"index":index,"visual":shell,"age":0.,"next":.5}
	# Other party members hold still briefly. The player keeps control
	# when self-casting so a defensive key cannot strand them in a hazard.
	if a and index>0:
		actor.stun=maxf(actor.stun,2.)
	elif not a and index>=0:
		actor.cast=maxf(actor.cast,2.)
		actor.wait=maxf(actor.wait,2.)
	Frost.cast(g,1,4,jaw-U*1.41,recipient.global_position,true,false)
	_mend(g,a)

func _mend(g,a)->void:
	if a:a._heal(a.units[0],_ward.actor,13.)
	else:g.schools.restore(_ward.index,MEND,false)

func _bind(g,a,target:Dictionary,point:Vector3)->void:
	if a:target.rooted=maxf(target.rooted,1.85)
	else:target.frozen=maxf(target.frozen,.65 if target.boss else 1.85)
	var collar:Node3D=g.magic.ring(point+U*.86,.64,HAUNT,1.85)
	var followers:=[]
	for other in (a.units if a else g.enemies):
		if is_same(other,target) or other.hp<=0. or other.get("boss",false):continue
		if a and (other.team!=target.team or other.immune>0.):continue
		var at:Vector3=other.node.global_position
		if at.distance_to(point)>5.9 or not _clear(a,at,point):continue
		followers.append(other)
		if followers.size()==3:break
	_accord={"foe":target,"followers":followers,"age":0.,"next":.24,"visual":collar}
	_deal(g,a,target,ACCORD,48.)

func _compel(g,a)->void:
	var victim:Dictionary=_accord.foe
	var at:Vector3=victim.node.global_position
	for follower in _accord.followers:
		if victim.hp<=0.:break
		if not _alive(g,a,follower) or (a and follower.immune>0.):continue
		var source:Vector3=follower.node.global_position
		if source.distance_to(at)>6.5 or not _clear(a,source,at):continue
		# Temporarily replace an attack instead of mutating team membership,
		# AI targeting, encounter ownership or the party's kill credit.
		if a:follower.stun=maxf(follower.stun,.5)
		else:follower.frozen=maxf(follower.frozen,.5)
		g.face(follower.node,at-source)
		g.animate(follower.figure,"cast")
		g.magic.arc(source+U,at+U*.85,HAUNT,.026)
		_deal(g,a,victim,COMPEL,5.)

func _move_comet(g,a,dt:float)->void:
	_comet.age+=dt
	var target:Dictionary=_comet.foe
	if not _alive(g,a,target) or not _clear(a,_comet.origin,target.node.global_position):
		if is_instance_valid(_comet.visual):_comet.visual.hide()
		_comet={}
		return
	var at:Vector3=target.node.global_position
	var t:=clampf(_comet.age/_comet.duration,0.,1.)
	var finish:=at+U*.89
	var start:Vector3=_comet.start
	var dart=_comet.visual
	if is_instance_valid(dart):
		dart.global_position=start.lerp(finish,t)+U*(2.64*t*(1.-t))
		var tangent:=finish-start+U*(2.64*(1.-2.*t))
		if tangent.length_squared()>.0001:dart.quaternion=Quaternion(U,tangent.normalized())
	if t<1.:return
	if is_instance_valid(dart):dart.hide()
	_comet={}
	g.magic.frost(at)
	_deal(g,a,target,COMET,46.)
	var count:=0
	for other in (a.units if a else g.enemies):
		if is_same(target,other) or other.hp<=0. or (a and other.team==0):continue
		var point:Vector3=other.node.global_position
		if point.distance_to(at)>4.65 or not _clear(a,at,point):continue
		g.magic.arc(finish,point+U*.85,ICE,.027)
		_deal(g,a,other,SHARD,21.)
		count+=1
		if count==4:break

func tick_pve(g,dt:float)->void:
	if g.town or g.run_finished or g.hp<=0. or not _equipped(g):
		reset()
		return
	if g.hud.page=="" and g.arena.state=="" and not g.arena.choosing:_advance(g,null,dt)

func tick_pvp(a,dt:float)->void:
	if a.state=="paused" or a.choosing:return
	if a.state!="battle" or a.units.is_empty() or a.units[0].hp<=0. or not _equipped(a.game):
		reset()
		return
	_advance(a.game,a,dt)

func _advance(g,a,dt:float)->void:
	if dt<=0. or not is_finite(dt):return
	if not _comet.is_empty():_move_comet(g,a,dt)
	if not _wind.is_empty():
		_wind.age+=dt
		while _wind.next<=4. and _wind.next<=_wind.age+.00001:
			_wind.next+=1.
			var foe:Dictionary=_wind.foe
			if not _alive(g,a,foe):continue
			var point:Vector3=foe.node.global_position
			if a and (foe.immune>0. or not _clear(a,g.player.global_position,point)):continue
			g.magic.contacts.strike(g.magic,point+U*.68,Vector3.DOWN,g.magic.Contact.FROST,.79)
			if a:foe.rooted=maxf(foe.rooted,.16)
			elif not foe.boss:foe.frozen=maxf(foe.frozen,.16)
			_deal(g,a,foe,WIND_PULSE,5.)
		if _wind.age>=4.-.00001:
			_wind={}
			flying=false
	if not _ward.is_empty():
		_ward.age+=dt
		if not is_instance_valid(_ward.node) or (not _ward.self_pve and _ward.actor.hp<=0.):
			if is_instance_valid(_ward.visual):_ward.visual.hide()
			_ward={}
		else:
			if is_instance_valid(_ward.visual):_ward.visual.global_position=_ward.node.global_position
			while _ward.next<2. and _ward.next<=_ward.age+.00001:
				_ward.next+=.5
				_mend(g,a)
			if _ward.age>=2.-.00001:_ward={}
	if not _accord.is_empty():
		_accord.age+=dt
		if _alive(g,a,_accord.foe):
			if is_instance_valid(_accord.visual):_accord.visual.global_position=_accord.foe.node.global_position+U*.86
			while _accord.next<1.85 and _accord.next<=_accord.age+.00001:
				_accord.next+=.55
				_compel(g,a)
		if _accord.age>=1.85 or _accord.foe.hp<=0.:
			if is_instance_valid(_accord.visual):_accord.visual.hide()
			_accord={}

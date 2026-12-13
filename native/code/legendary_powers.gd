extends RefCounted

# A successful player spell can trigger gear. Bonus strikes use hit/restore
# directly, never cast(), so they cannot trigger another chain of bonuses.
var _fourth:=0
var _distance:=0.
var _counter:=false
var _counter_at:=-INF
var _edge:=false
var _wards:={}
var _mantle_until:=-INF
var _crown_until:=-INF
var _echoes:Array[Dictionary]=[]
var _time:=0.
var _school:=-1

func reset()->void:
	_fourth=0
	_distance=0.
	_counter=false
	_counter_at=-INF
	_edge=false
	_wards.clear()
	_mantle_until=-INF
	_crown_until=-INF
	_echoes.clear()
	_school=-1

func _identity(g)->int:
	return g.profile.school+(g.profile.healing_path if g.profile.school==6 else 0)

func barrier(slot:int)->float:
	var ward:Vector2=_wards.get(slot,Vector2.ZERO)
	return ward.x if ward.y>_time else 0.

# Query only slots that have received a ward. Use the same remaining
# capacity as absorb(), even when the most recent hit was fractional.
func active_barriers(g)->Dictionary:
	var amounts:={}
	for slot:int in _wards:
		var amount:=ceili(barrier(slot))
		if amount>0 and g.mending.health_fraction(g,slot)>0.:amounts[slot]=amount
	return amounts

func _protect(g,slot:int,amount:float,duration:float)->void:
	if slot< -1 or g.mending.health_fraction(g,slot)<=0.:return
	_wards[slot]=Vector2(maxf(amount,barrier(slot)),g.clock+duration)
	g.magic.ring(g.mending.recipient(g,slot).position,.84,Color("#fed596"),.6)

func absorb(g,slot:int,points:float)->float:
	_time=g.clock
	# The stronger group ward wins. A late mantle can outlast the crown.
	if _time<_crown_until:points*=.75
	elif _time<_mantle_until:points*=.85
	var shield:=barrier(slot)
	if shield>0.:
		var old:Vector2=_wards[slot]
		_wards[slot]=Vector2(maxf(0.,shield-points),old.y)
		points=maxf(0.,points-shield)
	if slot== -1 and points>0. and g.season.wearing(7) and g.season.variant(7)>=0 and _time>=_counter_at:
		_counter=true
		_counter_at=_time+6.
	return points

func advance(g,travel:float)->void:
	_time=g.clock
	if _school!=_identity(g):
		_echoes.clear()
		_school=_identity(g)
		_fourth=0
		_edge=false
	_distance=minf(4.,_distance+travel)
	for i in range(_echoes.size()-1,-1,-1):
		var echo:=_echoes[i]
		if echo.due>_time:continue
		_echoes.remove_at(i)
		if g.hp>0. and not g.enemies.is_empty():_sign(g,_victim(g,echo.enemy),echo.scale)

func next_wave()->void:
	_echoes.clear()
	_edge=false

func cast(g,slot:int,en:Dictionary)->void:
	if g.town or g.arena.state!="" or g.hp<=0. or g.run_finished or g.end_clock>0. or slot<1 or slot>6:return
	var s=g.season
	if s.equipped==0:return
	_time=g.clock
	if _school!=_identity(g):advance(g,0.)
	var trigger:=[]
	if slot==1:
		_fourth=(_fourth+1)%4
		if _fourth==0:trigger.append(0)
		if _edge:trigger.append(8)
		_edge=false
	elif slot==6:trigger.append(1)
	else:
		_edge=true
		trigger.append([0,0,3,2,4,5][slot])
	if slot!=6 and _distance>=4.:
		_distance=0.
		trigger.append(6)
	if slot!=6 and _counter:
		_counter=false
		trigger.append(7)
	if slot==4 and s.wearing(7) and s.variant(7)<0:_protect(g,-1,100.,4.)
	for id in trigger:
		if not s.wearing(id):continue
		var choice:int=s.variant(id)
		if choice<0:
			if id==2:_mana(g,6.)
			if id==3:_reduce(g,6,.6)
			continue
		_activate(g,id,choice,_victim(g,en),slot==1 and g.profile.school==6)

func _victim(g,enemy:Dictionary)->Dictionary:
	if not enemy.is_empty() and enemy.hp>0. and is_instance_valid(enemy.node):return enemy
	return g.nearest(g.player.position,g.enemies)

func _foes(g,point:Vector3,count:int,reach:float=INF,omit:Dictionary={})->Array:
	var result:=[]
	var skip:=[]
	if not omit.is_empty():skip.append(omit.node)
	for i in mini(count,g.enemies.size()):
		var foe:Dictionary=g.nearest(point,g.enemies,reach,skip)
		if foe.is_empty():break
		skip.append(foe.node)
		result.append(foe)
	return result

func _zap(g,en:Dictionary,power:float,color:Color=Color("#9be7ff"))->float:
	if en.is_empty() or en.hp<=0.:return 0.
	var old:float=en.hp
	g.magic.arc(g.player.position+Vector3.UP*1.22,en.node.position+Vector3.UP*.74,color,.027)
	g.hit(en,power)
	return old-en.hp

func _sign(g,en:Dictionary,weight:float)->void:
	var school:int=g.profile.school
	var color:Color=g.Schools.COLORS[school]
	if school==6:
		# Use the actual path's triage, buds, echoes and regeneration rules.
		if g.profile.healing_path==0:g.schools.restore(g.schools.patient(),12.*weight)
		else:g.schools.paths.cast(g,1,g.schools.patient(),false,weight)
		g.magic.ring(g.player.position,.72,Color("#c4ffde"),.34)
		return
	if en.is_empty():return
	var where:Vector3=en.node.position
	g.magic.ring(where,.78,color,.36)
	match school:
		0,1,5:
			en.resonance=school
			en.resonance_end=g.clock+g.Schools.RESONANCE_TIME
			if school==0:en.frozen=maxf(en.frozen,.16 if en.boss else .65)
			if school==1:en.frozen=maxf(en.frozen,.26 if en.boss else 1.)
			if school==5:
				for other in _foes(g,where,2,3.8,en):
					other.resonance=school
					other.resonance_end=en.resonance_end
					_zap(g,other,4.*weight,color)
		2:
			for other in _foes(g,where,1,8.,en):_zap(g,other,8.*weight,color)
		3:g.mark_for_shatter(en)
		4:g.schools.restore(-1,6.*weight)
	_zap(g,en,10.*weight,color)

func _mana(g,amount:float)->void:g.mana=minf(100.,g.mana+amount)
func _charge(g,amount:float)->void:g.charge=minf(100.,g.charge+amount)
func _reduce(g,slot:int,seconds:float)->void:g.cooldowns[slot]=maxf(0.,g.cooldowns[slot]-seconds)

func _heal(g,count:int,value:float)->void:
	var slots:=[]
	for i in range(-1,g.companions.size()):
		if g.mending.wounded(g,i):slots.append(i)
	slots.sort_custom(func(a,b):return g.mending.health_fraction(g,a)<g.mending.health_fraction(g,b))
	for i in mini(slots.size(),count):g.schools.restore(slots[i],value,i<3)

func _drain(g,en:Dictionary,value:float,id:int=-1)->void:
	var lost:=_zap(g,en,value,Color("#86f5b4"))
	g.schools.restore(id,minf(value,lost/g.Balance.RESTORE))

# The legend and the actual basic heal must agree on which damaging
# secondaries are converted and how many wounded allies they can reach.
static func extra_patients(id:int,choice:int)->int:
	if choice==1:return 2
	if choice==5 or (choice==2 and id!=0):return 1
	return 0

func _activate(g,id:int,choice:int,en:Dictionary,mending_only:=false)->void:
	var amount:float=[.7,.8,1.3,1.,1.15,2.,.8,1.1,1.][id]
	var origin:Vector3=g.player.position
	var dest:Vector3=origin if en.is_empty() else en.node.position
	var weak:int=g.schools.patient()
	var health:float=g.mending.health_fraction(g,weak) if g.profile.school==6 else (en.hp/en.max_hp if not en.is_empty() else 1.)
	if id==0 and choice==2 and health<.5:amount*=2.
	_sign(g,en,amount)
	# Keep the legendary path pulse. Offensive secondary discharges
	# from a healer's basic spell become a smaller second mend.
	if mending_only:
		var count:=extra_patients(id,choice)
		if count>0:
			_heal(g,count,6.*amount)
			return
	en=_victim(g,en)
	match choice:
		0:
			var delays:Array=[[.6],[.21],[.33,.66],[.9],[1.,2.],[.38,.76,1.14],[.4],[1.2],[.44]][id]
			for dt in delays:
				_echoes.append({"due":g.clock+dt,"enemy":en,"scale":amount*(.5 if id in [2,8] else 1.)})
		1:
			var count:int=[2,9,3,1,9,99,1,9,3][id]
			var reach:float=[INF,4.,7.,INF,5.,INF,INF,5.,9.][id]
			var at:=dest if id in [2,3,8] else origin
			var power:float=[6.,13.,12.,16.,14.,21.,17.,16.,9.][id]
			for foe in _foes(g,at,count,reach,en if id==3 else {}):_zap(g,foe,power)
		2:
			match id:
				0:pass # doubled above for injured targets
				2:
					for foe in _foes(g,dest,99,3.):_zap(g,foe,18.,Color("#ffb673"))
				8:_zap(g,en,32. if not en.is_empty() and en.hp<.35*en.max_hp else 9.)
				_:
					var guards:=[]
					var reach:float=4.5 if id in [1,3] else INF
					for foe in _foes(g,dest if id==3 else origin,99,reach):
						if not foe.boss:guards.append(foe)
					if id==7:guards.sort_custom(func(a,b):return a.hp>b.hp)
					for foe in guards:
						foe.frozen=maxf(foe.frozen,2. if id in [4,5,7] else 1.)
						g.magic.ring(foe.node.position,.9,Color("#b0deef"),.45)
						if id in [4,6,7]:break
		3:
			match id:
				0:_reduce(g,2,.7)
				1:_reduce(g,3,1.2)
				2:_reduce(g,3,g.cooldowns[3]*.25)
				3:_reduce(g,4,1.5)
				4:_reduce(g,6,INF)
				5:
					for k in [2,3,4]:_reduce(g,k,INF)
				6:_reduce(g,6,1.)
				7:
					for k in [2,3]:_reduce(g,k,1.)
				8:
					for k in [3,4]:_reduce(g,k,.6)
		4:
			match id:
				0:_heal(g,1,8.)
				1:g.schools.restore(-1,14.)
				2:_heal(g,2,17.)
				3:g.schools.restore(0,21.)
				4:_heal(g,4,12.)
				5:_heal(g,20,24.)
				6:
					for k in [-1,0]:g.schools.restore(k,10.)
				7:g.schools.restore(-1,32. if g.hp<g.armour*.5 else 16.)
				8:_heal(g,2,9.)
		5:
			var foes:=_foes(g,origin,99,5. if id==4 else INF)
			if id==2:foes.sort_custom(func(a,b):return a.hp>b.hp)
			var n:int=[1,2,1,1,99,99,1,3,1][id]
			var value:float=[6.,7.,22.,14.,7.,16.,10.,7.,12.][id]
			for j in mini(n,foes.size()):
				_drain(g,foes[j],value,g.schools.patient() if id in [3,5] else -1)
		6:
			if id in [4,5]:
				if id==4:_mantle_until=g.clock+3.
				else:_crown_until=g.clock+4.
				g.magic.ring(origin,3.2,Color("#f8dea0"),.8)
			else:
				var slot:int=0 if id==3 else (weak if id==8 and weak>=-1 else -1)
				_protect(g,slot,[90.,160.,200.,180.,0.,0.,120.,270.,170.][id],[4.,4.,5.,4.,0.,0.,3.,6.,4.][id])
		7:
			_charge(g,[4.,0.,8.,0.,9.,20.,5.,6.,7.][id])
			_mana(g,[0.,12.,0.,10.,8.,0.,5.,20.,0.][id])


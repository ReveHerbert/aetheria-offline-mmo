extends RefCounted
# Simulation in metres on the XZ chart. No view, wall clock, global RNG or saves.
const Paths=preload("twin_paths.gd")
const STEP:=1.0/30.
const LIMIT:=600.
const WAVE:=24.
const WELLS:=Paths.WELLS
const WELL_RECHARGE:=42.
const LANES:=[-1,0,1]
const ROAD:=["North","Middle","South"]
const BENDS:=[Vector2(-94,8),Vector2(-87,28),Vector2(-79,52),Vector2(-61,68),Vector2(61,68),Vector2(79,52),Vector2(87,28),Vector2(94,8)]
var well_ready:=[0.,0.,0.,0.]
const START:=Paths.START
const CDS:=[.54,4.2,6.4,8.,16.,3.]
const NAMES:=["Nature","Frost","Storm","Arcane","Water","Fire","Healer"]
const FIGHTERS:=["Your wizard","Ilyr","Naia","Nacrewing"]
const ROLES:=["Spellcaster","Tideblade","Mist runner","Frost wyvern"]
const GIFTS:=["Cast with your current school. Bolts chain between enemies.","Swing a sea-glass sword through clustered defenders. Every third cut heals you.","Twin crescents strike fast. Dash through a group to cut a path.","Frost breath slows a line of enemies. Freeze an entire wave with your ultimate."]
const HEROES:=["You","Lirien","Bastien","Corven","Theon","Veyra"]
const CHANT:=["Briar","Ice Needle","Spark","Starbolt","Ripple","Cinder","Sunseed"]
const SURGE:=["Wildwood","White Night","Tempest","Falling Star","High Water","Skyfire","Daybreak"]
const ATTACK_DELAY:=[CDS[0],.61,.34,.7]
const SPELL_POWER:=[0.,57.,122.,0.,296.,79.]
const SHOT_GIFT:=[
	"Living targets restore health to you.",
	"Slow the target for 1 second.",
	"The second target takes 86% damage.",
	"Every third hit deals double damage.",
	"Mend the most wounded ally within 7 m.",
	"Scorch nearby enemies for 42% damage.",
	"Heal the most wounded ally within 7 m."
]
class Unit:
	var id:int
	var team:int
	var kind:String
	var title:String
	var lane:int
	var tier:=0
	var bend:=0
	var current_until:=0.
	var p:Vector2
	var prior:Vector2
	var face:=Vector2.RIGHT
	var hp:float
	var cap:float
	var damage:float
	var speed:float
	var reach:float
	var delay:float
	var cd:=0.
	var shield:=0.
	var shield_for:=0.
	var root:=0.
	var chill:=0.
	var down:=0.
	var think:=0.
	var focus:=-1
	var attacks:=0
	var school:=0
	var look:=0
	var order:=0
	var wave:=0
	var cast_no:=0
	var structure:=false
	var captain:=false
	var walking:=false
	var hit:=0.
	var engaged:=false

	# The survey paints each layer in spawn order. Share these logical
	# dimensions with picking so the outside points of a diamond work too.
	func chart_layer()->int:
		return 2 if captain else 1 if structure else 0

	func chart_size(large:bool)->float:
		if structure:return (7. if kind=="core" else 4.4)*(1.36 if large else 1.)
		return (3.5 if captain else 1.65)*(1.48 if large else 1.)

var units:Array[Unit]=[]
# These short lists retain spawn order for tied targets. Captains remain
# on their side while down. Only spent wave units leave the roster.
var _side:Array[Array]=[[],[]]
var index:Dictionary={}
var cores:Array[Unit]=[]
var towers:Array[Unit]=[]
var player:Unit
var elapsed:=0.
var tick_no:=0
var wave:=0
var next_wave:=0.
var result:="" # win, loss, draw
var kills:=[0,0]
var takedowns:=0
var deaths:=0
var breaks:=[0,0]
var cooldowns:=[0.,0.,0.,0.,6.,0.]
var events:Array=[]
var fighter:=0
var promotion:=-1
var selected:=-1
var automatic:=false
var destination:=Vector2.INF
var moving:=Vector2.ZERO
var pointer:=Vector2.INF
var firing:=false
var look:=0
var school:=3
var _serial:=0
var _bots:=false
var _equipped:=1.
var _guard:=1.
var _heal:=1.
var _stride:=1.
var _hint_time:=-1.

# The gallery and the live board read the same kit, without spawning a preview army.
func prepare(chosen_school:int,chosen_look:int,choice:int,mods:Dictionary)->void:
	if not units.is_empty():return
	school=clampi(chosen_school,0,6)
	look=clampi(chosen_look,0,5)
	fighter=clampi(choice,0,3)
	if fighter!=0:
		school=[school,3,4,1][fighter]
		look=[look,0,1,0][fighter]
	_equipped=clampf(float(mods.get("power",1.)),1.,2.)
	_guard=clampf(float(mods.get("guard",1.)),1.,2.)
	_heal=clampf(float(mods.get("heal",1.)),1.,2.)
	_stride=clampf(float(mods.get("stride",1.)),1.,1.4)

func start(chosen_school:int,chosen_look:int,choice:int,mods:Dictionary={},demo:=false)->void:
	if not units.is_empty():return
	_bots=demo
	prepare(chosen_school,chosen_look,choice,mods)
	for team in 2:
		var s:=1.-2.*team
		cores.append(_spawn(team,"core",0,START[team],1950.,80.,0.,7.5,1.12))
		for tier in [1,2]:
			for lane in LANES:
				var inner:bool=tier==2
				var p:=Vector2((-76. if inner else -36.)*s,lane*(54.666667 if inner else 68.))
				var strength:=1490. if inner else 1660.
				var tower:=_spawn(team,"tower",lane,p,strength*.74,78.,0.,5.8 if inner else 6.4,1. if inner else .95)
				tower.tier=tier
				tower.title=ROAD[lane+1]+(" inner tower" if inner else " outer tower")
				towers.append(tower)
	for i in 6:
		var team:=int(i>=3)
		var lane:int=[0,-1,1][i%3]
		var m:=_spawn(team,"hero" if i==0 else "mage",lane,START[team]+Vector2((2.+float(i%3)*.51)*(1.-2.*team),lane*(1.9 if i%3!=0 else .03)),480.,40.,3.45,5.85,.94)
		m.title=HEROES[i]
		m.school=[school,4,0,3,1,5][i]
		m.look=(look+i)%6
		m.order=i%3
		if i==0:
			player=m
			m.hp=560.*_guard
			m.cap=m.hp
			m.speed=5.*_stride
			m.reach=7.15
			m.damage=45.*_equipped
			m.delay=ATTACK_DELAY[fighter]
			if fighter:
				m.title=FIGHTERS[fighter]
				if fighter==3:
					m.p.x=START[0].x+4.2
					m.prior=m.p
				m.hp=[0.,870.,665.,580.][fighter]*_guard
				m.cap=m.hp
				m.reach=[0.,2.55,2.1,7.3][fighter]
				m.damage=[0.,82.,49.,56.][fighter]*_equipped
				m.speed=[0.,5.35,6.1,4.92][fighter]*_stride
	_wave()

func _spawn(team:int,kind:String,lane:int,p:Vector2,hp:float,damage:float,speed:float,reach:float,delay:float)->Unit:
	var u:=Unit.new()
	_serial+=1
	u.id=_serial
	u.team=team
	u.kind=kind
	u.lane=lane
	u.p=p
	u.prior=p
	u.face=Vector2.RIGHT if team==0 else Vector2.LEFT
	u.hp=hp
	u.cap=hp
	u.damage=damage
	u.speed=speed
	u.reach=reach
	u.delay=delay
	u.structure=kind=="core" or kind=="tower"
	u.captain=kind=="hero" or kind=="mage"
	u.title="Lighthouse" if kind=="core" else kind.capitalize()
	u.wave=wave
	u.think=(u.id%4)*STEP
	units.append(u)
	_side[team].append(u)
	index[u.id]=u
	return u

func _wave()->void:
	wave+=1
	next_wave=wave*WAVE
	var force:=1.+.045*(wave-1)+maxf(0.,wave-9)*.105
	for team in 2:
		var s:=1.-2.*team
		for lane in LANES:
			for i in 3:
				var p:=Vector2(-98.6*s,lane*4.85)
				var u:Unit
				if i<2:u=_spawn(team,"guard",lane,p+Vector2(0.,i-.5),169.*force,23.*force,2.85,1.52,.98)
				else:u=_spawn(team,"seer",lane,p-Vector2(1.16*s,0.),112.*force,25.*force,2.74,4.25,1.07)
				u.order=i
				# After twelve waves, a fully opened road supplies a siege column.
				if wave>=13 and fort(1-team,lane).hp<=0.:
					u.damage*=1.5
					u.cap*=1.65
					u.hp=u.cap
	if wave>1:events.append(["wave",wave])

func unit(id:int)->Unit:
	return index.get(id)

func alive(id:int)->bool:
	return index.has(id) and index[id].hp>0.

func fort(team:int,lane:int)->Unit:
	var outer:=team*6+lane+1
	return towers[outer] if towers[outer].hp>0. else towers[outer+3]

func exposed(team:int)->bool:
	for lane in LANES:
		if fort(team,lane).hp<=0.:return true
	return false

func locked(u:Unit)->bool:
	if u.kind=="core":return not exposed(u.team)
	return u.tier==2 and fort(u.team,u.lane)!=u

func _tidewell(u:Unit)->void:
	# A well belongs to the first captain who reaches it. No persistent rewards.
	if absf(absf(u.p.x)-40.)>2. or absf(absf(u.p.y)-34.)>2.:return
	var i:=int(u.p.x>0.)*2+int(u.p.y>0.)
	if well_ready[i]>elapsed or u.p.distance_squared_to(WELLS[i])>4.:return
	well_ready[i]=elapsed+WELL_RECHARGE
	u.current_until=elapsed+8.
	u.hp=minf(u.cap,u.hp+u.cap*.1)
	if u==player:_hint("Tidewell   ·   +10% health   ·   +35% speed for 8 seconds")

func defended(u:Unit)->bool:
	if u.kind!="tower":return false
	for a:Unit in _side[u.team]:
		if not a.structure and a.hp>0. and a.p.distance_squared_to(u.p)<23.04:return true
	return false

func in_range(a:Unit,b:Unit,bonus:=0.)->bool:
	return a.p.distance_squared_to(b.p)<=pow(a.reach+bonus+(1.15 if b.structure else 0.),2.)

func _nearest(a:Unit,reach:float,skip:=-1)->Unit:
	var best:Unit=null
	var cost:=INF
	var near_sq:=reach*reach
	var fort_sq:=(reach+1.15)*(reach+1.15)
	var origin:=a.p
	for b:Unit in _side[1-a.team]:
		if b.hp<=0. or b.id==skip:continue
		var d:=origin.distance_squared_to(b.p)
		if d>(fort_sq if b.structure else near_sq):continue
		if b.structure and locked(b):continue
		if b.kind=="core" and not a.structure and not a.captain and a.wave>=13 and in_range(a,b):return b
		if a.structure and b.captain:d+=80.
		elif not a.structure and b.structure and a.kind!="hero":d+=9.
		if d<cost:
			cost=d
			best=b
	return best

func _heal_one(a:Unit,hp:float)->void:
	var patient:Unit=null
	var hurt:=0.
	for b:Unit in _side[a.team]:
		if b.hp<=0. or b.structure or b.p.distance_squared_to(a.p)>49.:continue
		if b.cap-b.hp>hurt:
			patient=b
			hurt=b.cap-b.hp
	if patient:
		patient.hp=minf(patient.cap,patient.hp+hp)
		events.append(["mend",a.p,patient.p,a.team])

func _hit(a:Unit,b:Unit,raw:float)->void:
	if b.hp<=0. or result!="":return
	if b.structure and locked(b):return
	var n:=raw
	if b.structure:
		if b.kind=="tower" and defended(b):n*=.38
		if b.kind=="core" and breaks[a.team]==2:n*=.75
		if a.captain:n*=.66
		if a==player and fighter in [1,2]:n*=1.4
		if a==player and promotion==0:n*=1.6
	var soak:=minf(b.shield,n)
	b.shield-=soak
	if soak>0. and b.shield<=.0001:events.append(["break",b.p,b.team])
	b.hp=maxf(0.,b.hp-(n-soak))
	b.hit=.115
	if b.hp>0.:return
	events.append(["down",b.p,b.kind,b.team,b.id])
	if b.captain:
		b.down=6.+minf(4.,elapsed/40.)
		b.focus=-1
		b.walking=false
		if b==player:
			deaths+=1
			clear_orders()
	elif not b.structure:b.down=.42
	if b.structure:
		if b.kind=="tower":
			breaks[a.team]+=1
			events.append(["breach",a.team,b.lane])
		else:result="win" if a.team==0 else "loss"
	else:
		kills[a.team]+=1
		if a==player:takedowns+=1
		if b.team==1:
			events.append(["kill",b.id])
			if kills[0]==6:events.append(["promote"])
	if selected==b.id:
		selected=-1
		automatic=false

func _splash(a:Unit,center:Vector2,radius:float,damage:float,except_id:=-1,root_for:=0.,shatter:=false)->void:
	for u in units:
		if u.team==a.team or u.hp<=0. or u.id==except_id or u.p.distance_squared_to(center)>radius*radius:continue
		if not u.structure:u.root=maxf(root_for,u.root)
		_hit(a,u,damage*(2. if shatter and u.root>0. else 1.))

func _attack(a:Unit,b:Unit)->void:
	a.cast_no+=1
	a.attacks+=1
	a.face=a.p.direction_to(b.p)
	a.cd=a.delay
	var hit:=a.damage
	if a==player and fighter==1:
		_splash(a,b.p,2.5,hit*.55,b.id)
		if a.attacks%3==0:a.hp=minf(a.cap,a.hp+52.*_heal)
	elif a==player and fighter==2:
		if a.attacks%3==0:
			hit*=1.65
			cooldowns[5]=maxf(0.,cooldowns[5]-.65)
	elif a==player and fighter==3:
		for v in units:
			if v.hp<=0. or v.team==a.team or v.structure:continue
			var offset:=v.p-a.p
			if offset.length_squared()>60. or absf(a.face.cross(offset))>1.45 or a.face.dot(offset)<0.:continue
			v.chill=1.35
			if v!=b:_hit(a,v,hit*.47)
	elif a==player:
		if school==3 and a.attacks%3==0:hit*=2.
		if school==1 and not b.structure:b.chill=1.
		if school==0 and not b.structure:a.hp=minf(a.cap,a.hp+10.*_heal)
		if school==4 or school==6:_heal_one(a,(13. if school==4 else 29.)*_heal)
		if school==5:_splash(a,b.p,2.7,hit*.42,b.id)
		if fighter==0:
			var extra:=_nearest(a,a.reach+.4,b.id)
			if extra:
				_hit(a,extra,hit*(.86 if school==2 else .47))
				events.append(["arc",b.p,extra.p,a.team])
	if a.kind=="mage" and a.school==4 and a.attacks%2==0:_heal_one(a,38.)
	if a.kind=="mage" and a.attacks%4==0:_splash(a,b.p,2.45,32.,b.id)
	events.append(["attack",a.p,b.p,a.team,a.kind,a.id,b.id])
	_hit(a,b,hit)

func _ward(radius:float,hp:float,shield:float)->void:
	for a in units:
		if a.hp<=0. or a.team!=0 or a.structure or a.p.distance_squared_to(player.p)>radius*radius:continue
		a.hp=minf(a.cap,a.hp+hp*_heal)
		a.shield=maxf(a.shield,shield*_heal)
		a.shield_for=4.
	events.append(["ward",player.p,radius,0])

func promote(id:int)->void:
	if result=="" and promotion<0 and kills[0]>=6 and id in [0,1]:
		promotion=id
		if id==1:
			player.cap+=190.
			if player.hp>0.:player.hp+=190.
		events.append(["choice",id])

func pick(id:int)->void:
	if not alive(id) or unit(id).team!=1 or player.hp<=0. or result!="":return
	if locked(unit(id)):
		_hint("Break this lane's outer tower first." if unit(id).tier==2 else "Break both towers in one lane to unseal the lighthouse.")
		return
	selected=id
	automatic=true
	destination=Vector2.INF

func move_to(p:Vector2)->void:
	if result!="" or player.hp<=0.:return
	destination=Paths.clamp_point(p)
	automatic=false
	events.append(["move",destination,0])

func clear_orders()->void:
	selected=-1
	automatic=false
	destination=Vector2.INF
	moving=Vector2.ZERO
	firing=false

func _hint(s:String)->void:
	if elapsed<_hint_time:return
	events.append(["hint",s])
	_hint_time=elapsed+.9

func cast(i:int)->bool:
	if result!="" or player.hp<=0. or i<0 or i>5 or cooldowns[i]>.0001:return false
	if i==5:
		if player.root>0.:return false
		var heading:=moving
		if heading.is_zero_approx() and pointer.is_finite():heading=player.p.direction_to(pointer)
		if heading.is_zero_approx():heading=player.face
		var to:Vector2=Paths.drive(player.p,heading.normalized()*3.4)
		if to.distance_to(player.p)<.15:return false
		events.append(["dash",player.p,to,0])
		if fighter==2:
			for u in units:
				if u.hp<=0. or u.team==player.team or u.structure:continue
				if u.p.distance_to(Geometry2D.get_closest_point_to_segment(u.p,player.p,to))<=1.55:_hit(player,u,SPELL_POWER[5]*_equipped)
		player.p=to
		player.face=heading.normalized()
		destination=Vector2.INF
		automatic=false
	elif i==3:
		_ward(6.,(136. if fighter==1 else 68.)+(48. if school==6 else 0.),118. if fighter==1 else 84.)
	elif i==4 and school==6:_ward(10.,235.,175.)
	else:
		var fixed:=alive(selected)
		var reach:=0. if i==0 else 1.85
		var enemy:Unit=unit(selected) if fixed else _nearest(player,player.reach+reach)
		if not enemy or not in_range(player,enemy,reach):
			if i!=0:_hint("Move closer to a target.")
			return false
		if locked(enemy):return false
		match i:
			0:_attack(player,enemy)
			1,2,4:
				var r:=2.68 if i==1 else 3.45 if i==2 else 4.15
				var damage:=strike_power(i)
				var root_for:=1.45 if i==1 else 1.15 if i==4 and school in [0,1] else 0.
				if i==4 and fighter==1:
					r=4.6
					player.shield=164.
					player.shield_for=4.
				if i==4 and fighter==3:root_for=2.2
				if i==4 and school==4:_ward(7.,116.,49.)
				_splash(player,enemy.p,r,damage*_equipped,-1,root_for,i==2)
				player.face=player.p.direction_to(enemy.p)
				events.append(["spell",player.p,enemy.p,0,i,r,school])
	if i!=0:player.cast_no+=1
	cooldowns[i]=player.delay if i==0 else CDS[i]
	return true

func spell(i:int)->String:
	if i==5:return "Slipstream" if fighter==2 else "Dash"
	if fighter==1:return ["Glass cut","Keel lock","Breakwater","Hull ward","Last harbor"][i]
	if fighter==2:return ["Twin moons","Salt thread","Black mist","Veil","Rushing tide"][i]
	if fighter==3:return ["Rime breath","Ice prison","Splinter","Frost mantle","Polar night"][i]
	return [CHANT[school],"Undertow","Shatter","Tide ward",SURGE[school]][i]

func strike_power(i:int)->float:
	return SPELL_POWER[i]+(64. if i==4 and school==5 else 0.)

func interval(i:int)->float:
	return ATTACK_DELAY[fighter] if i==0 else CDS[i]

func third_hit()->bool:
	return fighter in [1,2] or (fighter==0 and school==3)

# Two short lines so the same text fits in the gallery and over the combat bar.
func description(i:int)->String:
	var power:=roundi(strike_power(i)*_equipped)
	match i:
		0:
			match fighter:
				1:return "Cleave foes beside your target for 55% damage."
				2:return "Every third hit deals 65% extra damage."
				3:return "Breathe frost through enemies in a line."
			return "Your bolt leaps to a second foe."
		1:return "Deal %d damage and root foes for 1.45 s."%power
		2:return "Strike the group for %d damage."%power
		3:return "Restore health and shield allies within 6 m."
		4:
			if school==6:return "Heal and shield your crew within 10 m."
			return "Strike an enemy formation for %d damage."%power
		5:return "Dash 3.4 m along your movement or aim."
	return ""

func detail(i:int)->String:
	match i:
		0:
			match fighter:
				1:return "Every third cut restores %d health."%roundi(52.*_heal)
				2:return "It also cuts 0.65 s from Slipstream’s cooldown."
				3:return "Slow foes for 1.35 s and hit those behind for 47%."
			return SHOT_GIFT[school]
		1:return "Follow with %s before the roots fade."%spell(2)
		2:return "Rooted foes take double damage."
		3:
			var heal:= (136. if fighter==1 else 68.)+(48. if school==6 else 0.)
			return "%d healing and %d shield for 4 s."%[roundi(heal*_heal),roundi((118. if fighter==1 else 84.)*_heal)]
		4:
			if fighter==3:return "Freeze the group for 2.2 s, then use Splinter."
			if fighter==1:return "Gain a shield that absorbs 164 damage for 4 s."
			if school==6:return "%d healing and %d shield for 4 s."%[roundi(235.*_heal),roundi(175.*_heal)]
			if school==4:return "Heal and shield your crew within 7 m."
			if school in [0,1]:return "Root the group for 1.15 s, then use Shatter."
			return "Hit every enemy within 4.15 m of the target."
		5:
			if fighter==2:return "Cut through foes for %d damage each."%roundi(SPELL_POWER[5]*_equipped)
			return "Break pursuit. Roots prevent dashing."
	return ""

func cycle()->void:
	var options:=[]
	for u in units:
		if u.team==1 and u.hp>0. and not locked(u) and u.p.distance_squared_to(player.p)<196.:options.append(u)
	if options.is_empty():return
	options.sort_custom(func(a,b):return player.p.distance_squared_to(a.p)<player.p.distance_squared_to(b.p))
	var i:=(options.find(unit(selected))+1)%options.size()
	pick(options[i].id)

# Keyboard, stick, attack pursuit and chart orders share the same current.
func _travel(u:Unit,dt:float)->float:
	return u.speed*dt*(.53 if u.chill>0. else 1.)*(1.35 if u.current_until>elapsed else 1.)

func _walk(u:Unit,goal:Vector2,dt:float)->void:
	if u.root>0.:return
	var changed:=Paths.advance(u.p,goal,_travel(u,dt))
	u.walking=changed.distance_squared_to(u.p)>.000001
	if u.walking:u.face=u.p.direction_to(changed)
	u.p=changed

func _control(dt:float)->void:
	if moving.length_squared()>.001:
		automatic=false
		destination=Vector2.INF
		if player.root<=0.:
			player.face=moving.normalized()
			var step:=Paths.drive(player.p,moving.limit_length(1.)*_travel(player,dt))
			player.walking=step.distance_squared_to(player.p)>.000001
			player.p=step
	elif destination.is_finite():
		_walk(player,destination,dt)
		if player.p.distance_to(destination)<.1:destination=Vector2.INF
	elif automatic and alive(selected) and not in_range(player,unit(selected)):
		_walk(player,unit(selected).p,dt)
	if firing or automatic:cast(0)

func _objective(u:Unit)->Vector2:
	var side:=1.-2.*u.team
	var front:=fort(1-u.team,u.lane)
	var slot:=float((u.order%3)-1)*.86
	if not u.captain:slot=[-1.08,0.,1.08,-.54,.54][u.order]
	if u.lane!=0:
		# Follow the headlands around the grove, then swing back towards
		# the opposing base only when this road's two wardens are gone.
		var stop:=4 if front.tier==1 else 5 if front.hp>0. else BENDS.size()
		var x:=u.p.x*side
		while u.bend<stop:
			var turn:Vector2=BENDS[u.bend]
			var mark:=Vector2(turn.x*side,turn.y*u.lane+slot)
			if x<turn.x-.12 and u.p.distance_squared_to(mark)>.36:return mark
			u.bend+=1
		# A roaming captain can join beyond the bend. Approach the chosen
		# bridge before crossing instead of cutting through the middle.
		if x< -7. and absf(u.p.y-68.*u.lane)>5.:
			return Vector2(-9.*side,68.*u.lane+slot)
	if front.hp>0.:return front.p+Vector2(0.,slot)
	return cores[1-u.team].p

func _bot(u:Unit,dt:float)->void:
	u.think-=dt
	if u.think<=0. or (u.focus!=-1 and not alive(u.focus)):
		var radius:=u.reach if u.structure else u.reach+2.55
		var foe:=_nearest(u,radius)
		u.focus=foe.id if foe else -1
		u.think=.17
	if u.focus!=-1 and alive(u.focus):
		var other:=unit(u.focus)
		if in_range(u,other):
			if u.cd<=.0001:_attack(u,other)
			return
		if not u.structure:
			_walk(u,other.p,dt)
			return
	if not u.structure:_walk(u,_objective(u),dt)

func _return(u:Unit)->void:
	u.bend=0
	u.current_until=0.
	u.hp=u.cap
	u.p=START[u.team]+Vector2((1.-2.*u.team)*1.8,u.lane*2.35)
	if u==player and fighter==3:u.p=START[0]+Vector2(4.2,.03)
	u.prior=u.p
	u.down=0.
	u.shield=0.
	u.root=0.
	u.chill=0.
	u.hit=0.
	u.think=0.
	u.cd=0.
	events.append(["rise",u.p,u.team])

func advance()->void:
	if result!="":return
	tick_no+=1
	elapsed=tick_no*STEP
	if elapsed>=LIMIT:
		var score:float=cores[0].hp-cores[1].hp+(breaks[0]-breaks[1])*10.+(kills[0]-kills[1])*.001
		result="win" if score>0. else "loss" if score<0. else "draw"
		return
	if elapsed>=next_wave:_wave()
	for i in cooldowns.size():cooldowns[i]=maxf(0.,cooldowns[i]-STEP)
	var remove:=[]
	for a in units:
		a.prior=a.p
		a.walking=false
		if a.hp<=0.:
			if a.structure:continue
			a.down-=STEP
			if a.down<=0.:
				if a.captain:_return(a)
				else:remove.append(a)
			continue
		a.root=maxf(0.,a.root-STEP)
		a.chill=maxf(0.,a.chill-STEP)
		a.cd=maxf(0.,a.cd-STEP)
		a.hit=maxf(0.,a.hit-STEP)
		a.shield_for=maxf(0.,a.shield_for-STEP)
		if a.shield_for<=0.:a.shield=0.
		if a.captain and a.p.distance_squared_to(START[a.team])<18.:a.hp=minf(a.cap,a.hp+STEP*35.)
		if a.captain:_tidewell(a)
		if a==player and not _bots:_control(STEP)
		else:_bot(a,STEP)
		if result!="":break
	for u in remove:
		index.erase(u.id)
		_side[u.team].erase(u)
		units.erase(u)

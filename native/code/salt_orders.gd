extends RefCounted

# Orders are optional evolutions. The default schools, costs, equipment,
# role assignment and the five action bindings all remain valid.
const HOUSES:=["High College","Oathbound","Veil Clans","Soul Court","Fallen Crowns"]
const COLOURS:=["ffca77","95e6df","e4aeff","7bffd8","fbb99c"]
const GIFTS:=["Strike your foe","Burst around your foe","Mend the weakest","Mend your group","Raise a group ward","Siphon and guard","Drain and recover"]
const DATA:="""Ember Rector|5|24|Ashen Phoenix|6|11
Dawn Pilgrim|8|14|The Last Lantern|4|9
Rime Matron|12|23|Winter Brood|5|13
Glass Sage|14|23|Astral Mirror|1|17
Bell Abbot|6|12|Vow of Mercy|3|10
Salt Oracle|11|13|Healing Tide|2|10
Thorn Tutor|13|23|Watchful Elm|2|14
Storm Caller|2|43|Thirteen Bells|0|18
Abyss Reader|15|13|Measure the Soul|6|17
Mist Scholar|9|24|Silk Pavilion|4|9
Rose Canon|10|23|Orchard of Stars|3|11
Sea Bishop|4|24|Foam Bastion|5|13
Ash Prophet|5|15|Last Sunrise|1|19
Iron Vanguard|2|23|Hull Splitter|0|13
Sun Templar|8|14|Light of the Keep|3|9
Reef Hunter|13|12|Falcon Flight|0|17
Dusk Rogue|16|23|Blackwater Cut|6|19
Tide Priest|6|23|Canticle of Grace|2|11
Grave Knight|15|43|Chain of the Deep|5|14
Gale Shaman|2|24|Lightning Cairn|1|15
Rune Mage|14|43|Falling Citadel|1|17
Pact Keeper|5|13|Crimson Bargain|6|18
Foam Monk|9|12|Breath of Foam|2|12
Moss Druid|7|34|Oakheart|4|11
Rift Hunter|16|25|Twin Scythes|1|20
Drake Herald|12|24|First Flight|4|14
Spiral Adept|2|13|Cyclone Palm|0|16
Veil Runner|16|12|Mirage Company|1|17
Ember Heir|5|23|Forked Cinders|1|18
Pearl Medic|10|12|Petal Suture|2|10
Tide Eye|4|23|Undertow Prison|5|14
Storm Mentor|2|21|Needle of Thunder|0|18
Sand Binder|0|24|Amber Dunes|4|12
Lotus Fist|16|13|Eightfold Wake|0|19
Night Seer|14|24|Mirror of Dusk|5|13
Ghost Hound|13|21|Wild Hunt|0|16
Ink Heron|16|43|Ink Tempest|1|17
Root Dancer|13|14|Bamboo Cage|4|12
Snow Mask|12|42|Mirror Shards|1|16
Soul Warden|15|23|Midnight Oath|0|16
Snow Captain|12|25|White Funeral|1|17
Rose Admiral|0|23|Petal Blades|1|15
Lantern Blade|5|45|Cremation Hymn|1|19
Stone Duelist|15|41|Splitting Tide|0|19
Hollow Judge|15|25|Final Tithe|6|17
Shadow Cat|16|21|Silent Flash|0|18
Glass Viper|16|42|Far Fang|6|18
Moon Archer|14|13|Pale Quiver|0|17
Reed Surgeon|7|23|Second Spring|2|9
Quiet Ferryman|15|14|Funeral Lights|4|15
Ivory Sentinel|1|24|Frost Rampart|4|13
Dream Keeper|9|34|Mist of Repose|3|12
Crownless|5|43|Embers of Kings|0|14
Gilded Widow|10|14|Sepulchral Rose|4|12
Star Regent|14|25|Broken Firmament|1|18
Thorn Knight|0|43|Briar Verdict|6|14
Moon Cavalier|12|13|Rime Lance|0|16
Red Cantor|15|21|Blood Vespers|6|19
Mire Apostle|13|24|Sunken Chapel|4|11
Salt Giant|4|43|Shatter the Pier|1|14
Ash Scion|5|21|Coal and Bone|5|17
Oathless Monk|9|23|Mercy of Ash|3|10
Drowned Saint|11|24|Last Harbour|4|9
Ghost Regent|1|23|Glacial Throne|1|15
Night Mariner|2|25|Storm Procession|1|18"""
var rolls:=RandomNumberGenerator.new()
var rows:Array[Dictionary]=[]
var ready:=0.
var active_until:=0.
var prime:=-1
var last:=""
var procs:=0
var criticals:=0

func _init()->void:
	rolls.randomize()
	for line in DATA.split("\n",false):
		var f:=line.split("|")
		var family:=int(f[1])
		var aspect:=maxi(0,family-11)
		var school:int=[mini(family,6),1,0,3,5,2][aspect]
		rows.append({"name":f[0],"school":school,"aspect":aspect,"path":clampi(family-6,0,5) if school==6 else 0,
			"a":int(f[2][0]),"b":int(f[2][1]),"spell":f[3],"gift":int(f[4]),"crit":int(f[5]),"house":floori(rows.size()/13.)})

func reset()->void:
	ready=0.
	active_until=0.
	prime=-1
	procs=0
	criticals=0
	last=""

func active(p:Dictionary)->int:
	var i=p.get("order_id",-1)
	if not i is int or i<0 or i>=rows.size():return -1
	var r:=rows[i]
	if p.school!=r.school or p.aspect!=r.aspect or (r.school==6 and p.healing_path!=r.path):return -1
	return i

func chance(p:Dictionary)->int:
	var i:=active(p)
	return rows[i].crit if i>=0 else 10

func crit(p:Dictionary)->bool:
	var hit:=rolls.randf()<.01*chance(p)
	if hit:criticals+=1
	return hit

func equip(g,i:int)->bool:
	if not g.town or i< -1 or i>=rows.size():return false
	var p:Dictionary=g.profile
	var old:=[p.school,p.aspect,p.healing_path,p.order_id]
	if i>=0:
		var r:=rows[i]
		p.school=r.school
		p.aspect=r.aspect
		if p.school==6:p.healing_path=r.path
	p.order_id=i
	if g.save()!=OK:
		p.school=old[0]
		p.aspect=old[1]
		p.healing_path=old[2]
		p.order_id=old[3]
		return false
	reset()
	g.schools.paths.reset()
	g.schools.echo_until=0.
	g.schools.ward=0.
	g.heal_slot=-2
	g.Schools.Regalia.dress(g.player,p.school)
	g.hud.fight_hud.refresh_tooltips()
	return true

func _message(g,s:String)->void:
	if g.arena.state=="battle":g.arena._say(s)
	else:g.hud.toast(s,1.45)

func cast(g,slot:int,foe:Dictionary,pvp:=false)->void:
	var id:=active(g.profile)
	if id<0 or slot<1 or slot>5 or g.clock<ready:return
	var r:=rows[id]
	if slot==r.a:
		if prime!=id or active_until<=g.clock:_message(g,"%s   ·   %d next"%[r.spell,r.b])
		prime=id
		active_until=g.clock+4.
		return
	if slot!=r.b or prime!=id or g.clock>active_until:return
	prime=-1
	if not pvp and not g.town:
		if g.mana<8.:
			_message(g,"Need 8 mana for "+r.spell)
			return
		g.mana-=8.
	ready=g.clock+7.
	last=r.spell
	procs+=1
	_message(g,r.spell)
	var gift:int=r.gift
	var tint:=Color(COLOURS[r.house])
	var start:Vector3=g.player.position
	var aid:=gift in [2,3,4]
	var focus:Vector3=start if aid or foe.is_empty() else foe.node.position
	if g.town and not aid:focus=start+g.player.global_basis.z*4.
	g.magic.ring(focus,.95+.16*r.house,tint,.58)
	if not focus.is_equal_approx(start):g.magic.arc(start+Vector3.UP*1.35,focus+Vector3.UP,tint,.043)
	# The secondary school's flourish distinguishes the house from the
	# underlying discipline. The normal particle and light caps apply.
	var kind:int=[5,4,2,1,0][r.house]
	g.magic.Litany.cast(g.magic,kind,3,0,0,start+Vector3.UP*1.38,focus,g.player.global_basis.z)
	if g.town:return
	var base:float=1.+.055*(r.a+r.b-4)+.008*(14-r.crit)
	if pvp:
		_duel(g.arena,foe,gift,base)
		return
	if gift==2:
		var who:int=g.schools.patient(-2)
		if who>=-1:g.schools.restore(who,39.*base)
	elif gift==3:
		for i in range(-1,g.companions.size()):g.schools.restore(i,12.*base,i<2)
	elif gift!=4 and not foe.is_empty():
		for e in g.enemies:
			if e.hp<=0.:continue
			if is_same(e,foe):g.hit(e,[83.,51.,0.,0.,0.,47.,52.][gift]*base)
			elif gift==1 and e.node.position.distance_to(focus)<3.15:g.hit(e,28.*base)
	if gift in [4,5]:
		g.schools.shield_group=gift==4 or (g.schools.shield_group and g.schools.ward>g.clock)
		g.schools.ward=maxf(g.schools.ward,g.clock+base*(2.45 if gift==4 else 1.65))
	if gift==6:g.schools.restore(-1,21.*base)

func _duel(a,foe:Dictionary,gift:int,base:float)->void:
	var hero:Dictionary=a.units[0]
	var pick:int=a._lowest(0)
	for i in a.units.size():
		var u:Dictionary=a.units[i]
		if u.hp<=0.:continue
		if i>0 and (u.node.position.distance_to(hero.node.position)>a.RANGE or a._blocked(hero.node.position,u.node.position)):continue
		if u.team==hero.team:
			if gift==2 and i==pick:a._heal(hero,u,27.*base)
			if gift==3:a._heal(hero,u,9.*base)
			if gift==6 and i==0:a._heal(hero,u,17.*base)
			if gift==4 or (gift==5 and i==0):
				u.shield=maxf(u.shield,27.*a.Balance.ARMOUR*base*a.recovery_scale())
				u.barrier=maxf(u.barrier,3.)
		elif gift in [0,1,5,6] and not foe.is_empty():
			if is_same(u,foe):a._hurt(hero,u,(28. if gift==0 else 17.)*base)
			elif gift==1 and u.node.position.distance_to(foe.node.position)<=3.15 and not a._blocked(foe.node.position,u.node.position):a._hurt(hero,u,9.*base)

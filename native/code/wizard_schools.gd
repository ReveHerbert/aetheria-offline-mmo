extends RefCounted
const Balance=preload("res://code/battle_scale.gd")

const Regalia=preload("res://code/school_regalia.gd")

const NAMES := ["Nature","Frost","Storm","Arcane","Water","Fire","Healer"]
const FROST := 1
const COLORS := [Color("#99d3a2"),Color("#bdedff"),Color("#afbbff"),Color("#c5bfe6"),Color("#69d7cb"),Color("#facd8f"),Color("#e4eccb")]
const ROLES := ["Roots and thorns","Freeze and shatter","Lightning and thunder","Starlight and echoes","Currents and wards","Blue flame and ignition","Healing and protection"]
const BOOK := [[
		{"title":"Briar","text":"Thorns bite twice, then leave a seed.","cd":0.38,"cost":0},
		{"title":"Entangle","text":"Root nearby foes and interrupt a cast.","cd":4.2,"cost":18},
		{"title":"Thornfall","text":"Burst the roots for extra damage.","cd":4.6,"cost":26},
		{"title":"Wildwood","text":"Strike enemies close to you and snare them.","cd":6,"cost":24},
		{"title":"Old Growth","text":"A forest of thorns engulfs the enemy team.","cd":19,"cost":0}
	],[
		{"title":"Ice Needle","text":"A fast shard. Deals more damage to chilled foes.","cd":0.32,"cost":0},
		{"title":"Permafrost","text":"Freeze nearby enemies and interrupt a cast.","cd":4,"cost":18},
		{"title":"Icebreaker","text":"Shatter a frozen target for heavy damage.","cd":4.9,"cost":27},
		{"title":"Rime Shell","text":"Shield yourself and frost nearby enemies.","cd":7,"cost":22},
		{"title":"White Night","text":"Freeze the enemy team under a storm of ice.","cd":20,"cost":0}
	],[
		{"title":"Spark","text":"A rapid bolt of lightning.","cd":0.28,"cost":0},
		{"title":"Thunderclap","text":"Stun the target and interrupt a cast.","cd":4,"cost":18},
		{"title":"Skyfall","text":"Drive a thunderbolt into the target.","cd":4.3,"cost":25},
		{"title":"Forked Sky","text":"Lightning jumps between nearby enemies.","cd":5.2,"cost":24},
		{"title":"Tempest","text":"Strike all enemies with a rolling thunderstorm.","cd":19,"cost":0}
	],[
		{"title":"Starbolt","text":"A focused bolt of starlight restores mana.","cd":0.29,"cost":0},
		{"title":"Frostbind","text":"Freeze and mark a group for Falling Star.","cd":3.8,"cost":28},
		{"title":"Falling Star","text":"Shatter marked foes with a falling star.","cd":5.2,"cost":40},
		{"title":"Chain Lightning","text":"Jump from one enemy to the next.","cd":3.6,"cost":24},
		{"title":"Dragonsong","text":"Call a dragon along a line through your target.","cd":20,"cost":0}
	],[
		{"title":"Undertow","text":"A current pulls at the target's feet.","cd":0.36,"cost":0},
		{"title":"Stillwater","text":"Trap foes in a wave and interrupt a cast.","cd":4,"cost":18},
		{"title":"Breaker","text":"A crushing wave hits clustered enemies.","cd":4.5,"cost":26},
		{"title":"Tideglass","text":"Form a protective tide around your party.","cd":7,"cost":24},
		{"title":"Great Flood","text":"Wash over every foe and shield the party.","cd":20,"cost":0}
	],[
		{"title":"Blue Ember","text":"Kindle a pale flame on your target.","cd":0.4,"cost":0},
		{"title":"Flashpoint","text":"Ignite nearby foes and interrupt a cast.","cd":3.9,"cost":18},
		{"title":"Combustion","text":"Consume a burning mark for explosive damage.","cd":4.8,"cost":30},
		{"title":"Cinderwake","text":"Spread cold fire through a cluster.","cd":5.2,"cost":25},
		{"title":"Blue Sun","text":"A white-hot flare consumes the enemy team.","cd":20,"cost":0}
	],[
		{"title":"Dawn Ray","text":"Hold 1 to mend your ally or the most wounded.","cd":0.42,"cost":0},
		{"title":"Silver Current","text":"Click an ally or portrait, then press 2 to heal.","cd":1.8,"cost":12},
		{"title":"Orchard Hymn","text":"Restore health to all living allies.","cd":5,"cost":26},
		{"title":"Sanctuary","text":"Shield the party against incoming damage.","cd":7,"cost":24},
		{"title":"Second Dawn","text":"A surge of healing reaches every living ally.","cd":21,"cost":0}
	]]
const HEALER := 6
const ARCANE := 3
const RESONANCE := {0:"Rooted", 1:"Chilled", 3:"Stellar", 5:"Kindled"}
const RESONANCE_TIME := 3.5
const BURST_RADIUS := 2.85
const FORK_REACH:=7.3
const MENDERS := [1,6,11,16,21,26,31,36]
const RAID_NAMES := ["Maerin","Sevrin","Vanis","Irielle","Kelan","Nessa","Cyllen","Sollan","Aeron","Mereth","Oren","Thale","Kest","Namir","Idrys","Mirren","Adair","Kora","Pharos"]
var game
var ward:=0.
var shield_group:=false
var paths:=preload("res://code/healing_paths.gd").new()
var trees:Dictionary={}
var _restore_credit:=0.
var _count_credit:=false
const PARTY_WARD:=.62
const SOLO_WARD:=.33
const REAPER:=4
const SILKBLADE:=5
const ASPECT_SCHOOLS:=[-1,1,0,3,5,2]
var echo_until:=0.
const ECHO_DURATION:=3.
const ECHO_DAMAGE:=1.5
const FINISH_DAMAGE:=1.4
const ASPECTS:=["","Rimewing","Grovekeeper","Astralist","Veilwarden","Silkblade"]
const CLASS_KEYS:=["","8","9","0","F7","F8"]
static func aspect_color(kind:int,which:int)->Color:
	if which==REAPER:return Color("7bf2ca")
	if which==SILKBLADE:return Color("e6adff")
	return COLORS[kind]

const ASPECT_HITS:=[
	[0.,40.,70.,171.,82.,405.],
	[0.,42.,64.,159.,80.,385.],
	[0.,44.,81.,178.,128.,360.],
	[0.,58.,72.,168.,98.,380.],
	[0.,36.,63.,139.,96.,320.]]
const OAK_OFFSET:=Vector3.FORWARD*.75
var _books:Dictionary={}
# Specializations share their school's equipment, mana, recharge and role.
const GRIMOIRE:=[
	[],
	[["Rime Fang","Pierce with ice. Chilled targets take an extra hit."],
	["Icebound Gale","Freeze a cluster, chill it and interrupt a cast."],
	["Splinterstorm","Shatter chilled foes. A chilled target widens the blast."],
	["Cradle of Rime","Ward your party, mend the weakest and chill nearby foes."],
	["Wings of Winter","Unfurl a frozen sky. Strike and freeze every foe."]],
	[["Seedshot","A barbed seed bites again after impact."],
	["Awaken Willow","Root a cluster and grow a tree that lashes nearby foes."],
	["Briar Harvest","Burst rooted foes and mend the weakest ally."],
	["Watchful Oak","Grow a tree that wards the party and heals nearby allies."],
	["Ancient Grove","Summon a forest to crush the enemy and root survivors."]],
	[["Star Lance","Pierce your target and trace a stellar mark."],
	["Gravity Well","Collapse a star. Halt, mark and interrupt nearby foes."],
	["Cometfall","Crash a comet into the pack. Stellar marks detonate."],
	["Astral Conjunction","Link nearby enemies with starlight and mark them."],
	["Supernova","Explode a sun over the battlefield. Marks amplify the blast."]],
	[["Pale Edge","Send a spirit blade through a foe and bind its soul."],
	["Funeral Toll","Bind nearby souls and interrupt a cast."],
	["Reaping Arc","Sever bound souls for bonus damage and heal yourself."],
	["Ferryman’s Lantern","Bind a crowd. Each bound soul can fuel Reaping Arc."],
	["Last Crossing","Strike all foes. Deal 40% more to those below 35% health."]],
	[["Dusk Needle","A fast throwing blade that restores mana."],
	["Smoke Seal","Stun a cluster, interrupt casts and mark your prey."],
	["Silk Guillotine","Cut through marks. Dash first for an extra 50% damage."],
	["Scatterwind","Fan blades across a wide area to mark enemies."],
	["Night Parade","Strike all foes. Dash to empower 3 or 5 once for 3 s."]]]

func after_step()->void:
	if aspect_for(game.profile.school)!=SILKBLADE:return
	echo_until=game.clock+ECHO_DURATION
	if game.arena.state=="battle":game.arena._say("Afterimage   ·   Silk Guillotine or Night Parade")
	else:game.hud.toast("Afterimage   ·   Silk Guillotine or Night Parade",1.3)

func echo_ready()->bool:
	return echo_until>game.clock and aspect_for(game.profile.school)==SILKBLADE

func take_echo(aspect:int,slot:int)->bool:
	if aspect!=SILKBLADE or slot not in [3,5] or not echo_ready():return false
	echo_until=0.
	return true

func uses_marks(kind:int)->bool:
	return RESONANCE.has(kind) or aspect_for(kind)==SILKBLADE

func mark_label(kind:int)->String:
	match aspect_for(kind):
		REAPER:return "Soulbound"
		SILKBLADE:return "Sealed"
	return RESONANCE.get(kind,"Marked")

func aspect_for(school:int)->int:
	var which:int=game.profile.get("aspect",0)
	return which if which>0 and which<ASPECT_SCHOOLS.size() and ASPECT_SCHOOLS[which]==school else 0

func focus_text(id:int)->String:
	var which:=aspect_for(game.profile.school)
	if not which:return game.FOCUS_EFFECT[id]
	var spells:Array=GRIMOIRE[which]
	match id:
		0:return spells[0][0]+" restores 5 mana on hit."
		1:return ["Cradle of Rime heals 47% more.","Watchful Oak heals within 8 m.","Astral Conjunction links up to 5 foes.","Reaping Arc restores 50% more health.","Scatterwind reaches 9 m."][which-1]
		2:return spells[2][0]+" deals 2.5× damage to marked foes."
		_:return spells[1][0]+" recharges Mist Step on hit."

func aspect_effect(which:int,slot:int,source:Vector3,dest:Vector3)->void:
	if which in [REAPER,SILKBLADE]:
		preload("res://code/veil_cuts.gd").cast(game,which==SILKBLADE,slot,source,dest)
	elif which==3:
		preload("res://code/astral_spells.gd").cast(game,slot,source,dest)
	elif which in [1,2]:
		preload("res://code/wild_aspects.gd").cast(game,which,slot,source,dest)

func book(school:int,path:int=-1,aspect:int=-1)->Array:
	if school==1 and aspect<=0 and game and game.profile.get("nacrewing",false):return game.nacre_spells.BOOK
	if aspect<0:aspect=aspect_for(school)
	if aspect>0 and aspect<ASPECT_SCHOOLS.size() and ASPECT_SCHOOLS[aspect]==school:
		if _books.has(aspect):return _books[aspect]
		var spells:Array=BOOK[school].duplicate(true)
		for i in range(5):
			spells[i].title=GRIMOIRE[aspect][i][0]
			spells[i].text=GRIMOIRE[aspect][i][1]
		_books[aspect]=spells
		return spells
	if school!=HEALER:return BOOK[school]
	return paths.spells(BOOK[HEALER],game.profile.healing_path if path<0 else path)

func title(school:int,path:int=-1,aspect:int=-1)->String:
	if school==1 and aspect<=0 and game and game.profile.get("nacrewing",false):return "Nacrewing"
	if aspect<0:aspect=aspect_for(school)
	if aspect>0 and aspect<ASPECT_SCHOOLS.size() and ASPECT_SCHOOLS[aspect]==school:return ASPECTS[aspect]
	if school!=HEALER:return NAMES[school]
	return paths.TITLES[game.profile.healing_path if path<0 else clampi(path,0,5)]

func select_path(id:int)->bool:
	if id<0 or id>=paths.TITLES.size():return false
	var previous:int=game.profile.healing_path
	if previous==id:return true
	game.profile.healing_path=id
	if game.profile.school==HEALER and game.save()!=OK:
		game.profile.healing_path=previous
		return false
	paths.reset()
	if is_instance_valid(game.hud.fight_hud):game.hud.fight_hud.refresh_tooltips()
	return true

func choose(id:int,path:=-1) -> bool:
	return _equip(id,0,true,false,path)

func choose_class(which:int)->bool:
	if which<=0 or which>=ASPECT_SCHOOLS.size():return false
	return _equip(ASPECT_SCHOOLS[which],which)

func _equip(id:int,which:int,persist:=true,wyvern:=false,path:=-1)->bool:
	if id<0 or id>=NAMES.size():return false
	if path>=0 and (id!=HEALER or path>=paths.TITLES.size()):return false
	var was_wyvern:bool=game.profile.get("nacrewing",false)
	if was_wyvern==wyvern and game.profile.school==id and aspect_for(id)==which:
		return select_path(path) if path>=0 else true
	# Persist the whole choice before releasing any summons, pending heals or rig.
	# Switching via the wardrobe already saved the previous wizard for F9.
	var previous:={"nacrewing":was_wyvern,"school":game.profile.school,
		"aspect":game.profile.aspect,"healing_path":game.profile.healing_path}
	game.profile.nacrewing=wyvern
	game.profile.school=id
	game.profile.aspect=which
	if path>=0:game.profile.healing_path=path
	if persist and game.save()!=OK:
		game.profile.merge(previous,true)
		return false
	if was_wyvern:
		game.nacre_spells.reset()
		game.nacre_body.sync()
	for mark in game.magic.flashes:
		if mark.has("summoned") and is_instance_valid(mark.node):
			mark.node.visible=false
			mark.left=0.
	trees.clear()
	ward=0.
	echo_until=0.
	paths.reset()
	game.heal_slot=-2
	if is_instance_valid(game.hud.fight_hud):game.hud.fight_hud.refresh_tooltips()
	# After elimination the choice belongs to the next round. The surviving
	# support and the school names on the score sheet belong to this round.
	var match_state = game.arena
	if match_state.state=="result" or (not match_state.units.is_empty() and match_state.units[0].hp<=0.):
		return true
	Regalia.dress(game.player,id)
	if not game.companions.is_empty():assign_roles()
	if match_state.state!="":
		match_state.respec(id)
	return true

func assign_roles() -> void:
	# Player takes the first healer position. The same companion remains
	# in the party, including their health and any incapacitation.
	if game.companions.size()<2:return
	for ally in game.companions:
		if not ally.has("calling"):game.crew.specialize(game,ally)
	var first=game.companions[1]
	var role:="Seer" if game.profile.school==HEALER else "Mender"
	if first.role!=role:
		if game.mending.target_slot!=game.mending.NONE:game.mending.interrupt(game,first)
		game.mending.reset(game)
		first.role=role
		game.crew.specialize(game,first)

func patient(preferred:=-2) -> int:
	if game.mending.wounded(game,preferred):return preferred
	var result:=-2
	var low:=1.
	for i in range(-1,game.companions.size()):
		var ratio:float=game.mending.health_fraction(game,i)
		if ratio>0. and ratio<low:
			low=ratio
			result=i
	return result

func personal_healing(points:float)->float:
	var restorative:bool=game.profile.school==HEALER or aspect_for(game.profile.school) in [1,2,REAPER]
	return points*Balance.RESTORE*Balance.HEALING_POWER*(2. if game.profile.school==HEALER else 1.)*(game.season.mending() if restorative else 1.)

func restore(id:int, points:float, flash:=true, personal:=true) -> float:
	if not game.mending.wounded(game,id):return 0.
	var amount:float
	# Arena healing uses its own path. Companion restores retain their rate.
	points=personal_healing(points) if personal else points*Balance.RESTORE
	if id==-1:
		amount=minf(game.armour-game.hp,points)
		game.hp+=amount
	else:
		var ally:Dictionary=game.companions[id]
		amount=minf(ally.max_hp-ally.hp,points)
		ally.hp+=amount
	# Cap against the missing health before converting to the original
	# charge units. A tiny wound still gives credit for the full wound.
	if personal and amount>0.:game.meter.restored+=amount
	if _count_credit:_restore_credit+=minf(amount,points/(Balance.HEALING_POWER*2.))
	if flash:game.magic.mend_land(game.mending.recipient(game,id))
	return amount

static func base_hit(kind:int,aspect:int,slot:int)->float:
	if aspect:return ASPECT_HITS[aspect-1][slot]
	if kind==HEALER or (kind==4 and slot==4):return 0.
	if kind==2 and slot==3:return 153.
	return [0.,[35.,30.,27.,31.,35.,38.,32.][kind],48.,122.,81.,250.][slot]

func resonance_left(enemy: Dictionary) -> float:
	var school: int = game.profile.school
	if school==ARCANE:
		return maxf(0.,enemy.get("mark",0.)) if aspect_for(school)==3 else 0.
	if not uses_marks(school) or enemy.get("resonance", -1) != school:
		return 0.
	return maxf(0., enemy.resonance_end - game.clock)

func burst_multiplier() -> float:
	return 2.5 if game.profile.focus == 2 else 2.

func burst_label(live:=false) -> String:
	return str(burst_multiplier()*(ECHO_DAMAGE if live and echo_ready() else 1.)).trim_suffix(".0") + "×"

func burst_count() -> int:
	return int(burst_window().x)

# Number caught by the cast and time until that number can first fall.
# Reuse one target query, including the widened Rimewing radius.
func burst_window() -> Vector2:
	if not uses_marks(game.profile.school) or game.town or game.run_finished or game.end_clock > 0.:
		return Vector2.ZERO
	var center: Dictionary = {}
	var radius:=0.
	var count:=0
	var left:=INF
	for enemy in game.enemies:
		if enemy.hp<=0.:continue
		var timer:=resonance_left(enemy)
		if timer<=0.:continue
		if center.is_empty():
			center=game.spell_target(3,game.selected_enemy)
			if center.is_empty():return Vector2.ZERO
			radius=_burst_reach(center)
		if enemy.node.position.distance_to(center.node.position)<=radius:
			count+=1
			left=minf(timer,left)
	return Vector2(count,left) if count else Vector2.ZERO

func soul_restore(harvested:int)->float:
	return minf(4.,harvested)*(24. if game.profile.focus==1 else 16.)

func _burst_reach(target:Dictionary)->float:
	match aspect_for(game.profile.school):
		1: return 5.8 if not target.is_empty() and resonance_left(target)>0. else BURST_RADIUS
		2: return 4.1
		3: return 5.6
		REAPER: return 4.7
		SILKBLADE: return 3.9
	return BURST_RADIUS

func _plant(slot:int,point:Vector3)->void:
	# One willow and one oak per wizard. A new planting replaces its elder.
	trees[slot]={"at":point,"next":game.clock+1.,"left":4 if slot==2 else 6}
	if slot==4:
		ward=game.clock+6.
		shield_group=true

func _tend()->void:
	if trees.is_empty():return
	if game.hp<=0. or aspect_for(game.profile.school)!=2:
		trees.clear()
		return
	for slot in trees.keys():
		var tree:Dictionary=trees[slot]
		if tree.next>game.clock:continue
		tree.next+=1.
		tree.left-=1
		var at:Vector3=tree.at
		if slot==2:
			var foe:Dictionary=game.nearest(at,game.enemies,6.)
			if not foe.is_empty():
				game.magic.arc(at+Vector3.UP*2.35,foe.node.position+Vector3.UP,Color("#ceff85"),.04)
				game.hit(foe,30.)
		else:
			for i in range(-1,game.companions.size()):
				if not game.mending.wounded(game,i):continue
				var recipient:Node3D=game.mending.recipient(game,i)
				if recipient.position.distance_squared_to(at)<=(64. if game.profile.focus==1 else 36.):restore(i,6.,i==-1)
		if tree.left<=0:trees.erase(slot)

func _constellation(target:Dictionary,source:Vector3)->void:
	var seen:=[]
	var enemy:=target
	var from:=source+Vector3.UP*1.41
	for i in game.chain_target_limit():
		if enemy.is_empty():break
		var point:Vector3=enemy.node.position
		game.magic.arc(from,point+Vector3.UP,Color("#f5d5ff"),.067)
		var damage:=ASPECT_HITS[2][4]*pow(.9,i)
		if enemy.vaelora and enemy.rime_open_until>game.clock:
			game.RimeEncounter.ground(enemy,game)
			damage+=game.RIME_DAMAGE
		seen.append(enemy.node)
		game.hit(enemy,damage)
		if enemy.hp>0.:game.mark_for_shatter(enemy)
		from=point+Vector3.UP
		enemy=game.nearest(point,game.enemies,game.CHAIN_REACH,seen)

func cast(slot:int, preferred:=-2) -> bool:
	if not game.spell_blocker(slot).is_empty() or game.run_finished or game.end_clock>0:return false
	var kind:int=game.profile.school
	var aspect:=aspect_for(kind)
	var spell:Dictionary=book(kind)[slot-1]
	var target:Dictionary=game.spell_target(slot,game.selected_enemy)
	var dest: Vector3=game.player.position
	var selected:=patient(game.heal_slot if kind==HEALER and slot==1 and preferred< -1 else preferred)
	if kind==HEALER and slot==2 and game.heal_slot>=-1:
		var chosen:int=game.heal_slot
		if game.mending.health_fraction(game,chosen)<=0.:
			game.heal_slot=-2
		elif not game.mending.wounded(game,chosen):
			game.hud.toast("Your healing target is at full health.",.9)
			return false
		else:selected=chosen
	var aid:=kind==HEALER
	var guard:=slot==4 and (kind in [1,4,HEALER] or aspect==2)
	if aid and not guard:
		if selected< -1:
			if slot!=1:game.hud.toast("Everyone is at full health.",.9)
			return false
		dest=game.mending.recipient(game,selected).position
	elif not guard:
		if target.is_empty():return false
		dest=target.node.position
	game.cancel_revive()
	var source:Vector3=game.player.position
	if not dest.is_equal_approx(source):game.face(game.player,source.direction_to(dest))
	game.animate(game.player.get_node("Figure"),"cast")
	game.cast_time=.43
	game.cooldowns[slot]=2. if slot==5 else spell.cd
	var mana_gain:=3. if aspect and game.profile.focus!=0 else 5.
	game.mana=clampf(game.mana-spell.cost+(mana_gain if slot==1 else 0.),0.,100.)
	if slot==5:game.charge=0.
	if slot==4 and kind==0:dest=source
	var launch:Vector3=source+Vector3.UP*game.leap.height
	game.magic.Litany.cast(game.magic,kind,slot,aspect,game.profile.healing_path,launch+Vector3.UP*1.41,dest,game.player.global_basis.z)
	if aspect<3:preload("res://code/school_effects.gd").cast(game,kind,slot,launch,dest)
	if aspect:aspect_effect(aspect,slot,source if slot==4 and aspect<3 else launch,dest)
	game.spell_voice(kind,slot,aspect,game.profile.healing_path)
	if aspect==3 and slot==4:
		_constellation(target,launch)
		game.powers.cast(game,slot,target)
		return true
	if aspect==2 and slot in [2,4]:_plant(slot,dest+OAK_OFFSET if slot==4 else dest)
	if kind==HEALER:
		_restore_credit=0.
		_count_credit=true
		if game.profile.healing_path>0:paths.cast(game,slot,selected,false)
		elif slot in [1,2]:restore(selected,paths.PVE_PULSES[slot])
		elif slot in [3,5]:
			for i in range(-1,game.companions.size()):
				restore(i,paths.PVE_PULSES[slot],i==selected)
		_count_credit=false
		game.charge=minf(100.,game.charge+minf(13.,_restore_credit*.11/Balance.RESTORE))
		if aid and not guard:
			game.powers.cast(game,slot,target)
			return true
	if (guard and aspect!=2) or (kind==4 and slot==5):
		ward=game.clock+(3.8 if kind==1 else 3.)
		shield_group=kind!=1 or aspect==1
		if aspect==1 and selected>=-1:restore(selected,56. if game.profile.focus==1 else 38.)
		if kind!=1 and slot==4:
			game.powers.cast(game,slot,target)
			return true
		if kind==1:dest=source
	var bonus:float=game.watchfire.take_charge() if slot==1 else 0.
	var power:=base_hit(kind,aspect,slot)
	if take_echo(aspect,slot):
		power*=ECHO_DAMAGE
		aspect_effect(aspect,slot,launch+Vector3.RIGHT*.7,dest+Vector3.RIGHT*.55)
	var reach:float=[0.,0.,3.45,BURST_RADIUS,4.45,30.][slot]
	if aspect:
		if slot==3:reach=_burst_reach(target)
		if slot==2:reach=4.5
		if slot==5:reach=INF
	var harvested:=0
	if kind==2 and slot==4:reach=9. if aspect==SILKBLADE and game.profile.focus==1 else FORK_REACH
	for enemy in game.enemies:
		if enemy.hp<=0.:continue
		var primary:=is_same(enemy,target)
		if slot==1 and not primary:continue
		if not primary or slot==4 and kind in [0,1]:
			if enemy.node.position.distance_to(dest)>reach:continue
		var amount:=power
		if slot==2:
			if enemy.velis:game.interrupt_pearl_gaze(enemy)
			enemy.frozen=maxf(enemy.frozen,.5 if enemy.boss else (2.1 if kind in [0,1] else 1.15))
			if game.profile.focus==3:game.cooldowns[6]=0.
		if aspect==3 and slot in [1,2]:game.mark_for_shatter(enemy)
		elif uses_marks(kind) and (slot in [2,4] or kind==5 and slot==1):
			enemy.resonance=kind
			enemy.resonance_end=game.clock+RESONANCE_TIME
		if resonance_left(enemy)>0.:
			if slot==3 or (slot==5 and aspect==3):
				amount*=burst_multiplier() if slot==3 else 1.65
				harvested+=1
				var exposed:bool=aspect>0 and slot==3 and game.FallingStar.exposed_at(enemy,game.clock)
				if exposed:
					amount*=game.EXPOSED_SHATTER_MULTIPLIER
					if enemy.velis:enemy.iris_shatter_until=game.clock+game.IRIS_SHATTER_GLEAM_TIME
				if aspect==3:game.release_shatter_sigil(enemy,true,exposed)
				enemy.resonance=-1
				game.magic.star_impact(enemy.node.position,1.15)
			elif slot==1 and kind==1:amount+=16. if aspect==1 else 9.
		if aspect==REAPER and slot==5 and enemy.hp<enemy.max_hp*.35:amount*=FINISH_DAMAGE
		if kind==2 and slot==4 and not primary:game.magic.chain_strike(dest+Vector3.UP,enemy.node.position+Vector3.UP,1)
		if slot==4 and kind==0:enemy.frozen=maxf(enemy.frozen,.75)
		if slot==5 and kind==1:enemy.frozen=maxf(enemy.frozen,1.)
		if slot==5 and aspect==2:enemy.frozen=maxf(enemy.frozen,.5 if enemy.boss else 2.4)
		if slot==1 and kind==0:enemy.seed_tick=game.clock+.18
		if slot==1 and kind==4:enemy.frozen=maxf(enemy.frozen,.065)
		game.hit(enemy,amount+bonus)
	if aspect==REAPER and slot==3 and harvested>0:
		restore(-1,soul_restore(harvested))
	if aspect==2 and slot==3 and harvested>0 and selected>=-1:restore(selected,20.+minf(4.,harvested)*9.)
	# A large wave cannot fund the entire next ultimate. Apply this before
	# legendary refunds so a player's gear still grants its full benefit.
	if slot==5 and aspect:game.charge=minf(25.,game.charge)
	game.powers.cast(game,slot,target)
	return true

func tick() -> void:
	_tend()
	paths.tick(game,false)
	for e in game.enemies:
		if e.hp>0. and e.has("seed_tick") and e.seed_tick<=game.clock:
			e.erase("seed_tick")
			game.hit(e,5.)

func mitigate(points:float,ally:=false) -> float:
	if game.clock>=ward or (ally and not shield_group):return points
	return points*(PARTY_WARD if shield_group else SOLO_WARD)

func extra_heal(caster:Dictionary) -> bool:
	# Reserve a separate triage cycle for each raid healer.
	var target:=patient()
	if target== -2 or game.mending.health_fraction(game,target)>.92:return false
	var node:Node3D=game.mending.recipient(game,target)
	game.face(caster.node,caster.node.position.direction_to(node.position))
	game.animate(caster.figure,"cast")
	caster.cast=.6
	caster.wait=2.1
	game.crew.mend(game,caster,target,37.)
	if caster.healing_path==5:
		var second:=-2
		var lowest:=1.
		for i in range(-1,game.companions.size()):
			if i==target:continue
			var fraction:float=game.mending.health_fraction(game,i)
			if fraction>0. and fraction<lowest:
				second=i
				lowest=fraction
		if second!=-2:game.crew.mend(game,caster,second,16.)
	return true

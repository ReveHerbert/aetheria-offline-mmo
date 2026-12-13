extends SceneTree

class Fixture extends "res://code/realm.gd":
	func test_game():pass
	func save()->Error:return OK

const LETHAL := 1.0e8
var g
var checks := 0
var failures := 0
var attempts := 0
var first_hits := 0
var second_hits := 0

func check(cond:bool,what:String)->void:
	checks+=1
	if not cond:
		failures+=1
		if failures<=15:print("FAIL ",what)

func pulse()->void:
	g.hurt(Vector3.ZERO,LETHAL,func(_at):return true)

func portraits(ready:bool)->void:
	var ui=g.hud.fight_hud.party_frames
	ui.refresh()
	var cue:="ready" if ready else "used"
	for slot in range(-1,g.companions.size()):
		var card=ui.mend_button(slot)
		check(card.details.get("effects","").contains("Auto-revive "+cue),"portrait %d "%slot+cue)
		check(card.accessibility_description.contains("Auto-revive "+cue),"accessibility %d "%slot+cue)

func alive(size:int)->void:
	check(g.crew.revived.size()==size,"personal charge count")
	check(is_equal_approx(g.hp,g.armour*.45),"wizard restores 45%")
	check(not g.run_finished and not g.payout_granted,"continue this run")
	for a in g.companions:
		check(g.crew.revived.has(a.slot) and not a.fallen_pose,"restored pose "+str(a.slot))
		check(is_equal_approx(a.hp,a.max_hp*.45),"ally restores 45%")

func next_pack()->void:
	var leg:int=g.voyage.leg
	for e in g.enemies:g.hit(e,LETHAL)
	g._physics_process(1./60.)
	check(g.voyage.crossing,"bridge opens")
	for i in 560:
		if not g.voyage.crossing:break
		g._physics_process(1./30.)
	check(g.voyage.leg==leg+1 and not g.voyage.crossing,"cross to next pack")
	check(not g.enemies.is_empty(),"new patrol in same scene")

func next_wave()->void:
	var idx:int=g.endless.wave
	for e in g.enemies:g.hit(e,LETHAL)
	g._physics_process(1./60.)
	for i in 90:
		if g.endless.wave>idx:break
		g._physics_process(1./60.)
	check(g.endless.wave==idx+1 and g.endless.cleared==idx,"wave change")

func scenario(id:int,size:int,direct:bool,tide:bool,endless:bool=false)->void:
	g.direct_mode=direct
	if endless:g.endless.start(g,size)
	else:g.join(id,tide,size==40)
	attempts+=1
	check(g.companions.size()+1==size and g.high_tide==tide,"mode and party size")
	check(g.endless.active==endless and (endless or g.voyage.direct==direct),"route")
	check(g.crew.revived.is_empty(),"new charges on join")
	portraits(true)
	var xp:int=g.season.xp
	var stage=g.world.stage
	pulse()
	first_hits+=size
	alive(size)
	check(g.hud.notice_label.text.contains("You revived"),"your message survives simultaneous wipe")
	check(g.season.xp==xp,"no reward on first lethal")
	check(g.crew.helper<0 and not g.crew.spent,"no AI rescue consumed")
	portraits(false)
	pulse()
	alive(size)
	g.hud.open("pause")
	var grace:float=g.invulnerable
	g._physics_process(4.)
	check(g.invulnerable==grace and g.run_clock==0.,"pause holds protection")
	g.hud.close()
	g.schools.choose(g.Schools.HEALER)
	g.schools.select_path(5)
	g.schools.choose(g.Schools.ARCANE)
	check(g.crew.revived.size()==size,"school changes keep charges spent")
	g.cast(6)
	check(g.dodge_time>0. and g.invulnerable>=1.25,"dash preserves protection")
	# Grace expires on the ordinary combat clock even after a role swap.
	for i in 72:g._physics_process(1./60.)
	var before:float=g.hp
	var ally:float=g.companions.back().hp
	pulse()
	check(g.hp==before and g.companions.back().hp==ally,"grace holds to 1.2s")
	for i in 5:g._physics_process(1./60.)
	if endless:
		for i in 3:
			next_wave()
			check(g.crew.revived.size()==size,"Endless charges persist after wave "+str(i+1))
	elif not direct:
		for i in 2:
			next_pack()
			check(g.crew.revived.size()==size,"charges persist across bridge "+str(i+1))
	check(is_same(stage,g.world.stage),"same stage")
	portraits(false)
	xp=g.season.xp
	pulse()
	second_hits+=size
	check(g.hp<=0. and g.crew.revived.size()==size,"second lethal drops player")
	for a in g.companions:
		check(a.hp==0. and a.fallen_pose,"second lethal drops companion "+str(a.slot))
	g._physics_process(1./60.)
	check(g.run_finished and g.payout_granted and g.hud.page=="result","second lethal ends run")
	check(g.season.xp-xp==(0 if endless else g.season.FINISH_XP),"normal defeat reward only")
	xp=g.season.xp
	g._physics_process(1./60.)
	check(g.season.xp==xp and not g.crew.self_revive(g,-1),"no duplicate settlement or post-result revive")
	print("PVE ", "Endless" if endless else "Grand" if size==40 else "Direct" if direct else "Voyage",
		" site ",g.site," size ",size," tide ",tide," second wipe ",g.run_finished)

func manual()->void:
	g.direct_mode=true
	g.join(1)
	var a:Dictionary=g.companions[1]
	g.damage_companion(a,1.)
	check(g.crew.revived.is_empty() and a.hp>0. and a.hp<a.max_hp,"nonlethal preserves personal charge")
	g.damage_companion(a,LETHAL)
	check(g.crew.revived.size()==1 and g.crew.revived.has(1),"an ally can revive before the player")
	check(g.hud.notice_label.text.contains(a.tag+" revived"),"ally notice")
	g.schools.choose(g.Schools.HEALER)
	check(a.role=="Seer" and g.crew.revived.has(1),"Mender to Seer keeps the same charge")
	g.run_clock+=1.3
	g.damage_companion(a,LETHAL)
	check(a.hp==0. and a.fallen_pose,"ally down again")
	g.set_revive_held(true)
	check(is_same(a,g.revive_ally),"F can target the fallen ally")
	g.advance_revive(g.REVIVE_TIME)
	g.set_revive_held(false)
	check(is_equal_approx(a.hp,a.max_hp*.45) and not a.fallen_pose,"manual rescue available")
	g.damage_companion(a,LETHAL)
	check(a.hp==0. and a.fallen_pose and g.crew.revived.size()==1,"manual rescue never refunds a charge")
	g.damage_player(LETHAL)
	check(g.crew.revived.has(-1) and g.hp>0.,"player has separate charge")
	g.schools.choose(g.Schools.ARCANE)
	g.city()

func arena_probe()->void:
	for id in g.arena.FORMATS:
		g.arena.set_format(id)
		g.arena.open()
		g.arena.start()
		var team=g.arena.units
		check(g.arena.state=="battle" and g.arena.format_id()==id,"PvP mode")
		var pilot:Dictionary=team[0]
		g.arena._hurt(team[-1],pilot,LETHAL)
		g.arena._hurt(team[-1],team[1],LETHAL)
		check(pilot.hp==0. and team[1].hp==0.,"PvP has no auto-revive")
		check(not g.crew.self_revive(g,-1),"arena rejects PvE callback")
		print("PVP ",id," down ",pilot.hp," / ",team[1].hp)
		g.arena.leave()
	var modes:=[5]
	if ResourceLoader.exists("res://code/strait_routes.gd"):modes.append(10)
	for id in modes:
		if id==10:g.arena.call("battleground",true)
		else:g.arena.battleground()
		check(g.arena.crown.active and g.arena.units.size()==2*id,"battleground size")
		var team=g.arena.units
		g.arena._hurt(team[-1],team[0],LETHAL)
		g.arena._hurt(team[-1],team[1],LETHAL)
		check(team[0].hp==0. and team[1].hp==0.,"no instant PvE revive in battleground")
		for i in 359:g.arena.crown.advance(g.arena,1./60.)
		check(team[0].hp==0. and team[1].hp==0.,"normal battleground return delay")
		for i in 2:g.arena.crown.advance(g.arena,1./60.)
		check(team[0].hp==team[0].max_hp and team[1].hp==team[1].max_hp,"normal battleground respawn")
		check(g.crew.revived.is_empty(),"PvP never consumes charges")
		print("BATTLEGROUND ",id," ordinary delayed returns ",g.arena.crown.returns)
		g.arena.leave()

func retry()->void:
	var key:=InputEventKey.new()
	key.physical_keycode=KEY_R
	key.pressed=true
	g._unhandled_input(key)
	check(g.crew.revived.is_empty() and not g.run_finished and g.hud.page=="","R gives a new attempt")

func overlap()->void:
	# Restart a wiped Endless team using the player's actual key handler.
	retry()
	check(g.endless.active and g.endless.wave==1 and g.companions.size()==19,"Endless R restart")
	var lead:Dictionary=g.companions[0]
	g.damage_companion(lead,LETHAL)
	var first:int=g.enemies.size()
	g.endless.advance(g,5.1)
	g.endless.advance(g,1.)
	check(g.endless.overlap and g.enemies.size()>first,"live wave overlap")
	check(g.crew.revived.size()==1,"overlap does not refund")
	g.damage_player(LETHAL)
	for i in first:g.hit(g.enemies[i],LETHAL)
	g.endless.on_clear(g)
	check(not g.endless.overlap and g.endless.wave==2,"remaining wave takes over")
	check(g.crew.revived.size()==2,"retiring wave keeps both charges spent")
	g.run_clock+=1.3
	g.invulnerable=0.
	g.damage_companion(lead,LETHAL)
	g.damage_player(LETHAL)
	check(g.hp==0. and lead.hp==0.,"second hits after wave transition")
	pulse()
	check(g.companions[1].hp>0. and g.crew.revived.size()==20,"survivors retain own charge")
	print("Endless overlap with mixed charge usage OK")
	g.city()

func mixed()->void:
	# An unrelated mending channel should continue through a wizard's return.
	g.direct_mode=true
	g.join(3,true)
	var patient:Dictionary=g.companions[2]
	var caster:Dictionary=g.companions[1]
	g.damage_companion(patient,LETHAL)
	var before:float=patient.hp
	check(g.mending.begin(g,caster) and g.mending.target_slot==2,"Mender starts unrelated spell")
	g.damage_player(LETHAL)
	check(is_instance_valid(g.magic.mend_thread),"unrelated healing beam preserved")
	g.mending.advance(g,caster,false,.81)
	check(patient.hp>before,"unrelated spell lands")
	g.run_clock+=1.3
	g.invulnerable=0.
	pulse()
	check(g.hp==0. and patient.hp==0.,"mixed first and second lethal hits")
	check(g.crew.revived.size()==5 and caster.hp>0.,"remaining teammates auto-revive on their first hits")
	g.crew.plan_rescue(g)
	check(g.crew.helper>=0,"separate crew rescue can assist fallen survivors")
	g.run_clock+=1.3
	pulse()
	g._physics_process(1./60.)
	check(g.run_finished,"mixed wipe ends run")
	retry()
	check(g.high_tide and g.site==3 and g.voyage.direct,"R preserves route")
	pulse()
	alive(5)
	print("Mixed lethal hits, channel and High Tide restart OK")

func _initialize()->void:
	call_deferred("_probe")

func _probe()->void:
	if not "--qa" in OS.get_cmdline_user_args() or not OS.get_user_data_dir().replace("\\","/").contains("/probe-"):
		printerr("Need isolated test profile")
		quit(2)
		return
	g=Fixture.new()
	root.add_child(g)
	g.set_physics_process(false)
	check(g.QA and g.town and not g.crew.self_revive(g,-1),"hub rejects PvE charge")
	arena_probe()
	manual()
	scenario(0,5,true,false)
	scenario(18,5,true,true)
	scenario(9,5,false,true)
	scenario(14,20,true,true)
	scenario(17,20,false,false)
	scenario(10,40,true,false)
	scenario(14,40,true,true)
	scenario(9,5,false,false,true)
	scenario(9,20,false,false,true)
	overlap()
	mixed()
	g.city()
	check(not FileAccess.file_exists(g.save_path),"no save")
	g.queue_free()
	await process_frame
	await process_frame
	print("REVIVES ", "OK" if failures==0 else "FAIL", " checks=",checks," attempts=",attempts,
		" first=",first_hits," second=",second_hits," failures=",failures)
	quit(0 if failures==0 else 1)

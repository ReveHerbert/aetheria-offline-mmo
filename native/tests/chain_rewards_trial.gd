extends RefCounted

var t
var game
var keys
var balance := 0

func control(id: String) -> Control:
	if not is_instance_valid(game.hud.modal): return null
	return game.hud.modal.find_child(id,true,false) as Control

func caption(id: String) -> String:
	var field := control(id) as Label
	t.check(field != null and field.is_visible_in_tree(),"Visible field " + id)
	return field.text if field != null else ""

func check_entry(site: int, tide: bool) -> void:
	t.check(not game.town and game.site == site and game.high_tide == tide and game.chamber == 0
			and game.hud.page == "" and not game.run_finished and game.run_clock == 0.
			and game.hp == 320. and game.companions.size() == (19 if site>=10 else 4) and not game.enemies.is_empty(),
			"Enter expedition %d, High Tide %s, with a fresh party" % [site,tide])
	var menders := []
	var actors := {}
	var names := {}
	for index in game.companions.size():
		var ally:Dictionary=game.companions[index]
		if ally.role=="Mender":menders.append(ally.slot)
		actors[ally.node.get_instance_id()]=true
		names[ally.tag]=true
		t.check(ally.slot==index and ally.hp==ally.max_hp and ally.node.is_inside_tree(),"Queue fills living party slot %d"%index)
	t.check(actors.size()==game.companions.size() and names.size()==actors.size(),"Every new party slot has a distinct actor and name")
	t.check(menders==([1,6,11,16] if site>=10 else [1]),"One Mender per group on entering route %d"%site)
	t.check(game.profile.spellings == balance,"Changing expeditions preserves the purse")

func seals() -> void:
	# Belfry room two has a Serpent, Medusa and Warden. Stagger their
	# casts at separate footing positions so all three patterns stay legible.
	var enemies: Array = game.enemies
	if enemies.map(func(e): return e.kind) != ["S","J","C"]:
		t.check(false,"Belfry second chamber has the three normal casters")
		return
	var perches := [Vector3(-4.6,0,-1.15),Vector3(-.2,0,-4.05),Vector3(4.5,0,-.8)]
	var targets := [Vector3(-3.45,0,1.55),Vector3(.1,0,-1.95),Vector3(3.55,0,1.55)]
	var party := [Vector3(4.65,0,2.4),Vector3(-2.2,0,3.8),Vector3(2.6,0,3.6),Vector3(-5.4,0,1.85)]
	for ally in game.companions: ally.node.position = party[ally.slot]
	for i in enemies.size():
		enemies[i].node.position = perches[i]
		enemies[i].cast = 1.
		game.face(enemies[i].node, targets[i]-perches[i])
	for i in enemies.size():
		game.player.position = targets[i]
		game.telegraph(enemies[i])
		t.step(6)
	game.player.position = Vector3(0,0,1.25)
	game.world.distance = 14.
	game.world.follow(game.player.position,1.,false)
	keys.motion(t.get_viewport().get_visible_rect().get_center())
	keys.press_key(KEY_TAB)
	keys.press_key(KEY_2)
	t.step(12)
	keys.press_key(KEY_4)
	t.step(3)
	game.hud.refresh(0.)
	game.target_plate.refresh()
	var patterns := {}
	for hazard in game.hazards:
		var seal = hazard.marker
		if hazard.kind=="shards":
			var expected := 2 if hazard.pos.is_equal_approx(targets[1]) else 1
			t.check(seal.neighbors.size()==expected,"Shard Fan joins only disks touching this rim")
		else:
			t.check(seal.neighbors.is_empty(),"Unrelated casts keep their own boundaries")
		t.check(hazard.left > 0. and hazard.left < hazard.max and is_instance_valid(seal)
				and seal.is_visible_in_tree() and seal.get_script() == preload("res://code/encounter_seal.gd")
				and seal.marks.size() == 1 and seal.marks[0].is_visible_in_tree(),
				"A live ground seal telegraphs " + hazard.kind)
		patterns[hazard.kind] = patterns.get(hazard.kind,0)+1
	t.check(patterns == {"undertow":1,"shards":3,"claw":1},"Five marks show three simultaneous attacks")
	t.check(game.cooldowns[2] > 0. and game.cooldowns[4] > 0.,"Frostbind and Chain Lightning answer the seals")
	await t.snap("Seals")

func victory(next_id: int, show_seals := false) -> void:
	var site: int = game.site
	var tide: bool = game.high_tide
	var prior := int(game.profile.clears.get(str(site),0))
	var tides := int(game.tide_record(site).clears)
	for room in game.route().rooms.size():
		t.check(game.chamber == room and not game.run_finished and not game.enemies.is_empty(),
				"Reached chamber %d in %s" % [room+1,game.route().name])
		for ally in game.companions: ally.wait = 120.
		for foe in game.enemies: foe.wait = 120.
		if show_seals and room == 1: await seals()
		elif site == 10 and not tide:
			keys.press_key(KEY_1)
			t.step(420+room*155)
		else: t.step(12)
		for foe in game.enemies: game.hit(foe,foe.hp)
		t.step(1)
		t.check(game.end_clock > 0. and game.profile.spellings == balance,"No payout before the chamber exit")
		for tick in 75:
			t.step(1)
			if game.chamber != room or game.run_finished: break
		if room+1 < game.route().rooms.size():
			t.check(game.chamber == room+1 and game.profile.spellings == balance,"Intermediate chambers pay nothing")
	balance += 500
	await keys.settle()
	t.check(game.hud.page == "result" and game.run_finished and game.hp > 0.
			and game.passage_report().rows.all(func(row): return row.state == "cleared"),
			"Every chamber including the last is credited")
	t.check(int(game.profile.clears.get(str(site),0)) == prior+int(not tide)
			and game.tide_record(site).clears == tides+int(tide),"Exactly one clear in the correct difficulty")
	t.check(game.profile.spellings == balance and caption("ResultSpellings") == "+500 Spellings    ·    Balance  %d" % balance,
			"The result awards exactly 500 and shows the updated balance")
	t.check(caption("ResultDestination") == game.route().name and caption("ResultOutcome") ==
			("High Tide cleared" if tide else "Expedition complete"),"The victory names its destination and difficulty")
	var button := control("NextExpedition") as Button
	t.check(game.next_expedition() == next_id,"Successor stays within the eligible category")
	if next_id < 0:
		t.check(button == null,"No successor button when this is the only unlocked High Tide")
		keys.press_key(KEY_N)
		t.check(game.hud.page == "result" and game.site == site,"N never requeues the sole unlocked expedition")
	else:
		var category := "raid" if site >= 10 else "dungeon"
		t.check(button != null and button.is_visible_in_tree() and button.text == "Next %s    N" % category
				and button.tooltip_text.begins_with(game.routes[next_id].name),"Next action previews the correct " + category)

func reopen(capture := false) -> void:
	var before: Dictionary = game.profile.duplicate(true)
	var report: Dictionary = game.passage_report()
	keys.press_key(KEY_J)
	await keys.settle()
	var journal = control("ExpeditionJournal")
	t.check(game.hud.page == "finder" and journal != null and journal.selected_id == game.site
			and journal.selected_high_tide == game.high_tide,"J preserves the finished route and difficulty")
	t.check(caption("SpellingsBalance") == "%d Spellings" % balance,"Journal balance matches the receipt")
	if capture: await t.snap("Spellings-Journal")
	keys.press_key(KEY_ESCAPE)
	await keys.settle()
	t.step(90)
	t.check(game.hud.page == "result" and game.profile == before and game.passage_report() == report
			and game.profile.spellings == balance,"Reopening the result neither repays the party nor changes splits")

func defeat_and_retry() -> void:
	var site: int = game.site
	var tide: bool = game.high_tide
	var before: Dictionary = game.profile.duplicate(true)
	game.damage_player(game.hp)
	t.step(1)
	await keys.settle()
	t.check(game.run_finished and game.hud.page == "result" and game.hp == 0. and control("ResultSpellings") == null
			and control("NextExpedition") == null,"Defeat offers retry without a payout or next action")
	keys.press_key(KEY_N)
	t.check(game.hud.page == "result" and game.site == site and game.profile == before,"N cannot skip a defeat")
	await reopen()
	keys.press_key(KEY_R)
	check_entry(site,tide)

func reload_receipt() -> void:
	var capture: String = t.capture_path("Spellings")
	if capture.is_empty(): return
	if not game.QA or game.save_path.begins_with("user://") or game.save_path != capture.get_base_dir().path_join("disposable-native-test.cfg"):
		t.check(false,"Reload requires an isolated capture profile")
		return
	# No manual save here. A missing automatic save at victory must fail.
	var clears: Dictionary = game.profile.clears.duplicate(true)
	var tides: Dictionary = game.profile.tide_records.duplicate(true)
	game.profile.spellings = 0
	game.profile.clears = {}
	game.profile.tide_records = {}
	game.load_profile()
	t.check(game.profile.spellings == balance and game.profile.clears == clears and game.profile.tide_records == tides,
			"Automatic victory save restores the balance and both kinds of clear")

func run(trial,layout_trial) -> void:
	t = trial
	keys = layout_trial
	game = trial.g
	var physics: bool = game.is_physics_processing()
	var zoom: float = game.world.distance
	game.set_physics_process(false)
	balance = game.profile.spellings
	t.check(balance == 0 and game.profile.clears.is_empty(),"A fresh test profile starts without credits or unlocks")
	game.join(9)
	await victory(0)
	keys.press_key(KEY_N)
	check_entry(0,false)
	await defeat_and_retry()
	await victory(1,true)
	keys.press_key(KEY_N)
	check_entry(1,false)
	game.join(0,true)
	check_entry(0,true)
	await victory(9)
	keys.press_key(KEY_N)
	check_entry(9,true)
	await defeat_and_retry()
	game.join(17)
	await victory(10)
	keys.press_key(KEY_N)
	check_entry(10,false)
	game.join(17,true)
	check_entry(17,true)
	await victory(-1)
	await reopen()
	game.join(10)
	await victory(11)
	await trial.snap("Spellings")
	await reopen(true)
	await reopen()
	reload_receipt()
	keys.press_key(KEY_R)
	check_entry(10,false)
	game.join(10,true)
	check_entry(10,true)
	await victory(17)
	keys.press_key(KEY_N)
	check_entry(17,true)
	reload_receipt()
	game.world.distance = zoom
	game.city()
	game.hud.refresh(0.)
	game.set_physics_process(physics)

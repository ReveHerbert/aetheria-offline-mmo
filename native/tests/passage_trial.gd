extends RefCounted

const Journal = preload("res://code/expedition_journal.gd")
var trial
var game
var input
var report := {}

func _init(harness, viewport_input) -> void:
	trial = harness
	game = harness.g
	input = viewport_input

func control(id: String) -> Control:
	if not is_instance_valid(game.hud.modal): return null
	return game.hud.modal.find_child(id,true,false) as Control

func press_button(id: String) -> bool:
	return input.click_control(game.hud.modal,id)

func read_label(root: Control, id: String) -> String:
	var label: Label = root.find_child(id,true,false) if root != null else null
	trial.check(is_instance_valid(label) and label.is_visible_in_tree(),"Visible debrief label "+id)
	return label.text if is_instance_valid(label) else ""

func wait_in_combat(ticks: int) -> void:
	# Keep the time of the lethal hit reproducible while exercising the normal
	# 3D spell, actor and combat updates, including the end-of-room transition.
	for ally in game.companions: ally.wait = 120.
	for foe in game.enemies: foe.wait = 120.
	input.press_key(KEY_1)
	trial.step(ticks)

func finish_room(ticks: int) -> void:
	var chamber: int = game.chamber
	wait_in_combat(ticks-1)
	for foe in game.enemies: game.hit(foe,foe.max_hp)
	for frame in 90:
		trial.step(1)
		if game.chamber != chamber or game.run_finished: return
	trial.check(false,"Last hit advances chamber %d or opens the debrief"%(chamber+1))

func clear_expedition(site: int, high_tide: bool, ticks: Array) -> Dictionary:
	game.join(site,high_tide)
	trial.check(not game.town and game.site == site and game.high_tide == high_tide,"Enter timed expedition %d"%site)
	for count in ticks: finish_room(count)
	trial.check(game.run_finished and game.hud.page == "result" and game.hp > 0.,"Timed expedition reaches its victory debrief")
	var result: Dictionary = game.passage_report()
	trial.check(result.rows.size() == ticks.size(),"One timing for each authored chamber")
	var frames := 0
	var last_ms := 0
	for i in mini(result.rows.size(),ticks.size()):
		frames += int(ticks[i])
		var ms := roundi(frames*1000./60.)
		var row: Dictionary = result.rows[i]
		trial.check(row.index == i and row.state == "cleared" and not String(row.name).is_empty()
				and row.cumulative_ms == ms and row.duration_ms == ms-last_ms,
				"%s chamber %d timed to %d ms, excluding its transition" % [game.route().name,i+1,ms])
		last_ms = ms
	trial.check(result.elapsed_ms == last_ms,"Final time matches the sum of the completed chambers")
	return result

func inspect_rows(result: Dictionary) -> void:
	var bounds: Rect2 = trial.get_viewport().get_visible_rect()
	for i in result.rows.size():
		var row: Dictionary = result.rows[i]
		var line := control("ResultSplit%d"%(i+1))
		trial.check(is_instance_valid(line),"Rendered chamber %d"%(i+1))
		if not is_instance_valid(line): continue
		var state: String = {"cleared":"Cleared","fallen":"Fallen","pending":"Unreached"}[row.state]
		trial.check(read_label(line,"RoomState") == state,"Chamber %d shows %s"%[i+1,state])
		var room_name := read_label(line,"RoomName")
		trial.check(String(row.name) in room_name,"Chamber %d identifies its opponents"%(i+1))
		var elapsed := read_label(line,"RoomTime")
		trial.check(elapsed == (Journal.format_clear_time(row.duration_ms) if row.duration_ms > 0 else "—"),"Rendered attempt time for chamber %d"%(i+1))
		var best := read_label(line,"RoomBest")
		trial.check(best == (Journal.format_clear_time(row.previous_duration_ms) if row.previous_duration_ms > 0 else "—"),"Rendered previous time for chamber %d"%(i+1))
		trial.check(bounds.encloses(line.get_global_rect()),"Chamber %d fits the viewport"%(i+1))
	trial.check(control("ResultSplit%d"%(result.rows.size()+1)) == null,"No placeholder chamber appears beyond the route")
	trial.check(read_label(game.hud.modal,"ResultRunTime") == Journal.format_clear_time(result.elapsed_ms),"Attempt time shown in the debrief")
	for id in ["ReturnToLysmer","ResultJournal","RetryExpedition"]:
		var button := control(id) as Button
		trial.check(button != null and button.is_visible_in_tree() and bounds.encloses(button.get_global_rect()),"Reachable action "+id)

func check_party(site: int, high_tide: bool) -> void:
	var roles := []
	for ally in game.companions:
		roles.append(ally.role)
		trial.check(is_instance_valid(ally.node) and ally.node.is_inside_tree() and ally.hp == ally.max_hp,"Living native party actor "+ally.role)
	trial.check(not game.town and game.hud.page == "" and game.site == site and game.chamber == 0
			and game.high_tide == high_tide and game.hp == 320. and roles.slice(0,4)==Array(game.ROLES)
			and roles.size()==(19 if site>=10 else 4) and roles.count("Mender")== (4 if site>=10 else 1),
			"Instant queue spawns the complete party and one Mender per group at the selected entrance")
	report["queued_roles"] = roles

func standard_runs() -> void:
	var baseline := clear_expedition(0,false,[600,540,720])
	trial.check(baseline.new_best and baseline.previous_best_ms == 0 and baseline.best_ms == 31000,
			"The first Standard victory establishes a best without a previous time")
	var faster := clear_expedition(0,false,[540,600,480])
	trial.check(faster.new_best and faster.previous_best_ms == 31000 and faster.best_ms == 27000,
			"A faster Standard victory keeps the previous best for comparison")
	var previous_rooms := []
	for row in faster.rows: previous_rooms.append(row.previous_duration_ms)
	trial.check(previous_rooms == [10000,9000,12000],"Previous splits all come from the same complete run")
	await input.settle()
	inspect_rows(faster)
	trial.check(read_label(game.hud.modal,"ResultComparison") == "0:04.00 faster","The debrief shows the magnitude and direction of the improvement")
	await trial.snap("Passage-Clear")
	report["standard_clear"] = faster
	var slower := clear_expedition(0,false,[480,720,540])
	trial.check(not slower.new_best and slower.best_ms == 27000 and slower.previous_best_ms == 27000
			and int(game.profile.clears["0"]) == 3,"A slower clear increments victories without replacing the best")
	var ties := clear_expedition(0,false,[600,480,540])
	trial.check(not ties.new_best and ties.best_ms == 27000 and int(game.profile.clears["0"]) == 4,
			"An exact tie increments victories and preserves the earlier room breakdown")
	var saved: Array = game.profile.passage_records["0"]["normal"].cumulative_ms
	trial.check(saved == [9000,19000,27000],"Slower runs and ties never install their individual chamber times")
	game.join(0)
	finish_room(600)
	wait_in_combat(299)
	game.damage_player(10000.)
	trial.step(1)
	var defeat: Dictionary = game.passage_report()
	trial.check(game.hud.page == "result" and game.hp <= 0. and not defeat.new_best
			and defeat.elapsed_ms == 15000 and defeat.previous_best_ms == 27000 and defeat.best_ms == 27000,
			"A wipe freezes the attempt clock without awarding a best")
	trial.check(defeat.rows.size() == 3,"Defeat lists every authored chamber")
	if defeat.rows.size() == 3:
		trial.check(defeat.rows[0].state == "cleared" and defeat.rows[0].duration_ms == 10000
				and defeat.rows[1].state == "fallen" and defeat.rows[1].duration_ms == 5000
				and defeat.rows[2].state == "pending" and defeat.rows[2].duration_ms == 0,
				"The wipe distinguishes completed, fallen and unreached chambers")
		trial.check([defeat.rows[0].previous_duration_ms,defeat.rows[1].previous_duration_ms,
				defeat.rows[2].previous_duration_ms] == [9000,10000,0],
				"The wipe only compares chambers that the party reached")
	trial.check(int(game.profile.clears["0"]) == 4 and game.passage_best_ms(0,false) == 27000
			and game.passage_best_ms(0,true) == 0 and game.passage_best_ms(1,false) == 0,
			"Wipes grant no rewards and route records are isolated by destination and mode")
	await input.settle()
	inspect_rows(defeat)
	await trial.snap("Passage-Defeat")
	report["standard_wipe"] = defeat

func journal_navigation() -> void:
	var before: Dictionary = game.profile.duplicate(true)
	var snapshot: Dictionary = game.passage_report().duplicate(true)
	var return_button := control("ReturnToLysmer")
	trial.check(is_instance_valid(return_button) and return_button.has_focus(),"A new debrief focuses Return to Lysmer")
	input.press_key(KEY_TAB)
	var journal_button := control("ResultJournal")
	trial.check(journal_button != null and journal_button.has_focus(),"Tab reaches the Expedition Journal")
	input.press_key(KEY_ENTER)
	await input.settle()
	var journal = control("ExpeditionJournal")
	trial.check(game.hud.page == "finder" and journal != null,"Enter opens the journal from the result")
	if journal == null: return
	trial.check(journal.selected_id == 0 and not journal.selected_high_tide,"Journal initially previews the completed destination and mode")
	input.press_key(KEY_ESCAPE)
	await input.settle()
	journal_button = control("ResultJournal")
	trial.check(game.hud.page == "result" and journal_button != null and journal_button.has_focus(),
			"Escape from the journal restores the completed result and the original action")
	input.press_key(KEY_J)
	await input.settle()
	if not press_button("CloseJournal"): return
	await input.settle()
	trial.check(game.hud.page == "result","The mouse close action also returns to the debrief")
	trial.step(90)
	trial.check(game.profile == before and game.passage_report() == snapshot,"Repeated debrief visits neither age the clock nor change rewards")
	if not press_button("ResultJournal"): return
	await input.settle()
	journal = control("ExpeditionJournal")
	var list := control("Destinations") as ItemList
	if journal == null or list == null:
		trial.check(false,"Mouse opens the expedition list from the debrief")
		return
	input.click(list.get_global_transform_with_canvas()*list.get_item_rect(1).get_center())
	await input.settle()
	trial.check(journal.selected_id == 1 and not journal.selected_high_tide,"Clicking Glasswater Vault changes the queued destination")
	await trial.snap("Passage-Journal")
	if not press_button("EnterExpedition"): return
	await input.settle()
	check_party(1,false)
	game.city()
	input.press_key(KEY_J)
	await input.settle()
	trial.check(game.hud.page == "finder","J opens the expedition journal from Lysmer")
	input.press_key(KEY_ESCAPE)
	await input.settle()
	trial.check(game.town and game.hud.page.is_empty(),"Closing the harbor journal returns to the capital")

func write_fixture(values: Dictionary) -> void:
	var file := ConfigFile.new()
	for key in values: file.set_value("wizard",key,values[key])
	trial.check(file.save(game.save_path) == OK,"Isolated profile fixture written")
	game.load_profile()

func challenge_runs() -> void:
	# This is an actual pre-split profile. The old format knew only a High Tide
	# victory count and its fastest total, and could never supply room times.
	write_fixture({"clears":{"17":1},"tide_records":{"17":{"clears":2,"best_ms":25000}}})
	trial.check(game.passage_best_ms(17,true) == 25000 and game.passage_best_ms(17,false) == 0,
			"An old High Tide record survives without inventing a Standard time")
	var slower := clear_expedition(17,true,[1680])
	trial.check(not slower.new_best and slower.best_ms == 25000 and slower.rows[0].previous_duration_ms == 0
			and game.tide_record(17).clears == 3,"Slower legacy clear preserves the old total and unknown split")
	# Pre-split saves included the exit delay. Removing that delay must never
	# grant a new record to an otherwise slower run.
	var borderline := clear_expedition(17,true,[1470])
	trial.check(borderline.legacy_reference and borderline.elapsed_ms == 24500 and borderline.comparison_ms >= 25000
			and not borderline.new_best and borderline.best_ms == 25000 and game.tide_record(17).clears == 4,
			"A legacy total is beaten only when the old clock would also have recorded an improvement")
	await input.settle()
	inspect_rows(borderline)
	trial.check("slower" in read_label(game.hud.modal,"ResultComparison"),"The legacy comparison labels a slower run on the original clock")
	input.press_key(KEY_J)
	await input.settle()
	var journal = control("ExpeditionJournal")
	trial.check(journal != null and journal.selected_id == 17 and journal.selected_high_tide,
			"Opening the result journal from High Tide keeps the raid and its mode selected")
	input.press_key(KEY_ESCAPE)
	await input.settle()
	if not press_button("RetryExpedition"): return
	await input.settle()
	check_party(17,true)
	# Queue retry opens a live raid. Reuse its first chamber directly.
	finish_room(1200)
	var improved: Dictionary = game.passage_report()
	trial.check(improved.new_best and improved.best_ms == 20000 and improved.previous_best_ms == 25000
			and improved.rows[0].previous_duration_ms == 0,"Beating a legacy total installs the first known breakdown")
	var saved: Dictionary = game.profile.passage_records.duplicate(true)
	game.profile.passage_records = {}
	game.load_profile()
	trial.check(game.profile.passage_records == saved and game.tide_record(17).clears == 5,
			"A fresh disk read restores the verified breakdown")
	var quicker := clear_expedition(17,true,[1140])
	trial.check(quicker.previous_best_ms == 20000 and quicker.best_ms == 19000
			and quicker.rows[0].previous_duration_ms == 20000 and game.tide_record(17).clears == 6,
			"An improved one-boss High Tide raid compares against the last complete route")
	await input.settle()
	inspect_rows(quicker)
	trial.check(read_label(game.hud.modal,"ResultClears") == "6","High Tide shows the actual victory count")
	await trial.snap("Passage-Challenge")
	report["legacy_best_ms"] = 25000
	report["legacy_boundary_ms"] = borderline.comparison_ms
	report["single_boss_high_tide"] = quicker
	if press_button("ReturnToLysmer"):
		await input.settle()
		trial.check(game.town and game.hud.page.is_empty() and not game.high_tide,"Return to Lysmer leaves the High Tide raid")

func malformed_profiles() -> void:
	var source: Dictionary = game.profile.passage_records.get("17",{}).get("high_tide",{}).duplicate(true)
	if source.is_empty():
		trial.check(false,"The prior live raid supplies a valid record for corruption tests")
		return
	var corrupt: Dictionary = source.duplicate(true)
	corrupt.cumulative_ms = [-1]
	write_fixture({"tide_records":{"17":{"clears":5,"best_ms":19000}},
			"passage_records":{"0":"broken","1":{"normal":{"rooms":[],"cumulative_ms":[30,10]}},
			"2":{"high_tide":source},"17":{"normal":corrupt,"high_tide":source}}})
	trial.check(game.passage_best_ms(0,false) == 0 and game.passage_best_ms(1,false) == 0
			and game.passage_best_ms(2,true) == 0 and game.passage_best_ms(17,false) == 0
			and game.passage_best_ms(17,true) == 19000,"Invalid entries are isolated from the valid raid record")
	var repaired: Dictionary = game.profile.passage_records
	trial.check(repaired.has("17") and not repaired["17"].has("normal") and repaired["17"].has("high_tide"),
			"Malformed Standard timing cannot contaminate the High Tide entry on the same route")
	write_fixture({"passage_records":"old invalid field","tide_records":{"17":{"clears":5,"best_ms":19000}}})
	trial.check(game.profile.passage_records.is_empty() and game.passage_best_ms(17,true) == 19000,
			"Malformed timing storage falls back to the legacy High Tide total")
	write_fixture({"clears":{"0":3,"1":[],"100":1},"tide_records":{"0":"broken","17":{"clears":6,"best_ms":19000}},
			"passage_records":{"17":{"high_tide":source}}})
	trial.check(game.profile.clears == {"0":3} and game.can_enter_high_tide(0) and not game.can_enter_high_tide(1)
			and game.tide_record(0).clears == 0 and game.tide_record(17).clears == 6 and game.owns("equipment",3),
			"Damaged legacy counts preserve valid victories and earned equipment")
	write_fixture({"clears":"invalid","tide_records":[0,1],"passage_records":null})
	trial.check(game.profile.clears.is_empty() and game.profile.tide_records.is_empty()
			and game.profile.passage_records.is_empty() and not game.can_enter_high_tide(0),
			"An invalid legacy profile opens as a usable Wizard without fabricated wins")

func run() -> void:
	var physics: bool = game.is_physics_processing()
	var old_profile: Dictionary = game.profile.duplicate(true)
	var old_path: String = game.save_path
	var zoom: float = game.world.distance
	report = {}
	# The focused and full regressions can run in parallel on separate checkouts.
	# Their fixtures never use the live Wizard save or each other's capture file.
	var fixture_root := ProjectSettings.globalize_path(old_path.get_base_dir())
	if DirAccess.make_dir_recursive_absolute(fixture_root) != OK:
		trial.check(false,"Unable to create the requested passage capture directory: "+fixture_root)
		return
	game.set_physics_process(false)
	game.save_path = fixture_root.path_join("disposable-passage-%s.cfg"%OS.get_process_id())
	game.profile.hero_name = "Aster"
	game.profile.look = 0
	game.profile.focus = 0
	game.profile.clears = {}
	game.profile.tide_records = {}
	game.profile.passage_records = {}
	game.profile.hud_scale = 1
	game.profile.hud_layout = {}
	game.hud.fight_hud.set_layout({})
	game.hud.apply_combat_scale()
	await standard_runs()
	await journal_navigation()
	await challenge_runs()
	malformed_profiles()
	if FileAccess.file_exists(game.save_path):
		trial.check(DirAccess.remove_absolute(game.save_path) == OK,"Remove only the isolated passage fixture")
	game.save_path = old_path
	game.profile = old_profile
	game.hud.fight_hud.set_layout(old_profile.hud_layout)
	game.hud.apply_combat_scale()
	game.world.distance = zoom
	game.city()
	game.set_physics_process(physics)

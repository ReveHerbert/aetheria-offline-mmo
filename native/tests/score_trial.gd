extends RefCounted

const CHOIR := 3
const TITLES := {"B":"White Breath", "T":"Echoing Bell", "W":"Winter Tide", "K":"Breaking Shell",
		"U":"Undertow", "O":"Starburst", "F":"Shard Fan", "X":"Falling Choir", "I":"Whiteout", "G":"Pearl Gaze"}

var trial
var game
var input
var combat
var report := {}

func _init(harness, controls) -> void:
	trial = harness
	game = trial.g
	input = controls
	combat = game.hud.fight_hud

func walk_to(point: Vector3) -> void:
	input.click(game.world.camera.unproject_position(game.bound(point)))

func capture_state(label: String) -> void:
	game.target_plate.refresh()
	game.hud.refresh(0.)
	await trial.snap(label)

func organ_voice(code: String, pitch: float) -> void:
	var audio = game.organ_voice
	trial.check(is_instance_valid(audio) and is_same(audio.stream,game.sfx.get("tidal_organ")) and
			is_equal_approx(audio.pitch_scale,pitch),"%s sounds the installed organ sample at its own pitch" % code)

func carving(boss: Dictionary, instrument) -> void:
	var panel := instrument.get_node_or_null("CarvedFront") as MeshInstance3D
	trial.check(is_instance_valid(panel) and panel.is_visible_in_tree(),"The ceremonial front is visible on the actual organ")
	if not is_instance_valid(panel):return
	var metal := panel.material_override as StandardMaterial3D
	trial.check(is_instance_valid(metal) and metal.normal_enabled and is_instance_valid(metal.albedo_texture)
			and metal.albedo_texture.resource_path=="res://art/tidal_frieze.webp" and is_instance_valid(metal.normal_texture)
			and metal.normal_texture.resource_path=="res://art/tidal_frieze_normal.png",
			"The carving carries the original embossed-dragon albedo and normal relief")
	var eye: Camera3D = game.world.camera
	var departure: Vector3 = game.player.position
	var lookout := Vector3(-2.,0.,-2.55)
	walk_to(lookout)
	var pixel := eye.unproject_position(lookout)
	for turn in 7:
		input.mouse(pixel,true,MOUSE_BUTTON_WHEEL_UP)
		input.mouse(pixel,false,MOUSE_BUTTON_WHEEL_UP)
	trial.step(32)
	trial.check(departure.distance_to(game.player.position)>1. and game.player.position.distance_to(lookout)<.19
			and is_equal_approx(game.world.distance,14.9),"The close view is reachable by left-click and seven normal mouse-wheel steps")
	var bounds := panel.get_aabb()
	var framed := true
	for corner in 8:
		framed = framed and eye.is_position_in_frustum(panel.to_global(bounds.get_endpoint(corner)))
	trial.check(framed and eye.is_position_in_frustum(boss.node.global_position+Vector3.UP) and boss.hp>0.
			and eye.is_position_in_frustum(game.player.global_position+Vector3.UP) and game.hud.fight_hud.visible
			and game.hud.page=="" and game.world.camera.is_current(),
			"The whole carving, the living serpent and the Wizard share the unhidden combat view")
	await capture_state("Organ-Carving")

func choir_refrain(boss: Dictionary, instrument) -> void:
	# Reposition by a normal movement click while the boss prepares the next
	# cast. The camera remains the player's standard oblique gameplay camera.
	game.world.distance = 24.
	walk_to(Vector3(-.35,0.,-2.0))
	for tick in 160:
		trial.step(1)
		if not game.hazards.is_empty():break
	var response: Dictionary = game.encounter_response(boss)
	trial.check(response.get("kind")=="choir" and game.hazards.size()==5 and instrument.active_bank==3,
			"One organ rank voices Falling Choir while separate warnings mark all five party members")
	if response.get("kind")!="choir":return
	organ_voice("Falling Choir",1.49831)
	trial.step(12)
	var camera: Camera3D = game.world.camera
	for index in 4:
		var chest: Node3D = instrument.get_node("WindChest%d" % (index+1))
		trial.check(camera.is_position_in_frustum(chest.global_position+Vector3.UP) and chest.global_position.z < -5.0,
				"Wind chest %d is behind the court and visible from the Wizard's camera" % (index+1))
	trial.check(camera.is_position_in_frustum(boss.node.global_position+Vector3.UP),"Ithren shares the shot with the organ")
	trial.check(instrument.valves.size()==4 and instrument.valves.all(func(batch): return batch.instance_count==5),
			"Four distinct wind chests each carry five physical shutters")
	await capture_state("Tidal-Organ")
	report["instrument"] = {"ranks":instrument.valves.size(),"choir_circles":game.hazards.size(),
			"choir_pitch_ratio":1.49831,"choir_rank":instrument.active_bank+1}
	await carving(boss,instrument)
	game.hazards.clear()
	game.magic.clear()
	for note in [["K",0,1,1.12246],["F",0,2,1.33484],["T",1,2,2.0]]:
		boss.phase = note[1]
		boss.cycle = note[2]
		game.telegraph(boss)
		organ_voice(note[0],note[3])
		game.hazards.clear()
		game.magic.clear()

func set_score_context(boss: Dictionary, site: int, chamber: int) -> void:
	game.site = site
	game.chamber = chamber
	var tag: String = game.room().get("name","")
	boss.bell_diver = site == 0 and tag == "The Bell Diver"
	boss.velis = site == 1 and tag == "Velis, Unblinking"
	boss.harrow = site == 2 and tag == "Harrow of the Stair"
	boss.vaelora = site == 17

func score_book(boss: Dictionary) -> void:
	# The actual authored routes share a single resident actor here. Getting a
	# preview must never advance a cycle, reset a phase, or create a hazard.
	var cases := 0
	var seen := {}
	var old_gaze: int = boss.get("gaze_phase",-1)
	for id in game.routes.size():
		for room_index in game.routes[id].rooms.size():
			var room: Dictionary = game.routes[id].rooms[room_index]
			if not room.has("name"): continue
			set_score_context(boss,id,room_index)
			for phase in (3 if boss.vaelora else 2):
				boss.phase = phase
				boss.hp = boss.max_hp * [1.,.44,.24][phase]
				boss.gaze_phase = phase
				var notes: String = room.score if phase == 0 else room.last
				if boss.vaelora and phase == 1: notes = "WBU"
				if boss.velis: notes = "G" + notes
				if boss.harrow: notes = "I" + notes
				for beat in range(notes.length()+1):
					boss.cycle = beat
					var code := notes.substr(beat % notes.length(),1)
					var title: String = "First Toll" if code == "T" and boss.bell_diver else TITLES[code]
					var forecast: Dictionary = game.encounter_forecast(boss)
					trial.check(forecast.get("code")==code and forecast.get("name")==title and boss.cycle==beat,
							"Forecast matches %s phase %d beat %d (%s)" % [room.name,phase+1,beat,title])
					seen[code] = true
					cases += 1
				if boss.velis:
					boss.cycle = 2
					boss.gaze_phase = phase - 1
					var first: Dictionary = game.encounter_forecast(boss)
					trial.check(first.get("code")=="G" and boss.cycle==2 and boss.gaze_phase==phase-1,
							"The next phase opens with Pearl Gaze without a preview changing the encounter")
	trial.check(seen.size()==TITLES.size() and game.hazards.is_empty(),"All ten attack codes were forecast without scheduling an attack")
	report["authored_predictions"] = cases
	report["attack_codes"] = seen.keys()
	set_score_context(boss,CHOIR,game.routes[CHOIR].rooms.size()-1)
	boss.phase = 0
	boss.gaze_phase = old_gaze
	boss.hp = boss.max_hp
	boss.cycle = 0

func threat_shapes(boss: Dictionary) -> void:
	# Drive the normal telegraph builder and use its actual anchors. Each
	# selected position lies on a different side of a gameplay boundary.
	var origin: Vector3 = game.player.position
	for code in ["O","X","T","B","W"]:
		var found := false
		for route in game.routes.size():
			for chamber in game.routes[route].rooms.size():
				var room: Dictionary = game.routes[route].rooms[chamber]
				if not room.has("score") or route in [0,1,2,17]: continue
				var offset: int = room.score.find(code)
				if offset < 0: continue
				set_score_context(boss,route,chamber)
				boss.phase = 0
				boss.cycle = offset
				found = true
				break
			if found: break
		trial.check(found,"An ordinary boss has an authored " + code + " attack")
		if not found: continue
		game.player.position = origin
		if code == "X":
			# Keep the final companion's warning distinct from the Wizard's.
			game.companions.back().node.position = origin + Vector3.LEFT * 3.8
		game.telegraph(boss)
		var h: Dictionary = game.hazards[0]
		trial.check(not h.has("chord"),"A score outside Ithren's room cannot grant an organ reward")
		var danger: Vector3
		var refuge: Vector3
		match code:
			"O","X":
				var edge: Dictionary = game.hazards.back()
				trial.check(not h.marker.neighbors.is_empty(),"Overlapping %s marks share their outer contour" % TITLES[code])
				danger = edge.pos
				refuge = Vector3(12.,0.,5.)
				trial.check(game.hazards.size()>1 and edge.pos.distance_to(h.pos)>=h.r,
						"A separate outer impact can hit outside the first circle")
			"T":
				danger = h.pos + Vector3.RIGHT * h.r * .75
				refuge = h.pos
			"B":
				danger = h.pos + h.aim * 3.
				refuge = danger + Vector3(-h.aim.z,0.,h.aim.x) * (h.r + .4)
			"W":
				danger = Vector3(h.pos.x+h.r+1.,0.,0.)
				refuge = Vector3(h.pos.x,0.,0.)
		game.player.position = danger
		var unsafe: Dictionary = game.encounter_response(boss)
		game.player.position = refuge
		var safe: Dictionary = game.encounter_response(boss)
		trial.check(unsafe.get("name")==TITLES[code] and unsafe.get("threat")==true and safe.get("threat")==false,
				"%s reads the real hazard footprint and the adjacent refuge" % TITLES[code])
		if code == "W":
			game.player.position = danger
			var wave_eta: float = h.left + (danger.z - h.pos.z - .7) / 15.
			trial.check(is_equal_approx(unsafe.get("seconds",-1.),wave_eta),
					"Winter Tide includes travel to the Wizard rather than counting down to launch")
			h.left = (h.pos.z-danger.z)/15.
			var health: float = game.hp
			game.hazards_step(.001)
			trial.check(game.hp == health-30. and h.struck.has(game.player),"The moving wave reaches the predicted unsafe point")
			trial.check(not game.encounter_response(boss).get("threat",false),"A struck Wizard is no longer threatened by this wave")
		game.hazards.clear()
		game.magic.clear()
	game.player.position = origin

func chord_case(boss: Dictionary, label: String, phase: int, cycle: int, start_at: Vector3,
		finish_at: Vector3, eligible: bool, wins: bool, capped := false) -> void:
	boss.phase = phase
	boss.cycle = cycle
	game.player.position = start_at
	game.invulnerable = 0.
	game.mana = 95. if capped else 37.
	game.charge = 96. if capped else 21.
	var before: int = boss.answered_chords
	game.telegraph(boss)
	var h: Dictionary = game.hazards[0]
	trial.check(h.has("chord") and h.chord.eligible==eligible
			and game.hazards.all(func(mark): return is_same(mark.get("chord",{}),h.chord)),
			"One eligibility decision covers the entire cast: "+label)
	if label=="overlapping Choir":
		trial.check(game.hazards.size()==5 and game.hazards.filter(func(mark):
			return start_at.distance_to(mark.pos)<mark.r).size()>=2,"Falling Choir has overlapping cast-start footprints")
	game.player.position = finish_at
	game.hazards_step(.25)
	if label=="overlapping Choir":
		trial.check(game.encounter_response(boss).get("hint")=="Hold clear to answer","The live warning acknowledges the pending answer")
		input.press_key(KEY_ESCAPE)
		trial.step(70)
		trial.check(game.hud.page=="pause" and boss.answered_chords==before and game.mana==37. and game.charge==21.,
				"Pausing while safely outside the whole choir preserves its armed reward until impact")
		input.press_key(KEY_ESCAPE)
	game.hazards_step(.7)
	game.hazards_step(.1)
	var mana_gain := 5. if capped else 18.
	var charge_gain := 4. if capped else 14.
	trial.check(boss.answered_chords==before+int(wins) and game.hazards.is_empty()
			and game.mana==(95. if capped else 37.)+(mana_gain if wins else 0.)
			and game.charge==(96. if capped else 21.)+(charge_gain if wins else 0.),
			"Resolved exactly once with the expected resources: "+label)
	if wins:
		trial.check(is_equal_approx(boss.last_chord_gain.mana,mana_gain) and is_equal_approx(boss.last_chord_gain.charge,charge_gain),
				"Resource feedback reports the gain after both caps: "+label)
	game.magic.clear()

func chord_boundaries(boss: Dictionary) -> void:
	set_score_context(boss,CHOIR,game.routes[CHOIR].rooms.size()-1)
	# All positions use the real authored footprints. The lead circle and
	# three companion circles overlap, with the last one two steps farther east.
	var center := Vector3.ZERO
	for ally in game.companions:ally.node.position = center
	game.companions.back().node.position = center+Vector3.RIGHT*2.7
	boss.node.position = center
	chord_case(boss,"overlapping Choir",1,1,center,center+Vector3.LEFT*3.,true,true)
	chord_case(boss,"still in a companion's circle",1,1,center,center+Vector3.RIGHT*2.7,true,false)
	chord_case(boss,"Wizard holds position",0,2,center,center,true,false)
	chord_case(boss,"bell starts outside",1,2,center+Vector3.RIGHT*5.,center,false,false)
	chord_case(boss,"bell starts inside the refuge",1,2,center,center+Vector3.RIGHT*5.,false,false)
	chord_case(boss,"bell answered at resource caps",1,2,center+Vector3.RIGHT*2.3,center,true,true,true)
	# Leave a final armed chord pending through the death/removal assertions.
	boss.phase = 0
	boss.cycle = 0
	game.player.position = center
	game.telegraph(boss)
	game.player.position = center+Vector3.LEFT*4.
	game.mana = 12.
	game.charge = 9.

func run() -> Dictionary:
	var test_seal := preload("res://code/encounter_seal.gd").new()
	test_seal.setup(Vector3.ZERO,Vector3.FORWARD,"choir",2.,.89,-1.,24.)
	test_seal.join_disks([Vector3.ZERO,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK],2.)
	trial.check(test_seal.neighbors.size()==4 and not test_seal.neighbors.has(Vector2.ZERO),
			"A crowded Choir rim accounts for the other four Wizards and excludes itself")
	test_seal.free()
	var physics: bool = game.is_physics_processing()
	var zoom: float = game.world.distance
	game.set_physics_process(false)
	game.join(CHOIR)
	trial.check(not is_instance_valid(game.tidal_organ),"The Choir's opening chamber has no boss organ")
	game.chamber = game.route().rooms.size()-1
	game.enter_room()
	var boss: Dictionary = game.boss_actor()
	if boss.is_empty():
		trial.check(false,"Ithren is present in the last Choir of Salt chamber")
		return {}
	var instrument = game.tidal_organ
	trial.check(is_instance_valid(instrument) and instrument.get_parent()==game.world.stage,
			"Ithren's final court owns the stage-mounted tidal organ")
	if not is_instance_valid(instrument):return {}
	trial.check(boss.get("ithren",false) and boss.max_hp==3200. and boss.hp==3200. and boss.answered_chords==0,
			"The normal Standard court opens with a full-health 3,200-health Ithren and no previous chord")
	var shut_pose: Transform3D = instrument.valves[0].get_instance_transform(0)
	score_book(boss)
	boss.frozen = 1.24
	var opening: Dictionary = game.encounter_forecast(boss)
	trial.check(opening.get("code")=="U" and is_equal_approx(opening.get("seconds",-1.),1.24),
			"The forecast waits for a longer Frostbind to thaw")
	boss.frozen = 0.
	game.world.distance = 20.25
	game.player.position = Vector3(-1.6,0.,1.4)
	game.world.follow(game.player.position,1.,false)
	var start: float = game.clock
	var initial: Dictionary = game.encounter_forecast(boss)
	var entrance: Vector3 = game.player.position
	await input.settle()
	await capture_state("Score-Forecast")
	trial.check(combat.score_display==&"forecast" and combat.forecast_card.get("name")=="Undertow",
			"The boss frame displays the live opening forecast")
	for i in 100:
		trial.step(1)
		if not game.hazards.is_empty(): break
	if game.hazards.is_empty():
		trial.check(false,"Ithren begins its first attack without input")
		return report
	var warning: Dictionary = game.hazards[0]
	var onset_error: float = absf(game.clock-start-initial.get("seconds",-10.))
	trial.check(warning.e==boss and warning.kind=="undertow" and onset_error<.025,
			"The predicted start and actual Undertow agree within one physics tick")
	organ_voice("Undertow",1.)
	trial.step(6)
	await capture_state("Score-Warning")
	var response: Dictionary = game.encounter_response(boss)
	trial.check(combat.score_display==&"response" and combat.response_card.get("threat")==true and
			is_equal_approx(response.get("seconds",-1.),warning.left) and response.get("progress",0.)>0.,
			"The imminent impact replaces the forecast and shows the remaining cast time")
	var seal = warning.marker
	trial.check(warning.get("score_mark",false) and seal.is_visible_in_tree() and
			seal.global_position.slide(Vector3.UP).distance_to(warning.pos)<.01 and seal.marks.size()==1,
			"Undertow places its engraved seal at the point where it deals damage")
	if DisplayServer.get_name()!="headless":
		var closure = seal.marks[0].get_instance_shader_parameter("closure")
		trial.check(closure is float and is_equal_approx(closure,response.progress),
				"The floor engraving and boss frame show the same fraction of the cast")
	var remaining: float = warning.left
	var stroke: float = instrument.elapsed
	var shutter: Transform3D = instrument.valves[0].get_instance_transform(0)
	trial.check(instrument.active_bank==0 and stroke>0.,"Undertow operates the first rank")
	if DisplayServer.get_name()!="headless":
		trial.check(not shutter.is_equal_approx(shut_pose),"The first rank's actual shutter geometry opens")
	input.press_key(KEY_ESCAPE)
	trial.step(30)
	trial.check(game.hud.page=="pause" and is_equal_approx(warning.left,remaining),"Pause holds the active encounter clock")
	trial.check(is_equal_approx(instrument.elapsed,stroke) and
			instrument.valves[0].get_instance_transform(0).is_equal_approx(shutter),"Pause freezes the instrument with the warning")
	input.press_key(KEY_ESCAPE)
	var health: float = game.hp
	walk_to(entrance+Vector3.RIGHT*3.4)
	for i in 42:
		trial.step(1)
		if not game.encounter_response(boss).get("threat",true): break
	await capture_state("Score-Refuge")
	var clear_distance: float = entrance.distance_to(game.player.position)
	var safe: Dictionary = game.encounter_response(boss)
	trial.check(clear_distance>=warning.r and combat.score_display==&"response" and safe.get("threat")==false
			and safe.get("hint")!=response.get("hint") and safe.get("seconds",0.)>0.,
			"Left-click movement crosses into safety before impact and updates the same alert")
	trial.step(35)
	trial.check(game.hazards.is_empty() and game.hp==health and game.encounter_forecast(boss).get("code")=="K",
			"The Wizard avoids Undertow and sees Breaking Shell next")
	trial.check(boss.answered_chords==1 and game.mana==100. and game.charge==100.,"The real opening escape answers exactly one chord at full resources")
	trial.check(not is_instance_valid(seal) or not seal.is_visible_in_tree(),"The resolved seal disappears on impact")
	report["onset_error_s"] = onset_error
	report["escape_m"] = clear_distance
	report["safe_before_impact_s"] = safe.get("seconds",0.)
	report["wizard_hp_after_impact"] = game.hp
	var phase_hit: float = boss.hp-boss.max_hp*.46
	trial.check(boss.phase==0 and phase_hit>0.,"Ithren is still in its opening phase after Undertow")
	if phase_hit>0.:
		game.hit(boss,phase_hit)
		trial.step(1)
		trial.check(boss.phase==1 and game.encounter_forecast(boss).get("code")=="X",
				"Crossing the HP threshold replaces Breaking Shell with the next Falling Choir")
		await choir_refrain(boss,instrument)
	# Test compound shapes after the natural opening so isolated telegraphs
	# cannot affect its genuine gameplay clock or any of its proof frames.
	threat_shapes(boss)
	chord_boundaries(boss)
	var answered: int = boss.answered_chords
	game.hit(boss,boss.hp)
	# The killing blow itself charges Dragonsong. Sample after applying it.
	var after_blow: float = game.charge
	game.hazards_step(1.)
	trial.check(game.hazards.is_empty() and boss.answered_chords==answered and game.mana==12. and game.charge==after_blow,
			"A defeated boss removes an armed chord without awarding it")
	report["focused_answered_chords"] = answered
	trial.check(game.encounter_forecast(boss).is_empty() and game.encounter_response(boss).is_empty(),"Defeated bosses lose their cues immediately")
	trial.check(instrument.active_bank==-1 and not is_instance_valid(game.organ_voice),"Defeating Ithren closes its chests and silences the organ")
	game.chamber = 0
	game.site = CHOIR
	game.enter_room()
	trial.check(game.encounter_forecast(boss).is_empty() and game.encounter_response(boss).is_empty(),"A previous chamber's discarded boss has no forecast")
	trial.check(not is_instance_valid(game.tidal_organ) and (not is_instance_valid(instrument) or not instrument.is_inside_tree()),
			"Leaving the court removes its instrument from the active arena")
	game.world.distance = zoom
	game.set_physics_process(physics)
	return report

func live() -> Dictionary:
	var sample := {"chambers_entered":[], "forecast_seen":false, "danger_seen":false, "refuge_seen":false, "avoided":false,
			"answered_chords":0, "mana_restored":0., "charge_restored":0., "boss_combat_s":0.}
	input.press_key(KEY_J)
	await input.settle()
	var journal = game.hud.modal.find_child("ExpeditionJournal",true,false)
	trial.check(is_instance_valid(journal),"J opens the expedition journal")
	if not is_instance_valid(journal):return sample
	journal.select_destination(CHOIR)
	if not input.click_control(game.hud.modal,"EnterExpedition"):return sample
	await input.settle()
	var started := Time.get_ticks_msec()
	var chamber := -1
	var anchor := Vector3.ZERO
	var hp_at_cast := 0.
	var next_attack := 0.
	var before_mana := 0.
	var before_charge := 0.
	var boss_started := -1.
	var spent_in_court := false
	var fighter = preload("res://tests/aurel_trial.gd").new(trial,input)
	while Time.get_ticks_msec() < started + 120000 and not game.run_finished:
		await trial.get_tree().physics_frame
		if game.run_finished:break
		if game.chamber!=chamber:
			chamber = game.chamber
			sample.chambers_entered.append(chamber+1)
			trial.check(game.site==CHOIR and game.companions.size()==4,"Four companions enter Choir chamber %d" % (chamber+1))
		if game.end_clock>0.:
			if boss_started>=0. and sample.boss_combat_s==0.:
				sample.boss_combat_s = snappedf(game.run_clock-boss_started,.001)
			continue
		var boss: Dictionary = game.boss_actor()
		if not boss.is_empty() and not sample.avoided:
			if boss_started<0.:
				boss_started = game.run_clock
				trial.check(boss.get("ithren",false) and boss.max_hp==3200. and boss.answered_chords==0,
						"The live full-strength Ithren opens its own encounter")
			if not spent_in_court:
				if game.selected_enemy.is_empty():input.press_key(KEY_TAB)
				if game.charge>=100. and game.cooldowns[5]<=0.:input.press_key(KEY_5)
				# Spend mana with a regular damage spell. A still-cooling belt
				# after the last pack already provides room to restore resources.
				if game.mana>74.:
					if game.cooldowns[4]<=0.:input.press_key(KEY_4)
					elif game.cooldowns[3]<=0.:input.press_key(KEY_3)
					elif game.cooldowns[2]<=0.:input.press_key(KEY_2)
				spent_in_court = game.mana<=76. or game.charge<80.
			var forecast: Dictionary = game.encounter_forecast(boss)
			var warning: Dictionary = game.encounter_response(boss)
			if forecast.get("code")=="U" and warning.is_empty(): sample.forecast_seen = true
			if warning.get("kind")=="undertow":
				if warning.threat and not sample.danger_seen:
					sample.danger_seen = true
					anchor = game.player.position
					hp_at_cast = game.hp
					walk_to(anchor+Vector3.RIGHT*3.5)
				elif not warning.threat and sample.danger_seen:
					sample.refuge_seen = true
			elif sample.refuge_seen and warning.is_empty():
				sample["distance_m"] = anchor.distance_to(game.player.position)
				sample.avoided = game.hp >= hp_at_cast and sample.distance_m >= 2.
				sample.answered_chords = boss.answered_chords
				sample.mana_restored = boss.last_chord_gain.get("mana",0.)
				sample.charge_restored = boss.last_chord_gain.get("charge",0.)
				trial.check(sample.avoided and sample.answered_chords==1,"The first live movement answer clears Undertow and pays exactly once")
				trial.check(sample.mana_restored+sample.charge_restored > 0. and game.mana+0.001>=before_mana+sample.mana_restored
						and game.charge+0.001>=before_charge+sample.charge_restored,
						"Live resource meters receive the reported payout after combat spending")
			before_mana = game.mana
			before_charge = game.charge
			if not sample.avoided:continue
		elif not boss.is_empty():
			sample.answered_chords = maxi(sample.answered_chords,boss.answered_chords)
		if game.clock>=next_attack:
			fighter.fight_live()
			next_attack=game.clock+.12
	sample["combat_clock_s"] = snappedf(game.run_clock,.001)
	sample["wall_s"] = snappedf((Time.get_ticks_msec()-started)*.001,.001)
	sample["wizard_hp"] = game.hp
	sample["cleared"] = game.run_finished and game.hud.page=="result" and game.hp>0.
	trial.check(sample.forecast_seen and sample.danger_seen and sample.refuge_seen and sample.avoided and sample.cleared
			and sample.chambers_entered==[1,2,3],"The real party reads, evades and clears the Choir of Salt through the debrief")
	return sample

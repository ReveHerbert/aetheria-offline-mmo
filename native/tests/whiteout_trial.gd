extends RefCounted

const Beacon = preload("res://code/watchfire_beacon.gd")

var trial
var game
var input
var combat
var report := {}

func _init(harness, viewport_input) -> void:
	trial = harness
	game = harness.g
	input = viewport_input
	combat = game.hud.fight_hud

func beacons() -> Array:
	return game.find_children("*", "Node3D", true, false).filter(func(node): return node is Beacon)

func open_chamber() -> Dictionary:
	game.join(2)
	game.chamber = game.route().rooms.size() - 1
	game.enter_room()
	for ally in game.companions:
		ally.wait = 120.
	return game.boss_actor()

func begin_cast() -> Dictionary:
	var boss := open_chamber()
	game.telegraph(boss)
	boss.wait = 120.
	trial.check(game.watchfire.mode == "warning" and game.watchfire.active_index == 0,
			"A fresh Harrow selects the west watchfire")
	return boss

func capture(label: String) -> void:
	game.target_plate.refresh()
	game.hud.refresh(0.)
	await trial.snap(label)

func check_pause(expected_mode: String) -> void:
	var fire = game.watchfire
	var cast_left: float = fire.remaining
	var charge_left: float = fire.charge_left
	input.press_key(KEY_ESCAPE)
	trial.step(22)
	trial.check(game.hud.page == "pause" and fire.mode == expected_mode
			and is_equal_approx(fire.remaining,cast_left) and is_equal_approx(fire.charge_left,charge_left),
			"Pause holds the watchfire during " + expected_mode)
	input.press_key(KEY_ESCAPE)

func filmed_counter(record: bool) -> void:
	var boss := open_chamber()
	var fire = game.watchfire
	var physical_fires := beacons()
	trial.check(game.sfx.has("watchfire_draw") and game.sfx.has("watchfire_break") and game.sfx.has("cinderbolt"),
			"All three original watchfire cues are packaged with the encounter")
	trial.check(physical_fires.size() == 2 and boss.get("harrow",false) and game.companions.size() == 4,
			"Four companions and two physical watchfires share Harrow's chamber")
	if physical_fires.size() != 2 or not boss.get("harrow",false): return
	var west: Vector3 = fire.CENTERS[0]
	var east: Vector3 = fire.CENTERS[1]
	for at: Vector3 in [west,east]:
		trial.check(physical_fires.any(func(node): return node.global_position.distance_to(at) < .02),
				"A physical watchfire marks the center of the gameplay refuge at " + str(at))
	game.player.position = Vector3(.70,0.,2.52)
	boss.node.position = Vector3(2.45,0.,-1.68)
	game.face(boss.node,game.player.position-boss.node.position)
	game.face(game.player,boss.node.position-game.player.position)
	game.world.distance = 16.0
	game.world.follow(game.player.position,1.,false)
	game.hud.refresh(0.)
	await input.settle()
	input.press_key(KEY_G)
	input.click(game.world.camera.unproject_position(Vector3(.90,0.,1.14)))
	trial.check(game.rally.mode == "held","Physical G and a ground click place the party standard")
	if game.rally.mode != "held": return
	for ally in game.companions:
		ally.node.position = game.rally.slot_goal(game,ally.slot)
		game.face(ally.node,boss.node.position-ally.node.position)
	input.motion(trial.get_viewport().get_visible_rect().size * Vector2(.76,.67))
	var animators: Array = game.allies_root.find_children("*","AnimationPlayer",true,false)
	for animator: AnimationPlayer in animators:
		animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

	var first_warning := -1
	var impact := -1
	var launch := -1
	var landed := -1
	var initial_hp: float = boss.hp
	var approach := west + Vector3(.15,0.,1.96)
	var health: float = game.hp
	var cast_seconds := 0.
	var shelter_count := 0
	var walked: Vector3 = game.player.position
	const FRAMES := 156
	for frame in FRAMES:
		if first_warning >= 0 and frame == first_warning + 27:
			input.click(game.world.camera.unproject_position(approach),MOUSE_BUTTON_RIGHT)
			trial.check(game.walk_target != null and game.walk_target.distance_to(approach) < .05,
					"A right click sends the Wizard to the lit physical watchfire")
		if impact >= 0 and frame == impact + 7:
			var mana_before: float = game.mana
			input.press_key(KEY_1)
			launch = frame
			trial.check(fire.charge_left == 0. and game.bolts.size() == 1
					and is_equal_approx(boss.hp,initial_hp) and is_equal_approx(game.mana,mana_before),
					"Physical 1 spends the charge on one projectile without dealing damage before impact")
		trial.step(2)
		for animator: AnimationPlayer in animators:
			if animator.is_playing(): animator.advance(1./30.)
		if first_warning < 0 and fire.mode == "warning":
			first_warning = frame
			cast_seconds = fire.remaining
			trial.check(fire.active_index == 0 and absf(cast_seconds - 3.2) <= .034
					and is_equal_approx(fire.RADIUS,2.65),"Harrow opens naturally with 3.2 seconds to reach the west refuge")
			trial.check(fire.beacons[0].mode == "kindling" and fire.beacons[1].mode == "cold",
					"Only the active watchfire lights during the warning")
		if first_warning >= 0 and frame == first_warning + 20:
			game.hud.refresh(0.)
			trial.check(combat.watchfire_card.get("hint") == "Reach the west watchfire"
					and not combat.spells[0].opportunity,"The alert directs an unsheltered Wizard west")
			await capture("Whiteout-Kindling")
		if first_warning >= 0 and frame == first_warning + 79:
			game.hud.refresh(0.)
			for ally in game.companions:
				if fire.is_sheltered(ally.node.position): shelter_count += 1
				for other in game.companions.slice(ally.slot+1):
					trial.check(ally.node.position.distance_to(other.node.position) > .85,
							"Each standing companion uses a separate place by the fire")
			trial.check(combat.watchfire_card.get("hint") == "Sheltered · West watchfire"
					and shelter_count == 4,"The Wizard and four AI companions reach the lit refuge before impact")
			await capture("Whiteout-Shelter")
		if impact < 0 and fire.charge_left > 0.:
			impact = frame
			game.hud.refresh(0.)
			trial.check(impact-first_warning in range(95,98) and fire.charge_left > 3.95,
					"The impact arrives after 3.2 seconds and grants a four-second response")
			trial.check(fire.beacons[0].mode == "shelter" and fire.beacons[1].mode == "cold",
					"The active watchfire changes to afterglow at impact")
			trial.check(combat.watchfire_card.get("hint") == "[1] Cast Starbolt" and combat.spells[0].opportunity
					and combat.spell_detail(0).state == "Cinderbolt ready"
					and "70 extra damage on impact" in combat.spell_detail(0).description,
					"The combat action bar and Starbolt tooltip expose the earned response")
		if impact >= 0 and frame == impact + 3:
			await capture("Whiteout-Cinderbolt")
		if launch >= 0 and frame == launch + 1:
			trial.check(not game.bolts.is_empty() and is_equal_approx(initial_hp,boss.hp),
					"The empowered bolt is in flight in its captured frame")
			await capture("Whiteout-Release")
		if launch >= 0 and landed < 0 and game.bolts.is_empty():
			landed = frame
			trial.check(is_equal_approx(initial_hp - boss.hp,101.),"The first impact deals exactly 101 damage")
		if record:
			await capture("Whiteout-Frame-%03d" % frame)
	trial.check(first_warning >= 0 and impact > first_warning and landed > launch and launch > impact,
			"The filmed chamber resolves from the opening warning through the counter's impact")
	trial.check(game.hp == health and game.companions.all(func(ally): return ally.hp == ally.max_hp),
			"All five sheltered characters avoid the Whiteout")
	report["opening_side"] = "west"
	report["warning_s"] = fire.CAST_TIME
	report["sheltered_companions"] = shelter_count
	report["shelter_walk_m"] = snappedf(walked.distance_to(game.player.position),.01)
	report["empowered_on_impact"] = initial_hp - boss.hp
	if record:
		report["film_frames"] = FRAMES
		report["film_fps"] = 30
		report["warning_frame"] = first_warning
		report["impact_frame"] = impact
		report["cast_frame"] = launch
		report["hit_frame"] = landed
	boss.wait = 120.
	var before: float = boss.hp
	input.press_key(KEY_1)
	trial.step(35)
	trial.check(is_equal_approx(before-boss.hp,31.) and not combat.spells[0].opportunity,
			"The second physical 1 produces an ordinary 31-damage Starbolt")
	report["ordinary_on_impact"] = before - boss.hp
	trial.step(140)
	trial.check(game.rally.mode == "held" and game.rally.arrived_count(game) == 4,
			"All four companions return to the original standard after shelter")
	report["returned_to_rally"] = game.rally.arrived_count(game)

func resolve_boundaries() -> void:
	var boss := begin_cast()
	var fire = game.watchfire
	check_pause("warning")
	var west: Vector3 = fire.CENTERS[0]
	var east: Vector3 = fire.CENTERS[1]
	game.player.position = east
	var inner: Dictionary = game.companions[0]
	var rim: Dictionary = game.companions[1]
	var exposed: Dictionary = game.companions[2]
	var fallen: Dictionary = game.companions[3]
	inner.node.position = west + Vector3.LEFT*2.64
	rim.node.position = west + Vector3.BACK*2.65
	exposed.node.position = west + Vector3.RIGHT*2.66
	fallen.node.position = east
	game.damage_companion(fallen,fallen.hp)
	game.hud.refresh(0.)
	var frames = combat.party_frames
	var marked := []
	for ally in game.companions:
		if frames.is_whiteout_exposed(ally.slot): marked.append(ally.slot)
	report["exposed_party_slots"] = marked
	trial.check(marked == [exposed.slot],
			"Party frames mark only the living companion outside the 2.65 m refuge (got %s, expected [2], %s, menu '%s')" % [marked,fire.mode,game.hud.page])
	var portrait = frames.mend_button(exposed.slot)
	trial.check("Whiteout · Outside shelter" in portrait.details.description
			and "Whiteout · Outside shelter" in portrait.accessibility_description
			and not "Outside shelter" in frames.mend_button(rim.slot).details.description,
			"The exposed companion's portrait explains Whiteout to pointer and accessibility users")
	# Resolve at these exact positions before AI movement or healing can alter the observations.
	fire.advance(game,3.19)
	trial.check(game.hp == 320. and fire.mode == "warning","Whiteout leaves every character untouched before impact")
	fire.advance(game,.02)
	game.hud.refresh(0.)
	trial.check(game.companions.all(func(ally): return not frames.is_whiteout_exposed(ally.slot)),
			"Impact clears the wind marker from every party frame")
	trial.check(not "Outside shelter" in portrait.details.description
			and not "Outside shelter" in portrait.accessibility_description,"Impact clears stale portrait descriptions")
	trial.check(game.hp == 268. and fire.charge_left == 0. and inner.hp == inner.max_hp and rim.hp == rim.max_hp,
			"The unlit fire offers no protection while the 2.64 m interior and 2.65 m rim are sheltered")
	trial.check(is_equal_approx(exposed.max_hp-exposed.hp,52.*.78) and fallen.hp == 0.,
			"An ally at 2.66 m takes the usual mitigated damage and fallen allies remain down")
	report["exposed_wizard_damage"] = 320. - game.hp
	report["exposed_ally_damage"] = snappedf(exposed.max_hp-exposed.hp,.01)
	fire.advance(game,.5)
	trial.check(game.hp == 268. and is_equal_approx(exposed.max_hp-exposed.hp,52.*.78),"Whiteout resolves only once")

	boss = begin_cast()
	game.player.position = east
	fire.advance(game,3.1)
	game.aim_last = Vector3.RIGHT
	input.press_key(KEY_SPACE)
	trial.step(10)
	trial.check(game.hp == 320. and fire.charge_left == 0. and fire.mode != "warning",
			"Mist Step avoids the hit outside shelter without granting Cinderbolt")
	report["dodge_wizard_hp"] = game.hp

	boss = begin_cast()
	game.player.position = west
	fire.advance(game,3.2)
	check_pause("afterglow")
	game.cooldowns[1] = .42
	game.hud.refresh(0.)
	var blocked: String = combat.cast_blocker(0)
	input.press_key(KEY_1)
	trial.check(not blocked.is_empty() and combat.spell_detail(0).state == blocked and not combat.spells[0].opportunity
			and fire.charge_left == 4. and game.bolts.is_empty(),"A blocked cast preserves the charge and shows the true cooldown")
	trial.step(239)
	trial.check(fire.charge_left > 0. and fire.charge_left < .025 and combat.spells[0].opportunity,
			"Cinderbolt remains usable immediately before its four-second deadline")
	trial.step(2)
	game.hud.refresh(0.)
	trial.check(fire.charge_left == 0. and combat.watchfire_card.is_empty() and not combat.spells[0].opportunity,
			"The unused charge and action-bar cue both expire")
	var before: float = boss.hp
	input.press_key(KEY_1)
	trial.step(32)
	trial.check(is_equal_approx(before-boss.hp,31.),"A Starbolt released after expiry hits for normal damage")

	boss = begin_cast()
	game.player.position = west
	fire.advance(game,3.2)
	fire.advance(game,3.98)
	game.mana = 25.
	before = boss.hp
	input.press_key(KEY_1)
	trial.check(is_equal_approx(game.mana,25.) and fire.charge_left == 0. and game.bolts.size() == 1,
			"A last-moment Cinderbolt uses Starbolt's normal zero mana cost")
	trial.step(40)
	trial.check(is_equal_approx(before-boss.hp,101.) and absf(game.mana-(25.+40.*8.5/60.+5.)) < .001,
			"A projectile launched before expiry retains the counter in flight and restores the normal focus mana")

func interrupted_heal() -> void:
	var boss := open_chamber()
	var fire = game.watchfire
	var mender: Dictionary = game.companions[1]
	var wounded: Dictionary = game.companions[3]
	game.damage_companion(wounded,100.)
	mender.node.position = fire.CENTERS[1]
	mender.wait = 0.
	boss.wait = 1.
	trial.step(2)
	trial.check(game.mending.target_slot == wounded.slot and game.mending.remaining > .7,
			"The Mender begins a real Silver Current before the storm")
	game.telegraph(boss)
	var start: Vector3 = mender.node.position
	trial.step(8)
	trial.check(game.mending.target_slot == game.mending.NONE and game.mending.remaining == 0.
			and mender.node.position.distance_to(start) > .2 and wounded.hp == wounded.max_hp-100.,
			"The Mender breaks the unfinished heal and moves toward safety when the watchfire lights")

func rotation_and_reset() -> void:
	var boss := begin_cast()
	var fire = game.watchfire
	var west: Vector3 = fire.CENTERS[0]
	game.player.position = west
	fire.advance(game,3.2)
	var attacks := []
	boss.wait = .1
	for tick in 1600:
		trial.step(1)
		if fire.mode == "warning": break
		if not game.hazards.is_empty():
			var attack: String = game.hazards[0].kind
			if not attacks.has(attack): attacks.append(attack)
	trial.check(fire.mode == "warning" and fire.active_index == 1 and attacks.has("breath") and attacks.has("shards")
			and attacks.has("starburst"),"Harrow returns to the east watchfire after all three ordinary attacks")
	game.hud.refresh(0.)
	trial.check(combat.watchfire_card.get("hint") == "Reach the east watchfire","The next warning names the east fire")
	report["opening_rotation"] = attacks
	report["second_side"] = "east" if fire.active_index == 1 else "unexpected"
	game.hit(boss,boss.hp)
	trial.step(1)
	trial.check(fire.charge_left == 0. and fire.mode == "idle","Killing Harrow cancels the pending Whiteout")

	boss = open_chamber()
	game.hit(boss,boss.max_hp*.54)
	boss.wait = 0.
	trial.step(1)
	trial.check(boss.phase == 1 and fire.mode == "warning" and fire.active_index == 0,
			"A fresh phase-two Harrow can call Whiteout")
	game.damage_player(600.)
	trial.step(1)
	trial.check(game.hud.page == "result" and fire.mode == "idle" and fire.charge_left == 0.,
			"Party defeat clears all pending Whiteout damage and charges")
	boss = open_chamber()
	trial.check(fire.mode == "idle" and fire.active_index == -1 and fire.charge_left == 0.,
			"Returning to the final chamber starts both fires cold")
	game.telegraph(boss)
	trial.check(fire.active_index == 0,"The retry starts its own westward rotation")
	game.player.position = west
	fire.advance(game,3.2)
	game.chamber = 0
	game.enter_room()
	trial.check(fire.mode == "idle" and fire.charge_left == 0. and beacons().is_empty()
			and game.enemies.all(func(e): return not e.get("harrow",false)),
			"The previous chamber releases both physical watchfires and all earned charges")
	game.join(1)
	game.chamber = game.route().rooms.size()-1
	game.enter_room()
	var other: Dictionary = game.boss_actor()
	game.telegraph(other)
	game.hud.refresh(0.)
	trial.check(other.get("velis",false) and not game.hazards.is_empty() and game.hazards[0].kind == "pearl_gaze"
			and beacons().is_empty() and combat.watchfire_card.is_empty(),"Velis retains its separate opener and no watchfire HUD")

func run(record := false) -> Dictionary:
	var physics: bool = game.is_physics_processing()
	var profile: Dictionary = game.profile.duplicate(true)
	var save_path: String = game.save_path
	var zoom: float = game.world.distance
	report = {}
	game.set_physics_process(false)
	game.save_path = "user://disposable-whiteout-test.cfg"
	game.profile.focus = 0
	game.profile.look = 0
	game.profile.hero_name = "Aster"
	game.profile.hud_layout = {}
	game.profile.hud_scale = 1
	combat.set_layout({})
	game.hud.apply_combat_scale()
	game.city()
	game.hud.open("finder")
	var journal = game.hud.modal.find_child("ExpeditionJournal",true,false)
	journal.select_destination(2)
	trial.check("watchfire" in journal._lore.text and "Starbolt" in journal._lore.text,
			"The Wyrm Stair journal teaches the shelter and its counter")
	game.hud.close()
	if record and (DisplayServer.get_name() == "headless" or trial.capture_path("Whiteout-Frame-000").is_empty()):
		trial.check(false,"Recording the watchfire requires a rendered window and capture directory")
		record = false
	await filmed_counter(record)
	resolve_boundaries()
	interrupted_heal()
	rotation_and_reset()
	game.save_path = save_path
	game.profile = profile
	combat.set_layout(profile.hud_layout)
	game.hud.apply_combat_scale()
	game.world.distance = zoom
	game.city()
	game.hud.refresh(0.)
	game.set_physics_process(physics)
	return report

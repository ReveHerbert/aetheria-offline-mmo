extends RefCounted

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

func world_click(point: Vector3, button := MOUSE_BUTTON_LEFT) -> void:
	var pixel: Vector2 = game.world.camera.unproject_position(point)
	trial.check(trial.get_viewport().get_visible_rect().has_point(pixel), "The requested ground point is visible in the viewport")
	input.click(pixel, button)

func button():
	return combat.party_frames.rally_button

func ready_view() -> void:
	game.world.follow(game.player.position, 1., false)
	game.hud.refresh(0.)
	await input.settle()

func enter_boss(site: int) -> Dictionary:
	game.join(site)
	if game.chamber != game.route().rooms.size() - 1:
		game.chamber = game.route().rooms.size() - 1
		game.enter_room()
	var boss: Dictionary = game.boss_actor()
	# Isolate party travel and impacts while the actual animated boss stays on the field.
	# Foes and companions retain their regular collision, healing and damage logic.
	boss.node.position = Vector3(3.2, 0., -.6)
	boss.wait = 120.
	boss.cast = 120.
	game.player.position = Vector3(-3.85, 0., 1.65)
	game.face(boss.node, game.player.position - boss.node.position)
	game.face(game.player, boss.node.position - game.player.position)
	for ally in game.companions: ally.wait = 120.
	game.world.distance = 15.3
	return boss

func max_slot_error() -> float:
	var largest := 0.
	for ally in game.companions:
		if ally.hp > 0.:
			largest = maxf(largest, ally.node.position.distance_to(game.rally.slot_goal(game, ally.slot)))
	return largest

func min_pair_distance() -> float:
	var closest := INF
	for i in game.companions.size():
		for j in range(i + 1, game.companions.size()):
			closest = minf(closest, game.companions[i].node.position.distance_to(game.companions[j].node.position))
	return closest

func confirm_formation(living: int) -> void:
	game.hud.refresh(0.)
	trial.check(game.rally.mode == "held" and game.rally.arrived_count(game) == living
			and max_slot_error() < .18, "Every living companion reaches its own planted formation point")
	trial.check(button().arrived == living and button().living == living
			and button().detail == "%d/%d in position" % [living, living], "The party frame counts the living companions at the standard")
	for ally in game.companions:
		if ally.hp > 0.:
			trial.check(ally.node.position.distance_to(game.bound(ally.node.position)) < .002,
					"A companion's planted position remains on the playable floor")

func place(point: Vector3) -> bool:
	var old_target: Dictionary = game.selected_enemy
	var cooldowns: Array = game.cooldowns.duplicate()
	var mana: float = game.mana
	var prior_bolts: int = game.bolts.size()
	world_click(point)
	game.hud.refresh(0.)
	var accepted: bool = game.rally.mode == "held" and game.rally.center.distance_to(point) < .02
	trial.check(accepted, "A world left-click plants the order at the clicked floor point")
	trial.check(is_same(old_target, game.selected_enemy) and game.cooldowns == cooldowns and game.mana == mana
			and game.bolts.size() == prior_bolts and not game.auto_attack, "Placement preserves target lock, resources and all spell inputs")
	if accepted:
		var standard = game.rally.standard
		trial.check(is_instance_valid(standard) and standard.is_visible_in_tree()
				and standard.global_position.distance_to(point) < .15, "The visible standard stands on the clicked floor")
	return accepted

func check_flank(boss: Dictionary, label: String) -> void:
	var jaw: Vector3 = boss.figure.find_child("Muzzle", true, false).global_position
	jaw.y = 0.
	var center: Vector3 = boss.node.position
	var warden: Vector3 = game.companions[0].node.position
	var caster_clearance := INF
	var jaw_clearance := INF
	for ally in game.companions:
		var at: Vector3 = ally.node.position
		if ally.slot > 0: caster_clearance = minf(caster_clearance, center.distance_to(at))
		jaw_clearance = minf(jaw_clearance, jaw.distance_to(at))
		trial.check(game.bound(at).distance_to(at) < .002, "Default " + label + " formation stays inside the chamber")
	var pair := min_pair_distance()
	var camera_depth: float = (warden-center).dot(game.world.camera.global_basis.z)
	report[label] = {"warden_body_m": warden.distance_to(center), "nearest_caster_body_m": caster_clearance,
			"nearest_jaw_m": jaw_clearance, "nearest_pair_m": pair, "warden_camera_depth_m": camera_depth}
	if label in ["before_order","after_recall","across_dragon"]:
		trial.check(camera_depth < -1., "In the open court the Warden holds the far side of the visible cheek: " + label)
	trial.check(warden.distance_to(center) >= 2.85 and caster_clearance >= 3.65
			and jaw_clearance >= 1.45 and pair >= 1.05, "Default " + label + " positions clear Vaelora's body, raised jaw and one another")

func dragon_and_controls() -> void:
	var boss := enter_boss(17)
	trial.check(game.companions.size()==19,"Vaelora faces the full twenty-member raid")
	await ready_view()
	input.press_key(KEY_TAB)
	trial.step(330)
	check_flank(boss, "before_order")
	var aim := Vector3(-.25, 0., 2.75)
	input.press_key(KEY_G)
	game.hud.refresh(0.)
	trial.check(game.rally.mode == "preview" and button().mode == "preview", "Physical G arms the visible placement control")
	input.press_key(KEY_ESCAPE)
	trial.check(game.rally.mode == "" and game.hud.page == "", "Escape consumes the placement preview without pausing")
	input.click(input.center(button()))
	trial.check(game.rally.mode == "preview", "The party-frame button enters aiming through pointer input")
	world_click(aim, MOUSE_BUTTON_RIGHT)
	trial.check(game.rally.mode == "" and game.walk_target == null and game.hud.page == "",
			"Right-click cancels the preview without issuing a walk order")
	input.press_key(KEY_G)
	# A visible patch of scenery behind the chamber is a genuine ground intersection outside its walkable limits.
	var off_floor := Vector3(-1., 0., -7.)
	world_click(off_floor)
	trial.check(game.rally.mode == "preview" and not game.auto_attack and game.cooldowns[1] == 0.,
			"A click beyond the walkable boundary leaves the standard unplaced and the spell ready")
	if not place(aim): return
	trial.step(310)
	confirm_formation(19)
	var pair_distance := min_pair_distance()
	report["rally_nearest_pair_m"] = pair_distance
	trial.check(pair_distance >= 1.6, "All nineteen escorts hold distinct positions around the standard")
	var old_anchor: Vector3 = game.rally.center
	world_click(game.player.position + Vector3(-.85, 0., -1.3))
	trial.step(60)
	trial.check(old_anchor.distance_to(game.rally.center) < .001 and max_slot_error() < .18,
			"Walking the Wizard leaves the standard and its nineteen slots anchored")
	game.companions[2].wait = 0.
	var hp_before: float = boss.hp
	trial.step(1)
	trial.check(is_equal_approx(hp_before - boss.hp, 24.*.165), "The Evoker attacks from its rally slot with raid scaling")
	game.companions[2].wait = 120.
	game.hud.refresh(0.)
	await trial.snap("Rally-Standard")
	check_circular_warnings(boss)
	input.press_key(KEY_G)
	trial.check(game.rally.mode == "", "Physical G recalls the planted standard")
	trial.step(310)
	check_flank(boss, "after_recall")
	# Move the player across the dragon and then bring both to opposite ends of the sloping court.
	for id in 3:
		var positions := [Vector3(3.2,0.,-.6), Vector3(13.45,0.,-3.68), Vector3(-13.65,0.,6.15)]
		var starts := [Vector3(6.6,0.,.75), Vector3(12.55,0.,-3.76), Vector3(-12.4,0.,6.42)]
		boss.node.position = positions[id]
		game.player.position = starts[id]
		game.face(boss.node, game.player.position - boss.node.position)
		trial.step(830 if id == 2 else 525)
		check_flank(boss, ["across_dragon", "north_east_corner", "south_west_corner"][id])
	# Plant at the actual edge and let the actors walk to the adjusted slots.
	var edge := Vector3(-14.35, 0., 6.52)
	input.press_key(KEY_G)
	if place(edge):
		trial.step(360)
		confirm_formation(19)
		trial.check(min_pair_distance() >= 1.6, "The chamber wall leaves nineteen distinct bounded rally slots")
		input.press_key(KEY_G)

func check_circular_warnings(boss: Dictionary) -> void:
	var original_hero: Vector3 = game.player.position
	var original_dragon: Vector3 = boss.node.position
	game.walk_target = null
	game.player.position = game.rally.center
	for kind in ["choir","bell"]:
		boss.phase = 2
		boss.cycle = 3 if kind=="choir" else 2
		if kind=="bell":boss.node.position = game.companions[0].node.position + Vector3.RIGHT*2.
		game.telegraph(boss)
		trial.check(game.hazards.size()==(5 if kind=="choir" else 1) and game.hazards[0].kind==kind,
				"Vaelora starts the planted-party " + kind + " warning")
		if kind=="choir" and game.hazards.size()==5:
			for i in 4:
				trial.check(game.hazards[i+1].pos.is_equal_approx(game.companions[i].node.position),"Falling Choir marks the first group in slot order")
		boss.cast = 120.
		boss.wait = 120.
		# The final three ticks include the old rally-slot re-entry on alternating ticks.
		trial.step(51)
		for tick in 3:
			trial.step(1)
			for h in game.hazards:
				for ally in game.companions:
					var radius: float = ally.node.position.distance_to(h.pos)
					trial.check(radius>=h.r or (kind=="bell" and radius<h.r*.48),
							"Each companion holds clear of every " + kind + " warning through impact")
		trial.check(game.hazards.is_empty() and game.companions.all(func(ally):return ally.hp==ally.max_hp),
				"The planted party survives " + kind + " without damage")
		trial.step(100)
		confirm_formation(19)
	game.player.position = original_hero
	boss.node.position = original_dragon

func gaze_and_recovery() -> void:
	var boss := enter_boss(1)
	await ready_view()
	input.press_key(KEY_TAB)
	input.click(input.center(button()))
	var aim := Vector3(-1.65, 0., .95)
	if not place(aim): return
	trial.step(180)
	confirm_formation(4)
	var in_danger := 0
	for ally in game.companions:
		if game.inside_pearl_gaze(ally.node.position, boss.node.position): in_danger += 1
	trial.check(in_danger >= 2, "The planted rally puts at least two companions inside Pearl Gaze")
	game.telegraph(boss)
	trial.step(floori(game.GAZE_TIME * 60.) - 2)
	var safe := 0
	for ally in game.companions:
		if not game.inside_pearl_gaze(ally.node.position, boss.node.position): safe += 1
	var displaced := max_slot_error()
	report["pearl_gaze"] = {"threatened": in_danger, "safe_before_impact": safe, "largest_excursion_m": displaced}
	trial.check(safe == 4 and displaced > 1. and game.rally.mode == "held" and not game.hazards.is_empty(),
			"Pearl Gaze takes priority over occupied rally slots before its impact")
	trial.step(3)
	boss.cast = 120.
	boss.wait = 120.
	trial.step(147)
	trial.check(game.hazards.is_empty() and game.companions.all(func(a): return a.hp == a.max_hp),
			"Every companion survives the gaze without losing health")
	confirm_formation(4)
	game.damage_player(100.)
	var before_heal: float = game.hp
	game.companions[1].wait = 0.
	trial.step(1)
	trial.check(game.mending.target_slot == -1 and is_equal_approx(game.hp,before_heal),
			"The planted Mender reserves the Wizard's heal before it lands")
	trial.step(ceili(game.mending.DURATION * 60.))
	trial.check(is_equal_approx(game.hp - before_heal, 26.), "The planted Mender continues healing the Wizard")
	input.press_key(KEY_4)
	game.hud.refresh(0.)
	await trial.snap("Rally-Formation")
	var fallen: Dictionary = game.companions[3]
	var where: Vector3 = fallen.node.position
	game.damage_companion(fallen, fallen.max_hp)
	trial.step(100)
	confirm_formation(3)
	trial.check(fallen.hp == 0. and fallen.fallen_pose and fallen.node.position.distance_to(where) < .001,
			"A fallen companion stays at its place of defeat")
	input.click(input.center(button()))
	trial.check(game.rally.mode == "", "Clicking the planted party order recalls it")
	input.press_key(KEY_G)
	var other := aim + Vector3(.9, 0., 1.3)
	if place(other):
		trial.step(150)
		confirm_formation(3)
		trial.check(fallen.hp == 0. and fallen.node.position.distance_to(where) < .001,
				"Planting a new standard does not move or revive the fallen")
	game.damage_player(game.hp)
	trial.step(1)
	input.press_key(KEY_G)
	trial.check(game.hud.page == "result" and game.rally.mode == "", "Defeat clears the order and ignores G on results")
	game.join(1)
	trial.check(game.rally.mode == "", "Retry starts with a fresh party and an idle rally order")

func layout_and_chamber() -> void:
	game.join(0)
	for foe in game.enemies:
		foe.wait = 120.
		foe.frozen = 120.
	await ready_view()
	var old_hitbox: Vector2 = input.center(button())
	input.press_key(KEY_F10)
	await input.settle()
	input.press_key(KEY_G)
	trial.check(game.hud.page == "layout" and game.rally.mode == "", "Editing a party frame keeps rally inactive")
	input.drag_region("party", Vector2(310., 45.))
	input.press_key(KEY_ENTER)
	await input.settle()
	game.hud.refresh(0.)
	var new_hitbox: Vector2 = input.center(button())
	trial.check(old_hitbox.distance_to(new_hitbox) > 200., "The live rally button follows the moved party frame")
	input.click(old_hitbox)
	trial.check(game.rally.mode == "", "The original button position cannot arm the order")
	input.click(new_hitbox)
	trial.check(game.rally.mode == "preview", "The moved button accepts the rally input")
	var aim := Vector3(-2.2,0.,.75)
	if place(aim):
		input.click(new_hitbox)
		trial.check(game.rally.mode == "", "The moved button recalls the same order")
		input.click(new_hitbox)
		if place(aim):
			for foe in game.enemies: game.hit(foe, foe.hp)
			trial.step(65)
			trial.check(game.chamber == 1 and game.rally.mode == "", "The next chamber clears the previous order")
	input.press_key(KEY_ESCAPE)
	input.press_key(KEY_G)
	trial.check(game.hud.page == "pause" and game.rally.mode == "", "The pause menu consumes rally input")
	input.press_key(KEY_ESCAPE)
	game.city()
	input.press_key(KEY_G)
	trial.check(game.town and game.rally.mode == "" and not button().is_visible_in_tree(), "Lysmer has no active rally order")

func run() -> Dictionary:
	var physics: bool = game.is_physics_processing()
	var zoom: float = game.world.distance
	var profile: Dictionary = game.profile.duplicate(true)
	var path: String = game.save_path
	game.set_physics_process(false)
	# QA's user:// path disables disk writes. Applying a test HUD layout cannot replace a caller's profile.
	game.save_path = "user://disposable-rally-test.cfg"
	game.profile.hud_layout = {}
	game.profile.hud_scale = 1
	combat.set_layout({})
	game.hud.apply_combat_scale()
	await dragon_and_controls()
	await gaze_and_recovery()
	await layout_and_chamber()
	game.save_path = path
	game.profile = profile
	combat.set_layout(profile.hud_layout)
	game.hud.apply_combat_scale()
	game.world.distance = zoom
	game.city()
	game.hud.refresh(0.)
	game.set_physics_process(physics)
	return report

func film() -> void:
	if DisplayServer.get_name() == "headless" or trial.capture_path("Rally-Frame-000").is_empty():
		trial.check(false, "Recording the rally film requires a rendered window and capture directory")
		return
	var zoom: float = game.world.distance
	var physics: bool = game.is_physics_processing()
	game.set_physics_process(false)
	var boss := enter_boss(17)
	await ready_view()
	input.press_key(KEY_TAB)
	trial.step(330)
	var animators: Array = game.allies_root.find_children("*", "AnimationPlayer", true, false)
	for animator: AnimationPlayer in animators:
		animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	# Stagger the four groups' first casts. All later casts use live cooldowns.
	for ally in game.companions: ally.wait = .18 + ally.slot * .11
	var start_hp: float = boss.hp
	var aim := Vector3(-.25, 0., 2.75)
	var cursor_start := aim + Vector3(-1.75, 0., -1.15)
	var initial := PackedVector3Array()
	var casts := []
	casts.resize(19)
	casts.fill(false)
	var longest_trip := 0.
	var arrival := -1
	var plant_frame := 39
	const FRAMES := 284
	for frame in FRAMES:
		if frame == 13:
			input.press_key(KEY_G)
			trial.check(game.rally.mode == "preview", "Physical G begins the filmed rally preview")
		if frame >= 13 and frame <= plant_frame:
			var cursor := cursor_start.lerp(aim, smoothstep(13., float(plant_frame), frame))
			input.motion(game.world.camera.unproject_position(cursor))
		if frame == plant_frame:
			for ally in game.companions: initial.append(ally.node.position)
			if not place(aim): break
		trial.step(2)
		for animator: AnimationPlayer in animators:
			if animator.is_playing(): animator.advance(1. / 30.)
		if frame >= plant_frame:
			for ally in game.companions:
				longest_trip = maxf(longest_trip, ally.node.position.distance_to(initial[ally.slot]))
				if ally.cast > 0.: casts[ally.slot] = true
			if game.rally.arrived_count(game) == 19 and arrival < 0: arrival = frame
		game.target_plate.refresh()
		game.hud.refresh(0.)
		await trial.snap("Rally-Frame-%03d" % frame)
	trial.check(arrival >= plant_frame + 12 and arrival <= FRAMES - 5 and longest_trip >= 3.
			and casts.all(func(did_cast): return did_cast) and start_hp > boss.hp,
			"The filmed formation moves at least three meters with all nineteen casting and visibly settles before the final frame")
	confirm_formation(19)
	report["film_frames"] = FRAMES
	report["film_fps"] = 30
	report["plant_frame"] = plant_frame
	report["arrival_frame"] = arrival
	report["longest_film_trip_m"] = longest_trip
	report["film_party_damage"] = start_hp - boss.hp
	game.world.distance = zoom
	game.city()
	game.hud.refresh(0.)
	game.set_physics_process(physics)

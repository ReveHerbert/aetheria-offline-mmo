extends RefCounted

var trial
var game
var input
var combat
var report := {}

func _init(harness, viewport_input) -> void:
	trial = harness
	game = trial.g
	input = viewport_input
	combat = game.hud.fight_hud

func enter_sanctum() -> Dictionary:
	game.join(17)
	var boss: Dictionary = game.boss_actor()
	boss.node.position = Vector3(2.1, 0., .35)
	game.player.position = Vector3(-3.15, 0., 1.3)
	var positions := [Vector3(.1, 0., -.55), Vector3(-4.6, 0., -.1),
			Vector3(-4.1, 0., 2.85), Vector3(-1.3, 0., 2.85)]
	for ally in game.companions:
		# Only pose the four companions closest to the breath lane. The
		# remaining three groups approach from their authored raid spawn.
		if ally.slot<positions.size():ally.node.position = positions[ally.slot]
		ally.wait = 120.
		game.face(ally.node, boss.node.position - ally.node.position)
	game.face(boss.node, game.player.position - boss.node.position)
	game.face(game.player, boss.node.position - game.player.position)
	game.world.distance = 19.2
	game.world.follow(game.player.position, 1., false)
	game.hud.refresh(0.)
	return boss

func breath() -> Dictionary:
	for h in game.hazards:
		if h.kind == "breath": return h
	return {}

func next_breath(boss: Dictionary, phase: int) -> Dictionary:
	for frame in 1100:
		trial.step(1)
		var cast := breath()
		if not cast.is_empty():
			trial.check(boss.phase == phase and is_same(cast.e, boss) and game.enemies.size() == 1
					and is_same(game.enemies[0], boss), "Phase %d keeps the same single dragon" % (phase + 1))
			trial.check(is_equal_approx(cast.max, 1.14) and is_equal_approx(cast.r, 1.65),
					"Phase %d retains the 1.14-second White Breath and 1.65 m half-width" % (phase + 1))
			return cast
	trial.check(false, "Vaelora selects White Breath from her phase %d rotation" % (phase + 1))
	return {}

func cue() -> Dictionary:
	game.hud.refresh(0.)
	return combat.rime_cue()

func check_visual(boss: Dictionary, state: String) -> void:
	var fx = boss.get("rime_fx")
	trial.check(is_instance_valid(fx) and fx.is_visible_in_tree() == (state != "")
			and fx.state == state, "The dragon carries the '%s' Rimeheart effect" % state)

func escape(cast: Dictionary) -> void:
	var cross := Vector3(cast.aim.z, 0., -cast.aim.x)
	game.player.position += cross * 2.2

func dodge_across(cast: Dictionary) -> void:
	# A ground click supplies the real input direction for the physical Space event.
	var cross := Vector3(cast.aim.z, 0., -cast.aim.x)
	var dodge_direction: Vector3 = (-cross * .98 - cast.aim * .18).normalized()
	var destination: Vector3 = game.bound(game.player.position + dodge_direction * 3.8)
	input.click(game.world.camera.unproject_position(destination))
	trial.check(game.walk_target != null and game.walk_target.distance_to(destination) < .02,
			"The raid viewport accepts a lateral movement target")
	input.press_key(KEY_SPACE)
	trial.check(game.dodge_time > 0. and game.aim_last.dot(dodge_direction) > .99,
			"Physical Space uses the requested lateral direction")

func counter() -> void:
	var boss := enter_sanctum()
	var unlocked_eye: Vector3 = game.world.camera.global_position
	var zoom: float = game.world.distance
	await input.settle()
	input.press_key(KEY_TAB)
	trial.check(is_same(game.selected_enemy, boss) and game.companions.size() == 19,
			"Viewport Tab locks Vaelora in the twenty-member raid")
	var cast := next_breath(boss, 0)
	if cast.is_empty(): return
	var voice = game.rime_voice
	var held_time: float = cast.left
	var held_pose: float = boss.rime_fx.fraction
	input.press_key(KEY_ESCAPE)
	trial.step(6)
	trial.check(is_instance_valid(voice) and voice.stream_paused and cast.left == held_time and boss.rime_fx.fraction == held_pose,
			"Pause holds the inhalation, its jaw pose and the breath warning at the same instant")
	input.press_key(KEY_ESCAPE)
	game._physics_process(0.)
	trial.check(is_instance_valid(voice) and not voice.stream_paused, "Closing pause resumes the same inhale")
	var origin: Vector3 = cast.pos
	var direction: Vector3 = cast.aim
	var start: Vector3 = game.player.position
	trial.step(43)
	var expected_lead: Vector3 = ((boss.node.position - start) * .32).limit_length(2.4)
	trial.check(is_equal_approx(game.world.distance, zoom) and
			(game.world.camera.global_position - unlocked_eye).distance_to(expected_lead) < .02,
			"Locking Vaelora leads the follow camera toward the dragon while preserving zoom")
	var near_end: Vector3 = cast.marker.to_global(Vector3.FORWARD) - Vector3.UP * .075
	var far_end: Vector3 = cast.marker.to_global(Vector3.BACK) - Vector3.UP * .075
	trial.check(near_end.distance_to(origin - direction * .4) < .001 and far_end.distance_to(origin + direction * 25.) < .001
			and is_equal_approx(cast.marker.to_global(Vector3.RIGHT).distance_to(cast.marker.global_position), 1.65),
			"The painted warning covers the collision lane from -0.4 m to 25 m with its exact half-width")
	var callout := cue()
	trial.check(callout.get("state") == "breath" and "Leave the lane" in callout.get("hint", "")
			and not combat.spells[3].opportunity, "The inhale warns the Wizard inside the locked lane")
	check_visual(boss, "inhale")
	await trial.snap("Rimeheart-Inhale")

	var cross := Vector3(direction.z, 0., -direction.x)
	dodge_across(cast)
	trial.step(13)
	callout = cue()
	trial.check(cast.pos.is_equal_approx(origin) and cast.aim.is_equal_approx(direction)
			and absf((game.player.position - origin).dot(cross)) > cast.r
			and "Stay clear" in callout.get("hint", ""), "The warning stays fixed as Mist Step clears its edge")
	while not breath().is_empty(): trial.step(1)
	trial.check(game.rime_voice == null, "Exhaling releases the held inhale sound")
	var opened_at: float = game.clock
	trial.check(is_equal_approx(boss.rime_open_until - opened_at, 2.8) and game.hp == 320.,
			"Escaping by impact awards exactly 2.8 seconds and avoids all 46 damage")
	report["evade_m"] = snappedf(start.distance_to(game.player.position), .01)
	trial.step(50)
	callout = cue()
	trial.check(callout.get("state") == "open" and "Chain Lightning" in callout.get("hint", "")
			and combat.spells[3].opportunity, "The exposed heart lights the ready Chain Lightning key")
	var detail: String = combat.spell_detail(3).description
	trial.check("96" in detail and "24" in detail, "Chain Lightning's tooltip gives the live counter's damage and charge")
	check_visual(boss, "open")
	await trial.snap("Rimeheart-Open")

	game.charge = 10.
	var hp_before: float = boss.hp
	var mana_before: float = game.mana
	input.press_key(KEY_4)
	trial.check(is_equal_approx(hp_before - boss.hp, 172.) and is_equal_approx(game.charge, 10. + 172. * .042 + 24.)
			and is_equal_approx(mana_before - game.mana, 24.) and is_equal_approx(game.cooldowns[4], 3.6),
			"Physical 4 deals 76 + 96, adds one 24-charge reward, spends 24 mana and starts its normal recharge")
	trial.check(boss.rime_open_until <= game.clock and is_equal_approx(boss.rime_grounded_until - game.clock, .65),
			"A counter closes the opening and shows confirmation for 0.65 seconds")
	report["counter_damage"] = hp_before - boss.hp
	report["counter_charge_gain"] = snappedf(game.charge - 10., .001)
	trial.step(9)
	trial.check(cue().get("state") == "grounded" and not combat.spells[3].opportunity,
			"The encounter confirms the grounded heart and clears the ready spell rim")
	check_visual(boss, "grounded")
	await trial.snap("Rimeheart-Grounded")
	game.cooldowns[4] = 0.
	hp_before = boss.hp
	var charge_before: float = game.charge
	input.press_key(KEY_4)
	trial.check(is_equal_approx(hp_before - boss.hp, 76.) and is_equal_approx(game.charge - charge_before, 76. * .042),
			"A second hit during confirmation gives ordinary damage and charge")
	trial.step(32)
	trial.check(cue().is_empty(), "Grounded confirmation leaves the encounter frame after its timer")
	check_visual(boss, "")

	# Keep the original actors and let their next phases choose their own attack.
	game.hit(boss, boss.hp - boss.max_hp * .60)
	cast = next_breath(boss, 1)
	if cast.is_empty(): return
	escape(cast)
	while not breath().is_empty(): trial.step(1)
	var expiry: float = boss.rime_open_until
	trial.check(expiry > game.clock, "Phase two also opens after a contested escape")
	hp_before = boss.hp
	game.cooldowns[2] = 0.
	game.cooldowns[3] = 0.
	game.mana = 100.
	input.press_key(KEY_2)
	input.press_key(KEY_3)
	trial.step(36)
	trial.check(is_equal_approx(hp_before - boss.hp, 47. + 212.) and boss.rime_open_until == expiry,
			"Frostbind and marked Falling Star retain their ordinary damage and leave the Rimeheart open")
	hp_before = boss.hp
	game.mana = 12.
	game.cooldowns[4] = 0.
	callout = cue()
	trial.check(callout.get("hint") == combat.cast_blocker(3) and not combat.spells[3].opportunity,
			"A mana shortage disables the opportunity and explains the shortfall")
	input.press_key(KEY_4)
	trial.check(game.mana == 12. and boss.hp == hp_before and boss.rime_open_until == expiry,
			"A low-mana input preserves the counter")
	game.mana = 100.
	game.cooldowns[4] = 1.
	callout = cue()
	input.press_key(KEY_4)
	trial.check(callout.get("hint") == combat.cast_blocker(3) and not combat.spells[3].opportunity
			and game.mana == 100. and boss.hp == hp_before and boss.rime_open_until == expiry,
			"A recharging spell explains the delay and preserves mana and the opening")
	game.cooldowns[4] = 0.
	game.charge = 91.
	input.press_key(KEY_4)
	trial.check(is_equal_approx(hp_before - boss.hp, 172.) and game.charge == 100., "Phase two's counter caps Dragonsong at 100")
	game.hit(boss, boss.hp - boss.max_hp * .30)
	cast = next_breath(boss, 2)
	if cast.is_empty(): return
	escape(cast)
	while not breath().is_empty(): trial.step(1)
	trial.check(boss.rime_open_until > game.clock, "Phase three opens the same heart")
	boss.wait = 120.
	trial.step(170)
	trial.check(cue().is_empty() and not combat.spells[3].opportunity, "An unused opening expires without confirmation")
	check_visual(boss, "")
	hp_before = boss.hp
	input.press_key(KEY_4)
	trial.check(is_equal_approx(hp_before - boss.hp, 76.) and boss.rime_grounded_until <= game.clock,
			"A late Chain Lightning deals 76 without grounding the heart")
	report["phases_checked"] = 3

func exclusions() -> void:
	var boss := enter_sanctum()
	game.telegraph(boss)
	var cast := breath()
	game.hazards_step(cast.left + .001)
	trial.check(game.hp == 274. and boss.rime_open_until <= game.clock,
			"Remaining in White Breath takes the original 46 once and earns no opening")
	game.hazards_step(.75)
	trial.check(game.hp == 274., "The spent lane cannot hit twice")

	boss = enter_sanctum()
	game.telegraph(boss)
	cast = breath()
	trial.step(62)
	game.aim_last = cast.aim
	input.press_key(KEY_SPACE)
	trial.step(10)
	trial.check(game.hp == 320. and boss.rime_open_until <= game.clock and cue().is_empty(),
			"Mist Step along the lane avoids damage through immunity and earns no counter")

	boss = enter_sanctum()
	boss.node.position = Vector3(-13.5, 0., 0.)
	game.player.position = Vector3(13.5, 0., 0.)
	game.telegraph(boss)
	cast = breath()
	game.player.position = Vector3(10., 0., 2.2)
	game.hazards_step(cast.left + .001)
	trial.check(game.hp == 320. and boss.rime_open_until <= game.clock,
			"A Wizard beyond the 25 m far end at lock earns no opening from a safe impact")

	game.join(5)
	var drake: Dictionary = game.enemies[0]
	game.telegraph(drake)
	cast = breath()
	trial.check(not cast.is_empty() and drake.get("rime_fx") == null and cue().is_empty(), "An Obsidian Drake retains ordinary White Breath")
	if not cast.is_empty():
		escape(cast)
		game.hazards_step(cast.left + .001)
		input.press_key(KEY_TAB)
		var hp_before: float = drake.hp
		input.press_key(KEY_4)
		trial.check(is_same(game.selected_enemy, drake) and is_equal_approx(hp_before - drake.hp, 76.)
				and cue().is_empty(), "Escaping another dragon's breath grants no Rimeheart damage")

func cleanup() -> void:
	var boss := enter_sanctum()
	game.telegraph(boss)
	var cast := breath()
	escape(cast)
	game.hazards_step(cast.left + .001)
	trial.check(boss.rime_open_until > game.clock, "The defeat trial begins with an open heart")
	game.damage_player(game.hp)
	trial.step(1)
	trial.check(game.hud.page == "result" and boss.rime_open_until <= game.clock and cue().is_empty(),
			"The Wizard's defeat clears the opening on the result screen")
	check_visual(boss, "")
	var old_fx = boss.rime_fx
	var retry := game.hud.modal.find_child("RetryExpedition", true, false) as Button
	if retry == null:
		trial.check(false, "The expedition result offers a retry")
		return
	retry.pressed.emit()
	boss = game.boss_actor()
	trial.check(game.enemies.size() == 1 and game.hp == 320. and boss.rime_open_until <= game.clock
			and not is_instance_valid(old_fx) and cue().is_empty(), "Retry rebuilds a single dragon with an idle heart")
	check_visual(boss, "")
	game.telegraph(boss)
	cast = breath()
	trial.step(10)
	check_visual(boss, "inhale")
	game.hit(boss, boss.hp)
	trial.step(1)
	trial.check(breath().is_empty() and game.hp == 320. and cue().is_empty()
			and not combat.spells[3].opportunity, "Killing Vaelora mid-inhale removes the warning and reward")
	check_visual(boss, "")
	old_fx = boss.rime_fx
	game.city()
	trial.check(not is_instance_valid(old_fx) and cue().is_empty(), "Returning to Lysmer removes the dragon's effect")

func run() -> Dictionary:
	var physics: bool = game.is_physics_processing()
	var zoom: float = game.world.distance
	var focus: int = game.profile.focus
	game.set_physics_process(false)
	game.profile.focus = 0
	await counter()
	exclusions()
	cleanup()
	game.profile.focus = focus
	game.world.distance = zoom
	game.city()
	game.hud.refresh(0.)
	game.set_physics_process(physics)
	return report

func film() -> void:
	if DisplayServer.get_name() == "headless" or trial.capture_path("Rimeheart-Frame-000").is_empty():
		trial.check(false, "Recording the Rimeheart film requires a rendered window and capture directory")
		return
	var zoom: float = game.world.distance
	var physics: bool = game.is_physics_processing()
	game.set_physics_process(false)
	var boss := enter_sanctum()
	game.charge = 69.
	var initial_hp: float = boss.hp
	var animators := game.allies_root.find_children("*", "AnimationPlayer", true, false) as Array
	for animator: AnimationPlayer in animators:
		animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	await input.settle()
	input.press_key(KEY_TAB)
	var events := {}
	for frame in 136:
		if frame == 48:
			var cast := breath()
			if cast.is_empty():
				trial.check(false, "White Breath is active at the filmed evade")
				break
			dodge_across(cast)
			events["step"] = frame
		if frame == 104:
			trial.check(boss.rime_open_until > game.clock, "The filmed lightning input reaches the exposed heart")
			input.press_key(KEY_4)
			events["arc"] = frame
			events["rime_ground"] = frame
		trial.step(2)
		for animator: AnimationPlayer in animators:
			if animator.is_playing(): animator.advance(1. / 30.)
		if not events.has("inhale") and not breath().is_empty(): events["inhale"] = frame
		if not events.has("rime_open") and boss.rime_open_until > game.clock:
			events["rime_open"] = frame
			events["frost"] = frame
		game.target_plate.refresh()
		game.hud.refresh(0.)
		await trial.snap("Rimeheart-Frame-%03d" % frame)
	trial.check(events.size() == 6 and is_equal_approx(initial_hp - boss.hp, 172.) and game.charge == 100.
			and game.hp == 320., "The filmed dodge and counter avoid 46 damage, deal 172 and ready Dragonsong")
	report["film_frames"] = 136
	report["film_fps"] = 30
	report["film_events"] = events
	game.world.distance = zoom
	game.city()
	game.hud.refresh(0.)
	game.set_physics_process(physics)

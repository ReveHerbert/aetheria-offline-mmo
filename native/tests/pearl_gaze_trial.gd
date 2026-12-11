extends RefCounted

var trial
var game

func _init(harness) -> void:
	trial = harness
	game = harness.g

func enter_vault() -> Dictionary:
	game.join(1)
	game.chamber = game.route().rooms.size() - 1
	game.enter_room()
	var boss: Dictionary = game.boss_actor()
	var center := Vector3(1.0, 0, -.62)
	boss.node.position = center
	game.player.position = center + Vector3(-2.55, 0, 2.64)
	game.world.distance = 16.4
	game.world.follow(game.player.position, 1., false)
	for ally in game.companions:
		ally.wait = 120.
	game.companions[0].node.position = center + Vector3(2.2, 0, 1.65)
	game.face(boss.node, game.player.position - center)
	return boss

func gaze() -> Dictionary:
	for h in game.hazards:
		if h.kind == "pearl_gaze":
			return h
	return {}

func check_party_iris(expected_slots: Array, message: String) -> void:
	game.hud.refresh(0.)
	var frames = game.hud.fight_hud.party_frames
	var marked := []
	for member in game.companions:
		if frames.is_gaze_exposed(member.slot):
			marked.append(member.slot)
	trial.check(marked == expected_slots, "%s (expected %s, saw %s)" % [message, expected_slots, marked])

func press_spell(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	trial.get_viewport().push_input(event, true)
	event.pressed = false
	trial.get_viewport().push_input(event, true)

func observatory_frame(boss: Dictionary) -> void:
	var distance: float = game.world.distance
	var camera_pose: Transform3D = game.world.camera.transform
	var light_pose: Transform3D = game.world.sky_light.transform
	var wizard_pose: Transform3D = game.player.transform
	var boss_pose: Transform3D = boss.node.transform
	game.player.position = game.bound(Vector3(1.7, 0, -1.7))
	boss.node.position = game.bound(Vector3(-.6, 0, -3.2))
	game.face(game.player, boss.node.position - game.player.position)
	game.face(boss.node, game.player.position - boss.node.position)
	game.world.distance = 21.5
	game.world.follow(game.player.position, 1., false)
	game.hud.refresh(0.)
	await trial.snap("Glasswater-Observatory")
	game.player.transform = wizard_pose
	boss.node.transform = boss_pose
	game.world.distance = distance
	game.world.camera.transform = camera_pose
	game.world.sky_light.transform = light_pose

func regression() -> void:
	var zoom: float = game.world.distance
	game.city()
	game.hud.open("finder")
	var journal = game.hud.modal.find_child("ExpeditionJournal", true, false)
	journal.select_destination(1)
	trial.check(journal._art.texture != null and journal._art.texture.resource_path == "res://art/glasswater_vault.png", "Glasswater Vault has its own painting in the journal")
	trial.check("Frostbind" in journal._lore.text, "The journal explains how to interrupt Velis")
	await trial.snap("Glasswater-Journal")
	game.hud.close()
	var boss := enter_vault()
	trial.check(boss.get("velis", false) and boss.figure.scene_file_path.ends_with("/velis.scn"), "Glasswater Vault ends with Velis's aquatic rig")
	trial.check(game.world.stage.scene_file_path.ends_with("/glassvault.tscn"), "Velis fights in the Glasswater Vault arena")
	trial.check(game.sfx.has("pearl_draw") and game.sfx.has("pearl_impact") and game.sfx.has("pearl_break"), "All three Pearl Gaze cues are in the build")
	await observatory_frame(boss)
	# Let the encounter select its first attack without prescribing a cast.
	for i in 200:
		trial.step(1)
		if not gaze().is_empty(): break
	var wave := gaze()
	trial.check(not wave.is_empty(), "Velis opens phase one with Pearl Gaze")
	if wave.is_empty():
		return
	trial.check(not wave.open and is_equal_approx(wave.max, 2.4) and is_equal_approx(wave.r, 6.0), "Pearl Gaze begins with a closed eye and a six-meter warning")
	var center: Vector3 = wave.pos
	var ally: Dictionary = game.companions[0]
	var edge: Dictionary = game.companions[1]
	var runner: Dictionary = game.companions[2]
	var fallen: Dictionary = game.companions[3]
	ally.node.position = center + Vector3.RIGHT * 5.9
	edge.node.position = center + Vector3.LEFT * 6.0
	runner.node.position = center + Vector3.BACK * 6.1
	fallen.node.position = center + Vector3.FORWARD * 2.0
	fallen.hp = 0.
	check_party_iris([ally.slot], "The sealed cast marks the living ally at 5.9 m and spares 6 m, 6.1 m and a fallen ally")
	fallen.hp = fallen.max_hp
	var hp_before: float = boss.hp
	press_spell(KEY_2)
	trial.check(is_equal_approx(hp_before - boss.hp, 47.) and boss.gaze_breaks == 0 and not gaze().is_empty(), "An early Frostbind hits without breaking the closed iris")
	var cast_left: float = wave.left
	trial.key(KEY_ESCAPE)
	trial.step(20)
	trial.check(is_equal_approx(cast_left, wave.left), "Pausing freezes the iris and its warning")
	trial.key(KEY_ESCAPE)
	for i in 145:
		if wave.left <= 1.53: break
		trial.step(1)
	trial.check(not wave.open, "The iris still shields Velis before 0.9 seconds")
	trial.step(5)
	trial.check(wave.open, "The iris opens after 0.9 seconds")
	# Cross the rim without advancing AI or health, so only positions change the HUD.
	ally.node.position = center + Vector3.RIGHT * 5.9
	edge.node.position = center + Vector3.LEFT * 6.0
	runner.node.position = center + Vector3.BACK * 6.1
	fallen.node.position = center + Vector3.FORWARD * 2.0
	check_party_iris([ally.slot, fallen.slot], "The open cast marks both standing allies inside the disk")
	ally.node.position = center + Vector3.RIGHT * 6.1
	runner.node.position = center + Vector3.BACK * 5.9
	check_party_iris([runner.slot, fallen.slot], "The iris follows an ally entering the disk and clears the ally who leaves")
	await trial.snap("Pearl-Gaze-Party-Iris")

	# Resolve directly to compare the frame warnings with damage at these exact positions.
	game.player.position = center + Vector3.LEFT * 2.
	game.hazards_step(wave.left + .02)
	check_party_iris([], "Impact clears the iris on every party frame")
	trial.check(gaze().is_empty() and is_equal_approx(game.hp, 320. - game.GAZE_DAMAGE), "The unanswered gaze hits the Wizard once")
	trial.check(is_equal_approx(runner.hp, runner.max_hp - game.GAZE_DAMAGE * .78) and is_equal_approx(fallen.hp, fallen.max_hp - game.GAZE_DAMAGE * .78), "Both allies with an iris take Pearl Gaze damage")
	trial.check(is_equal_approx(ally.hp, ally.max_hp) and is_equal_approx(edge.hp, edge.max_hp), "The ally at 6.1 m and the ally on the 6 m rim are unharmed")
	trial.step(9)
	game.hud.refresh(0.)
	await trial.snap("Pearl-Gaze-Impact")
	game.hazards_step(.75)
	trial.check(is_equal_approx(game.hp, 320. - game.GAZE_DAMAGE) and is_equal_approx(runner.hp, runner.max_hp - game.GAZE_DAMAGE * .78), "The spent gaze cannot strike twice")
	game.cooldowns[2] = 0.
	game.mana = 100.
	press_spell(KEY_2)
	trial.check(boss.gaze_breaks == 0 and boss.exposed_until <= game.clock, "Frostbind after the blast cannot retroactively expose the iris")

	boss = enter_vault()
	game.telegraph(boss)
	trial.step(75)
	wave = gaze()
	trial.check(not wave.is_empty() and wave.open, "A fresh cast presents the interrupt window")
	if wave.is_empty():
		return
	game.companions[0].node.position = wave.pos + Vector3.RIGHT * 2.0
	game.hud.refresh(0.)
	trial.check(game.hud.fight_hud.party_frames.is_gaze_exposed(0), "The Warden shows the iris before Frostbind")
	trial.check(game.hud.fight_hud.spells[1].opportunity, "The ready Frostbind key lights up when the iris opens")
	await trial.snap("Pearl-Gaze-Open")
	hp_before = boss.hp
	press_spell(KEY_2)
	check_party_iris([], "Frostbind clears the iris from every party frame before impact")
	trial.check(not game.hud.fight_hud.spells[1].opportunity, "Frostbind's action-bar cue clears after the interruption")
	trial.check(gaze().is_empty() and boss.gaze_breaks == 1 and boss.mark > 0., "Frostbind interrupts the open iris and marks Velis")
	trial.check(is_equal_approx(boss.exposed_until - game.clock, 2.8), "Breaking Pearl Gaze opens a 2.8-second response")
	press_spell(KEY_3)
	trial.step(36)
	trial.check(is_equal_approx(hp_before - boss.hp, 47. + 318.) and boss.mark == 0. and boss.gaze_breaks == 1, "The marked Falling Star shatters the exposed iris once for 318 damage")
	game.hud.refresh(0.)
	await trial.snap("Pearl-Gaze-Shatter")
	game.cooldowns[3] = 0.
	game.mana = 100.
	hp_before = boss.hp
	press_spell(KEY_3)
	trial.step(36)
	trial.check(is_equal_approx(hp_before - boss.hp, 106.), "Exposing Velis alone gives an unmarked Falling Star no shatter bonus")
	boss.wait = 100.
	trial.step(148)
	trial.check(boss.exposed_until <= game.clock and game.hp == 320., "Interruption cancels the blast and the exposure expires")
	game.cooldowns[2] = 0.
	game.cooldowns[3] = 0.
	game.mana = 100.
	hp_before = boss.hp
	press_spell(KEY_2)
	press_spell(KEY_3)
	trial.step(36)
	trial.check(is_equal_approx(hp_before - boss.hp, 47. + 212.), "A later marked Falling Star returns to ordinary shatter damage")

	boss = enter_vault()
	game.telegraph(boss)
	wave = gaze()
	center = wave.pos
	game.player.position = center + Vector3.LEFT * 7.
	for member in game.companions:
		member.node.position = center + Vector3.RIGHT.rotated(Vector3.UP, 1.2 * member.slot) * 1.6
	trial.step(147)
	trial.check(game.hp == 320. and game.companions.all(func(member): return member.hp == member.max_hp), "The Wizard outside the disk and all four evading companions survive the gaze unhurt")

	boss = enter_vault()
	game.telegraph(boss)
	wave = gaze()
	game.player.position = wave.pos
	game.hazards_step(wave.left - .13)
	game.cast(6)
	trial.step(10)
	trial.check(game.hp == 320. and gaze().is_empty(), "Mist Step's invulnerability evades the gaze inside the disk")
	game.invulnerable = 100.
	var cycle: int = boss.cycle
	var saw_other := false
	for i in 2400:
		trial.step(1)
		if boss.cycle > cycle and gaze().is_empty(): saw_other = true
		if not gaze().is_empty(): break
	trial.check(saw_other and not gaze().is_empty(), "Pearl Gaze returns after a different attack in the ordinary rotation")
	game.hit(boss, boss.hp)
	trial.step(1)
	trial.check(gaze().is_empty() and boss.exposed_until <= game.clock, "Killing Velis cancels its pending gaze")
	boss = enter_vault()
	trial.check(boss.gaze_breaks == 0 and boss.exposed_until <= game.clock and gaze().is_empty(), "Retrying starts with an intact iris")
	check_party_iris([], "A fresh chamber carries no party iris from the previous attempt")
	game.hit(boss, boss.max_hp * .53)
	boss.wait = 0.
	trial.step(1)
	trial.check(boss.phase == 1 and not gaze().is_empty(), "Velis opens phase two with Pearl Gaze")
	game.chamber = 0
	game.enter_room()
	trial.check(gaze().is_empty() and game.enemies.all(func(e): return not e.velis), "Leaving the vault's boss chamber clears its cast")
	game.city()
	game.world.distance = zoom

func capture_buffer(label: String, pending: Dictionary) -> void:
	var path: String = trial.capture_path(label)
	if path != "" and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		pending[path] = trial.get_viewport().get_texture().get_image()

func live() -> Dictionary:
	var boss := enter_vault()
	var sample := {"gpu": RenderingServer.get_video_adapter_name(), "physics_hz": Engine.physics_ticks_per_second}
	# A live Warden occupies the boss. Hold party damage for the first cast
	# so the measured shatter belongs to the two spells sent by this trial.
	var origin: Vector3 = game.player.position + Vector3.LEFT * 2.
	game.player.position = origin
	game.world.follow(origin, 1., false)
	# Navigation goes through the viewport's GUI before it reaches the floor.
	# Let the new combat HUD replace the harbor dock and the camera settle
	# before projecting the destination into that viewport.
	if not await trial.wait_live(func(): return game.run_clock >= .05 and game.hud.fight_hud.visible and not game.hud.harbor_dock.visible, 3., "The combat viewport replaces the harbor before input"):
		return sample
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	var stand: Vector3 = boss.node.position + Vector3(-2.6, 0, 2.25)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.position = game.world.camera.unproject_position(stand)
	click.pressed = true
	trial.get_viewport().push_input(click, true)
	click.pressed = false
	trial.get_viewport().push_input(click, true)
	var accepted: bool = game.walk_target != null and game.walk_target.distance_to(stand) < .02
	trial.check(accepted, "The ground click reaches the requested point in the combat viewport")
	if not accepted:
		sample["screen_click"] = str(click.position)
		sample["expected_ground"] = str(stand)
		sample["actual_target"] = str(game.walk_target)
		return sample
	if not await trial.wait_live(func(): return game.walk_target == null and game.player.position.distance_to(stand) < .20, 4., "Live right-click moves the Wizard into the cast radius"):
		return sample
	sample["walked_m"] = snappedf(origin.distance_to(game.player.position), .01)
	if not await trial.wait_live(func(): return not gaze().is_empty(), 5., "Velis selects Pearl Gaze on the live clock"):
		return sample
	var wave := gaze()
	var impact_clock: float = game.clock + wave.left
	var pending := {}
	trial.check(not wave.open and game.player.position.distance_to(wave.pos) < wave.r, "The Wizard sees the sealed iris from inside the danger zone")
	if not await trial.wait_live(func(): return wave.open and wave.left <= 1.20, 4., "The live iris opens for Frostbind"):
		return sample
	await capture_buffer("Pearl-Gaze-Open-Live", pending)
	var hp_before: float = boss.hp
	sample["interrupt_at_s"] = snappedf(wave.max - wave.left, .001)
	press_spell(KEY_2)
	trial.check(boss.gaze_breaks == 1 and gaze().is_empty() and boss.exposed_until > game.clock, "Physical 2 interrupts the open live cast")
	press_spell(KEY_3)
	if not await trial.wait_live(func(): return game.meteors.is_empty() and boss.mark == 0. and boss.hp < hp_before - 47., 3., "Physical 3 shatters the exposed iris before it closes"):
		return sample
	sample["spell_damage"] = hp_before - boss.hp
	sample["gaze_breaks"] = boss.gaze_breaks
	trial.check(is_equal_approx(sample.spell_damage, 365.) and game.hp == 320., "The two spells deal 365 damage and the interrupted cast never hits the Wizard")
	await capture_buffer("Pearl-Gaze-Shatter-Live", pending)
	if not await trial.wait_live(func(): return game.clock >= impact_clock + .12, 4., "The original Pearl Gaze impact time passes"):
		return sample
	sample["wizard_hp_after_impact_time"] = game.hp
	trial.check(game.hp == 320. and gaze().is_empty(), "No delayed impact reaches the Wizard after interruption")
	for path in pending:
		trial.save_frame(pending[path], path)
	return sample

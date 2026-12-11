extends RefCounted

var trial
var game
var input
var report := {}

func _init(harness, viewport_input) -> void:
	trial = harness
	game = harness.g
	input = viewport_input

func check_plate(enemy: Dictionary, state: String) -> void:
	game.target_plate.refresh()
	var plate = game.target_plate.face
	trial.check(plate.is_visible_in_tree() and is_same(plate.target, enemy) and plate.shatter_state == state,
			"%s shows the shatter state '%s' (saw '%s')" % [enemy.tag, state, plate.shatter_state])
	if state != "":
		trial.check(not plate.shatter_text.is_empty(), "The %s state draws a cue on the selected target" % state)
		trial.check(trial.get_viewport().get_visible_rect().grow(1.).encloses(plate.panel_rect),
				"The %s panel fits inside the expedition viewport" % state)

func visible_sigil(enemy: Dictionary) -> bool:
	var sigil = enemy.get("shatter_sigil")
	return is_instance_valid(sigil) and sigil.is_visible_in_tree() and not sigil.fracturing

func select_velis() -> Dictionary:
	var vault = preload("res://tests/pearl_gaze_trial.gd").new(trial)
	var boss: Dictionary = vault.enter_vault()
	game.world.distance = 12.8
	game.world.follow(game.player.position, 1., false)
	game.hud.refresh(0.)
	await input.settle()
	input.motion(trial.get_viewport().get_visible_rect().get_center())
	input.press_key(KEY_TAB)
	trial.check(is_same(game.selected_enemy, boss) and game.companions.size() == 4,
			"Tab selects Velis in the five-member expedition")
	game.telegraph(boss)
	return boss

func exposed_iris() -> void:
	var boss: Dictionary = await select_velis()
	trial.step(63)
	var full_hp: float = boss.hp
	input.press_key(KEY_2)
	var frost_hp: float = boss.hp
	trial.check(boss.gaze_breaks == 1 and is_equal_approx(full_hp - frost_hp, 47.),
			"Physical 2 interrupts the open iris and deals 47 Frostbind damage")
	if not visible_sigil(boss):
		trial.check(false, "Frostbind attaches a visible mark to Velis")
		return
	var sigil = boss.shatter_sigil
	trial.step(43)
	check_plate(boss, "ready")
	var combat = game.hud.fight_hud
	trial.check(combat.pearl_followup(boss.exposed_until-game.clock) == "[3] Shatter the mark" and
			combat.pearl_followup(.1) == "Gaze interrupted", "Velis only offers a bonus shatter with enough time for impact")
	var shard: MeshInstance3D = sigil.get_node_or_null("Shard0")
	if not is_instance_valid(shard) or shard.mesh == null:
		trial.check(false, "The mark contains three-dimensional fracture geometry")
		return
	var resting: Vector3 = shard.position
	trial.check(is_equal_approx(boss.hp, frost_hp) and boss.exposed_until > game.clock,
			"The mark remains visible after the Frostbind impact clears, with Velis still exposed")
	game.hud.refresh(0.)
	await trial.snap("Shatter-Mark")
	input.press_key(KEY_3)
	if game.meteors.size() != 1:
		trial.check(false, "Physical 3 launches a Falling Star at the marked iris")
		return
	check_plate(boss, "in_flight")
	trial.check(combat.pearl_followup(boss.exposed_until-game.clock) == "Star in flight",
			"Velis tracks a meteor inbound to the exposed iris")
	trial.step(32)
	trial.check(not game.meteors.is_empty() and visible_sigil(boss) and is_equal_approx(boss.hp, frost_hp),
			"The selected mark persists and deals no damage while the meteor approaches")
	var remaining: float = boss.mark
	input.press_key(KEY_ESCAPE)
	trial.step(12)
	game.target_plate.refresh()
	trial.check(game.hud.page == "pause" and not game.target_plate.face.visible and is_equal_approx(remaining, boss.mark),
			"Pausing hides the projected mark cue and freezes the approaching meteor")
	input.press_key(KEY_ESCAPE)
	trial.step(12)
	var damage: float = frost_hp - boss.hp
	report["exposed_damage"] = damage
	trial.check(game.meteors.is_empty() and is_zero_approx(boss.mark) and boss.shatter_sigil == null and
			is_instance_valid(sigil) and sigil.fracturing and sigil.is_visible_in_tree() and is_equal_approx(damage, 318.),
			"Impact fractures the same sigil, consumes the mark and hits the exposed iris once for 318")
	trial.check(is_instance_valid(shard) and shard.position.y > resting.y and shard.position.distance_to(resting) > .3,
			"A visible fragment has lifted and moved away from its resting clasp at impact")
	check_plate(boss, "")
	trial.check(combat.pearl_followup(boss.exposed_until-game.clock) == "Iris shattered",
			"The encounter confirms an actual exposed shatter")
	game.hud.refresh(0.)
	await trial.snap("Shatter-Impact")
	trial.step(36)
	await input.settle()
	trial.check(not is_instance_valid(sigil) and is_equal_approx(frost_hp - boss.hp, 318.),
			"The exposed fragments finish without striking Velis again")

func enter_group() -> void:
	# Four ordinary Reef Wardens survive both the marked and unmarked hits.
	game.join(6)
	var positions := [Vector3.ZERO, Vector3.RIGHT * 1.8, Vector3.RIGHT * 5.2, Vector3.LEFT * 6.]
	for index in game.enemies.size():
		var enemy: Dictionary = game.enemies[index]
		enemy.node.position = positions[index]
		enemy.cast = 120.
		enemy.wait = 120.
	for ally in game.companions:
		ally.wait = 120.
	game.player.position = Vector3(0., 0., 3.)
	game.world.follow(game.player.position, 1., false)
	game.hud.refresh(0.)
	input.press_key(KEY_TAB)

func moving_group() -> void:
	enter_group()
	var target: Dictionary = game.enemies[0]
	var neighbor: Dictionary = game.enemies[1]
	var arriving: Dictionary = game.enemies[2]
	var distant: Dictionary = game.enemies[3]
	input.press_key(KEY_2)
	trial.check(visible_sigil(target) and visible_sigil(neighbor) and not visible_sigil(arriving) and not visible_sigil(distant),
			"Frostbind displays an individual sigil on each of the two targets it marks")
	if not visible_sigil(target) or not visible_sigil(neighbor): return
	var missed_sigil = target.shatter_sigil
	var hit_sigil = neighbor.shatter_sigil
	var original_pos: Vector3 = missed_sigil.global_position
	input.press_key(KEY_3)
	trial.step(8)
	input.press_key(KEY_TAB)
	game.target_plate.refresh()
	trial.check(is_same(game.selected_enemy, neighbor) and game.target_plate.face.flight_left < 0.,
			"Selecting another marked enemy does not assign it the original cast")
	input.press_key(KEY_TAB, true)
	var movement := Vector3.RIGHT * 4.2
	target.node.position += movement
	arriving.node.position = Vector3.BACK
	trial.step(1)
	check_plate(target, "off_target")
	trial.check((missed_sigil.global_position - original_pos).is_equal_approx(movement),
			"The existing sigil follows the marked enemy outside the ground impact")
	trial.step(28)
	var normal: float = neighbor.max_hp - 47. - neighbor.hp
	var unmarked: float = arriving.max_hp - arriving.hp
	report["ordinary_damage"] = normal
	report["unmarked_damage"] = unmarked
	trial.check(is_equal_approx(normal, 212.) and neighbor.shatter_sigil == null and is_instance_valid(hit_sigil) and hit_sigil.fracturing,
			"The marked neighbor inside the ground impact shatters for 212")
	trial.check(is_equal_approx(unmarked, 106.) and arriving.shatter_sigil == null and distant.hp == distant.max_hp,
			"The unmarked arrival takes 106 damage and the distant Warden is unharmed")
	trial.check(is_same(target.shatter_sigil, missed_sigil) and visible_sigil(target) and is_equal_approx(target.max_hp - target.hp, 47.),
			"The original enemy keeps its mark and takes no meteor damage outside the radius")
	check_plate(target, "cooldown")
	game.hit(target, target.hp)
	game.target_plate.refresh()
	trial.check(target.shatter_sigil == null and game.selected_enemy.is_empty() and not game.target_plate.face.visible,
			"Defeating the marked target clears its sigil and target plate")
	await input.settle()
	trial.check(not is_instance_valid(missed_sigil), "The dead target leaves no mark in the arena")

func expiry() -> void:
	enter_group()
	var enemy: Dictionary = game.enemies[0]
	input.press_key(KEY_2)
	if not visible_sigil(enemy):
		trial.check(false, "The expiry trial begins with the living target marked")
		return
	var sigil = enemy.shatter_sigil
	var frost_hp: float = enemy.hp
	trial.step(185)
	check_plate(enemy, "too_late")
	input.press_key(KEY_3)
	check_plate(enemy, "flight_late")
	trial.step(28)
	trial.check(enemy.mark == 0. and enemy.shatter_sigil == null and game.meteors.size() == 1 and is_equal_approx(frost_hp, enemy.hp),
			"The mark naturally expires before the late meteor arrives")
	await input.settle()
	trial.check(not is_instance_valid(sigil), "An expired mark leaves no fragments")
	trial.step(16)
	trial.check(game.meteors.is_empty() and is_equal_approx(frost_hp - enemy.hp, 106.),
			"A late meteor resolves as an ordinary unmarked hit")
	game.cooldowns[2] = 0.
	game.mana = 100.
	input.press_key(KEY_2)
	var abandoned = enemy.shatter_sigil
	trial.check(visible_sigil(enemy), "A fresh Frostbind can mark the surviving enemy again")
	game.chamber += 1
	game.enter_room()
	await input.settle()
	trial.check(not is_instance_valid(abandoned) and game.selected_enemy.is_empty() and
			game.enemies.all(func(e): return e.shatter_sigil == null),
			"A chamber transition removes the previous sigils and starts with unmarked enemies")

func run() -> Dictionary:
	var physics: bool = game.is_physics_processing()
	var zoom: float = game.world.distance
	var focus: int = game.profile.focus
	game.set_physics_process(false)
	game.profile.focus = 0
	await exposed_iris()
	await moving_group()
	await expiry()
	game.profile.focus = focus
	game.world.distance = zoom
	game.city()
	game.hud.refresh(0.)
	game.set_physics_process(physics)
	return report

func film() -> void:
	if DisplayServer.get_name() == "headless" or trial.capture_path("Shatter-Frame-000").is_empty():
		trial.check(false, "Recording the shatter film requires a rendered window and a capture directory")
		return
	var zoom: float = game.world.distance
	var focus: int = game.profile.focus
	var physics: bool = game.is_physics_processing()
	game.profile.focus = 0
	game.set_physics_process(false)
	var boss: Dictionary = await select_velis()
	var full_hp: float = boss.hp
	trial.step(16)
	for frame in 112:
		if frame == 32:
			input.press_key(KEY_2)
		if frame == 73:
			input.press_key(KEY_3)
		trial.step(2)
		game.target_plate.refresh()
		game.hud.refresh(0.)
		await trial.snap("Shatter-Frame-%03d" % frame)
	var damage: float = full_hp - boss.hp
	trial.check(boss.gaze_breaks == 1 and is_zero_approx(boss.mark) and is_equal_approx(damage, 365.),
			"The filmed interrupt and Falling Star deal 365 damage together")
	report["film_frames"] = 112
	report["film_fps"] = 30
	report["film_damage"] = damage
	game.profile.focus = focus
	game.world.distance = zoom
	game.city()
	game.hud.refresh(0.)
	game.set_physics_process(physics)

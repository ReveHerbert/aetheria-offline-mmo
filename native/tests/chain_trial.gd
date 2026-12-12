extends RefCounted

const STATIONS := [
	Vector3(-1.8, 0, -1.7), Vector3(1.15, 0, -.8), Vector3(4.3, 0, -2.6),
	Vector3(6.3, 0, .6), Vector3(8.7, 0, -1.4), Vector3(11.1, 0, .4),
]

var trial
var input
var game
var report := {"reach": [], "lit_diamonds": []}

func _init(harness, viewport_input) -> void:
	trial = harness
	input = viewport_input
	game = trial.g

func stage(focus: int, extended := false) -> void:
	game.profile.focus = focus
	# The normal Ossuary room has four Wardens. Spawn two extra through the
	# same room loader only for the five-target equipment limit.
	var room: Dictionary = game.routes[6].rooms[0]
	var original: String = room.roster
	if extended: room.roster = "CCCCCC"
	game.join(6)
	room.roster = original
	for index in game.enemies.size():
		var foe: Dictionary = game.enemies[index]
		foe.node.position = STATIONS[index]
		foe.cast = 120.
		foe.wait = 120.
	for ally in game.companions:
		ally.wait = 120.
	game.player.position = Vector3(-2.2, 0, 2.1)
	game.world.distance = 15.
	game.world.follow(game.player.position, 1., false)
	game.hud.refresh(0.)
	input.motion(trial.get_viewport().get_visible_rect().get_center())
	input.press_key(KEY_TAB)
	trial.check(is_same(game.selected_enemy, game.enemies[0]) and game.companions.size() == 4,
			"Tab selects the first Warden with all four native companions present")

func damage() -> Array:
	return game.enemies.map(func(enemy): return float(enemy.max_hp - enemy.hp))

func check_damage(expected: Array, description: String) -> void:
	var actual := damage()
	var matches := actual.size() == expected.size()
	if matches:
		for i in expected.size():
			if not is_equal_approx(actual[i], expected[i]): matches = false
	trial.check(matches, "%s (saw %s)" % [description, actual])

func test_card(count: int, limit: int) -> void:
	var hud = game.hud
	hud.refresh(0.)
	var card = hud.spell_tip
	var caption := "%d of %d targets in reach" % [count, limit]
	var found: bool = card.text_blocks.any(func(line): return line.caption == caption)
	trial.check(hud.tip_slot == 3 and card.is_visible_in_tree() and card.details.get("chain_count") == count
			and card.details.get("chain_limit") == limit and found, "The open Chain Lightning card reads " + caption)
	report.reach.append(count)
	if DisplayServer.get_name() == "headless" or not found: return
	# Count the filled centers in the rendered tooltip, including the empty-chain state.
	await trial.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var viewport: Viewport = trial.get_viewport()
	var frame: Image = viewport.get_texture().get_image()
	var factor := Vector2(frame.get_size()) / viewport.get_visible_rect().size
	var lit := 0
	for i in limit:
		var local_point := Vector2(card.CARD_WIDTH - card.MARGIN - 5 - 17 * (limit - 1 - i), card.chain_center_y)
		var pixel := Vector2i((card.get_global_transform_with_canvas() * local_point * factor).round())
		var within := Rect2i(Vector2i.ZERO, frame.get_size()).has_point(pixel)
		trial.check(within, "The whole chain diagram stays inside the window")
		if within and frame.get_pixelv(pixel).get_luminance() > .38: lit += 1
	trial.check(lit == count, "The rendered card fills %d path markers (saw %d)" % [count, lit])
	report.lit_diamonds.append(lit)

func inspect_reach() -> void:
	stage(1)
	await input.settle()
	var hud = game.hud
	input.motion(input.center(hud.fight_hud.spells[3]))
	hud.refresh(.22)
	await test_card(4, 5)
	await trial.snap("Chain-Lightning-Reach")
	for i in range(1, game.enemies.size()):
		game.enemies[i].node.position = Vector3(6.8 + i * .2, 0., 2.)
	await test_card(1, 5)
	for enemy in game.enemies: game.hit(enemy, enemy.hp)
	await test_card(0, 5)

func ordinary_cast() -> void:
	stage(0)
	var before: float = game.mana
	input.press_key(KEY_4)
	trial.check(is_equal_approx(before - game.mana, 24.) and is_equal_approx(game.cooldowns[4], 3.6),
			"The physical 4 key spends 24 mana and starts one recharge")
	check_damage([76., 0., 0., 0.], "Only the selected enemy takes the opening strike")
	trial.step(6)
	input.press_key(KEY_ESCAPE)
	trial.step(40)
	check_damage([76., 0., 0., 0.], "A paused cast cannot discharge another link")
	trial.check(game.hud.page == "pause", "The pause menu owns the window during the suspended chain")
	input.press_key(KEY_ESCAPE)
	trial.step(3)
	var second := 76. * .85
	check_damage([76., second, 0., 0.], "The second enemy takes one jump on the ninth combat tick")
	trial.step(3)
	var strokes: Array = game.magic.flashes.filter(func(f): return f.has("chain_stroke"))
	var visible_meshes := 0
	for effect in strokes:
		var stroke := effect.node as MeshInstance3D
		if is_instance_valid(stroke) and stroke.is_visible_in_tree() and stroke.mesh != null and stroke.mesh.get_surface_count() == 1:
			visible_meshes += 1
	trial.check(visible_meshes == 2, "Two successive rendered strokes overlap in the Ossuary")
	report["overlapping_strokes"] = visible_meshes
	game.hud.refresh(0.)
	game.target_plate.refresh()
	await trial.snap("Chain-Lightning-Path")
	trial.step(34)
	var third := second * .85
	check_damage([76., second, third, 0.], "The basic spell hits three different enemies and leaves the fourth intact")
	report["ordinary_damage"] = damage()

func test_equipment() -> void:
	stage(1, true)
	trial.check(game.chain_target_count(game.selected_enemy) == 5, "The focus forecasts five of the six reachable enemies")
	input.press_key(KEY_4)
	game.profile.focus = 0
	trial.step(45)
	check_damage([76., 76.*.85, 76.*pow(.85,2), 76.*pow(.85,3), 76.*pow(.85,4), 0.],
			"A five-link cast keeps its equipped focus for the entire discharge")
	report["focus_damage"] = damage()

func moving_and_departing() -> void:
	stage(0)
	input.press_key(KEY_4)
	# The initially closest neighbor falls before the next hop. The third Warden
	# walks into reach while the last has moved outside the next strike's radius.
	var fallen: Dictionary = game.enemies[1]
	game.hit(fallen, fallen.hp)
	game.enemies[2].node.position = Vector3(-.2,0.,-.5)
	game.enemies[3].node.position = Vector3(8.,0.,1.4)
	trial.step(40)
	check_damage([76., fallen.max_hp, 76.*.85, 0.], "The live chain skips a dead neighbor and ends at the gap")
	stage(0)
	input.press_key(KEY_4)
	var conductor: Dictionary = game.enemies[0]
	game.hit(conductor, conductor.hp)
	conductor.node.position = Vector3(-11., 0., 4.)
	trial.step(12)
	check_damage([conductor.max_hp, 76.*.85, 0., 0.],
			"A defeated conductor leaves the next jump at the point where it was struck")
	stage(0)
	input.press_key(KEY_4)
	game.chamber += 1
	game.enter_room()
	for ally in game.companions: ally.wait = 120.
	trial.step(31)
	trial.check(game.enemies.all(func(foe): return is_equal_approx(foe.hp, foe.max_hp)),
			"An unfinished chain cannot hit the next chamber's roster")

func run() -> Dictionary:
	var physics: bool = game.is_physics_processing()
	var focus: int = game.profile.focus
	var zoom: float = game.world.distance
	game.set_physics_process(false)
	await inspect_reach()
	await ordinary_cast()
	test_equipment()
	moving_and_departing()
	game.profile.focus = focus
	game.world.distance = zoom
	game.city()
	game.hud.refresh(0.)
	game.set_physics_process(physics)
	return report

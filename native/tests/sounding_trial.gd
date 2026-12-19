extends RefCounted

const FLOOR := ^"Joint0/Joint1/Joint2"
const FINISH := preload("res://code/sounding_slate.gdshader")

var trial
var game
var input
var report := {"galleries": 0, "field_cast": false, "other_courts": 0}

func _init(harness, viewport_input) -> void:
	trial = harness
	game = trial.g
	input = viewport_input

func inspect_gallery(index: int) -> void:
	var stage: Node3D = game.world.stage
	var deck := stage.get_node(FLOOR) as MeshInstance3D
	var surface := deck.get_surface_override_material(0) as ShaderMaterial
	var original := deck.mesh.surface_get_material(0) as StandardMaterial3D
	var local_finish := surface != null and surface.shader == FINISH and deck.get_active_material(0) == surface
	trial.check(local_finish and surface.get_shader_parameter("second_gallery") == (index == 1),
			"The correct local slate finish is visible in gallery %d" % (index + 1))
	trial.check(original != null and original.albedo_texture != null and original.albedo_texture.resource_path == "res://art/paving.webp",
			"The shared deck retains its baked paving material")
	var west := stage.get_node_or_null("WestLantern") as MeshInstance3D
	var east := stage.get_node_or_null("EastLantern") as MeshInstance3D
	var paired := west != null and east != null and west.mesh != null and west.mesh == east.mesh
	trial.check(paired and west.position.x < 0. and east.position.x > 0. and west.is_visible_in_tree() and east.is_visible_in_tree(),
			"Both lanterns share the same cage mesh on opposite sides of the carving")
	var choir := stage.get_node_or_null("BronzeBells") as MultiMeshInstance3D
	if index == 0:
		var count := choir.multimesh.instance_count if choir and choir.multimesh else 0
		trial.check(count == 6,"All six bells have cast shoulders facing the entrance")
		report["bells"] = count
	else:
		trial.check(choir == null,"The reef keeps its open north arcade")
	if paired and local_finish: report.galleries += 1

func walk_gallery(index: int) -> void:
	await input.settle()
	var center: Vector2 = trial.get_viewport().get_visible_rect().get_center()
	for i in 12: input.click(center, MOUSE_BUTTON_WHEEL_UP)
	input.click(center, MOUSE_BUTTON_WHEEL_DOWN)
	var destination := Vector3(-.5, 0., -1.7)
	input.click(game.world.camera.unproject_position(destination), MOUSE_BUTTON_RIGHT)
	trial.check(game.walk_target != null, "Right-click sets a destination in the gallery")
	trial.step(82)
	trial.check(game.player.position.distance_to(destination) < .15 and game.companions.size() == 4,
			"The Wizard reaches the carved walk with four companions")
	trial.check(game.world.camera.is_current() and is_equal_approx(game.world.distance, 14.1),
			"The regular expedition camera follows the Wizard at the chosen zoom")
	await trial.snap("Sounding-Gallery-%d" % (index + 1))
	if index == 0:
		input.press_key(KEY_TAB)
		trial.check(not game.selected_enemy.is_empty(), "Tab selects a live enemy")
		input.press_key(KEY_2)
		trial.step(5)
		report.field_cast = game.cooldowns[2] > 0. and game.cast_time > 0. and game.enemies.any(func(e): return e.mark > 0.)
		trial.check(report.field_cast, "Frostbind marks an enemy during combat on the new floor")
		await trial.snap("Sounding-Frostbind")

func run() -> Dictionary:
	var physics: bool = game.is_physics_processing()
	var zoom: float = game.world.distance
	game.set_physics_process(false)
	game.join(0)
	for index in 2:
		if index == 1:
			game.chamber = 1
			game.enter_room()
		inspect_gallery(index)
		await walk_gallery(index)
	game.chamber = 2
	game.enter_room()
	# The crypt has its own floor. Two other expeditions reuse the gallery scenes.
	for site in [0, 2, 3]:
		if site != 0: game.join(site)
		var stage: Node3D = game.world.stage
		var deck := stage.get_node(FLOOR) as MeshInstance3D
		var intact := not stage.has_node("WestLantern") and not stage.has_node("EastLantern") and deck.get_active_material(0) == deck.mesh.surface_get_material(0)
		trial.check(intact, "The original lighting fixtures and deck remain in %s" % game.room().get("name", game.route().name))
		if intact: report.other_courts += 1
	game.world.distance = zoom
	game.city()
	game.set_physics_process(physics)
	return report

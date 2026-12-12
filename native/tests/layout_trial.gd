extends RefCounted

var trial
var game
var hud
var combat
var report := {}
var default_frost_center: Vector2

func _init(harness) -> void:
	trial = harness
	game = harness.g
	hud = game.hud
	combat = hud.fight_hud

func settle() -> void:
	# Two frames let deferred menu removal and container sorting complete.
	await trial.get_tree().process_frame
	await trial.get_tree().process_frame

func prepare_window(args: PackedStringArray) -> bool:
	var requested := Vector2i.ZERO
	for arg in args:
		if not arg.begins_with("--layout-size="): continue
		var parts := arg.trim_prefix("--layout-size=").split("x")
		if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
			trial.check(false, "Expected --layout-size=WIDTHxHEIGHT")
			return false
		requested = Vector2i(parts[0].to_int(), parts[1].to_int())
		if requested.x <= 0 or requested.y <= 0:
			trial.check(false, "Both requested window dimensions must be positive")
			return false
	report["requested_px"] = [requested.x, requested.y] if requested != Vector2i.ZERO else null
	if DisplayServer.get_name() == "headless":
		report["render_px"] = null
		report["window_px"] = null
		return true
	var window: Window = trial.get_tree().root
	if requested != Vector2i.ZERO:
		window.mode = Window.MODE_WINDOWED
		await settle()
		window.size = requested
		trial.expected_capture_pixels = requested
	# Read back the actual root render target. The logical viewport and the OS
	# launch arguments do not establish which pixels will be written to a PNG.
	var deadline := Time.get_ticks_msec() + 6000
	var next_read := 0
	while Time.get_ticks_msec() < deadline:
		await trial.get_tree().process_frame
		var now := Time.get_ticks_msec()
		if now < next_read: continue
		next_read = now + 150
		var os_size := DisplayServer.window_get_size(window.get_window_id())
		report["window_px"] = [os_size.x, os_size.y]
		RenderingServer.force_draw(false)
		var frame := window.get_texture().get_image()
		if frame == null or frame.is_empty(): continue
		var actual := frame.get_size()
		report["render_px"] = [actual.x, actual.y]
		if requested == Vector2i.ZERO or (actual == requested and os_size == requested):
			return true
	trial.check(false, "Window resize timed out: requested %s, OS %s, rendered %s" % [requested, report.get("window_px"), report.get("render_px")])
	return false

func press_key(code: Key, shift := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.shift_pressed = shift
	for pressed in [true, false]:
		event.pressed = pressed
		trial.get_viewport().push_input(event, true)

func motion(point: Vector2, delta := Vector2.ZERO, held := false) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	event.relative = delta
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	trial.get_viewport().push_input(event, true)

func mouse(point: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = button
	event.button_mask = (MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if pressed else 0
	event.pressed = pressed
	trial.get_viewport().push_input(event, true)

func click(point: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	motion(point)
	mouse(point, true, button)
	mouse(point, false, button)

func center(control: Control) -> Vector2:
	return control.get_global_transform_with_canvas() * (control.size * .5)

func click_control(parent: Control, child_name: String) -> bool:
	if not is_instance_valid(parent):
		trial.check(false, "Missing panel containing " + child_name)
		return false
	var child := parent.find_child(child_name, true, false) as BaseButton
	if not is_instance_valid(child) or not child.is_visible_in_tree() or child.disabled:
		trial.check(false, "Expected an available " + child_name + " button")
		return false
	click(center(child))
	return true

func drag_region(id: String, delta: Vector2) -> void:
	var box: Rect2 = combat.region_rect(id)
	# Start on the HUD content, away from the editor panel and other groups.
	var local := box.position + Vector2(32., minf(30., box.size.y * .5))
	var transform: Transform2D = combat.get_global_transform_with_canvas()
	var first := transform * local
	var last := transform * (local + delta)
	motion(first)
	mouse(first, true)
	var middle := first.lerp(last, .5)
	motion(middle, middle - first, true)
	motion(last, last - middle, true)
	mouse(last, false)

func within_canvas(id: String) -> bool:
	var box: Rect2 = combat.region_rect(id)
	return Rect2(Vector2.ZERO, combat.size).grow(1.).encloses(box)

func check_reflow(saved: Dictionary) -> void:
	# Drive the same resize/scale paths as the root viewport. Do not resize a
	# human player's desktop window or depend on a particular monitor layout.
	for scale_id in [0, 2]:
		hud.set_combat_scale(scale_id)
		var original_size: Vector2 = combat.size
		combat.size = Vector2(1280, 720) / combat.scale
		for id in ["party", "boss", "objective", "belt"]:
			trial.check(within_canvas(id), "The " + id + " group fits the 720p layout at scale " + str(scale_id))
			if saved.has(id):
				var rect: Rect2 = combat.region_rect(id)
				var expected: Vector2 = saved[id] * (combat.size - rect.size)
				trial.check(rect.position.distance_to(expected) <= 2., "The " + id + " anchor follows the smaller canvas")
		combat.size = original_size
	hud.set_combat_scale(1)

func edit_in_harbor() -> Dictionary:
	hud.open("settings")
	await settle()
	if not click_control(hud.modal, "EditCombatLayout"):
		return {}
	await settle()
	trial.check(hud.page == "layout" and game.town and game.companions.is_empty() and combat.visible,
		"The settings button previews the expedition layout without joining a party")
	if hud.page != "layout" or not is_instance_valid(hud.layout_editor): return {}
	var before: Rect2 = combat.region_rect("party")
	var destination := Vector2(combat.size.x - before.size.x - 26., 105.)
	drag_region("party", destination - before.position)
	var after: Rect2 = combat.region_rect("party")
	trial.check(after.position.distance_to(destination) <= 8., "Dragging the party block moves all portraits beneath the expedition objective")
	before = combat.region_rect("belt")
	default_frost_center = center(combat.spells[1])
	drag_region("belt", Vector2(0, -89))
	after = combat.region_rect("belt")
	trial.check(after.position.y < before.position.y - 78. and center(combat.spells[1]).distance_to(default_frost_center) > 60.,
		"Dragging the action bar lifts its spell buttons with the health and mana globes")
	click_control(hud.layout_editor, "DockPanel")
	await settle()
	if not click_control(hud.layout_editor, "RegionBoss"): return {}
	var prior: Vector2 = combat.region_rect("boss").position
	press_key(KEY_DOWN, true)
	trial.check(is_equal_approx(combat.region_rect("boss").position.y - prior.y, 10.), "Shift and Down nudge the selected boss frame ten logical pixels")
	press_key(KEY_TAB)
	trial.check(hud.layout_editor.selected != "boss", "Tab reaches a different group while editing")
	press_key(KEY_TAB, true)
	trial.check(hud.layout_editor.selected == "boss", "Shift and Tab returns to the boss group")
	await trial.snap("HUD-Layout-Editor")
	if not click_control(hud.layout_editor, "ApplyLayout"): return {}
	await settle()
	var saved: Dictionary = game.profile.hud_layout.duplicate(true)
	trial.check(hud.page == "settings" and saved.has("party") and saved.has("boss") and saved.has("belt"),
		"Apply saves moved groups and returns to Settings")
	if not saved.has("belt"): return {}
	game.profile.hud_layout = {}
	game.load_profile()
	trial.check(game.profile.hud_layout == saved, "A fresh read of the Wizard file restores the applied layout")
	check_reflow(saved)
	press_key(KEY_ESCAPE)
	await settle()
	trial.check(hud.page.is_empty() and game.town, "Escape from Settings returns to Lysmer")
	return saved

func enter_glasswater() -> Dictionary:
	game.join(1)
	var boss: Dictionary = game.boss_actor()
	# All four opponents are live from the first frame. Keep the pack
	# present but isolate Velis's cast from other sources of damage.
	trial.check(game.chamber == 0 and game.route().rooms.size() == 1 and game.enemies.size() == 4 and boss.get("velis", false),
		"Glasswater opens directly on Velis and three creatures")
	game.player.position = boss.node.position + Vector3(-2.2, 0, 1.8)
	game.world.follow(game.player.position, 1., false)
	for enemy in game.enemies: enemy.wait = 120.
	for ally in game.companions: ally.wait = 120.
	press_key(KEY_TAB)
	trial.check(is_same(game.selected_enemy, boss) and not game.auto_attack,
		"Tab locks Velis without firing while the pointer moves to the belt")
	return boss

func edit_during_encounter(saved: Dictionary) -> void:
	var boss := enter_glasswater()
	game.telegraph(boss)
	game.hazards_step(1.05)
	hud.refresh(0.)
	press_key(KEY_F10)
	await settle()
	trial.check(hud.page == "layout" and not game.town, "F10 opens the layout over the current encounter")
	if hud.page != "layout" or not is_instance_valid(hud.layout_editor): return
	if game.hazards.is_empty():
		trial.check(false, "Pearl Gaze remains active throughout entry to the editor")
		return
	var cast_left: float = game.hazards[0].left
	var elapsed: float = game.run_clock
	var mana: float = game.mana
	var original: Vector2 = combat.region_rect("party").position
	click_control(hud.layout_editor, "RegionObjective")
	var objective: Vector2 = combat.region_rect("objective").position
	press_key(KEY_LEFT)
	trial.check(is_equal_approx(combat.region_rect("objective").position.x, objective.x - 1.), "The expedition objective responds to a single-pixel keyboard adjustment")
	click_control(hud.layout_editor, "RestoreDefaults")
	trial.check(combat.region_rect("party").position.distance_to(original) > 100. and game.profile.hud_layout == saved,
		"Restore Defaults previews the factory positions without saving")
	press_key(KEY_2)
	click(combat.get_global_transform_with_canvas() * Vector2(8., 8.))
	if game.is_physics_processing():
		for tick in 5: await trial.get_tree().physics_frame
	else:
		trial.step(5)
	trial.check(game.run_clock == elapsed and game.hazards[0].left == cast_left and game.mana == mana and game.cooldowns[2] == 0. and game.walk_target == null,
		"The edit overlay freezes the cast, consumes movement input and prevents spells")
	press_key(KEY_ESCAPE)
	await settle()
	trial.check(hud.page.is_empty() and original.distance_to(combat.region_rect("party").position) <= 1. and game.profile.hud_layout == saved,
		"Cancel restores the committed layout and returns directly to the running encounter")
	var spell: BaseButton = combat.spells[1]
	var at := center(spell)
	click(default_frost_center)
	trial.check(boss.gaze_breaks == 0 and game.cooldowns[2] == 0., "The original Frostbind hitbox is gone")
	var before: float = boss.hp
	click(at)
	trial.check(boss.gaze_breaks == 1 and game.cooldowns[2] > 0. and is_equal_approx(before - boss.hp, 47.),
		"The relocated Frostbind button interrupts Pearl Gaze through real viewport mouse input")
	report["frostbind_damage"] = before - boss.hp
	report["gaze_breaks"] = boss.gaze_breaks
	hud.refresh(0.)
	motion(combat.get_global_transform_with_canvas() * Vector2(30., 50.))
	await trial.snap("HUD-Layout-Combat")
	await pause_menu(saved)
	press_key(KEY_F10)
	await settle()
	if hud.page != "layout":
		trial.check(false, "Reopen the completed arrangement for resetting")
		return
	click_control(hud.layout_editor, "RestoreDefaults")
	press_key(KEY_ENTER)
	await settle()
	trial.check(game.profile.hud_layout.is_empty() and hud.page.is_empty(), "Applying the factory layout clears the saved overrides")
	trial.check(center(spell).distance_to(at) > 60., "The Frostbind button returns to its original position")

func pause_menu(saved: Dictionary) -> void:
	var stage = game.world.stage
	var wizard = game.player
	var boss: Dictionary = game.boss_actor()
	press_key(KEY_ESCAPE)
	await settle()
	if hud.page != "pause":
		trial.check(false, "Escape opens the expedition pause menu")
		return
	var elapsed: float = game.run_clock
	await trial.snap("HUD-Layout-Pause")
	if not click_control(hud.modal, "EditCombatLayout"): return
	await settle()
	if hud.page != "layout":
		trial.check(false, "The pause menu opens the combat layout editor")
		return
	click_control(hud.layout_editor, "RestoreDefaults")
	click_control(hud.layout_editor, "CancelLayout")
	await settle()
	trial.check(hud.page == "pause" and game.run_clock == elapsed and game.profile.hud_layout == saved,
		"Cancel returns to the same paused encounter without saving changes or advancing the clock")
	if hud.page != "pause": return
	click_control(hud.modal, "ResumeGame")
	await settle()
	var resumed: bool = hud.page.is_empty() and not game.town and game.site == 1 and game.chamber == 0 \
		and is_same(stage, game.world.stage) and is_same(wizard, game.player) and is_same(boss, game.boss_actor())
	trial.check(resumed, "Resume keeps the same Wizard, Velis and battlefield")
	report["pause_resume"] = resumed

func launch_persistence(read_back: bool) -> Dictionary:
	var supplied_capture := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture=") and not arg.trim_prefix("--capture=").is_empty():
			supplied_capture = true
	if not supplied_capture or game.save_path.begins_with("user://") or game.save_path.get_file() != "disposable-native-test.cfg":
		trial.check(false, "Separate-launch testing requires the disposable profile in a supplied QA capture directory")
		return {}
	var expected := {"objective": Vector2(0., 1.)}
	if read_back:
		trial.check(game.profile.hud_layout == expected and combat.layout_positions == expected,
			"A separate Windows launch initializes the Wizard and combat HUD from the saved objective position")
		game.join(1)
		hud.refresh(0.)
		await settle()
		var box: Rect2 = combat.region_rect("objective")
		trial.check(combat.visible and game.companions.size() == 4 and box.position.is_equal_approx(Vector2(0., combat.size.y - box.size.y)),
			"The restored objective remains bottom left on entering Glasswater Vault")
		return {"operation": "read", "party_size": game.companions.size() + 1, "objective_origin": [box.position.x, box.position.y]}
	press_key(KEY_F10)
	await settle()
	if hud.page != "layout" or not is_instance_valid(hud.layout_editor):
		trial.check(false, "Open the combat layout before writing the cross-launch fixture")
		return {}
	var box: Rect2 = combat.region_rect("objective")
	drag_region("objective", Vector2(-4., combat.size.y - box.size.y + 4.) - box.position)
	click_control(hud.layout_editor, "ApplyLayout")
	await settle()
	var file := ConfigFile.new()
	trial.check(hud.page.is_empty() and game.profile.hud_layout == expected and file.load(game.save_path) == OK and file.get_value("wizard", "hud_layout", {}) == expected,
		"Applying the bottom-left objective writes the expected normalized anchor to the disposable Wizard profile")
	return {"operation": "write", "objective_anchor": [0., 1.]}

func run() -> Dictionary:
	var path: String = game.save_path
	var profile: Dictionary = game.profile.duplicate(true)
	var zoom: float = game.world.distance
	var scratch_dir:=path.get_base_dir() if not path.begins_with("user://") else OS.get_user_data_dir()
	game.save_path = scratch_dir.path_join("disposable-hud-layout-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()])
	game.city()
	game.profile.hud_layout = {}
	combat.set_layout({})
	hud.set_combat_scale(1)
	var saved := await edit_in_harbor()
	if not saved.is_empty():
		report["saved_groups"] = saved.size()
		await edit_during_encounter(saved)
	hud.close()
	var legacy := ConfigFile.new()
	legacy.set_value("wizard", "hero_name", "Rowan")
	trial.check(legacy.save(game.save_path) == OK, "Write a legacy profile fixture")
	game.profile.hud_layout = saved
	game.load_profile()
	trial.check(game.profile.hero_name == "Rowan" and game.profile.hud_layout.is_empty(), "An older profile loads the default combat layout")
	legacy.set_value("wizard", "hud_layout", {"boss": "invalid", "unknown": Vector2(.2, .4), "party": Vector2(.3, .6), "objective": Vector2(-1.25, 4.)})
	legacy.save(game.save_path)
	game.load_profile()
	trial.check(game.profile.hud_layout == {"party": Vector2(.3, .6), "objective": Vector2(0., 1.)},
		"Loading a damaged layout retains its valid party anchor, clamps the objective to the edges and drops invalid entries")
	DirAccess.remove_absolute(game.save_path)
	game.save_path = path
	game.profile = profile
	combat.set_layout(profile.hud_layout)
	hud.apply_combat_scale()
	game.city()
	game.world.distance = zoom
	return report

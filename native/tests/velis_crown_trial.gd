extends RefCounted

var trial
var game
var input
var reference := false
var report := {}

func _init(harness, viewport_input) -> void:
	trial = harness
	game = harness.g
	input = viewport_input

func gaze() -> Dictionary:
	for h in game.hazards:
		if h.kind == "pearl_gaze":
			return h
	return {}

func open_chamber() -> Dictionary:
	game.join(1)
	trial.check(game.enemies.size() == 3 and game.enemies.all(func(e): return e.kind == "J" and not e.has("optics")),
			"Ordinary Glasswater medusae use their own materials")
	game.chamber = game.route().rooms.size() - 1
	game.enter_room()
	return game.boss_actor()

func check_optics(boss: Dictionary, expected: Vector4, label: String) -> void:
	if reference: return
	var optics = boss.get("optics")
	if optics == null:
		trial.check(false,"Missing native optical bindings during " + label)
		return
	var state: Vector4 = optics.state
	trial.check(state.distance_to(expected) < .001, "Pearl material state matches encounter during " + label)
	if DisplayServer.get_name() != "headless":
		var all_match: bool = not optics.surfaces.is_empty()
		for part: MeshInstance3D in optics.surfaces:
			var uniform = part.get_instance_shader_parameter("pearl_state")
			if not uniform is Vector4 or uniform.distance_to(state) > .001:
				all_match = false
		trial.check(all_match, "All bound meshes receive the same pearl state during " + label)
	report[label] = [state.x,state.y,state.z,state.w]

func check_bindings(boss: Dictionary) -> void:
	if reference or boss.get("optics") == null:return
	var shaders := {}
	for part: MeshInstance3D in boss.optics.surfaces:
		for i in part.mesh.get_surface_count():
			var material := part.get_active_material(i) as ShaderMaterial
			if material != null:shaders[material.shader.resource_path.get_file()] = true
	for name in ["velis_tissue.gdshader","velis_glass.gdshader","velis_iris.gdshader","velis_scute.gdshader"]:
		trial.check(shaders.has(name), "Live crown drives " + name)
	report["bound_meshes"] = boss.optics.surfaces.size()

func projected_box(boss: Dictionary) -> Rect2:
	var camera: Camera3D = game.world.camera
	var world_to_clip := camera.get_camera_projection()*Projection(camera.get_camera_transform().affine_inverse())
	var low := Vector2(INF,INF)
	var high := Vector2(-INF,-INF)
	for part: MeshInstance3D in boss.pick_meshes:
		if not part.is_visible_in_tree():continue
		var model_to_clip := world_to_clip*Projection(part.global_transform)
		for i in part.mesh.get_surface_count():
			var vertices: PackedVector3Array = part.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for point in vertices:
				var clip := model_to_clip*Vector4(point.x,point.y,point.z,1.)
				if clip.w <= 0.:continue
				var uv := Vector2(.5+.5*clip.x/clip.w,.5-.5*clip.y/clip.w)
				low = low.min(uv)
				high = high.max(uv)
	return Rect2(low,high-low)

func capture(boss: Dictionary, label: String) -> void:
	game.hud.refresh(0.)
	await trial.snap(label)
	if DisplayServer.get_name() == "headless":return
	var box := projected_box(boss)
	var center := box.get_center()
	trial.check(Rect2(0,0,1,1).encloses(box) and center.x>.32 and center.x<.76 and center.y>.16 and center.y<.72,
			"Complete Velis rig is inside the combat view for " + label)
	# Canvas units and the proxy texture size can differ from the actual PNG.
	# Map clip coordinates to the dimensions of the frame we just inspected.
	var path: String = trial.capture_path(label)
	if path.is_empty():return
	var header := FileAccess.open(path,FileAccess.READ)
	if header == null:
		trial.check(false,"Unable to measure the captured " + label + " frame")
		return
	header.big_endian = true
	header.seek(16)
	var pixels := Vector2(header.get_32(),header.get_32())
	var at := box.position*pixels
	var size := box.size*pixels
	trial.check(reference or size.x >= 230.*pixels.y/1080.,
			"Velis occupies at least 230 projected mesh pixels per 1080 render lines in " + label)
	report[label+"_bounds_px"] = [roundi(at.x),roundi(at.y),roundi(size.x),roundi(size.y)]

func encounter() -> void:
	var boss := open_chamber()
	trial.check(boss.get("velis",false) and game.companions.size()==4, "Velis faces a Wizard and four AI companions")
	if boss.is_empty():return
	boss.node.position = Vector3(.38,0.,-.52)
	game.player.position = Vector3(-1.12,0.,1.54)
	game.face(boss.node,game.player.position-boss.node.position)
	game.face(game.player,boss.node.position-game.player.position)
	game.world.distance = 12.8
	game.world.follow(game.player.position,1.,false)
	game.hud.refresh(0.)
	await input.settle()
	input.press_key(KEY_G)
	input.click(game.world.camera.unproject_position(Vector3(-3.45,0.,1.05)))
	trial.check(game.rally.mode=="held","The player places the native standard clear of the creature")
	if game.rally.mode!="held":return
	for ally in game.companions:
		ally.node.position = game.rally.slot_goal(game,ally.slot)
		ally.wait = 120.
		game.face(ally.node,boss.node.position-ally.node.position)
	input.motion(trial.get_viewport().get_visible_rect().size*Vector2(.76,.70))
	var animator: AnimationPlayer = boss.figure.get_node("Animator")
	animator.play("idle",0.)
	animator.pause()
	animator.seek(.48,true)
	check_optics(boss,Vector4.ZERO,"repose")
	check_bindings(boss)
	await capture(boss,"Crown-Repose")

	for tick in 110:
		trial.step(1)
		if not gaze().is_empty():break
	var wave := gaze()
	trial.check(not wave.is_empty() and not wave.open,"Velis naturally selects a sealed first Pearl Gaze")
	if wave.is_empty():return
	trial.step(23)
	var elapsed: float = wave.max-wave.left
	check_optics(boss,Vector4(elapsed/wave.max,0.,0.,0.),"sealed")
	input.press_key(KEY_ESCAPE)
	var time_left: float = wave.left
	trial.step(20)
	trial.check(game.hud.page=="pause" and is_equal_approx(time_left,wave.left),"Pause holds Pearl Gaze")
	check_optics(boss,Vector4(elapsed/wave.max,0.,0.,0.),"paused")
	input.press_key(KEY_ESCAPE)
	while not wave.open and wave.left>0.:
		trial.step(1)
	var opened_at: float = wave.max-wave.left
	trial.check(absf(opened_at-.9)<.0168,"The vulnerable eye opens at 0.9 seconds")
	trial.step(20)
	elapsed = wave.max-wave.left
	check_optics(boss,Vector4(elapsed/wave.max,1.,0.,0.),"interruptible")
	await capture(boss,"Crown-Gaze")
	var initial_hp: float = boss.hp
	input.press_key(KEY_2)
	trial.check(gaze().is_empty() and boss.gaze_breaks==1 and is_equal_approx(initial_hp-boss.hp,47.)
			and is_equal_approx(boss.exposed_until-game.clock,2.8),"Physical 2 opens the full 2.8-second exposure")
	trial.step(45)
	check_optics(boss,Vector4(0.,0.,(boss.exposed_until-game.clock)/game.GAZE_EXPOSED_TIME,0.),"exposed")
	await capture(boss,"Crown-Exposed")
	input.press_key(KEY_3)
	trial.step(36)
	trial.check(is_equal_approx(initial_hp-boss.hp,365.) and boss.mark==0.,"Falling Star shatters the exposed iris")
	check_optics(boss,Vector4(0.,0.,(boss.exposed_until-game.clock)/game.GAZE_EXPOSED_TIME,
			(boss.iris_shatter_until-game.clock)/1.05),"shattered")
	trial.step(100)
	check_optics(boss,Vector4.ZERO,"recovered")
	trial.check(boss.exposed_until<=game.clock and game.hp==320.,"Exposure expires without residual gaze damage")
	report["interrupt_at_s"] = elapsed
	report["opened_at_s"] = opened_at
	report["spell_damage"] = initial_hp-boss.hp
	var old_body: Node3D = boss.node
	game.chamber = 0
	game.enter_room()
	trial.check(not is_instance_valid(old_body) and game.enemies.all(func(e):return not e.has("optics")),
			"Chamber transition releases the old crown and spawns ordinary medusae")
	boss = open_chamber()
	game.telegraph(boss)
	trial.step(18)
	game.damage_player(600.)
	trial.step(1)
	trial.check(game.hud.page=="result" and gaze().is_empty(),"Defeat removes Pearl Gaze")
	check_optics(boss,Vector4.ZERO,"defeat")
	boss = open_chamber()
	check_optics(boss,Vector4.ZERO,"retry")

func run(use_reference := false) -> Dictionary:
	reference = use_reference
	report = {"reference":reference}
	var physics: bool = game.is_physics_processing()
	var profile: Dictionary = game.profile.duplicate(true)
	var save_path: String = game.save_path
	var zoom: float = game.world.distance
	game.set_physics_process(false)
	game.save_path = "user://disposable-crown-test.cfg"
	game.profile.focus = 0
	game.profile.look = 0
	game.profile.hero_name = "Aster"
	game.profile.hud_layout = {}
	game.profile.hud_scale = 1
	game.hud.fight_hud.set_layout({})
	game.hud.apply_combat_scale()
	await encounter()
	game.save_path = save_path
	game.profile = profile
	game.hud.fight_hud.set_layout(profile.hud_layout)
	game.hud.apply_combat_scale()
	game.world.distance = zoom
	game.city()
	game.hud.refresh(0.)
	game.set_physics_process(physics)
	return report

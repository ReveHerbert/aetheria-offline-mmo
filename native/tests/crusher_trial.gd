extends "res://tests/mourner_trial.gd"

func planar(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func render_room() -> void:
	if DisplayServer.get_name() == "headless": return
	# A player spends frames in each room. Let the renderer retire the preceding stage before loading another.
	for i in 5: await RenderingServer.frame_post_draw

func field_pixels(label: String, parts: Array, world_center: Vector3, radius: float) -> void:
	refresh()
	var camera: Camera3D = game.world.camera
	var view := trial.get_viewport() as Viewport
	var center := camera.unproject_position(world_center)
	var half_width := center.distance_to(camera.unproject_position(world_center+camera.global_basis.x*radius))
	if DisplayServer.get_name() == "headless": return
	trial.check(view.get_visible_rect().has_point(center) and not camera.is_position_behind(world_center),
			"The subject of %s is inside the native field camera" % label)
	var image: Image = await frame()
	var path: String = trial.capture_path(label)
	if path != "": trial.save_frame(image,path)
	for part in parts: part.hide()
	var backdrop: Image = await frame()
	for part in parts: part.show()
	var factor := Vector2(image.get_size()) / view.get_visible_rect().size
	var rect := Rect2i((center-Vector2.ONE*half_width)*factor,Vector2.ONE*2.*half_width*factor)
	rect = rect.intersection(Rect2i(Vector2i.ZERO,image.get_size()))
	var pixels := 0
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			var a := image.get_pixel(x,y)
			var b := backdrop.get_pixel(x,y)
			if maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b))) > .045: pixels += 1
	report.pixels[label] = pixels
	trial.check(pixels >= 12,"%s has at least twelve visible pixels belonging to its modeled subject" % label)

func sculpture() -> bool:
	var fitting: Dictionary = boss.get("crusher",{})
	var palm := fitting.get("palm") as MeshInstance3D
	var tooth := fitting.get("tooth") as MeshInstance3D
	var tip := fitting.get("tip") as Node3D
	if not is_instance_valid(palm) or not is_instance_valid(tooth) or not is_instance_valid(tip):
		trial.check(false,"The Mourner uses two visible articulated crusher meshes and a strike tip")
		return false
	var fixed := boss.figure.find_child("Joint20",true,false) as Node3D
	var moving := boss.figure.find_child("Joint21",true,false) as Node3D
	trial.check(fixed != null and moving != null and fixed.is_ancestor_of(palm) and moving.is_ancestor_of(tooth)
			and moving.is_ancestor_of(tip) and palm in boss.pick_meshes and tooth in boss.pick_meshes,
			"The palm and mobile tooth follow their two physical hinges and participate in native mesh picking")
	report.jaw_triangles = int((palm.mesh.get_faces().size()+tooth.mesh.get_faces().size())/3)
	trial.check(report.jaw_triangles > 0 and report.jaw_triangles <= 2200 and palm.is_visible_in_tree() and tooth.is_visible_in_tree(),
			"The real articulated crusher fits the two-mesh triangle budget")
	return true

func close_view() -> void:
	# Approach on foot from the chamber entrance. Short ground clicks also work in the square headless projection.
	var flank: Vector3 = game.bound(boss.node.position+Vector3(-1.1,0.,2.15))
	while game.player.position.distance_to(flank)>2.8:
		var before: Vector3 = game.player.position
		walk_to(before.move_toward(flank,2.4))
		if game.player.position.distance_to(before)<.5: return
	walk_to(flank)
	var claw := next_claw()
	if claw.is_empty(): return
	var moving := boss.figure.find_child("Joint21",true,false) as Node3D
	var initial := moving.quaternion
	var palm: MeshInstance3D = boss.crusher.palm
	var tooth: MeshInstance3D = boss.crusher.tooth
	var tip: Node3D = boss.crusher.tip
	var socket_start := palm.to_local(tip.global_position)
	while claw.left>.48: trial.step(1)
	report.swing_degrees = rad_to_deg(initial.angle_to(moving.quaternion))
	report.tip_travel = socket_start.distance_to(palm.to_local(tip.global_position))
	trial.check(report.swing_degrees>2. and report.tip_travel>.01,
			"The animation physically opens the mobile tooth relative to the palm during the windup")
	var palm_center := palm.to_global(palm.get_aabb().get_center())
	var tooth_center := tooth.to_global(tooth.get_aabb().get_center())
	await field_pixels("Crusher-Jaw",[palm,tooth],palm_center.lerp(tooth_center,.5),1.25)

func surge_and_fracture() -> void:
	var socket: Vector3 = pearl.global_position
	walk_to(socket+Vector3(.94,0.,-.20))
	var claw := next_claw()
	if claw.is_empty(): return
	var locked: Vector3 = claw.pos
	var player_hp: float = game.hp
	var boss_hp: float = boss.hp
	trial.check(claw.get("mourner_pearl",false) and pearl.state==&"primed","The living boss locks its ground strike onto the socket")
	while claw.left>.41: trial.step(1)
	trial.check(not is_instance_valid(claw.get("surge")),"The water crest is absent during the early lifting motion")
	var prelaunch: Dictionary = game.mourner_cue(boss)
	report.launch_at = prelaunch.get("launch_at",-1.)
	trial.check(not prelaunch.get("travelling",true) and is_equal_approx(report.launch_at,1.-.40/claw.max),
			"The boss frame marks the launch inside the actual attack clock")
	var jaw := boss.figure.find_child("Joint21",true,false) as Node3D
	var open_pose := jaw.quaternion
	while claw.left>.39: trial.step(1)
	var wave = claw.get("surge")
	if not is_instance_valid(wave) or not is_instance_valid(wave.front):
		trial.check(false,"Breaking Shell sends a traveling crest from its actual claw")
		return
	var start: Vector3 = wave.front.global_position
	var distance_before := planar(start,locked)
	var tip: Node3D = boss.crusher.tip
	report.tip_gap = start.distance_to(tip.global_position)
	var voice := claw.get("surge_voice") as AudioStreamPlayer3D
	if voice == null or voice.stream == null:
		trial.check(false,"The launch plays the pressure sound from the crusher in the 3D chamber")
		return
	report.voice_at_claw = voice.stream.resource_path == "res://art/mourner_pressure.wav" and voice.global_position.distance_to(tip.global_position)<.60
	trial.check(report.voice_at_claw and game.mourner_cue(boss).get("travelling",false),
			"The spatial pressure cue leaves the claw when the boss frame crosses its launch mark")
	var clock: float = claw.left
	# Positional voices start on the engine's next physics tick. The encounter clock is driven manually here.
	await trial.get_tree().physics_frame
	await trial.get_tree().physics_frame
	input.press_key(KEY_ESCAPE)
	trial.step(57)
	report.pause_frozen = game.hud.page=="pause" and voice.stream_paused and is_equal_approx(clock,claw.left) and start.is_equal_approx(wave.front.global_position)
	trial.check(report.pause_frozen,"Pausing suspends the visible front and the strike's impact clock together")
	input.press_key(KEY_ESCAPE)
	game.hud.refresh(0.)
	await input.settle()
	click_ground(game.player.position+Vector3(-1.8,0.,2.8))
	input.press_key(KEY_SPACE)
	trial.step(9)
	var halfway: Vector3 = wave.front.global_position
	report.front_travel = planar(start,halfway)
	report.snap_degrees = rad_to_deg(open_pose.angle_to(jaw.quaternion))
	trial.check(report.snap_degrees>2. and not voice.stream_paused,"The mobile tooth closes and the pressure cue resumes on the combat clock")
	report.locked = claw.pos.is_equal_approx(locked) and game.player.position.distance_to(locked)>claw.r
	trial.check(report.locked and report.front_travel>.15 and planar(halfway,locked)<distance_before,
			"After Mist Step the water continues toward the original stone as the Wizard clears the circle")
	trial.check(is_equal_approx(game.hp,player_hp) and is_equal_approx(boss.hp,boss_hp) and not pearl.spent,
			"The traveling crest does not apply the strike or fracture the pearl prematurely")
	await field_pixels("Crusher-Surge",[wave],halfway,1.35)
	while claw.left>.025: trial.step(1)
	report.arrival_gap = planar(wave.front.global_position,locked)
	trial.check(report.arrival_gap < distance_before*.25+.1 and not pearl.spent and is_equal_approx(game.hp,player_hp),
			"The front reaches the locked stone only at the end of the windup")
	var old_wave: WeakRef = weakref(wave)
	impact(claw)
	report.boss_damage = boss_hp-boss.hp
	report.wizard_damage = player_hp-game.hp
	report.recovery_seconds = game.mourner_cue(boss).get("seconds",0.)
	trial.check(pearl.spent and is_zero_approx(report.wizard_damage) and is_equal_approx(report.boss_damage,120.)
			and absf(report.recovery_seconds-2.4)<.035,"The empty socket and the normal 120-damage counter arrive on the same strike")
	var held: Vector3 = boss.node.position
	trial.step(7)
	await field_pixels("Crusher-Pearl",[pearl],socket+Vector3.UP*.13,.8)
	await input.settle()
	report.surge_released = not is_instance_valid(old_wave.get_ref())
	trial.check(report.surge_released,"The pressure wave leaves the stage after impact")
	trial.step(96)
	report.held = held.is_equal_approx(boss.node.position) and game.mourner_cue(boss).get("state")=="stagger" and game.hazards.is_empty()
	trial.check(report.held,"The wounded Mourner cannot move or attack during its recovery")
	trial.step(45)
	boss.cycle = 0
	boss.wait = 0.
	var repeat_claw := next_claw()
	if repeat_claw.is_empty(): return
	while repeat_claw.left>.36: trial.step(1)
	var repeat_cue: Dictionary = game.mourner_cue(boss)
	report.repeat_warning = pearl.spent and repeat_cue.get("travelling",false) and repeat_cue.get("hint","") in ["Leave the circle","Stay clear"]
	trial.check(report.repeat_warning,"Later strikes retain the launch warning after the pearl has broken")

func run() -> Dictionary:
	var physics: bool = game.is_physics_processing()
	var zoom: float = game.world.distance
	report = {"pixels":{}}
	game.set_physics_process(false)
	await render_room()
	var warden: Dictionary = game.enemies[0]
	warden.wait = 0.
	trial.step(1)
	var ordinary: bool = not game.hazards.is_empty()
	if ordinary:
		var attack: Dictionary = game.hazards[0]
		trial.step(37)
		ordinary = attack.kind=="claw" and attack.left>0. and not is_instance_valid(attack.get("surge"))
	report.ordinary_clean = ordinary and game.enemies.all(func(e): return e.get("crusher",{}).is_empty())
	trial.check(report.ordinary_clean,"Ordinary Reef Wardens keep their own claw and produce no Mourner pressure wave")
	var center: Vector2 = trial.get_viewport().get_visible_rect().get_center()
	for i in 2: input.click(center,MOUSE_BUTTON_WHEEL_UP)
	if enter_final() and sculpture():
		await render_room()
		await close_view()
	if enter_final() and sculpture():
		await render_room()
		await surge_and_fracture()
	game.world.distance = zoom
	refresh()
	game.set_physics_process(physics)
	return report

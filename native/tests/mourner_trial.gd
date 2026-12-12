extends RefCounted

var trial
var input
var game
var combat
var boss: Dictionary
var pearl
var report := {"views": [], "hud_states": []}

func _init(harness, viewport_input) -> void:
	trial = harness
	input = viewport_input
	game = trial.g
	combat = game.hud.fight_hud

func click_ground(at: Vector3) -> void:
	input.click(game.world.camera.unproject_position(at))

func walk_to(at: Vector3) -> void:
	click_ground(at)
	for tick in 160:
		trial.step(1)
		if game.player.position.distance_to(at) < .13: break
	trial.check(game.player.position.distance_to(at) < .15, "The Wizard walks to the clicked flagstone")

func refresh() -> void:
	game.hud.refresh(0.)
	game.target_plate.refresh()

func enter_final() -> bool:
	game.chamber = game.route().rooms.size()-1
	game.enter_room()
	boss = game.boss_actor()
	pearl = game.world.stage.get_node_or_null("LeviathanFossil/OssuaryPearl")
	if boss.get("tag") != "Mourner in Pearl" or not is_instance_valid(pearl):
		trial.check(false,"The Mourner guards a pearl set into the floor of its own chamber")
		return false
	var fittings: Array[Node] = game.world.stage.find_children("OssuaryPearl", "", true, false)
	trial.check(is_same(pearl,game.mourner_pearl) and fittings.size() == 1 and not pearl.spent,
			"A single intact pearl belongs to the actual fossil")
	report["spawn_distance_m"] = boss.node.global_position.distance_to(pearl.global_position)
	for ally in game.companions:
		# Separate recoil damage from party spells; let everyone walk from their actual spawn.
		ally.wait = 120.
	for enemy in game.enemies:
		if not is_same(enemy,boss):
			enemy.wait = 120.
			enemy.cast = 120.
	input.press_key(KEY_TAB)
	trial.check(is_same(game.selected_enemy,boss) and game.companions.size() == 4,
			"Tab selects the Mourner from a five-Wizard party")
	return true

func next_claw() -> Dictionary:
	for tick in 250:
		trial.step(1)
		for hazard in game.hazards:
			if hazard.kind == "claw" and is_same(hazard.e,boss): return hazard
	trial.check(false,"The Mourner naturally begins Breaking Shell")
	return {}

func impact(hazard: Dictionary) -> void:
	for tick in 75:
		if not game.hazards.has(hazard): return
		trial.step(1)
	trial.check(false,"Breaking Shell lands within its cast time")

func frame() -> Image:
	await trial.get_tree().process_frame
	await RenderingServer.frame_post_draw
	return trial.get_viewport().get_texture().get_image()

func read_view(label: String, state: String, hint: String) -> void:
	refresh()
	var cue: Dictionary = game.mourner_cue(boss)
	var card: Dictionary = combat.mourner_card
	var active: bool = combat.encounter_panel == &"mourner" and card == cue and cue.get("state") == state
	trial.check(active and cue.get("hint") == hint and float(cue.get("seconds",0.)) > 0.,
			"The live %s card names the response and shows its countdown" % state)
	report.hud_states.append(cue.get("state",""))
	var viewport: Viewport = trial.get_viewport()
	var camera: Camera3D = game.world.camera
	var size := viewport.get_visible_rect().size
	var center := camera.unproject_position(pearl.global_position + Vector3.UP*.13)
	var crusher := boss.figure.find_child("Joint21",true,false) as Node3D
	var claw_pixel := camera.unproject_position(crusher.global_position)
	var view := {"state":state, "seconds":cue.get("seconds",0.), "hint":cue.get("hint",""),
			"pearl_uv":[center.x/size.x, center.y/size.y], "zoom":game.world.distance,
			"crusher_uv":[claw_pixel.x/size.x,claw_pixel.y/size.y],
			"camera_degrees":[camera.rotation_degrees.x, camera.rotation_degrees.y, camera.rotation_degrees.z]}
	report.views.append(view)
	trial.check(not camera.is_position_behind(crusher.global_position) and not camera.is_position_behind(pearl.global_position),
			"The Wizard's field camera tracks the socket and crusher in front of it")
	# The dummy rasterizer projects into a square even when the virtual UI is 16:9.
	# Only a rendered PC client supplies a framebuffer for screen composition checks.
	if DisplayServer.get_name() == "headless": return
	trial.check(absf(center.x/size.x-.5) < .22 and absf(center.y/size.y-.5) < .22,
			"The socket stays near the center of the normal oblique combat view")
	trial.check(Rect2(size*Vector2(.05,.18),size*Vector2(.91,.62)).has_point(claw_pixel),
			"The attacking claw and socket are both in the combat lane below the encounter strip")
	var shown: Image = await frame()
	var path: String = trial.capture_path(label)
	if path != "": trial.save_frame(shown,path)
	pearl.hide()
	var without: Image = await frame()
	pearl.show()
	var factor := Vector2(shown.get_size()) / size
	# Compare the live socket against its own 3D backdrop at the same camera pose.
	var radius := camera.unproject_position(pearl.global_position+Vector3.RIGHT*.70).distance_to(center)
	var box := Rect2i((center-Vector2.ONE*radius)*factor,Vector2.ONE*2.*radius*factor)
	box = box.intersection(Rect2i(Vector2i.ZERO,shown.get_size()))
	var gem_pixels := 0
	for y in range(box.position.y,box.end.y):
		for x in range(box.position.x,box.end.x):
			var a := shown.get_pixel(x,y)
			var b := without.get_pixel(x,y)
			if maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b))) > .05: gem_pixels += 1
	var anchor: Rect2 = combat.region_rect("boss")
	var origin := anchor.position + Vector2(anchor.size.x*.5,-8.)
	var clock_rect := Rect2(origin+Vector2(76.,74.),Vector2(52.,19.))
	var clock_screen: Rect2 = combat.get_global_transform_with_canvas() * clock_rect
	var clock_pixels := Rect2i(clock_screen.position*factor,clock_screen.size*factor)
	var ink := 0
	for y in range(clock_pixels.position.y,clock_pixels.end.y):
		for x in range(clock_pixels.position.x,clock_pixels.end.x):
			if shown.get_pixel(x,y).get_luminance() > .53: ink += 1
	view["pearl_pixels"] = gem_pixels
	view["hud_pixels"] = ink
	trial.check(gem_pixels >= 12 and ink >= 8, "The native frame shows both the pearl and the printed timer")

func success() -> void:
	var socket: Vector3 = pearl.global_position
	var before: Vector3 = game.player.position
	# Stand close enough to aim the claw, leaving the pearl itself visible beside the robe.
	walk_to(socket + Vector3(.94,0.,-.20))
	report["approach_m"] = before.distance_to(game.player.position)
	game.world.follow(game.player.position,1.,false)
	await read_view("Mourner-Lure","lure","Hold by the pearl")
	var hazard := next_claw()
	if hazard.is_empty(): return
	var jaw := boss.figure.find_child("Joint21",true,false) as Node3D
	var closed := jaw.quaternion
	var player_hp: float = game.hp
	var boss_hp: float = boss.hp
	report["bait_m"] = socket.distance_to(hazard.pos)
	trial.check(hazard.get("mourner_pearl",false) and pearl.state == &"primed"
			and game.EncounterScore.covers(game.player.position,game,hazard),
			"Breaking Shell pins its strike over the stone while the Wizard is inside")
	var time_left: float = hazard.left
	input.press_key(KEY_ESCAPE)
	trial.step(74)
	report["pause_frozen"] = game.hud.page == "pause" and is_equal_approx(hazard.left,time_left) and not pearl.spent
	trial.check(report.pause_frozen,"Pausing freezes the active attack without fracturing the pearl")
	input.press_key(KEY_ESCAPE)
	await input.settle()
	click_ground(game.player.position + Vector3(-1.8,0.,2.8))
	input.press_key(KEY_SPACE)
	trial.step(14)
	report["crusher_swing_degrees"] = rad_to_deg(jaw.quaternion.angle_to(closed))
	trial.check(report.crusher_swing_degrees > 2., "The Mourner lifts its actual crusher as the grounded strike approaches")
	report["clearance_m"] = game.player.position.distance_to(hazard.pos)
	trial.check(report.clearance_m > hazard.r and hazard.left > 0., "Mist Step clears the strike before impact")
	await read_view("Mourner-Strike","strike","Hold clear to break the pearl")
	impact(hazard)
	report["boss_damage"] = boss_hp-boss.hp
	report["wizard_damage"] = player_hp-game.hp
	var cue: Dictionary = game.mourner_cue(boss)
	report["recovery_seconds"] = cue.get("seconds",0.)
	trial.check(pearl.spent and is_equal_approx(report.boss_damage,120.) and is_zero_approx(report.wizard_damage)
			and absf(report.recovery_seconds-2.4) < .035, "The clear strike wounds the Mourner once for 120 and opens a 2.4-second recovery")
	var held: Vector3 = boss.node.position
	trial.step(8)
	await read_view("Mourner-Fracture","stagger","Cast while the Mourner recovers")
	var prior_health: float = boss.hp
	input.press_key(KEY_4)
	report["countercast_damage"] = prior_health-boss.hp
	trial.check(is_equal_approx(report.countercast_damage,76.) and game.cooldowns[4] > 0.,
			"The Wizard can answer the visible recovery cue with the number 4 spell from the safe flagstone")
	var crown := pearl.get_node_or_null("PearlCrown") as Node3D
	var splinters := pearl.get_node_or_null("FractureSplinters") as Node3D
	trial.check(crown != null and not crown.visible and splinters != null and splinters.is_visible_in_tree(),
			"The crown breaks into visible fragments in the same socket")
	trial.step(105)
	trial.check(held.is_equal_approx(boss.node.position) and game.mourner_cue(boss).get("state") == "stagger"
			and game.hazards.is_empty(), "The Mourner cannot move or attack during its recovery")
	trial.step(40)
	trial.check(game.mourner_cue(boss).is_empty(), "The spent socket releases the boss when recovery ends")
	boss.wait = 120.
	walk_to(socket+Vector3(.80,0.,.1))
	boss.cycle = 0
	boss.wait = 0.
	var retry := next_claw()
	if retry.is_empty(): return
	boss_hp = boss.hp
	click_ground(game.player.position+Vector3(3.7,0.,0.))
	impact(retry)
	report["repeat_damage"] = boss_hp-boss.hp
	trial.check(game.player.position.distance_to(retry.pos)>retry.r and is_zero_approx(report.repeat_damage) and pearl.spent,
			"Walking out of a second claw cannot break the spent pearl again")

func negative_cases() -> void:
	var socket: Vector3 = pearl.global_position
	boss.wait = 120.
	game.hit(boss,boss.max_hp*.62)
	trial.step(1)
	report["phase_checked"] = boss.phase > 0 and not pearl.spent
	trial.check(report.phase_checked,"The pearl remains available after the boss crosses a phase threshold")
	walk_to(socket+Vector3(3.28,0.,.10))
	boss.cycle = 0
	boss.wait = 0.
	var missed := next_claw()
	if missed.is_empty(): return
	var hp: float = game.hp
	var boss_hp: float = boss.hp
	impact(missed)
	report["missed_damage"] = boss_hp-boss.hp
	report["unavoided_wizard_damage"] = hp-game.hp
	trial.check(not missed.get("mourner_pearl",false) and not pearl.spent and is_zero_approx(report.missed_damage)
			and report.unavoided_wizard_damage > 0., "A strike aimed away from the pearl hits the Wizard normally")
	boss.wait = 120.
	walk_to(socket+Vector3(.72,0.,.1))
	boss.cycle = 0
	boss.wait = 0.
	var covered := next_claw()
	if covered.is_empty(): return
	click_ground(covered.pos+Vector3(4.5,0.,0.))
	for tick in 60:
		if covered.left <= .34: break
		trial.step(1)
	# Walk out, then dodge BACK into the circle during the final third of the windup.
	click_ground(covered.pos)
	input.press_key(KEY_SPACE)
	hp = game.hp
	boss_hp = boss.hp
	impact(covered)
	report["protected_damage"] = boss_hp-boss.hp
	report["protected_radius_m"] = game.player.position.distance_to(covered.pos)
	trial.check(covered.get("mourner_pearl",false) and report.protected_radius_m < covered.r and game.invulnerable>0.
			and is_equal_approx(game.hp,hp) and is_zero_approx(report.protected_damage) and not pearl.spent,
			"Invulnerability inside Breaking Shell protects the Wizard but leaves the pearl intact")

func pick_mantle() -> void:
	report["mantle_pick"] = false
	var mantle := boss.figure.get_node_or_null("Joint0/Joint1/Joint2/MournerMantle") as MeshInstance3D
	if mantle == null or mantle.mesh == null:
		trial.check(false,"The Mourner wears its sculpted mantle on the articulated thorax")
		return
	var faces := mantle.mesh.get_faces()
	var count := floori(faces.size()/3.)
	report["mantle_triangles"] = count
	trial.check(count > 0 and count <= 2000 and mantle.is_visible_in_tree() and mantle in boss.pick_meshes,
			"The living boss exposes its articulated mantle geometry to the field picker")
	# After dodging back into the socket, close to ordinary targeting range.
	# Walk from the safety test's final position so the click is usable at either aspect ratio.
	boss.wait = 120.
	var flank: Vector3 = game.bound(boss.node.position + Vector3(-2.2,0.,1.7))
	var from: Vector3 = game.player.position
	if from.distance_to(flank) > 3.5: walk_to(from.move_toward(flank,3.))
	walk_to(flank)
	trial.step(16)
	game.selected_enemy = {}
	refresh()
	var warden = preload("res://tests/reef_warden_trial.gd").new(trial,input)
	var camera: Camera3D = game.world.camera
	for index in range(0, faces.size(), 3*maxi(1,floori(count/160.))):
		var point := mantle.to_global((faces[index]+faces[index+1]+faces[index+2])/3.)
		var pixel := camera.unproject_position(point)
		if not trial.get_viewport().get_visible_rect().has_point(pixel): continue
		if warden.first_visible_mesh(boss,pixel) != mantle or not is_same(game.pick_enemy(pixel),boss): continue
		input.click(pixel, MOUSE_BUTTON_RIGHT)
		report.mantle_pick = is_same(game.selected_enemy,boss)
		if report.mantle_pick: break
	trial.check(report.mantle_pick,"Right-clicking an exposed triangle of the mantle selects the Mourner")

func run() -> Dictionary:
	var physics: bool = game.is_physics_processing()
	var zoom: float = game.world.distance
	game.set_physics_process(false)
	game.join(6)
	var ordinary: Dictionary = game.enemies[0]
	report["ordinary_mantles"] = game.enemies.filter(func(e): return e.figure.find_child("MournerMantle",true,false) != null).size()
	trial.check(report.ordinary_mantles == 0,"None of the four ordinary Reef Wardens wears the Mourner's mantle")
	ordinary.wait = 0.
	trial.step(1)
	report["ordinary_clean"] = (game.mourner_cue(ordinary).is_empty() and not is_instance_valid(game.mourner_pearl)
			and game.hazards.size()>0 and not game.hazards[0].has("mourner_pearl"))
	trial.check(report.ordinary_clean,"An ordinary Reef Warden has its own unmodified Breaking Shell")
	var center: Vector2 = trial.get_viewport().get_visible_rect().get_center()
	input.click(center,MOUSE_BUTTON_WHEEL_UP)
	input.click(center,MOUSE_BUTTON_WHEEL_UP)
	if enter_final():
		await success()
		var old: WeakRef = weakref(pearl)
		if enter_final():
			report["room_reset"] = old.get_ref() == null and not pearl.spent and game.mourner_cue(boss).get("state") == "lure"
			trial.check(report.room_reset,"Reentering binds an intact pearl to the new boss and forgets the spent socket")
			negative_cases()
			pick_mantle()
	game.join(3)
	refresh()
	report["foreign_clean"] = not is_instance_valid(game.mourner_pearl) and game.mourner_cue(game.enemies[0]).is_empty() and combat.mourner_card.is_empty()
	trial.check(report.foreign_clean,"The Choir's reef floor and party interface carry no Ossuary pearl")
	game.world.distance = zoom
	game.city()
	refresh()
	game.set_physics_process(physics)
	return report

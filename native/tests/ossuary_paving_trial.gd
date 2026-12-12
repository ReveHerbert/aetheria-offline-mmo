extends RefCounted

const JOURNAL_ART := "res://art/pearl_ossuary.webp"
const MOURNER_ART := "res://art/mourner_in_pearl.webp"
const PAVING_ART := "res://art/paving.webp"
const FOSSIL := preload("res://code/leviathan_fossil.gd")

var trial
var game
var input
var report := {"chambers": [], "foreign_reef": false}
var departed_boot: WeakRef

func _init(harness, viewport_input) -> void:
	trial = harness
	game = trial.g
	input = viewport_input

func enter_from_journal() -> bool:
	input.press_key(KEY_J)
	await input.settle()
	var modal = game.hud.modal
	var journal = modal.find_child("ExpeditionJournal", true, false) if is_instance_valid(modal) else null
	if not is_instance_valid(journal):
		trial.check(false, "J opens the expedition list in Lysmer")
		return false
	var list: ItemList = journal._list
	input.click(list.get_global_transform_with_canvas() * Vector2(32., list.get_item_rect(0).size.y*.5))
	input.press_key(KEY_HOME)
	for i in 6: input.press_key(KEY_DOWN)
	await input.settle()
	var picture: Texture2D = journal._art.texture
	var thumb := list.get_item_icon(6) as AtlasTexture
	var presented: bool = journal.selected_id == 6 and picture != null and picture.resource_path == JOURNAL_ART and thumb != null and thumb.atlas == picture
	trial.check(presented and "Breaking Shell" in journal._lore.text, "The selected Pearl Ossuary has its own painting, matching thumbnail and attack briefing")
	report["journal_art"] = presented
	trial.check(journal._mourner_portrait == null,"Browsing destinations leaves the boss painting unloaded until its first disclosure")
	await trial.snap("Fossil-Journal")
	var boss := journal.find_child("BossChamber3",true,false) as Button
	var note := journal.find_child("OpeningBrief3",true,false) as Control
	if boss == null or note == null:
		trial.check(false,"Mourner in Pearl has an opening attack disclosure")
		return false
	input.press_key(KEY_TAB)
	trial.check(boss.has_focus() and "Mourner in Pearl" in boss.text and not note.visible,
			"Tab from the selected destination reaches the collapsed boss briefing")
	input.press_key(KEY_ENTER)
	await input.settle()
	var portrait: Texture2D = journal._art.texture
	var correct_portrait := portrait != null and portrait.resource_path == MOURNER_ART and portrait != picture
	trial.check(correct_portrait and thumb.atlas == picture and journal._destination.text == game.routes[6].name,
			"Opening the Mourner changes the banner while retaining the Ossuary name and location thumbnail")
	input.press_key(KEY_ENTER)
	trial.check(not note.visible and boss.has_focus() and not boss.button_pressed and journal._art.texture == picture,
			"Activating the boss again restores the location painting and retains keyboard focus")
	input.press_key(KEY_ENTER)
	await input.settle()
	await input.settle()
	var attack := note.get_node("OpeningAttack") as Label
	var answer := note.get_node("WizardResponse") as Label
	var shown: bool = note.is_visible_in_tree() and boss.has_focus() and boss.button_pressed and "Breaking Shell" in attack.text and "Leave the circle" in answer.text
	var clip: Rect2 = journal._details.get_global_rect().grow(1.)
	var legible: bool = shown and clip.encloses(attack.get_global_rect()) and clip.encloses(answer.get_global_rect())
	trial.check(legible,"The opening attack and the Wizard's response fit inside the journal before entering")
	report["journal_opening"] = {"boss":"Mourner in Pearl","attack":attack.text,"response":answer.text,"in_view":legible}
	trial.check(correct_portrait and journal._art.texture == portrait and not journal.selected_high_tide and "HIGH TIDE" not in journal._kind.text,
			"Reopening the briefing restores the boss painting and retains Standard difficulty")
	report["journal_portrait"] = correct_portrait
	if "--paving-qa" in OS.get_cmdline_user_args(): await trial.snap("Mourner-Journal")
	input.press_key(KEY_TAB,true)
	trial.check(list.has_focus() and journal.selected_id == 6 and note.visible,
			"Shift and Tab returns to the selected destination without dismissing the open boss briefing")
	input.press_key(KEY_UP)
	await input.settle()
	var neighbor := journal.find_child("OpeningBrief3",true,false) as Control
	if neighbor == null:
		trial.check(false,"The neighboring dungeon has its own boss briefing")
		return false
	var neighbor_art: Texture2D = journal._art.texture
	trial.check(journal.selected_id == 5 and neighbor_art != picture and neighbor_art != portrait and not neighbor.visible,
			"The neighboring dungeon restores its own banner and a folded briefing")
	input.press_key(KEY_TAB)
	input.press_key(KEY_ENTER)
	await input.settle()
	trial.check(neighbor.visible and journal._art.texture == neighbor_art and "White Breath" in neighbor.get_node("OpeningAttack").text and "Move sideways" in neighbor.get_node("WizardResponse").text,
			"The Ash Vicar shows the breath and its lateral dodge after switching destinations")
	input.press_key(KEY_TAB,true)
	input.press_key(KEY_DOWN)
	await input.settle()
	var returned := journal.find_child("OpeningBrief3",true,false) as Control
	trial.check(journal.selected_id == 6 and journal._art.texture == picture and is_instance_valid(returned) and not returned.visible,
			"Returning to the Ossuary restores its folded room list")
	await check_portrait_mode(journal,modal,picture,portrait)
	if not input.click_control(modal, "EnterExpedition"): return false
	await input.settle()
	return not game.town and game.site == 6 and game.chamber == 0 and game.companions.size() == 4

func check_portrait_mode(journal,modal: Control,location: Texture2D,portrait: Texture2D) -> void:
	# Exercise the unlocked difficulty in memory, then return to the original profile before entry.
	var original: Dictionary = game.profile.clears
	game.profile.clears = original.duplicate()
	game.profile.clears["6"] = 1
	journal.select_destination(6)
	await input.settle()
	journal._list.grab_focus()
	input.press_key(KEY_TAB)
	input.press_key(KEY_ENTER)
	await input.settle()
	input.click_control(modal,"HighTideToggle")
	await input.settle()
	trial.check(journal.selected_high_tide and "HIGH TIDE" in journal._kind.text and journal._art.texture == portrait,
			"The open boss painting remains paired with the selected High Tide difficulty")
	input.click_control(modal,"RaidTab")
	await input.settle()
	trial.check(journal.selected_id >= 10 and journal._art.texture != portrait and "RAID" in journal._kind.text and not journal.selected_high_tide,
			"Switching to raids restores the raid artwork and Standard mode")
	input.click_control(modal,"DungeonTab")
	await input.settle()
	trial.check(journal.selected_id == 6 and journal._art.texture == location and not journal.selected_high_tide and "HIGH TIDE" not in journal._kind.text,
			"Returning to the remembered dungeon restores the Ossuary location painting and Standard mode")
	game.profile.clears = original
	journal.select_destination(6)
	await input.settle()

func inspect_floor(floor_piece: MeshInstance3D, fossil: MeshInstance3D) -> void:
	trial.check(floor_piece.mesh != null and fossil.mesh != null and floor_piece.is_visible_in_tree() and fossil.is_visible_in_tree(),
			"Both the carved pavement and exposed fossil are rendered inside the room")
	if floor_piece.mesh == null or fossil.mesh == null: return
	var fossil_box := fossil.get_aabb()
	trial.check(fossil_box.get_longest_axis_size() > 5. and fossil_box.size.y < .13 and fossil.mesh.get_surface_count() >= 2,
			"The long articulated relief and its mineral accents are embedded beneath combat effects")
	trial.check(floor_piece.find_children("*", "CollisionObject3D", true, false).is_empty() and
			fossil.find_children("*", "CollisionObject3D", true, false).is_empty(), "The stone and bones add no movement-blocking bodies")
	var surface := floor_piece.mesh.generate_triangle_mesh()
	var backed := 0
	for x in [-12., 0., 12.]:
		for z in [-100., 0., 100.]:
			var point: Vector3 = game.bound(Vector3(x,0.,z))
			var covered := false
			# The visible surface can contain recessed joints between stones.
			for offset in [Vector3.ZERO, Vector3(.12,0,.12), Vector3(-.12,0,-.12)]:
				var from := floor_piece.to_local(point + offset + Vector3.UP)
				if not surface.intersect_ray(from, Vector3.DOWN).is_empty():
					covered = true
					break
			if covered: backed += 1
	trial.check(backed == 9, "The new stone supports both playable banks and the middle at three points across the room")
	report.chambers.append({"room":game.chamber, "supported":backed, "bone_surfaces":fossil.mesh.get_surface_count(),
			"relief_center":str(fossil.to_global(fossil_box.get_center()))})

func sample_frame() -> Image:
	await trial.get_tree().process_frame
	await RenderingServer.frame_post_draw
	return trial.get_viewport().get_texture().get_image()

func inspect_pixels(fossil: MeshInstance3D) -> void:
	if DisplayServer.get_name() == "headless": return
	var shown: Image = await sample_frame()
	fossil.hide()
	var stone: Image = await sample_frame()
	fossil.show()
	var viewport: Viewport = trial.get_viewport()
	var factor := Vector2(shown.get_size()) / viewport.get_visible_rect().size
	var bounds := fossil.get_aabb()
	var projected := Rect2(game.world.camera.unproject_position(fossil.to_global(bounds.get_endpoint(0))), Vector2.ZERO)
	for i in range(1,8):
		projected = projected.expand(game.world.camera.unproject_position(fossil.to_global(bounds.get_endpoint(i))))
	var box := Rect2i(projected.position*factor,projected.size*factor).intersection(Rect2i(Vector2i.ZERO,shown.get_size()))
	var samples := 0
	var sections := {}
	var changed := 0
	for y in range(box.position.y,box.end.y,3):
		for x in range(box.position.x,box.end.x,3):
			var p := shown.get_pixel(x,y)
			var q := stone.get_pixel(x,y)
			samples += 1
			if maxf(absf(p.r-q.r),maxf(absf(p.g-q.g),absf(p.b-q.b))) > .065:
				changed += 1
				sections[floori(6.*(x-box.position.x)/maxi(1,box.size.x))] = true
	report["fossil_pixels_fraction"] = float(changed)/maxi(1,samples)
	report["visible_fossil_sections"] = sections.size()
	trial.check(samples > 300 and changed > samples*.01 and sections.size() >= 4,
			"The rendered fossil changes the actual paving across its skull, trunk and tail")

func set_party_for_passage() -> void:
	var wardens := [Vector3(1.7,0,-2.5),Vector3(-3.8,0,-2.9),Vector3(5.1,0,-2.4),Vector3(7.7,0,-.8)]
	for i in game.enemies.size():
		game.enemies[i].node.position = wardens[i]
		game.enemies[i].wait = 120.
	var travelers := [Vector3(-5.3,0,2.4),Vector3(-3.6,0,3.8),Vector3(.4,0,3.6),Vector3(2.4,0,2.4)]
	for i in game.companions.size():
		game.companions[i].node.position = travelers[i]
		game.companions[i].wait = 120.
	game.player.position = Vector3(-1.6,0,1.8)
	game.world.distance = 18.5
	game.world.follow(game.player.position,1.,false)
	game.hud.refresh(0.)

func move_to(ground: Vector3) -> void:
	input.click(game.world.camera.unproject_position(ground), MOUSE_BUTTON_RIGHT)

func walk_to(ground: Vector3) -> void:
	move_to(ground)
	var distance: float = game.player.position.distance_to(ground)
	trial.step(ceili(distance / 4.65 * 60.) + 5)
	trial.check(game.player.position.distance_to(ground) < .16, "The Wizard reaches the clicked part of the floor")

func check_footfalls(fossil) -> void:
	for actor in game.enemies + game.companions: actor.wait = 120.
	var sounds := {}
	var hits := {&"stone": 0, &"bone": 0}
	var specimen: TriangleMesh = fossil.mesh.generate_triangle_mesh()
	var record_contact := func(surface: StringName, foot: Vector3):
		var boot := fossil.get_node_or_null("Bootstep") as AudioStreamPlayer
		var over_bone := not specimen.intersect_ray(fossil.to_local(foot + Vector3.UP), Vector3.DOWN).is_empty()
		trial.check(surface == (&"bone" if over_bone else &"stone"), "The sound under the boot matches the rendered fossil geometry")
		trial.check(boot != null and boot.stream is AudioStreamWAV and boot.stream.get_length() > .04,
				"A native audio clip plays at contact")
		if boot and boot.stream: sounds[surface] = boot.stream
		hits[surface] = hits.get(surface, 0) + 1
	fossil.footfall.connect(record_contact)

	var start: Vector3 = game.player.position
	trial.step(60)
	trial.check(fossil.step_count == 0, "The stone is silent while the Wizard stands at the entrance")
	move_to(start + Vector3(1.7,0.,0.))
	input.press_key(KEY_ESCAPE)
	trial.step(50)
	var paused: bool = game.hud.page == "pause" and game.player.position.is_equal_approx(start) and fossil.step_count == 0
	trial.check(paused, "Opening the pause menu suspends queued walking and its sound")
	input.press_key(KEY_ESCAPE)
	await input.settle()

	# Follow the curve of the spine by issuing field clicks along its centerline.
	# The walk begins on open paving, with the feet landing on alternate sides.
	for segment in [0, 3, 6, 9, 12, 15, 18, 15, 12, 9, 6, 3, 0]:
		var point: Vector2 = FOSSIL.axis(float(segment) / 30., fossil.chamber_index)
		walk_to(fossil.to_global(Vector3(point.x, 0., point.y)))
	var distinct: bool = sounds.size() == 2 and sounds.get(&"bone") != sounds.get(&"stone")
	var count: int = fossil.step_count
	trial.check(hits[&"stone"] > 0 and hits[&"bone"] > 0 and count == hits[&"bone"] + hits[&"stone"] and distinct,
			"Ordinary walking produces distinct stone and fossil contacts in the same room")
	# Wait out the previous room's real Mist Step cooldown without moving.
	trial.step(maxi(40, ceili(float(game.cooldowns[6]) * 60.) + 2))
	var idle_contacts: int = fossil.step_count - count
	trial.check(idle_contacts == 0, "Standing still after walking produces no further bootfalls")
	var before_dash: Vector3 = game.player.position
	move_to(before_dash + Vector3(2.,0.,1.))
	input.press_key(KEY_SPACE)
	trial.step(15)
	var dodge_contacts: int = fossil.step_count - count
	trial.check(before_dash.distance_to(game.player.position) > 2. and dodge_contacts == 0,
			"Mist Step crosses the floor without sounding a walking bootfall")
	report["footsteps"] = {"bone":hits[&"bone"], "stone":hits[&"stone"], "distinct_clips":distinct,
			"idle_contacts":idle_contacts, "paused":paused, "dodge_contacts":dodge_contacts}
	var boot := fossil.get_node_or_null("Bootstep") as AudioStreamPlayer
	if boot: departed_boot = weakref(boot)
	fossil.footfall.disconnect(record_contact)

func walk_and_fight() -> void:
	var before: Vector3 = game.player.position
	var ally_start: Vector3 = game.companions[0].node.position
	var crossing := Vector3(.1,0.,-.35)
	move_to(crossing)
	trial.step(52)
	trial.check(game.player.position.distance_to(crossing)<.24 and
			game.companions[0].node.position.distance_to(ally_start)>.3, "The Wizard crosses the fossil and the companions advance over the new stone")
	report["walk_distance"] = before.distance_to(game.player.position)
	input.press_key(KEY_TAB)
	var warden: Dictionary = game.enemies[0]
	trial.check(is_same(warden,game.selected_enemy),"Physical Tab locks the first Reef Warden")
	warden.wait = 0.
	trial.step(13)
	game.hud.refresh(0.)
	game.target_plate.refresh()
	var matches: Array = game.hazards.filter(func(h):return is_same(h.e,warden) and h.kind=="claw")
	if matches.size() != 1:
		trial.check(false,"Breaking Shell forms one real strike circle on the fossil")
		return
	var cue: Dictionary = game.target_plate.face.claw_cue
	trial.check(cue.get("threat",false) and cue.get("name")=="Breaking Shell","The nameplate shows the attack threatening the Wizard")
	var ring_trial = preload("res://tests/reef_warden_trial.gd").new(trial,input)
	await ring_trial.check_ring(matches[0])
	if ring_trial.report.has("visible_ring_segments"):
		report["visible_ring_segments"] = ring_trial.report.visible_ring_segments
	await trial.snap("Fossil-Windup")
	var hp: float = game.hp
	move_to(game.player.position + Vector3(3.2,0.,1.))
	input.press_key(KEY_SPACE)
	trial.step(19)
	game.target_plate.refresh()
	trial.check(game.target_plate.face.claw_cue.get("hint") == "Clear of the strike","Mist Step reaches clear paving before the impact")
	trial.step(40)
	game.target_plate.refresh()
	trial.check(is_equal_approx(game.hp,hp) and game.target_plate.face.claw_cue.is_empty(),"Breaking Shell resolves outside the Wizard without damage")
	var foe_hp: float = warden.hp
	input.press_key(KEY_4)
	report["opening_damage"] = foe_hp-warden.hp
	report["safe_health"] = game.hp
	trial.check(is_equal_approx(foe_hp-warden.hp,76.) and game.cooldowns[4]>0., "The physical 4 key strikes the selected living Warden")

func run() -> Dictionary:
	var original_zoom: float = game.world.distance
	var physics: bool = game.is_physics_processing()
	game.set_physics_process(false)
	var queued := await enter_from_journal()
	trial.check(queued,"Enter queues the selected Ossuary instantly with four AI Wizards")
	if queued:
		var fossil_poses: Array[Vector3] = []
		for chamber in game.route().rooms.size():
			if chamber > 0:
				game.chamber = chamber
				game.enter_room()
			var floor_piece := game.world.stage.get_node_or_null("OssuaryPaving") as MeshInstance3D
			var fossil := game.world.stage.get_node_or_null("LeviathanFossil") as MeshInstance3D
			if floor_piece == null or fossil == null:
				trial.check(false,"Ossuary chamber %d contains its native stone and fossil" % (chamber+1))
				continue
			# An off-center skull landmark incorporates the bedding angle as well as translation.
			var skull := fossil.to_global(Vector3(-3.55,0.,-.65))
			trial.check(not fossil_poses.any(func(previous: Vector3): return previous.distance_to(skull)<.22),
					"Each Ossuary chamber embeds the skeleton along a distinct line")
			fossil_poses.append(skull)
			inspect_floor(floor_piece,fossil)
			if chamber == 0:
				set_party_for_passage()
				await trial.snap("Fossil-Procession")
				var center := fossil.to_global(fossil.get_aabb().get_center())
				game.world.distance = 13.4
				game.world.follow(center+Vector3(0,0,.9),1.,false)
				await inspect_pixels(fossil)
				await trial.snap("Fossil-Slate")
				game.world.distance = 17.
				game.world.follow(game.player.position,1.,false)
				await walk_and_fight()
			elif chamber == 1:
				await check_footfalls(fossil)
			elif chamber == 2:
				trial.step(22)
				var reset: bool = departed_boot != null and departed_boot.get_ref() == null and fossil.get("step_count") == 0 and fossil.get_node_or_null("Bootstep") == null
				trial.check(reset, "The next chamber releases the previous boot audio and starts silent")
				report["footstep_room_reset"] = reset
		game.join(3)
		var legacy_surface := false
		for part in game.world.stage.find_children("*","MeshInstance3D",true,false):
			if not part.is_visible_in_tree() or part.mesh==null:continue
			for i in part.mesh.get_surface_count():
				var mat := part.mesh.surface_get_material(i) as StandardMaterial3D
				if mat and mat.albedo_texture and mat.albedo_texture.resource_path==PAVING_ART:
					legacy_surface = true
					break
			if legacy_surface: break
		report.foreign_reef = game.world.stage_asset=="reef" and legacy_surface and game.world.stage.get_node_or_null("OssuaryPaving")==null and game.world.stage.get_node_or_null("LeviathanFossil")==null
		trial.check(report.foreign_reef, "The Choir of Salt keeps its original visible reef floor after the Ossuary")
	game.world.distance = original_zoom
	game.city()
	game.hud.refresh(0.)
	game.set_physics_process(physics)
	return report

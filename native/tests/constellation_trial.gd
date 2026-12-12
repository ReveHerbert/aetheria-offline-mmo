extends RefCounted

const STATIONS := [Vector3(0.,0.,-.8), Vector3(-2.2,0.,-.95), Vector3(1.6,0.,.95), Vector3(4.10,0.,-1.7)]

var trial
var input
var game
var combat
var report := {"states": [], "blockers": [], "badge_pixels": {}}

func _init(harness, controls) -> void:
	trial = harness
	input = controls
	game = trial.g
	combat = game.hud.fight_hud

func stage() -> void:
	game.join(6)
	for i in STATIONS.size():
		var foe: Dictionary = game.enemies[i]
		foe.node.position = STATIONS[i]
		foe.wait = 120.
		foe.cast = 120.
	for ally in game.companions: ally.wait = 120.
	game.player.position = Vector3(-1.45,0.,2.85)
	game.world.distance = 16.8
	game.world.follow(game.player.position,1.,false)
	game.hud.refresh(0.)
	input.motion(game.world.camera.unproject_position(STATIONS[0]))
	input.press_key(KEY_TAB)
	trial.check(is_same(game.selected_enemy,game.enemies[0]),"Tab locks the center of the Warden pack")

func reading(state: String) -> Dictionary:
	game.hud.refresh(0.)
	var card: Dictionary = game.starfall_reading()
	var actual: String = card.get("state","")
	trial.check(actual == state and combat.starfall_card == card,"The field and the action bar agree on %s (saw %s)" % [state,actual])
	trial.check(combat.spells[2].opportunity == (state == "ready"),"The third spell lights only when a marked target can be shattered")
	report.states.append(actual)
	return card

func counts(card: Dictionary, eligible: int, marked: int, hits: int, bonus: int) -> void:
	trial.check(card.get("eligible",-1)==eligible and card.get("marked",-1)==marked
			and card.get("hits",-1)==hits and is_equal_approx(float(card.get("bonus",-1)),bonus),
			"Falling Star reports %d eligible, %d marked, %d targets and +%d damage (saw %s)" % [eligible,marked,hits,bonus,card])

func hover(state: String, words: String, bonus: int) -> void:
	input.motion(input.center(combat.spells[2]))
	game.hud.refresh(0.)
	game.hud.refresh(.23)
	var tip = game.hud.spell_tip
	var cue: Dictionary = game.starfall_reading()
	var detail: Dictionary = combat.spell_detail(2)
	var snapshot: Dictionary = detail.get("starfall",{})
	var text := PackedStringArray()
	for block in tip.text_blocks: text.append(block.caption)
	var drawn := "\n".join(text).to_lower()
	trial.check(game.hud.tip_slot==2 and tip.is_visible_in_tree() and tip.details==detail and snapshot.get("state")==state
			and absf(float(snapshot.get("remaining",-10.))-float(cue.get("remaining",0.))) <= .102,
			"The hovered number 3 spell carries the live window with a readable rounded timer")
	trial.check(words in drawn and ("+%d bonus damage" % bonus) in drawn,
			"The visible PC tooltip prints the marked count and bonus damage (saw %s)" % drawn)
	if state in ["ready","flight"]:
		trial.check(("cast within" if state=="ready" else "impact in") in drawn,"The card distinguishes launch time from flight time")
	var card_rect: Rect2 = tip.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,tip.size)
	trial.check(trial.get_viewport().get_visible_rect().grow(1.).encloses(card_rect),"The entire Starfall tooltip fits the PC viewport")

func block(kind: String) -> void:
	var card := reading("blocked")
	trial.check(not str(card.get("reason","")).is_empty(),"The blocked forecast explains %s" % kind)
	var before: float = game.mana
	input.press_key(KEY_3)
	trial.check(game.meteors.is_empty() and is_equal_approx(before,game.mana),"Number 3 respects the %s blocker" % kind)
	report.blockers.append(kind)

func capture(label: String) -> void:
	if DisplayServer.get_name()=="headless": return
	await trial.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var viewport: Viewport = trial.get_viewport()
	var shown: Image = viewport.get_texture().get_image()
	var path: String = trial.capture_path(label)
	if path!="": trial.save_frame(shown,path)
	var cell = combat.spells[2]
	var state: StringName = cell.starfall_state
	var count: int = cell.starfall_count
	var logical: Rect2 = cell.get_global_transform_with_canvas()*cell.starfall_badge_rect()
	var factor := Vector2(shown.get_size()) / viewport.get_visible_rect().size
	var area := Rect2i(logical.position*factor,logical.size*factor).intersection(Rect2i(Vector2i.ZERO,shown.get_size()))
	cell.set_starfall(&"",0)
	await trial.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var bare: Image = viewport.get_texture().get_image()
	cell.set_starfall(state,count)
	var changed := 0
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			var a := shown.get_pixel(x,y)
			var b := bare.get_pixel(x,y)
			if maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b)))>.09: changed+=1
	report.badge_pixels[label] = changed
	trial.check(changed >= 12,"The count badge occupies visible pixels on the third spell")

func test_pointer() -> void:
	# Right-clicking a visible carapace changes the real field target. Suppress the
	# automatic Starbolt so the later damage totals isolate the meteor.
	var foe: Dictionary = game.enemies[3]
	var center: Vector2 = game.world.camera.unproject_position(foe.node.position+Vector3.UP*.70)
	game.cooldowns[1] = 2.
	var chosen := false
	for y in [-12,0,12]:
		for x in [-12,0,12]:
			var point := center + Vector2(x,y)
			if not is_same(game.pick_enemy(point),foe):continue
			input.click(point, MOUSE_BUTTON_RIGHT)
			if is_same(game.selected_enemy,foe):
				chosen = true
				break
		if chosen:break
	trial.check(chosen,"A right-click in the field selects the isolated, unmarked Warden")
	reading("")
	input.press_key(KEY_TAB)
	trial.check(is_same(game.selected_enemy,game.enemies[0]),"Tab returns the preview to the marked group")

func moving_impact() -> void:
	stage()
	reading("")
	input.press_key(KEY_2)
	var card := reading("ready")
	counts(card,3,3,3,318)
	report["initial_window_s"] = card.get("remaining",0.)
	trial.check(absf(report.initial_window_s-(game.FROSTBIND_MARK_TIME-game.FALLING_STAR_FLIGHT)) < .018,
			"Frostbind leaves the mark lifetime minus flight time to launch the star")
	test_pointer()
	game.mana = 39.
	block("mana")
	game.mana = 72.
	game.cooldowns[3] = 1.15
	block("cooldown")
	game.cooldowns[3] = 0.
	card = reading("ready")
	trial.check(combat.spells[2].starfall_count==3 and combat.spells[2].starfall_state=="ready",
			"The third spell's badge displays three marks beside its number")
	hover("ready","3 of 3 marks",318)
	await capture("Starfall-Window")
	input.press_key(KEY_3)
	if game.meteors.size()!=1:
		trial.check(false,"The number 3 key launches one Falling Star")
		return
	var m: Dictionary = game.meteors[0]
	var point: Vector3 = m.pos
	var omen = m.body
	var iron := omen.get_node_or_null("MeteorIron") as Node3D
	var shadow := omen.get_node_or_null("GnomonShadow") as Node3D
	if iron==null or shadow==null or not omen.has_node("ImpactDial"):
		trial.check(false,"The incoming meteor casts a modeled shadow on its impact dial")
		return
	var first_height: float = iron.global_position.y
	trial.check(omen.global_position.is_equal_approx(point) and point.is_equal_approx(STATIONS[0]) and is_equal_approx(game.mana,32.),
			"The cast pays 40 mana and fixes its dial on the selected creature's original flagstone")
	var hp: Array = game.enemies.map(func(e):return float(e.hp))
	var cell: Node3D = omen.get_node("ImpactDial")
	var anchor: Vector3 = cell.global_position
	# An exact-radius marked target leaves the circle. An unmarked creature steps inside it.
	game.enemies[0].node.position = point+Vector3.RIGHT*game.FALLING_STAR_RADIUS
	game.enemies[3].node.position = point+Vector3(.32,0.,-1.53)
	input.press_key(KEY_TAB)
	var from: Vector3 = game.player.position
	input.click(game.world.camera.unproject_position(from+Vector3(1.7,0.,.58)))
	trial.step(20)
	card = reading("flight")
	counts(card,2,2,3,212)
	var remaining: float = m.left
	var phase: float = omen.progress
	var pose: Transform3D = iron.global_transform
	report["flight_progress"] = phase
	trial.check(phase >= .52 and phase <= .72 and iron.global_position.y < first_height and game.player.position.distance_to(from)>1.
			and m.pos.is_equal_approx(point) and Vector3(card.get("center",Vector3.INF)).is_equal_approx(point) and cell.global_position.is_equal_approx(anchor),
			"Player movement, retargeting and moving enemies preserve the descending star's original landing point")
	input.press_key(KEY_ESCAPE)
	trial.step(65)
	report["pause_frozen"] = (game.hud.page=="pause" and game.starfall_reading().is_empty() and is_equal_approx(remaining,m.left)
			and is_equal_approx(phase,omen.progress) and pose.is_equal_approx(iron.global_transform))
	trial.check(report.pause_frozen,"Pausing hides the field reading and suspends the airborne iron and its timer")
	input.press_key(KEY_ESCAPE)
	# Manual simulation must redraw the combat controls before the next mouse event,
	# just as the game's first resumed physics frame does.
	game.hud.refresh(0.)
	await input.settle()
	hover("flight","2 of 2 marks",212)
	game.target_plate.refresh()
	trial.check(game.target_plate.face.shatter_state == "in_blast" and game.target_plate.face.flight_left < 0.,
			"A marked bystander inside the locked circle can be read separately from the original cast target")
	input.motion(trial.get_viewport().get_visible_rect().size * Vector2(.82,.66))
	trial.step(6)
	game.hud.refresh(0.)
	trial.check(not game.hud.spell_tip.visible,"Moving back to the field uncovers the falling meteor")
	game.target_plate.refresh()
	var nucleus: Vector2 = game.world.camera.unproject_position(iron.global_position)
	trial.check(not game.target_plate.face.panel_rect.has_point(nucleus),
			"The nameplate leaves the descending iron visible above the combatants")
	await capture("Starfall-Impact")
	var departed: WeakRef = weakref(omen)
	trial.step(10)
	card = reading("spent")
	counts(card,2,2,3,212)
	var dealt := []
	for i in hp.size(): dealt.append(hp[i]-game.enemies[i].hp)
	report["impact_damage"] = dealt
	report["bonus"] = card.get("bonus",0)
	report["locked_center"] = [point.x,point.z]
	trial.check(dealt == [0.,212.,212.,106.] and game.enemies[0].mark>0. and game.enemies[1].mark==0.
			and game.enemies[2].mark==0. and game.meteors.is_empty(),
			"The escaping mark survives, two marks shatter and the unmarked arrival takes ordinary damage")
	hover("spent","2 marks shattered",212)
	await capture("Starfall-Shattered")
	await input.settle()
	trial.check(departed.get_ref()==null,"The expended landing dial and iron leave the rendered world after impact")
	trial.step(65)
	trial.check(game.starfall_reading().get("state","")!="spent","The short impact receipt clears after its display interval")
	input.press_key(KEY_TAB,true)
	game.hit(game.enemies[0],game.enemies[0].hp)
	trial.check(game.starfall_reading().is_empty(),"The defeated Warden's leftover mark cannot produce a new forecast")

func late_arrival() -> void:
	stage()
	input.press_key(KEY_2)
	trial.step(170)
	var brief := reading("ready")
	trial.check(float(brief.get("remaining",-1.))>0. and float(brief.get("remaining",1.))<.15,"The final launch window remains actionable")
	trial.step(9)
	var late := reading("late")
	trial.check(late.get("eligible",-1)==0 and late.get("marked",0)==3,"Three live marks remain, but the meteor can no longer reach them in time")
	var before: float = game.enemies[0].hp
	input.press_key(KEY_3)
	trial.step(37)
	report["late_damage"] = before-game.enemies[0].hp
	trial.check(is_equal_approx(report.late_damage,106.) and game.starfall_reading().get("state","")!="spent",
			"A late meteor deals its ordinary damage and creates no successful shatter receipt")

func transition() -> void:
	game.mana = 100.
	game.cooldowns[2] = 0.
	game.cooldowns[3] = 0.
	input.press_key(KEY_2)
	var hp: float = game.hp
	game.hp = 0.
	trial.check(game.starfall_reading().is_empty(),"A downed Wizard sees no launch opportunity")
	game.hp = hp
	game.run_finished = true
	trial.check(game.starfall_reading().is_empty(),"The debrief has no active launch opportunity")
	game.run_finished = false
	input.press_key(KEY_3)
	if game.meteors.size()!=1:
		trial.check(false,"A new marked cast begins before the room changes")
		return
	var prior: WeakRef = weakref(game.meteors[0].body)
	game.chamber += 1
	game.enter_room()
	await input.settle()
	report["transition_clear"] = prior.get_ref()==null and game.meteors.is_empty() and game.starfall_reading().is_empty()
	trial.check(report.transition_clear,"Crossing into the next chamber removes in-flight stone, shadows, countdown and marks")

func run() -> Dictionary:
	var physics: bool = game.is_physics_processing()
	var zoom: float = game.world.distance
	var focus: int = game.profile.focus
	game.set_physics_process(false)
	game.profile.focus = 0
	await moving_impact()
	late_arrival()
	await transition()
	game.city()
	trial.check(game.starfall_reading().is_empty(),"Returning to Lysmer clears the previous room's cast and marks")
	game.profile.focus = focus
	game.world.distance = zoom
	game.hud.refresh(0.)
	game.set_physics_process(physics)
	return report

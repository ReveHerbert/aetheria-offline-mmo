extends RefCounted

var trial
var game
var input
var plates
var report := {}

func _init(harness, viewport_input) -> void:
	trial = harness
	game = harness.g
	input = viewport_input
	plates = game.target_plate

func open_pack() -> void:
	game.join(2)
	game.chamber = 1
	game.enter_room()
	game.player.position = Vector3(.10, 0., 2.67)
	var positions := [Vector3(-2.87,0.,-.73), Vector3(2.95,0.,-.64), Vector3(5.18,0.,-2.82)]
	for i in game.enemies.size():
		var foe: Dictionary = game.enemies[i]
		foe.node.position = positions[i]
		# Hold the pack's own attack windups while isolating party damage.
		foe.cast = 120.
		foe.wait = 120.
		game.face(foe.node,game.player.position-foe.node.position)
	for ally in game.companions:
		ally.wait = 120.
		ally.node.position = Vector3(.77 + (ally.slot%2)*1.25,0.,.70 + (ally.slot/2)*1.7)
		game.face(ally.node,positions[0]-ally.node.position)
	game.face(game.player,positions[0]-game.player.position)
	game.world.distance = 16.4
	game.world.follow(game.player.position,1.,false)
	game.hud.refresh(0.)

func sample(label: String) -> void:
	game.hud.refresh(0.)
	plates.refresh()
	await trial.snap(label)

func echo_v() -> void:
	var held := InputEventKey.new()
	held.physical_keycode = KEY_V
	held.keycode = KEY_V
	held.pressed = true
	held.echo = true
	trial.get_viewport().push_input(held,true)

func selection_and_strikes() -> void:
	open_pack()
	await input.settle()
	var order = game.focus_order
	var drake: Dictionary = game.enemies[0]
	var warden: Dictionary = game.enemies[1]
	var wyrm: Dictionary = game.enemies[2]
	trial.check(game.selected_enemy.is_empty() and order.target.is_empty(),"A fresh pack starts without a target or party order")
	input.press_key(KEY_V)
	trial.check(order.target.is_empty() and game.hud.notice_clock > 0. and game.hud.notice_label.text == "Select an enemy with Tab or right-click.",
			"V with no target explains how to issue an order")
	input.press_key(KEY_TAB)
	trial.check(is_same(game.selected_enemy,drake),"The first physical Tab selects the Obsidian Drake")
	game.hud.refresh(0.)
	trial.check(game.hud.notice_label.text != "Select an enemy with Tab or right-click.","Selecting a creature dismisses only the obsolete target hint")
	input.press_key(KEY_V)
	echo_v()
	game.hud.refresh(0.)
	trial.check(game.hud.notice_label.text != "Select an enemy with Tab or right-click.",
			"The selection hint disappears once the Wizard has called a valid target")
	trial.check(is_same(order.target,drake) and is_equal_approx(order.remaining,8.),
			"A physical V calls the selected drake for eight seconds and ignores repeat")
	var strikes := []
	for ally in game.companions:
		trial.check(not is_same(game.nearest(ally.node.position,game.enemies),drake),
				"The called drake is farther than the local target for " + ally.role)
		var hp_before: float = drake.hp
		ally.wait = 0.
		trial.step(1)
		strikes.append(hp_before-drake.hp)
		ally.wait = 120.
	trial.check(strikes == [17.,12.,24.,28.] and warden.hp == warden.max_hp and wyrm.hp == wyrm.max_hp,
			"Four separate companion strikes land at their normal strength on the called target")
	report["ordered_damage_by_slot"] = strikes
	plates.refresh()
	trial.check(plates.face.visible and is_same(plates.face.target,drake) and plates.face.focus_text == "Focus fire"
			and plates.face.focus_seconds > 7.9 and not plates.order_face.visible,
			"The selected focus has a single timed plate")
	await sample("Focus-Called")

	input.press_key(KEY_TAB)
	input.press_key(KEY_2)
	trial.step(12)
	plates.refresh()
	trial.check(is_same(game.selected_enemy,warden) and is_same(order.target,drake) and warden.mark > 0. and drake.mark <= 0.,
			"Tab and Frostbind let the Wizard control a second creature while the original call persists")
	trial.check(plates.face.visible and plates.order_face.visible and is_same(plates.order_face.target,drake)
			and plates.order_face.focus_seconds > 0. and plates.face.focus_seconds == 0.
			and is_same(plates.face.target,warden) and plates.face.shatter_state == "ready",
			"The two plates distinguish the party's call from the Wizard's marked selection")
	await sample("Focus-Split")
	check_plate_placement(drake,warden)

	var unselected_hp: float = drake.hp
	input.press_key(KEY_V)
	trial.check(is_same(order.target,warden) and is_equal_approx(order.remaining,8.),"V on the new selection transfers the order and starts a fresh duration")
	var transfer_hp: float = warden.hp
	for ally in game.companions: ally.wait = 0.
	trial.step(1)
	for ally in game.companions: ally.wait = 120.
	plates.refresh()
	trial.check(plates.face.focus_seconds > 7.9 and not plates.order_face.visible and plates.face.shatter_state == "ready",
			"After transfer the Wizard's shatter window and party order share the target plate")
	report["transfer_damage"] = transfer_hp-warden.hp
	trial.check(is_equal_approx(report.transfer_damage,81.) and drake.hp == unselected_hp,"The next group volley hits only the transferred target")
	await sample("Focus-Transfer")
	input.press_key(KEY_TAB,true)
	trial.check(is_same(game.selected_enemy,drake) and is_same(order.target,warden),"Shift+Tab changes selection without moving the order")
	game.hit(warden,warden.hp)
	plates.refresh()
	trial.check(order.target.is_empty() and not plates.order_face.visible and is_same(game.selected_enemy,drake),
			"Killing the unselected focus clears its order without stealing the Wizard's selection")

func check_plate_placement(called: Dictionary, selected: Dictionary) -> void:
	var original: Vector3 = called.node.position
	# Make the nameplate anchors coincide on screen at their own actual heights.
	var camera: Camera3D = game.world.camera
	var other: Vector3 = selected.node.position + Vector3.UP*(selected.plate_height+.16)
	var point := camera.unproject_position(other)
	var at = Plane(Vector3.UP,called.plate_height+.16).intersects_ray(camera.project_ray_origin(point),camera.project_ray_normal(point))
	if at != null:
		called.node.position = Vector3(at.x,0.,at.z)
		plates.refresh()
		var viewport: Rect2 = trial.get_viewport().get_visible_rect()
		trial.check(plates.face.visible and plates.order_face.visible and not plates.face.panel_rect.intersects(plates.order_face.panel_rect)
				and viewport.encloses(plates.face.panel_rect) and viewport.encloses(plates.order_face.panel_rect),
				"The compact party plate yields to the marked selection when the two creatures overlap")
	else:
		trial.check(false,"The camera can project both creature anchors onto their floor planes")
	called.node.position = Vector3(90.,0.,0.)
	plates.refresh()
	trial.check(plates.face.visible and not plates.order_face.visible and is_same(game.focus_order.target,called),
			"An offscreen call disappears from view while the command remains active")
	called.node.position = original
	plates.refresh()

func mouse_orders() -> void:
	open_pack()
	await input.settle()
	var party = game.hud.fight_hud.party_frames
	var button = party.focus_button
	var order = game.focus_order
	var seal = game.focus_standard
	var drake: Dictionary = game.enemies[0]
	var warden: Dictionary = game.enemies[1]
	input.press_key(KEY_TAB)
	game.hud.refresh(0.)
	trial.check(button.name == "FocusOrder" and button.is_visible_in_tree() and not button.disabled and button.caption == "Focus fire",
			"A living selection exposes its mouse command in the party frame")
	await inspect_order_card(party,button,drake)
	game.hud.toast("Mist Step is recharging.",1.8)
	input.click(input.center(button))
	game.hud.refresh(0.)
	trial.check(is_same(order.target,drake) and button.caption == "Release focus" and not button.details.is_empty()
			and seal.visible and is_same(seal.tracked,drake) and game.bolts.is_empty(),
			"Clicking the party command calls the drake without firing a spell and attaches the in-world seal")
	trial.check(game.hud.notice_label.text == "Mist Step is recharging.","Issuing a valid order preserves an unrelated active notice")
	trial.step(17)
	input.press_key(KEY_TAB)
	plates.refresh()
	game.hud.refresh(0.)
	trial.check(plates.order_face.visible and button.caption == "Transfer focus" and is_same(game.selected_enemy,warden),
			"The party control offers a transfer while the unselected drake retains its compact plate")
	var before: float = order.remaining
	var cooldown: float = game.cooldowns[1]
	var mana: float = game.mana
	input.click(plates.order_face.panel_rect.get_center())
	plates.refresh()
	var reselected: bool = is_same(game.selected_enemy,drake) and is_same(order.target,drake) and not plates.order_face.visible \
			and is_equal_approx(order.remaining,before) and game.bolts.is_empty() and not game.auto_attack \
			and game.cooldowns[1] == cooldown and game.mana == mana
	trial.check(reselected,
			"Clicking the compact plate reselects its creature without recasting, reissuing or consuming a spell")
	input.press_key(KEY_TAB)
	game.hud.refresh(0.)
	input.click(input.center(button))
	game.hud.refresh(0.)
	trial.check(is_same(order.target,warden) and is_same(seal.tracked,warden) and button.caption == "Release focus"
			and is_equal_approx(order.remaining,8.) and game.bolts.is_empty(),"The party button transfers and refreshes the call")
	input.click(input.center(button))
	game.hud.refresh(0.)
	trial.check(order.target.is_empty() and not seal.visible and button.caption == "Focus fire" and game.bolts.is_empty(),
			"The same party control recalls the group and removes the seal without firing through the interface")
	report["mouse_reselected"] = reselected

func inspect_order_card(party, button: BaseButton, drake: Dictionary) -> void:
	var card = party.mend_tip
	input.motion(input.center(button))
	game.hud.refresh(0.)
	var deadline := Time.get_ticks_msec()+1800
	while Time.get_ticks_msec() < deadline and (not card.is_visible_in_tree() or card.details.get("binding","") != "V"):
		await trial.get_tree().process_frame
		game.hud.refresh(0.)
	var drawn := PackedStringArray()
	for block in card.text_blocks: drawn.append(block.caption)
	var viewport: Rect2 = trial.get_viewport().get_visible_rect()
	var bounds: Rect2 = card.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,card.size)
	var correct: bool = card.is_visible_in_tree() and card.details.get("binding","") == "V" \
			and card.details.get("title","") == "Focus fire" and str(drake.tag) in "\n".join(drawn) \
			and "eight seconds" in "\n".join(drawn) and viewport.grow(1.).encloses(bounds) \
			and not bounds.has_point(input.center(button)) and game.focus_order.target.is_empty() and game.bolts.is_empty()
	trial.check(correct,"Hovering Focus fire displays its V binding, selected enemy and duration inside the viewport without issuing an order")
	report["order_tooltip_readable"] = correct
	await trial.snap("Focus-Command")

func fallen_party() -> void:
	open_pack()
	var order = game.focus_order
	var button = game.hud.fight_hud.party_frames.focus_button
	input.press_key(KEY_TAB)
	input.press_key(KEY_V)
	var original: Dictionary = game.enemies[0]
	for ally in game.companions: game.damage_companion(ally,ally.hp)
	input.press_key(KEY_TAB)
	game.hud.refresh(0.)
	trial.check(button.disabled,"Transfer is unavailable when all four companions are down")
	input.press_key(KEY_V)
	trial.check(is_same(order.target,original),"A fallen party cannot transfer its standing order")
	input.press_key(KEY_TAB,true)
	game.hud.refresh(0.)
	trial.check(not button.disabled,"The Wizard can still withdraw an existing order after the last companion falls")
	input.press_key(KEY_V)
	game.hud.refresh(0.)
	input.press_key(KEY_V)
	trial.check(button.disabled and order.target.is_empty(),"An entirely fallen party can be recalled but cannot receive a new focus")

func timer_and_recall() -> void:
	open_pack()
	var order = game.focus_order
	input.press_key(KEY_TAB)
	input.press_key(KEY_V)
	input.press_key(KEY_ESCAPE)
	input.press_key(KEY_V)
	trial.step(90)
	plates.refresh()
	trial.check(game.hud.page == "pause" and is_equal_approx(order.remaining,8.) and not plates.face.visible and not plates.order_face.visible,
			"Pause holds the clock, blocks command input and hides both plates")
	input.press_key(KEY_ESCAPE)
	input.press_key(KEY_G)
	input.press_key(KEY_V)
	trial.check(game.rally.mode == "preview" and is_same(order.target,game.selected_enemy),"V is ignored during standard placement")
	input.press_key(KEY_ESCAPE)
	trial.step(479)
	var last_frame: float = order.remaining
	trial.check(last_frame > 0. and last_frame < .018 and not order.target.is_empty(),"The 8-second command survives its final playable tick")
	trial.step(2)
	trial.check(order.remaining == 0. and order.target.is_empty(),"Focus expires on the combat clock")
	report["duration_s"] = order.DURATION
	input.press_key(KEY_V)
	input.press_key(KEY_V)
	trial.check(order.target.is_empty() and not game.selected_enemy.is_empty(),"V on the same living selection recalls the party")
	input.press_key(KEY_V)
	game.selected_enemy = {}
	plates.refresh()
	trial.check(not plates.face.visible and plates.order_face.visible,"An active call stays visible when the Wizard has no selection")
	input.press_key(KEY_V)
	trial.check(order.target.is_empty(),"V with no selected enemy recalls the outstanding order")

func healing_and_range() -> void:
	open_pack()
	var drake: Dictionary = game.enemies[0]
	var warden: Dictionary = game.enemies[1]
	var guard: Dictionary = game.companions[0]
	var healer: Dictionary = game.companions[1]
	input.press_key(KEY_TAB)
	input.press_key(KEY_V)
	var initial_hp: float = drake.hp
	game.hp = 242.
	healer.wait = 0.
	trial.step(1)
	trial.check(game.mending.target_slot == -1 and drake.hp == initial_hp,"The Mender begins treating an injured Wizard while a living target is called")
	trial.step(50)
	report["mender_heal"] = game.hp-242.
	trial.check(is_equal_approx(report.mender_heal,26.) and is_same(game.focus_order.target,drake),
			"Silver Current completes at normal strength during Focus Fire")

	# Move the ordered enemy beyond attack range while a nearer threat stands beside the rally.
	game.player.position = Vector3(-5.4,0.,1.15)
	game.world.follow(game.player.position,1.,false)
	input.press_key(KEY_G)
	input.click(game.world.camera.unproject_position(Vector3(-5.5,0.,.9)))
	trial.check(game.rally.mode == "held","G and a ground click place a rally while Focus Fire is active")
	if game.rally.mode != "held": return
	for ally in game.companions:
		ally.node.position = game.rally.slot_goal(game,ally.slot)
		ally.wait = 120.
	drake.node.position = Vector3(12.8,0.,-.7)
	warden.node.position = guard.node.position+Vector3.RIGHT*1.1
	var nearby_hp: float = warden.hp
	guard.wait = 0.
	trial.step(1)
	guard.wait = 120.
	report["fallback_damage"] = nearby_hp-warden.hp
	trial.check(is_equal_approx(report.fallback_damage,17.) and drake.hp == initial_hp and is_same(game.focus_order.target,drake),
			"A companion can strike the nearby threat while the called enemy is out of casting range")
	trial.step(30)
	trial.check(game.rally.mode == "held" and game.rally.arrived_count(game) == 4,"The distant call leaves all four companions at their planted standard")

func danger_and_cleanup() -> void:
	var order = game.focus_order
	game.chamber = 2
	game.enter_room()
	trial.check(order.target.is_empty() and order.remaining == 0.,"Crossing into Harrow's room clears the old pack order")
	var boss: Dictionary = game.boss_actor()
	input.press_key(KEY_TAB)
	input.press_key(KEY_V)
	trial.check(is_same(order.target,boss),"The party can focus a living boss")
	for ally in game.companions:
		ally.wait = 120.
		ally.node.position = game.watchfire.CENTERS[1]+game.watchfire.REFUGE_OFFSETS[ally.slot]
	game.player.position = game.watchfire.CENTERS[0]+Vector3.BACK
	game.telegraph(boss)
	boss.wait = 120.
	trial.step(190)
	var sheltered := 0
	for ally in game.companions:
		if game.watchfire.is_sheltered(ally.node.position): sheltered += 1
	trial.step(5)
	report["sheltered_companions"] = sheltered
	trial.check(sheltered == 4 and game.companions.all(func(ally): return ally.hp == ally.max_hp)
			and is_same(order.target,boss) and game.watchfire.charge_left > 0.,
			"All four companions reach the lit watchfire while the boss remains their called target")
	game.damage_player(600.)
	trial.step(1)
	input.press_key(KEY_V)
	trial.check(game.hud.page == "result" and order.target.is_empty(),"Wipe clears the order and result input cannot restore it")
	open_pack()
	trial.check(order.target.is_empty(),"Retry starts without a call")
	input.press_key(KEY_TAB)
	input.press_key(KEY_V)
	game.city()
	input.press_key(KEY_V)
	trial.check(order.target.is_empty() and game.town,"The capital clears the active target and ignores combat orders")

func live() -> Dictionary:
	var result := {}
	game.join(2)
	game.chamber = 1
	game.enter_room()
	var drake: Dictionary = game.enemies[0]
	var warden: Dictionary = game.enemies[1]
	trial.check(game.is_physics_processing() and game.companions.size() == 4 and drake.tag == "Obsidian Drake" and warden.tag == "Reef Warden",
			"The Wyrm Stair second chamber opens with four active companions and its normal roster")
	var wall_start := Time.get_ticks_usec()
	var sim_start: float = game.run_clock
	result["drake_hp_at_call"] = drake.hp
	input.press_key(KEY_TAB)
	input.press_key(KEY_V)
	var called: bool = is_same(game.selected_enemy,drake) and is_same(game.focus_order.target,drake)
	trial.check(called,"Tab and V call the live Obsidian Drake")
	if not called: return result
	if not await trial.wait_live(func(): return game.run_clock >= sim_start+.20 or drake.hp <= 0. or game.hp <= 0.,6.,
			"The order advances on live combat ticks"): return result
	if drake.hp <= 0. or game.hp <= 0.:
		trial.check(false,"The Wizard and ordered drake survive until the second target can be selected")
		return result
	input.press_key(KEY_TAB)
	var warden_before: float = warden.hp
	input.press_key(KEY_2)
	var controlled: bool = is_same(game.selected_enemy,warden) and is_same(game.focus_order.target,drake) \
			and warden.frozen > 0. and warden.mark > 0. and is_equal_approx(warden_before-warden.hp,47.)
	trial.check(controlled,"Tab and physical 2 freeze the live Reef Warden while the party keeps its drake order")
	result["frostbound_target"] = str(warden.tag) if controlled else ""
	if not controlled: return result
	# The two enemies can share Frostbind's area at their ordinary spawn. Only
	# count later HP loss, while the Wizard supplies no further combat input.
	var after_frostbind: float = drake.hp
	result["drake_hp_after_frostbind"] = after_frostbind
	if not await trial.wait_live(func(): return drake.hp < after_frostbind or game.hp <= 0. or game.focus_order.target.is_empty(),9.,
			"The live companion attack or end of the encounter is observed"): return result
	var current_hp := maxf(drake.hp,0.)
	var focused: bool = is_same(game.focus_order.target,drake) or drake.hp <= 0.
	trial.check(current_hp < after_frostbind and focused and game.hp > 0. and is_same(game.selected_enemy,warden),
			"Companions damage the ordered drake after the Wizard stops casting and keeps the separate selection")
	result["drake_hp_at_party_hit"] = current_hp
	result["party_damage_after_frostbind"] = after_frostbind-current_hp
	result["elapsed_s"] = snappedf((Time.get_ticks_usec()-wall_start)/1000000.,.001)
	result["combat_elapsed_s"] = snappedf(game.run_clock-sim_start,.001)
	result["living_companions"] = game.companions.filter(func(ally): return ally.hp > 0.).size()
	result["render_px"] = null
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var image: Image = trial.get_viewport().get_texture().get_image()
		if image != null and not image.is_empty():
			var pixels := image.get_size()
			result["render_px"] = [pixels.x,pixels.y]
			trial.check(trial.expected_capture_pixels == Vector2i.ZERO or pixels == trial.expected_capture_pixels,
					"The live battle renders at the requested window size")
			var capture: String = trial.capture_path("Focus-Live")
			if not capture.is_empty(): trial.save_frame(image,capture)
	trial.check(result.render_px != null,"The live battle produces a native GPU frame")
	return result

func run() -> Dictionary:
	var physics: bool = game.is_physics_processing()
	var old_profile: Dictionary = game.profile.duplicate(true)
	var old_path: String = game.save_path
	var zoom: float = game.world.distance
	report = {}
	game.set_physics_process(false)
	game.save_path = "user://disposable-focus-order-test.cfg"
	game.profile.focus = 0
	game.profile.look = 0
	game.profile.hero_name = "Aster"
	game.profile.hud_layout = {}
	game.profile.hud_scale = 1
	game.hud.fight_hud.set_layout({})
	game.hud.apply_combat_scale()
	await selection_and_strikes()
	await mouse_orders()
	fallen_party()
	timer_and_recall()
	healing_and_range()
	danger_and_cleanup()
	game.save_path = old_path
	game.profile = old_profile
	game.world.distance = zoom
	game.hud.fight_hud.set_layout(old_profile.hud_layout)
	game.hud.apply_combat_scale()
	game.city()
	game.set_physics_process(physics)
	return report

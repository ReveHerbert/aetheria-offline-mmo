extends RefCounted

var trial
var game
var input
var frames
var report := {}

func _init(harness, viewport_input) -> void:
	trial = harness
	game = harness.g
	input = viewport_input
	frames = game.hud.fight_hud.party_frames

func refresh() -> void:
	game.hud.refresh(0.)

func active_crest() -> bool:
	return game.magic.flashes.any(func(effect):
		return effect.get("mending",false) and is_instance_valid(effect.node) and effect.node.landing)

func portrait(slot: int) -> void:
	refresh()
	var button: BaseButton = frames.mend_button(slot)
	trial.check(is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled,
			"A wounded party member has a live portrait control")
	if not is_instance_valid(button): return
	var mana: float = game.mana
	var bolts: int = game.bolts.size()
	var cooldowns: Array = game.cooldowns.duplicate()
	var target: Dictionary = game.selected_enemy
	input.click(input.center(button))
	refresh()
	trial.check(not game.auto_attack and game.bolts.size() == bolts and game.cooldowns == cooldowns
			and is_equal_approx(game.mana,mana) and is_same(target,game.selected_enemy),
			"The party portrait consumes its click without firing or changing hostile targets")

func stage_vault() -> Dictionary:
	game.join(1)
	game.chamber = game.route().rooms.size() - 1
	game.enter_room()
	var boss: Dictionary = game.boss_actor()
	# Keep the living, animated Velis at one spot while spacing and heal timing are measured.
	boss.node.position = Vector3(3.35,0.,-.75)
	boss.cast = 120.
	boss.wait = 120.
	game.player.position = Vector3(-3.85,0.,1.05)
	game.face(boss.node,game.player.position - boss.node.position)
	game.face(game.player,boss.node.position - game.player.position)
	for ally in game.companions: ally.wait = 120.
	game.world.distance = 17.
	game.world.follow(game.player.position,1.,false)
	trial.step(90)
	refresh()
	await input.settle()
	input.press_key(KEY_TAB)
	# Use a player-issued rally, with separated front, rear and flank positions for the healing thread.
	input.press_key(KEY_G)
	input.click(game.world.camera.unproject_position(Vector3(-.85,0.,.85)))
	trial.step(120)
	trial.check(game.rally.mode == "held" and game.rally.arrived_count(game) == 4,
			"Four living companions reach the capture formation in Glasswater Vault")
	return boss

func start_cast(slot: int) -> void:
	game.companions[1].wait = 0.
	trial.step(1)
	refresh()
	trial.check(game.mending.target_slot == slot and game.mending.remaining > .76,
			"The Mender begins Silver Current on the expected living recipient")

func remaining_cast(slot: int) -> int:
	var ticks := 0
	while game.mending.target_slot == slot and ticks < 54:
		trial.step(1)
		ticks += 1
	refresh()
	trial.check(game.mending.target_slot == -2, "The completed current clears its recipient")
	return ticks

func inspect_tooltip(slot: int, amount: int, capture := false) -> void:
	var button = frames.mend_button(slot)
	var card = frames.mend_tip
	var pending: int = game.mending.requested_slot
	var remaining: float = game.mending.remaining
	var mana: float = game.mana
	var cooldowns: Array = game.cooldowns.duplicate()
	var bolts: int = game.bolts.size()
	var target: Dictionary = game.selected_enemy
	input.motion(input.center(button))
	refresh()
	var deadline := Time.get_ticks_msec() + 1200
	while not card.is_visible_in_tree() and Time.get_ticks_msec() < deadline:
		await trial.get_tree().process_frame
		refresh()
	var drawn := PackedStringArray()
	for block in card.text_blocks: drawn.append(block.caption)
	var bounds: Rect2 = card.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,card.size)
	var viewport: Rect2 = trial.get_viewport().get_visible_rect()
	trial.check(card.is_visible_in_tree() and card.details.get("title","") == game.companions[slot].tag
			and ("+%d health incoming" % amount) in "\n".join(drawn) and is_equal_approx(button.incoming_amount,amount),
			"Hovering the recipient draws its name and effective incoming heal in the native tooltip")
	trial.check(viewport.grow(1.).encloses(bounds) and not bounds.has_point(input.center(button)),
			"The measured tooltip fits the viewport and leaves its portrait uncovered")
	if capture: await trial.snap("Mending-Tooltip")
	input.motion(viewport.size * Vector2(.73,.71))
	refresh()
	trial.check(not card.is_visible_in_tree() and game.mending.target_slot == slot
			and game.mending.requested_slot == pending and is_equal_approx(game.mending.remaining,remaining)
			and is_equal_approx(game.mana,mana) and game.cooldowns == cooldowns and game.bolts.size() == bolts
			and not game.auto_attack and is_same(target,game.selected_enemy),
			"Moving off the portrait dismisses the card and leaves the heal, queue, and spell inputs unchanged")

func priority_and_arrival() -> void:
	await stage_vault()
	var warden: Dictionary = game.companions[0]
	var evoker: Dictionary = game.companions[2]
	game.damage_companion(warden,207.)
	game.damage_companion(evoker,48.)
	game.damage_player(65.)
	portrait(2)
	trial.check(game.mending.requested_slot == 2 and frames.mend_button(2).requested, "The Evoker portrait marks a one-shot request")
	portrait(2)
	trial.check(game.mending.requested_slot == -2 and not frames.mend_button(2).requested, "Clicking the same portrait withdraws its request")
	portrait(2)
	var before: float = evoker.hp
	var wizard_before: float = game.hp
	start_cast(2)
	var start_clock: float = game.clock
	trial.check(is_equal_approx(evoker.hp,before) and game.mending.requested_slot == -2,
			"The requested Evoker takes priority over the weaker Warden and is still wounded at cast start")
	portrait(-1)
	trial.check(game.mending.target_slot == 2 and game.mending.requested_slot == -1
			and frames.mend_button(-1).requested and not frames.mend_button(2).requested,
			"The Wizard can request the following cast without taking over the current heal")
	trial.step(24)
	refresh()
	var recipient_button = frames.mend_button(2)
	var midpoint: float = frames.mend_button(1).casting_progress
	trial.check(recipient_button.incoming and is_equal_approx(recipient_button.incoming_amount,34.)
			and midpoint > .44 and midpoint < .56 and is_equal_approx(evoker.hp,before),
			"At midcast the Evoker's forecast and the Mender's progress match the incoming 34 HP")
	trial.check(is_instance_valid(game.magic.mend_thread) and game.magic.mend_thread.recipient == evoker.node
			and not active_crest(), "The live drawing thread tracks the chosen Evoker before arrival")
	await inspect_tooltip(2,34,true)
	await trial.snap("Mending-Incoming")
	input.press_key(KEY_ESCAPE)
	var held_time: float = game.mending.remaining
	trial.step(90)
	trial.check(game.hud.page == "pause" and is_equal_approx(game.mending.remaining,held_time)
			and is_equal_approx(evoker.hp,before), "Pause preserves both the cast and the recipient's actual health")
	input.press_key(KEY_ESCAPE)
	remaining_cast(2)
	var seconds: float = game.clock - start_clock
	trial.check(absf(seconds - .80) <= 1.01 / 60. and is_equal_approx(evoker.hp - before,34.)
			and not recipient_button.incoming and is_equal_approx(game.hp,wizard_before),
			"The companion gains 34 HP exactly once after the 0.8-second cast")
	trial.step(6)
	refresh()
	trial.check(not is_instance_valid(game.magic.mend_thread) and active_crest(),
			"A separate arrival crest has replaced the thread on the healed recipient")
	await trial.snap("Mending-Arrival")
	report["requested_companion"] = {"slot":2,"hp_before":before,"hp_after":evoker.hp,
			"cast_seconds":seconds,"midcast_progress":midpoint}
	var until_next := 0
	while game.mending.target_slot == -2 and until_next < 150:
		trial.step(1)
		until_next += 1
	refresh()
	trial.check(game.mending.target_slot == -1 and frames.mend_button(-1).incoming
			and is_equal_approx(frames.mend_button(-1).incoming_amount,26.) and not frames.mend_button(-1).requested,
			"The queued Wizard portrait forecasts the next 26 HP on the Mender's normal cadence")
	remaining_cast(-1)
	trial.check(is_equal_approx(game.hp-wizard_before,26.), "Silver Current restores the Wizard's 26 HP")
	report["wizard_heal"] = game.hp-wizard_before
	var warden_before: float = warden.hp
	start_cast(0)
	remaining_cast(0)
	trial.check(is_equal_approx(warden.hp-warden_before,34.), "After both requests, the Mender heals the lowest health fraction automatically")
	game.damage_companion(game.companions[3],7.)
	portrait(3)
	start_cast(3)
	trial.check(is_equal_approx(frames.mend_button(3).incoming_amount,7.), "A requested ally above the automatic threshold forecasts only its seven missing HP")
	await inspect_tooltip(3,7)
	remaining_cast(3)
	trial.check(is_equal_approx(game.companions[3].hp,game.companions[3].max_hp), "A near-full recipient stops at maximum health")

func interrupted_casts() -> void:
	var boss: Dictionary = await stage_vault()
	var evoker: Dictionary = game.companions[2]
	var mender: Dictionary = game.companions[1]
	game.damage_companion(evoker,79.)
	start_cast(2)
	trial.step(10)
	var old_hp: float = evoker.hp
	# Start the real first Pearl Gaze with the Mender well inside the damaging circle.
	boss.node.position = mender.node.position + Vector3(2.5,0.,.5)
	game.telegraph(boss)
	trial.check(game.hazards.size()==1 and game.hazards[0].kind=="pearl_gaze" and game.inside_pearl_gaze(mender.node.position,boss.node.position),
			"Velis begins a real Pearl Gaze covering the casting Mender")
	trial.step(1)
	refresh()
	trial.check(game.mending.target_slot == -2 and not frames.mend_button(2).incoming,
			"Evading Pearl Gaze drops the forecast before the cast can land")
	trial.check(not is_instance_valid(game.magic.mend_thread) and not active_crest(),
			"Evading removes the drawing thread without creating an arrival crest")
	trial.step(40)
	trial.check(is_equal_approx(evoker.hp,old_hp) and not active_crest(), "An interrupted current cannot deliver delayed health or an arrival crest")
	report["gaze_interrupted"] = game.mending.target_slot == -2 and is_equal_approx(evoker.hp,old_hp)

	await stage_vault()
	evoker = game.companions[2]
	mender = game.companions[1]
	game.damage_companion(evoker,85.)
	start_cast(2)
	trial.step(12)
	game.damage_companion(evoker,evoker.hp)
	trial.step(52)
	refresh()
	trial.check(evoker.hp == 0. and game.mending.target_slot == -2 and not frames.mend_button(2).incoming,
			"A fallen recipient stays fallen when the unfinished current expires")
	game.damage_player(80.)
	start_cast(-1)
	var before: float = game.hp
	game.damage_companion(mender,mender.hp)
	trial.step(60)
	refresh()
	trial.check(is_equal_approx(game.hp,before) and game.mending.target_slot == -2 and not frames.mend_button(-1).incoming,
			"Losing the Mender cancels the Wizard's incoming heal")

func layout_and_reset() -> void:
	game.join(0)
	for foe in game.enemies:
		foe.cast = 120.
		foe.wait = 120.
	for ally in game.companions: ally.wait = 120.
	game.damage_companion(game.companions[3],49.)
	refresh()
	await input.settle()
	var button = frames.mend_button(3)
	var old_position: Vector2 = input.center(button)
	input.press_key(KEY_F10)
	await input.settle()
	input.drag_region("party",Vector2(310.,42.))
	trial.check(game.mending.requested_slot == -2 and game.mending.target_slot == -2,
			"Dragging the party frames in Edit Mode issues no healing request")
	input.press_key(KEY_ENTER)
	await input.settle()
	refresh()
	trial.check(old_position.distance_to(input.center(button))>200., "The recipient control follows its moved portrait")
	portrait(3)
	trial.check(game.mending.requested_slot == 3, "The moved portrait still selects its displayed party member")
	for foe in game.enemies: game.hit(foe,foe.hp)
	trial.step(65)
	refresh()
	trial.check(game.chamber == 1 and game.mending.requested_slot == -2 and game.mending.target_slot == -2
			and not button.requested and not button.incoming, "New chamber companions inherit no request or old health forecast")
	game.damage_player(65.)
	start_cast(-1)
	# Wait out the Wizard's 0.29-second damage immunity within the active 0.8-second cast.
	trial.step(20)
	game.damage_player(600.)
	trial.step(1)
	trial.check(game.hud.page == "result" and game.mending.target_slot == -2 and game.mending.requested_slot == -2,
			"Defeat clears a running current")
	game.join(0)
	trial.check(game.hp == 320. and game.mending.target_slot == -2 and game.mending.requested_slot == -2,
			"Retry starts at full Wizard health without any prior orders")

func run() -> Dictionary:
	var physics: bool = game.is_physics_processing()
	var profile: Dictionary = game.profile.duplicate(true)
	var save_path: String = game.save_path
	var zoom: float = game.world.distance
	game.set_physics_process(false)
	game.save_path = "user://disposable-mending-test.cfg"
	game.profile.hud_layout = {}
	game.profile.hud_scale = 1
	game.hud.fight_hud.set_layout({})
	game.hud.apply_combat_scale()
	await priority_and_arrival()
	await interrupted_casts()
	await layout_and_reset()
	game.profile = profile
	game.save_path = save_path
	game.hud.fight_hud.set_layout(profile.hud_layout)
	game.hud.apply_combat_scale()
	game.world.distance = zoom
	game.city()
	refresh()
	game.set_physics_process(physics)
	return report

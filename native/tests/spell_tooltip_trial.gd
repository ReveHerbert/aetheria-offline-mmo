extends RefCounted

const COSTS := ["0 mana", "28 mana", "40 mana", "24 mana", "100% charge", "0 mana", "1 tonic"]
const RECHARGES := ["0.29 s", "3.8 s", "5.2 s", "3.6 s", "2 s", "2.15 s", "0.65 s"]
const KEYS := ["1", "2", "3", "4", "5", "Space", "H"]

var trial
var input
var game
var hud
var combat
var report := {"hovered_slots": [], "edge_positions": 0, "number_row": []}

func _init(harness, viewport_input) -> void:
	trial = harness
	input = viewport_input
	game = trial.g
	hud = game.hud
	combat = hud.fight_hud

func card_text() -> String:
	var lines := PackedStringArray()
	for block in hud.spell_tip.text_blocks:
		lines.append(block.caption)
	return "\n".join(lines).to_lower()

func is_open(slot: int) -> bool:
	return hud.tip_slot == slot and hud.spell_tip.is_visible_in_tree()

func is_hidden() -> bool:
	return hud.tip_slot == -1 and not hud.spell_tip.is_visible_in_tree()

func hover(slot: int) -> bool:
	var cell: BaseButton = combat.spells[slot]
	input.motion(input.center(cell))
	hud.refresh(0.)
	hud.refresh(.21)
	var opened := is_open(slot)
	trial.check(opened, "Hovering the expedition's %s button reveals its card" % game.SPELLS[slot])
	return opened

func check_state(slot: int, ready: bool, words: Array) -> void:
	hud.refresh(0.)
	var detail: Dictionary = combat.spell_detail(slot)
	var state: String = detail.state.to_lower()
	var presented := card_text()
	trial.check(is_open(slot) and detail.ready == ready and hud.spell_tip.details == detail and
			words.all(func(part): return part in state) and state in presented,
			"%s shows its current availability on the card (expected %s, saw '%s')" % [game.SPELLS[slot], words, detail.state])

func inspect_belt() -> void:
	for slot in combat.spells.size():
		if not hover(slot): continue
		var detail: Dictionary = combat.spell_detail(slot)
		var drawn := card_text()
		trial.check(detail.title == game.SPELLS[slot] and detail.binding == KEYS[slot] and
				not detail.description.is_empty() and detail.cost == COSTS[slot] and detail.recharge == RECHARGES[slot],
				"%s identifies its key, effect, cost and base recharge" % game.SPELLS[slot])
		trial.check(hud.spell_tip.details == detail and detail.title.to_lower() in drawn and
				detail.binding.to_lower() in drawn and detail.description.to_lower() in drawn and
				detail.cost.to_lower() in drawn and detail.recharge.to_lower() in drawn,
				"%s draws its own spell details in the hovered card" % game.SPELLS[slot])
		var cell: BaseButton = combat.spells[slot]
		trial.check(cell.get_tooltip(cell.size * .5).is_empty(), "A second engine tooltip cannot cover " + game.SPELLS[slot])
		report.hovered_slots.append(game.SPELLS[slot])

func focus_and_cast(boss: Dictionary) -> void:
	if not hover(1): return
	game.profile.focus = 0
	hud.refresh(0.)
	trial.check(is_open(1) and hud.spell_tip.details.focus.is_empty() and "tideglass prism" not in card_text(),
			"Removing the Prism clears its bonus while the pointer stays on Frostbind")
	game.profile.focus = 3
	hud.refresh(0.)
	var focus_line := card_text()
	trial.check(is_open(1) and game.FOCI[3].to_lower() in focus_line and game.FOCUS_EFFECT[3].to_lower() in focus_line,
			"The open Frostbind card displays the equipped Prism and its actual bonus")
	check_state(1, true, ["ready"])
	await trial.snap("Spell-Tooltip-Frostbind")
	var hp_before: float = boss.hp
	var mana_before: float = game.mana
	input.click(input.center(combat.spells[1]))
	trial.check(is_equal_approx(hp_before - boss.hp, 47.) and is_equal_approx(mana_before - game.mana, 28.) and
			boss.gaze_breaks == 1, "Clicking through the hovered Frostbind card interrupts Velis for 47 damage and spends 28 mana")
	trial.step(30)
	var left: String = "%.1f" % (ceilf(game.cooldowns[2] * 10.) / 10.)
	check_state(1, false, [left])
	await trial.snap("Spell-Tooltip-Recharge")
	trial.step(60)
	var later: String = "%.1f" % (ceilf(game.cooldowns[2] * 10.) / 10.)
	check_state(1, false, [later])
	trial.check(later != left, "The displayed remaining recharge counts down with the combat clock")
	report["clicked_damage"] = hp_before - boss.hp

func inspect_resources() -> void:
	game.cooldowns[2] = 0.
	game.mana = 20.
	if hover(1):
		check_state(1, false, ["8", "mana"])
		input.click(input.center(combat.spells[1]))
		trial.check(game.cooldowns[2] == 0. and game.mana == 20., "A mana-blocked Frostbind click spends nothing")
		game.mana = 28.
		check_state(1, true, ["ready"])
	game.charge = 64.
	if hover(4):
		check_state(4, false, ["64", "100"])
		game.charge = 100.
		check_state(4, true, ["ready"])
	game.hp = 320.
	game.potions = 2
	if hover(6):
		check_state(6, false, ["full", "2"])
		game.hp = 130.
		check_state(6, true, ["ready", "2"])
		input.click(input.center(combat.spells[6]))
		trial.check(game.hp == 290. and game.potions == 1, "Clicking the tonic under its card restores 160 health and spends one tonic")
		game.cooldowns[7] = 0.
		check_state(6, true, ["ready", "1"])
		game.potions = 0
		check_state(6, false, ["no tonic"])

func inspect_edges() -> void:
	var viewport_rect: Rect2 = trial.get_viewport().get_visible_rect()
	for scale_id in [0, 2]:
		game.profile.hud_scale = scale_id
		hud.apply_combat_scale()
		for corner in [Vector2.ZERO, Vector2.ONE]:
			combat.set_layout({"belt": corner})
			var slot := 5 if corner == Vector2.ZERO else 6
			if not hover(slot): continue
			var card: Control = hud.spell_tip
			var card_rect: Rect2 = card.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, card.size)
			var cell: BaseButton = combat.spells[slot]
			var cell_rect: Rect2 = cell.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, cell.size)
			trial.check(viewport_rect.grow(1.).encloses(card_rect) and not card_rect.intersects(cell_rect),
					"The card fits beside the relocated %s button at HUD scale %d and belt anchor %s" % [game.SPELLS[slot], scale_id, corner])
			report.edge_positions += 1

func inspect_number_row() -> void:
	const NUMBER_KEYS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]
	const SIZES := ["Compact", "Standard", "Large"]
	var frames = combat.party_frames
	var viewport_rect: Rect2 = trial.get_viewport().get_visible_rect()
	combat.set_layout({})
	for scale_id in SIZES.size():
		# Each scale starts with the same living encounter and a full spell belt.
		game.enter_room()
		game.profile.hud_scale = scale_id
		hud.apply_combat_scale()
		game.cooldowns.fill(0.)
		game.charge = 100.
		game.mana = 100.
		hud.refresh(0.)
		await input.settle()
		input.press_key(KEY_TAB)
		trial.check(not game.selected_enemy.is_empty(), "Tab selects a live enemy at " + SIZES[scale_id])
		var portrait = frames.mend_button(0)
		input.motion(input.center(portrait))
		frames.refresh_mend_tip()
		var deadline := Time.get_ticks_msec() + 1200
		while not frames.mend_tip.is_visible_in_tree() and Time.get_ticks_msec() < deadline:
			await trial.get_tree().process_frame
			frames.refresh_mend_tip()
		trial.check(frames.mend_tip.is_visible_in_tree() and frames.mend_tip.icon_texture == frames.Portraits.ATLAS
				and frames.mend_tip.icon_region == frames.Portraits.region(game.companions[0].look),
				"The Warden's card shows the matching painted portrait at " + SIZES[scale_id])
		var casts := PackedStringArray()
		for slot in NUMBER_KEYS.size():
			var cell = combat.spells[slot]
			if not hover(slot): continue
			var rect: Rect2 = cell.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, cell.size)
			trial.check(viewport_rect.encloses(rect) and cell.binding == KEYS[slot]
					and hud.spell_tip.details.binding == cell.binding and hud.spell_tip.icon_texture == cell.art
					and hud.spell_tip.icon_region == cell.region
					and cell.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,
					"Visible number, painting and hover card agree for " + game.SPELLS[slot] + " at " + SIZES[scale_id])
			if slot == 1 and "--spell-tip-qa" in OS.get_cmdline_user_args():
				await trial.snap("Spell-Belt-" + SIZES[scale_id])
			input.press_key(NUMBER_KEYS[slot])
			hud.refresh(0.)
			trial.check(game.cooldowns[slot+1] == game.SPELL_COOLDOWNS[slot+1]
					and cell.seconds == game.cooldowns[slot+1],
					"Pressing " + KEYS[slot] + " casts " + game.SPELLS[slot] + " and updates its recharge at " + SIZES[scale_id])
			casts.append(cell.binding)
		report.number_row.append({"size": SIZES[scale_id], "keys": Array(casts)})

func inspect_dismissal() -> void:
	input.motion(trial.get_viewport().get_visible_rect().get_center())
	hud.refresh(0.)
	trial.check(is_hidden(), "Leaving the action bar dismisses the card")
	if not hover(2): return
	input.press_key(KEY_ESCAPE)
	trial.check(hud.page == "pause" and is_hidden(), "Pause immediately dismisses the spell card")
	input.press_key(KEY_ESCAPE)
	await input.settle()
	hud.refresh(0.)
	if not hover(3): return
	input.press_key(KEY_F10)
	input.motion(input.center(combat.spells[3]))
	hud.refresh(.30)
	trial.check(hud.page == "layout" and is_hidden(), "The layout editor suppresses spell cards over the preview belt")
	input.press_key(KEY_ESCAPE)
	await input.settle()
	hud.refresh(0.)
	if not hover(0): return
	var next: int = game.next_expedition()
	game.join(next)
	trial.check(game.site == next and game.chamber == 0 and is_hidden(), "Entering the next instance clears the previous card")
	hud.refresh(0.)
	if not hover(0): return
	game.city()
	hud.refresh(.30)
	trial.check(game.town and is_hidden(), "Returning to Lysmer dismisses the combat tooltip")

func run() -> Dictionary:
	var physics: bool = game.is_physics_processing()
	var profile: Dictionary = game.profile.duplicate(true)
	var zoom: float = game.world.distance
	game.set_physics_process(false)
	game.profile.hud_layout = {}
	game.profile.hud_scale = 1
	game.profile.focus = 3
	combat.set_layout({})
	hud.apply_combat_scale()
	game.world.distance = 16.4
	var boss: Dictionary = input.enter_glasswater()
	game.telegraph(boss)
	trial.step(63)
	hud.refresh(0.)
	await input.settle()
	trial.check(game.companions.size() == 4 and combat.is_visible_in_tree() and not hud.harbor_dock.visible,
			"Spell cards are exercised in the native expedition HUD with all four companions")
	input.motion(input.center(combat.spells[1]))
	hud.refresh(0.)
	hud.refresh(.10)
	trial.check(not hud.spell_tip.is_visible_in_tree(), "Briefly crossing a spell button leaves the card hidden")
	input.motion(trial.get_viewport().get_visible_rect().get_center())
	hud.refresh(.30)
	trial.check(is_hidden(), "Leaving before the hover delay cancels the pending card")
	inspect_belt()
	await focus_and_cast(boss)
	inspect_resources()
	inspect_edges()
	await inspect_number_row()
	await inspect_dismissal()
	game.profile = profile
	combat.set_layout(profile.hud_layout)
	hud.apply_combat_scale()
	game.world.distance = zoom
	game.city()
	hud.refresh(0.)
	game.set_physics_process(physics)
	return report

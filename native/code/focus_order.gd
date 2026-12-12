extends RefCounted

signal changed

const DURATION := 8.0
const ATTACK_RANGE := 14.0
const SELECT_HINT := "Select an enemy with Tab or right-click."

var target: Dictionary = {}
var remaining := 0.0

func can_issue(game) -> bool:
	return not game.town and not game.run_finished and game.hp > 0.0 \
			and game.end_clock <= 0.0 and game.hud.page == "" and game.rally.mode != "preview"

func valid_enemy(game, enemy: Dictionary) -> bool:
	return enemy.get("hp", 0.0) > 0.0 and is_instance_valid(enemy.get("node")) \
			and game.enemies.any(func(current): return is_same(current, enemy))

func has_fighter(game) -> bool:
	return game.companions.any(func(ally): return ally.hp > 0.0)

func dismiss_selection_hint(game, selected: Dictionary) -> void:
	if not is_instance_valid(game.hud.notice_label) or game.hud.notice_label.text != SELECT_HINT:
		return
	if valid_enemy(game, selected):
		game.hud.toast("", 0.0)

func clear() -> void:
	if target.is_empty():
		return
	target = {}
	remaining = 0.0
	changed.emit()

func issue(game) -> void:
	if not can_issue(game):
		return
	var selected: Dictionary = game.selected_enemy
	var has_selection := valid_enemy(game, selected)
	dismiss_selection_hint(game, selected)
	if not target.is_empty() and (not has_selection or is_same(target, selected)):
		clear()
		return
	if not has_fighter(game):
		game.hud.toast("No companions standing", 1.8)
		return
	if not has_selection:
		game.hud.toast(SELECT_HINT, 1.8)
		return
	target = selected
	remaining = DURATION
	changed.emit()
	game.sound("focus_call", true)

func advance(game, delta: float) -> void:
	if target.is_empty():
		return
	remaining = maxf(0.0, remaining - delta)
	if remaining <= 0.000001 or game.hp <= 0.0 or not valid_enemy(game, target):
		clear()

func companion_target(game, ally: Dictionary) -> Dictionary:
	var position: Vector3 = ally.node.position
	if target.is_empty():
		return preload("res://code/crew_tactics.gd").select(game,ally)
	if position.distance_squared_to(target.node.position) < ATTACK_RANGE * ATTACK_RANGE:
		return target
	# Work from the current formation when another enemy can already be hit.
	# Without a local target, the Warden can approach using normal movement.
	var local_foe: Dictionary = game.nearest(position, game.enemies, ATTACK_RANGE)
	return target if local_foe.is_empty() else local_foe

extends RefCounted

const SCORE = preload("res://code/encounter_score.gd")
const OPENING := 3.4
const PEARL_MARGIN := .24
const FRACTURE_DAMAGE := 120.
const STAGGER := 2.4

static func includes_pearl(game, center: Vector3, radius: float) -> bool:
	var pearl_position: Vector3 = game.mourner_pearl.global_position
	var offset := Vector2(pearl_position.x - center.x, pearl_position.z - center.z)
	return offset.length_squared() <= (radius - PEARL_MARGIN) * (radius - PEARL_MARGIN)

static func lock_strike(game, h: Dictionary) -> void:
	var pearl = game.mourner_pearl
	h.mourner_pearl = game.hp > 0. and not pearl.spent and includes_pearl(game, h.pos, h.r)
	if h.mourner_pearl:
		pearl.set_state(&"primed")

static func resolve(game, h: Dictionary) -> void:
	var pearl = game.mourner_pearl
	if not h.mourner_pearl or not is_instance_valid(pearl) or pearl.spent: return
	if not game.current_score_boss(h.e) or SCORE.covers(game.player.position, game, h):
		pearl.set_state(&"idle")
		return
	pearl.fracture()
	game.magic.return_resonance(pearl.global_position, h.e.node.global_position)
	game.hit(h.e, FRACTURE_DAMAGE)
	if h.e.hp <= 0.: return
	h.e.mourner_stagger_until = game.clock + STAGGER
	h.e.cast = STAGGER
	h.e.wait = maxf(h.e.wait, STAGGER)
	h.e.attack = "Fractured Pearl"
	# Hold the crusher at full extension until its ordinary movement clock resumes.
	var jaws: AnimationPlayer = h.pincers
	jaws.seek(.78 * jaws.get_animation("cast").length, true)

static func cue(game, boss: Dictionary) -> Dictionary:
	var pearl = game.mourner_pearl
	if not boss.get("mourner", false) or not is_instance_valid(pearl) or not game.current_score_boss(boss):
		return {}
	var recovery: float = boss.mourner_stagger_until - game.clock
	if recovery > 0.:
		return {"state":"stagger", "name":"Fractured Pearl", "hint":"Cast while the Mourner recovers",
			"seconds":recovery, "progress":clampf(1. - recovery/STAGGER, 0., 1.), "threat":false, "primed":false}
	if pearl.spent: return {}
	for h in game.hazards:
		if not is_same(h.e, boss): continue
		if not h.has("mourner_pearl") or h.left <= 0.: return {}
		var danger := SCORE.covers(game.player.position, game, h)
		var hint := "Missed the pearl · Leave the circle" if danger else "Pearl intact · Stay clear"
		if h.mourner_pearl:
			hint = "Leave the circle" if danger else "Hold clear to break the pearl"
		return {"state":"strike", "name":"Breaking Shell", "hint":hint, "seconds":h.left,
			"progress":clampf(1. - h.left/h.max, 0., 1.), "threat":danger, "primed":h.mourner_pearl}
	if SCORE.next_code(game, boss) != "K": return {}
	var primed := includes_pearl(game, game.player.position, game.GROUND_STRIKE_RADIUS)
	var seconds := maxf(0., maxf(boss.wait, maxf(boss.frozen, boss.cast)))
	return {"state":"lure", "name":"Breaking Shell", "hint":"Hold by the pearl" if primed else "Bait the claw onto the pearl",
		"seconds":seconds, "progress":clampf(1. - seconds/OPENING, 0., 1.), "threat":false, "primed":primed}

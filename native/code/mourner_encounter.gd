extends RefCounted

const SCORE = preload("res://code/encounter_score.gd")
const OPENING := 3.4
const PEARL_MARGIN := .24
const FRACTURE_DAMAGE := 120.
const STAGGER := 2.4
const SURGE_TIME := .40
const SNAP_TIME := .13

static func jaw_pose(left: float, duration: float) -> float:
	var windup := duration - SURGE_TIME
	if left >= SURGE_TIME:
		return .5 * smoothstep(0.,windup,duration-left)
	return .5 + .5 * smoothstep(0.,SNAP_TIME,SURGE_TIME-left)

static func advance_surge(game, h: Dictionary) -> void:
	if h.left > SURGE_TIME or not game.current_score_boss(h.e): return
	if not h.has("surge"):
		var surge := preload("res://code/mourner_surge.gd").new()
		game.world.stage.add_child(surge)
		var origin: Vector3 = h.e.crusher.tip.global_position
		surge.setup(origin,h.pos)
		h.surge = surge
		var voice := AudioStreamPlayer3D.new()
		voice.bus = preload("res://code/soundings.gd").CUES
		voice.stream = preload("res://art/mourner_pressure.wav")
		voice.unit_size = 16.
		voice.max_distance = 55.
		voice.volume_db = -4.
		surge.add_child(voice)
		voice.global_position = origin
		voice.play()
		h.surge_voice = voice
	h.surge.set_progress(clampf(1. - h.left/SURGE_TIME,0.,1.))

static func finish_surge(h: Dictionary) -> void:
	if is_instance_valid(h.get("surge")):
		h.surge.finish()
	h.erase("surge")
	h.erase("surge_voice")

static func pause_surges(hazards: Array, paused: bool) -> void:
	for h in hazards:
		if is_instance_valid(h.get("surge_voice")): h.surge_voice.stream_paused = paused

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
	game.hit(h.e, FRACTURE_DAMAGE,false)
	if h.e.hp <= 0.: return
	h.e.mourner_stagger_until = game.clock + STAGGER
	h.e.cast = STAGGER
	h.e.wait = maxf(h.e.wait, STAGGER)
	h.e.attack = "Fractured Pearl"
	# The dactyl stays against the fixed tooth while the creature recovers.
	var jaws: AnimationPlayer = h.pincers
	jaws.seek(jaws.get_animation("cast").length, true)

static func cue(game, boss: Dictionary) -> Dictionary:
	var pearl = game.mourner_pearl
	if not boss.get("mourner", false) or not is_instance_valid(pearl) or not game.current_score_boss(boss):
		return {}
	var recovery: float = boss.mourner_stagger_until - game.clock
	if recovery > 0.:
		return {"state":"stagger", "name":"Fractured Pearl", "hint":"Cast while the Mourner recovers",
			"seconds":recovery, "progress":clampf(1. - recovery/STAGGER, 0., 1.), "threat":false, "primed":false}
	for h in game.hazards:
		if not is_same(h.e, boss): continue
		if not h.has("mourner_pearl") or h.left <= 0.: return {}
		var danger := SCORE.covers(game.player.position, game, h)
		var hint := "Missed the pearl · Leave the circle" if danger else "Pearl intact · Stay clear"
		if pearl.spent:
			hint = "Leave the circle" if danger else "Stay clear"
		elif h.mourner_pearl:
			hint = "Leave the circle" if danger else "Hold clear to break the pearl"
		return {"state":"strike", "name":"Breaking Shell", "hint":hint, "seconds":h.left,
			"progress":clampf(1. - h.left/h.max, 0., 1.), "threat":danger, "primed":h.mourner_pearl,
			"launch_at":1. - SURGE_TIME/h.max, "travelling":h.has("surge")}
	if pearl.spent or SCORE.next_code(game, boss) != "K": return {}
	var primed := includes_pearl(game, game.player.position, game.GROUND_STRIKE_RADIUS)
	var seconds := maxf(0., maxf(boss.wait, maxf(boss.frozen, boss.cast)))
	return {"state":"lure", "name":"Breaking Shell", "hint":"Hold by the pearl" if primed else "Bait the claw onto the pearl",
		"seconds":seconds, "progress":clampf(1. - seconds/OPENING, 0., 1.), "threat":false, "primed":primed}

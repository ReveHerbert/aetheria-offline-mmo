extends RefCounted

const Regalia = preload("res://code/aurel_regalia.gd")

const REACH := 22.0
const HALF_WIDTH := 1.65
const WINDUP := 0.42
const SWEEP_TIME := 1.0
const EXIT_TIME := 0.38
const DAMAGE := 249.0
const SWEEP_END := WINDUP + SWEEP_TIME
const DURATION := SWEEP_END + EXIT_TIME
# Local to the Ivory Wyrm's animated body, at the end of its lower jaw.
const MUZZLE := Vector3(0, 1.51, 1.89)

static func launch(game, aim: Vector3, target: Dictionary) -> Dictionary:
	var origin: Vector3 = game.player.global_position
	var direction := (aim - origin).slide(Vector3.UP).normalized()
	if direction.is_zero_approx():
		direction = game.aim_last
	var beast: Node3D = game.world.instance("beastW")
	game.allies_root.add_child(beast)
	beast.scale = Vector3.ONE * 1.5
	var animator: AnimationPlayer = beast.get_node("Animator")
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animator.play("breath")
	var finish := origin + direction * REACH
	var flight := {"node": beast, "animator": animator, "body": beast.get_node("Joint0/Joint1"),
		"origin": origin, "finish": finish, "direction": direction, "target": target,
		"elapsed": 0.0, "hit_ids": {}, "positions": {}}
	Regalia.attach(flight)
	position_dragon(flight)
	game.magic.begin_aurel(origin, finish, HALF_WIDTH)
	return flight

static func coverage(time: float) -> float:
	return clampf((time - WINDUP) / SWEEP_TIME, 0.0, 1.0)

static func position_dragon(flight: Dictionary) -> void:
	var time: float = flight.elapsed
	var approach := 1.0 - clampf(time / WINDUP, 0.0, 1.0)
	var departure := clampf((time - SWEEP_END) / EXIT_TIME, 0.0, 1.0)
	var along := coverage(time) * REACH - 5.5 - approach * 7.0 + departure * 8.0
	var height := 2.45 + approach * 1.5 + departure * departure * 3.8
	var direction: Vector3 = flight.direction
	var beast: Node3D = flight.node
	beast.rotation = Vector3(0.13 - departure * 0.43, atan2(direction.x, direction.z), 0.0)
	beast.global_position = flight.origin + direction * along + Vector3.UP * height
	Regalia.pose(flight)

static func advance(game, dt: float) -> void:
	if dt <= 0.0:
		return
	var flight: Dictionary = game.dragon_pass
	var previous: float = flight.elapsed
	var time := previous + dt
	flight.elapsed = time
	flight.animator.advance(dt)
	position_dragon(flight)
	var crossing := time >= WINDUP and previous < SWEEP_END
	for enemy in game.enemies:
		if enemy.hp <= 0.0:
			continue
		var id: int = enemy.node.get_instance_id()
		if flight.hit_ids.has(id):
			continue
		var point: Vector3 = enemy.node.global_position
		var last: Vector3 = flight.positions.get(id, point)
		flight.positions[id] = point
		if crossing and crossed(flight, last, point, previous, time):
			flight.hit_ids[id] = true
			game.hit(enemy, DAMAGE)
	if crossing:
		var progress := coverage(time)
		var strike: Vector3 = flight.origin.lerp(flight.finish, progress)
		var mouth: Vector3 = flight.body.to_global(MUZZLE)
		game.magic.aurel.draw_sweep(mouth, strike, progress, 1.0)
		if time >= SWEEP_END:
			game.magic.release_aurel()
	if time >= DURATION:
		stop(game, false)

static func crossed(flight: Dictionary, last: Vector3, point: Vector3, previous: float, time: float) -> bool:
	# Intersect the live creature's motion with the advancing contact front.
	# A creature walking toward Aurel can cross between two physics samples.
	var from := maxf(previous, WINDUP)
	var until := minf(time, SWEEP_END)
	var before := last.lerp(point, inverse_lerp(previous, time, from))
	var after := last.lerp(point, inverse_lerp(previous, time, until))
	var direction: Vector3 = flight.direction
	var origin: Vector3 = flight.origin
	var ahead := (before - origin).dot(direction) - REACH * coverage(from)
	var behind := (after - origin).dot(direction) - REACH * coverage(until)
	if ahead < -0.00001 or behind > 0.00001:
		return false
	var fraction := clampf(ahead / maxf(0.00001, ahead - behind), 0.0, 1.0)
	var contact := before.lerp(after, fraction) - origin
	return absf(contact.dot(Vector3.UP.cross(direction))) <= HALF_WIDTH

static func stop(game, cancel_imprint: bool) -> void:
	var flight: Dictionary = game.dragon_pass
	if not flight.is_empty():
		var beast: Node3D = flight.node
		beast.hide()
		beast.queue_free()
		game.dragon_pass = {}
	if cancel_imprint:
		game.magic.cancel_aurel()
	else:
		game.magic.release_aurel()

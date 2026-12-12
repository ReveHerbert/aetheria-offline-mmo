extends RefCounted

const Beacon = preload("res://code/watchfire_beacon.gd")
const Regalia = preload("res://code/harrow_regalia.gd")
const CENTERS := [Vector3(-3.4,0.,.35), Vector3(3.4,0.,.35)]
const REFUGE_OFFSETS := [Vector3(.88,0.,-.91), Vector3(-.88,0.,.91),
		Vector3(-.88,0.,-.91), Vector3(.88,0.,.91)]
const CAST_TIME := 3.2
const AFTERGLOW_TIME := 1.
const CHARGE_TIME := 4.
const DAMAGE := 52.
const BONUS_DAMAGE := 70.
const RADIUS := 2.65

var mode := "idle"
var active_index := -1
var remaining := 0.
var charge_left := 0.
var beacons: Array[Beacon] = []
var _boss: Dictionary = {}
var _next_index := 0
var _animator: AnimationPlayer
var _voice: AudioStreamPlayer

func setup(game, boss: Dictionary) -> void:
	_boss = boss
	Regalia.fit(boss)
	_animator = boss.figure.get_node("Animator")
	for index in CENTERS.size():
		var beacon := Beacon.new()
		beacon.name = "WestWatchfire" if index == 0 else "EastWatchfire"
		beacon.position = CENTERS[index]
		game.allies_root.add_child(beacon)
		beacon.set_state("cold",0.)
		beacons.append(beacon)

func _stop_voice() -> void:
	if is_instance_valid(_voice):
		_voice.stop()
		_voice.queue_free()
	_voice = null

func set_paused(paused: bool) -> void:
	if is_instance_valid(_voice) and _voice.stream_paused != paused:
		_voice.stream_paused = paused

func cancel() -> void:
	_stop_voice()
	if not _boss.is_empty():_boss.sounding = false
	for beacon in beacons:
		beacon.set_state("cold",0.)
	_boss = {}
	_animator = null
	mode = "idle"
	active_index = -1
	_next_index = 0
	remaining = 0.
	charge_left = 0.

func reset() -> void:
	cancel()
	# The chamber root owns both meshes and frees them during the transition.
	beacons.clear()

func begin(game, boss: Dictionary) -> void:
	if mode == "warning" or not is_same(_boss,boss) or boss.hp <= 0.:
		return
	if active_index >= 0:beacons[active_index].set_state("cold",0.)
	active_index = _next_index
	_next_index = 1 - active_index
	mode = "warning"
	remaining = CAST_TIME
	boss.attack = "Whiteout"
	boss.cast = CAST_TIME
	boss.wait = CAST_TIME + 2.
	boss.sounding = true
	game.face(boss.node,game.threat.frontline(game,boss) - boss.node.position)
	_animator.play("breath",0.)
	_animator.pause()
	_animator.seek(0.,true)
	beacons[active_index].set_state("kindling",0.)
	_voice = game.sound("watchfire_draw",true)

static func _inside(point: Vector3, center: Vector3) -> bool:
	var offset := Vector2(point.x-center.x,point.z-center.z)
	# A point authored on the rim can round a few micrometers outward.
	return offset.length() <= RADIUS + .00001

func is_sheltered(point: Vector3) -> bool:
	return active_index >= 0 and _inside(point,CENTERS[active_index])

func refuge(slot: int) -> Vector3:
	return CENTERS[active_index] + REFUGE_OFFSETS[slot]

func take_charge() -> float:
	if charge_left <= 0. or _boss.is_empty() or _boss.hp <= 0.:
		return 0.
	charge_left = 0.
	return BONUS_DAMAGE

func _pulse(game) -> void:
	var center: Vector3 = CENTERS[active_index]
	_stop_voice()
	_boss.sounding = false
	_boss.cast = .45
	_animator.play("breath",0.)
	_animator.seek(_animator.get_animation("breath").length * .7,true)
	mode = "afterglow"
	remaining = AFTERGLOW_TIME
	beacons[active_index].set_state("shelter",0.)
	game.magic.whiteout_pulse(center)
	game.sound("watchfire_break",true)
	if _inside(game.player.position,center):charge_left = CHARGE_TIME
	# Keep the sampled refuge even when this blow kills the Wizard and clears the encounter.
	game.hurt(center,DAMAGE,func(point: Vector3):return absf(point.x)<18.4 and not _inside(point,center))

func advance(game, dt: float) -> void:
	if _boss.is_empty():return
	if _boss.hp <= 0. or game.run_finished:
		cancel()
		return
	if mode == "warning":
		var slice := minf(remaining,dt)
		charge_left = maxf(0.,charge_left-slice)
		remaining -= slice
		var progress := 1. - remaining / CAST_TIME
		beacons[active_index].set_state("kindling",progress)
		_animator.seek(_animator.get_animation("breath").length * .34 * progress,true)
		if remaining > .000001:return
		_pulse(game)
		dt -= slice
	charge_left = maxf(0.,charge_left-dt)
	if charge_left < .000001:charge_left = 0.
	if mode == "afterglow":
		remaining = maxf(0.,remaining-dt)
		if remaining > .000001:
			beacons[active_index].set_state("shelter",1. - remaining / AFTERGLOW_TIME)
		else:
			beacons[active_index].set_state("cold",0.)
			remaining = 0.
			active_index = -1
			mode = "idle"

extends Node

# Preserve the wizard's animation, healing target, loadout and authoritative
# movement pivot. The visible animal is a second rig under the same Figure,
# so a player rebuild takes its whole subtree with it.
const Wyrm = preload("res://code/twin_wyvern.gd")
const U := Vector3.UP
var _game
var _artist := Wyrm.new()
var _figure: Node3D
var _wizard: Node3D
var _wizard_visible := true
var _body: Wyrm.Drake
var _last := Vector3.ZERO
var _heading := 0.
var _speed := 0.
var _climb := 0.
var _lift := 0.
var _last_air := 0.
var _size := 1.
var _urge := 0.
var _fall := 0.
var _arena_state := ""

func setup(g) -> void:
	_game = g
	# Pose the animal after Realm has resolved movement and leap.
	process_physics_priority = 12
	sync()

func active() -> bool:
	return is_instance_valid(_body) and is_instance_valid(_figure) and is_instance_valid(_wizard)

func muzzle() -> Vector3:
	if active():
		return _artist.muzzle(_body)
	if is_instance_valid(_game) and is_instance_valid(_game.player):
		return _game.player.global_position + U * (1.48 + _game.leap.height)
	return Vector3.ZERO

func _restore() -> void:
	if is_instance_valid(_wizard):
		_wizard.visible = _wizard_visible
	if is_instance_valid(_body):
		_body.free()
	_body = null
	_figure = null
	_wizard = null

func _exit_tree() -> void:
	# On shutdown the Figure already owns its drake. Do not schedule
	# work on the tree while the renderer is releasing all of its nodes.
	if is_instance_valid(_game) and _game.ending_session:return
	if is_instance_valid(_wizard):
		_wizard.visible = _wizard_visible
	if is_instance_valid(_body):
		_body.hide()
		_body.queue_free()
	_body = null
	_figure = null
	_wizard = null

# After a knockout, T sets the next loadout. Keep the fallen model and
# the current round's spell icons on the same form until the return.
func _wearing_wyvern() -> bool:
	var a = _game.arena
	if a.state!="" and not a.units.is_empty() and (a.units[0].hp<=0. or a.state=="result"):
		return a.units[0].get("nacrewing",false)
	return _game.profile.get("nacrewing",false)

func sync() -> void:
	var figure: Node3D
	var skin_id := 0
	if is_instance_valid(_game) and is_instance_valid(_game.player) and _wearing_wyvern():
		if not (_game.town and _game.riding and is_instance_valid(_game.mounted)):
			figure = _game.player.get_node_or_null("Figure") as Node3D
			skin_id = clampi(int(_game.profile.get("nacre_skin",0)),0,2)
	if active() and _figure == figure:
		if _body.skin_id != skin_id:
			_artist.dress(_body,skin_id)
		return
	if is_instance_valid(_wizard) or is_instance_valid(_body) or is_instance_valid(_figure):
		_restore()
	if not is_instance_valid(figure) or not figure.is_inside_tree():
		return
	var wizard := figure.get_node_or_null("Joint0") as Node3D
	if not wizard:
		return
	_figure = figure
	_wizard = wizard
	_wizard_visible = wizard.visible
	_body = _artist.make(0,skin_id) as Wyrm.Drake
	# Ignore the legs' stride lean and the arena's sideways fallen pivot.
	# The drake's local yaw now also measures the actual turn in world space.
	_body.top_level = true
	_figure.add_child(_body)
	preload("res://code/gloaming.gd").dress(_body)
	_body.watch.set_process(false)
	_wizard.hide()
	_arena_state = _game.arena.state
	_reset_pose()
	_advance(0., false)

func _reset_pose() -> void:
	_last = _figure.global_position
	_heading = _game.player.global_rotation.y
	_last_air = _last.y
	_climb = 0.
	_speed = 0.
	_lift = 0.
	_urge = 0.
	_fall = 0.
	_size = _scale_for_view()
	_body.tracking = false
	_body.bank = 0.
	_body.recoil = 0.
	_body.surge = 0.

func _scale_for_view() -> float:
	var arena = _game.arena
	# Fit the lobby pedestal, leave room for the name and health plates in
	# large melees, and keep the rear wing clear of the closest travel lens.
	if arena.state == "lobby":
		return .59
	var size := .91 if _game.town else .715
	if arena.state != "":
		size = .575 if arena.size_mode >= 5 else .635
	elif not _game.town and _game.companions.size() > 5:
		size = .63
	if _game.world.mmo:
		size *= lerpf(.76, 1., smoothstep(2.4, 5.2, _game.world.distance))
	return size

func _fallen() -> bool:
	var arena = _game.arena
	if arena.state != "":
		return not arena.units.is_empty() and arena.units[0].hp <= 0.
	return not _game.town and _game.hp <= 0.

func _paused() -> bool:
	var arena = _game.arena
	if arena.choosing or arena.state in ["paused","result"]:
		return true
	# The lobby deliberately hides the main HUD behind its own arena page.
	return arena.state == "" and _game.hud.page != ""

func cast(slot: int) -> void:
	sync()
	if not active() or _fallen() or _paused() or slot < 1 or slot > 5:
		return
	# A turn on the same tick as a spell should already send the first
	# breath frame along the new heading, not back towards the last target.
	_heading = _game.player.global_rotation.y
	_urge = 1. if slot == 5 else (.84 if slot == 2 else .61)
	_advance(0., true)

func _physics_process(dt: float) -> void:
	sync()
	if not active():
		return
	_body.visible = _figure.is_visible_in_tree()
	if not _body.visible:
		return
	var state: String = _game.arena.state
	# A rematch reuses the same Figure and resets its position in one tick.
	if state == "battle" and _arena_state in ["lobby","result"]:
		_reset_pose()
	if state == "result" and state != _arena_state and _fallen():
		_fall = 1.
		_advance(0., false)
	_arena_state = state
	if _paused():
		return
	_advance(minf(.1,dt), false)

func _advance(dt: float, attack: bool) -> void:
	var at := _figure.global_position
	var dead := _fallen()
	var step := at - _last
	if step.length_squared() > 9.:
		_reset_pose()
		step = Vector3.ZERO
	if dt > 0.:
		var travel := step.slide(U).length()/dt
		var rise := clampf((at.y - _last_air)/dt, -6., 6.)
		_speed = lerpf(_speed, minf(12.,travel), 1. - exp(-dt * 14.))
		_climb = lerpf(_climb, rise, 1. - exp(-dt * 9.))
		_last = at
		_last_air = at.y
		if not dead:
			_heading = lerp_angle(_heading, _game.player.global_rotation.y, 1. - exp(-dt * 16.))
		_size = lerpf(_size, _scale_for_view(), 1. - exp(-dt * 8.))
		_urge = move_toward(_urge, 0., dt * 2.45)
	var powers = _game.get("nacre_spells")
	var soaring: bool = not dead and powers != null and powers.flying
	var old := _lift
	_lift = move_toward(_lift, 1. if soaring else 0., dt * (3.15 if soaring else 2.34))
	var loft := smoothstep(0.,1.,_lift)
	var heave := (loft - smoothstep(0.,1.,old)) / maxf(.001,dt)
	_fall = move_toward(_fall, 1. if dead else 0., dt * (2.92 if dead else 4.1))
	var rest := smoothstep(0.,1.,_fall)
	_body.scale = Vector3.ONE * _size
	_body.rotation = Vector3(0., _heading, 0.)
	_body.global_position = at + U * (.42 * loft + .074 * _urge)
	_artist.pose(_body, (_speed > .32 or soaring) and not dead, attack, dt * (1. - rest))
	# Add lift through the sternum, a short leading-edge flex on a cast,
	# and a folded resting pose while waiting for revival. pose() rebuilds
	# all these joint angles from the current beat, so there is no drift.
	var pitch := clampf(-.025 * _climb - .027 * heave, -.19,.19)
	_body.frame.rotation.x += pitch + .052 * _urge
	_body.figure.position.y -= .62 * rest
	_body.frame.rotation = _body.frame.rotation.lerp(Vector3(.19,.03,.107), rest)
	for i in 2:
		var side := -1. if i == 0 else 1.
		var wing := _body.pivots[i]
		wing.rotation.z += side * (.087 * loft * sin(_body.beat) + .064 * _urge)
		wing.rotation.y += side * (.066 * loft + .068 * _urge)
		wing.rotation = wing.rotation.lerp(Vector3(.07,.82*side,.093*side), rest)
	if dead:
		_body.breath.hide()

extends Node3D

const WATER = preload("res://code/high_tide.gdshader")
const FIRST_WARNING = 3.8
const NEXT_CHAMBER_WARNING = 1.35
const WARNING_TIME = 2.15
const CROSS_TIME = 2.8
const PERIOD = 9.8
const GAP_HALF = 1.65
const DAMAGE = 38.0
const CREST_HALF = 0.34
const NORTH = -11.45
const SOUTH = 11.45

var phase: StringName = &"idle"
var remaining := FIRST_WARNING
var gap_x := 0.0
var wave_z := NORTH
var direction := 1
var wave_index := 0

var _warning: MeshInstance3D
var _crest: MeshInstance3D
var _previous := {}
var _struck := {}

func _make_surface(size_m: Vector2, width_cuts: int, depth_cuts: int, warning: bool) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = size_m
	plane.subdivide_width = width_cuts
	plane.subdivide_depth = depth_cuts
	var water := ShaderMaterial.new()
	water.shader = WATER
	water.set_shader_parameter("is_warning",warning)
	water.set_shader_parameter("gap_half",GAP_HALF)
	water.set_shader_parameter("grain",preload("res://art/slate.webp"))
	var surface := MeshInstance3D.new()
	surface.mesh = plane
	surface.material_override = water
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.extra_cull_margin = 1.6
	surface.visible = false
	add_child(surface)
	return surface

func reset(continuing:bool=false) -> void:
	phase = &"idle"
	remaining = NEXT_CHAMBER_WARNING if continuing else FIRST_WARNING
	wave_z = NORTH
	direction = 1
	if not continuing:wave_index = 0
	_previous.clear()
	_struck.clear()
	if _warning != null:
		_warning.hide()
		_crest.hide()

func _begin_warning(game) -> void:
	if _warning == null:
		_warning = _make_surface(Vector2(37.,SOUTH-NORTH),0,0,true)
		_warning.position = Vector3(0,.085,(NORTH+SOUTH)*.5)
		_crest = _make_surface(Vector2(37.,3.8),150,23,false)
	var origin:float=game.voyage.center()
	_warning.position.x=origin
	_crest.hide()
	wave_index += 1
	direction = 1 if wave_index % 2 == 1 else -1
	wave_z = NORTH if direction == 1 else SOUTH
	var player_x: float = game.player.position.x
	if game.hp<=0. or absf(player_x-origin)>17.65:
		player_x=game.threat.frontline(game,game.enemies[0]).x
	var shift := 3.35 if (wave_index+int(game.chamber)+int(game.site)) % 2 == 0 else -3.35
	# Near a quay wall the break turns back toward the court.
	if absf(player_x+shift-origin)>12.5:shift = -shift
	gap_x = clampf(player_x+shift,origin-12.5,origin+12.5)
	for surface in [_warning,_crest]:
		surface.material_override.set_shader_parameter("island",origin)
		surface.material_override.set_shader_parameter("gap_x",gap_x)
		surface.material_override.set_shader_parameter("wave_dir",float(direction))
		surface.material_override.set_shader_parameter("age",0.)
	_warning.show()
	game.sound("surge_draw")
	phase = &"warning"
	remaining = WARNING_TIME

func _begin_crossing(game) -> void:
	phase = &"crossing"
	remaining = CROSS_TIME
	_struck.clear()
	_previous.clear()
	_previous[game.player.get_instance_id()] = game.player.position
	for ally in game.companions:
		_previous[ally.node.get_instance_id()] = ally.node.position
	_crest.position = Vector3(_warning.position.x,.042,wave_z)
	_crest.show()
	_warning.hide()
	game.sound("surge_break")

# Intersect a time interval with the part of a stride inside two parallel
# banks. Reversed intervals are empty, including a stride along a dry edge.
static func _clip(t:Vector2, start:float, finish:float, extent:float) -> Vector2:
	var d:=finish-start
	if absf(d)<.000001:return t if absf(start)<extent else Vector2(1.,0.)
	var a:=(-extent-start)/d
	var b:=(extent-start)/d
	return Vector2(maxf(t.x,minf(a,b)),minf(t.y,maxf(a,b)))

# Intersect the moving actor and the moving crest over the same tick. This
# also covers a fast Mist Step and prevents large steps skipping the wave.
func _touches(actor:Node3D, old_z:float) -> bool:
	var id := actor.get_instance_id()
	var current := actor.position
	var previous:Vector3 = _previous.get(id,current)
	_previous[id] = current
	if _struck.has(id):return false
	var from := previous.z-old_z
	var to := current.z-wave_z
	var first := 0.
	var last := 1.
	if absf(to-from)<0.00001:
		if absf(from)>CREST_HALF:return false
	else:
		var a := (-CREST_HALF-from)/(to-from)
		var b := (CREST_HALF-from)/(to-from)
		first = maxf(0.,minf(a,b))
		last = minf(1.,maxf(a,b))
		if first>last:return false
	# high_tide.gdshader cuts each island out of the plane, including its
	# diagonal corners. Clip the same part of the stride that met the crest
	# so it can never hit a party member back on the bridge or another deck.
	var origin:=_crest.position.x if _crest!=null else 0.
	var court:=absf(origin)<.01
	var x0:=previous.x-origin
	var x1:=current.x-origin
	var t:=_clip(Vector2(first,last),x0,x1,18.4 if court else 16.)
	t=_clip(t,previous.z,current.z,11.45 if court else 9.7)
	if t.x>t.y:return false
	var slope:=1. if court else 1.13
	var corner:=26. if court else 21.
	t=_clip(t,x0*slope+previous.z,x1*slope+current.z,corner)
	t=_clip(t,x0*slope-previous.z,x1*slope-current.z,corner)
	if t.x>t.y:return false
	var enter_x := lerpf(previous.x,current.x,t.x)
	var exit_x := lerpf(previous.x,current.x,t.y)
	if maxf(absf(enter_x-gap_x),absf(exit_x-gap_x))<=GAP_HALF:return false
	_struck[id] = true
	return true

func _cross(game) -> void:
	var old_z := wave_z
	var distance_traveled := 1.-remaining/CROSS_TIME
	wave_z = lerpf(NORTH,SOUTH,distance_traveled if direction==1 else 1.-distance_traveled)
	_crest.position.z = wave_z
	_crest.material_override.set_shader_parameter("age",CROSS_TIME-remaining)
	if _touches(game.player,old_z):
		game.damage_player(DAMAGE)
	for ally in game.companions:
		if ally.hp>0 and _touches(ally.node,old_z):
			game.damage_companion(ally, DAMAGE*.78)

func step(game, dt:float) -> void:
	if not game.enemies.any(func(enemy):return enemy.hp>0):
		if phase!=&"idle":reset(true)
		return
	var unused := dt
	while unused>0.000001:
		var slice := minf(unused,remaining)
		remaining -= slice
		unused -= slice
		match phase:
			&"warning":_warning.material_override.set_shader_parameter("age",WARNING_TIME-remaining)
			&"crossing":_cross(game)
		if remaining>0.000001:break
		match phase:
			&"idle":_begin_warning(game)
			&"warning":_begin_crossing(game)
			&"crossing":
				_crest.hide()
				phase = &"idle"
				remaining = PERIOD-WARNING_TIME-CROSS_TIME

func steer(game, ally, base_goal:Vector3) -> Vector3:
	if phase==&"idle":return base_goal
	var position3:Vector3 = ally.node.position
	if phase==&"crossing" and (position3.z-wave_z)*direction < -CREST_HALF-.14:return base_goal
	var inside := GAP_HALF-.27
	if absf(position3.x-gap_x)>inside:
		# Spend the warning crossing laterally. Keep the four Wizards spaced
		# around the break once they reach shelter.
		var lane := gap_x+clampf(position3.x-gap_x,-inside+.12,inside-.12)
		return game.bound(Vector3(lane,0,position3.z))
	return game.bound(Vector3(clampf(base_goal.x,gap_x-inside,gap_x+inside),0,base_goal.z))

extends RefCounted

const Standard = preload("res://code/rally_standard.gd")
const FORMATION := [Vector2(0,1.55), Vector2(0,-1.55), Vector2(-1.70,0), Vector2(1.70,0)]
const ARRIVAL := .72

var mode := ""
var center := Vector3.ZERO
var standard
var slots := PackedVector3Array()
var dragon_slots := PackedVector3Array()
var elapsed := 0.
var flank_sign := 0.
var last_hero := Vector3.ZERO
var last_dragon := Vector3.ZERO
var last_jaw := Vector3.ZERO

func reset(parent: Node3D, town: bool) -> void:
	clear()
	standard = null
	dragon_slots.clear()
	flank_sign = 0.
	if not town:
		standard = Standard.new()
		parent.add_child(standard)
		standard.update_visual("",0.)

func clear() -> void:
	mode = ""
	slots.clear()
	elapsed = 0.
	if is_instance_valid(standard):standard.update_visual("",0.)

func point_at(game, pointer: Vector2) -> Variant:
	if not game.get_viewport().get_visible_rect().has_point(pointer):return null
	if game.get_viewport().gui_get_hovered_control() != null:return null
	var projected = game.world.ground_point(pointer)
	if projected == null:return null
	var ground: Vector3 = game.bound(projected)
	if ground.distance_squared_to(projected) > .0004:return null
	return ground

func preview(game, pointer: Vector2) -> void:
	var ground = point_at(game,pointer)
	if ground == null:
		standard.update_visual("",0.)
		return
	standard.global_position = ground
	standard.update_visual("preview",elapsed)

func begin(game) -> void:
	mode = "preview"
	elapsed = 0.
	preview(game,game.get_viewport().get_mouse_position())

func place(game, pointer: Vector2) -> bool:
	var ground = point_at(game,pointer)
	if ground == null:return false
	center = ground
	var foe: Dictionary = game.nearest(center,game.enemies)
	var forward: Vector3 = center.direction_to(foe.node.position) if not foe.is_empty() else Vector3.FORWARD
	if forward.length_squared()<.01:forward=Vector3.FORWARD
	var side := Vector3(forward.z,0.,-forward.x)
	var anchor := inset_anchor(game,center,1.72)
	slots.clear()
	for offset: Vector2 in FORMATION:
		slots.append(game.bound(anchor + offset.x*side + offset.y*forward))
	mode = "held"
	elapsed = 0.
	standard.global_position = center
	standard.update_visual(mode,elapsed)
	return true

func update(game, dt: float) -> void:
	if mode.is_empty():return
	elapsed += dt
	if mode == "preview":
		preview(game,game.get_viewport().get_mouse_position())
	else:
		standard.update_visual(mode,elapsed)

func slot_goal(_game, slot: int) -> Vector3:
	return slots[slot]

func arrived_count(game) -> int:
	if mode != "held":return 0
	var arrived := 0
	for ally in game.companions:
		if ally.hp>0. and ally.node.position.distance_squared_to(slots[ally.slot]) <= ARRIVAL*ARRIVAL:
			arrived += 1
	return arrived

func inset_anchor(game, at: Vector3, margin: float) -> Vector3:
	# Keep the standard at the cursor. Only the formation shifts inward near a wall.
	var left: float = game.bound(Vector3(-100.,0.,0.)).x + margin
	var right: float = game.bound(Vector3(100.,0.,0.)).x - margin
	var x := clampf(at.x,left,right)
	var outer := x + margin if x >= 0. else x - margin
	var back: float = game.bound(Vector3(outer,0.,-100.)).z + margin
	var front: float = game.bound(Vector3(outer,0.,100.)).z - margin
	return Vector3(x,0.,clampf(at.z,back,front))

func prepare_dragon_slots(game, dragon: Dictionary) -> void:
	var body: Vector3 = dragon.node.position
	var hero: Vector3 = game.player.position
	var jaw: Vector3 = dragon.rime_fx.get_parent_node_3d().global_position
	jaw.y = 0.
	if dragon_slots.size()==FORMATION.size() and hero.distance_squared_to(last_hero)<.01 and body.distance_squared_to(last_dragon)<.01 and jaw.distance_squared_to(last_jaw)<.0064:
		return
	last_hero = hero
	last_dragon = body
	last_jaw = jaw
	var forward := hero.direction_to(body)
	if forward.length_squared()<.01:forward=Vector3.FORWARD
	var flank := Vector3(forward.z,0.,-forward.x)
	var camera_depth: float = flank.dot(game.world.camera.global_basis.z)
	# Keep the Warden behind the visible cheek when the Wizard changes sides.
	# Near an edge-on view, retain the previous flank to avoid repeated crossings.
	if flank_sign == 0. or flank_sign * camera_depth > .12:
		flank_sign = -1. if camera_depth > 0. else 1.
	flank *= flank_sign
	var rear := inset_anchor(game,hero,2.55)
	var preferred := [body + flank*3.4 - forward*.85, rear - forward*2.40,
			rear - forward*.45 + flank*2.5, rear - forward*.45 - flank*2.5]
	dragon_slots.clear()
	var reserved := PackedVector3Array([hero,jaw])
	for i in preferred.size():
		var goal := clear_spot(game,body,preferred[i],3.05 if i==0 else 4.20,reserved)
		dragon_slots.append(goal)
		reserved.append(goal)

func clear_spot(game, body: Vector3, preferred: Vector3, clearance: float, reserved: PackedVector3Array) -> Vector3:
	var best: Vector3 = game.bound(preferred)
	if available(best,body,clearance,reserved):return best
	var score := INF
	# At a wall a simple clamp can send multiple roles onto the same spot.
	for radius in [clearance+.12,clearance+1.85,clearance+3.5]:
		for i in 16:
			var angle := TAU*i/16.
			var option: Vector3 = game.bound(body + Vector3(cos(angle),0.,sin(angle))*radius)
			var distance := option.distance_squared_to(preferred)
			if distance < score and available(option,body,clearance,reserved):
				best = option
				score = distance
	return best

func available(point: Vector3, body: Vector3, clearance: float, reserved: PackedVector3Array) -> bool:
	if point.distance_squared_to(body) < clearance*clearance:return false
	for other in reserved:
		if point.distance_squared_to(other)<1.50*1.50:return false
	return true

func default_goal(game, ally: Dictionary, foe: Dictionary) -> Vector3:
	if foe.vaelora and dragon_slots.size()==FORMATION.size():return dragon_slots[ally.slot]
	if ally.slot == 0:return foe.node.position - game.player.position.direction_to(foe.node.position)*1.6
	return game.player.position + Vector3((ally.slot%2*2-1)*1.8,0,(ally.slot/2)*1.9+.52)

func clear_of_circles(circles: Array, from: Vector3, to: Vector3) -> bool:
	var moving := from.distance_squared_to(to) > .0001
	for h in circles:
		var origin: Vector3 = h.pos
		var inner: float = h.r*.48-.05 if h.kind=="bell" else 0.
		if inner>0. and from.distance_squared_to(origin)<inner*inner and to.distance_squared_to(origin)<inner*inner:
			continue
		var nearest := Geometry3D.get_closest_point_to_segment(origin,from,to) if moving else from
		var outer: float = h.r+.05
		if nearest.distance_squared_to(origin)<outer*outer:return false
	return true

func circle_escape(game, circles: Array, at: Vector3, goal: Vector3) -> Vector3:
	if clear_of_circles(circles,at,goal):return goal
	if clear_of_circles(circles,at,at):return at
	# Choir and Shard Fan draw several circles at once. Check each potential
	# refuge against all of them before sending the companion there.
	var best := at
	var shortest := INF
	for h in circles:
		var origin: Vector3 = h.pos
		var radial := origin.direction_to(at) if origin.distance_squared_to(at)>.0001 else center.direction_to(at)
		if radial.length_squared()<.01:radial=Vector3.RIGHT
		var radii: Array = [h.r+.22]
		if h.kind=="bell":radii.append(h.r*.48-.22)
		for radius: float in radii:
			for i in 16:
				var candidate: Vector3 = game.bound(origin + radial.rotated(Vector3.UP,TAU*i/16.)*radius)
				var distance := at.distance_squared_to(candidate)
				if distance < shortest-.0001 and clear_of_circles(circles,candidate,candidate):
					shortest=distance
					best=candidate
	return best

func breath_escape(game, h: Dictionary, at: Vector3, goal: Vector3) -> Vector3:
	var side := Vector3(h.aim.z,0.,-h.aim.x)
	var lateral: float = (at-h.pos).dot(side)
	var along: float = (at-h.pos).dot(h.aim)
	var dest: float = (goal-h.pos).dot(side)
	var end: float = (goal-h.pos).dot(h.aim)
	var edge: float = h.r+.38
	if maxf(along,end) < game.BREATH_BACK or minf(along,end) > game.BREATH_REACH:return goal
	if absf(lateral)>=edge:
		return goal if dest*signf(lateral)>=edge else at
	if along<game.BREATH_BACK-.2 or along>game.BREATH_REACH+.2:return at
	var closest := at
	var cost := INF
	for target in [at+side*(edge-lateral), at+side*(-edge-lateral),
			at+h.aim*(game.BREATH_BACK-.3-along), at+h.aim*(game.BREATH_REACH+.3-along)]:
		var candidate: Vector3 = game.bound(target)
		var distance := at.distance_squared_to(candidate)
		if distance < cost and not game.inside_breath(candidate,h.pos,h.aim,h.r+.16):
			closest = candidate
			cost = distance
	return closest

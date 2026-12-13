extends RefCounted

const Standard = preload("res://code/rally_standard.gd")
const FORMATION := [Vector2(0,1.55), Vector2(0,-1.55), Vector2(-1.70,0), Vector2(1.70,0)]
const ARRIVAL := .72
const RAID_RADIUS := 4.25
const RAID_SPACING := 1.62

var mode := ""
var center := Vector3.ZERO
var standard
var slots := PackedVector3Array()
var dragon_slots := PackedVector3Array()
var raid_slots := PackedVector3Array()
var last_rank_origin := Vector3.INF
var last_rank_boss := Vector3.INF
var elapsed := 0.
var flank_sign := 0.
var last_hero := Vector3.ZERO
var last_dragon := Vector3.ZERO
var last_jaw := Vector3.ZERO

func reset(parent: Node3D, town: bool) -> void:
	clear()
	standard = null
	dragon_slots.clear()
	raid_slots.clear()
	last_rank_origin = Vector3.INF
	last_rank_boss = Vector3.INF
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
	var raid: bool = game.companions.size()>FORMATION.size()
	var anchor := inset_anchor(game,center,RAID_RADIUS if raid else 1.72)
	slots.clear()
	if raid:
		# The planted standard stays exactly under the cursor. Only its
		# entourage is translated away from the sloping edges of the court.
		var reserved := PackedVector3Array([game.player.position])
		for offset: Vector2 in FORMATION:
			var goal := _open_rank(game,anchor+offset.x*side+offset.y*forward,reserved)
			slots.append(goal)
			reserved.append(goal)
		_outer_ranks(game,slots,reserved,anchor,forward)
	else:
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
	var hero:=Vector3(clampf(body.x-6.,-10.,6.),0.,body.z*.39)
	var jaw: Vector3 = dragon.rime_fx.get_parent_node_3d().global_position
	jaw.y = 0.
	if dragon_slots.size()==game.companions.size() and hero.distance_squared_to(last_hero)<.01 and body.distance_squared_to(last_dragon)<.01 and jaw.distance_squared_to(last_jaw)<.0064:
		return
	last_hero = hero
	last_dragon = body
	last_jaw = jaw
	var forward := hero.direction_to(body)
	if forward.length_squared()<.01:forward=Vector3.FORWARD
	var flank := Vector3(forward.z,0.,-forward.x)
	# The front rank holds its flank even while the spectator turns the camera.
	var rear := inset_anchor(game,hero,2.55)
	var preferred := [body + flank*3.4 - forward*.85, rear - forward*2.40,
			rear - forward*.45 + flank*2.5, rear - forward*.45 - flank*2.5]
	dragon_slots.clear()
	var reserved := PackedVector3Array([hero,jaw])
	for i in preferred.size():
		var goal := clear_spot(game,body,preferred[i],3.05 if i==0 else 4.20,reserved)
		dragon_slots.append(goal)
		reserved.append(goal)
	if game.companions.size()>FORMATION.size():
		_outer_ranks(game,dragon_slots,reserved,inset_anchor(game,hero,RAID_RADIUS),forward,body,4.2)

# Reserve the central four places before assigning the other three groups.
# A clipped slot moves to the nearest free ring instead of stacking several
# Wizards on one point at a wall. Candidates are sampled in world meters.
func _open_rank(game, desired: Vector3, reserved: PackedVector3Array, body:=Vector3.ZERO, clearance:=0.) -> Vector3:
	var center_point: Vector3 = game.bound(desired)
	if available(center_point,body,clearance,reserved,RAID_SPACING):return center_point
	for tier in range(1,13):
		var radius := tier*(RAID_SPACING+.015)
		var count := tier*6
		var start := (tier%2)*PI/count
		for i in count:
			var angle := start+TAU*i/count
			var point: Vector3 = game.bound(center_point + Vector3(cos(angle),0.,sin(angle))*radius)
			if available(point,body,clearance,reserved,RAID_SPACING):return point
	return center_point

func _outer_ranks(game, goals: PackedVector3Array, reserved: PackedVector3Array, anchor: Vector3, forward: Vector3,
		body:=Vector3.ZERO, clearance:=0.) -> void:
	var count: int = game.companions.size()-goals.size()
	for i in count:
		# Split the larger force into concentric ranks with stable angles.
		var outer:=count==35 and i>=13
		var rank:=i-13 if outer else i
		var width:=22 if outer else 13 if count==35 else count
		var radius:=6.34 if outer else RAID_RADIUS
		var direction := forward.rotated(Vector3.UP,TAU*(rank+.5)/width)
		var goal := _open_rank(game,anchor+direction*radius,reserved,body,clearance)
		goals.append(goal)
		reserved.append(goal)

func _prepare_raid(game) -> void:
	var boss: Dictionary = game.boss_actor()
	var hero:=Vector3(game.voyage.center()-3.7,0.,0.)
	var body: Vector3 = hero if boss.is_empty() else boss.node.position
	if not boss.is_empty():hero=Vector3(clampf(body.x-5.3,-9.6,6.),0.,body.z*.46)
	if raid_slots.size()==game.companions.size() and hero.distance_squared_to(last_rank_origin)<.04 and body.distance_squared_to(last_rank_boss)<.04:
		return
	last_rank_origin=hero
	last_rank_boss=body
	raid_slots.clear()
	var anchor := inset_anchor(game,hero,RAID_RADIUS)
	var heading := hero.direction_to(body)
	if heading.is_zero_approx():heading=Vector3.RIGHT
	var side := Vector3(heading.z,0.,-heading.x)
	var reserved := PackedVector3Array([hero])
	for offset: Vector2 in FORMATION:
		var desired := anchor+side*offset.x*1.36+heading*offset.y*1.36
		if raid_slots.is_empty() and not boss.is_empty():desired=body-heading*1.8
		var next := _open_rank(game,desired,reserved,body,1.6 if raid_slots.is_empty() else 2.75)
		raid_slots.append(next)
		reserved.append(next)
	# Keep the rear ranks in world order. A turn by the boss should not
	# make fifteen casters exchange sides of the arena.
	_outer_ranks(game,raid_slots,reserved,anchor,Vector3.RIGHT,body,2.75)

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

func available(point: Vector3, body: Vector3, clearance: float, reserved: PackedVector3Array, spacing:=1.5) -> bool:
	if point.distance_squared_to(body) < clearance*clearance:return false
	for other in reserved:
		if point.distance_squared_to(other)<spacing*spacing:return false
	return true

func default_goal(game, ally: Dictionary, foe: Dictionary) -> Vector3:
	var here:Vector3=ally.node.position
	var enemy:Vector3=foe.node.position
	var home:=Vector3(game.voyage.center(),0.,0.)
	# Follow a distant target into spell range, then use an open casting
	# lane. No formation depends on the player's movement or camera.
	if here.distance_squared_to(enemy)>13.4*13.4:
		return game.bound(here.move_toward(enemy,3.8))
	if foe.vaelora and dragon_slots.size()==game.companions.size():
		return _skirt_body(game,ally,dragon_slots[ally.slot],last_dragon,2.68)
	if game.companions.size()>FORMATION.size():
		_prepare_raid(game)
		if last_rank_boss==last_rank_origin:return raid_slots[ally.slot]
		return _skirt_body(game,ally,raid_slots[ally.slot],last_rank_boss,1.52)
	if ally.slot==0:
		var side:=Vector3.LEFT if enemy.x>=home.x-4. else Vector3.RIGHT
		return game.bound(enemy+side*1.76)
	var lane:Vector3=[Vector3.ZERO,Vector3(-6.3,0.,-.48),Vector3(-3.55,0.,-3.78),Vector3(-3.25,0.,3.55)][ally.slot]
	var aim:=home+lane+(enemy-home)*.22
	if aim.distance_squared_to(enemy)>115.:
		aim=enemy.move_toward(aim,10.)
	return game.bound(aim)

# Only the extra ranks need a path around the target. Leave the vanguard's
# existing flank and the game's higher-priority emergency dodges untouched.
func _skirt_body(game, ally: Dictionary, goal: Vector3, body: Vector3, radius: float) -> Vector3:
	if ally.slot<FORMATION.size():return goal
	var here:Vector3=ally.node.position
	if here.distance_squared_to(goal)<.01:return goal
	var nearest:=Geometry3D.get_closest_point_to_segment(body,here,goal)
	if nearest.distance_squared_to(body)>=radius*radius:return goal
	var radial:=body.direction_to(here)
	if radial.is_zero_approx():return goal
	if nearest.is_equal_approx(here) and (goal-here).dot(radial)>=0.:return goal
	# Follow the shorter arc unless a wall closes it. A waypoint just
	# outside the radius keeps the chord of each step out of the body.
	var turn:=radial.signed_angle_to(body.direction_to(goal),Vector3.UP)
	var sign_turn:=signf(turn)
	# Test fixed world bearings so the chosen route does not oscillate
	# when the shortest arc just grazes one of the sloping walls.
	if absf(body.x)>11. or body.z<-.9 or body.z>3.6:
		var direct:=INF
		var alternate:=INF
		for i in 32:
			var bearing:=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/32.)
			var probe:=body+bearing*(radius+.065)
			var bounded:Vector3=game.bound(probe)
			if bounded.distance_squared_to(probe)<.0001:continue
			var arc:=radial.signed_angle_to(bearing,Vector3.UP)*sign_turn
			if arc>=0. and arc<=absf(turn):direct=minf(direct,bounded.distance_squared_to(body))
			else:alternate=minf(alternate,bounded.distance_squared_to(body))
		if direct<alternate:sign_turn=-sign_turn
	return game.bound(body+radial.rotated(Vector3.UP,sign_turn*.64)*(radius+.53))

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

extends RefCounted

# Keep the original boss score and map at the end of a continuous route.
const PACKS := [
	"CCJ", "JSS", "DCW", "JJS", "SCW", "DWC", "CCJ", "JWJ", "SJC", "DWJ",
	"CSJC", "JWSJ", "WDDJ", "CSJJ", "SWJC", "JWDW", "CCSJ", "WSJD",
	"SJC", "WJC", "DWC"
]
const HINTS := {
	6: "Read the raised claw. Step away from Breaking Shell before it snaps shut.",
	10: "Keep the narrow channel in sight when the Flood Saint calls Winter Tide.",
	11: "Watch the shell as the last light fades. Move when its claw rises.",
	12: "Step across the breath of Maelor and out of its path.",
	13: "The choir marks a group of five. Get clear of the entire gold edge.",
	14: "Behind the Heir, the moon has gone dark. Leave a path to dodge White Breath.",
	16: "The ice breaks in a star pattern. Look for an opening between the circles.",
	17: "Dodge Vaelora’s breath, then strike her exposed Rimeheart."
}

static func build(original: Array) -> Array:
	var entries: Array = []
	for id in original.size():
		var entry: Dictionary = original[id].duplicate()
		var boss: Dictionary = entry.rooms.back().duplicate()
		boss.roster = boss.roster.left(1) + PACKS[id]
		entry.rooms = preload("res://code/voyage.gd").chart(id,boss)
		entry.lore = HINTS.get(id, entry.lore)
		entries.append(entry)
	return entries

static func spawn(site: int, index: int, count: int) -> Vector3:
	# Leave a clear sightline to the boss and split the pack on either
	# side. Everyone starts in the same court, within the opening cast.
	if index == 0: return Vector3(2.46, 0., -.38)
	# Swing the front guards along the opening cast radius. Leave a lane
	# beside the tall wings in both the overhead and shoulder views.
	var reverse := -1. if site % 2 or site==2 else 1.
	if index == 1 and site in [2,3,5,9,11,15]: return Vector3(-2.2, 0., -3.05)
	if index == 2 and site == 0: return Vector3(-2.2, 0., -4.07)
	if index == 2 and reverse > 0.: return Vector3(-1.6, 0., -3.70)
	if index == 1: return Vector3(-1.12, 0., .2 + 2.35 * reverse)
	if index == 2: return Vector3(-.35, 0., .15 - 2.75 * reverse)
	# Clear the near flank at close shoulder zoom.
	if index == 3 and site in [5, 9, 13, 14, 17]: return Vector3(3.95, 0., 3.85)
	if index == 3: return Vector3(3.95, 0., 2.95)
	if index == 4 and site == 12: return Vector3(6.43, 0., -4.78)
	if index == 4 and site == 14: return Vector3(6.72, 0., -4.74)
	if index == 4 and site in [15,16,17]: return Vector3(7., 0., -4.50)
	return Vector3(6.48 if count == 5 else 5.94, 0., -3.97)

static func arrival_offset(pos:Vector3, zoom:float, viewport:Vector2, lock:Vector3=Vector3.ZERO) -> Vector3:
	# Frame both sides on arrival, easing back to normal tracking when the
	# wizard walks away. A selected enemy can pull the view farther forward.
	var opening:=1.-smoothstep(0.,8.,pos.distance_to(Vector3(-5.4,0.,1.85)))
	var width:=clampf(viewport.aspect()*9./16.,.75,1.)
	# Tight or narrow views also need room on the left for the wizard and
	# party portraits. Ease out along the existing sightline at close zoom.
	var clearance:=maxf(0.,16.2-zoom*width)*.74
	var span:=clampf(4.5-(zoom*width+clearance-12.8)*.49,0.,4.5)
	lock.x=lerpf(lock.x,maxf(lock.x,span),opening)
	return lock+Vector3(.11,.655,.748).normalized()*(1.045*clearance*opening/width)

static func pack_goal(game, foe:Dictionary, target:Vector3, dt:float) -> Vector3:
	# Front guards close with the party. The rear pair skirt the boss on
	# opposite sides instead of both passing straight through its body.
	var here:Vector3=foe.node.position
	var flank:=signf(foe.home.z)
	var boss:Dictionary=game.enemies[0]
	var aim:=target
	if here.distance_squared_to(target)<2.9*2.9:
		aim=here
	else:
		# Approach on the target's near flank. Leave the boss's side as
		# soon as the route clears, including on an eastbound pursuit.
		var across:=here.direction_to(target).cross(Vector3.UP)
		var winged:bool=foe.kind in ["D","W"]
		aim=game.bound(target-across*flank*(2.18 if winged else 1.26))
		if boss.boss and boss.hp>0.:
			var middle:Vector3=boss.node.position
			var clearance:=3.56 if boss.vaelora else 2.71
			var near:=Geometry3D.get_closest_point_to_segment(middle,here,aim)
			if near.distance_squared_to(middle)<clearance*clearance and near.distance_squared_to(here)>.001:
				var radial:=middle.direction_to(here)
				var tangent:=radial.cross(Vector3.UP)
				if tangent.dot(aim-here)<0.:tangent=-tangent
				var detour:=middle+(radial*.77+tangent*.65)*(clearance+.72)
				aim=game.bound(detour)
	# Project the next step out of neighboring silhouettes. The ordinary
	# movement speed still caps displacement and casting enemies stay put.
	var step:=here.move_toward(aim,2.04*dt)
	for other in game.enemies:
		if is_same(foe,other) or other.hp<=0.:continue
		var buffer:=2.46 if other.boss else 1.94
		var delta:Vector3=step-other.node.position
		if delta.length_squared()>=buffer*buffer:continue
		var normal:=delta.normalized() if delta.length_squared()>.0001 else Vector3.BACK*flank
		step=other.node.position+normal*buffer
	return game.bound(step)

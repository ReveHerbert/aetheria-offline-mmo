extends RefCounted

# The Strait. A half-turn exchanges teams, flanks, cover and reinforcement
# routes. Each outer picket has an open way to the heart behind the rocks.
const BREADTH:=1.55
const DEPTH:=2.28
const ROCK:=1.06
const POSTS:=[Vector3(0,0,-9.1),Vector3.ZERO,Vector3(0,0,9.1)]
const PILLARS:=[Vector3(-6.5,0,-4.55),Vector3(6.5,0,4.55),
	Vector3(-6.5,0,4.55),Vector3(6.5,0,-4.55),
	Vector3(-10.,0,-1.7),Vector3(10.,0,1.7)]
const BERTHS:=[Vector2(12.68,0.),Vector2(11.9,-6.8),Vector2(13.13,-4.46),
	Vector2(11.9,6.8),Vector2(12.91,2.4),Vector2(11.05,-8.89),
	Vector2(11.05,8.89),Vector2(13.13,4.46),Vector2(14.86,1.35),Vector2(14.86,-1.35)]
const LANES:=[1,0,0,2,1,0,2,2,1,1]
const OFFSETS:=[Vector2(1.05,0.),Vector2(.6,1.61),Vector2(2.36,.1),
	Vector2(.6,-1.61),Vector2(1.89,1.75),Vector2(.74,-1.36),Vector2(.74,1.36),
	Vector2(2.36,-.1),Vector2(.26,.65),Vector2(1.73,-1.47)]

static func spawn(team:int,slot:int)->Vector3:
	var port:Vector2=BERTHS[slot]
	return Vector3(-port.x,0.,port.y)*(1. if team==0 else -1.)

static func _orders(a,i:int,home:int)->int:
	# Two wing captains and the centre relief patrol may switch routes.
	# Everyone else holds a line. Count only combatants actually in reach.
	var u:Dictionary=a.units[i]
	var side:int=u.team
	var slot:=i%10
	if slot not in [5,6,8,9] or a.time_left>83.:return home
	if a.game.clock<u.get("orders_until",0.):return u.get("post",home)
	var pick:=home
	var priority:=-INF
	for j in 3:
		if slot in [5,6] and j!=1 and j!=home:continue
		var strength:=0
		for other in a.units:
			if other.hp<=0. or is_same(other,u):continue
			if other.node.position.distance_squared_to(POSTS[j])<22.1:
				strength+=1 if other.team==side else -1
		var need:float=2.7 if a.crown.owners[j]!=side else .0
		need+=2.2 if a.crown.contested[j] else 0.
		need+=clampf(-float(strength),-3.,2.)
		if strength< -4:need-=2.2
		if j==home:need+=.56
		need-=.164*u.node.position.distance_to(POSTS[j])
		if need>priority:
			priority=need
			pick=j
	u.post=pick
	u.orders_until=a.game.clock+3.33+.36*(slot%5)
	return pick

static func steer(a,i:int,usual:Vector3)->Vector3:
	var u:Dictionary=a.units[i]
	var slot:=i%10
	var mirrored:bool=u.team==1
	var sign_x:float=-1. if mirrored else 1.
	var home:int=2-LANES[slot] if mirrored else LANES[slot]
	var post:=_orders(a,i,home)
	var v:Vector2=OFFSETS[slot]
	# Hold separated arcs within the circle, with medics just behind the line.
	var pulse:=sin(a.time_left*.69+slot*2.83)
	var goal:Vector3=POSTS[post]+Vector3(-v.x+.18*pulse,0.,v.y+.34*pulse)*sign_x
	var pos:Vector3=u.node.position
	var distance:=pos.distance_to(goal)
	if distance>1.8:return a._path(pos,goal)
	var steering:=pos.direction_to(goal)*minf(.86,distance*1.6)+usual*.32
	return steering.limit_length(1.)

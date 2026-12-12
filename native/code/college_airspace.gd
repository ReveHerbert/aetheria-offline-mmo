extends RefCounted

# World coordinates. All steering is horizontal, including the first frame
# after takeoff. The lake and forest share a local origin east of the court.
const College := preload("res://code/stillwater_college.gd")
const LAKE := College.COURT+College.Plan.WOOD
const WATER := Vector2(8.5,7.25)
const ISLAND := Vector2(15.5,17.)
const SKY := Vector2(16.8,19.)
const GATE := LAKE-Vector3.RIGHT*14.
const EDGE := College.COURT.x+College.RADIUS
const WOOD_START := EDGE-1.25
const INNER := 1.085
const OUTER := 1.21
const PATH := 1.15
const HALF_WIDTH := 2.3
const SKIM := 1.25
const CANOPY := 9.5

static func _local(point:Vector3) -> Vector2:
	return Vector2(point.x-LAKE.x,point.z-LAKE.z)

static func _world(q:Vector2) -> Vector3:
	return LAKE+Vector3(q.x,0.,q.y)

static func _ring(q:Vector2,inner:float,outer:float) -> Vector2:
	var radius:=(q/WATER).length()
	if radius<.00001:return Vector2(-inner*WATER.x,0.)
	return q*(clampf(radius,inner,outer)/radius)

# The ring follows the shore between the lake lip and tree roots. Four
# straight paths open into the ring. The western one overlaps the terrace.
static func _paths(q:Vector2,margin:float) -> Vector2:
	var best:=_ring(q,INNER+margin*.08,OUTER-margin*.08)
	var width:=HALF_WIDTH-margin
	var east:=Vector2(clampf(absf(q.x),WATER.x*PATH,14.25-margin),clampf(q.y,-width,width))
	var south:=Vector2(clampf(q.x,-width,width),clampf(absf(q.y),WATER.y*PATH,15.55-margin))
	if q.x<0.:east.x=-east.x
	if q.y<0.:south.y=-south.y
	if east.distance_squared_to(q)<best.distance_squared_to(q):best=east
	if south.distance_squared_to(q)<best.distance_squared_to(q):best=south
	return best

static func project(p:Vector3,flying:bool) -> Vector3:
	p.y=0.
	var court:=College.shore(p)
	if p.x<LAKE.x-SKY.x or court.is_equal_approx(p):return court
	var q:=_local(p)
	# The flight ellipse overlaps the open court on its western edge.
	var hit:=_world((q/SKY).limit_length(1.)*SKY if flying else _paths(q,0.))
	return hit if hit.distance_squared_to(p)<court.distance_squared_to(p) else court

static func floor_height(p:Vector3) -> float:
	var q:=_local(p)
	if p.x<LAKE.x-SKY.x or Vector2(p.x-College.COURT.x,q.y).length_squared()<=College.RADIUS*College.RADIUS+.0001:return 0.
	var r:=(q/WATER).length()
	if r<INNER-.00001:return SKIM
	if r<=OUTER+.00001 or _paths(q,0.).distance_squared_to(q)<.000001:return 0.
	# Keep both open flyways clear all the way out to sea.
	if absf(q.x)<2.4 or absf(q.y)<3.45 or (q/ISLAND).length()>1.06:return SKIM
	return CANOPY

static func refuge(p:Vector3) -> Vector3:
	p.y=0.
	if floor_height(p)==0.:return p
	var hold:=_world(_paths(_local(p),.55))
	var court:=College.COURT+(p-College.COURT).limit_length(College.RADIUS-.8)
	return court if court.distance_squared_to(p)<hold.distance_squared_to(p) else hold

# Aim a short chord ahead on the path rather than walking straight into
# the lake. Each end of a journey can be on a different arm of the cross.
static func steer(at:Vector3,goal:Vector3,flying:bool) -> Vector3:
	at.y=0.
	goal.y=0.
	if flying:
		# The flight envelope is a union of two convex regions. As soon
		# as the rider enters the shared lens, fly directly to the target.
		# Ground trail widths here would pull diagonal flights back west.
		var sky_here:=(_local(at)/SKY).length_squared()<=1.00001
		var sky_there:=(_local(goal)/SKY).length_squared()<=1.00001
		if sky_here and sky_there:return goal
		var disc:=College.RADIUS*College.RADIUS+.001
		if goal.distance_squared_to(College.COURT)<=disc or goal.x<College.EAST:
			if at.distance_squared_to(College.COURT)<=disc or at.x<College.EAST:
				return College.steer(at,goal)
			return GATE
		return College.steer(at,GATE)
	var from_court:=at.x<GATE.x-.1 or (at.x<=EDGE and absf(at.z-GATE.z)>HALF_WIDTH)
	var to_court:=goal.x<GATE.x or (goal.x<=EDGE and absf(goal.z-GATE.z)>HALF_WIDTH)
	if to_court and (from_court or at.x<EDGE-.72):return College.steer(at,goal)
	if from_court:return College.steer(at,GATE)
	var target:=GATE if to_court else goal
	var start:=_local(at)/WATER
	var finish:=_local(target)/WATER
	# Enter an arm through its centre before aiming for a point right at
	# the edge. A diagonal shortcut there would catch the outer kerb.
	if absf(at.x-LAKE.x)<=HALF_WIDTH and absf(target.x-LAKE.x)<=HALF_WIDTH and start.y*finish.y>0.:return target
	if absf(at.z-LAKE.z)<=HALF_WIDTH and absf(target.z-LAKE.z)<=HALF_WIDTH and start.x*finish.x>0.:return target
	if start.length()>OUTER+.00001:
		var arm:=snappedf(start.angle(),PI*.5)
		return _world(Vector2.from_angle(arm)*WATER*PATH)
	if finish.length()>OUTER+.00001:
		finish=Vector2.from_angle(snappedf(finish.angle(),PI*.5))*PATH
		target=_world(finish*WATER)
	var gap:=wrapf(finish.angle()-start.angle(),-PI,PI)
	if absf(gap)<.29:return target
	return _world(Vector2.from_angle(start.angle()+clampf(gap,-.34,.34))*WATER*PATH)

# Look along the next seconds of travel. Slow the approach when a sharp
# turn leaves too little room to climb. No steering means no height assist.
# x is the requested clearance, y is the usable fraction of this step.
static func approach(at:Vector3,step:Vector3,altitude:float,speed:float,distance:float) -> Vector2:
	var result:=Vector2(0.,1.)
	if altitude>=CANOPY or step.is_zero_approx():return result
	var heading:=step.normalized()
	var look:=minf(distance,maxf(.5,speed*1.35))
	var samples:=ceili(look/.45)
	for i in samples:
		var d:=look*(i+1)/samples
		var h:=floor_height(at+heading*d)
		if h<=altitude:continue
		var need:=(h-altitude)/5.2+.12
		if d>speed*need+.45:continue
		result.x=maxf(result.x,h)
		result.y=minf(result.y,clampf(d/maxf(.1,need*speed),.16,1.))
	return result

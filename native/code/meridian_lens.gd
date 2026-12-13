extends RefCounted
## Diagonal field camera. Measurements are in world units. The initial frame
## is based on the opening formation, so summoning or killing a guard never
## pulls the camera away from a player trying to dodge.
const FIELD:=Vector3(-.292,.770,.570)
const FOV:=33.
const START:=Vector3(-5.4,0.,1.85)

var _opening_id:=0
var _width:=0.
var _safe_min:=Vector2.ZERO
var _safe_max:=Vector2.ZERO
var _low:=Vector2.ZERO
var _high:=Vector2.ZERO

# Walk on the floor, along the screen axes. Do not lose analog stick speed.
static func steering(heading:Vector3,camera:Camera3D)->Vector3:
	var across:=camera.global_basis.x
	return across*heading.x+across.cross(Vector3.UP)*heading.z

func _measure(game,aspect:float,across:Vector3,up:Vector3,back:Vector3)->void:
	var origin:Vector3=START+Vector3.RIGHT*game.voyage.center()
	var tan_y:=tan(deg_to_rad(FOV*.5))
	var margin:float=.475 if game.companions.size()>=19 else .52
	_low=Vector2(tan_y*aspect*margin,tan_y*.425)
	_high=Vector2(tan_y*aspect*.84,tan_y*.704)
	_safe_min=-Vector2.INF
	_safe_max=Vector2.INF
	var points:=PackedVector3Array([Vector3.ZERO,Vector3.UP*1.76])
	# Only measure the original formation, even if the player switches
	# from the shoulder camera after the reinforcements have landed.
	var count:=mini(game.enemies.size(),game.room().roster.length())
	for i in count:
		var foe:Dictionary=game.enemies[i]
		var at:Vector3=foe.home-origin
		points.append(at+Vector3.UP*.25)
		points.append(at+Vector3.UP*foe.plate_height*(.94 if foe.boss else .76))
	for p in points:
		var center:=Vector2(p.dot(across),p.dot(up))
		var z:=p.dot(back)
		_safe_min=_safe_min.max(center+z*_high)
		_safe_max=_safe_max.min(center-z*_low)
	_opening_id=game.enemies[0].node.get_instance_id()
	_width=aspect

func framing(game,local:Vector3,base:Vector3,radius:float,aspect:float)->Vector3:
	if game.endless.active or game.enemies.is_empty() or game.voyage.crossing:return base
	var opening:=1.-smoothstep(.15,7.7,local.distance_to(START))
	if opening<=.001:return base
	var back:=FIELD.normalized()
	var across:=Vector3.UP.cross(back).normalized()
	var up:=back.cross(across)
	if _opening_id!=game.enemies[0].node.get_instance_id() or _width!=aspect:
		_measure(game,aspect,across,up,back)
	# Solve the frustum inequalities for a minimum distance. Near zoom
	# deliberately trades some of the margin for a closer view.
	var fit:=(_safe_min-_safe_max)/(_high+_low)
	var dist:=maxf(radius,maxf(fit.x,fit.y)-maxf(0.,20.-radius)*.34)
	var lower:=_safe_min-dist*_high
	var upper:=_safe_max+dist*_low
	var center:=.5*(lower+upper)
	var wish:=base+Vector3(2.5,1.1,-.77)
	var offset:=Vector2(wish.dot(across),wish.dot(up)).clamp(lower.min(center),upper.max(center))
	offset=offset.lerp(center,.26)
	# If close zoom crops a side of the formation, keep the player
	# readable beside the portraits. Enemies retain their upper bodies.
	offset.x=minf(offset.x,upper.x)
	return base.lerp(offset.x*across+offset.y*up+back*(dist-radius),opening)

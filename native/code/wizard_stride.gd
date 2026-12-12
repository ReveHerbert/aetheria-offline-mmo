extends RefCounted

# Keep the pivot authoritative for targeting and movement. A turn is
# absorbed by the body for a fraction of a stride before it catches up.
const Gait=preload("res://code/wizard_gait.gd")
var gait=Gait.new()
var speed:=0.
var weight:=0.
var lean:=Vector2.ZERO
var visual_yaw:=0.
var previous:=Vector3.INF
var rate:=1.
var walking:=false
var filter:=Vector3.ZERO
var bound:=false

static func track(figure:Node3D,step:Vector3,dt:float,allow:bool=true)->void:
	if dt<=0. or not is_instance_valid(figure) or figure.has_node("RiderPose"):return
	var stride=figure.get_meta(&"footwork",null) if figure.has_meta(&"footwork") else null
	if stride==null:
		stride=new()
		stride.bound=stride.gait.bind(figure)
		figure.set_meta(&"footwork",stride)
	if stride.bound:stride.update(figure,step,dt,allow)

func update(figure:Node3D,step:Vector3,dt:float,allow:bool)->void:
	var anim:=figure.get_node("Animator") as AnimationPlayer
	var pivot:=figure.get_parent_node_3d()
	var heading:=pivot.rotation.y
	var at:=pivot.position
	var snap:=not previous.is_finite() or previous.distance_squared_to(at)>1.
	previous=at
	if snap or not allow or step.length_squared()>dt*dt*55.:
		visual_yaw=heading
		filter=Vector3.ZERO
		lean=Vector2.ZERO
		weight=0.
		walking=false
		speed=0.
		rate=1.
		figure.rotation=Vector3.ZERO
		anim.speed_scale=1.
		gait.pose(Vector3.ZERO,0.,0.)
		if not allow:return
		if step.length_squared()>dt*dt*55.:step=Vector3.ZERO
	var v:=step.slide(Vector3.UP)/dt
	filter=filter.lerp(v,1.-exp(-22.*dt))
	var gap:=wrapf(heading-visual_yaw,-PI,PI)
	visual_yaw=wrapf(visual_yaw+clampf(gap*(1.-exp(-22.*dt)),-14.*dt,14.*dt),-PI,PI)
	var local:=filter.rotated(Vector3.UP,-visual_yaw)
	var side:=absf(local.normalized().x)
	var old:=speed
	speed=filter.length()
	walking=speed>(.17 if walking else .39)
	weight=move_toward(weight,clampf(speed/.65,0.,1.) if walking else 0.,dt*9.5)
	var desired:=Vector2(.016*local.z+.009*clampf((speed-old)/dt,-3.,3.),
		-.019*local.x-.043*clampf(gap,-1.,1.)*weight)
	lean=lean.lerp(desired,1.-exp(-13.*dt))
	figure.rotation=Vector3(lean.x,wrapf(visual_yaw-heading,-PI,PI),lean.y)
	var clip:="walk" if walking else "idle"
	if anim.current_animation!=clip or not anim.is_playing():anim.play(clip,.135)
	var length:=maxf(.001,anim.current_animation_length)
	var target:float=clampf(Gait.cadence(speed,side)*length,.52,1.96) if walking else 1.
	rate=lerpf(rate,target,1.-exp(-13.*dt))
	anim.speed_scale=rate
	gait.pose(local,anim.current_animation_position/length,weight)

static func rest(figure:Node3D)->void:
	if not figure.has_meta(&"footwork"):return
	var stride=figure.get_meta(&"footwork")
	stride.previous=Vector3.INF
	stride.gait.pose(Vector3.ZERO,0.,0.)
	figure.rotation=Vector3.ZERO
	figure.get_node("Animator").speed_scale=1.


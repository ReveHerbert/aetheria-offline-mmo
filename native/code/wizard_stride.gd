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
# Two velocity responses in world space distinguish braking from a
# sideways cut even when the speed has not changed. Neither moves the actor.
var carry:=Vector3.ZERO
var drive:=Vector2.ZERO
var lead:=0.
var bound:=false

static func track(figure:Node3D,step:Vector3,dt:float,allow:bool=true,stairs:Node3D=null)->void:
	if dt<=0. or not is_instance_valid(figure) or figure.has_node("RiderPose"):return
	var stride=bind_figure(figure)
	if stride.bound:
		stride.gait.stairs=stairs
		stride.update(figure,step,dt,allow)

# A jump or step may arrive during a cast before the first walking
# update. Binding alone never switches clips or rotates the figure.
static func bind_figure(figure:Node3D):
	var stride=figure.get_meta(&"footwork",null) if figure.has_meta(&"footwork") else null
	if stride==null:
		stride=new()
		stride.bound=stride.gait.bind(figure)
		figure.set_meta(&"footwork",stride)
	return stride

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
		carry=Vector3.ZERO
		drive=Vector2.ZERO
		lead=0.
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
	carry=carry.lerp(v,1.-exp(-6.8*dt))
	var change:=(filter-carry).rotated(Vector3.UP,-visual_yaw)
	var effort:=(Vector2(change.x,change.z)/1.9).limit_length()
	drive=drive.lerp(effort,1.-exp(-23.*dt))
	# Look into the bend. The feet keep their own turn rate and the
	# head settles as the pelvis catches up, including across +/- pi.
	var ahead:=wrapf(heading-visual_yaw,-PI,PI)
	lead=lerpf(lead,clampf(ahead*.55,-.58,.58),1.-exp(-30.*dt))
	speed=filter.length()
	walking=speed>(.17 if walking else .39)
	weight=move_toward(weight,clampf(speed/.65,0.,1.) if walking else 0.,dt*9.5)
	var desired:=Vector2(.016*local.z+.115*drive.y,
		-.019*local.x-.10*drive.x-.036*lead)*weight
	lean=lean.lerp(desired,1.-exp(-13.*dt))
	figure.rotation=Vector3(lean.x,wrapf(visual_yaw-heading,-PI,PI),lean.y)
	var clip:="walk" if walking else "idle"
	if anim.current_animation!=clip or not anim.is_playing():anim.play(clip,.135)
	var length:=maxf(.001,anim.current_animation_length)
	var target:float=clampf(Gait.cadence(speed,side)*length,.52,1.96) if walking else 1.
	rate=lerpf(rate,target,1.-exp(-13.*dt))
	anim.speed_scale=rate
	# Use some of the previous travel for the shoulders. An abrupt
	# reversal can bring the feet through zero in just one frame.
	var momentum:=local-change*.5
	var motion:=(Vector2(momentum.x,momentum.z)/4.55).limit_length()
	gait.pose(local,anim.current_animation_position/length,weight,drive,lead,motion)

static func rest(figure:Node3D)->void:
	if not figure.has_meta(&"footwork"):return
	var stride=figure.get_meta(&"footwork")
	stride.previous=Vector3.INF
	stride.gait.stairs=null
	stride.carry=Vector3.ZERO
	stride.drive=Vector2.ZERO
	stride.lead=0.
	stride.gait.pose(Vector3.ZERO,0.,0.)
	figure.rotation=Vector3.ZERO
	figure.get_node("Animator").speed_scale=1.


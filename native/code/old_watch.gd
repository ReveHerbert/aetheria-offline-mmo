extends Node

# The eyelids and neck of each drake have their own clock. This node lives
# with the fitted animal. Only the four drivers below are sent to its skin,
# so two identical mounts can be beside one another without sharing a pose.
var body:MeshInstance3D
var wings:Array[MeshInstance3D]=[]
var elapsed:=0.
var breath_time:=.0
var inhale:=.0
var turn_head:=.0
var droop:=.0
var motion:=Vector2.ZERO
var looking:=Vector2.ZERO
var glance:=Vector2.ZERO
var blink_start:=1.773
var next_glance:=.55
var last_heading:=0.
var openness:=0.
var attention:=0.
var stride:=.0
var weather:=RandomNumberGenerator.new()
var sample:=Vector4.ZERO
var attitude:=Vector4.ZERO
var wind:=Vector2.ZERO
var stopped:=false
var active:=false

func bind(chest:Node3D) -> void:
	name="OldWatch"
	body=chest.get_node("Joint16")
	wings.assign([chest.get_node("Joint7/Joint8"),chest.get_node("Joint14/Joint15")])
	body.set_instance_shader_parameter("limb",1.)
	for wing in wings:wing.set_instance_shader_parameter("limb",-1.)
	weather.seed=5309
	chest.add_child(self)

func shift(speed:float,heading:float) -> void:
	wind=Vector2(clampf(speed,0.,1.),clampf(heading,-1.,1.))

func _ready() -> void:
	# The first visitor in a city was awake before the rider arrived.
	# Stagger its breath, using only the mount's own local sequence.
	var mount:=get_parent().get_parent().get_parent() as Node3D
	last_heading=mount.global_rotation.y
	if mount.global_position.distance_squared_to(Vector3(-5.6,0.,.15))<.64:
		elapsed=3.12
		breath_time=.46
		blink_start=5.28
		weather.seed=6731
	active=true
	drive(0.)

func _process(dt:float) -> void:
	if not active or stopped or not is_instance_valid(body) or not body.is_visible_in_tree():return
	drive(minf(.1,dt))

# Fast closure, brief pause, then the lifted, much heavier upper eyelid.
# At speed the eye narrows against the wind without staying closed.
func _blink(seconds:float) -> float:
	var close:=smoothstep(0.,.112,seconds)
	var open:=smoothstep(.184,.498,seconds)
	return close-open

func drive(dt:float) -> void:
	elapsed+=dt
	var heading:=body.global_rotation.y
	var turn:=clampf(wrapf(heading-last_heading,-PI,PI)/maxf(.001,dt)*.222,-1.,1.)
	last_heading=heading
	motion=motion.lerp(wind,1.-exp(-dt*5.7))
	if elapsed>=next_glance:
		# The eyes find a subject before the neck takes up the movement.
		if elapsed<1.:
			glance=Vector2(-.49,-.13)
		else:
			glance=Vector2(weather.randf_range(-.56,.54),weather.randf_range(-.31,.24))
		next_glance=elapsed+weather.randf_range(1.6,4.7)
	var closure:=_blink(elapsed-blink_start)
	if elapsed>blink_start+.628:
		blink_start=elapsed+weather.randf_range(5.2,10.6)
	var attention_target:=motion.x
	attention=lerpf(attention,attention_target,1.-exp(-dt*(7. if attention_target>attention else 1.93)))
	var lead:=clampf(turn*.53+.79*motion.y,-1.,1.)
	var watch:=glance.lerp(Vector2(lead,.06),attention)
	looking=looking.lerp(watch,1.-exp(-dt*18.))
	openness=lerpf(.035+.115*attention+.022*sin(elapsed*.796),1.,closure)
	sample=Vector4(openness,looking.x,looking.y,.37-.16*attention+.05*cos(elapsed*.4))
	# Breathe with a long falling exhalation. A step does not reset the
	# lungs. Settle the snout slightly during a slow blink.
	breath_time=fposmod(breath_time+dt*(.171+.127*attention),1.)
	inhale=smoothstep(.00,.38,breath_time)*(1.-smoothstep(.414,1.,breath_time))
	turn_head=lerpf(turn_head,watch.x,1.-exp(-dt*(1.72+attention*4.)))
	# The poll carries the weight of the swept horn. The eyes rise
	# before the neck when a resting animal sees its next heading.
	var weight:=.246-.116*attention+.042*(.37-inhale)
	droop=lerpf(droop,watch.y-.17*closure-weight,1.-exp(-dt*3.1))
	attitude=Vector4(inhale-.37,turn_head,droop,breath_time)
	body.set_instance_shader_parameter("vigil",sample)
	body.set_instance_shader_parameter("temper",attitude)
	for wing in wings:
		wing.set_instance_shader_parameter("temper",attitude)
		wing.set_instance_shader_parameter("surge",motion)

# Rest-space landmarks for a lens following the moving skull. This is the
# rigid zone of spectral_motion.neck_pose, beyond the last throat hinge.
func landmark(point:Vector3)->Vector3:
	var gaze:=.218*attitude.y+.084*wind.y
	var incline:=.179*attitude.z-.126*wind.x+.042*attitude.x
	var pivot:=Vector3(0.,1.62,1.317)
	var arm:=(point-pivot).rotated(Vector3.RIGHT,-incline).rotated(Vector3.UP,gaze)
	arm.y+=.043*attitude.x-.055*wind.x
	arm.x+=.09*attitude.y+.052*wind.y
	return body.to_global(arm+pivot)

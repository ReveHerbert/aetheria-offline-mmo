extends RefCounted

# Per-figure finishing pass on the imported wizard rig. The navigation pivot,
# Animator, shared clips, meshes and focus socket are never changed. Distances
# on this rig are in unscaled model units. Its facing direction is local +Z.
const BODY := ^"Joint0/Joint1/Joint2"
const WAIST := Vector3(0.,1.062,0.)
const SOLE := Vector3(0.,-.550,0.)
enum { CHEST, SKIRT, SHIN_L, SHIN_R, HEAD, CAPE, FREE_ARM, STAFF_ARM, ELBOW, COUNT }

var _figure:Node3D
var _anim:AnimationPlayer
var _joints:Array[Node3D]=[]
var _source:Array[Transform3D]=[]
var _written:Array[Transform3D]=[]
var _scale:=1.1
var _ratio:=1.
var _phase:=0.
var _velocity:=Vector3.ZERO
var _drive:=Vector2.ZERO
var _motion:=Vector2.ZERO
var _lead:=0.
var _weight:=0.
var _active:=false
var _flight:=-1.

func air(fraction:float)->void:
	_flight=fraction
	_finish()

func _bound_pose()->void:
	# Stagger the boots as the rear leg folds. Leave a casting hand free.
	var old:=_weight
	var curve:=sin(PI*_flight)
	var arc:=sqrt(maxf(.0,curve))
	var reach:=1.-2.*_flight
	_weight=1.
	_active=true
	for i in COUNT:
		var pose:=_joints[i].transform
		match i:
			SHIN_L,SHIN_R:
				var lead:=i==SHIN_L
				pose.origin+=Vector3(.0,(.125 if lead else .07)*curve,(.15 if lead else -.09)*arc)
				pose.basis=Basis.from_euler(Vector3((.47 if lead else .22)*arc+.18*curve*reach,.0,(-.08 if lead else .08)*curve))
			CAPE:pose.basis=Basis.from_euler(Vector3(.22*arc-.18*curve*reach,.0,-.08*arc))*pose.basis
			SKIRT:pose.basis=Basis.from_euler(Vector3(.058*arc,.0,.028*arc))*pose.basis
			FREE_ARM,STAFF_ARM:
				if _anim.current_animation!=&"cast":
					pose.basis=Basis.from_euler(Vector3(-.25*arc*reach,.0,(-.49 if i==FREE_ARM else .22)*arc))*pose.basis
		_write(i,pose)
	_weight=old

# Cycles/s (two footfalls per cycle). Multiply this by the clip length
# for AnimationPlayer.speed_scale. Sideways steps are shorter and quicker.
static func cadence(speed:float,side:float=0.)->float:
	var x:=clampf(speed,0.,5.6)
	return .57+.285*x-.018*x*x+.23*smoothstep(1.7,4.6,x)+clampf(absf(side),0.,1.)*(.105+.14*smoothstep(1.,4.6,x))

func bind(figure:Node3D)->bool:
	release()
	if not is_instance_valid(figure):return false
	var body:=figure.get_node_or_null(BODY) as Node3D
	var animator:=figure.get_node_or_null("Animator") as AnimationPlayer
	if not body or not animator:return false
	_joints.resize(COUNT)
	_joints[CHEST]=body
	_joints[SKIRT]=body.get_node_or_null("Joint3")
	_joints[SHIN_L]=body.get_node_or_null("Joint3/Joint4/Joint5")
	_joints[SHIN_R]=body.get_node_or_null("Joint3/Joint4/Joint7")
	_joints[HEAD]=body.get_node_or_null("Joint10")
	# The generated numbers above Joint10 depend on the headgear.
	for child in body.get_children():
		if not child is Node3D or child is MeshInstance3D:continue
		if child.position.is_equal_approx(Vector3(0.,1.52,-.122)):_joints[CAPE]=child
		elif child.position.is_equal_approx(Vector3(-.293,1.465,.011)):
			_joints[FREE_ARM]=child
			if child.get_child_count()>0:_joints[ELBOW]=child.get_child(0) as Node3D
		elif child.position.is_equal_approx(Vector3(.293,1.465,.011)):_joints[STAFF_ARM]=child
	if _joints.has(null):
		_joints.clear()
		return false
	_figure=figure
	_anim=animator
	_source.resize(COUNT)
	_written.resize(COUNT)
	var whole:Basis=figure.get_node("Joint0").global_basis
	_scale=maxf(.01,whole.y.length())
	_ratio=_scale/maxf(.01,whole.x.length())
	_anim.mixer_applied.connect(_finish)
	return true

func release()->void:
	_restore()
	if is_instance_valid(_anim) and _anim.mixer_applied.is_connected(_finish):
		_anim.mixer_applied.disconnect(_finish)
	_anim=null
	_figure=null
	_weight=0.
	_joints.clear()

# Call per physics tick. Feed velocity after steering, transformed by the
# actor's inverse basis, and phase as clip position / clip length. The
# mixer also refreshes this pose if it runs later than movement this frame.
func pose(local_velocity:Vector3,phase:float,weight:float=1.,drive:=Vector2.ZERO,lead:=0.,motion:=Vector2.ZERO)->void:
	_drive=drive
	_motion=motion
	_lead=lead
	_velocity=Vector3(local_velocity.x,0.,local_velocity.z)
	_phase=fposmod(phase,1.)
	_weight=clampf(weight,0.,1.)
	if _velocity.length_squared()<.0001:_weight=0.
	_finish()

func _restore()->void:
	if not _active:return
	_active=false
	for i in COUNT:
		var joint:=_joints[i]
		# Never roll back a replacement written by the rider or a new clip.
		if is_instance_valid(joint) and joint.transform.is_equal_approx(_written[i]):
			joint.transform=_source[i]

func _write(index:int,target:Transform3D)->void:
	var joint:=_joints[index]
	_source[index]=joint.transform
	_written[index]=target if _weight>=.99999 else _source[index].interpolate_with(target,_weight)
	joint.transform=_written[index]

func _turn(index:int,angles:Vector3)->void:
	_write(index,Transform3D(Basis.from_euler(angles).scaled_local(_joints[index].scale),_joints[index].position))

# The boot and shin are one piece on this rig. Flex the shaft around
# the planted sole, directing the knee into the hip pocket of the robe.
# Keep the sole tangent axes and calf length even at full extension.
func _leg(index:int,pose:Transform3D,side:float)->void:
	var sole:=pose*SOLE
	var pocket:=Vector2(.104*side,-.056)
	var travel:=Vector2(pose.origin.x,pose.origin.z)-pocket
	var radius:=Vector2(.045,.094)
	var knee:=pocket+travel/sqrt(1.+(travel/radius).length_squared())
	var length:=pose.basis.y.length()*-SOLE.y
	var offset:=(knee-Vector2(sole.x,sole.z)).limit_length(.8*length)
	var up:=Vector3(offset.x,sqrt(maxf(0.,length*length-offset.length_squared())),offset.y)/-SOLE.y
	_source[index]=_joints[index].transform
	# Interpolate first. Transform interpolation alone would remove the
	# flex before the foot reached full weight.
	var out:=pose if _weight>=.99999 else _source[index].interpolate_with(pose,_weight)
	var plant:=out*SOLE
	out.basis.y=out.basis.y.lerp(up,_weight)
	out.origin=plant-out.basis*SOLE
	_written[index]=out
	_joints[index].transform=out

func _finish()->void:
	_restore()
	if _flight>=0. and is_instance_valid(_anim) and not _figure.has_node("RiderPose"):
		_bound_pose()
		return
	_ground()
	if is_instance_valid(stairs) and is_instance_valid(_anim) and _anim.current_animation in [&"walk",&"idle"] and not _figure.has_node("RiderPose"):
		_on_steps()

func _ground()->void:
	if _weight<=.00001 or not is_instance_valid(_anim) or not _anim.is_playing():return
	if _anim.current_animation not in [&"walk",&"idle"] or _figure.has_node("RiderPose"):return
	_active=true
	var speed:=_velocity.length()
	var direction:=_velocity/speed
	var side:=absf(direction.x)
	var run:=smoothstep(1.45,4.45,speed)
	var reach:=smoothstep(.0,.84,speed)
	var cycle:=minf(speed,5.6)/(_scale*cadence(speed,side))
	# Keep the landing foot stationary in the world during support. Reduce
	# contact time at a run and again for the much shorter lateral shuffle.
	var duty:=minf(lerpf(.58,.278,run),lerpf(.574,.238,side)/cycle)
	var radius:=cycle*duty*.5
	var half_width:=maxf(.139,radius*side*_ratio+.114)
	var beat:=(_phase-duty*.5)*TAU
	var support:=cos(beat)*reach
	var swing:=-sin(beat)*reach
	var dip:=cos(beat*2.)*reach
	var lateral:=direction.x
	var stride:=direction.z
	direction.x*=_ratio
	# The torso tracks the supporting leg, dipping under load and rising
	# into recovery. Twist the shoulders against the turning waist.
	var shift:=Vector3(-support*lerpf(.026,.013,run),(.005-.024*run)*reach-dip*lerpf(.010,.026,run)-.016*side*reach,.0)
	var chest_rot:=Vector3(.123*_motion.y-.009*dip,-.081*swing*stride-.047*_motion.x,-.088*_motion.x+.013*support)
	# The steering pass tilts the entire figure at its origin, between its
	# feet. Retain the yaw but move the lean pivot to the hips, so the
	# contact plane stays horizontal even while banking into a turn.
	var tilt:=_figure.rotation
	tilt.y=0.
	var level:=Basis.from_euler(tilt).transposed()
	shift+=Vector3(-tilt.z,0.,tilt.x)*.42
	chest_rot+=tilt*.38
	# Compress into push-off, sink into the stop, and counterbalance
	# lateral motion with the free arm rather than sliding the pivot.
	var load_amount:=_drive.length()
	shift.y-=load_amount*.044
	chest_rot+=Vector3(.080*_drive.y,_lead*.43,-.057*_drive.x)
	var taper:=Vector3(1./_ratio,1.,1.)
	var shoe_world:=level.transposed()*Basis.from_scale(taper)*level
	var anchor:=shoe_world.inverse().scaled_local(taper)
	var chest_basis:=Basis.from_euler(chest_rot)
	var chest:=Transform3D(chest_basis,WAIST+shift-chest_basis*WAIST)
	# Keep the hem trailing behind the lateral transfer of weight.
	var cloth:=Basis.from_euler(Vector3(
		(.008+.022*run)*stride*reach+.014*dip-.052*_drive.y+.62*minf(shift.z,0.),
		.082*swing*stride-.12*_lead,
		.012*support-1.10*shift.x))
	var pelvis:=Transform3D(cloth,WAIST+shift)
	_write(CHEST,Transform3D(level*chest.basis,level*chest.origin))
	_write(SKIRT,chest.affine_inverse()*pelvis)
	var to_waist:=pelvis.affine_inverse()
	for i in 2:
		var sign_x:=float(2*i-1)
		var p:=fposmod(_phase+.5*i,1.)
		var u:=clampf((p-duty)/(1.-duty),0.,1.)
		var arch:=sin(PI*u)
		var lift:=arch*arch
		var distance:=cycle*(duty*.5-p)
		if u>0.:
			# Match velocity at toe-off and heel strike, then brake into
			# recovery. The bounded tail avoids overextending a rigid boot.
			var window:=u*(1.-u)
			distance=radius*(2.*smoothstep(.0,1.,u)-1.)-cycle*(1.-duty)*window*(1.-2.*u)/(1.+19.*window)
		var landing:=Vector3(sign_x*half_width,.001,.018)+direction*distance
		landing.y+=lift*reach*lerpf(.069,.167,run)*(1.-.25*side)
		# Rigid boot meshes have no ankle. Pivot the whole piece at the
		# sole, with toe-down recovery, heel lead and a tiny outward yaw.
		var pitch:=stride*arch*(.16+.255*run)*(cos(PI*u)+.43)*reach
		var yaw:=sign_x*.044*reach+lateral*.148*reach
		var roll:=sign_x*side*(.096+.125*lift)*reach
		var boot:=Basis.from_euler(Vector3(pitch,yaw,roll))
		# The measured heel spans 47–48 mm on either side of the
		# pivot. Only the raised forefoot needs the wider support.
		var contact:=shoe_world*boot
		landing.y+=absf(contact.x.y)*(.0485+.031*lift)+maxf(-contact.z.y*.235,contact.z.y*.08)
		landing=anchor*landing
		_leg(SHIN_L+i,to_waist*Transform3D(boot,landing-boot*SOLE),sign_x)
	# The free hand swings opposite its foot. The staff arm keeps a shorter
	# stroke so the grip and all attached spell effects stay together.
	var pendulum:=stride*(swing*.93+support*.15)
	_turn(FREE_ARM,Vector3(pendulum*(.225+.21*run)-.07*reach,-.04*reach,-.08-.09*side*reach+.073*lateral*support-.19*load_amount))
	_turn(ELBOW,Vector3((-.13-.315*run-.125*load_amount)*reach+.066*pendulum,.0,.0))
	_turn(STAFF_ARM,Vector3(-pendulum*(.126+.074*run)-.043*reach,.0,.08+.047*reach+.066*side*reach+.042*lateral*support))
	_turn(HEAD,-chest_rot*Vector3(.80,.86,.84)+Vector3(-.01*dip,.77*_lead,.0))
	_turn(CAPE,Vector3((.078+.19*run)*reach+.044*dip+.18*_drive.y,.058*swing-.78*_lead,.092*support+.142*lateral*reach+.22*_drive.x))

# The pivot moves along a smooth slope. Express the last pass on the
# animated rig in the reference frame of the rotating, carpeted flight.
const Steps=preload("res://code/meridian_flight.gd")
var stairs:Node3D

func _tread_height(edge:float)->float:
	if edge<=0.:return .003
	if edge>=Steps.RUN-.15:return Steps.RISE+.006
	return (floorf(edge/Steps.TREAD)+.5)*Steps.STEP+.006

# A planted foot stays on its tread even if the player changes pace,
# reverses or rides the moving flight. The arc clears the stair noses
# before translating and settles onto the next horizontal surface.
func _tread(at:float,leg:int,strength:float)->Vector2:
	var s:=(at+.046)/Steps.TREAD
	var phase:=fposmod(s+3.*leg,6.)
	# Give measured steps longer support. At speed the toe lifts earlier.
	var support:=lerpf(1.54,.9,smoothstep(1.75,4.5,_velocity.length()))
	var t:=smoothstep(support,6.-support,phase)
	# Ease between resting feet if the player stops over a riser.
	var fraction:=s-floorf(s)
	var idle:=lerpf(roundf(fraction),fraction,smoothstep(.0,.48,strength))
	var arc:=smoothstep(support-.24,support+.20,phase)*(1.-smoothstep(5.43-support,6.12-support,phase))
	var travel:=lerpf(floorf(s)+idle,s-phase+6.*t,strength)
	var edge:=travel*Steps.TREAD-.046
	# Lift before a toe can meet the next riser, including the half
	# steps on the first and last landings. Ease back to the flat floor.
	var top:=Steps.RISE+.006
	var height:=clampf((travel-.5)*Steps.STEP+.006,.003,top)
	height+=.09*smoothstep(Steps.RUN-.261,Steps.RUN-.15,edge)
	var clearance:=maxf(arc*strength,4.*strength*(1.-strength))
	height+=.19*clearance
	height=minf(height,top+clearance*.19)
	return Vector2(edge,maxf(height,_tread_height(edge+.019)))

func _place(index:int,frame:Transform3D)->void:
	var joint:=_joints[index]
	joint.transform=frame
	_written[index]=frame

func _on_steps()->void:
	var inverse:=stairs.global_transform.affine_inverse()
	var actor:=inverse*_figure.get_parent_node_3d().global_transform
	var distance:=-actor.origin.z
	# Keep the apron under the rotating stair walkable at ground level.
	if actor.origin.y<.001 and (distance>.01 or absf(actor.origin.x)>1.78):return
	var ramp:=smoothstep(-.81,-.15,distance)*(1.-smoothstep(Steps.RUN+.24,Steps.RUN+.92,distance))
	var gather:=smoothstep(-.37,.32,distance)*(1.-smoothstep(Steps.RUN-.14,Steps.RUN+.59,distance))
	if ramp<=0.:return
	if not _active:
		_active=true
		for i in COUNT:
			_source[i]=_joints[i].transform
			_written[i]=_source[i]
	var yaw:=actor.basis.get_euler().y+_figure.rotation.y
	var axes:=Basis(Vector3.UP,yaw)
	var uphill:=-axes.z.z
	var along:=absf((axes*_velocity).z)
	var stride:=smoothstep(.03,.93,along)*_weight
	var chest:=_joints[CHEST]
	var lifted:=chest.transform
	lifted.origin+=chest.get_parent_node_3d().global_basis.inverse()*Vector3.UP*.096*gather
	_place(CHEST,lifted)
	# Gather the robe from its waist seam. The boots have independent
	# world-space anchors, so raising the hem never shortens either leg.
	var cloth:=_joints[SKIRT].transform
	cloth.basis.y*=1.-gather*.185
	_place(SKIRT,cloth)
	var leg_frame:=inverse*_joints[SHIN_L].get_parent_node_3d().global_transform
	var undo:=leg_frame.affine_inverse()
	for i in 2:
		var j:=SHIN_L+i
		var loose:=leg_frame*_joints[j].transform
		var side:=float(i*2-1)
		var base:=actor.origin+axes.x*(side*.139*_scale/_ratio)
		# Soles are longer than a tread. Overhang the downhill edge,
		# leaving room for the toe uphill and the heel downhill.
		var toe:=(maxf(.242*uphill,-.100*uphill)+absf(axes.x.z)*.088)*_scale
		var point:=_tread(-base.z+toe,i,stride)
		var plant:=Vector3(base.x,point.y,toe-point.x)
		var lateral:=smoothstep(.05,1.,absf((axes*_velocity).x))*(1.-stride)
		plant.x=lerpf(plant.x,(loose*SOLE).x,lateral)
		plant.y+=lateral*.132*pow(maxf(0.,sin((_phase+i*.5)*TAU)),2.)
		var knee:=loose.origin
		knee.x=lerpf(knee.x,base.x,.6)
		knee.z=lerpf(knee.z,base.z,.7)
		var offset:=Vector2(knee.x-plant.x,knee.z-plant.z).limit_length(.39)
		# The shaft and shoe share one primitive. A steep forward bend
		# would shear the toe through the next riser.
		offset.y=maxf(offset.y,-.079)
		var shaft:=Vector3(offset.x,sqrt(pow(_scale*SOLE.y,2.)-offset.length_squared()),offset.y)
		var boot:=axes.scaled_local(Vector3(_scale/_ratio,_scale,_scale))
		boot.y=shaft/-SOLE.y
		var pose:=undo*Transform3D(boot,plant+shaft)
		if ramp<.99999:
			var start:=_joints[j].transform
			pose=Transform3D(Basis(start.basis.x.lerp(pose.basis.x,ramp),start.basis.y.lerp(pose.basis.y,ramp),start.basis.z.lerp(pose.basis.z,ramp)),start.origin.lerp(pose.origin,ramp))
		_place(j,pose)

extends RefCounted

# A single bearing drives the camera, movement, dash and point selection.
# Manual orbit takes priority over route following and idle recentering.
const DRAG_PIXELS:=5.
const SENSITIVITY:=.0042
const MIN_ZOOM:=2.4
const MAX_ZOOM:=10.
var yaw:=.0
var pitch:=.14
var _point:=Vector3.ZERO
var _range:=4.65
var _boss_lift:=0.
var _rear_ease:=0.
var _follow_delay:=0.
var _pressed:=false
var _dragging:=false
var _cursor:=Vector2.ZERO
var _delta:=Vector2.ZERO
var _captured:=false
var _old_mode:=Input.MOUSE_MODE_VISIBLE
var _held_event:InputEventMouseButton
var _flight_press:=false
var _diving:=false
var _pull_peak:=0.
var _hold_time:=0.
var _side_keys:Dictionary={}
var _returning:=false
var _return_yaw:=0.
var _return_pitch:=.14
var _return_time:=0.
var _idle_return:=false
var _last_position:=Vector3.INF
var clearance:=preload("res://code/camera_clearance.gd").new()

func direction(local:Vector3)->Vector3:
	return local.rotated(Vector3.UP,-yaw)

func _bearing(heading:Vector3)->float:
	return atan2(heading.x,-heading.z)

func face(heading:Vector3,combat:=false)->void:
	release()
	if heading.x*heading.x+heading.z*heading.z>.0001:yaw=_bearing(heading)
	pitch=.23 if combat else .14
	_follow_delay=0.

func strafe_axis()->float:
	return float(int(_side_keys.values().has(1))-int(_side_keys.values().has(-1)))

func strafing()->bool:
	return not _side_keys.is_empty()

func release(reset_motion:=true)->void:
	if reset_motion:
		_side_keys.clear()
		_returning=false
		_idle_return=false
		_follow_delay=0.
	if _captured:
		_captured=false
		Input.mouse_mode=_old_mode
		if _old_mode==Input.MOUSE_MODE_VISIBLE:Input.warp_mouse(_cursor)
	_pressed=false
	_dragging=false
	_flight_press=false
	_diving=false
	_pull_peak=0.
	_hold_time=0.
	_delta=Vector2.ZERO
	_held_event=null

# Both views wait for an unhandled world press. Once claimed, even a
# release over a button must reach us before the GUI consumes it.
func flight_press(g,event:InputEventMouseButton)->bool:
	return event.double_click and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT] \
		and g.town and g.riding and g.hud.page=="" and g.arena.state=="" and not g.arena.choosing \
		and g.gates.pending<0 and not g.mount_motion.landing and is_instance_valid(g.player) and g.player.position.y>0.

func flight_event(event:InputEvent)->bool:
	return _flight_press and (event is InputEventMouseMotion or (event is InputEventMouseButton and event.button_index==_held_event.button_index))

func cancel_dive()->void:
	if _flight_press:release(false)

func dive_strength(dt:float)->float:
	if not _diving:return 0.
	_hold_time+=dt
	var pull:=clampf((_delta.y-8.)/142.,0.,1.)
	return (.25+.75*pull)*(.64+.36*smoothstep(0.,.78,_hold_time))

func _capture_pointer()->void:
	if DisplayServer.get_name()!="headless" and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
		_old_mode=Input.mouse_mode
		_captured=true
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _recenter(g)->void:
	_returning=true
	_return_time=0.
	_return_yaw=_bearing(g.player.basis.z)
	_return_pitch=.14 if g.town else .23
	_idle_return=false
	_follow_delay=0.

func recenter_pad(g)->void:
	if not _pressed:_recenter(g)

func orbit_pad(stick:Vector2,dt:float)->void:
	if _pressed:return
	_returning=false
	_idle_return=false
	_follow_delay=2.2
	yaw=wrapf(yaw+stick.x*2.85*dt,-PI,PI)
	pitch=clampf(pitch+stick.y*1.72*dt,-.38,1.01)

func _active(g)->bool:
	if not is_instance_valid(g.player) or g.ending_session:return false
	if g.arena.choosing:return false
	if g.arena.state!="":return g.arena.state=="battle"
	return g.hud.page=="" and (g.town or not g.run_finished)

func handle(g,event:InputEvent)->bool:
	if event is InputEventKey and not event.pressed:
		var released:int=event.physical_keycode if event.physical_keycode else event.keycode
		if _side_keys.erase(released):return true
	if not _active(g):
		if _pressed or strafing():release()
		return false
	if event is InputEventKey:
		var key:int=event.physical_keycode if event.physical_keycode else event.keycode
		var letter:int=event.keycode if event.keycode else key
		if event.pressed and letter in [KEY_A,KEY_E] and not (event.alt_pressed or event.meta_pressed):
			# Physical Q is the A key on a French keyboard.
			if event.shift_pressed and key in [KEY_Q,KEY_E] and g.town:return false
			if not event.echo:
				_side_keys[key]=-1 if letter==KEY_A else 1
				g.walk_target=null
				if g.arena.state=="battle":g.arena._walk=null
				_returning=false
			return true
		if event.pressed and not event.echo and event.physical_keycode==KEY_HOME and not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed):
			var held:=_side_keys.duplicate()
			if g.profile.get("soothing",true):
				release()
				_recenter(g)
			else:face(g.player.basis.z,not g.town)
			_side_keys=held
			return true
		if _pressed and event.pressed and event.physical_keycode in [KEY_ESCAPE,KEY_J,KEY_P,KEY_B,KEY_I,KEY_C,KEY_T]:
			release()
		return false
	if event is InputEventMouseMotion and _pressed:
		_delta+=event.relative
		if _flight_press:
			if not _diving:
				if _delta.length()<9.:return true
				if _delta.y>=8. and _delta.y>=absf(_delta.x)*.8:
					_diving=true
					if g.get("harbor_pad")!=null:g.harbor_pad.hold_flight()
					_dragging=true
					_returning=false
					_idle_return=false
					# The first ARPG tap may have issued a move order.
					if not g.world.mmo:
						g.walk_target=null
						g.step_mark.clear()
					_capture_pointer()
				elif g.world.mmo:
					# A sideways or upward double-drag still orbits.
					_flight_press=false
				else:
					cancel_dive()
					return true
			if _diving:
				_pull_peak=maxf(_pull_peak,_delta.y)
				if _delta.y<5. or _pull_peak-_delta.y>=12.:cancel_dive()
				return true
		if not _dragging:
			if _delta.length()<DRAG_PIXELS:return true
			_dragging=true
			_returning=false
			_idle_return=g.town
			_capture_pointer()
		yaw=wrapf(yaw+_delta.x*SENSITIVITY,-PI,PI)
		pitch=clampf(pitch+_delta.y*SENSITIVITY,-.38,1.01)
		_delta=Vector2.ZERO
		_follow_delay=2.2
		return true
	if not event is InputEventMouseButton:return false
	if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var steps:=maxf(.1,absf(event.factor))
		var amount:=(-.115 if event.button_index==MOUSE_BUTTON_WHEEL_UP else .115)*steps
		g.world.distance=clampf(g.world.distance*exp(amount),MIN_ZOOM,MAX_ZOOM)
		return true
	if event.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:return false
	if g.rally.mode=="preview" and not _pressed:return false
	if event.pressed:
		if _pressed:return true
		# Let the GUI consume combat buttons before an orbit can claim the tap.
		# A stale hover after a camera warp must not block a world click.
		if g.arena.state=="battle" and g.arena.view and not g.arena.view.pick(event.position).is_empty():return false
		if event.button_index==MOUSE_BUTTON_RIGHT and not g.town and g.arena.state=="":
			var control:Control=g.get_viewport().gui_get_hovered_control()
			while control:
				if control.mouse_filter==Control.MOUSE_FILTER_STOP and control.is_visible_in_tree():
					var local:Vector2=control.get_global_transform_with_canvas().affine_inverse()*event.position
					if Rect2(Vector2.ZERO,control.size).has_point(local):return false
				control=control.get_parent_control()
		_pressed=true
		_flight_press=flight_press(g,event)
		_cursor=event.position
		_delta=Vector2.ZERO
		_held_event=event.duplicate()
		# Remember the ally beneath the press. Committing on a tap keeps
		# orbit drags inert even when the party runs across the pointer.
		if not g.town and g.arena.state=="" and event.button_index==MOUSE_BUTTON_LEFT and g.profile.school==6:
			_held_event.set_meta(&"patient",g.pick_patient(event.position))
		if event.double_click and event.button_index==MOUSE_BUTTON_RIGHT and not _flight_press:_recenter(g)
		return true
	if not _pressed:return false
	if _held_event.button_index!=event.button_index:return true
	var recenter:bool=g.world.mmo and _held_event.double_click and _held_event.button_index==MOUSE_BUTTON_RIGHT
	if recenter and _flight_press and not _dragging and not event.canceled:_recenter(g)
	var tap:bool=not _dragging and not recenter and not event.canceled
	var click:=_held_event
	release(false)
	if _idle_return:_follow_delay=2.2
	# A short press retains inspection, combat targeting and arena attacks.
	if tap and click:
		if g.arena.state=="battle":g.arena.handle(click)
		else:g._world_action(click)
	return true

func minimum_ride(g)->float:
	var id:int=g.profile.mount
	var wide:=1.0 if id in [0,2,3,12,13,14,15,16,17,18,28,29] else .0
	var scale_at:=preload("res://code/mount_stature.gd").size_at(g)
	var arm:=4.65+wide*.75+(.82 if id==16 else .0)
	# In the travel form we don't get the wide exterior camera multiplier.
	if scale_at<=2. and id in preload("res://code/mount_stature.gd").DRAGONS:
		arm=maxf(arm,7.23 if id==0 else 6.42)
	return arm*scale_at

func follow(w,position:Vector3,dt:float,town:bool,offset:Vector3)->void:
	var g=w.get_parent()
	var calm:bool=g.profile.get("soothing",true)
	var ridden:bool=town and g.riding
	var fresh:bool=not w.initialized
	_follow_delay=maxf(0.,_follow_delay-dt)
	var moving:=not fresh and _last_position.is_finite() and (position-_last_position).slide(Vector3.UP).length_squared()>.000001
	_last_position=position
	var route:bool=g.walk_target!=null or (g.arena.state=="battle" and g.arena._walk!=null)
	# In calm mode an idle player can look around without the camera
	# taking the view back. Manual orbit and movement share the real yaw.
	if calm or moving or strafing():_idle_return=false
	if _returning and not _dragging:
		var gap:=wrapf(_return_yaw-yaw,-PI,PI)
		var ease:=1.-exp(-8.*dt)
		if calm:
			# Ramp into a bounded turn along the shortest arc. Scale both
			# angles together, even across a hitch or the yaw seam.
			var step:=minf(dt,.05)
			_return_time+=step
			var limit:=3.6*step*smoothstep(0.,.16,_return_time-step*.5)
			var span:=Vector2(gap,_return_pitch-pitch).length()
			ease=minf(1.-exp(-7.*step),limit/maxf(.0001,span))
		yaw=wrapf(yaw+gap*ease,-PI,PI)
		pitch=lerpf(pitch,_return_pitch,ease)
		if absf(gap)<.001 and absf(pitch-_return_pitch)<.001:
			yaw=_return_yaw
			pitch=_return_pitch
			_returning=false
	elif not _pressed and not strafing() and _follow_delay<=0. and is_instance_valid(g.player):
		if route:
			var gap:=wrapf(_bearing(g.player.basis.z)-yaw,-PI,PI)
			var step:=minf(dt,.05) if calm else dt
			var limit:=(1.65 if calm else 2.45)*step
			yaw=wrapf(yaw+clampf(gap*(1.-exp(-(3.2 if calm else 4.2)*step)),-limit,limit),-PI,PI)
		elif town and _idle_return and not moving:
			_returning=true
			_return_yaw=_bearing(g.player.basis.z)
			_return_pitch=.14
			_idle_return=false
	var forward:=direction(Vector3.FORWARD)
	var right:=direction(Vector3.RIGHT)
	var flying:=smoothstep(.0,7.,position.y) if ridden else .0
	var lens:Camera3D=w.camera
	var aspect:=maxf(.5,w.get_viewport().get_visible_rect().size.aspect())
	var zoom:=clampf(w.distance,MIN_ZOOM,MAX_ZOOM)
	var desired:=zoom
	var height:=1.53
	var shoulder:=.42
	if ridden:
		var min_ride:=minimum_ride(g)
		desired=min_ride*1.36+(zoom-MIN_ZOOM)*4.3 if min_ride>20. else min_ride+zoom-MIN_ZOOM
		desired*=clampf(sqrt(1.48/aspect),1.,1.24)
		height=2.21 if g.profile.mount not in [0,3,4] else 2.45
		height+=preload("res://code/mount_stature.gd").shoulder(g)*.94
		shoulder=.48
	elif not town:
		shoulder=.54
		height=1.69
	# At the nearest zoom the player can study a face from the front.
	# At normal zoom include the feet, with enough sky for the horizon.
	var target:=position+Vector3.UP*height+right*shoulder
	if not town:target+=offset.limit_length(.73)*.42
	# Ease the automatic elevation away when a player orbits or the boss
	# falls. Leave the saved zoom, orbit and movement bearing unchanged.
	var lift:=0.
	if not town:
		var rise:float=w.boss_rise(3.43)
		if rise>0.:
			var close:=1.-smoothstep(2.4,10.,zoom)
			var front:Vector3=(g.enemies[0].node.position-position).slide(Vector3.UP).normalized()
			var facing:=smoothstep(.42,.95,forward.dot(front))
			lift=rise*(.018+.065*close)*facing*(1.-smoothstep(.04,.51,absf(pitch-.23)))
			desired+=rise*.71*close*close
	var blend:=1. if fresh else 1.-exp(-16.*dt)
	_boss_lift=lerpf(_boss_lift,lift,blend)
	var angle:=pitch+.105*flying*(1.-smoothstep(.72,1.01,pitch))-_boss_lift
	# The drake's tail and raised reef lip cross the low rear sightline.
	# Ease the boom up only at the bottom of the orbit. Keep the saved pitch.
	if ridden and g.profile.mount in [0,19]:
		var heading:Vector3=g.player.basis.z.normalized()
		var rear:=smoothstep(.94,.972,forward.dot(heading))
		# Ease over the curled side of the tail before the sail comes into view.
		if g.profile.mount==0 and forward.cross(heading).y>0.:
			rear=smoothstep(.9272,.9375,forward.dot(heading))
		_rear_ease=lerpf(_rear_ease,rear,blend)
		var dip:=maxf(.0,-angle)
		angle+=_rear_ease*dip*dip/(dip+.135)
	else:
		_rear_ease=.0
	if not town and g.toll:
		# See over the second wing without changing the saved orbit.
		# Taper off in both directions as the player drags away.
		var echelon:=1.-smoothstep(.0,.54,absf(pitch-.23))
		angle+=.285*echelon
		desired+=2.25*echelon*smoothstep(MIN_ZOOM,4.7,zoom)
	if ridden and desired>23.:angle=maxf(.19,.34+angle*.78)
	var axis:=-forward*cos(angle)+Vector3.UP*sin(angle)
	var fov:=59. if ridden else 56. if town else 60.
	# Ease changes to the lens without delaying player tracking or
	# collision retraction. Keep rapid clearance for giant mounts.
	var lens_blend:=1.-exp(-9.*dt) if calm and not fresh and absf(desired-_range)<10. else blend
	lens.fov=lerpf(lens.fov,fov,lens_blend)
	lens.near=.075
	_range=lerpf(_range,desired,lens_blend)
	_point=_point.lerp(target,1. if fresh else 1.-exp(-23.*dt))
	var eye:=_point+axis*_range
	eye.y=maxf(.32,eye.y)
	var subject:=position+Vector3.UP*(1.68 if not ridden else (3.03 if g.profile.mount==4 else 2.98))
	if ridden:subject.y+=preload("res://code/mount_stature.gd").shoulder(g)
	lens.global_position=clearance.adjust(_point,eye,0. if fresh else dt,subject,ridden)
	var arm:=lens.global_position-subject
	var tilt:float=clearance.framing
	var back:=(eye-_point).normalized().slerp(arm.normalized(),tilt)
	lens.look_at(lens.global_position-back,Vector3.UP)
	w.sky_light.global_position=position+Vector3(-1.3,2.4,.8)
	w.initialized=true

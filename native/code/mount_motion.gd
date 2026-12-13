extends RefCounted

const DRAGONS=preload("res://code/mount_stature.gd").DRAGONS
var rudder:=preload("res://code/drake_flight.gd").new()
const Airspace := preload("res://code/college_airspace.gd")

# In Realm.MOUNTS order. Speeds are in m/s, acceleration and braking in m/s².
# The drake plants its feet, the manta glides, and the seadrake takes a
# broader turn but carries more speed along a straight quay.
const GAITS := [
	{ "speed":7.5, "push":30., "brake":42., "turn":9.2, "bank":.08, "cadence":1.76 },
	{ "speed":7.8, "push":22., "brake":25., "turn":7.6, "bank":.34, "cadence":1.12 },
	{ "speed":8.3, "push":24., "brake":34., "turn":6.4, "bank":.19, "cadence":1.36 },
]

var speed := 0.
var _sidestepping:=false
var _seat := Vector3.ZERO
var _bank := 0.
var _pitch := 0.
var glide:=0.
var beat_rate:=1.
const CEILING := 14.
const CLIMB := 5.2
const DESCENT := 6.4
var _up := false
var _down := false
var _vertical := 0.
var _stroke := 0.
var flight_fraction := 0.
var landing := false
var _landing_goal := Vector3.INF

func release_controls() -> void:
	_up=false
	_down=false
	_vertical=0.

# Only called from the mounted hub input path. No global bindings, so
# Space controls the dash or jump on foot and works in menu controls.
func altitude_key(event: InputEventKey) -> bool:
	var key := event.physical_keycode if event.physical_keycode else event.keycode
	if key not in [KEY_SPACE, KEY_CTRL]:return false
	if event.echo:return true
	if key==KEY_SPACE:
		_up=event.pressed
		if _up:landing=false
	else:_down=event.pressed
	return true

func key_held()->bool:
	return _up or _down

func request_landing() -> void:
	release_controls()
	_landing_goal=Vector3.INF
	landing=true

func _height(altitude:float,dt:float,clearance:float,assist:float,returning:bool,climb_rate:=CLIMB,dive:=0.,lift:=0.) -> float:
	var analog:=not (landing or key_held()) and dive<=0. and lift!=0.
	var axis:float=(0 if returning else -1) if landing else int(_up)-int(_down)
	if analog:axis=lift
	if dive>0.:axis=-1
	var climb:=assist>altitude and axis<=0
	if climb:axis=1
	# Release holds the current level exactly. Pitch and wing lift recover
	# gradually, independently of navigation and the rider's contact point.
	var goal:=climb_rate if axis>0 else -DESCENT
	if analog and not climb:goal=lift*(climb_rate if lift>0. else DESCENT*1.35)
	if axis<0 and dive>0.:goal=-DESCENT*1.35*dive
	if axis==0:_vertical=0.
	else:
		if _vertical*axis<0.:_vertical=0.
		_vertical=move_toward(_vertical,goal,22.*dt)
	var top:=assist if climb else CEILING
	var h:=clampf(altitude+_vertical*dt,minf(clearance,altitude),top)
	if h==clearance or h==top:_vertical=0.
	flight_fraction=smoothstep(.0,1.8,h)
	_stroke=fmod(_stroke+dt*beat_rate*TAU*(.86+.33*maxf(0.,_vertical/CLIMB)),TAU)
	return h

func reset(keep_motion:=false) -> void:
	# A new rig has a different saddle. Preserve an uninterrupted climb,
	# bank, wing cycle and horizontal speed during a mid-flight swap.
	_seat = Vector3.ZERO
	rudder.reset()
	if keep_motion:return
	release_controls()
	landing=false
	_landing_goal=Vector3.INF
	flight_fraction=0.
	_stroke=0.
	glide=0.
	beat_rate=1.
	speed = 0.
	_sidestepping=false
	_bank = 0.
	_pitch = 0.

func stop_at_bank(game) -> void:
	if game.get("harbor_pad")!=null:game.harbor_pad.hold_flight()
	if game.riding and is_instance_valid(game.mounted):
		game.player.position.y=0.
		var rider:Node3D=game.player.get_node("Figure")
		if _seat!=Vector3.ZERO:rider.position=_seat
		rider.basis=Basis.IDENTITY
		game.mounted.position=Vector3.ZERO
		game.mounted.rotation=Vector3.ZERO
		if game.profile.mount in DRAGONS:rudder.advance(game.mounted,game.profile.mount,0.,0.,0.,0.,0.,0.)
		var wake=game.mounted.get_node_or_null("Spindrift")
		if wake:wake.stop()
		rider.get_node("RiderPose").motion(0.,0.)
		if game.profile.mount>=5:
			var legend=game.mounted.get_node_or_null("Joint0/Joint1/Legend")
			if legend and legend.has_method("motion"):legend.call("motion",0.,0.,0.)
	reset()

func advance(game, direction: Vector3, dt: float, pace:=1.,lift:=0.) -> void:
	if dt <= 0.:return
	if lift>0. and not _down:landing=false
	var player: Node3D = game.player
	var species := 0 if game.profile.mount>=5 else int(game.Registry.RIG[game.profile.mount])
	var gait: Dictionary = GAITS[species]
	if game.journey.active(7) and player.position.y<=.01:
		gait=gait.duplicate()
		gait.speed*=1.22
	var before := player.position.slide(Vector3.UP)
	if landing:
		game.walk_target=null
		direction=Vector3.ZERO
		if _landing_goal==Vector3.INF:_landing_goal=Airspace.refuge(before)
	var returning:=landing and before!=_landing_goal
	var ordered:=returning or game.walk_target!=null
	# Compute steering and arrival in XZ. A marker at an earlier flight
	# level must never pull the mount down or prevent the arrival latch.
	var target: Vector3 = game.walk_target.slide(Vector3.UP) if game.walk_target != null else before
	if returning:target=_landing_goal
	var guide:Vector3=game.travel_aim(target) if game.walk_target != null else target
	var remaining := before.distance_to(target)
	var guide_distance:=before.distance_to(guide)
	var wish := before.direction_to(guide) if ordered else direction.normalized()
	var turn := 0.
	var requested := 0.
	var lateral:bool=not ordered and not landing and game.world.mmo and game.world.view.strafing()
	if _sidestepping and (not lateral or wish.is_zero_approx()):speed=0.
	_sidestepping=lateral
	if lateral:
		if not wish.is_zero_approx():
			requested=gait.speed*.88
			turn=game.world.view.strafe_axis()*.46*gait.turn*dt
	elif not wish.is_zero_approx():
		# Pivot faster at a standstill. At speed, bank into the shortest arc.
		var limit: float = gait.turn * (1.45 - .45 * speed / gait.speed) * dt
		var gap := wrapf(atan2(wish.x,wish.z) - player.rotation.y, -PI, PI)
		turn = clampf(gap, -limit, limit)
		player.rotation.y += turn
		game.aim_last = player.basis.z
		requested = gait.speed * clampf(player.basis.z.dot(wish) * 1.4, 0., 1.)
		if not ordered:requested*=pace
	if ordered:
		# Reserve the distance needed to stop, including this physics tick.
		var brake_step: float = gait.brake * dt
		var arrival := sqrt(brake_step * brake_step + 2. * gait.brake * remaining) - brake_step
		requested = minf(requested, arrival)
	var previous := speed
	speed = move_toward(speed, requested, (gait.push if requested > speed else gait.brake) * dt)
	var next:=before
	var heading := wish if lateral else player.basis.z
	var stride := speed * dt
	if landing and not returning:stride=0.
	if ordered:
		# Blend into the final straight approach so even a short, sharp
		# retarget cannot circle the click or carry the rider past it.
		stride *= clampf(heading.dot(wish) * 2., 0., 1.)
		heading = wish.lerp(heading, smoothstep(.1, 2., guide_distance)).normalized()
		if guide==target and remaining <= maxf(.001, stride):
			next=target
			stride=0.
	if stride > 0.:
		next = game.walk_step(before + heading * minf(stride,guide_distance if ordered else stride))
		# A turn against the sloped quay edge can deflect the step away
		# from the click. Let the mount pivot in place until it clears.
		if ordered and next.distance_to(guide)>guide_distance:
			next = before
		if next == before:speed = 0.
	# Don't pull the pilot back to the terrace at the bank. Mounted ground
	# movement stays on the paths until the player explicitly takes off.
	var clearance:=0.
	var assist:=0.
	var aloft:=player.position.y>0. and maxf(before.x,next.x)>40.
	if aloft:
		clearance=Airspace.floor_height(before)
		var ahead:=Airspace.approach(before,next-before,player.position.y,speed,guide_distance if ordered else INF)
		assist=maxf(clearance,ahead.x)
		if ahead.y<1.:
			next=before.lerp(next,ahead.y)
		var entry:=Airspace.floor_height(next)
		assist=maxf(assist,entry)
		if entry>player.position.y:next=before
		else:clearance=entry
	# Manual dives share the same acceleration, canopy guard, minimum
	# height over water and ceiling as the keyboard flight controls.
	if landing or _up or _down:game.world.view.cancel_dive()
	var dive:float=game.world.view.dive_strength(dt)
	var altitude:=_height(player.position.y,dt,clearance,assist,returning,6.8 if game.journey.active(5) else CLIMB,dive,lift)
	if ordered and next==target:
		game.walk_target=null
		speed=0.
	elif aloft and altitude==0. and game.walk_target!=null:
		# A flight marker may have been placed on the water. Retarget
		# the bank when the rider chooses to touch down short of it.
		game.walk_target=Airspace.project(target,false) if target.x>40. else target
	if game.gates.current==game.gates.HALL:altitude=minf(4.2,altitude)
	if altitude==0.:game.world.view.cancel_dive()
	next.y=altitude
	player.position=next
	if landing and altitude==0.:
		game.toggle_mount()
		return
	_pose(game, species, gait, turn / dt, (speed - previous) / dt, dt)

func _pose(game, species: int, gait: Dictionary, yaw_rate: float, acceleration: float, dt: float) -> void:
	var beast: Node3D = game.mounted
	var rider: Node3D = game.player.get_node("Figure")
	if _seat == Vector3.ZERO:_seat = rider.position
	var animator: AnimationPlayer = beast.get_node("Animator")
	var pace: float = speed / gait.speed
	# Swim rigs drive the shoulder fins with their walk cycle even while
	# hovering. Land rigs keep their feet quiet above the quay.
	var moving := (speed>.15 and flight_fraction<.55) or (species==1 and flight_fraction>.0)
	game.animate(beast,"walk" if moving else "idle")
	animator.speed_scale = lerpf(.74, gait.cadence, maxf(pace,flight_fraction*.54)) if moving else 1.
	if beast.scale.x>4. and moving:animator.speed_scale*=.42
	var phase := TAU * animator.current_animation_position / maxf(.001,animator.current_animation_length)
	var response := 1. - exp(-12. * dt)
	var id:int=game.profile.mount
	var sea:bool=id in preload("res://code/spindrift.gd").SEA
	var heavy:=beast.scale.x>4. or id in [9,10,11,19,20,21,26]
	var glide_goal:=flight_fraction*smoothstep(1.0,6.2,-_vertical)
	glide=lerpf(glide,glide_goal,1.-exp(-dt*5.7))
	var rhythm:=.69 if heavy else .84 if sea else 1.31 if id in [17,18,28,31] else 1.
	beat_rate=lerpf(beat_rate,rhythm*(1.-.49*glide),1.-exp(-dt*4.1))
	if heavy:response=1.-exp(-7.4*dt)
	var lean: float = -clampf(yaw_rate / gait.turn, -1., 1.) * gait.bank * pace
	var thrust := clampf(acceleration / gait.push, -1., 1.)
	_bank = lerpf(_bank, lean, response)
	_pitch = lerpf(_pitch, -thrust * (.058 if species == 1 else .022)-.026*_vertical, response)
	# Two planted steps per drake stride, one rising stroke per fin cycle.
	var lift := (.09 + .055 * sin(phase) if species == 1 else .018 * (1. - cos(2. * phase))) * pace
	# The Hart's longer lower legs already lift its toes during the stride.
	if game.profile.mount == 4:
		lift = -.003 * (1. + cos(2. * phase)) * pace + .14 * absf(_bank)
	var heave:float=(.105 if heavy else .066 if sea else .079)*sin(_stroke-.81)+.022*sin(2.*_stroke)
	lift=lerpf(lift,heave*(1.-.74*glide),flight_fraction)
	beast.rotation = Vector3(_pitch, 0., _bank)
	beast.position.y = lift
	if id in DRAGONS:rudder.advance(beast,id,flight_fraction,_stroke,clampf(yaw_rate/gait.turn,-1.,1.),pace,glide,dt)
	if game.profile.mount>=5:
		var legend:=beast.get_node_or_null("Joint0/Joint1/Legend")
		if legend and legend.has_method("motion"):
			legend.glide=glide
			legend.call("motion",pace,flight_fraction,_bank,_stroke)
	if game.profile.mount in [2,3]:
		var current:=Vector2(pace,-_bank/gait.bank)
		var torso:=beast.get_node("Joint0/Joint1")
		if game.profile.mount==2:
			torso.get_node("Joint16").set_instance_shader_parameter("surge",current)
		else:
			for path in [^"Starwhale",^"SkyVeil",^"Joint2/MoonFin",^"Joint5/MoonFin"]:
				torso.get_node(path).set_instance_shader_parameter("surge",current)
	if game.profile.mount==0:
		var spine:=beast.get_node("Joint0/Joint1") as Node3D
		spine.get_node("Joint16").set_instance_shader_parameter("surge",Vector2(pace,-_bank/gait.bank))
		spine.get_node("OldWatch").shift(pace,-_bank/gait.bank)
		# The wings open a little on takeoff and bank into a turn, then
		# fold back against the flank. The animation still moves the shoulders.
		for side in [-1.,1.]:
			var wrist:=spine.get_node("Joint7/Joint8" if side<0. else "Joint14/Joint15") as Node3D
			var lift_angle:float=.13-.199*pace+.044*sin(phase)+side*_bank
			var ground:=Vector3(-.074*pace,side*(.48-.142*pace),-side*lift_angle)
			var beat:=.34*sin(_stroke)+.057*sin(2.*_stroke+.48)
			var spread:=Vector3(-.095*pace+.064*cos(_stroke),side*(.125+.052*cos(_stroke)),side*(beat-.09)-.48*_bank)
			var sweep:=Vector3(-.12,side*.44,side*-.03-.39*_bank)
			wrist.rotation=ground.lerp(spread.lerp(sweep,glide),flight_fraction)
	# Only the visual children tilt. Keep the rider anchored to the saddle
	# while the camera follows the smooth navigation pivot above the ground.
	var lean_basis:=beast.basis.orthonormalized()
	rider.position = beast.position+lean_basis*_seat
	rider.basis = lean_basis * Basis.from_euler(Vector3(.065 * pace+.084*glide, 0., _bank * .2))
	rider.get_node("RiderPose").motion(pace,_bank)
	var wake:=beast.get_node_or_null("Spindrift")
	if wake:wake.sail(pace,flight_fraction,glide,_stroke,dt)

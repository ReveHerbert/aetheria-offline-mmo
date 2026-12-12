extends Node3D
# A single moving flight. The tread frame, foot position, point order and
# camera all share the same angle. The upper galleries themselves never move.
const Stone=preload("res://code/sea_stone.gd")
const STOP:=5.8
const SWEEP:=3.15
const LEVEL:=5.4
const RUN:=8.
const WIDTH:=1.46
const ANGLES:=[0.,-PI*.5,0.,PI*.5]
const NAMES:=["Cathedral","Observatory","Cathedral","Banquet"]
var flight:Node3D
var phase:=0
var clock:=0.
var board:=false
var upstairs:=false
var remount:=false
var _canopy:Node3D
var _lamp:OmniLight3D

# The brass wayfinder is flush with the aisle. Keep the centre clear.
static func compass(hall:Node3D,at:Vector3)->void:
	var tool:=Stone.new()
	var amber:=Color("d9b677")
	var patina:=Color("598d84")
	var origin:=Vector3.UP*.034
	for i in 3:tool.m.ring(origin,Vector3.UP,1.08+i*.093,.018,amber if i!=1 else patina,2)
	for step in 24:
		var t:=step/24.
		var v:=Vector3.FORWARD.rotated(Vector3.UP,t*TAU)
		tool.bar(origin+v*.93,origin+v*1.065,.033,.015,amber,2)
		if step%3==0:
			tool.m.gem(origin+v*.26,origin+v*(.95 if step%6==0 else .7),.058,patina,3)
	var dial:=MeshInstance3D.new()
	dial.name="MeridianCompass"
	dial.mesh=tool.finish()
	dial.position=at
	hall.add_child(dial)
	for s in [-1,1]:
		var beacon:=OmniLight3D.new()
		beacon.position=at+Vector3(s*1.1,.66,0)
		beacon.light_color=Color("82efcd")
		beacon.light_energy=1.28
		beacon.omni_range=2.28
		hall.add_child(beacon)

func _ready()->void:
	var walls:=preload("res://code/meridian_atrium.gd").new()
	walls.name="Gallery"
	add_child(walls)
	_canopy=walls.get_node_or_null("Canopy")
	var dais:=preload("res://code/meridian_dais.gd").new()
	dais.name="CompassFloor"
	add_child(dais)
	flight=preload("res://code/meridian_flight.gd").new()
	flight.name="MovingFlight"
	add_child(flight)
	for i in [0,1,3]:
		var l:=OmniLight3D.new()
		l.position=Vector3(0,8.52,-10.51).rotated(Vector3.UP,ANGLES[i])
		l.light_color=Color("86dac5") if i!=0 else Color("efc07d")
		l.omni_range=7.4
		l.light_energy=2.73
		add_child(l)
	_lamp=OmniLight3D.new()
	_lamp.position=Vector3(0,6.12,-4.)
	_lamp.omni_range=7.6
	_lamp.light_color=Color("ffd19b")
	_lamp.light_energy=2.22
	flight.add_child(_lamp)

func enter(was_riding:bool)->void:
	remount=was_riding
	phase=0
	clock=0.
	flight.rotation.y=0.
	board=false
	upstairs=false

func frame(mmo:bool)->void:
	if _canopy:_canopy.visible=mmo

func rotating()->bool:
	return clock>STOP

func berth()->int:
	return (phase+1)%4 if rotating() else phase

func action(g)->String:
	if not board:
		if g.player.position.z>8.85:return "Return to the hall"
		return "Board the stairs"
	if upstairs:return "Enter "+NAMES[phase]
	return ("Ride to " if rotating() else "Climb to ")+NAMES[berth()]

func interact(g,paths)->void:
	if not board:
		if g.player.position.z>8.85:
			paths._pass_door(g,0)
			return
		# Stop part way up. The moving treads can carry the rider past
		# multiple destinations until the player chooses to step off.
		g.walk_target=flight.transform*Vector3(0,LEVEL*.49,-RUN*.49)
		g.hud.toast("Stay on the steps to turn    ·    %s to climb"%g.key_label(KEY_F),2.6)
	elif not upstairs:
		g.walk_target=flight.transform*Vector3(0,LEVEL,-10.48)
	elif phase==0 or phase==2:paths.travel(g,paths.TIME)
	else:paths._pass_door(g,paths.EAST_WING if phase==1 else paths.WEST_WING)

func tick(g,dt:float)->void:
	var local:Vector3=flight.transform.affine_inverse()*g.player.position
	# Hold the landing while anyone straddles the joint.
	# Honour the landing named when the rider chose to climb.
	var climbing:bool=board and g.walk_target!=null and g.walk_target.y>=LEVEL-.001
	if not rotating() and (upstairs or climbing or (board and local.z< -7.28)):return
	var previous:=flight.rotation.y
	var moving:=rotating()
	clock+=dt
	var t:=smoothstep(STOP,STOP+SWEEP,clock)
	flight.rotation.y=lerpf(ANGLES[phase],ANGLES[(phase+1)%4],t)
	if not moving and rotating():g.sound("chime",true,.65)
	if clock>=STOP+SWEEP:
		clock=0.
		phase=(phase+1)%4
		if board:
			g.sound("chime",true,.98+phase*.08)
			g.hud.toast(NAMES[phase]+"    ·    %s to climb"%g.key_label(KEY_F),2.)
	var delta:=flight.rotation.y-previous
	if absf(delta)<.000001:return
	if g.walk_target!=null and g.walk_target.y>.0:
		g.walk_target=g.walk_target.rotated(Vector3.UP,delta)
		g.step_mark.indicate(g.walk_target,g.player.position)
	if not board:return
	g.player.position=flight.transform*local
	g.player.rotation.y+=delta
	g.aim_last=g.aim_last.rotated(Vector3.UP,delta)
	if g.world.mmo:g.world.view.yaw=wrapf(g.world.view.yaw-delta,-PI,PI)

func _on_stair(p:Vector3)->Vector3:
	var t:=flight.transform.affine_inverse()*p
	t.x=clampf(t.x,-WIDTH,WIDTH)
	t.z=clampf(t.z,-11.65,0.)
	t.y=LEVEL*clampf(-t.z/RUN,0.,1.)
	return flight.transform*t

func _floor(p:Vector3)->Vector3:
	return Vector3(clampf(p.x,-5.88,5.88),0.,maxf(.0,p.z)).limit_length(11.62)

func aim(here:Vector3,goal:Vector3)->Vector3:
	if not board and goal.y>0.:
		if here.length()>.24:return Vector3.ZERO
		return flight.transform*Vector3(0.,.0,-.8)
	if board and goal.y<=0.:
		if here.length()>.19:return Vector3.ZERO
		return Vector3.BACK
	return goal

func step(here:Vector3,next:Vector3)->Vector3:
	var local:=flight.transform.affine_inverse()*next
	if not board and (here.length()>.82 or local.z>=-.008 or absf(local.x)>.71):return _floor(next)
	if local.z>=-.006 or (here.length()<.22 and next.z>here.z and local.z>=-.12):
		return _floor(next)
	if rotating():local.z=maxf(-7.3,local.z)
	return _on_stair(flight.transform*local)

func contact(at:Vector3)->void:
	board=at.y>.001
	upstairs=board and (flight.transform.affine_inverse()*at).z<=-8.04

func hit(camera:Camera3D,at:Vector2):
	var o:=camera.project_ray_origin(at)
	var d:=camera.project_ray_normal(at)
	var local:=flight.transform.affine_inverse()*o
	var ray:=flight.basis.inverse()*d
	var top=Plane(Vector3.UP,LEVEL).intersects_ray(local,ray)
	if top!=null and absf(top.x)<=2.15 and top.z<=-8. and top.z>=-13.:
		return _on_stair(flight.transform*top)
	var ramp=Plane(Vector3(0.,1.,LEVEL/RUN).normalized(),0.).intersects_ray(local,ray)
	if ramp!=null and absf(ramp.x)<1.9 and ramp.z<=0. and ramp.z>=-8.:
		return _on_stair(flight.transform*ramp)
	var floor_point=Plane(Vector3.UP,0.).intersects_ray(o,d)
	if floor_point!=null:return _floor(floor_point)
	return null


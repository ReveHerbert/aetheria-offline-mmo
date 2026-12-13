extends SceneTree
# Exercise the live rig and use only vertices referenced by the four leg meshes.
# The plane is at the navigation pivot. The player's profile is never read.
const Motion=preload("res://code/mount_motion.gd")
const Pose=preload("res://code/rider_pose.gd")
const Stature=preload("res://code/mount_stature.gd")
var g
var legend
var rider
var animator:AnimationPlayer
var feet:={}
var links:={}
var checks:=0
var failures:=[]
var samples:=0
var span:=Vector2(INF,-INF)
var tuck:={}

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,what:String):
	checks+=1
	if not ok and what not in failures:failures.append(what)

func _rig(id:int,level:int):
	g.mount_motion.reset()
	g.player.position=Vector3.ZERO
	g.player.rotation=Vector3.ZERO
	g.profile.mount=id
	g.profile.mount_sizes={str(id):level}
	g.riding=true
	g.rebuild_player()
	legend=g.mounted.get_node("Joint0/Joint1/Legend")
	legend.set_process(false)
	animator=g.mounted.get_node("Animator")
	animator.advance(0.)
	rider=g.player.get_node("Figure/RiderPose")
	feet.clear()
	links.clear()
	var split:bool=legend.has_node("hoof_lf")
	for part:MeshInstance3D in legend.find_children("hoof_*" if split else "leg_*","MeshInstance3D",true,false):
		var data:=part.mesh.surface_get_arrays(0)
		var used:=PackedByteArray()
		used.resize(data[Mesh.ARRAY_VERTEX].size())
		var foot:=PackedVector3Array()
		for i in data[Mesh.ARRAY_INDEX]:
			# Original rigs mount the toes directly on the leg.
			var p:Vector3=data[Mesh.ARRAY_VERTEX][i]
			if used[i]==0 and (split or p.y<-.50):
				used[i]=1
				foot.append(p)
		expect(foot.size()>100,"missing geometry")
		feet[part]=foot
		if split:
			var shin=legend._joints[str(part.name).replace("hoof_","shin_")]
			var leg=legend._joints[str(part.name).replace("hoof_","leg_")]
			links[leg]=shin
			links[shin]=part
	expect(feet.size()==4 and legend._id==id,"rig")
	expect(is_equal_approx(g.mounted.scale.x,Stature.scale_for(g.profile,id)),"scale")

func _step(dt:float,pace:float,yaw:float,accel:float):
	var gait:Dictionary=Motion.GAITS[0]
	var motion=g.mount_motion
	motion.speed=gait.speed*pace
	motion._pose(g,0,gait,gait.turn*yaw,gait.push*accel,dt)
	animator.advance(dt)
	g.player.get_node("Figure/Animator").advance(dt)
	legend._process(dt)
	var delta:float=rider.body.to_global(Pose.HIP).distance_to(rider.saddle.to_global(rider.seat))
	expect(delta<.00005,"saddle drift")
	for link:Node3D in links:
		var length:=link.basis.y.length()
		span.x=minf(span.x,length)
		span.y=maxf(span.y,length)
		var end:Node3D=links[link]
		var goal:Vector3=link.transform*(end.get_meta("rest")-link.get_meta("rest"))
		expect(goal.distance_to(end.position)<.00001,"articulation")
		expect(length>=.90 and length<=1.12,"limb stretch")

func _bottom(part:MeshInstance3D)->float:
	var t:=part.global_transform
	var up:=t.basis.transposed().y
	var lo:=INF
	for p:Vector3 in feet[part]:lo=minf(lo,up.dot(p))
	samples+=1
	return lo+t.origin.y

func _rest(id:int,level:int):
	var lo:=INF
	var hi:=-INF
	var dt:=animator.current_animation_length/48.
	for i in 48:
		_step(dt,0.,0.,0.)
		for part in feet:
			var y:=_bottom(part)
			expect(absf(y)<.001,"idle %s"%id)
			lo=minf(lo,y)
			hi=maxf(hi,y)
	print("IDLE ",id," ",level," mm=",Vector2(lo,hi)*1000.)

func _trot(level:int,pace:float,turn:float):
	var lo:=INF
	var hi:=-INF
	var air:=0
	var lifted:={}
	for i in 96:
		_step(1./60.,pace,turn,0.)
		var down:=0
		for part in feet:
			var y:=_bottom(part)
			expect(y>=-.001,"sunk hoof")
			if y<.002:
				# Check opposed pairs, not just any two ground contacts.
				var key:=str(part.name).right(2)
				down|=1<<["lf","rb","rf","lb"].find(key)
				expect(part.global_basis.y.normalized().y>.995,"sole tilt")
			if y>.04*pace:lifted[part]=true
			lo=minf(lo,y)
			hi=maxf(hi,y)
		if (down&3)!=3 and (down&12)!=12:air+=1
	expect(air==0,"missing diagonal support")
	expect(lifted.size()==4,"frozen hoof")
	print("TROT ",level," pace=",pace," turn=",turn," mm=",Vector2(lo,hi)*1000.," missing=",air)

func _landing(level:int,hz:int):
	var motion=g.mount_motion
	var dt:=1./hz
	var lo:=INF
	var hi:=-INF
	motion._up=true
	for i in 3*hz:
		if i==hz:
			motion._up=false
			motion._down=true
		var h:float=motion._height(g.player.position.y,dt,0.,0.,false)
		g.player.position.y=h
		_step(dt,.55,0.,0.)
		var low:=INF
		for part in feet:
			var y:=_bottom(part)
			low=minf(low,y)
			expect(y>-.001,"landing below ground")
			if h>2.:
				tuck[part.name]=minf(tuck.get(part.name,INF),y-h)
				expect(y>h,"legs did not fold")
		lo=minf(lo,low)
		hi=maxf(hi,low)
		if h==0. and i>hz:expect(low<.002,"late touchdown")
	expect(hi>4. and g.player.position.y==0.,"flight")
	print("FLIGHT ",level," ",hz," Hz lowest hoof [m]=",Vector2(lo,hi))
	motion.release_controls()

func _brake():
	# Live acceleration and braking while leaning into a turn. A toe must
	# not skate forward on the load-bearing half of the stroke.
	var previous:={}
	var last:={}
	var grounded:=0
	for i in 72:
		var phase:=minf(1.,minf(i/15.,(71-i)/11.))
		_step(1./60.,phase,1. if i<36 else -1.,1. if i<15 else -1.4 if i>=60 else 0.)
		for part in feet:
			var y:=_bottom(part)
			expect(y>=-.001,"braking below ground")
			if i in [0,71]:expect(absf(y)<.001,"return to rest")
			if i>16 and i<60 and y<.0005 and last[part]<.0005:
				grounded+=1
				expect(part.global_position.z<previous[part],"reversed support stroke")
			last[part]=y
			previous[part]=part.global_position.z
	expect(grounded>50,"support sample")

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	for id in [34,36]:
		for level in 3:
			_rig(id,level)
			_rest(id,level)
			if id==36:
				_trot(level,.42,0.)
				_trot(level,1.,0.)
				_trot(level,.87,1.)
				_trot(level,.87,-1.)
				_brake()
				_landing(level,[30,60,120][level])
	feet.clear()
	links.clear()
	print("LIMBS scale=",span," tuck=",tuck)
	print("HART samples=",samples," checks=",checks," errors=",failures)
	g.end_session(0 if failures.is_empty() else 1)

extends SceneTree
# Exercise the six rigs with deterministic animation steps. Never open a normal player profile.
var failures:=[]
var assertions:=0

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/treads-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,msg:String):
	assertions+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)

const Stride=preload("res://code/wizard_stride.gd")
const Gait=preload("res://code/wizard_gait.gd")
const Steps=preload("res://code/meridian_flight.gd")
var flight:Node3D
var actor:Node3D
var model:Node3D
var anim:AnimationPlayer
var boots:=[[],[]]
var contacts:=[0,0,0]
var cuts:=[0,0,0]
var double_air:=0
var depths:=[0.,0.,0.]
var fastest:=[0.,0.,0.]
var frames:=[0,0,0]
var prev:=[Vector3.INF,Vector3.INF]
var worst:=[[],[],[]]
var airborne:=0
var holds:=0

func rig(look:int):
	if actor:actor.free()
	actor=Node3D.new()
	root.add_child(actor)
	model=load("res://assets/wizard%d.scn"%look).instantiate()
	actor.add_child(model)
	anim=model.get_node("Animator")
	anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	anim.play("idle")
	boots=[[],[]]
	for j in 2:
		var mesh=model.get_node("Joint0/Joint1/Joint2/Joint3/Joint4/Joint%d/Joint%d"%[5+2*j,6+2*j])
		var sample:={}
		for i in mesh.mesh.get_surface_count():
			for v in mesh.mesh.surface_get_arrays(i)[0]:
				if v.y<-.331:sample[v.snapped(Vector3.ONE*.008)]=v
		boots[j]=sample.values()
		expect(boots[j].size()>30,"rigged boot")

func surface(x:float,d:float)->float:
	var limit:=sqrt(Steps.RUN*Steps.RUN-x*x)
	if d>=limit-.024:return Steps.RISE
	if d<0.:return 0.
	return floorf(d/Steps.TREAD)*Steps.STEP+(.09 if absf(x)<=Steps.WIDTH else .081)

func pose(dist:float,heading:float,step:Vector3,hz:float,angle:float=0.,x:=0.)->int:
	flight.rotation.y=angle
	actor.position=flight.transform*Vector3(x,clampf(dist*Steps.GRADE,0.,Steps.RISE),-dist)
	actor.rotation.y=angle+heading
	var before:=actor.transform
	Stride.track(model,flight.basis*step,1./hz,true,flight)
	anim.advance(1./hz)
	expect(before==actor.transform and model.position==Vector3.ZERO,"navigation")
	var gait=model.get_meta(&"footwork").gait
	var zone:=0 if dist<=.55 else (2 if dist>7.55 else 1)
	frames[zone]+=1
	var planted:=0
	for j in 2:
		var shin:Node3D=gait._joints[Gait.SHIN_L+j]
		var local:=flight.transform.affine_inverse()*shin.global_transform
		var sole:=local*Gait.SOLE
		if prev[j].is_finite():
			fastest[zone]=maxf(fastest[zone],prev[j].distance_to(sole)*hz)
		prev[j]=sole
		var gap:=INF
		for v:Vector3 in boots[j]:
			var p:=local*v
			gap=minf(gap,p.y-surface(p.x,-p.z))
		if gap<-.003:
			cuts[zone]+=1
			if gap<depths[zone]:
				depths[zone]=gap
				worst[zone]=[dist,heading,step,sole,j]
		if absf(gap)<.022:
			planted+=1
			contacts[zone]+=1
		expect(local.is_finite() and local.basis.determinant()>.58,"valid shin")
	if planted==0:double_air+=1
	return planted

func traverse(look:int,hz:float,speed:float,way:float):
	rig(look)
	prev=[Vector3.INF,Vector3.INF]
	var d:float=-.32 if way>0. else 8.86
	var delta:=way*speed/hz
	var yaw:=PI if way>0. else 0.
	for i in 12:pose(d,yaw,Vector3.ZERO,hz)
	while d>=-.32 and d<=8.86:
		d+=delta
		pose(d,yaw,Vector3(0.,Steps.GRADE,-1.)*delta,hz)
	for i in 16:pose(d,yaw,Vector3.ZERO,hz)

func carry(look:int,hz:float):
	rig(look)
	prev=[Vector3.INF,Vector3.INF]
	var yaw:=PI*look/3.
	for i in range(-20,int(3.2*hz)):
		var phi:=-PI*.5*smoothstep(0.,3.15,i/hz)
		var feet:=pose(3.92,yaw,Vector3.ZERO,hz,phi)
		if i<0:continue
		holds+=1
		if feet!=2:airborne+=1
	Stride.track(model,Vector3.ZERO,1./hz)
	var stride=model.get_meta(&"footwork")
	expect(stride.gait.stairs==null and not stride.gait._active,"release")

func _start():
	flight=Steps.new()
	root.add_child(flight)
	for look in 6:
		var hz:float=[30.,60.,120.][look%3]
		var speed:=1.8 if look<3 else 4.65
		for way in [-1.,1.]:traverse(look,hz,speed,way)
		carry(look,hz)
	print("STEPS frames=",frames," cuts=",cuts," min=",depths," contacts=",contacts," both air=",double_air," holds=",holds," missed=",airborne," max speed=",fastest)
	expect(cuts==[0,0,0],"toe crossed a riser")
	expect(airborne==0 and holds>=1300,"both feet on a moving tread")
	expect(contacts[1]>frames[1],"reliable support")
	expect(fastest[1]<14.,"tread discontinuity")
	if not failures.is_empty():print("worst=",worst)
	print("STAIR_SUPPORT checks=",assertions," failures=",failures)
	quit(0 if failures.is_empty() else 1)

extends SceneTree
# Exercise the six rigs with deterministic animation steps. Never open a normal player profile.
var failures:=[]
var assertions:=0

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/stance-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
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
var frames:=0
var outside:=[0,0,0]
var fastest:=0.
var bottom:=INF
var eye_lead:=0.
var waist_load:=0.

# Check the upper shaft, mid-calf and the lower cuff separately. The toe
# should emerge below the hem so never count a low toe as a collision.
func sample_leg(skirt:MeshInstance3D,tm:TriangleMesh,shin:Node3D,actor:Node3D):
	var pose:=skirt.global_transform.affine_inverse()*shin.global_transform
	for section in 3:
		for j in 8:
			var r:=.089-section*.006
			var p:=pose*Vector3(cos(j*PI*.25)*r,-section*.14,-.015+sin(j*PI*.25)*r)
			if p.y<.2:continue
			if not tm.intersect_segment(Vector3(0.,p.y,-.04),p).is_empty():
				outside[section]+=1
				break
	var sole:=shin.global_transform*Gait.SOLE-actor.position
	bottom=minf(bottom,sole.y)
	expect(shin.basis.determinant()>.72,"leg fold")
	expect(is_finite(sole.y) and sole.y>=-.002 and sole.y<.56,"foot height")

func sample(look:int,hz:float,fast:float):
	var actor:=Node3D.new()
	root.add_child(actor)
	var model:Node3D=load("res://assets/wizard%d.scn"%look).instantiate()
	actor.add_child(model)
	var anim:=model.get_node("Animator") as AnimationPlayer
	anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	anim.play("idle")
	var skirt:=model.get_node("Joint0/Joint1/Joint2/Joint3/Joint4/Joint9") as MeshInstance3D
	var tm:TriangleMesh=skirt.mesh.generate_triangle_mesh()
	var last:=Vector3.ZERO
	var push:=0.
	var brake:=0.
	var lead:=0.
	var load_peak:=0.
	for frame in range(-10,int(8.*hz)):
		var i:=floori(60.*frame/hz)
		var run:=i>=0 and i<58 or i>=87 and i<155 or i>=168 and i<207 or i>=241 and i<451
		var speed:=fast if run else 0.
		var dir:=Vector3.RIGHT if i<32 else Vector3.BACK if i<87 or i>=168 else Vector3.LEFT if i<120 else Vector3.RIGHT
		if i>=241 and i<345:dir=Vector3.BACK.rotated(Vector3.UP,(i-241)*PI/52.)
		if i>=345:dir=Vector3.FORWARD.rotated(Vector3.UP,PI*floori((i-345)/21.))
		actor.rotation.y=atan2(dir.x,dir.z) if i<87 or i>=345 else 0.
		var step:=dir*speed/hz
		actor.position+=step
		var base:=actor.transform
		Stride.track(model,step,1./hz)
		anim.advance(1./hz)
		expect(actor.transform==base and model.position==Vector3.ZERO,"navigation")
		if i<0:continue
		frames+=1
		var stride=model.get_meta(&"footwork")
		var gait=stride.gait
		var head:Node3D=gait._joints[Gait.HEAD]
		var neck:=head.global_position-actor.position
		var pelvis:Vector3=gait._joints[Gait.CHEST].global_transform*Gait.WAIST-actor.position
		expect(head.global_transform.is_finite() and stride.bound,"valid head")
		if i>1:fastest=maxf(fastest,last.distance_to(neck)*hz)
		last=neck
		if i<22:
			push=maxf(push,stride.drive.y)
			load_peak=maxf(load_peak,Gait.WAIST.y*1.1-pelvis.y)
		if i>=32 and i<=39:
			var face:=head.global_basis.z
			lead=maxf(lead,stride.visual_yaw-atan2(face.x,face.z))
		if i>=58 and i<74:brake=minf(brake,stride.drive.y)
		for k in 2:sample_leg(skirt,tm,gait._joints[Gait.SHIN_L+k],actor)
	eye_lead=maxf(eye_lead,lead)
	waist_load=maxf(waist_load,load_peak)
	expect(push>.2 and brake<-.2,"launch and braking")
	expect(lead>.17 and lead<.60,"eyes precede hips")
	# The relaxed walk has much less compression than a full run.
	var walking:=fast<2.
	expect(load_peak>(.015 if walking else .07) and load_peak<(.04 if walking else .12),"compress during launch")
	var stride=model.get_meta(&"footwork")
	expect(not stride.walking and stride.weight==0. and stride.lean.length()<.012,"release")
	Stride.track(model,Vector3.BACK*fast/hz,1./hz)
	actor.position=Vector3(10.,0.,5.)
	Stride.track(model,Vector3.ZERO,1./hz)
	expect(stride.carry==Vector3.ZERO and stride.lead==0. and stride.drive==Vector2.ZERO,"teleport")
	for i in 12:Stride.track(model,Vector3.LEFT*fast/hz,1./hz)
	stride.gait.air(.5)
	expect(model.rotation.is_finite() and stride.gait._active,"air")
	stride.gait.air(-1.)
	Stride.rest(model)
	anim.play("cast")
	anim.advance(.07)
	expect(not stride.gait._active and model.rotation==Vector3.ZERO and anim.speed_scale==1. and stride.drive==Vector2.ZERO,"cast released")
	var seat:=Node.new()
	seat.name="RiderPose"
	model.add_child(seat)
	Stride.track(model,Vector3.RIGHT*fast/hz,1./hz)
	expect(anim.current_animation=="cast" and not stride.gait._active,"saddle")
	actor.free()

func _start():
	for n in 12:
		var hz:float=[30.,60.,120.][n%3]
		var fast:float=[1.8,4.65,5.48,5.754][floori(n/3.)]
		sample(n%6,hz,fast)
	print("STANCE frames=",frames," clips=",outside," max neck velocity=",fastest," min sole=",bottom," lead=",eye_lead," compression=",waist_load)
	expect(outside==[0,0,0],"calf outside robe")
	expect(fastest<7.2,"reversal discontinuity")
	print("WEIGHT_TRANSFER checks=",assertions," failures=",failures)
	quit(0 if failures.is_empty() else 1)

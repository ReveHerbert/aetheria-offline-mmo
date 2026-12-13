extends SceneTree
# Exercise the six rigs with deterministic animation steps. Never open a normal player profile.
var failures:=[]
var assertions:=0

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/spring-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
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
var outside:=[0,0,0]

# Check the upper shaft, mid-calf and the lower cuff separately. The toe
# should emerge below the hem so never count a low toe as a collision.
func sample_leg(skirt:MeshInstance3D,tm:TriangleMesh,shin:Node3D,_actor:Node3D):
	var pose:=skirt.global_transform.affine_inverse()*shin.global_transform
	for section in 3:
		for j in 8:
			var r:=.089-section*.006
			var p:=pose*Vector3(cos(j*PI*.25)*r,-section*.14,-.015+sin(j*PI*.25)*r)
			if p.y<.2 or p.y>1.015:continue
			if not tm.intersect_segment(Vector3(0.,p.y,-.04),p).is_empty():
				outside[section]+=1
				break

var smallest:=INF
var min_det:=INF
var checks_done:=0
var slide:=0.
var sweep_feet:=0.
var crouch:=0.
var apex:=0.
var lean:=0.
var issues:={}
var lowest_at:=[]
var dy_min:=0.
var where:=""

func sample(look:int,hz:float,dir:Vector3,moving:bool,delay:float):
	var actor:=Node3D.new()
	root.add_child(actor)
	var model:Node3D=load("res://assets/wizard%d.scn"%look).instantiate()
	model.name="Figure"
	actor.add_child(model)
	var anim:=model.get_node("Animator") as AnimationPlayer
	anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	anim.play("idle")
	var skirt:=model.get_node("Joint0/Joint1/Joint2/Joint3/Joint4/Joint9") as MeshInstance3D
	var tm:TriangleMesh=skirt.mesh.generate_triangle_mesh()
	var proxy:=Quay.new()
	proxy.player=actor
	var leap=proxy.leap
	var impact:=[Vector3.INF,Vector3.INF]
	var takeoff:=roundi(delay*hz)
	var foot_clear:=0.
	var push:=0.
	var compress:=0.
	var cooldown:=0.
	var still_frames:=0
	for i in range(-12,int(1.7*hz)):
		if i==0 or i==takeoff:leap.hub.press(leap)
		var prev:=actor.position
		var active:bool=leap.hub.advance(proxy,1./hz,dir,true)
		if not active and moving and i>=takeoff:actor.position+=dir*4.65/hz
		var step:=actor.position-prev
		if i==ceili(.18*hz)-1:expect(actor.position.distance_to(dir*3.6)<.0002,"hub range")
		if i>=0:
			cooldown=maxf(0.,2.15-(i+1)/hz)
			expect(absf(leap.hub.cooldown-cooldown)<.00001,"cooldown")
		var before:=actor.global_transform
		Stride.track(model,step,1./hz)
		leap.tick(actor,1./hz)
		anim.advance(1./hz)
		var gait=model.get_meta(&"footwork").gait
		expect(actor.global_transform==before,"visual only")
		var phase:=clampf((i-takeoff+1.)/(.63*hz),0.,1.)
		expect(absf(leap.height-4.*1.14*phase*(1.-phase))<.00001 and absf(model.position.y-leap.height)<.00001,"flight")
		if i<0:continue
		checks_done+=1
		apex=maxf(apex,leap.height)
		var waist:Vector3=gait._joints[Gait.CHEST].global_transform*Gait.WAIST-model.global_position
		var shoulder:Vector3=gait._joints[Gait.CHEST].global_basis.y.normalized()
		if active and i<takeoff:push=maxf(push,shoulder.dot(dir))
		if phase>=1.:
			compress=maxf(compress,Gait.WAIST.y*1.1-waist.y)
		var kind:="dash" if active else ("air" if leap.height>0. else ("land" if phase>=1. else "stop"))
		var both:=INF
		for k in 2:
			var shin:Node3D=gait._joints[Gait.SHIN_L+k]
			var sole:=shin.global_transform*Gait.SOLE-actor.position
			if phase>=1. and not moving:
				if impact[k].is_finite():slide=maxf(slide,sole.slide(Vector3.UP).distance_to(impact[k]))
				else:impact[k]=sole.slide(Vector3.UP)
			smallest=minf(smallest,sole.y)
			if shin.global_basis.determinant()<min_det:
				min_det=shin.global_basis.determinant()
				lowest_at=[i,dir,hz,k]
			if gait._compression>.22:dy_min=minf(dy_min,sole.y)
			if i<takeoff:both=minf(both,sole.y)
			var old:=outside.duplicate()
			sample_leg(skirt,tm,shin,actor)
			for h in 3:
				if outside[h]!=old[h]:
					var label:=kind+str(h)
					issues[label]=issues.get(label,0)+1
					if where=="":where=str([look,hz,dir,i,k,kind,moving])
		if i<takeoff:foot_clear=maxf(foot_clear,both)
		if phase>=1. and not moving and not gait._active:still_frames+=1
	if delay>.25:
		if sweep_feet==0.:sweep_feet=foot_clear
		sweep_feet=minf(sweep_feet,foot_clear)
		lean=maxf(lean,push)
	if not moving:
		crouch=maxf(crouch,compress)
		expect(still_frames>hz*.1,"restored idle")
	expect(leap.height==0. and not leap._shade.visible,"end")
	leap.reset()
	actor.free()

func _start():
	for look in 6:
		var hz:float=[30.,60.,120.][look%3]
		for dir in [Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD]:
			sample(look,hz,dir,false,.4)
			sample(look,hz,dir,true,.09)
	print("TAKEOFF frames=",checks_done," min sole=",smallest," min det=",min_det," contact drift=",slide," dash=",sweep_feet," slope=",lean," compression=",crouch," apex=",apex)
	print("ISSUES ",issues," ",where," low=",lowest_at," compressed floor=",dy_min)
	expect(issues.is_empty(),"shin through robe")
	expect(dy_min>-.001 and min_det>.9,"impact contact and leg fold")
	expect(slide<.001 and sweep_feet>.08,"lift off and hold at rest")
	expect(lean>.32 and crouch>.13 and crouch<.20,"weight into stop")
	expect(apex>1.13 and apex<=1.14,"height")
	print("SPRING checks=",assertions," failures=",failures)
	quit(0 if failures.is_empty() else 1)

class Quay:
	var player:Node3D
	var aim_last:=Vector3.ZERO
	var walk_target=null
	var leap=preload("res://code/wizard_leap.gd").new()
	var gates:
		get:return self
	func on_stairs():return false
	func timeless():return true
	func walk_step(point):return point
	func sound(_kind,_loop,_vol):pass
	func face(node,dir):node.rotation.y=atan2(dir.x,dir.z)

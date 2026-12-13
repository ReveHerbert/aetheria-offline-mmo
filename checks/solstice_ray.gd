extends SceneTree
# CPU-only integration test, with no scene launch or profile calls.
const W=preload("res://code/world.gd")
const S=preload("res://code/stable_registry.gd")
const P=preload("res://code/mount_preview.gd")
const T=preload("res://code/transmog.gd")
const A=preload("res://code/mount_stature.gd")
const R=preload("res://code/rider_pose.gd")
const Wake=preload("res://code/spindrift.gd")
const Mark=preload("res://code/tack_crest.gd")
const Realm=preload("res://code/realm.gd")
var world
var checks:=0
var bad:=[]
var max_seat:=0.
var frame_count:=0
var seat_count:=0
var triangles:={}
func _initialize():
	if DisplayServer.get_name()!="headless" or not OS.get_user_data_dir().replace("\\","/").contains("/work/checks/cypress-"):
		quit(3)
		return
	call_deferred("_test")
func ok(flag:bool,key:String):
	checks+=1
	if not flag and not key in bad:
		bad.append(key)
		print("FAIL ",key)
func mount(id:int,style:int,sz:int):
	var m=world.instance("mount%d"%id)
	root.add_child(m)
	m.get_node("Animator").play("idle")
	m.get_node("Animator").advance(.0)
	T.dress_mount(m,id,{"mount":style})
	A.apply(m,{"mount_sizes":{str(id):sz}},id)
	return m
func export_mesh(legend,id:int):
	var parts:=[]
	var count:=0
	for k in legend._joints:
		var j:MeshInstance3D=legend._joints[k]
		var arrays:=j.mesh.surface_get_arrays(0)
		var xf:Transform3D=legend.global_transform.affine_inverse()*j.global_transform
		var verts:=PackedFloat32Array()
		var norms:=PackedFloat32Array()
		var cols:=PackedFloat32Array()
		var kinds:=PackedInt32Array()
		var nverts:int=arrays[Mesh.ARRAY_VERTEX].size()
		var inds:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		count+=inds.size()/3
		var good:=true
		for i in nverts:
			var v:Vector3=xf*arrays[Mesh.ARRAY_VERTEX][i]
			var n:Vector3=xf.basis*arrays[Mesh.ARRAY_NORMAL][i]
			if not v.is_finite() or not n.is_finite():good=false
			var c:Color=arrays[Mesh.ARRAY_COLOR][i]
			verts.append(v.x)
			verts.append(v.y)
			verts.append(v.z)
			norms.append(n.x)
			norms.append(n.y)
			norms.append(n.z)
			cols.append(c.r)
			cols.append(c.g)
			cols.append(c.b)
			cols.append(c.a)
			kinds.append(roundi(arrays[Mesh.ARRAY_TEX_UV2][i].x))
		for i in inds:
			if i<0 or i>=nverts:good=false
		ok(good and nverts>0 and inds.size()>0,"valid "+str(id)+" "+k)
		parts.append({"name":k,"v":verts,"n":norms,"c":cols,"i":inds,"k":kinds})
	triangles[id]=count
func framing(m,id:int,legend):
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.fov=30.
	var max_span:=Vector2.ZERO
	var low:=INF
	var high:=-INF
	var clip:=0
	var cloud:=PackedVector3Array()
	var tests:=0
	# All vertices and their transformations, including glass under nested wing joints.
	for k in legend._joints:
		var part:MeshInstance3D=legend._joints[k]
		var arr=part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var xf:Transform3D=part.global_transform
		for p in arr:
			var v:Vector3=xf*p
			if not v.is_finite():clip+=1
			low=minf(low,v.y)
			high=maxf(high,v.y)
			cloud.append(v)
	var size:=Vector2i(1260,690)
	for width in [820,1260,1680]:
		size.x=width
		P.place(cam,size,id,1.,m.scale.x)
		var t:=tan(deg_to_rad(cam.fov*.5))
		var h:float=t*width/size.y
		var view:=cam.global_transform.affine_inverse()
		for q in 24:
			var frame:=view*Transform3D(Basis(Vector3.UP,TAU*q/24.),Vector3.ZERO)
			var points:=frame*cloud
			var span:=Vector2.ZERO
			for p in points:
				span.x=maxf(span.x,absf(p.x)/(-p.z*h))
				span.y=maxf(span.y,absf(p.y)/(-p.z*t))
			if span.x>1. or span.y>1.:clip+=1
			max_span=max_span.max(span)
			frame_count+=1
			tests+=points.size()
	print("FRAME ",id," bounds=",low,"..",high," max=",max_span," vertices=",tests," clips=",clip)
	ok(clip==0,"framing "+str(id))
	cam.free()
func seat(m,id:int,legend,look:int):
	var actor:Node3D=world.instance("wizard%d"%look)
	root.add_child(actor)
	var performer:AnimationPlayer=actor.get_node("Animator")
	performer.play("idle")
	performer.advance(0.)
	var pose=R.new()
	pose.fit(actor,m,0)
	var a=m.get_node("Animator")
	var spume=Wake.new()
	m.add_child(spume)
	spume.rig(m,id)
	for frame in 24:
		var speed:float=frame/23.
		var flight:float=1.-absf(2.*speed-1.)
		var bank:=.23*sin(speed*TAU)
		legend.motion(speed,flight,bank,speed*TAU)
		legend._process(1./30.)
		m.rotation.z=bank
		a.advance(1./30.)
		performer.advance(1./30.)
		pose.motion(speed,bank)
		var dist:float=pose.body.to_global(R.HIP).distance_to(pose.saddle.to_global(pose.seat))
		max_seat=maxf(max_seat,dist)
		ok(dist<.00005,"seat "+str(id))
		ok(pose.head.global_position.is_finite() and pose.knees[0].global_position.is_finite(),"pose")
		seat_count+=1
		spume.sail(speed,flight,.1,speed*TAU,1./30.)
		for v in legend._joints.values():ok(v.global_transform.is_finite(),"transform")
	m.rotation.z=0.
	spume.free()
	actor.free()
func _test():
	world=W.new()
	root.add_child(world)
	var original_orphans:=Node.get_orphan_node_ids()
	var local=Realm.new()
	# Only the ownership function is needed. The test never enters Realm.
	# Attach its unparented helper nodes to it so free() releases them as well.
	for prop in local.get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var child=local.get(prop.name)
			if child is Node and child!=local and child.get_parent()==null:local.add_child(child)
	local.profile.stable_bonds={}
	for a in [S.NAMES,S.KEYS,S.RIG,S.UNLOCK_XP,S.PORTRAIT,P.FRAME,A.NATIVE,Wake.COAT,Mark.DYES]:
		ok(a.size()==37,"array size "+str(a.size()))
	ok(S.KEYS[32]=="ashen_jackal" and S.KEYS[30]=="pearlcoil","old IDs")
	for id in [35,36]:
		local.season.xp=S.UNLOCK_XP[id]-1
		ok(not local.owns("stable",id),"locked")
		local.season.xp+=1
		ok(local.owns("stable",id),"earned")
		local.season.xp=0
		local.profile.stable_bonds=S.sanitize({S.KEYS[id]:true})
		ok(local.owns("stable",id),"bond")
		local.profile.stable_bonds={}
		local.free_flight=true
		ok(local.owns("stable",id),"free")
		local.free_flight=false
		for style in 3:
			for sz in 3:
				var m=mount(id,style,sz)
				var legend=m.get_node("Joint0/Joint1/Legend")
				ok(legend._id==id and legend._joints.has("saddle"),"saddle")
				ok(m.get_meta("mount_id")==id and m.get_node("Joint0/Joint1/TideCrest").visible,"crest")
				if id==35:
					for k in ["sail_l","sail_r"]:
						ok(legend._joints.has(k),"sail "+k)
						if legend._joints.has(k):
							ok(legend._joints[k].material_override.shader.resource_path.ends_with("solstice_glass.gdshader"),"glass")
							ok(legend._joints[k].get_parent()==legend._joints[k.replace("sail","wing")],"rig")
				if style==0 and sz==1:
					export_mesh(legend,id)
					framing(m,id,legend)
				for look in 6:
					seat(m,id,legend,look)
				m.free()
	for id in range(5,35):
		var m=mount(id,0,1)
		var prior=m.get_node("Joint0/Joint1/Legend")
		ok(prior._id==id and prior._joints.size()>=2,"prior "+str(id))
		m.free()
	local.free()
	world.free()
	# Realm.new() also creates inactive UI panels held by helper objects.
	# It never enters the tree in this test, so release any remaining unattached nodes.
	for id in Node.get_orphan_node_ids():
		if id in original_orphans or not is_instance_id_valid(id):continue
		var obj:=instance_from_id(id)
		if obj is Node and obj.get_parent()==null:obj.free()
	print("RIG checks=",checks," triangles=",triangles," seats=",seat_count," max_seat_error=",max_seat," frames=",frame_count," errors=",bad)
	quit(0 if bad.is_empty() else 1)

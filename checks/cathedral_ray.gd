extends SceneTree
# Headless fixture only. Identity Rig 0 joints, Grand size, no root animation
# or GPU deformation. All heights are measured in metres above the test plane.
const Registry=preload("res://code/stable_registry.gd")
const Size=preload("res://code/mount_stature.gd")
const Legend=preload("res://code/legend_mount.gd")
var checks:=0
var errors:=[]
var mount_id:=0

func _initialize()->void:
	if DisplayServer.get_name()!="headless" or RenderingServer.get_rendering_device()!=null:
		quit(3)
		return
	call_deferred("_test")

func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		var message:="%d %s"%[mount_id,what]
		if message not in errors:errors.append(message)

func _test()->void:
	var rows:=[[33,"Cathedral Ray",3450,1.24],[34,"Fenwarden",3600,1.22]]
	if "--baseline" in OS.get_cmdline_user_args():rows=[[30,"Pearlcoil",450,1.27],[32,"Ashen Jackal",3300,1.20]]
	for list in [Registry.PORTRAIT,Registry.KEYS,Registry.RIG,Registry.UNLOCK_XP,Size.NATIVE]:
		check(list.size()==Registry.NAMES.size(),"parallel stable arrays")
		check(list.size()>rows.back()[0],"missing IDs")
	if errors.is_empty():
		for row in rows:
			mount_id=row[0]
			_exercise(mount_id,row)
	print("MOUNT QA checks=",checks," errors=",errors)
	quit(0 if errors.is_empty() else 1)

func _exercise(id:int,row:Array)->void:
	var key:String=Registry.KEYS[id]
	check(Registry.NAMES[id]==row[1] and Registry.RIG[id]==0 and Size.rise(id)==0.,"name and rig")
	check(Registry.UNLOCK_XP[id]==row[2] and not Registry.PORTRAIT[id].is_empty(),"XP and portrait")
	check(key!="" and Registry.KEYS.count(key)==1 and Registry.sanitize({key:true,"bad_key":true})=={key:true},"stable bond")
	check(Registry.sanitize({key:1}).is_empty(),"invalid bond")
	var fig:=Node3D.new()
	root.add_child(fig)
	var chest:=fig
	for label in ["Joint0","Joint1"]:
		var joint:=Node3D.new()
		joint.name=label
		chest.add_child(joint)
		chest=joint
	var original:=MeshInstance3D.new()
	chest.add_child(original)
	for choice in [0,2,1]:
		Size.apply(fig,{"mount_sizes":{str(id):choice}},id)
		check(is_equal_approx(fig.scale.x,[1.,row[3],float(row[3])+.1][choice]),"size %d"%choice)
	Legend.dress(fig,id,0)
	var legend:Variant=chest.get_node("Legend")
	legend.set_process(false)
	var meshes:=legend.find_children("*","MeshInstance3D",true,false) as Array
	var points:={}
	var triangles:=0
	var legs:=0
	for part:MeshInstance3D in meshes:
		var label:=str(part.name)
		if label.begins_with("leg_"):legs+=1
		if label.begins_with("sail_"):
			check(str(part.get_parent().name)==label.replace("sail_","wing_") and part.position.is_zero_approx(),"sail parent")
		check(part.mesh is ArrayMesh and part.mesh.get_surface_count()==1,"mesh "+label)
		var data:=part.mesh.surface_get_arrays(0)
		var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
		check(indices.size()>0 and indices.size()%3==0 and vertices.size()==data[Mesh.ARRAY_NORMAL].size(),"topology "+label)
		triangles+=indices.size()/3
		var used:=PackedByteArray()
		used.resize(vertices.size())
		for i in indices:
			if i<0 or i>=vertices.size():check(false,"index "+label)
			else:used[i]=1
		var active:=PackedVector3Array()
		for i in vertices.size():
			if not vertices[i].is_finite() or not data[Mesh.ARRAY_NORMAL][i].is_finite():check(false,"nonfinite "+label)
			if used[i]:active.append(vertices[i])
		points[part]=active
	check(not original.visible and legend.has_node("body") and legend.has_node("saddle") and legend.has_node("tail"),"dress")
	check(legs==(4 if id in [32,34] else 0),"legs")
	if id==34:check(legend.has_node("neck"),"antlers")
	for side in ["l","r"]:
		check(legend.has_node("wing_"+side)==(id!=34),"wing "+side)
		if id==33:check(legend.has_node("wing_"+side+"/sail_"+side),"stained glass "+side)
	for style in [1,2,0]:
		Legend.dress(fig,id,style)
		check(legend==chest.get_node("Legend") and meshes==legend.find_children("*","MeshInstance3D",true,false),"reuse")
		for part:MeshInstance3D in meshes:
			var paint:=part.material_override as ShaderMaterial
			check(paint!=null and paint.shader!=null and paint.get_shader_parameter("livery")==style,"paint "+str(part.name))
			if id==33 and str(part.name).begins_with("sail_"):
				check(paint.shader.resource_path.ends_with("cathedral_glass.gdshader"),"window material")
	print("MOUNT ",id," ",row[1]," XP=",row[2]," scale=",fig.scale.x," parts=",meshes.size()," tris=",triangles)
	for mode in ["idle","walk","flight","glide","land"]:_sample(fig,legend,points,mode)
	fig.free()

func _sample(fig:Node3D,legend:Variant,points:Dictionary,mode:String)->void:
	var air:=mode in ["flight","glide"]
	var still:=mode in ["idle","land"]
	fig.position.y=1.8 if air else 0.
	legend.glide=float(mode=="glide")
	legend.settle_aloft(float(air))
	var lowest:={}
	var start:={}
	for frame in (1 if still else 24):
		var phase:=TAU*frame/24.
		legend.motion(0. if still else 1.,float(air),.08*sin(phase) if air else 0.,phase)
		legend._process(0. if still else 1./16.)
		for part:MeshInstance3D in points:
			var t:=part.global_transform
			check(t.is_finite() and t.basis.determinant()>0.,mode+" transform "+str(part.name))
			var axis:=t.basis.transposed().y
			var low:=INF
			var vertices:PackedVector3Array=points[part]
			for v in vertices:low=minf(low,axis.dot(v))
			low+=t.origin.y
			var label:=str(part.name)
			if frame==0:start[part]=t
			elif frame==23 and (label.begins_with("wing_") or label.begins_with("sail_") or label.begins_with("leg_") or label=="neck"):
				check(not t.is_equal_approx(start[part]),mode+" frozen "+label)
			lowest[label]=minf(lowest.get(label,INF),low)
			check(is_finite(low) and low>=(-.001 if mount_id>=33 else -.03),mode+" below floor "+label)
			if still and label.begins_with("leg_"):check(low<.03,mode+" floating "+label)
	print("  ",mode," min Y ",lowest)

extends SceneTree
const World=preload("res://code/world.gd")
const Identity=preload("res://code/enemy_identity.gd")
const Citizens=preload("res://code/npc_regalia.gd")
const Ossuary=preload("res://code/ossuary_warden.gd")
const Title=preload("res://art/cinzel.ttf")
var checks:=0
var errors:=[]
func _initialize():
	if DisplayServer.get_name()!="headless" or RenderingServer.get_rendering_device()!=null or not OS.get_environment("APPDATA").replace("\\","/").contains("/work/checks/beastnames-"):
		quit(8)
		return
	call_deferred("go")

func test(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		if errors.size()<8:print("FAIL ",msg)
		errors.append(msg)

func go():
	var world:=World.new()
	var known:={}
	var names:={}
	for house in Citizens.HOUSES:
		for person in house:known[person]=true
	for site in range(21):
		for leg in range(3):
			for index in range(16):
				var who:=Identity.first_name(site,leg,index)
				test(who.length() in range(3,8),"length "+who)
				test(not names.has(who),"duplicate "+who)
				test(not known.has(who),"npc overlap "+who)
				names[who]=true
	var top_width:=0.
	var max_tri:=0
	var unique:={}
	var fresh:=0
	var cached:=0
	for kind in "CJSWD":
		var fig:Node3D=world.instance("beast"+kind)
		root.add_child(fig)
		if kind=="C":Ossuary.fit(fig,3)
		var body:=fig.get_node("Joint0/Joint1")
		var parts:=fig.find_children("*","MeshInstance3D",true,false)
		var original:={}
		for p in parts:original[p]=[p.mesh,p.global_transform,p.mesh.get_surface_count(),p.get_active_material(0)]
		var actor:={"figure":fig,"tag":"Sentinel","kind":kind,"boss":true,"reinforcement":false,"pick_meshes":parts,"hp":42.}
		Identity.dress(actor,0,2,0)
		test(actor.tag=="Sentinel" and not actor.has("first_name") and not fig.find_child("TideCrest",true,false),"boss")
		actor.boss=false
		for bound in [true,false]:
			actor.reinforcement=bound
			for index in range(32):
				var now:=Time.get_ticks_usec()
				Identity.dress(actor,6,2,index)
				if index<16:fresh+=Time.get_ticks_usec()-now
				else:cached+=Time.get_ticks_usec()-now
				test(actor.tag.begins_with("Bound ")==bound,"guard prefix")
				test(actor.tag.ends_with(Identity.TYPES[kind]),"species")
				test(actor.first_name==Identity.first_name(6,2,index),"label")
				top_width=maxf(top_width,Title.get_string_size(actor.tag,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+30.)
				test(actor.hp==42.,"stats")
				var item:=body.find_child("TideCrest",true,false) as MeshInstance3D
				test(item!=null,"missing "+kind)
				if item==null:continue
				test(item not in actor.pick_meshes,"selection")
				var parent:=item.get_parent() as MeshInstance3D
				test(parent.is_visible_in_tree(),"hidden parent "+kind)
				test(parent.get_aabb().intersects(item.transform*item.get_aabb()),"bounds "+kind)
				var data:=item.mesh.surface_get_arrays(0)
				var triangles:int=data[Mesh.ARRAY_INDEX].size()/3
				max_tri=maxi(max_tri,triangles)
				test(triangles>=20 and triangles<550,"size")
				var pattern:=hash([kind,bound,parent.name,item.basis,data[Mesh.ARRAY_VERTEX],data[Mesh.ARRAY_COLOR]])
				test(not unique.has(pattern),"same "+kind+str(index))
				unique[pattern]=true
				for v in data[Mesh.ARRAY_VERTEX]:test(v.is_finite(),"vertex")
				for n in data[Mesh.ARRAY_NORMAL]:test(n.is_finite(),"normal")
				Identity.dress(actor,6,2,index)
				test(body.find_children("TideCrest","MeshInstance3D",true,false).size()==1,"repeat")
				item.free()
		for part in parts:test(original[part]==[part.mesh,part.global_transform,part.mesh.get_surface_count(),part.get_active_material(0)],"source changed")
		fig.free()
	world.free()
	test(Identity._carvings.size()==160,"cache")
	print("Enemy checks ",checks," errors ",errors.size()," distinct templates ",unique.size()," unique names ",names.size()," max tris ",max_tri," max plate width ",top_width," cold us ",fresh/160," warm us ",cached/160)
	quit(1 if errors.size()>0 else 0)

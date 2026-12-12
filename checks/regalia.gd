extends SceneTree
const Dress=preload("res://code/npc_regalia.gd")
const Tailor=preload("res://code/churchwarden.gd")
const Body:=^"Joint0/Joint1/Joint2"
var checks:=0
var errors:=[]
func _initialize()->void:
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or RenderingServer.get_rendering_device()!=null or not home.contains("/work/checks/regalia-") or OS.get_environment("APPDATA")!=OS.get_environment("LOCALAPPDATA") or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(8)
		return
	call_deferred("go")

func test(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		if errors.size()<5:print("FAIL ",msg)
		errors.append(msg)

func go():
	var looks:=[]
	var tags:={}
	var kit:={}
	var fresh:=0
	var cached:=0
	var triangles:=0
	var max_tri:=0
	var dye_keys:={}
	for look in 6:
		var model=load("res://assets/wizard%d.scn"%look)
		var actor:Node3D=model.instantiate()
		Tailor.fit(actor,look)
		var control:Node3D=model.instantiate()
		Tailor.fit(control,look)
		looks.append(actor)
		looks.append(control)
		for family in Dress.HOUSES:
			for tag in family:
				tags[tag]=true
				var before:=Time.get_ticks_usec()
				Dress.dress(actor,look,tag)
				if not look:fresh+=Time.get_ticks_usec()-before
				else:cached+=Time.get_ticks_usec()-before
				var body:=actor.get_node(Body)
				test(body.has_node("HouseMantle"),"no ornament")
				var mantle:=body.get_node("HouseMantle") as MeshInstance3D
				if not mantle:continue
				test(mantle.mesh.get_surface_count()==1,"surfaces")
				test(not control.get_node(Body).has_node("HouseMantle"),"ornament leaked")
				if not look:
					var data:=mantle.mesh.surface_get_arrays(0)
					var count:int=data[Mesh.ARRAY_INDEX].size()/3
					test(count>90 and count<2000,"size "+str(count))
					max_tri=maxi(max_tri,count)
					triangles+=count
					for vertex in data[Mesh.ARRAY_VERTEX]:
						test(vertex.is_finite() and vertex.y>1.17 and vertex.y<2.1 and absf(vertex.x)<.93,"bounds "+str(vertex))
					for normal in data[Mesh.ARRAY_NORMAL]:
						test(normal.is_finite(),"normal")
					var key:=hash(data[Mesh.ARRAY_VERTEX])
					test(not kit.has(key),"duplicate "+tag)
					kit[key]=tag
				test(mantle.mesh==Dress.pieces[tag],"mesh cache")
				var dyed:=0
				for part:MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
					if not part.mesh:continue
					for slot in part.mesh.get_surface_count():
						var cloth:=part.get_active_material(slot) as ShaderMaterial
						if not cloth or cloth.shader!=Dress.embroidery:continue
						var plain:=control.get_node(actor.get_path_to(part)).get_active_material(slot) as ShaderMaterial
						test(plain.shader==Dress.Robe and plain!=cloth,"figure leaked")
						for param in ["weave","brocade","surface_kind","wearer"]:
							test(plain.get_shader_parameter(param)==cloth.get_shader_parameter(param),"param "+param)
						dye_keys[cloth.get_shader_parameter("house_dye")]=true
						dyed+=1
				test(dyed>0,"undyed "+tag)
		var size:=actor.get_node(Body).get_child_count()
		Dress.dress(actor,look,"Aveline")
		Dress.dress(actor,look,"Aveline")
		test(size==actor.get_node(Body).get_child_count(),"node growth")
	test(tags.size()==66 and kit.size()==66 and dye_keys.size()==66,"count")
	test(Dress.embroidery.code.contains("house_dye*"),"dye enabled")
	var params:=Dress.embroidery.get_shader_uniform_list()
	test(params.any(func(d):return d.name=="house_dye"),"shader")
	test(Dress.pieces.size()==66,"cache")
	print("Regalia checks ",checks," errors ",errors.size()," unique ",kit.size()," dyes ",dye_keys.size()," decor tris avg ",triangles/66," max ",max_tri," fresh us ",fresh/66," repeat us ",cached/330)
	for model in looks:model.free()
	quit(0 if errors.is_empty() else 1)

extends "meridian_lens.gd"

const Light=preload("res://code/gloaming.gd")
const Foliage=preload("res://code/brine_fern.gd")
var visited:=0
var budget:=0
var blooms:=0

func light(cam:Camera3D):
	var lamps:=cam.find_children("*","DirectionalLight3D",false,false)
	check(lamps.size()==2,"duplicate or missing camera lighting")
	for lamp in lamps:
		check(lamp.light_volumetric_fog_energy==0. and not lamp.shadow_enabled,"no fog or extra shadows")
		check((lamp.light_cull_mask&1)==0 and (lamp.light_cull_mask&Light.PLAYER)!=0,"surface mask")
		check(lamp.sky_mode==DirectionalLight3D.SKY_MODE_LIGHT_ONLY,"sky unaffected")

func garden(area:Node):
	var beds:=area.find_children("SwardSaltFern*","MultiMeshInstance3D",true,false)
	check(beds.size()==1,"one batch in "+str(area.name)+" "+str(beds.size()))
	visited+=1
	for bed:MultiMeshInstance3D in beds:
		check(bed.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no shadow draw")
		var mm:=bed.multimesh
		check(mm.instance_count>0 and mm.mesh.get_surface_count()==1,"one active material")
		var tris:=int(mm.mesh.surface_get_array_len(0)/3.)
		budget=maxi(budget,tris*mm.instance_count)
		check(tris*mm.instance_count<=65000,"triangle budget")
		check(Foliage.cuts.values().has(mm.mesh),"share mesh")
		blooms+=mm.instance_count

# Dummy RenderingServer returns identity for MultiMesh. Check before upload.
class Row extends Foliage:
	func _plant(_host:Node3D,_palette:int)->void:
		pass

func placements():
	for kind in 6:
		var row:=Row.new()
		match kind:
			0:row.college(null)
			1:row.court(null,14)
			2:row.isle(null,[Vector3(0.,0.,1.5)],1.,1.,1.)
			3:row.sluices(null,preload("res://code/twin_beacons.gd").CHANNELS)
			4:row.court(null,9)
			5:row.court(null,0)
		check(row._instances.size()>0,"nonempty")
		for tr:Transform3D in row._instances:
			check(tr.is_finite() and tr.basis.determinant()>0.,"plant transform")
			check(tr.origin.y>0. and tr.origin.y<.03,"ground")

func appearance():
	var light_count:int=g.player.find_children("TravelLight","OmniLight3D",true,false).size()
	check(light_count==(0 if is_instance_valid(g.mounted) else 1),"lantern duplicates")
	check(has_layer(g.player.get_node("Figure"),Light.PLAYER),"player")
	if is_instance_valid(g.mounted):check(has_layer(g.mounted,Light.PLAYER),"mount")

func has_layer(node:Node,mask:int)->bool:
	for mesh:GeometryInstance3D in node.find_children("*","GeometryInstance3D",true,false):
		if mesh.layers & mask and mesh.layers & 1:return true
	return false

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	g.set_camera_view(false)
	placements()
	garden(g.world.stage)
	light(g.world.camera)
	for i in 4:
		appearance()
		g.toggle_mount()
		await process_frame
	for i in [2,3,5,222]:
		g.quick_arena(i)
		await process_frame
		garden(g.world.stage)
		appearance()
		g.arena.leave()
		await process_frame
	g.arena_lobby()
	g.arena.battleground(true)
	await process_frame
	garden(g.world.stage)
	appearance()
	g.arena.leave()
	await process_frame
	for site in [0,2,9,14,17]:
		g.direct_mode=true
		g.join(site,false,site==14)
		await process_frame
		garden(g.world.stage)
		appearance()
		check(has_layer(g.enemies[0].figure,Light.BEAST),"boss "+str(site))
		for a in g.companions:check(not has_layer(a.node,Light.PLAYER|Light.BEAST),"crew layer leaked")
		for i in range(1,g.enemies.size()):
			check(not has_layer(g.enemies[i].node,Light.BEAST),"guard layer leaked")
		g.set_camera_view(true)
		light(g.world.camera)
		g.set_camera_view(false)
		g.city()
		await process_frame
		garden(g.world.stage)
	var table=load("res://code/twin_lights.gd").open(g)
	if table:
		await process_frame
		table.choice=3
		table._begin()
		for i in 10:await process_frame
		var stage=table.ocean
		light(stage.camera)
		garden(stage.chart)
		stage.update_view(.01,.0)
		check(has_layer(stage.bodies[stage.board.player.id],Light.PLAYER),"wyvern")
		table.exit_mode()
		await process_frame
	else:check(false,"missing twin")
	check(Foliage.cuts.size()==3,"all habitats")
	print("GLOAMING beds=",visited," plants=",blooms," maxTris=",budget," checks=",checks," errors=",bad.size())
	g.end_session(0 if bad.is_empty() else 1)

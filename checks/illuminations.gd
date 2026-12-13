extends SceneTree

const Art=preload("res://code/spell_art.gd")
const Schools=preload("res://code/wizard_schools.gd")
const Aegis=preload("res://code/healer_aegis.gd")
const ArenaView=preload("res://code/arena_view.gd")
var g
var checks:=0
var fail:=0
var stamps:={}

func verify(test:bool,where:String):
	checks+=1
	if test:return
	if fail<8:print("FAIL ",where)
	fail+=1

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")

func select(f:int)->void:
	if f>=12:g.schools.choose_class(f-11)
	else:
		g.schools.choose(mini(f,6))
		if f>=6:g.schools.select_path(f-6)
	g.hud.refresh(.1)

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	var arena:=ArenaView.new()
	for f in 17:
		select(f)
		var school:int=g.profile.school
		var path:int=g.profile.healing_path
		var aspect:int=g.profile.aspect
		if f>=12:verify(Schools.ASPECT_SCHOOLS[f-11]==school,"school")
		for i in 5:
			var ic:=Art.icon(school,i+1,path,aspect)
			var pos:="%d/%d"%[f,i]
			verify(ic is AtlasTexture,"atlas "+pos)
			if not ic is AtlasTexture:continue
			var stamp:=ic as AtlasTexture
			var cell:=Rect2(120*i+4,120*(f%4 if f<12 else f-12)+4,112,112)
			verify(stamp.region==cell and stamp.filter_clip,"crop "+pos)
			verify(stamp.atlas.resource_path==Art.PAGES[mini(f>>2,3)],"page "+pos)
			verify(not stamps.has(ic.get_instance_id()),"duplicate "+pos)
			stamps[ic.get_instance_id()]=true
			verify(Art.icon(school,i+1,path,aspect)==ic,"cache "+pos)
			verify(g.hud.harbor_dock.spell_keys[i].art==ic,"town "+pos)
			verify(arena._preview_icon(school,path,i+1,aspect)==ic,"lobby "+pos)
			verify(arena._ability_icon({"school":school,"fallen_path":path,"aspect":aspect},i+1)==ic,"arena "+pos)
		for slot in [6,7]:
			verify(not Art.icon(school,slot,path,aspect) is AtlasTexture,"utility")
	arena.free()
	verify(stamps.size()==85 and Art._pages.size()==4,"85 stamps, 4 atlases")
	for id in 6:
		var mesh:=Aegis._forge(id)
		var m:=mesh.surface_get_material(0) as StandardMaterial3D
		var slot:=Art.icon(6,4,id) as AtlasTexture
		if slot==null:
			verify(false,"enamel "+str(id))
			continue
		verify(m.albedo_texture==slot.atlas,"shader source")
		for p in mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]:
			var sample_uv:Vector2=p*Vector2(m.uv1_scale.x,m.uv1_scale.y)+Vector2(m.uv1_offset.x,m.uv1_offset.y)
			var pixel:=sample_uv*slot.atlas.get_size()
			verify(slot.region.has_point(pixel) and pixel.distance_to(slot.region.position+p*slot.region.size)<.001,"shield patch "+str(id))
	g.direct_mode=true
	g.join(9,false)
	for i in 4:await process_frame
	for f in [6,9,10,8,7,11,0,12,1,13,14,2,16,5,15,4,3,6]:
		select(f)
		await process_frame
		for i in 5:
			var ic:=Art.icon(g.profile.school,i+1,g.profile.healing_path,g.profile.aspect)
			var button=g.hud.fight_hud.spells[i]
			verify(button.art==ic and button.region.size==ic.get_size(),"combat "+str([f,i]))
	g.city()
	await process_frame
	print("ILLUMINATIONS checks=",checks," atlas entries=",stamps.size()," failures=",fail)
	g.end_session(0 if fail==0 else 1)

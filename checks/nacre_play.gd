extends SceneTree
var g
var home:String
var visual:=false
var checked:=0
var failures:=[]
func _initialize():
	home=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	var profile:=ProjectSettings.globalize_path("user://").replace("\\","/").simplify_path()
	if not (home.contains("/work/checks/cypress-") or home.contains("/work/v7/light/nacre")) or not profile.begins_with(home+"/") or not "--tide-check" in OS.get_cmdline_user_args():
		quit(3)
		return
	visual=DisplayServer.get_name()!="headless"
	if visual:
		root.set_flag(Window.FLAG_NO_FOCUS,true)
		root.position=Vector2i(-7300,-7300)
		root.size=Vector2i(1440,810)
	call_deferred("_run")

func test(result:bool,label:String):
	checked+=1
	if not result:
		print("FAIL ",label)
		failures.append(label)
func snap(tag:String):
	for f in (6 if visual else 2):await process_frame
	if not visual:return
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	test(img.save_png(home.path_join(tag+".png"))==OK,tag)
	img.resize(816,459,Image.INTERPOLATE_LANCZOS)
	img.save_png(home.path_join(tag+"-s.png"))
	print("FRAME ",tag)
func key(k:Key):
	for down in [true,false]:
		var ev:=InputEventKey.new()
		ev.keycode=k
		ev.physical_keycode=k
		ev.pressed=down
		root.push_input(ev,true)
func _run():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if OS.get_environment("MODE_LEDGER_RELOAD")=="1":
		test(g.profile.nacre_skin==2 and g.profile.nacrewing and g.nacre_body.active(),"wyvern saved")
		test(g.profile.wizard_school==4,"wizard school saved")
		var cfg:=ConfigFile.new()
		test(cfg.load(g.save_path)==OK and cfg.get_value("wizard","school")==4,"previous versions open as wizard")
		var expected:=FileAccess.get_file_as_string(home.path_join("earned.txt"))
		test(expected.is_valid_int() and expected.to_int()>=225 and g.season.xp==expected.to_int(),"exact XP saved")
		g.set_nacrewing(false,2)
		test(g.profile.school==4 and not g.nacre_body.active(),"wizard restored")
		_finish()
		return
	test(not g.profile.nacrewing and not g.nacre_body.active(),"wizard by default")
	g.set_camera_view(false)
	key(KEY_F9)
	key(KEY_1)
	key(KEY_ENTER)
	test(g.profile.nacrewing and g.nacre_body.active(),"opt in")
	for i in 5:
		var icon=load("res://code/nacre_icons.gd").icon(i+1)
		test(icon!=null and icon.get_width()>=112,"imported spell art")
	for i in 4:g._physics_process(.0166)
	test(g.schools.book(g.profile.school)[2].title=="Splinter Comet","book")
	test(g.world.diagonal,"angled camera")
	test(g.world.view_direction(Vector3.RIGHT).dot(g.world.camera.global_basis.x)>.98,"screen right controls")
	await snap("quay")
	key(KEY_F9)
	test(g.nacre_choice.active and g.hud.page=="nacre","F9 opens")
	for i in 3:
		key([KEY_1,KEY_2,KEY_3][i])
		test(g.nacre_choice._body.skin_id==i and g.profile.nacre_skin==0,"preview %d"%i)
		await snap(["stormglass","sunken","orchid"][i])
	key(KEY_ESCAPE)
	test(g.hud.page=="" and g.profile.nacre_skin==0,"cancel")
	key(KEY_F9)
	key(KEY_0)
	key(KEY_ENTER)
	test(not g.profile.nacrewing and not g.nacre_body.active(),"switch to wizard")
	g.schools.choose(4)
	key(KEY_F9)
	key(KEY_3)
	var path:String=g.save_path
	g.save_path=home.path_join("missing/lysmer.cfg")
	key(KEY_ENTER)
	test(g.nacre_choice.active and g.nacre_choice._failed,"stay on preview when write fails")
	test(not g.profile.nacrewing and g.profile.nacre_skin==0 and g.profile.school==4 and not g.nacre_body.active(),"write rollback")
	g.save_path=path
	key(KEY_ENTER)
	test(g.profile.nacre_skin==2 and g.nacre_body.active() and g.profile.school==1,"wear Night Orchid")
	g.toggle_mount()
	test(not g.nacre_body.active() and g.riding,"mount")
	g.toggle_mount()
	test(g.nacre_body.active() and not g.riding,"dismount")
	key(KEY_I)
	await process_frame
	var journal=g.hud.modal.find_child("ExpeditionJournal",true,false)
	journal._choose_role(false)
	test(g.profile.nacrewing,"journal keeps active wyvern")
	journal._choose_role(true)
	test(g.profile.school==g.schools.HEALER and not g.profile.nacrewing,"journal healer")
	journal._choose_role(false)
	test(g.profile.nacrewing and g.nacre_body.active(),"journal restores wyvern")
	await snap("journal")
	for id in ["CardDuel","CastawayTable","TwinLights"]:
		var btn:Button=journal.find_child(id,true,false)
		btn.pressed.emit()
		await process_frame
		var table=g.get_node("TableMatch")
		if id=="CardDuel":
			test(table.duel.nacrewing,"Arcana")
			await snap("arcana")
		elif id=="CastawayTable":
			test(table.nacrewing and table.board.friendly[1]==6,"Castaway crew")
			await snap("castaway")
		else:
			test(table.choice==3,"Twin Lights preselection")
			table._launch()
			table.set_process(false)
			var b=table.board
			test(b.fighter==3 and table.ocean.skin_id==2,"lane fighter")
			b.move_to(Vector2.ZERO)
			for i in 144:
				b.advance()
				if i%6==0:
					table.ocean.update_view(.2,.8)
					table._collect()
			table.ocean.update_view(.12,1.)
			table.marks.queue_redraw()
			await snap("twin")
			table.exit_mode()
		if id!="TwinLights":key(KEY_ESCAPE)
		for i in 3:await process_frame
		test(not g.has_node("TableMatch") and not paused,"return from "+id)
	key(KEY_I)
	await process_frame
	key(KEY_T)
	await snap("schools")
	key(KEY_ESCAPE)
	await process_frame
	var a=g.arena
	a.open()
	await snap("lobby")
	a.start()
	test(a.state=="battle" and g.nacre_body.active(),"arena")
	var hero=a.units[0]
	test(hero.cd[5]==7. and not a._cast(0,5,a.size_mode),"arena opening lock")
	a._advance(0,7.01)
	hero.node.position=Vector3(0,0,1.8)
	var enemy=a.units[a.size_mode]
	enemy.node.position=Vector3(0,0,-1.)
	enemy.immune=0.
	a.target=a.size_mode
	var before:float=enemy.hp
	for slot in [1,2,3,4,5]:
		if slot==4:hero.hp=a.VITALITY*.45
		test(a._cast(0,slot,a.target),"arena cast %d"%slot)
		if slot==4:
			before=hero.hp
			a._hurt(enemy,hero,60.)
			test(hero.hp==before and g.nacre_spells.protected_ally(hero),"arena protection")
	test(g.nacre_spells.flying and enemy.hp<a.VITALITY,"arena flight and damage")
	a._camera()
	g.nacre_spells.tick_pvp(a,.23)
	await snap("arena")
	g.nacre_spells.tick_pvp(a,4.1)
	test(not g.nacre_spells.flying and not g.nacre_spells.protected_ally(hero),"arena expiry")
	a.leave()
	a.battleground(true)
	test(a.units.size()==20 and g.nacre_body.active(),"10v10")
	for i in 100:a.tick(1./60.)
	await snap("strait")
	a.leave()
	g.direct_mode=true
	for site in [0,g.SeaRoutes.RAIDS[0],13,16,20] if visual else [0,g.SeaRoutes.RAIDS[0]]:
		g.join(site,false,site==13)
		test(not g.town and g.nacre_body.active() and not g.enemies.is_empty(),"PvE %d"%site)
		var foe=g.enemies[0]
		g.selected_enemy=foe
		var health:float=foe.hp
		g.hp=g.armour*.42
		g.mana=100.
		g.charge=100.
		for slot in [1,2,3,4,5]:
			g.cast(slot)
			test(g.cooldowns[slot]>0.,"PvE %d slot %d"%[site,slot])
		before=g.hp
		g.damage_player(60.)
		test(g.hp==before and g.nacre_spells.protected_ally({}),"PvE protection")
		test(g.nacre_spells.flying and foe.hp<health,"PvE flight and damage")
		g.nacre_spells.tick_pve(g,.27)
		g.world.follow(g.player.position,0.,false)
		g.hud.refresh(.1)
		await snap("dungeon" if site==0 else "raid" if site==10 else "chapter%d"%site)
		g.nacre_spells.tick_pve(g,4.1)
		test(not g.nacre_spells.flying and g.hp>before,"PvE heal and expiry")
		g.city()
		test(not g.nacre_spells.protected_ally({}),"reset")
	var previous:int=g.season.xp
	g.season.award(201)
	test(g.season.xp==previous,"invalid XP ignored")
	var gain:int=g.season.expedition_xp(g.SeaRoutes.RAIDS[0],false)
	g.season.award(gain)
	test(gain==225 and g.season.xp==previous+gain,"raid XP earned")
	var expected_file:=FileAccess.open(home.path_join("earned.txt"),FileAccess.WRITE)
	expected_file.store_string(str(previous+gain))
	expected_file.close()
	test(g.save()==OK,"save")
	_finish()
func _finish():
	print("NACRE PLAY checks=",checked," failures=",failures)
	await g.end_session(0 if failures.is_empty() else 1)
	print("NACRE termination requested")

func _finalize():
	print("NACRE finalized")

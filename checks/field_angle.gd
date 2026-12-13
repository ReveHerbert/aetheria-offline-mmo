extends SceneTree
# Cold/reload test for both field lenses, all pad modes, and shooting in the
# side game. A fresh --study profile lives in an isolated application folder.
var g
var n:=0
var bad:=[]
func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--study"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")
func expect(ok:bool,msg:String):
	n+=1
	if not ok:
		if bad.size()<12:print("FAIL ",msg)
		bad.append(msg)

func _start():
	var cold:=OS.get_environment("MODE_LEDGER_RELOAD")=="1"
	var path:="user://lysmer.cfg"
	var cfg:=ConfigFile.new()
	if not cold:
		if FileAccess.file_exists(path):quit(3);return
		cfg.set_value("wizard","three_quarter","bad value")
		expect(cfg.save(path)==OK,"fixture")
	elif not FileAccess.file_exists(path):quit(3);return
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	var w=g.world
	expect(not g.free_flight and not g.QA and not w.mmo,"existing profile")
	expect(w.diagonal==(not cold) and g.profile.three_quarter==(not cold),"load mode")
	g.hud.open("settings")
	await process_frame
	var menu=g.hud.modal.find_child("GraphicsMenu",true,false)
	var select=menu.angle
	expect(select.selected==int(cold),"reading")
	g.save_path="user://missing-dir/lens.cfg"
	select.item_selected.emit(1-int(cold))
	expect(w.diagonal==(not cold) and menu.angle_failed and select.selected==int(cold),"refusal restores setting")
	g.save_path=path
	for width in [1080,1440,1920]:
		root.size=Vector2i(width,810)
		await process_frame
		await process_frame
		expect(root.get_visible_rect().encloses(g.hud.modal.get_global_rect().grow(4.)),"graphics fit "+str(width))
		expect(g.hud.modal.get_global_rect().encloses(menu.angle_detail.get_global_rect()),"angle label")
	g.hud.close()
	for p in [2,3,222,5,10,0]:
		if p==10:g.arena.battleground(true)
		elif p>0:g.quick_arena(p)
		else:g.join(2)
		for shoulder in [true,false]:
			g.set_camera_view(shoulder)
			var pos:Vector3=g.player.position
			var camera:Transform3D=w.camera.global_transform
			var start_hp:float=g.hp
			g.hud.open("settings")
			await process_frame
			menu=g.hud.modal.find_child("GraphicsMenu",true,false)
			for id in [1,0,1,0]:
				menu.angle.item_selected.emit(id)
				expect(g.player.position==pos and g.hp==start_hp,"no combat while choosing")
				expect(g.profile.three_quarter==(id==0) and menu.angle.selected==id,"angle selected")
				if shoulder:
					expect(w.camera.global_transform.is_equal_approx(camera),"shoulder untouched")
				else:
					expect(is_equal_approx(w.camera.fov,33. if id==0 else 36.),"field angle")
					var input:Vector3=w.view_direction(Vector3.RIGHT)
					expect(input.is_equal_approx(w.camera.global_basis.x if id==0 else Vector3.RIGHT),"move axis")
			g.hud.close()
		if p>0:g.arena.leave()
		else:g.city()
		await process_frame
	for classic in [false,true]:
		g.hud.open("settings")
		await process_frame
		menu=g.hud.modal.find_child("GraphicsMenu",true,false)
		menu.angle.item_selected.emit(int(classic))
		g.hud.close()
		var t=load("res://code/twin_lights.gd").open(g)
		await process_frame
		t.choice=3
		t._begin()
		for i in 5:await process_frame
		expect(t.page=="battle","launch")
		t.set_process(false)
		var ocean=t.ocean
		expect(ocean.diagonal!=classic,"same lens as town")
		for wide in [false,true,false]:
			if ocean.wide!=wide:t._action("zoom")
			expect(ocean.camera.fov==(42. if classic or wide else 33.),"overview")
			for i in 8:
				var dir:=Vector2.from_angle(i*PI*.25)
				var p:Vector2=t.board.player.p+dir*2.
				expect(ocean.ground(ocean.project(p)).distance_to(p)<.001,"point selection")
				expect(is_equal_approx(ocean.screen_move(dir).length(),1.),"speed")
			var right:Vector3=ocean.camera.global_basis.x
			expect(ocean.screen_move(Vector2.RIGHT).is_equal_approx(Vector2(right.x,right.z)),"direction in lanes")
		t.exit_mode()
		await process_frame
	expect(cfg.load(path)==OK and cfg.get_value("wizard","three_quarter")==false and cfg.get_value("wizard","camera_view")=="arpg","classic saved")
	print("LENS PREFS cold=",cold," checks=",n," failures=",bad.size())
	g.end_session(0 if bad.is_empty() else 1)

extends SceneTree
# Exercise UHD render scaling and graphics persistence. Never open a normal player profile.
var g
var failures:=[]
var assertions:=0

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/uhdcfg-") or OS.get_cmdline_user_args()!=PackedStringArray(["--study"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,msg:String):
	assertions+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)

func _start():
	var file:=ConfigFile.new()
	var path:="user://lysmer.cfg"
	var cold:=OS.get_environment("MODE_LEDGER_RELOAD")=="1"
	if not cold:
		expect(not FileAccess.file_exists(path),"fresh profile")
		file.set_value("wizard","render_uhd","invalid")
		file.set_value("wizard","camera_view","mmo")
		file.set_value("wizard","hud_scale",2)
		expect(file.save(path)==OK,"fixture")
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	expect(not g.free_flight and not g.QA and g.world.mmo,"existing profile")
	expect(g.profile.render_uhd==cold,"load resolution")
	var prefs=g.graphics
	for test in [[1920,1080,2.0],[2560,1440,1.5],[3840,2160,1.0],[5120,2880,1.0],
			[3440,1440,3840./3440.],[1024,768,2.0],[1920,1440,1.5],[0,0,1.0],[640,0,1.0]]:
		var output:=Vector2i(test[0],test[1])
		expect(is_equal_approx(prefs.render_scale(output,true),test[2]),"UHD ratio "+str(output))
		expect(prefs.render_scale(output,false)==1.0,"native "+str(output))
	g.hud.open("pause")
	await process_frame
	g.hud.modal.find_child("GraphicsSettings",true,false).pressed.emit()
	for i in 3:await process_frame
	var menu=g.hud.modal.find_child("GraphicsMenu",true,false)
	var picker=menu.find_child("RenderResolution",true,false)
	expect(picker.selected==int(cold),"initial control")
	expect(menu.find_child("CombatHudSize",true,false).selected==2,"preserve large HUD")
	expect(g.hud.modal.get_global_rect().encloses(menu.get_global_rect()),"menu fits in frame")
	expect(g.hud.modal.get_global_rect().end.y<=root.get_visible_rect().end.y,"bottom edge")
	expect(root.scaling_3d_scale==prefs.render_scale(root.size,cold),"startup applies choice")
	var old_size:=root.size
	if not cold:
		g.save_path="user://missing-dir/test.cfg"
		picker.item_selected.emit(1)
		expect(not g.profile.render_uhd and picker.selected==0 and "retry" in menu.render_detail.text,"failed write rollback")
		expect(root.scaling_3d_scale==1.0,"failed write preserves sampling")
		g.save_path=path
		picker.item_selected.emit(1)
		expect(g.profile.render_uhd and picker.selected==1 and not menu.write_failed,"recovered")
	for mode in ["balanced","high","ultra","auto"]:
		menu.choose(mode)
		expect(root.scaling_3d_scale==prefs.render_scale(root.size,true),"preserve UHD on "+mode)
		expect(root.scaling_3d_mode==Viewport.SCALING_3D_MODE_BILINEAR,"filter "+mode)
		if root.scaling_3d_scale>1.0:
			expect(root.msaa_3d==Viewport.MSAA_DISABLED and root.screen_space_aa==Viewport.SCREEN_SPACE_AA_DISABLED,"avoid stacked AA "+mode)
			expect("SSAA" in menu.caption.text,"SSAA report")
		expect(picker.selected==1,"UHD control "+mode)
	expect(root.size==old_size and g.profile.hud_scale==2,"no display mode or UI resize")
	expect(file.load(path)==OK,"read profile")
	expect(file.get_value("wizard","camera_view")=="mmo","keep view")
	expect(file.get_value("wizard","render_uhd")==true,"persist choice")
	if cold:
		picker.item_selected.emit(0)
		expect(root.scaling_3d_scale==1.0 and picker.selected==0,"restore native")
		for sample in [["balanced",Viewport.MSAA_DISABLED],["high",Viewport.MSAA_2X],["ultra",Viewport.MSAA_4X]]:
			menu.choose(sample[0])
			expect(root.msaa_3d==sample[1],"restore AA "+str(sample[0]))
		expect(file.load(path)==OK and file.get_value("wizard","render_uhd")==false,"persist revert")
		file.erase_section_key("wizard","render_uhd")
		expect(file.save(path)==OK,"legacy profile")
		g.profile.render_uhd=true
		g.load_profile()
		expect(not g.profile.render_uhd and root.scaling_3d_scale==1.0,"absent key defaults to native")
	print("UHD checks=",assertions," cold=",cold," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)

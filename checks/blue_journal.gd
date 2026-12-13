extends SceneTree
var g
var failures:=[]
var checks:=0
func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")
func expect(ok:bool,msg:String):
	checks+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)
func key(code:Key):
	for pressed in [true,false]:
		var k:=InputEventKey.new()
		k.keycode=code
		k.physical_keycode=code
		k.pressed=pressed
		root.push_input(k,true)
func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	var tally=g.get_node("MoonTally")
	for extent in [Vector2i(1440,810),Vector2i(1080,810),Vector2i(1920,810)]:
		root.size=extent
		for mmo in [false,true]:
			g.set_camera_view(mmo)
			key(KEY_I)
			await process_frame
			expect(g.hud.page=="finder","open I")
			var j=g.hud.modal.find_child("ExpeditionJournal",true,false)
			expect(j!=null,"journal")
			for path in 6:
				j._choose_role(true,path)
				expect(j._paths[path].is_visible_in_tree() and j._paths[path].button_pressed,"path "+str(path))
			j._choose_role(false)
			expect(not j._paths.front().is_visible_in_tree(),"hidden")
			expect(j._arena_buttons.size()>=2 and j._arena_buttons.front().name=="OpenArena","pvp lobby")
			key(KEY_J)
			await process_frame
			expect(g.hud.page=="equipment","J gear")
			key(KEY_J)
			await process_frame
			expect(g.hud.page=="","close gear")
			key(KEY_I)
			await process_frame
			key(KEY_I)
			await process_frame
			expect(g.hud.page=="","close journal")
			key(KEY_C)
			await process_frame
			expect(g.hud.page=="wizard","appearance")
			g.hud.close()
			expect(tally._panel.mouse_filter==Control.MOUSE_FILTER_IGNORE,"transparent")
			g.season.award(150)
			tally.refresh()
			expect(tally._value==g.season.xp and tally._burst>=150,"xp")
			g.direct_mode=true
			g.join(3)
			await process_frame
			expect(tally.visible and tally._panel.is_visible_in_tree(),"boss")
			g.city()
			g.quick_arena(2)
			await process_frame
			expect(tally.visible and tally._panel.is_visible_in_tree(),"arena")
			g.arena.leave()
			await process_frame
	print("JOURNAL checks=",checks," errors=",failures)
	g.end_session(0 if failures.is_empty() else 1)

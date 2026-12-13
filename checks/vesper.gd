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
	root.size=Vector2i(1440,810)
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	g.profile.school=6
	g.profile.aspect=0
	g.profile.hero_name="Aster"
	var a=g.arena
	for mode in [2,3,5,222,0]:
		if mode==0:a.battleground()
		else:g.quick_arena(mode)
		await process_frame
		var view=a.view
		expect(a.state=="battle","state")
		for dims in [Vector2i(1440,810),Vector2i(1080,810),Vector2i(1920,810)]:
			root.size=dims
			await process_frame
			view._layout()
			var r:Rect2=view.SPELL_BAR
			expect(r.size.x<380.,"compact")
			for i in 6:
				var nameplate="spell%d"%(i+1)
				var box:Rect2=view._boxes[nameplate]
				expect(r.encloses(box),"bound")
				var pixel=view.get_global_transform_with_canvas()*(view._origin+box.get_center()*view._zoom)
				expect(view.pick(pixel)==nameplate,"binding %d"%i)
			for i in a.units.size():
				var box:Rect2=view._boxes["unit%d"%i]
				var pixel=view.get_global_transform_with_canvas()*(view._origin+box.get_center()*view._zoom)
				expect(view.pick(pixel)=="unit%d"%i,"unit %d"%i)
				expect(not r.intersects(box),"overlap")
			var dash=view.get_global_transform_with_canvas()*(view._origin+view._boxes.spell6.get_center()*view._zoom)
			var tap=InputEventMouseButton.new()
			tap.position=dash
			tap.button_index=MOUSE_BUTTON_LEFT
			tap.pressed=true
			a.dash_cd=0.
			a.handle(tap)
			expect(a.dash_cd>0.,"dash click %d"%mode)
		a.leave()
		await process_frame
	root.size=Vector2i(1440,810)
	for id in [0,14]:
		g.join(id,false)
		await process_frame
		var panel=g.hud.fight_hud
		for view in [true,false]:
			g.set_camera_view(view)
			for scale in [.8,1.,1.15]:
				panel.scale=Vector2.ONE*scale
				g.hud.refresh(.1)
				var f=panel.party_frames
				expect(f._raid==(id==14),"roster")
				for idx in range(-1,g.companions.size()):
					var frame=f.mend_button(idx)
					expect(frame.visible and frame.size.x>40.,"hit area")
					for j in range(-1,idx):expect(not frame.get_global_rect().intersects(f.mend_button(j).get_global_rect()),"ally collision")
				if id==14:
					for k in 4:
						expect(f._group_buttons[k].position.y>34,"header")
						expect(not f._group_buttons[k].get_global_rect().intersects(f.mend_button(k*5-1).get_global_rect()),"group collision")
				for i in 7:
					var item=panel.spells[i]
					expect(item.visible and item.size.x>=39.,"icon")
					for j in i:expect(not item.get_rect().intersects(panel.spells[j].get_rect()),"bindings")
		g.city()
		await process_frame
	print("VESPER cases=27 checks=",checks," errors=",failures)
	g.end_session(0 if failures.is_empty() else 1)

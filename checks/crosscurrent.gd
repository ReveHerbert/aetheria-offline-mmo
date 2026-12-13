extends SceneTree
# Real controllers and party AI. Never open a normal player profile.
var g
var failures:=[]
var assertions:=0

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/leviathan-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,msg:String):
	assertions+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	root.size=Vector2i(1440,810)
	g.set_physics_process(false)
	await process_frame
	expect(g.free_flight and g.routes.size()==21 and g.MOUNTS.size()==33,"catalogue")
	for size in [5,20]:
		g.endless.start(g,size)
		var t=g.endless
		var xp:int=g.season.xp
		for i in [1,2,3,4]:
			expect(t.wave==i and not t.overlap,"next")
			for f in 500:
				t.advance(g,1./60.)
				if t.warning>0.:break
			if t.elite and t.warning<=0.:t.advance(g,4.)
			expect(t.warning>0.,"warning")
			g.hud.page="pause"
			t.advance(g,40.)
			expect(not t.overlap,"pause")
			g.hud.page=""
			t.advance(g,1.5)
			expect(t.overlap and t.cleared==i-1 and g.enemies.size()==t._roster(i).length()+t._roster(i+1).length(),"two groups")
			var front:Dictionary=g.enemies[0]
			var back:Dictionary=g.enemies[t._roster(i).length()]
			expect(front.tide_wave==i and back.tide_wave==i+1,"tag")
			expect(front.hp>0. and back.hp>0.,"concurrent")
			if back.boss:expect(g.EncounterScore.next_code(g,back)==t._line(i+1)[2].left(1),"incoming score")
			t.advance(g,30.)
			t.on_clear(g)
			expect(t.wave==i and t.cleared==i-1,"bounded")
			g.selected_enemy=back
			back.hp-=1.
			var hp:float=back.hp
			for e in g.enemies:
				if e.tide_wave==i:g.hit(e,1.e7)
			t.on_clear(g)
			t.on_clear(g)
			expect(is_same(back,g.enemies[0]) and is_same(back,g.selected_enemy) and back.hp==hp,"carry")
			xp+=t._xp(i)
			expect(t.cleared==i and g.season.xp==xp and t.rest==0.,"credit")
			await process_frame
		t.advance(g,10.)
		t.advance(g,3.)
		expect(t.overlap,"reverse live")
		for e in g.enemies:
			if e.tide_wave==6:g.hit(e,1.e7)
		t.on_clear(g)
		expect(t.cleared==4,"hold credit")
		for e in g.enemies:
			if e.hp>0.:g.hit(e,1.e7)
		for f in 4:t.on_clear(g)
		expect(t.cleared==6 and g.season.xp==xp+t._xp(5)+t._xp(6),"reverse credit")
		g.city()
		expect(not t.active and not t.overlap and t.warning==0.,"stop")
	print("CROSSCURRENT checks=",assertions," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)

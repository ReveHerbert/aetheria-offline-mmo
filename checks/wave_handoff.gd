extends SceneTree
# Retirement and exit must release all prebuilt rigs, including during
# ordinary fast clears and when a suspended scene leaves the tree.
var g
var errors:=[]
var checks:=0
func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")
func expect(ok:bool,msg:String):
	checks+=1
	if not ok and not errors.has(msg):errors.append(msg)
func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	var t=g.endless
	for size in [5,20]:
		t.start(g,size)
		await process_frame
		var seed0:int=g.rng.state
		var first:int=g.enemies.size()
		t.advance(g,8.)
		expect(t.warning>0. and t._ready_models.is_empty(),"warn first")
		for i in 2:t.advance(g,.05)
		var prepared:Array=t._ready_models.duplicate()
		expect(prepared.size()==2 and g.rng.state==seed0 and first==g.enemies.size(),"no advance")
		for fig in prepared:expect(not fig.is_inside_tree() and not fig.get_parent(),"detached")
		var left:float=t.warning
		g.hud.page="pause"
		t.advance(g,6.)
		expect(t.warning==left and t._ready_models==prepared,"pause")
		g.hud.page=""
		t.advance(g,0.)
		expect(t._ready_models==prepared,"zero delta")
		# A fast party clears mid-warning. Reuse prepared models even
		# though the controller changes from an overlap to a resting entry.
		for foe in g.enemies:g.hit(foe,1.e8)
		t.on_clear(g)
		expect(t.rest==left and t._ready_models==prepared,"keep work")
		t.advance(g,left+.1)
		expect(t._ready_models.is_empty() and t.wave==2 and not t.overlap,"full step")
		for i in prepared.size():expect(g.enemies[i].figure==prepared[i],"consume once")
		t.advance(g,8.)
		var expected:int=t._roster(3).length()
		for i in 22:t.advance(g,.05)
		expect(t._ready_models.size()==expected,"bounded by roster")
		var retired:Array=t._ready_models.duplicate()
		g.city()
		await process_frame
		for figure in retired:expect(not is_instance_valid(figure),"release on leave")
		expect(t._ready_models.is_empty(),"empty after leave")
	t.start(g,20)
	t.advance(g,8.)
	t.advance(g,.05)
	var unfinished=t._ready_models[0]
	# Retire the mixer voices as in end_session, before releasing the scene.
	var clips=g.release_audio()
	var deadline:=Time.get_ticks_msec()+2500
	while clips.any(func(clip):return clip.get_ref()!=null) and Time.get_ticks_msec()<deadline:
		await process_frame
	root.remove_child(g)
	expect(not is_instance_valid(unfinished) and t._ready_models.is_empty(),"scene exit")
	g.free()
	for frame in 4:await process_frame
	print("WAVE HANDOFF checks=",checks," errors=",errors)
	quit(0 if errors.is_empty() else 1)

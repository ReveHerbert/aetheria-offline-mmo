extends SceneTree

# Side-by-side local reference shots. Never open a player's normal profile.
var folder:=OS.get_environment("APPDATA")
var arena
var errors:=[]

func _initialize():
	var path:=folder.replace("\\","/").simplify_path()
	if not path.get_file().begins_with("cypress-arena-") or OS.get_environment("LOCALAPPDATA")!=folder or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(path+"/") or FileAccess.file_exists("user://lysmer.cfg") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]):
		quit(3)
		return
	if DisplayServer.get_name()!="headless":
		root.set_flag(Window.FLAG_NO_FOCUS,true)
		root.position=Vector2i(-7300,-7300)
		root.set_flag(Window.FLAG_BORDERLESS,true)
	root.size=Vector2i(1280,720)
	create_timer(60.).timeout.connect(func():quit(124))
	begin.call_deferred()

func shot(name:String):
	arena.view.queue_redraw()
	for i in 3:await process_frame
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	if frame==null or frame.is_empty() or frame.save_png(folder.path_join(name+".png"))!=OK:
		errors.append(name)
	elif name!="paused" and frame.get_size()==Vector2i(1280,720):
		if frame.get_region(Rect2i(420,0,440,92)).save_png(folder.path_join(name+"-score.png"))!=OK:errors.append("score")

func hint(side:int,subject:int,action:String,goal:Vector3):
	if not arena.view.has_method("_flag_hint"):return
	var h:Dictionary=arena.view._flag_hint(side,subject)
	var origin:Vector3=arena.units[subject].node.position
	var gap:=origin.slide(Vector3.UP).distance_to(goal.slide(Vector3.UP))
	if h.caption!="%s · %d m"%[action,roundi(gap)]:errors.append("caption "+action+" got "+h.caption)
	if arena.view._body.get_string_size(h.caption,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x>114.:errors.append("width "+action)
	var camera:Camera3D=arena.game.world.camera
	var expected:=camera.unproject_position(goal)-camera.unproject_position(origin)
	if gap<1.25:
		if h.axis!=Vector2.ZERO:errors.append("at flag "+action)
	elif h.axis.dot(expected.normalized())<.96:errors.append("bearing "+action)

func begin():
	var game=load("res://realm.tscn").instantiate()
	game.launch_action="arena"
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	await process_frame
	arena=game.arena
	arena.capture.toggle(arena)
	arena.start()
	var flags=arena.capture
	hint(0,0,"Home",flags.bases[0])
	hint(1,0,"Steal",flags.bases[1])
	for u in arena.units:u.node.position=Vector3(1.,0.,6.)
	arena.units[0].node.position=flags.bases[1]
	arena.units[16].node.position=flags.bases[0]
	flags.advance(arena,0.)
	arena.units[0].node.position=Vector3(-1,0,-1)
	arena.units[16].node.position=Vector3(2,0,-2)
	arena.units[18].node.position=Vector3(3,0,-1)
	for id in arena.units.size():
		if id not in [0,16,18]:arena.units[id].node.position=arena._floor(Vector3(-7.+1.6*(id%10),0.,4. if id<10 else -5.))
	flags.advance(arena,0.)
	arena._camera()
	hint(0,0,"Chase",arena.units[16].node.position)
	hint(1,0,"To base",flags.bases[0])
	arena.units[0].node.position=flags.bases[0]
	hint(1,0,"Hold",flags.bases[0])
	arena.units[0].node.position=Vector3(-1,0,-1)
	hint(1,1,"Escort",arena.units[0].node.position)
	await shot("held")
	arena._pause()
	await shot("paused")
	arena._pause()
	if flags.has_method("contested"):
		for i in 2000:
			game.orders.rolls.seed=i
			if game.orders.rolls.randf()<.1 and game.orders.rolls.randi_range(2,5)==5:
				game.orders.rolls.seed=i
				break
		arena._hurt(arena.units[18],arena.units[0],45.)
		flags.advance(arena,0.)
		if flags.flag_label(1,game.clock)!="Retry 3s":errors.append("pickup delay")
		if arena.view._burst(arena.units[18])!="5×":errors.append("multiplier")
		hint(1,0,"Retry 3s",flags.flags[1].point)
		hint(1,1,"Pick up",flags.flags[1].point)
		await shot("dropped")
		game.clock+=3.1
		if flags.flag_label(1,game.clock)!="Dropped":errors.append("retry expiry")
		hint(1,0,"Pick up",flags.flags[1].point)
		arena.units[0].node.position=flags.flags[1].point
		arena.units[16].node.position=Vector3(-8.,0.,0.)
		arena.units[16].hp=0.
		flags.on_death(arena,16)
		flags.advance(arena,0.)
		hint(0,0,"Recover",flags.flags[0].point)
		arena.units[0].node.position=flags.flags[0].point
		flags.advance(arena,0.)
		hint(1,0,"To base",flags.bases[0])
	print("FLAG HUD errors=",errors)
	game.end_session(0 if errors.is_empty() else 1)

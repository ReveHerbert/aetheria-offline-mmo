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

func shot(label:String):
	arena.view.queue_redraw()
	for i in 3:await process_frame
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	if frame==null or frame.is_empty() or frame.save_png(folder.path_join(label+".png"))!=OK:
		errors.append(label)
	elif frame.get_size()==Vector2i(1280,720):
		var rect:=Rect2i(365,54,560,150) if label=="pause" else Rect2i(1050,15,216,180)
		if frame.get_region(rect).save_png(folder.path_join(label+"-detail.png"))!=OK:errors.append("detail")

func begin():
	var game=load("res://realm.tscn").instantiate()
	game.launch_action="arena"
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	await process_frame
	arena=game.arena
	arena.set_format(3)
	arena.start()
	var seeds:={}
	for n in 2000:
		game.orders.rolls.seed=n
		var tier:int=game.orders.rolls.randi_range(2,5) if game.orders.rolls.randf()<.1 else 1
		seeds[tier]=n
		if seeds.size()==5:break
	for pair in [[1,3,5],[0,4,4],[3,1,3]]:
		game.orders.rolls.seed=seeds[pair[2]]
		arena._hurt(arena.units[pair[0]],arena.units[pair[1]],20.)
	arena._camera()
	await shot("marks")
	arena._pause()
	await shot("pause")
	arena._pause()
	if arena.has_method("opening_for"):
		for pair in [[3,"Hit 5×"],[4,"Ally 4×"],[1,"Risk 3×"]]:
			if arena.view._opening_label(arena.units[pair[0]])!=pair[1]:errors.append(pair[1])
		var saved:float=arena.units[4].hp
		arena.units[4].hp=0.
		if not arena.view._opening_label(arena.units[1]).is_empty():errors.append("orphaned risk")
		arena.units[4].hp=saved
		saved=arena.units[1].hp
		arena.units[1].hp=0.
		if not arena.view._opening_label(arena.units[4]).is_empty():errors.append("orphaned follow-up")
		arena.units[1].hp=saved
		game.orders.rolls.seed=seeds[2]
		arena._heal(arena.units[2],arena.units[1],1.)
		if not arena.view._opening_label(arena.units[1]).is_empty():errors.append("rescue")
		await shot("rescue")
	print("TRIO HUD errors=",errors)
	game.end_session(0 if errors.is_empty() else 1)

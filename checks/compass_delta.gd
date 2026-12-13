extends SceneTree
# Stage the same camera and fight at the north bridge on each run.
# The pad and keyboard plates exercise simultaneous cooldowns at three wells.
var folder:=OS.get_environment("APPDATA")
var table
var ocean
var board
var count:=0
var bad:=0

func _initialize():
	var home:=folder.replace("\\","/")
	if not home.simplify_path().contains("/work/checks/cypress-") or OS.get_environment("LOCALAPPDATA")!=folder or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/") or FileAccess.file_exists("user://lysmer.cfg") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]):
		quit(3)
		return
	if DisplayServer.get_name()!="headless":
		root.set_flag(Window.FLAG_NO_FOCUS,true)
		root.position=Vector2i(-7300,-7300)
		root.set_flag(Window.FLAG_BORDERLESS,true)
	root.size=Vector2i(1440,810)
	call_deferred("_start")

func place(u,at:Vector2):
	u.p=at
	u.prior=at

func shot(label:String):
	table.marks.queue_redraw()
	for i in 3:await process_frame
	var hero:Vector2=table.marks.pos(board.player.p)
	var centre:=Rect2(Vector2.ZERO,table.marks.canvas)
	if not centre.has_point(hero) or table.page!="battle":bad+=1
	print("FRAME ",label," wizard=",hero," canvas=",table.marks.canvas," troops=",board.units.size())
	count+=1
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	if pic==null or pic.is_empty() or pic.save_png(folder.path_join(label+".png"))!=OK:
		bad+=1
		return
	await process_frame

func _start():
	table=load("res://code/twin_lights.gd").new()
	root.add_child(table)
	table.set_process(false)
	if DisplayServer.get_name()=="headless":
		table.frame.stretch=false
		table.screen.size=Vector2i(1440,810)
		table.marks.set_anchors_preset(Control.PRESET_TOP_LEFT)
		table.marks.size=Vector2(1440,810)
	table.choice=3
	table._launch()
	board=table.board
	ocean=table.ocean
	var expanded:bool=board.towers.size()==12
	await process_frame
	await process_frame
	ocean.update_view(0.,1.)
	if table.marks.canvas.distance_to(Vector2(1440,810))>2.:bad+=1
	print("WORLD expanded=",expanded)
	table.pointer=Vector2(-1,-1)
	await shot("quay")
	# Show planned route before committing, with the original icons and body rig.
	var lane:=Vector2(0.,-68. if expanded else -5.2)
	board.move_to(lane+Vector2.RIGHT*6.)
	table._action("zoom")
	ocean.update_view(.016,1.)
	await shot("overview")
	table._action("zoom")
	board.clear_orders()
	var foe=board.units.filter(func(u):return u.team==1 and u.captain)[0]
	var guard=board.units.filter(func(u):return u.team==1 and u.kind=="guard")[0]
	var ally=board.units.filter(func(u):return u.team==0 and u.kind=="guard")[0]
	place(board.player,lane+Vector2(-2.8,.4))
	place(foe,lane+Vector2(2.4,-.3))
	place(guard,lane+Vector2(1.,1.2))
	place(ally,lane+Vector2(-.6,.9))
	board.pick(foe.id)
	ocean.update_view(0.,1.)
	table._collect()
	await shot("bridge")
	if not board.cast(1):bad+=1
	table._collect()
	for i in 5:ocean.update_view(1./30.,1.)
	await shot("ice")
	ocean.diagonal=false
	ocean.update_view(0.,1.)
	await shot("north")
	if expanded:
		place(board.player,board.WELLS[0]+Vector2(0.,.25))
		board.clear_orders()
		board.advance()
		table._collect()
		ocean.diagonal=true
		ocean.update_view(0.,1.)
		if board.player.current_until<=board.elapsed:bad+=1
		await shot("spring")
		# Compare the same bridge with a freshly used spring and a full one.
		var pad:=InputEventJoypadButton.new()
		pad.button_index=JOY_BUTTON_DPAD_DOWN
		pad.pressed=true
		table._input(pad)
		pad.pressed=false
		table._input(pad)
		ocean.update_view(.016,1.)
		if not table.using_pad or not ocean.wide:bad+=1
		board.well_ready[1]=board.elapsed+3.
		board.well_ready[2]=board.elapsed+21.
		await shot("pad")
		var k:=InputEventKey.new()
		k.physical_keycode=KEY_V
		k.pressed=true
		table._input(k)
		k.pressed=false
		table._input(k)
		ocean.update_view(.016,1.)
		if table.using_pad or ocean.wide:bad+=1
		var point:Vector2=board.WELLS[0]+Vector2(3.2,.25)
		place(board.player,point)
		place(foe,point+Vector2(2.4,-.3))
		place(guard,point+Vector2(1.,1.2))
		place(ally,point+Vector2(-.6,.9))
		board.clear_orders()
		board.pick(foe.id)
		ocean.update_view(0.,1.)
		await shot("follow")
		k.pressed=true
		table._input(k)
		k.pressed=false
		table._input(k)
		ocean.update_view(.016,1.)
		if not ocean.wide:bad+=1
		await shot("keyboard")
		if table.marks._well_focus(board)!=0 or not table.marks._chart_legend(board,0).ends_with("42s"):bad+=1
	table.exit_mode()
	for i in 14:
		if DisplayServer.get_name()=="headless":OS.delay_msec(10)
		await process_frame
	if paused or is_instance_valid(table) or FileAccess.file_exists("user://lysmer.cfg"):bad+=1
	if count!=9:bad+=1
	print("DELTA FRAMES ",count," errors=",bad)
	quit(0 if bad==0 else 1)

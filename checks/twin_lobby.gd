extends SceneTree
# Tread the actual town menu and public event handlers. Only the test runner
# and its profile path differ from normal play. Never load a live save.
class Field extends "res://code/realm.gd":
	func test_game():pass
var n:=0
var failures:=[]
var ended:=0
var shots:=0
var field
var mode
var capture:=""
var ui_button:Button

func _initialize():
	_probe.call_deferred()

func check(ok:bool,tag:String)->void:
	n+=1
	if not ok:
		if failures.size()<12:print("FAIL ",tag)
		failures.append(tag)

func key(k:int,pressed:=true)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.keycode=k
	e.pressed=pressed
	root.push_input(e,true)

func mouse(p:Vector2,button:=MOUSE_BUTTON_LEFT)->void:
	for down in [true,false]:
		var click:=InputEventMouseButton.new()
		click.position=p
		click.global_position=p
		click.button_index=button
		click.pressed=down
		root.push_input(click,true)

func select_table():
	mouse(ui_button.get_global_rect().get_center())
	await process_frame
	mode=field.get_node_or_null("TableMatch")
	check(mode!=null,"entry via journal")
	if not mode:return
	check(paused and mode.page=="choose" and not field.hud.visible,"isolation")
	check(not load("res://code/twin_lights.gd").open(field),"no duplicate")
	mode.finished.connect(func(_win):ended+=1)
	for i in 2:await process_frame
	print("Opened ",mode.page," options ",mode.marks.zones.keys()," button ",ui_button.get_global_rect())

func _probe():
	for option in OS.get_cmdline_user_args():
		if option.begins_with("--capture="):capture=option.trim_prefix("--capture=")
	if not "--qa" in OS.get_cmdline_user_args() or capture.is_empty() or not OS.get_user_data_dir().replace("\\","/").contains("/test-runs/"):
		print("Supply a disposable --qa and --capture directory")
		quit(3)
		return
	root.size=Vector2i(1440,810)
	field=Field.new()
	root.add_child(field)
	await process_frame
	key(KEY_I)
	key(KEY_I,false)
	for i in 4:await process_frame
	check(field.hud.page=="finder","I opens Instances")
	ui_button=field.hud.find_child("TwinLights",true,false) as Button
	check(ui_button and ui_button.is_visible_in_tree(),"visible launcher")
	if not ui_button:
		print("page ",field.hud.page)
		quit(1)
		return
	check(root.get_visible_rect().encloses(ui_button.get_global_rect()),"menu bounds")
	var start_position:Vector3=field.player.global_position
	var start_xp:int=field.season.xp
	await select_table()
	if not mode:quit(1);return
	mouse(mode.marks.zones.choose3.get_center()*mode.marks.ratio)
	check(mode.choice==3,"portrait click")
	mouse(mode.marks.zones.start.get_center()*mode.marks.ratio)
	for i in 6:await process_frame
	check(mode.board and mode.board.fighter==3 and mode.page=="battle","Nacrewing")
	if not mode.board:quit(1);return
	var b=mode.board
	mouse(mode.marks.mapbox.get_center()*mode.marks.ratio)
	check(b.destination.is_finite(),"minimap order")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE,false)
	var tick:int=b.tick_no
	for i in 5:await process_frame
	check(mode.page=="pause" and b.tick_no==tick,"pause")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE,false)
	key(KEY_V)
	key(KEY_V,false)
	for i in 28:await process_frame
	check(mode.page=="battle" and mode.ocean.wide,"overview")
	var tower=b.fort(1,1)
	var p:Vector2=mode.marks.pos(tower.p,1.3)*mode.marks.ratio
	check(root.get_visible_rect().has_point(p),"enemy on chart")
	mouse(p,MOUSE_BUTTON_RIGHT)
	check(b.selected==tower.id and b.automatic,"target by mouse")
	var waypoint:=Vector2(-13.,-2.)
	var target:Vector2=mode.marks.pos(waypoint)*mode.marks.ratio
	mouse(target)
	check(not b.automatic and b.destination.distance_to(waypoint)<.18,"left click walks")
	for well:Vector2 in b.WELLS:
		var chart:Rect2=mode.marks.mapbox
		var point:Vector2=chart.get_center()+well*chart.size/(2.*b.Paths.HALF)
		mouse((point+Vector2.RIGHT*5.)*mode.marks.ratio)
		check(b.destination==well,"tidewell snaps to jewel")
		var tap:=InputEventScreenTouch.new()
		tap.position=(point+Vector2.UP*4.)*mode.marks.ratio
		tap.pressed=true
		root.push_input(tap,true)
		check(b.destination==well,"tidewell by touch")
	key(KEY_D)
	for i in 8:await process_frame
	key(KEY_D,false)
	check(b.moving.x>0. or b.player.walking,"directional key")
	await process_frame
	check(b.moving==Vector2.ZERO,"released")
	# Resolve a complete natural match. Advance the same fixed-step loop faster
	# than real-time, without skipping any death, spell, reward or return.
	b.clear_orders()
	# Follow the centre column. Let the guards draw tower fire, then cast
	# the wyvern's root and shatter together. No HP or cooldown overrides.
	while b.result=="" and b.tick_no<18001:
		if b.player.hp>0. and b.tick_no%5==0:
			var goal=b.fort(1,0)
			if goal.hp<=0.:goal=b.cores[1]
			var v=b._nearest(b.player,b.player.reach)
			var escort:float=b.START[0].x
			for ally in b.units:
				if ally.team==0 and ally.hp>0. and not ally.structure and ally!=b.player and ally.lane==0:
					escort=maxf(escort,ally.p.x)
			if v:b.pick(v.id)
			elif escort>goal.p.x-7.:b.pick(goal.id)
			else:b.move_to(Vector2(maxf(b.player.p.x,escort-2.),0.))
			if b.player.hp<b.player.cap*.83 or v:b.cast(3)
			if v:
				for k in [1,2,4]:b.cast(k)
			if b.kills[0]>=6 and b.promotion<0:key(KEY_F1)
		b.advance()
		if b.tick_no%15==0 or b.result!="":
			mode.ocean.update_view(.5,1.)
			mode._collect()
		if b.tick_no%198==0:await process_frame
	check(b.result=="win" and b.promotion==0,"won normal match with upgrade")
	check(b.breaks[0]>=2 and b.exposed(1) and b.cores[1].hp<=0.,"won by destroying a lighthouse")
	var total:int=start_xp+b.kills[0]*10+150
	for i in 6:mode._collect()
	check(ended==1 and total==field.season.xp,"single bonus")
	print("Match ",b.result," ",b.elapsed," s, ",b.kills," XP ",field.season.xp," saved ",field.season.saved)
	key(KEY_R)
	key(KEY_R,false)
	for i in 7:await process_frame
	check(mode.page=="battle" and mode.board!=b and mode.board.promotion<0,"rematch")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE,false)
	for i in 3:await process_frame
	mouse(mode.marks.zones.close.get_center()*mode.marks.ratio)
	for i in 6:await process_frame
	check(field.season.xp==total and ended==1,"no quit bonus")
	check(not paused and field.hud.visible and field.visible and field.hud.page=="finder" and not field.has_node("TableMatch"),"hub restored")
	check(field.player.global_position==start_position,"unchanged hub")
	var cfg:=ConfigFile.new()
	check(cfg.load(field.save_path)==OK and cfg.get_value("wizard","season",{}).get("xp",-1)==total,"profile receipt")
	await select_table()
	key(KEY_ESCAPE)
	key(KEY_ESCAPE,false)
	for i in 5:await process_frame
	check(not paused and field.hud.page=="finder" and not field.has_node("TableMatch"),"exit from roster")
	print("LOBBY ",n," checks, ",failures.size()," failures ",failures.slice(0,8))
	field.queue_free()
	for i in 15:
		OS.delay_msec(10)
		await process_frame
	quit(0 if failures.is_empty() else 1)

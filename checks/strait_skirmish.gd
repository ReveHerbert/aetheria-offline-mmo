extends SceneTree

var g
var a
var n:=0
var bad:=[]
func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_play")

func check(ok:bool,what:String):
	n+=1
	if not ok and not bad.has(what):
		bad.append(what)
		print("FAIL ",what)

func click(box:String):
	a.view._layout()
	var center:Vector2=a.view._boxes[box].get_center()
	var tap:=InputEventMouseButton.new()
	tap.position=a.view.get_global_transform_with_canvas()*(a.view._origin+center*a.view._zoom)
	tap.button_index=MOUSE_BUTTON_LEFT
	tap.pressed=true
	check(a.view.pick(tap.position)==box,"hit "+box)
	a.handle(tap)

func _play():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	a=g.arena
	var ratings:Dictionary=g.profile.arena_ladder.duplicate(true)
	g.orders.equip(g,0)
	for pass_id in 2:
		root.size=Vector2i(1280,960) if pass_id==0 else Vector2i(1920,810)
		g.set_camera_view(pass_id==1)
		g.orders.rolls.seed=877+pass_id
		g.arena_lobby()
		a.set_format(222 if pass_id==0 else 3)
		await process_frame
		if pass_id==0:click("strait")
		else:
			var pad:=InputEventJoypadButton.new()
			pad.button_index=JOY_BUTTON_RIGHT_STICK
			pad.pressed=true
			root.push_input(pad,true)
			pad.pressed=false
			root.push_input(pad,true)
		await process_frame
		check(a.state=="battle" and a.units.size()==20,"enter by mouse or pad")
		if a.units.size()!=20:break
		for i in range(10,20):
			click("unit%d"%i)
			check(a.target==i,"enemy %d"%i)
		var before:int=g.season.xp
		var reached:=[0,0]
		var touched:=[0,0]
		var casts:=0
		var max_casts:=0
		var frames:=0
		var started:=Time.get_ticks_msec()
		for frame in 2705:
			if a.state!="battle":break
			if frame%15==0 and a.units[0].hp>0:
				a.target=a._best_enemy(0)
				a.auto=true
				for s in [2,4,5,3,1]:a._cast(0,s,a.target)
			a.tick(1./30.)
			frames+=1
			var overlap:=0
			for i in 20:
				var u:Dictionary=a.units[i]
				if u.hp<=0.:continue
				if u.cast>.34:casts+=1
				if u.cast>0.:overlap+=1
				if frame%5==0:
					check(u.node.position.is_finite(),"finite position")
					for j in 3:
						if u.node.position.distance_to(a.crown.POSTS[j])<=a.crown.RADIUS:
							reached[u.team]|=1<<j
							touched[u.team]|=1<<(i%10)
			max_casts=maxi(max_casts,overlap)
			if frame%150==0:await process_frame
		var us:=Time.get_ticks_msec()-started
		var kills:=0
		for j in 10:kills+=a.units[j].kills
		var gain:int=g.season.xp-before
		var expected:int=kills*g.season.KILL_XP+(g.season.VICTORY_XP if a.winner==0 else g.season.FINISH_XP)
		print("STRAIT live mmo=",pass_id," score=",a.crown.points," seconds=",90.-a.time_left," flips=",a.crown.flips," respawns=",a.crown.returns," routes=",reached," entered=",touched," casts=",casts," concurrent=",max_casts," earned=",gain," expected=",expected," ms_simulated_tick=",float(us)/maxi(1,frames))
		check(a.state=="result" and a.crown.flips>0 and a.crown.returns>0,"natural result")
		check(reached==[7,7],"both teams reached all objectives")
		check(gain==expected,"kills and final award")
		check(g.profile.arena_ladder==ratings,"no rating change")
		await process_frame
		click("lobby")
		await process_frame
		check(a.state=="lobby" and a.format_id()==(222 if pass_id==0 else 3),"selected bracket restored")
		check(not a.crown.active and a.crown.POSTS==a.crown.ABBEY_POSTS,"usual layout")
		a.leave()
		await process_frame
	print("STRAIT live checks=",n," failures=",bad)
	g.end_session(0 if bad.is_empty() else 1)

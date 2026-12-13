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
	var a=g.arena
	var ratings:Dictionary=g.profile.arena_ladder.duplicate(true)
	g.orders.equip(g,0)
	key(KEY_N)
	await process_frame
	expect(a.crown.active and a.units.size()==10 and a.state=="battle","join")
	var xp:int=g.season.xp
	for k in 3:
		if k>0:
			key(KEY_R)
			await process_frame
			expect(a.crown.points==[0,0] and a.crown.active and a.state=="battle","rematch")
		g.set_camera_view(k==1)
		g.orders.rolls.seed=777+k
		var clock:float=a.time_left
		key(KEY_ESCAPE)
		a.tick(.3)
		expect(a.state=="paused" and is_equal_approx(a.time_left,clock),"pause")
		key(KEY_ESCAPE)
		a.auto=true
		for i in 2720:
			if a.state=="result":break
			if i%12==0 and a.units[0].hp>0:
				if not a._enemy(0,a.target):a.target=a._best_enemy(0)
				for s in [2,4,5,3,1]:a._cast(0,s,a.target)
			a.tick(1./30.)
			if i%270==0:await process_frame
		print("WATCH ",k," ",a.state," ",a.crown.points," seconds ",90.-a.time_left," flips ",a.crown.flips," respawns ",a.crown.returns," winner ",a.winner)
		expect(a.state=="result" and a.crown.flips>0 and a.crown.points.max()>0,"resolved")
		expect(a.crown.returns>0,"respawn")
		xp+=150 if a.winner==0 else 30
		for fighter in a.units:
			if fighter.team==0:xp+=fighter.kills*g.season.KILL_XP
		a._resolve(2.)
		expect(g.season.xp==xp and g.profile.arena_ladder==ratings,"reward")
	key(KEY_K)
	await process_frame
	expect(not a.crown.active and a.state=="lobby","return to lobby")
	key(KEY_N)
	await process_frame
	expect(a.crown.active and a.crown.lamps.size()==3 and a.crown.lamps[0].is_inside_tree(),"lobby launch")
	for u in a.units:u.node.position=Vector3(7,0,0)
	var post:Vector3=a.crown.POSTS[1]
	a.units[0].node.position=post
	for i in 91:a.crown.advance(a,1./30.)
	expect(a.crown.owners[1]==0 and a.crown.points[0]>=1,"captured")
	var score:int=a.crown.points[0]
	a.units[6].node.position=post
	for i in 62:a.crown.advance(a,1./30.)
	expect(a.crown.points[0]==score and a.crown.contested[1],"contested")
	a.units[7].node.position=post
	for i in 154:a.crown.advance(a,1./30.)
	expect(a.crown.owners[1]==1 and a.crown.points[1]>0,"flip")
	a.leave()
	await process_frame
	expect(g.town and not a.crown.active and a.state=="" and g.season.xp==xp,"quit")
	g.quick_arena(5)
	expect(is_equal_approx(a.VITALITY,g.Balance.DUELIST*4.7) and not a.crown.active,"plate reset")
	a.leave()
	await process_frame
	print("BEACONS checks=",checks," errors=",failures)
	g.end_session(0 if failures.is_empty() else 1)

extends SceneTree
var g
var a
var errors:=[]
var checks:=0
func _initialize():
	var base:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not base.contains("/work/checks/triadplay-") or OS.get_environment("LOCALAPPDATA")!=OS.get_environment("APPDATA") or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(base+"/") or FileAccess.file_exists("user://lysmer.cfg") or OS.get_cmdline_user_args()!=PackedStringArray(["--study"]):
		quit(3)
		return
	begin.call_deferred()
func expect(b:bool,msg:String):
	checks+=1
	if not b:errors.append(msg)
func key(code:Key,shift:=false):
	for down in [true,false]:
		var k:=InputEventKey.new()
		k.keycode=code
		k.physical_keycode=code
		k.shift_pressed=shift
		k.pressed=down
		root.push_input(k,true)
func begin():
	root.size=Vector2i(1440,810)
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	a=g.arena
	for mode in a.FORMATS:
		var times:=[]
		for j in 6:
			g.set_camera_view(j>=3)
			g.schools.choose([3,5,0,4,2,6][j])
			if mode==5 and j==0:
				key(KEY_O)
				a.set_format(2)
				key(KEY_TAB)
				key(KEY_TAB)
				expect(a.format_id()==5,"lobby")
				key(KEY_ENTER)
			else:g.quick_arena(mode)
			expect(a.format_id()==mode and a.state=="battle","start")
			expect(a.units.size()==a.size_mode*a.team_count,"teams")
			var xp:int=g.season.xp
			var rating:Dictionary=g.profile.arena_ladder.duplicate(true)
			for u in a.units:
				expect(u.node.position.distance_to(a._floor(u.node.position))<.001,"free spawn")
				expect(u.hp>g.Balance.DUELIST,"new pool")
			a.auto=true
			for f in 2710:
				if a.state=="result":break
				if f%6==0 and a.units[0].hp>0:
					if not a._enemy(0,a.target):a.target=a._best_enemy(0)
					for k in [KEY_5,KEY_2,KEY_3,KEY_4]:key(k)
				a.tick(1./30.)
				if f%450==0:await process_frame
			expect(a.state=="result","timeout")
			times.append(snappedf(a.ROUND-a.time_left,.1))
			a._resolve(0.)
			var reward:=150 if a.winner==0 else 30
			for fighter in a.units:
				if fighter.team==0:reward+=fighter.kills*g.season.KILL_XP
			expect(g.season.xp-xp==reward,"xp")
			for key_id in rating:
				if key_id!=str(mode):expect(g.profile.arena_ladder[key_id]==rating[key_id],"distinct")
				else:
					for row in g.profile.arena_ladder[key_id]:expect(row.wins+row.draws+row.losses==j+1,"one result")
			a.start()
			expect(a.units.all(func(u):return u.hp==u.max_hp and u.hp==u.armour),"full armour")
			a.leave()
			await process_frame
		print("FORMAT ",mode," ",times)
	var keep=g.profile.arena_ladder["5"].duplicate(true)
	g.load_profile()
	expect(g.profile.arena_ladder["5"]==keep,"restore")
	print("CLOCK checks=",checks," errors=",errors)
	g.end_session(0 if errors.is_empty() else 1)

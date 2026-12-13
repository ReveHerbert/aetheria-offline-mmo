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
	var initial:Dictionary=g.profile.arena_ladder.duplicate(true)
	var scores:=[0,0,0,0]
	var maps:={}
	for j in 12:
		g.set_camera_view(j>=6)
		if j==0:
			key(KEY_O)
			expect(a.state=="lobby","lobby")
			key(KEY_TAB,true)
			expect(a.format_id()==222,"reverse cycle")
			key(KEY_ENTER)
		else:key(KEY_O,true)
		if a.state!="battle" or a.format_id()!=222:
			print("entry issue ",a.state," ",a.format_id()," ",g.hud.page)
			quit(3)
			return
		var m:int=a.map_id
		maps[m]=true
		expect(a.units.size()==6 and a.team_count==3 and a.size_mode==2,"six")
		for i in 6:expect(a.units[i].team==i/2,"duo")
		var xp:int=g.season.xp
		a.auto=j!=2
		for f in 5405:
			if a.state=="result":break
			if j!=2 and f%15==0 and a.units[0].hp>0:
				if not a._enemy(0,a.target):a.target=a._best_enemy(0)
				for k in [KEY_5,KEY_2,KEY_3,KEY_4]:key(k)
			a.tick(1./60.)
			if f%300==0:await process_frame
		scores[a.winner+1]+=1
		expect(a.state=="result","timeout")
		print("TRIAD ",m," ",g.world.mmo," winner=",a.winner," t=",90.-a.time_left," xp=",g.season.xp-xp)
		a._resolve(0.)
		a.tick(.1)
		var reward:=150 if a.winner==0 else 30
		for fighter in a.units:
			if fighter.team==0:reward+=fighter.kills*g.season.KILL_XP
		expect(g.season.xp-xp==reward,"xp")
		for r in g.profile.arena_ladder["222"]:expect(r.wins+r.losses+r.draws==j+1,"ladder")
		a.start()
		expect(a.state=="battle" and a.map_id==m and a.spectator==0,"rematch")
		a.leave()
		await process_frame
	expect(maps.size()==6,"map coverage")
	for k in ["2","3"]:expect(initial[k]==g.profile.arena_ladder[k],"old scores")
	var raw:Dictionary=g.profile.arena_ladder.duplicate(true)
	var c:=ConfigFile.new()
	expect(c.load(g.save_path)==OK,"load")
	expect(raw==c.get_value("wizard","arena_ladder"),"persisted")
	var classic:Dictionary=raw.duplicate(true)
	classic.erase("222")
	classic["2"][0].rating=1100
	c.set_value("wizard","arena_ladder",classic)
	expect(c.save(g.save_path)==OK,"old save")
	g.load_profile()
	expect(g.profile.arena_ladder["222"]==raw["222"] and g.profile.arena_ladder["2"][0].rating==1100,"fallback")
	g.quick_arena(222)
	a.units[0].hp=0.
	a.units[1].hp=0.
	a.tick(.01)
	expect(a.spectator>=2 and a.state=="battle","spectate")
	a.units[2].hp=0.
	a.units[3].hp=0.
	a._resolve(.01)
	expect(a.winner==2 and a.state=="result","last duo")
	a.start()
	a.time_left=0.
	a._resolve(0.)
	expect(a.winner==-1 and a.state=="result","draw")
	a.start()
	a.units[0].hp=5.
	a.units[4].hp=120.
	a.time_left=0.
	a._resolve(0.)
	expect(a.winner==1 and a.state=="result","points")
	a.leave()
	print("TRIAD_PLAY ",checks," scores=",scores," errors=",errors)
	g.end_session(0 if errors.is_empty() else 1)

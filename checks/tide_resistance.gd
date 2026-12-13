extends SceneTree
# Drive the actual viewport, including the instant a spectator becomes
# playable again. No ordinary profile can be opened by this test.
var g
var failures:=[]
var checks:=0
var count:=0
var widths:={}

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

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	root.size=Vector2i(1440,810)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	g.schools.choose(3)
	# At no point should an active player or a mixed party see this hazard.
	g.endless.start(g,20)
	await process_frame
	var tide=g.endless
	tide.pressure(g,120.)
	expect(tide.surge==0,"normal party")
	g.hp=0.
	tide.pressure(g,120.)
	expect(tide.surge==0,"mixed survivors")
	for a in g.companions:
		if a.slot!=16:a.hp=0.
	g.hp=g.armour
	tide.pressure(g,120.)
	expect(tide.surge==0,"wizard present")
	g.hp=0.
	var survivor:Dictionary=g.companions[16]
	tide.pressure(g,14.9)
	expect(tide.surge==0 and survivor.hp==survivor.max_hp,"full grace")
	tide.pressure(g,.11)
	g.hud.refresh(0.)
	expect(tide.surge==1 and tide.surge_left==5. and "Rising tide" in g.hud.fight_hud.watch_card.status,"visible warning")
	g.hud.open("pause")
	tide.pressure(g,60.)
	expect(tide.surge_left==5. and survivor.hp==survivor.max_hp,"pause")
	g.hud.close()
	g.hit(g.enemies[0],.1,false)
	tide.pressure(g,.01)
	expect(tide.surge==0 and tide._still==0.,"last projectile cancels warning")
	tide.pressure(g,15.)
	g.companions[0].hp=100.
	tide.pressure(g,6.)
	expect(tide.surge==0 and survivor.hp==survivor.max_hp,"fighter cancels")
	g.companions[0].hp=0.
	tide.pressure(g,15.)
	g.crew.revived[16]=g.run_clock+1.
	tide.pressure(g,60.)
	expect(tide.surge==2 and tide.surge_left==5. and survivor.hp==survivor.max_hp,"one pulse and protected")
	g.crew.revived[16]=0.
	tide.pressure(g,5.)
	expect(survivor.hp>0. and survivor.hp<survivor.max_hp and tide.surge==3,"ordinary damage")
	g.city()
	await process_frame
	expect(not tide.active and tide.surge==0 and tide._still==0.,"abandon clears pressure")
	for slot in [1,16,-1]:
		g.rng.seed=1254
		g.orders.rolls.seed=2431
		seed(2431)
		g.endless.start(g,20)
		await process_frame
		g.hp=0.
		g.crew.revived[-1]=0.
		for a in g.companions:
			g.crew.revived[a.slot]=0.
			if a.slot==slot or slot==-1 and a.role=="Mender":continue
			a.hp=0.
			g.set_fallen_pose(a)
		var total:=0.
		var first:=0.
		var xp:int=g.season.xp
		for f in 30*90:
			g._physics_process(1./30.)
			total=0.
			for e in g.enemies:total+=e.hp
			if f==300:first=total
			if f%300==299 or g.run_finished:
				print("TEST slot=",slot," s=",snappedf((f+1)/30.,.1)," alive=",g.companions.filter(func(a):return a.hp>0.).size()," HP=",g.companions.filter(func(a):return a.hp>0.).map(func(a):return snappedf(a.hp,.1))," foe health=",total," XP=",g.endless.earned," finished=",g.run_finished)
				await process_frame
			if g.run_finished:break
		expect(first==total and first>0.,"healers do not attack")
		expect(g.run_finished and g.hud.page=="result" and g.hp<=0. and g.companions.all(func(a):return a.hp<=0.),"whole party falls")
		expect(g.season.xp==xp and g.endless.earned==0,"no payout for the storm")
		g.city()
		await process_frame
	print("RISING TIDE checks=",checks," errors=",failures)
	g.end_session(0 if failures.is_empty() else 1)

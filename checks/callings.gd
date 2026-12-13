extends SceneTree
# Real controllers and party AI. Never open a normal player profile.
var g
var failures:=[]
var assertions:=0

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/leviathan-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,msg:String):
	assertions+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	root.size=Vector2i(1440,810)
	g.set_physics_process(false)
	await process_frame
	expect(g.free_flight and g.routes.size()==21 and g.MOUNTS.size()==33,"catalogue")
	for size in [5,20]:
		g.schools.choose(3)
		g.endless.start(g,size)
		for a in g.companions:
			expect(not a.calling.is_empty() and (a.aspect>0 or a.school==6 and a.healing_path>0),"specialist")
		var tank:Dictionary=g.companions[0]
		var medic:Dictionary=g.companions[1]
		tank.hp=820.
		expect(medic.calling=="Holy","Holy")
		expect(g.mending.begin(g,medic),"begin")
		var baseline:float=tank.hp
		g.mending.advance(g,medic,false,.81)
		expect(tank.hp-baseline>490. and is_equal_approx(tank.hp-baseline,medic.healing),"rescue")
		expect(g.meter.restored==0.,"no shared heal")
		if size==20:
			g.companions[2].hp-=775.
			var second:Dictionary=g.companions[6]
			expect(g.schools.extra_heal(second) and second.healing>450.,"wave restore")
		g.schools.choose(6)
		expect(medic.aspect>0 and medic.role=="Seer","respec")
		tank.hp=tank.max_hp-21.
		g.schools.restore(0,180.)
		g.schools.restore(0,40.)
		expect(is_equal_approx(g.meter.restored,21.),"overheal")
		g.schools.choose(3)
		expect(medic.calling=="Holy" and medic.aspect==0,"reset")
		for n in 600:
			g._physics_process(1./30.)
			if n%40==0:await process_frame
		var amount:=0.
		for index in range(1,g.meter.actors.size()):amount+=g.meter.actors[index].damage
		expect(amount>5000.,"damage")
		print("CREW ",size," damage=",amount," Holy=",medic.healing," wave=",g.endless.wave)
		g.city()
		await process_frame
	g.quick_arena(5)
	var arena=g.arena
	for id in range(1,arena.units.size()):
		var u:Dictionary=arena.units[id]
		expect(u.aspect>0 or u.healing_path>0,"arena spec")
	var grove:Dictionary=arena.units[6]
	expect(grove.aspect==2 and arena.units[7].healing_path==2,"enemy specializations")
	var us:Dictionary=arena.units[0]
	var them:Dictionary=arena.units[5]
	for unit in [us,them]:unit.hp-=1100.
	us.node.position=Vector3(6.,0.,.5)
	them.node.position=Vector3(6.,0.,-.5)
	grove.oak={"at":Vector3(6.,0.,0.),"age":0.,"next":0.}
	arena._grove_watch(grove,"oak",.1)
	expect(us.hp==us.max_hp-1100. and them.hp>them.max_hp-1100.,"oak allies only")
	grove.sapling={"at":Vector3(6.,0.,0.),"age":0.,"next":0.}
	arena._grove_watch(grove,"sapling",.1)
	expect(us.hp<us.max_hp-1100. and grove.damage>0.,"sapling opponents")
	print("CALLINGS checks=",assertions," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)

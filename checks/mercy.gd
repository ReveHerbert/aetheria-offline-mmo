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
	g.profile.school=6
	g.profile.aspect=0
	g.profile.order_id=-1
	g.join(0,false)
	await process_frame
	var boss=g.enemies[0]
	var party=g.companions
	g.selected_enemy=boss
	for path in 6:
		g.profile.healing_path=path
		g.schools.paths.reset()
		g.heal_slot=-2
		g.hp=g.armour
		for c in party:c.hp=c.max_hp
		g.cooldowns[1]=0.
		var old_mana:float=g.mana
		expect(not g.schools.cast(1) and g.mana==old_mana and g.cooldowns[1]==0.,"idle")
		var initial:float=boss.hp
		party[1].hp=party[1].max_hp*.62
		party[0].hp=party[0].max_hp*.11
		var mark:float=party[1].hp
		expect(g.request_mend(1),"select")
		key(KEY_1)
		expect(party[1].hp>mark and g.cooldowns[1]>0.,"pinned %d"%path)
		party[1].hp=party[1].max_hp
		mark=party[0].hp
		g.cooldowns[1]=0.
		g.cast(1)
		expect(party[0].hp>mark and g.heal_slot==1,"triage %d"%path)
		g.cooldowns[1]=0.
		party[1].hp=0.
		expect(g.schools.cast(1) and party[1].hp==0.,"dead patient")
		expect(boss.hp==initial and is_same(g.selected_enemy,boss),"no strike")
		for id in [0,6,7,8]:
			for variant in [1,2,5]:
				var text:String=g.season.legendary_text(id,variant)
				if id==0 and variant==2:expect("half ally HP" in text,"healer threshold")
				elif id in [6,7]:expect("Basic heals mend" in text and "Other casts" in text,"conditional extra")
				else:expect(("Mend up to two" if variant==1 else "Mend one") in text,"healer extra")
				g.powers._activate(g,id,variant,boss,true)
				expect(boss.hp==initial,"legendary from heal %d/%d"%[id,variant])
		expect(g.Schools.base_hit(6,0,1)==0.,"tooltip")
		g.magic.clear()
		await process_frame
	g.profile.healing_path=0
	g.heal_slot=-2
	var saved_enemies:Array=g.enemies.duplicate()
	g.enemies.clear()
	g.selected_enemy={}
	g.cooldowns[1]=0.
	g.hp=g.armour*.10
	var wound:float=g.hp
	g.cast(1)
	expect(g.hp>wound,"between waves")
	g.enemies.assign(saved_enemies)
	g.selected_enemy=boss
	g.schools.paths.reset()
	g.auto_attack=true
	g.cooldowns[1]=0.
	wound=g.hp
	var hp:float=boss.hp
	for c in party:
		c.hp=c.max_hp
		c.wait=10.
	g._physics_process(.016)
	expect(g.hp>wound and boss.hp==hp,"auto heal")
	g.auto_attack=false
	g.profile.school=1
	g.cooldowns[1]=0.
	g.cast(1)
	expect(boss.hp<hp,"damage role")
	g.profile.school=6
	g.city()
	await process_frame
	var a=g.arena
	for mode in [2,3,222,5,0]:
		if mode==0:a.battleground()
		else:
			a.open()
			a.set_format(mode)
			a.start()
		await process_frame
		var me=a.units[0]
		var mate=a.units[1]
		var rival=a.units[a.size_mode]
		me.node.position=Vector3(-7.,0.,0.)
		mate.node.position=Vector3(-6.,0.,0.)
		rival.node.position=Vector3(-1.,0.,0.)
		for path in 6:
			g.schools.paths.reset()
			g.profile.healing_path=path
			for c in a.units:c.hp=a.VITALITY
			me.cd[1]=0.
			me.cast=0.
			a.auto=true
			a.target=a.size_mode
			a.heal_target=1
			expect(not a._cast(0,1,a.target) and me.cd[1]==0.,"full %d"%mode)
			me.hp=a.VITALITY*.22
			mate.hp=a.VITALITY*.65
			var before:float=mate.hp
			var input:Vector3=a._manual()
			expect(input==Vector3.ZERO and mate.hp>before,"pvp pin %d/%d"%[mode,path])
			me.cd[1]=0.
			me.cast=0.
			mate.node.position=Vector3(35.,0.,0.)
			before=me.hp
			a._manual()
			expect(me.hp>before,"pvp fallback")
			mate.node.position=Vector3(-6.,0.,0.)
			var post:Vector3=a.PILLARS[0]
			me.node.position=post+Vector3.RIGHT*1.6
			mate.node.position=post-Vector3.RIGHT*1.6
			mate.hp=a.VITALITY*.28
			me.hp=a.VITALITY
			me.cd[1]=0.
			me.cast=0.
			expect(not a._cast(0,1,a.target),"cover %d"%mode)
			me.node.position=Vector3(-7.,0.,0.)
			mate.node.position=Vector3(-6.,0.,0.)
			expect(me.damage==0. and rival.hp==a.VITALITY and a.target==a.size_mode,"pvp no damage")
			g.magic.clear()
		a.leave()
		await process_frame
	print("MERCY paths=6 pvp=5 checks=",checks," errors=",failures)
	g.end_session(0 if failures.is_empty() else 1)

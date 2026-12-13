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

func check_receipt(start_xp:int,cleared_xp:int,label:String):
	# Retired waves are fully paid. Count actual casualties in the unfinished
	# pack and any overlapping reinforcements, even when the party wipes.
	var total:=cleared_xp
	for foe in g.enemies:
		if foe.hp<=0. and foe.tide_wave>g.endless.cleared:total+=g.season.KILL_XP
	expect(g.endless.earned==total and g.season.xp==start_xp+total,label)

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	root.size=Vector2i(1440,810)
	g.set_physics_process(false)
	await process_frame
	expect(g.free_flight and g.routes.size()==21 and g.MOUNTS.size()==37,"catalogue")
	# Keep the normal 420 s budget intact. The optional endurance fixture
	# replays a party that was still fighting on two fronts at that time.
	var endurance:=OS.get_environment("ENDURANCE_CHECK")=="1"
	for key in (["WavesTwenty"] if endurance else ["WavesFive","WavesTwenty"]):
		var size:=5 if key=="WavesFive" else 20
		g.schools.choose(3)
		g.rng.seed=1234+size
		# Keep AI critical rolls repeatable between the reference and candidate.
		var override_seed:=OS.get_environment("WAVE_SEED")
		var token:=2411 if endurance else 2405 if override_seed.is_empty() else int(override_seed)
		seed(token+size)
		g.orders.rolls.seed=token+size
		var state:=[]
		var button:Button=g.hud.harbor_dock.get_node("QuickPlay/"+key)
		button.pressed.emit()
		await process_frame
		var t=g.endless
		expect(t.active and not g.voyage.active and g.companions.size()==size-1,"party")
		var hp:=0.
		var force:=0.
		var prize:=0
		for n in range(1,10001):
			var count:int=t._roster(n).length()
			var total:=0.
			t.wave=n
			t.elite=n%3==0
			for i in count:
				var mob:={}
				t.fit(g,mob,i)
				total+=mob.hp
			expect(total>hp*1.00001 and is_finite(total) and count<=9,"armour grows")
			expect(t.damage_scale()>force and is_finite(t.damage_scale()),"damage grows")
			expect(t._xp(n)>prize and t._xp(n)%5==0,"XP grows")
			if n<=40 and n>1:
				expect(total>=hp*1.25 and t.damage_scale()>force*1.1599,"strong increase")
			prize=t._xp(n)
			hp=total
			force=t.damage_scale()
		t.wave=1
		t.elite=false
		var last:=0
		var xp:int=g.season.xp
		var cleared_xp:=0
		var prev:=0.
		var at_cutoff:=-1.
		var gap:=0
		var longest:=0
		var last_pool:=-1.
		for f in 30*(840 if endurance else 420):
			if g.run_finished:break
			if last!=t.wave:
				var vitality:=0.
				for foe in g.enemies:vitality+=foe.max_hp
				expect(vitality>prev and g.enemies[0].boss==(t.wave%3==0),"live budget")
				prev=vitality
				print("WAVES party=",size," wave=",t.wave," mobHP=",vitality," damage=",t.damage_scale()," xp=",t.earned)
				last=t.wave
			if f%5==0 and g.hp>0. and not g.enemies.is_empty():
				if not g.valid_lock():g.selected_enemy=g.nearest(g.player.position,g.enemies)
				for k in [7,5,2,3,4,1]:
					if k==7 and g.hp>g.armour*.55:continue
					if not g.spell_blocker(k).is_empty():continue
					g.cast(k,true)
					if g.cooldowns[k]>0.:break
			var cleared:int=t.cleared
			g._physics_process(1./30.)
			if cleared!=t.cleared:
				cleared_xp+=t._xp(t.cleared)+t._roster(t.cleared).length()*g.season.KILL_XP
				check_receipt(xp,cleared_xp,"kills and wave bonus paid once")
			if endurance:
				var pool:=0.
				for foe in g.enemies:pool+=foe.hp
				gap=gap+1 if pool>0. and pool>=last_pool else 0
				longest=maxi(longest,gap)
				last_pool=pool
				if f==420*30-1:
					at_cutoff=pool
					print("OVERTIME wave=",t.wave," living=",g.companions.filter(func(a):return a.hp>0.).size()," enemy health=",pool," xp=",t.earned)
					expect(g.hp<=0. and t.overlap and not g.run_finished and pool>0.,"still fighting at cutoff")
				if f%150==0 and g.hp<=0. and not g.run_finished:
					g.crew.cycle_watch(g,1)
					expect(g.crew.observed>=0 and g.companions[g.crew.observed].hp>0.,"watch a survivor")
			if f%30==0:
				state.append([g.hp,g.charge,t.wave,t.overlap,t.cleared,g.rng.state,g.orders.rolls.state,g.companions.map(func(a):return [a.hp,a.node.position]),g.enemies.map(func(a):return [a.hp,a.node.position])])
			if f%240==0:await process_frame
		print("STATE ",size," ",str(state).sha256_text()," seconds=",state.size()," hp=",g.hp," wave=",t.wave," clear=",t.cleared," alive=",g.companions.filter(func(a):return a.hp>0.).size()," xp=",t.earned)
		if not g.run_finished:
			print("STALL waves=",t.wave," age=",t.age," elites=",t.elite," overlap=",t.overlap," clock=",g.run_clock," page=",g.hud.page," active=",t._armed," warning=",t.warning)
			for foe in g.enemies:
				if foe.hp>0:print(" ENEMY ",foe.tag," hp=",foe.hp," loc=",foe.node.position," wait=",foe.wait," frozen=",foe.frozen)
			for a in g.companions:
				if a.hp>0:print(" ALLY ",a.slot," ",a.role," hp=",a.hp," loc=",a.node.position," wait=",a.wait," mark=",a.get("mark_id",-1))
		if endurance:
			print("ENDURANCE longest gap=",longest/30.,"s remaining enemy health=",last_pool)
			expect(at_cutoff>last_pool and longest<30*10,"allies keep attacking after cutoff")
		expect(last>=3,"elite reached")
		expect(g.run_finished and g.hp<=0 and g.companions.all(func(a):return a.hp<=0.),"whole party falls")
		check_receipt(xp,cleared_xp,"final XP includes partial wave")
		expect(g.profile["endless_best20" if size==20 else "endless_best"]==t.cleared,"best")
		g.city()
		await process_frame
		expect(g.endless.damage_scale()==1.,"force reset")
	g.hud.open("finder")
	await process_frame
	var j=g.hud.find_child("ExpeditionJournal",true,false)
	for id in [0,9,18,19,20,10,17,0]:
		j.select_destination(id)
		expect(j.selected_id==id and j._destination.text==g.routes[id].name,"journal selection")
		var row:int=j._list.get_selected_items()[0]
		j._list.item_selected.emit(row)
		expect(j.selected_id==id and j._list.get_item_text(row)==g.routes[id].name,"item row")
		expect(j._list.item_count==(8 if id in g.SeaRoutes.RAIDS else 13),"category")
		if id>=18:expect(j._panoramas[id]!=null and j._enter.text=="Enter dungeon","new art")
	g.hud.close()
	g.profile.mount_sizes={}
	for id in g.MOUNTS.size():
		g.profile.mount=id
		g.riding=true
		g.rebuild_player()
		var preset=load("res://code/mount_stature.gd")
		var scale:float=preset.NATIVE[id]*(5. if id in preset.DRAGONS else 1.)
		expect(is_equal_approx(g.mounted.scale.x,scale),"scale %d"%id)
		for mode in [true,false]:
			g.set_camera_view(mode)
			g.world.initialized=false
			g.world.follow(g.player.position,0.,true)
			var seat:=g.mounted.get_node("Joint0/Joint1") as Node3D
			var eye:Vector3=seat.to_global(Vector3(0,1.425+preset.rise(id),-.116))
			expect(g.world.camera.is_position_in_frustum(eye),"seat %d %s"%[id,mode])
		if id in [0,2,12,16,30,31,32]:
			for destination in [10,0]:
				g.gates.travel(g,destination)
				g.gates.crossing(g,.5)
				var expected:float=scale*.2 if id in preset.DRAGONS and destination==10 else scale
				expect(g.gates.current==destination and g.riding and is_equal_approx(g.mounted.scale.x,expected),"gate %d %d"%[id,destination])
				await process_frame
	expect(not FileAccess.file_exists("user://lysmer.cfg") and not FileAccess.file_exists("user://free-flight.cfg"),"save isolation")
	print("LEVIATHAN tests=",assertions," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)

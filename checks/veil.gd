extends SceneTree
# Exercise input through the viewport. Never open a normal player profile.
var g
var failures:=[]
var assertions:=0

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/veil-") or OS.get_cmdline_user_args()!=PackedStringArray(["--study"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,msg:String):
	assertions+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)

func key(code:Key):
	for pressed in [true,false]:
		var e:=InputEventKey.new()
		e.pressed=pressed
		e.keycode=code
		e.physical_keycode=code
		root.push_input(e,true)

func _start():
	if FileAccess.file_exists("user://lysmer.cfg"):quit(3);return
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if g.QA or g.free_flight:quit(3);return
	var sc=g.schools
	var a=g.arena
	var icons:={}
	var titles:={}
	for which in [4,5]:
		key(KEY_T)
		expect(a.choosing,"open schools")
		await process_frame
		a.view._layout()
		for i in range(1,6):
			var box:Rect2=a.view._boxes["class%d"%i]
			expect(a.view._at(box.get_center())=="class%d"%i,"class button %d"%i)
			expect(not box.intersects(a.view._boxes.close),"footer")
		key(KEY_F7 if which==4 else KEY_F8)
		var school:int=sc.ASPECT_SCHOOLS[which]
		expect(not a.choosing and g.profile.school==school and g.profile.aspect==which,"keyboard choice "+str(which))
		var save:=ConfigFile.new()
		expect(save.load("user://lysmer.cfg")==OK and save.get_value("wizard","aspect")==which,"save class")
		g.profile.aspect=0
		g.load_profile()
		expect(sc.title(school)==sc.ASPECTS[which],"restore class")
		for index in 4:expect(not sc.focus_text(index).is_empty(),"focus")
		for slot in range(1,6):
			var icon=a.view._preview_icon(school,0,slot,which)
			icons[icon.get_instance_id()]=true
			titles[sc.book(school)[slot-1].title]=true
			expect(icon.get_width()==112 and icon!=a.view._preview_icon(school,0,slot,0),"distinct crest")
			g.social_magic.ready[slot]=0.
			g.cast(slot,true)
		g.set_camera_view(which==4)
		g.join(0 if which==4 else 10,false)
		var boss=g.enemies[0]
		g.selected_enemy=boss
		boss.hp=1.e7
		boss.max_hp=boss.hp
		g.hp=g.armour*.35
		expect(sc.echo_until==0.,"fresh entry")
		for slot in [1,2,4,3,5]:
			g.mana=100.
			g.charge=100.
			var hp:float=g.hp
			if which==5 and slot==3:
				g.cast(6)
				expect(sc.echo_ready(),"shadow primed by dash")
				g.dodge_time=0.
				g.mana=0.
				g.cast(3,true)
				expect(sc.echo_ready(),"lack of mana keeps shadow")
				g.mana=100.
			if slot==5:boss.hp=boss.max_hp*.32
			var before:float=boss.hp
			g.cast(slot,true)
			expect(g.cooldowns[slot]>0. and boss.hp<before,"instant %d/%d"%[which,slot])
			var wanted:float=sc.base_hit(school,which,slot)
			if slot==3:wanted*=sc.burst_multiplier()*(1.5 if which==5 else 1.)
			if slot==5 and which==4:wanted*=1.4
			var actual:float=before-boss.hp
			expect(absf(actual-g.hud.fight_hud._damage(wanted,true))<1.,"damage %d/%d %f"%[which,slot,actual])
			if slot in [2,4]:
				expect(sc.resonance_left(boss)>0. and sc.burst_count()>0,"prepare combo")
			if slot==3:
				expect(sc.resonance_left(boss)<=0. and not sc.echo_ready(),"consume combo")
				expect(g.hp>hp if which==4 else g.hp==hp,"soul healing")
			expect(g.hud.fight_hud.spell_detail(slot-1).title==sc.book(school)[slot-1].title,"tooltip")
		g.city()
		await process_frame
		for fmt in [2,3,222]:
			g.quick_arena(fmt)
			var hero=a.units[0]
			var other=a.units[a.target]
			other.node.position=hero.node.position+Vector3(.32,0.,.04)
			expect(hero.aspect==which,"arena aspect")
			hero.hp=2000.
			for i in [1,2,4,3,5]:
				other.hp=a.VITALITY
				hero.cd[i]=0.
				if i==3 and which==5:sc.after_step()
				expect(a._cast(0,i,a.target),"arena cast %d/%d/%d"%[fmt,which,i])
				expect(other.hp<a.VITALITY,"arena strike")
				if i==3:
					expect(not sc.echo_ready(),"arena echo spent")
					expect(hero.hp>2000. if which==4 else hero.hp==2000.,"arena reaping")
			a.leave()
			await process_frame
	expect(icons.size()==10 and titles.size()==10,"ten different actions")
	sc.after_step()
	g.clock+=3.1
	expect(not sc.echo_ready(),"echo expires")
	sc.after_step()
	sc.choose(2)
	expect(sc.echo_until==0. and not sc.uses_marks(2),"ordinary Storm")
	g.profile.aspect=999
	expect(sc.aspect_for(2)==0,"invalid aspect")
	sc.choose(6)
	expect(sc.title(6)==sc.paths.TITLES[g.profile.healing_path],"healer intact")
	print("VEIL tests=",assertions," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)

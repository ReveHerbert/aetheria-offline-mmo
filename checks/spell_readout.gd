extends SceneTree
# Exercise input through the viewport. Never open a normal player profile.
var g
var failures:=[]
var assertions:=0

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/rail-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,msg:String):
	assertions+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)

var hud
var rail
var boss:Dictionary
var sc

func prime(kind:int,aspect:int=0):
	if aspect:sc.choose_class(aspect)
	else:sc.choose(kind)
	g.hp=g.armour*.25
	g.charge=61.99
	g.mana=100.
	g.dodge_time=0.
	g.profile.focus=2
	g.selected_enemy=boss
	for i in range(1,8):g.cooldowns[i]=0.
	for e in g.enemies:
		e.resonance=-1
		e.frozen=0.
		e.mark=0.
	g.starfall_result.clear()
	g.harbor_pad.using_pad=false
	sc.ward=0.
	sc.echo_until=0.
	g.powers.reset()

func check(label:String,key:String,when:String=""):
	g.hud.refresh(.1)
	var desc:String=rail.accessibility_name
	expect(rail.visible and rail.caption.contains(label),"expected "+label+" found "+desc)
	expect(rail.binding==key,"expected key "+key+" found "+desc)
	expect(rail.width_at(rail.type_size)<=rail.available(),"width "+desc)
	expect(when.is_empty() or rail.duration.contains(when),"expected time "+when+" found "+desc)
	expect(rail.fraction>=0. and rail.fraction<=1. and rail.charge==floori(g.charge),"gauges "+desc)
	expect(desc.contains(rail.caption) and (rail.duration.is_empty() or desc.contains(rail.duration)),"accessibility "+desc)

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	g.join(0,false)
	await process_frame
	hud=g.hud.fight_hud
	rail=hud.readout
	sc=g.schools
	boss=g.enemies[0]
	var guard:Dictionary=g.enemies[1]
	var count:int=g.enemies.size()
	for i in count:
		var e=g.enemies[i]
		e.max_hp=1000000.
		e.hp=e.max_hp
		e.node.position=boss.node.position+Vector3.RIGHT*.5*i
	for scale in 3:
		g.hud.set_combat_scale(scale)
		expect(rail.mouse_filter==Control.MOUSE_FILTER_IGNORE and rail.get_parent()==hud.belt,"click through")
		expect(Rect2(Vector2.ZERO,hud.belt.size).encloses(rail.get_rect()),"inside bar")
		for icon in hud.spells:expect(not icon.get_rect().intersects(rail.get_rect()),"spell access")
	for asp in [0,1,2,3,4,5]:
		for base in ([0,1,5] if asp==0 else [0]):
			prime(base,asp)
			g.cast(2,true)
			var window:Vector2=sc.burst_window()
			expect(window.x==count and sc.burst_count()==count,"area count "+str(asp))
			check(sc.mark_label(g.profile.school),"3")
			expect(rail.caption.contains("2.5×"),"charged mark")
			g.cooldowns[3]=.1
			check(sc.mark_label(g.profile.school),"")
			g.cooldowns[3]=0.
			g.mana=0.
			check(sc.mark_label(g.profile.school),"")
			g.mana=100.
			if asp==3:guard.mark=.19
			else:guard.resonance_end=g.clock+.19
			check(sc.mark_label(g.profile.school),"3","0.1 s")
			if asp==3:guard.mark=.09
			else:guard.resonance_end=g.clock+.09
			check(sc.mark_label(g.profile.school),"3","<0.1 s")
			if asp==4:
				var heal:float=sc.personal_healing(sc.soul_restore(count))
				expect(rail.caption.contains("+%d HP"%floori(heal)),"soul forecast")
				var hp:float=g.hp
				g.cast(3,true)
				expect(is_equal_approx(g.hp-hp,heal),"soul payment")
			if asp==5:
				g.harbor_pad.using_pad=true
				g.harbor_pad._sony=true
				sc.after_step()
				check("3.75×","Tri")
				expect(sc.burst_label(true)=="3.75×" and sc.burst_label()=="2.5×","echo on target")
				g.cooldowns[3]=1.
				g.charge=100.
				check("Afterimage","R1","3.0 s")
				expect(rail.caption.contains("1.5×"),"parade excludes marks")
				g.cast(5,true)
				expect(not sc.echo_ready() and sc.burst_count()==count,"echo consumed")
	prime(3)
	for scheme in [1,2,0]:
		g.harbor_pad.using_pad=scheme!=0
		g.harbor_pad._sony=scheme==2
		g.hud.refresh(.1)
		var keys:Array=hud.active_bindings
		expect("Hold "+keys[0]+" " in hud.spell_detail(0).description,"basic repeat "+keys[0])
		expect(("cursor" in hud.spell_detail(4).description)==(scheme==0),"aim "+keys[4])
		var dash:String=hud.spell_detail(5).description
		expect(keys[5] in dash and ("Space" in dash)==(scheme==0),"dash "+keys[5])
		boss.shell_open_until=g.clock+2.
		boss.mark=0.
		expect(hud.bell_cue().hint.begins_with("["+keys[1]+"]"),"mark "+keys[1])
		boss.mark=2.
		expect(hud.bell_cue().hint.begins_with("["+keys[2]+"]"),"shatter "+keys[2])
		expect(hud.pearl_followup(2.).begins_with("["+keys[2]+"]"),"iris "+keys[2])
		boss.shell_open_until=0.
		boss.mark=.1
		g.hud.refresh(.1)
		var star:Dictionary=hud.spell_detail(2).starfall
		expect(star.state=="late" and star.get("mark_key")==keys[1],"reapply "+keys[1])
		boss.mark=0.
		boss.vaelora=true
		boss.rime_open_until=g.clock+2.
		expect(hud.rime_cue().hint.begins_with("["+keys[3]+"]"),"rime "+keys[3])
		boss.erase("vaelora")
		boss.erase("rime_open_until")
	g.mark_for_shatter(boss)
	boss.mark=.15
	check("fade","")
	boss.mark=g.FALLING_STAR_FLIGHT+.25
	check("Shatter","3","0.2 s")
	g.cast(3,true)
	check("Falling Star","")
	g.FallingStar.advance(g,.7)
	check("Shattered","")
	prime(2)
	guard.node.position.x+=10.
	check("%d in reach"%(count-1),"4")
	guard.node.position.x-=10.
	check("%d in reach"%count,"4")
	for spec in [[1,0,"Ice","3.8 s"],[1,1,"Party","3.8 s"],[4,0,"Party","3.0 s"],[0,2,"Party","6.0 s"]]:
		prime(spec[0],spec[1])
		g.cast(4,true)
		check(spec[2],"",spec[3])
	for path in 6:
		prime(6)
		sc.select_path(path)
		g.hp=g.armour
		for a in g.companions:a.hp=a.max_hp
		g.heal_slot=-2
		check("Party at full health","")
		var ally:Dictionary=g.companions[0]
		ally.hp=ally.max_hp*.05
		check("Auto","2")
		g.heal_slot=1
		check("Full","")
		g.heal_slot=0
		check(ally.tag,"2")
		if path==2:expect(rail.caption.contains("+33%"),"holy")
		if path==3:expect(rail.caption.contains("Echo"),"mist")
		g.cast(2,true)
		check(ally.tag,"")
		if path==1:expect(rail.caption.contains("+4 pulses"),"nature pulses")
		if path==4:expect(rail.caption.contains("1/3 buds"),"bloom")
		if path==5:expect(not rail.caption.contains("pulse"),"water redirect")
		ally.hp=ally.max_hp*.05
		g.heal_slot=-2
		g.cast(4,true)
		check(ally.tag,"","Ward")
	prime(5)
	g.charge=100.
	check("Ready","5")
	g.powers._protect(g,-1,50.,4.)
	g.hud.refresh(.1)
	expect(not rail.visible and hud.barrier_notice.visible,"legendary has priority")
	g.powers.reset()
	g.hp=0.
	g.hud.refresh(.1)
	expect(not rail.visible,"spectator")
	g.hp=g.armour
	check("Ready","5")
	g.hud.open("layout")
	g.hud.refresh(.1)
	expect(not rail.is_visible_in_tree(),"editing")
	g.hud.finish_layout()
	check("Ready","5")
	g.city()
	g.join(10,false)
	await process_frame
	boss=g.enemies[0]
	prime(6)
	sc.select_path(4)
	g.heal_slot=-2
	g.hp=g.armour
	for a in g.companions:a.hp=a.max_hp
	expect(g.companions.size()==19,"raid")
	var topped_off:=0
	var wounded:=0
	for path in [4,1,3,2,5,0]:
		sc.select_path(path)
		for a in g.companions:
			a.hp=a.max_hp*.05
			g.cooldowns[2]=0.
			g.cooldowns[4]=0.
			g.mana=100.
			g.cast(4,true)
			check(a.tag,"2","Ward")
			expect(rail.caption.contains("%d%%"%hud.PartyFrames.health_percentage(a.hp/a.max_hp)),"portrait before heal "+a.tag)
			var before:float=a.hp
			g.cast(2,true)
			expect(a.hp>before and a.hp<=a.max_hp,"effective heal "+a.tag)
			if a.hp>=a.max_hp:
				# Auto releases a fully healed patient. A manual selection stays visible.
				topped_off+=1
				check("Party ward","","3.0 s")
			else:
				wounded+=1
				check(a.tag,"","Ward")
				expect(rail.caption.contains("%d%%"%hud.PartyFrames.health_percentage(a.hp/a.max_hp)),"portrait rounding "+a.tag)
			a.hp=a.max_hp
			g.heal_slot=a.slot
			check(a.tag,"","Ward")
			expect("Full" in rail.caption,"pinned after heal "+a.tag)
			g.heal_slot=-2
	expect(topped_off>0 and wounded>0 and topped_off+wounded==114,"both post-heal states")
	print("After 114 heals: full=",topped_off," wounded=",wounded)
	print("SPELL_READOUT checks=",assertions," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)

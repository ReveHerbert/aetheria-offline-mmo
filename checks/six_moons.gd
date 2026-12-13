extends SceneTree
var g
var failures:=[]
var checks:=0
func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--tide-check"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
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
	var m=load("res://code/six_moons.gd").new()
	for due in [["2023-08-31","2024-02-29"],["2026-08-31","2027-02-28"],["2026-12-13","2027-06-13"],["2026-05-31","2026-11-30"]]:
		var start:=Time.get_unix_time_from_datetime_string(due[0]+"T13:12:34")
		var end:=Time.get_unix_time_from_datetime_string(due[1]+"T13:12:34")
		m.restore({},0,start)
		m.earn(10000,start)
		expect(m.finish==end,"period "+str(due))
		var rank:int=m.rank
		var seal:int=m.tier(5)
		m.earn(5,end-1)
		expect(m.points==10005,"boundary before")
		m.earn(10,end)
		expect(m.points==10 and m.number==2 and m.best==rank and m.tier(5)==seal,"boundary")
		m.restore(m.state(),10015,end+1)
		expect(m.points==10 and m.best==rank and m.number==2,"reload")
	for i in 181:
		m.best=i
		expect(m.rank_for(m.threshold(i))==i,"rank "+str(i))
		if i>0:expect(m.rank_for(m.threshold(i)-1)==i-1,"below")
		for j in 9:
			var n:=0
			for c in 6:
				if i>=30*c+m.SEALS[j]:n+=1
			expect(m.tier(m.ORDER[j])==n,"tier "+str(i))
	expect(m.threshold(180)==m.TOTAL,"total")
	m.restore({"start":"bad","points":9223372036854775807,"best":180},0,1234)
	expect(m.points==0 and m.best==0,"corrupt")
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	var s=g.season
	expect(s.xp==0 and not g.free_flight,"fresh normal profile")
	s.award(3150)
	for id in 9:
		expect(s.open_chest(id),"open")
		if not s.wearing(id):expect(s.toggle(id),"wear")
	var prior:float=s.power()
	s.award(135000-3150)
	print("SUIT ",s.power()," ",s.mending()," ",g.armour)
	expect(s.moons.best==180 and s.equipped==511,"max")
	expect(s.power()>prior and is_equal_approx(s.power(),2.64) and is_equal_approx(s.mending(),2.44) and g.armour==7320,"full suit")
	g.hud.open("equipment")
	var sheet=g.hud.modal.find_child("Moonwake",true,false)
	sheet._guide()
	sheet._track()
	for i in 6:
		sheet._chapter(i)
		await process_frame
		for j in 9:
			expect(sheet.get_node("Level%d"%s.ORDER[j]).text=="Rank %d"%(i*30+s.moons.SEALS[j]),"chest level")
	sheet._choose(5)
	expect(sheet.effect.visible and sheet.effect.text.contains("Blue Hour"),"enhancement")
	g.hud.close()
	g.direct_mode=true
	g.join(3)
	var before:int=s.xp
	for enemy in g.enemies.duplicate():
		if enemy.boss:continue
		g.hit(enemy,9999999.,false)
		g.hit(enemy,9999999.,true)
		before+=10
		expect(s.xp==before,"companion kill")
	g.hit(g.enemies[0],9999999.,true)
	g.hit(g.enemies[0],9999999.,true)
	before+=10
	expect(s.xp==before,"boss")
	for i in 8:g._physics_process(.01667)
	before+=s.expedition_xp(3,false)
	expect(s.xp==before,"plus completion bonus")
	g.city()
	for mode in [2,3,222,5]:
		g.quick_arena(mode)
		var a=g.arena
		expect(a.state=="battle","battle "+str(mode))
		var foe=a.units.back()
		foe.immune=0.
		a._hurt(a.units[1],foe,999999.)
		a._hurt(a.units[0],foe,999999.)
		before+=10
		expect(s.xp==before,"team kill "+str(mode))
		a.units[1].immune=0.
		a._hurt(a.units[a.size_mode],a.units[1],999999.)
		expect(s.xp==before,"rival kill")
		a.leave()
		await process_frame
		expect(s.xp==before,"no quit bonus")
	expect(g.save()==OK,"saved")
	s.xp=1
	s.moons.best=1
	g.load_profile()
	s.setup(g)
	expect(s.xp==before and s.moons.best==180 and s.equipped==511 and s.moons.number==1,"saved gear "+str(s.xp)+"/"+str(before))
	print("SEASON checks=",checks," errors=",failures," xp=",s.xp)
	g.end_session(0 if failures.is_empty() else 1)

extends SceneTree
var checks:=0
var failed:=0
var hits:=[]
func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",label)
func _initialize():
	call_deferred("run")
func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/work/checks/cypress-") or not "--free-flight" in OS.get_cmdline_user_args() or DisplayServer.get_name()!="headless":
		quit(2)
		return
	var g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	await process_frame
	g.hud.close()
	g.hud.open("settings")
	for i in 6:await process_frame
	var menu=g.hud.modal.find_child("GraphicsMenu",true,false)
	var env:Environment=g.world.environment_node.environment
	print("Menu ",menu.size," panel ",g.hud.modal.size," viewport ",root.get_visible_rect())
	for child in g.hud.modal.find_children("*","Control",true,false):
		if not child.is_visible_in_tree() or not (child is Label or child is Button): continue
		var rect:Rect2=child.get_global_rect()
		check(root.get_visible_rect().grow(1.).encloses(rect),"onscreen "+str(child.name))
		check(g.hud.modal.get_global_rect().grow(1.).encloses(rect),"inside "+str(child.name))
	check(menu.soothing.text=="On" and env.adjustment_enabled and is_equal_approx(env.glow_hdr_scale,1.24) and g.magic.soothing,"default")
	menu.soothing.pressed.emit()
	check(not g.profile.soothing and not g.magic.soothing and menu.soothing.text=="Off" and not env.adjustment_enabled and env.glow_hdr_scale==2.,"off")
	g.spell_sound(0,1)
	check(g.magic.press_age(1)==1.,"disabled")
	g.free_flight=false
	g.save_path="user://ComfortTest.cfg"
	menu.soothing.pressed.emit()
	check(g.profile.soothing and g.magic.soothing,"on")
	g.profile.soothing=false
	g.load_profile()
	check(g.profile.soothing and g.magic.soothing,"saved")
	menu.soothing.pressed.emit()
	g.profile.soothing=true
	g.load_profile()
	check(not g.profile.soothing and not g.magic.soothing,"saved off")
	var cfg:=ConfigFile.new()
	cfg.load(g.save_path)
	cfg.set_value("wizard","soothing","oops")
	cfg.save(g.save_path)
	g.load_profile()
	check(g.profile.soothing and g.magic.soothing,"bad data")
	g.hud.close()
	g.magic.clear()
	g.spell_sound(3,3,true)
	check(g.magic.press_age(3)==1.,"no companion press")
	g.profile.school=3
	g.cast(1,true)
	check(g.magic.press_age(1)==0.,"accepted")
	g.magic.advance(.052)
	g.cast(1,true)
	check(is_equal_approx(g.magic.press_age(1),.052),"cooldown press rejected")
	g.magic.clear()
	check(g.magic.press_age(1)==1.,"clear")
	g.magic.contacts.landed.connect(func(f,p):hits.append([f,p]))
	var c=g.magic.contacts
	c.strike(g.magic,Vector3.UP,Vector3.FORWARD,2,1.22,.13)
	check(hits.is_empty() and not c.active[0].visual.visible,"pending")
	g.magic.advance(.12)
	check(hits.is_empty(),"no early tone")
	g.magic.advance(.02)
	check(hits.size()==1 and hits[0][0]==2 and c.active[0].visual.visible,"arrived")
	g.magic.advance(.03)
	check(hits.size()==1,"only once")
	c.clear()
	c.strike(g.magic,Vector3.UP,Vector3.FORWARD,2,1.22,.13)
	g.magic.clear()
	g.magic.advance(.2)
	check(hits.size()==1,"canceled")
	g.music._next_touch=0
	var last=g.music._strike
	for i in 10:c.strike(g.magic,Vector3(i*3.,1,1),Vector3.FORWARD,2,1.22)
	check(hits.size()==11 and g.music._strike==(last+1)%5,"one tone per burst")
	g.magic.clear()
	var energies:=[]
	for enabled in [true,false]:
		g.profile.soothing=enabled
		g.graphics.apply_soothing()
		g.magic.Litany.cast(g.magic,2,2,0,0,Vector3.UP,Vector3.FORWARD,Vector3.FORWARD)
		energies.append(g.magic.flashes.back().node.energy)
		g.magic.clear()
	check(energies[0]<energies[1]*.6,"light peak")
	print("Lamps ",energies," hits ",hits.size())
	g.profile.soothing=true
	g.graphics.apply_soothing()
	for school in 7:
		g.profile.school=school
		g.profile.aspect=0
		for slot in range(1,6):
			g.social_magic.reset()
			g.cast(slot,true)
			check(g.magic.press_age(slot)==0.,"school %d slot %d"%[school,slot])
			for i in 20:
				g.magic.advance(.016)
			g.hud.refresh(.016)
			check(g.magic.press_age(slot)>.3,"settled")
			g.magic.clear()
			g.social_magic.reset()
	print("RESULT ",checks," checks ",failed," failed")
	g.ending_session=true
	g.release_audio()
	g.queue_free()
	for i in 4:await process_frame
	quit(1 if failed else 0)

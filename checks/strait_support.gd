extends "strait_skirmish.gd"

func keyboard(code:Key):
	for pressed in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=pressed
		root.push_input(event,true)

func pad(code:JoyButton):
	for pressed in [true,false]:
		var event:=InputEventJoypadButton.new()
		event.button_index=code
		event.pressed=pressed
		root.push_input(event,true)

func _play():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	a=g.arena
	for mmo in [false,true]:
		g.set_camera_view(mmo)
		keyboard(KEY_I)
		await process_frame
		var journal=g.hud.modal.find_child("ExpeditionJournal",true,false)
		if journal==null or g.hud.page!="finder":
			check(false,"open instances")
			break
		journal._choose_role(true,2)
		journal.find_child("OpenArena",true,false).pressed.emit()
		await process_frame
		check(a.state=="lobby","I to PvP")
		keyboard(KEY_G)
		await process_frame
		check(a.units.size()==20 and a.state=="battle","10v10")
		if a.units.size()!=20:break
		var count:=[0,0]
		for u in a.units:
			if u.school==a.Schools.HEALER:count[u.team]+=1
		check(a.units[0].school==a.Schools.HEALER and count==[2,2],"two healers each")
		for i in 10:
			click("unit%d"%i)
			check(a.heal_target==i,"friendly click %d"%i)
		pad(JOY_BUTTON_DPAD_DOWN)
		check(a.heal_target==-1,"pad auto")
		for i in 10:
			pad(JOY_BUTTON_DPAD_DOWN)
			check(a.heal_target==i,"pad %d"%i)
		var last:Dictionary=a.units[9]
		last.node.position=g.player.position+Vector3.RIGHT
		last.hp*=.5
		var old:float=last.hp
		keyboard(KEY_2)
		check(last.hp>old and a.units[0].healing>0,"heal portrait 10")
		var before:int=g.season.xp
		a._hurt(a.units[19],last,1.e6)
		check(a.heal_target==-1 and g.season.xp==before,"fallen ally")
		a._hurt(a.units[8],a.units[18],1.e6)
		await process_frame
		var tally=g.get_node("MoonTally")
		tally.refresh()
		check(g.season.xp==before+10 and tally._value==g.season.xp and tally._panel.is_visible_in_tree(),"support team XP")
		pad(JOY_BUTTON_START)
		check(a.state=="paused","pause")
		pad(JOY_BUTTON_BACK)
		await process_frame
		check(a.state=="lobby","pad lobby")
		pad(JOY_BUTTON_B)
		await process_frame
		check(g.town and a.state=="" and g.season.xp==before+10,"exit without bonus")
	print("STRAIT support checks=",n," failures=",bad)
	g.end_session(0 if bad.is_empty() else 1)

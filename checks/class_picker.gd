extends SceneTree
var g
var a
var v
var n:=0
var bad:=[]
var modes:=[]
var roster:=0
func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or "/work/checks/cypress-" not in home or "--tide-check" not in OS.get_cmdline_user_args() or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")
func expect(ok:bool,msg:String):
	n+=1
	if not ok and msg not in bad:
		bad.append(msg)
		print("FAIL ",msg)
func key(code:Key):
	for down in [true,false]:
		var ev:=InputEventKey.new()
		ev.physical_keycode=code
		ev.keycode=code
		ev.pressed=down
		root.push_input(ev,true)
func pad(code:JoyButton):
	for down in [true,false]:
		var ev:=InputEventJoypadButton.new()
		ev.device=32
		ev.button_index=code
		ev.pressed=down
		root.push_input(ev,true)
func at(keyname:String,hit:=true):
	v._layout()
	var r:Rect2=v._boxes[keyname]
	var p:Vector2=v.get_global_transform_with_canvas()*(v._origin+r.get_center()*v._zoom)
	expect(v.pick(p)==keyname,"pointer "+keyname)
	var motion:=InputEventMouseMotion.new()
	motion.position=p
	motion.relative=Vector2(1.,1.)
	root.push_input(motion,true)
	if hit:
		for down in [true,false]:
			var e:=InputEventMouseButton.new()
			e.position=p
			e.pressed=down
			e.button_index=MOUSE_BUTTON_LEFT
			root.push_input(e,true)
func verify_form(wyvern:bool,label:String):
	expect(g.profile.nacrewing==wyvern,label+" profile")
	expect(g.profile.school==1 and g.profile.aspect==0,label+" school")
	expect(g.nacre_body.active()==wyvern,label+" figure")
	expect((g.schools.book(1)[0].title=="Rimewake")==wyvern,label+" book "+str(g.schools.book(1)[0].title))
	if a.state=="battle":
		expect(a.units[0].school==1 and a.units[0].nacrewing==wyvern,label+" actor")
func show():
	if a.state!="lobby":key(KEY_T)
	expect(a.choosing or a.state=="lobby","T "+str(modes.back()))
func cycle(mode:String):
	modes.append(mode)
	var before:Array=[g.player,g.player.position,g.hp,g.mana,g.charge,g.cooldowns.duplicate(),a.time_left,g.season.xp]
	if a.state=="battle":before.append([a.units[0].hp,a.units[0].cd.duplicate()])
	show()
	key(KEY_2)
	verify_form(false,mode+" frost")
	show()
	at("nacre",false)
	expect(a.preview_nacre and not g.profile.nacrewing,mode+" preview dragon")
	expect(v._preview_icon(1,0,1)==load("res://code/nacre_icons.gd").icon(1),mode+" dragon emblem")
	at("nacre")
	verify_form(true,mode+" dragon")
	show()
	at("school1",false)
	expect(not a.preview_nacre and g.profile.nacrewing,mode+" preview frost")
	expect(v._preview_icon(1,0,1)==v.SpellArt.icon(1,1,0,0),mode+" frost emblem")
	at("school1")
	verify_form(false,mode+" plain")
	show()
	key(KEY_F9)
	verify_form(true,mode+" F9")
	show()
	pad(JOY_BUTTON_DPAD_UP)
	expect(a.preview_aspect==5 and not a.preview_nacre,mode+" previous")
	pad(JOY_BUTTON_DPAD_DOWN)
	expect(a.preview_nacre,mode+" next")
	pad(JOY_BUTTON_DPAD_DOWN)
	expect(a.preview==0 and not a.preview_nacre,mode+" wrap")
	pad(JOY_BUTTON_X)
	expect(g.profile.school==0 and not g.profile.nacrewing,mode+" controller equip")
	for i in 7:
		show()
		key(KEY_1+i)
		expect(g.profile.school==i and g.profile.aspect==0 and not g.profile.nacrewing,mode+" school"+str(i))
	for i in 5:
		show()
		key([KEY_8,KEY_9,KEY_0,KEY_F7,KEY_F8][i])
		expect(g.profile.aspect==i+1 and not g.profile.nacrewing,mode+" class"+str(i))
	for i in 6:
		show()
		key(KEY_F1+i)
		expect(g.profile.school==6 and g.profile.healing_path==i and not g.profile.nacrewing,mode+" healer"+str(i))
	show()
	key(KEY_F9)
	verify_form(true,mode+" healer to wyvern")
	var after:Array=[g.player,g.player.position,g.hp,g.mana,g.charge,g.cooldowns.duplicate(),a.time_left,g.season.xp]
	if a.state=="battle":after.append([a.units[0].hp,a.units[0].cd.duplicate()])
	expect(before==after,mode+" resources or pose changed")
	roster+=19
# Fail an actual ConfigFile write inside this disposable profile. A failed
# selection must leave the previous form, pending spells and save intact.
func save_retry():
	var real:String=g.save_path
	var missing:String=OS.get_environment("APPDATA").path_join("missing/lysmer.cfg")
	g.schools.choose_class(5)
	for binding in [KEY_F9,KEY_2,KEY_F3,KEY_F6,KEY_F7]:
		key(KEY_T)
		var before:Array=[g.profile.school,g.profile.aspect,g.profile.healing_path,g.profile.nacrewing,
			g.profile.wizard_school,g.profile.wizard_aspect,g.nacre_body.active(),g.schools.book(g.profile.school)[0].title]
		g.schools.ward=1.5
		g.save_path=missing
		key(binding)
		g.save_path=real
		var after:Array=[g.profile.school,g.profile.aspect,g.profile.healing_path,g.profile.nacrewing,
			g.profile.wizard_school,g.profile.wizard_aspect,g.nacre_body.active(),g.schools.book(g.profile.school)[0].title]
		expect(before==after,"save rollback "+str(binding))
		expect(a.choosing and g.hud.page=="schools" and g.schools.ward==1.5,"keep selection open "+str(binding))
		expect(a.book_error,"save warning "+str(binding))
		expect(not FileAccess.file_exists(missing),"no fallback save")
		if not a.choosing:key(KEY_T)
		key(binding)
		expect(not a.choosing and not a.book_error,"close after retry")
		match binding:
			KEY_F9:verify_form(true,"retry wyvern")
			KEY_2:verify_form(false,"retry frost")
			KEY_F3:expect(g.profile.school==6 and g.profile.healing_path==2,"retry holy")
			KEY_F6:expect(g.profile.school==6 and g.profile.healing_path==5,"retry water")
			KEY_F7:expect(g.profile.aspect==4 and not g.profile.nacrewing,"retry reaper")
	key(KEY_I)
	var journal=g.hud.modal.find_child("ExpeditionJournal",true,false)
	if is_instance_valid(journal):
		g.save_path=missing
		key(KEY_F4)
		expect(g.profile.school==5 and g.profile.aspect==4 and g.profile.healing_path==5 and journal._damage.button_pressed,"instances rollback")
		g.save_path=real
		key(KEY_F4)
		expect(g.profile.school==6 and g.profile.healing_path==3 and journal._healer.button_pressed,"instances retry")
	else:expect(false,"open instances")
	key(KEY_ESCAPE)
	g.schools.ward=0.
	expect(not g.set_nacrewing(true,2,false,true),"do not bypass the picker")

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	a=g.arena
	v=a.view
	if "--reload" in OS.get_cmdline_user_args():
		verify_form(true,"fresh boot")
		expect(g.profile.nacre_skin==2 and g.profile.wizard_aspect==5 and g.profile.wizard_school==2,"stored skin and wizard")
		key(KEY_F9)
		expect(g.nacre_choice.active,"wardrobe")
		key(KEY_0)
		key(KEY_ENTER)
		expect(not g.profile.nacrewing and g.profile.aspect==5,"previous wizard")
		_done()
		return
	if "--restore" in OS.get_cmdline_user_args():
		expect(not g.profile.nacrewing and g.profile.aspect==5 and g.profile.school==2,"wizard persisted after second reload")
		_done()
		return
	save_retry()
	if "--retry" in OS.get_cmdline_user_args():
		_done()
		return
	cycle("college")
	g.quick_instance(false)
	cycle("dungeon")
	g.city()
	g.quick_instance(true)
	cycle("raid")
	g.city()
	g.endless.start(g,5)
	cycle("endless")
	g.city()
	a.open()
	cycle("lobby")
	a.start()
	cycle("2v2")
	key(KEY_ESCAPE)
	cycle("paused")
	key(KEY_ESCAPE)
	a.leave()
	for id in [3,5,222]:
		g.quick_arena(id)
		expect(a.state=="battle" and a.format_id()==id,"format "+str(id))
		cycle(str(id))
		a.leave()
	a.battleground(true)
	cycle("strait")
	a.leave()
	g.profile.nacre_skin=2
	key(KEY_T)
	key(KEY_F8)
	key(KEY_T)
	key(KEY_F9)
	var cfg:=ConfigFile.new()
	expect(cfg.load(g.save_path)==OK and cfg.get_value("wizard","school")==2 and cfg.get_value("wizard","aspect")==5 and cfg.get_value("wizard","nacrewing"),"legacy profile shape")
	_done()
func _done():
	print("CLASS_MENU checks=",n," failures=",bad.size()," entries=",roster," modes=",modes)
	g.end_session(0 if bad.is_empty() else 1)

extends SceneTree

# Drive the actual input route. A pressed signal alone cannot detect a release
# swallowed by the next scene or a stuck button when the journal reopens.
var game
var journal
var checks:=0
var failed:=[]

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	var profile:=ProjectSettings.globalize_path("user://").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or not profile.begins_with(home+"/") or OS.get_cmdline_user_args()!=PackedStringArray(["--tide-check"]):
		quit(3)
		return
	call_deferred("_probe")

func check(ok:bool,what:String):
	checks+=1
	if not ok:
		print("FAIL ",what)
		failed.append(what)

func pad(code:JoyButton,down:bool):
	var e:=InputEventJoypadButton.new()
	e.button_index=code
	e.pressed=down
	root.push_input(e,true)

func press(code:JoyButton):
	pad(code,true)
	pad(code,false)

func key(code:Key):
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=code
		e.keycode=code
		e.pressed=down
		root.push_input(e,true)

func table():
	return game.get_node_or_null("TableMatch")

func wait_ui():
	for i in 3:await process_frame

func _probe():
	game=load("res://realm.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await wait_ui()
	key(KEY_I)
	await wait_ui()
	journal=game.hud.modal.find_child("ExpeditionJournal",true,false)
	if not journal or game.hud.page!="finder":
		print("FAIL journal")
		game.end_session(1)
		return
	var xp:int=game.season.xp
	for launcher in ["CardDuel","CastawayTable","TwinLights"]:
		var btn:Button=journal.find_child(launcher,true,false)
		if not btn:
			check(false,"missing "+launcher)
			continue
		btn.grab_focus()
		for attempt in 2:
			pad(JOY_BUTTON_A,true)
			await process_frame
			pad(JOY_BUTTON_A,false)
			await wait_ui()
			check(paused and table()!=null,"%s launches on first press %d"%[launcher,attempt+1])
			if not table():break
			press(JOY_BUTTON_B)
			await wait_ui()
			check(not paused and not table() and btn.has_focus(),launcher+" focus restored")
			if table():
				game.end_session(1)
				return
		check(game.season.xp==xp,launcher+" no exit reward")
	for controller in [false,true]:
		var btn:Button=journal.find_child("TwinLights",true,false)
		btn.grab_focus()
		press(JOY_BUTTON_A)
		await wait_ui()
		if not table():
			check(false,"open Twin Lights")
			break
		var mode=table()
		if controller:press(JOY_BUTTON_A)
		else:key(KEY_ENTER)
		await wait_ui()
		check(mode.page=="battle","begin battle")
		if mode.page!="battle":break
		if controller:press(JOY_BUTTON_START)
		else:key(KEY_ESCAPE)
		await wait_ui()
		check(mode.page=="pause","pause")
		if controller:press(JOY_BUTTON_A)
		else:key(KEY_ESCAPE)
		check(mode.page=="battle","resume")
		if controller:press(JOY_BUTTON_START)
		else:key(KEY_ESCAPE)
		if controller:press(JOY_BUTTON_BACK)
		else:key(KEY_BACKSPACE)
		await wait_ui()
		check(not table() and not paused and game.hud.visible and game.visible and btn.has_focus(),"leave paused match using "+("Back" if controller else "Backspace"))
		if table():
			mode.exit_mode()
			await wait_ui()
		check(game.season.xp==xp,"no early payout")
	key(KEY_I)
	await wait_ui()
	check(game.hud.page=="" and game.town and not paused,"back in town")
	print("HANDOFF checks=",checks," errors=",failed)
	game.end_session(0 if failed.is_empty() else 1)

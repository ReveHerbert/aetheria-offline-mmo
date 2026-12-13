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
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	key(KEY_I)
	await process_frame
	var j=g.hud.modal.find_child("ExpeditionJournal",true,false)
	var btn=j.find_child("CastawayTable",true,false)
	for size in [Vector2i(1440,810),Vector2i(1080,810),Vector2i(1920,810)]:
		root.size=size
		await process_frame
		var amount:int=g.season.xp
		btn.pressed.emit()
		btn.pressed.emit()
		await process_frame
		var t=g.get_node("TableMatch")
		var b=t.board
		expect(paused and t.visible and b.phase=="draft","open")
		for r in 3:
			b.act(10+r)
			b.act(20)
			expect(b.phase=="battle","battle")
			b._advance(3)
			var pos:int=b.cursor
			var xp:int=g.season.xp
			key(KEY_ESCAPE)
			await process_frame
			await process_frame
			expect(not paused and g.hud.page=="finder" and btn.has_focus(),"focus")
			btn.pressed.emit()
			await process_frame
			t=g.get_node("TableMatch")
			b=t.board
			expect(b.cursor==pos and xp==g.season.xp,"resume")
			b.act(21)
			if r<2:b.act(20)
		expect(b.settled and b.phase=="over","over")
		amount+=b.kills*10+(150 if b.wins>=2 else 30)
		expect(g.season.xp==amount and t.season_xp==amount,"receipt")
		b.act(22)
		b.act(23)
		b.act(20)
		await process_frame
		await process_frame
		expect(g.season.xp==amount and not paused and not g.has_node("TableMatch"),"exit")
		btn.pressed.emit()
		await process_frame
		b=g.get_node("TableMatch").board
		b.act(31)
		b.act(33)
		await process_frame
		expect(not paused and g.season.xp==amount,"forfeit")
	print("TABLE checks=",checks," errors=",failures," xp=",g.season.xp)
	g.end_session(0 if failures.is_empty() else 1)

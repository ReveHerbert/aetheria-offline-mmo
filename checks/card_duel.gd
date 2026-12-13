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
	var btn=j.find_child("CardDuel",true,false)
	var xp:int=g.season.xp
	for size in [Vector2i(1440,810),Vector2i(1080,810),Vector2i(1920,810)]:
		root.size=size
		await process_frame
		btn.pressed.emit()
		await process_frame
		var t=g.get_node("TableMatch")
		expect(paused and t.visible and t.page=="play","open")
		for r in 4:
			if t._ended:
				t.age=1.
				t._activate("again")
			expect(not t._ended and t.duel.history.is_empty(),"fresh")
			for i in 10:
				t.age=1.
				var pick:=0
				var best:=-1.
				for k in t.duel.hand.size():
					var stats=t.duel.stats(t.duel.hand[k],0)
					var score:float=stats.attack+minf(stats.block,6. if t.duel.hint=="Strike" else 3.)+minf(20.-t.duel.hp[0],stats.heal)
					if score>best:
						best=score
						pick=k
				t._activate("card%d"%pick)
				if t._ended:break
				var prior:Dictionary=t.snapshot()
				key(KEY_ESCAPE)
				await process_frame
				await process_frame
				expect(not paused and g.hud.page=="finder" and btn.has_focus(),"focus")
				btn.pressed.emit()
				await process_frame
				t=g.get_node("TableMatch")
				expect(g.season.xp==xp and t.snapshot()==prior,"resume")
			expect(t._ended,"finish")
			xp+=(150 if t.duel.result==1 else 30)+(10 if t.duel.hp[1]==0 else 0)
			expect(g.season.xp==xp and t.season_xp==xp and not t.receipt.is_empty(),"receipt")
			var config:=ConfigFile.new()
			expect(config.load(g.save_path)==OK,"load")
			expect(config.get_value("wizard","season").xp==xp and config.get_value("wizard","previous_passages").arcana_v10==t.snapshot(),"atomic save")
			t._close()
			await process_frame
			btn.pressed.emit()
			await process_frame
			t=g.get_node("TableMatch")
			expect(t._ended and g.season.xp==xp,"no second payout")
		t._close()
		await process_frame
		expect(not paused and not g.has_node("TableMatch"),"exit")
	print("ARCANA checks=",checks," errors=",failures," xp=",g.season.xp)
	g.end_session(0 if failures.is_empty() else 1)

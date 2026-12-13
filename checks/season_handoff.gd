extends SceneTree

var g
var failures:=[]
var checks:=0
var xp:int
var ladder:Dictionary
var card:Dictionary

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--tide-check"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	create_timer(75.,true,false,true).timeout.connect(func():
		print("FAIL handoff timeout")
		quit(1))
	call_deferred("_start")

func expect(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:
		failures.append(msg)
		print("FAIL ",msg)
	return ok

func key(code:Key):
	for pressed in [true,false]:
		var k:=InputEventKey.new()
		k.keycode=code
		k.physical_keycode=code
		k.pressed=pressed
		root.push_input(k,true)

func boot():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	key(KEY_I)
	await process_frame
	expect(g.hud.page=="finder","Instances")

func table(id:String):
	var button=g.hud.modal.find_child(id,true,false)
	if not expect(is_instance_valid(button) and button.is_visible_in_tree(),"launcher "+id):return null
	button.pressed.emit()
	var t=g.get_node_or_null("TableMatch")
	if not expect(paused and t!=null,"open "+id):return null
	return t

func back():
	key(KEY_ESCAPE)
	await process_frame
	await process_frame
	expect(not paused and g.hud.page=="finder" and not g.has_node("TableMatch"),"journal restored")

func checkpoint(label:String):
	expect(g.season.xp==xp and g.profile.arena_ladder==ladder,"live XP and ratings "+label)
	expect(g.profile.previous_passages.get("arcana_v10")==card,"live replay "+label)
	var file:=ConfigFile.new()
	if not expect(file.load(g.save_path)==OK,"load "+label):return
	expect(file.get_value("wizard","season",{}).get("xp")==xp,"saved XP "+label)
	expect(file.get_value("wizard","arena_ladder",{})==ladder,"saved ratings "+label)
	expect(file.get_value("wizard","previous_passages",{}).get("arcana_v10")==card,"saved replay "+label)

func _start():
	await boot()
	xp=g.season.xp
	ladder=g.profile.arena_ladder.duplicate(true)
	var t=table("CardDuel")
	if not t:
		quit(1)
		return
	var start:Dictionary=t.snapshot()
	start.seed=36017
	start.moves=[]
	expect(t.restore(start),"fixed card deal")
	t.age=1.
	t._activate("card0")
	card=t.snapshot()
	expect(card.moves.size()==1 and not t._ended,"one card played")
	await back()
	checkpoint("suspended card")

	t=table("CastawayTable")
	if not t:
		quit(1)
		return
	var b=t.board
	b.dice.seed=6017
	b._deal()
	b.act(10)
	b.act(20)
	b._advance(3)
	var seat:Dictionary=b.seat()
	expect(seat.phase=="battle" and seat.cursor==3,"partial encounter")
	xp+=seat.kills*g.season.KILL_XP
	await back()
	checkpoint("suspended crew")

	key(KEY_O)
	await process_frame
	key(KEY_G)
	await process_frame
	var a=g.arena
	if not expect(a.state=="battle" and a.size_mode==10 and a.crown.active and a.units.size()==20,"Strait entry"):
		quit(1)
		return
	# Deliver the last knockout and capture tick before the deferred kill save.
	a.crown.points[0]=a.crown.LIMIT-1
	a.crown.owners[1]=0
	a.crown.clock=.99
	a.units[9].node.position=a.crown.POSTS[1]
	a._hurt(a.units[9],a.units[19],100000.)
	xp+=g.season.KILL_XP
	expect(a.units[9].kills==1 and a.units[19].hp<=0. and g.season.xp==xp,"ally kill")
	a._resolve(.02)
	xp+=g.season.VICTORY_XP
	expect(a.state=="result" and a.winner==0 and a.crown.points[0]==a.crown.LIMIT,"objective win")
	checkpoint("same frame")
	a._resolve(.02)
	await process_frame
	key(KEY_R)
	expect(a.state=="battle" and a.size_mode==10 and a.crown.points==[0,0],"rematch")
	key(KEY_ESCAPE)
	key(KEY_K)
	key(KEY_ESCAPE)
	await process_frame
	expect(g.town and a.state=="","quit rematch")
	checkpoint("unrated replay")

	key(KEY_I)
	await process_frame
	t=table("CastawayTable")
	if not t:
		quit(1)
		return
	b=t.board
	expect(b.seat()==seat,"same seat including replay cursor and RNG")
	for r in 3:
		if r>0:
			b.act(20)
			b.act(10+r)
			b.act(20)
		b.act(21)
	expect(b.settled and b.phase=="over","crew settlement")
	xp+=(b.kills-seat.kills)*g.season.KILL_XP+(g.season.VICTORY_XP if b.wins>=2 else g.season.FINISH_XP)
	b.act(22)
	b.act(23)
	b.act(21)
	await back()
	checkpoint("crew paid once")

	t=table("CardDuel")
	if not t:
		quit(1)
		return
	expect(t.snapshot()==card and not t._ended,"duel resumed")
	for i in 9:
		if t._ended:break
		t.age=1.
		t._activate("card0")
	expect(t._ended and not t.receipt.is_empty(),"duel settlement")
	xp+=(g.season.VICTORY_XP if t.duel.result==1 else g.season.FINISH_XP)
	if t.duel.hp[1]==0:xp+=g.season.KILL_XP
	card=t.snapshot()
	checkpoint("terminal turn")
	await back()
	g.release_audio()
	g.queue_free()
	await process_frame
	await process_frame
	await boot()
	checkpoint("fresh profile load")
	t=table("CardDuel")
	if not t:
		quit(1)
		return
	expect(t._ended and t.snapshot()==card,"terminal replay restored")
	await back()
	checkpoint("no second payout")
	print("HANDOFF checks=",checks," XP=",xp," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)

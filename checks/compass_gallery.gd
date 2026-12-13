extends SceneTree
# Rebuild the handbook from the real interfaces. Only a fresh, disposable
# free-flight session can run these staged encounters.
var folder:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
var game
var failures:=0
var checks:=0
var frames:=0

func _initialize():
	if not folder.contains("/work/checks/cypress-") or OS.get_environment("LOCALAPPDATA").replace("\\","/").simplify_path()!=folder or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(folder+"/") or FileAccess.file_exists("user://lysmer.cfg") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]):
		quit(3)
		return
	if DisplayServer.get_name()!="headless":
		root.set_flag(Window.FLAG_NO_FOCUS,true)
		root.position=Vector2i(-7300,-7300)
		root.set_flag(Window.FLAG_BORDERLESS,true)
	root.size=Vector2i(1440,810)
	call_deferred("_start")

func verify(valid:bool,label:String):
	checks+=1
	if valid:return
	failures+=1
	print("FAIL ",label)

func _start():
	game=load("res://realm.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	await process_frame
	if not game.free_flight:quit(3);return
	game.set_camera_view(false)
	game.schools.choose(3)
	game.hud.toast("",0.)
	game.direct_mode=true
	await _journal()
	await _battles()
	await _watch()
	await _wyvern()
	await _party()
	await _equipment()
	verify(frames==14,"gallery coverage")
	verify(not FileAccess.file_exists("user://lysmer.cfg"),"no profile written")
	print("COMPASS GALLERY ",checks," frames=",frames," failures=",failures)
	await game.end_session(0 if failures==0 else 1)

func _journal():
	game.hud.open("finder")
	await process_frame
	var journal=game.hud.modal.find_child("ExpeditionJournal",true,false)
	journal.select_destination(0)
	await shot("book")
	journal._powers.toggle(2)
	await shot("spell-star")
	journal._powers.clear()
	journal.select_destination(17)
	journal._choose_grand()
	journal._set_high_tide(true)
	journal._choose_role(true,4)
	journal._pad_hint()
	journal._powers.toggle(3)
	await shot("spell-rose")
	journal._powers.clear()
	game.hud.close()
	await process_frame

func _battles():
	game.schools.choose(3)
	game.join(14,false,true)
	for i in 12:game._physics_process(.0166)
	game.hud.refresh(.1)
	verify(game.companions.size()==39,"Grand 40")
	await shot("room14")
	game.city()
	for i in 4:await process_frame
	game.quick_arena(2)
	for i in 5:game._physics_process(.0166)
	verify(game.arena.units.size()==4,"2v2")
	await shot("duel")
	game.arena.leave()
	for i in 4:await process_frame
	game.schools.choose_class(1)
	game.arena_lobby()
	game.arena.battleground(true)
	game.arena.auto=true
	for i in 96:game._physics_process(.0333)
	verify(game.arena.units.size()==20,"Strait")
	await shot("strait")
	game.set_camera_view(true)
	for i in 16:game._physics_process(.0333)
	verify(game.world.mmo,"Strait MMO")
	await shot("straitMMO")
	game.arena.leave()
	await process_frame
	game.set_camera_view(false)

func _watch():
	var a=game.arena
	game.schools.choose_class(3)
	a.open()
	await process_frame
	a._select_watch(20)
	await shot("veille")
	a._apply_path(3)
	a.start()
	game.meter.advance(0.)
	game.orders.rolls.seed=450
	a._toggle_mend(19)
	a.target=20
	a.notice=""
	for i in 145:
		a.tick(1./30.)
		game.meter.advance(90.-a.time_left)
		if i%10==0:await process_frame
	verify(a.units.size()==40 and a.heal_target==19,"follow twentieth ally")
	verify(a.units[a.target].has("last_spell") and a.view._rival_box().size.y==99,"rival report")
	await shot("front")
	a.leave()
	for i in 5:await process_frame

func _wyvern():
	game.set_nacrewing(true,0)
	root.size=Vector2i(1080,810)
	var a=game.arena
	a.open()
	a.set_format(222)
	await shot("nacrewing-arene")
	root.size=Vector2i(1440,810)
	a.last_stand(5)
	verify(game.profile.nacrewing and a.units.size()==10,"Nacrewing 5v5")
	game.meter.advance(0.)
	await process_frame
	var ally:Dictionary=a.units[1]
	ally.node.position=a.units[0].node.position+Vector3.RIGHT*2.7
	ally.hp=ally.max_hp*.32
	verify(a._cast(0,4,a.target),"cast Winter Reliquary")
	a.notice=""
	await shot("arena-ward")
	a.leave()
	for i in 4:await process_frame
	game.set_nacrewing(false,0)

func _party():
	game.season.opened=1<<7
	game.season.equipped=1<<7
	game.schools.choose(6,4)
	game.join(14,false,true)
	for i in 4:await process_frame
	var ally:Dictionary=game.companions.back()
	ally.hp=ally.max_hp*.05
	game.request_mend(ally.slot)
	verify(game.schools.cast(4) and game.powers.barrier(-1)==100.,"Rosewall and shield")
	game.powers._protect(game,ally.slot,170.,4.)
	game.hud.refresh(.1)
	await shot("party-ward")
	game.arena.choosing=true
	var equipped:bool=game.set_nacrewing(true,0,false,true)
	game.arena.choosing=false
	game.cooldowns.fill(0.)
	game.mana=100.
	verify(equipped and game.nacre_spells.pve(game,4),"Reliquary in raid")
	game.nacre_spells.tick_pve(game,.53)
	game.hud.set_combat_scale(2)
	game.hud.refresh(.1)
	await shot("party-ice")
	game.city()
	await process_frame
	game.set_nacrewing(false,0)

func _equipment():
	game.schools.choose(6,3)
	var s=game.season
	s.xp=135000
	s.moons.best=180
	s.moons.rank=180
	s.moons.points=135000
	s.opened=511
	s.equipped=511-32
	s._forms[7]=3
	s._forms[2]=6
	s._sync()
	game.hud.open("equipment")
	for i in 4:await process_frame
	var menu=game.hud.modal.find_child("Moonwake",true,false)
	menu._choose(5)
	await shot("reliquaire")
	game.hud.close()

func shot(label:String):
	if game.arena.state!="":game.arena.view.queue_redraw()
	for i in 4:await process_frame
	frames+=1
	print("STUDY ",label)
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	verify(pic!=null and not pic.is_empty() and pic.save_png(folder.path_join(label+".png"))==OK,label)
	await process_frame

extends SceneTree

# Run against the independent Oriveldra editions, including release PCKs.
var game
var arena
var checks:=0
var errors:=[]
var edition:String

func _initialize():
	var root_path:=OS.get_environment("APPDATA")
	var local:=root_path.replace("\\","/").simplify_path()
	if not local.get_file().begins_with("cypress-arena-") or OS.get_environment("LOCALAPPDATA")!=root_path or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(local+"/") or FileAccess.file_exists("user://lysmer.cfg") or DisplayServer.get_name()!="headless":
		quit(3)
		return
	create_timer(75.).timeout.connect(func():quit(124))
	begin.call_deferred()

func expect(condition:bool,what:String):
	checks+=1
	if not condition and errors.size()<12:errors.append(what)

func key(which:Key):
	var k:=InputEventKey.new()
	k.keycode=which
	k.physical_keycode=which
	k.pressed=true
	arena.handle(k)
	k.pressed=false
	arena.handle(k)

func begin():
	root.size=Vector2i(1440,810)
	edition=ProjectSettings.get_setting("application/config/name")
	game=load("res://realm.tscn").instantiate()
	game.launch_action="arena"
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	await process_frame
	arena=game.arena
	expect(arena.state=="lobby","arrival")
	if "Web" in edition:
		expect(not game.world.cached_scenes.has("lysmer"),"no hidden city")
		expect(game.graphics.lite_scale(Vector2i(640,360),"minimal")==.75,"pixel cap")
	key(KEY_C)
	expect(arena.capture.enabled and arena.size_mode==10,"keyboard")
	arena.pad_button(JOY_BUTTON_Y)
	expect(not arena.capture.enabled,"pad")
	arena.view._layout()
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.position=arena.view.get_global_transform_with_canvas()*(arena.view._origin+Vector2(360,768)*arena.view._zoom)
	arena.handle(click)
	expect(arena.capture.enabled,"button")
	if not arena.capture.enabled:arena.capture.toggle(arena)
	key(KEY_ENTER)
	expect(arena.state=="battle" and arena.units.size()==20,"ten per team")
	check_procs()
	check_surge()
	check_flags()
	check_outcomes()
	check_live()
	arena.leave()
	await process_frame
	expect(game.town and game.travelers.size()==12 and is_instance_valid(game.player),"back to town")
	print("ARENA12 ",edition," checks=",checks," errors=",errors)
	game.end_session(0 if errors.is_empty() else 1)

func check_procs():
	game.orders.rolls.seed=81505
	for at in [0.,89.,240.,1800.]:
		arena._elapsed=at
		arena.duel_seconds=at
		expect(arena.recovery_scale()==1.,"healing decayed")
	for id in [0,1,2,10,12]:
		var u:Dictionary=arena.units[id]
		var ally:Dictionary=arena.units[id/10*10]
		var foe:Dictionary=arena.units[10 if id<10 else 0]
		var item:int=u.get("season_item",-1)
		var raw_h:float=10.*arena.Balance.RESTORE*(arena.HEALER_POWER if u.school==6 else 1.)*(1.1 if item==3 else 1.)
		var raw_d:float=10.*arena.Balance.DAMAGE*1.35*(1.06 if item==2 else 1.)
		for heal in [true,false]:
			var tiers:={}
			for j in 900:
				game.clock+=1.3
				var before:float=u.healing if heal else u.damage
				if heal:
					ally.hp=arena.VITALITY*.65
					arena._heal(u,ally,10.)
				else:
					foe.hp=arena.VITALITY
					arena._hurt(u,foe,10.)
				var amount:float=(u.healing if heal else u.damage)-before
				var factor:float=amount/(raw_h if heal else raw_d)
				var tier:=roundi(factor)
				tiers[tier]=true
				expect(tier>=1 and tier<=5 and absf(factor-tier)<.0001,"power %d %s %f"%[id,heal,factor])
				var tag:String=arena.view._burst(u)
				expect(tag==("" if tier==1 else ("+" if heal else "")+str(tier)+"×"),"label "+tag)
			expect(tiers.size()==5,"missing tier "+str(tiers))
		ally.hp=arena.VITALITY-2.
		var old:float=u.healing
		arena._heal(u,ally,100.)
		expect(ally.hp==arena.VITALITY and u.healing-old==2.,"overheal")
		foe.hp=arena.VITALITY
		foe.shield=5000.
		arena._hurt(u,foe,10.)
		expect(foe.hp==arena.VITALITY and foe.shield<5000.,"ward")
		foe.shield=0.
		game.clock+=2.
		expect(arena.view._burst(u)=="","expiry")

func check_surge():
	var caster:Dictionary=arena.units[0]
	var foe:Dictionary=arena.units[10]
	var pvp:float=game.ten.PVP
	var raw_h:float=10.*arena.Balance.RESTORE*pvp*(arena.HEALER_POWER if caster.school==6 else 1.)
	var raw_d:float=10.*arena.Balance.DAMAGE*1.35*pvp
	game.orders.rolls.seed=911
	for delayed in [false,true]:
		for heal in [true,false]:
			var tiers:={}
			for j in 400:
				game.clock+=1.3
				caster.hp=arena.VITALITY*.65
				foe.hp=arena.VITALITY
				var before:float=caster.healing if heal else caster.damage
				game.ten.factor=pvp*3.
				if delayed:
					arena._chant(caster,1,0 if heal else 10,10.,"hot" if heal else "dot",Color.WHITE)
					game.ten.factor=1.
					foe.node.position=caster.node.position
					arena._advance_chants(caster,.7)
				elif heal:arena._heal(caster,caster,10.)
				else:arena._hurt(caster,foe,10.)
				var measured:float=((caster.healing if heal else caster.damage)-before)/(raw_h if heal else raw_d)
				var tier:=roundi(measured)
				expect(tier in [3,4,5] and absf(measured-tier)<.0001 and caster.proc_multiplier==tier,"Fervor overlap "+str(measured))
				tiers[tier]=true
			expect(tiers.size()==3,"all combined tiers")
	game.ten.factor=1.
	caster.chants.clear()

func check_flags():
	var flags=arena.capture
	for u in arena.units:u.node.position=Vector3.ZERO
	var runner:Dictionary=arena.units[1]
	var rival:Dictionary=arena.units[11]
	runner.node.position=flags.bases[1]
	rival.node.position=flags.bases[0]
	flags.advance(arena,0.)
	expect(flags.flag_label(0)=="Taken" and flags.flag_label(1)=="Taken","steal")
	runner.node.position=flags.bases[0]
	rival.node.position=Vector3(0,0,6)
	flags.advance(arena,0.)
	expect(flags.scores==[0,0],"home flag needed")
	arena._hurt(runner,rival,1e6)
	expect(flags.flag_label(0)=="Dropped" and not rival.has("carries_flag"),"drop")
	arena.units[3].node.position=Vector3(0,0,6)
	flags.advance(arena,0.)
	expect(flags.flag_label(0)=="Home" and flags.scores==[1,0],"return and score")
	for i in 2:
		runner.node.position=flags.bases[1]
		flags.advance(arena,0.)
		runner.node.position=flags.bases[0]
		flags.advance(arena,0.)
	arena._resolve(.01)
	expect(arena.state=="result" and arena.winner==0 and flags.scores==[3,0],"third capture")

func check_outcomes():
	for kind in ["even","hp","lead","wipe","wipe_clock"]:
		arena.start()
		expect(arena.capture.scores==[0,0] and arena.view._burst(arena.units[1])=="","clean rematch")
		arena.time_left=0.
		if kind=="hp":arena.units[0].hp-=20.
		if kind=="lead":
			arena.capture.scores[1]=1
			arena.units[10].hp-=20.
		if kind.begins_with("wipe"):
			if kind=="wipe":arena.time_left=55.
			arena.capture.scores[0]=1
			for u in arena.units:
				if u.team==0:u.hp=0.
		arena._resolve(.01)
		expect(arena.state=="result" and arena.winner==(-1 if kind=="even" else 1),kind)
		var xp:int=game.season.xp
		arena._resolve(.01)
		expect(game.season.xp==xp,"second award")
	arena.open()
	arena.set_format(5)
	arena.start()
	arena.time_left=0.
	arena._resolve(.01)
	expect(not arena.capture.enabled and arena.state=="battle","ordinary elimination")
	# Force a late 1v1. Check that the exact same healing roll and health
	# deficit give the same result at the opening and after ten minutes.
	var patient:Dictionary=arena.units[0]
	var source:Dictionary=arena.units[2]
	var restored:=[]
	for at in [0.,600.]:
		game.orders.rolls.seed=54321
		arena._elapsed=at
		arena.duel_seconds=at
		patient.hp=arena.VITALITY*.5
		arena._heal(source,patient,22.)
		restored.append(patient.hp)
	expect(restored[0]==restored[1],"late heal")
	for i in arena.units.size():
		if i not in [0,5]:arena.units[i].hp=0.
	var enemy:Dictionary=arena.units[5]
	enemy.hp=450.
	for j in 400:
		enemy.hp=450.
		arena._hurt(patient,enemy,10.)
		if enemy.hp<=0.:break
	expect(enemy.hp<=0. and patient.proc_multiplier>=4,"decisive burst")
	arena._resolve(.01)
	expect(arena.state=="result" and arena.winner==0,"late knockout")
	arena.open()
	key(KEY_C)

func check_live():
	game.orders.rolls.seed=1608
	arena.start()
	var seen:=false
	for frame in 2790:
		if arena.state=="result":break
		arena.tick(1./30.)
		for flag in arena.capture.flags:
			if flag.state!="home":seen=true
	print("CPU match time=",arena.elapsed()," captures=",arena.capture.scores," possession=",seen," bursts=",game.orders.criticals)
	expect(seen and game.orders.criticals>0 and arena.state=="result","live play")

extends SceneTree
# Simulated wounds and timers, real school changes, party decisions and spells.
# Run on a disposable Godot profile only.
var g
var checks:=0
var failures:=0
var mode:=""

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	var path:=ProjectSettings.globalize_path("user://").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or not path.begins_with(home+"/") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,what:String):
	checks+=1
	if not ok:
		print("FAIL ",mode," ",what)
		failures+=1

func prepare(slot:int)->Dictionary:
	if not g.profile.nacrewing:
		g.arena.choosing=true
		expect(g.set_nacrewing(true,0,false,true),"reselect Nacrewing")
		g.arena.choosing=false
	g.nacre_spells.reset()
	g.mending.reset(g)
	g.mana=100.
	g.cooldowns[4]=0.
	g.hp=g.armour
	g.crew.spent=true
	for e in g.enemies:
		e.wait=20.
		e.frozen=20.
	for ally in g.companions:
		ally.hp=ally.max_hp
		ally.cast=0.
		ally.wait=20.
	var a:Dictionary=g.companions[slot]
	a.hp=a.max_hp*.24
	return a

func protect(a:Dictionary):
	var before:float=a.hp
	expect(g.nacre_spells.pve(g,4),"cast")
	expect(g.nacre_spells.protected_ally(a) and not g.nacre_spells.protected_ally({}),"recipient")
	expect(a.hp>before and g.mana==78. and g.cooldowns[4]==12.,"initial heal and cost")
	var health:float=a.hp
	g.damage_companion(a,3.)
	expect(a.hp==health,"absorb")
	expect(g.nacre_spells.readout().get("label","").ends_with(a.tag),"recipient on HUD")

func advance(dt:float):
	g.nacre_spells.tick_pve(g,dt)
	g.fight(dt)

func release_test(death:bool):
	var a:=prepare(2)
	a.node.position=g.enemies[0].node.position+Vector3.RIGHT*2.
	a.wait=0.
	var volley:int=a.get("volley",0)
	var pos:Vector3=a.node.position
	protect(a)
	advance(.1)
	expect(a.node.position.is_equal_approx(pos) and a.get("volley",0)==volley,"no advance or attack inside ice")
	if death:
		g.crew.revived[-1]=0.
		g.invulnerable=0.
		g.damage_player(g.armour*100.)
		expect(g.hp==0.,"caster fell after spending revive")
		g._physics_process(.01)
	else:
		expect(g.schools.choose(4),"switch to Water")
		expect(a.cast<=0. and a.wait<=0.,"no friendly timer after switch")
		g.fight(.01)
	expect(not g.nacre_spells.protected_ally(a) and g.nacre_spells.readout().is_empty(),"ice gone")
	expect(a.get("volley",0)==volley+1,"next available attack after "+("death" if death else "switch"))
	expect(is_equal_approx(a.cast,.45) and is_equal_approx(a.wait,1.31),"Evoker's normal recovery")
	var hp:float=a.hp
	g.damage_companion(a,2.)
	expect(a.hp<hp,"damage resumes")

func timers():
	var a:=prepare(g.companions.size()-1)
	a.cast=.34
	a.wait=1.3
	protect(a)
	advance(.1)
	expect(g.schools.choose(4),"switch with genuine cooldown")
	expect(is_equal_approx(a.cast,.24) and is_equal_approx(a.wait,1.2),"preserve remaining cooldowns")
	a=prepare(0)
	a.wait=2.8
	var health:float=a.hp
	protect(a)
	var heal:float=a.hp-health
	g.hud.page="pause"
	g._physics_process(.55)
	g.hud.page=""
	expect(g.nacre_spells.readout().get("left",0.)==2. and a.wait==2.8,"freeze both clocks on pause")
	for i in 20:
		advance(.1)
		expect(g.nacre_spells.protected_ally(a)==(i<19),"natural expiry tick "+str(i))
		var pulses:=mini(4,1+floori((i+1)/5.))
		expect(is_equal_approx(a.hp,health+heal*pulses),"heal pulse tick "+str(i))
	expect(is_equal_approx(a.wait,.8),"longer cooldown survives expiry")

func mender():
	var a:=prepare(1)
	var patient:Dictionary=g.companions[0]
	patient.hp=patient.max_hp*.6
	var before:float=patient.hp
	expect(g.mending.request(g,0) and g.mending.begin(g,a),"Mender starts portrait heal")
	a.wait=2.1
	protect(a)
	advance(.1)
	expect(g.schools.choose(4),"switch without changing Mender role")
	expect(g.mending.target_slot==0 and is_equal_approx(g.mending.remaining,.7),"heal in progress")
	expect(is_equal_approx(a.cast,.7) and is_equal_approx(a.wait,2.),"no extended channel")
	for i in 7:advance(.1)
	expect(g.mending.target_slot==g.mending.NONE and patient.hp>before,"heal lands")
	expect(a.cast<.001 and is_equal_approx(a.wait,1.3),"recovery duration intact")

func rescue():
	var a:=prepare(2)
	a.hp=a.max_hp*.5
	var fallen:Dictionary=g.companions[0]
	fallen.hp=0.
	fallen.node.position=a.node.position
	for ally in g.companions:
		if ally.slot!=a.slot:ally.cast=3.
	g.crew.spent=false
	g.crew.next_check=0.
	protect(a)
	g.crew.plan_rescue(g)
	expect(g.crew.helper==-1,"no new rescue inside ice")
	expect(g.schools.choose(4),"switch before rescue")
	g.crew.next_check=0.
	g.crew.plan_rescue(g)
	expect(g.crew.helper==a.slot and g.crew.patient==0,"rescue available once released")
	g.crew._release()

func scenario(size:int,waves:bool,direct:bool,tide:=false):
	mode=("waves" if waves else "direct" if direct else "voyage")+str(size)+("HT" if tide else "")
	g.direct_mode=direct
	if not g.profile.nacrewing:expect(g.set_nacrewing(true,0),"town equip")
	if waves:g.endless.start(g,size)
	else:g.join(14 if size>5 else 0,tide,size==40)
	await process_frame
	expect(g.companions.size()==size-1 and not g.enemies.is_empty(),"party and encounter")
	expect(g.endless.active==waves and (waves or g.voyage.direct==direct) and g.high_tide==tide,"route")
	var xp:int=g.season.xp
	timers()
	mender()
	if not waves:rescue()
	release_test(false)
	release_test(true)
	# In the smaller first wave the freed Evoker can kill an enemy.
	var kills:int=g.enemies.filter(func(e):return e.hp<=0.).size()
	expect(g.season.xp==xp+10*kills and not g.run_finished,"only earned kill XP")
	print("RELIQUARY ",mode," kills=",kills," XP=",g.season.xp-xp," checks=",checks," errors=",failures)
	g.city()
	await process_frame

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	for size in [5,20,40]:
		await scenario(size,false,true)
		# Grand raids always use the boss room, even with Voyage selected.
		await scenario(size,false,size==40,true)
		if size<40:await scenario(size,true,false)
	expect(not FileAccess.file_exists("user://lysmer.cfg") and not FileAccess.file_exists("user://free-flight.cfg"),"no profile written")
	print("RELIQUARY checks=",checks," failures=",failures)
	g.end_session(0 if failures==0 else 1)

extends SceneTree

# Live matches use normal input without health, cooldown or roll overrides.
# Deterministic fixtures run separately, after the last recorded result.
var game
var arena
var checks:=0
var failures:={}
var report:=[]
var folder:=OS.get_environment("APPDATA")

func _initialize():
	var path:=folder.replace("\\","/").simplify_path()
	if not path.get_file().begins_with("cypress-arena-") or OS.get_environment("LOCALAPPDATA")!=folder or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(path+"/") or FileAccess.file_exists("user://lysmer.cfg") or DisplayServer.get_name()!="headless":
		quit(3)
		return
	create_timer(240.).timeout.connect(func():quit(124))
	begin.call_deferred()

func expect(ok:bool,what:String):
	checks+=1
	if not ok:failures[what]=failures.get(what,0)+1

func key(code:Key,down:bool):
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=down
	arena.handle(event)

func tap(code:Key):
	key(code,true)
	key(code,false)

func begin():
	root.size=Vector2i(1440,810)
	game=load("res://realm.tscn").instantiate()
	game.launch_action="arena"
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	await process_frame
	arena=game.arena
	arena.set_format(3)
	expect(arena.state=="lobby" and arena.format_id()==3,"lobby")
	var count:=clampi(int(OS.get_environment("ORIVELDRA_TRIOS")),0,96)
	var first:=clampi(int(OS.get_environment("ORIVELDRA_TRIOS_FIRST")),0,9600)
	for id in range(first,first+count):
		if id>first:arena.open()
		arena.cycle_court((id+floori(id/24.))%8-arena.map_id)
		play(id)
		await process_frame
	var file:=FileAccess.open(folder.path_join("trios.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	handoffs()
	if arena.has_method("opening_for"):check_openings()
	if arena.has_method("_trio_priority"):check_pressure()
	if arena.has_method("_trio_surge"):check_trio_fervor()
	print("TRIOS ",ProjectSettings.get_setting("application/config/name")," matches=",report.size()," checks=",checks," errors=",failures)
	game.end_session(0 if failures.is_empty() else 1)

func handoffs():
	arena.open()
	tap(KEY_2)
	tap(KEY_ENTER)
	tap(KEY_TAB)
	var aim:int=arena.target
	var current:Dictionary=arena.units[0]
	var wing:Dictionary=arena.units[2]
	var xp:int=game.season.xp
	var rating:Dictionary=game.profile.arena_ladder.duplicate(true)
	wing.hp-=540.
	expect(arena._cast(2,1,aim),"support opening spell")
	var support_cd:float=wing.cd[1]
	var cast_at:float=wing.get("last_cast",-1.)
	tap(KEY_T)
	tap(KEY_3)
	expect(wing.school==6 and cast_at>=0. and wing.get("last_cast",-1.)==cast_at and wing.cd[1]==support_cd,"support cadence survives damage respec")
	wing.hp=arena.VITALITY
	current.hp-=1548.
	current.cd[3]=3.75
	wing.hp-=1410.
	wing.cd[3]=4.2
	var hp:float=current.hp
	var pos:Vector3=current.node.position
	for path in 6:
		tap(KEY_T)
		tap(KEY_F1+path)
		expect(current.school==6 and current.equipped_path==path and wing.school==1,"assign support")
		expect(arena._toggle_mend(1) and arena.heal_target==1 and arena.target==aim,"two distinct targets")
		tap(KEY_T)
		tap(KEY_1+path)
		expect(current.school==path and wing.school==6,"restore support")
		expect(arena.heal_target==-1 and arena.target==aim,"remove pin only")
		expect(current.cd[3]==3.75 and is_equal_approx(wing.cd[3],4.2),"preserve cooldowns")
		expect(current.hp==hp and wing.hp==arena.VITALITY-1410. and current.node.position==pos,"preserve life")
		expect(arena.elapsed()==0. and game.season.xp==xp and game.profile.arena_ladder==rating,"respec is free")
	arena._hurt(arena.units[3],current,99999.)
	tap(KEY_T)
	tap(KEY_F6)
	expect(current.school==5 and current.hp==0. and wing.school==6,"no revival or support swap")
	expect(game.profile.school==6 and game.profile.healing_path==5,"next round healer")
	arena.open()
	tap(KEY_ENTER)
	expect(arena.units[0].school==6 and arena.units[0].equipped_path==5 and arena.units[2].school==1,"apply next round")

func check_openings():
	arena.open()
	tap(KEY_2)
	tap(KEY_ENTER)
	var seeds:={}
	for n in 2000:
		game.orders.rolls.seed=n
		var tier:int=game.orders.rolls.randi_range(2,5) if game.orders.rolls.randf()<.1 else 1
		seeds[tier]=n
		if seeds.size()==5:break
	expect(seeds.size()==5,"five deterministic rolls")
	for team in 2:
		var seat:=team*3
		var other:=(1-team)*3
		var opener:Dictionary=arena.units[seat]
		var follow:Dictionary=arena.units[seat+1]
		var foe:Dictionary=arena.units[other]
		var medic:Dictionary=arena.units[other+2]
		for at in [0.,89.,600.]:
			arena.duel_seconds=at
			arena._elapsed=at
			for tier in [2,3,4,5]:
				for roll in [1,2,3,4,5]:
					game.clock+=10.
					foe.hp=arena.VITALITY
					game.orders.rolls.seed=seeds[tier]
					arena._hurt(opener,foe,10.)
					expect(is_equal_approx(foe.hp,arena.VITALITY-135.*tier),"base damage")
					expect(arena.opening_for(seat,foe)==1 and arena.opening_for(other+1,foe)==1,"no self or friendly echo")
					expect(arena.opening_for(seat+1,foe)==tier,"shared tier")
					var until:float=foe.open_until
					game.clock+=.5
					var prior:float=foe.hp
					game.orders.rolls.seed=seeds[roll]
					arena._hurt(follow,foe,10.)
					expect(is_equal_approx(prior-foe.hp,135.*maxi(roll,tier)),"strongest only")
					if roll<=tier:expect(foe.open_until==until and foe.open_by==seat,"no inherited refresh")
					else:expect(foe.open_by==seat+1 and foe.open_tier==roll,"stronger replaces")
					prior=foe.hp
					game.orders.rolls.seed=seeds[1]
					arena._heal(medic,foe,1.)
					expect(foe.hp==prior+32. and foe.has("open_until"),"ordinary heal")
					game.orders.rolls.seed=seeds[tier]
					arena._heal(medic,foe,1.)
					expect(foe.hp==prior+32.*(1+tier) and arena.opening_for(seat+1,foe)==1 and not foe.has("open_until"),"burst rescue")
		for kind in ["shield","immune","periodic","expired","surge","swap"]:
			game.clock+=10.
			foe.hp=arena.VITALITY
			foe.immune=.2 if kind=="immune" else 0.
			foe.shield=800. if kind=="shield" else 0.
			game.orders.rolls.seed=seeds[5]
			arena._hurt(opener,foe,10.,1. if kind=="periodic" else -1.)
			if kind in ["shield","immune","periodic"]:
				expect(arena.opening_for(seat+1,foe)==1,"no opening "+kind)
				continue
			if kind=="expired":
				game.clock+=arena.OPENING_SECONDS
				expect(arena.opening_for(seat+1,foe)==1,"expiry")
			elif kind=="surge":
				game.orders.rolls.seed=seeds[1]
				var before:float=foe.hp
				arena._hurt(follow,foe,10.,1.)
				expect(before-foe.hp==135.,"periodic isolated")
				if team==0:
					game.clock+=10.
					game.orders.rolls.seed=seeds[5]
					arena._hurt(follow,foe,10.)
					before=foe.hp
					game.orders.rolls.seed=seeds[1]
					game.ten.factor=game.ten.PVP*3.
					arena._hurt(opener,foe,10.)
					game.ten.factor=1.
					expect(is_equal_approx(before-foe.hp,135.*game.ten.PVP*5.),"no Fervor stacking")
			else:
				tap(KEY_T)
				tap(KEY_4 if team==0 else KEY_2)
				expect(arena.opening_for(seat,foe)==1 and arena.opening_for(seat+1,foe)==5,"role preserves source")
	arena.open()
	tap(KEY_ENTER)
	for u in arena.units:expect(not u.has("open_until"),"fresh seats")
	for format_id in [2,222,5]:
		arena.open()
		arena.set_format(format_id)
		tap(KEY_ENTER)
		var victim:Dictionary=arena.units[arena.size_mode]
		game.orders.rolls.seed=seeds[5]
		arena._hurt(arena.units[0],victim,10.)
		expect(not victim.has("open_until"),"unaffected bracket "+str(format_id))

func check_pressure():
	# The same visible information must lead to the same decision from
	# either side of the court. No bot may retarget a pending windup.
	for side in 2:
		arena.open()
		arena.set_format(3)
		arena.cycle_court(-arena.map_id)
		tap(KEY_2)
		tap(KEY_ENTER)
		var id:=side*3+1
		var lead:=side*3
		var close:=(1-side)*3
		var second:=close+1
		var sign_x:=1. if side==0 else -1.
		var actor:Dictionary=arena.units[id]
		var other:Dictionary=arena.units[second]
		expect(is_equal_approx(arena.units[1].pause,arena.units[4].pause) and is_equal_approx(arena.units[2].pause,arena.units[5].pause),"matched starting delays")
		actor.node.position=Vector3(-3.4*sign_x,0.,0.)
		arena.units[close].node.position=Vector3(-1.6*sign_x,0.,0.)
		other.node.position=Vector3(1.8*sign_x,0.,0.)
		arena.units[close+2].node.position=Vector3(8.*sign_x,0.,0.)
		expect(arena._best_enemy(id)==close,"closest rival")
		other.hp=arena.VITALITY*.25
		expect(arena._best_enemy(id)==second,"focus wounded")
		other.shield=arena.VITALITY*.75
		expect(arena._best_enemy(id)==close,"shielded rival")
		other.shield=0.
		other.hp=arena.VITALITY
		actor.choice=close
		actor.pause=.55
		actor.rethink=.44
		expect(arena._aim_burst(id,3,close),"commit aim")
		var aim:Dictionary=actor.windup.duplicate(true)
		arena.units[lead].node.position=Vector3.ZERO
		for n in 1000:
			game.orders.rolls.seed=n
			if game.orders.rolls.randf()<.1 and game.orders.rolls.randi_range(2,5)==5:
				game.orders.rolls.seed=n
				break
		arena._hurt(arena.units[lead],other,1.)
		expect(actor.rethink<=.12 and actor.pause==.55 and actor.windup==aim and actor.choice==close,"notice without cancelling")
		expect(arena.opening_for(id,other)==5 and arena._best_enemy(id)==second,"prefer follow-up")
		for slot in [2,3]:
			expect(arena._spell_centre(id,slot,close)==second,"burst centre")
		other.immune=.5
		expect(arena._best_enemy(id)==close and arena._spell_centre(id,3,close)==close,"immune rival")
		other.immune=0.
		other.node.position=Vector3(-3.4*sign_x,0.,-3.8*sign_x)
		expect(arena._blocked(actor.node.position,other.node.position),"stone between rivals")
		expect(arena._best_enemy(id)==close and arena._spell_centre(id,3,close)==close,"behind stone")
		other.node.position=Vector3(8.*sign_x,0.,0.)
		expect(arena._best_enemy(id)==close and arena._spell_centre(id,3,close)==close,"distant rival")
		other.node.position=Vector3(1.8*sign_x,0.,0.)
		game.clock+=arena.OPENING_SECONDS
		expect(arena._best_enemy(id)==close,"opening closed")

func charge(bot:Dictionary):
	bot.fervor.stacks=bot.fervor.MAX_STACKS
	bot.fervor.remaining=bot.fervor.WINDOW
	bot.fervor.misses=bot.fervor.GUARANTEE-1

func check_trio_fervor():
	arena.open()
	arena.set_format(3)
	arena.cycle_court(-arena.map_id)
	tap(KEY_2)
	tap(KEY_ENTER)
	var caster:Dictionary=arena.units[4]
	var patient:Dictionary=arena.units[3]
	var medic:Dictionary=arena.units[5]
	var hero:Dictionary=arena.units[0]
	var attacker:Dictionary=arena.units[1]
	var quiet:=-1
	var five:=-1
	for n in 1000:
		game.orders.rolls.seed=n
		if game.orders.rolls.randf()<.1:
			if game.orders.rolls.randi_range(2,5)==5:five=n
		elif game.orders.rolls.randf()>=.1 and game.orders.rolls.randf()>=.1 and game.orders.rolls.randf()>=.1:quiet=n
		if quiet>=0 and five>=0:break
	expect(quiet>=0 and five>=0,"roll fixtures")
	for i in 6:
		var bot:Dictionary=arena.units[i]
		bot.node.position=Vector3(float(i%3)*.65,0.,0. if i<3 else 2.)
		if i>0:expect(bot.fervor.casts==0,"fresh cast counter")
	charge(caster)
	expect(not arena._cast(4,5,0) and caster.fervor.casts==0,"rejected cast no stacks")
	game.orders.rolls.seed=quiet
	expect(arena._cast(4,2,0),"grove opener")
	expect(caster.fervor.casts==1 and caster.fervor.procs==1 and not caster.has("surged"),"one surge per cast")
	expect(medic.fervor.casts==0 and game.ten.fervor.casts==0,"separate counters")
	for i in 3:
		expect(arena.units[i].hp==arena.VITALITY-21.*13.5*3.,"shared cast tier")
	expect(caster.sapling.fervor==3.,"remember surge")
	game.clock+=6.
	caster.fervor.step(6.)
	expect(caster.fervor.stacks==0,"expire stacks")
	var prior:float=hero.hp
	arena._grove_watch(caster,"sapling",.56)
	expect(hero.hp==prior-7.*13.5*3. and arena.opening_for(3,hero)==1,"old summoned pulse without new opening")
	expect(caster.fervor.casts==1,"pulse no second cast")
	game.orders.rolls.seed=quiet
	prior=hero.hp
	arena._hurt(caster,hero,10.)
	expect(hero.hp==prior-135.,"no surge leakage")
	patient.hp=arena.VITALITY-1500.
	prior=patient.hp
	charge(medic)
	game.orders.rolls.seed=quiet
	expect(arena._cast(5,1,3) and is_equal_approx(patient.hp-prior,8.*32.*3.),"healer surge")
	expect(medic.fervor.casts==1 and medic.fervor.procs==1,"one healer trigger")
	# Clock advanced without AI ticks in this fixture. Remove the stale
	# stun from Entangle before testing a fresh cast by the other team.
	attacker.stun=0.
	charge(attacker)
	game.orders.rolls.seed=five
	prior=patient.hp
	expect(arena._cast(1,1,3) and is_equal_approx(prior-patient.hp,13.*13.5*5.),"critical wins over surge")
	expect(attacker.fervor.procs==1 and attacker.proc_multiplier==5,"one combined tier")

func steer(goal:Vector3,reach:float):
	var pos:Vector3=arena.units[0].node.position
	var move:Vector3=Vector3.ZERO
	if pos.distance_to(goal)>reach or arena._blocked(pos,goal):move=arena._path(pos,goal)
	for pair in [[KEY_A,Vector3.LEFT],[KEY_D,Vector3.RIGHT],[KEY_W,Vector3.FORWARD],[KEY_S,Vector3.BACK]]:
		var down:bool=move.dot(game.world.view_direction(pair[1]))>.38
		if down!=arena._keys.has(pair[0]):key(pair[0],down)

func pilot():
	var hero:Dictionary=arena.units[0]
	if hero.hp<=0.:return
	if hero.school==6:
		var patient:int=arena._lowest(0)
		var lowest:=INF
		var follow:=-1
		for i in [1,2]:
			var mate:Dictionary=arena.units[i]
			if mate.hp>0. and mate.hp<lowest:
				lowest=mate.hp
				follow=i
		if follow>=0:steer(arena.units[follow].node.position,4.5)
		var ratio:float=arena.units[patient].hp/arena.VITALITY
		for slot in ([5,2,3,4,1] if ratio<.55 else [2,3,4,1] if ratio<.86 else [4,1]):
			if hero.cd[slot]>0. or (slot==1 and ratio>=1.):continue
			tap(KEY_1+slot-1)
			if hero.cd[slot]>0.:break
		return
	var aim:int=arena._best_enemy(0)
	if aim<0:return
	for step in 3:
		if arena.target==aim:break
		tap(KEY_TAB)
	expect(arena.target==aim,"enemy selected")
	var foe:Vector3=arena.units[aim].node.position
	steer(foe,6.)
	if hero.node.position.distance_to(foe)>arena.RANGE or arena._blocked(hero.node.position,foe):return
	for slot in [5,2,3,4,1]:
		if hero.cd[slot]<=0.:
			tap(KEY_1+slot-1)
			if hero.cd[slot]>0.:break

func play(id:int):
	var profile:=id%12
	tap(KEY_1+profile if profile<6 else KEY_F1+profile-6)
	var xp:int=game.season.xp
	var prior:Dictionary=game.profile.arena_ladder.duplicate(true)
	tap(KEY_ENTER)
	seed(1438+id)
	game.rng.seed=6282+id
	game.ten.fervor.dice.seed=5512+id
	game.orders.rolls.seed=7803+id
	for bot in range(1,6):
		if arena.units[bot].has("fervor"):arena.units[bot].fervor.dice.seed=51000+id*11+bot
	expect(arena.state=="battle" and arena.units.size()==6 and not arena.capture.enabled,"normal trio")
	expect(arena.units[0].school==mini(profile,6),"school")
	if profile>=6:expect(game.profile.healing_path==profile-6 and arena.units[0].equipped_path==profile-6,"healer path")
	var low:=[1.,1.]
	var first_out:=-1.
	var max_burst:=0
	for step in 2710:
		if arena.state=="result":break
		if step%6==0:pilot()
		arena.tick(1./30.)
		if step%6==0:
			expect(arena.recovery_scale()==1.,"constant healing")
			for u in arena.units:
				var tier:int=u.get("proc_multiplier",1)
				max_burst=maxi(max_burst,tier)
				expect(tier>=1 and tier<=5 and u.hp>=0. and u.hp<=u.max_hp,"limits")
				low[u.team]=minf(low[u.team],u.hp/u.max_hp)
				if u.hp<=0. and first_out<0.:first_out=arena.elapsed()
	var alive:=[arena.survivors(0),arena.survivors(1)]
	var wipe:bool=alive.has(0)
	expect(arena.state=="result" and arena.elapsed()<=90.05,"result")
	expect(wipe or arena.time_left<=0.,"no premature verdict")
	if wipe:expect(arena.winner==(1 if alive[0]==0 else 0),"wipe winner")
	var paid:int=game.season.xp-xp
	expect(paid==(150 if arena.winner==0 else 30)+(3-alive[1])*10,"payment")
	arena._resolve(0.)
	expect(game.season.xp==xp+paid,"one receipt")
	for mode in prior:
		if mode!="3":expect(prior[mode]==game.profile.arena_ladder[mode],"independent ladder")
	var damage:=[0.,0.]
	var healing:=[0.,0.]
	for u in arena.units:
		damage[u.team]+=u.damage
		healing[u.team]+=u.healing
		var before:Dictionary=prior["3"][arena.units.find(u)]
		var after:Dictionary=game.profile.arena_ladder["3"][arena.units.find(u)]
		expect(after.wins+after.losses+after.draws==before.wins+before.losses+before.draws+1,"one result")
	for side in 2:
		var left:float=3.*arena.VITALITY-damage[1-side]+healing[side]
		for u in arena.units:
			if u.team==side:left-=u.hp
		expect(absf(left)<.01,"ledger")
	var row:={"map":arena.map_id,"profile":profile,"end":"wipe" if wipe else "time","duration":snappedf(arena.elapsed(),.01),"first_out":snappedf(first_out,.01),"survivors":alive,"winner":arena.winner,"low":low,"damage":damage,"healing":healing,"tier":max_burst,"criticals":game.orders.criticals,"xp":paid}
	report.append(row)
	print("TRIO ",id," ",row.end," t=",row.duration," alive=",alive," min=",roundi(100.*low[0]),"/",roundi(100.*low[1])," tier=",max_burst," winner=",row.winner)

extends SceneTree

# Test the shipped studio scripts, with no profile or server dependency.
var game
var arena
var flags
var checks:=0
var failures:={}

func _initialize():
	var path:=OS.get_environment("APPDATA")
	var local:=path.replace("\\","/").simplify_path()
	if not local.get_file().begins_with("cypress-arena-") or OS.get_environment("LOCALAPPDATA")!=path or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(local+"/") or FileAccess.file_exists("user://lysmer.cfg") or DisplayServer.get_name()!="headless":
		quit(3)
		return
	create_timer(180.).timeout.connect(func():quit(124))
	begin.call_deferred()

func expect(ok:bool,key:String):
	checks+=1
	if not ok:failures[key]=failures.get(key,0)+1

func begin():
	root.size=Vector2i(1440,810)
	game=load("res://realm.tscn").instantiate()
	game.launch_action="arena"
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	await process_frame
	arena=game.arena
	flags=arena.capture
	flags.toggle(arena)
	arena.start()
	for team in 2:
		check_contests(team)
		check_relief(team)
	if flags.has_method("contested"):check_breakaway()
	print("CONTESTS ",checks," failures=",failures)
	if flags.has_method("escape"):
		check_edges()
		print("EDGES ",checks," failures=",failures)
	arena.open()
	for id in int(OS.get_environment("ORIVELDRA_FLAG_MAPS")):
		if id>0:
			arena.open()
			arena.cycle_court(1)
		play(id)
		await process_frame
	print("CAPTURE ",ProjectSettings.get_setting("application/config/name")," checks=",checks," errors=",failures)
	game.end_session(0 if failures.is_empty() else 1)

func reset_positions():
	for u in arena.units:
		u.node.position=Vector3(0,0,7)
		u.hp=arena.VITALITY
		u.shield=0.
		u.erase("carries_flag")
	for team in 2:flags._home_flag(team)

func check_contests(team:int):
	var ally:int=team*10+5
	var enemy:int=(1-team)*10+8
	var point:=Vector3(0,0,-6)
	for near in [0.,.35,1.1,1.479,1.5,1.64,1.66]:
		for far in [0.,.35,1.1,1.479,1.5,1.64,1.66]:
			for elevation in [0.,2.]:
				reset_positions()
				var f:Dictionary=flags.flags[team]
				f.point=point
				f.state="dropped"
				arena.units[ally].node.position=point+Vector3(near,elevation,0)
				arena.units[enemy].node.position=point+Vector3(-far,0,0)
				flags.advance(arena,0.)
				var returned:bool=near<=1.65 and (far>1.48 or near<=far)
				var taken:bool=not returned and far<=1.48
				expect(f.state==("home" if returned else "carried" if taken else "dropped"),"contest team "+str(team))
				expect((f.carrier==enemy)==taken and arena.units[enemy].has("carries_flag")==taken,"carrier team "+str(team))
	reset_positions()
	var base:Vector3=flags.bases[team]
	arena.units[enemy-1].node.position=base+Vector3.RIGHT*1.25
	arena.units[enemy].node.position=base+Vector3.RIGHT*.1
	flags.advance(arena,0.)
	expect(flags.flags[team].carrier==enemy,"nearest attacker")

func check_relief(team:int):
	arena.open()
	arena.start()
	reset_positions()
	var first:=team*10
	var enemy:=(1-team)*10+8
	for slot in [1,6,3,4]:
		var id:int=first+slot
		arena.units[id].hp=0.
		flags.on_death(arena,id)
	arena.units[enemy].node.position=flags.bases[team]
	flags.advance(arena,0.)
	arena.units[enemy].node.position=Vector3(2,0,-7)
	var attack:=0
	var defend:=0
	for id in range(first,first+10):
		var goal=flags.bot_goal(arena,id)
		var u:Dictionary=arena.units[id]
		if id==0 or u.hp<=0. or u.school==6:
			expect(goal==null,"preserve player and healer")
			continue
		if goal==flags.bases[1-team]:attack+=1
		if goal==arena.units[enemy].node.position:defend+=1
	expect(attack>=1,"relief runner")
	expect(defend>=1,"relief interceptor")
	arena.units[enemy].hp=0.
	flags.on_death(arena,enemy)
	expect(flags.flags[team].state=="dropped","drop")
	var returning:=0
	for id in range(first,first+10):
		if flags.bot_goal(arena,id)==flags.flags[team].point:returning+=1
	expect(returning>0,"relief return")

func check_breakaway():
	arena.open()
	arena.start()
	var seeds:={}
	for value in 2000:
		game.orders.rolls.seed=value
		var tier:int=game.orders.rolls.randi_range(2,5) if game.orders.rolls.randf()<.1 else 1
		seeds[tier]=value
		if seeds.size()==5:break
	expect(seeds.size()==5,"five rolls")
	for team in 2:
		var guard:Dictionary=arena.units[team*10+4]
		var thief:Dictionary=arena.units[(1-team)*10+6]
		var partner:Dictionary=arena.units[(1-team)*10+1]
		for mode in ["one","shield","immune","light","double","partner","recover","retry"]:
			reset_positions()
			thief.node.position=flags.bases[team]
			var other:Dictionary=arena.units[team*10+6]
			if mode!="one":other.node.position=flags.bases[1-team]
			flags.advance(arena,0.)
			expect(flags.contested()==(mode!="one"),"both flags")
			thief.node.position=Vector3(4,0,-6)
			other.node.position=Vector3(-4,0,-6)
			for tier in [1,2,3,4]:
				game.orders.rolls.seed=seeds[tier]
				arena._hurt(guard,thief,1.)
				flags.advance(arena,0.)
				expect(thief.has("carries_flag"),"lower tiers")
			guard.node.position=thief.node.position+Vector3.LEFT*5.
			if mode=="shield":thief.shield=4000.
			if mode=="immune":thief.immune=.5
			game.orders.rolls.seed=seeds[5]
			arena._hurt(guard,thief,1. if mode=="light" else 45.)
			thief.immune=0.
			if mode=="double":
				game.orders.rolls.seed=seeds[5]
				arena._hurt(partner,other,45.)
			flags.advance(arena,0.)
			if mode in ["one","shield","immune","light"]:
				expect(thief.has("carries_flag"),"protected "+mode)
				continue
			expect(flags.flags[team].state=="dropped" and not thief.has("carries_flag") and thief.hp>0.,"breakaway")
			var spot:Vector3=flags.flags[team].point
			expect(spot.is_equal_approx(Vector3(.8,0,-6)),"pulled toward attacker")
			thief.node.position=spot
			if mode=="double":expect(not other.has("carries_flag"),"simultaneous")
			game.clock+=2.99
			flags.advance(arena,0.)
			expect(not thief.has("carries_flag"),"lockout")
			if mode=="partner":partner.node.position=thief.node.position
			if mode=="recover":guard.node.position=thief.node.position
			if mode=="retry":game.clock+=.02
			flags.advance(arena,0.)
			if mode=="partner":expect(partner.has("carries_flag"),"pass")
			if mode=="recover":expect(flags.flag_label(team)=="Home","save")
			if mode=="retry":expect(thief.has("carries_flag"),"pickup again")
	arena.open()
	arena.start()
	expect(not flags.contested() and flags.scores==[0,0],"rematch")
	for f in flags.flags:expect(not f.has("lost_by") and not f.has("struck"),"new flag")

func check_edges():
	var start:int=arena.map_id
	for index in arena.Courts.LAYOUTS.size():
		arena.open()
		arena.cycle_court(index-arena.map_id)
		arena.start()
		for team in 2:
			var thief:int=(1-team)*10+6
			var runner:Dictionary=arena.units[thief]
			var guard:Dictionary=arena.units[team*10+4]
			var flank:Vector3=flags.bot_goal(arena,thief)
			var other:Vector3=flags.bot_goal(arena,thief-5)
			expect(flank.z*other.z<0.,"two flanks")
			for pillar:Vector3 in arena.PILLARS:
				for n in 12:
					reset_positions()
					var bearing:=Vector3.RIGHT.rotated(Vector3.UP,n*TAU/12.)
					var start_pt:Vector3=pillar+bearing*(arena.ROCK+.36)
					var behind:Vector3=pillar-bearing*(arena.ROCK+.36)
					var f:Dictionary=flags.flags[team]
					runner.node.position=flags.bases[team]
					arena.units[team*10+1].node.position=flags.bases[1-team]
					flags.advance(arena,0.)
					runner.node.position=start_pt
					guard.node.position=behind
					flags.on_burst(guard,runner,runner.max_hp*.08)
					flags.advance(arena,0.)
					expect(f.state=="dropped" and f.point.is_equal_approx(start_pt),"column blocks pull")
					var dest:Vector3=arena._dash_end(start_pt,-bearing)
					expect(not arena._blocked(start_pt,dest,.22),"column blocks step")
					expect(dest.distance_to(pillar)>=arena.ROCK+.25,"step clearance")
			reset_positions()
			runner.node.position=flags.bases[team]
			flags.advance(arena,0.)
			var pt:=Vector3(-3.,0.,7.5)
			var goal:=Vector3(5.,0.,7.5)
			runner.node.position=pt
			runner.rooted=1.5
			for prop in ["stun","cast"]:
				runner[prop]=.3
				flags.escape(arena,thief,goal)
				expect(runner.node.position==pt and runner.rooted>0.,prop+" respected")
				runner[prop]=0.
			flags.escape(arena,thief,goal)
			var end:Vector3=runner.node.position
			expect(is_equal_approx(pt.distance_to(end),3.38) and runner.rooted==0. and runner.immune==.32,"root step")
			runner.rooted=1.
			game.clock+=3.99
			flags.escape(arena,thief,goal)
			expect(runner.node.position==end and runner.rooted>0.,"step cooldown")
			game.clock+=.02
			flags.escape(arena,thief,goal)
			expect(runner.node.position!=end and runner.rooted==0.,"step ready")
			reset_positions()
			var last:=team*10+7
			for id in range(team*10,team*10+10):
				if id==last:continue
				arena.units[id].hp=0.
				flags.on_death(arena,id)
			expect(flags.bot_goal(arena,last)==flags.bases[1-team],"last healer can steal")
			arena.units[last].node.position=flags.bases[1-team]
			runner.node.position=flags.bases[team]
			flags.advance(arena,0.)
			expect(flags.contested(),"lone player contested")
			runner.node.position=Vector3(2.,0.,-7.)
			runner.hp=0.
			flags.on_death(arena,thief)
			expect(flags.bot_goal(arena,last)==runner.node.position and flags.running(arena,last),"last healer retrieves")
			arena.units[last].node.position=runner.node.position
			flags.advance(arena,0.)
			arena.units[last].node.position=flags.bases[team]
			flags.advance(arena,0.)
			expect(flags.scores[team]==1 and not arena.units[last].has("carries_flag"),"last healer scores")
			arena.open()
			arena.start()
			expect(not arena.units[thief].has("escape_at"),"fresh cooldown")
	arena.open()
	arena.cycle_court(start-arena.map_id)

func key(code:Key,down:bool):
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=down
	arena.handle(event)

func tap(code:Key):
	key(code,true)
	key(code,false)

# A runner using the same input paths as a local player. No teleportation,
# forced rolls, health changes, automatic scoring or bypassed cooldowns.
func pilot(frame:int,id:int):
	var hero:Dictionary=arena.units[0]
	if hero.hp<=0.:return
	var pos:Vector3=hero.node.position
	var ours:Dictionary=flags.flags[0]
	var theirs:Dictionary=flags.flags[1]
	var goal:Vector3=flags.bases[0] if hero.has("carries_flag") else theirs.point
	if not hero.has("carries_flag") and (theirs.state=="carried" or theirs.get("lost_by",-1)==0 and game.clock<theirs.retry_at):
		goal=arena.units[ours.carrier].node.position if ours.carrier>=0 else ours.point
	elif absf(goal.x)>12. and pos.x*signf(goal.x)<-.35:
		goal=Vector3(0.,0.,(-1. if id%2==0 else 1.)*8.6)
	var move:Vector3=arena._path(pos,goal) if pos.distance_to(goal)>.75 else Vector3.ZERO
	for pair in [[KEY_A,Vector3.LEFT],[KEY_D,Vector3.RIGHT],[KEY_W,Vector3.FORWARD],[KEY_S,Vector3.BACK]]:
		var down:bool=move.dot(game.world.view_direction(pair[1]))>.38
		if down!=arena._keys.has(pair[0]):key(pair[0],down)
	if pos.distance_to(goal)>4. and arena.dash_cd<=0. and hero.stun<=0.:tap(KEY_6)
	if frame%12!=0:return
	var aim:int=arena._best_enemy(0)
	if ours.carrier>=0:
		var rival:Vector3=arena.units[ours.carrier].node.position
		if pos.distance_to(rival)<=arena.RANGE and not arena._blocked(pos,rival):aim=ours.carrier
	if aim<0:return
	for step in arena.size_mode:
		if arena.target==aim:break
		tap(KEY_TAB)
	expect(arena.target==aim,"manual tab")
	for slot in [5,2,3,4,1]:
		if hero.cd[slot]<=0.:
			tap(KEY_1+slot-1)
			if hero.cd[slot]>0.:break

func play(id:int):
	game.orders.rolls.seed=1608+id
	arena.start()
	expect(arena.state=="battle" and arena.survivors(0)==10 and arena.survivors(1)==10 and flags.scores==[0,0],"fresh round")
	var longest:=0.
	var both:=0.
	var changes:=0
	var last:=[-1,-1]
	var active:=OS.get_environment("ORIVELDRA_FLAG_PILOT")=="1"
	var runs:=0
	var held:=0
	for frame in 2790:
		if arena.state=="result":break
		if active and frame%4==0:pilot(frame,id)
		arena.tick(1./30.)
		var dual:=true
		for team in 2:
			var f:Dictionary=flags.flags[team]
			if f.carrier<0:dual=false
			if f.carrier!=last[team]:
				changes+=1
				last[team]=f.carrier
				if f.carrier==0:runs+=1
			if f.carrier==0:held+=1
			if f.state=="carried":
				var carrier:Dictionary=arena.units[f.carrier]
				expect(carrier.hp>0. and carrier.team!=team and carrier.get("carries_flag",-1)==team,"live carrier")
		both=both+1./30. if dual else 0.
		longest=maxf(longest,both)
		if frame%300==0 and id==0:
			var positions:=[]
			for team in 2:
				var f:Dictionary=flags.flags[team]
				var pos:Vector3=f.point if f.carrier<0 else arena.units[f.carrier].node.position
				positions.append(pos.snapped(Vector3.ONE*.1))
			print("AT ",frame/30," carriers ",last," at ",positions," score ",flags.scores," alive ",arena.survivors(0),"/",arena.survivors(1))
	if active:
		var hero:Dictionary=arena.units[0]
		print("PILOT ",arena.map_id," runs ",runs," held ",snappedf(held/30.,.1)," damage ",roundi(hero.damage)," HP ",roundi(hero.hp))
		expect(hero.damage>0. and game.orders.criticals>0,"player active")
	print("COURT ",arena.map_id," score ",flags.scores," carrier changes ",changes," longest dual ",snappedf(longest,.1)," winner ",arena.winner)
	expect(arena.state=="result","clock")
	expect(ceilf(arena.elapsed())<=91.,"timeout")
